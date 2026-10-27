extends SceneTree

var _failures: int = 0
var _checks: int = 0
var _test_root: String


func _initialize() -> void:
	_test_root = "user://test_runs/phase2_%d" % Time.get_ticks_usec()
	_test_player_data_validation()
	_test_player_state_round_trip()
	_test_character_creation()
	_test_progression()
	_test_derived_stats()
	_test_inventory()
	_test_build_presets()
	_test_economy()
	_remove_tree(_test_root)
	if _failures == 0:
		print("PASS: %d Phase 2 checks" % _checks)
	else:
		printerr("FAIL: %d of %d Phase 2 checks" % [_failures, _checks])
	quit(_failures)


func _test_player_data_validation() -> void:
	var data := PlayerDataManager.new()
	_expect_true(data.load_all(), "player catalogs load")
	_expect_true(not data.background("street_kid").is_empty(), "street_kid background exists")
	_expect_equal(data.attribute_cost(1), 1, "raising 1 to 2 costs one point")
	_expect_equal(data.attribute_cost(10), 2, "raising 10 to 11 costs two points")
	_expect_equal(data.attribute_cost(15), 3, "raising 15 to 16 costs three points")
	_expect_true(not data.skill("melee_mastery").is_empty(), "melee_mastery skill exists")
	_expect_equal(data.item("medkit").get("stackable"), true, "medkit is stackable")
	_expect_equal(data.progression_config().get("max_level"), 60, "provisional max level is 60")
	_expect_equal(data.derived_stat_definitions().size(), 17, "all derived stats are defined")
	var invalid_path: String = _test_root + "/backgrounds.json"
	_write_text(invalid_path, '{"schema_version":1,"backgrounds":[{"background_id":"bad","label_key":"bad","minutes":0}]}')
	_expect_equal(data.load_all(_test_root), false, "invalid player catalog is rejected")
	_expect_true(not data.errors.is_empty(), "invalid player data includes diagnostics")


func _test_player_state_round_trip() -> void:
	var player := PlayerState.create_default()
	_expect_equal(player.level, 1, "default player starts at level one")
	_expect_equal(player.attributes.get("strength"), 1, "default strength is one")
	player.background_id = "street_kid"
	player.character_name = "Nova"
	player.gender = "feminine"
	player.skin_tone = "medium"
	player.hair_style = 7
	var restored := PlayerState.from_dict(player.to_dict())
	_expect_equal(restored.level, 1, "player level round-trips")
	_expect_equal(restored.attributes.get("strength"), 1, "player attributes round-trip")
	_expect_equal(restored.background_id, "street_kid", "player background round-trips")
	_expect_equal(restored.character_name, "Nova", "character name round-trips")
	_expect_equal(restored.gender, "feminine", "character presentation round-trips")
	_expect_equal(restored.skin_tone, "medium", "skin selection round-trips")
	_expect_equal(restored.hair_style, 7, "hair selection round-trips")
	var raw: Dictionary = player.to_dict()
	Dictionary(raw["protagonist"])["nickname"] = "Rook"
	var raw_inventory: Array = raw["inventory"]
	raw_inventory.append({"instance_id": "fixture", "definition_id": "fixture", "mystery": 7})
	var preserved := PlayerState.from_dict(raw)
	_expect_equal(preserved.to_dict()["protagonist"].get("nickname"), "Rook", "unknown protagonist fields survive round trip")
	_expect_equal(preserved.to_dict()["inventory"], raw["inventory"], "unknown inventory entries survive round trip")

	var life := LifeState.create_new(4242)
	_expect_true(life.player != null, "new life includes a player")
	_expect_equal(life.economy.get("credits"), 0, "new life starts with zero credits")
	var payload: Dictionary = life.to_dict()
	payload["inventory"] = [{"instance_id": "fixture", "definition_id": "fixture"}]
	var reloaded := LifeState.from_dict(payload, life.life_id, life.revision)
	_expect_equal(reloaded.to_dict()["inventory"], payload["inventory"], "life inventory fixture survives round trip")
	_expect_equal(reloaded.world_seed, 4242, "world seed survives life round trip")


