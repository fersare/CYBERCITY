extends SceneTree

# Slices art/icons/laminas_v1 sheets (4 cols x 2 rows, left-to-right then
# top-to-bottom) into individual game/assets/icons/<family>/<id>.png files.
# Run once (and after sheet updates):
#   godot --headless --path ./game --script res://../tools/slice_icon_sheets.gd
# Source sheets stay in art/ (CANDIDATE); outputs are build artifacts.

const SHEETS: Array = [
	{"file": "icon_sheet_01_weapons_core_v1.png", "ids": ["w_kestrel_p9", "w_volk_snub", "w_onom_exec", "w_volk_scatter", "w_kestrel_breacher", "w_kestrel_rifle_k7", "w_onom_marksman", "w_volk_carbine"]},
	{"file": "icon_sheet_02_weapons_mods_v1.png", "ids": ["w_street_machete", "w_onom_monoedge", "w_heliox_torchblade", "w_volk_sledge", "w_oathkeeper", "mod_optic_reflex", "mod_optic_longeye", "mod_barrel_comp"]},
	{"file": "icon_sheet_03_mods_armor_v1.png", "ids": ["mod_barrel_vented", "mod_mag_extended", "mod_mag_drum", "mod_firmware_smart", "mod_firmware_overdrive", "mod_internal_grip", "mod_ammo_ap", "a_street_weave"]},
	{"file": "icon_sheet_04_armor_objects_v1.png", "ids": ["a_volk_plate", "a_kestrel_shell", "a_heliox_mesh", "medkit", "ammo_pistol", "ammo_rifle", "ammo_shell", "ammo_cell"]},
	{"file": "icon_sheet_05_objects_legacy_v1.png", "ids": ["mat_mechanical", "mat_electronic", "mat_neural", "mat_chemical", "mat_military", "hacking_deck", "toolkit", "street_knife"]},
	{"file": "icon_sheet_06_legacy_weapons_v1.png", "ids": ["field_knife", "police_baton", "corporate_pistol", "military_pistol"]},
	{"dir": "laminas_v2", "family": "map", "file": "icon_sheet_01_map_navigation_v2.png", "ids": ["node_location", "node_mission", "node_danger", "node_travel", "node_property", "node_shop", "node_intel", "node_faction"]},
	{"dir": "laminas_v2", "family": "map", "file": "icon_sheet_02_map_states_v2.png", "ids": ["node_transport", "node_discovered", "node_undiscovered", "node_objective", "node_fast_travel", "node_time_event", "node_crisis", "node_current_position"]},
]


func _initialize() -> void:
	var failures: int = 0
	var sliced: int = 0
	var project_root: String = ProjectSettings.globalize_path("res://..")
	var art_root: String = project_root + "/art/icons"
	var target_root: String = ProjectSettings.globalize_path("res://assets/icons")
	for sheet: Variant in SHEETS:
		var image: Image = Image.load_from_file(art_root + "/" + str(sheet.get("dir", "laminas_v1")) + "/" + str(sheet["file"]))
		if image == null or image.is_empty():
			printerr("cannot load sheet: %s" % sheet["file"])
			failures += 1
			continue
		var sheet_width: float = float(image.get_width())
		var sheet_height: float = float(image.get_height())
		var ids: Array = sheet["ids"]
		for index: int in range(ids.size()):
			var col: int = index % 4
			var row: int = index / 4
			var rect := Rect2i(
				int(round(sheet_width * float(col) / 4.0)),
				int(round(sheet_height * float(row) / 2.0)),
				int(round(sheet_width * float(col + 1) / 4.0)) - int(round(sheet_width * float(col) / 4.0)),
				int(round(sheet_height * float(row + 1) / 2.0)) - int(round(sheet_height * float(row) / 2.0))
			)
			var cell: Image = image.get_region(rect)
			var family: String = str(sheet.get("family", ""))
			if family.is_empty():
				family = _family_for(str(ids[index]))
			var target_dir: String = target_root + "/" + family
			DirAccess.make_dir_recursive_absolute(target_dir)
			var target: String = target_dir + "/" + str(ids[index]) + ".png"
			if cell.save_png(target) != OK:
				printerr("cannot write: %s" % target)
				failures += 1
				continue
			sliced += 1
	print("SLICED: %d icons, %d failures" % [sliced, failures])
	quit(failures)


func _family_for(definition_id: String) -> String:
	if definition_id.begins_with("w_"):
		return "weapons"
	if definition_id.begins_with("mod_"):
		return "mods"
	if definition_id.begins_with("a_"):
		return "armor"
	return "items"
