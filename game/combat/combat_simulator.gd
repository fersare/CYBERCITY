class_name CombatSimulator
extends RefCounted

const RULES_VERSION: String = "phase_7_integrated_v1"

var data: CombatDataManager
var current_tick: int = 0
var paused: bool = false
var resolved: bool = false
var outcome: String = ""
var encounter_id: String = ""
var encounter_seed: int = 0
var actors: Dictionary = {}
var event_log: Array[Dictionary] = []
var command_log: Array[Dictionary] = []
var event_hub: EventHub
var scene_mode := false
var controlled_actor_id := "player"

var _commands: Array[Dictionary] = []
var _command_sequence: int = 0
var _rng := RandomNumberGenerator.new()


func _init(combat_data: CombatDataManager, seed_value: int = 1, hub: EventHub = null) -> void:
	data = combat_data
	encounter_seed = seed_value
	encounter_id = LifeState.create_id()
	event_hub = hub
	_rng.seed = seed_value


func add_actor(actor: CombatActorState) -> bool:
	if actor == null or actor.actor_id.is_empty() or actors.has(actor.actor_id):
		return false
	actors[actor.actor_id] = actor
	return true


func create_actor(definition_id: String, unique_actor_id: String = "") -> CombatActorState:
	var definition: Dictionary = data.actor(definition_id)
	if definition.is_empty():
		return null
	var actor := CombatActorState.from_definition(definition, unique_actor_id)
	add_actor(actor)
	return actor


func actor(actor_id: String) -> CombatActorState:
	return actors.get(actor_id) as CombatActorState


func submit_command(actor_id: String, command_type: String, target_id: String = "", payload: Dictionary = {}) -> Dictionary:
	if resolved or paused: return {"ok":false,"code":"encounter_inactive"}
	var combatant: CombatActorState = actor(actor_id)
	if combatant == null:
		return {"ok": false, "code": "unknown_actor"}
	_command_sequence += 1
	var command: Dictionary = {
		"command_id": "%s:%d" % [encounter_id, _command_sequence],
		"actor_id": actor_id,
		"requested_tick": current_tick,
		"expires_tick": current_tick + data.input_buffer_ticks,
		"type": command_type,
		"target_id": target_id,
		"payload": payload.duplicate(true),
	}
	var category: String = _command_category(command_type)
	if category.is_empty():
		return {"ok": false, "code": "unknown_command"}
	for index: int in range(_commands.size() - 1, -1, -1):
		if _commands[index]["actor_id"] == actor_id and _command_category(str(_commands[index]["type"])) == category:
			_commands.remove_at(index)
	_commands.append(command)
	command_log.append(command.duplicate(true))
	return {"ok": true, "code": "queued", "command_id": command["command_id"]}


func set_paused(value: bool) -> void:
	if paused == value:
		return
	paused = value
	_emit("combat_paused" if value else "combat_resumed", {})


func release_guard(actor_id: String) -> void:
	# Release is also valid during pause/focus loss. Cancel a buffered press before
	# it can become a permanent block after the finger has already been lifted.
	for i in range(_commands.size() - 1, -1, -1):
		if str(_commands[i].actor_id) == actor_id and str(_commands[i].type) in ["block_start", "block_end"]:
			_commands.remove_at(i)
	var combatant := actor(actor_id)
	if combatant != null and combatant.state == CombatActorState.STATE_BLOCK:
		_finish_action(combatant)
		_emit("block_released", {"actor_id": actor_id})


func step() -> bool:
	if paused or resolved:
		return false
	_process_commands()
	if paused:
		return false
	for actor_id: String in _actor_ids_sorted():
		_advance_actor(actor(actor_id))
	_process_statuses_and_resources()
	_evaluate_outcome()
	current_tick += 1
	return true


func advance_ticks(count: int) -> int:
	var advanced: int = 0
	for _index: int in range(maxi(count, 0)):
		if not step():
			break
		advanced += 1
	return advanced


