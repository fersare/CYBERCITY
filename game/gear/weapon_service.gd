class_name WeaponService
extends RefCounted

var _data: PlayerDataManager


func _init(data: PlayerDataManager) -> void:
	_data = data


func create_instance(player: PlayerState, weapon_id: String, condition_override: String = "") -> Dictionary:
	var definition: Dictionary = _data.weapon(weapon_id)
	if definition.is_empty():
		return {"ok": false, "code": "unknown_weapon"}
	var condition: String = condition_override if not condition_override.is_empty() else str(definition.get("condition", "good"))
	if condition not in PlayerDataManager.ITEM_CONDITIONS:
		return {"ok": false, "code": "invalid_condition"}
	var instance: Dictionary = {
		"instance_id": LifeState.create_id(),
		"definition_id": weapon_id,
		"quantity": 1,
		"condition": condition,
		"wear": 0,
		"mods": {},
		"ammo_loaded": 0,
	}
	player.inventory.append(instance)
	return {"ok": true, "code": "weapon_created", "instance_id": str(instance["instance_id"])}


func install_mod(player: PlayerState, weapon_instance_id: String, mod_instance_id: String) -> Dictionary:
	var weapon_location: Dictionary = _locate_weapon(player, weapon_instance_id)
	if weapon_location.is_empty():
		return {"ok": false, "code": "instance_not_found"}
	var weapon_instance: Dictionary = weapon_location["instance"]
	var weapon_definition: Dictionary = _data.weapon(str(weapon_instance.get("definition_id", "")))
	var mod_index: int = _find_inventory_index(player, mod_instance_id)
	if mod_index < 0:
		return {"ok": false, "code": "mod_instance_not_found"}
	var mod_instance: Dictionary = player.inventory[mod_index]
	var mod_definition: Dictionary = _data.mod(str(mod_instance.get("definition_id", "")))
	if mod_definition.is_empty():
		return {"ok": false, "code": "unknown_mod"}
	var slot: String = str(mod_definition.get("mod_slot", ""))
	if not Array(weapon_definition.get("mod_slots", [])).has(slot):
		return {"ok": false, "code": "slot_mismatch"}
	var installed_mods: Dictionary = weapon_instance.get("mods", {})
	if installed_mods.has(slot):
		return {"ok": false, "code": "slot_occupied"}
	if not Array(mod_definition.get("compatible_families", [])).has(str(weapon_definition.get("family", ""))):
		return {"ok": false, "code": "incompatible_family"}
	player.inventory.remove_at(mod_index)
	installed_mods[slot] = mod_instance
	weapon_instance["mods"] = installed_mods
	return {"ok": true, "code": "mod_installed", "instance_id": weapon_instance_id, "slot": slot}


func magazine_capacity(player: PlayerState, weapon_instance_id: String) -> int:
	var weapon_location: Dictionary = _locate_weapon(player, weapon_instance_id)
	if weapon_location.is_empty():
		return 0
	var weapon_instance: Dictionary = weapon_location["instance"]
	var weapon_definition: Dictionary = _data.weapon(str(weapon_instance.get("definition_id", "")))
	var base: int = int(weapon_definition.get("magazine_size", 0))
	if base <= 0:
		return 0
	var bonus: float = float(effective_stats(player, weapon_instance_id).get("magazine_bonus", 0.0))
	return maxi(int(floor(float(base) * (1.0 + bonus))), 1)


func reload(player: PlayerState, weapon_instance_id: String) -> Dictionary:
	var weapon_location: Dictionary = _locate_weapon(player, weapon_instance_id)
	if weapon_location.is_empty():
		return {"ok": false, "code": "instance_not_found"}
	var weapon_instance: Dictionary = weapon_location["instance"]
	var weapon_definition: Dictionary = _data.weapon(str(weapon_instance.get("definition_id", "")))
	if int(weapon_definition.get("magazine_size", 0)) <= 0:
		return {"ok": false, "code": "no_magazine"}
	var capacity: int = magazine_capacity(player, weapon_instance_id)
	var loaded: int = int(weapon_instance.get("ammo_loaded", 0))
	if loaded >= capacity:
		return {"ok": false, "code": "magazine_full"}
	var ammo_item_id: String = str(weapon_definition.get("ammo_item_id", ""))
	var needed: int = capacity - loaded
	var reserve: int = 0
	for entry: Variant in player.inventory:
		if str(Dictionary(entry).get("definition_id", "")) == ammo_item_id:
			reserve += int(Dictionary(entry).get("quantity", 0))
	if reserve <= 0:
		return {"ok": false, "code": "no_reserve_ammo"}
	var moved: int = mini(needed, reserve)
	var remaining: int = moved
	for index: int in range(player.inventory.size() - 1, -1, -1):
		if remaining <= 0:
			break
		var entry: Dictionary = player.inventory[index]
		if str(entry.get("definition_id", "")) != ammo_item_id:
			continue
		var taken: int = mini(int(entry.get("quantity", 0)), remaining)
		entry["quantity"] = int(entry.get("quantity", 0)) - taken
		remaining -= taken
		if int(entry.get("quantity", 0)) <= 0:
			player.inventory.remove_at(index)
	weapon_instance["ammo_loaded"] = loaded + moved
	return {"ok": true, "code": "reloaded", "instance_id": weapon_instance_id, "loaded": loaded + moved}


