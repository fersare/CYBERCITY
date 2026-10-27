extends SceneTree

const Stories = preload("res://living_city/internet_stories.gd")
var checks := 0
var failures := 0
var event_count := 0

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, message: String) -> void:
	checks+=1
	if not ok: failures+=1; printerr("FAIL "+message)

func _run() -> void:
	var data := LivingCityData.new(); var player_data := PlayerDataManager.new()
	check(data.load_all() and player_data.load_all(),"catalogs")
	var saves := SaveCoordinator.new("internet_stories","user://internet_stories")
	var clock := WorldClock.new(); var events := EventHub.new()
	events.event_published.connect(func(_name: StringName,_payload: Dictionary): event_count+=1)
	var travel := TravelService.new(player_data,EconomyService.new(),null,clock,saves,events,RandomService.new(2099))
	var internet := InternetService.new(data,player_data,saves,events,clock,travel)
	var operations := OperationsService.new(data,player_data,saves,events,clock,travel)
	check(Stories.CASES.size()==4,"four specific community stories")
	for id: String in Stories.CASES:
		var definition := Stories.entry(id)
		var mission := MissionService.new().definition(str(definition.mission))
		check(not mission.is_empty() and not player_data.location(str(mission.location_id)).is_empty(),id+" real playable mission and location")
		check(not data.vendor(str(definition.vendor)).is_empty(),"real beneficiary vendor")
		for stance: String in ["discreet","transparent"]:
			for outcome: String in ["public","protected","withdrawn"]:
				for settlement: String in (["accept"] if outcome=="withdrawn" else ["favor","fee"]):
					var life := LifeState.create_new(2099); life.economy["credits"]=5000
					WorldDirectorService.new(data).initialize(life)
					MarketService.new(data,player_data,InventoryService.new(player_data),EconomyService.new(),null).initialize(life)
					SocialService.new().initialize(life)
					check(saves.create_life(life).get("ok",false),"fixture")
					var initial_minutes := life.total_minutes
					var before := CanonicalJson.checksum(life.to_dict())
					check(internet.execute(life,"story_settle",id,"fee").code=="contact_required","cannot claim without contact")
					check(internet.execute(life,"story_reply",id,stance).code=="sources_required","two sources required")
					check(internet.execute(life,"story_read",id,"invented").code=="unknown_source","source must belong to case")
					check(CanonicalJson.checksum(life.to_dict())==before,"invalid inputs leave life intact")
					var receipt := LifeState.create_id()
					check(internet.execute(life,"story_read",id,str(definition.sources[0].id),receipt).get("ok",false),"first source")
					check(life.total_minutes==initial_minutes+5,"read consumes five minutes")
					check(internet.execute(life,"story_read",id,str(definition.sources[0].id),receipt).code=="already_completed","same request idempotent")
					check(internet.execute(life,"story_read",id,str(definition.sources[0].id)).code=="already_collected","new request cannot farm reading")
					check(internet.execute(life,"story_read",id,str(definition.sources[1].id)).get("ok",false),"contradicting source")
					check(MissionService.new().state_for(life,str(definition.mission)).is_empty(),"reading alone does not start an investigation")
					check(internet.execute(life,"story_reply",id,stance).get("ok",false),"chosen commitment")
					check(life.total_minutes==initial_minutes+20 and int(life.economy.credits)==5000,"dialogue takes time not money")
					check(Stories.relationship(life,str(definition.contact)).intel==1,"contact remembers actionable intel")
					check(not Stories.origin(life,str(definition.mission)).is_empty(),"origin points to correct thread")
					check(MissionService.new().state_for(life,str(definition.mission)).source_news_id=="ghostline:"+id,"actual alternative source")
					check(internet.execute(life,"story_reply",id,stance).code=="decision_recorded","cannot switch commitment to farm trust")
					check(internet.execute(life,"story_settle",id,"fee").code=="case_not_finished","no reward for an unresolved mission")
					check(internet.execute(life,"story_share",id).code=="verified_result_required","unverified result not publishable")
					var actual_state := MissionService.new().state_for(life,str(definition.mission))
					check(str(actual_state.status)=="available" and Dictionary(actual_state.get("evidence",{})).is_empty(),"online leads are not physical evidence")
					check(Array(life.social.posts).is_empty(),"private conversation never published")
					check(internet.execute(life,"favorite","nexus://internet/story?id="+id).get("ok",false),"story favorite validated and saved")
					check(operations.execute(life,str(definition.mission),"start",0).get("ok",false),"actual operation starts")
					life.player.world.travel["current_location"]="loc_neon_market" if str(mission.location_id)!="loc_neon_market" else "loc_corporate_plaza"
					check(operations.execute(life,str(definition.mission),"probe:lead_a",0).code=="wrong_location","cannot complete in a browser remotely")
					life.player.world.travel["current_location"]=str(mission.location_id); life.total_minutes=720; clock.reset(720)
					check(saves.save_life(life,life.revision).get("ok",false),"onsite fixture")
					if outcome=="withdrawn":
						check(operations.execute(life,str(definition.mission),"withdraw",0).get("ok",false),"withdrawal is real")
					else:
						check(operations.execute(life,str(definition.mission),"probe:lead_a",0).get("ok",false),"first physical evidence")
						check(operations.execute(life,str(definition.mission),"probe:lead_b",0).get("ok",false),"second physical evidence")
						check(operations.execute(life,str(definition.mission),"complication:shield",1).get("ok",false),"complication choice")
						check(operations.execute(life,str(definition.mission),"resolve:"+outcome,2).get("ok",false),"outcome commits")
					check(Array(life.notifications).filter(func(row): return str(row.get("dedupe_key",""))=="story_followup:"+id).size()==1,"one saved followup notification")
					var notif_count := life.notifications.size()
					Stories.reconcile(life,str(definition.mission))
					check(life.notifications.size()==notif_count,"notification reconciliation idempotent")
					var advice := AdvisorService.new(data,player_data,travel,WorldDirectorService.new(data),MarketService.new(data,player_data,InventoryService.new(player_data),EconomyService.new(),null)).recommendations(life,life.total_minutes)
					check(advice.any(func(row): return str(row.recommendation_id)=="story_followup_"+id),"NIA has the exact followup link")
					var cash := int(life.economy.credits)
					if outcome=="withdrawn":
						check(internet.execute(life,"story_settle",id,"fee").code=="no_result_reward","withdrawal has no fee")
						check(internet.execute(life,"story_settle",id,"favor").code=="no_result_reward","withdrawal has no favor")
					var initial_trust := int(Stories.relationship(life,str(definition.contact)).trust)
					check(internet.execute(life,"story_settle",id,settlement).get("ok",false),"followup settlement")
					var broke_promise := stance=="discreet" and outcome=="public"
					var expected_discount := (0.02 if broke_promise else 0.03) if settlement=="favor" else 0.0
					check(int(life.economy.credits)==cash+((150 if broke_promise else 250) if settlement=="fee" else 0),"real exact one-time honorarium affected by promise")
					var expected_trust := initial_trust+(0 if outcome=="withdrawn" else ((-2 if stance=="discreet" and outcome=="public" else 1)+(1 if settlement=="favor" else 0)))
					check(int(Stories.relationship(life,str(definition.contact)).trust)==expected_trust,"promise and outcome affect persistent relationship")
					check(HousingCatalog.vendor_discount(life,str(definition.vendor))==expected_discount,"fee and favor mutually exclusive and promise changes offer")
					var catalog := MarketService.new(data,player_data,InventoryService.new(player_data),EconomyService.new(),null).catalog(life,str(definition.vendor))
					check(catalog[0].neighborhood_discount==int(round(expected_discount*100)),"discount reaches the real catalog")
					before=CanonicalJson.checksum(life.to_dict())
					check(internet.execute(life,"story_settle",id,settlement).code=="decision_recorded","no repeat settlement")
					check(CanonicalJson.checksum(life.to_dict())==before,"repeat does not change cash or trust")
					if outcome=="public":
						check(Array(life.social.posts).any(func(row): return str(row.get("text","")).contains(str(mission.title))),"public reactions name the actual completed case")
						check(internet.execute(life,"story_share",id).get("ok",false),"explicit public verified result")
						check(internet.execute(life,"story_share",id).code=="already_shared","share cannot be repeated")
						var public_posts: Array=Array(life.social.posts).filter(func(row): return str(row.get("post_id",""))=="story:"+id)
						check(public_posts.size()==1 and not str(public_posts[0].body).contains(str(definition.name)),"no witness identity or home disclosure")
					else:
						check(Array(life.social.posts).is_empty(),"private progress, reserved result and withdrawal never broadcast")
						check(internet.execute(life,"story_share",id).code==("protected_result" if outcome=="protected" else "verified_result_required"),"reserved and failed results not publishable")
					var loaded := saves.load_life(life.life_id)
					check(loaded.get("ok",false) and CanonicalJson.checksum(loaded.life.to_dict())==CanonicalJson.checksum(life.to_dict()),"decisions reload exactly")
	# Save failures must not unlock cases, pay rewards, advance time, or emit events.
	for action: String in ["story_read","story_reply","story_settle","story_share"]:
		var life := LifeState.create_new(31337); life.economy["credits"]=1000
		check(saves.create_life(life).get("ok",false),"failure fixture")
		if action!="story_read":
			internet.execute(life,"story_read","walls","resident"); internet.execute(life,"story_read","walls","maintenance")
		if action in ["story_settle","story_share"]:
			internet.execute(life,"story_reply","walls","transparent")
			# Valid already-completed imported state; the full playable path is tested above.
			life.missions.states["mission_apartment_voices"]["status"]="completed"
			life.missions.states["mission_apartment_voices"]["outcome_id"]="public"
			check(saves.save_life(life,life.revision).get("ok",false),"completed import fixture")
		var stale := LifeState.from_dict(life.to_dict(),life.life_id,life.revision)
		check(saves.save_life(stale,stale.revision).get("ok",false),"stale live revision")
		var before := CanonicalJson.checksum(life.to_dict()); var initial_events := event_count
		var argument: String={"story_read":"resident","story_reply":"discreet","story_settle":"fee","story_share":""}[action]
		var receipt := LifeState.create_id()
		check(internet.execute(life,action,"walls",str(argument),receipt).code=="save_failed","failed write surfaced "+action)
		check(CanonicalJson.checksum(life.to_dict())==before and event_count==initial_events,"failed write fully rolled back "+action)
		life.revision=stale.revision
		check(internet.execute(life,action,"walls",str(argument),receipt).get("ok",false),"safe retry "+action)
		check(internet.execute(life,action,"walls",str(argument),receipt).code=="already_completed","same receipt no duplicate "+action)
	# Existing contacts and an already completed news-sourced mission are preserved.
	var life := LifeState.create_new(42)
	life.social["contacts"]={"mara_voss":{"status":"connected","intel":7,"custom_note":"preservar"}}
	MissionService.new().unlock(life,"mission_apartment_voices",0,"news_mission_apartment_voices")
	life.missions.states["mission_apartment_voices"]["status"]="completed"
	life.missions.states["mission_apartment_voices"]["outcome_id"]="protected"
	check(saves.create_life(life).get("ok",false),"legacy contact fixture")
	internet.execute(life,"story_read","walls","resident"); internet.execute(life,"story_read","walls","maintenance")
	check(internet.execute(life,"story_reply","walls","discreet").get("ok",false),"completed mission remains completed")
	check(life.missions.states["mission_apartment_voices"].status=="completed" and Stories.relationship(life,"mara_voss").custom_note=="preservar","legacy source and custom fields preserved")
	check(Stories.state(life,"walls").get("notified",false),"already-completed case also has followup")
	check(internet.execute(life,"story_settle","walls","favor").get("ok",false),"completed legacy case followup")
	var web := internet.memory(life); web["homes"]={"prop_cheap_room":{"job_approach":"repair"}}; life.metadata["internet_v3"]=web
	check(HousingCatalog.vendor_discount(life,"vendor_neon_market")==0.05,"social and housing favors never stack")
	var checksum := CanonicalJson.checksum(life.to_dict())
	var snap := internet.snapshot(life)
	check(snap.stories.size()==4 and CanonicalJson.checksum(life.to_dict())==checksum,"snapshots pure and complete")
	print("INTERNET STORIES: %d checks, %d failures" % [checks,failures])
	quit(1 if failures>0 else 0)
