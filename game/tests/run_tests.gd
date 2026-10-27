extends SceneTree

var _failures: int = 0
var _checks: int = 0
var _test_root: String


func _initialize() -> void:
	_test_root = "user://test_runs/foundation_%d" % Time.get_ticks_usec()
	_test_world_clock()
	_test_canonical_json()
	_test_settings_round_trip()
	_test_nexus_theme_catalog()
	_test_settings_backup_recovery()
	_test_future_schema_is_preserved()
	_test_checksum_mismatch_is_rejected()
	_test_injected_write_failure_preserves_main()
	_test_life_round_trip_and_revision_conflict()
	_test_profiles_are_isolated()
	_test_data_validation()
	_test_events_and_game_sense()
	_test_action_time_persists_before_success()
	_test_random_streams_are_reproducible()
	_test_localization_and_scene_router()
	_test_logging_and_telemetry()
	_test_foundation_account_boundary()
	_test_audit_regressions()
	_remove_tree(_test_root)
	if _failures == 0:
		print("PASS: %d Foundation checks" % _checks)
	else:
		printerr("FAIL: %d of %d Foundation checks" % [_failures, _checks])
	quit(_failures)


func _test_world_clock() -> void:
	var clock := WorldClock.new(8 * 60)
	_expect_equal(clock.formatted_time(), "DAY 01  08:00", "clock formats initial time")
	_expect_equal(clock.advance_by_action(15), true, "positive action advances time")
	_expect_equal(clock.advance_by_action(0), false, "zero-minute action is rejected")
	_expect_equal(clock.total_minutes, 495, "rejected action leaves time unchanged")
	clock.reset((24 * 60) + 5)
	_expect_equal(clock.formatted_time(), "DAY 02  00:05", "clock formats day rollover")


func _test_canonical_json() -> void:
	var first: Dictionary = {"z": 1, "a": {"value": 2.0}}
	var second: Dictionary = {"a": {"value": 2}, "z": 1.0}
	_expect_equal(CanonicalJson.stringify(first), CanonicalJson.stringify(second), "canonical JSON ignores key order and JSON numeric representation")
	_expect_equal(CanonicalJson.checksum(first), CanonicalJson.checksum(second), "canonical checksum is stable")


func _test_settings_round_trip() -> void:
	var saves := SaveCoordinator.new("settings_round_trip", _test_root)
	var settings := GameSettings.new()
	settings.language = "en"
	settings.master_volume = 0.4
	settings.theme_id = "mirage_rose"
	var saved: Dictionary = saves.save_settings(settings)
	_expect_true(saved.get("ok", false), "settings save succeeds")
	var loaded: Dictionary = saves.load_settings()
	_expect_true(loaded.get("ok", false), "settings load succeeds")
	var loaded_settings: GameSettings = loaded["settings"]
	_expect_equal(loaded_settings.language, "en", "settings language round-trips")
	_expect_near(loaded_settings.master_volume, 0.4, "settings volume round-trips")
	_expect_equal(loaded_settings.theme_id, "mirage_rose", "settings theme round-trips")


func _test_nexus_theme_catalog() -> void:
	_expect_equal(NexusTheme.ids().size(), 5, "Nexus exposes five curated themes")
	_expect_equal(NexusTheme.sanitize("missing_theme"), NexusTheme.DEFAULT_ID, "invalid theme falls back to Nexus Cyan")
	var palette: Dictionary = NexusTheme.palette("aegis_amber")
	_expect_true(palette.has_all(["background", "surface", "primary", "secondary", "warning", "danger", "success"]), "theme exposes semantic tokens")
	_expect_true(float(palette["text_primary"].r) >= 0.0, "theme text token is a valid color")
	_expect_equal(NexusTheme.sanitize("verdant_kernel"), "verdant_kernel", "Verdant Kernel is selectable")
	var verdant: Dictionary = NexusTheme.palette("verdant_kernel")
	_expect_equal(str(verdant.get("label", "")), "KERNEL // VERDANT", "Verdant Kernel has the expected label")
	for theme_id: String in NexusTheme.ids():
		_expect_true(FileAccess.file_exists(str(NexusTheme.palette(theme_id).get("hub_background", ""))), "theme exposes a valid Nexus background asset")
	var legacy := GameSettings.from_dict({"language": "es", "audio": {}, "game_sense": {}, "graphics": {}, "interface": {}, "last_life_id": ""})
	_expect_equal(legacy.theme_id, NexusTheme.DEFAULT_ID, "legacy settings receive default theme")


