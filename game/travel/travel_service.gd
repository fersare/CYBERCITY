class_name TravelService
extends RefCounted

var _data: PlayerDataManager
var _economy: EconomyService
var _neural: NeuralService
var _clock: WorldClock
var _saves: SaveCoordinator
var _events: EventHub
var _random: RandomService
var _action_time: ActionTimeService
var _city_data: LivingCityData
var _atlas_graph: RefCounted
const Livelihood = preload("res://living_city/livelihood_service.gd")


func _init(data: PlayerDataManager, economy: EconomyService, neural: NeuralService, clock: WorldClock, saves: SaveCoordinator, events: EventHub, random: RandomService) -> void:
	_data = data
	_economy = economy
	_neural = neural
	_clock = clock
	_saves = saves
	_events = events
	_random = random


func set_action_time(service: ActionTimeService) -> void:
	_action_time = service


func bind_random(service: RandomService) -> void:
	_random = service


func bind_city_data(data: LivingCityData) -> void:
	_city_data=data


func can_access(life: LifeState, location_id: String, total_minutes: int) -> bool:
	if _data.location(location_id).is_empty(): return false
	if is_open(location_id,total_minutes): return true
	if life==null or _city_data==null: return false
	for property_id: String in life.properties:
		if str(_city_data.property(property_id).get("location_id",""))==location_id: return true
	for property_id: String in Livelihood.RENT_RATES:
		if Livelihood.lease_active(life,property_id,total_minutes) and str(_city_data.property(property_id).get("location_id",""))==location_id: return true
	return false

func vehicle_effects(life: LifeState, vehicle_id: String = "") -> Dictionary:
	var id := owned_vehicle_id(life) if vehicle_id.is_empty() else vehicle_id
	var row: Dictionary=_city_data.vehicle(id) if _city_data!=null else {}
	if row.is_empty(): return {"time_multiplier":1.0,"risk_multiplier":1.0,"heat_reduction":0}
	var protection := float(row.handling)*0.5+float(row.armor)*0.3+float(row.security)*0.2
	return {"time_multiplier":clampf(1.35-float(row.speed)*0.007,0.6,1.1),"risk_multiplier":clampf(1.25-protection*0.006,0.55,1.0),"heat_reduction":int(row.stealth)/40}


func current_location(life: LifeState) -> String:
	return str(_ensure_travel(life).get("current_location", _default_location()))


func has_owned_vehicle(life: LifeState) -> bool:
	if life == null or life.player == null or life.player.world == null:
		return false
	return not str(life.player.world.travel.get("owned_vehicle_id", "")).strip_edges().is_empty()


func owned_vehicle_id(life: LifeState) -> String:
	if life == null or life.player == null or life.player.world == null:
		return ""
	return str(life.player.world.travel.get("owned_vehicle_id", ""))


func register_owned_vehicle(life: LifeState, vehicle_id: String) -> Dictionary:
	if life == null or life.player == null or life.player.world == null:
		return {"ok": false, "code": "missing_life"}
	var normalized: String = vehicle_id.strip_edges()
	if normalized.is_empty():
		return {"ok": false, "code": "invalid_vehicle"}
	var delivery: Dictionary=Livelihood.state(life).get("delivery",{})
	if not str(delivery.get("vehicle_id","")).is_empty() and str(delivery.vehicle_id)!=normalized: return {"ok":false,"code":"cargo_vehicle_assigned"}
	_ensure_travel(life)["owned_vehicle_id"] = normalized
	return {"ok": true, "code": "vehicle_registered", "vehicle_id": normalized}


func discovered(life: LifeState) -> Array[String]:
	var found: Array[String] = []
	for location_id: Variant in _ensure_travel(life).get("discovered", []):
		found.append(str(location_id))
	for location_id: String in _data.locations():
		var definition: Dictionary = _data.location(location_id)
		if bool(definition.get("discovered_from_start", false)) and not bool(definition.get("hidden", false)) and not found.has(location_id):
			found.append(location_id)
	return found


