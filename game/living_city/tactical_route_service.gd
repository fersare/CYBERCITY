class_name TacticalRouteService
extends RefCounted

const SCAN_MINUTES: int = 10

var _player_data: PlayerDataManager
var _travel: TravelService
var _world: WorldDirectorService
var _action_time: ActionTimeService
var _events: EventHub


func _init(player_data: PlayerDataManager, travel: TravelService, world: WorldDirectorService, action_time: ActionTimeService, events: EventHub = null) -> void:
	_player_data = player_data
	_travel = travel
	_world = world
	_action_time = action_time
	_events = events


func compose(life: LifeState, destination_id: String, mode_id: String, scanned: bool = false) -> Dictionary:
	if life == null:
		return {"ok": false, "code": "missing_life"}
	var origin_id: String = _travel.current_location(life)
	var destination: Dictionary = _player_data.location(destination_id)
	var estimate: Dictionary = _travel.estimate(origin_id, destination_id, mode_id, life)
	if destination.is_empty() or not estimate.get("ok", false):
		return estimate
	var sector_id: String = str(destination.get("sector_id", "sector_street"))
	var weather: Dictionary = _world.route_modifiers(life, sector_id, mode_id)
	var base_risk: float = float(_player_data.travel_mode(mode_id).get("risk", 0.0))*float(estimate.get("risk_multiplier",1.0))
	var profiles: Array[Dictionary] = [
		{"route_id":"fast", "label":"RÁPIDA", "time":0.85, "risk":1.25, "exposure":1.15, "heat":2},
		{"route_id":"safe", "label":"SEGURA", "time":1.15, "risk":0.65, "exposure":0.80, "heat":0},
		{"route_id":"discreet", "label":"DISCRETA", "time":1.05, "risk":0.78, "exposure":0.48, "heat":-2},
	]
	var alternatives: Array = []
	var hazards: Dictionary = {}
	for id: String in _player_data.sector_ids():
		var state := _world.sector_state(life,id)
		hazards[id] = (1.0+maxf(float(state.get("unrest",50))-float(state.get("security",50)),0)/200.0)*float(_world.route_modifiers(life,id,mode_id).get("risk_multiplier",1.0))
	for profile: Dictionary in profiles:
		estimate = _travel.estimate(origin_id,destination_id,mode_id,life,str(profile.route_id),hazards)
		if not estimate.get("ok",false): continue
		var route: Dictionary = estimate.route
		var time_multiplier := 1.0
		var risk_multiplier := float(route.get("risk_factor",1.0))
		var confidence := 1.0
		# The worst traversed weather is conservative; intermediate districts count too.
		for crossed: String in route.sector_path:
			var w := _world.route_modifiers(life,crossed,mode_id)
			time_multiplier = maxf(time_multiplier,float(w.get("time_multiplier",1.0)))
			risk_multiplier = maxf(risk_multiplier,float(route.risk_factor)*float(hazards.get(crossed,1.0)))
			confidence = minf(confidence,float(w.get("confidence",1.0)))
		base_risk = float(_player_data.travel_mode(mode_id).get("risk",0.0))*float(estimate.get("risk_multiplier",1.0))
		alternatives.append({
			"route_id": profile["route_id"], "label": profile["label"],
			"minutes": maxi(1, int(ceil(float(estimate.get("base_minutes",estimate.get("minutes",1))) * time_multiplier))),
			"fare": int(estimate.get("fare", 0)),
			"risk": snappedf(clampf(base_risk * risk_multiplier, 0.0, 0.95), 0.001),
			"exposure":route.exposure, "route":route, "heat_delta": maxi(0,int(profile["heat"])-int(estimate.get("heat_reduction",0))) if int(profile["heat"])>0 else profile["heat"],
			"confidence": confidence if scanned else minf(confidence, 0.55),
			"revealed": scanned,
			"modifiers": {"profile":profile.route_id,"hazards":hazards,"time_multiplier": time_multiplier, "risk_multiplier": risk_multiplier, "heat_delta": profile["heat"]},
		})
	return {
		"ok": true, "code": "routes_composed", "origin_id": origin_id, "destination_id": destination_id,
		"mode_id": mode_id, "sector_id": sector_id, "weather_id": weather.get("weather_id", "clear"),
		"underground_available": bool(weather.get("unlocks_underground", false)), "scanned": scanned,
		"alternatives": alternatives,
	}


func scan(life: LifeState, destination_id: String, mode_id: String, operation_id: String = "") -> Dictionary:
	var preview: Dictionary = compose(life, destination_id, mode_id, false)
	if not preview.get("ok", false):
		return preview
	var committed: Dictionary = _action_time.perform_dynamic("scan_route", SCAN_MINUTES, operation_id)
	if not committed.get("ok", false):
		return committed
	var result: Dictionary = compose(life, destination_id, mode_id, true)
	_publish("route_scanned", {"destination_id": destination_id, "mode_id": mode_id, "minutes": SCAN_MINUTES})
	return result


func execute(life: LifeState, plan: Dictionary, route_id: String, rng: RandomNumberGenerator, operation_id: String = "") -> Dictionary:
	if not plan.get("ok", false):
		return {"ok": false, "code": "invalid_route_plan"}
	if not operation_id.is_empty() and life.resolved_operations.has(operation_id):
		return {"ok":true,"code":"already_completed","minutes":0}
	if str(plan.get("origin_id","")) != _travel.current_location(life):
		return {"ok":false,"code":"stale_route_plan"}
	# Recompose against live time, weather, ownership and world control before committing.
	plan = compose(life,str(plan.destination_id),str(plan.mode_id),bool(plan.get("scanned",false)))
	if not plan.get("ok",false): return plan
	var selected: Dictionary = {}
	for value: Variant in plan.get("alternatives", []):
		if str(Dictionary(value).get("route_id", "")) == route_id:
			selected = Dictionary(value)
			break
	if selected.is_empty():
		return {"ok": false, "code": "unknown_route_alternative"}
	var result: Dictionary = _travel.travel(life, str(plan.get("destination_id", "")), str(plan.get("mode_id", "")), rng, operation_id, "", Dictionary(selected.get("modifiers", {})))
	if result.get("ok", false) and result.get("code","") == "arrived":
		_publish("travel_completed", {"destination_id": plan.get("destination_id", ""), "destination_sector": plan.get("sector_id", ""), "route_id": route_id, "risk": int(float(selected.get("risk", 0.0)) * 100.0)})
	return result


func _publish(event_name: StringName, payload: Dictionary) -> void:
	if _events != null:
		_events.publish(event_name, payload)