func queue_ai_commands() -> void:
	if paused or resolved:
		return
	var active_threats: int = 0
	for value: Variant in actors.values():
		var combatant: CombatActorState = value
		if combatant.team == "enemy" and combatant.state in [CombatActorState.STATE_STARTUP, CombatActorState.STATE_ACTIVE]:
			active_threats += 1
	var targets: Array[String] = _operational_actor_ids("player")
	if targets.is_empty():
		return
	for actor_id: String in _operational_actor_ids("enemy"):
		if active_threats >= data.active_threat_slots:
			break
		var enemy: CombatActorState = actor(actor_id)
		if enemy.state != CombatActorState.STATE_IDLE:
			continue
		var candidates: Array[String] = []
		for action_id: String in enemy.action_ids:
			var definition: Dictionary = data.action(action_id)
			if definition.get("kind") == "attack" and int(enemy.cooldowns.get(action_id, 0)) <= 0 and Array(definition.get("range_ids", [])).has(enemy.range_id):
				candidates.append(action_id)
		if candidates.is_empty():
			continue
		var selected: String = candidates[_rng.randi_range(0, candidates.size() - 1)]
		var victim := enemy.selected_target_id if targets.has(enemy.selected_target_id) else targets[0]
		if scene_mode and targets.has(controlled_actor_id): victim = controlled_actor_id
		submit_command(actor_id, "attack", victim, {"action_id": selected})
		active_threats += 1


func apply_status(target_id: String, status_id: String, source_id: String = "") -> Dictionary:
	var target: CombatActorState = actor(target_id)
	var definition: Dictionary = data.status(status_id)
	if target == null:
		return {"ok": false, "code": "invalid_target"}
	if definition.is_empty():
		return {"ok": false, "code": "unknown_status"}
	var existing: Dictionary = Dictionary(target.statuses.get(status_id, {}))
	var stacks: int = mini(int(existing.get("stacks", 0)) + 1, int(definition.get("max_stacks", 1)))
	target.statuses[status_id] = {
		"remaining_ticks": int(definition["duration_ticks"]),
		"ticks_until_effect": int(definition["tick_interval"]),
		"stacks": stacks,
		"source_id": source_id,
	}
	_emit("status_applied", {"actor_id": target_id, "source_id": source_id, "status_id": status_id, "stacks": stacks})
	return {"ok": true, "code": "status_applied", "stacks": stacks}


func snapshot() -> Dictionary:
	var actor_snapshots: Dictionary = {}
	for actor_id: String in _actor_ids_sorted():
		actor_snapshots[actor_id] = actor(actor_id).snapshot()
	return {
		"rules_version": RULES_VERSION,
		"encounter_id": encounter_id,
		"encounter_seed": str(encounter_seed),
		"tick": current_tick,
		"paused": paused,
		"resolved": resolved,
		"outcome": outcome,
		"rng_state": str(_rng.state),
		"actors": actor_snapshots,
	}


func diagnostic_record() -> Dictionary:
	return {
		"rules_version": RULES_VERSION,
		"encounter_seed": str(encounter_seed),
		"commands": command_log.duplicate(true),
		"events": event_log.duplicate(true),
		"result": {"outcome": outcome, "tick": current_tick},
	}


func _process_commands() -> void:
	_commands.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if a["actor_id"] == b["actor_id"]:
			return a["command_id"] < b["command_id"]
		return a["actor_id"] < b["actor_id"]
	)
	var remaining: Array[Dictionary] = []
	for command: Dictionary in _commands:
		if int(command["expires_tick"]) < current_tick:
			_emit("action_rejected", {"actor_id": command["actor_id"], "command_id": command["command_id"], "reason": "buffer_expired"})
			continue
		var result: Dictionary = _accept_command(command)
		if result.get("code") == "state_locked":
			remaining.append(command)
		elif not result.get("ok", false):
			_emit("action_rejected", {"actor_id": command["actor_id"], "command_id": command["command_id"], "reason": result.get("code")})
	_commands = remaining


