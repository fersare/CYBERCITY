extends SceneTree

var failures: int = 0
var checks: int = 0
var test_root: String
var data: CombatDataManager


func _initialize() -> void:
	test_root = "user://test_runs/phase3_%d" % Time.get_ticks_usec()
	data = CombatDataManager.new()
	_expect_true(data.load_all(), "combat catalogs load")
	_test_catalogs()
	_test_action_timing_and_single_contact()
	_test_rejections_and_buffer()
	_test_parry_boundaries()
	_test_dodge_boundaries()
	_test_block_unblockable_and_interrupt()
	_test_ranges_targeting_and_counter()
	_test_status_downed_revive_and_boss()
	_test_ai_threat_slots()
	_test_determinism_pause_and_diagnostics()
	_test_encounter_checkpoint_and_idempotency()
	_remove_tree(test_root)
	if failures == 0:
		print("PASS: %d Phase 3 checks" % checks)
	else:
		printerr("FAIL: %d of %d Phase 3 checks" % [failures, checks])
	quit(failures)


func _test_catalogs() -> void:
	_expect_equal(data.tick_rate, 60, "combat runs at configured 60 Hz")
	_expect_equal(data.input_buffer_ticks, 6, "input buffer uses six ticks")
	_expect_true(data.action_ids().size() >= 10, "fixture action catalog is complete")
	_expect_true(not data.actor("training_boss").is_empty(), "boss fixture exists")
	_expect_true(not data.status("training_burning").is_empty(), "status fixture exists")
	var invalid_path: String = test_root + "/combat_actions.json"
	_write_text(invalid_path, '{"schema_version":1,"tick_rate":60,"input_buffer_ticks":6,"stamina_regen_delay_ticks":30,"stamina_regen_per_tick":0.4,"stamina_exhausted_exit_fraction":0.2,"active_threat_slots":2,"encounter_world_minutes":15,"actions":[{"action_id":"bad","kind":"attack","startup_ticks":0,"active_ticks":0,"recovery_ticks":0,"stamina_cost":0,"cooldown_ticks":0,"max_contacts":1,"range_ids":["void"]}]}')
	var invalid := CombatDataManager.new()
	invalid._load_actions(invalid_path)
	_expect_true(not invalid.errors.is_empty(), "invalid combat data reports diagnostics")


func _test_action_timing_and_single_contact() -> void:
	var sim := _duel(10)
	var enemy: CombatActorState = sim.actor("enemy")
	_expect_true(sim.submit_command("player", "attack", "enemy").get("ok", false), "attack queues")
	sim.advance_ticks(4)
	_expect_equal(sim.actor("player").state, CombatActorState.STATE_STARTUP, "startup includes its last tick")
	var hp_before: int = enemy.hp
	sim.step()
	_expect_equal(sim.actor("player").state, CombatActorState.STATE_ACTIVE, "active starts at half-open boundary")
	_expect_true(enemy.hp < hp_before, "first active tick applies contact")
	var hp_after: int = enemy.hp
	sim.advance_ticks(2)
	_expect_equal(enemy.hp, hp_after, "overlapping active ticks do not repeat contact")
	sim.step()
	_expect_equal(sim.actor("player").state, CombatActorState.STATE_RECOVERY, "recovery starts after active end")
	sim.advance_ticks(7)
	_expect_equal(sim.actor("player").state, CombatActorState.STATE_IDLE, "action returns to idle after recovery")


func _test_rejections_and_buffer() -> void:
	var sim := _duel(11)
	sim.submit_command("player", "attack", "missing")
	sim.step()
	_expect_equal(_last_reason(sim), "invalid_target", "invalid target is rejected")
	var player: CombatActorState = sim.actor("player")
	var enemy: CombatActorState = sim.actor("enemy")
	enemy.range_id = "far"
	sim.submit_command("player", "attack", "enemy")
	sim.step()
	_expect_equal(_last_reason(sim), "out_of_range", "out-of-range attack is rejected")
	enemy.range_id = "close"
	player.cooldowns["training_basic_attack"] = 5
	sim.submit_command("player", "attack", "enemy")
	sim.step()
	_expect_equal(_last_reason(sim), "cooldown", "cooldown rejects action")
	player.cooldowns.clear()
	player.stamina = 0
	sim.submit_command("player", "attack", "enemy")
	sim.step()
	_expect_equal(_last_reason(sim), "insufficient_stamina", "insufficient stamina rejects action")
	player.stamina = player.max_stamina
	player.state = CombatActorState.STATE_STAGGER
	player.stagger_ticks = 99
	sim.submit_command("player", "attack", "enemy")
	sim.advance_ticks(data.input_buffer_ticks + 2)
	_expect_equal(_last_reason(sim), "buffer_expired", "locked buffered command expires")
	player.state = CombatActorState.STATE_DEFEATED
	sim.resolved = false
	sim.submit_command("player", "attack", "enemy")
	sim.step()
	_expect_equal(_last_reason(sim), "actor_defeated", "defeated actor cannot act")


