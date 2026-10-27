class_name BuildPresetService
extends RefCounted

var _data: PlayerDataManager


func _init(data: PlayerDataManager) -> void:
	_data = data


func save_preset(player: PlayerState, preset_name: String) -> Dictionary:
	if preset_name.strip_edges().is_empty():
		return {"ok": false, "code": "preset_name_required"}
	var max_presets: int = int(_data.progression_config().get("max_build_presets", 8))
	if player.build_presets.size() >= max_presets:
		return {"ok": false, "code": "preset_limit_reached"}
	var preset_id: String = LifeState.create_id()
	player.build_presets.append({
		"preset_id": preset_id,
		"name": preset_name.strip_edges(),
		"attributes": player.attributes.duplicate(true),
		"skills": player.skills.duplicate(true),
		"loadout": player.loadout.duplicate(true),
	})
	return {"ok": true, "code": "preset_saved", "preset_id": preset_id}


func apply_preset(player: PlayerState, preset_id: String) -> Dictionary:
	var preset: Dictionary = _find_preset(player, preset_id)
	if preset.is_empty():
		return {"ok": false, "code": "preset_not_found"}
	if not _valid_preset(player, preset):
		return {"ok": false, "code": "invalid_preset"}
	var attribute_cost: int = 0
	for attribute_id: Variant in Dictionary(preset.get("attributes", {})).keys():
		var target: int = int(preset["attributes"][attribute_id])
		var current: int = int(player.attributes.get(str(attribute_id), 1))
		for step: int in range(current, target):
			attribute_cost += _data.attribute_cost(step)
	var skill_cost: int = 0
	for skill_id: Variant in Dictionary(preset.get("skills", {})).keys():
		skill_cost += maxi(int(preset["skills"][skill_id]) - int(player.skills.get(str(skill_id), 0)), 0)
	if player.attribute_points < attribute_cost:
		return {"ok": false, "code": "insufficient_attribute_points"}
	if player.skill_points < skill_cost:
		return {"ok": false, "code": "insufficient_skill_points"}
	player.attribute_points -= attribute_cost
	player.skill_points -= skill_cost
	for attribute_id: Variant in Dictionary(preset.get("attributes", {})).keys():
		player.attributes[str(attribute_id)] = int(preset["attributes"][attribute_id])
	for skill_id: Variant in Dictionary(preset.get("skills", {})).keys():
		player.skills[str(skill_id)] = int(preset["skills"][skill_id])
	_restore_loadout(player, Dictionary(preset.get("loadout", {})))
	return {"ok": true, "code": "preset_applied", "preset_id": preset_id, "spent_attributes": attribute_cost, "spent_skills": skill_cost}


func delete_preset(player: PlayerState, preset_id: String) -> Dictionary:
	for index: int in range(player.build_presets.size()):
		if str(Dictionary(player.build_presets[index]).get("preset_id", "")) == preset_id:
			player.build_presets.remove_at(index)
			return {"ok": true, "code": "preset_deleted", "preset_id": preset_id}
	return {"ok": false, "code": "preset_not_found"}


func _find_preset(player: PlayerState, preset_id: String) -> Dictionary:
	for entry: Variant in player.build_presets:
		if str(Dictionary(entry).get("preset_id", "")) == preset_id:
			return Dictionary(entry).duplicate(true)
	return {}


func _restore_loadout(player: PlayerState, preset_loadout: Dictionary) -> void:
	for slot: Variant in player.loadout.keys():
		if not preset_loadout.has(slot):
			player.inventory.append(player.loadout[slot])
	for slot: Variant in preset_loadout.keys():
		var wanted: String = str(Dictionary(preset_loadout[slot]).get("instance_id", ""))
		var current: Dictionary = player.loadout.get(slot, {})
		if str(current.get("instance_id", "")) == wanted:
			continue
		if player.loadout.has(slot):
			player.inventory.append(player.loadout[slot])
			player.loadout.erase(slot)
		for index: int in range(player.inventory.size()):
			if str(Dictionary(player.inventory[index]).get("instance_id", "")) == wanted:
				player.loadout[slot] = player.inventory[index]
				player.inventory.remove_at(index)
				break
	for slot: Variant in player.loadout.keys():
		if not preset_loadout.has(slot):
			player.loadout.erase(slot)


func _valid_preset(player: PlayerState, preset: Dictionary) -> bool:
	var attributes: Dictionary = preset.get("attributes", {})
	for attribute_id: Variant in attributes.keys():
		var definition: Dictionary = _data.attribute(str(attribute_id))
		if definition.is_empty():
			return false
		var value: int = int(attributes[attribute_id])
		if value < int(definition.get("min_value", 1)) or value > int(definition.get("max_value", 20)):
			return false
	var skills: Dictionary = preset.get("skills", {})
	for skill_id: Variant in skills.keys():
		var definition: Dictionary = _data.skill(str(skill_id))
		if definition.is_empty():
			return false
		var rank: int = int(skills[skill_id])
		if rank < 0 or rank > int(definition.get("max_rank", 1)):
			return false
	return true
