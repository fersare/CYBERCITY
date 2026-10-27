class_name SaveCoordinator
extends RefCounted

const SCHEMA_VERSION: int = 1
const CONTENT_VERSION: String = "phase_1"
const SETTINGS_FORMAT: String = "cyber_city_settings"
const LIFE_FORMAT: String = "cyber_city_life"

var profile_name: String
var profile_id: String
var base_root: String
var _failure_stage_once: String = ""


func _init(profile: String = "player", root_path: String = "user://profiles") -> void:
	profile_name = _sanitize_segment(profile)
	profile_id = "profile_" + profile_name
	base_root = root_path.trim_suffix("/")


func settings_main_path() -> String:
	return "%s/%s/settings/settings.json" % [base_root, profile_name]


func settings_backup_path() -> String:
	return "%s/%s/settings/settings.prev.json" % [base_root, profile_name]


func life_main_path(life_id: String) -> String:
	return "%s/%s/lives/%s/life.json" % [base_root, profile_name, _sanitize_segment(life_id)]


func life_backup_path(life_id: String) -> String:
	return "%s/%s/lives/%s/life.prev.json" % [base_root, profile_name, _sanitize_segment(life_id)]


func save_settings(settings: GameSettings) -> Dictionary:
	settings.sanitize()
	var current: Dictionary = _read_valid_envelope(settings_main_path(), SETTINGS_FORMAT)
	if current.get("code", "") == "future_schema":
		return current
	if not current.get("ok", false):
		var backup_check: Dictionary = _read_valid_envelope(settings_backup_path(), SETTINGS_FORMAT)
		if not backup_check.get("ok", false) and (current.get("code") != "not_found" or backup_check.get("code") != "not_found"):
			return backup_check if backup_check.get("code") != "not_found" else current
		if FileAccess.file_exists(settings_main_path()):
			if not _preserve_corrupt_file(settings_main_path()):
				return _result(false, "preserve_failed")
		current = _read_valid_envelope(settings_backup_path(), SETTINGS_FORMAT)
	var revision: int = int(current.get("revision", 0)) + 1 if current.get("ok", false) else 1
	return _write_document(
		SETTINGS_FORMAT,
		settings.to_dict(),
		settings_main_path(),
		settings_backup_path(),
		revision,
		""
	)


func load_settings() -> Dictionary:
	var loaded: Dictionary = _load_with_recovery(
		settings_main_path(), settings_backup_path(), SETTINGS_FORMAT
	)
	if not loaded.get("ok", false):
		return loaded
	loaded["settings"] = GameSettings.from_dict(loaded["payload"])
	return loaded


func create_life(life: LifeState) -> Dictionary:
	if life.life_id.is_empty():
		return _result(false, "invalid_life_id")
	if FileAccess.file_exists(life_main_path(life.life_id)) or FileAccess.file_exists(life_backup_path(life.life_id)):
		return _result(false, "life_already_exists")
	if FileAccess.file_exists(life_main_path(life.life_id).trim_suffix(".json") + ".tmp.json"):
		return _result(false, "temporary_recovery_available")
	life.metadata["world_seed"] = life.world_seed
	var saved: Dictionary = _write_document(
		LIFE_FORMAT,
		life.to_dict(),
		life_main_path(life.life_id),
		life_backup_path(life.life_id),
		1,
		life.life_id
	)
	if saved.get("ok", false):
		life.revision = int(saved["revision"])
	return saved


func save_life(life: LifeState, expected_revision: int) -> Dictionary:
	if life.life_id.is_empty():
		return _result(false, "invalid_life_id")
	var current: Dictionary = _read_valid_envelope(life_main_path(life.life_id), LIFE_FORMAT)
	if current.get("code", "") == "future_schema":
		return current
	if not current.get("ok", false):
		var backup_check: Dictionary = _read_valid_envelope(life_backup_path(life.life_id), LIFE_FORMAT)
		if not backup_check.get("ok", false):
			return backup_check if backup_check.get("code") != "not_found" else current
		if FileAccess.file_exists(life_main_path(life.life_id)):
			if not _preserve_corrupt_file(life_main_path(life.life_id)):
				return _result(false, "preserve_failed")
		current = _read_valid_envelope(life_backup_path(life.life_id), LIFE_FORMAT)
	if not current.get("ok", false):
		return _result(false, str(current.get("code", "life_not_found")))
	var current_revision: int = int(current["revision"])
	if current.get("life_id") != life.life_id:
		return _result(false, "life_id_mismatch")
	if current_revision != expected_revision:
		var conflict := _result(false, "revision_conflict")
		conflict["revision"] = current_revision
		return conflict
	life.metadata["world_seed"] = life.world_seed
	var saved: Dictionary = _write_document(
		LIFE_FORMAT,
		life.to_dict(),
		life_main_path(life.life_id),
		life_backup_path(life.life_id),
		current_revision + 1,
		life.life_id
	)
	if saved.get("ok", false):
		life.revision = int(saved["revision"])
	return saved


