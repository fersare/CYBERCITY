extends SceneTree

var checks := 0
var failures := 0

func _initialize() -> void: call_deferred("_run")
func check(ok: bool, message: String) -> void:
	checks+=1
	if not ok: failures+=1; printerr("FAIL "+message)

func _run() -> void:
	var data := LivingCityData.new(); var player := PlayerDataManager.new()
	check(data.load_all() and player.load_all(),"catalogs loaded")
	var saves := SaveCoordinator.new("social_sites","user://social_sites")
	var clock := WorldClock.new(); var events := EventHub.new()
	var travel := TravelService.new(player,EconomyService.new(),null,clock,saves,events,RandomService.new(2099))
	var internet := InternetService.new(data,player,saves,events,clock,travel)
	var service := SocialService.new()
	var life := LifeState.create_new(2099); life.economy["credits"]=100000
	WorldDirectorService.new(data).initialize(life)
	NewsService.new(MissionService.new(),NotificationService.new()).initialize(life,life.total_minutes)
	MarketService.new(data,player,InventoryService.new(player),EconomyService.new(),null).initialize(life)
	check(saves.create_life(life).get("ok",false),"isolated saved life")
	var before := CanonicalJson.checksum(life.to_dict())
	var snapshot := internet.snapshot(life)
	check(CanonicalJson.checksum(life.to_dict())==before,"profile/feed snapshots are read only")
	check(snapshot.profiles.size()==21 and snapshot.posts.size()==30,"twenty NPC accounts plus own profile and thirty authored posts without a fabricated broadcast")
	check(Array(life.social.get("posts",[])).is_empty(),"welcome content is not player activity")
	var unique := {}
	var templates := SocialCatalog.templates()
	check(templates.size()==100,"one hundred authored account reactions")
	for template: Dictionary in templates:
		check(not unique.has(str(template.text)),"unique voice "+str(template.template_id)); unique[str(template.text)]=true
		check(str(template.text).length()>20 and not str(template.text).contains("//"),"authored clean social content; no mandatory essay-length reply")
	for account: Dictionary in snapshot.profiles:
		check(str(account.bio).length()>15 and str(account.handle).begins_with("@"),"authored bio and handle")
	var original_credits: int=life.economy.credits; var original_minutes := life.total_minutes
	for action: String in ["social_follow","social_like","social_save","social_reply"]:
		var id := "mara_voss" if action=="social_follow" else "welcome_mara_voss"
		var argument := "context" if action=="social_reply" else "on"
		var op := "test_"+action
		saves._failure_stage_once="before_temporary_write"
		before=CanonicalJson.checksum(life.to_dict())
		check(internet.execute(life,action,id,argument,op).get("code","")=="save_failed","save failure "+action)
		check(CanonicalJson.checksum(life.to_dict())==before,"rollback "+action)
		check(internet.execute(life,action,id,argument,op).get("ok",false),"retry "+action)
		before=CanonicalJson.checksum(life.to_dict())
		check(internet.execute(life,action,id,argument,op).get("code","")=="already_completed","idempotent "+action)
		check(CanonicalJson.checksum(life.to_dict())==before,"no repeat "+action)
		check(internet.execute(life,action,id,"off",op).get("code","")=="operation_conflict","operation cannot change intent "+action)
	check(life.economy.credits==original_credits and life.total_minutes==original_minutes,"social actions cost no Credits or world time")
	check(Array(life.social.posts).is_empty(),"likes, follows and private activity are not broadcast")
	var loaded := saves.load_life(life.life_id)
	check(loaded.get("ok",false),"saved life readable")
	check(bool(loaded.life.social.following.mara_voss) and bool(loaded.life.social.likes.welcome_mara_voss) and bool(loaded.life.social.saved_posts.welcome_mara_voss),"follow, like and save restored")
	check(Array(loaded.life.social.post_replies.welcome_mara_voss).size()==1,"typed reply restored once")
	check(internet.execute(life,"social_follow","unknown","on").get("code","")=="unknown_contact","unknown account rejected")
	check(internet.execute(life,"social_like","missing","on").get("code","")=="post_not_available","missing post rejected")
	check(internet.execute(life,"social_reply","welcome_mara_voss","fake").get("code","")=="unknown_response","unknown response rejected")
	check(internet.execute(life,"social_like","welcome_mara_voss","invalid").get("code","")=="unknown_response","invalid toggle rejected")
	check(internet.execute(life,"social_reply","welcome_mara_voss","context").get("code","")=="decision_recorded","repeated reply cannot duplicate")
	check(internet.execute(life,"social_like","welcome_mara_voss","off").get("ok",false) and not bool(life.social.likes.welcome_mara_voss),"unlike is explicit")
	check(internet.execute(life,"social_follow","mara_voss","off").get("ok",false) and not bool(life.social.following.mara_voss),"unfollow is explicit")
	before=CanonicalJson.checksum(life.to_dict())
	check(service.react(life,&"property_purchased",{"property_id":"prop_apartment","visibility":"private"},500).get("code","")=="private","private purchase excluded")
	check(CanonicalJson.checksum(life.to_dict())==before,"privacy exclusion has no side effects")
	var reaction := service.react(life,&"news_published",{"news_id":"news_normal_001","visibility":"public"},500)
	check(reaction.get("ok",false) and str(reaction.post.text).contains("Cuando el taller cierra"),"reaction names real published article")
	check(service.react(life,&"news_published",{"news_id":"news_normal_001"},500).get("code","")=="deduplicated","event reactions deduplicated")
	var weather := service.react(life,&"weather_changed",{"sector_id":"sector_port","from":"clear","to":"rain"},510)
	check(str(weather.post.text).begins_with("Lluvia en"),"weather consumes actual World Director payload in Spanish")
	check(service.react(life,&"weather_changed",{"sector_id":"sector_street","from":"clear","to":"fog"},510).get("code","")=="posted","different sectors are not wrongly deduplicated")
	check(service.react(life,&"weather_changed",{"sector_id":"sector_port","to":"rain"},510).get("code","")=="deduplicated","same weather event is deduplicated")
	check(internet._valid_link(life,"nexus://internet/profile?id=mara_voss"),"profile favorites resolve")
	check(internet._valid_link(life,"nexus://internet/post?id=welcome_mara_voss"),"post favorites resolve")
	check(not internet._valid_link(life,"nexus://internet/darkproduct?id=vendor_darknet~w_oathkeeper"),"locked product favorite rejected")
	check(internet.execute(life,"buy_item","vendor_darknet","w_oathkeeper").get("code","")=="access_locked","direct service purchase cannot bypass gate")
	for vendor: Dictionary in snapshot.vendors:
		for offer: Dictionary in vendor.offers:
			check(not str(offer.category_name).is_empty() and not Dictionary(offer.definition).is_empty(),"product has typed details")
	var legacy := LifeState.create_new(2099)
	legacy.social["posts"]=[{"post_id":"old_event","account_id":"heliox_systems","text":"Comunicado de red: la versión oficial no es la única disponible.","event_name":"news_published","deep_link":"nexus://internet/article?id=news_normal_001","created_at":480},{"post_id":"own_literal","account_id":"protagonist","text":"Comunicado de red: esto lo escribí yo.","player_post":true,"created_at":481}]
	legacy.social["likes"]={"old_event":true}; legacy.social["saved_posts"]={"old_event":true}
	var raw_legacy := CanonicalJson.checksum(legacy.to_dict())
	var adapted := internet.snapshot(legacy)
	var old_event: Dictionary=adapted.posts.filter(func(row): return row.id=="old_event")[0]
	check(not str(old_event.text).begins_with("Comunicado de red:") and str(old_event.text).contains("Cuando el taller cierra"),"legacy NPC template resolves authored voice and real article")
	check(old_event.liked and old_event.saved and old_event.created_at==480 and old_event.deep_link=="nexus://internet/article?id=news_normal_001","legacy adaptation preserves identity, actions, time and links")
	check(adapted.posts.filter(func(row): return row.id=="own_literal")[0].text=="Comunicado de red: esto lo escribí yo.","player text is never rewritten even if it matches a legacy prefix")
	check(CanonicalJson.checksum(legacy.to_dict())==raw_legacy,"legacy adapter does not overwrite save or world")
	print("Social interactions: ",checks," checks, ",failures," failures")
	quit(0 if failures==0 else 1)
