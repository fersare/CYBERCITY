class_name WorldState
extends RefCounted

var map_id: String = ""
var player_x: float = 0.0
var player_y: float = 0.0
var stance: String = "move"
var target_x: float = -1.0
var target_y: float = -1.0
var npcs: Array = []
var doors: Dictionary = {}
var terminals: Dictionary = {}
var travel: Dictionary = {}
var scheduled_events: Array = []
var processed_schedule_ids: Array[String] = []
var _preserved: Dictionary = {}


static func create_default() -> WorldState:
	return WorldState.new()


static func from_map(map_definition: Dictionary) -> WorldState:
	var world := WorldState.new()
	world.map_id = str(map_definition.get("map_id", ""))
	var spawn: Dictionary = map_definition.get("spawn", {"x": 0.0, "y": 0.0})
	world.player_x = float(spawn.get("x", 0.0))
	world.player_y = float(spawn.get("y", 0.0))
	for spawn_entry: Variant in map_definition.get("npc_spawns", []):
		world.npcs.append({
			"npc_id": str(spawn_entry.get("npc_id", "")),
			"x": float(spawn_entry.get("x", 0.0)),
			"y": float(spawn_entry.get("y", 0.0)),
			"state": "unaware",
			"meter": 0.0,
			"waypoint_index": 0,
			"facing": 0.0,
		})
	for door: Variant in map_definition.get("doors", []):
		world.doors[str(door.get("door_id", ""))] = {"open": false}
	for terminal: Variant in map_definition.get("terminals", []):
		world.terminals[str(terminal.get("terminal_id", ""))] = {"looted": false}
	return world


func to_dict() -> Dictionary:
	var result: Dictionary = {
		"map_id": map_id,
		"player": {"x": player_x, "y": player_y, "stance": stance, "target": [target_x, target_y]},
		"npcs": npcs.duplicate(true),
		"doors": doors.duplicate(true),
		"terminals": terminals.duplicate(true),
		"travel": travel.duplicate(true),
		"scheduled_events": scheduled_events.duplicate(true),
		"processed_schedule_ids": processed_schedule_ids.duplicate(),
	}
	for key: Variant in _preserved.keys():
		if not result.has(key):
			result[key] = _preserved[key]
	return result


static func from_dict(data: Dictionary) -> WorldState:
	var world := WorldState.new()
	world._preserved = data.duplicate(true)
	world.map_id = str(data.get("map_id", ""))
	var player_data: Dictionary = data.get("player", {})
	world.player_x = float(player_data.get("x", 0.0))
	world.player_y = float(player_data.get("y", 0.0))
	world.stance = str(player_data.get("stance", "move"))
	var target: Variant = player_data.get("target", [-1.0, -1.0])
	if typeof(target) == TYPE_ARRAY and target.size() == 2:
		world.target_x = float(target[0])
		world.target_y = float(target[1])
	if typeof(data.get("npcs")) == TYPE_ARRAY:
		world.npcs = Array(data["npcs"]).duplicate(true)
	if typeof(data.get("doors")) == TYPE_DICTIONARY:
		world.doors = Dictionary(data["doors"]).duplicate(true)
	if typeof(data.get("terminals")) == TYPE_DICTIONARY:
		world.terminals = Dictionary(data["terminals"]).duplicate(true)
	if typeof(data.get("travel")) == TYPE_DICTIONARY:
		world.travel = Dictionary(data["travel"]).duplicate(true)
	if typeof(data.get("scheduled_events")) == TYPE_ARRAY:
		world.scheduled_events = Array(data["scheduled_events"]).duplicate(true)
	for schedule_id: Variant in data.get("processed_schedule_ids", []):
		world.processed_schedule_ids.append(str(schedule_id))
	return world
