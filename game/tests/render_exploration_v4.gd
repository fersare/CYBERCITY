extends SceneTree
var shell: Control
var output := ""
func _initialize() -> void: call_deferred("_run")
func frames(count := 4) -> void:
	for i in range(count): await process_frame
func capture(name: String) -> void:
	await frames()
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(output+"/"+name+".png")
	print("CAPTURE ",name)
func _run() -> void:
	output=ProjectSettings.globalize_path("res://../design/exploration_v4/runtime")
	DirAccess.make_dir_recursive_absolute(output)
	var bootstrap: Node = load("res://core/bootstrap/bootstrap.tscn").instantiate()
	root.add_child(bootstrap)
	await frames(16)
	shell=bootstrap.get_node("CyberCityPhase0")
	var life := LifeState.create_new(12817)
	life.player.character_name="Ren"; life.player.appearance_id="ren"
	life.player.world.travel["current_location"]="loc_neon_market"
	life.economy.credits=18000
	shell._saves.create_life(life)
	shell._bind_life_session(life)
	shell._game_entered=true
	for dimensions: Vector2i in [Vector2i(720,1280),Vector2i(540,960)]:
		root.size=dimensions; root.content_scale_size=Vector2i(720,1280)
		life.player.world.travel["current_location"]="loc_neon_market"
		shell._shop_mode="buy"
		life.player.world.travel["exploration_nodes"]={}
		shell._show_field()
		await capture("street_"+str(dimensions.x))
		shell._on_scene_exploration_action("move","branch")
		await create_timer(.75).timeout
		await capture("passage_"+str(dimensions.x))
		await create_timer(1.1).timeout
		await capture("branch_"+str(dimensions.x))
		shell._on_scene_exploration_action("collect","loc_neon_market:parts")
		await capture("collected_"+str(dimensions.x))
		var graph := ExplorationSceneGraph.new(shell._player_data,shell._action_time)
		graph.move(life,"loc_neon_market","primary"); graph.move(life,"loc_neon_market","focus"); graph.move(life,"loc_neon_market","shop")
		shell._show_location_vendor("vendor_neon_market")
		await capture("shop_"+str(dimensions.x))
		shell._nexus_console._activate("select","medkit")
		shell._nexus_console._activate("confirm")
		await create_timer(.4).timeout
		await capture("purchase_"+str(dimensions.x))
		await create_timer(1).timeout
		shell._on_location_vendor_action("back","")
		await create_timer(.75).timeout
		await capture("shop_exit_"+str(dimensions.x))
		await create_timer(1.1).timeout
		for location_id: String in shell._player_data.locations():
			life.player.world.travel["current_location"]=location_id
			for node_id: String in ExplorationSceneGraph.new(shell._player_data).graph(location_id).nodes:
				life.player.world.travel["exploration_nodes"][location_id]={"node":node_id,"visited":["approach","primary","branch"]}
				shell._show_field()
				await capture(location_id+"_"+node_id+"_"+str(dimensions.x))
		life.player.world.travel["current_location"]="loc_street_clinic"
		life.player.world.travel["exploration_nodes"]["loc_street_clinic"]={"node":"shop","visited":["approach","primary","focus","shop"]}
		shell._shop_mode="buy"
		shell._show_location_vendor("vendor_street_clinic")
		await capture("clinic_shop_"+str(dimensions.x))
		life.player.neural.stress=65
		shell._shop_mode="treatment"
		shell._show_location_vendor("vendor_street_clinic")
		await capture("clinic_treatment_"+str(dimensions.x))
		for vendor: Dictionary in shell._living_data.all("vendors"):
			var location_id := str(vendor.location_id)
			life.player.world.travel["current_location"]=location_id
			life.player.world.travel["exploration_nodes"][location_id]={"node":"shop","visited":["approach","primary","focus","shop"]}
			shell._shop_mode="buy"; shell._shop_selected=""
			shell._show_location_vendor(str(vendor.vendor_id))
			await capture(str(vendor.vendor_id)+"_"+str(dimensions.x))
		life.player.world.travel["current_location"]="loc_corpo_gate"
		shell._map_interest_id=""; shell._map_selected=""
		shell._show_map("loc_corpo_gate")
		await capture("enemy_map_"+str(dimensions.x))
		shell._on_map_action("interest","loc_corpo_gate:hostile")
		await capture("enemy_selected_"+str(dimensions.x))
	bootstrap.queue_free()
	await frames()
	quit()
