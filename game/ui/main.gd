extends Control

const NexusRouteLayerScript = preload("res://ui/nexus_route_layer.gd")
const NexusMetroLayerScript = preload("res://ui/nexus_metro_layer.gd")
const NexusTransportAuthorizerScript = preload("res://ui/nexus_transport_authorizer.gd")
const NexusWeatherLayerScript = preload("res://ui/nexus_weather_layer.gd")
const NexusModuleCardScript = preload("res://ui/nexus_module_card.gd")
const VisualAssetRegistry = preload("res://ui/visual_asset_registry.gd")
const NexusConsoleScript = preload("res://ui/nexus_console.gd")
const ProfileConsoleScript = preload("res://ui/profile_console.gd")
const RecruitmentConsoleScript = preload("res://ui/recruitment_console.gd")
const OperationsConsoleScript = preload("res://ui/operations_console.gd")
const InternetConsoleScript = preload("res://ui/internet_console.gd")
const FrontendConsoleScript = preload("res://ui/frontend_console.gd")
const JourneyPresentation = preload("res://ui/journey_presentation.gd")
var _frontend_busy := false
var _frontend_settings_tab := "audio"
var _frontend_focus: Dictionary = {}
var _cipher_economy: CipherEconomyService
var _nexus_console: Control
var _console_handoff: bool = false
var _nexus_opened_modules: Dictionary = {}
var _profile_message: String = ""

const KEYBOARD_SPEED: float = 260.0
const MARKER_SIZE: Vector2 = Vector2(32.0, 32.0)
const MENU_BACKDROP: String = "res://assets/frontend/v3/city_night.png"
const INVENTORY_SILHOUETTE_ROOT: String = "res://assets/ui/inventory"
const CYBERWARE_ANATOMY_ROOT: String = "res://assets/ui/cyberware"
const NEWS_IMAGE_CATALOG: String = "res://content/definitions/news_images.json"
var COLOR_CYAN: Color = Color("20e6dc")
var COLOR_MAGENTA: Color = Color("d62d65")
var COLOR_AMBER: Color = Color("f4b942")
var COLOR_TEXT: Color = Color("f2f7fa")
var COLOR_MUTED: Color = Color("8ca5b8")
var COLOR_DANGER: Color = Color("ff365e")
var COLOR_SUCCESS: Color = Color("66e39a")
var COLOR_BACKGROUND: Color = Color("050a11")
var COLOR_SURFACE: Color = Color("091722")
var COLOR_LINE: Color = Color("285365")
const MAIN_TABS: Array[StringName] = [&"hub"]
const CYBERWARE_SLOT_LABELS: Dictionary = {
	"neural": "NEURAL", "optical": "ÓPTICO", "arms": "BRAZOS", "hands": "MANOS", "torso": "TORSO",
	"circulatory": "CIRCULATORIO", "skeleton": "ESQUELETO", "skin": "PIEL", "legs": "PIERNAS", "internal": "INTERNO",
}
const MAP_SECTOR_PRIMARY_ICONS: Dictionary = {
	"sector_street": "node_shop",
	"sector_corporate": "node_faction",
	"sector_industrial": "node_property",
	"sector_port": "node_travel",
}
const MAP_SECTOR_SIGNAL_ICONS: Dictionary = {
	"sector_street": ["node_shop", "node_location", "node_undiscovered"],
	"sector_corporate": ["node_faction", "node_intel", "node_objective"],
	"sector_industrial": ["node_mission", "node_transport", "node_property"],
	"sector_port": ["node_travel", "node_crisis", "node_time_event"],
}

var _services: Dictionary
var _settings: GameSettings
var _life: LifeState
var _clock: WorldClock
var _localization: LocalizationManager
var _events: EventHub
var _saves: SaveCoordinator
var _audio: AudioManager
var _game_sense: GameSenseManager
var _action_time: ActionTimeService
var _telemetry: LocalTelemetry
var _player_data: PlayerDataManager
var _progression: ProgressionService
var _economy: EconomyService
var _combat_service: CombatEncounterService
var _inventory_service: InventoryService
var _weapons: WeaponService
var _loot: LootService
var _crafting: CraftingService
var _gear: GearService
var _neural: NeuralService
var _treatments: TreatmentService
var _movement: MovementService
var _interactions: InteractionService
var _stealth: StealthService
var _travel: TravelService
var _living_data: LivingCityData
var _notifications: NotificationService
var _missions: MissionService
var _operations: OperationsService
var _internet: InternetService
var _internet_context: Dictionary = {}
var _internet_message := ""
var _internet_error := false
var _internet_retry: Dictionary = {}
var _housing_destination := ""
var _work_destination := {}
var _operation_selected := ""
var _operation_filter := "tracked"
var _operation_page := "summary"
var _operation_listing := false
var _operation_message := ""
var _operation_error := false
var _operation_retry: Dictionary = {}
var _news: NewsService
var _world_director: WorldDirectorService
var _social: SocialService
var _markets: MarketService
var _properties: PropertyService
var _vehicles: VehicleService
var _crew: CrewService
var _recruitment: RecruitmentService
var _tactical_routes: TacticalRouteService
var _advisor: AdvisorService
var _profile_section: String = "summary"
var _internet_destination: String = "home"
var _selected_banner: String = "banner_corporate"
var _map_tactical_plan: Dictionary = {}
var _map_route_choice: String = "fast"
var _map_route_scanned: bool = false
var _map_message: String = ""
var _map_zoom: String = "global"
var _map_selected: String = ""
var _map_mode: String = "metro"
var _map_filter: String = "normal"
var _map_route: Dictionary = {}
var _map_route_layer: Control
var _metro_layer: Control
var _weather_layer: Control
var _map_legend: PanelContainer
var _map_legend_overlay: Control
var _map_fullscreen: bool = false
var _random: RandomService
var _developer_enabled: bool = false

var _content: VBoxContainer
var _screen_title: Label
var _clock_label: Label
var _status_label: Label
var _play_area: Control
var _marker: ColorRect
var _field_map: Dictionary = {}
var _field_bg: TextureRect
var _field_npc_markers: Dictionary = {}
var _field_drift: float = 0.0
var _transition_return: Callable
var _transition_closing: bool = false
var _scene_transition_serial: int = 0
var _alert_shown: Dictionary = {}
var _map_entry_shown: Dictionary = {}
var _nids_plate_shown: String = ""
var _performance_label: Label
var _current_view: StringName = &"menu"
var _settings_timer: Timer
var _combat: CombatSimulator
var _combat_accumulator: float = 0.0
var _combat_result_committed: bool = false
var _scene_encounter_context: Dictionary = {}
var _field_scene_message := ""
var _shop_vendor := ""
var _shop_mode := "buy"
var _shop_selected := ""
var _shop_message := ""
var _shop_error := false
var _shop_retry: Dictionary = {}
var _map_interest_id := ""
var _operation_route_destination: Dictionary = {}
var _combat_player_label: Label
var _combat_enemy_label: Label
var _combat_telegraph_label: Label
var _backdrop_image: TextureRect
var _backdrop_tint: ColorRect
var _top_chrome: Control
var _bottom_nav: Control
var _content_panel: PanelContainer
var _content_margin: MarginContainer
var _window_backdrop: CyberWindowBackdrop
var _global_overlay: CyberOverlay
var _ambient_telemetry: NexusAmbientTelemetry
var _back_button: Button
var _nav_buttons: Dictionary = {}
var _game_entered: bool = false
var _creator_gender: String = "masculine"
var _creator_appearance: String = "ren"
var _creator_appearance_by_gender := {"masculine":"ren","feminine":"yuna"}
var _creator_full_body := false
var _creator_name: String = ""
var _view_history: Array[StringName] = []
var _navigating_back: bool = false
var _gesture_start: Vector2 = Vector2.ZERO
var _gesture_tracking: bool = false
var _pending_combat_npc_id: String = ""
var _transition_director: NexusTransitionDirector
var _transition_direction: int = 1
var _confirm_overlay: Control
var _confirm_panel: PanelContainer
var _confirm_title: Label
var _confirm_message: Label
var _confirm_action: Callable
var _confirm_scanline: ColorRect
var _confirm_scan_tween: Tween
var _confirm_line: ColorRect
var _confirm_fingerprint: NexusFingerprintPad
var _confirm_decision_button: Button
var _confirm_state_label: Label
var _confirm_grid: CyberOverlay
var _confirm_decision: StringName = &"yes"
var _transport_authorizer: NexusTransportAuthorizer
var _transport_authorization_pending: bool = false
var _pending_load_life_id: String = ""
var _menu_exit_in_progress: bool = false
var _theme_id: String = NexusTheme.DEFAULT_ID
var _theme_palette: Dictionary = NexusTheme.palette(NexusTheme.DEFAULT_ID)
var _theme_preview_id: String = NexusTheme.DEFAULT_ID
var _theme_before_preview_id: String = NexusTheme.DEFAULT_ID
var _theme_return_view: StringName = &"creator"
var _font_display: Font
var _font_body: Font
var _font_mono: Font
var _news_image_catalog_cache: Array = []


func setup(services: Dictionary) -> void:
	_services = services
	_settings = services["settings"]
	_life = services["life"]
	_clock = services["clock"]
	_localization = services["localization"]
	_events = services["events"]
	_saves = services["saves"]
	_audio = services["audio"]
	_game_sense = services["game_sense"]
	_action_time = services["action_time"]
	_telemetry = services["telemetry"]
	_player_data = services.get("player_data")
	_progression = services.get("progression")
	_economy = services.get("economy")
	_combat_service = services.get("combat")
	_inventory_service = services.get("inventory")
	_weapons = services.get("weapons")
	_loot = services.get("loot")
	_crafting = services.get("crafting")
	_gear = services.get("gear")
	_neural = services.get("neural")
	_treatments = services.get("treatments")
	_movement = services.get("movement")
	_interactions = services.get("interactions")
	_stealth = services.get("stealth")
	_travel = services.get("travel")
	_living_data = services.get("living_data")
	_notifications = services.get("notifications")
	_missions = services.get("missions")
	_operations = services.get("operations")
	_internet = services.get("internet")
	_news = services.get("news")
	_world_director = services.get("world_director")
	_social = services.get("social")
	_markets = services.get("markets")
	_properties = services.get("properties")
	_vehicles = services.get("vehicles")
	_crew = services.get("crew")
	_recruitment = services.get("recruitment")
	_cipher_economy = services.get("cipher_economy",CipherEconomyService.new(services["account"]))
	_reconcile_saved_cipher()
	_recruitment.deliver_pending(_life, _saves)
	_selected_banner = str(_recruitment.state().get("last_banner","banner_corporate"))
	_tactical_routes = services.get("tactical_routes")
	_advisor = services.get("advisor")
	_random = services.get("random")
	_developer_enabled = bool(services["developer_enabled"])
	_apply_theme_tokens(_settings.theme_id, false)


func _apply_theme_tokens(theme_id: String, rebuild: bool = true) -> void:
	_theme_id = NexusTheme.sanitize(theme_id)
	_theme_palette = NexusTheme.palette(_theme_id)
	COLOR_CYAN = _theme_palette.get("primary", COLOR_CYAN)
	COLOR_MAGENTA = _theme_palette.get("secondary", COLOR_MAGENTA)
	COLOR_AMBER = _theme_palette.get("warning", COLOR_AMBER)
	COLOR_TEXT = _theme_palette.get("text_primary", COLOR_TEXT)
	COLOR_MUTED = _theme_palette.get("muted", COLOR_MUTED)
	COLOR_DANGER = _theme_palette.get("danger", COLOR_DANGER)
	COLOR_SUCCESS = _theme_palette.get("success", COLOR_SUCCESS)
	COLOR_BACKGROUND = _theme_palette.get("background", COLOR_BACKGROUND)
	COLOR_SURFACE = _theme_palette.get("surface", COLOR_SURFACE)
	COLOR_LINE = _theme_palette.get("line", COLOR_LINE)
	_theme_palette["glitch_intensity"] = float(_settings.glitch_intensity) / 2.0 if _settings != null else 0.5
	_theme_palette["flash_intensity"] = float(_settings.flash_intensity) / 2.0 if _settings != null else 0.5
	_theme_palette["screen_shake"] = float(_settings.screen_shake) / 2.0 if _settings != null else 1.0
	_theme_palette["visual_tokens"] = NexusTheme.visual_tokens(_theme_palette)
	_theme_palette["reduced_motion"] = _settings.reduced_motion if _settings != null else false
	if is_instance_valid(_window_backdrop):
		_window_backdrop.apply_theme(_theme_palette)
	if is_instance_valid(_global_overlay):
		_global_overlay.apply_theme(_theme_palette)
	if is_instance_valid(_ambient_telemetry):
		_ambient_telemetry.apply_theme(_theme_palette)
	if is_instance_valid(_transition_director):
		_transition_director.apply_theme(_theme_palette)
	if is_instance_valid(_confirm_panel):
		_confirm_panel.add_theme_stylebox_override("panel", _panel_style(Color(COLOR_SURFACE, 0.96), COLOR_MAGENTA, 2, 12))
		if is_instance_valid(_confirm_grid):
			_confirm_grid.apply_theme(_theme_palette)
		if is_instance_valid(_confirm_line):
			_confirm_line.color = COLOR_MAGENTA
		if is_instance_valid(_confirm_fingerprint):
			_confirm_fingerprint.apply_theme(_theme_palette)
		if is_instance_valid(_confirm_decision_button):
			_refresh_confirmation_decision()
	if is_instance_valid(_transport_authorizer):
		_transport_authorizer.apply_theme(_theme_palette)
	if is_inside_tree():
		_refresh_button_fx(self)
	if is_instance_valid(_backdrop_tint):
		_backdrop_tint.color = Color(COLOR_BACKGROUND, 0.72 if not _game_entered else 0.90)
	if is_instance_valid(_backdrop_image) and _current_view == &"hub":
		_apply_view_backdrop(_current_view)
	if rebuild and is_inside_tree() and not _current_view.is_empty():
		_open_view(_current_view)


func _ready() -> void:
	if _services.is_empty():
		push_error("App shell requires Bootstrap.setup before entering the tree")
		return
	_build_shell()
	get_tree().auto_accept_quit = false
	_settings_timer = Timer.new()
	_settings_timer.one_shot = true
	_settings_timer.wait_time = 0.25
	_settings_timer.timeout.connect(_save_settings)
	add_child(_settings_timer)
	_events.event_published.connect(_on_global_event)
	_game_sense.feedback_requested.connect(_on_feedback_requested)
	get_viewport().size_changed.connect(_apply_safe_area)
	_apply_safe_area()
	_show_menu()


func _exit_tree() -> void:
	if _audio != null:
		_audio.detach()


func _process(delta: float) -> void:
	if _current_view == &"field" and is_instance_valid(_marker):
		var direction: Vector2 = Input.get_vector("move_left", "move_right", "move_up", "move_down")
		if not direction.is_zero_approx():
			var world: WorldState = _life.player.world
			_movement.set_target(world, world.player_x + direction.x * 12.0, world.player_y + direction.y * 12.0)
		_tick_field(minf(delta, 0.25))
	if _current_view == &"developer" and is_instance_valid(_performance_label):
		var memory_mb: float = Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0
		_performance_label.text = "FPS %d  |  FRAME %.2f ms  |  MEMORY %.1f MB" % [Engine.get_frames_per_second(), delta * 1000.0, memory_mb]
	if _current_view == &"combat" and _combat != null and not _combat.paused and not _combat.resolved:
		if is_instance_valid(_nexus_console) and _nexus_console.has_method("simulation_ready") and not _nexus_console.simulation_ready(): return
		_combat_accumulator += minf(delta, 0.25)
		var step_duration: float = 1.0 / float(_combat.data.tick_rate)
		var steps: int = 0
		while _combat_accumulator >= step_duration and steps < 15:
			_combat.queue_ai_commands()
			_combat.queue_companion_commands()
			_combat.step()
			_combat_accumulator -= step_duration
			steps += 1
		_update_combat_presentation()
		if _combat.resolved and (not is_instance_valid(_nexus_console) or not _nexus_console.has_method("simulation_ready")):
			_commit_combat_result()


func _input(event: InputEvent) -> void:
	if _current_view == &"combat" and is_instance_valid(_nexus_console) and _nexus_console.has_method("handle_pointer"):
		if _nexus_console.handle_pointer(event):
			get_viewport().set_input_as_handled()
			return
	if _current_view in [&"combat",&"field",&"location_vendor"] and is_instance_valid(_nexus_console) and _nexus_console.has_method("handle_touch"):
		if _current_view==&"location_vendor" and event is InputEventScreenDrag:
			if _nexus_console.handle_touch(event): get_viewport().set_input_as_handled()
			return
		if event is InputEventScreenTouch and _nexus_console.handle_touch(event):
			get_viewport().set_input_as_handled()
			return
		if event is InputEventKey and event.pressed and event.keycode in [KEY_ESCAPE,KEY_BACK]:
			if _current_view==&"combat": _nexus_console._act("pause")
			elif _current_view==&"location_vendor": _on_location_vendor_action("back","")
			else: _show_map(_travel.current_location(_life))
			get_viewport().set_input_as_handled()
			return
	if _current_view in [&"missions",&"internet"] and is_instance_valid(_nexus_console) and (event is InputEventScreenTouch or event is InputEventScreenDrag):
		if _nexus_console.handle_touch(event): get_viewport().set_input_as_handled()
		return
	if _is_frontend_console():
		if event is InputEventScreenTouch and _nexus_console.handle_touch(event):
			get_viewport().set_input_as_handled()
			return
		if event is InputEventKey and event.pressed and event.keycode in [KEY_ESCAPE,KEY_BACK]:
			_nexus_console.handle_back()
			get_viewport().set_input_as_handled()
		return
	if _current_view in [&"recruitment",&"missions",&"internet"] and is_instance_valid(_nexus_console) and event is InputEventKey and event.pressed and event.keycode in [KEY_ESCAPE,KEY_BACK]:
		_nexus_console._activate("back")
		get_viewport().set_input_as_handled()
		return
	if is_instance_valid(_transport_authorizer) and _transport_authorizer.is_open():
		# The authorizer owns its modal input. Returning without marking pointer
		# events handled still lets its Control receive drag/touch through
		# _gui_input, while preventing the map or shell from reacting behind it.
		if event is InputEventKey and _transport_authorizer.handle_key(event):
			get_viewport().set_input_as_handled()
		return
	if is_instance_valid(_confirm_overlay) and _confirm_overlay.visible:
		if event is InputEventKey and event.pressed and event.keycode in [KEY_ESCAPE, KEY_BACK]:
			_cancel_confirmation()
			get_viewport().set_input_as_handled()
			return
		# The scrim owns the modal layer, so route pointer/touch input here as
		# well as through _gui_input. This keeps the hold gesture reliable when a
		# parent container or a platform window consumes the original event.
		var fingerprint_rect: Rect2 = _confirm_fingerprint.get_global_rect() if is_instance_valid(_confirm_fingerprint) else Rect2()
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed and fingerprint_rect.has_point(event.position):
				_confirm_fingerprint.begin_hold()
				get_viewport().set_input_as_handled()
				return
			if not event.pressed and is_instance_valid(_confirm_fingerprint) and _confirm_fingerprint.is_holding():
				_confirm_fingerprint.end_hold()
				get_viewport().set_input_as_handled()
				return
		if event is InputEventScreenTouch:
			if event.pressed and fingerprint_rect.has_point(event.position):
				_confirm_fingerprint.begin_hold()
				get_viewport().set_input_as_handled()
				return
			if not event.pressed and is_instance_valid(_confirm_fingerprint) and _confirm_fingerprint.is_holding():
				_confirm_fingerprint.end_hold()
				get_viewport().set_input_as_handled()
				return
		if event is InputEventKey and event.keycode in [KEY_SPACE, KEY_ENTER]:
			if event.pressed and not event.echo:
				_confirm_fingerprint.begin_hold()
			elif not event.pressed:
				_confirm_fingerprint.end_hold()
			get_viewport().set_input_as_handled()
			return
	if _current_view == &"transition" and event is InputEventKey and event.pressed and event.keycode in [KEY_ESCAPE, KEY_BACK]:
		_close_transition()
		get_viewport().set_input_as_handled()
		return
	if not _game_entered or not _current_view in MAIN_TABS or not is_instance_valid(_content_panel):
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			_gesture_tracking = _content_panel.get_global_rect().has_point(event.position)
			_gesture_start = event.position
		elif _gesture_tracking:
			_finish_tab_gesture(event.position)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_gesture_tracking = _content_panel.get_global_rect().has_point(event.position)
			_gesture_start = event.position
		elif _gesture_tracking:
			_finish_tab_gesture(event.position)


func _finish_tab_gesture(end_position: Vector2) -> void:
	_gesture_tracking = false
	if MAIN_TABS.size() < 2: return
	var travel: Vector2 = end_position - _gesture_start
	if absf(travel.x) < 110.0 or absf(travel.x) < absf(travel.y) * 1.35:
		return
	var current_index: int = MAIN_TABS.find(_current_view)
	if current_index < 0:
		return
	var direction: int = 1 if travel.x < 0.0 else -1
	var next_index: int = posmod(current_index + direction, MAIN_TABS.size())
	_transition_direction = direction
	_open_main_tab(MAIN_TABS[next_index])
	get_viewport().set_input_as_handled()


func _set_current_view(next_view: StringName) -> void:
	var previous_view: StringName = _current_view
	if previous_view == &"transition" and next_view != &"transition":
		_invalidate_scene_transition()
	# Every real window change gets the same visible NEXUS handoff. The first
	# menu render has no change to animate, while menu <-> game and all
	# frontend screens still get a deliberate transition.
	if previous_view != next_view and is_instance_valid(_transition_director) and previous_view != &"transition" and next_view != &"transition":
		if next_view in [&"hub", &"character", &"equipment_slot", &"cyberware_slot", &"recruitment", &"missions", &"internet", &"map", &"field", &"location_vendor", &"combat", &"menu", &"creator", &"theme_calibration", &"load_game", &"settings", &"store"]:
			_transition_director.cancel()
		elif not _console_handoff:
			_start_view_transition(next_view)
	_console_handoff = false
	if _current_view != next_view:
		if not _navigating_back and _current_view != &"transition":
			_view_history.append(_current_view)
			if _view_history.size() > 24:
				_view_history.pop_front()
		_current_view = next_view
	if is_instance_valid(_window_backdrop):
		_window_backdrop.set_mode(str(next_view))
	if is_instance_valid(_ambient_telemetry):
		_ambient_telemetry.visible = next_view == &"hub"
	if _game_entered:
		_apply_view_backdrop(next_view)
	_set_map_fullscreen(next_view == &"map")
	_apply_music_for_view(next_view)
	_refresh_navigation_state()


func _apply_music_for_view(view_id: StringName) -> void:
	if _audio == null:
		return
	# Transitions and modal confirmation layers never restart the soundtrack.
	if view_id == &"transition" or view_id == &"combat_warning":
		return
	var context: StringName = &"gameplay"
	match view_id:
		&"menu", &"load_game", &"store":
			context = &"menu"
		&"settings":
			context = &"gameplay" if _game_entered else &"menu"
		&"creator":
			context = &"creator"
		&"theme_calibration":
			# Theme calibration reached from a new game belongs to character
			# creation; from inside a life it keeps the gameplay playlist.
			context = &"gameplay" if _game_entered else (&"menu" if _theme_return_view == &"settings" else &"creator")
		_: 
			context = &"gameplay"
	_audio.play_music_for_context(context)


func _set_map_fullscreen(active: bool) -> void:
	_map_fullscreen = active
	if not is_instance_valid(_content_panel):
		return
	if is_instance_valid(_top_chrome):
		_top_chrome.visible = not active and _game_entered
	if is_instance_valid(_bottom_nav):
		_bottom_nav.visible = not active and _game_entered
	if is_instance_valid(_status_label):
		_status_label.visible = not active
	if is_instance_valid(_global_overlay):
		_global_overlay.visible = not active
	if is_instance_valid(_window_backdrop):
		_window_backdrop.visible = not active
	if is_instance_valid(_content_margin):
		for side: String in ["left", "top", "right", "bottom"]:
			_content_margin.add_theme_constant_override("margin_" + side, 0 if active else 18)
	var panel_alpha: float = 0.10 if active else (0.62 if _current_view == &"hub" else 0.92)
	_content_panel.add_theme_stylebox_override("panel", _panel_style(Color(COLOR_BACKGROUND, panel_alpha), COLOR_LINE if not active else Color(COLOR_LINE, 0.35), 1, 4))


func _go_back() -> void:
	if _current_view==&"location_vendor":
		_on_location_vendor_action("back","")
		return
	if _current_view==&"combat" and is_instance_valid(_nexus_console) and _nexus_console.has_method("simulation_ready"):
		_nexus_console._act("pause")
		return
	if _view_history.is_empty():
		if _game_entered:
			_show_hub()
		else:
			_show_menu()
		return
	var target: StringName = _view_history.pop_back()
	_navigating_back = true
	_open_view(target)
	_navigating_back = false
	_refresh_navigation_state()


func _open_view(view_id: StringName) -> void:
	match view_id:
		&"menu": _show_menu()
		&"creator": _show_character_creator()
		&"theme_calibration": _show_theme_calibration(_theme_return_view, true)
		&"load_game": _show_load_game()
		&"store": _show_store()
		&"hub": _show_hub()
		&"missions": _show_missions()
		&"internet": _show_internet(_internet_destination,str(_internet_context.get("id","")))
		&"recruitment": _show_recruitment()
		&"nia": _show_nia()
		&"notifications": _show_notifications()
		&"messages": _show_messages()
		&"news": _show_news()
		&"character": _show_character()
		&"armory", &"equipment_slot": _show_armory()
		&"neural", &"cyberware_slot": _show_neural()
		&"map": _show_map()
		&"field": _show_field()
		&"location_vendor": _show_location_vendor(_shop_vendor)
		&"settings": _show_settings()
		&"developer": _show_developer()
		_: _show_hub() if _game_entered else _show_menu()


func _open_main_tab(view_id: StringName) -> void:
	var current_index: int = MAIN_TABS.find(_current_view)
	var next_index: int = MAIN_TABS.find(view_id)
	if current_index >= 0 and next_index >= 0:
		_transition_direction = 1 if next_index > current_index or (current_index == MAIN_TABS.size() - 1 and next_index == 0) else -1
	match view_id:
		&"hub": _show_hub()
		&"armory": _show_armory()
		&"neural": _show_neural()
		&"character": _show_character()


func _return_to_menu() -> void:
	if not _game_entered:
		_show_menu()
		return
	if _menu_exit_in_progress:
		return
	_ask_confirmation("SALIR AL MENÚ", "Se guardará la vida actual antes de volver al menú principal.", _return_to_menu_confirmed)


func _return_to_menu_confirmed() -> void:
	if _menu_exit_in_progress:
		return
	_menu_exit_in_progress = true
	_show_loading_overlay("GUARDANDO PARTIDA", "Un momento antes de volver al menú.")
	await get_tree().process_frame
	var saved: Dictionary = _saves.save_life(_life, _life.revision) if _life != null and _life.player != null else {"ok": true}
	await _hide_loading_overlay()
	if not saved.get("ok", false):
		_frontend_message("No se pudo guardar. Sigues en tu partida y puedes reintentar.")
		_menu_exit_in_progress = false
		return
	_view_history.clear()
	_show_menu()
	_menu_exit_in_progress = false


func _build_shell() -> void:
	_load_typography()
	if _audio != null:
		_audio.attach(self)
	_backdrop_image = TextureRect.new()
	_backdrop_image.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_backdrop_image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_backdrop_image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_backdrop_image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_backdrop_image)
	_set_backdrop(MENU_BACKDROP)
	_backdrop_tint = ColorRect.new()
	_backdrop_tint.color = Color("07101bd0")
	_backdrop_tint.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_backdrop_tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_backdrop_tint)
	_global_overlay = CyberOverlay.new()
	_global_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_global_overlay.apply_theme(_theme_palette)
	add_child(_global_overlay)
	_ambient_telemetry = NexusAmbientTelemetry.new()
	_ambient_telemetry.name = "NexusAmbientTelemetry"
	_ambient_telemetry.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ambient_telemetry.apply_theme(_theme_palette)
	add_child(_ambient_telemetry)
	var safe_root := MarginContainer.new()
	safe_root.name = "SafeArea"
	safe_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(safe_root)
	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 12)
	safe_root.add_child(layout)
	_top_chrome = _build_top_chrome()
	layout.add_child(_top_chrome)
	_content_panel = PanelContainer.new()
	_content_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_content_panel.add_theme_stylebox_override("panel", _panel_style(Color(COLOR_BACKGROUND, 0.92), COLOR_LINE, 1, 4))
	layout.add_child(_content_panel)
	_window_backdrop = CyberWindowBackdrop.new()
	_window_backdrop.apply_theme(_theme_palette)
	_content_panel.add_child(_window_backdrop)
	_content_margin = MarginContainer.new()
	for side: String in ["left", "top", "right", "bottom"]:
		_content_margin.add_theme_constant_override("margin_" + side, 18)
	_content_panel.add_child(_content_margin)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_content_margin.add_child(scroll)
	_content = VBoxContainer.new()
	_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content.add_theme_constant_override("separation", 14)
	scroll.add_child(_content)
	_status_label = _make_label(_localization.text("status.ready"), 14, COLOR_MUTED)
	_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	layout.add_child(_status_label)
	_bottom_nav = _build_bottom_nav()
	layout.add_child(_bottom_nav)
	_transition_director = NexusTransitionDirector.new()
	_transition_director.name = "NexusTransitionDirector"
	_transition_director.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_transition_director)
	_transition_director.apply_theme(_theme_palette)
	_build_confirmation_overlay()
	_build_transport_authorizer()


func _build_transport_authorizer() -> void:
	_transport_authorizer = NexusTransportAuthorizerScript.new()
	_transport_authorizer.name = "NexusTransportAuthorizer"
	_transport_authorizer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_transport_authorizer.z_index = 1000
	_transport_authorizer.apply_theme(_theme_palette)
	_transport_authorizer.authorized.connect(_on_transport_authorized)
	_transport_authorizer.cancelled.connect(_on_transport_authorization_cancelled)
	add_child(_transport_authorizer)


func _load_typography() -> void:
	_font_display = NexusTheme.font_display()
	_font_body = NexusTheme.font_body()
	_font_mono = NexusTheme.font_mono()


func _start_view_transition(next_view: StringName) -> void:
	if not is_instance_valid(_transition_director):
		return
	var kind: StringName = &"tab"
	if next_view in [&"map", &"field"] or str(next_view).begins_with("MAPA"):
		kind = &"map"
	elif next_view in [&"combat_warning", &"combat"]:
		kind = &"combat"
	_transition_director.play(kind, "NEXUS LINK // %s" % str(next_view).to_upper(), _transition_direction, _transition_snapshot(next_view))


func _transition_snapshot(next_view: StringName) -> Dictionary:
	var snapshot: Dictionary = {
		"destination": str(next_view).to_upper(),
		"theme": NexusTheme.label(_theme_id),
		"clock": "DAY --  --:--",
		"location": "NEXUS NODE",
		"life": "LIFE --------",
		"revision": 0,
		"neural_stability": 100.0,
		"credits": 0,
		"event_sequence": 0,
	}
	if _clock != null:
		snapshot["clock"] = _clock.formatted_time()
	if _life != null:
		snapshot["life"] = "LIFE " + _life.life_id.left(8)
	snapshot["revision"] = _life.revision if _life != null else 0
	if _life != null and _life.player != null and _life.player.neural != null:
		snapshot["neural_stability"] = 100.0 - float(_life.player.neural.stress)
	if _economy != null and _life != null:
		snapshot["credits"] = int(_economy.credits(_life))
	if _events != null:
		snapshot["event_sequence"] = _events.sequence()
	if _travel != null and _life != null and _player_data != null:
		var location_id: String = _travel.current_location(_life)
		var location: Dictionary = _player_data.location(location_id)
		snapshot["location"] = _localization.text(str(location.get("label_key", "map.unknown")), location_id) if _localization != null else location_id
	return snapshot


func _show_loading_overlay(title_text: String, detail_text: String) -> void:
	if _is_frontend_console():
		_nexus_console.show_loading(title_text,detail_text)
		return
	if not is_instance_valid(_transition_director):
		return
	_transition_director.show_loading(title_text, detail_text, _transition_snapshot(_current_view))


func _hide_loading_overlay() -> void:
	if _is_frontend_console():
		await get_tree().create_timer(0.12).timeout
		if _is_frontend_console(): _nexus_console.close_modal()
		return
	if not is_instance_valid(_transition_director):
		return
	await _transition_director.hide_loading()