func _accept_command(command: Dictionary) -> Dictionary:
	var combatant: CombatActorState = actor(str(command["actor_id"]))
	var command_type: String = str(command["type"])
	if combatant == null:
		return {"ok": false, "code": "unknown_actor"}
	if combatant.state == CombatActorState.STATE_DEFEATED:
		return {"ok": false, "code": "actor_defeated"}
	if combatant.state == CombatActorState.STATE_DOWNED:
		return {"ok": false, "code": "actor_downed"}
	if command_type == "pause":
		set_paused(true)
		return {"ok": true, "code": "paused"}
	if command_type == "select_target":
		var selected: CombatActorState = actor(str(command["target_id"]))
		if selected == null or not selected.is_operational() or selected.team == combatant.team:
			return {"ok": false, "code": "invalid_target"}
		combatant.selected_target_id = selected.actor_id
		_emit("target_selected", {"actor_id": combatant.actor_id, "target_id": selected.actor_id})
		return {"ok": true, "code": "target_selected"}
	if command_type == "block_end":
		if combatant.state != CombatActorState.STATE_BLOCK:
			return {"ok": false, "code": "state_locked"}
		_finish_action(combatant)
		return {"ok": true, "code": "block_ended"}
	var action_id: String = str(Dictionary(command["payload"]).get("action_id", _default_action_id(combatant, command_type)))
	var definition: Dictionary = data.action(action_id)
	if definition.is_empty() or not combatant.action_ids.has(action_id) or not _command_matches_action(command_type, str(definition.get("kind", ""))):
		return {"ok": false, "code": "unknown_action"}
	if not _state_accepts(combatant, command_type, definition):
		return {"ok": false, "code": "state_locked"}
	var target: CombatActorState = actor(str(command["target_id"]))
	if str(definition["kind"]) in ["attack", "revive"]:
		if target == null or target.actor_id == combatant.actor_id:
			return {"ok": false, "code": "invalid_target"}
		if definition["kind"] == "attack" and (target.team == combatant.team or not target.is_operational()):
			return {"ok": false, "code": "invalid_target"}
		if definition["kind"] == "revive" and (target.team != combatant.team or target.state != CombatActorState.STATE_DOWNED):
			return {"ok": false, "code": "invalid_target"}
		var distance := combatant.range_id if scene_mode and target.team == "enemy" else target.range_id
		if not Array(definition["range_ids"]).has(distance):
			return {"ok": false, "code": "out_of_range"}
	if int(combatant.cooldowns.get(action_id, 0)) > 0:
		return {"ok": false, "code": "cooldown"}
	if bool(definition.get("requires_counter_window", false)) and combatant.counter_window_ticks <= 0:
		return {"ok": false, "code": "counter_window_closed"}
	if action_id == combatant.equipped_action_id and combatant.ammo_remaining == 0:
		return {"ok": false, "code": "magazine_empty"}
	if definition.get("kind", "") == "reload" and (combatant.ammo_remaining < 0 or combatant.ammo_reserve <= 0 or combatant.ammo_remaining >= combatant.magazine_capacity):
		return {"ok": false, "code": "no_reserve_ammo"}
	if Array(definition.get("tags", [])).has("ultimate"):
		if combatant.focus < 100.0: return {"ok":false,"code":"focus_required"}
	var cost: float = float(combatant.action_cost_overrides.get(action_id, definition.get("stamina_cost", 0.0)))
	if combatant.stamina < cost:
		return {"ok": false, "code": "insufficient_stamina"}
	combatant.stamina -= cost
	if Array(definition.get("tags",[])).has("ultimate"): combatant.focus = 0.0
	combatant.stamina_regen_delay_ticks = data.stamina_regen_delay_ticks
	if combatant.stamina <= 0.0 and not combatant.stamina_exhausted_emitted:
		combatant.stamina_exhausted_emitted = true
		_emit("stamina_exhausted", {"actor_id": combatant.actor_id})
	_start_action(combatant, action_id, str(command["target_id"]), Dictionary(command["payload"]))
	_emit("action_accepted", {"actor_id": combatant.actor_id, "command_id": command["command_id"], "action_id": action_id, "target_id": command["target_id"]})
	return {"ok": true, "code": "action_accepted"}


