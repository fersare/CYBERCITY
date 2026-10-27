class_name SceneRouter
extends RefCounted

signal route_started(route_id: StringName)
signal route_completed(route_id: StringName)
signal route_failed(route_id: StringName, reason: String)

var _routes: Dictionary = {}


func register(route_id: StringName, scene_path: String) -> void:
	_routes[route_id] = scene_path


func has_route(route_id: StringName) -> bool:
	return _routes.has(route_id)


func load_scene(route_id: StringName) -> PackedScene:
	if not _routes.has(route_id):
		route_failed.emit(route_id, "unknown_route")
		return null
	route_started.emit(route_id)
	var resource: Resource = load(str(_routes[route_id]))
	if resource is not PackedScene:
		route_failed.emit(route_id, "invalid_scene")
		return null
	route_completed.emit(route_id)
	return resource as PackedScene