func _build_confirmation_overlay() -> void:
	_confirm_overlay = Control.new()
	_confirm_overlay.name = "CyberConfirmation"
	_confirm_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# PASS lets the fingerprint child receive the press/release while the
	# overlay still blocks the underlying Nexus UI.
	_confirm_overlay.mouse_filter = Control.MOUSE_FILTER_PASS
	_confirm_overlay.visible = false
	add_child(_confirm_overlay)
	var scrim := ColorRect.new()
	scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scrim.color = Color("01040bd9")
	scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_confirm_overlay.add_child(scrim)
	_confirm_grid = CyberOverlay.new()
	_confirm_grid.name = "ConfirmationGrid"
	_confirm_grid.accent = COLOR_MAGENTA
	_confirm_grid.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_confirm_grid.apply_theme(_theme_palette)
	_confirm_overlay.add_child(_confirm_grid)
	_confirm_scanline = ColorRect.new()
	_confirm_scanline.color = Color("d62d6530")
	_confirm_scanline.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_confirm_scanline.offset_top = 0.0
	_confirm_scanline.offset_bottom = 3.0
	_confirm_scanline.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_confirm_overlay.add_child(_confirm_scanline)
	_confirm_panel = PanelContainer.new()
	_confirm_panel.set_anchors_preset(Control.PRESET_CENTER)
	_confirm_panel.offset_left = -245.0
	_confirm_panel.offset_right = 245.0
	_confirm_panel.offset_top = -286.0
	_confirm_panel.offset_bottom = 286.0
	_confirm_panel.add_theme_stylebox_override("panel", _panel_style(Color("06131bf5"), COLOR_MAGENTA, 2, 12))
	_confirm_overlay.add_child(_confirm_panel)
	var margin := MarginContainer.new()
	for side: String in ["left", "top", "right", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 24)
	_confirm_panel.add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	margin.add_child(column)
	column.add_child(_make_label("NEXUS // CONFIRMACIÓN DE PROTOCOLO", 11, COLOR_CYAN))
	_confirm_title = _make_label("CONFIRMAR ACCIÓN", 25, COLOR_TEXT)
	_confirm_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_confirm_title)
	_confirm_line = ColorRect.new()
	_confirm_line.color = COLOR_MAGENTA
	_confirm_line.custom_minimum_size.y = 2.0
	column.add_child(_confirm_line)
	_confirm_message = _make_label("", 16, COLOR_MUTED)
	_confirm_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_confirm_message.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(_confirm_message)
	var hint := _make_mono_label("PROTOCOLO REVERSIBLE // MANTÉN LA HUELLA 0.8 S", 10, Color("5e7b8a"))
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(hint)
	var fingerprint_center := CenterContainer.new()
	fingerprint_center.custom_minimum_size.y = 194.0
	fingerprint_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(fingerprint_center)
	_confirm_fingerprint = NexusFingerprintPad.new()
	_confirm_fingerprint.name = "FingerprintPad"
	_confirm_fingerprint.apply_theme(_theme_palette)
	_confirm_fingerprint.decision_committed.connect(_on_fingerprint_committed)
	_confirm_fingerprint.hold_cancelled.connect(_on_fingerprint_hold_cancelled)
	fingerprint_center.add_child(_confirm_fingerprint)
	_confirm_state_label = _make_mono_label("DECISIÓN // SI // LISTO PARA EJECUTAR", 11, COLOR_CYAN)
	_confirm_state_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_confirm_state_label)
	_confirm_decision_button = _make_button("DECISIÓN // SI", _toggle_confirmation_decision, 58.0)
	column.add_child(_confirm_decision_button)


func _ask_confirmation(title_text: String, message: String, confirmed_callback: Callable) -> void:
	if _is_frontend_console():
		_confirm_action = confirmed_callback
		_nexus_console.show_confirmation(title_text,message)
		return
	if not is_instance_valid(_confirm_overlay):
		return
	_confirm_action = confirmed_callback
	_confirm_decision = &"yes"
	if is_instance_valid(_confirm_fingerprint):
		_confirm_fingerprint.set_decision(_confirm_decision)
	_refresh_confirmation_decision()
	_confirm_title.text = title_text
	_confirm_message.text = message
	_confirm_overlay.visible = true
	_confirm_overlay.modulate = Color(1.0, 1.0, 1.0, 0.0)
	_confirm_panel.scale = Vector2(0.96, 0.96)
	if _confirm_scan_tween != null and _confirm_scan_tween.is_valid():
		_confirm_scan_tween.kill()
	_confirm_scanline.position.y = 0.0
	var visual_tokens: Dictionary = _theme_palette.get("visual_tokens", {})
	var motion_speed: float = maxf(float(visual_tokens.get("motion_speed", 1.0)), 0.01)
	_confirm_scan_tween = create_tween().set_loops()
	_confirm_scan_tween.tween_property(_confirm_scanline, "position:y", get_viewport_rect().size.y, 0.85 / motion_speed)
	_confirm_scan_tween.tween_property(_confirm_scanline, "position:y", 0.0, 0.06 / motion_speed)
	var tween := create_tween().set_parallel(true)
	tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(_confirm_overlay, "modulate:a", 1.0, 0.22 / motion_speed)
	tween.tween_property(_confirm_panel, "scale", Vector2.ONE, 0.28 / motion_speed)


func _accept_confirmation() -> void:
	var callback := _confirm_action
	_close_confirmation()
	if callback.is_valid():
		callback.call()


func _cancel_confirmation() -> void:
	_close_confirmation()


func _toggle_confirmation_decision() -> void:
	_confirm_decision = &"no" if _confirm_decision == &"yes" else &"yes"
	_refresh_confirmation_decision()


func _refresh_confirmation_decision() -> void:
	if not is_instance_valid(_confirm_decision_button):
		return
	var rejecting: bool = _confirm_decision == &"no"
	var state_color: Color = COLOR_DANGER if rejecting else COLOR_CYAN
	_confirm_decision_button.text = "DECISIÓN // NO // RECHAZAR" if rejecting else "DECISIÓN // SI // EJECUTAR"
	_confirm_decision_button.add_theme_color_override("font_color", state_color)
	_confirm_decision_button.add_theme_color_override("font_hover_color", COLOR_TEXT)
	_confirm_decision_button.add_theme_stylebox_override("normal", _panel_style(Color(COLOR_SURFACE, 0.88), state_color, 1, 0))
	_confirm_decision_button.add_theme_stylebox_override("hover", _panel_style(Color(COLOR_SURFACE, 0.94), state_color, 2, 0))
	_confirm_decision_button.add_theme_stylebox_override("pressed", _panel_style(Color(COLOR_SURFACE, 0.98), state_color, 2, 0))
	if is_instance_valid(_confirm_fingerprint):
		_confirm_fingerprint.set_decision(_confirm_decision)
	if is_instance_valid(_confirm_state_label):
		_confirm_state_label.text = "DECISIÓN // NO // SE RECHAZARÁ" if rejecting else "DECISIÓN // SI // LISTO PARA EJECUTAR"
		_confirm_state_label.add_theme_color_override("font_color", state_color)


func _on_fingerprint_hold_cancelled() -> void:
	if is_instance_valid(_confirm_state_label):
		_confirm_state_label.text = "LECTURA INCOMPLETA // MANTÉN EL CONTACTO"


func _on_fingerprint_committed(decision: StringName) -> void:
	if decision == &"no":
		_close_confirmation()
		if is_instance_valid(_status_label):
			_status_label.text = "PROTOCOLO RECHAZADO // SIN CAMBIOS"
		return
	_accept_confirmation()


func _close_confirmation() -> void:
	if _is_frontend_console(): _nexus_console.close_modal()
	_confirm_action = Callable()
	if is_instance_valid(_confirm_fingerprint):
		_confirm_fingerprint.reset_hold()
	if _confirm_scan_tween != null and _confirm_scan_tween.is_valid():
		_confirm_scan_tween.kill()
	_confirm_scan_tween = null
	if is_instance_valid(_confirm_overlay):
		_confirm_overlay.visible = false


func _apply_safe_area() -> void:
	var safe_root: MarginContainer = get_node_or_null("SafeArea")
	if safe_root == null:
		return
	var margin: int = 18
	if OS.has_feature("mobile"):
		var safe: Rect2i = DisplayServer.get_display_safe_area()
		var window_size: Vector2i = DisplayServer.window_get_size()
		var logical_size: Vector2 = get_viewport_rect().size
		var scale_x: float = logical_size.x / maxf(float(window_size.x), 1.0)
		var scale_y: float = logical_size.y / maxf(float(window_size.y), 1.0)
		safe_root.add_theme_constant_override("margin_left", maxi(int(safe.position.x * scale_x), margin))
		safe_root.add_theme_constant_override("margin_top", maxi(int(safe.position.y * scale_y), margin))
		safe_root.add_theme_constant_override("margin_right", maxi(int((window_size.x - safe.end.x) * scale_x), margin))
		safe_root.add_theme_constant_override("margin_bottom", maxi(int((window_size.y - safe.end.y) * scale_y), margin))
	else:
		for side: String in ["left", "top", "right", "bottom"]:
			safe_root.add_theme_constant_override("margin_" + side, margin)


func _is_frontend_console() -> bool:
	return is_instance_valid(_nexus_console) and _nexus_console.get_script() == FrontendConsoleScript


func _frontend_snapshot(view: StringName) -> Dictionary:
	var values := {}
	for key: String in ["master_volume","music_volume","sfx_volume","ui_volume","haptics_intensity","screen_shake","flash_intensity","glitch_intensity"]:
		values[key] = _settings.get(key)
	var data := {"view":str(view),"language":_settings.language,"settings":values,"settings_tab":_frontend_settings_tab,"in_game":_game_entered,"theme":_theme_id,"theme_preview":_theme_preview_id,"alias":_life.player.character_name if _life != null and _life.player != null else "","hero_gender":_life.player.gender if _life != null and _life.player != null else "masculine"}
	data["return_focus"] = str(_frontend_focus.get(str(view),""))
	if view == &"creator":
		var design := PlayerAppearanceCatalog.definition(_creator_appearance,_creator_gender)
		data.merge({"portrait":_creator_portrait(),"body":PlayerAppearanceCatalog.body(_creator_appearance),"gender":_creator_gender,"appearance_id":_creator_appearance,"design_label":design.label,"design_description":design.description,"designs":PlayerAppearanceCatalog.choices(_creator_gender),"full_body_preview":_creator_full_body,"name":_creator_name})
	data["hero_appearance"] = _life.player.appearance_id if _life != null and _life.player != null else ""
	if view == &"load_game":
		var lives := []
		for life_id: String in _saves.list_life_ids():
			var loaded := _saves.load_life(life_id)
			var entry := {"id":life_id,"ok":bool(loaded.get("ok",false)),"current":_life != null and life_id == _life.life_id}
			if loaded.get("ok",false):
				var life: LifeState = loaded.life
				if life.player.character_name.strip_edges().is_empty(): continue
				var location := _player_data.location(_travel.current_location(life))
				entry.merge({"name":life.player.character_name if not life.player.character_name.is_empty() else "Sin nombre","level":life.player.level,"portrait":_player_portrait(life.player),"location":_localization.text(str(location.get("label_key",""))),"clock":WorldClock.new(life.total_minutes).formatted_time()})
				entry["clock"] = ("DÍA %02d · %02d:%02d" if _settings.language == "es" else "DAY %02d · %02d:%02d") % [int(life.total_minutes/1440)+1,int(life.total_minutes/60)%24,life.total_minutes%60]
				var art_path := str(location.get("image",""))
				if ResourceLoader.exists(art_path): entry["location_art"] = load(art_path)
			lives.append(entry)
		lives.sort_custom(func(a: Dictionary,b: Dictionary):
			if bool(a.get("current",false)) != bool(b.get("current",false)): return bool(a.get("current",false))
			var at := FileAccess.get_modified_time(_saves.life_main_path(str(a.id))) if a.get("ok",false) else 0
			var bt := FileAccess.get_modified_time(_saves.life_main_path(str(b.id))) if b.get("ok",false) else 0
			return at > bt if at != bt else str(a.id) < str(b.id)
		)
		data["lives"] = lives
	return data


func _mount_frontend(view: StringName) -> void:
	_set_frontend(true)
	var console = FrontendConsoleScript.new()
	console.setup(_frontend_snapshot(view),_theme_palette)
	console.action_requested.connect(_frontend_action)
	console.sound_requested.connect(func(sound: StringName): _audio.play_ui(sound))
	_nexus_console = console
	add_child(console)
	move_child(console,_transition_director.get_index())
	get_node("SafeArea").visible = false
	_global_overlay.visible = false
	_ambient_telemetry.visible = false
	_window_backdrop.visible = false
	_backdrop_image.visible = false
	_backdrop_tint.visible = false
	_status_label.text = ""
	_screen_title.text = "CYBER CITY 2099"


func _frontend_message(message: String, error := true) -> void:
	if _is_frontend_console(): _nexus_console.set_message(message,error)
	elif is_instance_valid(_status_label): _status_label.text = message


func _frontend_action(action: String, params: Dictionary) -> void:
	if not _is_frontend_console(): return
	if action == "confirm": _accept_confirmation(); return
	if action == "cancel": _cancel_confirmation(); return
	if _frontend_busy: return
	if action != "back" and _nexus_console.targets.has(action): _frontend_focus[str(_current_view)] = action
	if action == "name": _creator_name = str(params.value); return
	if action == "volume":
		if not str(params.key) in ["master_volume","music_volume","sfx_volume","ui_volume"]: return
		_settings.set(str(params.key),clampf(float(params.value),0,1))
		_audio.apply_settings(_settings)
		_settings_timer.start()
		return
	var parts := action.split(":")
	if parts.size() > 1:
		match parts[0]:
			"life": _load_life_into_session(parts[1])
			"gender":
				if not parts[1] in ["masculine","feminine"]: return
				if _creator_gender == parts[1]: return
				_creator_gender = parts[1]
				_creator_appearance = str(_creator_appearance_by_gender.get(_creator_gender,PlayerAppearanceCatalog.ids(_creator_gender)[0]))
				_show_character_creator()
			"design":
				if not parts[1] in PlayerAppearanceCatalog.ids(_creator_gender): return
				_creator_appearance = parts[1]
				_creator_appearance_by_gender[_creator_gender] = _creator_appearance
				_show_character_creator()
			"theme": _preview_theme(parts[1])
			"tab": _frontend_settings_tab = parts[1]; _show_settings()
			"language": _on_language_selected(0 if parts[1] == "es" else 1)
			"setting":
				if parts.size() != 3 or not parts[1] in ["haptics_intensity","screen_shake","flash_intensity","glitch_intensity"]: return
				_settings.set(parts[1],int(parts[2]))
				_apply_theme_tokens(_theme_id,false)
				_show_settings()
				_save_settings()
		return
	match action:
		"continue": _continue_game()
		"new": _begin_new_game()
		"load": _show_load_game()
		"settings": _frontend_settings_tab = "audio"; _show_settings()
		"store": _show_store()
		"appearance": _show_theme_calibration(&"settings")
		"apply": _apply_theme_calibration()
		"create": _confirm_character()
		"preview": _creator_full_body = not _creator_full_body; _show_character_creator()
		"save": _manual_save_life()
		"menu": _return_to_menu()
		"exit": _ask_confirmation("SALIR DEL JUEGO","Se guardará tu progreso antes de cerrar.",_quit_application)
		"motion":
			_settings.reduced_motion = not _settings.reduced_motion
			_apply_theme_tokens(_theme_id,false)
			_show_settings()
			_save_settings()
		"back":
			if _current_view == &"creator":
				if _creator_full_body:
					_creator_full_body = false
					_show_character_creator()
				else: _leave_creator()
			elif _current_view == &"theme_calibration": _cancel_theme_calibration()
			else: _go_back()


func _quit_application() -> void:
	if _frontend_busy: return
	_frontend_busy = true
	_show_loading_overlay("CERRANDO","Guardando tu progreso.")
	await get_tree().process_frame
	var settings_result := _saves.save_settings(_settings)
	var life_result: Dictionary = _saves.save_life(_life,_life.revision) if _life != null and _life.player != null else {"ok":true}
	if not settings_result.get("ok",false) or not life_result.get("ok",false):
		await _hide_loading_overlay()
		_frontend_busy = false
		_frontend_message("No se pudo guardar. El juego sigue abierto para que puedas reintentar.")
		return
	get_tree().quit()


func _show_menu() -> void:
	_set_current_view(&"menu")
	_view_history.clear()
	_clear_content()
	_game_entered = false
	_mount_frontend(&"menu")


func _continue_game() -> void:
	if _life.player == null or _life.player.character_name.strip_edges().is_empty():
		_begin_new_game()
		return
	_game_entered = true
	if _life.active_encounter is Dictionary and str(_life.active_encounter.get("rules_version",""))=="scene_combat_v3":
		_scene_encounter_context=Dictionary(_life.active_encounter.get("world_context",{})).duplicate(true)
		_combat=null
		_show_combat()
		return
	var pending: Dictionary = _life.player.world.travel.get("pending_map_encounter",{})
	if not pending.is_empty() and str(pending.get("location_id",""))==_travel.current_location(_life):
		_finish_transport_transition()
		return
	_show_hub()


func _begin_new_game() -> void:
	if _life != null and _life.player != null and not _life.player.character_name.strip_edges().is_empty():
		_ask_confirmation("NUEVA PARTIDA", "Se creará una nueva vida. La vida guardada actual se conservará, pero cambiarás de sesión.", _begin_new_game_confirmed)
		return
	_begin_new_game_confirmed()


func _begin_new_game_confirmed() -> void:
	_creator_gender = "masculine"
	_creator_appearance = "ren"
	_creator_appearance_by_gender = {"masculine":"ren","feminine":"yuna"}
	_creator_full_body = false
	_creator_name = ""
	_show_theme_calibration(&"creator")


func _show_theme_calibration(return_view: StringName = &"creator", preserve_preview: bool = false) -> void:
	if not preserve_preview:
		_theme_return_view = return_view
		_theme_before_preview_id = _theme_id
		_theme_preview_id = _theme_id
	_set_current_view(&"theme_calibration")
	_clear_content()
	_mount_frontend(&"theme_calibration")


func _make_theme_card(theme_id: String) -> Button:
	var palette: Dictionary = NexusTheme.palette(theme_id)
	var selected: bool = theme_id == _theme_preview_id
	var card := Button.new()
	var primary_hex: String = palette.get("primary", COLOR_CYAN).to_html(false).to_upper()
	card.text = "%s\n\n%s\nPRIMARY  //  #%s" % [NexusTheme.label(theme_id), NexusTheme.description(theme_id), primary_hex]
	card.custom_minimum_size = Vector2(0.0, 156.0)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.alignment = HORIZONTAL_ALIGNMENT_LEFT
	card.focus_mode = Control.FOCUS_NONE
	card.add_theme_font_size_override("font_size", 12)
	if _font_body != null:
		card.add_theme_font_override("font", _font_body)
	var background: Color = palette.get("surface", COLOR_SURFACE)
	var border: Color = palette.get("primary", COLOR_CYAN)
	card.add_theme_stylebox_override("normal", _panel_style(background.darkened(0.12) if not selected else background, border if selected else palette.get("line", COLOR_LINE), 2 if selected else 1, 9))
	card.add_theme_stylebox_override("hover", _panel_style(background, palette.get("highlight", border), 2, 0))
	card.add_theme_color_override("font_color", palette.get("text_primary", COLOR_TEXT))
	card.add_theme_color_override("font_hover_color", palette.get("highlight", COLOR_TEXT))
	card.pressed.connect(func() -> void: _preview_theme(theme_id))
	var strip := ColorRect.new()
	strip.set_anchors_preset(Control.PRESET_TOP_WIDE)
	strip.offset_left = 12.0
	strip.offset_right = -12.0
	strip.offset_top = 8.0
	strip.offset_bottom = 12.0
	strip.color = palette.get("primary", COLOR_CYAN)
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(strip)
	var swatches := HBoxContainer.new()
	swatches.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	swatches.offset_left = 12.0
	swatches.offset_right = -12.0
	swatches.offset_top = -18.0
	swatches.offset_bottom = -10.0
	swatches.add_theme_constant_override("separation", 6)
	swatches.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for role: String in ["primary", "secondary", "warning", "success"]:
		var swatch := ColorRect.new()
		swatch.custom_minimum_size = Vector2(30.0, 5.0)
		swatch.color = palette.get(role, COLOR_CYAN)
		swatch.mouse_filter = Control.MOUSE_FILTER_IGNORE
		swatches.add_child(swatch)
	card.add_child(swatches)
	var fx := CyberButtonFX.new()
	fx.apply_theme(palette)
	card.add_child(fx)
	return card


func _preview_theme(theme_id: String) -> void:
	_theme_preview_id = NexusTheme.sanitize(theme_id)
	_apply_theme_tokens(_theme_preview_id, false)
	_show_theme_calibration(_theme_return_view, true)


func _cancel_theme_calibration() -> void:
	_apply_theme_tokens(_theme_before_preview_id, false)
	if _theme_return_view == &"creator": _show_menu()
	else: _return_from_theme_calibration()


func _return_from_theme_calibration() -> void:
	if _theme_return_view != &"settings":
		_open_view(_theme_return_view)
		return
	# Closing a settings subview is a return, not a new forward visit.
	# Consume its settings entry without adding calibration as the next Back target.
	while not _view_history.is_empty() and _view_history.back() in [&"settings", &"theme_calibration"]:
		_view_history.pop_back()
	var was_navigating_back := _navigating_back
	_navigating_back = true
	_open_view(&"settings")
	_navigating_back = was_navigating_back


func _apply_theme_calibration() -> void:
	var previous := _settings.theme_id
	_settings.theme_id = _theme_preview_id
	var result := _saves.save_settings(_settings)
	if not result.get("ok",false):
		_settings.theme_id = previous
		_frontend_message("No se pudo guardar el tema. Puedes reintentar.")
		return
	_apply_theme_tokens(_theme_preview_id,false)
	_return_from_theme_calibration()


func _show_character_creator() -> void:
	_set_current_view(&"creator")
	_clear_content()
	_mount_frontend(&"creator")


func _leave_creator() -> void:
	if not _creator_name.strip_edges().is_empty():
		_ask_confirmation("DESCARTAR IDENTIDAD", "Se perderán las selecciones sin guardar del creador de personaje.", _show_menu)
		return
	_show_menu()


func _confirm_character() -> void:
	if _frontend_busy: return
	var clean_name := _creator_name.strip_edges()
	if clean_name.length() < 2:
		_frontend_message("El nombre debe tener al menos dos caracteres.")
		return
	var replacing_draft: bool = _life.player == null or _life.player.character_name.strip_edges().is_empty()
	# Build off-session so a failed write cannot turn the draft into a named life.
	var target_life: LifeState = LifeState.from_dict(_life.to_dict(),_life.life_id,_life.revision) if replacing_draft else LifeState.create_new()
	if target_life.player == null: target_life.player = PlayerState.create_default()
	target_life.player.character_name = clean_name
	var created: Dictionary = _progression.create_character(target_life,"street_kid","arriving_in_cyber_city")
	if not created.get("ok",false):
		_frontend_message("No se pudo crear la identidad. Puedes reintentar.")
		return
	target_life.player.character_name = clean_name
	target_life.player.gender = _creator_gender
	target_life.player.appearance_id = PlayerAppearanceCatalog.resolve(_creator_appearance,_creator_gender)
	target_life.player.skin_tone = "original"
	target_life.player.hair_style = 1
	_frontend_busy = true
	_show_loading_overlay("CREANDO IDENTIDAD","Guardando tu partida.")
	await get_tree().process_frame
	var saved: Dictionary = _saves.save_life(target_life,target_life.revision) if replacing_draft else _saves.create_life(target_life)
	await _hide_loading_overlay()
	_frontend_busy = false
	if not saved.get("ok",false):
		_frontend_message("No se pudo guardar. Tu identidad sigue aquí; puedes reintentar.")
		return
	_bind_life_session(target_life)
	_settings.last_life_id = target_life.life_id
	_saves.save_settings(_settings)
	_game_entered = true
	_show_hub()


func _show_load_game() -> void:
	_set_current_view(&"load_game")
	_clear_content()
	_mount_frontend(&"load_game")


func _load_life_into_session(life_id: String) -> void:
	if _game_entered and _life != null and _life.life_id != life_id and _life.player != null and not _life.player.character_name.strip_edges().is_empty():
		_pending_load_life_id = life_id
		_ask_confirmation("CARGAR VIDA", "Se cerrará la sesión actual y se abrirá la vida seleccionada. Se guardará antes de cambiar.", _load_pending_life)
		return
	_load_life_confirmed(life_id)


func _load_pending_life() -> void:
	var life_id: String = _pending_load_life_id
	_pending_load_life_id = ""
	_load_life_confirmed(life_id)


func _load_life_confirmed(life_id: String) -> void:
	if _frontend_busy: return
	_frontend_busy = true
	_show_loading_overlay("ABRIENDO PARTIDA","Recuperando tu progreso.")
	await get_tree().process_frame
	var loaded: Dictionary = _saves.load_life(life_id)
	await _hide_loading_overlay()
	_frontend_busy = false
	if not loaded.get("ok",false):
		_frontend_message("No se pudo abrir esta partida. Puedes elegir otra o crear una nueva.")
		return
	_bind_life_session(loaded["life"])
	_settings.last_life_id = life_id
	_saves.save_settings(_settings)
	_combat = null
	_combat_service.current = null
	_continue_game()


func _bind_life_session(life: LifeState) -> void:
	_life = life
	_operation_selected=""; _operation_filter="tracked"; _operation_page="summary"; _operation_listing=false
	_operation_message=""; _operation_error=false; _operation_retry.clear()
	_internet_context.clear(); _internet_message=""; _internet_error=false; _internet_retry.clear(); _internet_destination="home"; _housing_destination=""
	_work_destination.clear()
	_services["life"] = _life
	var city_bridge: CityEventBridge=_services.get("city_event_bridge")
	if city_bridge!=null: city_bridge.bind_life(_life)
	_clock.reset(_life.total_minutes)
	_random = RandomService.new(_life.world_seed)
	_random.restore(_life.rng_streams)
	_services["random"] = _random
	_action_time.bind_life(_life)
	_action_time.random_service = _random
	_travel.bind_random(_random)
	if _cipher_economy != null: _cipher_economy.reconcile(_life)
	if _recruitment != null: _recruitment.deliver_pending(_life,_saves)


func _show_store() -> void:
	_set_current_view(&"store")
	_clear_content()
	_mount_frontend(&"store")


func _show_hub() -> void:
	_housing_destination=""
	_work_destination.clear()
	var return_focus: String = String(_current_view)
	_set_current_view(&"hub")
	_game_entered = true
	_clear_content()
	_set_frontend(false)
	var location_id: String = _travel.current_location(_life)
	var location: Dictionary = _player_data.location(location_id)
	var account: Dictionary = _recruitment.state()
	var recruit_banner := _living_data.banner(str(account.get("last_banner","banner_corporate")))
	var recruit_member := _living_data.character(str(recruit_banner.get("featured",["crew_iris_vale"])[0]))
	var articles: Array = _news.active_articles(_life)
	var headlines: Array = []
	for article: Dictionary in articles.slice(0, 4):
		headlines.append(_nexus_article_headline(article))
	var images: Array = _available_news_image_paths()
	var advice: Array = _advisor.recommendations(_life, _clock.total_minutes)
	var rec: Dictionary = advice[0] if not advice.is_empty() else {}
	var data: Dictionary = {
		"opened_modules": _nexus_opened_modules.duplicate(),
		"return_focus": return_focus,
		"clock": _clock.formatted_time().replace("DAY", "DÍA"), "alias": _life.player.character_name.to_upper() if not _life.player.character_name.is_empty() else "NX-" + _life.life_id.left(4).to_upper(),
		"portrait": _player_portrait(_life.player),
		"level": _life.player.level, "xp_fraction": clampf(float(_life.player.xp)/maxi(1,_progression.xp_to_next_level(_life.player.level)),0,1),
		"credits": _economy.credits(_life), "stability": 100.0-_life.player.neural.stress,
		"reputation": _life.reputation.get("global",0), "heat": _life.reputation.get("heat",0),
		"location": _localization.text(str(location.get("label_key","")),location_id),
		"map": load(_player_data.global_map_image()), "pity": account.get("pity",0), "cipher": account.get("cipher",0),
		"unread": _notifications.unread_count(_life,_clock.total_minutes), "articles":headlines.slice(1),
		"news_title": headlines[0] if not headlines.is_empty() else "SIN NOTICIAS NUEVAS",
		"advice_title": str(rec.get("title","RED ESTABLE")).to_upper(), "advice":rec.get("reason",""),
		"mission_status":"SIN OPERACIÓN SEGUIDA", "mission_title":"INVESTIGACIONES DISPONIBLES",
		"objective":"Sigue una investigación en Operaciones. Las noticias con historia revelan objetivos.",
	}
	data["map_nodes"] = []
	data["recruitment_character"] = recruit_member.get("character_id","crew_iris_vale")
	data["recruitment_background"] = recruit_banner.get("background_id",data.recruitment_character)
	data["recruitment_figure"] = recruit_banner.get("figure_id",data.recruitment_character)
	data["recruitment_name"] = str(recruit_member.get("name","Iris Vale")).to_upper()
	data["recruitment_category"] = str(recruit_banner.get("category","Corporativo")).to_upper()
	for sector_id: String in _player_data.sector_ids():
		var sector: Dictionary = _player_data.sector(sector_id)
		var anchor: Array = sector.get("global_anchor", [50,50])
		data["map_nodes"].append({"label": _localization.text(str(sector.get("label_key","")),sector_id).to_upper(), "anchor":Vector2(float(anchor[0]),float(anchor[1]))/100.0, "current":sector_id == str(location.get("sector_id",""))})
	if not images.is_empty():
		data["mission_image"] = load(str(images[mini(1,images.size()-1)]))
	if not articles.is_empty():
		data["news_image"] = _nexus_article_image(articles[0])
	for mission: Dictionary in _missions.available(_life):
		if str(mission.get("mission_id","")) != str(_life.missions.get("tracked_id","")): continue
		data["mission_title"] = str(mission.get("title","")).to_upper()
		data["mission_status"] = "OPERACIÓN SEGUIDA"
		var state: Dictionary = mission.get("state",{})
		var stages: Array = mission.get("stages",[])
		data["mission_footer"] = "ETAPA %d/%d\nRECOMPENSA %d CR" % [int(state.get("stage_index",0))+1,maxi(1,stages.size()),int(mission.get("reward_credits",0))]
		if not stages.is_empty(): data["objective"] = Dictionary(stages[clampi(int(state.get("stage_index",0)),0,stages.size()-1)]).get("objective","")
		var target: Dictionary = _player_data.location(str(mission.get("location_id","")))
		data["mission_location"] = _localization.text(str(target.get("label_key","")),"UBICACIÓN NO DISPONIBLE")
		var path: String = str(target.get("image",""))
		if ResourceLoader.exists(path): data["mission_image"] = load(path)
	_nexus_console = NexusConsoleScript.new()
	_nexus_console.setup(data, _theme_palette)
	_nexus_console.navigate.connect(func(destination: StringName) -> void:
		_nexus_opened_modules[String(destination)] = true
		_console_handoff = true
		if destination == &"back": _go_back()
		else: _open_view(destination)
	)
	add_child(_nexus_console)
	move_child(_nexus_console, _transition_director.get_index())
	get_node("SafeArea").visible = false
	_global_overlay.visible = false
	_ambient_telemetry.visible = false


func _nexus_article_headline(article: Dictionary) -> String:
	var title := str(Dictionary(Dictionary(article.get("text", {})).get("es", {})).get("title", ""))
	var sector_name := str(NewsCatalog.SECTOR_NAMES.get(str(article.get("sector_id", "")), ""))
	if not sector_name.is_empty() and title.begins_with(sector_name + " // "):
		title = title.trim_prefix(sector_name + " // ")
	return title.replace(" // PARTE ", " · Parte ")


func _nexus_article_image(article: Dictionary) -> Texture2D:
	var catalog: Variant = JSON.parse_string(FileAccess.get_file_as_string(NEWS_IMAGE_CATALOG))
	if not catalog is Dictionary: return null
	var best_path := ""
	var best_score := 0
	for section: String in ["generated", "generated_extra"]:
		for entry: Dictionary in catalog.get(section, []):
			var score := 0
			if article.get("sector_id", "") in entry.get("sectors", []): score += 10
			for topic: String in article.get("image_topics", article.get("topics", [])):
				if topic in entry.get("topics", []): score += 3
			var path := str(entry.get("file", ""))
			if score > best_score and ResourceLoader.exists(path):
				best_score = score
				best_path = path
	return load(best_path) as Texture2D if not best_path.is_empty() else null


func _show_hub_legacy() -> void:
	_set_current_view(&"hub")
	_game_entered = true
	_clear_content()
	_set_frontend(false)
	_screen_title.text = "NEXUS"
	var player: PlayerState = _life.player
	var unread: int = _notifications.unread_count(_life, _clock.total_minutes) if _notifications != null else 0
	if is_instance_valid(_ambient_telemetry):
		_ambient_telemetry.set_context(_transition_snapshot(&"hub"))
	_content.add_child(_hub_identity_panel(player))
	var primary_row := HBoxContainer.new()
	primary_row.add_theme_constant_override("separation", 10)
	_content.add_child(primary_row)
	var city_panel: Control = _hub_city_panel()
	city_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	city_panel.size_flags_stretch_ratio = 1.42
	primary_row.add_child(city_panel)
	var operations_panel: Control = _hub_operations_panel()
	operations_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	operations_panel.size_flags_stretch_ratio = 1.0
	primary_row.add_child(operations_panel)
	var network_row := HBoxContainer.new()
	network_row.add_theme_constant_override("separation", 10)
	_content.add_child(network_row)
	var internet_panel: Control = _hub_internet_panel()
	internet_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	internet_panel.size_flags_stretch_ratio = 1.2
	network_row.add_child(internet_panel)
	var recruitment_panel: Control = _hub_recruitment_panel()
	recruitment_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	recruitment_panel.size_flags_stretch_ratio = 1.0
	network_row.add_child(recruitment_panel)
	_content.add_child(_hub_nia_panel())
	_status_label.text = "NEXUS ONLINE // %d AVISOS // REV %d" % [unread, _life.revision]