func _start_action(combatant: CombatActorState, action_id: String, target_id: String, payload: Dictionary) -> void:
	var definition: Dictionary = data.action(action_id)
	if combatant.action_id != "":
		_emit("action_cancelled", {"actor_id": combatant.actor_id, "action_id": combatant.action_id})
	combatant.action_id = action_id
	combatant.action_tick = 0
	combatant.action_target_id = target_id
	combatant.action_payload = payload.duplicate(true)
	combatant.contacts.clear()
	combatant.cooldowns[action_id] = int(definition.get("cooldown_ticks", 0))
	match str(definition["kind"]):
		"dodge": combatant.state = CombatActorState.STATE_DODGE
		"parry": combatant.state = CombatActorState.STATE_PARRY
		"block": combatant.state = CombatActorState.STATE_BLOCK
		_: combatant.state = CombatActorState.STATE_STARTUP


func _advance_actor(combatant: CombatActorState) -> void:
	if combatant == null or combatant.state in [CombatActorState.STATE_DEFEATED, CombatActorState.STATE_DOWNED]:
		return
	if combatant.state == CombatActorState.STATE_STAGGER:
		combatant.stagger_ticks -= 1
		if combatant.stagger_ticks <= 0:
			_finish_action(combatant)
		return
	if combatant.state == CombatActorState.STATE_BLOCK:
		return
	if combatant.action_id.is_empty():
		combatant.state = CombatActorState.STATE_IDLE
		return
	var definition: Dictionary = data.action(combatant.action_id)
	var startup: int = int(definition.get("startup_ticks", 0))
	var active_end: int = startup + int(definition.get("active_ticks", 0))
	var total: int = active_end + int(definition.get("recovery_ticks", 0))
	var kind: String = str(definition.get("kind", ""))
	if kind not in ["dodge", "parry"]:
		if combatant.action_tick < startup:
			combatant.state = CombatActorState.STATE_STARTUP
		elif combatant.action_tick < active_end:
			if combatant.state != CombatActorState.STATE_ACTIVE:
				_emit("attack_active" if kind == "attack" else "action_active", {"actor_id": combatant.actor_id, "action_id": combatant.action_id,"target_id":combatant.action_target_id})
			combatant.state = CombatActorState.STATE_ACTIVE
		else:
			combatant.state = CombatActorState.STATE_RECOVERY
	if combatant.action_tick >= startup and combatant.action_tick < active_end:
		match kind:
			"attack": _resolve_contact(combatant, definition)
			"change_range": _resolve_range_change(combatant)
			"revive": _resolve_revive(combatant, definition)
			"reload":
				if not combatant.contacts.has("reload"):
					var moved := mini(combatant.magazine_capacity-combatant.ammo_remaining,combatant.ammo_reserve)
					combatant.ammo_remaining += moved
					combatant.ammo_reserve -= moved
					combatant.contacts["reload"] = 1
					_emit("weapon_reloaded", {"actor_id":combatant.actor_id,"loaded":combatant.ammo_remaining})
			"heal":
				if not combatant.contacts.has("heal"):
					for ally_id: String in _operational_actor_ids(combatant.team):
						var ally := actor(ally_id)
						var healing := mini(ally.max_hp-ally.hp,int(definition.get("healing",20)))
						ally.hp += healing
						var armor_bonus := float(definition.get("armor_bonus",0))
						if armor_bonus>0:
							ally.armor-=ally.guard_bonus
							ally.guard_bonus=armor_bonus
							ally.armor+=armor_bonus
							ally.guard_bonus_ticks=480
						if healing>0: combatant.focus=minf(100,combatant.focus+8)
						_emit("actor_healed", {"actor_id":ally_id,"source_id":combatant.actor_id,"healing":healing})
					combatant.contacts["heal"] = 1
	combatant.action_tick += 1
	if combatant.action_tick >= total:
		_finish_action(combatant)


