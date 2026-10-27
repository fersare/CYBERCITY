extends SceneTree

var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, message: String) -> void:
	if not ok: failures += 1
	print(("PASS " if ok else "FAIL ")+message)

func capture(path: String, message: String) -> void:
	var viewport_texture := root.get_texture()
	if viewport_texture == null:
		return
	var image := viewport_texture.get_image()
	if image == null:
		return
	check(image.save_png(ProjectSettings.globalize_path(path))==OK,message)

func _run() -> void:
	var bootstrap: Node = load("res://core/bootstrap/bootstrap.tscn").instantiate()
	root.add_child(bootstrap)
	for i in range(15): await process_frame
	var shell = bootstrap.get_node("CyberCityPhase0")
	var output := "user://profile_review"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output))
	for dimensions: Vector2i in [Vector2i(720,1280),Vector2i(540,960)]:
		root.size = dimensions
		root.content_scale_size = Vector2i(720,1280)
		shell._show_hub()
		shell._profile_section = "summary"
		shell._show_character()
		await create_timer(0.4).timeout
		for section: String in ["summary","progression","equipment","neural","crew","city"]:
			var profile = shell._nexus_console
			var button: Button = profile.targets[section]
			var position: Vector2 = button.get_global_rect().get_center()
			for pressed: bool in [true,false]:
				var event := InputEventMouseButton.new()
				event.position = position
				event.button_index = MOUSE_BUTTON_LEFT
				event.pressed = pressed
				root.push_input(event,true)
			await create_timer(0.55).timeout
			check(shell._profile_section==section,"profile tab "+section+" "+str(dimensions.x))
			profile = shell._nexus_console
			check(profile.snapshot.get("section","")==section,"snapshot matches tab")
			if section != "summary": check(profile.section_body.get_child_count()>0,"functional content mounted")
			capture(output+"/"+section+"_"+str(dimensions.x)+".png","capture "+section)
		shell._go_back()
		await create_timer(0.3).timeout
		check(String(shell._current_view)=="hub","return from profile")
	await _exercise_actions(shell,output)
	print("PROFILE REVIEW: ",ProjectSettings.globalize_path(output)," failures=",failures)
	quit(1 if failures else 0)

func click_button(button: Button) -> void:
	for pressed: bool in [true,false]:
		var event := InputEventMouseButton.new()
		event.position = button.get_global_rect().get_center()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		root.push_input(event,true)

