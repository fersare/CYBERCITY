extends Node

const APP_SHELL: PackedScene = preload("res://ui/main.tscn")

var services: Dictionary = {}


func _ready() -> void:
	var developer_enabled: bool = OS.is_debug_build() or OS.has_feature("editor")
	var profile_name: String = "development" if developer_enabled else "player"
	var profile_root: String = "user://profiles"
	# Test harnesses opt into a separate sandbox; release builds ignore overrides.
	var test_root := OS.get_environment("CYBERCITY_SAVE_ROOT")
	if developer_enabled and test_root.begins_with("user://test_runs/") and not test_root.contains(".."):
		profile_root = test_root
		profile_name = "test_"+OS.get_environment("CYBERCITY_PROFILE").validate_filename()
	var logger := AppLogger.new("%s/%s/logs/session.jsonl" % [profile_root, profile_name])
	var telemetry := LocalTelemetry.new()
	var event_hub := EventHub.new()
	var save_coordinator := SaveCoordinator.new(profile_name, profile_root)
	var account := LocalAccountProvider.new(profile_name,profile_root)
	var settings: GameSettings = _load_or_create_settings(save_coordinator, logger)
	if settings == null:
		_show_load_error("Settings no se pudo cargar. Los archivos se han conservado.")
		_offer_temporary_recovery(save_coordinator)
		return

	var localization := LocalizationManager.new()
	localization.load_language("es", "res://content/localization/es.json")
	localization.load_language("en", "res://content/localization/en.json")
	localization.set_language(settings.language)
	var audio := AudioManager.new()
	audio.apply_settings(settings)
	var data := DataManager.new()
	if not data.load_action_definitions():
		logger.error("data", "Action definitions failed validation", {"errors": data.errors})
		_show_load_error("El catálogo de acciones no es válido.")
		return

	var player_data := PlayerDataManager.new()
	if not player_data.load_all():
		logger.error("data", "Player catalogs failed validation", {"errors": player_data.errors})
		_show_load_error("El catálogo de jugador no es válido.")
		return
	var living_data := LivingCityData.new()
	if not living_data.load_all():
		logger.error("data", "Living city catalogs failed validation", {"errors": living_data.errors})
		_show_load_error("Los catálogos de la ciudad viva no son válidos.")
		return
	var progression := ProgressionService.new(player_data)
	var inventory_service := InventoryService.new(player_data)
	var build_presets := BuildPresetService.new(player_data)
	var economy := EconomyService.new()
	var combat_data := CombatDataManager.new()
	if not combat_data.load_all():
		logger.error("data", "Combat catalogs failed validation", {"errors": combat_data.errors})
		_show_load_error("El catálogo de combate no es válido.")
		return
	player_data.set_combat_data(combat_data)
	if not player_data.load_all():
		logger.error("data", "Player gear links failed validation", {"errors": player_data.errors})
		_show_load_error("El catálogo de equipo no es válido.")
		return
	var weapons := WeaponService.new(player_data)
	var loot := LootService.new(player_data, weapons, inventory_service, economy)
	var crafting := CraftingService.new(player_data, inventory_service, economy)
	var gear := GearService.new(player_data, weapons)
	var neural := NeuralService.new(player_data, economy, progression)
	var treatments := TreatmentService.new(player_data, inventory_service, economy)
	var movement := MovementService.new(player_data, progression)
	var interactions := InteractionService.new(player_data, loot)
	var stealth := StealthService.new(player_data, progression)
	var world_schedule := WorldScheduleService.new()

	var life: LifeState = _load_or_create_life(save_coordinator, settings, logger, progression)
	if life == null:
		logger.warning("save", "Unavailable test life replaced automatically", {"previous_life_id": settings.last_life_id})
		life = _create_fresh_life(save_coordinator, settings, logger, progression)
		if life == null:
			_show_load_error("No se pudo iniciar una vida nueva.")
			return
	if int(life.metadata.get("gameplay_state_version", 0)) < 2:
		logger.warning("save", "Outdated test life replaced automatically", {"previous_life_id": life.life_id})
		life = _create_fresh_life(save_coordinator, settings, logger, progression)
		if life == null:
			_show_load_error("No se pudo iniciar una vida nueva.")
			return
	var clock := WorldClock.new(life.total_minutes)
	var random := RandomService.new(life.world_seed)
	random.restore(life.rng_streams)
	var travel := TravelService.new(player_data, economy, neural, clock, save_coordinator, event_hub, random)
	var game_sense := GameSenseManager.new(event_hub, settings)
	var router := SceneRouter.new()
	router.register("app_shell", "res://ui/main.tscn")
	var action_time := ActionTimeService.new(clock, life, save_coordinator, data, event_hub, logger, telemetry)
	action_time.random_service = random
	action_time.schedule_service = world_schedule
	travel.set_action_time(action_time)
	var notifications := NotificationService.new()
	var missions := MissionService.new(event_hub, notifications)
	var news := NewsService.new(missions, notifications, event_hub)
	var world_director := WorldDirectorService.new(living_data, event_hub)
	var social := SocialService.new(event_hub)
	var markets := MarketService.new(living_data, player_data, inventory_service, economy, save_coordinator, event_hub)
	var properties := PropertyService.new(living_data, economy, save_coordinator, event_hub)
	var vehicles := VehicleService.new(living_data, economy, travel, save_coordinator, event_hub)
	var crew := CrewService.new(living_data, event_hub)
	var recruitment := RecruitmentService.new(living_data, account, event_hub, life.world_seed ^ 0x2099)
	var cipher_economy := CipherEconomyService.new(account)
	var tactical_routes := TacticalRouteService.new(player_data, travel, world_director, action_time, event_hub)
	var advisor := AdvisorService.new(living_data, player_data, travel, world_director, markets)
	var operations := OperationsService.new(living_data,player_data,save_coordinator,event_hub,clock,travel)
	var internet := InternetService.new(living_data,player_data,save_coordinator,event_hub,clock,travel)
	var city_event_bridge := CityEventBridge.new(life, clock, world_director, social, event_hub)
	world_director.initialize(life)
	social.initialize(life)
	markets.initialize(life)
	news.initialize(life, clock.total_minutes)
	action_time.add_tick_service(world_director)
	action_time.add_tick_service(markets)
	action_time.add_tick_service(news)
	var livelihood := preload("res://living_city/livelihood_service.gd").new()
	action_time.add_tick_service(livelihood)
	livelihood.process_until(life,clock.total_minutes)
	var initialized_save: Dictionary = save_coordinator.save_life(life, life.revision)
	if not initialized_save.get("ok", false):
		logger.error("save", "Living city initialization could not be persisted", initialized_save)
		_show_load_error("No se pudo guardar la inicialización de la ciudad viva.")
		return
	var combat := CombatEncounterService.new(combat_data, progression, save_coordinator, event_hub, telemetry, logger, gear, neural, action_time)
	if life.active_encounter is Dictionary:
		var recovery: Dictionary = combat.abandon_to_checkpoint(life)
		if not recovery.get("ok", false):
			logger.error("combat", "Pre-encounter checkpoint recovery failed", recovery)
			_show_load_error("No se pudo recuperar el checkpoint anterior al combate.")
			return
		logger.warning("combat", "Suspended combat returned to its pre-encounter checkpoint", {"life_id": life.life_id})

	services = {
		"developer_enabled": developer_enabled,
		"profile_name": profile_name,
		"settings": settings,
		"life": life,
		"clock": clock,
		"events": event_hub,
		"logger": logger,
		"telemetry": telemetry,
		"saves": save_coordinator,
		"account": account,
		"cipher_economy": cipher_economy,
		"data": data,
		"living_data": living_data,
		"player_data": player_data,
		"progression": progression,
		"inventory": inventory_service,
		"build_presets": build_presets,
		"economy": economy,
		"combat_data": combat_data,
		"combat": combat,
		"weapons": weapons,
		"loot": loot,
		"crafting": crafting,
		"gear": gear,
		"neural": neural,
		"treatments": treatments,
		"movement": movement,
		"interactions": interactions,
		"stealth": stealth,
		"world_schedule": world_schedule,
		"travel": travel,
		"notifications": notifications,
		"missions": missions,
		"operations": operations,
		"internet": internet,
		"news": news,
		"world_director": world_director,
		"social": social,
		"markets": markets,
		"properties": properties,
		"vehicles": vehicles,
		"crew": crew,
		"recruitment": recruitment,
		"tactical_routes": tactical_routes,
		"advisor": advisor,
		"city_event_bridge": city_event_bridge,
		"localization": localization,
		"audio": audio,
		"random": random,
		"game_sense": game_sense,
		"router": router,
		"action_time": action_time,
	}
	logger.info("bootstrap", "Foundation services ready", {"profile": profile_name, "life_id": life.life_id})
	telemetry.increment("sessions_started")
	var shell: Control = APP_SHELL.instantiate()
	shell.setup(services)
	add_child(shell)
	if _recovery_used:
		var notice := AcceptDialog.new()
		notice.dialog_text = "Se recuperó el guardado anterior desde el backup. El archivo dañado se conservó para diagnóstico."
		add_child(notice)
		notice.popup_centered()