func _test_character_creation() -> void:
	var data := PlayerDataManager.new()
	_expect_true(data.load_all(), "creation catalogs load")
	var progression := ProgressionService.new(data)
	var life := LifeState.create_new(777)
	life.player.character_name = "Nova"
	life.player.gender = "feminine"
	life.player.skin_tone = "medium"
	life.player.hair_style = 6
	var created: Dictionary = progression.create_character(life, "street_kid", "arriving_in_cyber_city")
	_expect_true(created.get("ok", false), "character creation succeeds")
	_expect_equal(life.player.background_id, "street_kid", "background is recorded")
	_expect_equal(life.player.starting_situation_id, "arriving_in_cyber_city", "starting situation is recorded")
	_expect_equal(life.player.attributes.get("agility"), 2, "background agility bonus applies")
	_expect_equal(life.player.attributes.get("intelligence"), 2, "background intelligence bonus applies")
	_expect_equal(life.player.skills.get("street_knowledge"), 1, "background skill applies")
	_expect_equal(life.economy.get("credits"), 600, "background and situation credits add up")
	_expect_true(_inventory_has(life.player, "street_knife"), "background starting item is granted")
	_expect_equal(life.player.attribute_points, 4, "starting attribute points are granted")
	_expect_equal(life.player.skill_points, 2, "starting skill points are granted")
	_expect_equal(life.player.gender, "feminine", "character creation preserves selected gender")
	_expect_equal(life.player.skin_tone, "medium", "character creation preserves selected skin")
	_expect_equal(life.player.hair_style, 6, "character creation preserves selected hair")
	var unknown_background: Dictionary = progression.create_character(life, "nope", "arriving_in_cyber_city")
	_expect_equal(unknown_background.get("code"), "unknown_background", "unknown background is rejected")
	var unknown_situation: Dictionary = progression.create_character(life, "street_kid", "nope")
	_expect_equal(unknown_situation.get("code"), "unknown_starting_situation", "unknown starting situation is rejected")


func _test_progression() -> void:
	var data := PlayerDataManager.new()
	data.load_all()
	var progression := ProgressionService.new(data)
	var life := LifeState.create_new(778)
	progression.create_character(life, "street_kid", "arriving_in_cyber_city")
	var player: PlayerState = life.player
	_expect_equal(progression.xp_to_next_level(1), 100, "first level costs one hundred xp")
	var leveled: Dictionary = progression.add_xp(player, 120)
	_expect_true(leveled.get("ok", false), "xp award succeeds")
	_expect_equal(player.level, 2, "enough xp gains a level")
	_expect_equal(player.xp, 20, "leftover xp carries over")
	_expect_equal(player.attribute_points, 6, "level up grants attribute points")
	_expect_equal(player.skill_points, 3, "level up grants skill points")
	_expect_equal(progression.add_xp(player, -5).get("code"), "invalid_xp_amount", "negative xp is rejected")
	var raised: Dictionary = progression.spend_attribute_point(player, "strength")
	_expect_true(raised.get("ok", false), "attribute spend succeeds")
	_expect_equal(player.attributes.get("strength"), 2, "strength increases")
	_expect_equal(raised.get("cost"), 1, "low range costs one point")
	player.attributes["strength"] = 10
	var before: int = player.attribute_points
	var mid: Dictionary = progression.spend_attribute_point(player, "strength")
	_expect_equal(mid.get("cost"), 2, "mid range costs two points")
	_expect_equal(player.attributes.get("strength"), 11, "strength reaches eleven")
	_expect_equal(player.attribute_points, before - 2, "mid range deducts two points")
	player.attribute_points = 0
	_expect_equal(progression.spend_attribute_point(player, "strength").get("code"), "no_attribute_points", "spend without points is rejected")
	player.attribute_points = 99
	player.attributes["strength"] = 20
	_expect_equal(progression.spend_attribute_point(player, "strength").get("code"), "attribute_at_max", "spend at max is rejected")
	_expect_equal(progression.spend_attribute_point(player, "nope").get("code"), "unknown_attribute", "unknown attribute is rejected")
	var skilled: Dictionary = progression.spend_skill_point(player, "melee_mastery")
	_expect_true(skilled.get("ok", false), "skill spend succeeds")
	_expect_equal(player.skills.get("melee_mastery"), 1, "skill rank increases")
	player.skill_points = 0
	_expect_equal(progression.spend_skill_point(player, "melee_mastery").get("code"), "no_skill_points", "skill spend without points is rejected")
	player.skill_points = 99
	player.skills["melee_mastery"] = 5
	_expect_equal(progression.spend_skill_point(player, "melee_mastery").get("code"), "skill_at_max", "skill spend at max rank is rejected")
	_expect_equal(progression.spend_skill_point(player, "nope").get("code"), "unknown_skill", "unknown skill is rejected")
	var respec: Dictionary = progression.respec(player)
	_expect_true(respec.get("ok", false), "respec succeeds")
	_expect_equal(player.attributes.get("agility"), 2, "respec keeps background agility")
	_expect_equal(player.skills.get("street_knowledge", 0), 1, "respec keeps background skill")
	_expect_equal(player.skills.has("melee_mastery"), false, "respec clears bought skills")
	_expect_true(int(respec.get("refunded_attributes", 0)) > 0, "respec refunds attribute points")


