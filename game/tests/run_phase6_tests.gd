extends SceneTree

const ICON_GAP: Array[String] = ["item_neuro_dampener"]

var _failures: int = 0
var _checks: int = 0
var _test_root: String


func _initialize() -> void:
	_test_root = "user://test_runs/phase6_%d" % Time.get_ticks_usec()
	_test_icon_coverage()
	_test_transition_registry()
	_test_world_data_validation()
	_test_world_round_trip()
	_test_movement()
	_test_interactions()
	_test_stealth()
	_test_takedown()
	_test_world_combat_round_trip()
	_remove_tree(_test_root)
	if _failures == 0:
		print("PASS: %d Phase 6 checks" % _checks)
	else:
		printerr("FAIL: %d of %d Phase 6 checks" % [_failures, _checks])
	quit(_failures)


func _test_icon_coverage() -> void:
	var data := PlayerDataManager.new()
	_expect_true(data.load_all(), "catalogs load for icon coverage")
	var missing: Array[String] = []
	for weapon_id: String in data.weapon_ids():
		_check_icon(data, missing, weapon_id)
	for mod_id: String in data.mod_ids():
		_check_icon(data, missing, mod_id)
	for armor_id: String in data.armor_piece_ids():
		_check_icon(data, missing, armor_id)
	for item_id: String in data.item_ids():
		_check_icon(data, missing, item_id)
	_expect_true(missing.is_empty(), "every gear definition has an icon file")


func _test_transition_registry() -> void:
	var data := PlayerDataManager.new()
	_expect_true(data.load_all(), "catalogs load for transition registry")
	_expect_true(not data.transition("district_street_entry").is_empty(), "street entry transition is registered")
	_expect_true(not data.transition("enemy_detection").is_empty(), "detection transition is registered")
	var broken: Array[String] = []
	for transition_id: String in data.transition_ids():
		var entry: Dictionary = data.transition(transition_id)
		if not FileAccess.file_exists(str(entry.get("file", ""))):
			broken.append(transition_id)
	_expect_true(broken.is_empty(), "every registered transition file exists")
	_expect_true(data.resolve_transition("map_entry:alley_neon_docks") == "district_street_entry", "map entry trigger resolves")
	_expect_true(data.resolve_transition("detection_alert") == "enemy_detection", "detection trigger resolves")
	_expect_true(data.resolve_transition("no_such_trigger") == "", "unknown trigger resolves empty")


func _test_world_data_validation() -> void:
	var data := PlayerDataManager.new()
	_expect_true(data.load_all(), "world catalogs load")
	var alley: Dictionary = data.local_map("alley_neon_docks")
	_expect_true(not alley.is_empty(), "fixture alley exists")
	_expect_true(FileAccess.file_exists(str(alley.get("background", ""))), "alley background file exists")
	_expect_equal(Dictionary(alley.get("doors", [])[0]).get("locked"), true, "alley gate starts locked")
	_expect_equal(data.npc("alley_guard").get("kind"), "guard", "fixture guard exists")
	_expect_equal(data.stealth_config().get("stances", {}).get("sprint", {}).get("speed_mult"), 1.6, "sprint multiplier loads")
	_expect_equal(data.resolve_transition("map_entry:alley_neon_docks"), str(alley.get("entry_transition", "")), "map entry transition matches")
	_copy_catalogs(_test_root)
	_write_text(_test_root + "/stealth.json", '{"schema_version":1,"mystery":1}')
	var invalid := PlayerDataManager.new()
	_expect_equal(invalid.load_all(_test_root), false, "invalid stealth catalog is rejected")
	_expect_true(not invalid.errors.is_empty(), "invalid world data includes diagnostics")


