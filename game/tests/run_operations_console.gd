extends SceneTree

var checks := 0
var failures := 0
var captures := 0
const ID := "mission_missing_courier"

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, message: String) -> void:
	checks+=1
	if not ok: failures+=1; printerr("FAIL "+message)

func capture(name_value: String) -> void:
	if DisplayServer.get_name()=="headless": return
	var image := root.get_texture().get_image()
	var path := ProjectSettings.globalize_path("user://operations_review/"+name_value+".png")
	if image!=null: check(image.save_png(path)==OK,"capture "+name_value); captures+=1

func click(console: Control, id: String, double_click := false) -> void:
	check(console.targets.has(id),"control exists "+id)
	if not console.targets.has(id): return
	var button: Button=console.targets[id]
	if console.get_script()==load("res://ui/operations_console.gd") and console.page_scroll!=null and console.body.is_ancestor_of(button):
		var point := button.get_global_rect().get_center()
		var clip: Rect2=console.page_scroll.get_global_rect()
		if not clip.has_point(point):
			console.page_scroll.scroll_vertical+=int((point.y-clip.get_center().y)/console.canvas.scale.y)
			await process_frame
	for repeat in range(2 if double_click else 1):
		for pressed: bool in [true,false]:
			var event := InputEventMouseButton.new()
			event.position=button.get_global_rect().get_center(); event.button_index=MOUSE_BUTTON_LEFT; event.pressed=pressed
			root.push_input(event,true)
	await create_timer(0.3).timeout

func validate_bounds(console: Control) -> void:
	var bounded := true
	for child in console.find_children("*","Label",true,false):
		var parent: Control=child.get_parent()
		if parent in [console.canvas,console.body]: continue
		if child.position.x+child.size.x>parent.size.x+1 or child.position.y+child.size.y>parent.size.y+1:
			bounded=false
			printerr("OVERFLOW ",child.text," rect=",child.get_rect()," parent=",parent.size)
	check(bounded,"native labels remain inside their panel or control")

func touch(console: Control, id: String) -> void:
	var button: Button=console.targets[id]
	for pressed: bool in [true,false]:
		var event := InputEventScreenTouch.new()
		event.index=0; event.position=button.get_global_rect().get_center(); event.pressed=pressed
		root.push_input(event,true)
	await create_timer(0.3).timeout