func _resolve_contact(attacker: CombatActorState, definition: Dictionary) -> void:
	var target: CombatActorState = actor(attacker.action_target_id)
	if target == null or not target.is_operational():
		return
	var contacts_used: int = int(attacker.contacts.get(target.actor_id, 0))
	if contacts_used >= int(definition.get("max_contacts", 1)):
		return
	if attacker.action_id == attacker.equipped_action_id and attacker.ammo_remaining > 0:
		attacker.ammo_remaining -= 1
		_emit("ammo_consumed", {"actor_id": attacker.actor_id, "instance_id": attacker.equipped_instance_id, "remaining": attacker.ammo_remaining})
	attacker.contacts[target.actor_id] = contacts_used + 1
	if scene_mode:
		var distance := attacker.range_id if target.team == "enemy" else target.range_id
		if not Array(definition.get("range_ids",[])).has(distance):
			attacker.contacts[target.actor_id] = 1
			_emit("attack_missed",{"actor_id":attacker.actor_id,"target_id":target.actor_id})
			return
	var tags: Array = definition.get("tags", [])
	if target.state == CombatActorState.STATE_PARRY and "grab" not in tags and _in_window(target, "parry_from", "parry_to"):
		target.counter_window_ticks = int(data.action(target.action_id).get("counter_window_ticks", 0))
		_emit("perfect_parry", {"actor_id": target.actor_id, "attacker_id": attacker.actor_id})
		var parry_impact: int = int(data.action(target.action_id).get("parry_impact", 1))
		if float(parry_impact) >= attacker.poise:
			_stagger(attacker, parry_impact)
		else:
			attacker.armor = maxf(attacker.armor - 2.0, 0.0)
			_emit("parry_resisted", {"actor_id": attacker.actor_id, "defender_id": target.actor_id, "armor_reduction": 2.0})
		return
	if target.state == CombatActorState.STATE_DODGE and _in_window(target, "iframe_from", "iframe_to"):
		var perfect: bool = _in_window(target, "perfect_from", "perfect_to")
		if perfect:
			target.counter_window_ticks = int(data.action(target.action_id).get("counter_window_ticks",90)) if scene_mode else 20
		_emit("perfect_dodge" if perfect else "dodged", {"actor_id": target.actor_id, "attacker_id": attacker.actor_id})
		return
	if target.state == CombatActorState.STATE_BLOCK and "unblockable" not in tags:
		_resolve_block(attacker, target, definition)
		return
	_apply_damage(attacker, target, definition, 1.0, "hit_confirmed")


func _resolve_block(attacker: CombatActorState, target: CombatActorState, definition: Dictionary) -> void:
	var block_definition: Dictionary = data.action(target.action_id)
	var equipped_attack: bool = attacker.action_id == attacker.equipped_action_id
	var attack_damage: float = attacker.base_damage_override if equipped_attack and attacker.base_damage_override >= 0.0 else float(definition.get("base_damage", 0.0))
	var guard_cost: float = attack_damage * attacker.damage_multiplier * float(block_definition.get("guard_cost_multiplier", 0.5))
	if target.stamina < guard_cost:
		target.stamina = 0.0
		_stagger(target, 18)
		_apply_damage(attacker, target, definition, 0.6, "guard_broken")
		return
	target.stamina -= guard_cost
	target.stamina_regen_delay_ticks = data.stamina_regen_delay_ticks
	_apply_damage(attacker, target, definition, float(block_definition.get("block_multiplier", 0.25)), "blocked_hit")


func _apply_damage(attacker: CombatActorState, target: CombatActorState, definition: Dictionary, multiplier: float, event_name: String) -> Dictionary:
	if scene_mode:
		attacker.focus = minf(100,attacker.focus+16)
		target.focus = minf(100,target.focus+8)
	var equipped_attack: bool = attacker.action_id == attacker.equipped_action_id
	var raw_damage: float = attacker.base_damage_override if equipped_attack and attacker.base_damage_override >= 0.0 else float(definition.get("base_damage", 0.0))
	var base_damage: float = raw_damage * attacker.damage_multiplier
	var equipped_critical: float = attacker.equipped_critical_chance_bonus if equipped_attack else 0.0
	var critical: bool = _rng.randf() < clampf(float(definition.get("critical_chance", 0.0)) + attacker.critical_chance_bonus + equipped_critical, 0.0, 1.0)
	var after_critical: float = base_damage * (attacker.critical_multiplier if critical else 1.0)
	if bool(attacker.action_payload.get("weak_point", false)):
		after_critical *= 1.25
	var penetration: float = attacker.armor_penetration_override if equipped_attack and attacker.armor_penetration_override >= 0.0 else float(definition.get("armor_penetration", 0.0))
	var effective_armor: float = maxf(target.armor - penetration, 0.0)
	var after_armor: float = maxf(after_critical - effective_armor * 0.5, 1.0)
	var damage_type: String = attacker.damage_type_override if equipped_attack and not attacker.damage_type_override.is_empty() else str(definition.get("damage_type", "kinetic"))
	var resistance: float = clampf(float(target.resistances.get(damage_type, 0.0)), 0.0, 1.0)
	var after_resistance: float = after_armor * (1.0 - resistance)
	var final_damage: int = maxi(int(round(after_resistance * multiplier)), 1)
	target.hp = maxi(target.hp - final_damage, 0)
	var breakdown: Dictionary = {
		"base": base_damage,
		"critical": critical,
		"after_critical": after_critical,
		"penetration": penetration,
		"effective_armor": effective_armor,
		"resistance": resistance,
		"block_multiplier": multiplier,
		"final": final_damage,
	}
	_emit(event_name, {"actor_id": attacker.actor_id, "target_id": target.actor_id, "action_id": attacker.action_id, "damage_type": damage_type, "damage": final_damage, "breakdown": breakdown})
	if final_damage > 0:
		_emit("damage_received", {"actor_id": target.actor_id, "source_id": attacker.actor_id, "damage": final_damage})
	if target.hp <= 0:
		_defeat_or_down(target)
	else:
		var impact: float = attacker.impact_override if equipped_attack and attacker.impact_override >= 0.0 else float(definition.get("impact", 0.0))
		if impact >= target.poise:
			_stagger(target, 12)
	_update_boss_phase(target)
	return breakdown


