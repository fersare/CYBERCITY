class_name StealthService
extends RefCounted

var _data: PlayerDataManager
var _progression: ProgressionService


func _init(data: PlayerDataManager, progression: ProgressionService) -> void:
	_data = data
	_progression = progression


func step(world: WorldState, player: PlayerState, map_definition: Dictionary, dt: float) -> Dictionary:
	var events: Array = []
	if dt <= 0.0:
		return {"ok": true, "code": "stepped", "events": events}
	var config: Dictionary = _data.stealth_config()
	for entry: Variant in world.npcs:
		var npc: Dictionary = entry
		if str(npc.get("state", "")) == "down":
			continue
		var definition: Dictionary = _data.npc(str(npc.get("npc_id", "")))
		if definition.is_empty():
			continue
		_patrol(npc, definition, dt)
		var sight: Dictionary = _sight(npc, definition, world, player, map_definition, config)
		var meter: float = float(npc.get("meter", 0.0))
		if bool(sight.get("visible", false)):
			var detection: Dictionary = config.get("detection", {})
			meter += float(detection.get("rate_per_second", 0.0)) * float(sight.get("pressure", 0.0)) * dt
		else:
			meter -= float(Dictionary(config.get("detection", {})).get("decay_per_second", 0.0)) * dt
		meter = clampf(meter, 0.0, 100.0)
		npc["meter"] = meter
		var next_state: String = _band_for(meter, config)
		if next_state != str(npc.get("state", "unaware")):
			events.append({"npc_id": str(npc.get("npc_id", "")), "from": str(npc.get("state", "unaware")), "to": next_state})
			npc["state"] = next_state
	return {"ok": true, "code": "stepped", "events": events}


func takedown(world: WorldState, player: PlayerState, map_definition: Dictionary, npc_id: String) -> Dictionary:
	var npc: Dictionary = _find_npc(world, npc_id)
	if npc.is_empty():
		return {"ok": false, "code": "unknown_npc"}
	if str(npc.get("state", "")) == "down":
		return {"ok": false, "code": "already_down"}
	var config: Dictionary = _data.stealth_config()
	var rules: Dictionary = config.get("takedown", {})
	if bool(rules.get("requires_unaware", true)) and str(npc.get("state", "")) != "unaware":
		return {"ok": false, "code": "spotted"}
	var npc_position := Vector2(float(npc.get("x", 0.0)), float(npc.get("y", 0.0)))
	var player_position := Vector2(world.player_x, world.player_y)
	if npc_position.distance_to(player_position) > float(rules.get("range", 0.0)):
		return {"ok": false, "code": "too_far"}
	npc["state"] = "down"
	npc["meter"] = 0.0
	var definition: Dictionary = _data.npc(npc_id)
	var reward: int = int(round(float(definition.get("takedown_xp", 0)) * float(rules.get("xp_reward_mult", 1.0))))
	var events: Array = []
	if reward > 0:
		_progression.add_xp(player, reward)
	for entry: Variant in world.npcs:
		var witness: Dictionary = entry
		if str(witness.get("npc_id", "")) == npc_id or str(witness.get("state", "")) == "down":
			continue
		var witness_definition: Dictionary = _data.npc(str(witness.get("npc_id", "")))
		if witness_definition.is_empty():
			continue
		var sight: Dictionary = _sight(witness, witness_definition, world, player, map_definition, config)
		if bool(sight.get("visible", false)):
			var threshold: float = float(Dictionary(config.get("detection", {})).get("suspicious_at", 40.0))
			witness["meter"] = maxf(float(witness.get("meter", 0.0)), threshold)
			if str(witness.get("state", "unaware")) == "unaware":
				witness["state"] = "suspicious"
				events.append({"npc_id": str(witness.get("npc_id", "")), "from": "unaware", "to": "suspicious"})
	return {"ok": true, "code": "takedown_done", "npc_id": npc_id, "xp": reward, "events": events}


func _patrol(npc: Dictionary, definition: Dictionary, dt: float) -> void:
	var patrol: Array = definition.get("patrol", [])
	if patrol.is_empty():
		return
	var waypoint: Dictionary = patrol[int(npc.get("waypoint_index", 0)) % patrol.size()]
	var position := Vector2(float(npc.get("x", 0.0)), float(npc.get("y", 0.0)))
	var goal := Vector2(float(waypoint.get("x", 0.0)), float(waypoint.get("y", 0.0)))
	var distance: float = position.distance_to(goal)
	if distance <= 1.0:
		npc["waypoint_index"] = (int(npc.get("waypoint_index", 0)) + 1) % patrol.size()
		return
	var advance: float = minf(float(definition.get("speed", 0.0)) * dt, distance)
	var direction: Vector2 = (goal - position).normalized()
	npc["x"] = position.x + direction.x * advance
	npc["y"] = position.y + direction.y * advance
	npc["facing"] = direction.angle()


func _sight(npc: Dictionary, definition: Dictionary, world: WorldState, player: PlayerState, map_definition: Dictionary, config: Dictionary) -> Dictionary:
	var npc_position := Vector2(float(npc.get("x", 0.0)), float(npc.get("y", 0.0)))
	var player_position := Vector2(world.player_x, world.player_y)
	var distance: float = npc_position.distance_to(player_position)
	var vision_range: float = float(definition.get("vision_range", 0.0))
	if distance > vision_range or vision_range <= 0.0:
		return {"visible": false, "pressure": 0.0}
	var to_player: Vector2 = (player_position - npc_position).normalized() if distance > 0.0 else Vector2.RIGHT
	var facing: float = float(npc.get("facing", 0.0))
	var angle: float = absf(wrapf(to_player.angle() - facing, -PI, PI))
	if rad_to_deg(angle) > float(definition.get("vision_half_angle", 0.0)):
		return {"visible": false, "pressure": 0.0}
	var stances: Dictionary = config.get("stances", {})
	var stance_data: Dictionary = stances.get(world.stance, {"visibility_mult": 1.0, "noise": 1.0})
	var visibility: float = float(stance_data.get("visibility_mult", 1.0))
	if world.stance == "crouch" and _in_cover(map_definition, player_position):
		visibility *= float(Dictionary(config.get("cover", {})).get("visibility_mult", 1.0))
	var stealth: float = float(_progression.derived_stats(player).get("stealth", 0.0))
	visibility /= 1.0 + stealth / 100.0
	var pressure: float = visibility * float(definition.get("perception", 0.0)) / 10.0 * float(stance_data.get("noise", 1.0))
	return {"visible": visibility > 0.0, "pressure": pressure}


func _in_cover(map_definition: Dictionary, player_position: Vector2) -> bool:
	for spot: Variant in map_definition.get("cover", []):
		var center := Vector2(float(spot.get("x", 0.0)), float(spot.get("y", 0.0)))
		if player_position.distance_to(center) <= float(spot.get("radius", 0.0)):
			return true
	return false


func _find_npc(world: WorldState, npc_id: String) -> Dictionary:
	for entry: Variant in world.npcs:
		if str(Dictionary(entry).get("npc_id", "")) == npc_id:
			return Dictionary(entry)
	return {}


func _band_for(meter: float, config: Dictionary) -> String:
	var detection: Dictionary = config.get("detection", {})
	if meter >= float(detection.get("alert_at", 100.0)):
		return "alert"
	if meter >= float(detection.get("suspicious_at", 40.0)):
		return "suspicious"
	return "unaware"
