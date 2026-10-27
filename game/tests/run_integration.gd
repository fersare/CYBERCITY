extends SceneTree

var failures: int = 0


func _initialize() -> void:
	# Awaiting directly keeps this SceneTree test alive until its async body
	# reaches quit(). A deferred call to an awaitable function can leave the
	# runner open without retaining its GDScriptState on some headless builds.
	await _run()


func _run() -> void:
	var bootstrap: Node = load("res://core/bootstrap/bootstrap.tscn").instantiate()
	root.add_child(bootstrap)
	await process_frame
	var shell: Control = bootstrap.get_child(0)
	var clock: WorldClock = bootstrap.services["clock"]
	var life: LifeState = bootstrap.services["life"]
	var initial_minutes: int = clock.total_minutes
	for dimensions: Vector2i in [Vector2i(720, 1280), Vector2i(720, 1560), Vector2i(720, 1600)]:
		root.size = dimensions
		for view: String in ["_show_menu", "_show_character_creator", "_show_hub", "_show_character", "_show_armory", "_show_neural", "_show_combat_warning", "_show_combat", "_show_settings", "_show_field", "_show_map", "_show_developer"]:
			shell.call(view)
			await process_frame
			await process_frame
			var minimum: Vector2 = shell.get_node("SafeArea").get_combined_minimum_size()
			_check(minimum.x <= dimensions.x and minimum.y <= dimensions.y, "layout %s %s minimum %s" % [dimensions, view, minimum])
	_check(clock.total_minutes == initial_minutes, "navigation does not advance time")
	_check(shell._player_data.sector_ids().size() == 4, "map exposes four sectors")
	shell._show_menu()
	await process_frame
	_check(shell._nexus_console.background.texture != null, "menu backdrop is loaded")
	_check(shell._nexus_console.background.texture.resource_path.begins_with("res://assets/frontend/v3/city_"), "menu uses the time-dependent city backdrop")
	# Map behavior belongs to an active life. The preceding menu assertions leave
	# the shell in frontend state, while a player reaches the map from the Nexus.
	shell._game_entered = true
	shell._show_hub()
	await process_frame
	shell._show_map()
	await process_frame
	_check(shell._map_fullscreen, "map enters fullscreen mode")
	_check(not shell._top_chrome.visible and not shell._bottom_nav.visible, "map hides the regular chrome")
	var global_map: Control = shell._nexus_console
	var global_sector_count := 0
	for id: String in global_map.targets:
		if id.begins_with("sector:"): global_sector_count += 1
	_check(global_sector_count == 4, "global map exposes four clickable sectors")
	_check(global_map.snapshot.sectors.size()==4 and global_map.atlas.atlas_texture!=null, "global sectors share the registered city atlas")
	var map_route: Dictionary = shell._travel.find_route("loc_neon_market", "loc_corporate_plaza", "metro")
	_check(map_route.get("ok", false) and map_route.get("points", []).size() > 2, "M1 map route follows explicit transit corridors")
	shell._map_set_zoom("sector_corporate")
	await process_frame
	var corporate_map: Control = shell._nexus_console
	_check(corporate_map.atlas.atlas_texture.resource_path==shell._player_data.sector("sector_corporate").image, "corporate sector uses its registered standalone image")
	var corporate_location_count: int = corporate_map.snapshot.pins.size()
	_check(corporate_location_count >= 6, "corporate sector exposes location nodes")
	for pin: Dictionary in corporate_map.snapshot.pins:
		var target: Button = corporate_map.targets["location:"+str(pin.id)]
		var icon := target.get_node_or_null("SemanticIcon") as TextureRect
		_check(icon != null and icon.texture != null,"location has its semantic texture icon")
	shell._map_select("loc_corpo_gate")
	await process_frame
	var actions_panel: Control = shell._nexus_console
	_check(actions_panel.snapshot.selected=="loc_corpo_gate", "selected location opens contextual actions")
	var action_button: Button = actions_panel.targets.get("travel:")
	_check(action_button != null and not action_button.disabled, "selected location exposes travel action")
	shell._show_armory()
	shell._show_equipment_slot("weapon")
	_check(shell._current_view == &"equipment_slot", "equipment slot opens from inventory")
	shell._go_back()
	_check(shell._current_view == &"character" and shell._profile_section=="equipment", "back returns to unified profile inventory")
	var added: Dictionary = shell._inventory_service.add_item(life.player, "street_knife", 1) if life != null and life.player != null else {"ok": false}
	if added.get("ok", false):
		shell._show_equipment_slot("weapon")
		shell._equip_inventory_instance(str(added.get("instance_id", "")), "weapon")
		_check(str(life.player.loadout.get("weapon", {}).get("instance_id", "")) == str(added.get("instance_id", "")), "weapon equips immediately on selection")
	shell._show_neural()
	shell._show_cyberware_slot("arms")
	_check(shell._current_view == &"cyberware_slot", "cyberware slot opens from anatomy")
	shell._go_back()
	_check(shell._current_view == &"character" and shell._profile_section=="neural", "back returns to profile neural anatomy")
	shell._show_hub()
	shell._gesture_tracking = true
	shell._gesture_start = Vector2(500.0, 500.0)
	shell._finish_tab_gesture(Vector2(250.0, 505.0))
	_check(shell._current_view == &"hub", "horizontal swipe does not bypass the Nexus module entry points")
	_check(shell._window_backdrop.mode == "hub", "window backdrop remains synchronized with Nexus")
	_check(shell._nav_buttons.has(&"back") and shell._nav_buttons.has(&"hub") and shell._nav_buttons.has(&"notifications"), "minimal rail exposes back, Nexus and notifications")
	_check(not shell._nav_buttons.has(&"armory"), "profile applications are no longer duplicated in the bottom rail")
	var back_nav: Button = shell._nav_buttons.get(&"back") as Button
	_check(back_nav != null and back_nav.visible, "minimal rail keeps the return control visible across Nexus history states")
	if life.active_encounter is Dictionary:
		var abandoned: Dictionary = bootstrap.services["combat"].abandon_to_checkpoint(life)
		_check(abandoned.get("ok", false), "integration fixture restores its pre-encounter checkpoint")
	shell._show_hub()
	await shell._return_to_menu_confirmed()
	_check(shell._current_view == &"menu" and not shell._game_entered, "return to menu completes after persistent save")
	shell._developer_enabled = false
	shell._show_developer()
	_check(shell._current_view == &"menu", "developer route blocked when disabled")
	bootstrap.queue_free()
	await process_frame
	print("INTEGRATION: %d failures" % failures)
	call_deferred("quit",failures)


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		print("FAIL: %s" % message)


func _button_with_prefix(parent: Node, prefix: String) -> Button:
	if parent == null:
		return null
	for candidate: Node in parent.find_children("*", "Button", true, false):
		var button := candidate as Button
		if button != null and button.text.begins_with(prefix):
			return button
	return null


func _named_direct_child_count(parent: Node, prefix: String) -> int:
	if parent == null:
		return 0
	var count: int = 0
	for child: Node in parent.get_children():
		if str(child.name).begins_with(prefix):
			count += 1
	return count


func _primary_icon_count(parent: Node, node_prefix: String) -> int:
	if parent == null:
		return 0
	var count: int = 0
	for child: Node in parent.get_children():
		if not str(child.name).begins_with(node_prefix):
			continue
		for marker: Node in child.get_children():
			if str(marker.name).begins_with("MapPrimary_"):
				count += 1
				break
	return count
