extends SceneTree

var failures := 0
var checks := 0
func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, name: String) -> void:
	checks += 1
	if not ok: failures += 1; printerr("FAIL ",name)

func _run() -> void:
	var data := CombatDataManager.new()
	check(data.load_all(),"combat catalog")
	var pd := PlayerDataManager.new()
	check(pd.load_all(),"world catalog")
	var city := LivingCityData.new()
	check(city.load_all(),"living city catalog")
	var art := CombatArtLibrary.new()
	check(art.assets.size()==454,"full art registry")
	check(art.validate_files().is_empty(),"all registered files exist")
	for sound: String in ["combat_attack","combat_rifle","combat_melee","combat_neural","combat_reload","combat_heal","combat_hit","combat_parry"]:
		var audio: AudioStreamWAV=preload("res://combat/combat_audio.gd").stream(sound)
		check(audio.mix_rate==22050 and audio.data.size()>4000,"valid combat audio "+sound)
	check(not art.usable_enemy("corporate_01"),"rejected art excluded")
	var life := LifeState.create_new(9123)
	life.player.character_name = "Ren"
	life.player.appearance_id = "ren"
	life.player.world.travel["current_location"] = "loc_corpo_gate"
	life.crew.active = ["crew_iris_vale","crew_sena_cho"]
	var saves := SaveCoordinator.new("combat_v3","user://test_runs/combat_scene_"+str(Time.get_ticks_usec()))
	var created := saves.create_life(life)
	if not created.get("ok",false): printerr(created)
	check(created.get("ok",false),"isolated life created")
	var weapon := WeaponService.new(pd)
	var service := CombatEncounterService.new(data,ProgressionService.new(pd),saves,null,null,null,GearService.new(pd,weapon))
	var context := ExplorationSceneGraph.new(pd).encounter_context(life,"map_interest","loc_corpo_gate")
	check(context.get("ok",false),"map hostile context")
	check(not ExplorationSceneGraph.new(pd).encounter_context(life,"map_interest","loc_port_customs").get("ok",false),"no remote combat teleport")
	var started := service.start_scene_encounter(life,context.context,pd,city)
	check(started.get("ok",false),"scene encounter starts")
	if not started.get("ok",false): printerr(started)
	if not started.get("ok",false): quit(1); return
	var sim: CombatSimulator = started.simulator
	check(sim.actors.size()==4,"protagonist two crew and hostile")
	check(sim.data.action("training_enemy_jab").startup_ticks==CombatTempoProfile.ENEMY_STARTUP,"readable responsive enemy startup")
	check(data.action("training_enemy_jab").startup_ticks<144,"legacy deterministic fixtures untouched")
	sim.submit_command("player","attack","hostile_0")
	sim.advance_ticks(65)
	check(sim.actor("hostile_0").hp<sim.actor("hostile_0").max_hp,"attack produces real damage")
	check(sim.actor("player").focus>0,"combat charges ultimate")
	sim.set_paused(true)
	var tick := sim.current_tick
	sim.advance_ticks(100)
	check(sim.current_tick==tick,"pause freezes simulation")
	check(not sim.submit_command("player","attack","hostile_0").get("ok",false),"paused command rejected")
	sim.set_paused(false)
	var console := preload("res://ui/combat_console.gd").new()
	console.setup(sim,service.scene_presentation,{"primary":Color("20d5eb"),"reduced_motion":true,"screen_shake":0.0,"flash_intensity":0.0,"glitch_intensity":0.0})
	root.add_child(console)
	for i in range(4): await process_frame
	check(console.controls.has("skill") and console.controls.has("ultimate") and console.controls.has("reload") and console.controls.has("revive"),"remaining combat buttons mounted")
	check(not console.controls.has("attack") and not console.controls.has("guard") and not console.controls.has("dodge") and not console.controls.has("parry"),"basic actions use arena gestures, not duplicate buttons")
	check(console.stage.identities.size()==4,"cast mounted in arena")
	console._act("actor:squad_0")
	console.intro_elapsed=2
	console._act("actor:squad_0")
	check(sim.controlled_actor_id=="squad_0","crew control switch")
	console.queue_free()
	for i in range(2): await process_frame
	for actor: CombatActorState in sim.actors.values():
		if actor.team=="enemy": actor.hp=0; actor.state="defeated"
	sim.step()
	check(sim.resolved and sim.outcome=="victory","real victory resolution")
	var before := int(life.economy.credits)
	var result := service.commit_result(life)
	check(result.get("ok",false),"victory persisted")
	check(int(life.economy.credits)>before,"credits actually awarded")
	var after := int(life.economy.credits)
	check(service.commit_result(life).get("code","")=="already_applied","result retry idempotent")
	check(int(life.economy.credits)==after,"no duplicate credits")
	check(ExplorationSceneGraph.new(pd).snapshot(life,"loc_corpo_gate").hostile.is_empty(),"cleared interest not refarmable today")
	var loaded: Dictionary = saves.load_life(life.life_id)
	check(loaded.get("ok",false) and int(loaded.life.economy.credits)==after,"save/load rewards")
	_test_transactions(pd,city,data)
	_test_profiles(pd,city,data)
	print("COMBAT V3: ",checks," checks; ",failures," failures")
	quit(failures)

