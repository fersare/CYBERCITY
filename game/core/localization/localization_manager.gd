class_name LocalizationManager
extends RefCounted

var language: String = "es"
var _tables: Dictionary = {}


func load_language(language_code: String, path: String) -> bool:
	if not FileAccess.file_exists(path):
		return false
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return false
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		return false
	_tables[language_code] = parsed
	return true


func set_language(language_code: String) -> bool:
	if not _tables.has(language_code):
		return false
	language = language_code
	return true


func text(key: String, fallback: String = "") -> String:
	var table: Dictionary = _tables.get(language, {})
	if table.has(key):
		return str(table[key])
	var spanish: Dictionary = _tables.get("es", {})
	if spanish.has(key):
		return str(spanish[key])
	return fallback if not fallback.is_empty() else "[%s]" % key
