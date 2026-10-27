extends SceneTree

func _initialize() -> void:
	call_deferred("_capture_screens")

func _capture_screens() -> void:
	var bootstrap := load("res://core/bootstrap/bootstrap.tscn").instantiate() as Node
	root.add_child(bootstrap)
	for _frame in range(15):
		await process_frame
	var shell: Control = bootstrap.get_node_or_null("CyberCityPhase0")
	if shell == null or root.get_texture() == null:
		printerr("Console capture requires a running shell and the Windows renderer.")
		quit(1)
		return
	var output := OS.get_environment("CYBERCITY_CAPTURE_ROOT")
	if output.is_empty():
		output = ProjectSettings.globalize_path("user://console_cleanup")
	DirAccess.make_dir_recursive_absolute(output)
	for dimensions: Vector2i in [Vector2i(720,1280),Vector2i(540,960)]:
		root.size = dimensions
		root.content_scale_size = Vector2i(720,1280)
		for section: String in ["hub","summary","progression","equipment","neural","crew","city"]:
			if section == "hub":
				shell._show_hub()
			else:
				shell._profile_section = section
				shell._show_character()
			await create_timer(0.45).timeout
			await RenderingServer.frame_post_draw
			for label: Node in shell._nexus_console.find_children("*", "Label", true, false):
				if " // " in str(label.text):
					printerr("Decorative separator visible in %s: %s" % [section,label.text])
					quit(1)
					return
			var capture_path := output.path_join("%s_%dx%d.png" % [section,dimensions.x,dimensions.y])
			if root.get_texture().get_image().save_png(capture_path) != OK:
				printerr("Capture failed: " + capture_path)
				quit(1)
				return
	print("CONSOLE CAPTURES: " + output)
	quit(0)