func discover(life: LifeState, location_id: String) -> Dictionary:
	if _data.location(location_id).is_empty():
		return {"ok": false, "code": "unknown_location"}
	var state: Dictionary = _ensure_travel(life)
	var found: Array = state.get("discovered", [])
	if found.has(location_id) or location_id in discovered(life):
		return {"ok": true, "code": "already_discovered"}
	found.append(location_id)
	state["discovered"] = found
	return {"ok": true, "code": "discovered", "location_id": location_id}


func is_open(location_id: String, total_minutes: int) -> bool:
	var hours: Dictionary = _data.location(location_id).get("hours", {"open": 0, "close": 24})
	var hour: int = (total_minutes % WorldClock.MINUTES_PER_DAY) / 60
	var opens: int = int(hours.get("open", 0))
	var closes: int = int(hours.get("close", 24))
	if opens == closes:
		return true
	if closes > opens:
		return hour >= opens and hour < closes
	return hour >= opens or hour < closes


func travel(life: LifeState, destination_id: String, mode_id: String, rng: RandomNumberGenerator, operation_id: String = "", force_event: String = "", route_modifiers: Dictionary = {}) -> Dictionary:
	if operation_id.is_empty():
		operation_id = LifeState.create_id()
	if life.resolved_operations.has(operation_id):
		return {"ok": true, "code": "already_completed", "minutes": 0}
	var destination: Dictionary = _data.location(destination_id)
	if destination.is_empty():
		return {"ok": false, "code": "unknown_destination"}
	var mode: Dictionary = _data.travel_mode(mode_id)
	if mode.is_empty():
		return {"ok": false, "code": "unknown_mode"}
	if bool(mode.get("requires_owned_vehicle", false)) and not has_owned_vehicle(life):
		return {"ok": false, "code": "vehicle_not_owned"}
	# Validate an explicitly requested event before route lookup so callers get
	# the deterministic catalog error even when the current node has no road for
	# that mode.
	if not force_event.is_empty() and force_event != "none" and _data.travel_event(force_event).is_empty():
		return {"ok": false, "code": "unknown_forced_event"}
	if not destination_id in discovered(life):
		return {"ok": false, "code": "undiscovered"}
	if destination_id == current_location(life):
		return {"ok": false, "code": "already_there"}
	# Travel must use the same explicit road graph that the map previews. A
	# mode cannot silently cut across buildings or use a road that disallows it.
	var route: Dictionary = find_route(current_location(life), destination_id, mode_id, str(route_modifiers.get("profile", "fast")), Dictionary(route_modifiers.get("hazards", {})))
	if not route.get("ok", false):
		return {"ok": false, "code": str(route.get("code", "no_road_route"))}
	var distance: float = float(route.get("travel_units", route.get("distance", 0.0)))
	var time_multiplier: float = maxf(float(route_modifiers.get("time_multiplier", 1.0)), 0.1)
	var risk_multiplier: float = maxf(float(route_modifiers.get("risk_multiplier", 1.0)), 0.0)
	var effects := vehicle_effects(life) if mode_id=="vehicle" else {"time_multiplier":1.0,"risk_multiplier":1.0,"heat_reduction":0}
	time_multiplier*=float(effects.time_multiplier); risk_multiplier*=float(effects.risk_multiplier)
	var minutes: int = maxi(int(ceil(distance * float(mode.get("minutes_per_unit", 0.0)) * time_multiplier)), 1)
	var fare: int = maxi(int(ceil(float(route.get("fare_distance", distance)) * float(mode.get("credits_per_unit", 0)))), 0)
	if not can_access(life,destination_id, _clock.total_minutes + minutes):
		return {"ok": false, "code": "closed"}
	if _economy.credits(life) < fare:
		return {"ok": false, "code": "insufficient_credits"}
	var previous_rng_state: int = rng.state
	var previous_rng_streams: Dictionary = life.rng_streams.duplicate(true)
	var previous_random_snapshot: Dictionary = _random.snapshot() if _random != null else {}
	var event_result: Dictionary = _resolve_event(life, mode, rng, force_event)
	if event_result.get("code", "") == "unknown_forced_event":
		return {"ok": false, "code": "unknown_forced_event"}
	var effective_risk: float = clampf(float(mode.get("risk", 0.0)) * risk_multiplier, 0.0, 0.95)
	var delayed: bool = rng.randf() < effective_risk
	var delay_minutes: int = int(ceil(float(minutes) * 0.5)) if delayed else 0
	var total_minutes: int = minutes + delay_minutes + int(event_result.get("minutes", 0))
	if not can_access(life,destination_id,_clock.total_minutes+total_minutes):
		life.rng_streams=previous_rng_streams; rng.state=previous_rng_state
		if _random!=null: _random.restore(previous_random_snapshot)
		return {"ok":false,"code":"closed"}
	var previous_credits: int = _economy.credits(life)
	var previous_travel: Dictionary = _ensure_travel(life).duplicate(true)
	var previous_reputation: Dictionary = life.reputation.duplicate(true)
	_economy.spend_credits(life, fare)
	_economy.add_credits(life, int(event_result.get("credits", 0)))
	var state: Dictionary = _ensure_travel(life)
	state["current_location"] = destination_id
	state["last_mode"]=mode_id
	state["last_vehicle_id"]=owned_vehicle_id(life) if mode_id=="vehicle" else ""
	var found: Array = state.get("discovered", [])
	if not found.has(destination_id) and not destination_id in discovered(life):
		found.append(destination_id)
	state["discovered"] = found
	var discover_id: String = str(event_result.get("discover", ""))
	if not discover_id.is_empty() and not discover_id in discovered(life):
		found.append(discover_id)
		state["discovered"] = found
	if int(route_modifiers.get("heat_delta", 0)) != 0:
		var heat_delta := int(route_modifiers.get("heat_delta",0))
		if heat_delta>0: heat_delta=maxi(0,heat_delta-int(effects.heat_reduction))
		life.reputation["heat"] = maxi(0, int(life.reputation.get("heat", 0)) + heat_delta)
	var committed: Dictionary
	if _action_time != null:
		committed = _action_time.perform_dynamic("travel_" + mode_id, total_minutes, operation_id)
	else:
		committed = _legacy_commit_time(life, "travel_" + mode_id, total_minutes, operation_id)
	if not committed.get("ok", false):
		life.economy["credits"] = previous_credits
		life.player.world.travel = previous_travel
		life.reputation = previous_reputation
		life.rng_streams = previous_rng_streams
		rng.state = previous_rng_state
		if _random != null:
			_random.restore(previous_random_snapshot)
		return committed
	return {"ok": true, "code": "arrived", "destination": destination_id, "mode": mode_id, "minutes": total_minutes, "fare": fare, "risk": effective_risk, "delayed": delayed, "event": event_result.get("event", {}), "route": route}


