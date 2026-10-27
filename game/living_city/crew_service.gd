class_name CrewService
extends RefCounted

const MAX_RECRUITS: int = 2

var _data: LivingCityData
var _events: EventHub


func _init(data: LivingCityData, events: EventHub = null) -> void:
	_data = data
	_events = events


func active(life: LifeState) -> Array[String]:
	_ensure(life)
	var result: Array[String] = []
	for id: Variant in life.crew.get("active", []):
		result.append(str(id))
	return result


func assign(life: LifeState, character_id: String, account_snapshot: Dictionary) -> Dictionary:
	if life == null or _data.character(character_id).is_empty():
		return {"ok": false, "code": "unknown_character"}
	if not Dictionary(account_snapshot.get("roster", {})).has(character_id):
		return {"ok": false, "code": "character_not_owned"}
	var selected: Array[String] = active(life)
	if selected.has(character_id):
		return {"ok": true, "code": "already_assigned", "active": selected}
	if selected.size() >= MAX_RECRUITS:
		return {"ok": false, "code": "crew_full"}
	selected.append(character_id)
	life.crew["active"] = selected
	_publish("crew_assigned", {"character_id": character_id})
	return {"ok": true, "code": "assigned", "active": selected}


func remove(life: LifeState, character_id: String) -> Dictionary:
	var selected: Array[String] = active(life)
	if not selected.has(character_id):
		return {"ok": false, "code": "character_not_active"}
	selected.erase(character_id)
	life.crew["active"] = selected
	_publish("crew_removed", {"character_id": character_id})
	return {"ok": true, "code": "removed", "active": selected}


func set_leader(life: LifeState, leader_id: String, account_snapshot: Dictionary) -> Dictionary:
	if leader_id != "protagonist" and (not active(life).has(leader_id) or not Dictionary(account_snapshot.get("roster", {})).has(leader_id)):
		return {"ok": false, "code": "leader_not_in_crew"}
	life.crew["leader_id"] = leader_id
	_publish("crew_leader_changed", {"leader_id": leader_id})
	return {"ok": true, "code": "leader_changed", "leader_id": leader_id}


func combat_support_profile(life: LifeState) -> Dictionary:
	var profile: Dictionary = {"damage_multiplier": 1.0, "armor": 0, "healing": 0, "route_scan_discount": 0}
	for character_id: String in active(life):
		var character: Dictionary = _data.character(character_id)
		match str(character.get("role", "")):
			"striker", "marksman": profile["damage_multiplier"] = float(profile["damage_multiplier"]) + 0.05
			"vanguard", "guardian": profile["armor"] = int(profile["armor"]) + 5
			"medic", "support": profile["healing"] = int(profile["healing"]) + 8
			"netrunner": profile["route_scan_discount"] = 5
	return profile


func _ensure(life: LifeState) -> void:
	if not life.crew is Dictionary:
		life.crew = {}
	if not life.crew.get("active", []) is Array:
		life.crew["active"] = []
	if not life.crew.has("leader_id"):
		life.crew["leader_id"] = "protagonist"
	if not life.crew.get("affinity", {}) is Dictionary:
		life.crew["affinity"] = {}


func _publish(event_name: StringName, payload: Dictionary) -> void:
	if _events != null:
		_events.publish(event_name, payload)