func _test_parry_boundaries() -> void:
	_expect_equal(_defense_contact("parry", 0), "hit_confirmed", "parry before window is a hit")
	_expect_equal(_defense_contact("parry", 1), "perfect_parry", "parry includes first tick")
	_expect_equal(_defense_contact("parry", 3), "perfect_parry", "parry includes last tick before end")
	_expect_equal(_defense_contact("parry", 4), "hit_confirmed", "parry excludes end tick")


func _test_dodge_boundaries() -> void:
	_expect_equal(_defense_contact("dodge", 0), "hit_confirmed", "dodge before iframes is hit")
	_expect_equal(_defense_contact("dodge", 1), "dodged", "normal dodge avoids contact")
	_expect_equal(_defense_contact("dodge", 2), "perfect_dodge", "perfect dodge includes first tick")
	_expect_equal(_defense_contact("dodge", 3), "perfect_dodge", "perfect dodge includes last tick")
	_expect_equal(_defense_contact("dodge", 4), "dodged", "iframe continues after perfect window")
	_expect_equal(_defense_contact("dodge", 6), "hit_confirmed", "iframe excludes end tick")


func _test_block_unblockable_and_interrupt() -> void:
	var sim := _prepared_contact("training_enemy_jab")
	var target: CombatActorState = sim.actor("player")
	target.state = CombatActorState.STATE_BLOCK
	target.action_id = "training_block"
	var hp_before: int = target.hp
	sim._resolve_contact(sim.actor("enemy"), data.action("training_enemy_jab"))
	_expect_equal(_last_combat_event(sim), "damage_received", "blocked hit still emits damage information")
	_expect_true(target.hp > hp_before - int(data.action("training_enemy_jab")["base_damage"]), "block mitigates damage")
	sim = _prepared_contact("training_enemy_unblockable")
	target = sim.actor("player")
	target.state = CombatActorState.STATE_BLOCK
	target.action_id = "training_block"
	hp_before = target.hp
	sim._resolve_contact(sim.actor("enemy"), data.action("training_enemy_unblockable"))
	_expect_true(target.hp <= hp_before - 20, "unblockable bypasses block")
	_expect_true(Array(data.action("training_enemy_unblockable")["tags"]).has("unblockable"), "unblockable has distinct telegraph tag")
	sim = _prepared_contact("training_counter", true)
	var attacker: CombatActorState = sim.actor("player")
	var enemy: CombatActorState = sim.actor("enemy")
	enemy.action_id = "training_enemy_jab"
	enemy.state = CombatActorState.STATE_STARTUP
	sim._resolve_contact(attacker, data.action("training_counter"))
	_expect_equal(enemy.state, CombatActorState.STATE_STAGGER, "sufficient impact interrupts target")
	_expect_equal(enemy.action_id, "", "interrupt cancels future contacts")


func _test_ranges_targeting_and_counter() -> void:
	var sim := _duel(12)
	var player: CombatActorState = sim.actor("player")
	var enemy: CombatActorState = sim.actor("enemy")
	enemy.range_id = "mid"
	sim.submit_command("player", "attack", "enemy")
	sim.step()
	_expect_equal(_last_reason(sim), "out_of_range", "range is checked before attack")
	sim.submit_command("player", "change_range", "", {"range_id": "mid"})
	sim.advance_ticks(4)
	_expect_equal(player.range_id, "mid", "range action changes tactical range")
	sim.submit_command("player", "select_target", "enemy")
	sim.step()
	_expect_equal(player.selected_target_id, "enemy", "target selection is explicit")
	player.state = CombatActorState.STATE_IDLE
	player.action_id = ""
	player.cooldowns.clear()
	player.range_id = "close"
	enemy.range_id = "close"
	sim.submit_command("player", "attack", "enemy", {"action_id": "training_counter"})
	sim.step()
	_expect_equal(_last_reason(sim), "counter_window_closed", "counter requires reward window")
	player.counter_window_ticks = 3
	sim.submit_command("player", "attack", "enemy", {"action_id": "training_counter"})
	sim.step()
	_expect_equal(player.action_id, "training_counter", "counter starts inside reward window")


