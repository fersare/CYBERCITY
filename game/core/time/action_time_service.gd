class_name ActionTimeService
extends RefCounted

var _clock: WorldClock
var _life: LifeState
var _saves: SaveCoordinator
var _data: DataManager
var _events: EventHub
var _logger: AppLogger
var _telemetry: LocalTelemetry
var random_service: RandomService
var schedule_service: WorldScheduleService
var tick_services: Array = []


func _init(
	clock: WorldClock,
	life: LifeState,
	saves: SaveCoordinator,
	data: DataManager,
	events: EventHub,
	logger: AppLogger,
	telemetry: LocalTelemetry
) -> void:
	_clock = clock
	_life = life
	_saves = saves
	_data = data
	_events = events
	_logger = logger
	_telemetry = telemetry


func bind_life(life: LifeState) -> void:
	_life = life
	_clock.reset(life.total_minutes if life != null else 0)


func add_tick_service(service: Variant) -> void:
	if service != null and not tick_services.has(service):
		tick_services.append(service)


func perform(action_id: String, operation_id: String = "") -> Dictionary:
	var definition: Dictionary = _data.action(action_id)
	if definition.is_empty():
		_events.publish("action_rejected", {"action_id": action_id, "reason": "unknown_action"})
		return {"ok": false, "code": "unknown_action"}
	return perform_dynamic(action_id, int(definition["minutes"]), operation_id)


func perform_dynamic(action_id: String, minutes: int, operation_id: String = "") -> Dictionary:
	if _life == null:
		return {"ok": false, "code": "missing_life"}
	if action_id.strip_edges().is_empty():
		return {"ok": false, "code": "invalid_action_id"}
	if operation_id.is_empty():
		operation_id = LifeState.create_id()
	if _life.resolved_operations.has(operation_id):
		return {"ok": true, "code": "already_completed", "minutes": 0, "total_minutes": _clock.total_minutes}
	var previous_minutes: int = _clock.total_minutes
	var previous_rng_streams: Dictionary = _life.rng_streams.duplicate(true)
	var previous_world: Dictionary = _life.player.world.to_dict() if _life.player != null and _life.player.world != null else {}
	var previous_systems: Dictionary = _system_snapshot()
	if not _clock.advance_by_action(minutes):
		return {"ok": false, "code": "invalid_time_cost"}
	_life.total_minutes = _clock.total_minutes
	_life.resolved_operations.append(operation_id)
	var due_events: Array = []
	if schedule_service != null:
		var schedules: Dictionary = schedule_service.process_due(_life, _clock.total_minutes)
		if not schedules.get("ok", false):
			_clock.reset(previous_minutes)
			_life.total_minutes = previous_minutes
			_life.resolved_operations.erase(operation_id)
			if not previous_world.is_empty():
				_life.player.world = WorldState.from_dict(previous_world)
			return schedules
		due_events = schedules.get("events", [])
	for tick_service: Variant in tick_services:
		if not tick_service.has_method("process_until"):
			continue
		var tick_result: Dictionary = tick_service.process_until(_life, _clock.total_minutes)
		if not tick_result.get("ok", false):
			_rollback(previous_minutes, previous_rng_streams, previous_world, previous_systems, operation_id)
			return tick_result
	if random_service != null:
		_life.rng_streams = random_service.snapshot()
	var saved: Dictionary = _saves.save_life(_life, _life.revision)
	if not saved.get("ok", false):
		_rollback(previous_minutes, previous_rng_streams, previous_world, previous_systems, operation_id)
		_logger.error("time", "Action rolled back after save failure", {"action_id": action_id, "code": saved.get("code")})
		_events.publish("action_rejected", {"action_id": action_id, "reason": saved.get("code")})
		return saved
	_telemetry.increment("world_actions")
	_events.publish("world_time_advanced", {"version": 1, "action_id": action_id, "operation_id": operation_id, "life_id": _life.life_id, "minutes": minutes, "total_minutes": _clock.total_minutes})
	_events.publish("action_confirmed", {"version": 1, "action_id": action_id, "operation_id": operation_id, "life_id": _life.life_id})
	for scheduled: Variant in due_events:
		_events.publish("world_schedule_due", {"version": 1, "life_id": _life.life_id, "schedule_id": str(Dictionary(scheduled).get("schedule_id", "")), "event_type": str(Dictionary(scheduled).get("event_type", "")), "due_minutes": int(Dictionary(scheduled).get("due_minutes", 0)), "payload": Dictionary(scheduled).get("payload", {})})
	return {"ok": true, "code": "completed", "minutes": minutes, "total_minutes": _clock.total_minutes}


func _system_snapshot() -> Dictionary:
	return {
		"economy": _life.economy.duplicate(true),
		"metadata": _life.metadata.duplicate(true),
		"news": _life.news.duplicate(true),
		"missions": _life.missions.duplicate(true),
		"notifications": _life.notifications.duplicate(true),
		"crew": _life.crew.duplicate(true),
		"properties": _life.properties.duplicate(true),
		"vehicles": _life.vehicles.duplicate(true),
		"reputation": _life.reputation.duplicate(true),
		"markets": _life.markets.duplicate(true),
		"social": _life.social.duplicate(true),
		"world_director": _life.world_director.duplicate(true),
	}


func _rollback(previous_minutes: int, previous_rng_streams: Dictionary, previous_world: Dictionary, previous_systems: Dictionary, operation_id: String) -> void:
	_clock.reset(previous_minutes)
	_life.total_minutes = previous_minutes
	_life.rng_streams = previous_rng_streams
	_life.resolved_operations.erase(operation_id)
	if not previous_world.is_empty():
		_life.player.world = WorldState.from_dict(previous_world)
	_life.economy = Dictionary(previous_systems.get("economy", {})).duplicate(true)
	_life.metadata = Dictionary(previous_systems.get("metadata", {})).duplicate(true)
	_life.news = Dictionary(previous_systems.get("news", {})).duplicate(true)
	_life.missions = Dictionary(previous_systems.get("missions", {})).duplicate(true)
	_life.notifications = Array(previous_systems.get("notifications", [])).duplicate(true)
	_life.crew = Dictionary(previous_systems.get("crew", {})).duplicate(true)
	_life.properties = Array(previous_systems.get("properties", [])).duplicate(true)
	_life.vehicles = Array(previous_systems.get("vehicles", [])).duplicate(true)
	_life.reputation = Dictionary(previous_systems.get("reputation", {})).duplicate(true)
	_life.markets = Dictionary(previous_systems.get("markets", {})).duplicate(true)
	_life.social = Dictionary(previous_systems.get("social", {})).duplicate(true)
	_life.world_director = Dictionary(previous_systems.get("world_director", {})).duplicate(true)
