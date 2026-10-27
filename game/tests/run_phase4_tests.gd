extends SceneTree

var _failures: int = 0
var _checks: int = 0
var _test_root: String


func _initialize() -> void:
	_test_root = "user://test_runs/phase4_%d" % Time.get_ticks_usec()
	_test_gear_data_validation()
	_test_weapon_instances_and_mods()
	_test_weapon_reload()
	_test_loot()
	_test_crafting()
	_test_combat_profile()
	_test_combat_bridge()
	_test_signature_framework()
	_remove_tree(_test_root)
	if _failures == 0:
		print("PASS: %d Phase 4 checks" % _checks)
	else:
		printerr("FAIL: %d of %d Phase 4 checks" % [_failures, _checks])
	quit(_failures)


func _test_gear_data_validation() -> void:
	var data := PlayerDataManager.new()
	_expect_true(data.load_all(), "gear catalogs load")
	_expect_equal(data.weapon("w_kestrel_p9").get("family"), "pistols", "fixture pistol exists")
	_expect_true(not data.manufacturer("mfg_kestrel").is_empty(), "fixture manufacturer exists")
	_expect_true(not data.mod("mod_optic_reflex").is_empty(), "fixture mod exists")
	_expect_true(not data.armor_piece("a_street_weave").is_empty(), "fixture armor exists")
	_expect_true(not data.loot_table("loot_street_cache").is_empty(), "fixture loot table exists")
	_expect_true(not data.recipe("r_medkit").is_empty(), "fixture recipe exists")
	_expect_equal(data.item("ammo_rifle").get("stackable"), true, "rifle ammo is stackable")
	_expect_equal(data.item("w_kestrel_p9").get("family"), "pistols", "weapons resolve through unified item lookup")
	_expect_equal(data.item("mat_mechanical").get("category"), "material", "crafting materials resolve through unified item lookup")

	var combat_data := CombatDataManager.new()
	_expect_true(combat_data.load_all(), "combat catalogs load for linkage")
	_copy_catalogs(_test_root)
	_write_text(_test_root + "/weapons.json", '{"schema_version":1,"weapons":[{"weapon_id":"bad","label_key":"bad","mystery":1}]}')
	var invalid := PlayerDataManager.new()
	_expect_equal(invalid.load_all(_test_root), false, "invalid weapons catalog is rejected")
	_expect_true(not invalid.errors.is_empty(), "invalid gear data includes diagnostics")

	_copy_catalogs(_test_root)
	var tampered: Dictionary = _read_json(_test_root + "/weapons.json")
	(tampered["weapons"] as Array)[0]["combat_action_id"] = "no_such_action"
	_write_text(_test_root + "/weapons.json", JSON.stringify(tampered))
	var bad_link := PlayerDataManager.new()
	bad_link.set_combat_data(combat_data)
	_expect_equal(bad_link.load_all(_test_root), false, "unknown combat action reference is rejected when combat is linked")
	var unlinked := PlayerDataManager.new()
	_expect_true(unlinked.load_all(_test_root), "combat references are skipped without linked combat data")


