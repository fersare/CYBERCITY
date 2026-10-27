class_name CityEventBridge
extends RefCounted

var _life: LifeState
var _clock: WorldClock
var _world: WorldDirectorService
var _social: SocialService


func _init(life: LifeState, clock: WorldClock, world: WorldDirectorService, social: SocialService, events: EventHub) -> void:
	_life = life
	_clock = clock
	_world = world
	_social = social
	events.event_published.connect(_on_event)


func bind_life(life: LifeState) -> void:
	_life = life


func _on_event(event_name: StringName, payload: Dictionary) -> void:
	if _life == null or str(event_name) == "social_post_created" or bool(payload.get("effects_persisted",false)):
		return
	_world.record_event(_life, event_name, payload)
	_social.react(_life, event_name, payload, _clock.total_minutes)
