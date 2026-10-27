extends SceneTree

const FrontendEnvironment = preload("res://ui/frontend_environment.gd")
var failures := 0
var checks := 0
var captures := 0
var shell
var output := "user://frontend_v3"


func _initialize() -> void:
	call_deferred("_run")


func check(value: bool, detail: String) -> void:
	checks += 1
	if not value:
		failures += 1
		printerr("FAIL "+detail)


func capture(name_value: String) -> void:
	await create_timer(0.28).timeout
	if DisplayServer.get_name() == "headless": return
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	check(image.save_png(ProjectSettings.globalize_path(output+"/"+name_value+".png")) == OK,"capture "+name_value)
	captures += 1


func tap(id: String, touch := false) -> void:
	var console = shell._nexus_console
	var candidates: Dictionary = console.modal_buttons if console.modal_kind == "confirmation" else console.targets
	var center: Vector2 = candidates[id].get_global_rect().get_center()
	if not touch:
		var motion := InputEventMouseMotion.new()
		motion.position = center
		root.push_input(motion,true)
		await process_frame
	for pressed: bool in [true,false]:
		if touch:
			var event := InputEventScreenTouch.new()
			event.index = 0
			event.position = center
			event.pressed = pressed
			root.push_input(event,true)
		else:
			var event := InputEventMouseButton.new()
			event.position = center
			event.button_index = MOUSE_BUTTON_LEFT
			event.pressed = pressed
			root.push_input(event,true)
		await process_frame
	await create_timer(0.26).timeout


