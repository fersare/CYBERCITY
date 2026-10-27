extends SceneTree

const GLOBAL_SECTOR_PRIMARY_ICONS: Dictionary = {
	"sector_street": "node_shop",
	"sector_corporate": "node_faction",
	"sector_industrial": "node_property",
	"sector_port": "node_travel",
}
const SECTOR_MARKER_COUNTS: Dictionary = {
	"sector_street": 3,
	"sector_corporate": 6,
	"sector_industrial": 5,
	"sector_port": 6,
}

var _checks: int = 0
var _failures: int = 0


func _initialize() -> void:
	root.size = Vector2i(720,1280)
	_test_nexus_icon_pack()
	var bootstrap_scene: PackedScene = load("res://core/bootstrap/bootstrap.tscn")
	var bootstrap: Node = bootstrap_scene.instantiate()
	root.add_child(bootstrap)
	await process_frame
	await process_frame
	var shell: Control = bootstrap.get_node_or_null("CyberCityPhase0")
	_expect_true(shell != null, "visual smoke finds app shell")
	if shell == null:
		quit(_failures)
		return
	var original_theme: String = shell._theme_id
	_expect_equal(NexusTheme.sanitize(original_theme), original_theme, "active Nexus theme is valid")
	_expect_equal(shell._transition_director.mouse_filter, Control.MOUSE_FILTER_IGNORE, "idle transition layer passes pointer input")
	for theme_id: String in NexusTheme.ids():
		var background_path: String = str(NexusTheme.palette(theme_id).get("hub_background", ""))
		_expect_true(FileAccess.file_exists(background_path), "Nexus background exists for %s" % theme_id)
		var background_texture: Texture2D = load(background_path) as Texture2D
		_expect_true(background_texture != null, "Nexus background imports for %s" % theme_id)
		if background_texture != null:
			_expect_equal(background_texture.get_width(), 941, "Nexus background width is normalized for %s" % theme_id)
			_expect_equal(background_texture.get_height(), 1672, "Nexus background height is normalized for %s" % theme_id)
	var menu_texture: Texture2D = load("res://assets/ui/menu_backdrop_signal_bwbr_v1.png") as Texture2D
	_expect_true(menu_texture != null, "menu backdrop imports")
	if menu_texture != null:
		_expect_equal(menu_texture.get_width(), 941, "menu backdrop width is normalized")
		_expect_equal(menu_texture.get_height(), 1672, "menu backdrop height is normalized")
	shell._show_theme_calibration(&"creator")
	await process_frame
	_expect_equal(shell._current_view, &"theme_calibration", "calibration view opens")
	shell._preview_theme("vanta_violet")
	await process_frame
	_expect_equal(shell._theme_id, "vanta_violet", "theme preview applies immediately")
	shell._cancel_theme_calibration()
	await process_frame
	_expect_equal(shell._theme_id, original_theme, "cancel restores previous theme")
	shell._show_settings()
	await process_frame
	_expect_equal(shell._current_view, &"settings", "settings view remains reachable")
	# In-game confirmation uses the fingerprint; frontend settings has its own modal.
	shell._game_entered = true
	shell._show_hub()
	await process_frame
	var confirmed_calls: Array[int] = [0]
	var life_before_confirmation: Dictionary = shell._life.to_dict()
	shell._ask_confirmation("PRUEBA DE HUELLA", "Confirmación visual de prueba.", func() -> void: confirmed_calls[0] += 1)
	await process_frame
	_expect_equal(shell._confirm_fingerprint.decision(), &"yes", "fingerprint starts in yes mode")
	shell._confirm_fingerprint.hold_duration = 0.05
	var fingerprint_position: Vector2 = shell._confirm_fingerprint.get_global_rect().get_center()
	var pointer_down := InputEventMouseButton.new()
	pointer_down.button_index = MOUSE_BUTTON_LEFT
	pointer_down.pressed = true
	pointer_down.position = fingerprint_position
	shell._input(pointer_down)
	await create_timer(0.08).timeout
	var pointer_up := InputEventMouseButton.new()
	pointer_up.button_index = MOUSE_BUTTON_LEFT
	pointer_up.pressed = false
	pointer_up.position = fingerprint_position
	shell._input(pointer_up)
	await process_frame
	_expect_equal(confirmed_calls[0], 1, "physical pointer hold executes fingerprint callback")
	shell._ask_confirmation("PRUEBA DE HUELLA", "Confirmación visual de prueba.", func() -> void: confirmed_calls[0] += 1)
	await process_frame
	shell._toggle_confirmation_decision()
	_expect_equal(shell._confirm_fingerprint.decision(), &"no", "fingerprint switches to no mode")
	shell._confirm_fingerprint.begin_hold()
	await create_timer(0.02).timeout
	shell._confirm_fingerprint.end_hold()
	_expect_true(shell._confirm_overlay.visible, "early fingerprint release keeps confirmation open")
	shell._confirm_fingerprint.begin_hold()
	await create_timer(0.08).timeout
	_expect_equal(confirmed_calls[0], 1, "no fingerprint decision does not execute callback")
	_expect_true(not shell._confirm_overlay.visible, "no fingerprint decision closes confirmation")
	_expect_equal(CanonicalJson.stringify(shell._life.to_dict()), CanonicalJson.stringify(life_before_confirmation), "no fingerprint decision leaves life unchanged")
	shell._ask_confirmation("PRUEBA DE HUELLA", "Confirmación visual de prueba.", func() -> void: confirmed_calls[0] += 1)
	await process_frame
	shell._confirm_fingerprint.begin_hold()
	await create_timer(0.08).timeout
	_expect_equal(confirmed_calls[0], 2, "yes fingerprint decision executes callback once")
	shell._confirm_fingerprint.hold_duration = NexusFingerprintPad.DEFAULT_HOLD_DURATION
	for view_id: StringName in [&"hub", &"armory", &"neural", &"character", &"map", &"settings", &"developer"]:
		shell._open_view(view_id)
		await process_frame
		_expect_equal(shell._current_view, &"character" if view_id in [&"armory",&"neural"] else view_id, "window opens without runtime failure: %s" % view_id)
	shell._show_hub()
	await process_frame
	var hub_texture: Texture2D = shell._backdrop_image.texture
	_expect_true(hub_texture != null and hub_texture.resource_path == str(NexusTheme.palette(shell._theme_id).get("hub_background", "")), "Nexus hub selects the active theme background")
	_expect_true(shell._nexus_console != null and shell._nexus_console.map_overlay != null and shell._nexus_console.map_overlay.mouse_filter==Control.MOUSE_FILTER_IGNORE, "Nexus console owns non-interactive ambient motion")
	shell._show_map()
	await process_frame
	var map_texture: Texture2D = shell._nexus_console.atlas.atlas_texture
	_expect_true(map_texture != null and map_texture.resource_path==shell._player_data.global_map_image(), "map keeps the unified sector cartography background")
	_expect_equal(shell._player_data.sector_ids().size(), 4, "map has four sector definitions")
	_expect_true(shell._map_fullscreen and not shell._top_chrome.visible and not shell._bottom_nav.visible, "map prioritizes the fullscreen canvas")
	_expect_true(shell._travel.find_route("loc_neon_market", "loc_corporate_plaza", "metro").get("ok", false), "map exposes an explicit M1 route between visible stations")
	var map_canvas: Control = shell._nexus_console
	_expect_true(map_canvas != null, "map builds the fullscreen console")
	_expect_true(map_canvas.tray_bounds.position.y>map_canvas.map_bounds.end.y, "global map reserves a real lower legend tray")
	_expect_equal(map_canvas.layers.mouse_filter,Control.MOUSE_FILTER_IGNORE,"map decoration never captures input")
	_expect_equal(map_canvas.snapshot.metro.size(),3,"global map exposes three distinct metro services")
	for sector_id: String in shell._player_data.sector_ids():
		_expect_true(map_canvas.targets.has("sector:"+sector_id),"global map has tappable sector "+sector_id)
	for sector_id: String in shell._player_data.sector_ids():
		shell._map_set_zoom(sector_id)
		await process_frame
		map_canvas = shell._nexus_console
		var expected := 0
		for id: String in shell._travel.discovered(shell._life):
			if str(shell._player_data.location(id).sector_id)==sector_id: expected += 1
		_expect_equal(map_canvas.snapshot.pins.size(),expected,"sector exposes all discovered points: "+sector_id)
		_expect_true(map_canvas.tray_bounds.position.y>map_canvas.map_bounds.end.y,"sector legend never overlaps map: "+sector_id)
		_expect_true(map_canvas.snapshot.selected.is_empty(),"sector opens with subordinate metro: "+sector_id)
	shell._map_set_zoom("sector_street")
	await process_frame
	map_canvas = shell._nexus_console
	_expect_true(not map_canvas.targets.has("location:loc_hidden_antenna"), "undiscovered hidden location is not exposed")
	var current_location_id: String = shell._travel.current_location(shell._life)
	var current_sector_id: String = str(shell._player_data.location(current_location_id).get("sector_id", "sector_street"))
	shell._map_set_zoom(current_sector_id)
	await process_frame
	map_canvas = shell._nexus_console
	_expect_true(map_canvas.targets.has("location:"+current_location_id) and map_canvas.snapshot.current_anchor==shell._map_anchor(current_location_id), "current position preserves its location icon and correct anchor")
	shell._map_set_zoom("sector_corporate")
	await process_frame
	shell._map_select("loc_corporate_plaza")
	await process_frame
	map_canvas = shell._nexus_console
	_expect_equal(map_canvas.snapshot.selected,"loc_corporate_plaza","selected location builds its action tray")
	_expect_true(map_canvas.targets.has("cancel:") and map_canvas.targets.has("travel:"),"action tray exposes cancellation and travel")
	_expect_true(map_canvas.tray_bounds.position.y>map_canvas.map_bounds.end.y,"action tray stays outside metro and map geometry")
	shell._transition_director.cancel()
	shell._start_view_transition(&"map")
	await create_timer(0.05).timeout
	_expect_true(shell._transition_director.is_busy(), "transition director blocks input while active")
	_expect_equal(shell._transition_director.mouse_filter, Control.MOUSE_FILTER_STOP, "active transition layer captures pointer input")
	_expect_equal(shell._transition_director._telemetry._context.get("destination"), "MAP", "transition receives destination context")
	_expect_true(NexusTransitionTelemetry.MATRIX_GLYPHS.length() > 20, "transition exposes deterministic Matrix glyph stream")
	shell._transition_director.cancel()
	_expect_true(not shell._transition_director.is_busy(), "transition director can cancel cleanly")
	_expect_equal(shell._transition_director.mouse_filter, Control.MOUSE_FILTER_IGNORE, "cancelled transition layer releases pointer input")
	var original_glitch: int = shell._settings.glitch_intensity
	var original_flash: int = shell._settings.flash_intensity
	shell._settings.glitch_intensity = 0
	shell._settings.flash_intensity = 0
	shell._apply_theme_tokens(shell._theme_id, false)
	_expect_true(absf(shell._transition_director._glitch_bands[0].color.a) < 0.001, "glitch setting can disable transition bands")
	_expect_true(absf(shell._transition_director._scanline.color.a) < 0.001, "flash setting can disable transition scanline")
	shell._settings.glitch_intensity = original_glitch
	shell._settings.flash_intensity = original_flash
	shell._apply_theme_tokens(shell._theme_id, false)
	bootstrap.queue_free()
	await process_frame
	print("UI VISUAL SMOKE: %d checks; %d failures" % [_checks,_failures])
	call_deferred("quit",_failures)


