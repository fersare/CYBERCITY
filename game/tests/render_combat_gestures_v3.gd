extends SceneTree

var output: String

func _initialize() -> void:
	call_deferred("_run")

func frames(count := 3) -> void:
	for i in range(count): await process_frame

func capture(name: String) -> void:
	await frames()
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(output+"/"+name+".png")
	print("CAPTURE ",name)

func touch(pressed: bool, point: Vector2) -> void:
	var event := InputEventScreenTouch.new()
	event.index=0; event.position=point; event.pressed=pressed
	root.push_input(event,true)

func _run() -> void:
	output=ProjectSettings.globalize_path("res://../design/combat_gestures_review_v3")
	DirAccess.make_dir_recursive_absolute(output)
	var bootstrap: Node=load("res://core/bootstrap/bootstrap.tscn").instantiate()
	root.add_child(bootstrap)
	await frames(15)
	var shell=bootstrap.get_node("CyberCityPhase0")
	shell.set_process(false); shell._game_entered=true
	for dimensions: Vector2i in [Vector2i(720,1280),Vector2i(540,960)]:
		root.size=dimensions; root.content_scale_size=Vector2i(720,1280)
		var life := LifeState.create_new(14801)
		life.player.character_name="Ren"; life.player.appearance_id="ren"
		life.player.world.travel["current_location"]="loc_corpo_gate"
		life.crew.active=["crew_iris_vale","crew_sena_cho"]
		var created: Dictionary=shell._saves.create_life(life)
		if not created.get("ok",false): printerr("CAPTURE LIFE: ",created); quit(1); return
		shell._bind_life_session(life)
		shell._combat=null; shell._combat_service.current=null; shell._scene_encounter_context.clear()
		shell._theme_palette.reduced_motion=false; shell._theme_palette.screen_shake=0.0
		shell._begin_scene_encounter("exploration","loc_corpo_gate")
		if shell._nexus_console.get_script()!=load("res://ui/combat_console.gd"):
			printerr("CAPTURE START FAILURE: ",shell._field_scene_message)
			printerr("CAPTURE CONTEXT: ",ExplorationSceneGraph.new(shell._player_data).encounter_context(shell._life,"exploration","loc_corpo_gate"))
			printerr("CAPTURE CAST: ",SceneEncounterBuilder.new().configure(shell._combat_service,shell._life,{"source":"exploration","location_id":"loc_corpo_gate"},shell._player_data,shell._living_data).get("code","ok"))
			printerr("CAPTURE SERVICE: ",shell._combat_service.start_scene_encounter(shell._life,ExplorationSceneGraph.new(shell._player_data).encounter_context(shell._life,"exploration","loc_corpo_gate").context,shell._player_data,shell._living_data).get("code","ok"))
			quit(1); return
		await frames()
		var console: Control=shell._nexus_console
		console.set_process(false); console.stage.set_process(false); console.intro_elapsed=2; console.stage.intro=2
		shell._combat.set_paused(false); console._refresh()
		await capture("gestures_idle_"+str(dimensions.x))
		var point: Vector2=console.stage.get_global_rect().get_center()
		touch(true,point); console._process(.25); shell._combat.step(); console._refresh()
		await capture("gestures_cover_"+str(dimensions.x))
		touch(false,point)
		var upward: Vector2 = point+Vector2(0,-90)*console.canvas.scale.x
		touch(true,point)
		var drag := InputEventScreenDrag.new(); drag.index=0; drag.position=upward
		root.push_input(drag,true); touch(false,upward)
		shell._combat.advance_ticks(19); console.stage._consume_events(); console._refresh()
		await capture("gestures_attack_"+str(dimensions.x))
		shell._combat.retreat(); console._process(2)
		shell._on_scene_combat_action("leave")
	bootstrap.queue_free(); await frames(4)
	quit()
