extends SceneTree

var checks := 0
var failures := 0
var event_count := 0

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, message: String) -> void:
	checks+=1
	if not ok: failures+=1; printerr("FAIL "+message)

func _run() -> void:
	var data := LivingCityData.new()
	var player_data := PlayerDataManager.new()
	check(data.load_all(),"living catalog")
	check(player_data.load_all(),"player catalog")
	check(MissionInteractionCatalog.LEADS.size()==30,"exactly thirty bespoke lead pairs")
	var missions := MissionService.new()
	var clock := WorldClock.new()
	var saves := SaveCoordinator.new("operations_test","user://operations_test")
	var events := EventHub.new()
	events.event_published.connect(func(_event: StringName,_payload: Dictionary): event_count+=1)
	var travel := TravelService.new(player_data,EconomyService.new(),null,clock,saves,events,RandomService.new(2099))
	var operations := OperationsService.new(data,player_data,saves,events,clock,travel)
	var index := 0
	for definition: Dictionary in MissionCatalog.build():
		var id := str(definition.mission_id)
		check(ResourceLoader.exists(player_data.location_view_path(str(definition.location_id),"focus")),id+" actual location art exists")
		var life := LifeState.create_new(2099+index)
		life.reputation["heat"]=100 if index==0 else (40 if index==1 else 0)
		for hour in range(24):
			if travel.is_open(str(definition.location_id),hour*60) and travel.is_open(str(definition.location_id),hour*60+55): life.total_minutes=hour*60; break
		clock.reset(life.total_minutes)
		missions.unlock(life,id,life.total_minutes,str(definition.source_news_id))
		life.player.world.travel["current_location"]="loc_corporate_plaza" if str(definition.location_id)!="loc_corporate_plaza" else "loc_neon_market"
		check(saves.create_life(life).get("ok",false),id+" fixture saved")
		var reference_player := life.player
		check(not operations.execute(life,id,"resolve:public").get("ok",false),id+" cannot resolve before starting")
		var started := operations.execute(life,id,"start",0)
		check(started.get("ok",false),id+" starts "+str(started))
		if not started.get("ok",false): quit(1); return
		check(travel.discovered(life).has(str(definition.location_id)),id+" known destination")
		var original := life.to_dict()
		check(operations.execute(life,id,"probe:lead_a",0).get("code","")=="wrong_location",id+" remote action rejected")
		check(life.to_dict()==original,id+" remote rejection leaves life intact")
		life.player.world.travel["current_location"]=str(definition.location_id)
		check(saves.save_life(life,life.revision).get("ok",false),id+" arrival fixture saved")
		check(operations.execute(life,id,"probe:lead_a",0).get("ok",false),id+" first specific clue")
		var before_repeat := life.to_dict()
		check(not operations.execute(life,id,"probe:lead_a",0).get("ok",false),id+" duplicate clue rejected")
		check(life.to_dict()==before_repeat,id+" duplicate does not advance time")
		check(not operations.execute(life,id,"complication:verify",0).get("ok",false),id+" complication locked until both clues")
		check(operations.execute(life,id,"probe:lead_b",0).get("ok",false),id+" second clue unlocks complication")
		check(missions.state_for(life,id).stage_index==1,id+" stage one")
		if index%2==0: check(operations.execute(life,id,"optional",1).get("ok",false),id+" optional")
		check(operations.execute(life,id,"complication:"+("verify" if index%2==0 else "shield"),1).get("ok",false),id+" complication choice")
		check(not operations.execute(life,id,"resolve:public",1).get("ok",false),id+" stale stage rejected")
		var before_resolve := life.to_dict()
		var before_events := event_count
		if index==0:
			saves.inject_failure_once("after_backup_rotation")
			check(operations.execute(life,id,"resolve:public",2).get("code","")=="save_failed","injected save failure")
			check(life.to_dict()==before_resolve,"full rollback: state, rewards, world, social, time")
			check(event_count==before_events,"no event on save failure")
			var disk: LifeState=saves.load_life(life.life_id).life
			check(CanonicalJson.checksum(disk.to_dict())==CanonicalJson.checksum(before_resolve),"disk retains pre-transaction life")
		var outcome := "public" if index%2==0 else "protected"
		check(operations.execute(life,id,"resolve:"+outcome,2).get("ok",false),id+" resolved")
		var expected_reward := int(definition.reward_credits)+(int(definition.optional.reward_credits) if index%2==0 else 0)
		check(int(life.economy.credits)==expected_reward,id+" exact reward")
		var raw_heat := 2 if index%2==0 else -2
		var old_heat := int(before_resolve.reputation.heat)
		check(int(life.reputation.heat)==clampi(old_heat+raw_heat,0,100),id+" actual Heat clamped")
		check(int(life.missions.states[id].heat_delta)==int(life.reputation.heat)-old_heat,id+" recorded Heat is the actual change")
		check(life.player==reference_player,id+" player identity preserved")
		check(str(life.missions.tracked_id)=="",id+" tracking cleared on completion")
		check(life.social.posts.size()>0 and life.notifications.size()>0,id+" social and notification effects")
		check(Array(life.metadata.get("operation_chronicle",[])).size()==1,id+" chronicle")
		var after_resolve := life.to_dict()
		check(not operations.execute(life,id,"resolve:"+outcome,3).get("ok",false),id+" second payout rejected")
		check(life.to_dict()==after_resolve,id+" second payout cannot mutate")
		var loaded: LifeState=saves.load_life(life.life_id).life
		check(CanonicalJson.checksum(loaded.to_dict())==CanonicalJson.checksum(after_resolve),id+" restore all fields")
		check(not missions.track(life,id).get("ok",false),id+" cannot track terminal mission")
		check(not missions.resolve(life,id,outcome).get("ok",false),id+" low level replay rejected")
		index+=1
	var id := "mission_missing_courier"
	var withdrawn := LifeState.create_new(818)
	missions.unlock(withdrawn,id,withdrawn.total_minutes)
	withdrawn.player.world.travel["current_location"]="loc_neon_market"
	saves.create_life(withdrawn)
	operations.execute(withdrawn,id,"start")
	check(operations.execute(withdrawn,id,"withdraw",0).get("ok",false),"explicit withdrawal")
	check(withdrawn.economy.credits==0 and withdrawn.missions.states[id].status=="failed","withdrawal archives without rewards")
	check(not operations.execute(withdrawn,id,"start").get("ok",false),"withdrawn case cannot restart")
	var absent := LifeState.create_new(119)
	saves.create_life(absent)
	check(not operations.execute(absent,id,"start").get("ok",false),"cannot expose undiscovered mission")
	# Failure while starting must not discover a hidden destination or publish.
	var closed := LifeState.create_new(120)
	missions.unlock(closed,"mission_archive_blackout",closed.total_minutes)
	saves.create_life(closed)
	var before_closed := closed.to_dict()
	saves.inject_failure_once("after_backup_rotation")
	check(not operations.execute(closed,"mission_archive_blackout","start").get("ok",false),"failed start")
	check(closed.to_dict()==before_closed,"failed start restores discovery and tracking")
	# Closed locations and unknown actions must not consume time, discover, or pay.
	var tested_closed := false
	for definition: Dictionary in MissionCatalog.build():
		if tested_closed: break
		for hour in range(24):
			if travel.is_open(str(definition.location_id),hour*60): continue
			var site := LifeState.create_new(125)
			site.total_minutes=hour*60
			site.player.world.travel["current_location"]=definition.location_id
			missions.unlock(site,str(definition.mission_id),site.total_minutes)
			saves.create_life(site)
			operations.execute(site,str(definition.mission_id),"start")
			var untouched := site.to_dict()
			check(operations.execute(site,str(definition.mission_id),"probe:lead_a").get("code","")=="location_closed","closed location rejects investigation")
			check(site.to_dict()==untouched,"closed location does not consume time or progress")
			tested_closed=true; break
	check(tested_closed,"closed-hours scenario exists")
	var invalid := LifeState.create_new(126)
	invalid.player.world.travel["current_location"]="loc_neon_market"
	missions.unlock(invalid,id,invalid.total_minutes)
	saves.create_life(invalid); operations.execute(invalid,id,"start")
	var untouched := invalid.to_dict()
	check(operations.execute(invalid,id,"probe:invented").get("code","")=="unknown_action","unknown action rejected")
	check(invalid.to_dict()==untouched,"unknown action cannot change world")
	print("OPERATIONS SERVICE: checks=",checks," failures=",failures)
	quit(1 if failures else 0)