func _test_weapon_instances_and_mods() -> void:
	var data := PlayerDataManager.new()
	data.load_all()
	var weapons := WeaponService.new(data)
	var inventory := InventoryService.new(data)
	var player := PlayerState.create_default()
	var created: Dictionary = weapons.create_instance(player, "w_kestrel_p9")
	_expect_true(created.get("ok", false), "weapon instance creation succeeds")
	var weapon_id: String = str(created.get("instance_id", ""))
	var instance: Dictionary = _find_instance(player, weapon_id)
	_expect_equal(instance.get("condition"), "good", "new weapon uses definition condition")
	_expect_equal(instance.get("wear"), 0, "new weapon starts pristine of wear")
	_expect_equal(instance.get("ammo_loaded"), 0, "new weapon starts unloaded")
	_expect_equal(created.get("ok", false) and instance.get("mods", {}).is_empty(), true, "new weapon has no mods")
	_expect_equal(weapons.create_instance(player, "nope").get("code"), "unknown_weapon", "unknown weapon is rejected")
	_expect_equal(data.condition_damage_multiplier("good"), 1.0, "good condition is neutral")
	_expect_equal(data.condition_damage_multiplier("damaged"), 0.75, "damaged condition penalizes damage")

	inventory.add_item(player, "mod_optic_reflex")
	var optic_id: String = str(_find_instance(player, "mod_optic_reflex", true).get("instance_id", ""))
	var installed: Dictionary = weapons.install_mod(player, weapon_id, optic_id)
	_expect_true(installed.get("ok", false), "compatible mod installs")
	_expect_equal(Dictionary(_find_instance(player, weapon_id).get("mods", {})).has("optic"), true, "mod occupies its slot")
	inventory.add_item(player, "mod_optic_longeye")
	_expect_equal(weapons.install_mod(player, weapon_id, str(_find_instance(player, "mod_optic_longeye", true).get("instance_id", ""))).get("code"), "slot_occupied", "occupied mod slot rejects a second mod")
	inventory.add_item(player, "mod_optic_reflex")
	_expect_equal(weapons.install_mod(player, weapon_id, str(_find_instance(player, "mod_optic_reflex", true).get("instance_id", ""))).get("code"), "slot_occupied", "duplicate slot still occupied")
	var snub: Dictionary = weapons.create_instance(player, "w_volk_snub")
	var snub_id: String = str(snub.get("instance_id", ""))
	inventory.add_item(player, "mod_optic_reflex")
	_expect_equal(weapons.install_mod(player, snub_id, str(_find_instance(player, "mod_optic_reflex", true).get("instance_id", ""))).get("code"), "slot_mismatch", "weapon without the slot rejects the mod")
	inventory.add_item(player, "mod_optic_longeye")
	_expect_equal(weapons.install_mod(player, weapon_id, str(_find_instance(player, "mod_optic_longeye", true).get("instance_id", ""))).get("code"), "slot_occupied", "rifle-only mod cannot displace the occupying mod")
	weapons.remove_mod(player, weapon_id, "optic")
	inventory.add_item(player, "mod_optic_longeye")
	_expect_equal(weapons.install_mod(player, weapon_id, str(_find_instance(player, "mod_optic_longeye", true).get("instance_id", ""))).get("code"), "incompatible_family", "family restriction is enforced")
	_expect_equal(weapons.remove_mod(player, weapon_id, "optic").get("code"), "mod_slot_empty", "empty mod slot has nothing to remove")

	inventory.add_item(player, "mod_firmware_smart")
	var exec_created: Dictionary = weapons.create_instance(player, "w_onom_exec")
	var exec_id: String = str(exec_created.get("instance_id", ""))
	var firmware_installed: Dictionary = weapons.install_mod(player, exec_id, str(_find_instance(player, "mod_firmware_smart", true).get("instance_id", "")))
	_expect_true(firmware_installed.get("ok", false), "firmware installs on a weapon with the slot")
	var stats: Dictionary = weapons.effective_stats(player, exec_id)
	_expect_equal(stats.get("damage_multiplier"), 1.08, "firmware damage delta applies")
	var worn: Dictionary = _find_instance(player, exec_id)
	worn["condition"] = "damaged"
	worn["wear"] = 50
	var worn_stats: Dictionary = weapons.effective_stats(player, exec_id)
	_expect_true(absf(float(worn_stats.get("damage_multiplier", 0.0)) - 0.6075) < 0.001, "condition and wear combine multiplicatively")