func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://operations_review"))
	var bootstrap: Node=load("res://core/bootstrap/bootstrap.tscn").instantiate()
	root.add_child(bootstrap)
	for i in range(20): await process_frame
	var shell=bootstrap.get_node("CyberCityPhase0")
	var fresh := LifeState.create_new(2099)
	check(shell._saves.create_life(fresh).get("ok",false),"isolated test life")
	shell._bind_life_session(fresh)
	shell._news.initialize(fresh,fresh.total_minutes)
	shell._show_internet("index")
	shell._show_news_article("news_"+ID)
	check(not shell._missions.state_for(shell._life,ID).is_empty(),"reading article unlocks its investigation")
	shell._life.player.world.travel["current_location"]="loc_corporate_plaza"
	shell._save_life_snapshot()
	var fixture: Dictionary=shell._life.to_dict()
	for dimensions: Vector2i in [Vector2i(720,1280),Vector2i(540,960)]:
		root.size=dimensions; root.content_scale_size=Vector2i(720,1280)
		shell._bind_life_session(LifeState.from_dict(fixture,shell._life.life_id,shell._life.revision))
		shell._save_life_snapshot()
		shell._show_hub()
		await create_timer(0.3).timeout
		await click(shell._nexus_console,"missions")
		await create_timer(0.7).timeout
		check(shell._current_view==&"missions","Nexus opens native Operations")
		shell._show_missions(ID)
		await create_timer(0.3).timeout
		var console=shell._nexus_console
		check(console.get_script()==load("res://ui/operations_console.gd"),"new component, not legacy cards")
		capture("summary_"+str(dimensions.x))
		validate_bounds(console)
		await click(console,"page:dossier")
		capture("dossier_"+str(dimensions.x))
		await click(shell._nexus_console,"page:summary")
		await click(shell._nexus_console,"do:start",true)
		check(shell._life.missions.states[ID].status=="active","start persists")
		check(not shell._operation_error,"double click does not replay start")
		await click(shell._nexus_console,"do:untrack")
		check(shell._life.missions.tracked_id=="" and shell._life.missions.states[ID].status=="active","untrack preserves progress")
		await click(shell._nexus_console,"do:track")
		check(shell._life.missions.tracked_id==ID,"tracking restored")
		await click(shell._nexus_console,"page:investigation")
		check(shell._nexus_console.targets["do:probe:lead_a"].disabled,"remote investigation is visibly unavailable")
		check(Dictionary(shell._life.missions.states[ID].get("evidence",{})).is_empty(),"opening investigation remotely cannot collect evidence")
		await click(shell._nexus_console,"page:summary")
		var selected: String = shell._nexus_console.selected_id
		await click(shell._nexus_console,"route")
		check(shell._current_view==&"map" and shell._map_selected=="loc_neon_market","route preserves destination")
		check(shell._map_zoom=="sector_street","route opens correct sector")
		capture("route_"+str(dimensions.x))
		shell._go_back()
		await create_timer(0.35).timeout
		check(shell._nexus_console.selected_id==selected,"return preserves mission")
		var arrival: Dictionary=shell._travel.travel(shell._life,"loc_neon_market","walk",shell._random.stream("travel"),LifeState.create_id(),"none")
		check(arrival.get("ok",false),"real walking journey "+str(arrival))
		check(shell._travel.current_location(shell._life)=="loc_neon_market","real arrival saved")
		shell._finish_transport_transition()
		await create_timer(0.3).timeout
		check(shell._current_view==&"missions" and shell._nexus_console.page=="investigation","arrival offers current investigation")
		await click(shell._nexus_console,"page:investigation")
		capture("investigate_"+str(dimensions.x))
		var minutes_before: int=shell._life.total_minutes
		await click(shell._nexus_console,"do:probe:lead_a",true)
		check(Dictionary(shell._life.missions.states[ID].get("evidence",{})).has("lead_a"),"specific evidence acquired")
		check(shell._life.total_minutes==minutes_before+10,"double click consumes ten minutes only once")
		await click(shell._nexus_console,"do:probe:lead_b")
		capture("complication_"+str(dimensions.x))
		await click(shell._nexus_console,"do:optional")
		await click(shell._nexus_console,"do:complication:shield")
		capture("resolution_"+str(dimensions.x))
		check(shell._nexus_console._heat_change(shell._nexus_console._mission(),shell._missions.definition(ID).outcomes[1])==0,"preview cannot reduce Heat below zero")
		await click(shell._nexus_console,"confirm:resolve:protected")
		capture("confirm_"+str(dimensions.x))
		await click(shell._nexus_console,"cancel_confirm")
		check(shell._life.missions.states[ID].status=="active","cancel does not resolve")
		await click(shell._nexus_console,"confirm:resolve:protected")
		var escape := InputEventKey.new(); escape.keycode=KEY_ESCAPE; escape.pressed=true
		root.push_input(escape,true); await create_timer(0.3).timeout
		check(shell._nexus_console.confirm_action.is_empty() and shell._life.missions.states[ID].status=="active","Escape cancels confirmation without a reward")
		await click(shell._nexus_console,"confirm:resolve:protected")
		shell._saves.inject_failure_once("after_backup_rotation")
		var credits_before: int = shell._economy.credits(shell._life)
		await click(shell._nexus_console,"commit")
		check(shell._operation_error and shell._life.missions.states[ID].status=="active","save failure retains stage")
		check(shell._economy.credits(shell._life)==credits_before,"save failure delivers nothing")
		capture("error_"+str(dimensions.x))
		var cipher_before: int=shell._recruitment.state().cipher
		if dimensions.x==720: shell._recruitment._account.fail_next_save=true
		await click(shell._nexus_console,"retry")
		check(shell._life.missions.states[ID].status=="completed","retry resolves once")
		check(shell._economy.credits(shell._life)==credits_before+3000,"base plus optional reward")
		check(shell._nexus_console.filter_id=="archive","completion archived")
		if dimensions.x==720:
			check(shell._operation_error and shell._operation_retry.action=="cipher","account failure retains a Cipher-only retry")
			check(int(shell._recruitment.state().cipher)==cipher_before,"account failure does not claim unpaid Cipher")
			capture("cipher_pending_"+str(dimensions.x))
			await click(shell._nexus_console,"retry")
			check(not shell._operation_error and int(shell._recruitment.state().cipher)==cipher_before+100,"Cipher retry recovers without closing mission twice")
			check(shell._economy.credits(shell._life)==credits_before+3000,"Cipher retry does not duplicate Credits")
		capture("complete_"+str(dimensions.x))
		var closed_console=shell._nexus_console
		closed_console.page_scroll.scroll_vertical=10000
		await process_frame
		validate_bounds(closed_console)
		capture("dossier_bottom_"+str(dimensions.x))
		var balance := int(shell._recruitment.state().cipher)
		shell._cipher_economy.reconcile(shell._life)
		check(int(shell._recruitment.state().cipher)==balance,"Cipher one time")
		await click(shell._nexus_console,"filter:available")
		capture("empty_"+str(dimensions.x))
		check(shell._nexus_console._rows().is_empty(),"completed case absent from available")
		check(str(shell._nexus_console.snapshot.get("message",""))=="","changing filter clears an unrelated success message")
		for definition: Dictionary in MissionCatalog.build().slice(1,9): shell._missions.unlock(shell._life,str(definition.mission_id),shell._clock.total_minutes)
		shell._save_life_snapshot(); shell._nexus_console.refresh(shell._operations_snapshot())
		await create_timer(0.25).timeout
		capture("list_"+str(dimensions.x))
		check(str(shell._nexus_console.snapshot.get("message",""))=="","refresh cannot restore feedback for another case")
		await click(shell._nexus_console,"select:mission_archive_blackout")
		check(shell._nexus_console.selected_id=="mission_archive_blackout","list row opens exact case")
		var archive_destination: String=shell._missions.definition("mission_archive_blackout").location_id
		await click(shell._nexus_console,"route")
		check(shell._current_view==&"map" and shell._map_selected==archive_destination,"available case locates its exact destination")
		check(shell._travel.discovered(shell._life).has(archive_destination),"mission route persists hidden location discovery")
		shell._open_deep_link("nexus://operations/mission?id="+ID)
		await create_timer(0.3).timeout
		check(shell._nexus_console.selected_id==ID,"deep link exact mission")
		await touch(shell._nexus_console,"page:dossier")
		check(shell._nexus_console.page=="dossier","emulated touch selects dossier")
		await touch(shell._nexus_console,"filter:available")
		check(shell._nexus_console.listing,"emulated touch opens list")
		var scroll_before: int=shell._nexus_console.page_scroll.scroll_vertical
		var touch_start: Vector2=shell._nexus_console.page_scroll.get_global_rect().get_center()
		var begin := InputEventScreenTouch.new(); begin.position=touch_start; begin.pressed=true; root.push_input(begin,true)
		var drag := InputEventScreenDrag.new(); drag.position=touch_start-Vector2(0,160); drag.relative=Vector2(0,-160); root.push_input(drag,true)
		var end := InputEventScreenTouch.new(); end.position=drag.position; end.pressed=false; root.push_input(end,true)
		await create_timer(0.3).timeout
		check(shell._nexus_console.page_scroll.scroll_vertical>scroll_before,"touch drag scrolls without opening a case")
		shell._open_deep_link("nexus://operations/mission?id="+ID)
		await create_timer(0.3).timeout
		var button: Button=shell._nexus_console.targets["page:dossier"]
		button.grab_focus()
		for pressed: bool in [true,false]:
			var key := InputEventKey.new(); key.keycode=KEY_ENTER; key.pressed=pressed; root.push_input(key,true)
		await create_timer(0.3).timeout
		check(shell._nexus_console.page=="dossier","keyboard focus activates dossier")
		shell._theme_palette.reduced_motion=true; shell._show_missions(ID)
		await create_timer(0.3).timeout
		var reduced=shell._nexus_console
		var elapsed_before: float=reduced.elapsed
		await create_timer(0.3).timeout
		check(reduced.elapsed==elapsed_before,"reduced motion stops atmosphere")
		capture("reduced_"+str(dimensions.x))
		shell._theme_palette.reduced_motion=false
		shell._show_hub(); await create_timer(0.3).timeout
		capture("nexus_after_"+str(dimensions.x))
	print("OPERATIONS UI: checks=",checks," captures=",captures," failures=",failures," path=",ProjectSettings.globalize_path("user://operations_review"))
	call_deferred("quit",1 if failures else 0)