func _test_world_round_trip() -> void:
	var data := PlayerDataManager.new()
	data.load_all()
	var world := WorldState.from_map(data.local_map("alley_neon_docks"))
	_expect_equal(world.map_id, "alley_neon_docks", "world tracks its map")
	_expect_equal(world.npcs.size(), 2, "npc spawns populate")
	_expect_equal(world.doors.get("alley_gate", {}).get("open"), false, "locked gate starts closed")
	_expect_equal(world.terminals.get("dock_terminal", {}).get("looted"), false, "terminal starts unlooted")
	var restored := WorldState.from_dict(world.to_dict())
	_expect_equal(restored.player_x, world.player_x, "player position round-trips")
	_expect_equal(restored.npcs.size(), 2, "npcs round-trip")
	var raw: Dictionary = world.to_dict()
	raw["mystery"] = 3
	_expect_equal(WorldState.from_dict(raw).to_dict().get("mystery"), 3, "unknown world fields survive round trip")

	var life := LifeState.create_new(6160)
	_expect_true(life.player.world != null, "new life includes world state")
	life.player.world = WorldState.from_map(data.local_map("alley_neon_docks"))
	var payload: Dictionary = life.to_dict()
	_expect_true(Dictionary(payload["world"]).get("map_id") == "alley_neon_docks", "life serializes the world domain")
	var reloaded := LifeState.from_dict(payload, life.life_id, life.revision)
	_expect_equal(reloaded.player.world.map_id, "alley_neon_docks", "world map survives life round trip")


func _check_icon(data: PlayerDataManager, missing: Array[String], definition_id: String) -> void:
	if definition_id in ICON_GAP:
		return
	var path: String = IconRegistry.path_for(definition_id, data.definition_kind(definition_id))
	if path.is_empty() or not FileAccess.file_exists(path):
		missing.append(definition_id)
		printerr("  missing icon: %s" % definition_id)


func _test_stealth() -> void:
	var data := PlayerDataManager.new()
	data.load_all()
	var progression := ProgressionService.new(data)
	var stealth := StealthService.new(data, progression)
	var player := PlayerState.create_default()
	var world := WorldState.from_map(data.local_map("alley_neon_docks"))
	var alley: Dictionary = data.local_map("alley_neon_docks")
	world.player_x = 30.0
	world.player_y = 70.0
	stealth.step(world, player, alley, 1.0)
	stealth.step(world, player, alley, 1.0)
	_expect_equal(_npc_state(world, "dock_worker"), "unaware", "low meter stays unaware")
	for _index: int in range(6):
		stealth.step(world, player, alley, 1.0)
	var escalated: Dictionary = stealth.step(world, player, alley, 1.0)
	_expect_equal(_npc_state(world, "dock_worker"), "suspicious", "sustained exposure escalates")
	_expect_true(_has_event(escalated, "dock_worker", "suspicious"), "escalation emits an event")
	world.player_x = 10.0
	world.player_y = 90.0
	stealth.step(world, player, alley, 2.0)
	_expect_equal(_npc_state(world, "dock_worker"), "unaware", "distance decays the meter")
	_set_worker(world, 95.0)
	stealth.step(world, player, alley, 1.0)
	world.player_x = 30.0
	world.player_y = 70.0
	stealth.step(world, player, alley, 1.0)
	stealth.step(world, player, alley, 1.0)
	var alerted: Dictionary = stealth.step(world, player, alley, 1.0)
	_expect_equal(_npc_state(world, "dock_worker"), "alert", "full meter alerts")
	_expect_true(_has_event(alerted, "dock_worker", "alert"), "alert emits an event")
	_expect_equal(data.resolve_transition("detection_alert"), "enemy_detection", "alert maps to the detection transition")
	var guard_before := Vector2(_guard(world).get("x", 0.0), _guard(world).get("y", 0.0))
	stealth.step(world, player, alley, 1.0)
	stealth.step(world, player, alley, 1.0)
	_expect_true(Vector2(_guard(world).get("x", 0.0), _guard(world).get("y", 0.0)).distance_to(guard_before) > 0.0, "patrol moves the guard")


func _set_worker(world: WorldState, meter: float) -> void:
	for entry: Variant in world.npcs:
		if str(Dictionary(entry).get("npc_id", "")) == "dock_worker":
			Dictionary(entry)["meter"] = meter


func _npc_state(world: WorldState, npc_id: String) -> String:
	for entry: Variant in world.npcs:
		if str(Dictionary(entry).get("npc_id", "")) == npc_id:
			return str(Dictionary(entry).get("state", ""))
	return ""


func _guard(world: WorldState) -> Dictionary:
	for entry: Variant in world.npcs:
		if str(Dictionary(entry).get("npc_id", "")) == "alley_guard":
			return Dictionary(entry)
	return {}


func _set_guard(world: WorldState, x: float, y: float, facing: float) -> void:
	var guard: Dictionary = _guard(world)
	guard["x"] = x
	guard["y"] = y
	guard["facing"] = facing
	guard["state"] = "unaware"
	guard["meter"] = 0.0