func _test_weapon_reload() -> void:
	var data := PlayerDataManager.new()
	data.load_all()
	var weapons := WeaponService.new(data)
	var inventory := InventoryService.new(data)
	var player := PlayerState.create_default()
	var created: Dictionary = weapons.create_instance(player, "w_kestrel_p9")
	var weapon_id: String = str(created.get("instance_id", ""))
	inventory.add_item(player, "ammo_pistol", 20)
	var reloaded: Dictionary = weapons.reload(player, weapon_id)
	_expect_true(reloaded.get("ok", false), "reload succeeds with reserve")
	_expect_equal(reloaded.get("loaded"), 12, "reload fills the magazine")
	_expect_equal(_reserve_quantity(player, "ammo_pistol"), 8, "reload consumes the reserve")
	_expect_equal(weapons.reload(player, weapon_id).get("code"), "magazine_full", "full magazine rejects reload")
	_find_instance(player, weapon_id)["ammo_loaded"] = 10
	var topped: Dictionary = weapons.reload(player, weapon_id)
	_expect_equal(topped.get("loaded"), 12, "reload tops a partial magazine")
	_expect_equal(_reserve_quantity(player, "ammo_pistol"), 6, "partial reload consumes only the difference")
	var melee: Dictionary = weapons.create_instance(player, "w_street_machete")
	_expect_equal(weapons.reload(player, str(melee.get("instance_id", ""))).get("code"), "no_magazine", "melee weapons have no magazine")
	var dry: Dictionary = weapons.create_instance(player, "w_volk_snub")
	var dry_id: String = str(dry.get("instance_id", ""))
	_expect_true(weapons.reload(player, dry_id).get("ok", false), "second weapon reloads from the shared reserve")
	_expect_equal(_reserve_quantity(player, "ammo_pistol"), 0, "shared reserve is exhausted")
	_find_instance(player, dry_id)["ammo_loaded"] = 4
	_expect_equal(weapons.reload(player, dry_id).get("code"), "no_reserve_ammo", "empty reserve rejects reload")
	_expect_equal(weapons.reload(player, "missing").get("code"), "instance_not_found", "unknown instance rejects reload")
	inventory.add_item(player, "ammo_pistol", 40)
	inventory.add_item(player, "mod_mag_extended")
	weapons.install_mod(player, weapon_id, str(_find_instance(player, "mod_mag_extended", true).get("instance_id", "")))
	_find_instance(player, weapon_id)["ammo_loaded"] = 0
	var extended: Dictionary = weapons.reload(player, weapon_id)
	_expect_equal(extended.get("loaded"), 18, "magazine mod extends capacity")


func _test_loot() -> void:
	var data := PlayerDataManager.new()
	data.load_all()
	var inventory := InventoryService.new(data)
	var weapons := WeaponService.new(data)
	var economy := EconomyService.new()
	var loot := LootService.new(data, weapons, inventory, economy)
	var first_rng := RandomNumberGenerator.new()
	first_rng.seed = 4242
	var second_rng := RandomNumberGenerator.new()
	second_rng.seed = 4242
	var first: Dictionary = loot.roll("loot_street_cache", [], first_rng)
	var second: Dictionary = loot.roll("loot_street_cache", [], second_rng)
	_expect_true(first.get("ok", false), "loot roll succeeds")
	_expect_equal(first.get("grants"), second.get("grants"), "same seed produces same loot")
	var plain_blade: bool = false
	for _index: int in range(30):
		var probe_rng := RandomNumberGenerator.new()
		probe_rng.seed = 1000 + _index
		for grant: Variant in loot.roll("loot_street_cache", [], probe_rng).get("grants", []):
			if str(Dictionary(grant).get("id", "")) == "w_street_machete":
				plain_blade = true
	_expect_equal(plain_blade, false, "context-gated loot never drops without context")
	var gated_blade: bool = false
	for _index: int in range(100):
		var probe_rng := RandomNumberGenerator.new()
		probe_rng.seed = 5000 + _index
		for grant: Variant in loot.roll("loot_street_cache", ["combat_tier_1"], probe_rng).get("grants", []):
			if str(Dictionary(grant).get("id", "")) == "w_street_machete":
				gated_blade = true
	_expect_equal(gated_blade, true, "context-gated loot drops with context")
	_expect_equal(loot.roll("nope", [], first_rng).get("code"), "unknown_table", "unknown table is rejected")

	var saves := SaveCoordinator.new("phase4_loot", _test_root)
	var life := LifeState.create_new(31337)
	_expect_true(saves.create_life(life).get("ok", false), "loot test life is created")
	var roll_rng := RandomNumberGenerator.new()
	roll_rng.seed = 7
	var rolled: Dictionary = loot.roll("loot_street_cache", [], roll_rng)
	var operation_id: String = LifeState.create_id()
	var granted: Dictionary = loot.grant_loot(life, rolled.get("grants", []), operation_id, saves)
	_expect_true(granted.get("ok", false), "loot grant succeeds")
	var inventory_size: int = life.player.inventory.size()
	var credits: int = int(life.economy.get("credits", 0))
	var retry: Dictionary = loot.grant_loot(life, rolled.get("grants", []), operation_id, saves)
	_expect_equal(retry.get("code"), "already_applied", "loot retry is idempotent")
	_expect_equal(life.player.inventory.size(), inventory_size, "retry grants no items")
	_expect_equal(int(life.economy.get("credits", 0)), credits, "retry grants no credits")
	var reloaded: LifeState = saves.load_life(life.life_id)["life"]
	_expect_equal(reloaded.player.inventory.size(), inventory_size, "granted loot persists")