func _test_derived_stats() -> void:
	var data := PlayerDataManager.new()
	data.load_all()
	var progression := ProgressionService.new(data)
	var player := PlayerState.create_default()
	var stats: Dictionary = progression.derived_stats(player)
	for stat_id: String in ["hp", "stamina", "armor", "critical_chance", "critical_damage", "attack_speed", "carry_capacity", "ram", "hack_power", "hack_resistance", "neural_capacity", "neural_recovery", "detection", "stealth", "movement", "parry_window", "dodge_cost"]:
		_expect_true(stats.has(stat_id), "derived stats include %s" % stat_id)
	_expect_equal(stats.get("hp"), 110.0, "base hp follows endurance")
	player.attributes["endurance"] = 5
	_expect_equal(progression.derived_stats(player).get("hp"), 150.0, "hp grows with endurance")


func _test_inventory() -> void:
	var data := PlayerDataManager.new()
	data.load_all()
	var inventory := InventoryService.new(data)
	var player := PlayerState.create_default()
	var stacked: Dictionary = inventory.add_item(player, "medkit", 3)
	_expect_true(stacked.get("ok", false), "consumable add succeeds")
	_expect_equal(_inventory_quantity(player, "medkit"), 3, "consumables stack")
	var bladed: Dictionary = inventory.add_item(player, "street_knife")
	_expect_true(bladed.get("ok", false), "weapon add succeeds")
	_expect_equal(inventory.add_item(player, "nope").get("code"), "unknown_item", "unknown item is rejected")
	_expect_equal(inventory.add_item(player, "medkit", 0).get("code"), "invalid_quantity", "zero quantity is rejected")
	var knife_id: String = str(bladed.get("instance_id", ""))
	var equipped: Dictionary = inventory.equip(player, knife_id, "weapon")
	_expect_true(equipped.get("ok", false), "equip succeeds")
	_expect_equal(Dictionary(player.loadout.get("weapon", {})).get("instance_id"), knife_id, "loadout holds the equipped instance")
	var toolkit: Dictionary = inventory.add_item(player, "toolkit")
	_expect_equal(inventory.equip(player, str(toolkit.get("instance_id", "")), "weapon").get("code"), "cannot_equip", "wrong slot is rejected")
	var second: Dictionary = inventory.add_item(player, "field_knife")
	var swapped: Dictionary = inventory.equip(player, str(second.get("instance_id", "")), "weapon")
	_expect_true(swapped.get("ok", false), "second equip succeeds")
	_expect_true(_inventory_has(player, "street_knife"), "previous weapon returns to inventory")
	var medkit_id: String = _inventory_instance(player, "medkit")
	var used: Dictionary = inventory.use_consumable(player, medkit_id)
	_expect_true(used.get("ok", false), "consumable use succeeds")
	_expect_equal(Dictionary(used.get("effect", {})).get("type"), "heal", "consumable reports its effect")
	_expect_equal(_inventory_quantity(player, "medkit"), 2, "consumable use decrements the stack")
	_expect_equal(inventory.use_consumable(player, knife_id).get("code"), "not_consumable", "weapon use is rejected")
	_expect_equal(inventory.remove_item(player, medkit_id, 99).get("code"), "insufficient_quantity", "over-removal is rejected")
	_expect_true(inventory.unequip(player, "weapon").get("ok", false), "unequip succeeds")
	_expect_equal(inventory.unequip(player, "weapon").get("code"), "slot_empty", "empty slot unequip is rejected")


