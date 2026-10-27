class_name PlayerState
extends RefCounted

const ATTRIBUTE_IDS: Array[String] = ["strength", "agility", "endurance", "technique", "intelligence", "neural_integrity"]

var character_name: String = ""
var gender: String = "masculine"
var appearance_id: String = ""
var skin_tone: String = "original"
var hair_style: int = 1
var background_id: String = ""
var starting_situation_id: String = ""
var level: int = 1
var xp: int = 0
var attribute_points: int = 0
var skill_points: int = 0
var attributes: Dictionary = {}
var skills: Dictionary = {}
var inventory: Array = []
var loadout: Dictionary = {}
var build_presets: Array = []
var neural: NeuralState
var world: WorldState
var _preserved: Dictionary = {}


static func create_default() -> PlayerState:
	var player := PlayerState.new()
	for attribute_id: String in ATTRIBUTE_IDS:
		player.attributes[attribute_id] = 1
	player.neural = NeuralState.create_default()
	player.world = WorldState.create_default()
	return player


func to_dict() -> Dictionary:
	var protagonist: Dictionary = {
		"name": character_name,
		"gender": gender,
		"appearance_id": appearance_id,
		"skin_tone": skin_tone,
		"hair_style": hair_style,
		"background_id": background_id,
		"starting_situation_id": starting_situation_id,
	}
	var progression: Dictionary = {
		"level": level,
		"xp": xp,
		"attribute_points": attribute_points,
		"skill_points": skill_points,
		"attributes": attributes.duplicate(true),
		"skills": skills.duplicate(true),
		"build_presets": build_presets.duplicate(true),
	}
	_merge_preserved(protagonist, Dictionary(_preserved.get("protagonist", {})))
	_merge_preserved(progression, Dictionary(_preserved.get("progression", {})))
	var result: Dictionary = {
		"protagonist": protagonist,
		"progression": progression,
		"inventory": inventory.duplicate(true),
		"loadout": loadout.duplicate(true),
		"neural": neural.to_dict() if neural != null else {},
		"world": world.to_dict() if world != null else {},
	}
	for key: Variant in _preserved.keys():
		if not result.has(key):
			result[key] = _preserved[key]
	return result


static func from_dict(data: Dictionary) -> PlayerState:
	var player := PlayerState.new()
	player._preserved = data.duplicate(true)
	var protagonist: Dictionary = data.get("protagonist", {})
	player.character_name = str(protagonist.get("name", ""))
	player.gender = str(protagonist.get("gender", "masculine"))
	player.appearance_id = str(protagonist.get("appearance_id", ""))
	player.skin_tone = str(protagonist.get("skin_tone", "original"))
	player.hair_style = clampi(int(protagonist.get("hair_style", 1)), 1, 8)
	player.background_id = str(protagonist.get("background_id", ""))
	player.starting_situation_id = str(protagonist.get("starting_situation_id", ""))
	var progression: Dictionary = data.get("progression", {})
	player.level = maxi(int(progression.get("level", 1)), 1)
	player.xp = maxi(int(progression.get("xp", 0)), 0)
	player.attribute_points = maxi(int(progression.get("attribute_points", 0)), 0)
	player.skill_points = maxi(int(progression.get("skill_points", 0)), 0)
	for attribute_id: String in ATTRIBUTE_IDS:
		player.attributes[attribute_id] = maxi(int(Dictionary(progression.get("attributes", {})).get(attribute_id, 1)), 1)
	for skill_id: Variant in Dictionary(progression.get("skills", {})).keys():
		player.skills[str(skill_id)] = maxi(int(progression["skills"][skill_id]), 0)
	if typeof(progression.get("build_presets")) == TYPE_ARRAY:
		player.build_presets = Array(progression["build_presets"]).duplicate(true)
	if typeof(data.get("inventory")) == TYPE_ARRAY:
		player.inventory = Array(data["inventory"]).duplicate(true)
	if typeof(data.get("loadout")) == TYPE_DICTIONARY:
		player.loadout = Dictionary(data["loadout"]).duplicate(true)
	player.neural = NeuralState.from_dict(Dictionary(data.get("neural", {})))
	player.world = WorldState.from_dict(Dictionary(data.get("world", {})))
	return player


func _merge_preserved(target: Dictionary, preserved: Dictionary) -> void:
	for key: Variant in preserved.keys():
		if not target.has(key):
			target[key] = preserved[key]
		elif target[key] is Dictionary and preserved[key] is Dictionary:
			for field: Variant in preserved[key]:
				if not target[key].has(field):
					target[key][field] = preserved[key][field]