func _hub_identity_panel(player: PlayerState) -> Control:
	var panel := _hub_panel(COLOR_CYAN, 142.0, "Abrir perfil", _show_character)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	_hub_panel_body(panel).add_child(row)
	var portrait := TextureRect.new()
	portrait.custom_minimum_size = Vector2(126, 118)
	portrait.texture = _player_portrait(player)
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(portrait)
	var identity := VBoxContainer.new()
	identity.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(identity)
	identity.add_child(_make_mono_label("NEXUS ID // %s" % _life.life_id.left(8).to_upper(), 9, COLOR_MUTED))
	identity.add_child(_make_display_label(player.character_name.to_upper() if not player.character_name.is_empty() else "AGENTE SIN ALIAS", 21, COLOR_TEXT))
	identity.add_child(_make_mono_label("CLASE // OPERADOR URBANO", 10, COLOR_CYAN))
	identity.add_child(_progress_line("NIVEL %02d // XP %03d" % [player.level, player.xp], clampf(float(player.xp), 0.0, 100.0), COLOR_CYAN))
	identity.add_child(_make_mono_label("TOCAR PLACA // PERFIL", 9, Color(COLOR_CYAN, 0.72)))
	var stats := VBoxContainer.new()
	stats.custom_minimum_size.x = 185.0
	row.add_child(stats)
	stats.add_child(_make_mono_label("CRÉDITOS // %06d" % _economy.credits(_life), 10, COLOR_TEXT))
	stats.add_child(_progress_line("ENERGÍA // %03d" % int(100.0 - player.neural.stress), 100.0 - player.neural.stress, COLOR_CYAN))
	stats.add_child(_progress_line("REPUTACIÓN // %03d" % int(_life.reputation.get("global", 0)), clampf(float(_life.reputation.get("global", 0)), 0.0, 100.0), COLOR_AMBER))
	stats.add_child(_progress_line("AMENAZA // %03d" % int(_life.reputation.get("heat", 0)), clampf(float(_life.reputation.get("heat", 0)), 0.0, 100.0), COLOR_MAGENTA))
	return panel


func _hub_city_panel() -> Control:
	var panel := _hub_panel(COLOR_CYAN, 336.0, "Abrir mapa táctico", _show_map)
	var body: VBoxContainer = _hub_panel_body(panel)
	body.add_child(_make_display_label("CIUDAD", 20, COLOR_CYAN))
	var location_id: String = _travel.current_location(_life)
	var location: Dictionary = _player_data.location(location_id)
	var sector_id: String = str(location.get("sector_id", "sector_street"))
	body.add_child(_make_mono_label("%s // %s // %s" % [sector_id.trim_prefix("sector_").to_upper(), _world_director.weather_id(_life, sector_id).to_upper(), _clock.formatted_time()], 9, COLOR_MUTED))
	var map_preview := TextureRect.new()
	map_preview.custom_minimum_size.y = 225.0
	map_preview.texture = load(_player_data.global_map_image()) as Texture2D
	map_preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	map_preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	map_preview.modulate = Color(0.78, 0.92, 1.0, 0.92)
	map_preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(map_preview)
	body.add_child(_make_mono_label("MAPA TÁCTICO // TOCAR PARA ENLAZAR", 9, Color(COLOR_CYAN, 0.72)))
	return panel


func _hub_operations_panel() -> Control:
	var available: Array = _missions.available(_life)
	var mission: Dictionary = Dictionary(available[0]) if not available.is_empty() else {}
	var operation_action: Callable = _show_missions if not mission.is_empty() else func() -> void: _show_internet("index")
	var panel := _hub_panel(COLOR_MAGENTA, 336.0, "Abrir operaciones", operation_action)
	var body: VBoxContainer = _hub_panel_body(panel)
	body.add_child(_make_display_label("OPERACIONES", 20, COLOR_CYAN))
	if mission.is_empty():
		body.add_child(_make_mono_label("SEÑAL // INVESTIGACIÓN SIN LEER", 9, COLOR_MAGENTA))
		body.add_child(_make_display_label("HISTORIA EN CYBER://INDEX", 16, COLOR_TEXT))
		var news_images: Array = _available_news_image_paths()
		if not news_images.is_empty(): body.add_child(_hub_image(str(news_images[0]), 136.0))
		var copy := _make_label("Una noticia contiene una operación permanente. Léela para revelar objetivo, ubicación y desenlaces.", 12, COLOR_MUTED)
		copy.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		body.add_child(copy)
		body.add_child(_make_mono_label("TOCAR PLACA // REVELAR SEÑAL", 9, Color(COLOR_MAGENTA, 0.72)))
		return panel
	var state: Dictionary = Dictionary(mission.get("state", {}))
	var stages: Array = Array(mission.get("stages", []))
	var stage_index: int = clampi(int(state.get("stage_index", 0)), 0, maxi(stages.size() - 1, 0))
	body.add_child(_make_mono_label(str(state.get("status", "available")).to_upper(), 9, COLOR_MAGENTA))
	body.add_child(_make_display_label(str(mission.get("title", "OPERACIÓN")).to_upper(), 16, COLOR_TEXT))
	var location_id: String = str(mission.get("location_id", ""))
	var image_path: String = str(_player_data.location(location_id).get("image", ""))
	if ResourceLoader.exists(image_path): body.add_child(_hub_image(image_path, 125.0))
	if not stages.is_empty():
		var objective := _make_label(str(Dictionary(stages[stage_index]).get("objective", "")), 12, COLOR_MUTED)
		objective.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		body.add_child(objective)
	body.add_child(_make_mono_label("TOCAR PLACA // OPERACIONES", 9, Color(COLOR_MAGENTA, 0.72)))
	return panel


func _hub_internet_panel() -> Control:
	var panel := _hub_panel(COLOR_CYAN, 250.0, "Abrir Internet", func() -> void: _show_internet("index"))
	var body: VBoxContainer = _hub_panel_body(panel)
	body.add_child(_make_display_label("INTERNET", 19, COLOR_CYAN))
	body.add_child(_make_mono_label("CYBER://INDEX // GHOSTLINE // EXCHANGE", 8, COLOR_MUTED))
	var articles: Array = _news.active_articles(_life)
	var image_paths: Array = _available_news_image_paths()
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 9)
	body.add_child(row)
	if not image_paths.is_empty():
		var image: Control = _hub_image(str(image_paths[1 % image_paths.size()]), 118.0)
		image.custom_minimum_size.x = 140.0
		row.add_child(image)
	var headlines := VBoxContainer.new()
	headlines.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(headlines)
	for index: int in range(mini(3, articles.size())):
		var text_data: Dictionary = Dictionary(Dictionary(Dictionary(articles[index]).get("text", {})).get("es", {}))
		headlines.add_child(_make_mono_label("› " + str(text_data.get("title", "SEÑAL")).left(34), 9, COLOR_TEXT))
	body.add_child(_make_mono_label("RED SEGURA // TOCAR PARA CONECTAR", 9, Color(COLOR_CYAN, 0.72)))
	return panel


func _hub_recruitment_panel() -> Control:
	var panel := _hub_panel(COLOR_MAGENTA, 250.0, "Abrir Recruitment", _show_recruitment)
	var body: VBoxContainer = _hub_panel_body(panel)
	var account_state: Dictionary = _recruitment.state()
	body.add_child(_make_display_label("RECRUITMENT", 19, COLOR_CYAN))
	body.add_child(_make_mono_label("POOL PERMANENTE // PITY %02d/50 // %d CIPHER" % [int(account_state.get("pity", 0)), int(account_state.get("cipher", 0))], 8, COLOR_MUTED))
	var portraits := HBoxContainer.new()
	portraits.add_theme_constant_override("separation", 6)
	body.add_child(portraits)
	var previews: Array = ["yuna", "mara", "lyra"]
	for index: int in range(previews.size()):
		var portrait := TextureRect.new()
		portrait.custom_minimum_size = Vector2(78, 116)
		portrait.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		portrait.texture = PlayerAppearanceCatalog.portrait(str(previews[index]),"feminine")
		portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		portrait.modulate = Color.WHITE if index == 0 else Color(0.76, 0.82, 0.92)
		portraits.add_child(portrait)
	body.add_child(_make_mono_label("POOL ACTIVO // TOCAR PARA ENLAZAR", 9, Color(COLOR_MAGENTA, 0.72)))
	return panel


func _hub_nia_panel() -> Control:
	var panel := _hub_panel(COLOR_CYAN, 132.0, "Abrir análisis de NIA", _show_nia)
	var body: VBoxContainer = _hub_panel_body(panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	body.add_child(row)
	var portrait := TextureRect.new()
	portrait.custom_minimum_size = Vector2(96, 104)
	portrait.texture = VisualAssetRegistry.load_art("nia", "neutral")
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	portrait.modulate = Color(0.64, 0.92, 1.0)
	row.add_child(portrait)
	var recommendations: Array = _advisor.recommendations(_life, _clock.total_minutes)
	var recommendation: Dictionary = Dictionary(recommendations[0]) if not recommendations.is_empty() else {}
	var copy := VBoxContainer.new()
	copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(copy)
	copy.add_child(_make_display_label("NIA // RECOMENDACIÓN", 17, COLOR_CYAN))
	copy.add_child(_make_mono_label(str(recommendation.get("title", "RED ESTABLE")).to_upper(), 10, COLOR_TEXT))
	var reason := _make_label(str(recommendation.get("reason", "No detecto riesgos urgentes.")), 12, COLOR_MUTED)
	reason.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	copy.add_child(reason)
	copy.add_child(_make_mono_label("ANÁLISIS LOCAL // TOCAR PARA AMPLIAR", 9, Color(COLOR_CYAN, 0.72)))
	return panel


func _hub_panel(accent: Color, minimum_height: float, accessible_label: String = "", action: Callable = Callable()) -> PanelContainer:
	var panel := NexusModuleCardScript.new() as NexusModuleCard
	panel.custom_minimum_size.y = minimum_height
	panel.setup(_theme_palette, accent, accessible_label, action)
	var margin := MarginContainer.new()
	margin.name = "BodyMargin"
	for side: String in ["left", "top", "right", "bottom"]: margin.add_theme_constant_override("margin_" + side, 10)
	panel.add_child(margin)
	var body := VBoxContainer.new()
	body.name = "Body"
	body.add_theme_constant_override("separation", 5)
	margin.add_child(body)
	return panel


func _hub_panel_body(panel: PanelContainer) -> VBoxContainer:
	return panel.get_node("BodyMargin/Body") as VBoxContainer


func _hub_image(path: String, minimum_height: float, contain: bool = false) -> TextureRect:
	var image := TextureRect.new()
	image.custom_minimum_size.y = minimum_height
	if ResourceLoader.exists(path): image.texture = load(path) as Texture2D
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED if contain else TextureRect.STRETCH_KEEP_ASPECT_COVERED
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return image


func _hub_image_pair(first_path: String, second_path: String, minimum_height: float) -> HBoxContainer:
	var pair := HBoxContainer.new()
	pair.add_theme_constant_override("separation", 8)
	for path: String in [first_path, second_path]:
		var image := _hub_image(path, minimum_height, true)
		image.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pair.add_child(image)
	return pair


func _show_missions(mission_id: String = "") -> void:
	_set_current_view(&"missions")
	_clear_content()
	_set_frontend(false)
	if not mission_id.is_empty() and not _missions.state_for(_life,mission_id).is_empty():
		_operation_selected=mission_id; _operation_listing=false; _operation_page="summary"
		var status := str(_missions.state_for(_life,mission_id).status)
		_operation_filter="archive" if status in ["completed","failed"] else ("active" if status in ["active","partial"] else "available")
	if not _operation_selected.is_empty() and _missions.state_for(_life,_operation_selected).is_empty():
		_operation_selected=""; _operation_filter="tracked"; _operation_listing=false; _operation_page="summary"
	if _operation_selected.is_empty():
		_operation_selected=str(_life.missions.get("tracked_id",""))
		if _operation_selected.is_empty():
			var entries := _missions.available(_life)
			if not entries.is_empty():
				var first: Dictionary=entries[0]
				for entry: Dictionary in entries:
					if str(entry.state.status) not in ["completed","failed"]: first=entry; break
				_operation_selected=str(first.mission_id)
				var status := str(first.state.status)
				_operation_filter="archive" if status in ["completed","failed"] else ("active" if status in ["active","partial"] else "available")
	var console := OperationsConsoleScript.new()
	console.setup(_operations_snapshot(),_theme_palette)
	console.action_requested.connect(_on_operation_action)
	console.feedback_dismissed.connect(func(cancel_error: bool):
		_operation_message=""
		if cancel_error: _operation_error=false; _operation_retry.clear()
	)
	console.navigate.connect(func(destination: StringName):
		_remember_operations()
		if destination==&"back": _go_back()
		else: _console_handoff=true; _open_view(destination)
	)
	_nexus_console=console
	add_child(console); move_child(console,_transition_director.get_index())
	get_node("SafeArea").visible=false; _global_overlay.visible=false; _ambient_telemetry.visible=false


func _operations_snapshot() -> Dictionary:
	var entries := _missions.available(_life)
	var weather_names := {"clear":"DESPEJADO","rain":"LLUVIA","fog":"NIEBLA","storm":"TORMENTA","blackout":"APAGÓN"}
	var source_names := {"mirage":"Mirage","independent":"Independiente","underground":"Clandestina","faction":"Canal de facción"}
	for entry: Dictionary in entries:
		var location := _player_data.location(str(entry.location_id))
		entry.location_name=_localization.text(str(location.get("label_key","")),"Ubicación no disponible")
		entry.sector_name=NewsCatalog.SECTOR_NAMES.get(str(entry.sector_id),"Ciudad")
		entry.source_name=source_names.get(str(entry.get("source","")),"Fuente no disponible")
		var web_origin := InternetService.Stories.origin(_life,str(entry.mission_id))
		if not web_origin.is_empty():
			if str(entry.state.get("source_news_id","")).begins_with("ghostline:"): entry.source_name="GHOSTLINE · "+str(web_origin.name)
			entry.thread_contact=str(web_origin.name)
			entry.source_caption="VOLVER AL HILO"
		entry.on_site=_travel.current_location(_life)==str(entry.location_id)
		entry.open_now=_travel.is_open(str(entry.location_id),_clock.total_minutes)
		entry.weather_name=weather_names.get(_world_director.weather_id(_life,str(entry.sector_id)),"DESPEJADO")
		entry.security=Dictionary(Dictionary(_life.world_director.get("sectors",{})).get(str(entry.sector_id),{})).get("security",0)
		entry.current_heat=int(_life.reputation.get("heat",0))
		entry.combat_available = ExplorationSceneGraph.HOSTILE_SITES.has(str(entry.location_id)) and not Dictionary(entry.state).has("combat_clearance")
		var path := _player_data.location_view_path(str(entry.location_id),"focus")
		if ResourceLoader.exists(path): entry.image=load(path)
	return {"missions":entries,"selected_id":_operation_selected,"tracked_id":_life.missions.get("tracked_id",""),"filter":_operation_filter,"page":_operation_page,"listing":_operation_listing,"message":_operation_message,"error":_operation_error,"can_retry":not _operation_retry.is_empty(),"clock":_clock.formatted_time().replace("DAY","DÍA"),"unread":_notifications.unread_count(_life,_clock.total_minutes)}


func _remember_operations() -> void:
	if _current_view!=&"missions" or not is_instance_valid(_nexus_console): return
	_operation_selected=_nexus_console.selected_id; _operation_filter=_nexus_console.filter_id
	_operation_page=_nexus_console.page; _operation_listing=_nexus_console.listing
	_operation_message=str(_nexus_console.snapshot.get("message",""))


func _on_operation_action(action: String, mission_id: String, stage: int) -> void:
	_remember_operations()
	if action=="combat":
		_begin_scene_encounter("mission",str(_missions.definition(mission_id).get("location_id","")),mission_id)
		return
	if action=="internet": _show_internet("index"); return
	if action=="source":
		var web_origin := InternetService.Stories.origin(_life,mission_id)
		if not web_origin.is_empty(): _show_internet("story",str(web_origin.id)); return
		var news_id := str(_missions.definition(mission_id).get("source_news_id",""))
		_show_internet("index"); _show_news_article(news_id); return
	if action=="route": _open_mission_route(mission_id); return
	if action=="cancel_error":
		_operation_error=false; _operation_message=""; _operation_retry.clear()
		_nexus_console.refresh(_operations_snapshot()); return
	if action=="retry":
		if _operation_retry.is_empty(): return
		action=str(_operation_retry.action); mission_id=str(_operation_retry.id); stage=int(_operation_retry.stage)
	if action=="cipher":
		_operation_error=not _cipher_economy.reconcile(_life)
		_operation_message="El caso está guardado. Cipher pendiente: puedes reintentar sin repetir la misión." if _operation_error else "Cipher actualizado. La recompensa solo se entrega una vez."
		if not _operation_error: _operation_retry.clear()
		_nexus_console.refresh(_operations_snapshot()); return
	var result := _operations.execute(_life,mission_id,action,stage)
	_operation_error=not bool(result.get("ok",false))
	if result.get("ok",false):
		_operation_retry.clear()
		_operation_message=str(result.get("message","Operación actualizada."))
		if not _cipher_economy.reconcile(_life):
			_operation_error=true
			_operation_message="El caso está guardado. Cipher pendiente: puedes reintentar sin repetir la misión."
			_operation_retry={"action":"cipher","id":mission_id,"stage":stage}
		if action in ["start","track","untrack"]:
			var status := str(_missions.state_for(_life,mission_id).get("status",""))
			_operation_filter="tracked" if action!="untrack" else ("active" if status in ["active","partial"] else "available")
			_nexus_console.filter_id=_operation_filter
		if str(_missions.state_for(_life,mission_id).get("status","")) in ["completed","failed"]:
			_operation_filter="archive"; _operation_page="dossier"
			_nexus_console.filter_id="archive"; _nexus_console.page="dossier"
			_nexus_console.saved_scroll=0
	else:
		var messages := {"save_failed":"No se guardaron los cambios. No se entregó ninguna recompensa.","wrong_location":"Debes llegar a la ubicación de la investigación.","location_closed":"La ubicación está cerrada. Consulta su horario en el mapa.","evidence_required":"Primero reúne las pistas y resuelve la complicación.","mission_not_active":"Inicia la investigación antes de actuar.","mission_finished":"Este expediente ya está cerrado.","already_collected":"Esta pista ya está registrada.","stale_action":"La etapa cambió. Consulta el objetivo actual."}
		_operation_message=messages.get(str(result.get("code","")),"La acción no está disponible en el estado actual.")
		_operation_retry={"action":action,"id":mission_id,"stage":stage} if result.get("code","")=="save_failed" else {}
	if is_instance_valid(_nexus_console) and _current_view==&"missions": _nexus_console.refresh(_operations_snapshot())


func _show_news() -> void:
	_show_internet("index")


func _show_internet(destination: String = "home", id: String = "") -> void:
	_housing_destination=""
	_work_destination.clear()
	_set_current_view(&"internet")
	_clear_content(); _set_frontend(false)
	if _internet==null: _internet=InternetService.new(_living_data,_player_data,_saves,_events,_clock,_travel)
	if _internet_context.is_empty() or str(_internet_context.get("route",""))!=destination or str(_internet_context.get("id",""))!=id:
		var history: Array=_internet_context.get("history",[]).duplicate(true)
		var history_index := int(_internet_context.get("index",-1))
		history=history.slice(0,history_index+1)
		history.append({"route":destination,"id":id,"query":""})
		if history.size()>32: history.pop_front()
		_internet_context={"route":destination,"id":id,"query":"","history":history,"index":history.size()-1,"compare":_internet_context.get("compare",[])}
	_internet_destination=destination
	var console := InternetConsoleScript.new()
	console.setup(_internet_snapshot(),_theme_palette)
	console.context_changed.connect(func(context: Dictionary):
		if str(context.route)!=str(_internet_context.get("route","")) or str(context.id)!=str(_internet_context.get("id","")):
			_internet_message=""; _internet_error=false; _internet_retry.clear()
		_internet_context=context; _internet_destination=str(context.route)
	)
	console.action_requested.connect(_on_internet_action)
	console.social_submitted.connect(func(action: String, id: String, payload: String): _on_internet_action(action,id,0,payload))
	console.navigate.connect(func(target: StringName):
		_internet_context=console.context(); _internet_destination=str(console.route)
		if target==&"back": _go_back()
		else: _console_handoff=true; _open_view(target)
	)
	_nexus_console=console; add_child(console); move_child(console,_transition_director.get_index())
	get_node("SafeArea").visible=false; _global_overlay.visible=false; _ambient_telemetry.visible=false


func _internet_snapshot() -> Dictionary:
	var data := _internet.snapshot(_life,func(key: String, fallback: String): return _localization.text(key,fallback))
	data["context"]=_internet_context; data["message"]=_internet_message; data["error"]=_internet_error; data["can_retry"]=not _internet_retry.is_empty()
	return data


func _on_internet_action(action: String, id: String, _unused: int = 0, supplied_argument: String = "") -> void:
	if is_instance_valid(_nexus_console) and _current_view==&"internet": _internet_context=_nexus_console.context()
	if action.begins_with("link:"): _open_deep_link(action.trim_prefix("link:")); return
	if action.begins_with("mission:"): _show_missions(action.trim_prefix("mission:")); return
	if action=="dismiss": _internet_message=""; _internet_error=false; _internet_retry.clear(); _nexus_console.refresh(_internet_snapshot()); return
	var argument := supplied_argument
	var operation_id := LifeState.create_id()
	if action=="retry":
		if _internet_retry.is_empty(): return
		action=str(_internet_retry.action); id=str(_internet_retry.id); argument=str(_internet_retry.argument); operation_id=str(_internet_retry.operation_id)
	elif action.contains(":"):
		argument=action.get_slice(":",1)
		if action.begins_with("buy_item:"): id=argument; argument=action.get_slice(":",2)
		action=action.get_slice(":",0)
	var route_requested := action=="route"
	var result := _internet.execute(_life,"locate" if route_requested else action,id,argument,operation_id)
	_internet_error=not bool(result.get("ok",false))
	if not _internet_error:
		_internet_retry.clear()
		_internet_message="" if action=="read" else str(result.get("message",""))
		if action in ["social_publish","social_comment"] and is_instance_valid(_nexus_console): _nexus_console.social_committed(action,id)
		if route_requested:
			_housing_destination=id
			_show_map(str(_living_data.property(id).get("location_id",""))); return
		if action=="locate_job":
			_internet_message=""
			_work_destination={"id":id,"location_id":str(result.get("location_id",""))}
			_show_map(str(_work_destination.location_id)); return
	else:
		var errors := {"wrong_location":"Viaja a la vivienda antes de actuar.","location_closed":"El acceso está cerrado. Consulta su horario en el mapa.","closing_soon":"No hay tiempo suficiente antes del cierre.","insufficient_credits":"No tienes Credits suficientes. No se cobró nada.","not_owned":"Necesitas ser propietario de este espacio.","storage_full":"El almacén está lleno.","material_required":"Necesitas un componente mecánico en tu inventario.","contact_and_visit_required":"Primero contacta y comprueba el lugar en persona.","job_already_done":"Este encargo ya está resuelto. Tu decisión se conserva.","visit_required":"Comprueba el lugar antes de publicar.","already_shared":"La comprobación ya está publicada.","save_failed":"No se guardó la acción. Saldo, equipo y tiempo siguen intactos.","out_of_stock":"No quedan unidades de este producto.","news_not_published":"El artículo ya no está publicado.","already_owned":"Esta propiedad ya es tuya.","item_not_available":"La instancia ya no está disponible."}
		_internet_message=errors.get(str(result.get("code","")),"Esta acción ya no está disponible. Puedes volver o elegir otra opción.")
		if str(result.get("code",""))=="mission_already_accepted": _internet_message="Este caso ya fue aceptado o resuelto. Su progreso está en Operaciones."
		if str(result.get("code",""))=="post_not_available": _internet_message="Esta publicación ya no está disponible. Puedes volver al feed."
		var social_errors := {"invalid_publication":"Escribe entre 1 y 500 caracteres antes de publicar.","invalid_photo":"Selecciona una foto disponible en la galería.","invalid_comment":"La respuesta debe tener entre 1 y 280 caracteres.","publication_limit":"Llegaste a 120 publicaciones personales en esta vida. Tus publicaciones se conservan.","comment_limit":"Esta conversación llegó al límite de respuestas.","publication_exists":"Esta publicación ya existe. No se publicó otra copia."}
		_internet_message=social_errors.get(str(result.get("code","")),_internet_message)
		if action in ["social_publish","social_comment"] and str(result.get("code",""))=="save_failed": _internet_message="No se guardó. Reintenta esta versión o elige Editar."
		var story_errors := {"sources_required":"Contrasta los dos testimonios antes de responder.","decision_recorded":"Tu decisión ya está registrada. No se repiten pagos ni acuerdos.","case_not_finished":"La investigación sigue pendiente en Operaciones.","contact_required":"Primero habla con la fuente del caso.","verified_result_required":"Necesitas un caso completado para compartir un resultado.","protected_result":"El resultado es reservado. No puedes publicarlo desde esta conversación.","no_result_reward":"La investigación fue retirada; no hay honorarios ni descuento por un resultado que no obtuviste.","already_collected":"Ya contrastaste esa fuente."}
		_internet_message=story_errors.get(str(result.get("code","")),_internet_message)
		var work_errors := {"lease_ending":"El contrato vencería durante la acción. Renueva antes de descansar o guardar equipo.","rent_unavailable":"Este anuncio no ofrece alquiler.","return_cargo_to_origin":"Regresa al origen para devolver la carga.","no_delivery":"No tienes ese reparto en curso.","cargo_vehicle_assigned":"Entrega o devuelve la carga antes de cambiar de coche.","item_equipped":"Retira el equipo de su ranura antes de guardarlo."}
		_internet_message=work_errors.get(str(result.get("code","")),_internet_message)
		if str(result.get("code",""))=="work_unavailable": _internet_message=str(result.get("message",_internet_message))
		_internet_retry={"action":action,"id":id,"argument":argument,"operation_id":operation_id} if str(result.get("code",""))=="save_failed" else {}
	if is_instance_valid(_nexus_console) and _current_view==&"internet": _nexus_console.refresh(_internet_snapshot())






func _show_news_article(news_id: String) -> void:
	_show_internet("article",news_id)
	_on_internet_action("read",news_id)












func _recruitment_snapshot() -> Dictionary:
	var arms := _recruitment.weapons.duplicate(true)
	for weapon: Dictionary in arms:
		weapon["name"]=_localization.text(str(weapon.get("label_key","")),str(weapon.weapon_id))
	return {"account":_recruitment.state(),"next_rates":_recruitment.next_rates(),"credits":_economy.credits(_life),"level":_life.player.level,"level_cap":_player_data.progression_config().get("max_level",60),"selected_banner":_selected_banner,"banners":_living_data.all("banners"),"characters":_living_data.all("characters"),"weapons":arms,"crew":_crew.active(_life),"unread":_notifications.unread_count(_life,_clock.total_minutes)}


func _show_recruitment() -> void:
	_set_current_view(&"recruitment")
	_clear_content()
	_set_frontend(false)
	var pending_delivery := _recruitment.deliver_pending(_life,_saves)
	_reconcile_saved_cipher()
	var console = RecruitmentConsoleScript.new()
	console.setup(_recruitment_snapshot(),_theme_palette)
	console.delivery_ok=bool(pending_delivery.get("ok",false))
	if not console.delivery_ok: console.message="Premios pendientes: reintenta la entrega sin volver a pagar."
	console.navigate.connect(func(destination: StringName):
		if destination==&"back": _go_back()
		else: _open_view(destination)
	)
	console.sound_requested.connect(func(sound: StringName): _audio.play_ui(sound))
	console.action_requested.connect(_recruitment_action)
	_nexus_console=console
	add_child(console)
	move_child(console,_transition_director.get_index())
	get_node("SafeArea").visible=false
	_global_overlay.visible=false
	_ambient_telemetry.visible=false


func _recruitment_action(action: String, params: Dictionary) -> void:
	if not is_instance_valid(_nexus_console) or _current_view!=&"recruitment": return
	var console = _nexus_console
	if action=="banner":
		if _recruitment.select_banner(str(params.id)):
			_selected_banner=str(params.id)
			console.refresh(_recruitment_snapshot())
		else:
			console.message="No se pudo guardar la selección."
			console._rebuild()
	elif action=="pull":
		var result := _recruitment.pull(_selected_banner,int(params.count),LifeState.create_id(),_life.life_id)
		var delivered := true
		if result.get("ok",false): delivered=bool(_recruitment.deliver_pending(_life,_saves).get("ok",false))
		console.snapshot=_recruitment_snapshot()
		console.show_roll(result,delivered)
	elif action=="retry":
		console.delivery_ok=bool(_recruitment.deliver_pending(_life,_saves).get("ok",false))
		console.message="Premios entregados." if console.delivery_ok else "No se pudo guardar la entrega. Puedes reintentar."
		console.refresh(_recruitment_snapshot())
	elif action=="trial_win":
		var previous := _life.metadata.duplicate(true)
		var wins: Dictionary = _life.metadata.get("trial_wins",{})
		wins[str(params.id)]=true
		_life.metadata["trial_wins"]=wins
		if _save_life_snapshot():
			console.snapshot=_recruitment_snapshot()
			console.message="Prueba superada. Consulta Cómo obtener para ver tu recompensa."
		else:
			_life.metadata=previous
			console.message="No se pudo guardar el triunfo. Reintenta la prueba."
	elif action=="crew":
		var previous := _life.crew.duplicate(true)
		var id := str(params.id)
		var active := _crew.active(_life).has(id)
		var crew_service := CrewService.new(_living_data)
		var result := crew_service.remove(_life,id) if active else crew_service.assign(_life,id,_recruitment.state())
		if result.get("ok",false):
			if active and _life.crew.get("leader_id","") == id: _life.crew["leader_id"]="protagonist"
			if _save_life_snapshot():
				_events.publish(&"crew_removed" if active else &"crew_assigned",{"character_id":id})
				console.message="Crew actualizado."
			else:
				_life.crew=previous
				console.message="No se pudo guardar el crew."
		else: console.message="Tu crew ya tiene dos reclutas. Retira uno antes de añadir otro."
		console.refresh(_recruitment_snapshot())




func _show_nia() -> void:
	_set_current_view(&"nia")
	_clear_content()
	_set_frontend(false)
	_screen_title.text = "NIA // ANÁLISIS LOCAL"
	var header := PanelContainer.new()
	header.custom_minimum_size.y = 180
	header.add_theme_stylebox_override("panel", _panel_style(Color(COLOR_SURFACE, 0.80), COLOR_CYAN, 1, 0))
	var header_margin := MarginContainer.new()
	for side: String in ["left", "top", "right", "bottom"]: header_margin.add_theme_constant_override("margin_" + side, 18)
	header.add_child(header_margin)
	var header_copy := VBoxContainer.new()
	header_margin.add_child(header_copy)
	header_copy.add_child(_make_display_label("NIA // SINTÉTICA // ONLINE", 22, COLOR_TEXT))
	header_copy.add_child(_make_mono_label("LECTURA EXPLICABLE // SIN NUBE // SOLO LECTURA // SIN VOZ REQUERIDA", 9, COLOR_CYAN))
	header_copy.add_child(_make_label("Analizo únicamente lo que tu vida ya conoce: estado, ruta, clima, saldo, inventario, misiones y oportunidades disponibles.", 13, COLOR_MUTED))
	_content.add_child(header)
	_content.add_child(_hub_image(VisualAssetRegistry.path_for("nia", "analysis"), 300.0, true))
	var recommendations: Array = _advisor.recommendations(_life, _clock.total_minutes)
	for index: int in range(recommendations.size()):
		var recommendation: Dictionary = Dictionary(recommendations[index])
		var button := _make_button("0%d // %s\n%s" % [index + 1, str(recommendation.get("title", "")).to_upper(), str(recommendation.get("reason", ""))], func() -> void: _open_deep_link(str(recommendation.get("deep_link", "nexus://hub"))), 94.0)
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		_content.add_child(button)


func _show_notifications() -> void:
	_set_current_view(&"notifications")
	_clear_content()
	_set_frontend(false)
	_screen_title.text = "CENTRO DE NOTIFICACIONES"
	var entries: Array = _notifications.active(_life, _clock.total_minutes)
	if entries.is_empty():
		_content.add_child(_empty_state_panel("SIN AVISOS", "Las historias, misiones y alertas importantes aparecerán aquí."))
		return
	for value: Variant in entries:
		var entry: Dictionary = Dictionary(value)
		var notification_id: String = str(entry.get("notification_id", ""))
		var deep_link: String = str(entry.get("deep_link", ""))
		var button := _make_button("%s%s\n%s" % ["● " if not bool(entry.get("read", false)) else "○ ", str(entry.get("title", "")).to_upper(), str(entry.get("body", ""))], func() -> void: _open_notification(notification_id, deep_link), 76.0)
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		_content.add_child(button)


func _start_mission_ui(mission_id: String) -> void:
	_on_operation_action("start",mission_id,-1)


func _track_mission_ui(mission_id: String) -> void:
	_on_operation_action("track",mission_id,-1)


func _open_mission_route(mission_id: String) -> void:
	if _missions.state_for(_life,mission_id).is_empty(): return
	var location_id: String = str(_missions.definition(mission_id).get("location_id", ""))
	var location: Dictionary = _player_data.location(location_id)
	if not location.is_empty():
		if not location_id in _travel.discovered(_life):
			var result := _operations.execute(_life,mission_id,"locate")
			if not result.get("ok",false):
				_operation_message="No se pudo guardar el destino. Vuelve a intentarlo."
				if _current_view==&"missions": _nexus_console.refresh(_operations_snapshot())
				return
		_operation_route_destination={"mission_id":mission_id,"location_id":location_id}
		_show_map(location_id)














func _open_notification(notification_id: String, deep_link: String) -> void:
	_notifications.mark_read(_life, notification_id)
	_save_life_snapshot()
	_open_deep_link(deep_link)


func _open_deep_link(deep_link: String) -> void:
	if not deep_link.begins_with("nexus://"):
		return
	var route: String = deep_link.trim_prefix("nexus://")
	var path: String = route.get_slice("?", 0)
	var query: String = route.get_slice("?", 1) if "?" in route else ""
	var params: Dictionary = {}
	for part: String in query.split("&", false):
		if "=" in part: params[part.get_slice("=", 0)] = part.get_slice("=", 1)
	if path.begins_with("operations"):
		_show_missions(str(params.get("id","")))
	elif path.begins_with("city/map"):
		if params.has("sector"): _map_zoom = str(params["sector"])
		_show_map()
	elif path=="city/field":
		_show_field()
	elif path.begins_with("profile"):
		_profile_section = path.get_slice("/", 1) if "/" in path else "summary"
		_show_character()
	elif path.begins_with("internet/article") and params.has("id"):
		_show_news_article(str(params["id"]))
	elif path=="internet/motornet" and params.has("id"):
		_show_internet("vehicle",str(params.id))
	elif path.begins_with("internet"):
		_show_internet(path.get_slice("/", 1) if "/" in path else "home",str(params.get("id","")))
	else:
		_show_hub()


func _reconcile_saved_cipher() -> void:
	if _cipher_economy==null or _life==null: return
	var loaded := _saves.load_life(_life.life_id)
	if loaded.get("ok",false): _cipher_economy.reconcile(loaded.life)


func _save_life_snapshot() -> bool:
	var result: Dictionary = _saves.save_life(_life, _life.revision)
	if not result.get("ok", false):
		_status_label.text = "ERROR DE GUARDADO // " + str(result.get("code", "")).to_upper()
	elif _cipher_economy != null:
		_cipher_economy.reconcile(_life)
	return bool(result.get("ok", false))


func _format_world_minute(total_minutes: int) -> String:
	return "DÍA %02d // %02d:%02d" % [total_minutes / 1440 + 1, (total_minutes % 1440) / 60, total_minutes % 60]


func _available_news_image_paths() -> Array:
	if not _news_image_catalog_cache.is_empty():
		return _news_image_catalog_cache.duplicate()
	if not FileAccess.file_exists(NEWS_IMAGE_CATALOG):
		return []
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(NEWS_IMAGE_CATALOG))
	if not parsed is Dictionary:
		return []
	for section_id: String in ["generated", "generated_extra"]:
		var generated: Variant = (parsed as Dictionary).get(section_id, [])
		if not generated is Array:
			continue
		for entry_value: Variant in generated as Array:
			if not entry_value is Dictionary:
				continue
			var path: String = str((entry_value as Dictionary).get("file", ""))
			if not path.is_empty() and ResourceLoader.exists(path):
				_news_image_catalog_cache.append(path)
	return _news_image_catalog_cache.duplicate()


