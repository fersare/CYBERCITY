extends SceneTree


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var bootstrap: Node = load("res://core/bootstrap/bootstrap.tscn").instantiate()
	root.add_child(bootstrap)
	for i in range(15): await process_frame
	var shell = bootstrap.get_node("CyberCityPhase0")
	var output := OS.get_environment("CYBERCITY_CAPTURE_ROOT").replace("\\","/")
	if output.is_empty() or root.get_texture()==null:
		printerr("Capture requires output directory and graphical renderer")
		quit(2)
		return
	DirAccess.make_dir_recursive_absolute(output)
	for viewport_size: Vector2i in [Vector2i(720,1280),Vector2i(540,960)]:
		root.size = viewport_size
		root.content_scale_size = Vector2i(720,1280)
		shell._show_hub()
		await create_timer(0.8).timeout
		await RenderingServer.frame_post_draw
		var path := output+"/nexus_north_up_%d.png" % viewport_size.x
		var error := root.get_texture().get_image().save_png(path)
		if error != OK:
			printerr("Capture failed: ",error)
			quit(1)
			return
		print("CAPTURE ",path)
	bootstrap.queue_free()
	for i in range(4): await process_frame
	quit(0)