func _resolve_range_change(combatant: CombatActorState) -> void:
	if combatant.contacts.has("range"):
		return
	var target_range: String = str(combatant.action_payload.get("range_id", ""))
	if target_range in CombatDataManager.RANGES:
		combatant.range_id = target_range
		combatant.contacts["range"] = 1
		_emit("range_changed", {"actor_id": combatant.actor_id, "range_id": target_range})


func _resolve_revive(combatant: CombatActorState, definition: Dictionary) -> void:
	if combatant.contacts.has("revive"):
		return
	var target: CombatActorState = actor(combatant.action_target_id)
	if target == null or target.state != CombatActorState.STATE_DOWNED:
		return
	target.hp = maxi(int(round(target.max_hp * float(definition.get("revive_fraction", 0.35)))), 1)
	target.state = CombatActorState.STATE_IDLE
	target.action_id = ""
	combatant.contacts["revive"] = 1
	_emit("actor_revived", {"actor_id": target.actor_id, "source_id": combatant.actor_id, "hp": target.hp})


func _process_statuses_and_resources() -> void:
	for actor_id: String in _actor_ids_sorted():
		var combatant: CombatActorState = actor(actor_id)
		if combatant.guard_bonus_ticks>0:
			combatant.guard_bonus_ticks-=1
			if combatant.guard_bonus_ticks==0: combatant.armor-=combatant.guard_bonus; combatant.guard_bonus=0.0
		for action_id: Variant in combatant.cooldowns.keys():
			combatant.cooldowns[action_id] = maxi(int(combatant.cooldowns[action_id]) - 1, 0)
		if combatant.counter_window_ticks > 0:
			combatant.counter_window_ticks -= 1
		if combatant.stamina_regen_delay_ticks > 0:
			combatant.stamina_regen_delay_ticks -= 1
		elif combatant.state not in [CombatActorState.STATE_BLOCK, CombatActorState.STATE_DEFEATED, CombatActorState.STATE_DOWNED]:
			combatant.stamina = minf(combatant.stamina + data.stamina_regen_per_tick, combatant.max_stamina)
		if combatant.stamina_exhausted_emitted and combatant.stamina >= combatant.max_stamina * data.stamina_exhausted_exit_fraction:
			combatant.stamina_exhausted_emitted = false
			_emit("stamina_recovered", {"actor_id": combatant.actor_id})
		_process_actor_statuses(combatant)


