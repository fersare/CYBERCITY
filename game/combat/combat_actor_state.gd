class_name CombatActorState
extends RefCounted

const STATE_IDLE: StringName = &"idle"
const STATE_STARTUP: StringName = &"startup"
const STATE_ACTIVE: StringName = &"active"
const STATE_RECOVERY: StringName = &"recovery"
const STATE_DODGE: StringName = &"dodge"
const STATE_BLOCK: StringName = &"block"
const STATE_PARRY: StringName = &"parry"
const STATE_STAGGER: StringName = &"stagger"
const STATE_DOWNED: StringName = &"downed"
const STATE_DEFEATED: StringName = &"defeated"

var actor_id: String = ""
var team: String = ""
var max_hp: int = 1
var hp: int = 1
var max_stamina: float = 1.0
var stamina: float = 1.0
var armor: float = 0.0
var poise: float = 1.0
var range_id: String = "close"
var selected_target_id: String = ""
var state: StringName = STATE_IDLE
var action_id: String = ""
var action_tick: int = 0
var action_target_id: String = ""
var action_payload: Dictionary = {}
var contacts: Dictionary = {}
var cooldowns: Dictionary = {}
var statuses: Dictionary = {}
var counter_window_ticks: int = 0
var stagger_ticks: int = 0
var stamina_regen_delay_ticks: int = 0
var stamina_exhausted_emitted: bool = false
var can_be_downed: bool = false
var downed_once: bool = false
var boss: bool = false
var boss_phase: int = 1
var boss_phase_thresholds: Array = []
var resistances: Dictionary = {}
var action_ids: Array[String] = []
var action_cost_overrides: Dictionary = {}
var damage_multiplier: float = 1.0
var critical_chance_bonus: float = 0.0
var critical_multiplier: float = 1.5
var equipped_action_id: String = ""
var equipped_instance_id: String = ""
var base_damage_override: float = -1.0
var damage_type_override: String = ""
var armor_penetration_override: float = -1.0
var impact_override: float = -1.0
var equipped_critical_chance_bonus: float = 0.0
var ammo_remaining: int = -1
var magazine_capacity: int = 0
var ammo_reserve: int = 0
var focus: float = 0.0
var guard_bonus: float = 0.0
var guard_bonus_ticks: int = 0


static func from_definition(definition: Dictionary, unique_actor_id: String = "") -> CombatActorState:
	var actor := CombatActorState.new()
	actor.actor_id = unique_actor_id if not unique_actor_id.is_empty() else str(definition.get("actor_id", ""))
	actor.team = str(definition.get("team", ""))
	actor.max_hp = maxi(int(definition.get("max_hp", 1)), 1)
	actor.hp = actor.max_hp
	actor.max_stamina = maxf(float(definition.get("max_stamina", 1.0)), 1.0)
	actor.stamina = actor.max_stamina
	actor.armor = maxf(float(definition.get("armor", 0.0)), 0.0)
	actor.poise = maxf(float(definition.get("poise", 1.0)), 1.0)
	actor.range_id = str(definition.get("range_id", "close"))
	actor.can_be_downed = bool(definition.get("can_be_downed", false))
	actor.boss = bool(definition.get("boss", false))
	actor.boss_phase_thresholds = Array(definition.get("boss_phase_thresholds", [])).duplicate()
	actor.resistances = Dictionary(definition.get("resistances", {})).duplicate(true)
	for value: Variant in definition.get("action_ids", []):
		actor.action_ids.append(str(value))
	return actor


func is_operational() -> bool:
	return state not in [STATE_DOWNED, STATE_DEFEATED]


func can_receive_commands() -> bool:
	return state not in [STATE_STAGGER, STATE_DOWNED, STATE_DEFEATED]


func snapshot() -> Dictionary:
	return {
		"actor_id": actor_id,
		"ammo_reserve": ammo_reserve,
		"magazine_capacity": magazine_capacity,
		"focus": focus,
		"guard_bonus":guard_bonus,
		"guard_bonus_ticks":guard_bonus_ticks,
		"action_target_id": action_target_id,
		"team": team,
		"hp": hp,
		"max_hp": max_hp,
		"stamina": stamina,
		"max_stamina": max_stamina,
		"armor": armor,
		"range_id": range_id,
		"selected_target_id": selected_target_id,
		"state": str(state),
		"action_id": action_id,
		"action_tick": action_tick,
		"cooldowns": cooldowns.duplicate(true),
		"statuses": statuses.duplicate(true),
		"counter_window_ticks": counter_window_ticks,
		"boss": boss,
		"boss_phase": boss_phase,
		"damage_multiplier": damage_multiplier,
		"equipped_action_id": equipped_action_id,
		"equipped_instance_id": equipped_instance_id,
		"ammo_remaining": ammo_remaining,
		"armor_penetration_override": armor_penetration_override,
	}
