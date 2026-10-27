class_name NeuralService
extends RefCounted

var _data: PlayerDataManager
var _economy: EconomyService
var _progression: ProgressionService


func _init(data: PlayerDataManager, economy: EconomyService, progression: ProgressionService) -> void:
	_data = data
	_economy = economy
	_progression = progression


func install(player: PlayerState, life: LifeState, cyberware_instance_id: String, clinic_id: String) -> Dictionary:
	var inventory_index: int = _find_inventory_instance(player, cyberware_instance_id)
	if inventory_index < 0:
		return {"ok": false, "code": "cyberware_not_owned"}
	var instance: Dictionary = player.inventory[inventory_index]
	var cyberware_id: String = str(instance.get("definition_id", ""))
	var definition: Dictionary = _data.cyberware(cyberware_id)
	if definition.is_empty():
		return {"ok": false, "code": "unknown_cyberware"}
	var clinic: Dictionary = _data.clinic(clinic_id)
	if clinic.is_empty():
		return {"ok": false, "code": "unknown_clinic"}
	if _state_flags(player).has("install_locked"):
		return {"ok": false, "code": "install_locked"}
	if bool(definition.get("illegal", false)) and not Array(clinic.get("tags", [])).has("illegal"):
		return {"ok": false, "code": "illegal_not_allowed"}
	var slot: String = str(definition.get("slot", ""))
	if player.neural.cyberware.has(slot):
		return {"ok": false, "code": "slot_occupied"}
	var fee: int = _fee(Dictionary(_data.neural_config().get("install_fee", {})), str(definition.get("quality", "")), clinic)
	if _economy.credits(life) < fee:
		return {"ok": false, "code": "insufficient_credits"}
	_economy.spend_credits(life, fee)
	player.inventory.remove_at(inventory_index)
	instance["quantity"] = 1
	instance["mode"] = "safe"
	player.neural.cyberware[slot] = instance
	if _clashes(player, cyberware_id):
		var clash_stress: int = int(Dictionary(_data.neural_config().get("stress", {})).get("install_clash", 0))
		player.neural.stress = minf(player.neural.stress + float(clash_stress), 100.0)
	_refresh_critical(player)
	return {"ok": true, "code": "installed", "instance_id": str(instance["instance_id"]), "slot": slot}


func remove(player: PlayerState, life: LifeState, slot: String, clinic_id: String) -> Dictionary:
	var clinic: Dictionary = _data.clinic(clinic_id)
	if clinic.is_empty():
		return {"ok": false, "code": "unknown_clinic"}
	if not player.neural.cyberware.has(slot):
		return {"ok": false, "code": "nothing_to_remove"}
	var instance: Dictionary = player.neural.cyberware[slot]
	var definition: Dictionary = _data.cyberware(str(instance.get("definition_id", "")))
	if definition.is_empty():
		return {"ok": false, "code": "unknown_cyberware"}
	var fee: int = _fee(Dictionary(_data.neural_config().get("removal_fee", {})), str(definition.get("quality", "")), clinic)
	if _economy.credits(life) < fee:
		return {"ok": false, "code": "insufficient_credits"}
	_economy.spend_credits(life, fee)
	player.neural.cyberware.erase(slot)
	player.inventory.append(instance)
	_refresh_critical(player)
	return {"ok": true, "code": "removed", "slot": slot}


func toggle_mode(player: PlayerState, slot: String) -> Dictionary:
	if not player.neural.cyberware.has(slot):
		return {"ok": false, "code": "no_ware_in_slot"}
	var instance: Dictionary = player.neural.cyberware[slot]
	var definition: Dictionary = _data.cyberware(str(instance.get("definition_id", "")))
	if definition.is_empty():
		return {"ok": false, "code": "unknown_cyberware"}
	if not definition.has("unrestricted"):
		return {"ok": false, "code": "no_unrestricted_mode"}
	var next_mode: String = "safe" if str(instance.get("mode", "safe")) == "unrestricted" else "unrestricted"
	instance["mode"] = next_mode
	player.neural.cyberware[slot] = instance
	if next_mode == "unrestricted":
		var toggle_stress: int = int(Dictionary(definition.get("unrestricted", {})).get("stress_on_toggle", 0))
		player.neural.stress = minf(player.neural.stress + float(toggle_stress), 100.0)
	_refresh_critical(player)
	return {"ok": true, "code": "mode_toggled", "slot": slot, "mode": next_mode}