func _test_settings_backup_recovery() -> void:
	var saves := SaveCoordinator.new("settings_recovery", _test_root)
	var settings := GameSettings.new()
	settings.master_volume = 0.2
	_expect_true(saves.save_settings(settings).get("ok", false), "initial settings create succeeds")
	settings.master_volume = 0.7
	_expect_true(saves.save_settings(settings).get("ok", false), "second settings save creates backup")
	_write_text(saves.settings_main_path(), "{broken")
	var recovered: Dictionary = saves.load_settings()
	_expect_true(recovered.get("ok", false), "backup is used when main is corrupt")
	_expect_equal(recovered.get("source"), "backup", "recovery reports backup source")
	_expect_near((recovered["settings"] as GameSettings).master_volume, 0.2, "backup contains previous valid revision")
	_expect_true(_count_files_containing(saves.settings_main_path().get_base_dir(), ".corrupt.") == 1, "corrupt main is preserved for diagnosis")
	var recovery_save: Dictionary = saves.save_settings(recovered["settings"])
	_expect_equal(recovery_save.get("revision"), 2, "save after recovery continues backup revision")
	_expect_true(FileAccess.file_exists(saves.settings_backup_path()), "save after recovery keeps a valid backup")


func _test_future_schema_is_preserved() -> void:
	var saves := SaveCoordinator.new("future_schema", _test_root)
	var settings := GameSettings.new()
	saves.save_settings(settings)
	var path: String = saves.settings_main_path()
	var envelope: Dictionary = JSON.parse_string(_read_text(path))
	envelope["schema_version"] = 99
	var future_text: String = JSON.stringify(envelope)
	_write_text(path, future_text)
	var loaded: Dictionary = saves.load_settings()
	_expect_equal(loaded.get("code"), "future_schema", "future settings schema is rejected")
	_expect_equal(_read_text(path), future_text, "future settings file is not overwritten")
	settings.master_volume = 0.1
	_expect_equal(saves.save_settings(settings).get("code"), "future_schema", "future settings schema blocks a later save")
	_expect_equal(_read_text(path), future_text, "blocked save preserves future settings file")


func _test_checksum_mismatch_is_rejected() -> void:
	var saves := SaveCoordinator.new("checksum_mismatch", _test_root)
	var settings := GameSettings.new()
	saves.save_settings(settings)
	var path: String = saves.settings_main_path()
	var envelope: Dictionary = JSON.parse_string(_read_text(path))
	envelope["payload"]["language"] = "en"
	_write_text(path, JSON.stringify(envelope))
	var loaded: Dictionary = saves.load_settings()
	_expect_equal(loaded.get("code"), "checksum_mismatch", "modified payload fails checksum validation")
	_expect_true(not loaded.get("ok", false), "checksum mismatch is never loaded")


func _test_injected_write_failure_preserves_main() -> void:
	var stages: Array[String] = [
		"before_temporary_write",
		"after_temporary_verification",
		"after_backup_rotation",
	]
	for stage: String in stages:
		var saves := SaveCoordinator.new("failure_" + stage, _test_root)
		var settings := GameSettings.new()
		settings.master_volume = 0.3
		saves.save_settings(settings)
		var before: String = _read_text(saves.settings_main_path())
		saves.inject_failure_once(stage)
		settings.master_volume = 0.9
		var failed: Dictionary = saves.save_settings(settings)
		_expect_equal(failed.get("code"), "injected_" + stage, "fault injection reaches %s" % stage)
		_expect_equal(_read_text(saves.settings_main_path()), before, "failure at %s preserves the previous main" % stage)
		_expect_true(saves.load_settings().get("ok", false), "main remains loadable after %s" % stage)


func _test_life_round_trip_and_revision_conflict() -> void:
	var saves := SaveCoordinator.new("life_round_trip", _test_root)
	var life := LifeState.create_new(123456)
	life.total_minutes = 600
	_expect_true(saves.create_life(life).get("ok", false), "life create succeeds")
	_expect_equal(life.revision, 1, "new life receives revision one")
	_expect_equal(saves.create_life(life).get("code"), "life_already_exists", "duplicate life creation is rejected")
	var loaded: Dictionary = saves.load_life(life.life_id)
	_expect_true(loaded.get("ok", false), "life load succeeds")
	var loaded_life: LifeState = loaded["life"]
	_expect_equal(loaded_life.total_minutes, 600, "life time round-trips")
	_expect_equal(loaded_life.world_seed, 123456, "life seed round-trips")
	loaded_life.total_minutes = 630
	_expect_true(saves.save_life(loaded_life, 1).get("ok", false), "life update with expected revision succeeds")
	var conflict: Dictionary = saves.save_life(loaded_life, 1)
	_expect_equal(conflict.get("code"), "revision_conflict", "stale life revision is rejected")
	_expect_equal((saves.load_life(life.life_id)["life"] as LifeState).total_minutes, 630, "revision conflict does not overwrite life")