func _exercise_actions(shell: Control, output: String) -> void:
	# All fixtures belong to the harness's isolated APPDATA, never the user life.
	var inventory := InventoryService.new(shell._player_data)
	var weapon: Dictionary = inventory.add_item(shell._life.player,"w_kestrel_p9")
	inventory.equip(shell._life.player,str(weapon.get("instance_id","")),"weapon")
	var armor: Dictionary = inventory.add_item(shell._life.player,"a_street_weave")
	inventory.equip(shell._life.player,str(armor.get("instance_id","")),"armor")
	for id in ["medkit","ammo_pistol","cw_reflex_accelerator","toolkit"]: inventory.add_item(shell._life.player,id)
	shell._life.player.neural.cyberware["neural"] = {"definition_id":"cw_reflex_accelerator","mode":"safe","wear":0}
	shell._life.crew["active"] = ["crew_iris_vale","crew_dax_mercer"]
	shell._recruitment._account._state["roster"] = {"crew_iris_vale":{},"crew_dax_mercer":{}}
	shell._life.properties = ["prop_safehouse"]
	shell._life.vehicles = ["veh_kestrel_s1"]
	shell._life.player.attribute_points = 4
	for dimensions: Vector2i in [Vector2i(720,1280),Vector2i(540,960)]:
		root.size=dimensions
		for section: String in ["equipment","neural","crew","city"]:
			shell._show_profile_section(section)
			await create_timer(0.3).timeout
			capture(output+"/populated_"+section+"_"+str(dimensions.x)+".png","capture populated "+section)
			var profile = shell._nexus_console
			if section=="equipment":
				check(profile.snapshot.equipment[0].name!="SIN EQUIPAR","owned weapon displayed")
				click_button(profile.pages.targets["inspect:1"])
				await process_frame
				check(profile.pages.selected_inventory==1,"inventory selection")
			if section=="neural":
				var scroll: ScrollContainer=profile.section_body.get_parent()
				scroll.scroll_vertical=10000
				await process_frame
				check(scroll.scroll_vertical>0,"neural scroll reaches lower slots")
				capture(output+"/neural_bottom_"+str(dimensions.x)+".png","capture neural bottom")
	shell._show_profile_section("progression")
	await create_timer(0.3).timeout
	var previous_points: int=shell._life.player.attribute_points
	var previous_value: int=shell._life.player.attributes["strength"]
	click_button(shell._nexus_console.pages.targets["attribute:strength"])
	await create_timer(0.5).timeout
	check(shell._life.player.attributes["strength"]==previous_value+1,"attribute increase")
	check(shell._life.player.attribute_points<previous_points,"attribute cost charged")
	previous_points=shell._life.player.attribute_points
	previous_value=shell._life.player.attributes["strength"]
	shell._saves.inject_failure_once("before_temporary_write")
	shell._on_profile_action("attribute:strength")
	await create_timer(0.3).timeout
	check(shell._life.player.attribute_points==previous_points and shell._life.player.attributes["strength"]==previous_value,"failed save rolls back attribute and points")
	check(not shell._nexus_console.pages.data.profile_message.is_empty(),"save error visible in profile")
	capture(output+"/save_error_540.png","capture save error")
	shell._life.player.attribute_points=0
	shell._show_character()
	await process_frame
	check(shell._nexus_console.pages.targets["attribute:strength"].disabled,"unaffordable improvement disabled")
	shell._on_profile_action("attribute:strength")
	check(shell._life.player.attribute_points==0,"invalid improvement cannot overspend")
	shell._profile_message=""
	shell._show_profile_section("crew")
	await create_timer(0.3).timeout
	click_button(shell._nexus_console.pages.targets["leader:crew_iris_vale"])
	await create_timer(0.5).timeout
	check(shell._life.crew.leader_id=="crew_iris_vale","crew leader persists")
	var sequence: int=shell._events.sequence()
	shell._saves.inject_failure_once("before_temporary_write")
	shell._on_profile_action("leader:protagonist")
	check(shell._life.crew.leader_id=="crew_iris_vale","failed save restores leader")
	check(shell._events.sequence()==sequence,"failed leader change emits no world event")
	shell._show_armory()
	check(String(shell._current_view)=="character" and shell._profile_section=="equipment","armory merged into profile equipment")
	for action: String in ["slot:weapon","implant:neural","habgrid","motornet","recruitment"]:
		shell._show_character()
		shell._on_profile_action(action)
		await create_timer(0.3).timeout
		var expected: String={"slot:weapon":"equipment_slot","implant:neural":"cyberware_slot","habgrid":"internet","motornet":"internet","armory":"armory","recruitment":"recruitment"}[action]
		check(String(shell._current_view)==expected,"management route "+action)
		shell._go_back()
		check(String(shell._current_view)=="character","management returns to profile")
	await _exercise_details(shell,output)