func _process_actor_statuses(combatant: CombatActorState) -> void:
	if not combatant.is_operational(): return
	for status_id: Variant in combatant.statuses.keys():
		var instance: Dictionary = combatant.statuses[status_id]
		var definition: Dictionary = data.status(str(status_id))
		instance["remaining_ticks"] = int(instance["remaining_ticks"]) - 1
		var interval: int = int(definition.get("tick_interval", 0))
		if interval > 0:
			instance["ticks_until_effect"] = int(instance["ticks_until_effect"]) - 1
			if int(instance["ticks_until_effect"]) <= 0:
				var damage: int = int(definition.get("damage_per_tick", 0)) * int(instance.get("stacks", 1))
				combatant.hp = maxi(combatant.hp - damage, 0)
				instance["ticks_until_effect"] = interval
				_emit("status_tick", {"actor_id": combatant.actor_id, "status_id": status_id, "damage": damage})
				if combatant.hp <= 0:
					_defeat_or_down(combatant)
		if int(instance["remaining_ticks"]) <= 0:
			combatant.statuses.erase(status_id)
			_emit("status_expired", {"actor_id": combatant.actor_id, "status_id": status_id})


func _defeat_or_down(combatant: CombatActorState) -> void:
	combatant.action_id = ""
	if combatant.can_be_downed and not combatant.downed_once and _team_has_other_operational(combatant):
		combatant.downed_once = true
		combatant.state = CombatActorState.STATE_DOWNED
		_emit("actor_downed", {"actor_id": combatant.actor_id})
	else:
		combatant.state = CombatActorState.STATE_DEFEATED
		_emit("actor_defeated", {"actor_id": combatant.actor_id})


func _stagger(combatant: CombatActorState, impact: int) -> void:
	if combatant.state in [CombatActorState.STATE_DEFEATED, CombatActorState.STATE_DOWNED]:
		return
	combatant.state = CombatActorState.STATE_STAGGER
	combatant.stagger_ticks = maxi(impact, 1)
	combatant.action_id = ""
	combatant.contacts.clear()
	_emit("actor_staggered", {"actor_id": combatant.actor_id, "ticks": combatant.stagger_ticks})


func _update_boss_phase(combatant: CombatActorState) -> void:
	if not combatant.boss or combatant.max_hp <= 0:
		return
	var new_phase: int = 1
	var fraction: float = float(combatant.hp) / float(combatant.max_hp)
	for threshold: Variant in combatant.boss_phase_thresholds:
		if fraction <= float(threshold):
			new_phase += 1
	if new_phase != combatant.boss_phase:
		combatant.boss_phase = new_phase
		_emit("boss_phase_changed", {"actor_id": combatant.actor_id, "phase": new_phase})


func _evaluate_outcome() -> void:
	if resolved:
		return
	var player_ids: Array[String] = _operational_actor_ids("player")
	var enemy_ids: Array[String] = _operational_actor_ids("enemy")
	if enemy_ids.is_empty():
		resolved = true
		outcome = "victory"
	elif player_ids.is_empty():
		resolved = true
		outcome = "defeat"
	if resolved:
		_emit("encounter_resolved", {"encounter_id": encounter_id, "outcome": outcome})


func _in_window(combatant: CombatActorState, from_key: String, to_key: String) -> bool:
	var definition: Dictionary = data.action(combatant.action_id)
	return combatant.action_tick >= int(definition.get(from_key, -1)) and combatant.action_tick < int(definition.get(to_key, -1))


func _state_accepts(combatant: CombatActorState, command_type: String, new_definition: Dictionary) -> bool:
	if combatant.state == CombatActorState.STATE_IDLE or combatant.state == CombatActorState.STATE_BLOCK:
		return true
	if combatant.state in [CombatActorState.STATE_STAGGER, CombatActorState.STATE_DOWNED, CombatActorState.STATE_DEFEATED, CombatActorState.STATE_ACTIVE]:
		return false
	var current: Dictionary = data.action(combatant.action_id)
	var cancel_from: int = int(current.get("cancel_from_tick", 999999))
	if combatant.state == CombatActorState.STATE_STARTUP:
		return command_type in ["dodge", "block_start", "parry"] and combatant.action_tick >= cancel_from
	if combatant.state in [CombatActorState.STATE_RECOVERY, CombatActorState.STATE_DODGE, CombatActorState.STATE_PARRY]:
		return combatant.action_tick >= cancel_from and str(new_definition.get("kind")) in ["attack", "dodge", "block", "parry"]
	return false


