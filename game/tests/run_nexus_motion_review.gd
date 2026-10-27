extends SceneTree

var failures := 0
var output := "user://nexus_motion_review"

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, message: String) -> void:
	if not ok: failures += 1
	print(("PASS " if ok else "FAIL ") + message)

func key(code: Key) -> void:
	for pressed: bool in [true,false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.pressed = pressed
		root.push_input(event,true)

func move_pointer(point: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.position = point
	root.push_input(event,true)

func click(point: Vector2) -> void:
	move_pointer(point)
	for pressed: bool in [true,false]:
		var event := InputEventMouseButton.new()
		event.position = point
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		root.push_input(event,true)

func capture(name_value: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var viewport_texture := root.get_texture()
	if viewport_texture == null:
		return
	var image := viewport_texture.get_image()
	if image == null:
		return
	var error := image.save_png(ProjectSettings.globalize_path(output+"/"+name_value+".png"))
	check(error == OK,"capture "+name_value)

func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output))
	var bootstrap: Node = load("res://core/bootstrap/bootstrap.tscn").instantiate()
	root.add_child(bootstrap)
	for i in range(15): await process_frame
	var shell = bootstrap.get_node("CyberCityPhase0")
	for dimensions: Vector2i in [Vector2i(720,1280),Vector2i(540,960)]:
		root.size = dimensions
		root.content_scale_size = Vector2i(720,1280)
		shell._nexus_opened_modules.clear()
		shell._show_hub()
		await create_timer(0.3).timeout
		var console = shell._nexus_console
		var tag := str(dimensions.x)
		console.targets["map"].grab_focus()
		move_pointer(console.targets["map"].get_global_rect().get_center())
		await process_frame
		move_pointer(Vector2(5,5))
		await process_frame
		check(console.focus_id == "map" and console.hot_id != "map","keyboard focus survives pointer exit "+tag)
		capture(tag+"_focus")
		key(KEY_TAB)
		await process_frame
		check(console.focus_id == "missions","Tab order "+tag)
		key(KEY_ENTER)
		await create_timer(0.95).timeout
		check(String(shell._current_view) == "missions","Enter opens focused card "+tag)
		shell._go_back()
		await create_timer(0.3).timeout
		console = shell._nexus_console
		check(console.focus_id == "missions","return restores source focus "+tag)
		check(not shell._transition_director._busy,"return avoids legacy transition "+tag)
		capture(tag+"_return")
		var original_positions: Dictionary = {}
		for child: Node in console.canvas.get_children():
			if child is Label: original_positions[child] = child.position
		click(console.targets["internet"].get_global_rect().get_center())
		var thresholds := [0.06,0.18,0.32,0.46,0.60,0.73]
		var index := 0
		while is_instance_valid(console) and console.pending:
			for label: Label in original_positions:
				if is_instance_valid(label) and label.position != original_positions[label]:
					check(false,"text moved during handoff")
			if index < thresholds.size() and console.activation_time >= thresholds[index]:
				capture(tag+"_phase_"+str(index))
				index += 1
			await process_frame
		check(index == thresholds.size(),"all six opening phases sampled "+tag)
		check(String(shell._current_view) == "internet","pointer handoff completes "+tag)
		shell._go_back()
		await create_timer(0.3).timeout
		console = shell._nexus_console
		click(console.targets["internet"].get_global_rect().get_center())
		check(is_equal_approx(console.activation_duration,0.36),"reconnection duration "+tag)
		await create_timer(0.5).timeout
		shell._theme_palette["reduced_motion"] = true
		shell._show_hub()
		await create_timer(0.25).timeout
		console = shell._nexus_console
		var frozen_time: float = console.elapsed
		click(console.targets["map"].get_global_rect().get_center())
		await create_timer(0.07).timeout
		check(console.elapsed == frozen_time,"reduced motion freezes ambience "+tag)
		check(is_equal_approx(console.activation_duration,0.18),"reduced opening duration "+tag)
		capture(tag+"_reduced")
		await create_timer(0.25).timeout
		shell._go_back()
		await create_timer(0.25).timeout
		check(not shell._transition_director._busy,"reduced return has no legacy animation "+tag)
		shell._theme_palette["reduced_motion"] = false
	print("MOTION REVIEW: ",ProjectSettings.globalize_path(output)," failures=",failures)
	quit(1 if failures else 0)