func _expect_true(value: bool, label: String) -> void:
	_checks += 1
	if not value:
		_failures += 1
		printerr("FAIL: " + label)


func _expect_equal(actual: Variant, expected: Variant, label: String) -> void:
	_checks += 1
	if actual != expected:
		_failures += 1
		printerr("FAIL: %s (expected %s, got %s)" % [label, str(expected), str(actual)])


func _test_nexus_icon_pack() -> void:
	for family: String in ["map", "apps"]:
		var ids: PackedStringArray = IconRegistry.nexus_icon_ids(family)
		_expect_true(ids.size() == 16 if family == "map" else ids.size() == 6, "v3 icon registry exposes the complete %s set" % family)
		for icon_id: String in ids:
			var path: String = IconRegistry.nexus_icon_path(icon_id, family)
			_expect_true(FileAccess.file_exists(path), "v3 %s icon exists: %s" % [family, icon_id])
			var texture: Texture2D = load(path) as Texture2D
			_expect_true(texture != null, "v3 %s icon imports: %s" % [family, icon_id])
			if texture == null:
				continue
			_expect_equal(texture.get_width(), 256, "v3 %s icon width: %s" % [family, icon_id])
			_expect_equal(texture.get_height(), 256, "v3 %s icon height: %s" % [family, icon_id])
			var image: Image = texture.get_image()
			_expect_true(image.get_pixel(0, 0).a < 0.05, "v3 %s icon keeps transparent margin: %s" % [family, icon_id])


func _location_marker_count(canvas: Control) -> int:
	if canvas == null:
		return 0
	var count: int = 0
	for child: Node in canvas.get_children():
		if str(child.name).begins_with("MapLocation_"):
			count += 1
	return count


func _map_badge_count(button: Button) -> int:
	if button == null:
		return 0
	var count: int = 0
	for child: Node in button.get_children():
		if str(child.name).begins_with("MapBadge_"):
			count += 1
	return count
