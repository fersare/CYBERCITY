extends SceneTree

var checks := 0
var failures := 0
var shell: Control
var bootstrap: Node

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, title: String) -> void:
	checks+=1
	if not ok: failures+=1; printerr("FAIL ",title)

func frames(count := 3) -> void:
	for i in range(count): await process_frame

func fresh(seed_value := 1211) -> void:
	var life := LifeState.create_new(seed_value)
	life.player.character_name="Ren"
	life.player.appearance_id="ren"
	life.player.world.travel["current_location"]="loc_corpo_gate"
	life.crew.active=["crew_iris_vale","crew_sena_cho"]
	check(shell._saves.create_life(life).get("ok",false),"fresh isolated life")
	shell._bind_life_session(life)
	shell._game_entered=true
	shell._combat=null
	shell._combat_service.current=null
	shell._scene_encounter_context.clear()
	shell.set_process(false)

func click(button: Button, touch := false) -> void:
	check(is_instance_valid(button) and not button.disabled,"active input target")
	if not is_instance_valid(button) or button.disabled: return
	for pressed: bool in [true,false]:
		var event: InputEvent
		if touch:
			var e := InputEventScreenTouch.new()
			e.index=0; e.position=button.get_global_rect().get_center(); e.pressed=pressed
			event=e
		else:
			var e := InputEventMouseButton.new()
			e.button_index=MOUSE_BUTTON_LEFT; e.position=button.get_global_rect().get_center(); e.pressed=pressed
			event=e
		root.push_input(event,true)
	await frames()

func encounter() -> Control:
	var console: Control=shell._nexus_console
	check(console.get_script()==load("res://ui/combat_console.gd"),"new combat presentation mounted")
	console.intro_elapsed=2; console.stage.intro=2
	console.set_process(false); console.stage.set_process(false)
	console._refresh()
	return console

func swipe(console: Control, travel: Vector2, touch := false) -> void:
	var point: Vector2 = console.stage.get_global_rect().get_center()
	var end: Vector2 = point + travel * console.canvas.scale.x
	if touch:
		var press := InputEventScreenTouch.new()
		press.index=0; press.pressed=true; press.position=point
		root.push_input(press,true)
		var drag := InputEventScreenDrag.new()
		drag.index=0; drag.position=end; drag.relative=end-point
		root.push_input(drag,true)
		var release := InputEventScreenTouch.new()
		release.index=0; release.position=end
		root.push_input(release,true)
	else:
		var press := InputEventMouseButton.new()
		press.button_index=MOUSE_BUTTON_LEFT; press.pressed=true; press.position=point
		root.push_input(press,true)
		var drag := InputEventMouseMotion.new()
		drag.position=end; drag.relative=end-point; drag.button_mask=MOUSE_BUTTON_MASK_LEFT
		root.push_input(drag,true)
		var release := InputEventMouseButton.new()
		release.button_index=MOUSE_BUTTON_LEFT; release.position=end
		root.push_input(release,true)
	await frames()

func finish(console: Control, outcome := "retreated") -> void:
	if outcome=="retreated": shell._combat.retreat()
	else:
		for actor: CombatActorState in shell._combat.actors.values():
			if actor.team==("enemy" if outcome=="victory" else "player"):
				actor.hp=0; shell._combat._defeat_or_down(actor)
		shell._combat.step()
	console.stage._consume_events()
	console._process(2)
	check(shell._combat_result_committed,"result saved before leaving")

