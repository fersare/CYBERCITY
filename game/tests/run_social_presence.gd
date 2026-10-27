extends SceneTree

const Presence = preload("res://living_city/social_presence.gd")
const Culture = preload("res://living_city/social_culture.gd")
var checks := 0
var failures := 0

func _initialize() -> void: call_deferred("_run")
func check(ok: bool, label: String) -> void:
	checks+=1
	if not ok: failures+=1; printerr("FAIL "+label)

func _run() -> void:
	var data := LivingCityData.new(); var player := PlayerDataManager.new()
	check(data.load_all() and player.load_all(),"catalogs")
	var saves := SaveCoordinator.new("presence_v5","user://presence_v5")
	var clock := WorldClock.new(); var events := EventHub.new()
	var travel := TravelService.new(player,EconomyService.new(),null,clock,saves,events,RandomService.new(2099))
	var internet := InternetService.new(data,player,saves,events,clock,travel)
	var life := LifeState.create_new(2099); life.player.character_name="Prueba"
	WorldDirectorService.new(data).initialize(life); NewsService.new(MissionService.new(),NotificationService.new()).initialize(life,life.total_minutes)
	MarketService.new(data,player,InventoryService.new(player),EconomyService.new(),null).initialize(life)
	check(saves.create_life(life).get("ok",false),"isolated life saved")
	check(internet._valid_link(life,"nexus://internet/myprofile"),"own profile bookmark without query is valid")
	check(internet._valid_link(life,"nexus://internet/ghostline"),"site bookmark without query is valid")
	var original := CanonicalJson.checksum(life.to_dict())
	var snapshot := internet.snapshot(life)
	check(CanonicalJson.checksum(life.to_dict())==original,"snapshots do not initialize real social state")
	check(snapshot.profiles.size()==21 and snapshot.posts.size()==30 and snapshot.social_photos.size()==30,"catalog contracts")
	for account: Dictionary in snapshot.profiles:
		if str(account.id)=="protagonist" or str(account.kind) in ["character","creator","resident","humor","journalist","musician","maker","business"]:
			check(account.get("avatar") is Texture2D,"personal profile has a real portrait: "+str(account.id))
	for vendor: Dictionary in snapshot.vendors:
		for offer: Dictionary in vendor.offers:
			if str(offer.item_id) in ["street_knife","field_knife","police_baton"]: check(offer.get("image") is Texture2D,"category weapon still resolves its item artwork")
	var unique := {}
	for row: Dictionary in snapshot.social_photos:
		check(not unique.has(row.id),"unique photo definition"); unique[row.id]=true
		check(row.image!=null and row.image.get_width()>1000 and row.image.get_width()>row.image.get_height(),"independent landscape photo "+str(row.id))
	for account: Dictionary in snapshot.profiles:
		check(not str(account.bio).is_empty(),"authored biography")
		if bool(account.get("verified",false)): check(not str(account.get("verification","")).is_empty(),"verification provenance")
	for post: Dictionary in snapshot.posts:
		check(Array(post.conversation).size()==2,"each editorial post has contextual conversation")
	var payload := JSON.stringify({"text":"Hoy por fin llegué. https://mi.enlace.cyber : <b>sin ejecutar nada</b>","photo_id":"02_noodles"})
	saves._failure_stage_once="before_temporary_write"
	check(internet.execute(life,"social_publish","own_1",payload,"publish_1").get("code","")=="save_failed","failed publication save")
	check(CanonicalJson.checksum(life.to_dict())==original,"failed save changes nothing")
	check(internet.execute(life,"social_publish","own_1",payload,"publish_1").get("ok",false),"retry commits original publication")
	check(life.social.posts.size()==1 and life.social.posts[0].likes_received==0 and life.social.posts[0].views_received==0,"zero instant engagement")
	check(internet.execute(life,"social_publish","own_1",payload,"publish_1").get("code","")=="already_completed","same operation cannot duplicate")
	check(internet.execute(life,"social_publish","own_1",payload,"other_op").get("code","")=="publication_exists","stable publication ID protects duplicate operation")
	check(internet.execute(life,"social_publish","own_2",JSON.stringify({"text":"","photo_id":""})).get("code","")=="invalid_publication","blank rejected")
	check(internet.execute(life,"social_publish","own_2",JSON.stringify({"text":"x".repeat(501),"photo_id":""})).get("code","")=="invalid_publication","long post rejected")
	check(internet.execute(life,"social_publish","own_2",JSON.stringify({"text":"Hola","photo_id":"secret"})).get("code","")=="invalid_photo","invalid image rejected")
	var tick := Presence.new()
	var start := life.total_minutes
	tick.process_until(life,start+14)
	check(int(life.social.posts[0].views_received)==0,"before first reception stage")
	tick.process_until(life,start+15)
	check(int(life.social.posts[0].views_received)>0 and life.social.profile_v5.followers==0,"views before follower growth")
	tick.process_until(life,start+180)
	check(int(life.social.posts[0].views_received)>1 and life.social.posts[0].likes_received==0,"small audience receives gradual limited reactions")
	tick.process_until(life,start+1440)
	check(life.social.posts[0].likes_received==1 and life.social.profile_v5.followers==1,"full day receipt and initial discovery")
	original=CanonicalJson.checksum(life.to_dict()); tick.process_until(life,start+1440)
	check(CanonicalJson.checksum(life.to_dict())==original,"tick idempotence")
	tick.process_until(life,start)
	check(CanonicalJson.checksum(life.to_dict())==original,"clock rollback no gains")
	var restored := LifeState.from_dict(life.to_dict(),life.life_id,life.revision)
	tick.process_until(restored,start+1440)
	check(restored.social.profile_v5.followers==1,"reload no duplicate reception")
	check(internet.execute(life,"social_comment","own_1","Una respuesta escrita libremente : https://a.cyber", "comment_1").get("ok",false),"free text reply accepts punctuation")
	check(internet.execute(life,"social_comment","own_1","Una respuesta escrita libremente : https://a.cyber", "comment_1").get("code","")=="already_completed","comment retry does not duplicate")
	check(internet.execute(life,"social_comment","own_1"," ").get("code","")=="invalid_comment","blank comment rejected")
	check(internet.execute(life,"social_comment","own_1","x".repeat(281)).get("code","")=="invalid_comment","long comment rejected")
	check(internet.execute(life,"social_comment","missing","Hola").get("code","")=="post_not_available","no comment to unavailable post")
	check(life.social.post_replies.own_1.size()==1,"one actual free response")
	life.social.profile_v5.followers=100
	check(internet.execute(life,"social_publish","own_2",JSON.stringify({"text":"Con algo más de audiencia.","photo_id":""})).get("ok",false),"text-only publication")
	check(life.social.posts[0].audience==100 and life.social.posts[0].target_likes>life.social.posts[1].target_likes,"follower audience influences targets")
	var protected_id := "mission_apartment_voices"; var public_id := "mission_vanishing_shift"
	life.missions["states"]={protected_id:{"status":"completed","outcome_id":"protected"},public_id:{"status":"completed","outcome_id":"public"}}
	var followers := int(life.social.profile_v5.followers)
	tick.process_until(life,start+1500)
	check(life.social.profile_v5.followers==followers,"mission discovery is not instant")
	tick.process_until(life,start+1680)
	check(life.social.profile_v5.followers==followers+5,"public resolution delayed follower growth")
	check(not life.social.profile_v5.growth_claims.has("mission:"+protected_id),"reserved investigation private")
	tick.process_until(life,start+1800)
	check(life.social.profile_v5.followers==followers+5,"public achievement pays social presence once")
	check(Array(life.social.posts).size()==2,"no automatic player mission post")
	var social := SocialService.new()
	for i in range(130): social.react(life,&"weather_changed",{"sector_id":"sector_street","to":"rain"},i*60+10000)
	check(life.social.posts.any(func(post): return str(post.get("post_id",""))=="own_1") and life.social.posts.any(func(post): return str(post.get("post_id",""))=="own_2"),"NPC event retention preserves personal posts")
	print("Social presence: ",checks," checks, ",failures," failures")
	quit(0 if failures==0 else 1)
