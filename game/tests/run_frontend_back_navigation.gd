extends SceneTree

var failures := 0
var checks := 0
var shell
var pointer_input := false


func _initialize() -> void:
	call_deferred("_run")


func check(value: bool, detail: String) -> void:
	checks += 1
	if not value:
		failures += 1
		printerr("FAIL "+detail)


func press(id: String) -> void:
	if pointer_input:
		var center: Vector2 = shell._nexus_console.targets[id].get_global_rect().get_center()
		var motion := InputEventMouseMotion.new()
		motion.position = center
		root.push_input(motion,true)
		await process_frame
		for pressed: bool in [true,false]:
			var event := InputEventMouseButton.new()
			event.position = center
			event.button_index = MOUSE_BUTTON_LEFT
			event.pressed = pressed
			root.push_input(event,true)
			await process_frame
	else:
		shell._nexus_console._activate(id)
	await create_timer(0.25).timeout


func _run() -> void:
	root.size = Vector2i(540,960)
	pointer_input = DisplayServer.get_name() != "headless"
	var bootstrap: Node = load("res://core/bootstrap/bootstrap.tscn").instantiate()
	root.add_child(bootstrap)
	for i in range(15): await process_frame
	shell = bootstrap.get_node("CyberCityPhase0")
	for reduced: bool in [false,true]:
		shell._settings.reduced_motion = reduced
		shell._apply_theme_tokens(shell._theme_id,false)
		shell._show_menu()
		await press("settings")
		await press("back")
		check(shell._current_view == &"menu","direct settings back reaches menu")
		for outcome: String in ["back","apply"]:
			shell._show_menu()
			await press("settings")
			check(shell._current_view == &"settings","menu opens settings")
			for cycle in range(3):
				await press("tab:system")
				await press("appearance")
				check(shell._current_view == &"theme_calibration","appearance opens")
				await press("theme:vanta_violet")
				await press(outcome)
				check(shell._current_view == &"settings","theme returns to settings "+outcome)
				check(not shell._view_history.has(&"theme_calibration"),"closed theme not in return history "+outcome)
			await press("back")
			check(shell._current_view == &"menu","settings back reaches menu "+outcome)
			check(shell._view_history.is_empty(),"menu clears navigation trail")
			check(shell._audio.current_music_track() == &"music_main_menu","back restores menu soundtrack")
		# Same nested flow from a life must return to Nexus, not the menu.
		shell._game_entered = true
		shell._show_hub()
		shell._show_settings()
		await press("tab:system")
		await press("appearance")
		await press("back")
		await press("back")
		check(shell._current_view == &"hub","settings returns to gameplay origin")
		check(shell._audio.current_music_playlist() == &"tp_random","gameplay soundtrack retained")
		shell._show_menu()
		shell._begin_new_game_confirmed()
		await press("back")
		check(shell._current_view == &"menu","new game theme cancel returns to menu")
		shell._begin_new_game_confirmed()
		await press("apply")
		check(shell._current_view == &"creator","new game theme apply opens creator")
		await press("back")
		check(shell._current_view == &"menu","unnamed creator returns to menu")
	print("FRONTEND BACK: %d checks, %d failures" % [checks,failures])
	bootstrap.queue_free()
	shell = null
	await process_frame
	quit(0 if failures == 0 else 1)