func _finish_action(combatant: CombatActorState) -> void:
	combatant.state = CombatActorState.STATE_IDLE
	combatant.action_id = ""
	combatant.action_tick = 0
	combatant.action_target_id = ""
	combatant.action_payload.clear()
	combatant.contacts.clear()


func _default_action_id(combatant: CombatActorState, command_type: String) -> String:
	var kind: String = command_type.trim_suffix("_start")
	if kind == "attack" and not combatant.equipped_action_id.is_empty() and combatant.action_ids.has(combatant.equipped_action_id):
		return combatant.equipped_action_id
	for action_id: String in combatant.action_ids:
		if str(data.action(action_id).get("kind", "")) == kind:
			return action_id
	return ""


func _command_matches_action(command_type: String, kind: String) -> bool:
	return command_type == kind or (command_type == "block_start" and kind == "block")


func _command_category(command_type: String) -> String:
	if command_type in ["attack"]:
		return "attack"
	if command_type in ["dodge", "parry", "block_start", "block_end"]:
		return "defense"
	if command_type in ["change_range"]:
		return "movement"
	if command_type in ["select_target"]:
		return "target"
	if command_type in ["revive", "heal", "reload"]:
		return "support"
	if command_type == "pause":
		return "system"
	return ""

func retreat() -> Dictionary:
	if resolved: return {"ok":false,"code":"encounter_resolved"}
	resolved = true
	outcome = "retreated"
	_commands.clear()
	_emit("encounter_resolved", {"encounter_id":encounter_id,"outcome":outcome})
	return {"ok":true,"code":"retreated"}

func queue_companion_commands() -> void:
	if not scene_mode or resolved or paused: return
	var enemies := _operational_actor_ids("enemy")
	if enemies.is_empty(): return
	for id: String in _operational_actor_ids("player"):
		if id == controlled_actor_id: continue
		var companion := actor(id)
		if companion.state != CombatActorState.STATE_IDLE: continue
		# Stagger support bursts rather than having every ally fire on one tick.
		var interval := CombatTempoProfile.COMPANION_INTERVAL
		if current_tick % interval != (interval / 3 if id == "player" else (interval * 2 / 3 if id.ends_with("0") else 0)): continue
		var injured := false
		for ally_id: String in _operational_actor_ids("player"):
			var ally := actor(ally_id)
			if ally.hp<ally.max_hp*.55: injured=true; break
		if injured:
			var support_action := ""
			for candidate: String in companion.action_ids:
				if data.action(candidate).get("kind","")=="heal" and not candidate.begins_with("scene_ultimate") and int(companion.cooldowns.get(candidate,0))<=0 and companion.stamina>=float(data.action(candidate).get("stamina_cost",0)):
					support_action=candidate; break
			if not support_action.is_empty(): submit_command(id,"heal","",{"action_id":support_action}); continue
		var action := _default_action_id(companion,"attack")
		if companion.ammo_remaining == 0:
			submit_command(id,"reload","",{"action_id":"scene_reload"})
		elif int(companion.cooldowns.get(action,0)) <= 0:
			submit_command(id,"attack",enemies[0],{"action_id":action})


func _command_matches_team(actor_team: String, target_team: String, kind: String) -> bool:
	return actor_team != target_team if kind == "attack" else actor_team == target_team


func _team_has_other_operational(combatant: CombatActorState) -> bool:
	for value: Variant in actors.values():
		var other: CombatActorState = value
		if other.actor_id != combatant.actor_id and other.team == combatant.team and other.is_operational():
			return true
	return false


func _operational_actor_ids(team: String) -> Array[String]:
	var result: Array[String] = []
	for actor_id: String in _actor_ids_sorted():
		var combatant: CombatActorState = actor(actor_id)
		if combatant.team == team and combatant.is_operational():
			result.append(actor_id)
	return result


func _actor_ids_sorted() -> Array[String]:
	var result: Array[String] = []
	for key: Variant in actors:
		result.append(str(key))
	result.sort()
	return result


func _emit(event_name: String, payload: Dictionary) -> void:
	var event: Dictionary = payload.duplicate(true)
	event["event"] = event_name
	event["tick"] = current_tick
	event["encounter_id"] = encounter_id
	event_log.append(event)
	if event_hub != null:
		event_hub.publish(StringName(event_name), event)