func load_life(life_id: String) -> Dictionary:
	var loaded: Dictionary = _load_with_recovery(
		life_main_path(life_id), life_backup_path(life_id), LIFE_FORMAT
	)
	if not loaded.get("ok", false):
		return loaded
	if str(loaded.get("life_id", "")) != life_id:
		return _result(false, "life_id_mismatch")
	var identity: Dictionary = Dictionary(loaded["payload"]).get("identity", {})
	if str(identity.get("life_id", "")) != life_id:
		return _result(false, "life_id_mismatch")
	loaded["life"] = LifeState.from_dict(loaded["payload"], life_id, int(loaded["revision"]))
	return loaded


func list_life_ids() -> Array[String]:
	var result: Array[String] = []
	var lives_path: String = "%s/%s/lives" % [base_root, profile_name]
	var directory := DirAccess.open(lives_path)
	if directory == null:
		return result
	directory.list_dir_begin()
	var entry: String = directory.get_next()
	while not entry.is_empty():
		if directory.current_is_dir() and not entry.begins_with("."):
			result.append(entry)
		entry = directory.get_next()
	directory.list_dir_end()
	result.sort()
	return result


func inject_failure_once(stage: String) -> void:
	if OS.is_debug_build() or OS.has_feature("editor"):
		_failure_stage_once = stage


func _load_with_recovery(main_path: String, backup_path: String, expected_format: String) -> Dictionary:
	var main: Dictionary = _read_valid_envelope(main_path, expected_format)
	if main.get("ok", false):
		main["source"] = "main"
		return main
	if main.get("code", "") == "future_schema":
		return main

	var backup: Dictionary = _read_valid_envelope(backup_path, expected_format)
	if backup.get("code") == "future_schema":
		return backup
	if backup.get("ok", false):
		if FileAccess.file_exists(main_path):
			if not _preserve_corrupt_file(main_path):
				return _result(false, "preserve_failed")
		backup["source"] = "backup"
		backup["warning"] = "recovered_backup"
		return backup
	var temporary: Dictionary = _read_valid_envelope(main_path.trim_suffix(".json") + ".tmp.json", expected_format)
	if temporary.get("ok", false):
		return _result(false, "temporary_recovery_available")
	if temporary.get("code") == "future_schema":
		return temporary
	return main if main.get("code", "") != "not_found" else backup


func recover_temporary(life_id: String = "") -> Dictionary:
	var main: String = settings_main_path() if life_id.is_empty() else life_main_path(life_id)
	var format_name: String = SETTINGS_FORMAT if life_id.is_empty() else LIFE_FORMAT
	var temporary: String = main.trim_suffix(".json") + ".tmp.json"
	var candidate: Dictionary = _read_valid_envelope(temporary, format_name)
	if not candidate.get("ok", false):
		return candidate
	if not life_id.is_empty() and candidate.get("life_id") != life_id:
		return _result(false, "life_id_mismatch")
	var current: Dictionary = _read_valid_envelope(main, format_name)
	var backup_path: String = settings_backup_path() if life_id.is_empty() else life_backup_path(life_id)
	if _read_valid_envelope(backup_path, format_name).get("code") == "future_schema":
		return _result(false, "future_schema")
	if current.get("code") == "future_schema" or current.get("ok", false):
		return _result(false, "recovery_would_replace_valid_save")
	if FileAccess.file_exists(main) and not _preserve_corrupt_file(main):
		return _result(false, "preserve_failed")
	if DirAccess.copy_absolute(ProjectSettings.globalize_path(temporary), ProjectSettings.globalize_path(main)) != OK:
		return _result(false, "recovery_copy_failed")
	var verified: Dictionary = _read_valid_envelope(main, format_name)
	if verified.get("ok", false):
		verified["source"] = "temporary_explicit"
	return verified