func capacity(player: PlayerState) -> float:
	return maxf(float(_progression.derived_stats(player).get("neural_capacity", 1.0)), 1.0)


func load_report(player: PlayerState) -> Dictionary:
	var total: float = 0.0
	for slot: Variant in player.neural.cyberware.keys():
		total += _piece_load(player, str(slot))
	var max_capacity: float = capacity(player)
	var pct: float = total / max_capacity * 100.0
	return {"load": total, "capacity": max_capacity, "pct": pct, "zone": _zone_for(pct)}


func _piece_load(player: PlayerState, slot: String) -> float:
	var instance: Dictionary = player.neural.cyberware[slot]
	var definition: Dictionary = _data.cyberware(str(instance.get("definition_id", "")))
	if definition.is_empty():
		return 0.0
	var load: float = float(definition.get("load", 0.0))
	if str(instance.get("mode", "safe")) == "unrestricted":
		load *= float(Dictionary(definition.get("unrestricted", {})).get("load_mult", 1.0))
	if _clashes(player, str(instance.get("definition_id", ""))):
		load += float(Dictionary(_data.neural_config().get("clash", {})).get("load_bonus", 0.0))
	return load


func _clashes(player: PlayerState, cyberware_id: String) -> bool:
	var definition: Dictionary = _data.cyberware(cyberware_id)
	for slot: Variant in player.neural.cyberware.keys():
		var other_id: String = str(Dictionary(player.neural.cyberware[slot]).get("definition_id", ""))
		if other_id == cyberware_id:
			continue
		var other: Dictionary = _data.cyberware(other_id)
		if Array(definition.get("incompatible_with", [])).has(other_id):
			return true
		if Array(other.get("incompatible_with", [])).has(cyberware_id):
			return true
	return false


func _fee(table: Dictionary, quality: String, clinic: Dictionary) -> int:
	return int(round(float(table.get(quality, 0)) * float(clinic.get("price_multiplier", 1.0))))


func _zone_for(pct: float) -> String:
	for zone: Variant in _data.neural_config().get("load_zones", []):
		var max_pct: int = int(zone.get("max_pct", -1))
		if max_pct < 0 or pct <= float(max_pct):
			return str(zone.get("zone_id", "green"))
	return "black"


func _nids_level(player: PlayerState) -> float:
	var report: Dictionary = load_report(player)
	var penalty: float = 0.0
	for zone: Variant in _data.neural_config().get("load_zones", []):
		if str(zone.get("zone_id", "")) == str(report.get("zone", "green")):
			penalty = float(zone.get("nids_penalty", 0.0))
	var weights: Dictionary = _data.neural_config().get("nids_weights", {})
	var level: float = player.neural.degradation * float(weights.get("degradation", 0.0))
	level += player.neural.stress * float(weights.get("stress", 0.0))
	level += penalty
	return clampf(level, 0.0, 100.0)


func _band_for(level: float) -> Dictionary:
	for band: Variant in _data.neural_config().get("nids_bands", []):
		if level >= float(band.get("min", 0)) and level <= float(band.get("max", 100)):
			return band
	return {}


func _state_flags(player: PlayerState) -> Array:
	return Array(_band_for(_nids_level(player)).get("gameplay_flags", []))


func _refresh_critical(player: PlayerState) -> void:
	player.neural.critical = _nids_level(player) >= 95.0


