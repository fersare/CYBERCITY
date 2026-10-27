class_name InteractionService
extends RefCounted

var _data: PlayerDataManager
var _loot: LootService


func _init(data: PlayerDataManager, loot: LootService) -> void:
	_data = data
	_loot = loot


func nearest(world: WorldState, map_definition: Dictionary) -> Dictionary:
	var best: Dictionary = {}
	var best_distance: float = -1.0
	for door: Variant in map_definition.get("doors", []):
		var distance: float = _distance_to(world, float(door.get("x", 0.0)), float(door.get("y", 0.0)))
		if distance <= float(door.get("interact_range", 0.0)) and (best.is_empty() or distance < best_distance):
			best = {"kind": "door", "id": str(door.get("door_id", "")), "distance": distance}
			best_distance = distance
	for terminal: Variant in map_definition.get("terminals", []):
		var distance: float = _distance_to(world, float(terminal.get("x", 0.0)), float(terminal.get("y", 0.0)))
		if distance <= float(terminal.get("interact_range", 0.0)) and (best.is_empty() or distance < best_distance):
			best = {"kind": "terminal", "id": str(terminal.get("terminal_id", "")), "distance": distance}
			best_distance = distance
	return best


func open_door(world: WorldState, player: PlayerState, map_definition: Dictionary, door_id: String) -> Dictionary:
	var door: Dictionary = _find_door(map_definition, door_id)
	if door.is_empty():
		return {"ok": false, "code": "unknown_door"}
	if _distance_to(world, float(door.get("x", 0.0)), float(door.get("y", 0.0))) > float(door.get("interact_range", 0.0)):
		return {"ok": false, "code": "too_far"}
	if bool(world.doors.get(door_id, {}).get("open", false)):
		return {"ok": true, "code": "already_open"}
	if bool(door.get("locked", false)):
		var key_item_id: String = str(door.get("key_item_id", ""))
		if key_item_id.is_empty() or not _holds(player, key_item_id):
			return {"ok": false, "code": "locked"}
		world.doors[door_id] = {"open": true, "unlocked_with": key_item_id}
	else:
		world.doors[door_id] = {"open": true}
	return {"ok": true, "code": "door_opened", "door_id": door_id}


func interact_terminal(world: WorldState, player: PlayerState, life: LifeState, map_definition: Dictionary, terminal_id: String, rng: RandomNumberGenerator, saves: SaveCoordinator = null) -> Dictionary:
	var terminal: Dictionary = _find_terminal(map_definition, terminal_id)
	if terminal.is_empty():
		return {"ok": false, "code": "unknown_terminal"}
	if _distance_to(world, float(terminal.get("x", 0.0)), float(terminal.get("y", 0.0))) > float(terminal.get("interact_range", 0.0)):
		return {"ok": false, "code": "too_far"}
	if bool(world.terminals.get(terminal_id, {}).get("looted", false)):
		return {"ok": false, "code": "already_looted"}
	var previous_rng_state: int = rng.state
	var previous_terminal: Dictionary = Dictionary(world.terminals.get(terminal_id, {"looted": false})).duplicate(true)
	var rolled: Dictionary = _loot.roll(str(terminal.get("loot_table_id", "")), [], rng)
	if not rolled.get("ok", false):
		return rolled
	world.terminals[terminal_id] = {"looted": true}
	var granted: Dictionary = _loot.grant_loot(life, rolled.get("grants", []), "terminal:%s:%s" % [world.map_id, terminal_id], saves)
	if not granted.get("ok", false):
		world.terminals[terminal_id] = previous_terminal
		rng.state = previous_rng_state
		return granted
	return {"ok": true, "code": "terminal_looted", "terminal_id": terminal_id, "items": granted.get("items", 0), "credits": granted.get("credits", 0)}


func _find_door(map_definition: Dictionary, door_id: String) -> Dictionary:
	for door: Variant in map_definition.get("doors", []):
		if str(door.get("door_id", "")) == door_id:
			return door
	return {}


func _find_terminal(map_definition: Dictionary, terminal_id: String) -> Dictionary:
	for terminal: Variant in map_definition.get("terminals", []):
		if str(terminal.get("terminal_id", "")) == terminal_id:
			return terminal
	return {}


func _distance_to(world: WorldState, x: float, y: float) -> float:
	return Vector2(world.player_x, world.player_y).distance_to(Vector2(x, y))


func _holds(player: PlayerState, item_id: String) -> bool:
	for entry: Variant in player.inventory:
		if str(Dictionary(entry).get("definition_id", "")) == item_id:
			return true
	return false
