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
	await process_frame; await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	if image!=null:
		check(image.save_png(ProjectSettings.globalize_path("user://internet_stories_review/"+name_value+".png"))==OK,"capture "+name_value)
		captures+=1

func reveal(console: Control, id: String) -> void:
	await process_frame; await process_frame
	check(console.targets.has(id),"target "+id)
	if not console.targets.has(id): return
	var button: Button=console.targets[id]
	if console.body.is_ancestor_of(button):
		console.page_scroll.scroll_vertical=maxi(0,int(button.position.y)-12)
		await process_frame; await process_frame

func tap_point(point: Vector2, mouse := false) -> void:
	for pressed: bool in [true,false]:
		if mouse:
			var event := InputEventMouseButton.new(); event.position=point; event.pressed=pressed; event.button_index=MOUSE_BUTTON_LEFT
			root.push_input(event,true)
		else:
			var event := InputEventScreenTouch.new(); event.position=point; event.pressed=pressed
			root.push_input(event,true)
	await create_timer(0.28).timeout

func click(console: Control, id: String) -> void:
	if console.targets.has("dismiss") and not console.targets.has(id):
		await click(console,"dismiss")
	await reveal(console,id)
	if console.targets.has(id): await tap_point(console.targets[id].get_global_rect().get_center(),true)

func bounds(console: Control) -> void:
	for label in console.find_children("*","Label",true,false):
		check(label.text!="ABRIR","no separate open button")
		check(label.name=="BrowserAddress" or not label.text.contains("//"),"no production separators outside actual URL")
		var parent: Control=label.get_parent()
		if parent not in [console.canvas,console.body]: check(label.get_rect().end.x<=parent.size.x+1 and label.get_rect().end.y<=parent.size.y+1,"label stays in plate")
	check(console.page_scroll.get_rect().end.y<=1084,"content does not overlap actions")

