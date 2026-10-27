extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _capture(name: String, output: String) -> void:
	await create_timer(.45).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(output+"/"+name+".png")
	print("CAPTURE ",name)

func _run() -> void:
	var bootstrap: Node = load("res://core/bootstrap/bootstrap.tscn").instantiate()
	root.add_child(bootstrap)
	for i in range(15): await process_frame
	var shell = bootstrap.get_node("CyberCityPhase0")
	for location: String in shell._player_data.locations(): shell._travel.discover(shell._life,location)
	shell._life.economy.credits = 5000
	var output := OS.get_environment("CYBERCITY_CAPTURE_ROOT").replace("\\","/")
	DirAccess.make_dir_recursive_absolute(output)
	for viewport: Vector2i in [Vector2i(720,1280),Vector2i(540,960)]:
		root.size = viewport
		root.content_scale_size = Vector2i(720,1280)
		shell._clock.total_minutes = 600
		shell._life.total_minutes = 600
		shell._life.player.world.travel.current_location = "loc_neon_market"
		shell._life.player.world.travel.owned_vehicle_id = ""
		shell._map_selected = ""
		shell._map_zoom = "global"
		shell._map_mode = "walk"
		shell._show_hub()
		await _capture("nexus_v6_%d" % viewport.x,output)
		shell._show_map()
		await _capture("city_%d" % viewport.x,output)
		for sector: String in shell._player_data.sector_ids():
			shell._map_set_zoom(sector)
			await _capture("%s_%d" % [sector,viewport.x],output)
		shell._show_map("loc_port_terminal")
		await _capture("route_%d" % viewport.x,output)
		shell._on_map_action("overview","")
		await _capture("route_overview_%d" % viewport.x,output)
		shell._show_map("loc_port_terminal")
		shell._on_map_action("mode","vehicle")
		await _capture("vehicle_locked_%d" % viewport.x,output)
		shell._on_map_action("mode","walk")
		shell._perform_map_travel_confirmed()
		await _capture("departure_%d" % viewport.x,output)
		await create_timer(4.0).timeout
		await _capture("transit_%d" % viewport.x,output)
		shell._close_transition()
		await _capture("arrival_%d" % viewport.x,output)
		# Capture every mode's distinctive sequence without making extra trips.
		for mode: String in ["metro","taxi","vehicle","underground"]:
			if mode=="vehicle": shell._travel.register_owned_vehicle(shell._life,"fixture_car")
			var plan: Dictionary = shell._tactical_routes.compose(shell._life,"loc_neon_market",mode,true)
			var estimate: Dictionary = plan.alternatives[0]
			shell._show_map_transit(Callable(),{"origin":"loc_port_terminal","destination":"loc_neon_market","mode":mode,"route":estimate.route,"fare":int(estimate.fare),"minutes":int(estimate.minutes)})
			await _capture("%s_boarding_%d" % [mode,viewport.x],output)
			await create_timer(4.0).timeout
			await _capture("%s_moving_%d" % [mode,viewport.x],output)
			shell._nexus_console.elapsed = shell._nexus_console.duration*.81
			await _capture("%s_approach_%d" % [mode,viewport.x],output)
			shell._show_map("loc_port_terminal")
		# Isolated visual life reset; no production account/save touched.
		shell._life.player.world.travel.current_location = "loc_neon_market"
	bootstrap.queue_free()
	for i in range(5): await process_frame
	var record := FileAccess.open(output+"/runtime_manifest.json",FileAccess.WRITE)
	if record != null:
		record.store_string(JSON.stringify({"active_game_catalog":true,"network_sha256":FileAccess.get_sha256("res://content/definitions/map_routes.json"),"locations_sha256":FileAccess.get_sha256("res://content/definitions/locations.json"),"viewports":[[720,1280],[540,960]],"committed_trip":"walk","other_mode_captures":"isolated presentation fixtures; real deliveries verified in run_map_console_integration_v6"},"\t")+"\n")
	quit()
