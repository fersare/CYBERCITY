extends SceneTree

var _failures: int = 0
var _checks: int = 0
var _test_root: String


func _initialize() -> void:
	_test_root = "user://test_runs/phase5_%d" % Time.get_ticks_usec()
	_test_neural_data_validation()
	_test_neural_round_trip()
	_test_cyberware_install()
	_test_neural_dynamics()
	_test_overclock()
	_test_combat_neural_bridge()
	_test_treatments()
	_remove_tree(_test_root)
	if _failures == 0:
		print("PASS: %d Phase 5 checks" % _checks)
	else:
		printerr("FAIL: %d of %d Phase 5 checks" % [_failures, _checks])
	quit(_failures)


func _test_neural_data_validation() -> void:
	var data := PlayerDataManager.new()
	_expect_true(data.load_all(), "neural catalogs load")
	_expect_equal(data.cyberware("cw_reflex_accelerator").get("slot"), "neural", "fixture cyberware exists")
	_expect_true(not data.treatment("neural_therapy").is_empty(), "fixture treatment exists")
	_expect_equal(data.clinic("clinic_street_ripper").get("tags", []).has("illegal"), true, "street clinic is illegal")
	_expect_equal(data.item("item_neuro_dampener").get("stackable"), true, "neural medication is stackable")
	_expect_true(not data.manufacturer("mfg_frsare").is_empty(), "neural manufacturer exists")
	_expect_true(not data.neural_config().is_empty(), "neural tuning loads")
	_expect_equal(data.item("cw_reflex_accelerator").get("slot"), "neural", "cyberware resolves through unified item lookup")
	_copy_catalogs(_test_root)
	_write_text(_test_root + "/cyberware.json", '{"schema_version":1,"cyberware":[{"cyberware_id":"bad","label_key":"bad","mystery":1}]}')
	var invalid := PlayerDataManager.new()
	_expect_equal(invalid.load_all(_test_root), false, "invalid cyberware catalog is rejected")
	_expect_true(not invalid.errors.is_empty(), "invalid neural data includes diagnostics")


func _test_neural_round_trip() -> void:
	var neural := NeuralState.create_default()
	_expect_equal(neural.stress, 0.0, "neural state starts calm")
	_expect_equal(neural.degradation, 0.0, "neural state starts pristine")
	_expect_equal(neural.overclock_active(), false, "overclock starts inactive")
	_expect_equal(neural.cyberware.is_empty(), true, "no cyberware installed initially")
	neural.stress = 25.0
	var restored := NeuralState.from_dict(neural.to_dict())
	_expect_equal(restored.stress, 25.0, "stress round-trips")
	var raw: Dictionary = neural.to_dict()
	raw["mystery"] = 7
	_expect_equal(NeuralState.from_dict(raw).to_dict().get("mystery"), 7, "unknown neural fields survive round trip")

	var life := LifeState.create_new(5150)
	_expect_true(life.player.neural != null, "new life includes neural state")
	_expect_true(life.to_dict()["neural"] is Dictionary, "life serializes the neural domain")
	var payload: Dictionary = life.to_dict()
	Dictionary(payload["neural"])["stress"] = 40.0
	var reloaded := LifeState.from_dict(payload, life.life_id, life.revision)
	_expect_equal(reloaded.player.neural.stress, 40.0, "neural stress survives life round trip")


