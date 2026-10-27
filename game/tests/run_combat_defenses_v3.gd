extends SceneTree

var checks := 0
var failures := 0
var base: CombatDataManager
var pd: PlayerDataManager
var city: LivingCityData

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, title: String) -> void:
	checks+=1
	if not ok: failures+=1; printerr("FAIL ",title)

func fixture() -> CombatSimulator:
	var life := LifeState.create_new(718)
	life.player.world.travel["current_location"]="loc_corpo_gate"
	life.crew.active=["crew_dax_mercer","crew_lia_morrow"]
	return SceneEncounterBuilder.new().configure(CombatEncounterService.new(base),life,{"source":"exploration","location_id":"loc_corpo_gate"},pd,city).simulator

func events(sim: CombatSimulator, event_name: String) -> int:
	return sim.event_log.filter(func(e: Dictionary) -> bool: return e.event==event_name).size()

func _run() -> void:
	base=CombatDataManager.new(); check(base.load_all(),"catalog")
	pd=PlayerDataManager.new(); check(pd.load_all(),"player catalog")
	city=LivingCityData.new(); check(city.load_all(),"city catalog")
	for defense: String in ["parry","dodge","block_start"]:
		var sim := fixture()
		var enemy := sim.actor("hostile_0")
		var attack := sim.data.action(enemy.action_ids[0])
		var player := sim.actor("player")
		var hp := player.hp
		sim.submit_command(enemy.actor_id,"attack","player",{"action_id":attack.action_id})
		sim.advance_ticks(int(attack.startup_ticks)-(20 if defense=="dodge" else 12))
		sim.submit_command("player",defense,"hostile_0")
		sim.advance_ticks(26)
		if defense=="block_start":
			check(events(sim,"blocked_hit")==1,"guard reduces one real contact")
			check(hp-player.hp<int(attack.base_damage),"guard reduces HP loss")
		else:
			check(player.hp==hp,"timed "+defense+" avoids real damage")
			check(events(sim,"perfect_parry" if defense=="parry" else "perfect_dodge")==1,"perfect "+defense+" has one event")
			check(player.counter_window_ticks>0,"perfect defense opens counter window")
		if defense=="parry":
			sim.advance_ticks(35)
			check(sim.data.action("training_counter").range_ids.has("mid"),"counter supports ranged actors")
			player.range_id="mid"
			sim.submit_command("player","attack","hostile_0",{"action_id":"training_counter"})
			sim.advance_ticks(64)
			check(enemy.hp<enemy.max_hp,"counter damages actual hostile")
	var sim := fixture()
	var player := sim.actor("player")
	var hostile := sim.actor("hostile_0")
	var before := player.hp
	sim.submit_command("player","block_start")
	sim.submit_command("hostile_0","attack","player",{"action_id":hostile.action_ids[1]})
	sim.advance_ticks(216)
	check(events(sim,"blocked_hit")==0 and player.hp<before,"red telegraph cannot be blocked")
	sim=fixture(); player=sim.actor("player")
	var ally := sim.actor("squad_0")
	ally.hp=0; sim._defeat_or_down(ally)
	check(ally.state=="downed" and not sim.resolved,"teammate can be downed while allies survive")
	sim.submit_command("player","revive","squad_0")
	sim.advance_ticks(179)
	check(ally.hp==0,"revive has interruptible preparation, not instant resurrection")
	sim.advance_ticks(5)
	check(ally.hp>0 and ally.state=="idle","revive returns teammate to real simulation")
	check(events(sim,"actor_revived")==1,"revive single contact")
	sim=fixture(); player=sim.actor("player")
	player.range_id="far"
	sim.submit_command("player","attack","hostile_0"); sim.step()
	check(events(sim,"action_rejected")==1 and sim.actor("hostile_0").hp==sim.actor("hostile_0").max_hp,"melee out of range cannot damage")
	for distance: String in ["close","mid","far"]:
		sim=fixture(); player=sim.actor("player"); player.range_id=distance
		sim.submit_command("player","attack","hostile_0",{"action_id":CombatTempoProfile.SPECIAL_ID})
		sim.advance_ticks(101)
		check(sim.actor("hostile_0").hp<sim.actor("hostile_0").max_hp,"interference supports "+distance)
	sim=fixture(); player=sim.actor("player")
	player.focus=100
	sim.submit_command("player","attack","hostile_0",{"action_id":"scene_ultimate"}); sim.step()
	check(player.focus==0,"ultimate pays its complete charge")
	sim.advance_ticks(101)
	check(sim.actor("hostile_0").hp<sim.actor("hostile_0").max_hp,"ultimate delivers real damage")
	sim=fixture(); player=sim.actor("player"); player.hp=30
	sim.controlled_actor_id="player"
	sim.current_tick=0
	sim.queue_companion_commands(); sim.step()
	check(sim.actor("squad_1").action_id=="scene_skill_medic","support AI prioritizes an injured teammate")
	sim.advance_ticks(102)
	check(player.hp>30,"automatic support delivers healing, not cosmetic activity")
	sim=fixture(); player=sim.actor("player")
	var armor := player.armor
	sim.submit_command("squad_0","heal","",{"action_id":"scene_skill_vanguard"})
	sim.advance_ticks(102)
	check(player.guard_bonus>0 and player.armor>armor,"guardian grants a real temporary barrier")
	sim.advance_ticks(480)
	check(is_equal_approx(player.armor,armor) and player.guard_bonus==0,"temporary barrier expires without cumulative armor exploit")
	sim=fixture()
	for actor: CombatActorState in sim.actors.values():
		if actor.team=="player":
			actor.hp=0; actor.state="defeated"
	sim.step()
	check(sim.resolved and sim.outcome=="defeat","full crew defeat resolves once")
	check(not sim.submit_command("player","attack","hostile_0").get("ok",false),"resolved encounter refuses further commands")
	print("COMBAT DEFENSES V3: ",checks," checks; ",failures," failures")
	quit(1 if failures else 0)