func add_stress(player: PlayerState, amount: float) -> Dictionary:
	if amount < 0.0:
		return {"ok": false, "code": "invalid_stress_amount"}
	var before: String = str(_band_for(_nids_level(player)).get("state_id", "stable"))
	player.neural.stress = minf(player.neural.stress + amount, 100.0)
	_refresh_critical(player)
	var after: String = str(_band_for(_nids_level(player)).get("state_id", "stable"))
	return {"ok": true, "code": "stress_applied", "stress": player.neural.stress, "state": after, "state_changed": before != after}


func rest(player: PlayerState, hours: int) -> Dictionary:
	if hours < 1 or hours > 8:
		return {"ok": false, "code": "invalid_hours"}
	var recovery: float = float(_progression.derived_stats(player).get("neural_recovery", 1.0))
	var factor: float = float(Dictionary(_data.neural_config().get("recovery", {})).get("rest_factor_per_hour", 1.0))
	player.neural.stress = maxf(player.neural.stress - recovery * float(hours) * factor, 0.0)
	_refresh_critical(player)
	return {"ok": true, "code": "rested", "stress": player.neural.stress}


func nids(player: PlayerState) -> Dictionary:
	var report: Dictionary = load_report(player)
	var level: float = _nids_level(player)
	var band: Dictionary = _band_for(level)
	var critical_now: bool = level >= 95.0
	player.neural.critical = critical_now
	return {
		"level": level,
		"state": str(band.get("state_id", "stable")),
		"zone": str(report.get("zone", "green")),
		"load": float(report.get("load", 0.0)),
		"capacity": float(report.get("capacity", 1.0)),
		"pct": float(report.get("pct", 0.0)),
		"critical": critical_now,
		"flags": Array(band.get("gameplay_flags", [])),
	}


func combat_profile(player: PlayerState) -> Dictionary:
	var report: Dictionary = nids(player)
	var bonuses: Dictionary = {}
	if player.neural.overclock_active():
		bonuses = Dictionary(Dictionary(_data.neural_config().get("overclock", {})).get("bonuses", {})).duplicate(true)
	return {"nids": report, "overclock_bonuses": bonuses}


func combat_result_stress() -> float:
	return float(Dictionary(_data.neural_config().get("stress", {})).get("combat_result", 0.0))


func overclock_start(player: PlayerState, now_minutes: int) -> Dictionary:
	if player.neural.overclock_active():
		return {"ok": false, "code": "overclock_active"}
	if player.neural.critical or _state_flags(player).has("overclock_locked"):
		return {"ok": false, "code": "overclock_locked"}
	var stress_config: Dictionary = _data.neural_config().get("stress", {})
	if player.neural.stress >= float(stress_config.get("max_start_stress", 70.0)):
		return {"ok": false, "code": "stress_too_high"}
	player.neural.stress = minf(player.neural.stress + float(stress_config.get("overclock_start", 0.0)), 100.0)
	player.neural.degradation = minf(player.neural.degradation + float(stress_config.get("overclock_degradation", 0.0)), 100.0)
	player.neural.overclock_until_minutes = now_minutes + int(Dictionary(_data.neural_config().get("overclock", {})).get("duration_minutes", 30))
	_refresh_critical(player)
	return {"ok": true, "code": "overclock_started", "until": player.neural.overclock_until_minutes}


func overclock_stop(player: PlayerState) -> Dictionary:
	player.neural.overclock_until_minutes = -1
	return {"ok": true, "code": "overclock_stopped"}


func tick(player: PlayerState, now_minutes: int) -> Dictionary:
	if player.neural.overclock_active() and now_minutes >= player.neural.overclock_until_minutes:
		player.neural.overclock_until_minutes = -1
		return {"ok": true, "code": "overclock_expired", "expired": true}
	return {"ok": true, "code": "tick", "expired": false}


func _find_inventory_instance(player: PlayerState, instance_id: String) -> int:
	for index: int in range(player.inventory.size()):
		if str(Dictionary(player.inventory[index]).get("instance_id", "")) == instance_id:
			return index
	return -1
