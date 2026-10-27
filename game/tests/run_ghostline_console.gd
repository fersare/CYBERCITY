extends "res://tests/run_internet_sites.gd"

func capture(name_value: String) -> void:
	await create_timer(0.3).timeout
	await process_frame; await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png("user://ghostline_review/"+name_value+".png")==OK,"capture "+name_value)
	captures+=1

func write_editor(editor: TextEdit, value: String) -> void:
	editor.text=value; editor.text_changed.emit()

func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://ghostline_review"))
	root.size=Vector2i(720,1280); root.content_scale_size=Vector2i(720,1280)
	var bootstrap: Node=load("res://core/bootstrap/bootstrap.tscn").instantiate(); root.add_child(bootstrap)
	for _i in range(20): await process_frame
	var shell=bootstrap.get_node("CyberCityPhase0")
	for dimensions: Vector2i in [Vector2i(720,1280),Vector2i(540,960)]:
		root.size=dimensions
		var life := LifeState.create_new(2099); life.player.character_name="Alex"; life.economy["credits"]=20000
		shell._news.initialize(life,life.total_minutes); shell._world_director.initialize(life); shell._markets.initialize(life)
		check(shell._saves.create_life(life).get("ok",false),"isolated fixture")
		shell._bind_life_session(life); shell._internet_context.clear(); shell._show_internet("ghostline")
		await create_timer(0.4).timeout
		var console=shell._nexus_console
		bounds(console); await capture("feed_"+str(dimensions.x))
		check(console.targets.has("submit_publication") and is_instance_valid(console.publication_editor),"feed has a functional fixed composer instead of unrelated footer buttons")
		check(console.body.find_children("*","Control",true,false).any(func(node): return node.has_meta("social_photo_frame")),"media has native cut-corner frame")
		var legacy := {"post_id":"legacy_test","account_id":"ivo_kestrel","created_at":life.total_minutes-60,"text":"Comunicado de red: el clima exige revisar rutas y horarios.","event_name":"weather_changed","deep_link":"nexus://city/map?sector=sector_port"}
		life.social["posts"]=[legacy]
		var original := CanonicalJson.checksum(life.to_dict())
		console.refresh(shell._internet_snapshot()); await process_frame
		var cards: Array=[]
		for node: Control in console.panel_nodes:
			if node.has_meta("social_post"): cards.append(str(node.get_meta("social_post")))
		check(cards.size()==31 and cards[0]=="culture_0" and cards[1]=="culture_1" and cards[2]=="legacy_test","existing-life feed mixes photo posts and real world events without dropping any post")
		check(not console.find_children("*","Label",true,false).any(func(label): return label.text.begins_with("Comunicado de red:")),"obsolete NPC template is adapted in existing-life rendering")
		check(CanonicalJson.checksum(life.to_dict())==original,"legacy rendering preserves actual saved content")
		bounds(console); await capture("existing_life_"+str(dimensions.x))
		write_editor(console.publication_editor,"Borrador escrito desde el muro")
		await click(console,"open:compose",true)
		check(console.publication_editor.text=="Borrador escrito desde el muro","fixed composer draft survives opening the full editor")
		console.publication_draft={"id":"","text":"","photo_id":""}
		life.social["posts"]=[]; console.open_url("ghostline"); console.refresh(shell._internet_snapshot()); await process_frame
		await click(console,"open:myprofile",true)
		check(console.route=="myprofile","own profile accessible by tap")
		bounds(console); await capture("own_empty_"+str(dimensions.x))
		await click(console,"favorite")
		check(Array(shell._internet.snapshot(life).favorites).has(console._link("myprofile","")),"own profile can be bookmarked")
		await click(console,"open:compose",true)
		check(console.route=="compose" and is_instance_valid(console.publication_editor),"native composer mounted")
		check(console.targets.keys().filter(func(id): return str(id).begins_with("photo:")).size()==30,"all thirty selectable photos")
		check(console.targets.submit_publication.disabled,"empty post cannot publish")
		bounds(console); await capture("composer_"+str(dimensions.x))
		write_editor(console.publication_editor,"Demasiado largo. ".repeat(40))
		check(console.targets.submit_publication.disabled,"over 500 characters blocked")
		var message := "Fui por café y volví con una foto."
		check(console._height("W".repeat(500),612,19)>150,"long unbroken player text receives enough wrapped height")
		write_editor(console.publication_editor,message)
		check(not console.targets.submit_publication.disabled,"real text enables publish")
		await click(console,"photo:06_coffee",true)
		check(str(console.publication_draft.photo_id)=="06_coffee" and console.publication_editor.text==message,"photo selection preserves text")
		console.page_scroll.scroll_vertical=0; await create_timer(0.3).timeout
		bounds(console); await capture("composer_photo_"+str(dimensions.x))
		await click(console,"open:myprofile"); await click(console,"open:compose")
		check(console.publication_editor.text==message and console.publication_draft.photo_id=="06_coffee","draft survives navigation")
		console.page_scroll.scroll_vertical=0; await process_frame
		for pressed: bool in [true,false]:
			var tap := InputEventScreenTouch.new(); tap.position=console.publication_editor.get_global_rect().get_center(); tap.pressed=pressed
			check(not console.handle_touch(tap),"native editor retains touch event")
		check(console.publication_editor.has_focus(),"touch focuses publication editor")
		console.publication_editor.set_caret_column(message.length())
		var key := InputEventKey.new(); key.pressed=true; key.keycode=KEY_A; key.unicode=97; root.push_input(key,true)
		await process_frame
		check(console.publication_editor.text.ends_with("a"),"native keyboard input accepted")
		message="Una foto, una ruta y https://ghostline.cyber. Texto literal."
		write_editor(console.publication_editor,message)
		var before := CanonicalJson.checksum(life.to_dict())
		shell._saves._failure_stage_once="before_temporary_write"
		await click(console,"submit_publication",true,true)
		check(CanonicalJson.checksum(life.to_dict())==before,"failed publication leaves world unchanged")
		check(console.route=="compose" and console.publication_editor.text==message,"save failure preserves draft")
		check(console.targets.has("retry"),"publication has safe retry")
		check(not console.publication_editor.editable and console.targets.has("dismiss"),"retry keeps original intent; editing is an explicit exit")
		var operation_id: String=console.publication_draft.id
		check(not operation_id.is_empty(),"publication has stable identity before save")
		await capture("save_failure_"+str(dimensions.x))
		shell._saves._failure_stage_once=""; await click(console,"retry",true,true)
		check(console.route=="post" and console.subject==operation_id,"saved post opens its conversation")
		check(life.social.posts.filter(func(post): return bool(post.get("player_post",false))).size()==1,"double tap and retry produce one post")
		var post: Dictionary=life.social.posts[0]
		check(post.text==message and post.photo_id=="06_coffee" and int(post.likes_received)==0,"saved photo/text and no instant likes")
		check(console.find_children("*","Label",true,false).any(func(label): return label.text==message),"literal URL preserved in rendered text")
		await create_timer(0.3).timeout; await capture("published_"+str(dimensions.x))
		check(is_instance_valid(console.comment_editor) and console.targets.submit_comment.disabled,"free comment editor replaces canned choices")
		write_editor(console.comment_editor,"Lo bueno del café: no me pide actualizar.")
		await click(console,"submit_comment",true,true)
		check(Array(life.social.post_replies.get(operation_id,[])).size()==1,"real comment saved exactly once")
		console.page_scroll.scroll_vertical=540; await capture("own_conversation_"+str(dimensions.x))
		check(life.economy.credits==20000,"social publishing does not spend currency")
		var loaded: Dictionary=shell._saves.load_life(life.life_id)
		check(loaded.get("ok",false) and loaded.life.social.posts[0].text==message and Array(loaded.life.social.post_replies[operation_id]).size()==1,"post and comment survive reload")
		var presence=load("res://living_city/social_presence.gd").new()
		life.total_minutes+=1440; presence.process_until(life,life.total_minutes)
		check(shell._save_life_snapshot(),"reception saved with world time")
		console.open_url("myprofile"); console.refresh(shell._internet_snapshot())
		check(console.snapshot.own_profile.followers==1 and console.snapshot.own_profile.reactions==1,"one-day gradual reception reaches own profile")
		await create_timer(0.3).timeout; await capture("own_growing_"+str(dimensions.x))
		console.open_url("post","culture_0"); await process_frame
		check(console.snapshot.posts.filter(func(row): return row.id=="culture_0")[0].conversation.size()==2,"NPC replies are authored per post")
		bounds(console); await capture("npc_conversation_"+str(dimensions.x))
		var reduced: Dictionary=console.palette.duplicate(true); reduced["reduced_motion"]=true
		console.setup(shell._internet_snapshot(),reduced); console.open_url("compose"); await process_frame
		var previous_elapsed: float=console.elapsed; await create_timer(0.3).timeout
		check(is_equal_approx(console.elapsed,previous_elapsed),"reduced motion stops ambient signals")
	bootstrap.queue_free(); await process_frame; await process_frame
	print("Ghostline console: ",checks," checks, ",failures," failures, ",captures," captures")
	quit(0 if failures==0 else 1)