func _test_profiles_are_isolated() -> void:
	var development := SaveCoordinator.new("development_isolation", _test_root)
	var player := SaveCoordinator.new("player_isolation", _test_root)
	development.save_settings(GameSettings.new())
	_expect_equal(player.load_settings().get("code"), "not_found", "player cannot load development settings")
	_expect_true(development.settings_main_path() != player.settings_main_path(), "profiles use different physical paths")


func _test_data_validation() -> void:
	var data := DataManager.new()
	_expect_true(data.load_action_definitions(), "valid action catalog loads")
	_expect_equal(data.action("wait_30").get("minutes"), 30, "action catalog exposes configured cost")
	var invalid_path: String = _test_root + "/invalid_actions.json"
	_write_text(invalid_path, '{"schema_version":1,"actions":[{"action_id":"bad","label_key":"bad","minutes":0}]}')
	_expect_equal(data.load_action_definitions(invalid_path), false, "invalid action catalog is rejected")
	_expect_true(not data.errors.is_empty(), "invalid data includes diagnostics")


func _test_events_and_game_sense() -> void:
	var events := EventHub.new()
	var settings := GameSettings.new()
	settings.haptics_intensity = 0
	var sense := GameSenseManager.new(events, settings)
	var feedback: Array[Dictionary] = []
	sense.feedback_requested.connect(func(profile: Dictionary) -> void: feedback.append(profile))
	var published: Dictionary = events.publish("action_confirmed", {"source": "test"})
	sense.flush_feedback()
	_expect_equal(published.get("sequence"), 1, "event hub assigns stable sequence")
	_expect_equal(feedback.size(), 1, "Game Sense translates semantic event")
	_expect_equal(feedback[0].get("haptics_enabled"), false, "Game Sense respects disabled haptics")
	events.publish("action_confirmed")
	events.publish("perfect_parry")
	events.publish("damage_received")
	sense.flush_feedback()
	_expect_equal(feedback.size(), 2, "feedback is bounded to one profile per flush")
	_expect_equal(feedback[1].get("event"), "perfect_parry", "highest priority feedback wins the frame")


func _test_action_time_persists_before_success() -> void:
	var saves := SaveCoordinator.new("action_time", _test_root)
	var life := LifeState.create_new(44)
	saves.create_life(life)
	var clock := WorldClock.new(life.total_minutes)
	var data := DataManager.new()
	data.load_action_definitions()
	var events := EventHub.new()
	var service := ActionTimeService.new(clock, life, saves, data, events, AppLogger.new(), LocalTelemetry.new())
	var completed: Dictionary = service.perform("wait_30")
	_expect_true(completed.get("ok", false), "known world action completes")
	_expect_equal(clock.total_minutes, 510, "completed action advances clock")
	_expect_equal((saves.load_life(life.life_id)["life"] as LifeState).total_minutes, 510, "completed action persists world time")
	var before: int = clock.total_minutes
	var rejected: Dictionary = service.perform("unknown")
	_expect_equal(rejected.get("code"), "unknown_action", "unknown action is rejected")
	_expect_equal(clock.total_minutes, before, "rejected action leaves clock unchanged")


func _test_random_streams_are_reproducible() -> void:
	var first := RandomService.new(555)
	var second := RandomService.new(555)
	_expect_equal(first.stream("world").randi(), second.stream("world").randi(), "same seed and stream produce same random value")
	var combat_first: int = first.stream("combat").randi()
	var world_next: int = first.stream("world").randi()
	var control := RandomService.new(555)
	control.stream("world").randi()
	_expect_equal(world_next, control.stream("world").randi(), "combat stream does not consume world stream")
	_expect_true(combat_first != world_next, "named streams use different sequences")


