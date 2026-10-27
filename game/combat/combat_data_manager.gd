class_name CombatDataManager
extends RefCounted

const DAMAGE_TYPES: Array[String] = ["kinetic", "thermal", "electric", "neural", "chemical"]
const RANGES: Array[String] = ["close", "mid", "far"]
const ACTION_KINDS: Array[String] = ["attack", "dodge", "parry", "block", "change_range", "revive"]

var errors: Array[String] = []
var tick_rate: int = 60
var input_buffer_ticks: int = 6
var stamina_regen_delay_ticks: int = 30
var stamina_regen_per_tick: float = 0.4
var stamina_exhausted_exit_fraction: float = 0.2
var active_threat_slots: int = 2
var encounter_world_minutes: int = 15
var _actions: Dictionary = {}
var _actors: Dictionary = {}
var _statuses: Dictionary = {}


func load_all(base_path: String = "res://content/definitions") -> bool:
	errors.clear()
	_actions.clear()
	_actors.clear()
	_statuses.clear()
	_load_actions(base_path.path_join("combat_actions.json"))
	_load_actors(base_path.path_join("combat_actors.json"))
	_load_statuses(base_path.path_join("combat_statuses.json"))
	_validate_references()
	if not errors.is_empty():
		_actions.clear()
		_actors.clear()
		_statuses.clear()
		return false
	return true


func action(action_id: String) -> Dictionary:
	return Dictionary(_actions.get(action_id, {})).duplicate(true)


func actor(actor_id: String) -> Dictionary:
	return Dictionary(_actors.get(actor_id, {})).duplicate(true)


func status(status_id: String) -> Dictionary:
	return Dictionary(_statuses.get(status_id, {})).duplicate(true)


func action_ids() -> Array[String]:
	return _sorted_ids(_actions)


func actor_ids() -> Array[String]:
	return _sorted_ids(_actors)


func status_ids() -> Array[String]:
	return _sorted_ids(_statuses)


func _load_actions(path: String) -> void:
	var root: Dictionary = _read_root(path)
	if root.is_empty():
		return
	if not _validate_root(root, path, ["schema_version", "tick_rate", "input_buffer_ticks", "stamina_regen_delay_ticks", "stamina_regen_per_tick", "stamina_exhausted_exit_fraction", "active_threat_slots", "encounter_world_minutes", "actions"]):
		return
	tick_rate = _positive_int(root.get("tick_rate"), path + ".tick_rate")
	input_buffer_ticks = _positive_int(root.get("input_buffer_ticks"), path + ".input_buffer_ticks")
	stamina_regen_delay_ticks = _non_negative_int(root.get("stamina_regen_delay_ticks"), path + ".stamina_regen_delay_ticks")
	stamina_regen_per_tick = _non_negative_number(root.get("stamina_regen_per_tick"), path + ".stamina_regen_per_tick")
	stamina_exhausted_exit_fraction = _fraction(root.get("stamina_exhausted_exit_fraction"), path + ".stamina_exhausted_exit_fraction")
	active_threat_slots = _positive_int(root.get("active_threat_slots"), path + ".active_threat_slots")
	encounter_world_minutes = _non_negative_int(root.get("encounter_world_minutes"), path + ".encounter_world_minutes")
	var definitions: Variant = root.get("actions")
	if not definitions is Array or definitions.is_empty():
		errors.append("%s.actions: expected non-empty array" % path)
		return
	for index: int in range(definitions.size()):
		_validate_action(definitions[index], path, index)


