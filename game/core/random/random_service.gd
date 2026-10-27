class_name RandomService
extends RefCounted

var base_seed: int
var _streams: Dictionary = {}


func _init(seed_value: int) -> void:
	base_seed = seed_value


func stream(stream_name: String) -> RandomNumberGenerator:
	if not _streams.has(stream_name):
		var generator := RandomNumberGenerator.new()
		generator.seed = base_seed ^ _stable_hash(stream_name)
		_streams[stream_name] = generator
	return _streams[stream_name]


func snapshot() -> Dictionary:
	var result: Dictionary = {}
	for stream_name: Variant in _streams.keys():
		var generator: RandomNumberGenerator = _streams[stream_name]
		result[str(stream_name)] = str(generator.state)
	return result


func restore(states: Dictionary) -> void:
	_streams.clear()
	for stream_name: Variant in states.keys():
		var generator: RandomNumberGenerator = stream(str(stream_name))
		generator.state = int(states[stream_name])


func _stable_hash(value: String) -> int:
	var hash_value: int = 2166136261
	for byte: int in value.to_utf8_buffer():
		hash_value = (hash_value ^ byte) * 16777619
	return hash_value & 0x7fffffff