func _show_messages() -> void:
	_show_internet("messages")


func _show_simple_app(view_id: StringName, title_text: String, headline: String, body: String, accent: Color) -> void:
	_set_current_view(view_id)
	_clear_content()
	_set_frontend(false)
	_screen_title.text = title_text
	_content.add_child(_section_heading(headline, body))
	var plate := PanelContainer.new()
	plate.custom_minimum_size.y = 260.0
	plate.add_theme_stylebox_override("panel", _panel_style(Color("0c1722ee"), accent, 2, 12))
	_content.add_child(plate)
	_content.add_child(_make_button("VOLVER A NEXUS", _show_hub, 70.0))


func _show_character(detail: Dictionary = {}) -> void:
	_set_current_view(StringName(detail.get("view", "character")))
	_clear_content()
	_set_frontend(false)
	if _life == null or _life.player == null or _progression == null:
		_content.add_child(_make_label("PERFIL NO DISPONIBLE",18,COLOR_TEXT))
		return
	var player: PlayerState = _life.player
	var stats: Dictionary = _progression.derived_stats(player)
	var data: Dictionary = {
		"section":_profile_section,"return_focus":_profile_section,"clock":_clock.formatted_time().replace("DAY", "DÍA"),
		"alias":player.character_name.to_upper() if not player.character_name.is_empty() else "NX-"+_life.life_id.left(4).to_upper(),
		"portrait":_player_portrait(player),
		"full_body":PlayerAppearanceCatalog.body(player.appearance_id,player.gender),
		"background":_localization.text(str(_player_data.background(player.background_id).get("label_key","")),"OPERADOR URBANO"),
		"level":player.level,"xp":player.xp,"xp_next":_progression.xp_to_next_level(player.level),
		"credits":_economy.credits(_life),"inventory_count":player.inventory.size(),
		"unread":_notifications.unread_count(_life,_clock.total_minutes),
		"vitals":[["SALUD","%d / %d" % [int(float(_life.metadata.get("combat_health",1.0))*int(stats.get("hp",0))),int(stats.get("hp",0))]],["ESTABILIDAD NEURAL","%d%%" % int(100-player.neural.stress)],["REPUTACIÓN",str(_life.reputation.get("global",0))],["AMENAZA","%d%%" % int(_life.reputation.get("heat",0))]],
		"attributes":[],"equipment":[],"crew":[],"chronicle":[]
	}
	for id: String in _player_data.attribute_ids():
		data["attributes"].append([_localization.text(str(_player_data.attribute(id).get("label_key","")),id).to_upper(),player.attributes.get(id,1)])
	for slot: String in ["weapon","armor"]:
		var instance: Dictionary = player.loadout.get(slot,{})
		var definition_id := str(instance.get("definition_id",""))
		var definition: Dictionary = _player_data.weapon(definition_id) if slot=="weapon" else _player_data.armor_piece(definition_id)
		if definition.is_empty(): definition = _player_data.item(definition_id)
		data["equipment"].append({"slot":"ARMA PRINCIPAL" if slot=="weapon" else "ARMADURA","name":_localization.text(str(definition.get("label_key","")),"SIN EQUIPAR"),"icon":IconRegistry.load_profile_equipment(definition_id,slot) if not definition_id.is_empty() else null})
	for id: String in _crew.active(_life):
		var character: Dictionary = _living_data.character(id)
		var portrait_path: String = str(character.get("portrait", ""))
		var role_labels := {"netrunner":"NETRUNNER","vanguard":"VANGUARDIA","support":"APOYO","infiltrator":"INFILTRACIÓN","saboteur":"SABOTAJE","scout":"EXPLORACIÓN","striker":"ASALTO","engineer":"INGENIERÍA","marksman":"PRECISIÓN","controller":"CONTROL","guardian":"DEFENSA","medic":"MEDICINA"}
		data["crew"].append({"name":character.get("name",id),"role":role_labels.get(str(character.get("role","")),""),"portrait":load(portrait_path) if ResourceLoader.exists(portrait_path) else null})
	var owned_properties: Array[String] = []
	for property_id: String in preload("res://living_city/livelihood_service.gd").residence_ids(_life,_life.total_minutes):
		owned_properties.append(str(_living_data.property(property_id).get("name",""))+(" (Alquiler)" if not _life.properties.has(property_id) else ""))
	var owned_vehicles: Array[String] = []
	for row: Dictionary in _vehicles.owned(_life): owned_vehicles.append(str(row.get("name","")))
	data["properties"] = " · ".join(owned_properties) if not owned_properties.is_empty() else "SIN PROPIEDADES"
	data["vehicles"] = " · ".join(owned_vehicles) if not owned_vehicles.is_empty() else "SIN VEHÍCULO PROPIO"
	data["vehicle_note"] = "Transporte personal habilitado · tarifa 0 CR." if not owned_vehicles.is_empty() else "El transporte personal requiere un vehículo adquirido."
	for row: Dictionary in _life.notifications.slice(0,3):
		var category_labels := {"mission":"MISIÓN","story":"HISTORIA","news":"NOTICIAS","system":"SISTEMA","purchase":"COMPRA","weather":"CLIMA","crew":"CREW","housing":"VIVIENDA","work":"TRABAJO"}
		var category: String = category_labels.get(str(row.get("category","")),"AVISO")
		data["chronicle"].append(category+"\n"+str(row.get("title","AVISO")))
	for mission: Dictionary in _missions.available(_life):
		if str(mission.get("mission_id","")) != str(_life.missions.get("tracked_id","")): continue
		data["mission_title"] = str(mission.get("title","")).to_upper()
		data["mission_reward"] = int(mission.get("reward_credits",0))
		var stages: Array = mission.get("stages",[])
		var state: Dictionary = mission.get("state",{})
		if not stages.is_empty(): data["objective"] = stages[clampi(int(state.get("stage_index",0)),0,stages.size()-1)].get("objective","")
		var location: Dictionary = _player_data.location(str(mission.get("location_id","")))
		var path := str(location.get("image",""))
		if ResourceLoader.exists(path): data["mission_image"] = load(path)
	_enrich_profile_pages(data,player)
	data["detail"] = detail
	_nexus_console = ProfileConsoleScript.new()
	_nexus_console.setup(data,_theme_palette)
	_nexus_console.navigate.connect(func(destination: StringName) -> void:
		if String(destination).begins_with("action:"):
			_on_profile_action(String(destination).trim_prefix("action:"))
		elif String(destination) in ProfileConsoleScript.SECTIONS:
			_show_profile_section(String(destination))
		elif destination == &"back": _go_back()
		else:
			_console_handoff = true
			_open_view(destination)
	)
	add_child(_nexus_console)
	move_child(_nexus_console,_transition_director.get_index())
	get_node("SafeArea").visible = false
	_global_overlay.visible = false
	_ambient_telemetry.visible = false


func _enrich_profile_pages(data: Dictionary, player: PlayerState) -> void:
	data["profile_message"] = _profile_message
	data["attribute_points"] = player.attribute_points
	data["skill_points"] = player.skill_points
	data["attribute_rows"] = []
	for id: String in _player_data.attribute_ids():
		var definition: Dictionary = _player_data.attribute(id)
		var value := int(player.attributes.get(id,1))
		var cost: int = _player_data.attribute_cost(value)
		var maximum := int(definition.get("max_value",20))
		data["attribute_rows"].append({"id":id,"name":_localization.text(str(definition.get("label_key","")),id).to_upper(),"value":value,"max":maximum,"cost":cost,"can_spend":value<maximum and player.attribute_points>=cost})
	var skills: Array[String] = []
	for id: String in player.skills:
		var definition: Dictionary = _player_data.skill(id)
		skills.append("%s %d" % [_localization.text(str(definition.get("label_key","")),id),int(player.skills[id])])
	data["skills_text"] = " · ".join(skills) if not skills.is_empty() else "SIN HABILIDADES"
	data["inventory_rows"] = []
	for instance: Dictionary in player.inventory:
		var id := str(instance.get("definition_id",""))
		var kind: String = _player_data.definition_kind(id)
		var definition: Dictionary = _player_data.item(id)
		match kind:
			"weapon": definition = _player_data.weapon(id)
			"armor": definition = _player_data.armor_piece(id)
			"cyberware": definition = _player_data.cyberware(id)
		var conditions := {"pristine":"IMPECABLE","good":"BUEN ESTADO","used":"USADO","worn":"DESGASTADO","damaged":"DAÑADO","broken":"ROTO"}
		var condition: String = conditions.get(str(instance.get("condition","")),"SIN DATOS")
		var details := "CONDICIÓN: %s · DESGASTE %d" % [condition,int(instance.get("wear",0))]
		if kind=="weapon": details+="\nMUNICIÓN CARGADA %d" % int(instance.get("ammo_loaded",0))
		var kind_label: String = {"weapon":"ARMA","armor":"ARMADURA","cyberware":"CYBERWARE","item":"OBJETO"}.get(kind,"OBJETO")
		if kind=="item": kind_label = {"weapon":"ARMA","tool":"HERRAMIENTA","consumable":"CONSUMIBLE","material":"MATERIAL"}.get(str(definition.get("category","")),"OBJETO")
		data["inventory_rows"].append({"name":_localization.text(str(definition.get("label_key","")),id),"kind":kind_label,"quantity":int(instance.get("quantity",1)),"icon":IconRegistry.load_profile_equipment(id,kind),"details":details,"instance_id":str(instance.get("instance_id","")),"manage":("implant:"+str(definition.get("slot",""))) if kind=="cyberware" else ("slot:"+kind if kind in ["weapon","armor"] else "")})
	for i in range(data["equipment"].size()):
		var slot := "weapon" if i==0 else "armor"
		var instance: Dictionary = player.loadout.get(slot,{})
		data["equipment"][i]["slot_id"] = slot
		var condition: String = {"pristine":"IMPECABLE","good":"BUEN ESTADO","used":"USADO","worn":"DESGASTADO","damaged":"DAÑADO","broken":"ROTO"}.get(str(instance.get("condition","")),"")
		data["equipment"][i]["status"] = "SIN EQUIPAR" if instance.is_empty() else condition
	data["stress"] = player.neural.stress
	data["degradation"] = player.neural.degradation
	data["neural_report"] = _neural.nids(player)
	data["neural_state"] = _localization.text("nids."+str(data["neural_report"].get("state","stable")),"ESTABLE").to_upper()
	data["anatomy"] = load("res://assets/ui/profile_v2/neural_schematic.png")
	var clinic_id := _current_clinic_id()
	var clinic: Dictionary = _player_data.clinic(clinic_id)
	data["clinic_note"] = "Clínica: "+_localization.text(str(clinic.get("label_key","")),"disponible") if not clinic_id.is_empty() else "Acude a una clínica para instalar o retirar implantes."
	data["neural_slots"] = []
	for slot: String in CYBERWARE_SLOT_LABELS:
		var instance: Dictionary = player.neural.cyberware.get(slot,{})
		var definition: Dictionary = _player_data.cyberware(str(instance.get("definition_id","")))
		data["neural_slots"].append({"id":slot,"name":str(CYBERWARE_SLOT_LABELS[slot]),"installed":_localization.text(str(definition.get("label_key","")),"VACÍO") if not instance.is_empty() else "VACÍO"})
	var active: Array[String] = _crew.active(_life)
	for i in range(active.size()):
		data["crew"][i]["id"] = active[i]
		data["crew"][i]["trait"] = _living_data.character(active[i]).get("field_trait","")
	var leader := str(_life.crew.get("leader_id","protagonist"))
	data["leader_id"] = leader
	data["leader_name"] = str(data["alias"]) if leader=="protagonist" else str(_living_data.character(leader).get("name",leader))
	data["property_rows"] = []
	for property_id: String in preload("res://living_city/livelihood_service.gd").residence_ids(_life,_life.total_minutes):
		data["property_rows"].append(_internet.housing(_life,property_id) if _internet!=null else _living_data.property(property_id))
	data["vehicle_rows"] = _vehicles.owned(_life)
	data["reputation"] = _life.reputation.get("global",0)
	data["heat"] = _life.reputation.get("heat",0)


func _on_profile_action(action: String) -> void:
	_profile_message = ""
	if action.begins_with("home:"):
		_show_internet("residence",action.trim_prefix("home:"))
	elif action.begins_with("preview:"):
		_show_profile_detail(action.get_slice(":",1),action.get_slice(":",2))
	elif action.begins_with("commit:"):
		_commit_profile_equipment(action)
	elif action in ["equipment","neural"]:
		_show_profile_section(action)
	elif action.begins_with("slot:"):
		_show_equipment_slot(action.get_slice(":",1))
	elif action.begins_with("implant:"):
		_show_cyberware_slot(action.get_slice(":",1))
	elif action.begins_with("leader:"):
		var previous: Dictionary = _life.crew.duplicate(true)
		# Validate without publishing a world event until persistence succeeds.
		var result: Dictionary = CrewService.new(_living_data).set_leader(_life,action.get_slice(":",1),_recruitment.state())
		if result.get("ok",false) and not _save_life_snapshot():
			_life.crew = previous
			_profile_message = "No se guardó el cambio de líder; se restauró la formación."
		elif not result.get("ok",false): _profile_message = "El líder debe pertenecer al crew activo."
		else: _events.publish(&"crew_leader_changed",{"leader_id":action.get_slice(":",1)})
		_show_character()
	elif action.begins_with("attribute:"):
		var previous: Dictionary = _life.player.attributes.duplicate(true)
		var previous_points: int = _life.player.attribute_points
		var result: Dictionary = _progression.spend_attribute_point(_life.player,action.get_slice(":",1))
		if result.get("ok",false) and not _save_life_snapshot():
			_life.player.attributes = previous
			_life.player.attribute_points = previous_points
			_profile_message = "No se guardó la mejora; no se consumieron puntos."
		elif not result.get("ok",false): _profile_message = "No se puede mejorar: revisa los puntos disponibles y el límite del atributo."
		_show_character()
	elif action in ["habgrid","motornet"]: _show_internet(action)
	elif action=="armory": _show_armory()
	elif action=="recruitment": _show_recruitment()


func _show_character_legacy() -> void:
	_set_current_view(&"character")
	_clear_content()
	_set_frontend(false)
	_screen_title.text = "PERFIL // %s" % _profile_section.to_upper()
	if _progression == null or _life.player == null:
		_content.add_child(_make_label(_localization.text("character.unavailable"), 15, Color("dce5f5")))
		return
	var player: PlayerState = _life.player
	var tabs := GridContainer.new()
	tabs.columns = 3
	tabs.add_theme_constant_override("h_separation", 6)
	tabs.add_theme_constant_override("v_separation", 6)
	_content.add_child(tabs)
	for section_value: Variant in [["RESUMEN", "summary"], ["PROGRESIÓN", "progression"], ["EQUIPO", "equipment"], ["NEURAL", "neural"], ["CREW", "crew"], ["CIUDAD", "city"]]:
		var section: Array = Array(section_value)
		var button := _make_button(str(section[0]), func() -> void: _show_profile_section(str(section[1])), 42.0)
		if str(section[1]) == _profile_section:
			button.add_theme_color_override("font_color", COLOR_CYAN)
		tabs.add_child(button)
	if _profile_section != "summary":
		_build_profile_section(player, _profile_section)
		return
	var identity_row := HBoxContainer.new()
	identity_row.add_theme_constant_override("separation", 16)
	_content.add_child(identity_row)
	var portrait := TextureRect.new()
	portrait.custom_minimum_size = Vector2(190.0, 230.0)
	portrait.texture = _player_portrait(player)
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	identity_row.add_child(portrait)
	var identity_data := VBoxContainer.new()
	identity_data.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	identity_row.add_child(identity_data)
	identity_data.add_child(_make_label(player.character_name.to_upper() if not player.character_name.is_empty() else "SIN NOMBRE", 25, COLOR_TEXT))
	identity_data.add_child(_make_label("NIVEL %02d" % player.level, 16, COLOR_CYAN))
	identity_data.add_child(_make_label(str(PlayerAppearanceCatalog.definition(player.appearance_id,player.gender).label), 13, COLOR_MUTED))
	var background_label: String = _localization.text(_player_data.background(player.background_id).get("label_key", "character.unknown"), player.background_id)
	var situation_label: String = _localization.text(_player_data.starting_situation(player.starting_situation_id).get("label_key", "character.unknown"), player.starting_situation_id)
	_content.add_child(_make_label(_localization.text("character.identity") % [background_label, situation_label], 15, Color("24d0ce")))
	_content.add_child(_make_label(_localization.text("character.level") % [player.level, player.xp, player.attribute_points, player.skill_points], 15, Color("dce5f5")))
	var attributes: Array[String] = []
	for attribute_id: String in _player_data.attribute_ids():
		attributes.append("%s %d" % [_localization.text(_player_data.attribute(attribute_id).get("label_key", "character.unknown"), attribute_id), int(player.attributes.get(attribute_id, 1))])
	var attributes_label := _make_label(_localization.text("character.attributes") % "  ".join(attributes), 13, Color("dce5f5"))
	attributes_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_content.add_child(attributes_label)
	var stats: Dictionary = _progression.derived_stats(player)
	_content.add_child(_make_label(_localization.text("character.vitals") % [int(stats.get("hp", 0.0)), int(stats.get("stamina", 0.0)), _economy.credits(_life), player.inventory.size()], 14, Color("f2b84b")))


func _show_profile_section(section_id: String) -> void:
	_profile_message = ""
	_profile_section = section_id
	_show_character()


func _build_profile_section(player: PlayerState, section_id: String) -> void:
	match section_id:
		"progression":
			_content.add_child(_section_heading("PROGRESIÓN", "Atributos, habilidades y recursos de crecimiento."))
			_content.add_child(_make_display_label("NIVEL %02d // XP %03d" % [player.level, player.xp], 24, COLOR_TEXT))
			for attribute_id: String in _player_data.attribute_ids():
				_content.add_child(_progress_line("%s // %02d" % [_localization.text(str(_player_data.attribute(attribute_id).get("label_key", "character.unknown")), attribute_id).to_upper(), int(player.attributes.get(attribute_id, 1))], clampf(float(player.attributes.get(attribute_id, 1)) * 5.0, 0.0, 100.0), COLOR_CYAN))
		"equipment":
			_content.add_child(_section_heading("EQUIPO / INVENTARIO", "%d instancias registradas. Inventario y mantenimiento viven dentro de Perfil." % player.inventory.size()))
			_content.add_child(_build_loadout_board(player))
			_content.add_child(_make_button("GESTIONAR EQUIPO", _show_armory, 54.0))
		"neural":
			_content.add_child(_section_heading("NEURAL / CYBERWARE", "Carga, estrés, degradación y sistemas instalados."))
			_content.add_child(_progress_line("ESTABILIDAD // %d%%" % int(100.0 - player.neural.stress), 100.0 - player.neural.stress, COLOR_CYAN))
			_content.add_child(_progress_line("DEGRADACIÓN // %d%%" % int(player.neural.degradation), player.neural.degradation, COLOR_DANGER))
			_content.add_child(_build_cyberware_board(player))
			_content.add_child(_make_button("GESTIONAR CYBERWARE", _show_neural, 54.0))
		"crew":
			_content.add_child(_section_heading("CREW", "Protagonista más dos reclutas. El líder y sus rasgos afectan combate y campo."))
			_content.add_child(_make_display_label("LÍDER // %s" % str(_life.crew.get("leader_id", "protagonist")).to_upper(), 20, COLOR_CYAN))
			var active_crew: Array[String] = _crew.active(_life)
			if active_crew.is_empty():
				_content.add_child(_empty_state_panel("CREW VACÍO", "Recluta personajes y selecciónalos desde Recruitment."))
			for character_id: String in active_crew:
				var character: Dictionary = _living_data.character(character_id)
				_content.add_child(_make_button("%s // %d★ // %s\n%s" % [str(character.get("name", character_id)).to_upper(), int(character.get("rarity", 0)), str(character.get("role", "")).to_upper(), str(character.get("field_trait", ""))], func() -> void: _set_crew_leader_ui(character_id), 72.0))
			_content.add_child(_make_button("ABRIR RECRUITMENT", _show_recruitment, 54.0))
		"city":
			_content.add_child(_section_heading("CIUDAD", "Reputación, propiedades, vehículos y crónica de decisiones."))
			_content.add_child(_make_mono_label("REPUTACIÓN %d // HEAT %d // PROPIEDADES %d // VEHÍCULOS %d" % [int(_life.reputation.get("global", 0)), int(_life.reputation.get("heat", 0)), _life.properties.size(), _life.vehicles.size()], 11, COLOR_AMBER))
			for property_value: Variant in _properties.owned(_life):
				_content.add_child(_make_label("HAB // " + str(Dictionary(property_value).get("name", "")), 14, COLOR_TEXT))
			for vehicle_value: Variant in _vehicles.owned(_life):
				_content.add_child(_make_label("MOTOR // " + str(Dictionary(vehicle_value).get("name", "")), 14, COLOR_TEXT))
			_content.add_child(_make_button("ABRIR HAB//GRID", func() -> void: _show_internet("habgrid"), 50.0))
			_content.add_child(_make_button("ABRIR MOTORNET", func() -> void: _show_internet("motornet"), 50.0))


func _set_crew_leader_ui(character_id: String) -> void:
	var result: Dictionary = _crew.set_leader(_life, character_id, _recruitment.state())
	if result.get("ok", false): _save_life_snapshot()
	_show_character()


func _show_armory() -> void:
	_show_profile_section("equipment")


func _show_armory_legacy() -> void:
	_set_current_view(&"armory")
	_clear_content()
	_screen_title.text = _localization.text("armory.title")
	if _gear == null or _life.player == null:
		_content.add_child(_make_label(_localization.text("armory.unavailable"), 15, Color("dce5f5")))
		return
	var player: PlayerState = _life.player
	_content.add_child(_make_label("EQUIPO ACTUAL", 15, COLOR_TEXT))
	_content.add_child(_build_loadout_board(player))
	_content.add_child(_make_label("INVENTARIO Y MANTENIMIENTO", 14, COLOR_MUTED))
	var weapon_instance: Dictionary = player.loadout.get("weapon", {})
	if weapon_instance.is_empty():
		_content.add_child(_make_label(_localization.text("armory.none"), 15, Color("93a7c7")))
	else:
		var weapon_definition: Dictionary = _player_data.weapon(str(weapon_instance.get("definition_id", "")))
		if weapon_definition.is_empty():
			weapon_definition = _player_data.item(str(weapon_instance.get("definition_id", "")))
		var weapon_name: String = _localization.text(str(weapon_definition.get("label_key", "armory.unknown")), str(weapon_instance.get("definition_id", "")))
		_content.add_child(_icon_row(str(weapon_instance.get("definition_id", "")), _localization.text("armory.weapon") % [weapon_name, str(weapon_instance.get("condition", "?")).to_upper(), int(weapon_instance.get("wear", 0)), int(weapon_instance.get("ammo_loaded", 0)), Dictionary(weapon_instance.get("mods", {})).size()], 14, Color("f2b84b")))
	var armor_instance: Dictionary = player.loadout.get("armor", {})
	if not armor_instance.is_empty():
		var armor_definition: Dictionary = _player_data.armor_piece(str(armor_instance.get("definition_id", "")))
		_content.add_child(_make_label(_localization.text("armory.armor") % [_localization.text(str(armor_definition.get("label_key", "armory.unknown")), str(armor_instance.get("definition_id", ""))), int(float(armor_definition.get("armor_value", 0.0)))], 14, Color("24d0ce")))
	_content.add_child(_make_label(_localization.text("armory.stock") % [_economy.credits(_life), _stock_count(player, "ammo_pistol"), _stock_count(player, "ammo_rifle"), _stock_count(player, "ammo_shell"), _reserve_materials(player)], 13, Color("dce5f5")))
	_content.add_child(_make_label("OBJETOS EN POSESIÓN", 14, Color("24d0ce")))
	var shown: int = 0
	for entry: Variant in player.inventory:
		if shown >= 6:
			break
		var instance: Dictionary = entry
		var definition_id: String = str(instance.get("definition_id", ""))
		var definition: Dictionary = _player_data.item(definition_id)
		var item_name: String = _localization.text(str(definition.get("label_key", "armory.unknown")), definition_id)
		_content.add_child(_icon_row(definition_id, "%s x%d" % [item_name, int(instance.get("quantity", 1))], 13, Color("dce5f5")))
		shown += 1
	if shown == 0:
		_content.add_child(_empty_state_panel("INVENTARIO VACÍO", "Los objetos obtenidos aparecerán aquí."))


func _show_equipment_slot(slot_id: String) -> void:
	_show_profile_detail(slot_id)


func _show_cyberware_slot(slot_id: String) -> void:
	_show_profile_detail(slot_id)


func _profile_piece(instance: Dictionary, slot: String, installed: bool) -> Dictionary:
	var id := str(instance.get("definition_id",""))
	var neural := slot not in ["weapon","armor"]
	var kind := "cyberware" if neural else slot
	var definition: Dictionary = _player_data.cyberware(id) if neural else (_player_data.weapon(id) if slot=="weapon" else _player_data.armor_piece(id))
	if definition.is_empty(): definition = _player_data.item(id)
	var rows: Array = []
	if slot=="weapon":
		rows = [["DAÑO",str(definition.get("base_damage",0))],["PENETRACIÓN",str(definition.get("armor_penetration",0))],["IMPACTO",str(definition.get("impact",0))],["DESGASTE",str(instance.get("wear",0))],["MUNICIÓN","%d / %d" % [int(instance.get("ammo_loaded",0)),_weapons.magazine_capacity(_life.player,str(instance.get("instance_id","")))]]]
		var effective := _weapons.effective_stats(_life.player,str(instance.get("instance_id","")))
		rows[0][1]=str(snappedf(float(definition.get("base_damage",0))*float(effective.get("damage_multiplier",1)),0.01))
		rows[1][1]=str(float(definition.get("armor_penetration",0))+float(effective.get("armor_penetration_bonus",0)))
		rows[2][1]=str(float(definition.get("impact",0))+float(effective.get("impact_bonus",0)))
		for mod_slot: String in Array(definition.get("mod_slots",[])):
			var mod: Dictionary=Dictionary(instance.get("mods",{})).get(mod_slot,{})
			var mod_definition: Dictionary=_player_data.mod(str(mod.get("definition_id","")))
			var mod_labels := {"optic":"ÓPTICA","barrel":"CAÑÓN","magazine":"CARGADOR"}
			rows.append([mod_labels.get(mod_slot,mod_slot.to_upper()),_localization.text(str(mod_definition.get("label_key","")),"VACÍO") if not mod.is_empty() else "VACÍO"])
	elif slot=="armor":
		rows.append(["PROTECCIÓN",str(definition.get("armor_value",0))])
		var damage_labels := {"kinetic":"CINÉTICA","physical":"FÍSICA","ballistic":"BALÍSTICA","energy":"ENERGÍA","thermal":"TÉRMICA","electric":"ELÉCTRICA"}
		for key: String in Dictionary(definition.get("resistances",{})):
			rows.append([damage_labels.get(key,key.to_upper()),str(snappedf(float(definition["resistances"][key])*100,0.01))+"%"])
	else:
		rows.append(["CARGA NEURAL",str(definition.get("load",0))])
		rows.append(["MODO","SEGURO" if instance.get("mode","safe")=="safe" else "SIN RESTRICCIÓN"])
		rows.append(["LEGALIDAD","RESTRINGIDO" if definition.get("illegal",false) else "LEGAL"])
		var stat_labels := {"attack_speed":"VELOCIDAD DE ATAQUE","stealth":"SIGILO","hack_resistance":"RESISTENCIA A HACKEO","armor":"PROTECCIÓN","movement":"MOVILIDAD","critical_chance":"PROBABILIDAD CRÍTICA","ram":"RAM","detection":"DETECCIÓN","stamina":"RESISTENCIA"}
		for key: String in Dictionary(definition.get("stat_deltas",{})):
			var amount := float(definition["stat_deltas"][key])
			var formatted := ("+" if amount>0 else "")+str(snappedf(amount*100 if key=="attack_speed" else amount,0.01))+("%" if key=="attack_speed" else "")
			rows.append([stat_labels.get(key,key.replace("_"," ").to_upper()),formatted])
	var conditions := {"pristine":"IMPECABLE","good":"BUEN ESTADO","used":"USADO","worn":"DESGASTADO","damaged":"DAÑADO","broken":"ROTO"}
	return {"id":str(instance.get("instance_id","")),"definition_id":id,"name":_localization.text(str(definition.get("label_key","")),id),"icon":IconRegistry.load_profile_equipment(id,kind),"installed":installed,"stats":rows,"condition":conditions.get(str(instance.get("condition","good")),"BUEN ESTADO"),"definition":definition}


