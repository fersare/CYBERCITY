class_name IconRegistry
extends RefCounted

const VisualAssetRegistry = preload("res://ui/visual_asset_registry.gd")

const FAMILY_FOLDERS: Dictionary = {
	"weapon": "weapons",
	"armor": "armor",
	"mod": "mods",
	"item": "items",
	"map": "map",
}

const NEXUS_MAP_ROOT: String = "res://assets/icons/nexus_map_v3"
const NEXUS_APP_ROOT: String = "res://assets/icons/nexus_map_v3"
const NEXUS_MAP_IDS: Array[String] = [
	"node_shop", "node_location", "node_intel", "node_faction", "node_danger", "node_objective",
	"node_mission", "node_transport", "node_fast_travel", "node_property", "node_time_event", "node_crisis",
	"node_travel", "node_discovered", "node_undiscovered", "node_current_position",
]
const NEXUS_APP_IDS: Array[String] = [
	"app_missions", "app_map", "app_news", "app_inventory", "app_cyberware", "app_statistics",
]


static func path_for(definition_id: String, kind: String) -> String:
	if not FAMILY_FOLDERS.has(kind):
		return ""
	return "res://assets/icons/%s/%s.png" % [FAMILY_FOLDERS[kind], definition_id]


static func load_profile_equipment(definition_id: String, kind: String) -> Texture2D:
	# Versioned opaque presentation art; do not replace small icons globally.
	if kind in ["weapon", "armor", "item", "cyberware"]:
		var art: Texture2D = VisualAssetRegistry.load_art(kind, definition_id)
		if art != null:
			return art
	return load_icon(definition_id, kind)


static func load_icon(definition_id: String, kind: String) -> Texture2D:
	var path: String = path_for(definition_id, kind)
	if path.is_empty() or not ResourceLoader.exists(path):
		return null
	return load(path) as Texture2D


static func nexus_icon_path(icon_id: String, family: String = "map") -> String:
	var root: String = NEXUS_APP_ROOT if family == "apps" else NEXUS_MAP_ROOT
	return "%s/%s/%s.png" % [root, family, icon_id]


static func load_nexus_icon(icon_id: String, family: String = "map") -> Texture2D:
	var path: String = nexus_icon_path(icon_id, family)
	if ResourceLoader.exists(path):
		return load(path) as Texture2D
	# Safe migration fallback while the generated v2 pack is being reviewed.
	if family == "map":
		return load_icon(icon_id, "map")
	return null


static func nexus_icon_ids(family: String) -> PackedStringArray:
	return PackedStringArray(NEXUS_APP_IDS if family == "apps" else NEXUS_MAP_IDS)
