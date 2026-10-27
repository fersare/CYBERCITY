extends SceneTree

var checks := 0
var failures := 0
var captures := 0

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, message: String) -> void:
	checks+=1
	if not ok: failures+=1; printerr("FAIL "+message)

func capture(name_value: String) -> void:
	if DisplayServer.get_name()=="headless": return
	await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var path := ProjectSettings.globalize_path("user://internet_review/"+name_value+".png")
	if image!=null: check(image.save_png(path)==OK,"capture "+name_value); captures+=1

func click(console: Control, id: String, twice := false) -> void:
	await process_frame
	await process_frame
	if not console.targets.has(id) and console.targets.has("dismiss"):
		console._activate("dismiss"); await create_timer(0.3).timeout
	check(console.targets.has(id),"control "+id)
	if not console.targets.has(id): return
	var button: Button=console.targets[id]
	if console.body.is_ancestor_of(button):
		var point := button.get_global_rect().get_center()
		if not console.page_scroll.get_global_rect().has_point(point):
			console.page_scroll.scroll_vertical+=int((point.y-console.page_scroll.get_global_rect().get_center().y)/console.canvas.scale.y)
			await process_frame
	for i in range(2 if twice else 1):
		for pressed: bool in [true,false]:
			var event := InputEventMouseButton.new()
			event.position=button.get_global_rect().get_center(); event.button_index=MOUSE_BUTTON_LEFT; event.pressed=pressed
			root.push_input(event,true)
	await create_timer(0.3).timeout

func bounds(console: Control) -> void:
	var valid := true
	for child in console.find_children("*","Label",true,false):
		var parent: Control=child.get_parent()
		if parent in [console.canvas,console.body]: continue
		if child.position.x+child.size.x>parent.size.x+1 or child.position.y+child.size.y>parent.size.y+1:
			valid=false; printerr("OVERFLOW ",child.text," ",child.get_rect()," parent ",parent.size)
	check(valid,"label bounds")
	check(console.page_scroll.position.y>=237 and console.page_scroll.get_rect().end.y<=1084,"body and fixed actions do not overlap")
	for label in console.find_children("*","Label",true,false): check(label.name=="BrowserAddress" or bool(label.get_meta("social_user_text",false)) or not label.text.contains("//"),"no production separators outside actual URL or literal player text")

