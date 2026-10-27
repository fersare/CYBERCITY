extends SceneTree

const Editorial = preload("res://living_city/news_editorial.gd")
const Images = preload("res://living_city/news_image_registry.gd")
var checks := 0
var failures := 0

func check(ok: bool, message: String) -> void:
	checks+=1
	if not ok: failures+=1; printerr("FAIL "+message)

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var data := LivingCityData.new(); var player := PlayerDataManager.new()
	check(data.load_all() and player.load_all(),"data loaded")
	var saves := SaveCoordinator.new("index_editorial","user://index_editorial_test")
	var clock := WorldClock.new(); var events := EventHub.new()
	var travel := TravelService.new(player,EconomyService.new(),null,clock,saves,events,RandomService.new(2099))
	var web := InternetService.new(data,player,saves,events,clock,travel)
	var news := NewsService.new(MissionService.new(),NotificationService.new())
	check(news.counts()=={"all":300,"normal":210,"story":60,"mission":30},"catalog counts preserved")
	check(Images.entries().size()==50,"all existing illustrations registered")
	var raw: Dictionary=JSON.parse_string(FileAccess.get_file_as_string(Editorial.PATH))
	check(int(raw.get("schema_version",0))==2 and str(raw.get("language",""))=="es","versioned Spanish editorial catalog")
	var raw_ids := {}
	for entry: Dictionary in raw.get("articles",[]):
		check(not raw_ids.has(str(entry.get("id",""))),"raw content has no duplicate identifiers")
		raw_ids[str(entry.get("id",""))]=true
	check(raw_ids.size()==49 and raw_ids.size()==Editorial.entries().size(),"49 explicit articles, no silent duplicate overwrite")
	var ids := {}
	var formats := {}
	for id: String in Editorial.entries():
		var row := news.article(id)
		check(not row.is_empty(),id+" matches stable catalog identifier")
		if row.is_empty(): continue
		check(not ids.has(id),"unique editorial id"); ids[id]=true
		formats[str(row.format)]=true
		var text: Dictionary=row.text.es
		check(text.blocks.size()>=3,id+" developed article")
		check(str(text.body).length()>700,id+" substantive copy, not legacy one-line seed")
		check(not str(text.body).contains("Objetivos, evidencia"),"no repeated UI filler")
		check(not str(text.body).to_lower().contains("el jugador") and not str(text.body).to_lower().contains("dentro del juego"),"article has no implementation notes")
		var selected := Images.select(row)
		if not str(row.image_id).is_empty():
			check(not selected.is_empty(),id+" illustration registered")
			check(Images.texture(row)!=null,id+" imported bitmap")
			if not selected.is_empty(): check(Array(selected.sectors).has(str(row.sector_id)),id+" illustration sector matches")
		else: check(Images.texture(row)==null,id+" intentionally text only")
	check(formats.size()>=6,"different editorial formats")
	check(Images.texture({"editorial_version":2,"image_id":"does_not_exist"})==null,"unknown image has no unrelated fallback")
	check(Images.texture({"image_topics":["market"]})==null,"legacy positional tags cannot choose unrelated art")
	var weather_image := Images.select({"news_id":"weather-test","sector_id":"sector_street","image_topics":["weather"]})
	check(weather_image.is_empty() or not Array(weather_image.topics).has("crisis"),"ordinary weather cannot use crisis imagery")
	check(Images.select({"news_id":"unknown-theme","sector_id":"sector_port","image_topics":["unmatched-topic"]}).is_empty(),"unmatched theme remains text only")
	var accepted_events := 0
	var event_counts := {"started":0}
	events.event_published.connect(func(name: StringName,_payload: Dictionary):
		if name==&"mission_started": event_counts.started+=1
	)
	for seed: Dictionary in NewsCatalog.mission_seeds():
		var life := LifeState.create_new(2099); life.economy["credits"]=500
		WorldDirectorService.new(data).initialize(life); SocialService.new().initialize(life)
		news.initialize(life,0)
		var id := "news_"+str(seed.mission_id)
		news.publish_story(life,id,0)
		check(saves.create_life(life).get("ok",false),"saved fixture")
		check(web.execute(life,"read",id).get("ok",false),"read "+id)
		check(str(MissionService.new().state_for(life,str(seed.mission_id)).get("status",""))=="available","read discovers, never accepts")
		var checksum := CanonicalJson.checksum(life.to_dict())
		var before_minutes := life.total_minutes
		saves._failure_stage_once="before_temporary_write"
		var op := LifeState.create_id()
		check(web.execute(life,"accept_article",id,"",op).get("code","")=="save_failed","acceptance failure visible")
		check(CanonicalJson.checksum(life.to_dict())==checksum,"failure preserves mission, notifications, credits, clock")
		var before_events := int(event_counts.started)
		check(web.execute(life,"accept_article",id,"",op).get("ok",false),"acceptance retry")
		var state := MissionService.new().state_for(life,str(seed.mission_id))
		check(str(state.status)=="active" and str(life.missions.tracked_id)==str(seed.mission_id),"active and tracked")
		check(travel.discovered(life).has(str(seed.location_id)),"actual mission destination revealed")
		check(int(life.economy.credits)==500 and life.total_minutes==before_minutes,"acceptance free, no elapsed time")
		check(int(event_counts.started)==before_events+1,"one event after successful save")
		check(web.execute(life,"accept_article",id,"",op).get("code","")=="already_completed","same request does not accept twice")
		check(web.execute(life,"accept_article",id).get("code","")=="mission_already_accepted","second operation cannot restart case")
		check(int(event_counts.started)==before_events+1,"duplicate emits no second event")
		accepted_events+=1
	check(accepted_events==30,"all thirty real investigations usable")
	print("INDEX EDITORIAL: %d checks, %d failures; %d/%d authored articles" % [checks,failures,Editorial.entries().size(),300])
	quit(1 if failures>0 else 0)