var _recovery_used: bool = false


func _show_load_error(message: String) -> void:
	var label := Label.new()
	label.text = message
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var mono := NexusTheme.font_mono()
	if mono != null:
		label.add_theme_font_override("font", mono)
	label.add_theme_font_size_override("font_size", 13)
	add_child(label)


func _offer_temporary_recovery(saves: SaveCoordinator, life_id: String = "") -> void:
	var loaded: Dictionary = saves.load_settings() if life_id.is_empty() else saves.load_life(life_id)
	if loaded.get("code") != "temporary_recovery_available":
		return
	var recover := Button.new()
	recover.text = "Recuperar temporal verificado / Recover verified temporary"
	recover.position = Vector2(20, 180)
	var body := NexusTheme.font_body()
	if body != null:
		recover.add_theme_font_override("font", body)
	recover.add_theme_font_size_override("font_size", 14)
	recover.pressed.connect(func() -> void:
		var result: Dictionary = saves.recover_temporary(life_id)
		if result.get("ok", false):
			get_tree().reload_current_scene()
		else:
			recover.text = "Recovery error: " + str(result.get("code"))
	)
	add_child(recover)


func _exit_tree() -> void:
	_flush_local_telemetry()


func _process(_delta: float) -> void:
	if services.has("game_sense"):
		services["game_sense"].flush_feedback()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED:
		_flush_local_telemetry()


