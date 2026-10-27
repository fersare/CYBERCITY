extends "res://tests/run_internet_console.gd"

func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://internet_review"))
	root.content_scale_size=Vector2i(720,1280)
	var bootstrap: Node=load("res://core/bootstrap/bootstrap.tscn").instantiate(); root.add_child(bootstrap)
	for i in range(20): await process_frame
	var shell=bootstrap.get_node("CyberCityPhase0")
	for dimensions: Vector2i in [Vector2i(720,1280),Vector2i(540,960)]:
		root.size=dimensions
		var life := LifeState.create_new(2099+dimensions.x); life.economy["credits"]=500000
		life.total_minutes=720; life.player.world.travel["current_location"]="loc_neon_market"
		check(shell._saves.create_life(life).get("ok",false),"UI isolated life")
		shell._bind_life_session(life); shell._world_director.initialize(life); shell._markets.initialize(life)
		shell._inventory_service.add_item(life.player,"mat_mechanical",3); shell._save_life_snapshot()
		shell._show_internet("exchange"); await create_timer(0.3).timeout
		var console=shell._nexus_console
		check(console.targets.has("open:work"),"Exchange has a full job-board plate")
		await click(console,"open:work")
		check(console.route=="work" and console.address_url()=="https://exchange.cyber/trabajos","board URL")
		bounds(console); await capture("work_board_"+str(dimensions.x))
		await process_frame
		var touch_point: Vector2=console.targets["open:job:market_shift"].get_global_rect().get_center()
		for pressed: bool in [true,false]:
			var touch := InputEventScreenTouch.new(); touch.index=0; touch.position=touch_point; touch.pressed=pressed
			root.push_input(touch,true)
		await create_timer(0.3).timeout
		check(console.route=="job","job plate opens by touch without an extra entry button")
		check(console.route=="job" and console.address_url().ends_with("turno-de-logistica"),"job direct card")
		var fixed_actions := 0
		for target_id: String in console.targets:
			var target: Button=console.targets[target_id]
			if target.get_parent()==console.canvas and str(target.get_meta("action_id","")) in ["confirm:work","do:locate_job"]: fixed_actions+=1
		check(fixed_actions==2,"primary job actions stay in the fixed bottom tray")
		bounds(console); await capture("shift_"+str(dimensions.x))
		await click(console,"confirm:work")
		check(console.targets.has("commit") and console.targets.has("cancel_confirm"),"work confirmation")
		bounds(console); await capture("shift_confirm_"+str(dimensions.x))
		var before := int(life.economy.credits)
		await click(console,"commit",true)
		check(int(life.economy.credits)==before+260 and life.total_minutes==840,"UI one shift payment despite double click")
		check(console.targets["confirm:work"].disabled,"used quota visibly disabled")
		console.open_url("job","clinic_delivery"); await process_frame
		await click(console,"confirm:work"); await click(console,"commit")
		check(str(preload("res://living_city/livelihood_service.gd").state(life).delivery.get("id",""))=="clinic_delivery","UI loading saves actual contract")
		console.open_url("job","clinic_delivery"); await process_frame
		check(console.targets["confirm:cancel_delivery"].disabled==false,"return allowed at origin")
		bounds(console); await capture("delivery_loaded_"+str(dimensions.x))
		await click(console,"do:locate_job")
		check(shell._current_view==&"map" and shell._map_selected=="loc_street_clinic","job opens actual destination map")
		var moved: Dictionary=shell._travel.travel(life,"loc_street_clinic","walk",shell._random.stream("travel"),LifeState.create_id(),"none",{"risk_multiplier":0})
		check(moved.get("ok",false),"UI integrated road journey")
		shell._finish_transport_transition(); await create_timer(0.3).timeout
		console=shell._nexus_console
		check(shell._current_view==&"internet" and console.route=="job" and console.subject=="clinic_delivery","arrival returns to delivery sheet")
		check(not console.targets["confirm:work"].disabled and console.targets["confirm:cancel_delivery"].disabled,"deliver enabled return disabled at destination")
		bounds(console); await capture("delivery_arrived_"+str(dimensions.x))
		await click(console,"confirm:work"); await click(console,"commit")
		check(preload("res://living_city/livelihood_service.gd").state(life).delivery.is_empty(),"UI actual delivery completion")
		life.player.world.travel["current_location"]="loc_neon_market"; shell._save_life_snapshot()
		console.open_url("property","prop_cheap_room"); await process_frame
		bounds(console); await capture("rent_offer_"+str(dimensions.x))
		await click(console,"confirm:rent_home"); bounds(console); await capture("rent_confirm_"+str(dimensions.x))
		await click(console,"commit")
		check(bool(shell._internet.housing(life,"prop_cheap_room").rented),"UI rental creates contract")
		console.open_url("residence","prop_cheap_room"); await process_frame
		bounds(console); await capture("rented_residence_"+str(dimensions.x))
		await click(console,"do:primary")
		shell._show_character(); await process_frame
		var profile: Dictionary=shell._nexus_console.snapshot
		check(Array(profile.get("property_rows",[])).size()==1 and bool(profile.property_rows[0].rented),"Profile sees rented home")
		profile={}
		shell._open_deep_link("nexus://internet/job?id=scrap_shift"); await create_timer(0.3).timeout
		console=shell._nexus_console
		check(console.route=="job" and console.subject=="scrap_shift","notifications/advisor exact job link")
		check(console.search_results("componentes").any(func(row: Dictionary): return str(row.route)=="job"),"jobs included in search")
		shell._on_internet_action("buy_vehicle","veh_kestrel_s1")
		shell._show_internet("vehicle","veh_kestrel_s1"); await create_timer(0.3).timeout
		console=shell._nexus_console
		bounds(console); await capture("vehicle_effects_"+str(dimensions.x))
		await click(console,"open:trunk:veh_kestrel_s1")
		check(console.address_url().ends_with("/maletero"),"trunk URL")
		bounds(console); await capture("trunk_"+str(dimensions.x))
		var instance_id := str(life.player.inventory[0].instance_id)
		await click(console,"do:trunk_deposit:"+instance_id)
		check(preload("res://living_city/livelihood_service.gd").vehicle_storage(life,"veh_kestrel_s1").size()==1,"UI actual trunk deposit")
		console.open_url("trunk","veh_kestrel_s1"); await process_frame
		await click(console,"do:trunk_withdraw:"+instance_id)
		check(life.player.inventory.size()==1,"UI actual trunk recovery")
		shell._on_internet_action("deposit:"+instance_id,"prop_cheap_room")
		check(Array(shell._internet.housing(life,"prop_cheap_room").state.storage).size()==1,"equipment stored before lease expiry")
		life.total_minutes=int(shell._internet.housing(life,"prop_cheap_room").state.lease_until)
		shell._clock.reset(life.total_minutes); shell._save_life_snapshot()
		shell._internet_message=""; shell._show_internet("residence","prop_cheap_room"); await create_timer(0.3).timeout
		console=shell._nexus_console
		check(not bool(shell._internet.housing(life,"prop_cheap_room").residential),"expired rental no longer residential")
		check(console.targets.has("open:storage:prop_cheap_room"),"expired property still offers recovery")
		check(console.find_children("*","Label",true,false).any(func(label: Label): return label.text.contains("ALQUILER VENCIDO")),"expired contract is explicit in the header")
		bounds(console); await capture("expired_rental_"+str(dimensions.x))
		await click(console,"open:storage:prop_cheap_room")
		check(console.find_children("*","Label",true,false).any(func(label: Label): return label.text.contains("Contrato vencido")),"storage explains recovery-only access")
		bounds(console); await capture("expired_storage_"+str(dimensions.x))
		await click(console,"do:withdraw:"+instance_id)
		check(life.player.inventory.size()==1,"expired rental item recovered through UI")
		console.reduced=true; console.open_url("work"); await process_frame
		await click(console,"open:job:market_shift")
		check(console.route=="job","reduced motion preserves navigation")
		bounds(console); await capture("reduced_job_"+str(dimensions.x))
	bootstrap.queue_free(); await process_frame; await process_frame
	print("LIVELIHOOD CONSOLE: %d checks, %d failures, %d captures" % [checks,failures,captures])
	quit(1 if failures>0 else 0)