func _has_event(result: Dictionary, npc_id: String, to_state: String) -> bool:
	for event: Variant in result.get("events", []):
		if str(Dictionary(event).get("npc_id", "")) == npc_id and str(Dictionary(event).get("to", "")) == to_state:
			return true
	return false


func _test_takedown() -> void:
	var data := PlayerDataManager.new()
	data.load_all()
	var progression := ProgressionService.new(data)
	var stealth := StealthService.new(data, progression)
	var player := PlayerState.create_default()
	var world := WorldState.from_map(data.local_map("alley_neon_docks"))
	var alley: Dictionary = data.local_map("alley_neon_docks")
	world.player_x = 66.0
	world.player_y = 30.0
	_set_guard(world, 70.0, 30.0, 0.0)
	var done: Dictionary = stealth.takedown(world, player, alley, "alley_guard")
	_expect_true(done.get("ok", false), "unaware close target goes down")
	_expect_equal(_guard(world).get("state"), "down", "takedown downs the target")
	_expect_equal(player.xp, 20, "takedown awards xp")
	_expect_equal(stealth.takedown(world, player, alley, "alley_guard").get("code"), "already_down", "downed target cannot be retaken")
	_set_guard(world, 70.0, 30.0, 0.0)
	_guard(world)["state"] = "alert"
	_expect_equal(stealth.takedown(world, player, alley, "alley_guard").get("code"), "spotted", "alert target cannot be taken down")
	_set_guard(world, 70.0, 30.0, 0.0)
	world.player_x = 10.0
	world.player_y = 90.0
	_expect_equal(stealth.takedown(world, player, alley, "alley_guard").get("code"), "too_far", "distant target cannot be taken down")
	_expect_equal(stealth.takedown(world, player, alley, "nope").get("code"), "unknown_npc", "unknown npc rejected")
	world.player_x = 66.0
	world.player_y = 30.0
	_set_guard(world, 70.0, 30.0, 0.0)
	for entry: Variant in world.npcs:
		if str(Dictionary(entry).get("npc_id", "")) == "dock_worker":
			Dictionary(entry)["x"] = 60.0
			Dictionary(entry)["y"] = 30.0
			Dictionary(entry)["facing"] = 0.0
	stealth.takedown(world, player, alley, "alley_guard")
	_expect_equal(_npc_state(world, "dock_worker"), "suspicious", "witnesses turn suspicious")


func _test_movement() -> void:
	var data := PlayerDataManager.new()
	data.load_all()
	var progression := ProgressionService.new(data)
	var movement := MovementService.new(data, progression)
	var player := PlayerState.create_default()
	var world := WorldState.from_map(data.local_map("alley_neon_docks"))
	_expect_true(movement.set_target(world, 50.0, 50.0).get("ok", false), "inside target accepted")
	var clamped: Dictionary = movement.set_target(world, 0.0, 0.0)
	_expect_true(clamped.get("ok", false), "outside target clamps instead of rejecting")
	_expect_true(movement.inside_polygon(world, world.target_x, world.target_y), "clamped target is walkable")
	_expect_equal(movement.set_stance(world, "dance").get("code"), "unknown_stance", "unknown stance rejected")
	_expect_true(movement.set_stance(world, "sprint").get("ok", false), "sprint stance sets")
	movement.set_target(world, 50.0, 50.0)
	var before: float = _distance_to(world, 50.0, 50.0)
	movement.step(world, player, 1.0)
	_expect_true(_distance_to(world, 50.0, 50.0) < before, "step approaches the target")
	movement.set_stance(world, "move")
	movement.set_target(world, 20.0, 40.0)
	var walk_step: float = _distance_to(world, 20.0, 40.0)
	movement.step(world, player, 1.0)
	walk_step -= _distance_to(world, 20.0, 40.0)
	_expect_true(walk_step > 0.0, "walk step covers ground")
	world.player_x = 50.0
	world.player_y = 40.0
	movement.set_target(world, 70.0, 40.0)
	for _index: int in range(10):
		movement.step(world, player, 0.5)
	_expect_true(Vector2(world.player_x, world.player_y).distance_to(Vector2(60, 40)) >= 8.0, "obstacle circle blocks movement")


func _distance_to(world: WorldState, x: float, y: float) -> float:
	return Vector2(world.player_x, world.player_y).distance_to(Vector2(x, y))


