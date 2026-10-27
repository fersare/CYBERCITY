class_name AppLogger
extends RefCounted

const MAX_SESSION_ENTRIES: int = 500

var _entries: Array[Dictionary] = []
var _log_path: String


func _init(log_path: String = "") -> void:
	_log_path = log_path


func info(category: String, message: String, context: Dictionary = {}) -> void:
	_write("info", category, message, context)


func warning(category: String, message: String, context: Dictionary = {}) -> void:
	_write("warning", category, message, context)


func error(category: String, message: String, context: Dictionary = {}) -> void:
	_write("error", category, message, context)


func entries() -> Array[Dictionary]:
	return _entries.duplicate(true)


func _write(level: String, category: String, message: String, context: Dictionary) -> void:
	var entry: Dictionary = {
		"time_utc": Time.get_datetime_string_from_system(true),
		"level": level,
		"category": category,
		"message": message,
		"context": _sanitize_context(context),
	}
	_entries.append(entry)
	if _entries.size() > MAX_SESSION_ENTRIES:
		_entries.pop_front()
	var console_context: String = "" if entry["context"].is_empty() else " " + JSON.stringify(entry["context"])
	print("[%s][%s] %s%s" % [level.to_upper(), category, message, console_context])
	if _log_path.is_empty():
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_log_path.get_base_dir()))
	if FileAccess.file_exists(_log_path):
		var existing := FileAccess.open(_log_path, FileAccess.READ)
		if existing != null:
			var rotate: bool = existing.get_length() >= 1024 * 1024
			existing.close()
			if rotate:
				var previous: String = ProjectSettings.globalize_path(_log_path + ".prev")
				if FileAccess.file_exists(previous):
					DirAccess.remove_absolute(previous)
				DirAccess.rename_absolute(ProjectSettings.globalize_path(_log_path), previous)
	var mode: FileAccess.ModeFlags = FileAccess.READ_WRITE if FileAccess.file_exists(_log_path) else FileAccess.WRITE
	var file := FileAccess.open(_log_path, mode)
	if file == null:
		return
	file.seek_end()
	file.store_line(JSON.stringify(entry))
	file.close()


func _sanitize_context(context: Dictionary) -> Dictionary:
	var sanitized: Dictionary = {}
	for key: Variant in context.keys():
		var key_text: String = str(key)
		if key_text.to_lower() in ["token", "receipt", "password", "secret"]:
			continue
		sanitized[key_text] = _sanitize_value(context[key])
	return sanitized


func _sanitize_value(value: Variant) -> Variant:
	if value is Dictionary:
		return _sanitize_context(value)
	if value is Array:
		var result: Array = []
		for item: Variant in value:
			result.append(_sanitize_value(item))
		return result
	return value