func _reserve_quantity(player: PlayerState, item_id: String) -> int:
	var total: int = 0
	for entry: Variant in player.inventory:
		if str(Dictionary(entry).get("definition_id", "")) == item_id:
			total += int(Dictionary(entry).get("quantity", 0))
	return total


func _test_signature_framework() -> void:
	var data := PlayerDataManager.new()
	data.load_all()
	var weapons := WeaponService.new(data)
	var player := PlayerState.create_default()
	_expect_equal(weapons.is_signature("w_oathkeeper"), true, "oathkeeper is flagged signature")
	_expect_equal(weapons.is_signature("w_kestrel_p9"), false, "regular weapons are not signature")
	_expect_equal(weapons.is_signature("nope"), false, "unknown weapons are not signature")
	var proof: Dictionary = {"type": "character_episode", "ref": "episode_oathkeeper"}
	var granted: Dictionary = weapons.grant_signature(player, "w_oathkeeper", proof)
	_expect_true(granted.get("ok", false), "signature grant succeeds with matching proof")
	_expect_true(not _find_instance(player, "w_oathkeeper", true).is_empty(), "signature weapon enters inventory")
	_expect_equal(weapons.grant_signature(player, "w_oathkeeper", proof).get("code"), "already_owned", "signature weapons are unique per life")
	_expect_equal(weapons.grant_signature(player, "w_oathkeeper", {"type": "character_episode", "ref": "wrong"}).get("code"), "invalid_proof", "wrong proof is rejected")
	_expect_equal(weapons.grant_signature(player, "w_oathkeeper", {}).get("code"), "invalid_proof", "missing proof is rejected")
	_expect_equal(weapons.grant_signature(player, "w_kestrel_p9", proof).get("code"), "not_signature", "regular weapons use the normal path")
	_expect_equal(weapons.grant_signature(player, "nope", proof).get("code"), "unknown_weapon", "unknown weapons are rejected")


func _test_combat_profile() -> void:
	var data := PlayerDataManager.new()
	data.load_all()
	var inventory := InventoryService.new(data)
	var weapons := WeaponService.new(data)
	var gear := GearService.new(data, weapons)
	var player := PlayerState.create_default()
	var bare: Dictionary = gear.equipped_combat_profile(player)
	_expect_equal(bare.get("action_id"), "training_basic_attack", "bare hands fall back to the training attack")
	_expect_equal(bare.get("damage_multiplier"), 1.0, "bare hands carry no damage bonus")
	weapons.create_instance(player, "w_kestrel_p9")
	inventory.equip(player, str(_find_instance(player, "w_kestrel_p9", true).get("instance_id", "")), "weapon")
	var armed: Dictionary = gear.equipped_combat_profile(player)
	_expect_equal(armed.get("action_id"), "gear_pistol_shot", "equipped pistol resolves its combat action")
	_expect_equal(armed.get("damage_type"), "kinetic", "profile carries the weapon damage type")
	_expect_equal(armed.get("armor_penetration"), 3.0, "profile carries weapon penetration")
	_expect_equal(armed.get("damage_multiplier"), 1.0, "pristine weapon carries no damage penalty")
	inventory.add_item(player, "a_street_weave")
	inventory.equip(player, str(_find_instance(player, "a_street_weave", true).get("instance_id", "")), "armor")
	var armored: Dictionary = gear.equipped_combat_profile(player)
	_expect_equal(armored.get("armor_value"), 4.0, "equipped armor contributes armor value")
	_expect_equal(Dictionary(armored.get("resistances", {})).get("kinetic"), 0.05, "equipped armor contributes resistances")