func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://internet_stories_review"))
	root.size=Vector2i(720,1280); root.content_scale_size=Vector2i(720,1280)
	var bootstrap: Node=load("res://core/bootstrap/bootstrap.tscn").instantiate(); root.add_child(bootstrap)
	for i in range(20): await process_frame
	var shell=bootstrap.get_node("CyberCityPhase0")
	var life := LifeState.create_new(2099); life.economy["credits"]=50000
	life.player.character_name="Alex"
	check(shell._saves.create_life(life).get("ok",false),"isolated playable life")
	shell._bind_life_session(life); shell._world_director.initialize(life); shell._markets.initialize(life)
	shell._save_life_snapshot()
	for dimensions: Vector2i in [Vector2i(720,1280),Vector2i(540,960)]:
		root.size=dimensions
		shell._show_internet("habgrid"); await create_timer(0.3).timeout
		var console=shell._nexus_console
		# Header, illustration, description, and blank padding are all real targets.
		for mouse: bool in [false,true]:
			for offset: Vector2 in [Vector2(32,28),Vector2(320,155),Vector2(30,322),Vector2(640,15)]:
				console.open_url("habgrid"); await reveal(console,"open:property:prop_cheap_room")
				var button: Button=console.targets["open:property:prop_cheap_room"]
				check(button.get_meta("navigation_card",false) and button.focus_mode==Control.FOCUS_ALL,"entire plate is keyboard focusable")
				var point: Vector2=button.get_global_rect().position+offset*console.canvas.scale
				await tap_point(point,mouse)
				check(console.route=="property" and console.subject=="prop_cheap_room","whole plate opens by mouse/touch "+str(offset))
		console.open_url("habgrid"); await process_frame; await capture("housing_cards_"+str(dimensions.x)); bounds(console)
		console.open_url("motornet"); await reveal(console,"open:vehicle:veh_kestrel_s1")
		await capture("vehicle_cards_"+str(dimensions.x)); bounds(console)
		var car: Button=console.targets["open:vehicle:veh_kestrel_s1"]
		await tap_point(car.get_global_rect().position+Vector2(300,150)*console.canvas.scale)
		check(console.route=="vehicle" and not console.confirmation.contains("buy"),"car image opens details never buys")
		var original_money := int(life.economy.credits)
		await click(console,"confirm:buy_vehicle")
		check(not console.confirmation.is_empty(),"purchase still needs explicit confirmation")
		console._activate("open:home"); await create_timer(0.3).timeout
		check(not console.confirmation.is_empty() and int(life.economy.credits)==original_money,"behind-modal cards cannot navigate or buy")
		await click(console,"cancel_confirm")
		check(life.vehicles.is_empty() and int(life.economy.credits)==original_money,"cancel does not charge")
		console.open_url("habgrid"); await reveal(console,"open:property:prop_cheap_room")
		var card: Button=console.targets["open:property:prop_cheap_room"]
		var point: Vector2=card.get_global_rect().position+Vector2(320,160)*console.canvas.scale
		var down := InputEventScreenTouch.new(); down.position=point; down.pressed=true; root.push_input(down,true)
		var drag := InputEventScreenDrag.new(); drag.position=point-Vector2(0,85); drag.relative=Vector2(0,-85); root.push_input(drag,true)
		var up := InputEventScreenTouch.new(); up.position=point-Vector2(0,85); up.pressed=false; root.push_input(up,true)
		await create_timer(0.3).timeout
		check(console.route=="habgrid","drag across image scrolls and never opens card")
		console.open_url("habgrid"); await reveal(console,"open:property:prop_cheap_room")
		card=console.targets["open:property:prop_cheap_room"]
		point=card.get_global_rect().position+Vector2(320,160)*console.canvas.scale
		var mouse_down := InputEventMouseButton.new(); mouse_down.position=point; mouse_down.button_index=MOUSE_BUTTON_LEFT; mouse_down.pressed=true; root.push_input(mouse_down,true)
		var mouse_drag := InputEventMouseMotion.new(); mouse_drag.position=point+Vector2(0,55); mouse_drag.relative=Vector2(0,55); mouse_drag.button_mask=MOUSE_BUTTON_MASK_LEFT; root.push_input(mouse_drag,true)
		var mouse_up := InputEventMouseButton.new(); mouse_up.position=point+Vector2(0,55); mouse_up.button_index=MOUSE_BUTTON_LEFT; mouse_up.pressed=false; root.push_input(mouse_up,true)
		await create_timer(0.3).timeout
		check(console.route=="habgrid","mouse drag is not a card click")
		console.open_url("habgrid"); await reveal(console,"open:property:prop_cheap_room")
		console.targets["open:property:prop_cheap_room"].grab_focus()
		var key := InputEventKey.new(); key.keycode=KEY_ENTER; key.pressed=true; root.push_input(key,true)
		key=InputEventKey.new(); key.keycode=KEY_ENTER; key.pressed=false; root.push_input(key,true)
		await create_timer(0.3).timeout
		check(console.route=="property","keyboard activates whole card")
		console.open_url("ghostline"); await process_frame
		await capture("community_cards_"+str(dimensions.x)); bounds(console)
		var message_targets: Array=console.targets.keys().filter(func(id): return str(console.targets[id].get_meta("action_id",""))=="open:messages")
		check(message_targets.size()==2,"body card and fixed messages each have independent target")
		await click(console,str(message_targets[0]))
		check(console.route=="messages","body card remains tappable when destination repeats in footer")
		console.open_url("ghostline"); await process_frame
		await click(console,"open:story:walls")
		check(console.route=="story","story plate opens")
		await capture("story_sources_"+str(dimensions.x)); bounds(console)
		check(not console.search_results("bloque 8").is_empty(),"new public story searchable")
		if dimensions.x==720:
			await click(console,"do:story_read:resident"); await click(console,"dismiss")
			await click(console,"do:story_read:maintenance"); await click(console,"dismiss")
			await click(console,"confirm:story_reply:discreet")
			await capture("commitment_720"); bounds(console)
			await click(console,"commit"); await click(console,"dismiss")
			check(not shell._missions.state_for(life,"mission_apartment_voices").is_empty(),"reply unlocks real operation")
			await click(console,"favorite"); await click(console,"dismiss")
		await capture("story_ready_"+str(dimensions.x)); bounds(console)
		await click(console,"mission:mission_apartment_voices")
		check(shell._current_view==&"missions","case hands off to actual Operations")
		var operations=shell._nexus_console
		operations.page="dossier"; operations._rebuild(); await process_frame
		check(operations.targets["source"].tooltip_text=="VOLVER AL HILO","dossier identifies alternate source")
		operations._activate("source"); await create_timer(0.3).timeout
		check(shell._current_view==&"internet" and shell._nexus_console.subject=="walls","source returns to same thread, not nonexistent article")
		console=shell._nexus_console
		console.open_url("favorites"); await process_frame; await capture("story_favorite_"+str(dimensions.x)); bounds(console)
		check(console.find_children("*","Label",true,false).any(func(label): return label.text=="¿Quién escucha al bloque 8?"),"favorite uses human story title")
	# Complete the actual case; receive, settle and review followup at both sizes.
	shell._operations.execute(life,"mission_apartment_voices","start",0)
	life.player.world.travel["current_location"]="loc_neon_market"; life.total_minutes=720; shell._clock.reset(720); shell._save_life_snapshot()
	for action: String in ["probe:lead_a","probe:lead_b","complication:shield","resolve:protected"]:
		var stage := int(shell._missions.state_for(life,"mission_apartment_voices").stage_index)
		check(shell._operations.execute(life,"mission_apartment_voices",action,stage).get("ok",false),"live operation "+action)
	for dimensions: Vector2i in [Vector2i(720,1280),Vector2i(540,960)]:
		root.size=dimensions; shell._show_internet("story","walls"); await create_timer(0.3).timeout
		var console=shell._nexus_console
		await reveal(console,"confirm:story_settle:favor") if console.targets.has("confirm:story_settle:favor") else null
		await capture("followup_"+str(dimensions.x)); bounds(console)
		if dimensions.x==720:
			await click(console,"confirm:story_settle:favor"); await capture("favor_confirmation_720"); bounds(console)
			await click(console,"commit"); await click(console,"dismiss")
		check(not console.targets.has("confirm:story_share"),"protected report has no publish control")
		check(HousingCatalog.vendor_discount(life,"vendor_neon_market")==0.03,"followup grants usable discount")
		console.open_url("messages"); await process_frame; await capture("contacts_"+str(dimensions.x)); bounds(console)
		check(console.targets.has("open:story:walls"),"private message directory carries the story")
		# A page change during tap animation cancels that stale activation.
		console.open_url("habgrid"); console._activate("open:property:prop_cheap_room"); console.open_url("motornet")
		await create_timer(0.3).timeout
		check(console.route=="motornet" and not console.pending,"stale activation cannot reopen old destination")
	# The broken-promise offer and payment are not just a cosmetic trust counter.
	for source: String in ["worker","ledger"]: check(shell._internet.execute(life,"story_read","shift",source).get("ok",false),"second story source")
	check(shell._internet.execute(life,"story_reply","shift","discreet").get("ok",false),"second promise")
	check(shell._operations.execute(life,"mission_vanishing_shift","start",0).get("ok",false),"second operation")
	life.player.world.travel["current_location"]="loc_industrial_fabrication"; life.total_minutes=720; shell._clock.reset(720); shell._save_life_snapshot()
	for action: String in ["probe:lead_a","probe:lead_b","complication:verify","resolve:public"]:
		var stage := int(shell._missions.state_for(life,"mission_vanishing_shift").stage_index)
		check(shell._operations.execute(life,"mission_vanishing_shift",action,stage).get("ok",false),"second operation "+action)
	for dimensions: Vector2i in [Vector2i(720,1280),Vector2i(540,960)]:
		root.size=dimensions; shell._show_internet("story","shift"); await create_timer(0.3).timeout
		var console=shell._nexus_console
		await reveal(console,"confirm:story_settle:fee")
		await capture("broken_promise_"+str(dimensions.x)); bounds(console)
		check(console.targets["confirm:story_settle:fee"].tooltip_text.contains("150 CR"),"fee visibly reflects broken promise")
		if dimensions.x==540:
			await click(console,"confirm:story_settle:fee"); await capture("fee_confirmation_540"); bounds(console)
			var cash := int(life.economy.credits)
			await click(console,"commit"); await click(console,"dismiss")
			check(int(life.economy.credits)==cash+150 and HousingCatalog.vendor_discount(life,"vendor_industrial_scrap")==0,"fee delivered and favor not granted")
			await click(console,"confirm:story_share"); await click(console,"commit"); await click(console,"dismiss")
			check(Array(life.social.posts).any(func(row): return str(row.get("post_id",""))=="story:shift"),"explicit public result arrives in social feed")
			console.open_url("ghostline"); await reveal(console,"link:nexus://internet/story?id=shift")
			await capture("public_result_540"); bounds(console)
	bootstrap.queue_free(); await process_frame; await process_frame
	print("INTERNET CARDS AND STORIES UI: %d checks, %d failures, %d captures" % [checks,failures,captures])
	quit(1 if failures>0 else 0)
