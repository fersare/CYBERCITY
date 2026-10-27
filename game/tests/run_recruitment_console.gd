extends SceneTree
var failures := 0
func _initialize() -> void: call_deferred("_run")
func check(ok: bool, title: String) -> void:
	if not ok: failures+=1; print("FAIL "+title)
func _run() -> void:
	var bootstrap: Node = load("res://core/bootstrap/bootstrap.tscn").instantiate()
	root.add_child(bootstrap)
	for i in range(20): await process_frame
	var shell = bootstrap.get_node("CyberCityPhase0")
	shell._recruitment._account.grant_cipher(10000,"console-tests")
	var output := "user://recruitment_review"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output))
	for dimensions in [Vector2i(720,1280),Vector2i(540,960)]:
		root.size=dimensions
		root.content_scale_size=Vector2i(720,1280)
		shell._show_recruitment()
		var console = shell._nexus_console
		var before_roster: Dictionary = shell._recruitment.state().roster
		var crew_before: Dictionary = shell._life.crew.duplicate(true)
		console.open({"view":"character","id":"crew_iris_vale"})
		check(CanonicalJson.stringify(crew_before)==CanonicalJson.stringify(shell._life.crew),"reading dossier does not assign crew")
		console.open()
		for member: Dictionary in shell._living_data.all("characters"):
			console.open({"view":"character","id":member.character_id})
			check(console.page_body.get_child_count()>8,"dossier for "+str(member.name))
		console.open()
		for banner: Dictionary in shell._living_data.all("banners"):
			check(VisualAssetRegistry.exists("recruitment_background",str(banner.background_id)),"banner background contract")
			check(VisualAssetRegistry.exists("recruitment_figure",str(banner.figure_id)),"banner figure contract")
			console._activate("banner:"+str(banner.banner_id))
			check(console.snapshot.selected_banner==banner.banner_id,"banner selection")
			await create_timer(0.3).timeout
			for child in console.canvas.get_children():
				if child is Label and child.text==banner.description:
					check(child.get_line_count()<=child.max_lines_visible,"complete banner description "+str(banner.banner_id))
			root.get_texture().get_image().save_png(ProjectSettings.globalize_path(output+"/"+str(banner.banner_id)+"_"+str(dimensions.x)+".png"))
		for view in ["details","collection","character","cipher","history"]:
			console.open({"view":view,"id":"crew_iris_vale"})
			await create_timer(0.2).timeout
			root.get_texture().get_image().save_png(ProjectSettings.globalize_path(output+"/"+view+"_"+str(dimensions.x)+".png"))
		console.open()
		console._activate("pull:10")
		check(console.view=="sequence","roll saved before sequence")
		var charged_balance: int=shell._recruitment.state().cipher
		console._activate("pull:10")
		check(shell._recruitment.state().cipher==charged_balance,"double click cannot start another roll")
		await create_timer(0.4).timeout
		root.get_texture().get_image().save_png(ProjectSettings.globalize_path(output+"/sequence_"+str(dimensions.x)+".png"))
		console._activate("skip")
		check(console.view=="results" and console.batch.size()==10,"skip reveals ten saved results")
		await create_timer(0.2).timeout
		root.get_texture().get_image().save_png(ProjectSettings.globalize_path(output+"/results_"+str(dimensions.x)+".png"))
		console._activate("result:0")
		await create_timer(0.2).timeout
		root.get_texture().get_image().save_png(ProjectSettings.globalize_path(output+"/reveal_"+str(dimensions.x)+".png"))
		console._activate("back")
		check(console.view=="results","reward back returns summary")
		console._activate("back")
		check(console.view=="banner","back always visible")
		console.open({"view":"history"})
		await create_timer(0.2).timeout
		root.get_texture().get_image().save_png(ProjectSettings.globalize_path(output+"/history_populated_"+str(dimensions.x)+".png"))
		console.open()
		console._activate("trial")
		check(console.view=="trial" and console.trial!=null,"real trial mounted")
		await create_timer(0.2).timeout
		root.get_texture().get_image().save_png(ProjectSettings.globalize_path(output+"/trial_"+str(dimensions.x)+".png"))
		console._activate("back")
		console.previous_views.clear()
		console.open()
		var balance: int = shell._recruitment.state().cipher
		console._activate("pull:1")
		await create_timer(1.0).timeout
		check(console.view=="sequence","normal sequence still running at1s")
		await create_timer(5.2).timeout
		check(console.view=="reveal" and console.batch.size()==1,"first reveal at6s")
		check(int(shell._recruitment.state().cipher)==balance-100,"single cost100")
		console._activate("back")
		console.reduced=true
		console._activate("pull:1")
		await create_timer(0.5).timeout
		check(console.view=="reveal","reduced motion short reveal")
		console._activate("back")
		var archive_count: int = shell._recruitment.state().history.size()
		console._activate("pull:1")
		shell._show_hub()
		shell._show_recruitment()
		console=shell._nexus_console
		check(shell._recruitment.state().history.size()==archive_count+1,"close during sequence keeps one stored roll")
		shell._recruitment._account.update_fields({"cipher":0})
		console.refresh(shell._recruitment_snapshot())
		console._activate("pull:10")
		check(console.view=="banner" and not console.busy and console.message=="Cipher insuficiente.","insufficient funds remain navigable")
		shell._recruitment._account.grant_cipher(10000,"test-funds-"+str(dimensions.x))
		console.refresh(shell._recruitment_snapshot())
		var click: Button = console.targets["banner:banner_corporate"]
		var point := click.get_global_rect().get_center()
		for pressed in [true,false]:
			var mouse := InputEventMouseButton.new()
			mouse.position=point
			mouse.button_index=MOUSE_BUTTON_LEFT
			mouse.pressed=pressed
			root.push_input(mouse,true)
		await process_frame
		check(console.snapshot.selected_banner=="banner_corporate","real mouse selection")
		check(console.targets.back.get_global_rect().end.y<=root.get_visible_rect().size.y,"fixed back inside viewport")
		var touch_point: Vector2=console.targets["banner:banner_faction"].get_global_rect().get_center()
		for pressed in [true,false]:
			var touch := InputEventScreenTouch.new()
			touch.position=touch_point
			touch.pressed=pressed
			root.push_input(touch,true)
		await process_frame
		check(console.snapshot.selected_banner=="banner_faction","screen touch selects banner")
		console._activate("banner:banner_corporate")
		shell._recruitment._account.commit_recruitment("crew-fixture-"+str(dimensions.x),100,[{"type":"character","character_id":"crew_iris_vale","definition_id":"crew_iris_vale","rarity":5}],0,false,55)
		console.refresh(shell._recruitment_snapshot())
		console.open({"view":"character","id":"crew_iris_vale"})
		console._activate("crew:crew_iris_vale")
		check(shell._crew.active(shell._life).has("crew_iris_vale"),"explicit crew assignment")
		console._activate("crew:crew_iris_vale")
		check(not shell._crew.active(shell._life).has("crew_iris_vale"),"explicit crew removal")
		shell._saves.inject_failure_once("before_temporary_write")
		console._activate("crew:crew_iris_vale")
		check(not shell._crew.active(shell._life).has("crew_iris_vale"),"crew save rollback")
		console.open()
		console.batch=[{"type":"credits","definition_id":"credits","quantity":200,"rarity":2,"reward_id":"display-currency"}]
		console.reward_index=0
		console.view="reveal"
		console._rebuild()
		console._activate("reward_detail")
		check(console.view=="currency_reward","Credits details are functional")
		console._activate("back")
		check(console.view=="reveal","Credits details return")
		for featured: Dictionary in shell._living_data.all("banners"):
			console.batch=[{"type":"character","definition_id":featured.featured[0],"quantity":1,"rarity":5,"reward_id":"display-"+str(featured.banner_id)}]
			console.reward_index=0
			console.view="reveal"
			console._rebuild()
			await create_timer(0.3).timeout
			root.get_texture().get_image().save_png(ProjectSettings.globalize_path(output+"/reveal_"+str(featured.banner_id)+"_"+str(dimensions.x)+".png"))
		console.open({"view":"character","id":"crew_iris_vale"})
		await create_timer(0.1).timeout
		console.page_scroll.scroll_vertical=10000
		await create_timer(0.2).timeout
		check(console.page_scroll.scroll_vertical>0,"dossier lower controls reachable")
		root.get_texture().get_image().save_png(ProjectSettings.globalize_path(output+"/character_bottom_"+str(dimensions.x)+".png"))
		console.open({"view":"cipher"})
		await create_timer(0.1).timeout
		console.page_scroll.scroll_vertical=10000
		await create_timer(0.2).timeout
		check(console.page_scroll.scroll_vertical>0,"Cipher source receipts reachable")
		root.get_texture().get_image().save_png(ProjectSettings.globalize_path(output+"/cipher_bottom_"+str(dimensions.x)+".png"))
		console.open()
		var local_health: Dictionary=shell._life.player.to_dict()
		var trial_balance: int=shell._recruitment.state().cipher
		console._activate("trial:crew_iris_vale")
		for tick in range(5000):
			if tick%45==0: console.trial.command("trial_attack_2" if tick%480==0 else "trial_attack_0")
			console.trial.advance(1.0/60.0)
			if console.trial.simulator.resolved: break
		await create_timer(0.1).timeout
		check(console.trial.simulator.outcome=="victory","trial real victory")
		check(CanonicalJson.stringify(local_health)==CanonicalJson.stringify(shell._life.player.to_dict()),"trial does not consume life resources")
		check(shell._recruitment.state().cipher==trial_balance+(50 if dimensions.x==720 else 0),"trial Cipher delivered once across sessions")
		console.open()
		var reward_id := "pending-ui-"+str(dimensions.x)
		var pending_result: Dictionary=shell._recruitment._account.commit_recruitment(reward_id,100,[{"type":"credits","definition_id":"credits","quantity":100,"rarity":2,"reward_id":reward_id,"life_id":shell._life.life_id}],int(shell._recruitment.state().pity),bool(shell._recruitment.state().guaranteed_target),int(shell._recruitment.state().beginner_count))
		var life_credits: int=shell._life.economy.credits
		shell._saves.inject_failure_once("before_temporary_write")
		check(not shell._recruitment.deliver_pending(shell._life,shell._saves).ok,"UI pending delivery failure")
		console.snapshot=shell._recruitment_snapshot()
		console.show_roll(pending_result,false)
		console._activate("back")
		check(console.targets.has("retry") and not console.targets.has("pull:1"),"pending delivery replaces paid actions")
		var pending_balance: int=shell._recruitment.state().cipher
		console._activate("pull:1")
		check(shell._recruitment.state().cipher==pending_balance,"pending delivery never charges again")
		await create_timer(0.1).timeout
		root.get_texture().get_image().save_png(ProjectSettings.globalize_path(output+"/pending_"+str(dimensions.x)+".png"))
		console._activate("retry")
		check(console.delivery_ok and shell._life.economy.credits==life_credits+100,"UI retry delivers real Credits")
		check(shell._recruitment.state().cipher==pending_balance,"UI retry costs zero")
		console.palette["glitch_intensity"]=0.0
		console.palette["flash_intensity"]=0.0
		console.palette["screen_shake"]=0.0
		console.reduced=true
		console.elapsed=0.0
		console._activate("trial:crew_iris_vale")
		await create_timer(0.2).timeout
		check(console.elapsed==0.0,"reduced motion stops ambient movement")
		console._activate("combat:training_block")
		await create_timer(0.1).timeout
		check(console.trial.simulator.actor("trial_player").state==&"block","block UI acts in actual simulator")
		check(not console.targets["combat:trial_attack_0"].disabled,"blocking does not trap input")
		root.get_texture().get_image().save_png(ProjectSettings.globalize_path(output+"/trial_reduced_"+str(dimensions.x)+".png"))
		console.open()
		shell._show_hub()
		await create_timer(0.2).timeout
		root.get_texture().get_image().save_png(ProjectSettings.globalize_path(output+"/nexus_"+str(dimensions.x)+".png"))
	print("RECRUITMENT_CONSOLE failures=%d OUTPUT=%s" % [failures,ProjectSettings.globalize_path(output)])
	call_deferred("quit",failures)