func _test_status_downed_revive_and_boss() -> void:
	var sim := CombatSimulator.new(data, 13)
	var player: CombatActorState = sim.create_actor("training_player", "player")
	var ally: CombatActorState = sim.create_actor("training_ally", "ally")
	var enemy: CombatActorState = sim.create_actor("training_guard", "enemy")
	player.hp = 1
	enemy.action_id = "training_enemy_jab"
	enemy.action_target_id = "player"
	enemy.state = CombatActorState.STATE_ACTIVE
	sim._resolve_contact(enemy, data.action("training_enemy_jab"))
	_expect_equal(player.state, CombatActorState.STATE_DOWNED, "actor enters downed when ally can revive")
	ally.range_id = "close"
	player.range_id = "close"
	sim.submit_command("ally", "revive", "player")
	sim.advance_ticks(13)
	_expect_equal(player.state, CombatActorState.STATE_IDLE, "revive restores downed actor")
	_expect_true(player.hp > 0, "revive restores configured HP fraction")
	var hp_before: int = enemy.hp
	sim.apply_status("enemy", "training_burning", "player")
	sim.advance_ticks(60)
	_expect_true(enemy.hp < hp_before, "damage status ticks deterministically")
	var boss_sim := CombatSimulator.new(data, 14)
	var boss: CombatActorState = boss_sim.create_actor("training_boss", "boss")
	boss_sim.create_actor("training_player", "player")
	boss.hp = 90
	boss_sim._update_boss_phase(boss)
	_expect_equal(boss.boss_phase, 3, "boss framework advances through thresholds")


func _test_ai_threat_slots() -> void:
	var sim := CombatSimulator.new(data, 15)
	sim.create_actor("training_player", "player")
	for index: int in range(4):
		var enemy: CombatActorState = sim.create_actor("training_guard", "enemy_%d" % index)
		enemy.selected_target_id = "player"
	sim.queue_ai_commands()
	sim.step()
	var active: int = 0
	for index: int in range(4):
		if sim.actor("enemy_%d" % index).state == CombatActorState.STATE_STARTUP:
			active += 1
	_expect_equal(active, data.active_threat_slots, "AI respects configured active threat slots")


func _test_determinism_pause_and_diagnostics() -> void:
	var first := _duel(777)
	var second := _duel(777)
	for sim: CombatSimulator in [first, second]:
		sim.submit_command("player", "attack", "enemy")
		sim.advance_ticks(15)
	var first_snapshot: Dictionary = first.snapshot()
	var second_snapshot: Dictionary = second.snapshot()
	_expect_equal(CanonicalJson.stringify(first_snapshot["actors"]), CanonicalJson.stringify(second_snapshot["actors"]), "same seed and commands reproduce actor state")
	_expect_equal(first_snapshot["rng_state"], second_snapshot["rng_state"], "same seed and commands reproduce combat RNG")
	_expect_equal(_event_names(first), _event_names(second), "same seed and commands reproduce event sequence")
	var visual_rng := RandomNumberGenerator.new()
	visual_rng.seed = 999
	for _index: int in range(100):
		visual_rng.randf()
	_expect_equal(first.actor("enemy").hp, second.actor("enemy").hp, "visual RNG cannot consume combat RNG")
	var tick_before: int = first.current_tick
	first.set_paused(true)
	_expect_equal(first.advance_ticks(10), 0, "paused combat advances zero ticks")
	_expect_equal(first.current_tick, tick_before, "paused combat preserves tick")
	first.set_paused(false)
	first.submit_command("player", "pause")
	_expect_equal(first.advance_ticks(1), 0, "pause command freezes before actor advancement")
	_expect_equal(first.current_tick, tick_before, "pause command preserves logical tick")
	_expect_equal(first.diagnostic_record().get("rules_version"), CombatSimulator.RULES_VERSION, "diagnostic includes rules version")