func _test_localization_and_scene_router() -> void:
	var localization := LocalizationManager.new()
	_expect_true(localization.load_language("es", "res://content/localization/es.json"), "Spanish localization loads")
	_expect_true(localization.load_language("en", "res://content/localization/en.json"), "English localization loads")
	localization.set_language("en")
	_expect_equal(localization.text("settings.title"), "SETTINGS", "selected language resolves text")
	_expect_equal(localization.text("missing", "fallback"), "fallback", "missing localization uses explicit fallback")
	var router := SceneRouter.new()
	router.register("shell", "res://ui/main.tscn")
	_expect_true(router.has_route("shell"), "scene router registers route")
	_expect_true(router.load_scene("shell") is PackedScene, "scene router loads registered scene")
	_expect_equal(router.load_scene("missing"), null, "scene router rejects unknown route")


func _test_logging_and_telemetry() -> void:
	var log_path: String = _test_root + "/observability/session.jsonl"
	var logger := AppLogger.new(log_path)
	logger.info("test", "redaction", {"token": "private", "safe": "visible"})
	var entries: Array[Dictionary] = logger.entries()
	_expect_equal(entries.size(), 1, "logger retains the session entry")
	_expect_equal(entries[0]["context"].get("safe"), "visible", "logger retains safe context")
	_expect_equal(entries[0]["context"].has("token"), false, "logger removes sensitive context")
	_expect_true(FileAccess.file_exists(log_path), "logger writes JSONL to the profile path")
	logger.warning("test", "append")
	_expect_equal(_read_text(log_path).strip_edges().split("\n").size(), 2, "logger appends subsequent JSONL entries")

	var telemetry_path: String = _test_root + "/observability/telemetry.json"
	var telemetry := LocalTelemetry.new()
	telemetry.increment(&"action_completed")
	telemetry.increment(&"action_completed")
	_expect_true(telemetry.write_snapshot(telemetry_path), "local telemetry snapshot is written")
	var snapshot: Dictionary = JSON.parse_string(_read_text(telemetry_path))
	_expect_equal(snapshot.get("counters", {}).get("action_completed"), 2, "telemetry counters persist")


func _test_foundation_account_boundary() -> void:
	var account := LocalAccountProvider.new("development")
	var snapshot: Dictionary = account.snapshot()
	_expect_equal(snapshot.get("provider"), "sandbox_local", "Account boundary uses the explicit local sandbox provider")
	_expect_equal(snapshot.get("profile_id"), "profile_development", "Account provider follows profile isolation")
	_expect_equal(account.is_authoritative(), false, "local Account provider never claims authority")
	_expect_equal(account.request_purchase("test_sku").get("code"), "real_money_unavailable_in_sandbox", "sandbox Account rejects real-money purchases")
	_expect_equal(snapshot.get("cipher"), 1000, "sandbox Account starts with the documented test Cipher balance")


func _expect_true(value: bool, message: String) -> void:
	_checks += 1
	if value:
		return
	_failures += 1
	printerr("  %s: expected true" % message)