func estimate(from_id: String, to_id: String, mode_id: String, life: LifeState = null, profile: String = "fast", hazards: Dictionary = {}) -> Dictionary:
	var mode: Dictionary = _data.travel_mode(mode_id)
	if mode.is_empty() or _data.location(from_id).is_empty() or _data.location(to_id).is_empty():
		return {"ok": false, "code": "unknown_estimate"}
	if bool(mode.get("requires_owned_vehicle", false)) and (life == null or not has_owned_vehicle(life)):
		return {"ok": false, "code": "vehicle_not_owned", "fare": 0}
	var route: Dictionary = find_route(from_id, to_id, mode_id, profile, hazards)
	if not route.get("ok", false):
		return {"ok": false, "code": str(route.get("code", "no_road_route"))}
	var distance: float = float(route.get("travel_units", route.get("distance", 0.0)))
	var effects := vehicle_effects(life) if mode_id=="vehicle" else {"time_multiplier":1.0,"risk_multiplier":1.0,"heat_reduction":0}
	var base_minutes := distance*float(mode.get("minutes_per_unit",0.0))*float(effects.time_multiplier)
	return {
		"ok": true,
		"code": "estimated",
		"minutes": maxi(int(ceil(base_minutes)), 1),
		"base_minutes":base_minutes,"risk_multiplier":effects.risk_multiplier,"heat_reduction":effects.heat_reduction,
		"fare": maxi(int(ceil(float(route.get("fare_distance",distance)) * float(mode.get("credits_per_unit", 0)))), 0),
		"route":route,
	}


