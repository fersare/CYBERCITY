extends SceneTree

var checks := 0
var failures := 0
var captures := 0
var shell
var output := "user://protagonists_v4"


func _initialize() -> void:
	call_deferred("_run")


func check(ok: bool, detail: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL "+detail)


func capture(id: String) -> void:
	await create_timer(0.3).timeout
	if DisplayServer.get_name() == "headless": return
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(ProjectSettings.globalize_path(output+"/"+id+".png")) == OK,"capture "+id)
	captures += 1


func texture_source(texture: Texture2D) -> String:
	if texture is AtlasTexture: return texture.atlas.resource_path
	return texture.resource_path if texture != null else ""


func tap(id: String) -> void:
	var button = shell._nexus_console.targets[id]
	var center: Vector2 = button.get_global_rect().get_center()
	var motion := InputEventMouseMotion.new()
	motion.position = center
	root.push_input(motion,true)
	await process_frame
	for pressed: bool in [true,false]:
		var event := InputEventMouseButton.new()
		event.position = center
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		root.push_input(event,true)
		await process_frame
	await create_timer(0.28).timeout


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output))
	for gender: String in ["masculine","feminine"]:
		check(PlayerAppearanceCatalog.ids(gender).size() == 4,"four unique designs "+gender)
		for id: String in PlayerAppearanceCatalog.ids(gender):
			var body := PlayerAppearanceCatalog.body(id)
			check(body != null,"body imported "+id)
			if body != null:
				var pixels := body.get_image()
				check(pixels.get_size() == Vector2i(1024,1536),"individual full-size image "+id)
				check(pixels.get_pixel(0,0).a == 0 and pixels.get_pixel(1023,1535).a == 0,"RGBA corners "+id)
				var transparent := 0
				for x in range(0,1024,64):
					for y in range(0,1536,64):
						if pixels.get_pixel(x,y).a < 0.02: transparent += 1
				check(transparent > 70,"transparent area rather than black matte "+id)
			check(texture_source(PlayerAppearanceCatalog.portrait(id)) == body.resource_path,"portrait belongs to body "+id)
			var player := PlayerState.create_default()
			player.gender = gender
			player.appearance_id = id
			check(PlayerState.from_dict(player.to_dict()).appearance_id == id,"appearance roundtrip "+id)
	var old := PlayerState.from_dict({"protagonist":{"gender":"feminine","skin_tone":"medium","hair_style":8}})
	check(old.appearance_id.is_empty() and PlayerAppearanceCatalog.resolve(old.appearance_id,old.gender) == "yuna","legacy save opens without old recolor art")
	check(PlayerAppearanceCatalog.resolve("invalid","masculine") == "ren","invalid appearance safe fallback")
	var bootstrap: Node = load("res://core/bootstrap/bootstrap.tscn").instantiate()
	root.add_child(bootstrap)
	for i in range(15): await process_frame
	shell = bootstrap.get_node("CyberCityPhase0")
	var baseline_attributes := {}
	var saved_ids := []
	for gender: String in ["masculine","feminine"]:
		for id: String in PlayerAppearanceCatalog.ids(gender):
			shell._begin_new_game_confirmed()
			shell._apply_theme_calibration()
			shell._frontend_action("gender:"+gender,{})
			shell._frontend_action("name",{"value":"Prueba "+id})
			await tap("design:"+id)
			check(shell._creator_appearance == id,"mouse selects "+id)
			check(shell._creator_name == "Prueba "+id,"selection retains name")
			shell._frontend_action("gender:"+gender,{})
			check(shell._creator_appearance == id,"selected category does not reset design")
			shell._frontend_action("gender:"+("masculine" if gender == "feminine" else "feminine"),{})
			shell._frontend_action("gender:"+gender,{})
			check(shell._creator_appearance == id,"returning category remembers selection")
			for dimensions: Vector2i in [Vector2i(720,1280),Vector2i(540,960)]:
				root.size = dimensions
				var creator = shell._nexus_console
				check(creator.targets.size() == 9,"four cards, genders, preview, back, create")
				check(not creator.targets.has("skin:medium") and not creator.targets.has("hair:1"),"old recolor controls removed")
				check(texture_source(creator.canvas.get_node("SelectedAppearance").texture).ends_with(id+".png"),"preview exact identity "+id)
				await capture("creator_"+id+"_"+str(dimensions.x))
				await tap("preview")
				check(shell._creator_full_body,"full body view")
				check(shell._nexus_console.canvas.get_node("SelectedAppearance").size.y > 600,"full body has a large inspection frame")
				await capture("full_body_"+id+"_"+str(dimensions.x))
				await tap("back" if dimensions.x == 540 else "preview")
				check(shell._current_view == &"creator" and not shell._creator_full_body and shell._creator_appearance == id,"close inspection retains draft")
			await shell._confirm_character()
			check(shell._current_view == &"hub" and shell._life.player.appearance_id == id,"created identity persisted "+id)
			check(shell._life.player.gender == gender,"presentation persisted")
			var loaded: Dictionary = shell._saves.load_life(shell._life.life_id)
			check(loaded.get("ok",false) and loaded.life.player.appearance_id == id,"saved appearance "+id)
			saved_ids.append(shell._life.life_id)
			if baseline_attributes.is_empty(): baseline_attributes = shell._life.player.attributes.duplicate()
			check(shell._life.player.attributes == baseline_attributes,"cosmetic design does not modify attributes")
			check(texture_source(shell._nexus_console.snapshot.portrait).ends_with(id+".png"),"Nexus uses exact identity")
			await capture("nexus_"+id)
			shell._profile_section = "crew"
			shell._show_character()
			check(texture_source(shell._nexus_console.snapshot.full_body).ends_with(id+".png"),"crew body exact identity")
			await capture("crew_"+id)
			shell._show_menu()
			await create_timer(0.85).timeout
			check(texture_source(shell._nexus_console.hero.texture).ends_with(id+".png"),"menu exact identity")
			for foot: Vector2 in shell._nexus_console.hero_contacts:
				check(foot.y > 1120.0+0.17*foot.x and foot.y < 1280,"terrace contact "+id)
			await capture("menu_"+id)
	# Every saved card uses the selected new portrait, and load keeps the same design.
	shell._show_load_game()
	await capture("saved_designs")
	for row: Dictionary in shell._nexus_console.snapshot.lives:
		if row.get("ok",false): check(texture_source(row.portrait).contains("protagonists/v4/"),"save list contains no old sprite")
	await shell._load_life_into_session(str(saved_ids[2]))
	await create_timer(0.5).timeout
	check(shell._life.player.appearance_id == "noa","loaded chosen appearance")
	var remembered: String = shell._life.player.appearance_id
	shell._show_character_creator()
	shell._frontend_action("design:invalid",{})
	check(shell._creator_appearance == "zuri","invalid selection leaves draft unchanged")
	shell._frontend_action("gender:invalid",{})
	check(shell._creator_gender == "feminine","invalid presentation rejected")
	check(shell._life.player.appearance_id == remembered,"editing draft does not mutate saved identity")
	print("PROTAGONISTS: %d checks, %d captures, %d failures" % [checks,captures,failures])
	bootstrap.queue_free()
	shell = null
	await process_frame
	quit(0 if failures == 0 else 1)
