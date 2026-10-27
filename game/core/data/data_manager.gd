class_name DataManager
extends RefCounted

var _actions: Dictionary = {}
var errors: Array[String] = []


func load_action_definitions(path: String = "res://content/definitions/action_time.json") -> bool:
	errors.clear()
	_actions.clear()
	if not FileAccess.file_exists(path):
		errors.append("missing file: %s" % path)
		return false
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		errors.append("cannot read: %s" % path)
		return false
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		errors.append("root must be a dictionary: %s" % path)
		return false
	var root: Dictionary = parsed
	for root_key: Variant in root.keys():
		if str(root_key) not in ["schema_version", "actions"]:
			errors.append("unknown root field '%s': %s" % [root_key, path])
	if int(root.get("schema_version", 0)) != 1:
		errors.append("unsupported schema_version: %s" % path)
		return false
	var definitions: Variant = root.get("actions", [])
	if typeof(definitions) != TYPE_ARRAY:
		errors.append("actions must be an array: %s" % path)
		return false
	if definitions.is_empty():
		errors.append("actions must not be empty: %s" % path)
		return false
	for index: int in range(definitions.size()):
		_validate_action(definitions[index], path, index)
	if not errors.is_empty():
		_actions.clear()
		return false
	return true


func action(action_id: String) -> Dictionary:
	return Dictionary(_actions.get(action_id, {})).duplicate(true)


func action_ids() -> Array[String]:
	var ids: Array[String] = []
	for action_id: Variant in _actions.keys():
		ids.append(str(action_id))
	ids.sort()
	return ids


func _validate_action(value: Variant, path: String, index: int) -> void:
	if typeof(value) != TYPE_DICTIONARY:
		errors.append("%s actions[%d]: expected dictionary" % [path, index])
		return
	var definition: Dictionary = value
	for field: Variant in definition.keys():
		if str(field) not in ["action_id", "label_key", "minutes"]:
			errors.append("%s actions[%d].%s: unknown field" % [path, index, field])
	var action_id: String = str(definition.get("action_id", ""))
	if action_id.is_empty():
		errors.append("%s actions[%d].action_id: required" % [path, index])
		return
	if _actions.has(action_id):
		errors.append("%s action_id '%s': duplicate" % [path, action_id])
		return
	var raw_minutes: Variant = definition.get("minutes", 0)
	if typeof(raw_minutes) not in [TYPE_INT, TYPE_FLOAT] or not is_finite(float(raw_minutes)) or float(raw_minutes) != floorf(float(raw_minutes)):
		errors.append("%s %s.minutes: expected integer" % [path, action_id])
		return
	var minutes: int = int(raw_minutes)
	if minutes <= 0:
		errors.append("%s %s.minutes: must be positive" % [path, action_id])
		return
	if not definition.has("label_key"):
		errors.append("%s %s.label_key: required" % [path, action_id])
		return
	_actions[action_id] = definition.duplicate(true)
