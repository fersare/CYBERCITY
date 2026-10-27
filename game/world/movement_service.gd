class_name MovementService
extends RefCounted

const ARRIVAL_TOLERANCE: float = 0.5

var _data: PlayerDataManager
var _progression: ProgressionService


func _init(data: PlayerDataManager, progression: ProgressionService) -> void:
	_data = data
	_progression = progression


func set_target(world: WorldState, x: float, y: float) -> Dictionary:
	var map_definition: Dictionary = _data.local_map(world.map_id)
	if map_definition.is_empty():
		return {"ok": false, "code": "no_map"}
	var clamped: Vector2 = closest_walkable(map_definition, Vector2(x, y))
	world.target_x = clamped.x
	world.target_y = clamped.y
	return {"ok": true, "code": "target_set", "x": clamped.x, "y": clamped.y}


func set_stance(world: WorldState, stance: String) -> Dictionary:
	if not Dictionary(_data.stealth_config().get("stances", {})).has(stance):
		return {"ok": false, "code": "unknown_stance"}
	world.stance = stance
	return {"ok": true, "code": "stance_set", "stance": stance}


func step(world: WorldState, player: PlayerState, dt: float) -> Dictionary:
	if world.target_x < 0.0 or dt <= 0.0:
		return {"ok": true, "code": "idle", "arrived": false}
	var map_definition: Dictionary = _data.local_map(world.map_id)
	if map_definition.is_empty():
		return {"ok": false, "code": "no_map"}
	var position := Vector2(world.player_x, world.player_y)
	var target := Vector2(world.target_x, world.target_y)
	var distance: float = position.distance_to(target)
	if distance <= ARRIVAL_TOLERANCE:
		world.target_x = -1.0
		world.target_y = -1.0
		return {"ok": true, "code": "arrived", "arrived": true}
	var advance: float = minf(speed_for(player, world.stance) * dt, distance)
	var next: Vector2 = position + (target - position).normalized() * advance
	if _inside_obstacle(map_definition, next):
		return {"ok": true, "code": "blocked", "arrived": false}
	world.player_x = next.x
	world.player_y = next.y
	if next.distance_to(target) <= ARRIVAL_TOLERANCE:
		world.target_x = -1.0
		world.target_y = -1.0
		return {"ok": true, "code": "arrived", "arrived": true}
	return {"ok": true, "code": "moving", "arrived": false}


func speed_for(player: PlayerState, stance: String) -> float:
	var config: Dictionary = _data.stealth_config()
	var stance_data: Dictionary = Dictionary(config.get("stances", {})).get(stance, {"speed_mult": 1.0})
	var movement: float = float(_progression.derived_stats(player).get("movement", 100.0))
	return float(config.get("base_speed", 8.0)) * float(stance_data.get("speed_mult", 1.0)) * movement / 100.0


func inside_polygon(world: WorldState, x: float, y: float) -> bool:
	var map_definition: Dictionary = _data.local_map(world.map_id)
	if map_definition.is_empty():
		return false
	return _point_in_polygon(map_definition.get("walkable", []), Vector2(x, y))


func closest_walkable(map_definition: Dictionary, point: Vector2) -> Vector2:
	var polygon: Array = map_definition.get("walkable", [])
	if polygon.is_empty():
		return point
	if _point_in_polygon(polygon, point):
		return point
	var best := Vector2(float(polygon[0][0]), float(polygon[0][1]))
	var best_distance: float = point.distance_to(best)
	for index: int in range(polygon.size()):
		var a := Vector2(float(polygon[index][0]), float(polygon[index][1]))
		var next_point: Array = polygon[(index + 1) % polygon.size()]
		var b := Vector2(float(next_point[0]), float(next_point[1]))
		var candidate: Vector2 = _closest_on_segment(point, a, b)
		var candidate_distance: float = point.distance_to(candidate)
		if candidate_distance < best_distance:
			best = candidate
			best_distance = candidate_distance
	return best


func _point_in_polygon(polygon: Array, point: Vector2) -> bool:
	var inside: bool = false
	var count: int = polygon.size()
	for index: int in range(count):
		var a := Vector2(float(polygon[index][0]), float(polygon[index][1]))
		var next_point: Array = polygon[(index + 1) % count]
		var b := Vector2(float(next_point[0]), float(next_point[1]))
		if (a.y > point.y) != (b.y > point.y):
			var cross: float = (b.x - a.x) * (point.y - a.y) / (b.y - a.y) + a.x
			if point.x < cross:
				inside = not inside
	return inside


func _closest_on_segment(point: Vector2, a: Vector2, b: Vector2) -> Vector2:
	var segment: Vector2 = b - a
	var length_squared: float = segment.length_squared()
	if length_squared <= 0.0:
		return a
	var t: float = clampf((point - a).dot(segment) / length_squared, 0.0, 1.0)
	return a + segment * t


func _inside_obstacle(map_definition: Dictionary, point: Vector2) -> bool:
	for obstacle: Variant in map_definition.get("obstacles", []):
		var center := Vector2(float(obstacle.get("x", 0.0)), float(obstacle.get("y", 0.0)))
		if point.distance_to(center) < float(obstacle.get("radius", 0.0)):
			return true
	return false