func _test_cyberware_install() -> void:
	var data := PlayerDataManager.new()
	data.load_all()
	var economy := EconomyService.new()
	var progression := ProgressionService.new(data)
	var neural_service := NeuralService.new(data, economy, progression)
	var inventory := InventoryService.new(data)
	var life := LifeState.create_new(5350)
	var player: PlayerState = life.player
	life.economy["credits"] = 5000
	var reflex_id: String = str(inventory.add_item(player, "cw_reflex_accelerator").get("instance_id", ""))
	var installed: Dictionary = neural_service.install(player, life, reflex_id, "clinic_street_ripper")
	_expect_true(installed.get("ok", false), "cyberware install succeeds")
	_expect_true(player.neural.cyberware.has("neural"), "installed ware occupies its slot")
	_expect_equal(int(life.economy.get("credits", 0)), 4900, "install charges the quality fee")
	var firewall_id: String = str(inventory.add_item(player, "cw_neural_firewall").get("instance_id", ""))
	_expect_equal(neural_service.install(player, life, firewall_id, "clinic_street_ripper").get("code"), "slot_occupied", "occupied slot rejects a second install")
	_expect_equal(neural_service.install(player, life, "nope", "clinic_street_ripper").get("code"), "cyberware_not_owned", "unowned cyberware instance is rejected")
	var optical_id: String = str(inventory.add_item(player, "cw_optical_camo").get("instance_id", ""))
	_expect_equal(neural_service.install(player, life, optical_id, "nope").get("code"), "unknown_clinic", "unknown clinic is rejected")
	_expect_equal(neural_service.remove(player, life, "optical", "clinic_street_ripper").get("code"), "nothing_to_remove", "empty slot has nothing to remove")
	var removed: Dictionary = neural_service.remove(player, life, "neural", "clinic_street_ripper")
	_expect_true(removed.get("ok", false), "removal succeeds")
	_expect_true(player.neural.cyberware.is_empty(), "removed slot is freed")
	_expect_true(not _find_cyberware(player, "cw_reflex_accelerator").is_empty(), "removed ware returns to inventory")
	_expect_equal(int(life.economy.get("credits", 0)), 4850, "removal charges the removal fee")
	var interrupt_id: String = str(inventory.add_item(player, "cw_neural_interrupt").get("instance_id", ""))
	var illegal: Dictionary = neural_service.install(player, life, interrupt_id, "clinic_corpo_care")
	_expect_equal(illegal.get("code"), "illegal_not_allowed", "legal clinic rejects illegal ware")
	_expect_true(neural_service.install(player, life, interrupt_id, "clinic_street_ripper").get("ok", false), "street clinic installs illegal ware")
	var drone_id: String = str(inventory.add_item(player, "cw_combat_drone").get("instance_id", ""))
	_expect_true(neural_service.install(player, life, drone_id, "clinic_street_ripper").get("ok", false), "clashing ware still installs")
	_expect_equal(player.neural.stress, 5.0, "clash applies stress on install")
	var report: Dictionary = neural_service.load_report(player)
	_expect_equal(report.get("load"), 44.0, "each clashing piece carries the flat load bonus")
	_expect_equal(report.get("zone"), "green", "moderate load stays green")
	life.economy["credits"] = 0
	_expect_equal(neural_service.install(player, life, optical_id, "clinic_street_ripper").get("code"), "insufficient_credits", "install without credits is rejected")
	_test_unrestricted_modes(neural_service, data)


func _test_neural_dynamics() -> void:
	var data := PlayerDataManager.new()
	data.load_all()
	var neural_service := NeuralService.new(data, EconomyService.new(), ProgressionService.new(data))
	var player := PlayerState.create_default()
	var stressed: Dictionary = neural_service.add_stress(player, 30.0)
	_expect_equal(player.neural.stress, 30.0, "stress accumulates")
	_expect_equal(stressed.get("state"), "stable", "low NIDS stays stable")
	player.neural.degradation = 50.0
	_expect_equal(neural_service.nids(player).get("state"), "strained", "degradation drives the NIDS band")
	var rested: Dictionary = neural_service.rest(player, 8)
	_expect_true(rested.get("ok", false), "rest succeeds")
	_expect_true(absf(player.neural.stress - 21.2) < 0.01, "rest recovers by recovery stat and hours")
	_expect_equal(neural_service.rest(player, 0).get("code"), "invalid_hours", "zero hours rejected")
	_expect_equal(neural_service.rest(player, 9).get("code"), "invalid_hours", "overlong rest rejected")


func _test_overclock() -> void:
	var data := PlayerDataManager.new()
	data.load_all()
	var neural_service := NeuralService.new(data, EconomyService.new(), ProgressionService.new(data))
	var player := PlayerState.create_default()
	var started: Dictionary = neural_service.overclock_start(player, 1000)
	_expect_true(started.get("ok", false), "overclock starts below thresholds")
	_expect_equal(started.get("until"), 1030, "overclock lasts the configured duration")
	_expect_equal(player.neural.stress, 15.0, "overclock start applies stress")
	_expect_equal(player.neural.degradation, 2.0, "overclock start applies degradation")
	_expect_equal(neural_service.overclock_start(player, 1000).get("code"), "overclock_active", "double overclock rejected")
	_expect_true(player.neural.overclock_active(), "overclock flag is set")
	_expect_equal(neural_service.tick(player, 1029).get("expired"), false, "overclock holds before expiry")
	_expect_equal(neural_service.tick(player, 1030).get("expired"), true, "overclock expires at its minute")
	_expect_equal(player.neural.overclock_active(), false, "expiry clears the flag")
	player.neural.stress = 80.0
	_expect_equal(neural_service.overclock_start(player, 2000).get("code"), "stress_too_high", "high stress blocks overclock")
	player.neural.stress = 0.0
	player.neural.degradation = 90.0
	_expect_equal(neural_service.overclock_start(player, 2000).get("code"), "overclock_locked", "fractured state locks overclock")
	_expect_true(neural_service.overclock_stop(player).get("ok", false), "manual stop succeeds")