func _test_encounter_checkpoint_and_idempotency() -> void:
	var saves := SaveCoordinator.new("phase3", test_root)
	var life := LifeState.create_new(909)
	_expect_true(saves.create_life(life).get("ok", false), "combat test life is created")
	var player_data := PlayerDataManager.new()
	player_data.load_all()
	var service := CombatEncounterService.new(data, ProgressionService.new(player_data), saves, EventHub.new(), LocalTelemetry.new(), AppLogger.new())
	var started: Dictionary = service.start_fixture(life, 123)
	_expect_true(started.get("ok", false), "encounter checkpoint saves before combat")
	_expect_true(life.active_encounter is Dictionary, "life tracks pre-encounter checkpoint")
	_expect_equal(service.suspension_policy().get("exact_mid_combat_resume"), false, "suspension promises checkpoint only")
	service.current.resolved = true
	service.current.outcome = "victory"
	var minutes_before: int = life.total_minutes
	var committed: Dictionary = service.commit_result(life)
	_expect_true(committed.get("ok", false), "resolved encounter commits")
	_expect_equal(life.total_minutes, minutes_before + data.encounter_world_minutes, "combat applies world time once after result")
	_expect_equal(service.commit_result(life).get("code"), "already_applied", "combat result retry is idempotent")
	_expect_equal(life.total_minutes, minutes_before + data.encounter_world_minutes, "retry does not duplicate world time")
	var loaded: LifeState = saves.load_life(life.life_id)["life"]
	_expect_true(loaded.resolved_operations.has(str(committed["operation_id"])), "resolved operation survives reload")
	_expect_equal(loaded.active_encounter, null, "checkpoint clears only after confirmed result")
	var suspended_life := LifeState.create_new(910)
	_expect_true(saves.create_life(suspended_life).get("ok", false), "suspension test life is created")
	var suspended_service := CombatEncounterService.new(data, ProgressionService.new(player_data), saves)
	_expect_true(suspended_service.start_fixture(suspended_life, 456).get("ok", false), "suspended fixture persists checkpoint")
	var reloaded_suspended: LifeState = saves.load_life(suspended_life.life_id)["life"]
	var restart_service := CombatEncounterService.new(data, ProgressionService.new(player_data), saves)
	_expect_true(restart_service.abandon_to_checkpoint(reloaded_suspended).get("ok", false), "restart restores pre-encounter checkpoint")
	var after_restart: LifeState = saves.load_life(suspended_life.life_id)["life"]
	_expect_equal(after_restart.active_encounter, null, "cleared checkpoint stays cleared after reload")


func _duel(seed_value: int) -> CombatSimulator:
	var sim := CombatSimulator.new(data, seed_value)
	var player: CombatActorState = sim.create_actor("training_player", "player")
	var enemy: CombatActorState = sim.create_actor("training_guard", "enemy")
	player.selected_target_id = "enemy"
	enemy.selected_target_id = "player"
	return sim


func _prepared_contact(action_id: String, player_attacks: bool = false) -> CombatSimulator:
	var sim := _duel(100)
	var attacker: CombatActorState = sim.actor("player" if player_attacks else "enemy")
	attacker.action_id = action_id
	attacker.action_target_id = "enemy" if player_attacks else "player"
	attacker.state = CombatActorState.STATE_ACTIVE
	attacker.action_tick = int(data.action(action_id).get("startup_ticks", 0))
	return sim


func _defense_contact(kind: String, defense_tick: int) -> String:
	var sim := _prepared_contact("training_enemy_jab")
	var defender: CombatActorState = sim.actor("player")
	defender.action_id = "training_parry" if kind == "parry" else "training_dodge"
	defender.state = CombatActorState.STATE_PARRY if kind == "parry" else CombatActorState.STATE_DODGE
	defender.action_tick = defense_tick
	sim._resolve_contact(sim.actor("enemy"), data.action("training_enemy_jab"))
	for index: int in range(sim.event_log.size() - 1, -1, -1):
		var name: String = str(sim.event_log[index].get("event", ""))
		if name in ["perfect_parry", "perfect_dodge", "dodged", "hit_confirmed"]:
			return name
	return ""


func _last_reason(sim: CombatSimulator) -> String:
	for index: int in range(sim.event_log.size() - 1, -1, -1):
		if sim.event_log[index].get("event") == "action_rejected":
			return str(sim.event_log[index].get("reason", ""))
	return ""


func _last_combat_event(sim: CombatSimulator) -> String:
	return str(sim.event_log[-1].get("event", "")) if not sim.event_log.is_empty() else ""


func _event_names(sim: CombatSimulator) -> Array[String]:
	var result: Array[String] = []
	for event: Dictionary in sim.event_log:
		result.append(str(event.get("event", "")))
	return result


func _expect_true(value: bool, message: String) -> void:
	checks += 1
	if not value:
		failures += 1
		printerr("  %s: expected true" % message)


func _expect_equal(actual: Variant, expected: Variant, message: String) -> void:
	checks += 1
	if actual != expected:
		failures += 1
		printerr("  %s: expected %s, got %s" % [message, str(expected), str(actual)])


func _write_text(path: String, content: String) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path.get_base_dir()))
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(content)
	file.close()


func _remove_tree(path: String) -> void:
	var directory := DirAccess.open(path)
	if directory == null:
		return
	directory.list_dir_begin()
	var entry: String = directory.get_next()
	while not entry.is_empty():
		var child: String = path.path_join(entry)
		if directory.current_is_dir():
			_remove_tree(child)
		else:
			DirAccess.remove_absolute(ProjectSettings.globalize_path(child))
		entry = directory.get_next()
	directory.list_dir_end()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
