class_name PlayerDataManager
extends RefCounted

const WEAPON_FAMILIES: Array[String] = ["pistols", "revolvers", "smgs", "shotguns", "rifles", "snipers", "heavy", "blades", "blunt"]
const MOD_SLOTS: Array[String] = ["optic", "barrel", "magazine", "firmware", "internal", "ammo"]
const MOD_DELTA_KEYS: Array[String] = ["damage_multiplier", "armor_penetration_bonus", "critical_chance_bonus", "magazine_bonus", "stamina_cost_multiplier", "impact_bonus"]
const DAMAGE_TYPES: Array[String] = ["kinetic", "thermal", "electric", "neural", "chemical"]
const COMBAT_RANGES: Array[String] = ["close", "mid", "far"]
const ITEM_QUALITIES: Array[String] = ["civilian", "professional", "security", "military", "prototype", "experimental"]
const ITEM_CONDITIONS: Array[String] = ["pristine", "good", "used", "damaged", "unstable"]
const LOOT_KINDS: Array[String] = ["item", "weapon", "armor", "mod", "credits", "table"]
const CYBERWARE_SLOTS: Array[String] = ["neural", "optical", "arms", "hands", "torso", "circulatory", "skeleton", "skin", "legs", "internal"]

var errors: Array[String] = []

var _backgrounds: Dictionary = {}
var _starting_situations: Dictionary = {}
var _attributes: Dictionary = {}
var _attribute_cost_config: Dictionary = {}
var _skills: Dictionary = {}
var _items: Dictionary = {}
var _progression_config: Dictionary = {}
var _derived_stats: Array = []
var _manufacturers: Dictionary = {}
var _weapons: Dictionary = {}
var _mods: Dictionary = {}
var _armor: Dictionary = {}
var _loot_tables: Dictionary = {}
var _recipes: Dictionary = {}
var _repair_config: Dictionary = {}
var _dismantle_yield: Dictionary = {}
var _condition_effects: Dictionary = {}
var _wear_config: Dictionary = {}
var _cyberware: Dictionary = {}
var _neural_config: Dictionary = {}
var _treatments: Dictionary = {}
var _clinics: Dictionary = {}
var _transitions: Dictionary = {}
var _local_maps: Dictionary = {}
var _npcs: Dictionary = {}
var _stealth_config: Dictionary = {}
var _locations: Dictionary = {}
var _sectors: Dictionary = {}
var _route_graphs: Dictionary = {}
var _route_portals: Array = []
var _metro_lines: Array = []
var _global_map_image: String = ""
var _default_location: String = ""
var _travel_modes: Dictionary = {}
var _inter_sector_distance: float = 80.0
var _travel_events: Array = []
var _combat_data: CombatDataManager

const LOCATION_EXPLORATION_ROOT: String = "res://assets/exploration/locations_v2"
const LOCATION_CONTACT_ROOT: String = "res://assets/characters/contacts_v2"


func set_combat_data(combat_data: CombatDataManager) -> void:
	_combat_data = combat_data


func load_all(base_path: String = "res://content/definitions") -> bool:
	errors.clear()
	_backgrounds.clear()
	_starting_situations.clear()
	_attributes.clear()
	_attribute_cost_config.clear()
	_skills.clear()
	_items.clear()
	_progression_config.clear()
	_derived_stats.clear()
	_manufacturers.clear()
	_weapons.clear()
	_mods.clear()
	_armor.clear()
	_loot_tables.clear()
	_recipes.clear()
	_repair_config.clear()
	_dismantle_yield.clear()
	_condition_effects.clear()
	_wear_config.clear()
	_cyberware.clear()
	_neural_config.clear()
	_treatments.clear()
	_clinics.clear()
	_transitions.clear()
	_local_maps.clear()
	_npcs.clear()
	_stealth_config.clear()
	_locations.clear()
	_sectors.clear()
	_route_graphs.clear()
	_route_portals.clear()
	_metro_lines.clear()
	_global_map_image = ""
	_default_location = ""
	_travel_modes.clear()
	_inter_sector_distance = 80.0
	_travel_events.clear()
	_load_attributes(base_path.path_join("attributes.json"))
	_load_skills(base_path.path_join("skills.json"))
	_load_items(base_path.path_join("items.json"))
	_load_manufacturers(base_path.path_join("manufacturers.json"))
	_load_weapons(base_path.path_join("weapons.json"))
	_load_mods(base_path.path_join("mods.json"))
	_load_armor(base_path.path_join("armor.json"))
	_load_loot_tables(base_path.path_join("loot_tables.json"))
	_load_recipes(base_path.path_join("recipes.json"))
	_load_backgrounds(base_path.path_join("backgrounds.json"))
	_load_situations(base_path.path_join("starting_situations.json"))
	_load_progression(base_path.path_join("progression.json"))
	_load_derived_stats(base_path.path_join("derived_stats.json"))
	_load_cyberware(base_path.path_join("cyberware.json"))
	_load_neural(base_path.path_join("neural.json"))
	_load_clinics(base_path.path_join("clinics.json"))
	_load_treatments(base_path.path_join("treatments.json"))
	_load_transitions(base_path.path_join("transitions.json"))
	_load_stealth(base_path.path_join("stealth.json"))
	_load_npcs(base_path.path_join("npcs.json"))
	_load_local_maps(base_path.path_join("local_maps.json"))
	_load_locations(base_path.path_join("locations.json"))
	_load_map_routes(base_path.path_join("map_routes.json"))
	_load_travel_modes(base_path.path_join("travel_modes.json"))
	_load_travel_events(base_path.path_join("travel_events.json"))
	_validate_signature_exclusivity()
	_validate_neural_refs()
	if not errors.is_empty():
		_backgrounds.clear()
		_starting_situations.clear()
		_attributes.clear()
		_attribute_cost_config.clear()
		_skills.clear()
		_items.clear()
		_progression_config.clear()
		_derived_stats.clear()
		_manufacturers.clear()
		_weapons.clear()
		_mods.clear()
		_armor.clear()
		_loot_tables.clear()
		_recipes.clear()
		_repair_config.clear()
		_dismantle_yield.clear()
		_condition_effects.clear()
		_wear_config.clear()
		_cyberware.clear()
		_neural_config.clear()
		_treatments.clear()
		_clinics.clear()
		_transitions.clear()
		_local_maps.clear()
		_npcs.clear()
		_stealth_config.clear()
		_locations.clear()
		_sectors.clear()
		_route_graphs.clear()
		_route_portals.clear()
		_metro_lines.clear()
		_global_map_image = ""
		_default_location = ""
		_travel_modes.clear()
		_inter_sector_distance = 80.0
		_travel_events.clear()
		return false
	return true


func background(background_id: String) -> Dictionary:
	return Dictionary(_backgrounds.get(background_id, {})).duplicate(true)


func background_ids() -> Array[String]:
	var ids: Array[String] = []
	for key: Variant in _backgrounds.keys():
		ids.append(str(key))
	ids.sort()
	return ids


func starting_situation(situation_id: String) -> Dictionary:
	return Dictionary(_starting_situations.get(situation_id, {})).duplicate(true)


func starting_situation_ids() -> Array[String]:
	var ids: Array[String] = []
	for key: Variant in _starting_situations.keys():
		ids.append(str(key))
	ids.sort()
	return ids


func attribute(attribute_id: String) -> Dictionary:
	return Dictionary(_attributes.get(attribute_id, {})).duplicate(true)


func attribute_ids() -> Array[String]:
	var ids: Array[String] = []
	for key: Variant in _attributes.keys():
		ids.append(str(key))
	ids.sort()
	return ids


func attribute_cost(current_value: int) -> int:
	var target: int = current_value + 1
	if target <= int(_attribute_cost_config.get("low_ceiling", 10)):
		return int(_attribute_cost_config.get("low_cost", 1))
	if target <= int(_attribute_cost_config.get("mid_ceiling", 15)):
		return int(_attribute_cost_config.get("mid_cost", 2))
	return int(_attribute_cost_config.get("high_cost", 3))


func skill(skill_id: String) -> Dictionary:
	return Dictionary(_skills.get(skill_id, {})).duplicate(true)


func skill_ids() -> Array[String]:
	var ids: Array[String] = []
	for key: Variant in _skills.keys():
		ids.append(str(key))
	ids.sort()
	return ids


func item(item_id: String) -> Dictionary:
	if _items.has(item_id):
		return Dictionary(_items[item_id]).duplicate(true)
	if _weapons.has(item_id):
		return Dictionary(_weapons[item_id]).duplicate(true)
	if _armor.has(item_id):
		return Dictionary(_armor[item_id]).duplicate(true)
	if _mods.has(item_id):
		return Dictionary(_mods[item_id]).duplicate(true)
	if _cyberware.has(item_id):
		return Dictionary(_cyberware[item_id]).duplicate(true)
	return {}


func item_ids() -> Array[String]:
	var ids: Array[String] = []
	for key: Variant in _items.keys():
		ids.append(str(key))
	ids.sort()
	return ids


func definition_kind(item_id: String) -> String:
	if _items.has(item_id):
		return "item"
	if _weapons.has(item_id):
		return "weapon"
	if _armor.has(item_id):
		return "armor"
	if _mods.has(item_id):
		return "mod"
	if _cyberware.has(item_id):
		return "cyberware"
	return ""


func weapon(weapon_id: String) -> Dictionary:
	return Dictionary(_weapons.get(weapon_id, {})).duplicate(true)


func weapon_ids() -> Array[String]:
	return _sorted_keys(_weapons)


func manufacturer(manufacturer_id: String) -> Dictionary:
	return Dictionary(_manufacturers.get(manufacturer_id, {})).duplicate(true)


func manufacturer_ids() -> Array[String]:
	return _sorted_keys(_manufacturers)


func mod(mod_id: String) -> Dictionary:
	return Dictionary(_mods.get(mod_id, {})).duplicate(true)


func mod_ids() -> Array[String]:
	return _sorted_keys(_mods)


func armor_piece(armor_id: String) -> Dictionary:
	return Dictionary(_armor.get(armor_id, {})).duplicate(true)


func armor_piece_ids() -> Array[String]:
	return _sorted_keys(_armor)


func loot_table(table_id: String) -> Dictionary:
	return Dictionary(_loot_tables.get(table_id, {})).duplicate(true)


func loot_table_ids() -> Array[String]:
	return _sorted_keys(_loot_tables)


func recipe(recipe_id: String) -> Dictionary:
	return Dictionary(_recipes.get(recipe_id, {})).duplicate(true)


func recipe_ids() -> Array[String]:
	return _sorted_keys(_recipes)


func repair_config() -> Dictionary:
	return _repair_config.duplicate(true)


func dismantle_yield() -> Dictionary:
	return _dismantle_yield.duplicate(true)


func cyberware(cyberware_id: String) -> Dictionary:
	return Dictionary(_cyberware.get(cyberware_id, {})).duplicate(true)


func cyberware_ids() -> Array[String]:
	return _sorted_keys(_cyberware)


func treatment(treatment_id: String) -> Dictionary:
	return Dictionary(_treatments.get(treatment_id, {})).duplicate(true)


func treatment_ids() -> Array[String]:
	return _sorted_keys(_treatments)


func clinic(clinic_id: String) -> Dictionary:
	return Dictionary(_clinics.get(clinic_id, {})).duplicate(true)


func clinic_ids() -> Array[String]:
	return _sorted_keys(_clinics)


func neural_config() -> Dictionary:
	return _neural_config.duplicate(true)


func transition(transition_id: String) -> Dictionary:
	return Dictionary(_transitions.get(transition_id, {})).duplicate(true)


func transition_ids() -> Array[String]:
	return _sorted_keys(_transitions)


func resolve_transition(trigger: String) -> String:
	for transition_id: Variant in _transitions.keys():
		if str(_transitions[transition_id].get("trigger", "")) == trigger:
			return str(transition_id)
	return ""


func local_map(map_id: String) -> Dictionary:
	return Dictionary(_local_maps.get(map_id, {})).duplicate(true)


func local_map_ids() -> Array[String]:
	return _sorted_keys(_local_maps)


func npc(npc_id: String) -> Dictionary:
	return Dictionary(_npcs.get(npc_id, {})).duplicate(true)


func npc_ids() -> Array[String]:
	return _sorted_keys(_npcs)


func stealth_config() -> Dictionary:
	return _stealth_config.duplicate(true)


func location(location_id: String) -> Dictionary:
	return Dictionary(_locations.get(location_id, {})).duplicate(true)


func location_media(location_id: String) -> Dictionary:
	var definition: Dictionary = _locations.get(location_id, {})
	return Dictionary(definition.get("media", {})).duplicate(true)


func location_view_path(location_id: String, view_id: String) -> String:
	return str(location_media(location_id).get(view_id, ""))


func location_view_neighbor(location_id: String, view_id: String, forward: bool = true) -> String:
	var media: Dictionary = location_media(location_id)
	var graph: Dictionary = media.get("next" if forward else "previous", {})
	return str(graph.get(view_id, ""))


func locations() -> Array[String]:
	return _sorted_keys(_locations)


func sector(sector_id: String) -> Dictionary:
	return Dictionary(_sectors.get(sector_id, {})).duplicate(true)


func sector_ids() -> Array[String]:
	return _sorted_keys(_sectors)


func road_graph(sector_id: String) -> Dictionary:
	return Dictionary(_route_graphs.get(sector_id, {})).duplicate(true)


func route_sector_ids() -> Array[String]:
	return _sorted_keys(_route_graphs)


func route_portals() -> Array:
	return _route_portals.duplicate(true)


func metro_lines() -> Array:
	return _metro_lines.duplicate(true)


func global_map_image() -> String:
	return _global_map_image


func default_location() -> String:
	return _default_location


func travel_mode(mode_id: String) -> Dictionary:
	return Dictionary(_travel_modes.get(mode_id, {})).duplicate(true)


func travel_mode_ids() -> Array[String]:
	return _sorted_keys(_travel_modes)


func inter_sector_distance() -> float:
	return _inter_sector_distance


func travel_event(event_id: String) -> Dictionary:
	for event: Variant in _travel_events:
		if str(Dictionary(event).get("event_id", "")) == event_id:
			return Dictionary(event).duplicate(true)
	return {}


func travel_events() -> Array:
	return _travel_events.duplicate(true)


func condition_damage_multiplier(condition: String) -> float:
	return float(_condition_effects.get(condition, 1.0))


func wear_config() -> Dictionary:
	return _wear_config.duplicate(true)


func _sorted_keys(source: Dictionary) -> Array[String]:
	var ids: Array[String] = []
	for key: Variant in source.keys():
		ids.append(str(key))
	ids.sort()
	return ids


func progression_config() -> Dictionary:
	return _progression_config.duplicate(true)


func derived_stat_definitions() -> Array:
	return _derived_stats.duplicate(true)