func _test_combat_bridge() -> void:
	var data := PlayerDataManager.new()
	var combat_data := CombatDataManager.new()
	combat_data.load_all()
	data.set_combat_data(combat_data)
	data.load_all()
	var inventory := InventoryService.new(data)
	var weapons := WeaponService.new(data)
	var gear := GearService.new(data, weapons)
	var life := LifeState.create_new(4404)
	var weapon_id: String = str(weapons.create_instance(life.player, "w_onom_exec").get("instance_id", ""))
	inventory.add_item(life.player, "ammo_pistol", 8)
	weapons.reload(life.player, weapon_id)
	inventory.equip(life.player, weapon_id, "weapon")
	inventory.add_item(life.player, "a_street_weave")
	inventory.equip(life.player, str(_find_instance(life.player, "a_street_weave", true).get("instance_id", "")), "armor")
	var encounter := CombatEncounterService.new(combat_data, ProgressionService.new(data), null, null, null, null, gear)
	var started: Dictionary = encounter.start_fixture(life, 77)
	_expect_true(started.get("ok", false), "equipped combat encounter starts")
	var simulator: CombatSimulator = started["simulator"]
	var actor: CombatActorState = simulator.actor("player")
	_expect_equal(actor.equipped_action_id, "gear_pistol_shot", "equipped weapon becomes the default combat action")
	_expect_equal(actor.base_damage_override, 28.0, "weapon base damage reaches combat")
	_expect_equal(actor.armor_penetration_override, 5.0, "weapon penetration reaches combat")
	_expect_equal(actor.armor, 5.0, "equipped armor adds to derived armor")
	_expect_equal(actor.ammo_remaining, 8, "loaded magazine reaches combat")
	simulator.submit_command("player", "attack", "enemy")
	simulator.advance_ticks(12)
	_expect_equal(actor.ammo_remaining, 7, "confirmed weapon contact consumes one round")
	var hit: Dictionary = {}
	for event: Dictionary in simulator.event_log:
		if str(event.get("event", "")) == "hit_confirmed":
			hit = event
			break
	_expect_equal(Dictionary(hit.get("breakdown", {})).get("penetration"), 5.0, "damage pipeline uses equipped penetration")
	simulator.resolved = true
	simulator.outcome = "victory"
	_expect_true(encounter.commit_result(life).get("ok", false), "combat result commits equipment state")
	_expect_equal(int(Dictionary(life.player.loadout["weapon"]).get("ammo_loaded", -1)), 7, "spent ammunition returns to the persistent weapon instance")


