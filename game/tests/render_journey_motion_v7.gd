extends SceneTree

## Native animated QA, isolated presentation fixtures; does not commit trips.
func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	root.size = Vector2i(540,960)
	root.content_scale_size = Vector2i(720,1280)
	var bootstrap: Node = load("res://core/bootstrap/bootstrap.tscn").instantiate()
	root.add_child(bootstrap)
	for i in range(15): await process_frame
	var shell = bootstrap.get_node("CyberCityPhase0")
	for id: String in shell._player_data.locations(): shell._travel.discover(shell._life,id)
	shell._life.economy.credits = 5000
	shell._life.player.world.travel.current_location = "loc_port_terminal"
	shell._travel.register_owned_vehicle(shell._life,"fixture_car")
	var output := OS.get_environment("CYBERCITY_CAPTURE_ROOT").replace("\\","/")
	for mode: String in ["vehicle","metro","walk","taxi","underground"]:
		var dir := output+"/"+mode
		DirAccess.make_dir_recursive_absolute(dir)
		var plan: Dictionary = shell._tactical_routes.compose(shell._life,"loc_neon_market",mode,true)
		var estimate: Dictionary = plan.alternatives[0]
		shell._show_map_transit(Callable(),{"origin":"loc_port_terminal","destination":"loc_neon_market","mode":mode,"route":estimate.route,"fare":estimate.fare,"minutes":estimate.minutes})
		var console: Control = shell._nexus_console
		var frame := 0
		while console.elapsed < console.duration-.35:
			await create_timer(.125).timeout
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(dir+"/frame_%04d.png"%frame)
			frame += 1
		print("MOTION ",mode," frames=",frame," elapsed=",console.elapsed," phase=",console.phase)
		shell._show_map("loc_port_terminal")
	bootstrap.queue_free()
	for i in range(4): await process_frame
	quit()
