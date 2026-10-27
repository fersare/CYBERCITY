class_name GameSenseManager
extends RefCounted

signal feedback_requested(profile: Dictionary)

const PROFILES: Dictionary = {
	"action_confirmed": {"category": "ui", "priority": 2, "haptic": "confirmation", "visual": "confirmation"},
	"action_rejected": {"category": "ui", "priority": 3, "haptic": "light_tap", "visual": "error"},
	"perfect_parry": {"category": "combat", "priority": 6, "haptic": "perfect_parry", "visual": "parry"},
	"perfect_dodge": {"category": "combat", "priority": 6, "haptic": "perfect_dodge", "visual": "dodge"},
	"hit_confirmed": {"category": "combat", "priority": 4, "haptic": "hit", "visual": "hit"},
	"blocked_hit": {"category": "combat", "priority": 4, "haptic": "block", "visual": "block"},
	"damage_received": {"category": "combat", "priority": 5, "haptic": "damage", "visual": "damage"},
	"actor_staggered": {"category": "combat", "priority": 5, "haptic": "stagger", "visual": "stagger"},
	"actor_defeated": {"category": "combat", "priority": 7, "haptic": "defeat", "visual": "defeat"},
	"encounter_resolved": {"category": "combat", "priority": 8, "haptic": "result", "visual": "result"},
	"neural_state_changed": {"category": "neural", "priority": 7, "haptic": "neural_warning", "visual": "neural_glitch"},
	"overclock_expired": {"category": "neural", "priority": 5, "haptic": "light_tap", "visual": "neural_glitch"},
}

var _settings: GameSettings
var _pending: Dictionary = {}


func _init(event_hub: EventHub, settings: GameSettings) -> void:
	_settings = settings
	event_hub.event_published.connect(_on_event_published)


func update_settings(settings: GameSettings) -> void:
	_settings = settings


func _on_event_published(event_name: StringName, payload: Dictionary) -> void:
	var key: String = str(event_name)
	if not PROFILES.has(key):
		return
	var profile: Dictionary = Dictionary(PROFILES[key]).duplicate(true)
	profile["event"] = key
	profile["sequence"] = payload.get("sequence", 0)
	profile["haptics_enabled"] = _settings.haptics_intensity > 0
	profile["haptics_intensity"] = _settings.haptics_intensity
	profile["screen_shake"] = _settings.screen_shake
	profile["flash_intensity"] = _settings.flash_intensity
	profile["glitch_intensity"] = _settings.glitch_intensity
	profile["audio_hallucinations"] = _settings.audio_hallucinations
	if _pending.is_empty() or int(profile["priority"]) > int(_pending["priority"]):
		_pending = profile


func flush_feedback() -> void:
	if _pending.is_empty():
		return
	var profile: Dictionary = _pending
	_pending = {}
	feedback_requested.emit(profile)