func _run() -> void:
	bootstrap=load("res://core/bootstrap/bootstrap.tscn").instantiate()
	root.add_child(bootstrap)
	await frames(15)
	shell=bootstrap.get_node("CyberCityPhase0")
	check(shell._saves.base_root.begins_with("user://test_runs/"),"test cannot use production save root")
	var graph := ExplorationSceneGraph.new(shell._player_data,shell._action_time)
	for location_id: String in shell._player_data.locations():
		var local_graph := graph.graph(location_id)
		check(local_graph.get("nodes",{}).size()>=4,"distinct connected views "+location_id)
		check(CombatArtLibrary.new().assets.has("arena_"+location_id),"matching arena "+location_id)
	for dimensions: Vector2i in [Vector2i(720,1280),Vector2i(540,960)]:
		root.size=dimensions; root.content_scale_size=Vector2i(720,1280)
		fresh()
		shell._theme_palette.reduced_motion=true
		shell._theme_palette.flash_intensity=0.0
		shell._theme_palette.screen_shake=0.0
		shell._theme_palette.glitch_intensity=0.0
		shell._show_field(); await frames()
		check(shell._nexus_console.get_script()==load("res://ui/exploration_console.gd"),"new exploration mounted")
		var minutes: int=shell._life.total_minutes
		await click(shell._nexus_console.targets["move:primary"],true)
		await create_timer(.22).timeout
		check(graph.current_node(shell._life,"loc_corpo_gate")=="primary","touch walks to adjacent view")
		check(shell._life.total_minutes==minutes+1,"walk advances actual world clock")
		shell._saves.inject_failure_once("before_temporary_write")
		shell._on_scene_exploration_action("move","focus"); await frames()
		check(graph.current_node(shell._life,"loc_corpo_gate")=="primary","failed save preserves node")
		check(shell._life.total_minutes==minutes+1,"failed move preserves time")
		shell._on_scene_exploration_action("move","focus"); await frames()
		check(graph.current_node(shell._life,"loc_corpo_gate")=="focus","focus persists successfully")
		await create_timer(.22).timeout
		await click(shell._nexus_console.targets["combat:loc_corpo_gate"],true)
		var console := encounter(); await frames()
		check(not shell._transition_director._overlay.visible,"old Nexus overlay cannot cover arena")
		var tick: int=shell._combat.current_tick
		await click(console.controls.pause,true)
		shell._combat.advance_ticks(200)
		check(shell._combat.paused and shell._combat.current_tick==tick,"touch pause freezes simulation")
		await click(console.controls.resume,true)
		check(not shell._combat.paused,"touch resumes combat")
		var key := InputEventKey.new(); key.keycode=KEY_ESCAPE; key.pressed=true
		root.push_input(key,true); await frames()
		check(shell._combat.paused and shell._current_view==&"combat","Escape pauses instead of bypassing the encounter")
		await click(console.controls.resume,true)
		await click(console.controls["actor:squad_0"],true)
		check(shell._combat.controlled_actor_id=="squad_0","touch selects real crew actor")
		await swipe(console,Vector2(0,-90))
		shell._combat.step()
		check(shell._combat.actor("squad_0").action_id.begins_with("scene_crew_attack"),"gun crew uses its real attack at medium range")
		shell._combat.advance_ticks(120)
		console._refresh()
		await swipe(console,Vector2(0,90),true)
		shell._combat.step()
		check(shell._combat.actor("squad_0").state=="dodge","shell routes downward touch drag to real dodge")
		shell._combat.advance_ticks(50)
		await swipe(console,Vector2(-90,0),true)
		shell._combat.step()
		check(shell._combat.actor("squad_0").state=="parry","shell routes leftward touch drag to real parry")
		shell._combat.advance_ticks(50)
		var hold_point: Vector2=console.stage.get_global_rect().get_center()
		var hold := InputEventScreenTouch.new(); hold.index=0; hold.position=hold_point; hold.pressed=true
		root.push_input(hold,true)
		console._process(.25); shell._combat.step()
		check(shell._combat.actor("squad_0").state=="block","shell hold covers controlled crew")
		hold=InputEventScreenTouch.new(); hold.index=0; hold.position=hold_point
		root.push_input(hold,true)
		check(shell._combat.actor("squad_0").state=="idle","shell touch release ends cover immediately")
		await click(console.controls.retreat,true)
		await click(console.controls.cancel_retreat,true)
		check(not shell._combat.paused and not shell._combat.resolved,"retreat cancellation restores playable combat")
		finish(console)
		await click(console.controls.leave,true)
		check(shell._current_view==&"field" and graph.current_node(shell._life,"loc_corpo_gate")=="focus","free encounter returns to exact scene node")
		check(shell._life.active_encounter==null,"retreat clears checkpoint")
		fresh(1212)
		shell._show_map("loc_corpo_gate"); await frames()
		check(shell._nexus_console.snapshot.on_site and not shell._nexus_console.snapshot.hostile.is_empty(),"map exposes on-site hostile interest")
		shell._on_map_action("interest","loc_corpo_gate:hostile")
		shell._on_map_action("combat","")
		console=encounter()
		check(shell._scene_encounter_context.source=="map_interest","map entry records its source")
		finish(console,"victory")
		await click(console.controls.leave)
		check(shell._current_view==&"map","map encounter returns to map")
		check(shell._nexus_console.snapshot.hostile.is_empty(),"cleared map marker disappears today")
		fresh(1213)
		var mission_id := ""
		for definition: Dictionary in MissionCatalog.build():
			if str(definition.location_id)=="loc_corpo_gate": mission_id=str(definition.mission_id); break
		check(not mission_id.is_empty(),"authored mission at combat location")
		shell._missions.unlock(shell._life,mission_id,shell._life.total_minutes)
		shell._missions.start(shell._life,mission_id)
		shell._save_life_snapshot()
		shell._show_missions(mission_id)
		shell._on_operation_action("combat",mission_id,0)
		console=encounter()
		check(shell._combat.actors.size()==5,"mission adds two genuine hostiles")
		var target_point: Vector2=console.stage.get_global_transform_with_canvas()*(console.stage._base("hostile_1")-Vector2(0,110))
		for pressed: bool in [true,false]:
			var touch := InputEventScreenTouch.new(); touch.index=0; touch.position=target_point; touch.pressed=pressed; root.push_input(touch,true)
		shell._combat.step()
		check(shell._combat.actor(shell._combat.controlled_actor_id).selected_target_id=="hostile_1","touch selects the second visible hostile")
		for actor: CombatActorState in shell._combat.actors.values():
			if actor.team=="enemy": actor.hp=0; shell._combat._defeat_or_down(actor)
		shell._combat.step()
		shell._saves.inject_failure_once("before_temporary_write")
		console._process(2)
		check(not shell._combat_result_committed and console.controls.has("retry"),"save failure keeps recovery control on result screen")
		check(not console.controls.has("leave"),"cannot abandon uncommitted result")
		await click(console.controls.retry,true)
		check(shell._combat_result_committed,"retry saves same result")
		await click(console.controls.leave,true)
		check(shell._current_view==&"missions" and shell._operation_selected==mission_id,"mission returns to its dossier")
		check(shell._missions.state_for(shell._life,mission_id).status=="active","victory does not fabricate mission completion")
		fresh(1214)
		shell._begin_scene_encounter("exploration","loc_corpo_gate")
		console=encounter()
		for actor: CombatActorState in shell._combat.actors.values():
			if actor.team=="player": actor.hp=0; actor.state="defeated"
		shell._combat.step(); console._process(2)
		check(shell._combat_result_committed and shell._combat.outcome=="defeat","defeat is committed")
		check(float(shell._life.metadata.combat_health)==.12,"defeat remains recoverable, not a soft lock")
		await click(console.controls.leave,true)
		check(shell._current_view==&"field","defeat has visible functional exit")
		shell._life.player.world.travel.current_location="loc_street_clinic"
		shell._life.economy.credits=2000
		shell._life.player.world.travel["exploration_nodes"]={"loc_street_clinic":{"node":"shop","visited":["approach","primary","focus","shop"]}}
		shell._save_life_snapshot(); shell._show_field(); await frames()
		var health: float=shell._life.metadata.combat_health
		var before: int=shell._life.total_minutes
		shell._saves.inject_failure_once("before_temporary_write")
		shell._location_vendor_service().execute(shell._life,"vendor_street_clinic","treatment",LocationVendorService.WOUND_CARE)
		check(float(shell._life.metadata.combat_health)==health and shell._life.total_minutes==before,"failed medical care rolls back wounds and clock")
		shell._location_vendor_service().execute(shell._life,"vendor_street_clinic","treatment",LocationVendorService.WOUND_CARE)
		check(is_equal_approx(float(shell._life.metadata.combat_health),minf(1,health+.5)),"physical medical care recovers actual health")
		shell._show_character()
		check(shell._nexus_console.snapshot.vitals[0][0]=="SALUD","profile exposes current health, not only maximum")
	print("COMBAT WORLD V3: ",checks," checks; ",failures," failures")
	bootstrap.queue_free(); await frames()
	quit(1 if failures else 0)