func _test_crafting() -> void:
	var data := PlayerDataManager.new()
	data.load_all()
	var inventory := InventoryService.new(data)
	var weapons := WeaponService.new(data)
	var economy := EconomyService.new()
	var crafting := CraftingService.new(data, inventory, economy)
	var life := LifeState.create_new(4141)
	var player: PlayerState = life.player
	life.economy["credits"] = 500
	inventory.add_item(player, "mat_chemical", 2)
	inventory.add_item(player, "mat_electronic", 1)
	var crafted: Dictionary = crafting.craft(player, life, "r_medkit")
	_expect_true(crafted.get("ok", false), "crafting succeeds with materials and credits")
	_expect_equal(_reserve_quantity(player, "medkit"), 1, "crafting produces the output")
	_expect_equal(_reserve_quantity(player, "mat_chemical"), 0, "crafting consumes materials")
	_expect_equal(int(life.economy.get("credits", 0)), 450, "crafting charges credits")
	_expect_equal(crafting.craft(player, life, "r_medkit").get("code"), "missing_materials", "crafting without materials is rejected")
	_expect_equal(int(life.economy.get("credits", 0)), 450, "rejected craft leaves credits intact")
	_expect_equal(crafting.craft(player, life, "nope").get("code"), "unknown_recipe", "unknown recipe is rejected")
	inventory.add_item(player, "mat_chemical", 2)
	inventory.add_item(player, "mat_electronic", 1)
	life.economy["credits"] = 10
	_expect_equal(crafting.craft(player, life, "r_medkit").get("code"), "insufficient_credits", "crafting without credits is rejected")
	_expect_equal(_reserve_quantity(player, "mat_chemical"), 2, "rejected craft leaves materials intact")

	life.economy["credits"] = 500
	inventory.add_item(player, "mat_mechanical", 2)
	var made: Dictionary = weapons.create_instance(player, "w_volk_snub")
	var snub_id: String = str(made.get("instance_id", ""))
	_find_instance(player, snub_id)["wear"] = 60
	var repaired: Dictionary = crafting.repair(player, life, snub_id)
	_expect_true(repaired.get("ok", false), "repair succeeds")
	_expect_equal(repaired.get("wear"), 35, "repair restores configured wear")
	_expect_equal(int(life.economy.get("credits", 0)), 450, "repair charges per restored point")
	_expect_equal(_reserve_quantity(player, "mat_mechanical"), 1, "repair consumes materials")
	_find_instance(player, snub_id)["wear"] = 0
	_expect_equal(crafting.repair(player, life, snub_id).get("code"), "nothing_to_repair", "pristine weapon needs no repair")
	inventory.add_item(player, "medkit")
	_expect_equal(crafting.repair(player, life, str(_find_instance(player, "medkit", true).get("instance_id", ""))).get("code"), "cannot_repair", "consumables cannot be repaired")

	inventory.add_item(player, "mod_internal_grip")
	var machete: Dictionary = weapons.create_instance(player, "w_street_machete")
	var machete_id: String = str(machete.get("instance_id", ""))
	_expect_true(weapons.install_mod(player, machete_id, str(_find_instance(player, "mod_internal_grip", true).get("instance_id", ""))).get("ok", false), "grip installs on bladed weapon")
	var dismantled: Dictionary = crafting.dismantle(player, snub_id)
	_expect_true(dismantled.get("ok", false), "dismantle succeeds")
	_expect_equal(_reserve_quantity(player, "mat_mechanical"), 2, "dismantle yields quality materials")
	_expect_true(_find_instance(player, snub_id).is_empty(), "dismantled weapon leaves inventory")
	var machete_dismantled: Dictionary = crafting.dismantle(player, machete_id)
	_expect_true(machete_dismantled.get("ok", false), "modded weapon dismantles")
	_expect_true(not _find_instance(player, "mod_internal_grip", true).is_empty(), "installed mods survive dismantle")
	inventory.add_item(player, "medkit")
	_expect_equal(crafting.dismantle(player, str(_find_instance(player, "medkit", true).get("instance_id", ""))).get("code"), "cannot_dismantle", "consumables cannot be dismantled")


func _find_instance(player: PlayerState, instance_id: String, by_definition: bool = false) -> Dictionary:
	for entry: Variant in player.inventory:
		var candidate: Dictionary = entry
		var key: String = str(candidate.get("definition_id", "")) if by_definition else str(candidate.get("instance_id", ""))
		if key == instance_id:
			return candidate
	for slot: Variant in player.loadout.keys():
		var equipped: Dictionary = player.loadout[slot]
		var key: String = str(equipped.get("definition_id", "")) if by_definition else str(equipped.get("instance_id", ""))
		if key == instance_id:
			return equipped
	return {}


func _copy_catalogs(target_dir: String) -> void:
	for catalog: String in ["attributes.json", "progression.json", "backgrounds.json", "starting_situations.json", "skills.json", "items.json", "derived_stats.json", "manufacturers.json", "weapons.json", "mods.json", "armor.json", "loot_tables.json", "recipes.json", "cyberware.json", "neural.json", "treatments.json", "clinics.json", "transitions.json", "local_maps.json", "npcs.json", "stealth.json", "locations.json", "map_routes.json", "travel_modes.json", "travel_events.json"]:
		var source: String = ProjectSettings.globalize_path("res://content/definitions/" + catalog)
		var target: String = ProjectSettings.globalize_path(target_dir + "/" + catalog)
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(target_dir))
		if DirAccess.copy_absolute(source, target) != OK:
			_failures += 1
			printerr("  copy %s: failed" % catalog)


func _read_json(path: String) -> Dictionary:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {}
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	return parsed if typeof(parsed) == TYPE_DICTIONARY else {}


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
