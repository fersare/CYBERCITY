extends SceneTree

const BOOTSTRAP_SCENE: PackedScene = preload("res://core/bootstrap/bootstrap.tscn")
const MissionCatalogScript = preload("res://living_city/mission_catalog.gd")


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var bootstrap := BOOTSTRAP_SCENE.instantiate()
	root.add_child(bootstrap)
	for _frame: int in range(12):
		await process_frame
	var shell: Control = bootstrap.get_node_or_null("CyberCityPhase0")
	if shell == null:
		printerr("UI HARNESS: shell not created")
		quit(1)
		return
	if root.get_texture() == null:
		print("UI HARNESS: current display driver has no readable root texture; run this harness with the Windows display driver")
		bootstrap.queue_free()
		quit(2)
		return
	var output_root: String = OS.get_environment("CYBERCITY_CAPTURE_ROOT")
	if output_root.is_empty():
		output_root = "user://visual_acceptance"
	output_root = output_root.replace("\\", "/")
	var absolute_output_root := ProjectSettings.globalize_path(output_root) if output_root.begins_with("user://") else output_root
	DirAccess.make_dir_recursive_absolute(absolute_output_root)
	output_root = absolute_output_root
	await _capture(shell, "_show_hub", output_root + "/console_720x1280.png", Vector2i(720, 1280))
	await _capture(shell, "_show_hub", output_root + "/console_540x960.png", Vector2i(540, 960))
	var console: Control = shell._nexus_console
	print("UI CAPTURE: begin internet activation")
	console._activate("internet")
	await create_timer(0.30).timeout
	print("UI CAPTURE: routing frame")
	root.get_texture().get_image().save_png(output_root + "/console_routing_540x960.png")
	await create_timer(0.30).timeout
	print("UI CAPTURE: mounting frame")
	root.get_texture().get_image().save_png(output_root + "/console_mounting_540x960.png")
	await create_timer(0.35).timeout
	# Exercise populated operations with a real catalog mission in this isolated life.
	var mission: Dictionary = MissionCatalogScript.build()[0]
	shell._missions.unlock(shell._life,str(mission["mission_id"]),shell._clock.total_minutes)
	shell._missions.start(shell._life,str(mission["mission_id"]))
	await _capture(shell, "_show_hub", output_root + "/console_active_720x1280.png", Vector2i(720, 1280))
	await _capture(shell, "_show_hub", output_root + "/console_active_540x960.png", Vector2i(540, 960))
	await _capture(shell, "_show_internet", output_root + "/internet_540x960.png", Vector2i(540, 960), ["index"])
	await _capture(shell, "_show_recruitment", output_root + "/recruitment_540x960.png", Vector2i(540, 960))
	await _capture(shell, "_show_nia", output_root + "/nia_540x960.png", Vector2i(540, 960))
	shell.set("_profile_section", "crew")
	await _capture(shell, "_show_character", output_root + "/profile_crew_540x960.png", Vector2i(540, 960))
	shell.call("_show_map")
	await create_timer(1.65).timeout
	shell.set("_map_zoom", "sector_street")
	shell.set("_map_selected", "loc_street_clinic")
	await _capture(shell, "_show_map", output_root + "/map_tactical_540x960.png", Vector2i(540, 960))
	print("UI CAPTURES: " + ProjectSettings.globalize_path(output_root))
	quit(0)


func _capture(shell: Control, method: String, path: String, viewport_size: Vector2i, arguments: Array = []) -> void:
	print("UI CAPTURE: %s // %s" % [method, path])
	root.size = viewport_size
	root.content_scale_size = Vector2i(720, 1280)
	if method.is_empty():
		pass
	elif arguments.is_empty():
		shell.call(method)
	else:
		shell.callv(method, arguments)
	await create_timer(1.65).timeout
	for _frame: int in range(3):
		await process_frame
	var image: Image = root.get_texture().get_image()
	var error: Error = image.save_png(path)
	if error != OK:
		print("UI HARNESS: capture failed %s (%s)" % [path, error])