func find_route(from_id: String, to_id: String, mode_id: String, profile: String = "fast", hazards: Dictionary = {}) -> Dictionary:
	if _atlas_graph == null:
		_atlas_graph = preload("res://travel/atlas_route_graph.gd").new(_data)
	return _atlas_graph.find_route(from_id, to_id, mode_id, profile, hazards)


func _find_legacy_route(from_id: String, to_id: String, mode_id: String) -> Dictionary:
	var origin: Dictionary = _data.location(from_id)
	var destination: Dictionary = _data.location(to_id)
	if origin.is_empty() or destination.is_empty():
		return {"ok": false, "code": "unknown_location", "points": [], "road_ids": [], "sector_path": []}
	var start_sector: String = str(origin.get("sector_id", ""))
	var goal_sector: String = str(destination.get("sector_id", ""))
	var start_node: String = str(origin.get("road_node", ""))
	var goal_node: String = str(destination.get("road_node", ""))
	if start_sector.is_empty() or goal_sector.is_empty() or start_node.is_empty() or goal_node.is_empty():
		return {"ok": false, "code": "route_node_missing", "points": [], "road_ids": [], "sector_path": []}
	var start_key: String = _route_key(start_sector, start_node)
	var goal_key: String = _route_key(goal_sector, goal_node)
	var distances: Dictionary = {start_key: 0.0}
	var previous: Dictionary = {}
	var open: Array = [{"key": start_key, "distance": 0.0}]
	while not open.is_empty():
		var best_index: int = 0
		for index: int in range(1, open.size()):
			if float(Dictionary(open[index]).get("distance", INF)) < float(Dictionary(open[best_index]).get("distance", INF)):
				best_index = index
		var current: Dictionary = open.pop_at(best_index)
		var current_key: String = str(current.get("key", ""))
		if current_key == goal_key:
			break
		var split: PackedStringArray = current_key.split("::")
		if split.size() != 2:
			continue
		var current_sector: String = split[0]
		var current_node: String = split[1]
		for connection: Variant in _route_connections(current_sector, current_node, mode_id):
			var link: Dictionary = connection
			var next_key: String = _route_key(str(link.get("to_sector", "")), str(link.get("to_node", "")))
			var candidate: float = float(current.get("distance", 0.0)) + float(link.get("distance", 0.0))
			if candidate >= float(distances.get(next_key, INF)):
				continue
			distances[next_key] = candidate
			previous[next_key] = {
				"from": current_key,
				"points": Array(link.get("points", [])).duplicate(true),
				"edge_id": str(link.get("edge_id", "")),
				"from_sector": str(link.get("from_sector", current_sector)),
				"to_sector": str(link.get("to_sector", current_sector)),
			}
			open.append({"key": next_key, "distance": candidate})
	if not distances.has(goal_key):
		return {"ok": false, "code": "no_road_route", "points": [], "road_ids": [], "sector_path": []}
	var links: Array = []
	var cursor: String = goal_key
	while cursor != start_key:
		if not previous.has(cursor):
			return {"ok": false, "code": "route_reconstruction_failed", "points": [], "road_ids": [], "sector_path": []}
		var link: Dictionary = previous[cursor]
		links.push_front(link)
		cursor = str(link.get("from", ""))
	var points: Array = []
	var global_points: Array = []
	var road_ids: Array[String] = []
	var sector_path: Array[String] = []
	var points_by_sector: Dictionary = {}
	for link_value: Variant in links:
		var link: Dictionary = link_value
		var link_points: Array = Array(link.get("points", [])).duplicate(true)
		var from_sector: String = str(link.get("from_sector", ""))
		var to_sector: String = str(link.get("to_sector", from_sector))
		for point_index: int in range(link_points.size()):
			var point_value: Variant = link_points[point_index]
			var point: Array = point_value
			if point.size() < 2:
				continue
			var normalized := Vector2(float(point[0]), float(point[1]))
			if points.is_empty() or points.back().distance_to(normalized) > 0.01:
				points.append(normalized)
			# Sector artwork is rendered independently at zoom level, while the
			# global map is a four-quadrant composition. Project each point into
			# its quadrant instead of concatenating unrelated local coordinates.
			var point_sector: String = from_sector
			if from_sector != to_sector and point_index == link_points.size() - 1:
				point_sector = to_sector
			var projected := _project_sector_point(point_sector, normalized)
			if global_points.is_empty() or global_points.back().distance_to(projected) > 0.01:
				global_points.append(projected)
		var edge_id: String = str(link.get("edge_id", ""))
		if not edge_id.is_empty():
			road_ids.append(edge_id)
			for edge_sector: String in [from_sector, to_sector]:
				if not edge_sector.is_empty() and not sector_path.has(edge_sector):
					sector_path.append(edge_sector)
		if not from_sector.is_empty():
			var sector_points: Array = points_by_sector.get(from_sector, [])
			if from_sector == to_sector:
				for point_value: Variant in link_points:
					sector_points.append(point_value)
			else:
				if not link_points.is_empty():
					sector_points.append(link_points[0])
			points_by_sector[from_sector] = sector_points
		if not to_sector.is_empty() and to_sector != from_sector and not link_points.is_empty():
			var destination_points: Array = points_by_sector.get(to_sector, [])
			destination_points.append(link_points.back())
			points_by_sector[to_sector] = destination_points
	if points.is_empty():
		points = [Vector2(float(origin.get("x", 0.0)), float(origin.get("y", 0.0))), Vector2(float(destination.get("x", 0.0)), float(destination.get("y", 0.0)))]
	if global_points.is_empty():
		global_points = [_project_sector_point(start_sector, Vector2(float(origin.get("x", 0.0)), float(origin.get("y", 0.0)))), _project_sector_point(goal_sector, Vector2(float(destination.get("x", 0.0)), float(destination.get("y", 0.0))))]
	return {"ok": true, "code": "route_found", "points": points, "global_points": global_points, "points_by_sector": points_by_sector, "road_ids": road_ids, "sector_path": sector_path, "distance": float(distances[goal_key])}


