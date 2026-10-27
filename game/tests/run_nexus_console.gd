extends SceneTree

var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var bootstrap: Node = load("res://core/bootstrap/bootstrap.tscn").instantiate()
	root.add_child(bootstrap)
	for i in range(15): await process_frame
	var shell = bootstrap.get_node("CyberCityPhase0")
	root.size = Vector2i(720,1280)
	root.content_scale_size = Vector2i(720,1280)
	for destination in ["character","map","missions","internet","recruitment","nia","notifications","settings"]:
		shell._show_hub()
		await create_timer(1.4).timeout
		var console: Control = shell._nexus_console
		if console.map_points.size() != console.snapshot.get("map_nodes", []).size():
			failures += 1
			printerr("FAIL tactical marker count")
		for point: Vector2 in console.map_points:
			if not Rect2(42,317,376,345).has_point(point):
				failures += 1
				printerr("FAIL tactical marker outside image viewport")
		var button: Button = console.targets[destination]
		var center: Vector2 = button.get_global_rect().get_center()
		for pressed: bool in [true,false]:
			var event := InputEventMouseButton.new()
			event.position = center
			event.button_index = MOUSE_BUTTON_LEFT
			event.pressed = pressed
			root.push_input(event)
			await process_frame
		await create_timer(1.0).timeout
		if String(shell._current_view) != destination:
			failures += 1
			printerr("FAIL pointer navigation " + destination + ": " + String(shell._current_view))
		else: print("PASS pointer navigation " + destination)
		shell._go_back()
		await create_timer(1.2).timeout
		if String(shell._current_view) != "hub":
			failures += 1
			printerr("FAIL return from " + destination)
	# A second tap cannot dispatch another module during handoff.
	shell._show_hub()
	await process_frame
	var reconnect = shell._nexus_console
	reconnect._activate("internet")
	reconnect._activate("map")
	if reconnect.active_id != "internet" or not is_equal_approx(reconnect.activation_duration, 0.36):
		failures += 1
		printerr("FAIL reconnect duration / duplicate tap guard")
	await create_timer(0.5).timeout
	if String(shell._current_view) != "internet": failures += 1
	shell._theme_palette["reduced_motion"] = true
	shell._show_hub()
	await process_frame
	var quiet = shell._nexus_console
	var frozen_time: float = quiet.elapsed
	await create_timer(0.1).timeout
	quiet._activate("map")
	if quiet.elapsed != frozen_time or not is_equal_approx(quiet.activation_duration, 0.18):
		failures += 1
		printerr("FAIL reduced motion ambient / duration")
	await create_timer(0.3).timeout
	var settings := GameSettings.new()
	settings.reduced_motion = true
	if not GameSettings.from_dict(settings.to_dict()).reduced_motion:
		failures += 1
		printerr("FAIL reduced motion persistence")
	print("NEXUS failures: ", failures)
	quit(1 if failures else 0)
