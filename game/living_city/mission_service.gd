class_name MissionService
extends RefCounted

var _definitions: Dictionary = {}
var _events: EventHub
var _notifications: NotificationService


func _init(events: EventHub = null, notifications: NotificationService = null) -> void:
	_events = events
	_notifications = notifications
	for definition: Dictionary in MissionCatalog.build():
		_definitions[str(definition["mission_id"])] = definition.duplicate(true)


func count() -> int:
	return _definitions.size()


func definition(mission_id: String) -> Dictionary:
	return Dictionary(_definitions.get(mission_id, {})).duplicate(true)


func unlock(life: LifeState, mission_id: String, now_minutes: int, source_news_id: String = "") -> Dictionary:
	if life == null or not _definitions.has(mission_id):
		return {"ok": false, "code": "unknown_mission"}
	_ensure(life)
	var states: Dictionary = Dictionary(life.missions["states"])
	if states.has(mission_id):
		return {"ok": true, "code": "already_unlocked", "state": Dictionary(states[mission_id]).duplicate(true)}
	var state: Dictionary = {
		"mission_id": mission_id,
		"status": "available",
		"stage_index": 0,
		"optional_completed": false,
		"source_news_id": source_news_id,
		"unlocked_at": now_minutes,
		"outcome_id": "",
	}
	states[mission_id] = state
	life.missions["states"] = states
	if _notifications != null:
		var def: Dictionary = definition(mission_id)
		_notifications.push(life, "mission", "NUEVA INVESTIGACIÓN", str(def.get("title", mission_id)), "nexus://operations/mission?id=" + mission_id, 3, "mission:" + mission_id, now_minutes)
	_publish("mission_unlocked", {"mission_id": mission_id, "source_news_id": source_news_id})
	return {"ok": true, "code": "unlocked", "state": state.duplicate(true)}


func start(life: LifeState, mission_id: String) -> Dictionary:
	var state: Dictionary = state_for(life, mission_id)
	if state.is_empty() or str(state.get("status", "")) not in ["available", "tracked"]:
		return {"ok": false, "code": "mission_not_available"}
	state["status"] = "active"
	_set_state(life, mission_id, state)
	track(life, mission_id)
	_publish("mission_started", {"mission_id": mission_id})
	return {"ok": true, "code": "started", "state": state}


func track(life: LifeState, mission_id: String) -> Dictionary:
	if state_for(life, mission_id).is_empty():
		return {"ok": false, "code": "mission_not_available"}
	if str(state_for(life,mission_id).get("status","")) in ["completed","failed"]:
		return {"ok":false,"code":"mission_finished"}
	life.missions["tracked_id"] = mission_id
	_publish("mission_tracked", {"mission_id": mission_id})
	return {"ok": true, "code": "tracked"}


func advance(life: LifeState, mission_id: String, optional_completed: bool = false) -> Dictionary:
	var state: Dictionary = state_for(life, mission_id)
	if state.is_empty() or str(state.get("status", "")) not in ["active", "partial"]:
		return {"ok": false, "code": "mission_not_active"}
	var stages: Array = Array(definition(mission_id).get("stages", []))
	if int(state.get("stage_index",0))>=stages.size(): return {"ok":false,"code":"wrong_stage"}
	state["optional_completed"] = bool(state.get("optional_completed", false)) or optional_completed
	state["stage_index"] = int(state.get("stage_index", 0)) + 1
	if int(state["stage_index"]) >= stages.size():
		state["status"] = "partial"
	_set_state(life, mission_id, state)
	_publish("mission_advanced", {"mission_id": mission_id, "stage_index": state["stage_index"]})
	return {"ok": true, "code": "advanced", "state": state}


func resolve(life: LifeState, mission_id: String, outcome_id: String, completed: bool = true) -> Dictionary:
	var state: Dictionary = state_for(life, mission_id)
	var definition_value: Dictionary = definition(mission_id)
	if state.is_empty() or definition_value.is_empty():
		return {"ok": false, "code": "mission_not_available"}
	if str(state.get("status","")) in ["completed","failed"]: return {"ok":false,"code":"mission_finished"}
	if str(state.get("status","")) not in ["active","partial"] or int(state.get("stage_index",0))<2:
		return {"ok":false,"code":"evidence_required"}
	var valid: bool = false
	for value: Variant in definition_value.get("outcomes", []):
		if str(Dictionary(value).get("outcome_id", "")) == outcome_id:
			valid = true
			break
	if not valid:
		return {"ok": false, "code": "unknown_outcome"}
	state["status"] = "completed" if completed else "failed"
	state["outcome_id"] = outcome_id
	_set_state(life, mission_id, state)
	if str(life.missions.get("tracked_id", "")) == mission_id:
		life.missions["tracked_id"] = ""
	_publish("mission_resolved", {"mission_id": mission_id, "outcome_id": outcome_id, "status": state["status"]})
	return {"ok": true, "code": "resolved", "state": state, "reward_credits": int(definition_value.get("reward_credits", 0))}


func state_for(life: LifeState, mission_id: String) -> Dictionary:
	if life == null:
		return {}
	_ensure(life)
	return Dictionary(Dictionary(life.missions.get("states", {})).get(mission_id, {})).duplicate(true)


func available(life: LifeState) -> Array:
	if life == null:
		return []
	_ensure(life)
	var result: Array = []
	for mission_id: Variant in Dictionary(life.missions["states"]):
		var state: Dictionary = Dictionary(life.missions["states"][mission_id])
		var entry: Dictionary = definition(str(mission_id))
		entry["state"] = state.duplicate(true)
		result.append(entry)
	result.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(Dictionary(a.get("state", {})).get("unlocked_at", 0)) > int(Dictionary(b.get("state", {})).get("unlocked_at", 0))
	)
	return result


func _ensure(life: LifeState) -> void:
	if not life.missions is Dictionary:
		life.missions = {}
	if not life.missions.get("states", {}) is Dictionary:
		life.missions["states"] = {}
	if not life.missions.has("tracked_id"):
		life.missions["tracked_id"] = ""


func _set_state(life: LifeState, mission_id: String, state: Dictionary) -> void:
	var states: Dictionary = Dictionary(life.missions.get("states", {}))
	states[mission_id] = state.duplicate(true)
	life.missions["states"] = states


func _publish(name: StringName, payload: Dictionary) -> void:
	if _events != null:
		_events.publish(name, payload)