func _test_combat_neural_bridge() -> void:
	var data := PlayerDataManager.new()
	var combat_data := CombatDataManager.new()
	combat_data.load_all()
	data.set_combat_data(combat_data)
	data.load_all()
	var progression := ProgressionService.new(data)
	var neural_service := NeuralService.new(data, EconomyService.new(), progression)
	var collapsed := LifeState.create_new(5501)
	collapsed.player.neural.degradation = 100.0
	collapsed.player.neural.stress = 100.0
	for cyberware_id: String in data.cyberware_ids():
		var definition: Dictionary = data.cyberware(cyberware_id)
		var slot: String = str(definition.get("slot", ""))
		if not collapsed.player.neural.cyberware.has(slot):
			collapsed.player.neural.cyberware[slot] = {"instance_id": LifeState.create_id(), "definition_id": cyberware_id, "quantity": 1, "mode": "safe"}
	var encounter := CombatEncounterService.new(combat_data, progression, null, null, null, null, null, neural_service)
	_expect_equal(encounter.start_fixture(collapsed).get("code"), "neural_critical", "NIDS collapse blocks entering combat")
	var life := LifeState.create_new(5502)
	neural_service.overclock_start(life.player, life.total_minutes)
	var started: Dictionary = encounter.start_fixture(life, 91)
	_expect_true(started.get("ok", false), "stable overclocked player can enter combat")
	var simulator: CombatSimulator = started["simulator"]
	var actor: CombatActorState = simulator.actor("player")
	_expect_true(absf(actor.damage_multiplier - 1.15) < 0.001, "active overclock modifies combat damage")
	var expected_dodge: float = float(progression.derived_stats(life.player).get("dodge_cost", 18.0)) * 0.9
	_expect_true(absf(float(actor.action_cost_overrides.get("training_dodge", 0.0)) - expected_dodge) < 0.001, "active overclock modifies dodge cost")
	encounter.current.resolved = true
	encounter.current.outcome = "victory"
	_expect_true(encounter.commit_result(life).get("ok", false), "combat result commits neural consequences")
	_expect_equal(life.player.neural.stress, 23.0, "combat adds configured neural stress exactly once")


func _test_treatments() -> void:
	var data := PlayerDataManager.new()
	data.load_all()
	var inventory := InventoryService.new(data)
	var treatments := TreatmentService.new(data, inventory, EconomyService.new())
	var life := LifeState.create_new(5550)
	var player: PlayerState = life.player
	life.economy["credits"] = 5000
	inventory.add_item(player, "item_neuro_dampener")
	player.neural.stress = 50.0
	var medicated: Dictionary = treatments.apply(player, life, "medication_dampener")
	_expect_true(medicated.get("ok", false), "medication succeeds with the item")
	_expect_equal(player.neural.stress, 20.0, "medication relieves stress")
	_expect_equal(_reserve_dampeners(player), 0, "medication consumes the item")
	_expect_equal(treatments.apply(player, life, "medication_dampener").get("code"), "missing_item", "medication without the item is rejected")
	player.neural.degradation = 30.0
	var therapy: Dictionary = treatments.apply(player, life, "neural_therapy", "clinic_street_ripper")
	_expect_true(therapy.get("ok", false), "therapy succeeds at an offering clinic")
	_expect_equal(player.neural.degradation, 25.0, "therapy reduces degradation")
	_expect_equal(int(life.economy.get("credits", 0)), 4200, "therapy charges credits")
	player.neural.degradation = 22.0
	treatments.apply(player, life, "neural_therapy", "clinic_street_ripper")
	_expect_equal(player.neural.degradation, 20.0, "therapy respects its floor")
	_expect_equal(treatments.apply(player, life, "deep_reset", "clinic_street_ripper").get("code"), "clinic_not_offered", "reset outside frsare is rejected")
	_expect_equal(treatments.apply(player, life, "deep_reset").get("code"), "clinic_required", "reset without clinic is rejected")
	player.neural.degradation = 40.0
	var reset: Dictionary = treatments.apply(player, life, "deep_reset", "clinic_frsare_center")
	_expect_true(reset.get("ok", false), "reset succeeds at frsare")
	_expect_equal(player.neural.degradation, 20.0, "reset reduces degradation deeply")
	life.economy["credits"] = 100
	player.neural.degradation = 40.0
	_expect_equal(treatments.apply(player, life, "neural_therapy", "clinic_street_ripper").get("code"), "insufficient_credits", "therapy without credits is rejected")
	_expect_equal(player.neural.degradation, 40.0, "rejected therapy leaves degradation intact")
	_expect_equal(treatments.apply(player, life, "nope").get("code"), "unknown_treatment", "unknown treatment is rejected")
	inventory.add_item(player, "mat_chemical", 2)
	life.economy["credits"] = 2000
	player.neural.degradation = 30.0
	player.neural.stress = 10.0
	var veil: Dictionary = treatments.apply(player, life, "red_veil_experimental", "clinic_red_veil")
	_expect_true(veil.get("ok", false), "red veil treatment succeeds with materials")
	_expect_equal(player.neural.degradation, 18.0, "red veil reduces degradation")
	_expect_equal(player.neural.stress, 40.0, "red veil spikes stress")
	life.economy["credits"] = 2000
	_expect_equal(treatments.apply(player, life, "red_veil_experimental", "clinic_red_veil").get("code"), "missing_materials", "red veil without materials is rejected")