func _project_sector_point(sector_id: String, local_point: Vector2) -> Vector2:
	var sector: Dictionary = _data.sector(sector_id)
	var anchor: Array = Array(sector.get("global_anchor", [50.0, 50.0]))
	var anchor_x: float = float(anchor[0]) if anchor.size() > 0 else 50.0
	var anchor_y: float = float(anchor[1]) if anchor.size() > 1 else 50.0
	# The v4 master is laid out as four readable districts with a small
	# central overlap. Keeping the scale here explicit makes global route
	# previews follow the same composition as the master artwork.
	const QUADRANT_SCALE := 0.46
	return Vector2(anchor_x + (local_point.x - 50.0) * QUADRANT_SCALE, anchor_y + (local_point.y - 50.0) * QUADRANT_SCALE)


func _distance(from_id: String, to_id: String) -> float:
	var route: Dictionary = find_route(from_id, to_id, "walk")
	if route.get("ok", false):
		return float(route.get("distance", 0.0))
	var origin: Dictionary = _data.location(from_id)
	var destination: Dictionary = _data.location(to_id)
	if str(origin.get("sector_id", "")) != str(destination.get("sector_id", "")):
		return _data.inter_sector_distance()
	var delta := Vector2(float(destination.get("x", 0.0)) - float(origin.get("x", 0.0)), float(destination.get("y", 0.0)) - float(origin.get("y", 0.0)))
	return delta.length()


func _route_key(sector_id: String, node_id: String) -> String:
	return sector_id + "::" + node_id


