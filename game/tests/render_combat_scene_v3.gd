extends SceneTree

var output: String
func _initialize() -> void:
	call_deferred("_run")

func capture(name: String) -> void:
	for i in range(4): await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(output+"/"+name+".png")
	print("CAPTURE ",name)

func _run() -> void:
	output = OS.get_environment("CYBERCITY_CAPTURE_ROOT").replace("\\","/")
	if output.is_empty(): output = ProjectSettings.globalize_path("res://../design/combat_runtime_review_v3")
	DirAccess.make_dir_recursive_absolute(output)
	var bootstrap: Node = load("res://core/bootstrap/bootstrap.tscn").instantiate()
	root.add_child(bootstrap)
	for i in range(15): await process_frame
	var shell = bootstrap.get_node("CyberCityPhase0")
	shell._game_entered = true
	shell._life.player.character_name = "Ren"
	shell._life.player.appearance_id = "ren"
	shell._life.player.world.travel["current_location"] = "loc_corpo_gate"
	shell._life.crew.active = ["crew_iris_vale","crew_sena_cho"]
	shell._theme_palette["screen_shake"] = 0.0
	for viewport: Vector2i in [Vector2i(720,1280),Vector2i(540,960)]:
		root.size = viewport
		root.content_scale_size = Vector2i(720,1280)
		shell._show_field()
		await capture("exploration_"+str(viewport.x))
		shell._begin_scene_encounter("exploration","loc_corpo_gate")
		var console = shell._nexus_console
		console.intro_elapsed = 2
		console.stage.intro = 2
		shell._combat.set_paused(true)
		await capture("combat_idle_"+str(viewport.x))
		shell._combat.set_paused(false)
		shell.set_process(false)
		shell._combat.queue_ai_commands()
		shell._combat.advance_ticks(88)
		await capture("combat_threat_"+str(viewport.x))
		console._act("skill")
		shell._combat.advance_ticks(70)
		await capture("combat_special_"+str(viewport.x))
		console._act("guard")
		shell._combat.advance_ticks(10)
		await capture("combat_guard_"+str(viewport.x))
		shell._combat.set_paused(true)
		await capture("combat_pause_"+str(viewport.x))
		shell._combat.set_paused(false)
		shell._combat.retreat()
		console.resolved_elapsed = 2
		await capture("combat_retreat_"+str(viewport.x))
		shell._on_scene_combat_action("leave")
		shell._life.player.world.travel["cleared_encounters"] = {}
		shell.set_process(true)
	bootstrap.queue_free()
	for i in range(4): await process_frame
	quit()
