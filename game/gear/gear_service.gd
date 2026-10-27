class_name GearService
extends RefCounted

const DEFAULT_ACTION_ID: String = "training_basic_attack"

var _data: PlayerDataManager
var _weapons: WeaponService


func _init(data: PlayerDataManager, weapons: WeaponService) -> void:
	_data = data
	_weapons = weapons


func equipped_combat_profile(player: PlayerState) -> Dictionary:
	var profile: Dictionary = {
		"action_id": DEFAULT_ACTION_ID,
		"weapon_instance_id": "",
		"base_damage": -1.0,
		"damage_type": "",
		"damage_multiplier": 1.0,
		"critical_chance_bonus": 0.0,
		"armor_penetration": 0.0,
		"impact": 0.0,
		"stamina_cost": 0,
		"range_ids": [],
		"uses_ammo": false,
		"ammo_loaded": -1,
		"armor_value": 0.0,
		"resistances": {},
	}
	var weapon_instance: Dictionary = _equipped_definition(player, "weapon")
	if not weapon_instance.is_empty():
		var weapon_definition: Dictionary = _data.weapon(str(weapon_instance.get("definition_id", "")))
		if not weapon_definition.is_empty():
			var stats: Dictionary = _weapons.effective_stats(player, str(weapon_instance.get("instance_id", "")))
			profile["action_id"] = str(weapon_definition.get("combat_action_id", DEFAULT_ACTION_ID))
			profile["weapon_instance_id"] = str(weapon_instance.get("instance_id", ""))
			profile["base_damage"] = float(weapon_definition.get("base_damage", -1.0))
			profile["damage_type"] = str(weapon_definition.get("damage_type", ""))
			profile["damage_multiplier"] = float(stats.get("damage_multiplier", 1.0))
			profile["critical_chance_bonus"] = float(stats.get("critical_chance_bonus", 0.0))
			profile["armor_penetration"] = float(weapon_definition.get("armor_penetration", 0)) + float(stats.get("armor_penetration_bonus", 0.0))
			profile["impact"] = float(weapon_definition.get("impact", 0)) + float(stats.get("impact_bonus", 0.0))
			profile["stamina_cost"] = maxi(int(round(float(weapon_definition.get("stamina_cost", 0)) * float(stats.get("stamina_cost_multiplier", 1.0)))), 0)
			profile["range_ids"] = Array(weapon_definition.get("range_ids", [])).duplicate()
			profile["uses_ammo"] = int(weapon_definition.get("magazine_size", 0)) > 0
			profile["ammo_loaded"] = int(weapon_instance.get("ammo_loaded", 0)) if profile["uses_ammo"] else -1
			profile["magazine_capacity"] = _weapons.magazine_capacity(player,str(weapon_instance.get("instance_id","")))
	var armor_instance: Dictionary = _equipped_definition(player, "armor")
	if not armor_instance.is_empty():
		var armor_definition: Dictionary = _data.armor_piece(str(armor_instance.get("definition_id", "")))
		if not armor_definition.is_empty():
			profile["armor_value"] = float(armor_definition.get("armor_value", 0.0))
			profile["resistances"] = Dictionary(armor_definition.get("resistances", {})).duplicate(true)
	return profile


func _equipped_definition(player: PlayerState, slot: String) -> Dictionary:
	if not player.loadout.has(slot):
		return {}
	var instance: Dictionary = player.loadout[slot]
	if _data.definition_kind(str(instance.get("definition_id", ""))) in ["weapon", "armor"]:
		return instance
	return {}