func _show_profile_detail(slot: String, selected_id := "") -> void:
	var neural := slot not in ["weapon","armor"]
	if neural and not CYBERWARE_SLOT_LABELS.has(slot): return
	_profile_section = "neural" if neural else "equipment"
	var candidates: Array = []
	var equipped: Dictionary = (_life.player.neural.cyberware if neural else _life.player.loadout).get(slot,{})
	if not equipped.is_empty(): candidates.append(_profile_piece(equipped,slot,true))
	for instance: Dictionary in _life.player.inventory:
		var id := str(instance.get("definition_id",""))
		var definition: Dictionary = _player_data.cyberware(id) if neural else _player_data.item(id)
		if (neural and definition.get("slot","")==slot) or (not neural and Array(definition.get("slots",[])).has(slot)):
			candidates.append(_profile_piece(instance,slot,false))
	var selected: Dictionary = candidates[0] if not candidates.is_empty() else {}
	for row: Dictionary in candidates:
		if row["id"]==selected_id: selected=row
	var detail := {"view":"cyberware_slot" if neural else "equipment_slot","slot":slot,"title":str(CYBERWARE_SLOT_LABELS[slot]) if neural else ("ARMA PRINCIPAL" if slot=="weapon" else "ARMADURA"),"neural":neural,"candidates":candidates,"selected":selected,"actions":[],"note":""}
	if not selected.is_empty():
		var instance_id := str(selected["id"])
		var equipped_selected := bool(selected["installed"])
		if not neural:
			detail["actions"].append({"label":"DESEQUIPAR" if equipped_selected else "EQUIPAR","action":"commit:"+("unequip" if equipped_selected else "equip")+":"+slot+":"+instance_id,"enabled":true})
			if slot=="weapon":
				detail["actions"].append({"label":"RECARGAR","action":"commit:reload:"+slot+":"+instance_id,"enabled":int(selected["definition"].get("magazine_size",0))>0})
				var repair: Dictionary = _player_data.repair_config()
				var source: Dictionary = equipped if equipped_selected else _inventory_instance(instance_id)
				var restored := mini(int(source.get("wear",0)),int(repair.get("wear_restored",25)))
				var fee := restored*int(repair.get("credits_per_wear_point",0))
				detail["actions"].append({"label":"REPARAR · %d CR" % fee,"action":"commit:repair:"+slot+":"+instance_id,"enabled":restored>0})
				detail["note"]="Reparar consume %d unidad de material y restaura hasta %d de desgaste." % [int(repair.get("material_per_repair",1)),int(repair.get("wear_restored",25))]
		else:
			var clinic: Dictionary = _player_data.clinic(_current_clinic_id())
			var definition: Dictionary = selected["definition"]
			var preview_player := PlayerState.from_dict(_life.player.to_dict())
			if equipped_selected: preview_player.neural.cyberware.erase(slot)
			else: preview_player.neural.cyberware[slot]={"definition_id":selected["definition_id"],"mode":"safe"}
			detail["projected_load"]=_neural.load_report(preview_player).get("load",0)
			var table: Dictionary = _player_data.neural_config().get("removal_fee" if equipped_selected else "install_fee",{})
			var fee := int(round(float(table.get(str(definition.get("quality","")),0))*float(clinic.get("price_multiplier",1))))
			var permitted := not clinic.is_empty() and _economy.credits(_life)>=fee and (equipped_selected or equipped.is_empty())
			if not equipped_selected:
				permitted = permitted and not Array(_neural.nids(_life.player).get("flags",[])).has("install_locked") and (not definition.get("illegal",false) or Array(clinic.get("tags",[])).has("illegal"))
			var reason := "La intervención se realiza en una clínica." if clinic.is_empty() else ("Saldo insuficiente." if _economy.credits(_life)<fee else ("Retira el implante instalado antes de reemplazarlo." if not equipped_selected and not equipped.is_empty() else "Revisa la intervención antes de autorizar el pago."))
			if not equipped_selected and Array(_neural.nids(_life.player).get("flags",[])).has("install_locked"): reason="Tu estado neural impide nuevas instalaciones."
			elif not equipped_selected and definition.get("illegal",false) and not clinic.is_empty() and not Array(clinic.get("tags",[])).has("illegal"): reason="Esta clínica no admite implantes restringidos."
			detail["note"]=reason
			detail["fee"]=fee
			detail["actions"].append({"label":"RETIRAR · %d CR" % fee if equipped_selected else "INSTALAR · %d CR" % fee,"action":"confirm:commit:"+("remove" if equipped_selected else "install")+":"+slot+":"+instance_id,"enabled":permitted})
	_show_character(detail)


func _commit_profile_equipment(action: String) -> void:
	var operation := action.get_slice(":",1)
	var slot := action.get_slice(":",2)
	var instance_id := action.get_slice(":",3)
	var previous_inventory: Array = _life.player.inventory.duplicate(true)
	var previous_loadout: Dictionary = _life.player.loadout.duplicate(true)
	var previous_neural: Dictionary = _life.player.neural.to_dict()
	var previous_credits := _economy.credits(_life)
	var previous_state := str(_neural.nids(_life.player).get("state","stable"))
	var result: Dictionary = {"ok":false}
	var current: Dictionary=(_life.player.neural.cyberware if operation=="remove" else _life.player.loadout).get(slot,{})
	if operation in ["remove","unequip"] and str(current.get("instance_id",""))!=instance_id:
		_profile_message="El equipo cambió. Selecciona de nuevo antes de confirmar."
		_show_profile_detail(slot)
		return
	match operation:
		"equip": result=_inventory_service.equip(_life.player,instance_id,slot)
		"unequip": result=_inventory_service.unequip(_life.player,slot)
		"reload": result=_weapons.reload(_life.player,instance_id)
		"repair": result=_crafting.repair(_life.player,_life,instance_id)
		"install": result=_neural.install(_life.player,_life,instance_id,_current_clinic_id())
		"remove": result=_neural.remove(_life.player,_life,slot,_current_clinic_id())
	var saved := bool(result.get("ok",false)) and _save_life_snapshot()
	if not saved:
		_life.player.inventory=previous_inventory
		_life.player.loadout=previous_loadout
		_life.player.neural=NeuralState.from_dict(previous_neural)
		_life.economy["credits"]=previous_credits
		var reasons := {"no_reserve_ammo":"No tienes munición compatible en reserva.","magazine_full":"El cargador ya está lleno.","missing_materials":"No tienes los materiales necesarios.","insufficient_credits":"No tienes suficientes créditos.","slot_occupied":"Retira primero el implante instalado.","illegal_not_allowed":"Esta clínica no instala implantes restringidos.","install_locked":"Tu estado neural no permite una instalación."}
		_profile_message = "No se pudo guardar; no se consumió equipo, materiales ni créditos." if result.get("ok",false) else reasons.get(str(result.get("code","")),"La operación no está disponible. Revisa el equipo y los requisitos.")
	elif operation in ["install","remove"]:
		_publish_neural_change(previous_state)
	_show_profile_detail(slot,instance_id)


func _show_equipment_slot_legacy(slot_id: String) -> void:
	_set_current_view(&"equipment_slot")
	_clear_content()
	_set_frontend(false)
	_screen_title.text = "EQUIPAR // %s" % ("ARMA" if slot_id == "weapon" else "ARMADURA")
	_content.add_child(_section_heading("SELECCIÓN DE EQUIPO", "Solo se muestran objetos compatibles que ya están en tu inventario."))
	var equipped: Dictionary = _life.player.loadout.get(slot_id, {})
	if not equipped.is_empty():
		var equipped_id: String = str(equipped.get("definition_id", ""))
		var equipped_definition: Dictionary = _player_data.item(equipped_id)
		var equipped_name: String = _localization.text(str(equipped_definition.get("label_key", "armory.unknown")), equipped_id)
		_content.add_child(_equipment_candidate_button("EQUIPADO // %s" % equipped_name, equipped_id, slot_id, Callable()))
		_content.add_child(_make_button("DESEQUIPAR", func() -> void: _unequip_slot(slot_id), 68.0))
	_content.add_child(_make_label("DISPONIBLE", 13, COLOR_CYAN))
	var candidates: int = 0
	for entry: Variant in _life.player.inventory:
		var instance: Dictionary = entry
		var definition_id: String = str(instance.get("definition_id", ""))
		var definition: Dictionary = _player_data.item(definition_id)
		if not Array(definition.get("slots", [])).has(slot_id):
			continue
		var item_name: String = _localization.text(str(definition.get("label_key", "armory.unknown")), definition_id)
		var condition: String = str(instance.get("condition", "good")).to_upper()
		_content.add_child(_equipment_candidate_button("%s\nESTADO // %s" % [item_name, condition], definition_id, slot_id, func() -> void: _equip_inventory_instance(str(instance.get("instance_id", "")), slot_id)))
		candidates += 1
	if candidates == 0:
		_content.add_child(_empty_state_panel("SIN EQUIPO COMPATIBLE", "No tienes objetos disponibles para este slot."))


func _equipment_candidate_button(label_text: String, definition_id: String, slot_id: String, callback: Callable) -> Button:
	var button := _make_button(label_text, callback if callback.is_valid() else func() -> void: pass, 86.0)
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.icon = IconRegistry.load_icon(definition_id, _player_data.definition_kind(definition_id))
	button.expand_icon = true
	if not callback.is_valid():
		button.disabled = true
	return button


func _equip_inventory_instance(instance_id: String, slot_id: String) -> void:
	# Equipping is reversible: selecting an item immediately swaps the loadout
	# and returns the player to the armory. Destructive removal still uses the
	# fingerprint confirmation flow below.
	_equip_inventory_instance_confirmed(instance_id, slot_id)


func _equip_inventory_instance_confirmed(instance_id: String, slot_id: String) -> void:
	var previous_inventory: Array = _life.player.inventory.duplicate(true)
	var previous_loadout: Dictionary = _life.player.loadout.duplicate(true)
	var result: Dictionary = _inventory_service.equip(_life.player, instance_id, slot_id)
	if result.get("ok", false) and _persist_armory():
		_status_label.text = "EQUIPO ACTUALIZADO // %s" % slot_id.to_upper()
		_go_back()
		return
	if result.get("ok", false):
		_life.player.inventory = previous_inventory
		_life.player.loadout = previous_loadout
	_status_label.text = "NO SE PUDO EQUIPAR // %s" % result.get("code", "unknown")


func _unequip_slot(slot_id: String) -> void:
	_ask_confirmation("DESEQUIPAR OBJETO", "El slot %s quedará vacío y el equipo volverá al inventario." % slot_id.to_upper(), func() -> void: _unequip_slot_confirmed(slot_id))


func _unequip_slot_confirmed(slot_id: String) -> void:
	var previous_inventory: Array = _life.player.inventory.duplicate(true)
	var previous_loadout: Dictionary = _life.player.loadout.duplicate(true)
	var result: Dictionary = _inventory_service.unequip(_life.player, slot_id)
	if result.get("ok", false) and _persist_armory():
		_status_label.text = "SLOT LIBERADO // %s" % slot_id.to_upper()
		_go_back()
		return
	if result.get("ok", false):
		_life.player.inventory = previous_inventory
		_life.player.loadout = previous_loadout
	_status_label.text = "NO SE PUDO DESEQUIPAR // %s" % result.get("code", "unknown")


func _icon_row(definition_id: String, label_text: String, font_size: int, color: Color) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var kind: String = _player_data.definition_kind(definition_id)
	var texture: Texture2D = IconRegistry.load_icon(definition_id, kind)
	if texture != null:
		var icon := TextureRect.new()
		icon.texture = texture
		icon.custom_minimum_size = Vector2(48.0, 48.0)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(icon)
	var label := _make_label(label_text, font_size, color)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	row.add_child(label)
	return row


func _show_neural() -> void:
	_show_profile_section("neural")


func _show_neural_legacy() -> void:
	_set_current_view(&"neural")
	_clear_content()
	_screen_title.text = _localization.text("neural.title")
	if _neural == null or _life.player == null or _life.player.neural == null:
		_content.add_child(_make_label(_localization.text("neural.unavailable"), 15, Color("dce5f5")))
		return
	var report: Dictionary = _neural.nids(_life.player)
	var state_label: String = _localization.text("nids." + str(report.get("state", "stable")), str(report.get("state", "stable")).to_upper())
	if str(report.get("state", "stable")) != "stable" and _nids_plate_shown != str(report.get("state", "stable")):
		_nids_plate_shown = str(report.get("state", "stable"))
		var plate_id: String = _player_data.resolve_transition("nids:" + str(report.get("state", "stable")))
		if not plate_id.is_empty():
			_show_transition(plate_id, func() -> void: _show_neural())
			return
	_content.add_child(_make_label(_localization.text("neural.state") % [state_label, int(float(report.get("level", 0.0)))], 16, Color("c77dff")))
	_content.add_child(_make_label(_localization.text("neural.vitals") % [int(player_neural_stress()), int(player_neural_degradation()), float(report.get("load", 0.0)), float(report.get("capacity", 1.0)), str(report.get("zone", "green")).to_upper()], 14, Color("dce5f5")))
	_content.add_child(_build_cyberware_board(_life.player))
	var installed: Array[String] = []
	for slot: Variant in _life.player.neural.cyberware.keys():
		var instance: Dictionary = _life.player.neural.cyberware[slot]
		var definition: Dictionary = _player_data.cyberware(str(instance.get("definition_id", "")))
		installed.append("%s: %s" % [str(slot).to_upper(), _localization.text(str(definition.get("label_key", "neural.unknown")), str(instance.get("definition_id", "")))])
	if installed.is_empty():
		installed.append(_localization.text("neural.none"))
	var installed_label := _make_label(_localization.text("neural.installed") % "\n".join(installed), 13, Color("93a7c7"))
	installed_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_content.add_child(installed_label)


func _show_cyberware_slot_legacy(slot_id: String) -> void:
	_set_current_view(&"cyberware_slot")
	_clear_content()
	_set_frontend(false)
	_screen_title.text = "CYBERWARE // %s" % str(CYBERWARE_SLOT_LABELS.get(slot_id, slot_id.to_upper()))
	_content.add_child(_section_heading("GESTIÓN DE SLOT", "Solo aparecen implantes compatibles que están en tu posesión."))
	var clinic_id: String = _current_clinic_id()
	_content.add_child(_make_label("INTERVENCIÓN // %s" % (clinic_id.to_upper() if not clinic_id.is_empty() else "REQUIERE UBICACIÓN CLÍNICA"), 12, COLOR_MAGENTA))
	var occupied: Dictionary = _life.player.neural.cyberware.get(slot_id, {})
	if not occupied.is_empty():
		var current_id: String = str(occupied.get("definition_id", ""))
		var current_definition: Dictionary = _player_data.cyberware(current_id)
		var current_name: String = _localization.text(str(current_definition.get("label_key", "neural.unknown")), current_id)
		_content.add_child(_equipment_candidate_button("INSTALADO // %s\nMODO // %s" % [current_name, str(occupied.get("mode", "safe")).to_upper()], current_id, slot_id, Callable()))
		_content.add_child(_make_button("RETIRAR IMPLANTE", func() -> void: _remove_cyberware_slot(slot_id), 68.0))
		_content.add_child(_empty_state_panel("SLOT OCUPADO", "Retira el implante actual antes de instalar otro."))
		return
	_content.add_child(_make_label("IMPLANTES DISPONIBLES", 13, COLOR_CYAN))
	var candidates: int = 0
	for entry: Variant in _life.player.inventory:
		var instance: Dictionary = entry
		var definition_id: String = str(instance.get("definition_id", ""))
		var definition: Dictionary = _player_data.cyberware(definition_id)
		if definition.is_empty() or str(definition.get("slot", "")) != slot_id:
			continue
		var item_name: String = _localization.text(str(definition.get("label_key", "neural.unknown")), definition_id)
		_content.add_child(_equipment_candidate_button("%s\nCARGA NEURAL // %d" % [item_name, int(definition.get("load", 0))], definition_id, slot_id, func() -> void: _install_cyberware_instance(str(instance.get("instance_id", "")), definition_id, slot_id)))
		candidates += 1
	if candidates == 0:
		_content.add_child(_empty_state_panel("SIN CYBERWARE COMPATIBLE", "No tienes implantes disponibles para este slot."))


func _install_cyberware_instance(instance_id: String, _definition_id: String, slot_id: String) -> void:
	if _inventory_instance(instance_id).is_empty():
		_status_label.text = "IMPLANTE NO DISPONIBLE"
		return
	if _current_clinic_id().is_empty():
		_status_label.text = "INSTALACIÓN DISPONIBLE SOLO EN UNA CLÍNICA"
		return
	_ask_confirmation("INSTALAR CYBERWARE", "La instalación consume créditos y modifica el estado Neural. Debes estar en una clínica.", func() -> void: _install_cyberware_instance_confirmed(instance_id, slot_id))


func _install_cyberware_instance_confirmed(instance_id: String, slot_id: String) -> void:
	var source: Dictionary = _inventory_instance(instance_id)
	if source.is_empty():
		_status_label.text = "IMPLANTE NO DISPONIBLE"
		return
	var clinic_id: String = _current_clinic_id()
	if clinic_id.is_empty():
		_status_label.text = "INSTALACIÓN DISPONIBLE SOLO EN UNA CLÍNICA"
		return
	var previous_inventory: Array = _life.player.inventory.duplicate(true)
	var previous_neural: Dictionary = _life.player.neural.to_dict()
	var previous_credits: int = _economy.credits(_life)
	var previous_state: String = str(_neural.nids(_life.player).get("state", "stable"))
	var result: Dictionary = _neural.install(_life.player, _life, instance_id, clinic_id)
	if not result.get("ok", false):
		_status_label.text = "NO SE PUDO INSTALAR // %s" % result.get("code", "unknown")
		return
	if _persist_neural():
		_publish_neural_change(previous_state)
		_status_label.text = "IMPLANTE INSTALADO // %s" % slot_id.to_upper()
		_go_back()
	else:
		_life.player.inventory = previous_inventory
		_life.player.neural = NeuralState.from_dict(previous_neural)
		_life.economy["credits"] = previous_credits


func _remove_cyberware_slot(slot_id: String) -> void:
	if _current_clinic_id().is_empty():
		_status_label.text = "EXTRACCIÓN DISPONIBLE SOLO EN UNA CLÍNICA"
		return
	_ask_confirmation("RETIRAR CYBERWARE", "La extracción consume créditos y devolverá el implante al inventario.", func() -> void: _remove_cyberware_slot_confirmed(slot_id))


func _remove_cyberware_slot_confirmed(slot_id: String) -> void:
	var clinic_id: String = _current_clinic_id()
	if clinic_id.is_empty():
		_status_label.text = "EXTRACCIÓN DISPONIBLE SOLO EN UNA CLÍNICA"
		return
	var previous_inventory: Array = _life.player.inventory.duplicate(true)
	var previous_neural: Dictionary = _life.player.neural.to_dict()
	var previous_credits: int = _economy.credits(_life)
	var previous_state: String = str(_neural.nids(_life.player).get("state", "stable"))
	var result: Dictionary = _neural.remove(_life.player, _life, slot_id, clinic_id)
	if result.get("ok", false) and _persist_neural():
		_publish_neural_change(previous_state)
		_status_label.text = "IMPLANTE RETIRADO // %s" % slot_id.to_upper()
		_go_back()
		return
	if result.get("ok", false):
		_life.player.inventory = previous_inventory
		_life.player.neural = NeuralState.from_dict(previous_neural)
		_life.economy["credits"] = previous_credits
	_status_label.text = "NO SE PUDO RETIRAR // %s" % result.get("code", "unknown")


func _current_clinic_id() -> String:
	if _travel == null:
		return ""
	var location: Dictionary = _player_data.location(_travel.current_location(_life))
	return str(location.get("clinic_id", ""))


func _publish_neural_change(previous_state: String) -> void:
	var next_state: String = str(_neural.nids(_life.player).get("state", "stable"))
	if previous_state != next_state:
		_events.publish("neural_state_changed", {"version": 1, "previous_state": previous_state, "state": next_state, "life_id": _life.life_id})


func _inventory_instance(instance_id: String) -> Dictionary:
	for entry: Variant in _life.player.inventory:
		var instance: Dictionary = entry
		if str(instance.get("instance_id", "")) == instance_id:
			return instance
	return {}


func player_neural_stress() -> float:
	return float(_life.player.neural.stress)


func player_neural_degradation() -> float:
	return float(_life.player.neural.degradation)


func _persist_neural() -> bool:
	_status_label.text = "GUARDANDO ESTADO NEURAL // REV %d" % _life.revision
	var saved: Dictionary = _saves.save_life(_life, _life.revision)
	if not saved.get("ok", false):
		_status_label.text = _localization.text("status.save_error") % saved.get("code", "unknown")
		return false
	return true


func _show_combat_warning() -> void:
	_field_scene_message = "Hay actividad hostil. Puedes preparar el equipo, enfrentar el control o regresar al mapa."
	_show_field()


func _begin_scene_encounter(source: String, location_id: String, mission_id: String = "") -> void:
	if _combat != null and _life.active_encounter is Dictionary: return
	var graph := ExplorationSceneGraph.new(_player_data,_action_time)
	var checked := graph.encounter_context(_life,source,location_id,mission_id)
	if not checked.get("ok",false):
		_field_scene_message = "El encuentro no está disponible. Debes estar en el lugar y tener una operación activa si corresponde."
		if source=="mission": _operation_message=_field_scene_message; _show_missions(mission_id)
		elif source=="map_interest": _map_message=_field_scene_message; _show_map(location_id)
		else: _show_field()
		return
	_scene_encounter_context = checked.context
	_combat = null
	_show_combat()

func _mount_world_console(console: Control) -> void:
	_nexus_console = console
	add_child(console)
	move_child(console,_transition_director.get_index())
	get_node("SafeArea").visible = false
	_global_overlay.visible = false
	_ambient_telemetry.visible = false

func _show_combat() -> void:
	_set_current_view(&"combat")
	_clear_content()
	_set_frontend(false)
	if _combat == null or (_combat.resolved and _combat_result_committed):
		if _scene_encounter_context.is_empty():
			_scene_encounter_context = {"source":"exploration","location_id":_travel.current_location(_life),"node_id":ExplorationSceneGraph.new(_player_data).current_node(_life,_travel.current_location(_life)),"mission_id":"","return_view":"field","interest_id":_travel.current_location(_life)+":hostile","npc_id":_pending_combat_npc_id,"map_id":_life.player.world.map_id}
		var started := _combat_service.resume_scene_checkpoint(_life,_player_data,_living_data) if _life.active_encounter is Dictionary else _combat_service.start_scene_encounter(_life,_scene_encounter_context,_player_data,_living_data)
		if not started.get("ok",false):
			_field_scene_message = "No se pudo iniciar el encuentro. No se gastaron recursos. Puedes volver a intentarlo."
			_show_field()
			return
		_combat = started.simulator
		_scene_encounter_context=_combat_service.scene_presentation.context.duplicate(true)
		_combat_result_committed = false
		_combat_accumulator = 0
	_combat.set_paused(false)
	var data := _combat_service.scene_presentation.duplicate(false)
	var loc := _player_data.location(str(data.context.location_id))
	data.location_label = _localization.text(str(loc.get("label_key","")),"Cyber City")
	data.weather = _world_director.weather_id(_life,str(loc.get("sector_id","sector_street")))
	var console := preload("res://ui/combat_console.gd").new()
	console.setup(_combat,data,_theme_palette)
	console.action_requested.connect(_on_scene_combat_action)
	console.sound_requested.connect(_on_scene_combat_sound)
	_mount_world_console(console)

func _on_scene_combat_sound(id: String) -> void:
	if _audio != null:
		_audio.play_sfx(StringName({"fire":"combat_attack","rifle":"combat_rifle","melee":"combat_melee","neural":"combat_neural","reload":"combat_reload","heal":"combat_heal","hit":"combat_hit","block":"combat_parry"}.get(id,"ui_confirm")),StringName("combat_"+id),1.0)

func _on_scene_combat_action(id: String) -> void:
	if id=="commit":
		var result := _combat_service.commit_result(_life)
		_combat_result_committed = bool(result.get("ok",false))
		if _combat_result_committed: _clock.reset(_life.total_minutes)
		if is_instance_valid(_nexus_console): _nexus_console.set_result(result)
	elif id=="leave" and _combat_result_committed:
		var context := _scene_encounter_context.duplicate(true)
		var won := _combat.outcome=="victory"
		_scene_encounter_context.clear()
		_pending_combat_npc_id = ""
		_combat = null
		_combat_service.current = null
		match str(context.get("return_view","field")):
			"missions": _operation_message="Control despejado y acceso recuperado. La investigación continúa." if won else "No se despejó el control. Puedes investigar por otra vía o recuperarte antes de volver."; _show_missions(str(context.get("mission_id","")))
			"map": _map_message="Encuentro terminado."; _show_map(str(context.get("location_id","")))
			_: _field_scene_message="Encuentro terminado. Puedes continuar explorando."; _show_field()

func _show_combat_legacy() -> void:
	_set_current_view(&"combat")
	_clear_content()
	_screen_title.text = _localization.text("combat.title")
	if _combat_service == null:
		_content.add_child(_make_label(_localization.text("combat.start_failed") % "service_unavailable", 15, Color("ee3d64")))
		return
	if _combat == null or (_combat.resolved and _combat_result_committed):
		_combat_service.current = null
		var started: Dictionary = _combat_service.start_encounter(_life, "training_guard", _pending_combat_npc_id)
		if not started.get("ok", false):
			_content.add_child(_make_label(_localization.text("combat.start_failed") % started.get("code", "unknown"), 15, Color("ee3d64")))
			return
		_combat = started["simulator"]
		_combat_result_committed = false
		_combat_accumulator = 0.0
	_combat.set_paused(false)
	_content.add_child(_make_label("HOSTIL // CORPORATE ENFORCER", 15, Color("ff365e")))
	var arena := PanelContainer.new()
	arena.custom_minimum_size = Vector2(0.0, 390.0)
	arena.add_theme_stylebox_override("panel", _panel_style(Color("120912eb"), Color("ff365e"), 2, 12))
	_content.add_child(arena)
	var enemy_portrait := TextureRect.new()
	enemy_portrait.texture = load("res://assets/enemies/corporate/enemy_01.png") as Texture2D
	enemy_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	enemy_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	arena.add_child(enemy_portrait)
	var combat_state := HBoxContainer.new()
	combat_state.add_theme_constant_override("separation", 10)
	_content.add_child(combat_state)
	_combat_player_label = _make_label("", 13, Color("24d0ce"))
	_combat_player_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_combat_player_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	combat_state.add_child(_combat_player_label)
	_combat_enemy_label = _make_label("", 13, Color("ee3d64"))
	_combat_enemy_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_combat_enemy_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	combat_state.add_child(_combat_enemy_label)
	_combat_telegraph_label = _make_label("", 13, Color("f2b84b"))
	_combat_telegraph_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_content.add_child(_combat_telegraph_label)
	_content.add_child(_make_label("ACCIONES", 13, COLOR_CYAN))
	var controls := GridContainer.new()
	controls.columns = 2
	controls.add_theme_constant_override("h_separation", 8)
	controls.add_theme_constant_override("v_separation", 8)
	_content.add_child(controls)
	controls.add_child(_make_button(_localization.text("combat.attack"), func() -> void: _submit_combat_command("attack", "enemy"), 58.0))
	controls.add_child(_make_button(_localization.text("combat.dodge"), func() -> void: _submit_combat_command("dodge"), 58.0))
	controls.add_child(_make_button(_localization.text("combat.block"), func() -> void: _submit_combat_command("block_start"), 58.0))
	controls.add_child(_make_button(_localization.text("combat.release"), func() -> void: _submit_combat_command("block_end"), 58.0))
	controls.add_child(_make_button(_localization.text("combat.parry"), func() -> void: _submit_combat_command("parry"), 58.0))
	controls.add_child(_make_button(_localization.text("combat.counter"), func() -> void: _submit_combat_command("attack", "enemy", {"action_id": "training_counter"}), 58.0))
	controls.add_child(_make_button(_localization.text("combat.range"), _change_combat_range, 58.0))
	controls.add_child(_make_button(_localization.text("combat.pause"), _toggle_combat_pause, 58.0))
	_content.add_child(_make_label("EQUIPO ACTIVO", 13, COLOR_CYAN))
	var gear_row := HBoxContainer.new()
	gear_row.add_theme_constant_override("separation", 10)
	_content.add_child(gear_row)
	var combat_profile: Dictionary = _gear.equipped_combat_profile(_life.player) if _gear != null else {}
	var weapon_instance_id: String = str(combat_profile.get("weapon_instance_id", ""))
	var weapon_definition_id: String = ""
	for slot: Variant in _life.player.loadout.keys():
		var equipped: Dictionary = _life.player.loadout[slot]
		if str(equipped.get("instance_id", "")) == weapon_instance_id:
			weapon_definition_id = str(equipped.get("definition_id", ""))
			break
	var weapon_icon := TextureRect.new()
	weapon_icon.custom_minimum_size = Vector2(124.0, 100.0)
	weapon_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	weapon_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	weapon_icon.texture = IconRegistry.load_icon(weapon_definition_id, "weapon") if not weapon_definition_id.is_empty() else null
	gear_row.add_child(weapon_icon)
	var gear_title: String = weapon_definition_id.to_upper() if not weapon_definition_id.is_empty() else "COMBATE SIN ARMA EQUIPADA"
	var ammo_text: String = "MUNICIÓN // %d" % int(combat_profile.get("ammo_loaded", 0)) if bool(combat_profile.get("uses_ammo", false)) else "ATAQUE CUERPO A CUERPO"
	var gear_text := _make_label("%s\n%s" % [gear_title, ammo_text], 15, COLOR_MUTED)
	gear_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	gear_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gear_row.add_child(gear_text)
	_update_combat_presentation()


func _submit_combat_command(command_type: String, target_id: String = "", payload: Dictionary = {}) -> void:
	if _combat == null or _combat.resolved:
		return
	var result: Dictionary = _combat.submit_command("player", command_type, target_id, payload)
	_status_label.text = _localization.text("combat.queued" if result.get("ok", false) else "combat.rejected") % result.get("code", "unknown")


func _change_combat_range() -> void:
	if _combat == null:
		return
	var player: CombatActorState = _combat.actor("player")
	var next_range: String = "mid" if player.range_id == "close" else "close"
	_submit_combat_command("change_range", "", {"action_id": "training_change_range", "range_id": next_range})


func _toggle_combat_pause() -> void:
	if _combat != null and not _combat.resolved:
		_combat.set_paused(not _combat.paused)
		_update_combat_presentation()


func _update_combat_presentation() -> void:
	if _combat == null:
		return
	var player: CombatActorState = _combat.actor("player")
	var enemy: CombatActorState = _combat.actor("enemy")
	if player == null or enemy == null:
		return
	if is_instance_valid(_combat_player_label):
		_combat_player_label.text = _localization.text("combat.actor") % [_localization.text("combat.player"), player.hp, player.max_hp, int(player.stamina), int(player.max_stamina), player.state]
	if is_instance_valid(_combat_enemy_label):
		_combat_enemy_label.text = _localization.text("combat.actor") % [_localization.text("combat.enemy"), enemy.hp, enemy.max_hp, int(enemy.stamina), int(enemy.max_stamina), enemy.state]
	if is_instance_valid(_combat_telegraph_label):
		var signal_text: String = enemy.action_id if not enemy.action_id.is_empty() else "idle"
		_combat_telegraph_label.text = _localization.text("combat.telegraph") % [signal_text, _combat.current_tick, enemy.range_id]


func _commit_combat_result() -> void:
	if _combat_result_committed:
		return
	var result: Dictionary = _combat_service.commit_result(_life)
	if result.get("ok", false):
		_combat_result_committed = true
		_pending_combat_npc_id = ""
		_clock.reset(_life.total_minutes)
		_status_label.text = _localization.text("combat.result") % [str(result.get("outcome", "unknown")).to_upper(), int(result.get("world_minutes", 0))]
		var plate_id: String = _player_data.resolve_transition("combat_victory" if str(result.get("outcome", "")) == "victory" else "combat_defeat")
		if not plate_id.is_empty():
			_show_transition(plate_id, func() -> void: _show_field())
	else:
		_status_label.text = _localization.text("status.save_error") % result.get("code", "unknown")


func _field_snapshot() -> Dictionary:
	var location_id := _travel.current_location(_life)
	var data := ExplorationSceneGraph.new(_player_data,_action_time).snapshot(_life,location_id)
	if data.is_empty():
		return {"label":"Exploración no disponible","message":"No se pudo cargar esta ubicación. Puedes volver al mapa.","current":{},"nodes":{},"actions":[]}
	var definition := _player_data.location(location_id)
	data.label=str(data.name)
	data.clock=_clock.formatted_time().replace("DAY","DÍA")
	data.weather=_world_director.weather_id(_life,str(definition.sector_id))
	data.message=_field_scene_message
	data.health=float(_life.metadata.get("combat_health",1.0))
	data.neural=maxi(0,100-int(_neural.nids(_life.player).get("level",0)))
	data.credits=_economy.credits(_life)
	data.actions=[]
	for interaction: Dictionary in data.interactions:
		if str(interaction.id)=="vendor" and not _location_vendor_service().access(_life,str(interaction.value)).get("ok",false): continue
		data.actions.append(interaction)
	if not data.hostile.is_empty() and str(data.node)==str(data.hostile_node):
		data.actions.append({"id":"combat","label":str(data.hostile.name).to_upper(),"value":location_id,"anchor":[.5,.3]})
	var tracked := str(_life.missions.get("tracked_id",""))
	var mission := _missions.definition(tracked)
	var progress := _missions.state_for(_life,tracked)
	if not mission.is_empty() and str(progress.get("status","")) in ["active","partial","tracked"]:
		var destination := str(mission.get("location_id",""))
		var stages: Array = mission.get("stages",[])
		var index := int(progress.get("stage_index",0))
		if index>=0 and index<stages.size(): destination=str(stages[index].get("location_id",destination))
		if destination==location_id:
			data.objective="Operación: "+str(mission.title)+" · "+str(data.nodes[data.mission_node].name)
			if str(data.node)==str(data.mission_node):
				data.actions.append({"id":"mission","label":"CONTINUAR OPERACIÓN","value":tracked,"anchor":[.57,.5]})
	if str(data.node)=="focus":
		for property_id: String in preload("res://living_city/livelihood_service.gd").residence_ids(_life,_life.total_minutes):
			var property := _living_data.property(property_id)
			if str(property.get("location_id",""))==location_id: data.actions.append({"id":"residence","label":str(property.name),"value":property_id,"anchor":[.5,.63]})
		for job: Dictionary in preload("res://living_city/livelihood_service.gd").snapshot(_life,_travel,_living_data,_player_data):
			if str(job.location_id)==location_id: data.actions.append({"id":"job","label":str(job.name),"value":str(job.id),"anchor":[.5,.76]})
	return data

