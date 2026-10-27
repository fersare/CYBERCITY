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
	await process_frame; await RenderingServer.frame_post_draw
	var picture := root.get_texture().get_image()
	check(picture.save_png("user://index_review/"+name_value+".png")==OK,"capture "+name_value)
	captures+=1

func click(console: Control, id: String, touch := false, twice := false) -> void:
	await process_frame; await process_frame
	check(console.targets.has(id),"target exists "+id)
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
				var event := InputEventScreenTouch.new(); event.index=0; event.position=button.get_global_rect().get_center(); event.pressed=pressed
				console.handle_touch(event)
			else:
				var event := InputEventMouseButton.new(); event.position=button.get_global_rect().get_center(); event.button_index=MOUSE_BUTTON_LEFT; event.pressed=pressed
				root.push_input(event,true)
	await create_timer(0.32).timeout

func bounds(console: Control) -> void:
	check(console.page_scroll.get_rect().end.y<=1084,"fixed rail never covers article")
	for label: Label in console.find_children("*","Label",true,false):
		check(not label.text.contains("LA INFORMACIÓN"),"legacy article template removed")
		var parent := label.get_parent() as Control
		if parent in [console.canvas,console.body]: continue
		check(label.get_rect().end.y<=parent.size.y+1 and label.get_rect().end.x<=parent.size.x+1,"label stays inside container: "+label.text.left(45))

func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://index_review"))
	root.size=Vector2i(720,1280); root.content_scale_size=Vector2i(720,1280)
	var bootstrap: Node=load("res://core/bootstrap/bootstrap.tscn").instantiate(); root.add_child(bootstrap)
	for _i in range(20): await process_frame
	var shell=bootstrap.get_node("CyberCityPhase0")
	for dimensions: Vector2i in [Vector2i(720,1280),Vector2i(540,960)]:
		root.size=dimensions
		var life := LifeState.create_new(2099); life.economy["credits"]=2000
		shell._news.initialize(life,life.total_minutes); shell._world_director.initialize(life); shell._markets.initialize(life)
		# New authored fixtures are newer than the seeded articles, not an unstable timestamp tie.
		life.total_minutes+=1
		for id: String in preload("res://living_city/news_editorial.gd").entries():
			if id.begins_with("news_normal_") and int(id.get_slice("_",2))>6: continue
			shell._news._publish(life,id,life.total_minutes,true)
		check(shell._news._active_normal_count(life)<=12,"visual fixture respects normal publication cap")
		check(shell._saves.create_life(life).get("ok",false),"isolated fixture saved")
		shell._bind_life_session(life); shell._internet_context.clear(); shell._show_internet("index")
		await create_timer(0.4).timeout
		var console=shell._nexus_console
		bounds(console); await capture("index_"+str(dimensions.x))
		var with_image := 0; var without_image := 0
		for target: Button in console.targets.values():
			if target.get_meta("news_card",false):
				if target.get_meta("has_illustration",false): with_image+=1
				else: without_image+=1
		check(with_image>0 and without_image>0,"illustrated and text-only cards coexist")
		await click(console,"open:article:news_normal_002",dimensions.x==540)
		check(console.route=="article","entire card opens article")
		bounds(console); await capture("article_image_"+str(dimensions.x))
		check(console.find_children("*","TextureRect",true,false).size()>0,"article illustration visible")
		console.open_url("article","news_normal_004"); shell._on_internet_action("read","news_normal_004"); await process_frame
		bounds(console); await capture("article_interview_"+str(dimensions.x))
		console.open_url("article","news_normal_005"); shell._on_internet_action("read","news_normal_005"); await process_frame
		bounds(console); await capture("article_no_image_"+str(dimensions.x))
		check(console.body.find_children("*","TextureRect",true,false).is_empty(),"text-only article gets no placeholder illustration")
		console.open_url("index"); await click(console,"news_filter:investigaciones",dimensions.x==540)
		check(console.news_filter=="investigaciones","mission section")
		await capture("investigations_"+str(dimensions.x)); bounds(console)
		await click(console,"open:article:news_mission_missing_courier",dimensions.x==540)
		check(str(shell._missions.state_for(life,"mission_missing_courier").get("status",""))=="available","reading does not accept")
		await capture("mission_article_"+str(dimensions.x)); bounds(console)
		await click(console,"confirm:accept_article",dimensions.x==540)
		check(not console.search_field.editable and console.search_field.focus_mode==Control.FOCUS_NONE,"dialog prevents background search input")
		await capture("mission_confirmation_"+str(dimensions.x)); bounds(console)
		await click(console,"cancel_confirm",dimensions.x==540)
		check(str(shell._missions.state_for(life,"mission_missing_courier").get("status",""))=="available","cancellation leaves mission untouched")
		await click(console,"confirm:accept_article",dimensions.x==540)
		shell._saves._failure_stage_once="before_temporary_write"
		await click(console,"commit",dimensions.x==540,true)
		check(shell._internet_error,"save failure is not accepted")
		check(not console._acceptance_visible(),"no false success overlay")
		await capture("mission_save_failure_"+str(dimensions.x)); bounds(console)
		await click(console,"retry",dimensions.x==540,true)
		check(not shell._internet_error and console._acceptance_visible(),"retry has visible persisted acceptance")
		check(str(shell._missions.state_for(life,"mission_missing_courier").get("status",""))=="active","real mission active")
		await capture("mission_accepted_"+str(dimensions.x)); bounds(console)
		await click(console,"accepted_reading",dimensions.x==540)
		check(not console._acceptance_visible() and console.route=="article","continue reading dismisses notice")
		check(not console.targets.has("confirm:accept_article"),"accepted mission no longer offers accepting twice")
		console.open_url("article","news_mission_archive_blackout"); shell._on_internet_action("read","news_mission_archive_blackout"); await process_frame
		await click(console,"confirm:accept_article",dimensions.x==540); await click(console,"commit",dimensions.x==540)
		await click(console,"accepted_operations",dimensions.x==540)
		check(shell._current_view==&"missions","accepted action enters actual operations")
		shell._show_internet("article","news_not_available"); await process_frame
		console=shell._nexus_console; bounds(console); await capture("withdrawn_"+str(dimensions.x))
		check(not console.targets.has("confirm:accept_article"),"invalid article cannot accept")
		console.reduced=true; var elapsed_before: float=console.elapsed
		await create_timer(0.2).timeout
		check(console.elapsed==elapsed_before,"motion reduction freezes ambient signal")
	bootstrap.queue_free(); await process_frame; await process_frame
	print("INDEX CONSOLE: %d checks, %d failures, %d captures" % [checks,failures,captures])
	quit(1 if failures>0 else 0)