func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://internet_review"))
	root.size=Vector2i(720,1280)
	var bootstrap: Node=load("res://core/bootstrap/bootstrap.tscn").instantiate()
	root.add_child(bootstrap)
	for i in range(20): await process_frame
	var shell=bootstrap.get_node("CyberCityPhase0")
	var fresh := LifeState.create_new(2099); fresh.economy["credits"]=100000
	check(shell._saves.create_life(fresh).get("ok",false),"isolated life")
	shell._bind_life_session(fresh)
	check(shell._services["city_event_bridge"]._life==fresh,"world/social event bridge follows the active life")
	shell._news.initialize(fresh,fresh.total_minutes)
	shell._world_director.initialize(fresh); shell._markets.initialize(fresh)
	shell._life.player.world.travel["current_location"]="loc_neon_market"; shell._life.total_minutes=720; shell._clock.reset(720)
	shell._inventory_service.add_item(shell._life.player,"mat_mechanical",3)
	shell._save_life_snapshot()
	for dimensions: Vector2i in [Vector2i(720,1280),Vector2i(540,960)]:
		root.size=dimensions; root.content_scale_size=Vector2i(720,1280)
		shell._internet_context.clear(); shell._show_internet("home")
		await create_timer(0.4).timeout
		var console=shell._nexus_console
		check(console.get_script()==load("res://ui/internet_console.gd"),"native browser replaces old screen")
		await capture("home_"+str(dimensions.x)); bounds(console)
		await click(console,"open:property:prop_cheap_room")
		check(console.route=="property" and console.subject=="prop_cheap_room","listing opens")
		await capture("property_"+str(dimensions.x)); bounds(console)
		await click(console,"favorite",true)
		check(Array(shell._internet.memory(shell._life).favorites).has("nexus://internet/property?id=prop_cheap_room") if dimensions.x==720 else not Array(shell._internet.memory(shell._life).favorites).has("nexus://internet/property?id=prop_cheap_room"),"favorite double click toggles once")
		await click(console,"open:forum:prop_cheap_room")
		await capture("forum_"+str(dimensions.x)); bounds(console)
		if console.targets.has("do:registry"): await click(console,"do:registry")
		await click(console,"open:message:prop_cheap_room")
		if console.targets.has("do:contact"): await click(console,"do:contact")
		await click(console,"do:visit")
		await click(console,"back")
		check(console.route=="forum","browser back returns to thread")
		await click(console,"history_forward")
		check(console.route=="message","browser forward restores conversation")
		await capture("message_"+str(dimensions.x)); bounds(console)
		if dimensions.x==720:
			await click(console,"confirm:job:repair"); await capture("job_confirm_720"); bounds(console)
			await click(console,"commit",true)
			check(str(shell._internet.housing(shell._life,"prop_cheap_room").state.get("job_approach",""))=="repair","local work functional")
		console.open_url("property","prop_cheap_room")
		await process_frame
		if dimensions.x==720:
			await click(console,"confirm:buy_home:community")
			await capture("purchase_confirm_720"); bounds(console)
			var balance := int(shell._life.economy.credits)
			await click(console,"commit",true)
			check(shell._life.properties.has("prop_cheap_room") and int(shell._life.economy.credits)==balance-10800,"purchase persisted once")
		await click(console,"do:primary") if not console.targets["do:primary"].disabled else null
		console.open_url("residence","prop_cheap_room"); shell._internet_message=""; console.refresh(shell._internet_snapshot())
		await capture("residence_"+str(dimensions.x)); bounds(console)
		var minutes: int=shell._life.total_minutes
		await click(console,"do:rest")
		check(shell._life.total_minutes==minutes+60,"rest changes game clock")
		console.open_url("storage","prop_cheap_room"); await process_frame
		await capture("storage_"+str(dimensions.x)); bounds(console)
		if dimensions.x==720:
			var instance := str(shell._life.player.inventory[0].instance_id)
			await click(console,"do:deposit:"+instance)
			check(shell._life.player.inventory.is_empty(),"storage removes inventory instance")
			await click(console,"do:withdraw:"+instance)
			check(str(shell._life.player.inventory[0].instance_id)==instance,"storage returns same instance")
		console.open_url("vehicle","veh_kestrel_s1"); await process_frame
		await capture("vehicle_"+str(dimensions.x)); bounds(console)
		console.open_url("exchange"); await process_frame
		await capture("exchange_"+str(dimensions.x)); bounds(console)
		console.open_url("darknet"); await process_frame
		await capture("darknet_locked_"+str(dimensions.x)); bounds(console)
		check(console.targets.keys().filter(func(key): return str(key).begins_with("confirm:buy_item:")).is_empty(),"locked market cannot buy")
		console.search_field.text="cápsula"; await click(console,"search")
		check(console.route=="search" and not console.search_results("cápsula").is_empty(),"real native search")
		await capture("search_"+str(dimensions.x)); bounds(console)
		check(console.search_results("oathkeeper").is_empty(),"search does not leak darknet catalog")
		console.open_url("favorites"); await process_frame; await capture("favorites_"+str(dimensions.x))
		check(not console.find_children("*","Label",true,false).any(func(label): return label.text.contains("prop_") or label.text.contains("veh_") or label.text.contains("?id=")),"favorites do not expose production identifiers")
		for destination: String in ["index","ghostline","habgrid","motornet"]:
			console.open_url(destination); await process_frame; await capture(destination+"_"+str(dimensions.x)); bounds(console)
		console.compare_ids.clear()
		console.open_url("property","prop_cheap_room"); await click(console,"compare_toggle")
		console.open_url("property","prop_apartment"); await click(console,"compare_toggle")
		console.open_url("compare"); await process_frame; await capture("compare_"+str(dimensions.x)); bounds(console)
		check(console.compare_ids.size()==2,"two actual property comparisons")
		# Touch uses the same actionable controls; a drag must not trigger them.
		console.open_url("property","prop_apartment"); await process_frame
		var target: Button=console.targets["open:forum:prop_apartment"]
		console.page_scroll.scroll_vertical=target.position.y-100
		await process_frame
		var point := target.get_global_rect().get_center()
		for pressed: bool in [true,false]:
			var event := InputEventScreenTouch.new(); event.position=point; event.pressed=pressed; root.push_input(event,true)
		await create_timer(0.3).timeout
		check(console.route=="forum" and console.subject=="prop_apartment","touch opens exact community")
		console.open_url("exchange"); await process_frame
		point=console.page_scroll.get_global_rect().get_center()
		var touch := InputEventScreenTouch.new(); touch.position=point; touch.pressed=true; root.push_input(touch,true)
		var drag := InputEventScreenDrag.new(); drag.position=point-Vector2(0,80); drag.relative=Vector2(0,-80); root.push_input(drag,true)
		touch=InputEventScreenTouch.new(); touch.position=point-Vector2(0,80); touch.pressed=false; root.push_input(touch,true)
		await create_timer(0.3).timeout
		check(console.route=="exchange" and console.confirmation.is_empty(),"touch drag scroll cannot purchase")
		shell._show_news_article("news_mission_missing_courier"); await create_timer(0.3).timeout
		check(not shell._missions.state_for(shell._life,"mission_missing_courier").is_empty(),"article unlocks real investigation")
		await capture("article_"+str(dimensions.x)); bounds(shell._nexus_console)
		shell._open_deep_link("nexus://internet/property?id=prop_apartment"); await create_timer(0.3).timeout
		check(shell._nexus_console.subject=="prop_apartment","deep link keeps selected property")
		await click(shell._nexus_console,"route")
		check(shell._current_view==&"map","listing opens actual tactical map")
		shell._life.player.world.travel["current_location"]="loc_neon_market"
		shell._finish_transport_transition(); await create_timer(0.3).timeout
		check(shell._current_view==&"internet" and shell._nexus_console.subject=="prop_apartment","arrival returns to selected listing")
	# Error states stay navigable and persistence retries do not repeat the draw/action.
	for dimensions: Vector2i in [Vector2i(720,1280),Vector2i(540,960)]:
		root.size=dimensions
		shell._show_internet("property","prop_penthouse"); await create_timer(0.3).timeout
		var error_console=shell._nexus_console
		await click(error_console,"confirm:buy_home:private"); await click(error_console,"commit")
		check(shell._internet_error and not shell._life.properties.has("prop_penthouse"),"insufficient funds handled without purchase")
		await capture("insufficient_"+str(dimensions.x)); bounds(error_console)
		await click(error_console,"dismiss")
		check(not shell._internet_error,"error dismiss restores actions")
		await click(error_console,"back")
		check(error_console.route!="property" or error_console.subject!="prop_penthouse","back remains available after rejection")
	shell._show_internet("vehicle","veh_kestrel_s1"); await create_timer(0.3).timeout
	var retry_console=shell._nexus_console
	var stale := LifeState.from_dict(shell._life.to_dict(),shell._life.life_id,shell._life.revision)
	check(shell._saves.save_life(stale,stale.revision).get("ok",false),"conflicting disk revision fixture")
	var before_money := int(shell._life.economy.credits)
	await click(retry_console,"confirm:buy_vehicle"); await click(retry_console,"commit")
	check(shell._internet_error and not shell._internet_retry.is_empty(),"guarded retry shown")
	check(int(shell._life.economy.credits)==before_money and not shell._life.vehicles.has("veh_kestrel_s1"),"failed save does not deliver or charge")
	await capture("save_failure_540"); bounds(retry_console)
	shell._life.revision=stale.revision
	await click(retry_console,"retry",true)
	check(not shell._internet_error and shell._life.vehicles.has("veh_kestrel_s1") and int(shell._life.economy.credits)==before_money-18000,"retry exactly one purchase")
	# Profile residence and NIA point to a usable room, not a generic catalog.
	shell._life.player.neural.stress=40
	var recs: Array=shell._advisor.recommendations(shell._life,shell._life.total_minutes)
	check(recs.any(func(row): return str(row.get("recommendation_id",""))=="home_rest"),"NIA offers available real rest")
	shell._profile_section="city"; shell._show_character(); await create_timer(0.3).timeout
	shell._on_profile_action("home:prop_cheap_room"); await create_timer(0.3).timeout
	check(shell._current_view==&"internet" and shell._nexus_console.route=="residence","profile opens owned residence")
	shell._life.total_minutes=0; shell._clock.reset(0); shell._save_life_snapshot()
	for dimensions: Vector2i in [Vector2i(720,1280),Vector2i(540,960)]:
		root.size=dimensions
		shell._show_internet("residence","prop_cheap_room"); await create_timer(0.3).timeout
		check(not shell._nexus_console.targets["do:rest"].disabled,"night rest enabled for owner")
		await capture("residence_night_"+str(dimensions.x))
	check(shell._advisor.recommendations(shell._life,0).any(func(row): return str(row.get("recommendation_id",""))=="home_rest"),"NIA understands private night access")
	var previous_location: String=shell._travel.current_location(shell._life)
	shell._show_field(); await process_frame
	check(shell._travel.current_location(shell._life)==previous_location and shell._travel.owned_vehicle_id(shell._life)=="veh_kestrel_s1","entering local exploration preserves address and owned vehicle")
	# Reduced motion: no accumulated environmental animation or invented flash/shake.
	shell._show_internet("home")
	var console=shell._nexus_console
	console.reduced=true
	var elapsed_before: float=console.elapsed
	await create_timer(0.2).timeout
	check(console.elapsed==elapsed_before,"reduced motion freezes ambient rails")
	bootstrap.queue_free(); await process_frame; await process_frame
	print("INTERNET CONSOLE: %d checks, %d failures, %d captures" % [checks,failures,captures])
	quit(1 if failures>0 else 0)