func labels_valid(node: Node) -> void:
	for child: Node in node.get_children():
		if child is Label:
			check(not child.text.contains("//"),"no production copy "+child.text)
			check(child.get_line_count() <= child.max_lines_visible,"label fits "+child.text)
		labels_valid(child)


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output))
	for pair: Array in [[4,"night"],[5,"dawn"],[8,"dawn"],[9,"day"],[16,"day"],[17,"sunset"],[19,"sunset"],[20,"night"],[23,"night"],[24,"night"]]:
		check(FrontendEnvironment.period_for_hour(int(pair[0])) == pair[1],"lighting boundary "+str(pair[0]))
	for id: String in ["city_dawn","city_day","city_sunset","city_night","hero_masculine","hero_feminine","creator_masculine","creator_feminine","logo"]:
		var art := VisualAssetRegistry.load_art("frontend",id)
		check(art != null,"imported art "+id)
		if art != null and (id.begins_with("hero_") or id.begins_with("creator_") or id == "logo"):
			var pixels := art.get_image()
			check(pixels.get_pixel(0,0).a == 0,"real alpha "+id)
	var bootstrap: Node = load("res://core/bootstrap/bootstrap.tscn").instantiate()
	root.add_child(bootstrap)
	for i in range(15): await process_frame
	if not bootstrap.has_node("CyberCityPhase0"):
		printerr("FAIL bootstrap did not create shell")
		quit(1)
		return
	shell = bootstrap.get_node("CyberCityPhase0")
	for dimensions: Vector2i in [Vector2i(720,1280),Vector2i(540,960)]:
		root.size = dimensions
		root.content_scale_size = Vector2i(720,1280)
		shell._show_menu()
		await process_frame
		check(shell._is_frontend_console(),"new menu mounted")
		check(not shell.get_node("SafeArea").visible,"no old chrome")
		var console = shell._nexus_console
		for period: String in ["night","dawn","day","sunset"]:
			console.set_environment({"period":period,"clock":{"night":"22:14","dawn":"06:30","day":"13:00","sunset":"18:30"}[period]},true)
			await create_timer(1.25).timeout
			await capture("menu_"+period+"_"+str(dimensions.x))
			labels_valid(console.canvas)
		await tap("settings")
		check(shell._current_view == &"settings","mouse settings "+str(dimensions.x)+" current="+str(shell._current_view))
		for tab: String in ["audio","accessibility","system"]:
			shell._frontend_action("tab:"+tab,{})
			await process_frame
			console = shell._nexus_console
			await capture("settings_"+tab+"_"+str(dimensions.x))
			labels_valid(console.canvas)
		shell._frontend_action("appearance",{})
		await process_frame
		var previous: String = shell._settings.theme_id
		for theme_id: String in NexusTheme.ids():
			shell._preview_theme(theme_id)
			await process_frame
			await capture("theme_"+theme_id+"_"+str(dimensions.x))
			check(shell._settings.theme_id == previous,"preview does not persist")
			labels_valid(shell._nexus_console.canvas)
		shell._cancel_theme_calibration()
		await process_frame
		check(shell._current_view == &"settings" and shell._theme_id == previous,"cancel restores theme")
		shell._show_load_game()
		await process_frame
		await capture("partidas_"+str(dimensions.x))
		labels_valid(shell._nexus_console.canvas)
		shell._begin_new_game_confirmed()
		shell._apply_theme_calibration()
		await process_frame
		check(shell._current_view == &"creator","appearance to creator")
		shell._creator_name = "Fersare"
		shell._show_character_creator()
		await process_frame
		await capture("creator_"+str(dimensions.x))
		labels_valid(shell._nexus_console.canvas)
		shell._frontend_action("gender:feminine",{})
		await process_frame
		check(shell._creator_name == "Fersare","name survives appearance changes")
		await capture("creator_feminine_"+str(dimensions.x))
		shell._creator_name = "F"
		shell._show_character_creator()
		shell._confirm_character()
		check(shell._current_view == &"creator" and not shell._nexus_console.message.is_empty(),"name validation visible")
		await capture("creator_error_"+str(dimensions.x))
		shell._leave_creator()
		check(shell._nexus_console.modal_kind == "confirmation","discard modal")
		var modal_time: float = shell._nexus_console.modal_elapsed
		await capture("confirmation_"+str(dimensions.x))
		check(shell._nexus_console.modal_elapsed > modal_time,"modal motion")
		shell._frontend_action("cancel",{})
		check(shell._current_view == &"creator" and shell._creator_name == "F","cancel keeps identity")
		shell._show_store()
		await capture("store_"+str(dimensions.x))
	# Persistence and failures use only this harness's isolated APPDATA.
	shell._creator_name = "Fersare"
	shell._creator_gender = "masculine"
	shell._show_character_creator()
	var draft: String = shell._life.player.character_name
	shell._saves.inject_failure_once("before_temporary_write")
	shell._confirm_character()
	shell._confirm_character()
	await create_timer(0.35).timeout
	check(shell._current_view == &"creator" and shell._life.player.character_name == draft,"failed write leaves session unchanged")
	check(not shell._frontend_busy and not shell._nexus_console.message.is_empty(),"failed save allows retry")
	await capture("creator_save_failure")
	shell._confirm_character()
	await create_timer(0.4).timeout
	check(shell._current_view == &"hub" and shell._life.player.character_name == "Fersare","creation saved and opens Nexus")
	shell._show_settings()
	await process_frame
	shell._frontend_action("volume",{"key":"music_volume","value":0.37})
	await create_timer(0.35).timeout
	check(is_equal_approx(shell._settings.music_volume,0.37),"separate music channel")
	shell._saves.inject_failure_once("before_temporary_write")
	shell._save_settings()
	check(not shell._nexus_console.message.is_empty(),"settings failure visible")
	shell._save_settings()
	shell._settings.reduced_motion = true
	shell._settings.glitch_intensity = 0
	shell._settings.flash_intensity = 0
	shell._settings.screen_shake = 0
	shell._apply_theme_tokens(shell._theme_id,false)
	shell._show_menu()
	await process_frame
	var quiet = shell._nexus_console
	var frozen: float = quiet.elapsed
	await create_timer(0.16).timeout
	check(quiet.elapsed == frozen,"reduced motion stops environment")
	quiet.show_loading("GUARDANDO PARTIDA","Conservando tu progreso.")
	await capture("loading_reduced")
	check(quiet.modal_elapsed == 0,"reduced loading has no flashing segments")
	quiet.close_modal()
	await tap("load",true)
	check(shell._current_view == &"load_game","emulated touch load")
	await capture("saved_partidas")
	var load_id: String = "life:"+shell._life.life_id
	if shell._nexus_console.targets.has(load_id): await tap(load_id)
	check(shell._current_view == &"hub","save card opens actual life")
	shell._show_settings()
	shell._return_to_menu()
	check(shell._nexus_console.modal_kind == "confirmation","return requests save")
	shell._frontend_action("cancel",{})
	check(shell._game_entered and shell._current_view == &"settings","cancel return keeps gameplay")
	shell._return_to_menu_confirmed()
	await create_timer(0.4).timeout
	check(shell._current_view == &"menu" and not shell._game_entered,"saved return to menu")
	# Tab/arrow input uses the real viewport GUI and includes editable controls.
	shell._settings.reduced_motion = false
	shell._apply_theme_tokens(shell._theme_id,false)
	shell._frontend_settings_tab = "audio"
	shell._show_settings()
	await process_frame
	var volume: HSlider = shell._nexus_console.sliders.master_volume
	volume.grab_focus()
	var before_volume: float = volume.value
	var right := InputEventKey.new()
	right.keycode = KEY_LEFT
	right.pressed = true
	root.push_input(right,true)
	await process_frame
	check(volume.value < before_volume,"keyboard slider changes actual volume")
	var tab := InputEventKey.new()
	tab.keycode = KEY_TAB
	tab.pressed = true
	root.push_input(tab,true)
	await process_frame
	check(root.gui_get_focus_owner() == shell._nexus_console.sliders.music_volume,"Tab includes music slider")
	shell._show_theme_calibration(&"settings")
	shell._preview_theme("aegis_amber")
	var prior_theme: String = shell._settings.theme_id
	shell._saves.inject_failure_once("before_temporary_write")
	shell._apply_theme_calibration()
	check(shell._current_view == &"theme_calibration" and shell._settings.theme_id == prior_theme,"theme failure preserves saved choice")
	shell._cancel_theme_calibration()
	shell._show_menu()
	await tap("exit")
	check(shell._nexus_console.modal_kind == "confirmation","exit has reversible confirmation")
	await tap("cancel",true)
	check(shell._current_view == &"menu" and shell._nexus_console.modal_kind.is_empty(),"touch cancels exit")
	# A real list larger than the viewport plus an unreadable fixture.
	for i in range(7):
		var extra := LifeState.from_dict(shell._life.to_dict(),LifeState.create_id(),0)
		extra.life_id = LifeState.create_id()
		extra.revision = 0
		extra.player.character_name = "Operador %d" % (i+1)
		check(shell._saves.create_life(extra).get("ok",false),"isolated save fixture")
	var broken_id := "unreadable_test_save"
	var broken_path: String = shell._saves.life_main_path(broken_id)
	DirAccess.make_dir_recursive_absolute(broken_path.get_base_dir())
	var broken := FileAccess.open(broken_path,FileAccess.WRITE)
	broken.store_string("not a saved game")
	broken.close()
	shell._show_load_game()
	await create_timer(0.2).timeout
	var cards = shell._nexus_console
	check(cards.load_scroll.get_v_scroll_bar().max_value > cards.load_scroll.size.y,"long list scrolls")
	check(cards.targets["life:"+broken_id].disabled,"unreadable save disabled without blocking menu")
	cards._activate("life:"+broken_id)
	check(shell._current_view == &"load_game","invalid card cannot load")
	cards.load_scroll.scroll_vertical = 10000
	await capture("partidas_scroll_invalid")
	labels_valid(cards.canvas)
	await tap("back")
	check(shell._current_view == &"menu","back remains outside save scroll")
	var moving = shell._nexus_console
	var stable_logo: Vector2 = moving.canvas.get_node("GameLogo").position
	var before_motion: float = moving.elapsed
	await capture("motion_before")
	await create_timer(0.5).timeout
	await capture("motion_after")
	check(moving.elapsed > before_motion and moving.canvas.get_node("GameLogo").position == stable_logo,"ambient moves without moving wordmark")
	# New game appearance cancel goes back to the menu, not forward to creation.
	shell._begin_new_game_confirmed()
	shell._cancel_theme_calibration()
	check(shell._current_view == &"menu","cancel appearance returns to menu")
	await tap("settings")
	var music_before: StringName = shell._audio.current_music_track()
	shell._frontend_action("language:en",{})
	await create_timer(0.25).timeout
	check(shell._settings.language == "en" and shell._nexus_console.snapshot.language == "en","frontend language changes without removing services")
	check(shell._audio.current_music_track() == music_before,"language keeps the current soundtrack")
	check(shell._audio.play_ui(&"terminal_contact"),"menu click uses an existing sound")
	shell._frontend_action("language:es",{})
	await process_frame
	await tap("back")
	check(shell._nexus_console.focus_id == "settings","return restores keyboard focus")
	# Grounding is checked separately for both illustrated poses and lighting states.
	for dimensions: Vector2i in [Vector2i(720,1280),Vector2i(540,960)]:
		root.size = dimensions
		for gender: String in ["masculine","feminine"]:
			var sample: Dictionary = shell._frontend_snapshot("menu")
			sample["hero_gender"] = gender
			sample["hero_appearance"] = ""
			var grounded = load("res://ui/frontend_console.gd").new()
			grounded.setup(sample,shell._theme_palette)
			root.add_child(grounded)
			await create_timer(0.9).timeout
			var planted: Vector2 = grounded.hero.position
			check(grounded.hero_ground.get_index() < grounded.hero.get_index(),"contact under hero "+gender)
			check(grounded.hero_ground.mouse_filter == Control.MOUSE_FILTER_IGNORE,"ground ignores input "+gender)
			for contact: Vector2 in grounded.hero_contacts:
				check(contact.y > 1120.0+0.17*contact.x and contact.y < 1280,"contact on terrace "+gender)
			for period: String in ["day","night","dawn","sunset"]:
				grounded.set_environment({"period":period,"clock":"12:00"},true)
				await create_timer(1.25).timeout
				check(grounded.hero.position == planted,"no foot drift "+gender+period)
				if DisplayServer.get_name() != "headless":
					await RenderingServer.frame_post_draw
					var frame := root.get_texture().get_image()
					check(frame.save_png(ProjectSettings.globalize_path(output+"/grounded_"+gender+"_"+period+"_"+str(dimensions.x)+".png")) == OK,"grounded capture")
					captures += 1
			grounded.queue_free()
			await process_frame
	print("FRONTEND: %d checks, %d captures, %d failures; evidence %s" % [checks,captures,failures,ProjectSettings.globalize_path(output)])
	bootstrap.queue_free()
	shell = null
	call_deferred("_finish")


func _finish() -> void:
	# Return from the review coroutine first to release its temporary resources.
	await create_timer(0.5).timeout
	quit(0 if failures == 0 else 1)