func _test_transactions(pd: PlayerDataManager, city: LivingCityData, data: CombatDataManager) -> void:
	var life := LifeState.create_new(5501)
	life.player.world.travel["current_location"] = "loc_port_customs"
	var saves := SaveCoordinator.new("transactions","user://test_runs/combat_transactions_"+str(Time.get_ticks_usec()))
	var weapon := WeaponService.new(pd)
	var inventory := InventoryService.new(pd)
	var weapon_id := str(weapon.create_instance(life.player,"w_kestrel_p9").get("instance_id",""))
	inventory.equip(life.player,weapon_id,"weapon")
	life.player.loadout.weapon["ammo_loaded"] = 2
	inventory.add_item(life.player,"ammo_pistol",10)
	check(saves.create_life(life).get("ok",false),"armed life saved")
	var service := CombatEncounterService.new(data,ProgressionService.new(pd),saves,null,null,null,GearService.new(pd,weapon))
	var context := ExplorationSceneGraph.new(pd).encounter_context(life,"exploration","loc_port_customs")
	saves.inject_failure_once("before_temporary_write")
	check(not service.start_scene_encounter(life,context.context,pd,city).get("ok",false),"checkpoint save failure")
	check(life.active_encounter==null and service.current==null,"no encounter on failed start")
	var begun := service.start_scene_encounter(life,context.context,pd,city)
	check(begun.get("ok",false),"retry starts once")
	check(not service.start_scene_encounter(life,context.context,pd,city).get("ok",false),"double entry rejected")
	var sim: CombatSimulator = service.current
	var player := sim.actor("player")
	check(service.scene_presentation.identities.player.family=="pistol","actual weapon family selected")
	sim.submit_command("player","attack","hostile_0")
	sim.advance_ticks(130)
	check(player.ammo_remaining==1,"shot consumes one cartridge")
	check(player.ammo_reserve==10,"shot does not consume reserve")
	sim.submit_command("player","reload","",{"action_id":"scene_reload"})
	sim.advance_ticks(120)
	check(player.ammo_remaining==11 and player.ammo_reserve==0,"reload transfers finite reserve")
	check(int(life.player.loadout.weapon.ammo_loaded)==2,"presentation does not mutate life before commit")
	player.focus=100
	player.stamina=0
	sim.submit_command("player","attack","hostile_0",{"action_id":"scene_ultimate"})
	sim.step()
	check(player.focus==100,"rejected ultimate preserves charge")
	player.hp=player.max_hp/2
	sim.retreat()
	saves.inject_failure_once("before_temporary_write")
	check(not service.commit_result(life).get("ok",false),"result save failure")
	check(int(life.player.loadout.weapon.ammo_loaded)==2,"failed save rolls back magazine")
	check(float(life.metadata.get("combat_health",1.0))==1.0,"failed save rolls back wounds")
	check(life.active_encounter is Dictionary,"failed save retains retry checkpoint")
	check(service.commit_result(life).get("ok",false),"retry result after save failure")
	check(int(life.player.loadout.weapon.ammo_loaded)==11,"reload persisted exactly once")
	var reserve := 0
	for item: Dictionary in life.player.inventory:
		if str(item.get("definition_id",""))=="ammo_pistol": reserve+=int(item.quantity)
	check(reserve==0,"reserve consumed in real inventory")
	check(int(life.economy.credits)==0,"retreat grants no victory reward")
	check(not ExplorationSceneGraph.new(pd).snapshot(life,"loc_port_customs").hostile.is_empty(),"retreat does not clear hostile point")
	var restored: Dictionary = saves.load_life(life.life_id)
	check(restored.get("ok",false) and float(restored.life.metadata.combat_health)<1,"wounds survive save/load")
	var mission := MissionService.new()
	var chosen := ""
	for definition: Dictionary in MissionCatalog.build():
		if str(definition.location_id)=="loc_corpo_gate": chosen=definition.mission_id; break
	check(not chosen.is_empty(),"mission linked to hostile location exists")
	mission.unlock(life,chosen,life.total_minutes)
	life.player.world.travel["current_location"]="loc_corpo_gate"
	life.missions.states[chosen]["status"]="active"
	var checked := ExplorationSceneGraph.new(pd).encounter_context(life,"mission","loc_corpo_gate",chosen)
	check(checked.get("ok",false) and checked.context.return_view=="missions","mission encounter retains return dossier")
	service.start_scene_encounter(life,checked.context,pd,city)
	sim=service.current
	for actor: CombatActorState in sim.actors.values():
		if actor.team=="enemy": actor.hp=0; actor.state="defeated"
	sim.step()
	var before := life.missions.duplicate(true)
	saves.inject_failure_once("before_temporary_write")
	check(not service.commit_result(life).get("ok",false),"mission result save failure")
	check(life.missions==before,"failure rolls back mission evidence")
	check(service.commit_result(life).get("ok",false),"mission result committed")
	check(str(life.missions.states[chosen].status)=="active","combat never silently completes a mission")
	check(life.missions.states[chosen].evidence.has("lead_b"),"combat opens a genuine investigation lead")
	check(int(life.reputation.heat)==2,"violent investigation has exposure consequence")
	check(not ExplorationSceneGraph.new(pd).encounter_context(life,"mission","loc_corpo_gate",chosen).get("ok",false),"mission encounter cannot be refarmed")

