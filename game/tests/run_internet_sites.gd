extends SceneTree

var checks := 0
var failures := 0
var captures := 0

func _initialize() -> void: call_deferred("_run")

func check(ok: bool, message: String) -> void:
	checks+=1
	if not ok: failures+=1; printerr("FAIL "+message)

func capture(name_value: String) -> void:
	if DisplayServer.get_name()=="headless": return
	await process_frame; await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png("user://sites_review/"+name_value+".png")==OK,"capture "+name_value)
	captures+=1

func click(console: Control, id: String, touch := false, twice := false) -> void:
	await process_frame; await process_frame
	check(console.targets.has(id),"control exists: "+id)
	if not console.targets.has(id): return
	var button: Button=console.targets[id]
	if console.body.is_ancestor_of(button):
		var center := button.get_global_rect().get_center()
		if not console.page_scroll.get_global_rect().has_point(center):
			console.page_scroll.scroll_vertical+=int((center.y-console.page_scroll.get_global_rect().get_center().y)/console.canvas.scale.y)
			await process_frame; await process_frame
	for _i in range(2 if twice else 1):
		for pressed: bool in [true,false]:
			if touch:
				var event := InputEventScreenTouch.new(); event.position=button.get_global_rect().get_center(); event.pressed=pressed
				console.handle_touch(event)
			else:
				var event := InputEventMouseButton.new(); event.position=button.get_global_rect().get_center(); event.button_index=MOUSE_BUTTON_LEFT; event.pressed=pressed
				root.push_input(event,true)
	await create_timer(0.32).timeout

func bounds(console: Control) -> void:
	check(console.page_scroll.position.y>=237 and console.page_scroll.get_rect().end.y<=1084,"body separated from compact browser and fixed rail")
	for target: Button in console.targets.values():
		if console.body.is_ancestor_of(target): check(target.size.x>=120 or (bool(target.get_meta("social_author_link",false)) and target.size.x>=40 and target.size.y>=40) or target.get_meta("action_id","")=="","touch targets remain usable")
	for label: Label in console.find_children("*","Label",true,false):
		check(label.name=="BrowserAddress" or bool(label.get_meta("social_user_text",false)) or not label.text.contains("//"),"no production slashes outside literal player text")
		var parent := label.get_parent() as Control
		if parent in [console.body,console.canvas]: continue
		check(label.get_rect().end.y<=parent.size.y+1 and label.get_rect().end.x<=parent.size.x+1,"text contained: "+label.text.left(50))
	for texture: TextureRect in console.body.find_children("*","TextureRect",true,false):
		check(texture.stretch_mode in [TextureRect.STRETCH_KEEP_ASPECT_COVERED,TextureRect.STRETCH_KEEP_ASPECT_CENTERED],"no compressed artwork")
		check(texture.get_rect().end.x<=texture.get_parent().size.x+1 and texture.get_rect().end.y<=texture.get_parent().size.y+1,"bitmap never escapes its viewport")