func _reserve_dampeners(player: PlayerState) -> int:
	var total: int = 0
	for entry: Variant in player.inventory:
		if str(Dictionary(entry).get("definition_id", "")) == "item_neuro_dampener":
			total += int(Dictionary(entry).get("quantity", 0))
	return total


func _test_unrestricted_modes(neural_service: NeuralService, data: PlayerDataManager) -> void:
	var fresh := LifeState.create_new(5351)
	fresh.economy["credits"] = 5000
	var inventory := InventoryService.new(data)
	var reflex_id: String = str(inventory.add_item(fresh.player, "cw_reflex_accelerator").get("instance_id", ""))
	neural_service.install(fresh.player, fresh, reflex_id, "clinic_street_ripper")
	var toggled: Dictionary = neural_service.toggle_mode(fresh.player, "neural")
	_expect_true(toggled.get("ok", false), "unrestricted toggle succeeds")
	_expect_equal(toggled.get("mode"), "unrestricted", "mode switches to unrestricted")
	_expect_equal(fresh.player.neural.stress, 10.0, "unrestricted toggle applies stress")
	_expect_equal(neural_service.toggle_mode(fresh.player, "neural").get("mode"), "safe", "mode switches back to safe")
	_expect_equal(neural_service.toggle_mode(fresh.player, "optical").get("code"), "no_ware_in_slot", "empty slot has no mode to toggle")
	var plain := LifeState.create_new(5352)
	plain.economy["credits"] = 5000
	var firewall_id: String = str(inventory.add_item(plain.player, "cw_neural_firewall").get("instance_id", ""))
	neural_service.install(plain.player, plain, firewall_id, "clinic_street_ripper")
	_expect_equal(neural_service.toggle_mode(plain.player, "neural").get("code"), "no_unrestricted_mode", "ware without modes cannot toggle")


func _find_cyberware(player: PlayerState, cyberware_id: String) -> Dictionary:
	for entry: Variant in player.inventory:
		if str(Dictionary(entry).get("definition_id", "")) == cyberware_id:
			return Dictionary(entry)
	return {}


func _copy_catalogs(target_dir: String) -> void:
	for catalog: String in ["attributes.json", "progression.json", "backgrounds.json", "starting_situations.json", "skills.json", "items.json", "derived_stats.json", "manufacturers.json", "weapons.json", "mods.json", "armor.json", "loot_tables.json", "recipes.json", "cyberware.json", "neural.json", "treatments.json", "clinics.json"]:
		var source: String = ProjectSettings.globalize_path("res://content/definitions/" + catalog)
		var target: String = ProjectSettings.globalize_path(target_dir + "/" + catalog)
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(target_dir))
		if DirAccess.copy_absolute(source, target) != OK:
			_failures += 1
			printerr("  copy %s: failed" % catalog)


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