func _exercise_details(shell: Control, output: String) -> void:
	for dimensions: Vector2i in [Vector2i(720,1280),Vector2i(540,960)]:
		root.size=dimensions
		for slot: String in ["weapon","armor","neural","optical"]:
			shell._profile_message=""
			shell._show_profile_detail(slot)
			await create_timer(0.3).timeout
			check(shell._nexus_console.pages.data.detail.slot==slot,"new detail mounted "+slot)
			check(shell._nexus_console.detail_controls!=null,"persistent detail controls")
			for child: Node in shell._nexus_console.find_children("*","Label",true,false):
				check(not " // " in str(child.text),"clean detail label")
			capture(output+"/detail_"+slot+"_"+str(dimensions.x)+".png","capture detail "+slot)
			shell._nexus_console.section_body.get_parent().scroll_vertical=10000
			await process_frame
			check(shell._nexus_console.detail_controls.position.y==986,"actions stay fixed while scrolling")
	var weapon_id: String=shell._life.player.loadout.weapon.instance_id
	var before: Dictionary=shell._life.player.loadout.duplicate(true)
	shell._saves.inject_failure_once("before_temporary_write")
	shell._on_profile_action("commit:unequip:weapon:"+weapon_id)
	check(shell._life.player.loadout==before,"equipment failed save rollback")
	check(not shell._nexus_console.pages.data.profile_message.is_empty(),"equipment failure visible")
	shell._on_profile_action("commit:unequip:weapon:"+weapon_id)
	check(not shell._life.player.loadout.has("weapon"),"new detail unequip")
	shell._on_profile_action("commit:equip:weapon:"+weapon_id)
	check(shell._life.player.loadout.has("weapon"),"new detail equip")
	shell._on_profile_action("commit:reload:weapon:"+weapon_id)
	check(int(shell._life.player.loadout.weapon.ammo_loaded)>0,"new detail reload")
	var repair: Dictionary=shell._player_data.repair_config()
	shell._inventory_service.add_item(shell._life.player,str(repair.get("material_item_id","")),int(repair.get("material_per_repair",1)))
	shell._life.player.loadout.weapon["wear"]=10
	shell._life.economy["credits"]=10000
	shell._saves.inject_failure_once("before_temporary_write")
	shell._on_profile_action("commit:repair:weapon:"+weapon_id)
	check(int(shell._life.player.loadout.weapon.wear)==10 and shell._economy.credits(shell._life)==10000,"repair failed save restores wear and credits")
	shell._on_profile_action("commit:repair:weapon:"+weapon_id)
	check(int(shell._life.player.loadout.weapon.wear)<10,"new detail repair")
	shell._life.player.world.travel["current_location"]="loc_street_clinic"
	shell._life.economy["credits"]=10000
	shell._show_profile_detail("neural")
	var controls=shell._nexus_console.detail_controls
	var action: String=shell._nexus_console.snapshot.detail.actions[0].action
	controls._press(action)
	check(not controls.confirmation.is_empty(),"neural confirmation stays inside profile")
	var credits: int=shell._economy.credits(shell._life)
	controls._press("cancel_confirmation")
	check(shell._economy.credits(shell._life)==credits,"cancel no charge")
	shell._on_profile_action(action.trim_prefix("confirm:"))
	check(not shell._life.player.neural.cyberware.has("neural"),"neural removal")
	var implant_id := ""
	for row: Dictionary in shell._life.player.inventory:
		if row.definition_id=="cw_reflex_accelerator": implant_id=str(row.get("instance_id",""))
	# Fixture's installed piece has no identity; use the real owned instance.
	for row: Dictionary in shell._life.player.inventory:
		if row.definition_id=="cw_reflex_accelerator" and not str(row.get("instance_id","")).is_empty(): implant_id=str(row.instance_id)
	credits=shell._economy.credits(shell._life)
	shell._saves.inject_failure_once("before_temporary_write")
	shell._on_profile_action("commit:install:neural:"+implant_id)
	check(not shell._life.player.neural.cyberware.has("neural") and shell._economy.credits(shell._life)==credits,"implant failed save rollback and refund")
	shell._on_profile_action("commit:install:neural:"+implant_id)
	check(shell._life.player.neural.cyberware.has("neural"),"implant installation")
	shell._life.economy["credits"]=0
	shell._show_profile_detail("neural")
	check(not shell._nexus_console.snapshot.detail.actions[0].enabled,"insufficient credits disable intervention")
	shell._on_profile_action("commit:remove:neural:"+implant_id)
	check(shell._life.player.neural.cyberware.has("neural"),"insufficient credits preserve implant")
	await create_timer(0.3).timeout
	capture(output+"/detail_error_540.png","capture detail error")
	var palette: Dictionary=shell._theme_palette.duplicate(true)
	shell._theme_palette["reduced_motion"]=true
	shell._profile_message=""
	shell._show_profile_detail("armor")
	await create_timer(0.3).timeout
	check(shell._nexus_console.pages.reduced and shell._nexus_console.pages.elapsed==0,"detail reduced motion stops ambient segments")
	shell._theme_palette=palette
