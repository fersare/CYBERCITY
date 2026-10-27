@static_unload
extends RefCounted

# Editorial overrides are explicit authored articles, not generated filler.
# Missing entries retain the legacy catalog and are tracked as editorial debt.
const PATH := "res://content/definitions/news_editorial_v2.json"
static var _articles: Dictionary = {}
static var _loaded := false

static func entries() -> Dictionary:
	if not _loaded:
		_loaded=true
		var parsed: Variant=JSON.parse_string(FileAccess.get_file_as_string(PATH))
		if parsed is Dictionary:
			for entry: Dictionary in parsed.get("articles",[]):
				_articles[str(entry.id)]=entry
	return _articles.duplicate(true)

static func apply(definitions: Array) -> Array:
	var authored := entries()
	for row: Dictionary in definitions:
		var id := str(row.news_id)
		if not authored.has(id): continue
		var article: Dictionary=authored[id]
		row["editorial_version"]=2
		row["format"]=article.get("format","reportaje")
		row["byline"]=article.get("byline","")
		row["image_id"]=article.get("image_id","")
		row["topics"]=article.get("topics",row.get("topics",[]))
		row["image_topics"]=article.get("topics",[])
		row["text"]={"es":{"title":article.title,"deck":article.deck,"body":_plain_text(article.blocks),"blocks":article.blocks}}
	return definitions

static func _plain_text(blocks: Array) -> String:
	var parts := PackedStringArray()
	for block: Dictionary in blocks:
		parts.append(str(block.get("text","")))
	return "\n\n".join(parts)
