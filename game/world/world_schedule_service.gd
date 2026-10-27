class_name WorldScheduleService
extends RefCounted

const MAX_PROCESSED_IDS: int = 512


func schedule(life: LifeState, schedule_id: String, due_minutes: int, event_type: String, payload: Dictionary = {}, priority: int = 0) -> Dictionary:
	if life == null or life.player == null or life.player.world == null:
		return {"ok": false, "code": "missing_world"}
	if schedule_id.strip_edges().is_empty() or event_type.strip_edges().is_empty():
		return {"ok": false, "code": "invalid_schedule"}
	if due_minutes < life.total_minutes:
		return {"ok": false, "code": "schedule_in_past"}
	if life.player.world.processed_schedule_ids.has(schedule_id):
		return {"ok": true, "code": "already_processed", "schedule_id": schedule_id}
	for entry: Variant in life.player.world.scheduled_events:
		if str(Dictionary(entry).get("schedule_id", "")) == schedule_id:
			return {"ok": true, "code": "already_scheduled", "schedule_id": schedule_id}
	life.player.world.scheduled_events.append({
		"schedule_id": schedule_id,
		"due_minutes": due_minutes,
		"priority": priority,
		"event_type": event_type,
		"payload": payload.duplicate(true),
	})
	_sort(life.player.world.scheduled_events)
	return {"ok": true, "code": "scheduled", "schedule_id": schedule_id}


func process_due(life: LifeState, target_minutes: int) -> Dictionary:
	if life == null or life.player == null or life.player.world == null:
		return {"ok": false, "code": "missing_world", "events": []}
	_sort(life.player.world.scheduled_events)
	var due: Array = []
	while not life.player.world.scheduled_events.is_empty():
		var next: Dictionary = life.player.world.scheduled_events[0]
		if int(next.get("due_minutes", 0)) > target_minutes:
			break
		life.player.world.scheduled_events.remove_at(0)
		var schedule_id: String = str(next.get("schedule_id", ""))
		if life.player.world.processed_schedule_ids.has(schedule_id):
			continue
		life.player.world.processed_schedule_ids.append(schedule_id)
		due.append(next.duplicate(true))
	while life.player.world.processed_schedule_ids.size() > MAX_PROCESSED_IDS:
		life.player.world.processed_schedule_ids.pop_front()
	return {"ok": true, "code": "processed", "events": due}


func _sort(entries: Array) -> void:
	entries.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var a_due: int = int(a.get("due_minutes", 0))
		var b_due: int = int(b.get("due_minutes", 0))
		if a_due != b_due:
			return a_due < b_due
		var a_priority: int = int(a.get("priority", 0))
		var b_priority: int = int(b.get("priority", 0))
		if a_priority != b_priority:
			return a_priority > b_priority
		return str(a.get("schedule_id", "")) < str(b.get("schedule_id", ""))
	)
