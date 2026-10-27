class_name ProgressionService
extends RefCounted

var _data: PlayerDataManager


func _init(data: PlayerDataManager) -> void:
	_data = data


func create_character(life: LifeState, background_id: String, starting_situation_id: String) -> Dictionary:
	var background: Dictionary = _data.background(background_id)
	if background.is_empty():
		return {"ok": false, "code": "unknown_background"}
	var situation: Dictionary = _data.starting_situation(starting_situation_id)
	if situation.is_empty():
		return {"ok": false, "code": "unknown_starting_situation"}
	var player: PlayerState = life.player
	if player == null:
		player = PlayerState.create_default()
		life.player = player
	else:
		var fresh := PlayerState.create_default()
		fresh.character_name = player.character_name
		fresh.gender = player.gender
		fresh.appearance_id = player.appearance_id
		fresh.skin_tone = player.skin_tone
		fresh.hair_style = player.hair_style
		life.player = fresh
		player = fresh
	player.background_id = background_id
	player.starting_situation_id = starting_situation_id
	for attribute_id: Variant in Dictionary(background.get("starting_attributes", {})).keys():
		player.attributes[str(attribute_id)] = int(player.attributes.get(str(attribute_id), 1)) + int(background["starting_attributes"][attribute_id])
	for skill_id: Variant in Dictionary(background.get("starting_skills", {})).keys():
		player.skills[str(skill_id)] = int(background["starting_skills"][skill_id])
	var config: Dictionary = _data.progression_config()
	player.attribute_points = int(config.get("starting_attribute_points", 0))
	player.skill_points = int(config.get("starting_skill_points", 0))
	life.economy["credits"] = int(background.get("starting_credits", 0)) + int(situation.get("starting_credits", 0))
	life.economy["debt"] = int(situation.get("starting_debt", 0))
	for entry: Variant in background.get("starting_items", []):
		_grant_item(player, str(entry.get("item_id", "")), int(entry.get("quantity", 1)))
	for entry: Variant in situation.get("starting_items", []):
		_grant_item(player, str(entry.get("item_id", "")), int(entry.get("quantity", 1)))
	return {"ok": true, "code": "character_created", "background_id": background_id, "starting_situation_id": starting_situation_id}


func xp_to_next_level(level: int) -> int:
	var config: Dictionary = _data.progression_config()
	if level < 1 or level >= int(config.get("max_level", 60)):
		return -1
	var curve: Dictionary = config.get("xp_curve", {"base": 100, "growth": 1.15})
	return int(floor(float(curve.get("base", 100)) * pow(float(curve.get("growth", 1.15)), float(level - 1))))


func add_xp(player: PlayerState, amount: int) -> Dictionary:
	if amount <= 0:
		return {"ok": false, "code": "invalid_xp_amount"}
	var config: Dictionary = _data.progression_config()
	var max_level: int = int(config.get("max_level", 60))
	var levels_gained: int = 0
	var attribute_points_gained: int = 0
	var skill_points_gained: int = 0
	player.xp += amount
	while player.level < max_level:
		var needed: int = xp_to_next_level(player.level)
		if needed < 0 or player.xp < needed:
			break
		player.xp -= needed
		player.level += 1
		levels_gained += 1
		attribute_points_gained += int(config.get("attribute_points_per_level", 2))
		skill_points_gained += int(config.get("skill_points_per_level", 1))
	player.attribute_points += attribute_points_gained
	player.skill_points += skill_points_gained
	return {"ok": true, "code": "xp_added", "levels_gained": levels_gained, "attribute_points_gained": attribute_points_gained, "skill_points_gained": skill_points_gained, "level": player.level, "xp": player.xp}


func spend_attribute_point(player: PlayerState, attribute_id: String) -> Dictionary:
	var definition: Dictionary = _data.attribute(attribute_id)
	if definition.is_empty():
		return {"ok": false, "code": "unknown_attribute"}
	var current: int = int(player.attributes.get(attribute_id, int(definition.get("min_value", 1))))
	if current >= int(definition.get("max_value", 20)):
		return {"ok": false, "code": "attribute_at_max"}
	var cost: int = _data.attribute_cost(current)
	if player.attribute_points < cost:
		return {"ok": false, "code": "no_attribute_points" if player.attribute_points <= 0 else "insufficient_attribute_points"}
	player.attribute_points -= cost
	player.attributes[attribute_id] = current + 1
	return {"ok": true, "code": "attribute_increased", "attribute_id": attribute_id, "value": current + 1, "cost": cost}


func spend_skill_point(player: PlayerState, skill_id: String) -> Dictionary:
	var definition: Dictionary = _data.skill(skill_id)
	if definition.is_empty():
		return {"ok": false, "code": "unknown_skill"}
	var current: int = int(player.skills.get(skill_id, 0))
	if current >= int(definition.get("max_rank", 1)):
		return {"ok": false, "code": "skill_at_max"}
	if player.skill_points <= 0:
		return {"ok": false, "code": "no_skill_points"}
	player.skill_points -= 1
	player.skills[skill_id] = current + 1
	return {"ok": true, "code": "skill_increased", "skill_id": skill_id, "rank": current + 1}


