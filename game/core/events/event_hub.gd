class_name EventHub
extends RefCounted

signal event_published(event_name: StringName, payload: Dictionary)

var _sequence: int = 0


func publish(event_name: StringName, payload: Dictionary = {}) -> Dictionary:
	_sequence += 1
	var event_payload: Dictionary = payload.duplicate(true)
	event_payload["sequence"] = _sequence
	event_payload["payload_version"] = 1
	event_payload["event_name"] = str(event_name)
	event_published.emit(event_name, event_payload)
	return event_payload


func sequence() -> int:
	return _sequence