func _test_audit_regressions() -> void:
	var saves := SaveCoordinator.new("audit", _test_root)
	var life := LifeState.create_new(99)
	var random := RandomService.new(99)
	random.stream("world").randi()
	life.rng_streams = random.snapshot()
	_expect_true(saves.create_life(life).get("ok", false), "RNG state survives exact JSON save")
	var loaded: LifeState = saves.load_life(life.life_id)["life"]
	var restored := RandomService.new(99)
	restored.restore(loaded.rng_streams)
	_expect_equal(restored.stream("world").randi(), random.stream("world").randi(), "RNG continues exactly after disk reload")
	var payload: Dictionary = loaded.to_dict()
	payload["inventory"] = [{"instance_id": "fixture", "definition_id": "fixture"}]
	var preserved := LifeState.from_dict(payload, loaded.life_id, loaded.revision)
	_expect_equal(preserved.to_dict()["inventory"], payload["inventory"], "unimplemented life domains survive round trip")

	var settings := GameSettings.new()
	saves.save_settings(settings)
	var path: String = saves.settings_main_path()
	_write_text(path, "broken")
	_expect_equal(saves.save_settings(settings).get("ok"), false, "invalid sole settings file blocks replacement")
	_expect_equal(_read_text(path), "broken", "failed settings write preserves original evidence")

	var malformed := SaveCoordinator.new("malformed", _test_root)
	malformed.save_settings(settings)
	path = malformed.settings_main_path()
	var envelope: Dictionary = JSON.parse_string(_read_text(path))
	envelope["payload"]["audio"] = []
	envelope["payload_checksum"] = CanonicalJson.checksum(envelope["payload"])
	_write_text(path, CanonicalJson.stringify(envelope))
	_expect_equal(malformed.load_settings().get("code"), "invalid_payload", "valid checksum cannot bypass structural validation")

	var bootstrap: Node = load("res://core/bootstrap/bootstrap.gd").new()
	settings.last_life_id = "missing_life"
	var previous_id: String = settings.last_life_id
	_expect_equal(bootstrap._load_or_create_life(saves, settings, AppLogger.new()), null, "missing selected life blocks automatic replacement")
	_expect_equal(settings.last_life_id, previous_id, "failed load preserves selected life reference")
	bootstrap.free()

	var clock := WorldClock.new(life.total_minutes)
	var data := DataManager.new()
	data.load_action_definitions()
	var service := ActionTimeService.new(clock, life, saves, data, EventHub.new(), AppLogger.new(), LocalTelemetry.new())
	saves.inject_failure_once("after_temporary_verification")
	var before: int = clock.total_minutes
	_expect_equal(service.perform("wait_30").get("ok"), false, "failed save rejects action")
	_expect_equal(clock.total_minutes, before, "failed action rolls back world clock")
	_expect_equal(life.total_minutes, before, "failed action rolls back life clock")
	_expect_true(service.perform("wait_30", "audit_operation").get("ok", false), "explicit operation commits")
	var confirmed: int = clock.total_minutes
	_expect_equal(service.perform("wait_30", "audit_operation").get("code"), "already_completed", "operation retry is idempotent")
	_expect_equal(clock.total_minutes, confirmed, "operation retry does not advance time twice")
	var persisted: LifeState = saves.load_life(life.life_id)["life"]
	_expect_true(persisted.resolved_operations.has("audit_operation"), "operation identity survives reload")
	var logger := AppLogger.new()
	logger.info("audit", "nested", {"nested": [{"password": "hidden", "safe": true}]})
	_expect_equal(logger.entries()[0]["context"]["nested"][0].has("password"), false, "nested secret is redacted")
	var interrupted := SaveCoordinator.new("interrupted_creation", _test_root)
	interrupted.inject_failure_once("after_temporary_verification")
	interrupted.save_settings(GameSettings.new())
	_expect_equal(interrupted.load_settings().get("code"), "temporary_recovery_available", "interrupted first write offers explicit recovery")
	_expect_true(interrupted.recover_temporary().get("ok", false), "explicit temporary recovery succeeds")
	_expect_true(interrupted.load_settings().get("ok", false), "recovered temporary loads normally")
	var timings: Array[int] = []
	var benchmark := SaveCoordinator.new("benchmark", _test_root)
	for index: int in range(30):
		var started: int = Time.get_ticks_usec()
		var result: Dictionary = benchmark.save_settings(GameSettings.new())
		timings.append(Time.get_ticks_usec() - started)
		if not result.get("ok", false):
			_failures += 1
	timings.sort()
	print("SAVE BENCHMARK: n=30 median=%.3fms p95=%.3fms max=%.3fms (Windows Settings fixture)" % [timings[15] / 1000.0, timings[28] / 1000.0, timings[29] / 1000.0])


func _expect_equal(actual: Variant, expected: Variant, message: String) -> void:
	_checks += 1
	if actual == expected:
		return
	_failures += 1
	printerr("  %s: expected %s, got %s" % [message, str(expected), str(actual)])


func _expect_near(actual: float, expected: float, message: String) -> void:
	_checks += 1
	if is_equal_approx(actual, expected):
		return
	_failures += 1
	printerr("  %s: expected %s, got %s" % [message, str(expected), str(actual)])


func _write_text(path: String, content: String) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path.get_base_dir()))
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		_failures += 1
		return
	file.store_string(content)
	file.close()


func _read_text(path: String) -> String:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return ""
	var content: String = file.get_as_text()
	file.close()
	return content


func _count_files_containing(path: String, pattern: String) -> int:
	var directory := DirAccess.open(path)
	if directory == null:
		return 0
	var count: int = 0
	directory.list_dir_begin()
	var entry: String = directory.get_next()
	while not entry.is_empty():
		if not directory.current_is_dir() and entry.contains(pattern):
			count += 1
		entry = directory.get_next()
	directory.list_dir_end()
	return count


func _remove_tree(path: String) -> void:
	var directory := DirAccess.open(path)
	if directory == null:
		return
	directory.list_dir_begin()
	var entry: String = directory.get_next()
	while not entry.is_empty():
		if entry != "." and entry != "..":
			var child: String = path.path_join(entry)
			if directory.current_is_dir():
				_remove_tree(child)
			else:
				DirAccess.remove_absolute(ProjectSettings.globalize_path(child))
		entry = directory.get_next()
	directory.list_dir_end()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
