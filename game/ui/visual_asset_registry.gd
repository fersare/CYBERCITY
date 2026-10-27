class_name VisualAssetRegistry
extends RefCounted

const ROOTS: Dictionary = {
	"map_atlas_v6":"res://assets/maps/v6",
	"social_photo":"res://assets/social/ghostline_v5/photos",
	"social_avatar":"res://assets/social/ghostline_v5/avatars",
	"protagonist": "res://assets/characters/protagonists/v4",
	"frontend": "res://assets/frontend/v3",
	"recruitment_background": "res://assets/recruitment/v3",
	"recruitment_figure": "res://assets/recruitment/v3",
	"weapon": "res://assets/equipment/profile_v2",
	"armor": "res://assets/equipment/profile_v2",
	"item": "res://assets/equipment/items_v2",
	"cyberware": "res://assets/equipment/cyberware_v2",
	"crew_portrait": "res://assets/characters/nexus_v2",
	"crew_card": "res://assets/characters/cards_v2",
	"nia": "res://assets/characters/nia_v2",
	"player": "res://assets/characters/player_v2",
	"vehicle": "res://assets/vehicles/motornet_v2",
	"vehicle_front": "res://assets/vehicles/motornet_v2/front",
	"property": "res://assets/properties/habgrid_v2",
}

const MAP_ATLAS_V6_FILES: Dictionary = {
	"global":"city_digital_master_candidate_v1",
	"sector_corporate":"sector_corporate_registration_v2",
	"sector_street":"sector_street_digital_v3",
	"sector_industrial":"sector_industrial_digital_v3",
	"sector_port":"sector_port_digital_v3",
}

const CREW_PORTRAIT_SLUGS: Dictionary = {
	"crew_iris_vale": "iris",
	"crew_dax_mercer": "dax",
	"crew_sena_cho": "sena",
}

const NIA_STATES: PackedStringArray = [
	"neutral", "analysis", "warning", "success", "urgency", "offline", "full_body",
]


static func path_for(family: String, definition_id: String) -> String:
	if not ROOTS.has(family) or definition_id.is_empty():
		return ""
	var slug: String = definition_id
	match family:
		"map_atlas_v6":
			if not MAP_ATLAS_V6_FILES.has(definition_id): return ""
			slug=str(MAP_ATLAS_V6_FILES[definition_id])
		"recruitment_background":
			slug = definition_id.trim_prefix("crew_") + "_background"
		"recruitment_figure":
			slug = definition_id.trim_prefix("crew_") + "_figure"
		"crew_portrait":
			slug = str(CREW_PORTRAIT_SLUGS.get(definition_id, definition_id.trim_prefix("crew_")))
		"crew_card":
			slug = definition_id.trim_prefix("crew_")
		"player":
			slug = "%s_full" % definition_id.trim_suffix("_full")
	return "%s/%s.png" % [ROOTS[family], slug]


static func exists(family: String, definition_id: String) -> bool:
	var path: String = path_for(family, definition_id)
	return not path.is_empty() and ResourceLoader.exists(path)


static func load_art(family: String, definition_id: String) -> Texture2D:
	var path: String = path_for(family, definition_id)
	if path.is_empty() or not ResourceLoader.exists(path):
		return null
	return load(path) as Texture2D


static func nia_state_ids() -> PackedStringArray:
	return NIA_STATES.duplicate()