func _route_connections(sector_id: String, node_id: String, mode_id: String) -> Array:
	var result: Array = []
	var graph: Dictionary = _data.road_graph(sector_id)
	for edge_value: Variant in graph.get("edges", []):
		var edge: Dictionary = edge_value
		var from_id: String = str(edge.get("from", ""))
		var to_id: String = str(edge.get("to", ""))
		var modes: Array = edge.get("modes", [])
		if not modes.has(mode_id):
			continue
		if from_id == node_id:
			result.append({"from_sector": sector_id, "to_sector": sector_id, "to_node": to_id, "distance": float(edge.get("distance", 0.0)), "points": Array(edge.get("points", [])).duplicate(true), "edge_id": str(edge.get("edge_id", "")), "sector": sector_id})
		elif to_id == node_id:
			var reverse_points: Array = Array(edge.get("points", [])).duplicate(true)
			reverse_points.reverse()
			result.append({"from_sector": sector_id, "to_sector": sector_id, "to_node": from_id, "distance": float(edge.get("distance", 0.0)), "points": reverse_points, "edge_id": str(edge.get("edge_id", "")), "sector": sector_id})
	for portal_value: Variant in _data.route_portals():
		var portal: Dictionary = portal_value
		var modes: Array = portal.get("modes", [])
		if not modes.has(mode_id):
			continue
		if str(portal.get("from_sector", "")) == sector_id and str(portal.get("from_node", "")) == node_id:
			result.append({"from_sector": sector_id, "to_sector": str(portal.get("to_sector", "")), "to_node": str(portal.get("to_node", "")), "distance": float(portal.get("distance", 0.0)), "points": [_route_node_point(sector_id, node_id), _route_node_point(str(portal.get("to_sector", "")), str(portal.get("to_node", "")))], "edge_id": str(portal.get("portal_id", "")), "sector": sector_id})
		elif str(portal.get("to_sector", "")) == sector_id and str(portal.get("to_node", "")) == node_id:
			result.append({"from_sector": sector_id, "to_sector": str(portal.get("from_sector", "")), "to_node": str(portal.get("from_node", "")), "distance": float(portal.get("distance", 0.0)), "points": [_route_node_point(sector_id, node_id), _route_node_point(str(portal.get("from_sector", "")), str(portal.get("from_node", "")))], "edge_id": str(portal.get("portal_id", "")), "sector": sector_id})
	return result


func _route_node_point(sector_id: String, node_id: String) -> Array:
	for node_value: Variant in _data.road_graph(sector_id).get("nodes", []):
		var node: Dictionary = node_value
		if str(node.get("node_id", "")) == node_id:
			return [float(node.get("x", 0.0)), float(node.get("y", 0.0))]
	return [0.0, 0.0]


func _resolve_event(life: LifeState, mode: Dictionary, rng: RandomNumberGenerator, force_event: String) -> Dictionary:
	if force_event == "none":
		return {"event": {}, "credits": 0, "minutes": 0, "discover": ""}
	if not force_event.is_empty():
		var forced: Dictionary = _data.travel_event(force_event)
		if forced.is_empty():
			return {"code": "unknown_forced_event"}
		if not _event_eligible(life, forced):
			return {"event": {}, "credits": 0, "minutes": 0, "discover": ""}
		return _apply_event(forced, rng)
	if rng.randf() >= float(mode.get("event_chance", 0.0)):
		return {"event": {}, "credits": 0, "minutes": 0, "discover": ""}
	var eligible: Array = []
	var total_weight: float = 0.0
	for event: Variant in _data.travel_events():
		if _event_eligible(life, event):
			eligible.append(event)
			total_weight += float(event.get("weight", 0.0))
	if eligible.is_empty():
		return {"event": {}, "credits": 0, "minutes": 0, "discover": ""}
	var cursor: float = rng.randf_range(0.0, total_weight)
	var picked: Dictionary = eligible[0]
	for event: Variant in eligible:
		cursor -= float(event.get("weight", 0.0))
		if cursor <= 0.0:
			picked = event
			break
	return _apply_event(picked, rng)