func _test_profiles(pd: PlayerDataManager, city: LivingCityData, data: CombatDataManager) -> void:
	var service := CombatEncounterService.new(data)
	var life := LifeState.create_new(998)
	for group: String in ["corporate","ccpd_cero","deadline_mercenaries","drones_robots","industrial","iron_serpents","neural_anomalies","port","red_veil","transhuman_networks"]:
		var built := SceneEncounterBuilder.new().configure(service,life,{"source":"exploration","location_id":"loc_corpo_gate","enemy_group":group},pd,city)
		check(built.get("ok",false),"complete usable roster for "+group)
		if built.get("ok",false):
			check(built.identities.hostile_0.entity.begins_with(group),"correct faction art for "+group)
	for character: Dictionary in city.all("characters"):
		life.crew.active = [str(character.character_id)]
		var built := SceneEncounterBuilder.new().configure(service,life,{"source":"exploration","location_id":"loc_corpo_gate"},pd,city)
		var actor: CombatActorState = built.simulator.actor("squad_0")
		check(actor != null and built.identities.squad_0.entity==str(character.character_id),"crew identity "+str(character.character_id))
		actor.stamina=120
		built.simulator.actor("player").hp=50
		var skill := str(built.identities.squad_0.skill_id)
		var action: Dictionary = built.simulator.data.action(skill)
		built.simulator.submit_command("squad_0",str(action.kind),"hostile_0",{"action_id":skill})
		built.simulator.advance_ticks(105)
		check(int(actor.cooldowns.get(skill,0))>0,"real skill cooldown "+str(character.character_id))
		if str(action.kind)=="heal": check(built.simulator.actor("player").hp>50,"support heals teammate "+str(character.character_id))
	for family: String in ["unarmed","pistol","rifle","shotgun","blade","blunt"]:
		for appearance: String in ["ren","dante","noa","axel","yuna","mara","lyra","zuri"]:
			check(CombatArtLibrary.new().assets.has("protagonist_"+appearance+"_"+family),"weapon animation "+appearance+" "+family)