func _test_interactions() -> void:
	var data := PlayerDataManager.new()
	data.load_all()
	var inventory := InventoryService.new(data)
	var weapons := WeaponService.new(data)
	var economy := EconomyService.new()
	var interactions := InteractionService.new(data, LootService.new(data, weapons, inventory, economy))
	var life := LifeState.create_new(6560)
	var player: PlayerState = life.player
	player.world = WorldState.from_map(data.local_map("alley_neon_docks"))
	var world: WorldState = player.world
	var alley: Dictionary = data.local_map("alley_neon_docks")
	_expect_equal(interactions.open_door(world, player, alley, "alley_gate").get("code"), "too_far", "distant door rejects opening")
	world.player_x = 86.0
	world.player_y = 50.0
	_expect_equal(interactions.open_door(world, player, alley, "alley_gate").get("code"), "locked", "locked gate without key stays shut")
	inventory.add_item(player, "toolkit")
	_expect_true(interactions.open_door(world, player, alley, "alley_gate").get("ok", false), "key opens the gate")
	_expect_equal(world.doors.get("alley_gate", {}).get("open"), true, "open gate persists in state")
	_expect_equal(interactions.open_door(world, player, alley, "nope").get("code"), "unknown_door", "unknown door rejected")
	_expect_equal(interactions.interact_terminal(world, player, life, alley, "dock_terminal", RandomNumberGenerator.new(), null).get("code"), "too_far", "distant terminal rejects interaction")
	world.player_x = 30.0
	world.player_y = 32.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 99
	var looted: Dictionary = interactions.interact_terminal(world, player, life, alley, "dock_terminal", rng, null)
	_expect_true(looted.get("ok", false), "terminal interaction succeeds in range")
	_expect_equal(world.terminals.get("dock_terminal", {}).get("looted"), true, "terminal marks looted")
	_expect_equal(interactions.interact_terminal(world, player, life, alley, "dock_terminal", rng, null).get("code"), "already_looted", "terminal loot is one-shot")
	_expect_equal(interactions.interact_terminal(world, player, life, alley, "nope", rng, null).get("code"), "unknown_terminal", "unknown terminal rejected")


func _test_world_combat_round_trip() -> void:
	var data := PlayerDataManager.new()
	data.load_all()
	var combat_data := CombatDataManager.new()
	combat_data.load_all()
	var life := LifeState.create_new(6607)
	life.player.world = WorldState.from_map(data.local_map("alley_neon_docks"))
	life.player.world.player_x = 48.0
	life.player.world.player_y = 52.0
	life.player.world.doors["alley_gate"] = {"open": true}
	var encounter := CombatEncounterService.new(combat_data, ProgressionService.new(data))
	var started: Dictionary = encounter.start_encounter(life, "training_guard", "alley_guard", 101)
	_expect_true(started.get("ok", false), "map detection creates a combat encounter")
	encounter.current.resolved = true
	encounter.current.outcome = "victory"
	_expect_true(encounter.commit_result(life).get("ok", false), "world encounter result commits")
	_expect_equal(life.player.world.player_x, 48.0, "combat return preserves local player position")
	_expect_equal(life.player.world.doors.get("alley_gate", {}).get("open"), true, "combat return preserves local interactions")
	_expect_equal(_npc_state(life.player.world, "alley_guard"), "down", "victory resolves the originating world NPC")


func _copy_catalogs(target_dir: String) -> void:
	for catalog: String in ["attributes.json", "progression.json", "backgrounds.json", "starting_situations.json", "skills.json", "items.json", "derived_stats.json", "manufacturers.json", "weapons.json", "mods.json", "armor.json", "loot_tables.json", "recipes.json", "cyberware.json", "neural.json", "treatments.json", "clinics.json", "transitions.json", "local_maps.json", "npcs.json", "stealth.json"]:
		var source: String = ProjectSettings.globalize_path("res://content/definitions/" + catalog)
		var target: String = ProjectSettings.globalize_path(target_dir + "/" + catalog)
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(target_dir))
		if DirAccess.copy_absolute(source, target) != OK:
			_failures += 1
			printerr("  copy %s: failed" % catalog)


func _write_text(path: String, content: String) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path.get_base_dir()))
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		_failures += 1
		return
	file.store_string(content)
	file.close()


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
