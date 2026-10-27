@static_unload
extends RefCounted

const PATH := "res://content/definitions/news_images.json"
static var _entries: Array = []
static var _loaded := false

static func entries() -> Array:
	if not _loaded:
		_loaded=true
		var parsed: Variant=JSON.parse_string(FileAccess.get_file_as_string(PATH))
		if parsed is Dictionary:
			_entries.append_array(parsed.get("generated",[]))
			_entries.append_array(parsed.get("generated_extra",[]))
	return _entries.duplicate(true)

static func select(article: Dictionary) -> Dictionary:
	# An explicit editorial choice (including no picture) takes precedence.
	if article.has("image_id"):
		var id := str(article.image_id)
		if id.is_empty(): return {}
		for entry: Dictionary in entries():
			if str(entry.image_id)==id and ResourceLoader.exists(str(entry.file)): return entry
		return {}
	# Catalog tags now describe the subject rather than its numerical position.
	# Match sector as well; alarming imagery requires that context in the article.
	var topics: Array=article.get("image_topics",[])
	var best: Array=[]
	var best_score := 0
	for entry: Dictionary in entries():
		if not Array(entry.sectors).has(str(article.get("sector_id",""))): continue
		var compatible := true
		var score := 0
		for topic: String in entry.topics:
			if topic in ["crisis","warning","blackout","protest","loss","crime","military","pursuit"] and not topics.has(topic): compatible=false
			if topics.has(topic) and topic not in ["city","street","corporate","faction"]: score+=1
		if not compatible or score<1 or not ResourceLoader.exists(str(entry.file)): continue
		if score>best_score: best_score=score; best.clear()
		if score==best_score: best.append(entry)
	if best.is_empty(): return {}
	return best[posmod(str(article.get("news_id","")).hash(),best.size())]

static func texture(article: Dictionary) -> Texture2D:
	var entry := select(article)
	return load(str(entry.file)) as Texture2D if not entry.is_empty() else null