func _read_root(path: String, expected_key: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		errors.append("missing file: %s" % path)
		return {}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		errors.append("cannot read: %s" % path)
		return {}
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		errors.append("root must be a dictionary: %s" % path)
		return {}
	return parsed


func _check_schema(root: Dictionary, path: String) -> bool:
	if int(root.get("schema_version", 0)) != 1:
		errors.append("unsupported schema_version: %s" % path)
		return false
	return true


func _string_list(value: Variant) -> Array[String]:
	var result: Array[String] = []
	if typeof(value) == TYPE_ARRAY:
		for entry: Variant in value:
			result.append(str(entry))
	return result


func _item_reference(value: Variant, path: String, context: String) -> bool:
	if typeof(value) != TYPE_DICTIONARY:
		errors.append("%s %s: expected item reference dictionary" % [path, context])
		return false
	var reference: Dictionary = value
	var item_id: String = str(reference.get("item_id", ""))
	if not _items.has(item_id):
		errors.append("%s %s.item_id '%s': unknown item" % [path, context, item_id])
		return false
	var quantity: Variant = reference.get("quantity", 1)
	if typeof(quantity) not in [TYPE_INT, TYPE_FLOAT] or not is_finite(float(quantity)) or int(quantity) != int(float(quantity)) or int(quantity) <= 0:
		errors.append("%s %s.quantity: expected positive integer" % [path, context])
		return false
	return true


func _load_attributes(path: String) -> void:
	var root: Dictionary = _read_root(path, "attributes")
	if root.is_empty() or not _check_schema(root, path):
		return
	for root_key: Variant in root.keys():
		if str(root_key) not in ["schema_version", "cost", "attributes"]:
			errors.append("unknown root field '%s': %s" % [root_key, path])
	var cost: Variant = root.get("cost", {})
	if typeof(cost) != TYPE_DICTIONARY:
		errors.append("%s cost: expected dictionary" % path)
		return
	for field: String in ["low_ceiling", "mid_ceiling", "low_cost", "mid_cost", "high_cost"]:
		if typeof(cost.get(field)) not in [TYPE_INT, TYPE_FLOAT] or int(cost[field]) <= 0:
			errors.append("%s cost.%s: expected positive integer" % [path, field])
			return
	_attribute_cost_config = Dictionary(cost).duplicate(true)
	var definitions: Variant = root.get("attributes", [])
	if typeof(definitions) != TYPE_ARRAY or definitions.is_empty():
		errors.append("%s attributes: expected non-empty array" % path)
		return
	for index: int in range(definitions.size()):
		var value: Variant = definitions[index]
		if typeof(value) != TYPE_DICTIONARY:
			errors.append("%s attributes[%d]: expected dictionary" % [path, index])
			continue
		var definition: Dictionary = value
		for field: Variant in definition.keys():
			if str(field) not in ["attribute_id", "label_key", "description_key", "min_value", "max_value"]:
				errors.append("%s attributes[%d].%s: unknown field" % [path, index, field])
		var attribute_id: String = str(definition.get("attribute_id", ""))
		if attribute_id.is_empty():
			errors.append("%s attributes[%d].attribute_id: required" % [path, index])
			continue
		if _attributes.has(attribute_id):
			errors.append("%s attribute_id '%s': duplicate" % [path, attribute_id])
			continue
		var min_value: int = int(definition.get("min_value", 1))
		var max_value: int = int(definition.get("max_value", 20))
		if min_value < 1 or max_value <= min_value:
			errors.append("%s %s: invalid min/max range" % [path, attribute_id])
			continue
		if not definition.has("label_key"):
			errors.append("%s %s.label_key: required" % [path, attribute_id])
			continue
		definition["min_value"] = min_value
		definition["max_value"] = max_value
		_attributes[attribute_id] = definition.duplicate(true)


func _load_skills(path: String) -> void:
	var root: Dictionary = _read_root(path, "trees")
	if root.is_empty() or not _check_schema(root, path):
		return
	for root_key: Variant in root.keys():
		if str(root_key) not in ["schema_version", "trees"]:
			errors.append("unknown root field '%s': %s" % [root_key, path])
	var trees: Variant = root.get("trees", [])
	if typeof(trees) != TYPE_ARRAY or trees.is_empty():
		errors.append("%s trees: expected non-empty array" % path)
		return
	for tree_index: int in range(trees.size()):
		var tree_value: Variant = trees[tree_index]
		if typeof(tree_value) != TYPE_DICTIONARY:
			errors.append("%s trees[%d]: expected dictionary" % [path, tree_index])
			continue
		var tree: Dictionary = tree_value
		for field: Variant in tree.keys():
			if str(field) not in ["tree_id", "label_key", "attribute_id", "branches"]:
				errors.append("%s trees[%d].%s: unknown field" % [path, tree_index, field])
		var attribute_id: String = str(tree.get("attribute_id", ""))
		if not _attributes.has(attribute_id):
			errors.append("%s trees[%d].attribute_id '%s': unknown attribute" % [path, tree_index, attribute_id])
			continue
		var branches: Variant = tree.get("branches", [])
		if typeof(branches) != TYPE_ARRAY or branches.is_empty():
			errors.append("%s trees[%d].branches: expected non-empty array" % [path, tree_index])
			continue
		for branch_index: int in range(branches.size()):
			var branch_value: Variant = branches[branch_index]
			if typeof(branch_value) != TYPE_DICTIONARY:
				errors.append("%s branch[%d]: expected dictionary" % [path, branch_index])
				continue
			var branch: Dictionary = branch_value
			for field: Variant in branch.keys():
				if str(field) not in ["branch_id", "label_key", "skills"]:
					errors.append("%s branch %s: unknown field" % [path, field])
			var skills: Variant = branch.get("skills", [])
			if typeof(skills) != TYPE_ARRAY or skills.is_empty():
				errors.append("%s branch %s.skills: expected non-empty array" % [path, branch.get("branch_id", branch_index)])
				continue
			for skill_index: int in range(skills.size()):
				var skill_value: Variant = skills[skill_index]
				if typeof(skill_value) != TYPE_DICTIONARY:
					errors.append("%s skill[%d]: expected dictionary" % [path, skill_index])
					continue
				var skill_definition: Dictionary = skill_value
				for field: Variant in skill_definition.keys():
					if str(field) not in ["skill_id", "label_key", "description_key", "max_rank"]:
						errors.append("%s skill %s: unknown field" % [path, field])
				var skill_id: String = str(skill_definition.get("skill_id", ""))
				if skill_id.is_empty():
					errors.append("%s skill[%d].skill_id: required" % [path, skill_index])
					continue
				if _skills.has(skill_id):
					errors.append("%s skill_id '%s': duplicate" % [path, skill_id])
					continue
				var max_rank: int = int(skill_definition.get("max_rank", 0))
				if max_rank <= 0:
					errors.append("%s %s.max_rank: expected positive integer" % [path, skill_id])
					continue
				if not skill_definition.has("label_key"):
					errors.append("%s %s.label_key: required" % [path, skill_id])
					continue
				skill_definition["max_rank"] = max_rank
				skill_definition["tree_id"] = str(tree.get("tree_id", ""))
				skill_definition["branch_id"] = str(branch.get("branch_id", ""))
				skill_definition["attribute_id"] = attribute_id
				_skills[skill_id] = skill_definition.duplicate(true)


func _load_items(path: String) -> void:
	var root: Dictionary = _read_root(path, "items")
	if root.is_empty() or not _check_schema(root, path):
		return
	for root_key: Variant in root.keys():
		if str(root_key) not in ["schema_version", "items"]:
			errors.append("unknown root field '%s': %s" % [root_key, path])
	var definitions: Variant = root.get("items", [])
	if typeof(definitions) != TYPE_ARRAY or definitions.is_empty():
		errors.append("%s items: expected non-empty array" % path)
		return
	var qualities: Array[String] = ["civilian", "professional", "security", "military", "prototype", "experimental"]
	var conditions: Array[String] = ["pristine", "good", "used", "damaged", "unstable"]
	var categories: Array[String] = ["weapon", "armor", "tool", "consumable", "material", "valuables"]
	for index: int in range(definitions.size()):
		var value: Variant = definitions[index]
		if typeof(value) != TYPE_DICTIONARY:
			errors.append("%s items[%d]: expected dictionary" % [path, index])
			continue
		var definition: Dictionary = value
		for field: Variant in definition.keys():
			if str(field) not in ["item_id", "label_key", "category", "quality", "condition", "slots", "tags", "stackable", "max_stack", "effect"]:
				errors.append("%s items[%d].%s: unknown field" % [path, index, field])
		var item_id: String = str(definition.get("item_id", ""))
		if item_id.is_empty():
			errors.append("%s items[%d].item_id: required" % [path, index])
			continue
		if _items.has(item_id):
			errors.append("%s item_id '%s': duplicate" % [path, item_id])
			continue
		if str(definition.get("category", "")) not in categories:
			errors.append("%s %s.category: unknown category" % [path, item_id])
			continue
		if str(definition.get("quality", "")) not in qualities:
			errors.append("%s %s.quality: unknown quality" % [path, item_id])
			continue
		if str(definition.get("condition", "")) not in conditions:
			errors.append("%s %s.condition: unknown condition" % [path, item_id])
			continue
		var slots: Array[String] = _string_list(definition.get("slots", []))
		definition["slots"] = slots
		definition["tags"] = _string_list(definition.get("tags", []))
		if typeof(definition.get("stackable", false)) != TYPE_BOOL:
			errors.append("%s %s.stackable: expected boolean" % [path, item_id])
			continue
		if bool(definition.get("stackable", false)):
			var max_stack: int = int(definition.get("max_stack", 0))
			if max_stack <= 1:
				errors.append("%s %s.max_stack: expected integer above one for stackables" % [path, item_id])
				continue
			definition["max_stack"] = max_stack
		if definition.has("effect") and typeof(definition["effect"]) != TYPE_DICTIONARY:
			errors.append("%s %s.effect: expected dictionary" % [path, item_id])
			continue
		if not definition.has("label_key"):
			errors.append("%s %s.label_key: required" % [path, item_id])
			continue
		_items[item_id] = definition.duplicate(true)


func _load_manufacturers(path: String) -> void:
	var root: Dictionary = _read_root(path, "manufacturers")
	if root.is_empty() or not _check_schema(root, path):
		return
	for root_key: Variant in root.keys():
		if str(root_key) not in ["schema_version", "manufacturers"]:
			errors.append("unknown root field '%s': %s" % [root_key, path])
	var definitions: Variant = root.get("manufacturers", [])
	if typeof(definitions) != TYPE_ARRAY or definitions.is_empty():
		errors.append("%s manufacturers: expected non-empty array" % path)
		return
	for index: int in range(definitions.size()):
		var value: Variant = definitions[index]
		if typeof(value) != TYPE_DICTIONARY:
			errors.append("%s manufacturers[%d]: expected dictionary" % [path, index])
			continue
		var definition: Dictionary = value
		for field: Variant in definition.keys():
			if str(field) not in ["manufacturer_id", "label_key", "description_key", "tags"]:
				errors.append("%s manufacturers[%d].%s: unknown field" % [path, index, field])
		var manufacturer_id: String = str(definition.get("manufacturer_id", ""))
		if manufacturer_id.is_empty():
			errors.append("%s manufacturers[%d].manufacturer_id: required" % [path, index])
			continue
		if _manufacturers.has(manufacturer_id):
			errors.append("%s manufacturer_id '%s': duplicate" % [path, manufacturer_id])
			continue
		if not definition.has("label_key"):
			errors.append("%s %s.label_key: required" % [path, manufacturer_id])
			continue
		definition["tags"] = _string_list(definition.get("tags", []))
		_manufacturers[manufacturer_id] = definition.duplicate(true)


func _load_weapons(path: String) -> void:
	var root: Dictionary = _read_root(path, "weapons")
	if root.is_empty() or not _check_schema(root, path):
		return
	for root_key: Variant in root.keys():
		if str(root_key) not in ["schema_version", "condition_effects", "wear", "weapons"]:
			errors.append("unknown root field '%s': %s" % [root_key, path])
	var effects: Variant = root.get("condition_effects", {})
	if typeof(effects) != TYPE_DICTIONARY or effects.is_empty():
		errors.append("%s condition_effects: expected non-empty dictionary" % path)
		return
	for condition: Variant in effects.keys():
		if str(condition) not in ITEM_CONDITIONS:
			errors.append("%s condition_effects: unknown condition '%s'" % [path, condition])
			return
		if not _positive_number(effects[condition], "%s condition_effects.%s" % [path, condition]):
			return
	_condition_effects = Dictionary(effects).duplicate(true)
	var wear: Variant = root.get("wear", {})
	if typeof(wear) != TYPE_DICTIONARY:
		errors.append("%s wear: expected dictionary" % path)
		return
	if not _positive_int_value(wear.get("max"), path + ".wear.max"):
		return
	if not _fraction_value(wear.get("damage_penalty_at_full")):
		errors.append(path + ".wear.damage_penalty_at_full: expected value from 0 to 1")
		return
	_wear_config = Dictionary(wear).duplicate(true)
	var definitions: Variant = root.get("weapons", [])
	if typeof(definitions) != TYPE_ARRAY or definitions.is_empty():
		errors.append("%s weapons: expected non-empty array" % path)
		return
	for index: int in range(definitions.size()):
		var value: Variant = definitions[index]
		if typeof(value) != TYPE_DICTIONARY:
			errors.append("%s weapons[%d]: expected dictionary" % [path, index])
			continue
		var definition: Dictionary = value
		for field: Variant in definition.keys():
			if str(field) not in ["weapon_id", "label_key", "family", "manufacturer", "quality", "condition", "damage_type", "base_damage", "armor_penetration", "impact", "range_ids", "stamina_cost", "magazine_size", "ammo_item_id", "mod_slots", "combat_action_id", "tags", "signature", "unlock"]:
				errors.append("%s weapons[%d].%s: unknown field" % [path, index, field])
		var weapon_id: String = str(definition.get("weapon_id", ""))
		if weapon_id.is_empty():
			errors.append("%s weapons[%d].weapon_id: required" % [path, index])
			continue
		if _weapons.has(weapon_id) or _items.has(weapon_id) or _armor.has(weapon_id) or _mods.has(weapon_id):
			errors.append("%s weapon_id '%s': duplicate" % [path, weapon_id])
			continue
		if str(definition.get("family", "")) not in WEAPON_FAMILIES:
			errors.append("%s %s.family: unknown family" % [path, weapon_id])
			continue
		if not _manufacturers.has(str(definition.get("manufacturer", ""))):
			errors.append("%s %s.manufacturer '%s': unknown manufacturer" % [path, weapon_id, definition.get("manufacturer", "")])
			continue
		if str(definition.get("quality", "")) not in ITEM_QUALITIES:
			errors.append("%s %s.quality: unknown quality" % [path, weapon_id])
			continue
		if str(definition.get("condition", "")) not in ITEM_CONDITIONS:
			errors.append("%s %s.condition: unknown condition" % [path, weapon_id])
			continue
		if str(definition.get("damage_type", "")) not in DAMAGE_TYPES:
			errors.append("%s %s.damage_type: unknown damage type" % [path, weapon_id])
			continue
		if not _positive_number(definition.get("base_damage"), "%s %s.base_damage" % [path, weapon_id]):
			continue
		if not _non_negative_number(definition.get("armor_penetration"), "%s %s.armor_penetration" % [path, weapon_id]):
			continue
		if not _non_negative_number(definition.get("impact"), "%s %s.impact" % [path, weapon_id]):
			continue
		var range_ids: Array[String] = _string_list(definition.get("range_ids", []))
		if range_ids.is_empty():
			errors.append("%s %s.range_ids: expected non-empty array" % [path, weapon_id])
			continue
		var errors_before: int = errors.size()
		for range_id: String in range_ids:
			if range_id not in COMBAT_RANGES:
				errors.append("%s %s.range_ids: unknown range '%s'" % [path, weapon_id, range_id])
		if errors.size() != errors_before:
			continue
		definition["range_ids"] = range_ids
		if not _non_negative_int_value(definition.get("stamina_cost"), "%s %s.stamina_cost" % [path, weapon_id]):
			continue
		var magazine_size: int = _non_negative_int(definition.get("magazine_size"), "%s %s.magazine_size" % [path, weapon_id])
		if _has_error_for("%s %s.magazine_size" % [path, weapon_id]):
			continue
		definition["magazine_size"] = magazine_size
		var ammo_item_id: String = str(definition.get("ammo_item_id", ""))
		if magazine_size <= 0 and not ammo_item_id.is_empty():
			errors.append("%s %s.ammo_item_id: melee weapons must not declare ammo" % [path, weapon_id])
			continue
		if magazine_size > 0 and not _items.has(ammo_item_id):
			errors.append("%s %s.ammo_item_id '%s': unknown ammo item" % [path, weapon_id, ammo_item_id])
			continue
		definition["ammo_item_id"] = ammo_item_id
		var mod_slots: Array[String] = _string_list(definition.get("mod_slots", []))
		var slots_before: int = errors.size()
		for slot: String in mod_slots:
			if slot not in MOD_SLOTS:
				errors.append("%s %s.mod_slots: unknown mod slot '%s'" % [path, weapon_id, slot])
		var unique_slots: Dictionary = {}
		for slot: String in mod_slots:
			unique_slots[slot] = true
		if unique_slots.size() != mod_slots.size():
			errors.append("%s %s.mod_slots: duplicate slot" % [path, weapon_id])
		if errors.size() != slots_before:
			continue
		definition["mod_slots"] = mod_slots
		var combat_action_id: String = str(definition.get("combat_action_id", ""))
		if combat_action_id.is_empty():
			errors.append("%s %s.combat_action_id: required" % [path, weapon_id])
			continue
		if _combat_data != null and _combat_data.action(combat_action_id).is_empty():
			errors.append("%s %s.combat_action_id '%s': unknown combat action" % [path, weapon_id, combat_action_id])
			continue
		definition["tags"] = _string_list(definition.get("tags", []))
		var signature: bool = bool(definition.get("signature", false))
		definition["signature"] = signature
		if signature:
			var unlock: Variant = definition.get("unlock", {})
			if typeof(unlock) != TYPE_DICTIONARY or str(unlock.get("type", "")).is_empty() or str(unlock.get("ref", "")).is_empty():
				errors.append("%s %s.unlock: signature weapons require type and ref" % [path, weapon_id])
				continue
		elif definition.has("unlock"):
			errors.append("%s %s.unlock: only signature weapons declare unlock" % [path, weapon_id])
			continue
		if not definition.has("label_key"):
			errors.append("%s %s.label_key: required" % [path, weapon_id])
			continue
		definition["stackable"] = false
		definition["slots"] = ["weapon"]
		_weapons[weapon_id] = definition.duplicate(true)


func _load_mods(path: String) -> void:
	var root: Dictionary = _read_root(path, "mods")
	if root.is_empty() or not _check_schema(root, path):
		return
	for root_key: Variant in root.keys():
		if str(root_key) not in ["schema_version", "mods"]:
			errors.append("unknown root field '%s': %s" % [root_key, path])
	var definitions: Variant = root.get("mods", [])
	if typeof(definitions) != TYPE_ARRAY or definitions.is_empty():
		errors.append("%s mods: expected non-empty array" % path)
		return
	for index: int in range(definitions.size()):
		var value: Variant = definitions[index]
		if typeof(value) != TYPE_DICTIONARY:
			errors.append("%s mods[%d]: expected dictionary" % [path, index])
			continue
		var definition: Dictionary = value
		for field: Variant in definition.keys():
			if str(field) not in ["mod_id", "label_key", "mod_slot", "compatible_families", "stat_deltas", "tags"]:
				errors.append("%s mods[%d].%s: unknown field" % [path, index, field])
		var mod_id: String = str(definition.get("mod_id", ""))
		if mod_id.is_empty():
			errors.append("%s mods[%d].mod_id: required" % [path, index])
			continue
		if _mods.has(mod_id) or _items.has(mod_id) or _weapons.has(mod_id) or _armor.has(mod_id):
			errors.append("%s mod_id '%s': duplicate" % [path, mod_id])
			continue
		if str(definition.get("mod_slot", "")) not in MOD_SLOTS:
			errors.append("%s %s.mod_slot: unknown mod slot" % [path, mod_id])
			continue
		var families: Array[String] = _string_list(definition.get("compatible_families", []))
		if families.is_empty():
			errors.append("%s %s.compatible_families: expected non-empty array" % [path, mod_id])
			continue
		var families_before: int = errors.size()
		for family: String in families:
			if family not in WEAPON_FAMILIES:
				errors.append("%s %s.compatible_families: unknown family '%s'" % [path, mod_id, family])
		if errors.size() != families_before:
			continue
		definition["compatible_families"] = families
		var deltas: Variant = definition.get("stat_deltas", {})
		if typeof(deltas) != TYPE_DICTIONARY or deltas.is_empty():
			errors.append("%s %s.stat_deltas: expected non-empty dictionary" % [path, mod_id])
			continue
		var deltas_valid: bool = true
		for delta_key: Variant in deltas.keys():
			if str(delta_key) not in MOD_DELTA_KEYS:
				errors.append("%s %s.stat_deltas: unknown delta '%s'" % [path, mod_id, delta_key])
				deltas_valid = false
			elif typeof(deltas[delta_key]) not in [TYPE_INT, TYPE_FLOAT] or not is_finite(float(deltas[delta_key])):
				errors.append("%s %s.stat_deltas.%s: expected finite number" % [path, mod_id, delta_key])
				deltas_valid = false
		if not deltas_valid:
			continue
		definition["tags"] = _string_list(definition.get("tags", []))
		if not definition.has("label_key"):
			errors.append("%s %s.label_key: required" % [path, mod_id])
			continue
		definition["stackable"] = false
		definition["slots"] = []
		_mods[mod_id] = definition.duplicate(true)


func _load_armor(path: String) -> void:
	var root: Dictionary = _read_root(path, "armor")
	if root.is_empty() or not _check_schema(root, path):
		return
	for root_key: Variant in root.keys():
		if str(root_key) not in ["schema_version", "armor"]:
			errors.append("unknown root field '%s': %s" % [root_key, path])
	var definitions: Variant = root.get("armor", [])
	if typeof(definitions) != TYPE_ARRAY or definitions.is_empty():
		errors.append("%s armor: expected non-empty array" % path)
		return
	for index: int in range(definitions.size()):
		var value: Variant = definitions[index]
		if typeof(value) != TYPE_DICTIONARY:
			errors.append("%s armor[%d]: expected dictionary" % [path, index])
			continue
		var definition: Dictionary = value
		for field: Variant in definition.keys():
			if str(field) not in ["armor_id", "label_key", "quality", "condition", "armor_value", "resistances", "slots", "tags"]:
				errors.append("%s armor[%d].%s: unknown field" % [path, index, field])
		var armor_id: String = str(definition.get("armor_id", ""))
		if armor_id.is_empty():
			errors.append("%s armor[%d].armor_id: required" % [path, index])
			continue
		if _armor.has(armor_id) or _items.has(armor_id) or _weapons.has(armor_id) or _mods.has(armor_id):
			errors.append("%s armor_id '%s': duplicate" % [path, armor_id])
			continue
		if str(definition.get("quality", "")) not in ITEM_QUALITIES:
			errors.append("%s %s.quality: unknown quality" % [path, armor_id])
			continue
		if str(definition.get("condition", "")) not in ITEM_CONDITIONS:
			errors.append("%s %s.condition: unknown condition" % [path, armor_id])
			continue
		if not _non_negative_number(definition.get("armor_value"), "%s %s.armor_value" % [path, armor_id]):
			continue
		var resistances: Variant = definition.get("resistances", {})
		if typeof(resistances) != TYPE_DICTIONARY:
			errors.append("%s %s.resistances: expected dictionary" % [path, armor_id])
			continue
		var resistances_valid: bool = true
		for damage_type: Variant in resistances.keys():
			if str(damage_type) not in DAMAGE_TYPES:
				errors.append("%s %s.resistances: unknown damage type '%s'" % [path, armor_id, damage_type])
				resistances_valid = false
			elif not _fraction_value(resistances[damage_type]):
				errors.append("%s %s.resistances.%s: expected value from 0 to 1" % [path, armor_id, damage_type])
				resistances_valid = false
		if not resistances_valid:
			continue
		var slots: Array[String] = _string_list(definition.get("slots", []))
		if not slots.has("armor"):
			errors.append("%s %s.slots: must include the armor slot" % [path, armor_id])
			continue
		definition["slots"] = slots
		definition["tags"] = _string_list(definition.get("tags", []))
		if not definition.has("label_key"):
			errors.append("%s %s.label_key: required" % [path, armor_id])
			continue
		definition["stackable"] = false
		_armor[armor_id] = definition.duplicate(true)


func _load_loot_tables(path: String) -> void:
	var root: Dictionary = _read_root(path, "tables")
	if root.is_empty() or not _check_schema(root, path):
		return
	for root_key: Variant in root.keys():
		if str(root_key) not in ["schema_version", "tables"]:
			errors.append("unknown root field '%s': %s" % [root_key, path])
	var definitions: Variant = root.get("tables", [])
	if typeof(definitions) != TYPE_ARRAY or definitions.is_empty():
		errors.append("%s tables: expected non-empty array" % path)
		return
	for index: int in range(definitions.size()):
		var value: Variant = definitions[index]
		if typeof(value) != TYPE_DICTIONARY:
			errors.append("%s tables[%d]: expected dictionary" % [path, index])
			continue
		var definition: Dictionary = value
		for field: Variant in definition.keys():
			if str(field) not in ["table_id", "rolls", "entries"]:
				errors.append("%s tables[%d].%s: unknown field" % [path, index, field])
		var table_id: String = str(definition.get("table_id", ""))
		if table_id.is_empty():
			errors.append("%s tables[%d].table_id: required" % [path, index])
			continue
		if _loot_tables.has(table_id):
			errors.append("%s table_id '%s': duplicate" % [path, table_id])
			continue
		if not _positive_int_value(definition.get("rolls"), "%s %s.rolls" % [path, table_id]):
			continue
		var entries: Variant = definition.get("entries", [])
		if typeof(entries) != TYPE_ARRAY or entries.is_empty():
			errors.append("%s %s.entries: expected non-empty array" % [path, table_id])
			continue
		var seen_entries: Dictionary = {}
		var entries_valid: bool = true
		for entry_index: int in range(entries.size()):
			if not _validate_loot_entry(entries[entry_index], path, table_id, entry_index, seen_entries):
				entries_valid = false
		if not entries_valid:
			continue
		_loot_tables[table_id] = definition.duplicate(true)
	_validate_loot_cycles(path)


func _load_recipes(path: String) -> void:
	var root: Dictionary = _read_root(path, "recipes")
	if root.is_empty() or not _check_schema(root, path):
		return
	for root_key: Variant in root.keys():
		if str(root_key) not in ["schema_version", "repair", "dismantle_yield", "recipes"]:
			errors.append("unknown root field '%s': %s" % [root_key, path])
	var repair: Variant = root.get("repair", {})
	if typeof(repair) != TYPE_DICTIONARY:
		errors.append("%s repair: expected dictionary" % path)
		return
	if not _non_negative_int_value(repair.get("credits_per_wear_point"), path + ".repair.credits_per_wear_point"):
		return
	if not _items.has(str(repair.get("material_item_id", ""))):
		errors.append("%s repair.material_item_id '%s': unknown item" % [path, repair.get("material_item_id", "")])
		return
	if not _positive_int_value(repair.get("material_per_repair"), path + ".repair.material_per_repair"):
		return
	if not _positive_int_value(repair.get("wear_restored"), path + ".repair.wear_restored"):
		return
	_repair_config = Dictionary(repair).duplicate(true)
	var dismantle: Variant = root.get("dismantle_yield", {})
	if typeof(dismantle) != TYPE_DICTIONARY or dismantle.is_empty():
		errors.append("%s dismantle_yield: expected non-empty dictionary" % path)
		return
	for quality: Variant in dismantle.keys():
		if str(quality) not in ITEM_QUALITIES:
			errors.append("%s dismantle_yield: unknown quality '%s'" % [path, quality])
			continue
		if not _material_map(dismantle[quality], "%s dismantle_yield.%s" % [path, quality], path):
			continue
	_dismantle_yield = Dictionary(dismantle).duplicate(true)
	var definitions: Variant = root.get("recipes", [])
	if typeof(definitions) != TYPE_ARRAY or definitions.is_empty():
		errors.append("%s recipes: expected non-empty array" % path)
		return
	for index: int in range(definitions.size()):
		var value: Variant = definitions[index]
		if typeof(value) != TYPE_DICTIONARY:
			errors.append("%s recipes[%d]: expected dictionary" % [path, index])
			continue
		var definition: Dictionary = value
		for field: Variant in definition.keys():
			if str(field) not in ["recipe_id", "label_key", "inputs", "credits_cost", "outputs", "tags"]:
				errors.append("%s recipes[%d].%s: unknown field" % [path, index, field])
		var recipe_id: String = str(definition.get("recipe_id", ""))
		if recipe_id.is_empty():
			errors.append("%s recipes[%d].recipe_id: required" % [path, index])
			continue
		if _recipes.has(recipe_id):
			errors.append("%s recipe_id '%s': duplicate" % [path, recipe_id])
			continue
		if not _material_map(definition.get("inputs", {}), "%s %s.inputs" % [path, recipe_id], path):
			continue
		if not _non_negative_int_value(definition.get("credits_cost"), "%s %s.credits_cost" % [path, recipe_id]):
			continue
		var outputs: Variant = definition.get("outputs", [])
		if typeof(outputs) != TYPE_ARRAY or outputs.is_empty():
			errors.append("%s %s.outputs: expected non-empty array" % [path, recipe_id])
			continue
		var outputs_valid: bool = true
		for output_index: int in range(outputs.size()):
			var output: Variant = outputs[output_index]
			if typeof(output) != TYPE_DICTIONARY:
				errors.append("%s %s.outputs[%d]: expected dictionary" % [path, recipe_id, output_index])
				outputs_valid = false
				continue
			if definition_kind(str(output.get("item_id", ""))).is_empty():
				errors.append("%s %s.outputs[%d].item_id '%s': unknown definition" % [path, recipe_id, output_index, output.get("item_id", "")])
				outputs_valid = false
				continue
			if not _positive_int_value(output.get("quantity"), "%s %s.outputs[%d].quantity" % [path, recipe_id, output_index]):
				outputs_valid = false
		if not outputs_valid:
			continue
		definition["tags"] = _string_list(definition.get("tags", []))
		if not definition.has("label_key"):
			errors.append("%s %s.label_key: required" % [path, recipe_id])
			continue
		_recipes[recipe_id] = definition.duplicate(true)


func _validate_signature_exclusivity() -> void:
	for weapon_id: Variant in _weapons.keys():
		if not bool(_weapons[weapon_id].get("signature", false)):
			continue
		for table_id: Variant in _loot_tables.keys():
			for entry: Variant in _loot_tables[table_id].get("entries", []):
				if str(entry.get("kind", "")) == "weapon" and str(entry.get("weapon_id", "")) == str(weapon_id):
					errors.append("signature weapon '%s' must not appear in loot table '%s'" % [weapon_id, table_id])
		for recipe_id: Variant in _recipes.keys():
			for output: Variant in _recipes[recipe_id].get("outputs", []):
				if str(output.get("item_id", "")) == str(weapon_id):
					errors.append("signature weapon '%s' must not appear in recipe '%s'" % [weapon_id, recipe_id])


func _validate_loot_entry(value: Variant, path: String, table_id: String, entry_index: int, seen_entries: Dictionary) -> bool:
	var owner: String = "%s %s.entries[%d]" % [path, table_id, entry_index]
	if typeof(value) != TYPE_DICTIONARY:
		errors.append(owner + ": expected dictionary")
		return false
	var entry: Dictionary = value
	for field: Variant in entry.keys():
		if str(field) not in ["entry_id", "kind", "item_id", "weapon_id", "armor_id", "mod_id", "table_id", "weight", "min_qty", "max_qty", "condition_pool", "context_tags"]:
			errors.append(owner + ".%s: unknown field" % field)
	var entry_id: String = str(entry.get("entry_id", ""))
	if entry_id.is_empty():
		errors.append(owner + ".entry_id: required")
		return false
	if seen_entries.has(entry_id):
		errors.append(owner + ".entry_id '%s': duplicate" % entry_id)
		return false
	seen_entries[entry_id] = true
	var kind: String = str(entry.get("kind", ""))
	if kind not in LOOT_KINDS:
		errors.append(owner + ".kind: unknown kind")
		return false
	match kind:
		"item":
			if definition_kind(str(entry.get("item_id", ""))) != "item":
				errors.append(owner + ".item_id '%s': unknown item" % entry.get("item_id", ""))
				return false
		"weapon":
			if not _weapons.has(str(entry.get("weapon_id", ""))):
				errors.append(owner + ".weapon_id '%s': unknown weapon" % entry.get("weapon_id", ""))
				return false
		"armor":
			if not _armor.has(str(entry.get("armor_id", ""))):
				errors.append(owner + ".armor_id '%s': unknown armor" % entry.get("armor_id", ""))
				return false
		"mod":
			if not _mods.has(str(entry.get("mod_id", ""))):
				errors.append(owner + ".mod_id '%s': unknown mod" % entry.get("mod_id", ""))
				return false
		"table":
			if not _loot_tables.has(str(entry.get("table_id", ""))):
				errors.append(owner + ".table_id '%s': unknown table" % entry.get("table_id", ""))
				return false
			if str(entry.get("table_id", "")) == table_id:
				errors.append(owner + ".table_id: table must not reference itself")
				return false
		"credits":
			pass
	if not _positive_number_value(entry.get("weight"), owner + ".weight"):
		return false
	if not _positive_int_value(entry.get("min_qty"), owner + ".min_qty"):
		return false
	if not _positive_int_value(entry.get("max_qty"), owner + ".max_qty"):
		return false
	if int(entry["min_qty"]) > int(entry["max_qty"]):
		errors.append(owner + ": min_qty exceeds max_qty")
		return false
	if kind in ["weapon", "armor", "mod"] and (int(entry["min_qty"]) != 1 or int(entry["max_qty"]) != 1):
		errors.append(owner + ": equipment entries grant exactly one instance")
		return false
	if entry.has("condition_pool"):
		if kind not in ["weapon", "armor"]:
			errors.append(owner + ".condition_pool: only weapon and armor entries declare conditions")
			return false
		if typeof(entry["condition_pool"]) != TYPE_ARRAY or entry["condition_pool"].is_empty():
			errors.append(owner + ".condition_pool: expected non-empty array")
			return false
		for condition: Variant in entry["condition_pool"]:
			if str(condition) not in ITEM_CONDITIONS:
				errors.append(owner + ".condition_pool: unknown condition '%s'" % condition)
				return false
	entry["context_tags"] = _string_list(entry.get("context_tags", []))
	return true


func _validate_loot_cycles(path: String) -> void:
	for table_id: Variant in _loot_tables.keys():
		var visited: Dictionary = {str(table_id): true}
		var stack: Array = [str(table_id)]
		while not stack.is_empty():
			var current: String = str(stack.pop_back())
			for entry: Variant in _loot_tables[current].get("entries", []):
				if str(entry.get("kind", "")) != "table":
					continue
				var nested: String = str(entry.get("table_id", ""))
				if visited.has(nested):
					errors.append("%s loot cycle detected through table '%s'" % [path, nested])
					return
				visited[nested] = true
				stack.append(nested)


func _material_map(value: Variant, owner: String, path: String) -> bool:
	if typeof(value) != TYPE_DICTIONARY or value.is_empty():
		errors.append(owner + ": expected non-empty dictionary")
		return false
	for material_id: Variant in value.keys():
		if definition_kind(str(material_id)) != "item":
			errors.append(owner + ": unknown item '%s'" % material_id)
			return false
		if not _positive_int_value(value[material_id], owner + ".%s" % material_id):
			return false
	return true


func _positive_number(value: Variant, owner: String) -> bool:
	if typeof(value) not in [TYPE_INT, TYPE_FLOAT] or not is_finite(float(value)) or float(value) <= 0.0:
		errors.append(owner + ": expected positive number")
		return false
	return true


func _non_negative_number(value: Variant, owner: String) -> bool:
	if typeof(value) not in [TYPE_INT, TYPE_FLOAT] or not is_finite(float(value)) or float(value) < 0.0:
		errors.append(owner + ": expected finite non-negative number")
		return false
	return true


func _non_negative_int(value: Variant, owner: String) -> int:
	if typeof(value) not in [TYPE_INT, TYPE_FLOAT] or not is_finite(float(value)) or float(value) != floorf(float(value)) or int(value) < 0:
		errors.append(owner + ": expected non-negative integer")
		return 0
	return int(value)


func _positive_int_value(value: Variant, owner: String) -> bool:
	if typeof(value) not in [TYPE_INT, TYPE_FLOAT] or not is_finite(float(value)) or float(value) != floorf(float(value)) or int(value) <= 0:
		errors.append(owner + ": expected positive integer")
		return false
	return true


func _positive_number_value(value: Variant, owner: String) -> bool:
	if typeof(value) not in [TYPE_INT, TYPE_FLOAT] or not is_finite(float(value)) or float(value) <= 0.0:
		errors.append(owner + ": expected positive number")
		return false
	return true


func _non_negative_int_value(value: Variant, owner: String) -> bool:
	_non_negative_int(value, owner)
	return not _has_error_for(owner)


func _fraction_value(value: Variant) -> bool:
	return typeof(value) in [TYPE_INT, TYPE_FLOAT] and is_finite(float(value)) and float(value) >= 0.0 and float(value) <= 1.0


func _has_error_for(owner: String) -> bool:
	for message: String in errors:
		if message.begins_with(owner):
			return true
	return false


func _load_cyberware(path: String) -> void:
	var root: Dictionary = _read_root(path, "cyberware")
	if root.is_empty() or not _check_schema(root, path):
		return
	for root_key: Variant in root.keys():
		if str(root_key) not in ["schema_version", "cyberware"]:
			errors.append("unknown root field '%s': %s" % [root_key, path])
	var definitions: Variant = root.get("cyberware", [])
	if typeof(definitions) != TYPE_ARRAY or definitions.is_empty():
		errors.append("%s cyberware: expected non-empty array" % path)
		return
	var stat_ids: Dictionary = {}
	for stat_definition: Variant in _derived_stats:
		stat_ids[str(stat_definition.get("stat_id", ""))] = true
	for index: int in range(definitions.size()):
		var value: Variant = definitions[index]
		if typeof(value) != TYPE_DICTIONARY:
			errors.append("%s cyberware[%d]: expected dictionary" % [path, index])
			continue
		var definition: Dictionary = value
		for field: Variant in definition.keys():
			if str(field) not in ["cyberware_id", "label_key", "description_key", "slot", "manufacturer", "technology", "system", "quality", "condition", "load", "stat_deltas", "gameplay_flags", "incompatible_with", "illegal", "unrestricted"]:
				errors.append("%s cyberware[%d].%s: unknown field" % [path, index, field])
		var cyberware_id: String = str(definition.get("cyberware_id", ""))
		if cyberware_id.is_empty():
			errors.append("%s cyberware[%d].cyberware_id: required" % [path, index])
			continue
		if _cyberware.has(cyberware_id) or definition_kind(cyberware_id) != "":
			errors.append("%s cyberware_id '%s': duplicate" % [path, cyberware_id])
			continue
		if str(definition.get("slot", "")) not in CYBERWARE_SLOTS:
			errors.append("%s %s.slot: unknown slot" % [path, cyberware_id])
			continue
		if not _manufacturers.has(str(definition.get("manufacturer", ""))):
			errors.append("%s %s.manufacturer '%s': unknown manufacturer" % [path, cyberware_id, definition.get("manufacturer", "")])
			continue
		if str(definition.get("quality", "")) not in ITEM_QUALITIES:
			errors.append("%s %s.quality: unknown quality" % [path, cyberware_id])
			continue
		if str(definition.get("condition", "")) not in ITEM_CONDITIONS:
			errors.append("%s %s.condition: unknown condition" % [path, cyberware_id])
			continue
		if not _non_negative_number(definition.get("load"), "%s %s.load" % [path, cyberware_id]):
			continue
		var deltas: Variant = definition.get("stat_deltas", {})
		if typeof(deltas) != TYPE_DICTIONARY:
			errors.append("%s %s.stat_deltas: expected dictionary" % [path, cyberware_id])
			continue
		var deltas_before: int = errors.size()
		for stat_id: Variant in deltas.keys():
			if not stat_ids.has(str(stat_id)):
				errors.append("%s %s.stat_deltas: unknown stat '%s'" % [path, cyberware_id, stat_id])
			elif typeof(deltas[stat_id]) not in [TYPE_INT, TYPE_FLOAT] or not is_finite(float(deltas[stat_id])):
				errors.append("%s %s.stat_deltas.%s: expected finite number" % [path, cyberware_id, stat_id])
		if errors.size() != deltas_before:
			continue
		definition["gameplay_flags"] = _string_list(definition.get("gameplay_flags", []))
		definition["incompatible_with"] = _string_list(definition.get("incompatible_with", []))
		if typeof(definition.get("illegal", false)) != TYPE_BOOL:
			errors.append("%s %s.illegal: expected boolean" % [path, cyberware_id])
			continue
		if definition.has("unrestricted"):
			var modes: Variant = definition["unrestricted"]
			if typeof(modes) != TYPE_DICTIONARY:
				errors.append("%s %s.unrestricted: expected dictionary" % [path, cyberware_id])
				continue
			if not _positive_number(modes.get("load_mult"), "%s %s.unrestricted.load_mult" % [path, cyberware_id]):
				continue
			if not _positive_number(modes.get("effect_mult"), "%s %s.unrestricted.effect_mult" % [path, cyberware_id]):
				continue
			if not _non_negative_int_value(modes.get("stress_on_toggle"), "%s %s.unrestricted.stress_on_toggle" % [path, cyberware_id]):
				continue
		for text_field: String in ["technology", "system"]:
			if str(definition.get(text_field, "")).is_empty():
				errors.append("%s %s.%s: required" % [path, cyberware_id, text_field])
				continue
		if not definition.has("label_key"):
			errors.append("%s %s.label_key: required" % [path, cyberware_id])
			continue
		definition["stackable"] = false
		definition["slots"] = []
		_cyberware[cyberware_id] = definition.duplicate(true)


func _load_neural(path: String) -> void:
	var root: Dictionary = _read_root(path, "neural")
	if root.is_empty() or not _check_schema(root, path):
		return
	for root_key: Variant in root.keys():
		if str(root_key) not in ["schema_version", "nids_bands", "load_zones", "nids_weights", "stress", "recovery", "overclock", "clash", "install_fee", "removal_fee"]:
			errors.append("unknown root field '%s': %s" % [root_key, path])
	var bands: Variant = root.get("nids_bands", [])
	if typeof(bands) != TYPE_ARRAY or bands.size() != 6:
		errors.append("%s nids_bands: expected array of six states" % path)
		return
	var coverage: int = 0
	for band_index: int in range(bands.size()):
		var band: Variant = bands[band_index]
		if typeof(band) != TYPE_DICTIONARY:
			errors.append("%s nids_bands[%d]: expected dictionary" % [path, band_index])
			return
		for field: Variant in band.keys():
			if str(field) not in ["state_id", "label_key", "description_key", "min", "max", "gameplay_flags"]:
				errors.append("%s nids_bands[%d].%s: unknown field" % [path, band_index, field])
		if int(band.get("min", -1)) != coverage or int(band.get("max", -2)) < coverage:
			errors.append("%s nids_bands[%d]: bands must tile 0-100 without gaps" % [path, band_index])
			return
		coverage = int(band["max"]) + 1
		if not band.has("label_key"):
			errors.append("%s nids_bands[%d].label_key: required" % [path, band_index])
			return
	if coverage != 101:
		errors.append("%s nids_bands: bands must cover 0-100" % path)
		return
	var zones: Variant = root.get("load_zones", [])
	if typeof(zones) != TYPE_ARRAY or zones.is_empty():
		errors.append("%s load_zones: expected non-empty array" % path)
		return
	for zone_index: int in range(zones.size()):
		var zone: Variant = zones[zone_index]
		if typeof(zone) != TYPE_DICTIONARY:
			errors.append("%s load_zones[%d]: expected dictionary" % [path, zone_index])
			return
		for field: Variant in zone.keys():
			if str(field) not in ["zone_id", "max_pct", "nids_penalty"]:
				errors.append("%s load_zones[%d].%s: unknown field" % [path, zone_index, field])
		if not _non_negative_int_value(zone.get("nids_penalty"), "%s load_zones[%d].nids_penalty" % [path, zone_index]):
			return
		var max_pct: Variant = zone.get("max_pct", 0)
		var is_last: bool = zone_index == zones.size() - 1
		if is_last:
			if int(max_pct) != -1:
				errors.append("%s load_zones: last zone must use max_pct -1" % path)
				return
		elif not _positive_int_value(max_pct, "%s load_zones[%d].max_pct" % [path, zone_index]):
			return
	var weights: Variant = root.get("nids_weights", {})
	if typeof(weights) != TYPE_DICTIONARY:
		errors.append("%s nids_weights: expected dictionary" % path)
		return
	for weight_key: Variant in weights.keys():
		if str(weight_key) not in ["degradation", "stress"]:
			errors.append("%s nids_weights: unknown weight '%s'" % [path, weight_key])
			return
		if not _positive_number(weights[weight_key], "%s nids_weights.%s" % [path, weight_key]):
			return
	var stress: Variant = root.get("stress", {})
	if typeof(stress) != TYPE_DICTIONARY:
		errors.append("%s stress: expected dictionary" % path)
		return
	for stress_key: String in ["overclock_start", "overclock_degradation", "install_clash", "combat_result", "max_start_stress"]:
		if not _non_negative_int_value(stress.get(stress_key), "%s stress.%s" % [path, stress_key]):
			return
	var recovery: Variant = root.get("recovery", {})
	if typeof(recovery) != TYPE_DICTIONARY or not _positive_number(recovery.get("rest_factor_per_hour"), path + ".recovery.rest_factor_per_hour"):
		errors.append("%s recovery.rest_factor_per_hour: expected positive number" % path)
		return
	var overclock: Variant = root.get("overclock", {})
	if typeof(overclock) != TYPE_DICTIONARY:
		errors.append("%s overclock: expected dictionary" % path)
		return
	if not _positive_int_value(overclock.get("duration_minutes"), path + ".overclock.duration_minutes"):
		return
	var bonuses: Variant = overclock.get("bonuses", {})
	if typeof(bonuses) != TYPE_DICTIONARY or bonuses.is_empty():
		errors.append("%s overclock.bonuses: expected non-empty dictionary" % path)
		return
	for bonus_key: Variant in bonuses.keys():
		if not _positive_number(bonuses[bonus_key], "%s overclock.bonuses.%s" % [path, bonus_key]):
			return
	var clash: Variant = root.get("clash", {})
	if typeof(clash) != TYPE_DICTIONARY or not _non_negative_number(clash.get("load_bonus"), path + ".clash.load_bonus"):
		errors.append("%s clash.load_bonus: expected finite non-negative number" % path)
		return
	for fee_key: String in ["install_fee", "removal_fee"]:
		var fees: Variant = root.get(fee_key, {})
		if typeof(fees) != TYPE_DICTIONARY:
			errors.append("%s %s: expected dictionary" % [path, fee_key])
			return
		for quality: Variant in ITEM_QUALITIES:
			if not _non_negative_int_value(fees.get(quality), "%s %s.%s" % [path, fee_key, quality]):
				return
	_neural_config = root.duplicate(true)


func _load_clinics(path: String) -> void:
	var root: Dictionary = _read_root(path, "clinics")
	if root.is_empty() or not _check_schema(root, path):
		return
	for root_key: Variant in root.keys():
		if str(root_key) not in ["schema_version", "clinics"]:
			errors.append("unknown root field '%s': %s" % [root_key, path])
	var definitions: Variant = root.get("clinics", [])
	if typeof(definitions) != TYPE_ARRAY or definitions.is_empty():
		errors.append("%s clinics: expected non-empty array" % path)
		return
	for index: int in range(definitions.size()):
		var value: Variant = definitions[index]
		if typeof(value) != TYPE_DICTIONARY:
			errors.append("%s clinics[%d]: expected dictionary" % [path, index])
			continue
		var definition: Dictionary = value
		for field: Variant in definition.keys():
			if str(field) not in ["clinic_id", "label_key", "description_key", "tags", "price_multiplier", "services"]:
				errors.append("%s clinics[%d].%s: unknown field" % [path, index, field])
		var clinic_id: String = str(definition.get("clinic_id", ""))
		if clinic_id.is_empty():
			errors.append("%s clinics[%d].clinic_id: required" % [path, index])
			continue
		if _clinics.has(clinic_id):
			errors.append("%s clinic_id '%s': duplicate" % [path, clinic_id])
			continue
		definition["tags"] = _string_list(definition.get("tags", []))
		if not _positive_number(definition.get("price_multiplier"), "%s %s.price_multiplier" % [path, clinic_id]):
			continue
		var services: Variant = definition.get("services", [])
		if typeof(services) != TYPE_ARRAY or services.is_empty():
			errors.append("%s %s.services: expected non-empty array" % [path, clinic_id])
			continue
		definition["services"] = _string_list(services)
		if not definition.has("label_key"):
			errors.append("%s %s.label_key: required" % [path, clinic_id])
			continue
		_clinics[clinic_id] = definition.duplicate(true)


func _load_treatments(path: String) -> void:
	var root: Dictionary = _read_root(path, "treatments")
	if root.is_empty() or not _check_schema(root, path):
		return
	for root_key: Variant in root.keys():
		if str(root_key) not in ["schema_version", "treatments"]:
			errors.append("unknown root field '%s': %s" % [root_key, path])
	var definitions: Variant = root.get("treatments", [])
	if typeof(definitions) != TYPE_ARRAY or definitions.is_empty():
		errors.append("%s treatments: expected non-empty array" % path)
		return
	for index: int in range(definitions.size()):
		var value: Variant = definitions[index]
		if typeof(value) != TYPE_DICTIONARY:
			errors.append("%s treatments[%d]: expected dictionary" % [path, index])
			continue
		var definition: Dictionary = value
		for field: Variant in definition.keys():
			if str(field) not in ["treatment_id", "label_key", "description_key", "kind", "clinic_required", "clinics", "credits_cost", "material_costs", "item_costs", "stress_delta", "degradation_delta", "degradation_floor", "tags"]:
				errors.append("%s treatments[%d].%s: unknown field" % [path, index, field])
		var treatment_id: String = str(definition.get("treatment_id", ""))
		if treatment_id.is_empty():
			errors.append("%s treatments[%d].treatment_id: required" % [path, index])
			continue
		if _treatments.has(treatment_id):
			errors.append("%s treatment_id '%s': duplicate" % [path, treatment_id])
			continue
		if str(definition.get("kind", "")) not in ["medication", "therapy", "reset", "experimental"]:
			errors.append("%s %s.kind: unknown kind" % [path, treatment_id])
			continue
		if typeof(definition.get("clinic_required", false)) != TYPE_BOOL:
			errors.append("%s %s.clinic_required: expected boolean" % [path, treatment_id])
			continue
		definition["clinics"] = _string_list(definition.get("clinics", []))
		if not _non_negative_int_value(definition.get("credits_cost"), "%s %s.credits_cost" % [path, treatment_id]):
			continue
		var material_costs: Variant = definition.get("material_costs", {})
		if typeof(material_costs) != TYPE_DICTIONARY:
			errors.append("%s %s.material_costs: expected dictionary" % [path, treatment_id])
			continue
		if not material_costs.is_empty() and not _material_map(material_costs, "%s %s.material_costs" % [path, treatment_id], path):
			continue
		var item_costs: Variant = definition.get("item_costs", {})
		if typeof(item_costs) != TYPE_DICTIONARY:
			errors.append("%s %s.item_costs: expected dictionary" % [path, treatment_id])
			continue
		var items_before: int = errors.size()
		for item_id: Variant in item_costs.keys():
			if definition_kind(str(item_id)) != "item":
				errors.append("%s %s.item_costs: unknown item '%s'" % [path, treatment_id, item_id])
			elif not _positive_int_value(item_costs[item_id], "%s %s.item_costs.%s" % [path, treatment_id, item_id]):
				continue
		if errors.size() != items_before:
			continue
		if typeof(definition.get("stress_delta")) not in [TYPE_INT, TYPE_FLOAT] or not is_finite(float(definition.get("stress_delta", 0.0))):
			errors.append("%s %s.stress_delta: expected finite number" % [path, treatment_id])
			continue
		if typeof(definition.get("degradation_delta")) not in [TYPE_INT, TYPE_FLOAT] or not is_finite(float(definition.get("degradation_delta", 0.0))):
			errors.append("%s %s.degradation_delta: expected finite number" % [path, treatment_id])
			continue
		var floor_value: Variant = definition.get("degradation_floor", -1)
		if typeof(floor_value) not in [TYPE_INT, TYPE_FLOAT] or int(floor_value) < -1 or int(floor_value) > 100:
			errors.append("%s %s.degradation_floor: expected -1 or 0-100" % [path, treatment_id])
			continue
		definition["tags"] = _string_list(definition.get("tags", []))
		if not definition.has("label_key"):
			errors.append("%s %s.label_key: required" % [path, treatment_id])
			continue
		_treatments[treatment_id] = definition.duplicate(true)


func _load_transitions(path: String) -> void:
	var root: Dictionary = _read_root(path, "transitions")
	if root.is_empty() or not _check_schema(root, path):
		return
	for root_key: Variant in root.keys():
		if str(root_key) not in ["schema_version", "transitions"]:
			errors.append("unknown root field '%s': %s" % [root_key, path])
	var definitions: Variant = root.get("transitions", [])
	if typeof(definitions) != TYPE_ARRAY or definitions.is_empty():
		errors.append("%s transitions: expected non-empty array" % path)
		return
	for index: int in range(definitions.size()):
		var value: Variant = definitions[index]
		if typeof(value) != TYPE_DICTIONARY:
			errors.append("%s transitions[%d]: expected dictionary" % [path, index])
			continue
		var definition: Dictionary = value
		for field: Variant in definition.keys():
			if str(field) not in ["transition_id", "file", "trigger", "label_key"]:
				errors.append("%s transitions[%d].%s: unknown field" % [path, index, field])
		var transition_id: String = str(definition.get("transition_id", ""))
		if transition_id.is_empty():
			errors.append("%s transitions[%d].transition_id: required" % [path, index])
			continue
		if _transitions.has(transition_id):
			errors.append("%s transition_id '%s': duplicate" % [path, transition_id])
			continue
		var file_path: String = str(definition.get("file", ""))
		if not file_path.begins_with("res://assets/transitions/") or not file_path.ends_with(".png"):
			errors.append("%s %s.file: must live under res://assets/transitions/" % [path, transition_id])
			continue
		if not ResourceLoader.exists(file_path):
			errors.append("%s %s.file '%s': missing file" % [path, transition_id, file_path])
			continue
		var trigger: String = str(definition.get("trigger", ""))
		if not _valid_trigger(trigger):
			errors.append("%s %s.trigger '%s': unknown trigger" % [path, transition_id, trigger])
			continue
		if not definition.has("label_key"):
			errors.append("%s %s.label_key: required" % [path, transition_id])
			continue
		_transitions[transition_id] = definition.duplicate(true)


func _valid_trigger(trigger: String) -> bool:
	if trigger == "gallery":
		return true
	if trigger in ["detection_alert", "combat_victory", "combat_defeat", "boss_arrival", "overclock_started"]:
		return true
	var parts: PackedStringArray = trigger.split(":", true, 1)
	if parts.size() != 2 or parts[1].is_empty():
		return false
	return parts[0] in ["map_entry", "nids"]


func _validate_neural_refs() -> void:
	for cyberware_id: Variant in _cyberware.keys():
		for other_id: Variant in _cyberware[cyberware_id].get("incompatible_with", []):
			if not _cyberware.has(str(other_id)):
				errors.append("cyberware '%s'.incompatible_with '%s': unknown cyberware" % [cyberware_id, other_id])
	for clinic_id: Variant in _clinics.keys():
		for service_id: Variant in _clinics[clinic_id].get("services", []):
			if str(service_id) != "all" and not _treatments.has(str(service_id)):
				errors.append("clinic '%s'.services '%s': unknown treatment" % [clinic_id, service_id])
	for treatment_id: Variant in _treatments.keys():
		for clinic_id: Variant in _treatments[treatment_id].get("clinics", []):
			if not _clinics.has(str(clinic_id)):
				errors.append("treatment '%s'.clinics '%s': unknown clinic" % [treatment_id, clinic_id])


func _load_stealth(path: String) -> void:
	var root: Dictionary = _read_root(path, "stealth")
	if root.is_empty() or not _check_schema(root, path):
		return
	for root_key: Variant in root.keys():
		if str(root_key) not in ["schema_version", "stances", "base_speed", "detection", "cover", "takedown"]:
			errors.append("unknown root field '%s': %s" % [root_key, path])
	var stances: Variant = root.get("stances", {})
	if typeof(stances) != TYPE_DICTIONARY:
		errors.append("%s stances: expected dictionary" % path)
		return
	for stance_id: Variant in ["move", "sprint", "crouch"]:
		var stance: Variant = stances.get(stance_id, {})
		if typeof(stance) != TYPE_DICTIONARY:
			errors.append("%s stances.%s: expected dictionary" % [path, stance_id])
			return
		for field: Variant in stance.keys():
			if str(field) not in ["speed_mult", "noise", "visibility_mult"]:
				errors.append("%s stances.%s.%s: unknown field" % [path, stance_id, field])
		for field: String in ["speed_mult", "visibility_mult"]:
			if not _positive_number(stance.get(field), "%s stances.%s.%s" % [path, stance_id, field]):
				return
		if not _non_negative_number(stance.get("noise"), "%s stances.%s.noise" % [path, stance_id]):
			return
	if not _positive_number(root.get("base_speed"), path + ".base_speed"):
		return
	var detection: Variant = root.get("detection", {})
	if typeof(detection) != TYPE_DICTIONARY:
		errors.append("%s detection: expected dictionary" % path)
		return
	for field: Variant in detection.keys():
		if str(field) not in ["rate_per_second", "decay_per_second", "suspicious_at", "alert_at", "witness_radius"]:
			errors.append("%s detection.%s: unknown field" % [path, field])
	for field: String in ["rate_per_second", "decay_per_second", "witness_radius"]:
		if not _non_negative_number(detection.get(field), "%s detection.%s" % [path, field]):
			return
	if not _positive_number(detection.get("suspicious_at"), path + ".detection.suspicious_at"):
		return
	if not _positive_number(detection.get("alert_at"), path + ".detection.alert_at"):
		return
	if float(detection["suspicious_at"]) >= float(detection["alert_at"]):
		errors.append("%s detection: suspicious_at must be below alert_at" % path)
		return
	var cover: Variant = root.get("cover", {})
	if typeof(cover) != TYPE_DICTIONARY or not _fraction_value(cover.get("visibility_mult")):
		errors.append("%s cover.visibility_mult: expected value from 0 to 1" % path)
		return
	var takedown: Variant = root.get("takedown", {})
	if typeof(takedown) != TYPE_DICTIONARY:
		errors.append("%s takedown: expected dictionary" % path)
		return
	if not _positive_number(takedown.get("range"), path + ".takedown.range"):
		return
	if typeof(takedown.get("requires_unaware", true)) != TYPE_BOOL:
		errors.append("%s takedown.requires_unaware: expected boolean" % path)
		return
	if not _non_negative_number(takedown.get("xp_reward_mult"), path + ".takedown.xp_reward_mult"):
		return
	_stealth_config = root.duplicate(true)


func _load_npcs(path: String) -> void:
	var root: Dictionary = _read_root(path, "npcs")
	if root.is_empty() or not _check_schema(root, path):
		return
	for root_key: Variant in root.keys():
		if str(root_key) not in ["schema_version", "npcs"]:
			errors.append("unknown root field '%s': %s" % [root_key, path])
	var definitions: Variant = root.get("npcs", [])
	if typeof(definitions) != TYPE_ARRAY or definitions.is_empty():
		errors.append("%s npcs: expected non-empty array" % path)
		return
	for index: int in range(definitions.size()):
		var value: Variant = definitions[index]
		if typeof(value) != TYPE_DICTIONARY:
			errors.append("%s npcs[%d]: expected dictionary" % [path, index])
			continue
		var definition: Dictionary = value
		for field: Variant in definition.keys():
			if str(field) not in ["npc_id", "label_key", "kind", "patrol", "speed", "vision_range", "vision_half_angle", "perception", "takedown_xp"]:
				errors.append("%s npcs[%d].%s: unknown field" % [path, index, field])
		var npc_id: String = str(definition.get("npc_id", ""))
		if npc_id.is_empty():
			errors.append("%s npcs[%d].npc_id: required" % [path, index])
			continue
		if _npcs.has(npc_id):
			errors.append("%s npc_id '%s': duplicate" % [path, npc_id])
			continue
		if str(definition.get("kind", "")) not in ["guard", "civilian"]:
			errors.append("%s %s.kind: unknown kind" % [path, npc_id])
			continue
		var patrol: Variant = definition.get("patrol", [])
		if typeof(patrol) != TYPE_ARRAY:
			errors.append("%s %s.patrol: expected array" % [path, npc_id])
			continue
		for waypoint: Variant in patrol:
			if typeof(waypoint) != TYPE_DICTIONARY or not _finite_point(waypoint):
				errors.append("%s %s.patrol: waypoints need finite x and y" % [path, npc_id])
				continue
		if not _positive_number(definition.get("speed"), "%s %s.speed" % [path, npc_id]):
			continue
		if not _positive_number(definition.get("vision_range"), "%s %s.vision_range" % [path, npc_id]):
			continue
		var half_angle: Variant = definition.get("vision_half_angle", -1.0)
		if typeof(half_angle) not in [TYPE_INT, TYPE_FLOAT] or float(half_angle) < 0.0 or float(half_angle) > 90.0:
			errors.append("%s %s.vision_half_angle: expected 0-90" % [path, npc_id])
			continue
		if not _non_negative_number(definition.get("perception"), "%s %s.perception" % [path, npc_id]):
			continue
		if not _non_negative_int_value(definition.get("takedown_xp"), "%s %s.takedown_xp" % [path, npc_id]):
			continue
		if not definition.has("label_key"):
			errors.append("%s %s.label_key: required" % [path, npc_id])
			continue
		_npcs[npc_id] = definition.duplicate(true)


func _load_local_maps(path: String) -> void:
	var root: Dictionary = _read_root(path, "maps")
	if root.is_empty() or not _check_schema(root, path):
		return
	for root_key: Variant in root.keys():
		if str(root_key) not in ["schema_version", "maps"]:
			errors.append("unknown root field '%s': %s" % [root_key, path])
	var definitions: Variant = root.get("maps", [])
	if typeof(definitions) != TYPE_ARRAY or definitions.is_empty():
		errors.append("%s maps: expected non-empty array" % path)
		return
	for index: int in range(definitions.size()):
		var value: Variant = definitions[index]
		if typeof(value) != TYPE_DICTIONARY:
			errors.append("%s maps[%d]: expected dictionary" % [path, index])
			continue
		var definition: Dictionary = value
		for field: Variant in definition.keys():
			if str(field) not in ["map_id", "label_key", "background", "bounds", "walkable", "obstacles", "parallax_drift", "spawn", "doors", "terminals", "cover", "npc_spawns", "entry_transition"]:
				errors.append("%s maps[%d].%s: unknown field" % [path, index, field])
		var map_id: String = str(definition.get("map_id", ""))
		if map_id.is_empty():
			errors.append("%s maps[%d].map_id: required" % [path, index])
			continue
		if _local_maps.has(map_id):
			errors.append("%s map_id '%s': duplicate" % [path, map_id])
			continue
		if not definition.has("label_key"):
			errors.append("%s %s.label_key: required" % [path, map_id])
			continue
		var background: String = str(definition.get("background", ""))
		var supported_background_root: bool = background.begins_with("res://assets/transitions/") or background.begins_with("res://assets/locations/")
		if not supported_background_root or not ResourceLoader.exists(background):
			errors.append("%s %s.background '%s': missing file" % [path, map_id, background])
			continue
		var bounds: Variant = definition.get("bounds", {})
		if typeof(bounds) != TYPE_DICTIONARY or not _positive_number(bounds.get("width"), "%s %s.bounds.width" % [path, map_id]):
			errors.append("%s %s.bounds: expected positive width and height" % [path, map_id])
			continue
		if not _positive_number(bounds.get("height"), "%s %s.bounds.height" % [path, map_id]):
			continue
		var width: float = float(bounds["width"])
		var height: float = float(bounds["height"])
		var walkable: Variant = definition.get("walkable", [])
		if typeof(walkable) != TYPE_ARRAY or walkable.size() < 3:
			errors.append("%s %s.walkable: expected polygon of three or more points" % [path, map_id])
			continue
		var polygon_ok: bool = true
		for point: Variant in walkable:
			if typeof(point) != TYPE_ARRAY or point.size() != 2 or not _finite_coord(point[0]) or not _finite_coord(point[1]):
				errors.append("%s %s.walkable: points need finite x and y" % [path, map_id])
				polygon_ok = false
				break
			if float(point[0]) < 0.0 or float(point[0]) > width or float(point[1]) < 0.0 or float(point[1]) > height:
				errors.append("%s %s.walkable: point outside bounds" % [path, map_id])
				polygon_ok = false
				break
		if not polygon_ok:
			continue
		var obstacles: Variant = definition.get("obstacles", [])
		if typeof(obstacles) != TYPE_ARRAY:
			errors.append("%s %s.obstacles: expected array" % [path, map_id])
			continue
		var obstacles_ok: bool = true
		for obstacle: Variant in obstacles:
			if typeof(obstacle) != TYPE_DICTIONARY or str(obstacle.get("shape", "")) != "circle":
				errors.append("%s %s.obstacles: only circle obstacles are supported" % [path, map_id])
				obstacles_ok = false
				break
			if not _finite_point(obstacle) or not _positive_number(obstacle.get("radius"), "%s %s.obstacles.radius" % [path, map_id]):
				errors.append("%s %s.obstacles: circle needs finite x, y and positive radius" % [path, map_id])
				obstacles_ok = false
				break
			if float(obstacle["x"]) < 0.0 or float(obstacle["x"]) > width or float(obstacle["y"]) < 0.0 or float(obstacle["y"]) > height:
				errors.append("%s %s.obstacles: circle outside bounds" % [path, map_id])
				obstacles_ok = false
				break
		if not obstacles_ok:
			continue
		var drift: Variant = definition.get("parallax_drift", {})
		if typeof(drift) != TYPE_DICTIONARY or not _non_negative_number(drift.get("speed"), "%s %s.parallax_drift.speed" % [path, map_id]):
			errors.append("%s %s.parallax_drift: expected speed and zoom" % [path, map_id])
			continue
		if not _positive_number(drift.get("zoom"), "%s %s.parallax_drift.zoom" % [path, map_id]):
			continue
		if not _finite_point(definition.get("spawn", {})):
			errors.append("%s %s.spawn: expected finite x and y" % [path, map_id])
			continue
		if not _validate_doors(definition.get("doors", []), path, map_id, width, height):
			continue
		if not _validate_terminals(definition.get("terminals", []), path, map_id, width, height):
			continue
		var cover: Variant = definition.get("cover", [])
		if typeof(cover) != TYPE_ARRAY:
			errors.append("%s %s.cover: expected array" % [path, map_id])
			continue
		var cover_ok: bool = true
		for spot: Variant in cover:
			if typeof(spot) != TYPE_DICTIONARY or not _finite_point(spot) or not _positive_number(spot.get("radius"), "%s %s.cover.radius" % [path, map_id]):
				errors.append("%s %s.cover: spots need finite x, y and positive radius" % [path, map_id])
				cover_ok = false
				break
		if not cover_ok:
			continue
		var spawns: Variant = definition.get("npc_spawns", [])
		if typeof(spawns) != TYPE_ARRAY or spawns.is_empty():
			errors.append("%s %s.npc_spawns: expected non-empty array" % [path, map_id])
			continue
		var spawns_ok: bool = true
		for spawn: Variant in spawns:
			if typeof(spawn) != TYPE_DICTIONARY or not _npcs.has(str(spawn.get("npc_id", ""))):
				errors.append("%s %s.npc_spawns: unknown npc" % [path, map_id])
				spawns_ok = false
				break
			if not _finite_point(spawn):
				errors.append("%s %s.npc_spawns: spawn needs finite x and y" % [path, map_id])
				spawns_ok = false
				break
		if not spawns_ok:
			continue
		var entry_transition: String = str(definition.get("entry_transition", ""))
		var transition: Dictionary = _transitions.get(entry_transition, {})
		if transition.is_empty() or str(transition.get("trigger", "")) != "map_entry:" + map_id:
			errors.append("%s %s.entry_transition '%s': must resolve map_entry trigger" % [path, map_id, entry_transition])
			continue
		_local_maps[map_id] = definition.duplicate(true)


func _validate_doors(value: Variant, path: String, map_id: String, width: float, height: float) -> bool:
	if typeof(value) != TYPE_ARRAY:
		errors.append("%s %s.doors: expected array" % [path, map_id])
		return false
	var seen: Dictionary = {}
	for door_index: int in range(value.size()):
		var door: Variant = value[door_index]
		var owner: String = "%s %s.doors[%d]" % [path, map_id, door_index]
		if typeof(door) != TYPE_DICTIONARY:
			errors.append(owner + ": expected dictionary")
			return false
		for field: Variant in door.keys():
			if str(field) not in ["door_id", "label_key", "x", "y", "locked", "key_item_id", "target_map", "interact_range"]:
				errors.append(owner + ".%s: unknown field" % field)
		var door_id: String = str(door.get("door_id", ""))
		if door_id.is_empty() or seen.has(door_id):
			errors.append(owner + ".door_id: required and unique")
			return false
		seen[door_id] = true
		if not _finite_point(door) or float(door["x"]) < 0.0 or float(door["x"]) > width or float(door["y"]) < 0.0 or float(door["y"]) > height:
			errors.append(owner + ": position outside bounds")
			return false
		if typeof(door.get("locked", false)) != TYPE_BOOL:
			errors.append(owner + ".locked: expected boolean")
			return false
		var key_item_id: String = str(door.get("key_item_id", ""))
		if not key_item_id.is_empty() and definition_kind(key_item_id).is_empty():
			errors.append(owner + ".key_item_id '%s': unknown definition" % key_item_id)
			return false
		var target_map: String = str(door.get("target_map", ""))
		if not target_map.is_empty() and not _local_maps.has(target_map):
			errors.append(owner + ".target_map '%s': unknown map" % target_map)
			return false
		if not _positive_number(door.get("interact_range"), owner + ".interact_range"):
			return false
		if not door.has("label_key"):
			errors.append(owner + ".label_key: required")
			return false
	return true


func _validate_terminals(value: Variant, path: String, map_id: String, width: float, height: float) -> bool:
	if typeof(value) != TYPE_ARRAY:
		errors.append("%s %s.terminals: expected array" % [path, map_id])
		return false
	var seen: Dictionary = {}
	for terminal_index: int in range(value.size()):
		var terminal: Variant = value[terminal_index]
		var owner: String = "%s %s.terminals[%d]" % [path, map_id, terminal_index]
		if typeof(terminal) != TYPE_DICTIONARY:
			errors.append(owner + ": expected dictionary")
			return false
		for field: Variant in terminal.keys():
			if str(field) not in ["terminal_id", "label_key", "x", "y", "loot_table_id", "interact_range", "quickhack"]:
				errors.append(owner + ".%s: unknown field" % field)
		var terminal_id: String = str(terminal.get("terminal_id", ""))
		if terminal_id.is_empty() or seen.has(terminal_id):
			errors.append(owner + ".terminal_id: required and unique")
			return false
		seen[terminal_id] = true
		if not _finite_point(terminal) or float(terminal["x"]) < 0.0 or float(terminal["x"]) > width or float(terminal["y"]) < 0.0 or float(terminal["y"]) > height:
			errors.append(owner + ": position outside bounds")
			return false
		if not _loot_tables.has(str(terminal.get("loot_table_id", ""))):
			errors.append(owner + ".loot_table_id '%s': unknown table" % terminal.get("loot_table_id", ""))
			return false
		if not _positive_number(terminal.get("interact_range"), owner + ".interact_range"):
			return false
		if typeof(terminal.get("quickhack", false)) != TYPE_BOOL:
			errors.append(owner + ".quickhack: expected boolean")
			return false
		if not terminal.has("label_key"):
			errors.append(owner + ".label_key: required")
			return false
	return true


func _finite_point(value: Variant) -> bool:
	if typeof(value) != TYPE_DICTIONARY:
		return false
	return _finite_coord(value.get("x")) and _finite_coord(value.get("y"))


func _finite_coord(value: Variant) -> bool:
	return typeof(value) in [TYPE_INT, TYPE_FLOAT] and is_finite(float(value))


func _load_locations(path: String) -> void:
	var root: Dictionary = _read_root(path, "locations")
	if root.is_empty() or not _check_schema(root, path):
		return
	for root_key: Variant in root.keys():
		if str(root_key) not in ["schema_version", "global_image", "default_location", "sectors", "locations"]:
			errors.append("unknown root field '%s': %s" % [root_key, path])
	var global_image: String = str(root.get("global_image", ""))
	if not global_image.begins_with("res://assets/maps/") or not ResourceLoader.exists(global_image):
		errors.append("%s global_image '%s': missing file" % [path, global_image])
		return
	_global_map_image = global_image
	var sectors: Variant = root.get("sectors", [])
	if typeof(sectors) != TYPE_ARRAY or sectors.is_empty():
		errors.append("%s sectors: expected non-empty array" % path)
		return
	for sector_index: int in range(sectors.size()):
		var sector: Variant = sectors[sector_index]
		if typeof(sector) != TYPE_DICTIONARY:
			errors.append("%s sectors[%d]: expected dictionary" % [path, sector_index])
			continue
		for field: Variant in sector.keys():
			if str(field) not in ["sector_id", "label_key", "image", "global_anchor", "global_bounds"]:
				errors.append("%s sectors[%d].%s: unknown field" % [path, sector_index, field])
		var sector_id: String = str(sector.get("sector_id", ""))
		if sector_id.is_empty() or _sectors.has(sector_id):
			errors.append("%s sectors[%d].sector_id: required and unique" % [path, sector_index])
			continue
		var image: String = str(sector.get("image", ""))
		if not image.begins_with("res://assets/maps/") or not ResourceLoader.exists(image):
			errors.append("%s %s.image '%s': missing file" % [path, sector_id, image])
			continue
		if not sector.has("label_key"):
			errors.append("%s %s.label_key: required" % [path, sector_id])
			continue
		_sectors[sector_id] = Dictionary(sector).duplicate(true)
	var definitions: Variant = root.get("locations", [])
	if typeof(definitions) != TYPE_ARRAY or definitions.is_empty():
		errors.append("%s locations: expected non-empty array" % path)
		return
	for index: int in range(definitions.size()):
		var value: Variant = definitions[index]
		if typeof(value) != TYPE_DICTIONARY:
			errors.append("%s locations[%d]: expected dictionary" % [path, index])
			continue
		var definition: Dictionary = value
		for field: Variant in definition.keys():
			if str(field) not in ["location_id", "label_key", "sector_id", "x", "y", "type", "hours", "discovered_from_start", "hidden", "discovery", "tags", "clinic_id", "node_icon", "image", "road_node", "entry_transition"]:
				errors.append("%s locations[%d].%s: unknown field" % [path, index, field])
		var location_id: String = str(definition.get("location_id", ""))
		if location_id.is_empty() or _locations.has(location_id):
			errors.append("%s locations[%d].location_id: required and unique" % [path, index])
			continue
		if not _sectors.has(str(definition.get("sector_id", ""))):
			errors.append("%s %s.sector_id '%s': unknown sector" % [path, location_id, definition.get("sector_id", "")])
			continue
		for coord: String in ["x", "y"]:
			if typeof(definition.get(coord)) not in [TYPE_INT, TYPE_FLOAT] or float(definition[coord]) < 0.0 or float(definition[coord]) > 100.0:
				errors.append("%s %s.%s: expected 0-100 coordinate" % [path, location_id, coord])
				continue
		if str(definition.get("type", "")) not in ["market", "clinic", "gate", "intel", "transport", "property", "mission"]:
			errors.append("%s %s.type: unknown type" % [path, location_id])
			continue
		var hours: Variant = definition.get("hours", {})
		if typeof(hours) != TYPE_DICTIONARY:
			errors.append("%s %s.hours: expected dictionary" % [path, location_id])
			continue
		var open_hour: Variant = hours.get("open", -1)
		var close_hour: Variant = hours.get("close", -1)
		if typeof(open_hour) not in [TYPE_INT, TYPE_FLOAT] or int(open_hour) < 0 or int(open_hour) > 23:
			errors.append("%s %s.hours.open: expected 0-23" % [path, location_id])
			continue
		if typeof(close_hour) not in [TYPE_INT, TYPE_FLOAT] or int(close_hour) < 1 or int(close_hour) > 24:
			errors.append("%s %s.hours.close: expected 1-24" % [path, location_id])
			continue
		if int(open_hour) != 0 and int(close_hour) != 24 and int(open_hour) >= int(close_hour):
			errors.append("%s %s.hours: open must precede close" % [path, location_id])
			continue
		if typeof(definition.get("discovered_from_start", false)) != TYPE_BOOL:
			errors.append("%s %s.discovered_from_start: expected boolean" % [path, location_id])
			continue
		if typeof(definition.get("hidden", false)) != TYPE_BOOL:
			errors.append("%s %s.hidden: expected boolean" % [path, location_id])
			continue
		var discovery: Variant = definition.get("discovery", {})
		if typeof(discovery) != TYPE_DICTIONARY or str(discovery.get("method", "")) not in ["visit", "intel"]:
			errors.append("%s %s.discovery.method: expected visit or intel" % [path, location_id])
			continue
		var clinic_id: String = str(definition.get("clinic_id", ""))
		if not clinic_id.is_empty() and not _clinics.has(clinic_id):
			errors.append("%s %s.clinic_id '%s': unknown clinic" % [path, location_id, clinic_id])
			continue
		var node_icon: String = str(definition.get("node_icon", ""))
		if node_icon.is_empty():
			errors.append("%s %s.node_icon: required" % [path, location_id])
			continue
		var node_icon_path: String = IconRegistry.path_for(node_icon, "map")
		if node_icon_path.is_empty() or not ResourceLoader.exists(node_icon_path):
			errors.append("%s %s.node_icon '%s': missing map icon" % [path, location_id, node_icon])
			continue
		var location_image: String = str(definition.get("image", ""))
		if location_image.is_empty() or not location_image.begins_with("res://assets/locations/") or not ResourceLoader.exists(location_image):
			errors.append("%s %s.image '%s': missing file" % [path, location_id, location_image])
			continue
		var media: Dictionary = _build_location_media(location_id, location_image)
		var media_is_valid: bool = true
		for media_id: String in ["primary", "approach", "focus", "contact"]:
			var media_path: String = str(media.get(media_id, ""))
			if media_path.is_empty() or not ResourceLoader.exists(media_path):
				errors.append("%s %s.media.%s '%s': missing file" % [path, location_id, media_id, media_path])
				media_is_valid = false
		if not media_is_valid:
			continue
		definition["media"] = media
		if str(definition.get("road_node", "")).is_empty():
			errors.append("%s %s.road_node: required" % [path, location_id])
			continue
		definition["tags"] = _string_list(definition.get("tags", []))
		if not definition.has("label_key"):
			errors.append("%s %s.label_key: required" % [path, location_id])
			continue
		_locations[location_id] = definition.duplicate(true)
	_default_location = str(root.get("default_location", ""))
	if not _locations.has(_default_location):
		errors.append("%s default_location '%s': unknown location" % [path, _default_location])
		return


func _build_location_media(location_id: String, primary_image: String) -> Dictionary:
	return {
		"primary": primary_image,
		"approach": "%s/%s_approach.png" % [LOCATION_EXPLORATION_ROOT, location_id],
		"focus": "%s/%s_focus.png" % [LOCATION_EXPLORATION_ROOT, location_id],
		"contact": "%s/%s.png" % [LOCATION_CONTACT_ROOT, location_id],
		"next": {"primary": "approach", "approach": "focus"},
		"previous": {"focus": "approach", "approach": "primary"},
	}


func _load_map_routes(path: String) -> void:
	var root: Dictionary = _read_root(path, "routes")
	if root.is_empty() or not _check_schema(root, path):
		return
	for root_key: Variant in root.keys():
		if str(root_key) not in ["schema_version", "sectors", "portals", "metro_lines"]:
			errors.append("unknown root field '%s': %s" % [root_key, path])
	var sectors: Variant = root.get("sectors", [])
	if typeof(sectors) != TYPE_ARRAY or sectors.is_empty():
		errors.append("%s sectors: expected non-empty array" % path)
		return
	for sector_value: Variant in sectors:
		if typeof(sector_value) != TYPE_DICTIONARY:
			errors.append("%s sectors: expected dictionary" % path)
			continue
		var sector: Dictionary = sector_value
		var sector_id: String = str(sector.get("sector_id", ""))
		if sector_id.is_empty() or _route_graphs.has(sector_id) or not _sectors.has(sector_id):
			errors.append("%s route sector '%s': required, unique and registered" % [path, sector_id])
			continue
		var nodes: Variant = sector.get("nodes", [])
		var edges: Variant = sector.get("edges", [])
		if typeof(nodes) != TYPE_ARRAY or typeof(edges) != TYPE_ARRAY:
			errors.append("%s %s: nodes and edges must be arrays" % [path, sector_id])
			continue
		var node_ids: Dictionary = {}
		var valid_nodes: Array = []
		for node_value: Variant in nodes:
			if typeof(node_value) != TYPE_DICTIONARY:
				continue
			var node: Dictionary = node_value
			var node_id: String = str(node.get("node_id", ""))
			if node_id.is_empty() or node_ids.has(node_id):
				errors.append("%s %s node id invalid or duplicated" % [path, sector_id])
				continue
			if not _finite_coord(node.get("x")) or not _finite_coord(node.get("y")) or float(node.get("x")) < 0.0 or float(node.get("x")) > 100.0 or float(node.get("y")) < 0.0 or float(node.get("y")) > 100.0:
				errors.append("%s %s.%s: coordinates must be 0-100" % [path, sector_id, node_id])
				continue
			node_ids[node_id] = true
			valid_nodes.append(node.duplicate(true))
		var valid_edges: Array = []
		for edge_value: Variant in edges:
			if typeof(edge_value) != TYPE_DICTIONARY:
				continue
			var edge: Dictionary = edge_value
			var from_id: String = str(edge.get("from", ""))
			var to_id: String = str(edge.get("to", ""))
			var points: Variant = edge.get("points", [])
			if from_id.is_empty() or to_id.is_empty() or not node_ids.has(from_id) or not node_ids.has(to_id) or typeof(points) != TYPE_ARRAY or points.size() < 2 or not _positive_number(edge.get("distance"), "%s %s edge distance" % [path, sector_id]):
				errors.append("%s %s edge is invalid" % [path, sector_id])
				continue
			edge["modes"] = _string_list(edge.get("modes", []))
			valid_edges.append(edge.duplicate(true))
		_route_graphs[sector_id] = {"sector_id": sector_id, "nodes": valid_nodes, "edges": valid_edges}
	var portals: Variant = root.get("portals", [])
	if typeof(portals) != TYPE_ARRAY:
		errors.append("%s portals: expected array" % path)
		return
	for portal_value: Variant in portals:
		if typeof(portal_value) != TYPE_DICTIONARY:
			continue
		var portal: Dictionary = portal_value
		var from_sector: String = str(portal.get("from_sector", ""))
		var to_sector: String = str(portal.get("to_sector", ""))
		var from_node: String = str(portal.get("from_node", ""))
		var to_node: String = str(portal.get("to_node", ""))
		if not _route_graphs.has(from_sector) or not _route_graphs.has(to_sector) or not _route_has_node(from_sector, from_node) or not _route_has_node(to_sector, to_node) or not _positive_number(portal.get("distance"), "%s portal distance" % path):
			errors.append("%s portal '%s' is invalid" % [path, portal.get("portal_id", "" )])
			continue
		portal["modes"] = _string_list(portal.get("modes", []))
		_route_portals.append(portal.duplicate(true))
	_load_metro_lines(root.get("metro_lines", []), path)
	_validate_metro_line_references(path)


func _load_metro_lines(value: Variant, path: String) -> void:
	if typeof(value) != TYPE_ARRAY or Array(value).is_empty():
		errors.append("%s metro_lines: expected non-empty array" % path)
		return
	var line_ids: Dictionary = {}
	for index: int in range(Array(value).size()):
		var line_value: Variant = Array(value)[index]
		if typeof(line_value) != TYPE_DICTIONARY:
			errors.append("%s metro_lines[%d]: expected dictionary" % [path, index])
			continue
		var line: Dictionary = line_value
		var error_count_before: int = errors.size()
		for field: Variant in line.keys():
			if str(field) not in ["line_id", "label", "color", "global_points", "global_stations", "portal_ids", "segments"]:
				errors.append("%s metro_lines[%d].%s: unknown field" % [path, index, field])
		var line_id: String = str(line.get("line_id", ""))
		if line_id.is_empty() or line_ids.has(line_id):
			errors.append("%s metro_lines[%d].line_id: required and unique" % [path, index])
			continue
		line_ids[line_id] = true
		if str(line.get("label", "")).is_empty():
			errors.append("%s metro_lines[%d].label: required" % [path, index])
		if not _valid_metro_color(str(line.get("color", ""))):
			errors.append("%s metro_lines[%d].color: expected #RRGGBB" % [path, index])
		if not _valid_normalized_polyline(line.get("global_points", [])):
			errors.append("%s metro_lines[%d].global_points: expected at least two normalized points" % [path, index])
		var station_ids: Dictionary = {}
		_validate_metro_stations(line.get("global_stations", []), "%s metro_lines[%d].global_stations" % [path, index], station_ids)
		var portal_ids: Array[String] = _string_list(line.get("portal_ids", []))
		if portal_ids.is_empty():
			errors.append("%s metro_lines[%d].portal_ids: expected non-empty array" % [path, index])
		var seen_portals: Dictionary = {}
		for portal_id: String in portal_ids:
			if portal_id.is_empty() or seen_portals.has(portal_id):
				errors.append("%s metro_lines[%d].portal_ids: ids must be unique and non-empty" % [path, index])
				continue
			seen_portals[portal_id] = true
			if not _metro_portal_matches_line(portal_id, line_id):
				errors.append("%s metro_lines[%d].portal_ids '%s': missing metro mode or metro_line '%s'" % [path, index, portal_id, line_id])
		var segments: Variant = line.get("segments", [])
		if typeof(segments) != TYPE_ARRAY or Array(segments).is_empty():
			errors.append("%s metro_lines[%d].segments: expected non-empty array" % [path, index])
		else:
			_validate_metro_segments(Array(segments), line_id, path, index, station_ids)
		if errors.size() == error_count_before:
			_metro_lines.append(line.duplicate(true))


func _validate_metro_segments(segments: Array, line_id: String, path: String, line_index: int, station_ids: Dictionary) -> void:
	var sectors_seen: Dictionary = {}
	for index: int in range(segments.size()):
		var segment_value: Variant = segments[index]
		if typeof(segment_value) != TYPE_DICTIONARY:
			errors.append("%s metro_lines[%d].segments[%d]: expected dictionary" % [path, line_index, index])
			continue
		var segment: Dictionary = segment_value
		for field: Variant in segment.keys():
			if str(field) not in ["sector_id", "road_ids", "points", "stations", "branches"]:
				errors.append("%s metro_lines[%d].segments[%d].%s: unknown field" % [path, line_index, index, field])
		var sector_id: String = str(segment.get("sector_id", ""))
		if sector_id.is_empty() or not _route_graphs.has(sector_id) or sectors_seen.has(sector_id):
			errors.append("%s metro_lines[%d].segments[%d].sector_id: expected unique registered sector" % [path, line_index, index])
			continue
		sectors_seen[sector_id] = true
		if not _valid_normalized_polyline(segment.get("points", [])):
			errors.append("%s metro_lines[%d].segments[%d].points: expected at least two normalized points" % [path, line_index, index])
		_validate_metro_stations(segment.get("stations", []), "%s metro_lines[%d].segments[%d].stations" % [path, line_index, index], station_ids)
		var road_ids: Array[String] = _string_list(segment.get("road_ids", []))
		if road_ids.is_empty():
			errors.append("%s metro_lines[%d].segments[%d].road_ids: expected non-empty array" % [path, line_index, index])
			continue
		var seen_roads: Dictionary = {}
		for road_id: String in road_ids:
			if road_id.is_empty() or seen_roads.has(road_id):
				errors.append("%s metro_lines[%d].segments[%d].road_ids: ids must be unique and non-empty" % [path, line_index, index])
				continue
			seen_roads[road_id] = true
			if not _metro_edge_matches_line(sector_id, road_id, line_id):
				errors.append("%s metro_lines[%d].segments[%d].road_ids '%s': missing metro mode or metro_line '%s'" % [path, line_index, index, road_id, line_id])
		_validate_metro_road_continuity(sector_id, road_ids, path, line_index, index)
		_validate_metro_branches(segment.get("branches", []), sector_id, line_id, path, line_index, index, station_ids)
	# A line serves its declared districts, not necessarily the whole city.


func _validate_metro_branches(value: Variant, sector_id: String, line_id: String, path: String, line_index: int, segment_index: int, station_ids: Dictionary) -> void:
	if typeof(value) != TYPE_ARRAY:
		errors.append("%s metro_lines[%d].segments[%d].branches: expected array" % [path, line_index, segment_index])
		return
	var branch_ids: Dictionary = {}
	for branch_index: int in range(Array(value).size()):
		var branch_value: Variant = Array(value)[branch_index]
		if typeof(branch_value) != TYPE_DICTIONARY:
			errors.append("%s metro_lines[%d].segments[%d].branches[%d]: expected dictionary" % [path, line_index, segment_index, branch_index])
			continue
		var branch: Dictionary = branch_value
		for field: Variant in branch.keys():
			if str(field) not in ["branch_id", "road_ids", "points", "stations"]:
				errors.append("%s metro_lines[%d].segments[%d].branches[%d].%s: unknown field" % [path, line_index, segment_index, branch_index, field])
		var branch_id: String = str(branch.get("branch_id", ""))
		if branch_id.is_empty() or branch_ids.has(branch_id):
			errors.append("%s metro_lines[%d].segments[%d].branches[%d].branch_id: required and unique" % [path, line_index, segment_index, branch_index])
			continue
		branch_ids[branch_id] = true
		if not _valid_normalized_polyline(branch.get("points", [])):
			errors.append("%s metro_lines[%d].segments[%d].branches[%d].points: expected at least two normalized points" % [path, line_index, segment_index, branch_index])
		_validate_metro_stations(branch.get("stations", []), "%s metro_lines[%d].segments[%d].branches[%d].stations" % [path, line_index, segment_index, branch_index], station_ids)
		var road_ids: Array[String] = _string_list(branch.get("road_ids", []))
		if road_ids.is_empty():
			errors.append("%s metro_lines[%d].segments[%d].branches[%d].road_ids: expected non-empty array" % [path, line_index, segment_index, branch_index])
			continue
		var seen_roads: Dictionary = {}
		for road_id: String in road_ids:
			if road_id.is_empty() or seen_roads.has(road_id):
				errors.append("%s metro_lines[%d].segments[%d].branches[%d].road_ids: ids must be unique and non-empty" % [path, line_index, segment_index, branch_index])
				continue
			seen_roads[road_id] = true
			if not _metro_edge_matches_line(sector_id, road_id, line_id):
				errors.append("%s metro_lines[%d].segments[%d].branches[%d].road_ids '%s': missing metro mode or metro_line '%s'" % [path, line_index, segment_index, branch_index, road_id, line_id])
		_validate_metro_road_continuity(sector_id, road_ids, path, line_index, segment_index)


func _validate_metro_stations(value: Variant, owner: String, station_ids: Dictionary) -> void:
	if typeof(value) != TYPE_ARRAY or Array(value).is_empty():
		errors.append(owner + ": expected non-empty array")
		return
	for index: int in range(Array(value).size()):
		var station_value: Variant = Array(value)[index]
		if typeof(station_value) != TYPE_DICTIONARY:
			errors.append("%s[%d]: expected dictionary" % [owner, index])
			continue
		var station: Dictionary = station_value
		for field: Variant in station.keys():
			if str(field) not in ["station_id", "label", "x", "y"]:
				errors.append("%s[%d].%s: unknown field" % [owner, index, field])
		var station_id: String = str(station.get("station_id", ""))
		if station_id.is_empty() or station_ids.has(station_id):
			errors.append("%s[%d].station_id: required and unique across the line" % [owner, index])
			continue
		station_ids[station_id] = true
		if str(station.get("label", "")).is_empty():
			errors.append("%s[%d].label: required" % [owner, index])
		if not _valid_normalized_coordinate(station.get("x")) or not _valid_normalized_coordinate(station.get("y")):
			errors.append("%s[%d]: x and y must be normalized 0-100" % [owner, index])


func _valid_normalized_polyline(value: Variant) -> bool:
	if typeof(value) != TYPE_ARRAY or Array(value).size() < 2:
		return false
	for point_value: Variant in Array(value):
		if typeof(point_value) != TYPE_ARRAY:
			return false
		var point: Array = point_value
		if point.size() < 2 or not _valid_normalized_coordinate(point[0]) or not _valid_normalized_coordinate(point[1]):
			return false
	return true


func _valid_normalized_coordinate(value: Variant) -> bool:
	return _finite_coord(value) and float(value) >= 0.0 and float(value) <= 100.0


func _valid_metro_color(value: String) -> bool:
	if value.length() != 7 or not value.begins_with("#"):
		return false
	const HEX: String = "0123456789abcdefABCDEF"
	for index: int in range(1, value.length()):
		if HEX.find(value[index]) < 0:
			return false
	return true


func _metro_edge_matches_line(sector_id: String, edge_id: String, line_id: String) -> bool:
	var edge: Dictionary = _route_edge(sector_id, edge_id)
	return not edge.is_empty() and _string_list(edge.get("modes", [])).has("metro") and str(edge.get("metro_line", "")) == line_id


func _metro_portal_matches_line(portal_id: String, line_id: String) -> bool:
	for portal_value: Variant in _route_portals:
		var portal: Dictionary = portal_value
		if str(portal.get("portal_id", "")) == portal_id:
			return _string_list(portal.get("modes", [])).has("metro") and str(portal.get("metro_line", "")) == line_id
	return false


func _route_edge(sector_id: String, edge_id: String) -> Dictionary:
	for edge_value: Variant in Array(Dictionary(_route_graphs.get(sector_id, {})).get("edges", [])):
		var edge: Dictionary = edge_value
		if str(edge.get("edge_id", "")) == edge_id:
			return edge
	return {}


func _validate_metro_road_continuity(sector_id: String, road_ids: Array[String], path: String, line_index: int, segment_index: int) -> void:
	var previous: Dictionary = {}
	for road_id: String in road_ids:
		var edge: Dictionary = _route_edge(sector_id, road_id)
		if edge.is_empty():
			continue
		if not previous.is_empty():
			var shares_node: bool = str(edge.get("from", "")) == str(previous.get("from", "")) or str(edge.get("from", "")) == str(previous.get("to", "")) or str(edge.get("to", "")) == str(previous.get("from", "")) or str(edge.get("to", "")) == str(previous.get("to", ""))
			if not shares_node:
				errors.append("%s metro_lines[%d].segments[%d].road_ids: '%s' does not connect to the prior road" % [path, line_index, segment_index, road_id])
		previous = edge


func _validate_metro_line_references(path: String) -> void:
	var known_lines: Dictionary = {}
	for line_value: Variant in _metro_lines:
		known_lines[str(Dictionary(line_value).get("line_id", ""))] = true
	for sector_id: Variant in _route_graphs.keys():
		for edge_value: Variant in Array(Dictionary(_route_graphs[sector_id]).get("edges", [])):
			var edge: Dictionary = edge_value
			var line_id: String = str(edge.get("metro_line", ""))
			if line_id.is_empty():
				continue
			if not known_lines.has(line_id) or not _string_list(edge.get("modes", [])).has("metro"):
				errors.append("%s %s.%s: metro_line '%s' must reference a loaded metro line and include metro mode" % [path, sector_id, edge.get("edge_id", ""), line_id])
	for portal_value: Variant in _route_portals:
		var portal: Dictionary = portal_value
		var line_id: String = str(portal.get("metro_line", ""))
		if line_id.is_empty():
			continue
		if not known_lines.has(line_id) or not _string_list(portal.get("modes", [])).has("metro"):
			errors.append("%s portal %s: metro_line '%s' must reference a loaded metro line and include metro mode" % [path, portal.get("portal_id", ""), line_id])


func _route_has_node(sector_id: String, node_id: String) -> bool:
	for node: Variant in Dictionary(_route_graphs.get(sector_id, {})).get("nodes", []):
		if str(Dictionary(node).get("node_id", "")) == node_id:
			return true
	return false


func _load_travel_modes(path: String) -> void:
	var root: Dictionary = _read_root(path, "modes")
	if root.is_empty() or not _check_schema(root, path):
		return
	for root_key: Variant in root.keys():
		if str(root_key) not in ["schema_version", "inter_sector_distance", "modes"]:
			errors.append("unknown root field '%s': %s" % [root_key, path])
	if not _positive_number(root.get("inter_sector_distance"), path + ".inter_sector_distance"):
		return
	_inter_sector_distance = float(root["inter_sector_distance"])
	var definitions: Variant = root.get("modes", [])
	if typeof(definitions) != TYPE_ARRAY or definitions.is_empty():
		errors.append("%s modes: expected non-empty array" % path)
		return
	for index: int in range(definitions.size()):
		var value: Variant = definitions[index]
		if typeof(value) != TYPE_DICTIONARY:
			errors.append("%s modes[%d]: expected dictionary" % [path, index])
			continue
		var definition: Dictionary = value
		for field: Variant in definition.keys():
			if str(field) not in ["mode_id", "label_key", "minutes_per_unit", "credits_per_unit", "requires_owned_vehicle", "risk", "event_chance", "transition", "tags"]:
				errors.append("%s modes[%d].%s: unknown field" % [path, index, field])
		var mode_id: String = str(definition.get("mode_id", ""))
		if mode_id.is_empty() or _travel_modes.has(mode_id):
			errors.append("%s modes[%d].mode_id: required and unique" % [path, index])
			continue
		if not _non_negative_number(definition.get("minutes_per_unit"), "%s %s.minutes_per_unit" % [path, mode_id]):
			continue
		if float(definition.get("minutes_per_unit", 0.0)) <= 0.0:
			errors.append("%s %s.minutes_per_unit: expected positive number" % [path, mode_id])
			continue
		if not _non_negative_int_value(definition.get("credits_per_unit"), "%s %s.credits_per_unit" % [path, mode_id]):
			continue
		if definition.has("requires_owned_vehicle") and typeof(definition.get("requires_owned_vehicle")) != TYPE_BOOL:
			errors.append("%s %s.requires_owned_vehicle: expected boolean" % [path, mode_id])
			continue
		if not _fraction_value(definition.get("risk")):
			errors.append("%s %s.risk: expected value from 0 to 1" % [path, mode_id])
			continue
		if not _fraction_value(definition.get("event_chance")):
			errors.append("%s %s.event_chance: expected value from 0 to 1" % [path, mode_id])
			continue
		if _transitions.get(str(definition.get("transition", "")), {}).is_empty():
			errors.append("%s %s.transition '%s': unknown transition" % [path, mode_id, definition.get("transition", "")])
			continue
		definition["tags"] = _string_list(definition.get("tags", []))
		if not definition.has("label_key"):
			errors.append("%s %s.label_key: required" % [path, mode_id])
			continue
		_travel_modes[mode_id] = definition.duplicate(true)


func _load_travel_events(path: String) -> void:
	var root: Dictionary = _read_root(path, "events")
	if root.is_empty() or not _check_schema(root, path):
		return
	for root_key: Variant in root.keys():
		if str(root_key) not in ["schema_version", "events"]:
			errors.append("unknown root field '%s': %s" % [root_key, path])
	var definitions: Variant = root.get("events", [])
	if typeof(definitions) != TYPE_ARRAY or definitions.is_empty():
		errors.append("%s events: expected non-empty array" % path)
		return
	for index: int in range(definitions.size()):
		var value: Variant = definitions[index]
		if typeof(value) != TYPE_DICTIONARY:
			errors.append("%s events[%d]: expected dictionary" % [path, index])
			continue
		var definition: Dictionary = value
		for field: Variant in definition.keys():
			if str(field) not in ["event_id", "label_key", "weight", "effects"]:
				errors.append("%s events[%d].%s: unknown field" % [path, index, field])
		var event_id: String = str(definition.get("event_id", ""))
		if event_id.is_empty():
			errors.append("%s events[%d].event_id: required" % [path, index])
			continue
		for existing: Variant in _travel_events:
			if str(existing.get("event_id", "")) == event_id:
				errors.append("%s event_id '%s': duplicate" % [path, event_id])
				break
		if not _positive_number(definition.get("weight"), "%s %s.weight" % [path, event_id]):
			continue
		var effects: Variant = definition.get("effects", {})
		if typeof(effects) != TYPE_DICTIONARY:
			errors.append("%s %s.effects: expected dictionary" % [path, event_id])
			continue
		for field: Variant in effects.keys():
			if str(field) not in ["credits_min", "credits_max", "minutes", "discover"]:
				errors.append("%s %s.effects.%s: unknown field" % [path, event_id, field])
		if not _non_negative_int_value(effects.get("credits_min"), "%s %s.effects.credits_min" % [path, event_id]):
			continue
		if not _non_negative_int_value(effects.get("credits_max"), "%s %s.effects.credits_max" % [path, event_id]):
			continue
		if int(effects.get("credits_min", 0)) > int(effects.get("credits_max", 0)):
			errors.append("%s %s.effects: credits_min exceeds credits_max" % [path, event_id])
			continue
		if not _non_negative_int_value(effects.get("minutes"), "%s %s.effects.minutes" % [path, event_id]):
			continue
		var discover: String = str(effects.get("discover", ""))
		if not discover.is_empty() and not _locations.has(discover):
			errors.append("%s %s.effects.discover '%s': unknown location" % [path, event_id, discover])
			continue
		if not definition.has("label_key"):
			errors.append("%s %s.label_key: required" % [path, event_id])
			continue
		_travel_events.append(definition.duplicate(true))


func _load_backgrounds(path: String) -> void:
	var root: Dictionary = _read_root(path, "backgrounds")
	if root.is_empty() or not _check_schema(root, path):
		return
	for root_key: Variant in root.keys():
		if str(root_key) not in ["schema_version", "backgrounds"]:
			errors.append("unknown root field '%s': %s" % [root_key, path])
	var definitions: Variant = root.get("backgrounds", [])
	if typeof(definitions) != TYPE_ARRAY or definitions.is_empty():
		errors.append("%s backgrounds: expected non-empty array" % path)
		return
	for index: int in range(definitions.size()):
		var value: Variant = definitions[index]
		if typeof(value) != TYPE_DICTIONARY:
			errors.append("%s backgrounds[%d]: expected dictionary" % [path, index])
			continue
		var definition: Dictionary = value
		for field: Variant in definition.keys():
			if str(field) not in ["background_id", "label_key", "description_key", "starting_attributes", "starting_skills", "starting_credits", "starting_items", "tags"]:
				errors.append("%s backgrounds[%d].%s: unknown field" % [path, index, field])
		var background_id: String = str(definition.get("background_id", ""))
		if background_id.is_empty():
			errors.append("%s backgrounds[%d].background_id: required" % [path, index])
			continue
		if _backgrounds.has(background_id):
			errors.append("%s background_id '%s': duplicate" % [path, background_id])
			continue
		if not _attribute_bonus(definition.get("starting_attributes", {}), path, background_id, "starting_attributes"):
			continue
		if not _skill_bonus(definition.get("starting_skills", {}), path, background_id, "starting_skills"):
			continue
		if not _credit_amount(definition.get("starting_credits", 0), path, background_id):
			continue
		var valid_items: bool = true
		var starting_items: Variant = definition.get("starting_items", [])
		if typeof(starting_items) != TYPE_ARRAY:
			errors.append("%s %s.starting_items: expected array" % [path, background_id])
			continue
		for entry: Variant in starting_items:
			if not _item_reference(entry, path, background_id):
				valid_items = false
		if not valid_items:
			continue
		definition["tags"] = _string_list(definition.get("tags", []))
		_backgrounds[background_id] = definition.duplicate(true)


func _load_situations(path: String) -> void:
	var root: Dictionary = _read_root(path, "starting_situations")
	if root.is_empty() or not _check_schema(root, path):
		return
	for root_key: Variant in root.keys():
		if str(root_key) not in ["schema_version", "starting_situations"]:
			errors.append("unknown root field '%s': %s" % [root_key, path])
	var definitions: Variant = root.get("starting_situations", [])
	if typeof(definitions) != TYPE_ARRAY or definitions.is_empty():
		errors.append("%s starting_situations: expected non-empty array" % path)
		return
	for index: int in range(definitions.size()):
		var value: Variant = definitions[index]
		if typeof(value) != TYPE_DICTIONARY:
			errors.append("%s starting_situations[%d]: expected dictionary" % [path, index])
			continue
		var definition: Dictionary = value
		for field: Variant in definition.keys():
			if str(field) not in ["starting_situation_id", "label_key", "description_key", "starting_credits", "starting_debt", "starting_items", "tags"]:
				errors.append("%s starting_situations[%d].%s: unknown field" % [path, index, field])
		var situation_id: String = str(definition.get("starting_situation_id", ""))
		if situation_id.is_empty():
			errors.append("%s starting_situations[%d].starting_situation_id: required" % [path, index])
			continue
		if _starting_situations.has(situation_id):
			errors.append("%s starting_situation_id '%s': duplicate" % [path, situation_id])
			continue
		if not _credit_amount(definition.get("starting_credits", 0), path, situation_id):
			continue
		if not _credit_amount(definition.get("starting_debt", 0), path, situation_id):
			continue
		var valid_items: bool = true
		var starting_items: Variant = definition.get("starting_items", [])
		if typeof(starting_items) != TYPE_ARRAY:
			errors.append("%s %s.starting_items: expected array" % [path, situation_id])
			continue
		for entry: Variant in starting_items:
			if not _item_reference(entry, path, situation_id):
				valid_items = false
		if not valid_items:
			continue
		definition["tags"] = _string_list(definition.get("tags", []))
		_starting_situations[situation_id] = definition.duplicate(true)


func _load_progression(path: String) -> void:
	var root: Dictionary = _read_root(path, "progression")
	if root.is_empty() or not _check_schema(root, path):
		return
	for root_key: Variant in root.keys():
		if str(root_key) not in ["schema_version", "max_level", "starting_attribute_points", "starting_skill_points", "attribute_points_per_level", "skill_points_per_level", "max_build_presets", "xp_curve"]:
			errors.append("unknown root field '%s': %s" % [root_key, path])
	for field: String in ["max_level", "starting_attribute_points", "starting_skill_points", "attribute_points_per_level", "skill_points_per_level", "max_build_presets"]:
		if typeof(root.get(field)) not in [TYPE_INT, TYPE_FLOAT] or int(root.get(field, 0)) < 0:
			errors.append("%s %s: expected non-negative integer" % [path, field])
			return
	if int(root.get("max_level", 0)) < 2:
		errors.append("%s max_level: expected at least two" % path)
		return
	var curve: Variant = root.get("xp_curve", {})
	if typeof(curve) != TYPE_DICTIONARY:
		errors.append("%s xp_curve: expected dictionary" % path)
		return
	if typeof(curve.get("base")) not in [TYPE_INT, TYPE_FLOAT] or float(curve["base"]) <= 0.0:
		errors.append("%s xp_curve.base: expected positive number" % path)
		return
	if typeof(curve.get("growth")) not in [TYPE_INT, TYPE_FLOAT] or float(curve["growth"]) <= 1.0:
		errors.append("%s xp_curve.growth: expected number above one" % path)
		return
	_progression_config = root.duplicate(true)


func _load_derived_stats(path: String) -> void:
	var root: Dictionary = _read_root(path, "derived_stats")
	if root.is_empty() or not _check_schema(root, path):
		return
	for root_key: Variant in root.keys():
		if str(root_key) not in ["schema_version", "derived_stats"]:
			errors.append("unknown root field '%s': %s" % [root_key, path])
	var definitions: Variant = root.get("derived_stats", [])
	if typeof(definitions) != TYPE_ARRAY or definitions.is_empty():
		errors.append("%s derived_stats: expected non-empty array" % path)
		return
	var seen: Dictionary = {}
	for index: int in range(definitions.size()):
		var value: Variant = definitions[index]
		if typeof(value) != TYPE_DICTIONARY:
			errors.append("%s derived_stats[%d]: expected dictionary" % [path, index])
			continue
		var definition: Dictionary = value
		for field: Variant in definition.keys():
			if str(field) not in ["stat_id", "label_key", "base", "attribute", "per_point", "min_value"]:
				errors.append("%s derived_stats[%d].%s: unknown field" % [path, index, field])
		var stat_id: String = str(definition.get("stat_id", ""))
		if stat_id.is_empty():
			errors.append("%s derived_stats[%d].stat_id: required" % [path, index])
			continue
		if seen.has(stat_id):
			errors.append("%s stat_id '%s': duplicate" % [path, stat_id])
			continue
		seen[stat_id] = true
		if not _attributes.has(str(definition.get("attribute", ""))):
			errors.append("%s %s.attribute '%s': unknown attribute" % [path, stat_id, definition.get("attribute", "")])
			continue
		for field: String in ["base", "per_point"]:
			if typeof(definition.get(field)) not in [TYPE_INT, TYPE_FLOAT] or not is_finite(float(definition.get(field, 0.0))):
				errors.append("%s %s.%s: expected finite number" % [path, stat_id, field])
				continue
		if not definition.has("label_key"):
			errors.append("%s %s.label_key: required" % [path, stat_id])
			continue
		_derived_stats.append(definition.duplicate(true))


func _attribute_bonus(value: Variant, path: String, owner: String, field_name: String) -> bool:
	if typeof(value) != TYPE_DICTIONARY:
		errors.append("%s %s.%s: expected dictionary" % [path, owner, field_name])
		return false
	for attribute_id: Variant in Dictionary(value).keys():
		if not _attributes.has(str(attribute_id)):
			errors.append("%s %s.%s '%s': unknown attribute" % [path, owner, field_name, attribute_id])
			return false
		var bonus: Variant = value[attribute_id]
		if typeof(bonus) not in [TYPE_INT, TYPE_FLOAT] or int(bonus) <= 0:
			errors.append("%s %s.%s '%s': expected positive integer bonus" % [path, owner, field_name, attribute_id])
			return false
	return true


func _skill_bonus(value: Variant, path: String, owner: String, field_name: String) -> bool:
	if typeof(value) != TYPE_DICTIONARY:
		errors.append("%s %s.%s: expected dictionary" % [path, owner, field_name])
		return false
	for skill_id: Variant in Dictionary(value).keys():
		if not _skills.has(str(skill_id)):
			errors.append("%s %s.%s '%s': unknown skill" % [path, owner, field_name, skill_id])
			return false
		var rank: Variant = value[skill_id]
		if typeof(rank) not in [TYPE_INT, TYPE_FLOAT] or int(rank) <= 0:
			errors.append("%s %s.%s '%s': expected positive integer rank" % [path, owner, field_name, skill_id])
			return false
	return true


func _credit_amount(value: Variant, path: String, owner: String) -> bool:
	if typeof(value) not in [TYPE_INT, TYPE_FLOAT] or not is_finite(float(value)) or int(value) != int(float(value)) or int(value) < 0:
		errors.append("%s %s: expected non-negative integer credits" % [path, owner])
		return false
	return true