func _event_eligible(life: LifeState, event: Dictionary) -> bool:
	var discover_id: String = str(Dictionary(event.get("effects", {})).get("discover", ""))
	return discover_id.is_empty() or not discover_id in discovered(life)


func _apply_event(event: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var effects: Dictionary = event.get("effects", {})
	var credits: int = rng.randi_range(int(effects.get("credits_min", 0)), int(effects.get("credits_max", 0)))
	return {"event": {"event_id": str(event.get("event_id", ""))}, "credits": credits, "minutes": int(effects.get("minutes", 0)), "discover": str(effects.get("discover", ""))}


func _ensure_travel(life: LifeState) -> Dictionary:
	if life.player.world.travel.is_empty():
		life.player.world.travel = {"current_location": _default_location(), "discovered": [], "owned_vehicle_id": ""}
	elif not life.player.world.travel.has("owned_vehicle_id"):
		life.player.world.travel["owned_vehicle_id"] = ""
	return life.player.world.travel


func _default_location() -> String:
	return _data.default_location()


func rest(life: LifeState, hours: int = 8, operation_id: String = "") -> Dictionary:
	if hours < 1 or hours > 8:
		return {"ok": false, "code": "invalid_hours"}
	if operation_id.is_empty():
		operation_id = LifeState.create_id()
	if life.resolved_operations.has(operation_id):
		return {"ok": true, "code": "already_completed", "minutes": 0}
	var minutes: int = hours * 60
	var previous_neural: Dictionary = life.player.neural.to_dict()
	var previous_state: String = str(_neural.nids(life.player).get("state", "stable"))
	var recovery: Dictionary = _neural.rest(life.player, hours)
	if not recovery.get("ok", false):
		return recovery
	var tick_result: Dictionary = _neural.tick(life.player, _clock.total_minutes + minutes)
	var committed: Dictionary
	if _action_time != null:
		committed = _action_time.perform_dynamic("rest", minutes, operation_id)
	else:
		committed = _legacy_commit_time(life, "rest", minutes, operation_id)
	if not committed.get("ok", false):
		life.player.neural = NeuralState.from_dict(previous_neural)
		return committed
	var next_state: String = str(_neural.nids(life.player).get("state", "stable"))
	if previous_state != next_state:
		_events.publish("neural_state_changed", {"version": 1, "previous_state": previous_state, "state": next_state, "life_id": life.life_id})
	if bool(tick_result.get("expired", false)):
		_events.publish("overclock_expired", {"version": 1, "life_id": life.life_id})
	return {"ok": true, "code": "rested", "minutes": minutes, "stress": life.player.neural.stress}


func _legacy_commit_time(life: LifeState, action_id: String, minutes: int, operation_id: String) -> Dictionary:
	var previous_minutes: int = _clock.total_minutes
	var previous_metadata := life.metadata.duplicate(true)
	var previous_notifications := life.notifications.duplicate(true)
	var previous_rng_streams: Dictionary = life.rng_streams.duplicate(true)
	if not _clock.advance_by_action(minutes):
		return {"ok": false, "code": "invalid_time_cost"}
	life.total_minutes = _clock.total_minutes
	life.resolved_operations.append(operation_id)
	if _random != null:
		life.rng_streams = _random.snapshot()
	Livelihood.new().process_until(life,life.total_minutes)
	var saved: Dictionary = _saves.save_life(life, life.revision)
	if not saved.get("ok", false):
		life.metadata=previous_metadata; life.notifications=previous_notifications
		_clock.reset(previous_minutes)
		life.total_minutes = previous_minutes
		life.rng_streams = previous_rng_streams
		life.resolved_operations.erase(operation_id)
		return saved
	_events.publish("world_time_advanced", {"version": 1, "action_id": action_id, "operation_id": operation_id, "life_id": life.life_id, "minutes": minutes, "total_minutes": _clock.total_minutes})
	_events.publish("action_confirmed", {"version": 1, "action_id": action_id, "operation_id": operation_id, "life_id": life.life_id})
	return {"ok": true, "code": "completed", "minutes": minutes, "total_minutes": _clock.total_minutes}