func _validate_action(value: Variant, path: String, index: int) -> void:
	var owner: String = "%s.actions[%d]" % [path, index]
	if not value is Dictionary:
		errors.append(owner + ": expected dictionary")
		return
	var definition: Dictionary = value
	var action_id: String = _required_id(definition, "action_id", owner)
	if action_id.is_empty():
		return
	if _actions.has(action_id):
		errors.append(owner + ".action_id: duplicate " + action_id)
		return
	var kind: String = str(definition.get("kind", ""))
	if kind not in ACTION_KINDS:
		errors.append(owner + ".kind: unknown " + kind)
	var integer_fields: Array[String] = ["startup_ticks", "active_ticks", "recovery_ticks", "stamina_cost", "cooldown_ticks", "max_contacts"]
	for field: String in integer_fields:
		_non_negative_int(definition.get(field), owner + "." + field)
	if int(definition.get("active_ticks", 0)) <= 0:
		errors.append(owner + ".active_ticks: must be positive")
	if not definition.get("range_ids") is Array or definition["range_ids"].is_empty():
		errors.append(owner + ".range_ids: expected non-empty array")
	else:
		for range_id: Variant in definition["range_ids"]:
			if str(range_id) not in RANGES:
				errors.append(owner + ".range_ids: unknown " + str(range_id))
	if kind == "attack":
		_positive_number(definition.get("base_damage"), owner + ".base_damage")
		_non_negative_number(definition.get("armor_penetration"), owner + ".armor_penetration")
		_non_negative_number(definition.get("impact"), owner + ".impact")
		if str(definition.get("damage_type", "")) not in DAMAGE_TYPES:
			errors.append(owner + ".damage_type: unknown")
		_fraction(definition.get("critical_chance", 0.0), owner + ".critical_chance")
		_positive_number(definition.get("critical_multiplier", 1.0), owner + ".critical_multiplier")
		if not definition.get("tags") is Array:
			errors.append(owner + ".tags: expected array")
	_validate_window(definition, "iframe_from", "iframe_to", owner)
	_validate_window(definition, "perfect_from", "perfect_to", owner)
	_validate_window(definition, "parry_from", "parry_to", owner)
	_actions[action_id] = definition.duplicate(true)


func _load_actors(path: String) -> void:
	var root: Dictionary = _read_root(path)
	if root.is_empty() or not _validate_root(root, path, ["schema_version", "actors"]):
		return
	var definitions: Variant = root.get("actors")
	if not definitions is Array or definitions.is_empty():
		errors.append("%s.actors: expected non-empty array" % path)
		return
	for index: int in range(definitions.size()):
		var owner: String = "%s.actors[%d]" % [path, index]
		var value: Variant = definitions[index]
		if not value is Dictionary:
			errors.append(owner + ": expected dictionary")
			continue
		var definition: Dictionary = value
		var actor_id: String = _required_id(definition, "actor_id", owner)
		if actor_id.is_empty() or _actors.has(actor_id):
			errors.append(owner + ".actor_id: missing or duplicate")
			continue
		if str(definition.get("team", "")) not in ["player", "enemy"]:
			errors.append(owner + ".team: unknown")
		for field: String in ["max_hp", "max_stamina", "poise"]:
			_positive_number(definition.get(field), owner + "." + field)
		_non_negative_number(definition.get("armor"), owner + ".armor")
		if str(definition.get("range_id", "")) not in RANGES:
			errors.append(owner + ".range_id: unknown")
		if not definition.get("action_ids") is Array or definition["action_ids"].is_empty():
			errors.append(owner + ".action_ids: expected non-empty array")
		var resistances: Variant = definition.get("resistances")
		if not resistances is Dictionary:
			errors.append(owner + ".resistances: expected dictionary")
		else:
			for damage_type: String in DAMAGE_TYPES:
				_fraction(resistances.get(damage_type, 0.0), owner + ".resistances." + damage_type)
		if bool(definition.get("boss", false)):
			var previous: float = 1.0
			for threshold: Variant in definition.get("boss_phase_thresholds", []):
				_fraction(threshold, owner + ".boss_phase_thresholds")
				if float(threshold) >= previous:
					errors.append(owner + ".boss_phase_thresholds: must descend")
				previous = float(threshold)
		_actors[actor_id] = definition.duplicate(true)


