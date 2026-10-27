extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _capture(name: String, output: String) -> void:
	await create_timer(.28).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(output+"/"+name+".png")

func _run() -> void:
	var bootstrap: Node = load("res://core/bootstrap/bootstrap.tscn").instantiate()
	root.add_child(bootstrap)
	for i in range(15): await process_frame
	var shell = bootstrap.get_node("CyberCityPhase0")
	for id: String in shell._player_data.locations(): shell._travel.discover(shell._life,id)
	shell._life.economy.credits = 5000
	shell._life.player.world.travel.current_location = "loc_neon_market"
	var output := OS.get_environment("CYBERCITY_CAPTURE_ROOT").replace("\\","/")
	DirAccess.make_dir_recursive_absolute(output)
	for viewport: Vector2i in [Vector2i(720,1280),Vector2i(540,960)]:
		root.size = viewport
		root.content_scale_size = Vector2i(720,1280)
		shell._map_mode = "walk"
		shell._show_map("loc_port_terminal")
		await _capture("route_%d"%viewport.x,output)
		shell._on_map_action("overview","")
		await _capture("route_overview_%d"%viewport.x,output)
		var route: Dictionary = shell._nexus_console.snapshot.route
		shell._theme_palette.reduced_motion = true
		shell._show_map_transit(Callable(),{"origin":"loc_neon_market","destination":"loc_port_terminal","mode":"walk","route":route,"minutes":200,"fare":0})
		# Hold a static reduced-motion frame for QA; runtime .4 s tested separately.
		shell._nexus_console.set_process(false)
		await _capture("reduced_arrival_%d"%viewport.x,output)
		shell._theme_palette.reduced_motion = false
	print("OVERVIEW AND REDUCED CAPTURES COMPLETE")
	bootstrap.queue_free()
	for i in range(4): await process_frame
	quit()
