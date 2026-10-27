class_name NeuralState
extends RefCounted

var stress: float = 0.0
var degradation: float = 0.0
var overclock_until_minutes: int = -1
var critical: bool = false
var cyberware: Dictionary = {}
var _preserved: Dictionary = {}


static func create_default() -> NeuralState:
	return NeuralState.new()


func overclock_active() -> bool:
	return overclock_until_minutes >= 0


func to_dict() -> Dictionary:
	var result: Dictionary = {
		"stress": stress,
		"degradation": degradation,
		"overclock": {"active": overclock_active(), "until_minutes": overclock_until_minutes},
		"cyberware": cyberware.duplicate(true),
		"critical": critical,
	}
	for key: Variant in _preserved.keys():
		if not result.has(key):
			result[key] = _preserved[key]
	return result


static func from_dict(data: Dictionary) -> NeuralState:
	var neural := NeuralState.new()
	neural._preserved = data.duplicate(true)
	neural.stress = clampf(float(data.get("stress", 0.0)), 0.0, 100.0)
	neural.degradation = clampf(float(data.get("degradation", 0.0)), 0.0, 100.0)
	neural.critical = bool(data.get("critical", false))
	var overclock: Dictionary = data.get("overclock", {})
	if bool(overclock.get("active", false)):
		neural.overclock_until_minutes = int(overclock.get("until_minutes", -1))
	if typeof(data.get("cyberware")) == TYPE_DICTIONARY:
		neural.cyberware = Dictionary(data["cyberware"]).duplicate(true)
	return neural
