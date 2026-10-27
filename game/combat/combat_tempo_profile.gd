class_name CombatTempoProfile
extends RefCounted

## Isolated encounter profile: existing deterministic fixtures retain their timings.
const PLAYER_STARTUP := 18
const ENEMY_STARTUP := 84
const HEAVY_STARTUP := 126
const PLAYER_RECOVERY := 18
const ENEMY_RECOVERY := 42
const COMPANION_INTERVAL := 150
const SPECIAL_ID := "scene_interference_pulse"

static func make_data(source: CombatDataManager) -> CombatDataManager:
	var result := CombatDataManager.new()
	result._actions = source._actions.duplicate(true)
	result._actors = source._actors.duplicate(true)
	result._statuses = source._statuses.duplicate(true)
	result.tick_rate = source.tick_rate
	result.input_buffer_ticks = 18
	result.stamina_regen_delay_ticks = 42
	result.stamina_regen_per_tick = 0.24
	result.active_threat_slots = 2
	result.encounter_world_minutes = source.encounter_world_minutes
	for id: String in result.action_ids():
		var action: Dictionary = result._actions[id]
		match str(action.kind):
			"attack":
				var hostile := id.begins_with("training_enemy") or id.begins_with("training_boss")
				var heavy := Array(action.get("tags", [])).has("unblockable") or id.contains("slam")
				action.startup_ticks = (HEAVY_STARTUP if heavy else ENEMY_STARTUP) if hostile else PLAYER_STARTUP
				action.active_ticks = 8
				action.recovery_ticks = ENEMY_RECOVERY if hostile else PLAYER_RECOVERY
				action.cooldown_ticks = int(action.startup_ticks) + 8 + int(action.recovery_ticks) + (48 if hostile else 0)
				action.cancel_from_tick = 3 if not hostile else int(action.startup_ticks) + 8
				if hostile: action.range_ids = ["close", "mid", "far"]
			"dodge":
				action.startup_ticks = 0
				action.active_ticks = 30
				action.recovery_ticks = 12
				action.cooldown_ticks = 48
				action.iframe_from = 2
				action.iframe_to = 27
				action.perfect_from = 12
				action.perfect_to = 24
				action.counter_window_ticks = 90
				action.cancel_from_tick = 30
			"parry":
				action.startup_ticks = 0
				action.active_ticks = 24
				action.recovery_ticks = 15
				action.cooldown_ticks = 48
				action.parry_from = 1
				action.parry_to = 22
				action.counter_window_ticks = 150
				action.cancel_from_tick = 24
			"change_range":
				action.startup_ticks = 18
				action.active_ticks = 1
				action.recovery_ticks = 12
				action.cooldown_ticks = 36
			"revive":
				action.startup_ticks = 180
				action.active_ticks = 1
				action.recovery_ticks = 60
				action.range_ids = ["close","mid","far"]
				action.cooldown_ticks = 480
				action.cancel_from_tick = 181
	result._actions.training_counter.range_ids = ["close","mid","far"]
	var pulse: Dictionary = result.action("training_basic_attack")
	pulse.action_id = SPECIAL_ID
	pulse.startup_ticks = 42
	pulse.active_ticks = 8
	pulse.recovery_ticks = 30
	pulse.cooldown_ticks = 1080
	pulse.stamina_cost = 40
	pulse.base_damage = 28
	pulse.damage_type = "neural"
	pulse.range_ids = ["close","mid","far"]
	pulse.armor_penetration = 10
	pulse.impact = 32
	pulse.tags = ["neural", "precision"]
	pulse.cancel_from_tick = 50
	result._actions[SPECIAL_ID] = pulse
	return result

static func keyframe(actor: Dictionary, action: Dictionary) -> String:
	var state := str(actor.get("state", "idle"))
	var tick := int(actor.get("action_tick", 0))
	if str(actor.get("action_id", "")) == SPECIAL_ID:
		if state == "recovery": return "special_recover"
		return "special_release" if tick >= int(action.get("startup_ticks", 42)) * 0.65 else "special_prepare"
	if state in ["block", "parry", "dodge", "stagger"]:
		if state == "block": return "guard_cover"
		if tick < 9: return "guard_prepare"
		return "guard_recover" if tick > 36 else "guard_cover"
	if state == "startup":
		var startup := maxi(1, int(action.get("startup_ticks", PLAYER_STARTUP)))
		if tick < startup * 0.25: return "rifle_idle"
		return "rifle_raise" if tick < startup * 0.65 else "rifle_aim"
	if state == "active": return "rifle_aim"
	if state == "recovery":
		return "rifle_aim" if tick < int(action.get("startup_ticks", PLAYER_STARTUP)) + 20 else "rifle_raise"
	return "rifle_idle"
