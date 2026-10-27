extends RefCounted

var _data: PlayerDataManager
var _adjacency: Dictionary = {}
var _positions: Dictionary = {}


func _init(data: PlayerDataManager) -> void:
	_data = data
	for sector_id: String in data.sector_ids():
		for node: Dictionary in data.road_graph(sector_id).get("nodes", []):
			_positions[_key(sector_id, str(node.node_id))] = project(sector_id, Vector2(node.x, node.y))
		for edge: Dictionary in data.road_graph(sector_id).get("edges", []):
			_add(_key(sector_id, edge.from), _key(sector_id, edge.to), edge, str(edge.edge_id))
	for portal: Dictionary in data.route_portals():
		_add(_key(portal.from_sector, portal.from_node), _key(portal.to_sector, portal.to_node), portal, str(portal.portal_id))


func project(sector_id: String, local_point: Vector2) -> Vector2:
	var b: Array = _data.sector(sector_id).get("global_bounds", [0,0,1,1])
	return Vector2(float(b[0]),float(b[1])) * 100.0 + local_point * Vector2(float(b[2]),float(b[3]))


func _key(sector_id: String, node_id: String) -> String:
	return sector_id + "::" + node_id


func _add(a: String, b: String, source: Dictionary, id: String) -> void:
	var points: Array = source.get("global_points", [])
	for direction: int in range(2):
		var from_key := a if direction == 0 else b
		var to_key := b if direction == 0 else a
		var line: Array = points.duplicate(true)
		if direction == 1: line.reverse()
		if not _adjacency.has(from_key): _adjacency[from_key] = []
		_adjacency[from_key].append({"to":to_key,"id":id,"points":line,"distance":source.distance,
			"modes":source.modes,"risk":source.get("risk",1.0),"exposure":source.get("exposure",1.0),
			"kind":source.get("transport_kind","access"),"line":source.get("metro_line","")})


func find_route(from_id: String, to_id: String, mode: String, profile: String = "fast", hazards: Dictionary = {}) -> Dictionary:
	if profile not in ["fast","safe","discreet"]: return {"ok":false,"code":"unknown_route_alternative"}
	var a := _data.location(from_id)
	var b := _data.location(to_id)
	if a.is_empty() or b.is_empty(): return {"ok":false,"code":"unknown_location"}
	if from_id == to_id: return {"ok":false,"code":"already_here"}
	var origin := _key(a.sector_id,a.road_node)
	var target := _key(b.sector_id,b.road_node)
	# Metro requires an actual train leg; access roads are not a substitute for rail.
	var start := origin + "|0"
	var goal := target + ("|1" if mode == "metro" else "|0")
	var costs := {start:0.0}
	var previous: Dictionary = {}
	var pending: Array = [{"key":start,"cost":0.0}]
	while not pending.is_empty():
		var best := 0
		for i: int in range(1,pending.size()):
			if float(pending[i].cost) < float(pending[best].cost): best = i
		var item: Dictionary = pending.pop_at(best)
		if float(item.cost) > float(costs[item.key]): continue
		if item.key == goal: break
		var parts := str(item.key).split("|")
		for edge: Dictionary in _adjacency.get(parts[0],[]):
			if not Array(edge.modes).has(mode): continue
			var used: bool = parts[1] == "1" or (mode == "metro" and edge.kind == "rail")
			var next: String = str(edge.to) + ("|1" if used else "|0")
			var travel_units := float(edge.distance) * (2.5 if mode == "metro" and edge.kind != "rail" else 1.0)
			var hazard := float(hazards.get(str(edge.to).split("::")[0],1.0))
			var weight := travel_units
			if profile == "safe": weight *= 1.0 + float(edge.risk) * hazard * 4.0
			elif profile == "discreet": weight *= 1.0 + float(edge.exposure) * 5.0
			var cost := float(item.cost) + weight
			if cost >= float(costs.get(next,INF)): continue
			costs[next] = cost
			previous[next] = {"from":item.key,"edge":edge}
			pending.append({"key":next,"cost":cost})
	if not costs.has(goal): return {"ok":false,"code":"no_road_route"}
	var legs: Array = []
	var cursor := goal
	while cursor != start:
		var link: Dictionary = previous[cursor]
		legs.push_front(link.edge)
		cursor = str(link.from)
	var points: Array = []
	var ids: Array[String] = []
	var sectors: Array[String] = [str(a.sector_id)]
	var distance := 0.0
	var travel_units := 0.0
	var fare_distance := 0.0
	var risk_sum := 0.0
	var exposure_sum := 0.0
	var rail_lines: Array[String] = []
	for leg: Dictionary in legs:
		ids.append(str(leg.id))
		var sector: String = str(leg.to).split("::")[0]
		if not sectors.has(sector): sectors.append(sector)
		distance += float(leg.distance)
		travel_units += float(leg.distance) * (2.5 if mode == "metro" and leg.kind != "rail" else 1.0)
		fare_distance += float(leg.distance) if mode != "metro" or leg.kind == "rail" else 0.0
		risk_sum += float(leg.distance)*float(leg.risk)
		exposure_sum += float(leg.distance)*float(leg.exposure)
		if not str(leg.line).is_empty() and (rail_lines.is_empty() or rail_lines.back()!=str(leg.line)):
			rail_lines.append(str(leg.line))
		for point: Array in leg.points:
			var p := Vector2(float(point[0]),float(point[1]))
			if points.is_empty() or not points.back().is_equal_approx(p): points.append(p)
	return {"ok":true,"code":"route_found","profile":profile,"global_points":points,"points":points,
		"road_ids":ids,"sector_path":sectors,"distance":distance,"travel_units":travel_units,
		"fare_distance":fare_distance,"risk_factor":risk_sum/maxf(distance,.01),
		"exposure":exposure_sum/maxf(distance,.01),"rail_lines":rail_lines,"legs":legs,"points_by_sector":{}}