func _write_document(
	expected_format: String,
	payload: Dictionary,
	main_path: String,
	backup_path: String,
	revision: int,
	life_id: String
) -> Dictionary:
	if not _valid_payload(payload, expected_format):
		return _result(false, "invalid_payload")
	if _consume_failure("before_temporary_write"):
		return _result(false, "injected_before_temporary_write")
	var directory_error: Error = DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(main_path.get_base_dir()))
	if directory_error != OK:
		return _result(false, "directory_error")

	var envelope: Dictionary = {
		"format": expected_format,
		"schema_version": SCHEMA_VERSION,
		"content_version": CONTENT_VERSION,
		"profile_id": profile_id,
		"revision": revision,
		"written_at_utc": Time.get_datetime_string_from_system(true),
		"payload_checksum": CanonicalJson.checksum(payload),
		"payload": payload,
	}
	if not life_id.is_empty():
		envelope["life_id"] = life_id

	var temporary_path: String = main_path.trim_suffix(".json") + ".tmp.json"
	var file := FileAccess.open(temporary_path, FileAccess.WRITE)
	if file == null:
		return _result(false, "temporary_write_error")
	file.store_string(CanonicalJson.stringify(envelope))
	file.flush()
	file.close()

	var verified: Dictionary = _read_valid_envelope(temporary_path, expected_format)
	if not verified.get("ok", false) or int(verified.get("revision", 0)) != revision:
		return _result(false, "temporary_verification_error")
	if CanonicalJson.stringify(verified["payload"]) != CanonicalJson.stringify(payload):
		return _result(false, "snapshot_mismatch")
	if _consume_failure("after_temporary_verification"):
		return _result(false, "injected_after_temporary_verification")

	var absolute_main: String = ProjectSettings.globalize_path(main_path)
	var absolute_backup: String = ProjectSettings.globalize_path(backup_path)
	var absolute_temporary: String = ProjectSettings.globalize_path(temporary_path)
	if FileAccess.file_exists(main_path):
		if FileAccess.file_exists(backup_path):
			DirAccess.remove_absolute(absolute_backup)
		var backup_error: Error = DirAccess.rename_absolute(absolute_main, absolute_backup)
		if backup_error != OK:
			return _result(false, "backup_rotation_error")
	if _consume_failure("after_backup_rotation"):
		if FileAccess.file_exists(backup_path) and not FileAccess.file_exists(main_path):
			DirAccess.rename_absolute(absolute_backup, absolute_main)
		return _result(false, "injected_after_backup_rotation")
	var promote_error: Error = DirAccess.rename_absolute(absolute_temporary, absolute_main)
	if promote_error != OK:
		if FileAccess.file_exists(backup_path) and not FileAccess.file_exists(main_path):
			DirAccess.rename_absolute(absolute_backup, absolute_main)
		return _result(false, "promotion_error")

	var final_check: Dictionary = _read_valid_envelope(main_path, expected_format)
	if not final_check.get("ok", false) or int(final_check.get("revision", 0)) != revision:
		_preserve_corrupt_file(main_path)
		if FileAccess.file_exists(backup_path):
			DirAccess.copy_absolute(absolute_backup, absolute_main)
		return _result(false, "final_verification_error")
	var result := _result(true, "saved")
	result["revision"] = revision
	result["path"] = main_path
	return result