func respec(player: PlayerState) -> Dictionary:
	var base_attributes: Dictionary = _base_attributes(player.background_id)
	var base_skills: Dictionary = _base_skills(player.background_id)
	var refunded_attributes: int = 0
	for attribute_id: Variant in player.attributes.keys():
		var base: int = int(base_attributes.get(str(attribute_id), 1))
		var value: int = int(player.attributes[attribute_id])
		for current: int in range(base, value):
			refunded_attributes += _data.attribute_cost(current)
	var refunded_skills: int = 0
	for skill_id: Variant in player.skills.keys():
		refunded_skills += maxi(int(player.skills[skill_id]) - int(base_skills.get(str(skill_id), 0)), 0)
	player.attributes = base_attributes
	player.skills = base_skills
	player.attribute_points += refunded_attributes
	player.skill_points += refunded_skills
	return {"ok": true, "code": "respec_completed", "refunded_attributes": refunded_attributes, "refunded_skills": refunded_skills}


func derived_stats(player: PlayerState) -> Dictionary:
	var result: Dictionary = {}
	for definition: Variant in _data.derived_stat_definitions():
		var stat_id: String = str(definition.get("stat_id", ""))
		var attribute_value: int = int(player.attributes.get(str(definition.get("attribute", "")), 1))
		var value: float = float(definition.get("base", 0.0)) + float(attribute_value) * float(definition.get("per_point", 0.0))
		result[stat_id] = maxf(value, float(definition.get("min_value", 0.0)))
	_apply_cyberware_stats(player, result)
	return result


func _apply_cyberware_stats(player: PlayerState, result: Dictionary) -> void:
	if player.neural == null:
		return
	for slot: Variant in player.neural.cyberware.keys():
		var instance: Dictionary = player.neural.cyberware[slot]
		var definition: Dictionary = _data.cyberware(str(instance.get("definition_id", "")))
		if definition.is_empty():
			continue
		var effect_mult: float = 1.0
		if str(instance.get("mode", "safe")) == "unrestricted":
			effect_mult = float(Dictionary(definition.get("unrestricted", {})).get("effect_mult", 1.0))
		for stat_id: Variant in Dictionary(definition.get("stat_deltas", {})).keys():
			if result.has(str(stat_id)):
				result[str(stat_id)] = float(result[str(stat_id)]) + float(definition["stat_deltas"][stat_id]) * effect_mult
	if player.neural.overclock_active():
		var bonuses: Dictionary = Dictionary(Dictionary(_data.neural_config().get("overclock", {})).get("bonuses", {}))
		if bonuses.has("ram_mult") and result.has("ram"):
			result["ram"] = float(result["ram"]) * float(bonuses["ram_mult"])


func _base_attributes(background_id: String) -> Dictionary:
	var base: Dictionary = {}
	for attribute_id: String in _data.attribute_ids():
		var definition: Dictionary = _data.attribute(attribute_id)
		base[attribute_id] = int(definition.get("min_value", 1))
	var background: Dictionary = _data.background(background_id)
	for attribute_id: Variant in Dictionary(background.get("starting_attributes", {})).keys():
		base[str(attribute_id)] = int(base.get(str(attribute_id), 1)) + int(background["starting_attributes"][attribute_id])
	return base


func _base_skills(background_id: String) -> Dictionary:
	var base: Dictionary = {}
	var background: Dictionary = _data.background(background_id)
	for skill_id: Variant in Dictionary(background.get("starting_skills", {})).keys():
		base[str(skill_id)] = int(background["starting_skills"][skill_id])
	return base


func _grant_item(player: PlayerState, item_id: String, quantity: int) -> void:
	var definition: Dictionary = _data.item(item_id)
	if definition.is_empty() or quantity <= 0:
		return
	if bool(definition.get("stackable", false)):
		var remaining: int = quantity
		for entry: Variant in player.inventory:
			if remaining <= 0:
				break
			var instance: Dictionary = entry
			if str(instance.get("definition_id", "")) == item_id:
				var room: int = int(definition.get("max_stack", 1)) - int(instance.get("quantity", 0))
				if room > 0:
					var moved: int = mini(room, remaining)
					instance["quantity"] = int(instance.get("quantity", 0)) + moved
					remaining -= moved
		while remaining > 0:
			var moved: int = mini(int(definition.get("max_stack", 1)), remaining)
			player.inventory.append({"instance_id": LifeState.create_id(), "definition_id": item_id, "quantity": moved, "condition": str(definition.get("condition", "good"))})
			remaining -= moved
	else:
		for _index: int in range(quantity):
			player.inventory.append({"instance_id": LifeState.create_id(), "definition_id": item_id, "quantity": 1, "condition": str(definition.get("condition", "good"))})
