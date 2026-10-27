extends RefCounted

const Culture = preload("res://living_city/social_culture.gd")
const STAGES := [15,60,180,720,1440]
const FRACTIONS := [0.1,0.3,0.6,0.85,1.0]
const MAX_OWN_POSTS := 120

static func initialize(life: LifeState) -> void:
	if not life.social.get("profile_v5",{}) is Dictionary: life.social["profile_v5"]={}
	if not life.social.has("profile_v5"):
		life.social["profile_v5"]={"version":5,"followers":0,"growth_claims":{},"processed_until":life.total_minutes,"bio":"Una vida en Cyber City."}
	var profile: Dictionary=life.social.profile_v5
	if not profile.has("followers"): profile["followers"]=0
	if not profile.get("growth_claims",{}) is Dictionary or not profile.has("growth_claims"): profile["growth_claims"]={}
	if not profile.has("processed_until"): profile["processed_until"]=life.total_minutes
	if not profile.has("bio"): profile["bio"]="Una vida en Cyber City."

static func publish(life: LifeState, argument: String, id: String) -> Dictionary:
	var data: Variant=JSON.parse_string(argument)
	if not data is Dictionary: return {"ok":false,"code":"invalid_publication"}
	var text := str(data.get("text","")).strip_edges()
	var photo := str(data.get("photo_id",""))
	if text.length()>500 or text.is_empty(): return {"ok":false,"code":"invalid_publication"}
	if not photo.is_empty() and Culture.photo(photo).is_empty(): return {"ok":false,"code":"invalid_photo"}
	if id.is_empty(): return {"ok":false,"code":"invalid_publication"}
	initialize(life)
	var posts: Array=life.social.get("posts",[]).duplicate(true)
	for post: Dictionary in posts:
		if str(post.get("post_id",""))==id: return {"ok":false,"code":"publication_exists"}
	var own := 0
	for post: Dictionary in posts:
		if bool(post.get("player_post",false)): own+=1
	if own>=MAX_OWN_POSTS: return {"ok":false,"code":"publication_limit"}
	var audience := maxi(0,int(life.social.profile_v5.followers))
	posts.push_front({"post_id":id,"account_id":"protagonist","text":text,"photo_id":photo,"created_at":life.total_minutes,"player_post":true,"visibility":"public","audience":audience,"likes_received":0,"views_received":0,"stage":-1,"growth_applied":false,"target_likes":1+int(audience*0.12),"target_views":10+audience*2,"target_followers":1+mini(5,int(audience*0.02))})
	life.social["posts"]=posts
	return {"ok":true,"message":"Publicación guardada. Las reacciones llegarán con el tiempo de juego."}

static func comment(life: LifeState, id: String, argument: String) -> Dictionary:
	var text := argument.strip_edges()
	if text.is_empty() or text.length()>280: return {"ok":false,"code":"invalid_comment"}
	var rows: Array=life.social.post_replies.get(id,[]).duplicate(true)
	if rows.size()>=100: return {"ok":false,"code":"comment_limit"}
	rows.append({"reply_id":LifeState.create_id(),"text":text,"created_at":life.total_minutes,"author":"protagonist"})
	life.social.post_replies[id]=rows
	return {"ok":true,"message":"Respuesta publicada."}

func process_until(life: LifeState, now: int) -> Dictionary:
	initialize(life)
	var profile: Dictionary=life.social.profile_v5
	# No gains on clock rollback, nor on repeated processing or a screen refresh.
	if now<int(profile.processed_until): return {"ok":true,"code":"clock_rollback"}
	var claims: Dictionary=profile.growth_claims
	for post: Dictionary in life.social.get("posts",[]):
		if not bool(post.get("player_post",false)): continue
		var age := maxi(0,now-int(post.get("created_at",now)))
		var stage := -1
		for i in range(STAGES.size()):
			if age>=STAGES[i]: stage=i
		if stage<=int(post.get("stage",-1)): continue
		post["stage"]=stage
		post["likes_received"]=int(int(post.target_likes)*float(FRACTIONS[stage]))
		post["views_received"]=int(int(post.target_views)*float(FRACTIONS[stage]))
		if stage==STAGES.size()-1 and not bool(post.growth_applied):
			# One discovery allowance per publishing day, not a repeatable posting exploit.
			var claim := "publication_day:"+str(int(post.created_at)/1440)
			if not claims.has(claim):
				profile["followers"]=int(profile.followers)+int(post.target_followers)
				claims[claim]=true
			post["growth_applied"]=true
	# Public resolutions contribute to presence; protected evidence remains private.
	for id: String in Dictionary(life.missions.get("states",{})):
		var mission: Dictionary=life.missions.states[id]
		if str(mission.get("status",""))!="completed" or str(mission.get("outcome_id",""))!="public": continue
		var claim := "mission:"+id
		if claims.has(claim): continue
		var due := int(mission.get("social_growth_due",now+180))
		mission["social_growth_due"]=due
		if now<due: continue
		profile["followers"]=int(profile.followers)+5; claims[claim]=true
	profile["processed_until"]=maxi(now,int(profile.processed_until))
	return {"ok":true}

static func snapshot(life: LifeState) -> Dictionary:
	initialize(life)
	var profile := Dictionary(life.social.profile_v5).duplicate(true)
	profile["id"]="protagonist"; profile["name"]=life.player.character_name
	profile["handle"]="@"+(life.player.character_name.to_lower().replace(" ",".") if not life.player.character_name.is_empty() else "resident")
	profile["verified"]=false; profile["verification"]="La popularidad no concede verificación automáticamente."
	var following := 0
	for value: Variant in life.social.get("following",{}).values():
		if bool(value): following+=1
	profile["following_count"]=following
	var post_count := 0; var reactions := 0
	for post: Dictionary in life.social.get("posts",[]):
		if str(post.get("account_id",""))!="protagonist": continue
		post_count+=1; reactions+=int(post.get("likes_received",0))
	profile["post_count"]=post_count; profile["reactions"]=reactions
	return profile
