extends SceneTree
var checks := 0
var failures := 0
var shell: Control
func _initialize() -> void: call_deferred("_run")
func check(ok: bool, name: String) -> void:
	checks+=1
	if not ok: failures+=1; printerr("FAIL ",name)
func frames(count := 4) -> void:
	for i in range(count): await process_frame
func _run() -> void:
	var bootstrap: Node=load("res://core/bootstrap/bootstrap.tscn").instantiate()
	root.add_child(bootstrap)
	await frames(15)
	shell=bootstrap.get_node("CyberCityPhase0")
	check(shell._saves.base_root.begins_with("user://test_runs/"),"isolated saves")
	var life := LifeState.create_new(37129)
	life.player.character_name="Ren"; life.player.appearance_id="ren"
	life.economy.credits=40000
	life.player.world.travel["current_location"]="loc_neon_market"
	shell._saves.create_life(life)
	shell._bind_life_session(life); shell._game_entered=true
	var graph := ExplorationSceneGraph.new(shell._player_data,shell._action_time)
	var errors := graph.validate_catalog()
	var missing := 0
	for error: String in errors:
		if error.begins_with("missing media:"): missing+=1
		else: check(false,error)
	if OS.get_environment("CYBERCITY_EXPLORATION_COMPLETE")=="1": check(errors.is_empty(),"all 86 scenes exist and are connected")
	else: print("ART STILL REQUIRED ",missing)
	var count := 0
	for location_id: String in shell._player_data.locations():
		var map := graph.graph(location_id)
		check(map.nodes.size()>=4,"distinct connected location "+location_id)
		count+=map.nodes.size()
	check(count==86,"86 specific scenes, including six shops")
	check(not graph.move(life,"loc_neon_market","focus").ok,"cannot skip a scene")
	var original_minutes := life.total_minutes
	shell._saves.inject_failure_once("before_temporary_write")
	check(not graph.move(life,"loc_neon_market","primary").ok,"save failure rejected")
	check(graph.current_node(life,"loc_neon_market")=="approach" and life.total_minutes==original_minutes,"failed movement preserves state/time")
	check(graph.move(life,"loc_neon_market","branch","v4_branch").ok,"walk to independent branch")
	check(graph.move(life,"loc_neon_market","primary","v4_branch").code=="already_completed","movement idempotence")
	var inventory_before := life.player.inventory.size()
	shell._saves.inject_failure_once("before_temporary_write")
	check(not graph.collect(life,"loc_neon_market","loc_neon_market:parts",shell._inventory_service,"v4_find").ok,"failed pickup")
	check(life.player.inventory.size()==inventory_before and not Dictionary(life.metadata.get("exploration_claims",{})).has("loc_neon_market:parts"),"pickup fully rolled back")
	check(graph.collect(life,"loc_neon_market","loc_neon_market:parts",shell._inventory_service,"v4_find").ok,"real material reward")
	check(graph.collect(life,"loc_neon_market","loc_neon_market:parts",shell._inventory_service,"v4_find").code=="already_completed","pickup retry idempotence")
	check(not graph.collect(life,"loc_neon_market","loc_neon_market:parts",shell._inventory_service,"v4_find_again").ok,"pickup cannot be farmed")
	check(graph.move(life,"loc_neon_market","primary").ok,"return branch")
	check(graph.move(life,"loc_neon_market","focus").ok,"counter access")
	var service: LocationVendorService=shell._location_vendor_service()
	check(not service.access(life,"vendor_neon_market").ok,"cannot buy outside interior")
	check(graph.move(life,"loc_neon_market","shop").ok,"enter real interior")
	check(service.access(life,"vendor_neon_market").ok,"physical commerce available")
	var offer := {}
	for row: Dictionary in service.snapshot(life,"vendor_neon_market").rows:
		if str(row.item_id)=="medkit": offer=row
	var credits_before := int(life.economy.credits)
	var stock_before := int(offer.stock)
	var revision_before := life.revision
	shell._saves.inject_failure_once("before_temporary_write")
	check(not service.execute(life,"vendor_neon_market","buy","medkit",1,"v4_buy").ok,"failed purchase rejected")
	check(int(life.economy.credits)==credits_before and life.revision==revision_before,"failed purchase retains money/revision")
	check(not Dictionary(life.metadata.get("location_vendor_receipts",{})).has("v4_buy"),"no receipt for failed purchase")
	check(service.execute(life,"vendor_neon_market","buy","medkit",1,"v4_buy").ok,"purchase delivers actual item")
	check(int(life.economy.credits)==credits_before-int(offer.price),"actual price spent")
	var saved_credits := int(life.economy.credits)
	check(service.execute(life,"vendor_neon_market","buy","medkit",1,"v4_buy").code=="already_completed","retry cannot buy again")
	check(int(life.economy.credits)==saved_credits,"no second charge")
	check(not service.execute(life,"vendor_neon_market","buy","ammo_pistol",1,"v4_buy").ok,"operation fingerprint prevents conflicting retry")
	var stock_after := 0
	for row: Dictionary in service.snapshot(life,"vendor_neon_market").rows:
		if str(row.item_id)=="medkit": stock_after=int(row.stock)
	check(stock_after==stock_before-1,"shared stock decremented exactly once")
	var instance_id := ""
	for instance: Dictionary in life.player.inventory:
		if str(instance.definition_id)=="medkit": instance_id=str(instance.instance_id)
	check(not instance_id.is_empty(),"purchased medkit in real inventory")
	var sold := service.execute(life,"vendor_neon_market","sell",instance_id,1,"v4_sell")
	if not sold.ok: printerr("SALE ",sold)
	check(sold.ok,"sell item physically")
	check(int(life.economy.credits)>saved_credits and int(life.economy.credits)<credits_before,"sale price below purchase")
	life.economy.credits=0
	check(not service.execute(life,"vendor_neon_market","buy","medkit",1,"v4_broke").ok,"insufficient credits rejected")
	life.total_minutes=2*60
	check(service.access(life,"vendor_neon_market").code=="vendor_closed","shop hours enforced")
	shell._clock.reset(life.total_minutes)
	life.total_minutes=8*60; shell._clock.reset(life.total_minutes)
	life.economy.credits=40000
	var loaded: Dictionary = shell._saves.load_life(life.life_id)
	check(loaded.get("ok",false),"save reload")
	if loaded.get("ok",false):
		var restored: LifeState=loaded.life
		check(graph.current_node(restored,"loc_neon_market")=="shop","restores exact scene")
		check(Dictionary(restored.metadata.get("exploration_claims",{})).has("loc_neon_market:parts"),"restores collected flag")
	for dimensions: Vector2i in [Vector2i(720,1280),Vector2i(540,960)]:
		root.size=dimensions; root.content_scale_size=Vector2i(720,1280)
		shell._show_field(); await frames()
		check(shell._nexus_console.targets.has("back:"),"shop restores with exit always available")
		check(not shell._nexus_console.targets.has("rest:"),"no generic rest action")
		shell._show_location_vendor("vendor_neon_market"); await frames()
		check(shell._current_view==&"location_vendor","physical shop not internet")
		check(shell._nexus_console.targets.has("back:"),"shop has visible exit")
		check(shell._nexus_console.targets.has("tab:repair"),"repair tab functional")
	shell._show_map("loc_corpo_gate"); await frames()
	check(shell._nexus_console.snapshot.enemy_pins.size()>=1,"independent hostile map points")
	check(shell._nexus_console.targets.has("interest:loc_corpo_gate:hostile"),"dedicated hostile map control")
	shell._on_map_action("interest","loc_corpo_gate:hostile"); await frames()
	check(shell._map_selected=="loc_corpo_gate" and shell._map_interest_id=="loc_corpo_gate:hostile","hostile selection preserves real route endpoint")
	shell._on_map_action("cancel",""); await frames()
	check(shell._map_interest_id.is_empty(),"cancel clears combat intent")
	check(not shell._nexus_console.targets.has("combat:"),"ordinary location does not offer automatic hostile button")
	life.player.world.travel["current_location"]="loc_street_clinic"
	life.player.world.travel["exploration_nodes"]["loc_street_clinic"]={"node":"shop","visited":["approach","primary","focus","shop"]}
	var clinic := service.snapshot(life,"vendor_street_clinic","install")
	check(clinic.ok and clinic.tabs.size()==5,"clinic has separate services")
	var implant_id: String = shell._player_data.cyberware_ids()[0]
	shell._inventory_service.add_item(life.player,implant_id)
	clinic=service.snapshot(life,"vendor_street_clinic","install")
	check(clinic.rows.size()==1,"owned implant available for installation")
	var implant_instance := str(clinic.rows[0].id)
	var slot := str(clinic.rows[0].definition.slot)
	var money := int(life.economy.credits)
	shell._saves.inject_failure_once("before_temporary_write")
	check(not service.execute(life,"vendor_street_clinic","install",implant_instance,1,"v4_install").ok,"failed implantation rejected")
	check(not life.player.neural.cyberware.has(slot) and life.economy.credits==money,"failed implantation preserves slot and credits")
	check(service.execute(life,"vendor_street_clinic","install",implant_instance,1,"v4_install").ok,"implant installed physically")
	check(life.player.neural.cyberware.has(slot),"neural profile receives implant")
	check(service.execute(life,"vendor_street_clinic","install",implant_instance,1,"v4_install").code=="already_completed","implantation retry cannot charge again")
	money=int(life.economy.credits)
	shell._saves.inject_failure_once("before_temporary_write")
	check(not service.execute(life,"vendor_street_clinic","remove",slot,1,"v4_remove").ok,"failed extraction rejected")
	check(life.player.neural.cyberware.has(slot) and int(life.economy.credits)==money,"failed extraction restores implant")
	check(service.execute(life,"vendor_street_clinic","remove",slot,1,"v4_remove").ok,"extraction returns implant")
	check(not life.player.neural.cyberware.has(slot),"slot cleared after extraction")
	life.player.neural.stress=70; life.player.neural.degradation=10
	money=int(life.economy.credits)
	shell._saves.inject_failure_once("before_temporary_write")
	check(not service.execute(life,"vendor_street_clinic","treatment","neural_therapy",1,"v4_therapy").ok,"therapy save failure rejected")
	check(life.player.neural.stress==70 and int(life.economy.credits)==money,"therapy rolls back stress and money")
	check(service.execute(life,"vendor_street_clinic","treatment","neural_therapy",1,"v4_therapy").ok,"actual neural therapy")
	check(life.player.neural.stress==60 and life.player.neural.degradation==10,"therapy never raises degradation below its floor")
	life.player.neural.stress=0
	check(service.execute(life,"vendor_street_clinic","treatment","neural_therapy",1,"v4_unneeded").code=="treatment_not_needed","no charge for inapplicable treatment")
	life.metadata["combat_health"]=.2; money=int(life.economy.credits)
	shell._saves.inject_failure_once("before_temporary_write")
	check(not service.execute(life,"vendor_street_clinic","treatment",LocationVendorService.WOUND_CARE,1,"v4_wounds").ok,"medical save failure rejected")
	check(is_equal_approx(life.metadata.combat_health,.2) and int(life.economy.credits)==money,"wound treatment rollback")
	check(service.execute(life,"vendor_street_clinic","treatment",LocationVendorService.WOUND_CARE,1,"v4_wounds").ok,"paid wound care")
	check(is_equal_approx(life.metadata.combat_health,.7) and life.economy.credits==money-300,"wound care heals and charges actual fee")
	life.player.world.travel["current_location"]="loc_neon_market"
	var gun := shell._player_data.weapon_ids()[0] as String
	shell._inventory_service.add_item(life.player,gun)
	var gun_instance := ""
	for item: Dictionary in life.player.inventory:
		if str(item.definition_id)==gun: item["wear"]=40; gun_instance=str(item.instance_id)
	check(service.snapshot(life,"vendor_neon_market","repair").rows.size()>=1,"modern weapons appear in repair catalogue")
	shell._inventory_service.add_item(life.player,str(shell._player_data.repair_config().material_item_id),3)
	money=int(life.economy.credits)
	shell._saves.inject_failure_once("before_temporary_write")
	check(not service.execute(life,"vendor_neon_market","repair",gun_instance,1,"v4_repair").ok,"repair save failure rejected")
	check(int(life.economy.credits)==money,"repair rollback preserves credits")
	var repaired := service.execute(life,"vendor_neon_market","repair",gun_instance,1,"v4_repair")
	if not repaired.ok: printerr("REPAIR ",repaired)
	check(repaired.ok,"repair consumes actual material and time")
	var wear_after := 0
	for item: Dictionary in life.player.inventory:
		if str(item.instance_id)==gun_instance: wear_after=int(item.wear)
	check(wear_after==15,"repair restores exactly configured wear")
	life.player.neural.degradation=0
	life.player.world.travel["current_location"]="loc_corpo_gate"
	life.player.world.travel["pending_map_encounter"]={"interest_id":"loc_corpo_gate:hostile","location_id":"loc_corpo_gate"}
	shell._combat=null; shell._combat_service.current=null; shell._scene_encounter_context.clear()
	shell._continue_game(); await frames()
	check(shell._current_view==&"combat" and shell._combat!=null,"saved arrival opens actual combat")
	check(life.active_encounter is Dictionary and not life.player.world.travel.has("pending_map_encounter"),"combat checkpoint consumes arrival exactly once")
	check(shell._scene_encounter_context.source=="map_interest","arrival records map combat origin")
	var checkpoint_loaded: Dictionary = shell._saves.load_life(life.life_id)
	check(checkpoint_loaded.ok,"saved combat checkpoint reloads")
	life=checkpoint_loaded.life; shell._bind_life_session(life)
	shell._combat=null; shell._combat_service.current=null
	shell._continue_game(); await frames()
	check(shell._current_view==&"combat" and shell._combat!=null,"restart resumes checkpoint without blocking future battles")
	check(not life.player.world.travel.has("pending_map_encounter"),"restart does not repeat travel or fare")
	shell._combat_service.abandon_to_checkpoint(life); shell._combat=null; shell._scene_encounter_context.clear()
	life.player.world.travel["current_location"]="loc_neon_market"
	life.player.world.travel["exploration_nodes"]["loc_neon_market"]={"node":"focus","visited":["approach","primary","focus"]}
	shell._theme_palette.reduced_motion=true
	shell._show_field(); await frames()
	shell._on_scene_exploration_action("move","shop")
	shell._nexus_console.stage.finish_immediately()
	shell._on_scene_exploration_action("map","")
	await frames(8)
	check(shell._current_view==&"map","back during committed shop entry cannot open deferred shop")
	for dimensions: Vector2i in [Vector2i(720,1280),Vector2i(540,960)]:
		root.size=dimensions; root.content_scale_size=Vector2i(720,1280)
		for location_id: String in shell._player_data.locations():
			life.player.world.travel["current_location"]=location_id
			for node_id: String in graph.graph(location_id).nodes:
				life.player.world.travel["exploration_nodes"][location_id]={"node":node_id,"visited":[node_id]}
				shell._show_field(); await frames(2)
				var controls: Dictionary = shell._nexus_console.targets
				check(controls.has("map:") or controls.has("back:"),"visible exit "+location_id+"/"+node_id)
				if shell._current_view!=&"field": continue
				var hotspots: Array[Rect2] = []
				for key: String in controls:
					var button: Button = controls[key]
					var rect := Rect2(button.position,button.size)
					check(Rect2(0,0,720,1280).encloses(rect),"control contained "+key)
					if button.position.y>=810: continue
					for previous: Rect2 in hotspots: check(not rect.intersects(previous),"separate hotspots "+location_id+"/"+node_id)
					hotspots.append(rect)
	bootstrap.queue_free(); await frames(8)
	print("Exploration V4: ",checks," checks, ",failures," failures")
	quit(0 if failures==0 else 1)
