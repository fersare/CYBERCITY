class_name CombatArtLibrary
extends RefCounted

const CATALOG := "res://content/definitions/combat_art_v3.json"
var assets: Dictionary = {}
var _textures: Dictionary = {}
var _order: Array[String] = []

func _init() -> void:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(CATALOG))
	if parsed is Dictionary: assets = parsed.get("assets", {})

func texture(path: String) -> Texture2D:
	if path.is_empty() or not ResourceLoader.exists(path): return null
	if not _textures.has(path):
		_textures[path] = load(path)
	_order.erase(path)
	_order.append(path)
	while _order.size() > 36:
		_textures.erase(_order.pop_front())
	return _textures[path] as Texture2D

func frame(id: String, index: int) -> Dictionary:
	var entry: Dictionary = assets.get(id, {})
	if not entry.get("frames",[]) is Array: return {}
	var frames: Array = entry.get("frames", [])
	if frames.is_empty(): return {}
	# Rejected poses never silently become approved runtime art.
	if str(entry.get("review", "")) == "visual_review_failed": return {}
	var data: Dictionary = frames[clampi(index, 0, frames.size()-1)]
	if not data.get("region") is Array or not data.get("bounds") is Array: return {}
	var image := texture(str(data.file))
	if image == null: return {}
	var r: Array = data.region
	var b: Array = data.bounds
	return {"texture":image, "region":Rect2(r[0],r[1],r[2],r[3]), "bounds":Rect2(b[0],b[1],b[2]-b[0],b[3]-b[1])}

func usable_enemy(entity: String) -> bool:
	for state in ["attack", "hit", "defeat"]:
		var entry: Dictionary = assets.get("enemy_"+entity+"_"+state,{})
		if entry.is_empty() or str(entry.review) == "visual_review_failed": return false
	return true

func sequence_id(identity: Dictionary, state: String) -> String:
	match str(identity.get("kind", "")):
		"protagonist": return "protagonist_%s_%s" % [identity.entity, identity.family if state == "attack" else state]
		"crew": return "%s_%s" % [identity.entity, state]
		_: return "enemy_%s_%s" % [identity.entity, state]

func supports(identity: Dictionary) -> bool:
	var states := ["attack","hit","defeat"] if str(identity.get("kind",""))=="enemy" else ["attack","guard","evade","special","hit","defeat"]
	for state: String in states:
		var entry: Dictionary=assets.get(sequence_id(identity,state),{})
		if entry.is_empty() or str(entry.get("review",""))=="visual_review_failed": return false
		var frames: Variant=entry.get("frames",[])
		if not frames is Array or frames.size()!=3: return false
		for f: Dictionary in frames:
			if not f.get("region") is Array or not f.get("bounds") is Array: return false
			if Array(f.region).size()!=4 or Array(f.bounds).size()!=4 or not ResourceLoader.exists(str(f.file)): return false
	return true

func validate_files() -> Array[String]:
	var errors: Array[String] = []
	for id: String in assets:
		var entry: Dictionary = assets[id]
		if not str(entry.file).is_empty() and not ResourceLoader.exists(str(entry.file)): errors.append(id)
		for f: Dictionary in entry.frames:
			if not ResourceLoader.exists(str(f.file)): errors.append(id+":frame")
			if not f.get("region") is Array or not f.get("bounds") is Array: errors.append(id+":frame_metadata")
	return errors