func _show_field() -> void:
	var field_data := _field_snapshot()
	if str(field_data.get("node",""))=="shop" and _location_vendor_service().access(_life,str(field_data.get("vendor_id",""))).get("ok",false):
		_show_location_vendor(str(field_data.vendor_id))
		return
	_set_current_view(&"field")
	_clear_content()
	_set_frontend(false)
	var console := preload("res://ui/exploration_console.gd").new()
	console.setup(field_data,_theme_palette)
	console.action_requested.connect(_on_scene_exploration_action)
	console.sound_requested.connect(func(id: String) -> void:
		if _audio!=null: _audio.play_sfx(StringName(id),&"exploration",1.0)
	)
	_mount_world_console(console)

func _on_scene_exploration_action(id: String, value: String) -> void:
	match id:
		"move":
			if is_instance_valid(_nexus_console) and _nexus_console.get("transitioning")==true: return
			var result := ExplorationSceneGraph.new(_player_data,_action_time).move(_life,_travel.current_location(_life),value)
			_field_scene_message="" if result.get("ok",false) else ("Este escenario no está disponible." if result.get("code","")=="media_unavailable" else "No se guardó el desplazamiento. Permaneces en el punto anterior.")
			if not is_instance_valid(_nexus_console) or not _nexus_console.has_method("present_move"): _show_field(); return
			if result.get("ok",false) and result.has("transition"):
				var data := _field_snapshot()
				_nexus_console.present_move(data,result.transition)
				if str(data.get("node",""))=="shop":
					var vendor_id := str(data.vendor_id)
					var console_id := _nexus_console.get_instance_id()
					_nexus_console.stage.passage_finished.connect(func() -> void: call_deferred("_finish_shop_entry",vendor_id,console_id),CONNECT_ONE_SHOT)
			else: _nexus_console.refresh(_field_snapshot())
		"collect":
			var result := ExplorationSceneGraph.new(_player_data,_action_time).collect(_life,_travel.current_location(_life),value,_inventory_service)
			_field_scene_message="Pieza recuperada. Ya está en tu inventario." if result.get("ok",false) else "No se pudo recoger. No se ha cambiado tu equipo."
			if is_instance_valid(_nexus_console): _nexus_console.refresh(_field_snapshot())
		"inspect":
			var data := _field_snapshot()
			for interaction: Dictionary in data.get("interactions",[]):
				if str(interaction.id)=="inspect" and str(interaction.get("value",""))==value: _field_scene_message=str(interaction.get("text",""))
			if is_instance_valid(_nexus_console): _nexus_console.refresh(_field_snapshot())
		"combat": _begin_scene_encounter("exploration",value)
		"mission":
			_show_missions(value)
			_operation_page="investigation"; _nexus_console.page="investigation"; _nexus_console.refresh(_operations_snapshot())
		"vendor": _show_location_vendor(value)
		"residence": _show_internet("residence",value)
		"job": _show_internet("job",value)
		"map": _show_map(_travel.current_location(_life))
		"hub": _show_hub()
		"profile": _profile_section="equipment"; _show_character()

func _finish_shop_entry(vendor_id: String, console_id: int) -> void:
	if _current_view!=&"field" or not is_instance_valid(_nexus_console) or _nexus_console.get_instance_id()!=console_id: return
	if ExplorationSceneGraph.new(_player_data).current_node(_life,_travel.current_location(_life))!="shop": return
	_show_location_vendor(vendor_id)

func _location_vendor_service() -> LocationVendorService:
	return LocationVendorService.new(_player_data,_living_data,_markets,_inventory_service,_economy,_crafting,_neural,_treatments,_action_time)

func _shop_snapshot() -> Dictionary:
	var data := _location_vendor_service().snapshot(_life,_shop_vendor,_shop_mode,_localization.text)
	data["selected"]=_shop_selected; data["message"]=_shop_message; data["error"]=_shop_error
	return data

func _show_location_vendor(vendor_id: String) -> void:
	if vendor_id!=_shop_vendor:
		_shop_vendor=vendor_id; _shop_mode="buy"; _shop_selected=""; _shop_message=""; _shop_retry={}
	var data := _shop_snapshot()
	if not data.get("ok",false):
		_field_scene_message="El comercio está cerrado." if data.get("code","")=="vendor_closed" else "Acércate al interior del comercio para hablar con el encargado."
		_show_field()
		return
	_set_current_view(&"location_vendor")
	_clear_content()
	var console := preload("res://ui/location_vendor_console.gd").new()
	console.setup(data,_theme_palette)
	console.action_requested.connect(_on_location_vendor_action)
	_mount_world_console(console)

func _on_location_vendor_action(id: String, value: String) -> void:
	match id:
		"tab":
			_shop_mode=value; _shop_selected=""; _shop_message=""; _shop_error=false
			_nexus_console.refresh(_shop_snapshot())
		"confirm":
			var payload: Dictionary = JSON.parse_string(value)
			var key := "%s|%s|%s|%d" % [_shop_vendor,_shop_mode,str(payload.id),int(payload.quantity)]
			var operation_id := str(_shop_retry.operation_id) if str(_shop_retry.get("key",""))==key else LifeState.create_id()
			_shop_selected=str(payload.id)
			var result := _location_vendor_service().execute(_life,_shop_vendor,_shop_mode,str(payload.id),int(payload.quantity),operation_id)
			_shop_error=not result.get("ok",false)
			_shop_retry={"key":key,"operation_id":operation_id} if _shop_error else {}
			_shop_message=str(result.get("message","")) if not _shop_error else str({"insufficient_credits":"Saldo insuficiente. No se ha cobrado nada.","out_of_stock":"Ya no quedan unidades suficientes.","missing_materials":"Faltan materiales para reparar.","slot_occupied":"Esa ranura ya está ocupada. Puedes extraer el implante actual.","illegal_not_allowed":"Esta clínica no instala ese tipo de implante.","install_locked":"Tu sistema neural no permite una instalación ahora.","vendor_closed":"El comercio estará cerrado al terminar el servicio.","operation_conflict":"La operación no coincide con el intento anterior."}.get(str(result.get("code","")),"No se guardó la operación. Tu saldo y equipo se han conservado; puedes reintentar."))
			_nexus_console.play_receipt(_shop_snapshot(),result)
		"back":
			var before := _field_snapshot()
			var result := ExplorationSceneGraph.new(_player_data,_action_time).move(_life,_travel.current_location(_life),"focus")
			if not result.get("ok",false):
				_shop_error=true; _shop_message="No se pudo guardar la salida. Puedes reintentar."
				_nexus_console.refresh(_shop_snapshot()); return
			_field_scene_message=""
			_show_field()
			if result.has("transition"):
				_nexus_console.stage.show_scene(before.current)
				_nexus_console.present_move(_field_snapshot(),result.transition)
		"hub": _show_hub()
		"equipment": _profile_section="equipment"; _show_character()

func _show_field_legacy() -> void:
	_set_current_view(&"field")
	_clear_content()
	_screen_title.text = _localization.text("menu.field")
	_clock_label = _make_label(_clock.formatted_time(), 20, Color("f2b84b"))
	_content.add_child(_clock_label)
	for property_id: String in preload("res://living_city/livelihood_service.gd").residence_ids(_life,_life.total_minutes):
		var definition := _living_data.property(property_id)
		if str(definition.get("location_id",""))==_travel.current_location(_life):
			_content.add_child(_make_button("ENTRAR: "+str(definition.name),_show_internet.bind("residence",property_id),60.0))
	for job: Dictionary in preload("res://living_city/livelihood_service.gd").snapshot(_life,_travel,_living_data,_player_data):
		if str(job.location_id)==_travel.current_location(_life): _content.add_child(_make_button(str(job.name),_show_internet.bind("job",str(job.id)),60.0))
	for mission: Dictionary in _missions.available(_life):
		if str(mission.location_id)==_travel.current_location(_life) and str(mission.state.status) in ["active","partial"]:
			_content.add_child(_make_button("INVESTIGAR: "+str(mission.title),func():
				_show_missions(str(mission.mission_id))
				_operation_page="investigation"; _nexus_console.page="investigation"; _nexus_console.refresh(_operations_snapshot())
			,64.0))
	if _life.player.world.map_id.is_empty():
		var previous_world := _life.player.world
		var local_world := WorldState.from_map(_player_data.local_map("alley_neon_docks"))
		local_world.travel=previous_world.travel.duplicate(true)
		local_world.scheduled_events=previous_world.scheduled_events.duplicate(true)
		local_world.processed_schedule_ids=previous_world.processed_schedule_ids.duplicate()
		_life.player.world=local_world
	_field_map = _player_data.local_map(_life.player.world.map_id)
	_play_area = Control.new()
	_play_area.custom_minimum_size = Vector2(0.0, 530.0)
	_play_area.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_play_area.clip_contents = true
	_play_area.mouse_filter = Control.MOUSE_FILTER_STOP
	_play_area.gui_input.connect(_on_play_area_input)
	_content.add_child(_play_area)
	_field_bg = TextureRect.new()
	_field_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_field_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_field_bg.stretch_mode = TextureRect.STRETCH_SCALE
	_field_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_play_area.add_child(_field_bg)
	var background_path: String = str(_field_map.get("background", ""))
	if ResourceLoader.exists(background_path):
		_field_bg.texture = load(background_path) as Texture2D
	_field_npc_markers.clear()
	for npc_entry: Variant in _life.player.world.npcs:
		var marker := ColorRect.new()
		marker.color = Color("f2b84b") if str(Dictionary(npc_entry).get("npc_id", "")) == "alley_guard" else Color("93a7c7")
		marker.size = Vector2(14.0, 14.0)
		marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_play_area.add_child(marker)
		_field_npc_markers[str(Dictionary(npc_entry).get("npc_id", ""))] = marker
	_marker = ColorRect.new()
	_marker.color = Color("ee3d64")
	_marker.size = MARKER_SIZE
	_marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_play_area.add_child(_marker)
	_sync_field_markers()
	var stances := HBoxContainer.new()
	stances.add_theme_constant_override("separation", 10)
	_content.add_child(stances)
	stances.add_child(_make_button(_localization.text("field.move"), func() -> void: _set_field_stance("move"), 58.0))
	stances.add_child(_make_button(_localization.text("field.sprint"), func() -> void: _set_field_stance("sprint"), 58.0))
	stances.add_child(_make_button(_localization.text("field.crouch"), func() -> void: _set_field_stance("crouch"), 58.0))
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 10)
	_content.add_child(actions)
	actions.add_child(_make_button(_localization.text("action.scan_node") + "\n+15 MIN", func() -> void: _perform_time_action("scan_node"), 82.0))
	actions.add_child(_make_button(_localization.text("field.interact"), _perform_field_interact, 82.0))
	actions.add_child(_make_button(_localization.text("field.takedown"), _perform_field_takedown, 82.0))
	actions.add_child(_make_button(_localization.text("action.wait_30") + "\n+30 MIN", func() -> void: _perform_time_action("wait_30"), 82.0))
	var entry_trigger: String = "map_entry:" + _life.player.world.map_id
	if not _map_entry_shown.get(_life.player.world.map_id, false):
		_map_entry_shown[_life.player.world.map_id] = true
		var entry_id: String = _player_data.resolve_transition(entry_trigger)
		if not entry_id.is_empty():
			_show_transition(entry_id, func() -> void: _show_field())


func _map_anchor(location_id: String) -> Vector2:
	var loc := _player_data.location(location_id)
	var bounds: Array = _player_data.sector(str(loc.get("sector_id",""))).get("global_bounds",[0,0,1,1])
	return Vector2(float(bounds[0]),float(bounds[1])) + Vector2(float(loc.get("x",0)),float(loc.get("y",0)))*Vector2(float(bounds[2]),float(bounds[3]))/100.0


func _show_map(destination_id: String = "") -> void:
	# The map presents one shortest valid itinerary per transport, not profiles.
	_map_route_choice = "fast"
	var entering := _current_view != &"map"
	if not destination_id.is_empty() and destination_id in _travel.discovered(_life):
		if destination_id != _travel.current_location(_life): _map_message = ""
		_map_zoom = str(_player_data.location(destination_id).sector_id)
		_map_selected = destination_id
		_map_route_scanned = false
	elif entering:
		_map_zoom = "global"
		_map_selected = ""
		_map_interest_id = ""
	_set_current_view(&"map")
	_clear_content()
	var sector := _player_data.sector(_map_zoom)
	var current := _travel.current_location(_life)
	var data := {"zoom":_map_zoom,"selected":_map_selected,"mode":_map_mode,"profile":_map_route_choice,
		"title":"CYBER CITY" if _map_zoom=="global" else _localization.text(str(sector.label_key),_map_zoom),
		"texture":load(_player_data.global_map_image() if _map_zoom=="global" else str(sector.image)),
		"bounds":[0,0,1,1] if _map_zoom=="global" else sector.global_bounds,
		"clock":_clock.formatted_time().replace("DAY","DÍA"),"credits":_economy.credits(_life),
		"current_anchor":_map_anchor(current),"current_label":_localization.text(str(_player_data.location(current).label_key),current),"metro":_player_data.metro_lines(),"pins":[],"sectors":[],
		"unread":_notifications.unread_count(_life,_clock.total_minutes),"message":_map_message,"enemy_pins":[],"selected_interest":_map_interest_id,
		"weather":_world_director.weather_id(_life,str(_player_data.location(current).sector_id) if _map_zoom=="global" else _map_zoom)}
	for sector_id: String in _player_data.sector_ids():
		var definition := _player_data.sector(sector_id)
		var anchor: Array = definition.global_anchor
		data.sectors.append({"id":sector_id,"label":_localization.text(str(definition.label_key),sector_id),"anchor":Vector2(float(anchor[0]),float(anchor[1]))/100.0})
	var mission_id := str(_life.missions.get("tracked_id",""))
	var mission := _missions.definition(mission_id)
	var mission_target := ""
	if not mission.is_empty() and str(_missions.state_for(_life,mission_id).get("status","")) not in ["completed","failed"]:
		mission_target = str(mission.get("location_id",""))
		var stage_index := int(_missions.state_for(_life,mission_id).get("stage_index",0))
		var stages: Array = mission.get("stages",[])
		if stage_index >= 0 and stage_index < stages.size() and stages[stage_index] is Dictionary:
			var stage_target := str(stages[stage_index].get("location_id",mission_target))
			if not _player_data.location(stage_target).is_empty(): mission_target = stage_target
		if mission_target in _travel.discovered(_life):
			data.mission_anchor = _map_anchor(mission_target)
			data.mission_hint = "Operación seguida: " + str(mission.get("title",""))
		else: mission_target = ""
	for location_id: String in _travel.discovered(_life):
		var loc := _player_data.location(location_id)
		var dangerous: bool = not ExplorationSceneGraph.new(_player_data).snapshot(_life,location_id).get("hostile",{}).is_empty()
		if dangerous:
			var hostile: Dictionary = ExplorationSceneGraph.new(_player_data).snapshot(_life,location_id).hostile
			data.enemy_pins.append({"id":location_id+":hostile","location_id":location_id,"sector_id":loc.sector_id,"label":str(hostile.name),"anchor":_map_anchor(location_id)})
		if str(loc.get("sector_id","")) != _map_zoom: continue
		data.pins.append({"id":location_id,"label":_localization.text(str(loc.label_key),location_id),"icon":loc.node_icon,"anchor":_map_anchor(location_id),"mission":location_id==mission_target,"hostile":false})
	if not _map_selected.is_empty():
		data.destination = _localization.text(str(_player_data.location(_map_selected).label_key),_map_selected)
		data.destination_image = _player_data.location_view_path(_map_selected,"approach")
		data.on_site = _map_selected == current
		var hostile := ExplorationSceneGraph.new(_player_data).snapshot(_life,_map_selected)
		data.hostile = hostile.get("hostile",{})
		if not _map_interest_id.is_empty():
			data.destination = str(data.hostile.get("name","Encuentro"))+" · "+str(data.destination)
			data.message = "El encuentro comienza al llegar. Puedes preparar el equipo o cancelar antes de viajar."
		if not data.on_site:
			_map_tactical_plan = _tactical_routes.compose(_life,_map_selected,_map_mode,_map_route_scanned)
			data.plan_ok = bool(_map_tactical_plan.get("ok",false))
			data.alternatives = _map_tactical_plan.get("alternatives",[])
			var selected := _selected_tactical_alternative()
			data.estimate = selected
			data.route = selected.get("route",{})
			data.can_travel = data.plan_ok and not selected.is_empty() and _economy.credits(_life)>=int(selected.get("fare",0)) and _travel.can_access(_life,_map_selected,_clock.total_minutes+int(selected.get("minutes",0)))
			if not data.plan_ok: data.message = _map_error_text(str(_map_tactical_plan.get("code","invalid_route_plan")))
			elif not data.can_travel:
				data.message = "La ubicación estará cerrada al llegar." if _economy.credits(_life)>=int(selected.get("fare",0)) else "No tienes suficientes Credits. Cambia de transporte o elige otro destino."
	_nexus_console = preload("res://ui/map_console.gd").new()
	_nexus_console.setup(data,_theme_palette)
	_nexus_console.action.connect(_on_map_action)
	add_child(_nexus_console)
	move_child(_nexus_console,_transition_director.get_index())
	get_node("SafeArea").visible = false
	_global_overlay.visible = false
	_ambient_telemetry.visible = false


func _map_error_text(code: String) -> String:
	return str({"vehicle_not_owned":"Necesitas un coche propio. Puedes conseguirlo en MOTORNET.","insufficient_credits":"Saldo insuficiente. Puedes cambiar de transporte sin perder la selección.","closed":"La ubicación estará cerrada al llegar.","no_road_route":"No hay un trayecto disponible para este transporte.","undiscovered":"Esta ubicación aún no está descubierta.","stale_route_plan":"La ruta cambió. Revisa el trayecto antes de confirmar."}.get(code,"No se pudo completar el viaje. No se ha confirmado ningún cambio."))


func _on_map_action(action: String, value: String) -> void:
	if _transport_authorization_pending: return
	match action:
		"sector": _map_set_zoom(value)
		"location": _map_select(value)
		"interest":
			var location_id := value.trim_suffix(":hostile")
			if location_id not in _travel.discovered(_life): return
			if ExplorationSceneGraph.new(_player_data).snapshot(_life,location_id).get("hostile",{}).is_empty(): return
			_map_interest_id=value; _map_selected=location_id; _map_message=""; _map_route_scanned=false
			_show_map()
		"overview":
			_map_zoom = "global"
			_show_map()
		"mode":
			_map_mode = value
			_map_route_scanned = false
			_map_message = ""
			_show_map()
		"scan": _scan_map_route()
		"travel": _perform_map_travel()
		"cancel":
			_map_message = ""
			_operation_route_destination.clear()
			_map_cancel_selection()
		"back":
			if _map_zoom != "global": _map_set_zoom("global")
			else: _go_back()
		"hub": _show_hub()
		"notifications": _show_notifications()
		"enter": _show_field()
		"combat":
			if _map_interest_id.is_empty(): return
			_begin_scene_encounter("map_interest",_map_selected)


func _show_map_legacy(destination_id: String = "") -> void:
	var entering_map: bool = _current_view != &"map"
	if not destination_id.is_empty() and not _player_data.location(destination_id).is_empty():
		_map_zoom=str(_player_data.location(destination_id).get("sector_id","global"))
		_map_selected=destination_id; _map_filter="normal"; _map_route_scanned=false
	elif entering_map:
		_map_zoom = "global"
		_map_selected = ""
		# Returning to the map must never preserve an old narrow filter that
		# makes a district look empty. The player starts with every known signal.
		_map_filter = "normal"
	_set_current_view(&"map")
	_clear_content()
	_screen_title.text = _localization.text("map.title")
	if _travel == null:
		_content.add_child(_make_label(_localization.text("map.unavailable"), 15, Color("dce5f5")))
		return
	_set_map_fullscreen(true)
	var board := Control.new()
	board.name = "FullMapCanvas"
	board.custom_minimum_size = Vector2(0.0, 790.0)
	board.clip_contents = true
	_content.add_child(board)
	var background := TextureRect.new()
	background.name = "MapImage"
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	board.add_child(background)
	var background_file: String = _player_data.global_map_image()
	if _map_zoom != "global":
		background_file = str(_player_data.sector(_map_zoom).get("image", ""))
	if ResourceLoader.exists(background_file):
		background.texture = load(background_file) as Texture2D
	background.modulate = Color(1.0, 1.0, 1.0, 0.0)
	var contrast_wash := ColorRect.new()
	contrast_wash.name = "MapContrastWash"
	contrast_wash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	contrast_wash.color = Color(COLOR_BACKGROUND, 0.14 if _map_zoom == "global" else 0.30)
	contrast_wash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	contrast_wash.z_index = 0
	board.add_child(contrast_wash)
	_weather_layer = NexusWeatherLayerScript.new()
	_weather_layer.name = "WeatherAtmosphere"
	_weather_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_weather_layer.z_index = 1
	_weather_layer.apply_theme(_theme_palette)
	var weather_sector: String = _map_zoom if _map_zoom != "global" else str(_player_data.location(_travel.current_location(_life)).get("sector_id", "sector_street"))
	_weather_layer.set_weather(_world_director.weather_id(_life, weather_sector) if _world_director != null else "clear")
	board.add_child(_weather_layer)
	var reveal := create_tween()
	reveal.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	reveal.tween_property(background, "modulate", Color.WHITE, 0.32)
	# M1 is a persistent layer of city infrastructure, not the player's selected
	# route. It stays under nodes and the cyan route preview and reads its points
	# from explicit transport corridors instead of drawing over the artwork.
	_metro_layer = NexusMetroLayerScript.new()
	_metro_layer.name = "MetroNetworkLayer"
	_metro_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_metro_layer.apply_theme(_theme_palette)
	_metro_layer.set_network(_player_data.metro_lines(), _map_zoom, _map_mode == "metro")
	_metro_layer.z_index = 2
	board.add_child(_metro_layer)
	# The map owns its chrome. Sector navigation is represented by map nodes,
	# leaving the image readable instead of stacking unrelated button rows above
	# it.
	var map_header := PanelContainer.new()
	map_header.name = "MapHeader"
	map_header.z_index = 5
	map_header.set_anchors_preset(Control.PRESET_TOP_WIDE)
	map_header.offset_left = 14.0
	map_header.offset_top = 14.0
	map_header.offset_right = -14.0
	map_header.offset_bottom = 72.0
	map_header.add_theme_stylebox_override("panel", _panel_style(Color(COLOR_BACKGROUND, 0.52), Color(COLOR_LINE, 0.72), 1, 5))
	map_header.mouse_filter = Control.MOUSE_FILTER_STOP
	var header_margin := MarginContainer.new()
	for side: String in ["left", "top", "right", "bottom"]:
		header_margin.add_theme_constant_override("margin_" + side, 8)
	map_header.add_child(header_margin)
	var header_row := HBoxContainer.new()
	header_row.add_theme_constant_override("separation", 8)
	header_margin.add_child(header_row)
	var map_back := _make_button("‹", func() -> void: _map_set_zoom("global") if _map_zoom != "global" else _go_back(), 42.0)
	map_back.custom_minimum_size = Vector2(42.0, 42.0)
	map_back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	map_back.tooltip_text = "Volver a la ciudad" if _map_zoom != "global" else "Regresar"
	header_row.add_child(map_back)
	var map_identity := VBoxContainer.new()
	map_identity.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	map_identity.add_child(_make_display_label("NEXUS // MAPA TÁCTICO", 16, COLOR_TEXT))
	var sector_label: String = "CIUDAD GLOBAL"
	if _map_zoom != "global":
		var sector_definition: Dictionary = _player_data.sector(_map_zoom)
		sector_label = _localization.text(str(sector_definition.get("label_key", "map.unknown")), _map_zoom).to_upper()
	map_identity.add_child(_make_mono_label("%s  //  %s  //  CR %d  //  POS %s" % [sector_label, _clock.formatted_time(), _economy.credits(_life), _travel.current_location(_life).to_upper()], 10, COLOR_AMBER))
	header_row.add_child(map_identity)
	var filter_button := _make_button("◈", _map_cycle_filter, 42.0)
	filter_button.custom_minimum_size = Vector2(42.0, 42.0)
	filter_button.size_flags_horizontal = Control.SIZE_SHRINK_END
	filter_button.tooltip_text = "Filtro de nodos: %s" % _map_filter.to_upper()
	header_row.add_child(filter_button)
	board.add_child(map_header)
	_map_route = {}
	if _map_zoom != "global" and not _map_selected.is_empty() and _map_selected != _travel.current_location(_life):
		_map_route = _travel.find_route(_travel.current_location(_life), _map_selected, _map_mode)
	_map_route_layer = NexusRouteLayerScript.new()
	_map_route_layer.name = "RoadRoute"
	_map_route_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_map_route_layer.z_index = 3
	_map_route_layer.apply_theme(_theme_palette)
	_map_route_layer.apply_route_theme(COLOR_CYAN)
	var route_points: Array = Array(_map_route.get("global_points", _map_route.get("points", []))) if _map_zoom == "global" else Array(_map_route.get("points", []))
	var points_by_sector: Dictionary = Dictionary(_map_route.get("points_by_sector", {}))
	if _map_zoom != "global" and points_by_sector.has(_map_zoom):
		route_points = Array(points_by_sector.get(_map_zoom, []))
	_map_route_layer.set_route(route_points, Array(_map_route.get("road_ids", [])))
	board.add_child(_map_route_layer)
	_map_add_nodes(board)
	# The legend belongs to the visible map frame, not to the scrollable artwork.
	# This keeps it in the lower dark safe area even when the map canvas moves.
	if _map_selected.is_empty():
		_map_add_legend(_content)
	else:
		_map_add_detail(_content)
	# The transit schematic yields to an active location sheet. The sheet is an
	# action surface, not another map layer, so no rail cuts through it.
	_metro_layer.visible = _map_selected.is_empty()


func _map_nodes_in_scope() -> Array[String]:
	var visible: Array[String] = []
	var found: Array = _travel.discovered(_life)
	if _map_zoom == "global":
		return visible
	for location_id: String in _player_data.locations():
		var definition: Dictionary = _player_data.location(location_id)
		if str(definition.get("sector_id", "")) != _map_zoom:
			continue
		var encrypted_signal: bool = bool(definition.get("hidden", false)) and not location_id in found
		if not encrypted_signal and not location_id in found and location_id != _travel.current_location(_life):
			continue
		if _map_filter != "normal" and not _map_location_matches_filter(definition, encrypted_signal):
				continue
		visible.append(location_id)
	return visible


func _map_location_matches_filter(definition: Dictionary, encrypted_signal: bool) -> bool:
	if _map_filter in ["normal", "districts"]:
		return true
	if encrypted_signal:
		return _map_filter == "net"
	var node_icon: String = str(definition.get("node_icon", "node_location"))
	var tags: Array = Array(definition.get("tags", []))
	match _map_filter:
		"factions":
			return node_icon == "node_faction" or "factions" in tags
		"crime":
			return node_icon in ["node_danger", "node_crisis"] or "crime" in tags
		"net":
			return node_icon in ["node_intel", "node_discovered", "node_objective"] or "net" in tags
		"transport":
			return str(definition.get("type", "")) == "transport" or node_icon in ["node_travel", "node_fast_travel", "node_transport"]
		"jobs":
			return str(definition.get("type", "")) == "mission" or node_icon in ["node_mission", "node_objective"]
		"property":
			return str(definition.get("type", "")) == "property" or node_icon in ["node_property", "node_time_event", "node_crisis"]
		_:
			return true


func _map_add_nodes(board: Control) -> void:
	if _map_zoom == "global":
		var sector_ids: Array[String] = _player_data.sector_ids()
		for sector_index: int in range(sector_ids.size()):
			var sector_id: String = sector_ids[sector_index]
			var sector_button := _make_button("", func() -> void: _map_set_zoom(sector_id), 58.0)
			sector_button.z_index = 4
			sector_button.name = "MapSector_" + sector_id
			sector_button.z_index = 3
			var current_sector: String = str(_player_data.location(_travel.current_location(_life)).get("sector_id", ""))
			var icon_id: String = str(MAP_SECTOR_PRIMARY_ICONS.get(sector_id, "node_location"))
			_map_add_primary_icon(sector_button, icon_id, Vector2(10.0, 10.0), 38.0, _map_marker_color(icon_id))
			sector_button.tooltip_text = _localization.text(str(_player_data.sector(sector_id).get("label_key", "map.unknown")), sector_id)
			sector_button.custom_minimum_size = Vector2(58.0, 58.0)
			sector_button.add_theme_stylebox_override("normal", _panel_style(Color(COLOR_BACKGROUND, 0.88), COLOR_CYAN if sector_id == current_sector else _map_marker_color(icon_id), 2, 0))
			sector_button.add_theme_stylebox_override("hover", _panel_style(Color(COLOR_SURFACE, 0.96), COLOR_TEXT, 2, 0))
			var anchor: Array = Array(_player_data.sector(sector_id).get("global_anchor", [30, 30]))
			var x: float = float(anchor[0]) / 100.0
			var y: float = float(anchor[1]) / 100.0
			sector_button.anchor_left = x
			sector_button.anchor_right = x
			sector_button.anchor_top = y
			sector_button.anchor_bottom = y
			sector_button.offset_left = -29.0
			sector_button.offset_right = 29.0
			sector_button.offset_top = -29.0
			sector_button.offset_bottom = 29.0
			board.add_child(sector_button)
			_map_add_sector_signal_badges(sector_button, sector_id)
			if sector_id == current_sector:
				_map_add_icon_badge(sector_button, "node_current_position", Vector2(36.0, 36.0), 20.0, COLOR_CYAN)
			var sector_label := _make_mono_label(_localization.text(str(_player_data.sector(sector_id).get("label_key", "map.unknown")), sector_id).to_upper(), 9, COLOR_TEXT)
			sector_label.name = "MapSectorLabel_" + sector_id
			sector_label.z_index = 3
			sector_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			sector_label.set_anchors_preset(Control.PRESET_TOP_LEFT)
			sector_label.anchor_left = x
			sector_label.anchor_right = x
			sector_label.anchor_top = y
			sector_label.anchor_bottom = y
			sector_label.offset_left = -82.0
			sector_label.offset_right = 82.0
			sector_label.offset_top = 35.0
			sector_label.offset_bottom = 54.0
			sector_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
			board.add_child(sector_label)
		return
	for location_id: String in _map_nodes_in_scope():
		var definition: Dictionary = _player_data.location(location_id)
		var encrypted_signal: bool = bool(definition.get("hidden", false)) and not location_id in _travel.discovered(_life)
		var node := _make_button("", func() -> void: _map_select(location_id), 42.0)
		node.z_index = 4
		node.name = "MapLocation_" + location_id
		node.z_index = 3
		var icon_id: String = "node_undiscovered" if encrypted_signal else str(definition.get("node_icon", "node_location"))
		if not _map_add_primary_icon(node, icon_id, Vector2(6.0, 6.0), 44.0, _map_marker_color(icon_id)):
			node.text = location_id
		node.custom_minimum_size = Vector2(56.0, 56.0)
		node.set_anchors_preset(Control.PRESET_TOP_LEFT)
		node.anchor_left = float(definition.get("x", 0.0)) / 100.0
		node.anchor_top = float(definition.get("y", 0.0)) / 100.0
		node.anchor_right = float(definition.get("x", 0.0)) / 100.0
		node.anchor_bottom = float(definition.get("y", 0.0)) / 100.0
		node.offset_left = -28.0
		node.offset_top = -28.0
		node.offset_right = 28.0
		node.offset_bottom = 28.0
		node.tooltip_text = "SEÑAL CIFRADA // REQUIERE INTEL" if encrypted_signal else _localization.text(str(definition.get("label_key", "map.unknown")), location_id)
		node.add_theme_stylebox_override("normal", _panel_style(Color(COLOR_BACKGROUND, 0.90), COLOR_CYAN if location_id == _travel.current_location(_life) else _map_marker_color(icon_id), 2, 0))
		node.add_theme_stylebox_override("hover", _panel_style(Color(COLOR_SURFACE, 0.97), COLOR_TEXT, 2, 0))
		if encrypted_signal:
			node.disabled = true
			node.modulate = Color(0.72, 0.82, 0.94, 0.82)
		if location_id == _travel.current_location(_life):
			_map_add_icon_badge(node, "node_current_position", Vector2(34.0, -2.0), 22.0, COLOR_CYAN)
		board.add_child(node)