func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://sites_review"))
	root.size=Vector2i(720,1280); root.content_scale_size=Vector2i(720,1280)
	var bootstrap: Node=load("res://core/bootstrap/bootstrap.tscn").instantiate(); root.add_child(bootstrap)
	for _i in range(20): await process_frame
	var shell=bootstrap.get_node("CyberCityPhase0")
	for dimensions: Vector2i in [Vector2i(720,1280),Vector2i(540,960)]:
		root.size=dimensions
		var life := LifeState.create_new(2099); life.economy["credits"]=500000
		shell._news.initialize(life,life.total_minutes); shell._world_director.initialize(life); shell._markets.initialize(life)
		check(shell._saves.create_life(life).get("ok",false),"isolated fixture")
		shell._bind_life_session(life); shell._internet_context.clear(); shell._show_internet("ghostline")
		await create_timer(0.4).timeout
		var console=shell._nexus_console
		var checksum := CanonicalJson.checksum(life.to_dict())
		var data: Dictionary=shell._internet.snapshot(life)
		check(data.profiles.size()==21,"twenty NPC profiles and own profile with biography")
		check(data.posts.size()>=12,"initial social feed")
		check(CanonicalJson.checksum(life.to_dict())==checksum,"snapshot does not write to life")
		bounds(console); await capture("ghostline_"+str(dimensions.x))
		await click(console,"social_filter:people",dimensions.x==540)
		await capture("people_"+str(dimensions.x)); bounds(console)
		await click(console,"open:profile:mara_voss")
		await capture("profile_"+str(dimensions.x)); bounds(console)
		await click(console,"social:social_follow:mara_voss:on",true,true)
		check(bool(life.social.following.get("mara_voss",false)),"follow persisted once")
		console.open_url("ghostline"); await click(console,"social_filter:following")
		check(console.body.find_children("*","Control",true,false).filter(func(node): return node.has_meta("social_post")).size()==1,"following shows only chosen author")
		console.open_url("post","welcome_mara_voss"); await process_frame
		await click(console,"social:social_like:welcome_mara_voss:on",true,true)
		await click(console,"social:social_save:welcome_mara_voss:on")
		console.comment_editor.text="El alquiler tampoco acepta exposición."; console.comment_editor.text_changed.emit()
		await click(console,"submit_comment",true,true)
		check(Array(life.social.post_replies.get("welcome_mara_voss",[])).size()==1,"one actual reply; double tap safe")
		await capture("post_"+str(dimensions.x)); bounds(console)
		var loaded: Dictionary=shell._saves.load_life(life.life_id)
		check(loaded.get("ok",false) and bool(loaded.life.social.following.get("mara_voss",false)) and Array(loaded.life.social.post_replies.get("welcome_mara_voss",[])).size()==1,"social state restored from disk")
		var message: String=shell._internet_message
		check(not message.is_empty(),"social acknowledgement after commit")
		life.social.posts.push_front({"post_id":"test:public","account_id":"mara_voss","text":"Conservo el enlace público para poder volver al hilo sin divulgar nombres ni direcciones.","created_at":life.total_minutes,"deep_link":"nexus://internet/story?id=walls"})
		shell._save_life_snapshot(); console.open_url("ghostline"); console.social_filter="all"; console.refresh(shell._internet_snapshot()); await process_frame
		check(console.targets.has("link:nexus://internet/story?id=walls"),"feed preserves direct shared-source navigation")
		await click(console,"open:post:test:public",true)
		check(console.subject=="test:public" and console.route=="post","colon-bearing public post ID preserved")
		await click(console,"social:social_like:"+"test:public".uri_encode()+":on",true,true)
		check(bool(life.social.likes.get("test:public",false)),"encoded social IDs reach the right saved post")
		for page: String in ["habgrid","motornet","exchange","darknet"]:
			console.open_url(page); await process_frame; await create_timer(0.28).timeout
			check(str(console.body.get_meta("site_identity",""))==page,"distinct identity "+page)
			bounds(console); await capture(page+"_"+str(dimensions.x))
		await click(console,"site:habgrid"); await click(console,"housing_filter:rent")
		check(console.targets.keys().filter(func(key): return str(key).begins_with("open:property:")).size()==2,"actual rental filter")
		await click(console,"open:property:prop_apartment")
		await capture("property_"+str(dimensions.x)); bounds(console)
		await click(console,"site:motornet"); await click(console,"vehicle_filter:cargo")
		check(console.targets.has("open:vehicle:veh_heliox_courier") and not console.targets.has("open:vehicle:veh_kestrel_s1"),"cargo filter uses capacity")
		await click(console,"open:vehicle:veh_heliox_courier")
		await capture("vehicle_"+str(dimensions.x)); bounds(console)
		await click(console,"vehicle_view:front",true)
		check(console.vehicle_view=="front","front gallery interactive")
		await capture("vehicle_front_"+str(dimensions.x)); bounds(console)
		await click(console,"confirm:buy_vehicle")
		await capture("vehicle_confirm_"+str(dimensions.x)); bounds(console)
		await click(console,"cancel_confirm")
		check(not life.vehicles.has("veh_heliox_courier"),"cancel does not buy")
		await click(console,"confirm:buy_vehicle"); await click(console,"commit",true,true)
		check(life.vehicles.has("veh_heliox_courier"),"vehicle bought and persisted")
		check(int(life.economy.credits)==447000,"vehicle charged once")
		console.open_url("exchange"); await click(console,"market_filter:weapon")
		check(not console.targets.has("open:product:vendor_street_clinic~cw_reflex_accelerator"),"category filters exclude implants")
		await click(console,"open:product:vendor_neon_market~w_volk_snub")
		await capture("product_"+str(dimensions.x)); bounds(console)
		var before: int=life.economy.credits
		await click(console,"confirm:buy_item:vendor_neon_market:w_volk_snub")
		await click(console,"commit",true,true)
		check(life.player.inventory.any(func(item): return str(item.definition_id)=="w_volk_snub"),"product delivered to actual inventory")
		check(int(life.economy.credits)<before,"actual Credits used")
		console.open_url("darkproduct","vendor_darknet~w_oathkeeper"); await process_frame
		check(not console.targets.has("confirm:buy_item:vendor_darknet:w_oathkeeper"),"direct product URL cannot bypass gate")
		check(console.search_results("oathkeeper").is_empty(),"locked search does not leak catalog")
		shell._travel.discover(life,"loc_hidden_antenna"); shell._save_life_snapshot()
		console.open_url("darknet"); console.market_filter="all"; console.refresh(shell._internet_snapshot()); await process_frame
		await capture("darknet_open_"+str(dimensions.x)); bounds(console)
		await click(console,"open:darkproduct:vendor_darknet~w_oathkeeper")
		await capture("darkproduct_"+str(dimensions.x)); bounds(console)
		console.open_url("post","welcome_zero_kai"); await process_frame
		shell._saves._failure_stage_once="before_temporary_write"
		before=life.economy.credits
		await click(console,"social:social_like:welcome_zero_kai:on",true,true)
		check(not bool(life.social.likes.get("welcome_zero_kai",false)),"failed social save stays uncommitted")
		check(console.targets.has("retry"),"social save offers retry")
		shell._saves._failure_stage_once=""; await click(console,"retry",true,true)
		check(bool(life.social.likes.get("welcome_zero_kai",false)) and life.economy.credits==before,"retry committed once without money changes")
		var reduced_palette: Dictionary=console.palette.duplicate(true); reduced_palette["reduced_motion"]=true
		console.setup(shell._internet_snapshot(),reduced_palette); console.open_url("ghostline"); await process_frame
		var elapsed: float=console.elapsed; await create_timer(0.2).timeout
		check(is_equal_approx(console.elapsed,elapsed),"reduced motion freezes decorative signals")
		check(not console.find_children("*","Label",true,false).any(func(label): return label.text.contains("HISTORIAS DEL BARRIO")),"quest board is no longer the social masthead")
	bootstrap.queue_free(); await process_frame; await process_frame
	print("Internet sites: ",checks," checks, ",failures," failures, ",captures," captures")
	quit(0 if failures==0 else 1)