func _inventory_has(player: PlayerState, item_id: String) -> bool:
	for entry: Variant in player.inventory:
		if Dictionary(entry).get("definition_id") == item_id:
			return true
	return false


func _test_build_presets() -> void:
	var data := PlayerDataManager.new()
	data.load_all()
	var progression := ProgressionService.new(data)
	var presets := BuildPresetService.new(data)
	var life := LifeState.create_new(779)
	progression.create_character(life, "street_kid", "arriving_in_cyber_city")
	var player: PlayerState = life.player
	player.attribute_points = 99
	player.skill_points = 99
	progression.spend_attribute_point(player, "strength")
	progression.spend_skill_point(player, "melee_mastery")
	var saved: Dictionary = presets.save_preset(player, "Brawler")
	_expect_true(saved.get("ok", false), "preset save succeeds")
	var preset_id: String = str(saved.get("preset_id", ""))
	progression.respec(player)
	_expect_equal(player.attributes.get("strength"), 1, "respec clears the bought attribute")
	player.attribute_points = 99
	player.skill_points = 99
	var applied: Dictionary = presets.apply_preset(player, preset_id)
	_expect_true(applied.get("ok", false), "preset apply succeeds")
	_expect_equal(player.attributes.get("strength"), 2, "preset restores attributes")
	_expect_equal(player.skills.get("melee_mastery"), 1, "preset restores skills")
	player.attribute_points = 0
	player.skill_points = 0
	progression.respec(player)
	player.attribute_points = 0
	player.skill_points = 0
	_expect_equal(presets.apply_preset(player, preset_id).get("code"), "insufficient_attribute_points", "preset without points is rejected")
	_expect_equal(presets.delete_preset(player, preset_id).get("ok"), true, "preset delete succeeds")
	_expect_equal(presets.apply_preset(player, preset_id).get("code"), "preset_not_found", "deleted preset is gone")
	_expect_equal(presets.save_preset(player, "").get("code"), "preset_name_required", "empty preset name is rejected")
	player.build_presets.append({"preset_id": "tampered", "name": "Tampered", "attributes": {"strength": 999}, "skills": {}, "loadout": {}})
	_expect_equal(presets.apply_preset(player, "tampered").get("code"), "invalid_preset", "out-of-range preset data is rejected")


func _test_economy() -> void:
	var economy := EconomyService.new()
	var life := LifeState.create_new(780)
	_expect_equal(economy.credits(life), 0, "new life starts broke")
	_expect_true(economy.add_credits(life, 500).get("ok", false), "credit grant succeeds")
	_expect_equal(economy.credits(life), 500, "credits add up")
	_expect_true(economy.spend_credits(life, 200).get("ok", false), "credit spend succeeds")
	_expect_equal(economy.credits(life), 300, "credits deduct")
	_expect_equal(economy.spend_credits(life, 999).get("code"), "insufficient_credits", "overspend is rejected")
	_expect_equal(economy.credits(life), 300, "rejected spend leaves balance intact")
	_expect_equal(economy.add_credits(life, -5).get("code"), "invalid_credit_amount", "negative grant is rejected")
	_expect_equal(economy.spend_credits(life, 0).get("code"), "invalid_credit_amount", "zero spend is rejected")


func _inventory_quantity(player: PlayerState, item_id: String) -> int:
	var total: int = 0
	for entry: Variant in player.inventory:
		if Dictionary(entry).get("definition_id") == item_id:
			total += int(Dictionary(entry).get("quantity", 0))
	return total


func _inventory_instance(player: PlayerState, item_id: String) -> String:
	for entry: Variant in player.inventory:
		if Dictionary(entry).get("definition_id") == item_id:
			return str(Dictionary(entry).get("instance_id", ""))
	return ""


func _expect_true(value: bool, message: String) -> void:
	_checks += 1
	if value:
		return
	_failures += 1
	printerr("  %s: expected true" % message)


func _expect_equal(actual: Variant, expected: Variant, message: String) -> void:
	_checks += 1
	if actual == expected:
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
