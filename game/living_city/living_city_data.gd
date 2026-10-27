class_name LivingCityData
extends RefCounted

const VisualAssetRegistry = preload("res://ui/visual_asset_registry.gd")

const CATALOGS: Dictionary = {
	"properties": "res://content/definitions/properties.json",
	"vehicles": "res://content/definitions/vehicles.json",
	"characters": "res://content/definitions/crew.json",
	"banners": "res://content/definitions/recruitment_banners.json",
	"weather": "res://content/definitions/weather.json",
	"vendors": "res://content/definitions/vendors.json",
}

var errors: Array[String] = []
var _catalogs: Dictionary = {}


func load_all() -> bool:
	errors.clear()
	_catalogs.clear()
	for key: String in CATALOGS:
		var parsed: Dictionary = _load_json(str(CATALOGS[key]))
		if parsed.is_empty():
			continue
		if int(parsed.get("schema_version", 0)) != 1 or not parsed.get(key, []) is Array:
			errors.append("%s: invalid schema" % CATALOGS[key])
			continue
		_catalogs[key] = Array(parsed[key]).duplicate(true)
	_validate_unique("properties", "property_id", 6)
	_validate_unique("vehicles", "vehicle_id", 8)
	_validate_unique("characters", "character_id", 12)
	_validate_unique("banners", "banner_id", 4)
	_validate_unique("weather", "weather_id", 5)
	_validate_unique("vendors", "vendor_id", 6)
	_attach_visual_assets()
	_validate_links()
	return errors.is_empty()


func all(kind: String) -> Array:
	return Array(_catalogs.get(kind, [])).duplicate(true)


func definition(kind: String, id_field: String, definition_id: String) -> Dictionary:
	for value: Variant in _catalogs.get(kind, []):
		var entry: Dictionary = Dictionary(value)
		if str(entry.get(id_field, "")) == definition_id:
			return entry.duplicate(true)
	return {}


func property(property_id: String) -> Dictionary:
	return definition("properties", "property_id", property_id)


func vehicle(vehicle_id: String) -> Dictionary:
	return definition("vehicles", "vehicle_id", vehicle_id)


func character(character_id: String) -> Dictionary:
	return definition("characters", "character_id", character_id)


func banner(banner_id: String) -> Dictionary:
	return definition("banners", "banner_id", banner_id)


func weather(weather_id: String) -> Dictionary:
	return definition("weather", "weather_id", weather_id)


func vendor(vendor_id: String) -> Dictionary:
	return definition("vendors", "vendor_id", vendor_id)


func _load_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		errors.append("%s: missing" % path)
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not parsed is Dictionary:
		errors.append("%s: invalid json" % path)
		return {}
	return Dictionary(parsed)


func _validate_unique(kind: String, id_field: String, expected_count: int) -> void:
	var entries: Array = Array(_catalogs.get(kind, []))
	if entries.size() != expected_count:
		errors.append("%s: expected %d entries, got %d" % [kind, expected_count, entries.size()])
	var ids: Dictionary = {}
	for value: Variant in entries:
		if not value is Dictionary:
			errors.append("%s: entry is not a dictionary" % kind)
			continue
		var definition_id: String = str(Dictionary(value).get(id_field, ""))
		if definition_id.is_empty() or ids.has(definition_id):
			errors.append("%s: empty or duplicate id '%s'" % [kind, definition_id])
		ids[definition_id] = true


func _attach_visual_assets() -> void:
	_attach_single_art("properties", "property_id", "image", "property")
	_attach_single_art("vehicles", "vehicle_id", "image", "vehicle")
	_attach_single_art("vehicles", "vehicle_id", "front_image", "vehicle_front")
	_attach_single_art("characters", "character_id", "portrait", "crew_portrait")
	_attach_single_art("characters", "character_id", "card", "crew_card")


func _attach_single_art(kind: String, id_field: String, output_field: String, family: String) -> void:
	var entries: Array = Array(_catalogs.get(kind, []))
	for index: int in range(entries.size()):
		var entry: Dictionary = Dictionary(entries[index]).duplicate(true)
		var definition_id: String = str(entry.get(id_field, ""))
		var path: String = VisualAssetRegistry.path_for(family, definition_id)
		if path.is_empty() or not ResourceLoader.exists(path):
			errors.append("%s.%s '%s': missing %s art" % [kind, output_field, definition_id, family])
			continue
		entry[output_field] = path
		entries[index] = entry
	_catalogs[kind] = entries


func _validate_links() -> void:
	var character_ids: Dictionary = {}
	for value: Variant in _catalogs.get("characters", []):
		character_ids[str(Dictionary(value).get("character_id", ""))] = true
	for value: Variant in _catalogs.get("banners", []):
		var banner: Dictionary = Dictionary(value)
		for character_id: Variant in banner.get("featured", []):
			if not character_ids.has(str(character_id)):
				errors.append("banner %s references unknown character %s" % [banner.get("banner_id", ""), character_id])
	var offered: Dictionary = {}
	for value: Variant in _catalogs.get("vendors", []):
		var vendor_value: Dictionary = Dictionary(value)
		for offer_value: Variant in vendor_value.get("offers", []):
			var item_id: String = str(Dictionary(offer_value).get("item_id", ""))
			if item_id.is_empty():
				errors.append("vendor %s has an empty offer" % vendor_value.get("vendor_id", ""))
			elif offered.has(item_id):
				errors.append("item %s is assigned to more than one vendor" % item_id)
			offered[item_id] = true