func _read_valid_envelope(path: String, expected_format: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return _result(false, "not_found")
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return _result(false, "read_error")
	if file.get_length() > 4 * 1024 * 1024:
		file.close()
		return _result(false, "file_too_large")
	var text: String = file.get_as_text()
	file.close()
	if text.length() > 4 * 1024 * 1024:
		return _result(false, "file_too_large")
	var parser := JSON.new()
	if parser.parse(text) != OK:
		return _result(false, "invalid_json")
	var parsed: Variant = parser.data
	if typeof(parsed) != TYPE_DICTIONARY:
		return _result(false, "invalid_json")
	var envelope: Dictionary = parsed
	if not _bounded_json(envelope):
		return _result(false, "invalid_structure")
	if str(envelope.get("format", "")) != expected_format:
		return _result(false, "format_mismatch")
	if not _positive_integer(envelope.get("schema_version")):
		return _result(false, "unsupported_schema")
	var schema_version: int = int(envelope.get("schema_version", 0))
	if schema_version > SCHEMA_VERSION:
		return _result(false, "future_schema")
	if schema_version != SCHEMA_VERSION:
		return _result(false, "unsupported_schema")
	if str(envelope.get("profile_id", "")) != profile_id:
		return _result(false, "profile_mismatch")
	if not _positive_integer(envelope.get("revision")):
		return _result(false, "invalid_revision")
	if typeof(envelope.get("payload")) != TYPE_DICTIONARY:
		return _result(false, "invalid_payload")
	var payload: Dictionary = envelope["payload"]
	if str(envelope.get("payload_checksum", "")) != CanonicalJson.checksum(payload):
		return _result(false, "checksum_mismatch")
	if not _valid_payload(payload, expected_format):
		return _result(false, "invalid_payload")
	if expected_format == LIFE_FORMAT and payload["identity"]["life_id"] != envelope.get("life_id", ""):
		return _result(false, "life_id_mismatch")
	var result := _result(true, "loaded")
	result["payload"] = payload
	result["revision"] = int(envelope.get("revision", 0))
	result["life_id"] = str(envelope.get("life_id", ""))
	return result


func _preserve_corrupt_file(path: String) -> bool:
	var suffix: String = LifeState.create_id()
	var diagnostic_path: String = path.trim_suffix(".json") + ".corrupt." + suffix + ".json"
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(path), ProjectSettings.globalize_path(diagnostic_path)) == OK


func _consume_failure(stage: String) -> bool:
	if _failure_stage_once != stage:
		return false
	_failure_stage_once = ""
	return true


func _sanitize_segment(value: String) -> String:
	var sanitized: String = value.to_lower()
	for character: String in ["/", "\\", ":", "..", " "]:
		sanitized = sanitized.replace(character, "_")
	return sanitized if not sanitized.is_empty() else "invalid"


func _result(ok: bool, code: String) -> Dictionary:
	return {"ok": ok, "code": code}


func _positive_integer(value: Variant) -> bool:
	return typeof(value) in [TYPE_INT, TYPE_FLOAT] and is_finite(float(value)) and float(value) == floorf(float(value)) and float(value) > 0 and float(value) <= 9007199254740991.0


func _bounded_json(value: Variant, depth: int = 0) -> bool:
	if depth > 32:
		return false
	if value is Dictionary:
		for key: Variant in value:
			if not key is String or not _bounded_json(value[key], depth + 1):
				return false
	elif value is Array:
		for item: Variant in value:
			if not _bounded_json(item, depth + 1):
				return false
	elif typeof(value) in [TYPE_INT, TYPE_FLOAT]:
		return is_finite(float(value)) and absf(float(value)) <= 9007199254740991.0
	elif typeof(value) not in [TYPE_NIL, TYPE_BOOL, TYPE_STRING]:
		return false
	return true


func _valid_payload(payload: Dictionary, format_name: String) -> bool:
	if not _bounded_json(payload):
		return false
	if format_name == SETTINGS_FORMAT:
		for key: String in ["audio", "game_sense", "graphics", "interface"]:
			if not payload.get(key, {}) is Dictionary:
				return false
		for section: String in ["audio", "game_sense"]:
			for value: Variant in payload.get(section, {}).values():
				if typeof(value) not in [TYPE_INT, TYPE_FLOAT]:
					return false
		var interface_data: Dictionary = payload.get("interface", {})
		if typeof(interface_data.get("ui_scale", 1.0)) not in [TYPE_INT, TYPE_FLOAT]:
			return false
		if not interface_data.get("theme_id", NexusTheme.DEFAULT_ID) is String:
			return false
		return payload.get("language", "") is String and payload.get("last_life_id", "") is String
	for key: String in ["identity", "time", "metadata", "rng_streams"]:
		if not payload.get(key) is Dictionary:
			return false
	if not payload.get("resolved_operations", []) is Array:
		return false
	var identity: Variant = payload["identity"].get("life_id")
	if not identity is String or identity.is_empty() or _sanitize_segment(identity) != identity:
		return false
	var minutes: Variant = payload["time"].get("total_minutes")
	if typeof(minutes) not in [TYPE_INT, TYPE_FLOAT] or float(minutes) < 0 or float(minutes) != floorf(float(minutes)):
		return false
	for value: Variant in payload["rng_streams"].values():
		if not value is String or not value.is_valid_int():
			return false
	return true