func remove_mod(player: PlayerState, weapon_instance_id: String, mod_slot: String) -> Dictionary:
	var weapon_location: Dictionary = _locate_weapon(player, weapon_instance_id)
	if weapon_location.is_empty():
		return {"ok": false, "code": "instance_not_found"}
	var weapon_instance: Dictionary = weapon_location["instance"]
	var installed_mods: Dictionary = weapon_instance.get("mods", {})
	if not installed_mods.has(mod_slot):
		return {"ok": false, "code": "mod_slot_empty"}
	var mod_instance: Dictionary = installed_mods[mod_slot]
	installed_mods.erase(mod_slot)
	weapon_instance["mods"] = installed_mods
	player.inventory.append(mod_instance)
	return {"ok": true, "code": "mod_removed", "instance_id": weapon_instance_id, "slot": mod_slot, "mod_instance_id": str(mod_instance.get("instance_id", ""))}


func effective_stats(player: PlayerState, weapon_instance_id: String) -> Dictionary:
	var weapon_location: Dictionary = _locate_weapon(player, weapon_instance_id)
	if weapon_location.is_empty():
		return {}
	var weapon_instance: Dictionary = weapon_location["instance"]
	var weapon_definition: Dictionary = _data.weapon(str(weapon_instance.get("definition_id", "")))
	if weapon_definition.is_empty():
		return {}
	var damage_multiplier: float = _data.condition_damage_multiplier(str(weapon_instance.get("condition", "good")))
	var wear_config: Dictionary = _data.wear_config()
	var wear_max: float = maxf(float(wear_config.get("max", 100)), 1.0)
	var wear_fraction: float = clampf(float(weapon_instance.get("wear", 0)) / wear_max, 0.0, 1.0)
	damage_multiplier *= 1.0 - wear_fraction * float(wear_config.get("damage_penalty_at_full", 0.5))
	var armor_penetration_bonus: float = 0.0
	var critical_chance_bonus: float = 0.0
	var magazine_bonus: float = 0.0
	var stamina_cost_multiplier: float = 1.0
	var impact_bonus: float = 0.0
	for slot: Variant in Dictionary(weapon_instance.get("mods", {})).keys():
		var mod_instance: Dictionary = weapon_instance["mods"][slot]
		var mod_definition: Dictionary = _data.mod(str(mod_instance.get("definition_id", "")))
		var deltas: Dictionary = mod_definition.get("stat_deltas", {})
		damage_multiplier *= float(deltas.get("damage_multiplier", 1.0))
		armor_penetration_bonus += float(deltas.get("armor_penetration_bonus", 0.0))
		critical_chance_bonus += float(deltas.get("critical_chance_bonus", 0.0))
		magazine_bonus += float(deltas.get("magazine_bonus", 0.0))
		stamina_cost_multiplier *= float(deltas.get("stamina_cost_multiplier", 1.0))
		impact_bonus += float(deltas.get("impact_bonus", 0.0))
	return {
		"damage_multiplier": damage_multiplier,
		"armor_penetration_bonus": armor_penetration_bonus,
		"critical_chance_bonus": critical_chance_bonus,
		"magazine_bonus": magazine_bonus,
		"stamina_cost_multiplier": stamina_cost_multiplier,
		"impact_bonus": impact_bonus,
	}


func _locate_weapon(player: PlayerState, weapon_instance_id: String) -> Dictionary:
	for entry: Variant in player.inventory:
		var candidate: Dictionary = entry
		if str(candidate.get("instance_id", "")) == weapon_instance_id and not _data.weapon(str(candidate.get("definition_id", ""))).is_empty():
			return {"instance": candidate, "equipped": false}
	for slot: Variant in player.loadout.keys():
		var equipped: Dictionary = player.loadout[slot]
		if str(equipped.get("instance_id", "")) == weapon_instance_id and not _data.weapon(str(equipped.get("definition_id", ""))).is_empty():
			return {"instance": equipped, "equipped": true}
	return {}


func _find_inventory_index(player: PlayerState, instance_id: String) -> int:
	for index: int in range(player.inventory.size()):
		if str(Dictionary(player.inventory[index]).get("instance_id", "")) == instance_id:
			return index
	return -1


func is_signature(weapon_id: String) -> bool:
	return bool(_data.weapon(weapon_id).get("signature", false))


func grant_signature(player: PlayerState, weapon_id: String, proof: Dictionary) -> Dictionary:
	var definition: Dictionary = _data.weapon(weapon_id)
	if definition.is_empty():
		return {"ok": false, "code": "unknown_weapon"}
	if not bool(definition.get("signature", false)):
		return {"ok": false, "code": "not_signature"}
	var unlock: Dictionary = definition.get("unlock", {})
	if str(proof.get("type", "")) != str(unlock.get("type", "")) or str(proof.get("ref", "")) != str(unlock.get("ref", "")):
		return {"ok": false, "code": "invalid_proof"}
	for entry: Variant in player.inventory:
		if str(Dictionary(entry).get("definition_id", "")) == weapon_id:
			return {"ok": false, "code": "already_owned"}
	for slot: Variant in player.loadout.keys():
		if str(Dictionary(player.loadout[slot]).get("definition_id", "")) == weapon_id:
			return {"ok": false, "code": "already_owned"}
	return create_instance(player, weapon_id)