func _load_statuses(path: String) -> void:
	var root: Dictionary = _read_root(path)
	if root.is_empty() or not _validate_root(root, path, ["schema_version", "statuses"]):
		return
	var definitions: Variant = root.get("statuses")
	if not definitions is Array:
		errors.append("%s.statuses: expected array" % path)
		return
	for index: int in range(definitions.size()):
		var owner: String = "%s.statuses[%d]" % [path, index]
		var value: Variant = definitions[index]
		if not value is Dictionary:
			errors.append(owner + ": expected dictionary")
			continue
		var definition: Dictionary = value
		var status_id: String = _required_id(definition, "status_id", owner)
		if status_id.is_empty() or _statuses.has(status_id):
			errors.append(owner + ".status_id: missing or duplicate")
			continue
		_positive_int(definition.get("duration_ticks"), owner + ".duration_ticks")
		_non_negative_int(definition.get("tick_interval"), owner + ".tick_interval")
		_non_negative_number(definition.get("damage_per_tick"), owner + ".damage_per_tick")
		_positive_int(definition.get("max_stacks"), owner + ".max_stacks")
		if str(definition.get("damage_type", "")) not in DAMAGE_TYPES:
			errors.append(owner + ".damage_type: unknown")
		_statuses[status_id] = definition.duplicate(true)


func _validate_references() -> void:
	for actor_id: Variant in _actors:
		for action_id: Variant in _actors[actor_id].get("action_ids", []):
			if not _actions.has(str(action_id)):
				errors.append("actor %s references unknown action %s" % [actor_id, action_id])


func _read_root(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		errors.append("missing file: " + path)
		return {}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		errors.append("cannot read: " + path)
		return {}
	var parser := JSON.new()
	var parse_error: Error = parser.parse(file.get_as_text())
	file.close()
	if parse_error != OK or not parser.data is Dictionary:
		errors.append("invalid JSON root: " + path)
		return {}
	return parser.data


func _validate_root(root: Dictionary, path: String, allowed: Array[String]) -> bool:
	if int(root.get("schema_version", 0)) != 1:
		errors.append(path + ".schema_version: unsupported")
		return false
	for key: Variant in root:
		if str(key) not in allowed:
			errors.append(path + ": unknown root field " + str(key))
	return true


func _required_id(definition: Dictionary, field: String, owner: String) -> String:
	var value: String = str(definition.get(field, ""))
	if value.is_empty() or value != value.to_snake_case():
		errors.append(owner + "." + field + ": expected stable snake_case ID")
		return ""
	return value


func _validate_window(definition: Dictionary, from_key: String, to_key: String, owner: String) -> void:
	if not definition.has(from_key) and not definition.has(to_key):
		return
	var from_tick: int = _non_negative_int(definition.get(from_key), owner + "." + from_key)
	var to_tick: int = _positive_int(definition.get(to_key), owner + "." + to_key)
	if from_tick >= to_tick:
		errors.append(owner + ": invalid half-open window %s/%s" % [from_key, to_key])


func _positive_int(value: Variant, owner: String) -> int:
	var result: int = _non_negative_int(value, owner)
	if result <= 0:
		errors.append(owner + ": must be positive")
	return result


func _non_negative_int(value: Variant, owner: String) -> int:
	if typeof(value) not in [TYPE_INT, TYPE_FLOAT] or not is_finite(float(value)) or float(value) != floorf(float(value)) or int(value) < 0:
		errors.append(owner + ": expected non-negative integer")
		return 0
	return int(value)


func _positive_number(value: Variant, owner: String) -> float:
	var result: float = _non_negative_number(value, owner)
	if result <= 0.0:
		errors.append(owner + ": must be positive")
	return result


func _non_negative_number(value: Variant, owner: String) -> float:
	if typeof(value) not in [TYPE_INT, TYPE_FLOAT] or not is_finite(float(value)) or float(value) < 0.0:
		errors.append(owner + ": expected finite non-negative number")
		return 0.0
	return float(value)


func _fraction(value: Variant, owner: String) -> float:
	var result: float = _non_negative_number(value, owner)
	if result > 1.0:
		errors.append(owner + ": expected value from 0 to 1")
	return result


func _sorted_ids(source: Dictionary) -> Array[String]:
	var result: Array[String] = []
	for key: Variant in source:
		result.append(str(key))
	result.sort()
	return result
