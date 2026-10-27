class_name LocalTelemetry
extends RefCounted

var _counters: Dictionary = {}
var _session_started_msec: int = 0


func _init() -> void:
	_session_started_msec = Time.get_ticks_msec()


func increment(metric: StringName, amount: int = 1) -> void:
	var key: String = str(metric)
	_counters[key] = int(_counters.get(key, 0)) + amount


func snapshot() -> Dictionary:
	return {
		"session_duration_msec": Time.get_ticks_msec() - _session_started_msec,
		"counters": _counters.duplicate(true),
	}


func write_snapshot(path: String) -> bool:
	if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path.get_base_dir())) != OK:
		return false
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(CanonicalJson.stringify(snapshot()))
	file.close()
	return true