func _map_marker_color(icon_id: String) -> Color:
	match icon_id:
		"node_danger", "node_crisis":
			return COLOR_DANGER
		"node_mission", "node_objective", "node_time_event":
			return COLOR_AMBER
		"node_faction", "node_shop", "node_property":
			return COLOR_MAGENTA
		"node_travel", "node_fast_travel", "node_transport":
			return COLOR_CYAN
		"node_intel", "node_discovered", "node_undiscovered":
			return Color("72b8ff")
		_:
			return Color(COLOR_LINE, 0.76)


func _map_add_sector_signal_badges(sector_button: Button, sector_id: String) -> void:
	var badge_positions: Array[Vector2] = [Vector2(2.0, 2.0), Vector2(40.0, 2.0), Vector2(2.0, 40.0)]
	var signal_icons: Array = Array(MAP_SECTOR_SIGNAL_ICONS.get(sector_id, []))
	for index: int in range(mini(signal_icons.size(), badge_positions.size())):
		var icon_id: String = str(signal_icons[index])
		_map_add_icon_badge(sector_button, icon_id, badge_positions[index], 16.0, _map_marker_color(icon_id))


func _map_add_primary_icon(parent: Control, icon_id: String, icon_position: Vector2, icon_size: float, tint: Color = Color.WHITE) -> bool:
	return _map_add_icon_texture(parent, "MapPrimary_", icon_id, icon_position, icon_size, tint)


func _map_add_icon_badge(parent: Control, icon_id: String, badge_position: Vector2, icon_size: float, tint: Color = Color.WHITE) -> void:
	_map_add_icon_texture(parent, "MapBadge_", icon_id, badge_position, icon_size, tint)


func _map_add_icon_texture(parent: Control, name_prefix: String, icon_id: String, icon_position: Vector2, icon_size: float, tint: Color) -> bool:
	var texture: Texture2D = IconRegistry.load_nexus_icon(icon_id, "map")
	if texture == null:
		return false
	var icon := TextureRect.new()
	icon.name = name_prefix + icon_id
	icon.texture = texture
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.position = icon_position
	icon.size = Vector2(icon_size, icon_size)
	icon.modulate = tint
	parent.add_child(icon)
	return true


func _map_add_legend(host: Control) -> void:
	var legend := PanelContainer.new()
	_map_legend = legend
	legend.name = "MapLegend"
	legend.custom_minimum_size.y = 112.0
	legend.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	legend.add_theme_stylebox_override("panel", _panel_style(Color(COLOR_BACKGROUND, 0.72), Color(COLOR_LINE, 0.68), 1, 0))
	legend.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var margin := MarginContainer.new()
	for side: String in ["left", "top", "right", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 9)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	legend.add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 4)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(column)
	var title_row := HBoxContainer.new()
	title_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var title := _make_mono_label("LECTURA // %s" % ("CIUDAD" if _map_zoom == "global" else "SECTOR"), 10, COLOR_CYAN)
	title_row.add_child(title)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_row.add_child(spacer)
	title_row.add_child(_make_mono_label("NEXUS // MAP KEY", 8, COLOR_MUTED))
	column.add_child(title_row)
	var entries := GridContainer.new()
	entries.name = "MapLegendEntries"
	entries.columns = 2
	entries.add_theme_constant_override("h_separation", 14)
	entries.add_theme_constant_override("v_separation", 3)
	entries.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(entries)
	_map_add_legend_item(entries, "M1", "LÍNEA DE METRO", Color("6f9864"), "")
	_map_add_legend_item(entries, "RUTA", "TRAYECTORIA ACTIVA", COLOR_CYAN, "")
	_map_add_legend_item(entries, "NODO", "UBICACIÓN / DESTINO", COLOR_AMBER, "node_location")
	_map_add_legend_item(entries, "POS", "POSICIÓN ACTUAL", COLOR_CYAN, "node_current_position")
	host.add_child(legend)


func _map_add_legend_item(parent: Control, key_text: String, label_text: String, accent: Color, icon_id: String) -> void:
	var item := HBoxContainer.new()
	item.custom_minimum_size = Vector2(0.0, 27.0)
	item.add_theme_constant_override("separation", 6)
	item.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var glyph := Control.new()
	glyph.custom_minimum_size = Vector2(28.0, 24.0)
	glyph.mouse_filter = Control.MOUSE_FILTER_IGNORE
	item.add_child(glyph)
	if icon_id.is_empty():
		var rail := ColorRect.new()
		rail.color = Color(accent, 0.92)
		rail.position = Vector2(2.0, 11.0)
		rail.size = Vector2(24.0, 2.0)
		rail.mouse_filter = Control.MOUSE_FILTER_IGNORE
		glyph.add_child(rail)
		var rail_tick := ColorRect.new()
		rail_tick.color = Color(accent, 0.48)
		rail_tick.position = Vector2(8.0, 7.0)
		rail_tick.size = Vector2(2.0, 10.0)
		rail_tick.mouse_filter = Control.MOUSE_FILTER_IGNORE
		glyph.add_child(rail_tick)
	else:
		_map_add_icon_texture(glyph, "Legend_", icon_id, Vector2(2.0, 2.0), 22.0, accent)
	var copy := VBoxContainer.new()
	copy.add_theme_constant_override("separation", 0)
	copy.mouse_filter = Control.MOUSE_FILTER_IGNORE
	item.add_child(copy)
	copy.add_child(_make_mono_label(key_text, 9, accent))
	copy.add_child(_make_mono_label(label_text, 8, COLOR_MUTED))
	parent.add_child(item)


func _map_add_detail(host: Control) -> void:
	if _map_selected.is_empty() or _player_data.location(_map_selected).is_empty():
		return
	var definition: Dictionary = _player_data.location(_map_selected)
	var open_now: bool = _travel.is_open(_map_selected, _clock.total_minutes)
	var detail_panel := PanelContainer.new()
	detail_panel.name = "MapLocationActions"
	detail_panel.custom_minimum_size.y = 246.0
	detail_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail_panel.add_theme_stylebox_override("panel", _panel_style(Color(COLOR_BACKGROUND, 0.84), Color(COLOR_CYAN, 0.72), 1, 5))
	detail_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var detail_margin := MarginContainer.new()
	for side: String in ["left", "top", "right", "bottom"]:
		detail_margin.add_theme_constant_override("margin_" + side, 8)
	detail_panel.add_child(detail_margin)
	var detail_column := VBoxContainer.new()
	detail_column.add_theme_constant_override("separation", 3)
	detail_margin.add_child(detail_column)
	var title_row := HBoxContainer.new()
	title_row.add_child(_make_display_label(_localization.text(str(definition.get("label_key", "map.unknown")), _map_selected), 16, COLOR_CYAN))
	var title_spacer := Control.new()
	title_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_row.add_child(title_spacer)
	title_row.add_child(_make_mono_label("%s // %s" % [_map_selected.to_upper(), str(definition.get("road_node", "--")).to_upper()], 9, COLOR_MUTED))
	detail_column.add_child(title_row)
	detail_column.add_child(_make_mono_label("ESTADO // %s     NODO // %s" % [_localization.text("map.open" if open_now else "map.closed"), str(definition.get("road_node", "--")).to_upper()], 10, COLOR_MUTED))
	if not open_now and _travel.can_access(_life,_map_selected,_clock.total_minutes):
		detail_column.add_child(_make_mono_label("ACCESO A TU VIVIENDA DISPONIBLE",10,COLOR_CYAN))
	var estimate: Dictionary = _travel.estimate(_travel.current_location(_life), _map_selected, _map_mode, _life)
	_map_tactical_plan = _tactical_routes.compose(_life, _map_selected, _map_mode, _map_route_scanned) if _tactical_routes != null and _map_selected != _travel.current_location(_life) else {}
	if estimate.get("ok", false):
		detail_column.add_child(_make_mono_label("RUTA // %s     TIEMPO // %d MIN     COSTE // %d CR" % [_map_route_label(), int(estimate.get("minutes", 0)), int(estimate.get("fare", 0))], 9, COLOR_TEXT))
	else:
		detail_column.add_child(_make_mono_label(_map_travel_unavailable_label(str(estimate.get("code", "unknown"))), 9, COLOR_DANGER))
	if not _map_route.is_empty() and _map_route.get("ok", false):
		detail_column.add_child(_make_mono_label("ROAD // %s     DIST // %d     LINK // %s" % [", ".join(Array(_map_route.get("road_ids", []))), int(float(_map_route.get("distance", 0.0))), " > ".join(Array(_map_route.get("sector_path", [])))], 8, COLOR_CYAN))
	elif _map_selected != _travel.current_location(_life):
		detail_column.add_child(_make_mono_label("RUTA NO DISPONIBLE // EL NODO NO TIENE CONEXIÓN ACTIVA", 9, COLOR_DANGER))
	if _map_tactical_plan.get("ok", false):
		var weather_text: String = str(_map_tactical_plan.get("weather_id", "clear")).to_upper()
		detail_column.add_child(_make_mono_label("CLIMA // %s     ESCANEO // %s" % [weather_text, "COMPLETO" if _map_route_scanned else "ESTIMACIÓN PARCIAL"], 9, COLOR_AMBER))
		var alternatives := HBoxContainer.new()
		alternatives.add_theme_constant_override("separation", 6)
		detail_column.add_child(alternatives)
		for alternative_value: Variant in _map_tactical_plan.get("alternatives", []):
			var alternative: Dictionary = Dictionary(alternative_value)
			var route_id: String = str(alternative.get("route_id", ""))
			var details: String = "%s\n%d MIN // %d%%" % [str(alternative.get("label", route_id)), int(alternative.get("minutes", 0)), int(float(alternative.get("risk", 0.0)) * 100.0)]
			var route_button := _make_button(details, func() -> void: _select_tactical_route(route_id), 52.0)
			if route_id == _map_route_choice:
				route_button.add_theme_color_override("font_color", COLOR_CYAN)
			alternatives.add_child(route_button)
	var row := GridContainer.new()
	row.columns = 2
	row.add_theme_constant_override("h_separation", 8)
	row.add_theme_constant_override("v_separation", 6)
	detail_column.add_child(row)
	var mode_labels: Array[String] = []
	var mode_ids: Array[String] = []
	for mode_id: String in _player_data.travel_mode_ids():
		mode_ids.append(mode_id)
		var mode_label: String = _localization.text(str(_player_data.travel_mode(mode_id).get("label_key", "map.unknown")), mode_id)
		if mode_id == "vehicle" and not _travel.has_owned_vehicle(_life):
			mode_label += " // BLOQUEADO"
		mode_labels.append(mode_label)
	var current_index: int = maxi(mode_ids.find(_map_mode), 0)
	var mode_selector := _make_level_selector(mode_labels, current_index, func(selected: int) -> void:
		_map_mode = mode_ids[selected]
		_map_route_scanned = false
		_show_map()
	)
	mode_selector.add_theme_stylebox_override("normal", _panel_style(Color(COLOR_BACKGROUND, 0.24), Color(COLOR_LINE, 0.60), 1, 4))
	mode_selector.add_theme_color_override("font_color", COLOR_MUTED)
	mode_selector.custom_minimum_size.x = 180.0
	row.add_child(mode_selector)
	var scan_button := _make_button("ESCANEAR // 10 MIN", _scan_map_route, 48.0)
	scan_button.disabled = not _map_tactical_plan.get("ok", false) or _map_route_scanned
	row.add_child(scan_button)
	var go_button := _make_button("IR // %s" % _map_route_choice.to_upper(), _perform_map_travel, 48.0)
	if not estimate.get("ok", false) or not _map_route.get("ok", false):
		go_button.disabled = true
	row.add_child(go_button)
	row.add_child(_make_button("CANCELAR", _map_cancel_selection, 48.0))
	host.add_child(detail_panel)


func _map_route_label() -> String:
	match _map_mode:
		"walk": return "MIXTA // PIE + CRUCES"
		"metro": return "TRANSITO // METRO"
		"taxi": return "CARRETERA // TAXI"
		"vehicle": return "CARRETERA // VEHÍCULO"
		"underground": return "SUBTERRÁNEA"
		_: return _map_mode.to_upper()


func _map_travel_unavailable_label(code: String) -> String:
	match code:
		"vehicle_not_owned": return "VEHÍCULO NO DISPONIBLE // ADQUIERE O RECUPERA UN VEHÍCULO"
		"insufficient_credits": return "SALDO INSUFICIENTE // CAMBIA A PIE O CANCELA"
		"no_road_route": return "RUTA NO DISPONIBLE // CAMBIA DE TRANSPORTE"
		_: return "TRANSPORTE NO DISPONIBLE // %s" % code.to_upper()


func _map_cycle_filter() -> void:
	var filters: Array[String] = ["normal", "districts", "factions", "crime", "net", "transport", "jobs", "property"]
	var index: int = filters.find(_map_filter)
	_map_filter = filters[posmod(index + 1, filters.size())]
	_show_map()


func _map_set_zoom(zoom: String) -> void:
	if zoom == _map_zoom:
		return
	_transition_direction = 1 if zoom == "global" else -1
	_map_zoom = zoom
	# A sector switch starts a fresh map query, so a selected node from the
	# previous canvas cannot draw a cross-sector line in the wrong coordinate
	# system.
	_map_selected = ""
	# A district always opens with its full known point-of-interest layer.
	_map_filter = "normal"
	_show_map()


func _map_select(location_id: String) -> void:
	_map_interest_id = ""
	_map_selected = location_id
	_map_message = ""
	_map_route_scanned = false
	_map_route_choice = "fast"
	_show_map()


func _select_tactical_route(route_id: String) -> void:
	_map_route_choice = route_id
	_show_map()


func _scan_map_route() -> void:
	if _map_selected.is_empty() or _tactical_routes == null:
		return
	var result: Dictionary = _tactical_routes.scan(_life, _map_selected, _map_mode)
	if result.get("ok", false):
		_map_route_scanned = true
		_map_tactical_plan = result
		_map_message = "Ruta escaneada. Riesgo y confianza actualizados."
	else:
		_map_message = _map_error_text(str(result.get("code","")))
	_show_map()


func _map_cancel_selection() -> void:
	_map_interest_id = ""
	var pending: Dictionary = Dictionary(_life.player.world.travel.get("pending_map_encounter",{})).duplicate(true)
	_life.player.world.travel.erase("pending_map_encounter")
	if not pending.is_empty() and not _saves.save_life(_life,_life.revision).get("ok",false):
		_life.player.world.travel["pending_map_encounter"]=pending
		_map_message="No se pudo guardar la cancelación. Puedes volver a intentarlo."
	_map_selected = ""
	_map_tactical_plan = {}
	_map_route_scanned = false
	_map_route_choice = "fast"
	_show_map()


func _selected_tactical_alternative() -> Dictionary:
	for value: Variant in _map_tactical_plan.get("alternatives", []):
		if str(Dictionary(value).get("route_id", "")) == _map_route_choice:
			return Dictionary(value)
	return {}


func _perform_map_travel() -> void:
	if _map_selected.is_empty() or _transport_authorization_pending:
		return
	_map_tactical_plan = _tactical_routes.compose(_life, _map_selected, _map_mode, _map_route_scanned) if _tactical_routes != null else {}
	var estimate: Dictionary = _selected_tactical_alternative()
	if not estimate.is_empty(): estimate["ok"] = true
	if not estimate.get("ok", false):
		_map_message = _map_error_text(str(_map_tactical_plan.get("code","unknown")))
		_show_map()
		return
	if _map_mode in ["metro", "taxi", "vehicle"]:
		_request_transport_authorization(estimate)
		return
	var destination_name: String = _localization.text(str(_player_data.location(_map_selected).get("label_key", "map.unknown")), _map_selected)
	_ask_confirmation("VIAJAR A " + destination_name.to_upper(), "Tiempo de viaje: %s. Tarifa: %d Credits." % [JourneyPresentation.duration_text(int(estimate.get("minutes", 0))), int(estimate.get("fare", 0))], _perform_map_travel_confirmed)


func _request_transport_authorization(estimate: Dictionary) -> void:
	if not is_instance_valid(_transport_authorizer) or _life == null:
		return
	if not _travel.can_access(_life,_map_selected, _clock.total_minutes + int(estimate.get("minutes", 0))):
		_map_message = _map_error_text("closed")
		_show_map()
		return
	var origin_id: String = _travel.current_location(_life)
	var origin_definition: Dictionary = _player_data.location(origin_id)
	var destination_definition: Dictionary = _player_data.location(_map_selected)
	var route: Dictionary = estimate.get("route",{})
	if not route.get("ok", false):
		_status_label.text = _localization.text("map.failed") % route.get("code", "no_road_route")
		return
	_transport_authorization_pending = true
	_transport_authorizer.request_trip({
		"origin_id": origin_id,
		"destination_id": _map_selected,
		"mode_id": _map_mode,
		"origin_label": _localization.text(str(origin_definition.get("label_key", "map.unknown")), origin_id),
		"destination_label": _localization.text(str(destination_definition.get("label_key", "map.unknown")), _map_selected),
		"fare": int(estimate.get("fare", 0)),
		"minutes": int(estimate.get("minutes", 0)),
		"vehicle_id": _travel.owned_vehicle_id(_life),
		"credits": _economy.credits(_life),
		"route": route,
		"life_revision": _life.revision,
		"route_profile":_map_route_choice,
	}, _audio)


func _on_transport_authorized(context: Dictionary) -> void:
	if not _transport_authorization_pending or not is_instance_valid(_transport_authorizer):
		return
	_transport_authorization_pending = false
	_transport_authorizer.dismiss()
	var expected_origin: String = str(context.get("origin_id", ""))
	var expected_destination: String = str(context.get("destination_id", ""))
	var expected_mode: String = str(context.get("mode_id", ""))
	if expected_origin != _travel.current_location(_life) or expected_destination != _map_selected or expected_mode != _map_mode or str(context.get("route_profile",""))!=_map_route_choice:
		_map_message = "La autorización caducó. Revisa el trayecto antes de confirmar."
		_show_map()
		return
	# The terminal never charges credits. Recheck immediately before asking the
	# transactional travel service to commit its route, money and save together.
	_map_tactical_plan = _tactical_routes.compose(_life,expected_destination,expected_mode,_map_route_scanned)
	var current_estimate: Dictionary = _selected_tactical_alternative()
	current_estimate["ok"] = not current_estimate.is_empty()
	if int(context.get("life_revision",-1)) != _life.revision or int(context.get("fare",-1)) != int(current_estimate.get("fare",-2)) or int(context.get("minutes",-1)) != int(current_estimate.get("minutes",-2)) or Array(Dictionary(context.get("route",{})).get("road_ids",[])) != Array(Dictionary(current_estimate.get("route",{})).get("road_ids",[])):
		_map_message = "La ruta o sus condiciones cambiaron. Confirma de nuevo; no se ha cobrado."
		_show_map()
		return
	if not current_estimate.get("ok", false) or _economy.credits(_life) < int(current_estimate.get("fare", 0)):
		_map_message = "No se pudo autorizar el viaje. Revisa el saldo y el transporte."
		_show_map()
		return
	_perform_map_travel_confirmed()


func _on_transport_authorization_cancelled() -> void:
	_transport_authorization_pending = false
	if is_instance_valid(_status_label):
		_map_message = "Transporte cancelado. No se ha cobrado ni avanzado el tiempo."
		_show_map()


func _perform_map_travel_confirmed() -> void:
	_transport_authorization_pending = false
	if _map_selected.is_empty():
		return
	var origin_id: String = _travel.current_location(_life)
	var previous_interest: Dictionary = Dictionary(_life.player.world.travel.get("pending_map_encounter",{})).duplicate(true)
	if not _map_interest_id.is_empty():
		_life.player.world.travel["pending_map_encounter"]={"interest_id":_map_interest_id,"location_id":_map_selected}
	else: _life.player.world.travel.erase("pending_map_encounter")
	var planned_route: Dictionary = {}
	_map_tactical_plan = _tactical_routes.compose(_life, _map_selected, _map_mode, _map_route_scanned) if _tactical_routes != null else {}
	var result: Dictionary = _tactical_routes.execute(_life, _map_tactical_plan, _map_route_choice, _random.stream("travel")) if _tactical_routes != null else _travel.travel(_life, _map_selected, _map_mode, _random.stream("travel"))
	if not result.get("ok", false):
		if previous_interest.is_empty(): _life.player.world.travel.erase("pending_map_encounter")
		else: _life.player.world.travel["pending_map_encounter"]=previous_interest
		_stop_transport_audio()
		_map_message = _map_error_text(str(result.get("code","unknown")))
		_status_label.text = _localization.text("map.failed") % result.get("code", "unknown")
		_show_map()
		return
	var event: Dictionary = result.get("event", {})
	planned_route = result.get("route",{})
	_map_message = "Viaje completado: %s · %d Credits." % [JourneyPresentation.duration_text(int(result.get("minutes",0))),int(result.get("fare",0))]
	_status_label.text = _map_message
	var mode: Dictionary = _player_data.travel_mode(str(result.get("mode", "")))
	var plate_id: String = str(mode.get("transition", ""))
	_play_committed_travel_audio(str(result.get("mode", "")))
	if not plate_id.is_empty():
		_show_map_transit(_finish_transport_transition, {
			"origin": origin_id,
			"destination": str(result.get("destination", "")),
			"mode": str(result.get("mode", "")),
			"route": planned_route,
			"clock": _clock.formatted_time(),
			"fare": int(result.get("fare", 0)),
			"minutes": int(result.get("minutes", 0)),
		})
		return
	_stop_transport_audio()
	_finish_transport_transition()


func _finish_transport_transition() -> void:
	_stop_transport_audio()
	var pending: Dictionary = _life.player.world.travel.get("pending_map_encounter",{})
	if not pending.is_empty() and str(pending.location_id)==_travel.current_location(_life):
		_life.player.world.travel.erase("pending_map_encounter")
		_map_interest_id=str(pending.interest_id)
		_map_selected=str(pending.location_id)
		_operation_route_destination.clear()
		_begin_scene_encounter("map_interest",str(pending.location_id))
		if _combat==null: _life.player.world.travel["pending_map_encounter"]=pending
		return
	if not _operation_route_destination.is_empty():
		var mission_id := str(_operation_route_destination.mission_id)
		var arrived := str(_operation_route_destination.location_id)==_travel.current_location(_life)
		_operation_route_destination.clear()
		if arrived and str(_missions.state_for(_life,mission_id).get("status","")) in ["active","partial"]:
			_show_missions(mission_id)
			_operation_page="investigation"
			_nexus_console.page="investigation"
			_nexus_console.refresh(_operations_snapshot())
			return
	if not _work_destination.is_empty():
		var work_id := str(_work_destination.id)
		var arrived := str(_work_destination.location_id)==_travel.current_location(_life)
		_work_destination.clear()
		if arrived: _show_internet("job",work_id); return
	if not _housing_destination.is_empty():
		var property_id := _housing_destination
		_housing_destination=""
		if str(_living_data.property(property_id).get("location_id",""))==_travel.current_location(_life):
			_show_internet("residence" if bool(_internet.housing(_life,property_id).get("residential",false)) else "property",property_id)
			return
	_show_map(_travel.current_location(_life))


func _play_committed_travel_audio(mode_id: String) -> void:
	if _audio == null:
		return
	match mode_id:
		"metro":
			_audio.play_sfx(&"transport_departure", &"travel", 0.92)
		"taxi":
			_audio.play_sfx(&"transport_departure", &"travel", 0.84)
			_audio.play_sfx(&"vehicle_drive", &"travel_drive", 0.72)
		"vehicle":
			_audio.play_sfx(&"transport_departure", &"travel", 0.98)
			_audio.play_sfx(&"vehicle_drive", &"travel_drive", 0.82)


func _stop_transport_audio() -> void:
	if _audio == null:
		return
	_audio.stop_channel(&"travel", 0.10)
	_audio.stop_channel(&"travel_drive", 0.10)
	_audio.stop_channel(&"ignition", 0.06)


func _perform_map_rest() -> void:
	_ask_confirmation("DESCANSAR", "Descansar avanzará 8 horas y modificará el estado Neural.", _perform_map_rest_confirmed)


func _perform_map_rest_confirmed() -> void:
	var result: Dictionary = _travel.rest(_life, 8)
	_status_label.text = _localization.text("map.rested") % int(result.get("minutes", 0)) if result.get("ok", false) else _localization.text("map.failed") % result.get("code", "unknown")
	_show_map()


func _show_settings() -> void:
	_set_current_view(&"settings")
	_clear_content()
	_mount_frontend(&"settings")


func _show_developer() -> void:
	if not _developer_enabled:
		return
	_set_current_view(&"developer")
	_clear_content()
	_screen_title.text = _localization.text("developer.title")
	var diagnostic := _make_label(_localization.text("developer.summary") % [str(_services["profile_name"]), _life.life_id, _life.revision, _life.world_seed, _saves.life_main_path(_life.life_id)], 14, Color("dce5f5"))
	diagnostic.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_content.add_child(diagnostic)
	_performance_label = _make_label("", 14, Color("24d0ce"))
	_content.add_child(_performance_label)
	_content.add_child(_make_button(_localization.text("developer.advance"), func() -> void: _perform_time_action("wait_60"), 72.0))
	_content.add_child(_make_button(_localization.text("developer.feedback"), func() -> void: _events.publish("action_confirmed", {"source": "developer"}), 72.0))
	var telemetry_snapshot: Dictionary = _telemetry.snapshot()
	_content.add_child(_make_label(_localization.text("developer.telemetry") % JSON.stringify(telemetry_snapshot["counters"]), 13, Color("93a7c7")))
	if _combat != null:
		var record: Dictionary = _combat.diagnostic_record()
		_content.add_child(_make_label("COMBAT %s // TICK %d // EVENTS %d // COMMANDS %d" % [record["rules_version"], _combat.current_tick, record["events"].size(), record["commands"].size()], 12, Color("f2b84b")))
	_content.add_child(_make_label(_localization.text("developer.gallery"), 14, Color("24d0ce")))
	var gallery_row := HBoxContainer.new()
	gallery_row.add_theme_constant_override("separation", 10)
	_content.add_child(gallery_row)
	var gallery_selector := OptionButton.new()
	for transition_id: String in _player_data.transition_ids():
		gallery_selector.add_item(transition_id)
	gallery_selector.custom_minimum_size = Vector2(420.0, 58.0)
	gallery_selector.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gallery_selector.focus_mode = Control.FOCUS_NONE
	gallery_selector.add_theme_font_size_override("font_size", 12)
	if _font_mono != null:
		gallery_selector.add_theme_font_override("font", _font_mono)
	gallery_row.add_child(gallery_selector)
	gallery_row.add_child(_make_button(_localization.text("developer.view"), func() -> void: _show_transition(_player_data.transition_ids()[gallery_selector.selected], func() -> void: _show_developer()), 58.0))


func _make_setting_label(label_text: String, value: float) -> Label:
	return _make_label("%s  %d%%" % [label_text, int(value * 100.0)], 15, COLOR_MUTED)


func _make_level_selector(labels: Array[String], selected: int, callback: Callable) -> OptionButton:
	var selector := OptionButton.new()
	selector.focus_mode = Control.FOCUS_NONE
	selector.add_theme_font_size_override("font_size", 12)
	if _font_body != null:
		selector.add_theme_font_override("font", _font_body)
	for index: int in range(labels.size()):
		selector.add_item(labels[index], index)
	selector.select(clampi(selected, 0, labels.size() - 1))
	selector.custom_minimum_size.y = 58.0
	selector.item_selected.connect(callback)
	return selector


func _save_settings() -> void:
	_settings.sanitize()
	_status_label.text = "GUARDANDO AJUSTES // NEXUS OS"
	var result: Dictionary = _saves.save_settings(_settings)
	if result.get("ok", false):
		_audio.apply_settings(_settings)
		_localization.set_language(_settings.language)
		_game_sense.update_settings(_settings)
		_telemetry.increment("settings_saved")
		_status_label.text = _localization.text("settings.saved")
		if _is_frontend_console() and _current_view == &"settings": _frontend_message(_localization.text("settings.saved"),false)
	else:
		_status_label.text = _localization.text("status.save_error") % result.get("code", "unknown")
		_frontend_message("No se pudieron guardar los ajustes. Cambia una opción para reintentar.")


func _manual_save_life() -> void:
	if _frontend_busy: return
	if _life == null or _life.player == null:
		return
	_frontend_busy = true
	_show_loading_overlay("GUARDANDO PARTIDA", "Conservando tu progreso.")
	await get_tree().process_frame
	var result: Dictionary = _saves.save_life(_life, _life.revision)
	await _hide_loading_overlay()
	_frontend_busy = false
	if result.get("ok", false):
		_frontend_message("Partida guardada.",false)
	else:
		_frontend_message("No se pudo guardar. Puedes reintentar sin salir de la partida.")


func _on_master_volume_changed(value: float) -> void:
	_settings.master_volume = value
	_audio.apply_settings(_settings)
	_settings_timer.start()


func _on_language_selected(index: int) -> void:
	_settings.language = "es" if index == 0 else "en"
	_save_settings()
	if _is_frontend_console(): _show_settings()
	else: _rebuild_shell_for_language()


func _on_haptics_selected(index: int) -> void:
	_settings.haptics_intensity = index
	_save_settings()


func _on_shake_selected(index: int) -> void:
	_settings.screen_shake = index
	_apply_theme_tokens(_theme_id, false)
	_save_settings()


func _on_flash_selected(index: int) -> void:
	_settings.flash_intensity = index
	_apply_theme_tokens(_theme_id, false)
	_save_settings()


func _on_glitch_selected(index: int) -> void:
	_settings.glitch_intensity = index
	_apply_theme_tokens(_theme_id, false)
	_save_settings()


func _perform_time_action(action_id: String, requires_confirmation: bool = true) -> void:
	if requires_confirmation and _current_view == &"field":
		_ask_confirmation("AVANZAR EL TIEMPO", "La acción %s avanzará el reloj y puede activar eventos del mundo." % action_id.to_upper(), func() -> void: _perform_time_action_confirmed(action_id))
		return
	_perform_time_action_confirmed(action_id)


func _perform_time_action_confirmed(action_id: String) -> void:
	var result: Dictionary = _action_time.perform(action_id)
	if is_instance_valid(_clock_label):
		_clock_label.text = _clock.formatted_time()
	if result.get("ok", false):
		_status_label.text = _localization.text("status.action_saved") % [result["minutes"], _life.revision]
	else:
		_status_label.text = _localization.text("status.action_rejected") % result.get("code", "unknown")


func _on_play_area_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and event.pressed:
		_tap_world_target(event.position)
		_status_label.text = _localization.text("status.touch")
		accept_event()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		_tap_world_target(event.position)
		_status_label.text = _localization.text("status.pointer")
		accept_event()


func _move_marker_to(target_position: Vector2) -> void:
	if not is_instance_valid(_play_area) or not is_instance_valid(_marker):
		return
	var maximum := Vector2(maxf(_play_area.size.x - MARKER_SIZE.x, 0.0), maxf(_play_area.size.y - MARKER_SIZE.y, 0.0))
	_marker.position = target_position.clamp(Vector2.ZERO, maximum)


func _center_marker() -> void:
	if is_instance_valid(_play_area):
		_move_marker_to((_play_area.size - MARKER_SIZE) * 0.5)


func _tap_world_target(screen_position: Vector2) -> void:
	if not is_instance_valid(_play_area) or _field_map.is_empty():
		return
	var map_position := Vector2(screen_position.x / maxf(_play_area.size.x, 1.0) * 100.0, screen_position.y / maxf(_play_area.size.y, 1.0) * 100.0)
	_movement.set_target(_life.player.world, map_position.x, map_position.y)


func _tick_field(dt: float) -> void:
	if _field_map.is_empty() or _life.player.world.map_id.is_empty():
		return
	var world: WorldState = _life.player.world
	_movement.step(world, _life.player, dt)
	var result: Dictionary = _stealth.step(world, _life.player, _field_map, dt)
	for event: Variant in result.get("events", []):
		if str(Dictionary(event).get("to", "")) == "alert" and not _alert_shown.get(str(Dictionary(event).get("npc_id", "")), false):
			_pending_combat_npc_id = str(Dictionary(event).get("npc_id", ""))
			_alert_shown[_pending_combat_npc_id] = true
			if str(_player_data.npc(_pending_combat_npc_id).get("kind", "")) != "guard":
				_status_label.text = "TESTIGO EN ALERTA // %s" % _pending_combat_npc_id.to_upper()
				continue
			var alert_id: String = _player_data.resolve_transition("detection_alert")
			if not alert_id.is_empty():
				_show_transition(alert_id, func() -> void: _show_combat_warning())
				return
		if str(Dictionary(event).get("to", "")) != "alert":
			_alert_shown[str(Dictionary(event).get("npc_id", ""))] = false
	_sync_field_markers()
	_field_drift += dt
	if is_instance_valid(_field_bg):
		var drift: Dictionary = _field_map.get("parallax_drift", {"speed": 0.0, "zoom": 1.0})
		var offset: float = sin(_field_drift * float(drift.get("speed", 0.0)) * 0.1) * 8.0
		_field_bg.position = Vector2(offset, 0.0)
		_field_bg.size = _play_area.size + Vector2(16.0, 0.0)


