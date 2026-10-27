extends "res://tests/run_internet_sites.gd"

func _run() -> void:
	root.size=Vector2i(720,1280); root.content_scale_size=Vector2i(720,1280)
	var bootstrap: Node=load("res://core/bootstrap/bootstrap.tscn").instantiate(); root.add_child(bootstrap)
	for _i in range(20): await process_frame
	var shell=bootstrap.get_node("CyberCityPhase0")
	for dimensions: Vector2i in [Vector2i(720,1280),Vector2i(540,960)]:
		root.size=dimensions
		var life := LifeState.create_new(2099)
		shell._news.initialize(life,life.total_minutes); shell._world_director.initialize(life); shell._markets.initialize(life)
		check(shell._saves.create_life(life).get("ok",false),"isolated fixture")
		shell._bind_life_session(life); shell._internet_context.clear(); shell._show_internet("ghostline")
		await create_timer(0.4).timeout
		var console=shell._nexus_console
		var editor: TextEdit=console.publication_editor
		check(not console.body.is_ancestor_of(editor),"composer remains outside the scrolling feed")
		check(console.targets.submit_publication.disabled,"blank quick post cannot publish")
		for pressed: bool in [true,false]:
			var touch := InputEventScreenTouch.new(); touch.position=editor.get_global_rect().get_center(); touch.pressed=pressed
			console.handle_touch(touch); root.push_input(touch,true); await process_frame
		check(editor.has_focus(),"fixed editor receives native touch focus")
		editor.text="Publicación desde la bandeja inferior"; editor.text_changed.emit()
		check(not console.targets.submit_publication.disabled,"valid quick draft enables send")
		var before := CanonicalJson.checksum(life.to_dict())
		shell._saves._failure_stage_once="before_temporary_write"
		await click(console,"submit_publication",true,true)
		check(CanonicalJson.checksum(life.to_dict())==before,"quick publish save failure does not alter life")
		check(console.route=="ghostline" and console.targets.has("retry") and console.targets.has("dismiss"),"quick publish failure offers retry and edit without leaving the feed")
		check(console.find_children("*","Label",true,false).any(func(label): return label.text=="EDITAR"),"failure has an explicit edit exit")
		var operation: String=console.publication_draft.id
		shell._saves._failure_stage_once=""
		await click(console,"retry",true,true)
		check(console.route=="post" and console.subject==operation,"quick retry opens the saved post")
		check(life.social.posts.filter(func(post): return post.post_id==operation).size()==1,"double tap and retry deliver exactly one quick publication")
		check(life.social.posts[0].text=="Publicación desde la bandeja inferior" and int(life.social.posts[0].likes_received)==0,"quick publication preserves literal draft and has no instant rewards")
		console.open_url("ghostline"); console.refresh(shell._internet_snapshot()); await process_frame
		var cards: Array=[]
		for node: Control in console.panel_nodes:
			if node.has_meta("social_post"): cards.append(str(node.get_meta("social_post")))
		check(cards[0]==operation,"player publication takes precedence over curated recommendations")
		var id := "culture_0"
		await click(console,"social:social_like:"+id+":on",true)
		check(bool(life.social.likes.get(id,false)),"native heart action saves a real reaction")
		await click(console,"social:social_save:"+id+":on",true)
		check(bool(life.social.saved_posts.get(id,false)),"native bookmark action saves the post")
		await click(console,"social_filter:saved",true)
		check(console.panel_nodes.filter(func(node): return node.has_meta("social_post")).size()==1,"saved filter is not padded with unsaved photo recommendations")
		bounds(console)
	bootstrap.queue_free(); await process_frame; await process_frame
	print("Ghostline reference: ",checks," checks, ",failures," failures")
	quit(0 if failures==0 else 1)