func _flush_local_telemetry() -> void:
	if services.is_empty():
		return
	var path: String = "%s/%s/telemetry/latest_session.json" % [services["saves"].base_root,services["profile_name"]]
	var telemetry: LocalTelemetry = services["telemetry"]
	if not telemetry.write_snapshot(path):
		var logger: AppLogger = services["logger"]
		logger.warning("telemetry", "Local telemetry snapshot could not be written")


func _load_or_create_settings(saves: SaveCoordinator, logger: AppLogger) -> GameSettings:
	var loaded: Dictionary = saves.load_settings()
	if loaded.get("ok", false):
		if loaded.get("source", "") == "backup":
			_recovery_used = true
			logger.warning("save", "Settings recovered from backup")
		return loaded["settings"]
	var settings := GameSettings.new()
	if loaded.get("code", "") == "not_found":
		var saved: Dictionary = saves.save_settings(settings)
		if not saved.get("ok", false):
			logger.error("save", "Default settings could not be saved", saved)
			return null
	else:
		logger.error("save", "Settings could not be loaded; defaults are temporary", loaded)
		return null
	return settings


func _load_or_create_life(saves: SaveCoordinator, settings: GameSettings, logger: AppLogger, progression: ProgressionService = null) -> LifeState:
	if not settings.last_life_id.is_empty():
		var loaded: Dictionary = saves.load_life(settings.last_life_id)
		if loaded.get("ok", false):
			if loaded.get("source", "") == "backup":
				_recovery_used = true
				logger.warning("save", "Life recovered from backup", {"life_id": settings.last_life_id})
			return loaded["life"]
		logger.error("save", "Previous life unavailable; creation blocked", loaded)
		return null
	if not saves.list_life_ids().is_empty():
		logger.error("save", "Existing lives require explicit selection; creation blocked")
		return null
	var life := LifeState.create_new()
	if progression != null:
		var character: Dictionary = progression.create_character(life, "street_kid", "arriving_in_cyber_city")
		if not character.get("ok", false):
			logger.error("player", "Default character creation failed", character)
			return null
	var created: Dictionary = saves.create_life(life)
	if not created.get("ok", false):
		logger.error("save", "New life could not be persisted", created)
		return null
	settings.last_life_id = life.life_id
	var settings_saved: Dictionary = saves.save_settings(settings)
	if not settings_saved.get("ok", false):
		logger.error("save", "Last life reference could not be saved", settings_saved)
	return life


func _create_fresh_life(saves: SaveCoordinator, settings: GameSettings, logger: AppLogger, progression: ProgressionService) -> LifeState:
	var life := LifeState.create_new()
	var character: Dictionary = progression.create_character(life, "street_kid", "arriving_in_cyber_city")
	if not character.get("ok", false):
		logger.error("player", "Replacement life character creation failed", character)
		return null
	var created: Dictionary = saves.create_life(life)
	if not created.get("ok", false):
		logger.error("save", "Replacement life could not be persisted", created)
		return null
	settings.last_life_id = life.life_id
	if not saves.save_settings(settings).get("ok", false):
		logger.error("save", "Replacement life reference could not be persisted", {"life_id": life.life_id})
		return null
	return life