func _sync_field_markers() -> void:
	if not is_instance_valid(_play_area) or _field_map.is_empty():
		return
	var area: Vector2 = _play_area.size
	if area.x <= 0.0 or area.y <= 0.0:
		return
	_marker.position = Vector2(_life.player.world.player_x / 100.0 * area.x, _life.player.world.player_y / 100.0 * area.y) - MARKER_SIZE * 0.5
	for npc_entry: Variant in _life.player.world.npcs:
		var npc_id: String = str(Dictionary(npc_entry).get("npc_id", ""))
		if not _field_npc_markers.has(npc_id):
			continue
		var marker: ColorRect = _field_npc_markers[npc_id]
		marker.position = Vector2(float(Dictionary(npc_entry).get("x", 0.0)) / 100.0 * area.x, float(Dictionary(npc_entry).get("y", 0.0)) / 100.0 * area.y) - marker.size * 0.5
		var state: String = str(Dictionary(npc_entry).get("state", "unaware"))
		if state == "down":
			marker.color = Color("3a4356")
		elif state == "alert":
			marker.color = Color("ee3d64")
		elif state == "suspicious":
			marker.color = Color("f2b84b")
		elif npc_id == "alley_guard":
			marker.color = Color("f2b84b")
		else:
			marker.color = Color("93a7c7")


func _set_field_stance(stance: String) -> void:
	var result: Dictionary = _movement.set_stance(_life.player.world, stance)
	if result.get("ok", false):
		_persist_field()
		_status_label.text = _localization.text("field.stance") % stance.to_upper()
	else:
		_status_label.text = _localization.text("field.failed") % result.get("code", "unknown")


func _perform_field_interact() -> void:
	if _field_map.is_empty():
		return
	var nearby: Dictionary = _interactions.nearest(_life.player.world, _field_map)
	if nearby.is_empty():
		_status_label.text = _localization.text("field.nothing") 
		return
	var result: Dictionary = {"ok": false, "code": "unknown"}
	if str(nearby.get("kind", "")) == "door":
		result = _interactions.open_door(_life.player.world, _life.player, _field_map, str(nearby.get("id", "")))
	else:
		result = _interactions.interact_terminal(_life.player.world, _life.player, _life, _field_map, str(nearby.get("id", "")), _random.stream("loot"), _saves)
	if result.get("ok", false) and _persist_field():
		_status_label.text = _localization.text("field.interacted") % result.get("code", "unknown")
	else:
		_status_label.text = _localization.text("field.failed") % result.get("code", "unknown")


func _perform_field_takedown() -> void:
	if _field_map.is_empty():
		return
	var target: Dictionary = {}
	var best_distance: float = -1.0
	for npc_entry: Variant in _life.player.world.npcs:
		var npc_id: String = str(Dictionary(npc_entry).get("npc_id", ""))
		var distance: float = Vector2(_life.player.world.player_x, _life.player.world.player_y).distance_to(Vector2(float(Dictionary(npc_entry).get("x", 0.0)), float(Dictionary(npc_entry).get("y", 0.0))))
		if best_distance < 0.0 or distance < best_distance:
			target = Dictionary(npc_entry)
			best_distance = distance
	if target.is_empty():
		_status_label.text = _localization.text("field.nothing")
		return
	var result: Dictionary = _stealth.takedown(_life.player.world, _life.player, _field_map, str(target.get("npc_id", "")))
	if result.get("ok", false) and _persist_field():
		_status_label.text = _localization.text("field.takedown_done") % result.get("xp", 0)
		_sync_field_markers()
	else:
		_status_label.text = _localization.text("field.failed") % result.get("code", "unknown")


func _persist_field() -> bool:
	_status_label.text = "GUARDANDO ESTADO DEL MUNDO // REV %d" % _life.revision
	var saved: Dictionary = _saves.save_life(_life, _life.revision)
	if not saved.get("ok", false):
		_status_label.text = _localization.text("status.save_error") % saved.get("code", "unknown")
		return false
	return true


func _show_map_transit(after: Callable, context: Dictionary) -> void:
	_scene_transition_serial += 1
	_transition_return = after
	_transition_closing = false
	_set_current_view(&"transition")
	_clear_content()
	var origin := _player_data.location(str(context.origin))
	var destination := _player_data.location(str(context.destination))
	var mode := _player_data.travel_mode(str(context.mode))
	context.origin_label = _localization.text(str(origin.label_key),str(context.origin))
	context.destination_label = _localization.text(str(destination.label_key),str(context.destination))
	context.mode_label = _localization.text(str(mode.label_key),str(context.mode))
	context.weather = _world_director.weather_id(_life,str(origin.sector_id))
	context.texture = load(_player_data.global_map_image())
	context.departure_image = _player_data.location_view_path(str(context.origin),"approach")
	context.arrival_image = _player_data.location_view_path(str(context.destination),"approach")
	context.transit_image = _player_data.transition(str(mode.transition)).get("file","")
	_nexus_console = preload("res://ui/map_transit_console.gd").new()
	_nexus_console.setup(context,_theme_palette)
	_nexus_console.finished.connect(_close_transition)
	add_child(_nexus_console)
	move_child(_nexus_console,_transition_director.get_index())
	get_node("SafeArea").visible = false
	_global_overlay.visible = false
	_ambient_telemetry.visible = false


func _show_transition(transition_id: String, after: Callable, context: Dictionary = {}) -> void:
	_scene_transition_serial += 1
	var serial: int = _scene_transition_serial
	_transition_return = after
	_transition_closing = false
	_set_current_view(&"transition")
	_clear_content()
	if is_instance_valid(_top_chrome):
		_top_chrome.visible = false
	if is_instance_valid(_bottom_nav):
		_bottom_nav.visible = false
	var entry: Dictionary = _player_data.transition(transition_id)
	_screen_title.text = _localization.text("transition.title")
	var plate := TextureRect.new()
	plate.custom_minimum_size = Vector2(0.0, 640.0)
	plate.size_flags_vertical = Control.SIZE_EXPAND_FILL
	plate.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	plate.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.modulate = Color(1.0, 1.0, 1.0, 0.0)
	_content.add_child(plate)
	var file_path: String = str(entry.get("file", ""))
	if ResourceLoader.exists(file_path):
		plate.texture = load(file_path) as Texture2D
	_content.add_child(_make_label(_localization.text(str(entry.get("label_key", "transition.unknown")), transition_id), 16, Color("f2b84b")))
	if not context.is_empty():
		var origin_name: String = str(context.get("origin", "NEXUS"))
		var destination_name: String = str(context.get("destination", "UNKNOWN"))
		var mode_name: String = str(context.get("mode", "LINK"))
		_content.add_child(_make_mono_label("ORIGIN // %s     DEST // %s     MODE // %s" % [origin_name.to_upper(), destination_name.to_upper(), mode_name.to_upper()], 10, COLOR_CYAN))
		_content.add_child(_make_mono_label("PACKETS // %04d     ROUTE // %s     CLOCK // %s" % [int(float(context.get("route", {}).get("distance", 0.0)) * 17.0), ", ".join(Array(context.get("route", {}).get("road_ids", []))), str(context.get("clock", "--:--"))], 10, COLOR_MUTED))
		if context.has("fare") or context.has("minutes"):
			_content.add_child(_make_mono_label("TRANSIT // %03d MIN     COSTE // %03d CR     REGISTRO // PERSISTENTE" % [int(context.get("minutes", 0)), int(context.get("fare", 0))], 10, COLOR_AMBER))
	_content.add_child(_make_mono_label("LINK AUTOMÁTICO // ESC PARA SALIR", 10, COLOR_MUTED))
	var reveal := create_tween()
	reveal.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	reveal.tween_property(plate, "modulate:a", 1.0, 0.42)
	var duration: float = 1.75
	if str(entry.get("trigger", "")).begins_with("map_entry"):
		duration = 1.25
	get_tree().create_timer(duration).timeout.connect(func() -> void:
		if serial == _scene_transition_serial:
			_close_transition()
	)


func _invalidate_scene_transition() -> void:
	_scene_transition_serial += 1
	_transition_return = Callable()
	_transition_closing = true


func _close_transition() -> void:
	if _transition_closing:
		return
	_transition_closing = true
	if _transition_return.is_valid():
		var callback := _transition_return
		_transition_return = Callable()
		callback.call()


func _on_global_event(event_name: StringName, payload: Dictionary) -> void:
	if event_name == &"world_time_advanced":
		_status_label.text = _localization.text("status.time") % [payload.get("action_id"), payload.get("minutes")]
	var category := ""
	if event_name == &"world_time_advanced" and str(payload.get("action_id","")).begins_with("travel_") and int(payload.get("minutes",0))>0: category="travel"
	elif event_name == &"market_purchase": category="purchase"
	elif event_name == &"combat_result_committed" and payload.get("outcome","")=="victory": category="combat"
	if not category.is_empty() and _cipher_economy != null:
		var previous := _life.metadata.duplicate(true)
		var outbox: Array = _life.metadata.get("cipher_activity",[])
		var date := CipherEconomyService.local_date()
		var record := {"category": category, "date": date}
		if not outbox.has(record): outbox.append(record)
		_life.metadata["cipher_activity"]=outbox
		if not _save_life_snapshot(): _life.metadata=previous


func _persist_armory() -> bool:
	_status_label.text = "GUARDANDO EQUIPO // REV %d" % _life.revision
	var saved: Dictionary = _saves.save_life(_life, _life.revision)
	if not saved.get("ok", false):
		_status_label.text = _localization.text("status.save_error") % saved.get("code", "unknown")
		return false
	return true


func _stock_count(player: PlayerState, item_id: String) -> int:
	var total: int = 0
	for entry: Variant in player.inventory:
		if str(Dictionary(entry).get("definition_id", "")) == item_id:
			total += int(Dictionary(entry).get("quantity", 0))
	return total


func _reserve_materials(player: PlayerState) -> int:
	var total: int = 0
	for entry: Variant in player.inventory:
		var definition: Dictionary = _player_data.item(str(Dictionary(entry).get("definition_id", "")))
		if str(definition.get("category", "")) == "material":
			total += int(Dictionary(entry).get("quantity", 0))
	return total


func _on_feedback_requested(profile: Dictionary) -> void:
	if profile.get("haptics_enabled", false) and OS.has_feature("mobile"):
		Input.vibrate_handheld(20, float(profile.get("haptics_intensity", 1)) / 3.0)


func _clear_content() -> void:
	if is_instance_valid(_backdrop_image): _backdrop_image.visible = true
	if is_instance_valid(_backdrop_tint): _backdrop_tint.visible = true
	if is_instance_valid(_nexus_console):
		_nexus_console.queue_free()
		_nexus_console = null
	if has_node("SafeArea"): get_node("SafeArea").visible = true
	if _current_view != &"combat" and _combat != null and not _combat.resolved:
		_combat.set_paused(true)
	_play_area = null
	_marker = null
	_clock_label = null
	_performance_label = null
	_combat_player_label = null
	_combat_enemy_label = null
	_combat_telegraph_label = null
	if is_instance_valid(_top_chrome):
		_top_chrome.visible = _game_entered and not _map_fullscreen
	if is_instance_valid(_bottom_nav):
		_bottom_nav.visible = _game_entered and not _map_fullscreen
	if is_instance_valid(_map_legend_overlay):
		_map_legend_overlay.queue_free()
		_map_legend_overlay = null
		_map_legend = null
	for child: Node in _content.get_children():
		_content.remove_child(child)
		child.queue_free()


func _rebuild_shell_for_language() -> void:
	for child: Node in get_children():
		if child == _settings_timer:
			continue
		remove_child(child)
		child.queue_free()
	_build_shell()
	_apply_safe_area()
	_show_settings()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		if _is_frontend_console() and not _frontend_busy: _ask_confirmation("SALIR DEL JUEGO","Se guardará tu progreso antes de cerrar.",_quit_application)
		elif not _frontend_busy: _ask_confirmation("SALIR DEL JUEGO","Se guardará tu progreso antes de cerrar.",_quit_application)
	if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_APPLICATION_FOCUS_OUT] and _combat != null and not _combat.resolved:
		_combat.set_paused(true)
	if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_CLOSE_REQUEST] and is_instance_valid(_settings_timer) and not _settings_timer.is_stopped():
		_settings_timer.stop()
		_save_settings()


func _build_top_chrome() -> Control:
	var panel := PanelContainer.new()
	panel.custom_minimum_size.y = 112.0
	panel.add_theme_stylebox_override("panel", _panel_style(Color(COLOR_BACKGROUND, 0.95), COLOR_LINE, 1, 4))
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 18)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_right", 18)
	margin.add_theme_constant_override("margin_bottom", 12)
	panel.add_child(margin)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 9)
	margin.add_child(row)
	_back_button = _make_utility_button("‹", "Regresar", _go_back)
	_back_button.add_theme_font_size_override("font_size", 31)
	row.add_child(_back_button)
	var identity := VBoxContainer.new()
	identity.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	identity.add_theme_constant_override("separation", 1)
	row.add_child(identity)
	identity.add_child(_make_label("NEXUS // PERSONAL OS", 12, COLOR_CYAN))
	_screen_title = _make_display_label("NEXUS", 28, COLOR_TEXT)
	_screen_title.custom_minimum_size.x = 170.0
	_screen_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_screen_title.clip_text = true
	_screen_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	identity.add_child(_screen_title)
	var telemetry := VBoxContainer.new()
	telemetry.add_theme_constant_override("separation", 1)
	row.add_child(telemetry)
	var time_label := _make_mono_label(_clock.formatted_time(), 24, COLOR_AMBER)
	time_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	telemetry.add_child(time_label)
	var credit_label := _make_mono_label("%06d ¢" % _economy.credits(_life), 13, COLOR_MUTED)
	credit_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	telemetry.add_child(credit_label)
	var utilities := HBoxContainer.new()
	utilities.add_theme_constant_override("separation", 5)
	row.add_child(utilities)
	utilities.add_child(_make_utility_button("⚙", "Ajustes", _show_settings))
	utilities.add_child(_make_utility_button("⌂", "Menú principal", _return_to_menu))
	return panel


func _build_bottom_nav() -> Control:
	_nav_buttons.clear()
	var panel := PanelContainer.new()
	panel.custom_minimum_size.y = 82.0
	panel.add_theme_stylebox_override("panel", _panel_style(Color(COLOR_SURFACE, 0.96), COLOR_LINE, 1, 10))
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 8)
	margin.add_theme_constant_override("margin_top", 7)
	margin.add_theme_constant_override("margin_right", 8)
	margin.add_theme_constant_override("margin_bottom", 7)
	panel.add_child(margin)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 7)
	margin.add_child(row)
	row.add_child(_make_nav_button("‹  REGRESAR", &"back", _go_back))
	row.add_child(_make_nav_button("NEXUS", &"hub", _show_hub))
	var unread: int = _notifications.unread_count(_life, _clock.total_minutes) if _notifications != null else 0
	row.add_child(_make_nav_button("AVISOS  %02d" % unread, &"notifications", _show_notifications))
	return panel


func _make_nav_button(label_text: String, view_id: StringName, callback: Callable) -> Button:
	var button := _make_button(label_text, callback, 62.0)
	button.add_theme_font_size_override("font_size", 13)
	_nav_buttons[view_id] = button
	return button


func _make_utility_button(label_text: String, tooltip: String, callback: Callable) -> Button:
	var button := _make_button(label_text, callback, 54.0)
	button.custom_minimum_size = Vector2(54.0, 54.0)
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button.add_theme_font_size_override("font_size", 20)
	button.tooltip_text = tooltip
	return button


func _refresh_navigation_state() -> void:
	if is_instance_valid(_back_button):
		_back_button.visible = _game_entered and not _current_view in [&"hub", &"combat_warning", &"combat", &"transition"]
		_back_button.disabled = _view_history.is_empty()
	var active_view: StringName = _current_view
	if _nav_buttons.has(&"notifications") and _notifications != null:
		(_nav_buttons[&"notifications"] as Button).text = "AVISOS  %02d" % _notifications.unread_count(_life, _clock.total_minutes)
	if active_view == &"equipment_slot":
		active_view = &"armory"
	elif active_view == &"cyberware_slot":
		active_view = &"neural"
	for view_id: Variant in _nav_buttons.keys():
		var button: Button = _nav_buttons[view_id]
		if StringName(view_id) == &"back":
			button.disabled = _view_history.is_empty()
			_set_button_visual_state(button, &"blocked" if button.disabled else &"idle")
			continue
		var active: bool = StringName(view_id) == active_view
		button.add_theme_color_override("font_color", COLOR_CYAN if active else COLOR_MUTED)
		button.add_theme_color_override("font_hover_color", COLOR_TEXT)
		button.add_theme_stylebox_override("normal", _panel_style(Color(COLOR_SURFACE, 0.96) if active else Color(COLOR_BACKGROUND, 0.90), COLOR_CYAN if active else COLOR_LINE, 2 if active else 1, 7))
		button.modulate = Color("ffffff") if active else Color("c5d0d8")
		_set_button_visual_state(button, &"selected" if active else &"idle")


func _set_button_visual_state(button: Button, state: StringName) -> void:
	if button == null:
		return
	for child: Node in button.get_children():
		if child is CyberButtonFX:
			(child as CyberButtonFX).set_visual_state(state)


func _refresh_button_fx(root: Node) -> void:
	for child: Node in root.get_children():
		if child is CyberButtonFX:
			(child as CyberButtonFX).apply_theme(_theme_palette)
		_refresh_button_fx(child)


func _set_frontend(frontend: bool) -> void:
	if is_instance_valid(_top_chrome):
		_top_chrome.visible = not frontend
	if is_instance_valid(_bottom_nav):
		_bottom_nav.visible = not frontend
	if is_instance_valid(_backdrop_tint):
		_backdrop_tint.color = Color(COLOR_BACKGROUND, 0.72) if frontend else Color(COLOR_BACKGROUND, 0.90)
	if is_instance_valid(_content_panel):
		var panel_alpha: float = 0.45 if frontend else (0.62 if _current_view == &"hub" else 0.92)
		_content_panel.add_theme_stylebox_override("panel", _panel_style(Color(COLOR_BACKGROUND, panel_alpha), COLOR_LINE, 1, 4))
	if frontend:
		_set_backdrop(MENU_BACKDROP)
	else:
		_apply_view_backdrop(_current_view)
	_refresh_navigation_state()


func _apply_view_backdrop(view_id: StringName) -> void:
	var path: String = "res://assets/maps/global_city_v4_master_signal.png"
	var tint: Color = Color("040912df")
	match view_id:
		&"hub":
			path = str(_theme_palette.get("hub_background", path))
			tint = Color("03070cbb")
		&"armory", &"equipment_slot":
			path = "res://assets/transitions/cargo_terminal_v1.png"
			tint = Color("07131bdc")
		&"neural", &"cyberware_slot":
			path = "res://assets/transitions/cyberware_feedback_v1.png"
			tint = Color("07111bd8")
		&"character":
			path = "res://assets/transitions/identity_collapse_v1.png"
			tint = Color("100916dc")
		&"missions":
			path = "res://assets/transitions/district_crisis_v1.png"
			tint = Color("120d08dc")
		&"news":
			path = "res://assets/transitions/world_director_news_v1.png"
			tint = Color("061018d8")
		&"settings":
			path = "res://assets/transitions/microglitch_v1.png"
			tint = Color("07101adc")
		&"map", &"field":
			path = "res://assets/maps/global_city_v4_master_signal.png"
			tint = Color("03101ade")
	_set_backdrop(path)
	if is_instance_valid(_backdrop_tint):
		_backdrop_tint.color = Color(COLOR_BACKGROUND, tint.a)


func _set_backdrop(path: String) -> void:
	if not is_instance_valid(_backdrop_image):
		return
	if ResourceLoader.exists(path):
		_backdrop_image.texture = load(path) as Texture2D


func _section_heading(title_text: String, subtitle: String) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 5)
	box.add_child(_make_display_label("// " + title_text, 25, COLOR_TEXT))
	var subtitle_label := _make_label(subtitle, 16, COLOR_MUTED)
	subtitle_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(subtitle_label)
	var line := ColorRect.new()
	line.color = Color(COLOR_CYAN, 0.55)
	line.custom_minimum_size.y = 2.0
	box.add_child(line)
	return box


func _build_vitals_strip() -> HBoxContainer:
	var strip := HBoxContainer.new()
	strip.add_theme_constant_override("separation", 8)
	var stats: Dictionary = _progression.derived_stats(_life.player)
	strip.add_child(_stat_chip("SALUD", "%d" % int(stats.get("hp", 0)), COLOR_CYAN))
	strip.add_child(_stat_chip("NEURAL", "%d%%" % int(100.0 - _life.player.neural.stress), COLOR_MAGENTA))
	strip.add_child(_stat_chip("CRÉDITOS", "%d" % _economy.credits(_life), COLOR_AMBER))
	return strip


func _progress_line(label_text: String, value: float, accent: Color) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	box.add_child(_make_label(label_text, 14, COLOR_TEXT))
	var bar := ProgressBar.new()
	bar.custom_minimum_size.y = 8.0
	bar.min_value = 0.0
	bar.max_value = 100.0
	bar.value = clampf(value, 0.0, 100.0)
	bar.show_percentage = false
	bar.add_theme_stylebox_override("background", _panel_style(Color("15191b"), Color("15191b"), 0, 0))
	bar.add_theme_stylebox_override("fill", _panel_style(accent, accent, 0, 0))
	box.add_child(bar)
	return box


func _mission_banner() -> Control:
	var banner := Control.new()
	banner.custom_minimum_size.y = 200.0
	banner.clip_contents = true
	var image := TextureRect.new()
	image.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	image.texture = load("res://assets/locations/loc_street_market_v1.png") as Texture2D
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	banner.add_child(image)
	var shade := ColorRect.new()
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color = Color("0203058a")
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	banner.add_child(shade)
	var copy := VBoxContainer.new()
	copy.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 22)
	copy.mouse_filter = Control.MOUSE_FILTER_IGNORE
	banner.add_child(copy)
	copy.add_child(_make_label("OBJETIVO ACTUAL", 14, Color("d9d9d9")))
	copy.add_child(_make_label("SIN MISIÓN\nSELECCIONADA", 32, COLOR_TEXT))
	var description := _make_label("Consulta tus objetivos disponibles.", 15, Color("d8dee2"))
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	copy.add_child(description)
	var open_map := _make_button("ABRIR MISIONES  →", _show_missions, 52.0)
	open_map.anchor_left = 0.58
	open_map.anchor_top = 0.68
	open_map.anchor_right = 0.98
	open_map.anchor_bottom = 0.96
	open_map.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	banner.add_child(open_map)
	return banner


func _news_card(brand: String, headline: String, image_path: String, accent: Color) -> Control:
	var card := Control.new()
	card.custom_minimum_size.y = 178.0
	card.clip_contents = true
	var image := TextureRect.new()
	image.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	image.texture = load(image_path) as Texture2D if ResourceLoader.exists(image_path) else null
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(image)
	var shade := ColorRect.new()
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color = Color("010204a8")
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(shade)
	var copy := VBoxContainer.new()
	copy.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 20)
	copy.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(copy)
	copy.add_child(_make_label(brand, 23, COLOR_TEXT))
	var text_label := _make_label(headline, 16, Color("d3d9dc"))
	text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	copy.add_child(text_label)
	var line := ColorRect.new()
	line.color = accent
	line.custom_minimum_size = Vector2(110.0, 3.0)
	copy.add_child(line)
	return card


func _build_loadout_board(player: PlayerState) -> PanelContainer:
	var board := PanelContainer.new()
	board.add_theme_stylebox_override("panel", _panel_style(Color("010203d9"), Color("343a3e"), 1, 2))
	var margin := MarginContainer.new()
	for side: String in ["left", "top", "right", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 14)
	board.add_child(margin)
	var middle := HBoxContainer.new()
	middle.alignment = BoxContainer.ALIGNMENT_CENTER
	middle.add_theme_constant_override("separation", 12)
	margin.add_child(middle)
	var weapon: Dictionary = player.loadout.get("weapon", {})
	var armor: Dictionary = player.loadout.get("armor", {})
	middle.add_child(_gear_slot("ARMA", str(weapon.get("definition_id", "")), "weapon", func() -> void: _show_equipment_slot("weapon")))
	var portrait := TextureRect.new()
	portrait.custom_minimum_size = Vector2(250.0, 300.0)
	portrait.texture = _gender_ui_texture(INVENTORY_SILHOUETTE_ROOT, "player_silhouette", player.gender)
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	middle.add_child(portrait)
	middle.add_child(_gear_slot("ARMADURA", str(armor.get("definition_id", "")), "armor", func() -> void: _show_equipment_slot("armor")))
	return board


func _build_cyberware_board(player: PlayerState) -> PanelContainer:
	var board := PanelContainer.new()
	board.custom_minimum_size = Vector2(0.0, 610.0)
	board.add_theme_stylebox_override("panel", _panel_style(Color("020810ed"), Color("315667"), 1, 4))
	var anatomy_overlay := CyberAnatomyOverlay.new()
	anatomy_overlay.apply_theme(_theme_palette)
	board.add_child(anatomy_overlay)
	var margin := MarginContainer.new()
	for side: String in ["left", "top", "right", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 12)
	board.add_child(margin)
	var layout := HBoxContainer.new()
	layout.alignment = BoxContainer.ALIGNMENT_CENTER
	layout.add_theme_constant_override("separation", 8)
	margin.add_child(layout)
	var left := VBoxContainer.new()
	left.custom_minimum_size.x = 142.0
	left.alignment = BoxContainer.ALIGNMENT_CENTER
	left.add_theme_constant_override("separation", 14)
	layout.add_child(left)
	for slot_data: Array in [["neural", "NEURAL"], ["optical", "ÓPTICO"], ["arms", "BRAZOS"], ["hands", "MANOS"], ["skin", "PIEL"]]:
		left.add_child(_cyberware_slot(player, slot_data[0], slot_data[1]))
	var anatomy := TextureRect.new()
	anatomy.custom_minimum_size = Vector2(280.0, 570.0)
	anatomy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	anatomy.texture = _gender_ui_texture(CYBERWARE_ANATOMY_ROOT, "anatomy", player.gender)
	anatomy.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	anatomy.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	anatomy.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layout.add_child(anatomy)
	var right := VBoxContainer.new()
	right.custom_minimum_size.x = 142.0
	right.alignment = BoxContainer.ALIGNMENT_CENTER
	right.add_theme_constant_override("separation", 14)
	layout.add_child(right)
	for slot_data: Array in [["torso", "TORSO"], ["circulatory", "CIRCULATORIO"], ["skeleton", "ESQUELETO"], ["internal", "INTERNO"], ["legs", "PIERNAS"]]:
		right.add_child(_cyberware_slot(player, slot_data[0], slot_data[1]))
	return board


func _cyberware_slot(player: PlayerState, slot_id: String, label_text: String) -> Button:
	var instance: Dictionary = player.neural.cyberware.get(slot_id, {})
	var occupied: bool = not instance.is_empty()
	var status: String = "VACÍO"
	if occupied:
		var definition: Dictionary = _player_data.cyberware(str(instance.get("definition_id", "")))
		status = _localization.text(str(definition.get("label_key", "neural.unknown")), str(instance.get("definition_id", "")))
	var button := _make_button("%s\n%s" % [label_text, status], func() -> void: _show_cyberware_slot(slot_id), 74.0)
	button.custom_minimum_size.x = 142.0
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.add_theme_font_size_override("font_size", 10)
	button.tooltip_text = "%s // %s" % [label_text, status]
	if occupied:
		button.add_theme_color_override("font_color", COLOR_CYAN)
		button.add_theme_stylebox_override("normal", _panel_style(Color("0c2630ed"), COLOR_CYAN, 2, 5))
	return button


func _gender_ui_texture(root_path: String, stem: String, gender: String) -> Texture2D:
	var safe_gender: String = "feminine" if gender == "feminine" else "masculine"
	var path: String = "%s/%s_%s.png" % [root_path, stem, safe_gender]
	if ResourceLoader.exists(path):
		return load(path) as Texture2D
	return null


func _gear_slot(label_text: String, definition_id: String, kind: String, callback: Callable) -> Button:
	var slot := _make_button(label_text + ("\nVACÍO" if definition_id.is_empty() else "\nEQUIPADO"), callback, 148.0)
	slot.custom_minimum_size.x = 118.0
	slot.add_theme_font_size_override("font_size", 11)
	slot.icon = IconRegistry.load_icon(definition_id, kind) if not definition_id.is_empty() else null
	slot.expand_icon = true
	slot.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	return slot


func _empty_state_panel(title_text: String, detail_text: String) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.custom_minimum_size.y = 128.0
	panel.add_theme_stylebox_override("panel", _panel_style(Color("071018dc"), Color("314754"), 1, 5))
	var margin := MarginContainer.new()
	for side: String in ["left", "top", "right", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 18)
	panel.add_child(margin)
	var column := VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	margin.add_child(column)
	column.add_child(_make_label(title_text, 17, COLOR_TEXT))
	var detail := _make_label(detail_text, 13, COLOR_MUTED)
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(detail)
	return panel


func _stat_chip(label_text: String, value: String, accent: Color) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override("panel", _panel_style(Color("0b1622e8"), accent, 1, 8))
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 12)
	margin.add_theme_constant_override("margin_top", 10)
	margin.add_theme_constant_override("margin_right", 12)
	margin.add_theme_constant_override("margin_bottom", 10)
	panel.add_child(margin)
	var column := VBoxContainer.new()
	margin.add_child(column)
	column.add_child(_make_label(label_text, 11, COLOR_MUTED))
	column.add_child(_make_label(value, 22, accent))
	return panel


func _make_app_button(title_text: String, subtitle: String, icon_id: String, callback: Callable) -> Button:
	var button := _make_button("%s\n%s" % [title_text, subtitle], callback, 112.0)
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.add_theme_font_size_override("font_size", 16)
	button.icon = IconRegistry.load_nexus_icon(icon_id, "apps")
	button.expand_icon = true
	return button


func _choice_row(label_text: String, labels: Array, selected: int, callback: Callable) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 7)
	box.add_child(_make_label(label_text, 14, COLOR_CYAN))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	box.add_child(row)
	for index: int in range(labels.size()):
		var choice := _make_button(str(labels[index]), func() -> void: callback.call(index), 58.0)
		if index == selected:
			choice.add_theme_stylebox_override("normal", _panel_style(Color("14303aef"), COLOR_CYAN, 2, 7))
			choice.add_theme_color_override("font_color", COLOR_CYAN)
		row.add_child(choice)
	return box


func _creator_portrait() -> Texture2D:
	return PlayerAppearanceCatalog.portrait(_creator_appearance,_creator_gender,true)


func _player_portrait(player: PlayerState) -> Texture2D:
	return PlayerAppearanceCatalog.portrait(player.appearance_id,player.gender)


func _panel_style(background: Color, border: Color, width: int = 1, radius: int = 8) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = border
	style.border_width_left = width
	style.border_width_top = width
	style.border_width_right = width
	style.border_width_bottom = width
	# Surfaces stay editorial and flat. The visible geometry comes from the
	# clipped signal plate overlays, never from rounded/beveled stock widgets.
	style.corner_radius_top_left = 0
	style.corner_radius_top_right = 0
	style.corner_radius_bottom_right = 0
	style.corner_radius_bottom_left = 0
	return style


func _make_label(text_value: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text_value
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	if _font_body != null:
		label.add_theme_font_override("font", _font_body)
	return label


func _make_display_label(text_value: String, font_size: int, color: Color) -> Label:
	var label := _make_label(text_value, font_size, color)
	if _font_display != null:
		label.add_theme_font_override("font", _font_display)
	return label


func _make_mono_label(text_value: String, font_size: int, color: Color) -> Label:
	var label := _make_label(text_value, font_size, color)
	if _font_mono != null:
		label.add_theme_font_override("font", _font_mono)
	return label


func _make_button(text_value: String, callback: Callable, height: float = 70.0) -> Button:
	var button := Button.new()
	button.text = text_value
	button.custom_minimum_size = Vector2(0.0, height)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", 15)
	if _font_body != null:
		button.add_theme_font_override("font", _font_body)
	button.add_theme_color_override("font_color", Color("d6e2e8"))
	button.add_theme_color_override("font_hover_color", COLOR_CYAN)
	button.add_theme_color_override("font_pressed_color", Color("ffffff"))
	button.add_theme_stylebox_override("normal", _panel_style(Color(COLOR_SURFACE, 0.78), COLOR_LINE, 1, 0))
	button.add_theme_stylebox_override("hover", _panel_style(Color(COLOR_SURFACE, 0.84), COLOR_CYAN, 1, 0))
	button.add_theme_stylebox_override("pressed", _panel_style(Color(COLOR_SURFACE, 0.90), COLOR_CYAN, 2, 0))
	button.add_theme_stylebox_override("disabled", _panel_style(Color(COLOR_BACKGROUND, 0.62), COLOR_LINE.darkened(0.35), 1, 0))
	button.pressed.connect(callback)
	var fx := CyberButtonFX.new()
	fx.apply_theme(_theme_palette)
	button.add_child(fx)
	return button
