extends SceneTree

var checks := 0
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, message: String) -> void:
	checks+=1
	if not ok: failures+=1; printerr("FAIL "+message)

func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://address_review"))
	root.content_scale_size=Vector2i(720,1280)
	var bootstrap: Node=load("res://core/bootstrap/bootstrap.tscn").instantiate(); root.add_child(bootstrap)
	for i in range(20): await process_frame
	var shell=bootstrap.get_node("CyberCityPhase0")
	var life := LifeState.create_new(2099)
	check(shell._saves.create_life(life).get("ok",false),"isolated life")
	shell._bind_life_session(life); shell._news.initialize(life,life.total_minutes)
	shell._show_internet("home"); await create_timer(0.3).timeout
	var console=shell._nexus_console
	var pages := [["home",""],["index",""],["ghostline",""],["habgrid",""],["motornet",""],["exchange",""],["darknet",""],["messages",""],["favorites",""],["compare",""],["property","prop_cheap_room"],["residence","prop_apartment"],["storage","prop_cheap_room"],["vehicle","veh_kestrel_s1"],["forum","prop_cheap_room"],["message","prop_cheap_room"],["story","walls"],["exchange","vendor_neon_market"]]
	for dimensions: Vector2i in [Vector2i(720,1280),Vector2i(540,960)]:
		root.size=dimensions
		for page: Array in pages:
			console.open_url(str(page[0]),str(page[1])); await process_frame
			var labels: Array=console.find_children("BrowserAddress","Label",true,false)
			check(labels.size()==1,"one address per page "+str(page[0]))
			if labels.is_empty(): continue
			var label: Label=labels[0]
			check(label.text.begins_with("https://") and label.text.contains(".cyber/"),"fictional full protocol and domain "+str(page[0]))
			check(label.text==console.address_url(),"address matches actual view")
			check(label.autowrap_mode==TextServer.AUTOWRAP_OFF and label.text_overrun_behavior==TextServer.OVERRUN_TRIM_ELLIPSIS,"single line with overflow treatment")
			check(label.get_rect().end.x<=label.get_parent().size.x and label.get_rect().end.y<=label.get_parent().size.y,"address stays inside bar")
			check(not label.text.contains("prop_") and not label.text.contains("veh_") and not label.text.contains("?id="),"human paths not production ids")
		console.open_url("property","prop_cheap_room"); await process_frame
		check(console.address_url()=="https://habgrid.cyber/viviendas/habitacion-capsula","housing slug preserves identity and normalizes accents")
		var home_address: String=console.address_url()
		console.open_url("vehicle","veh_kestrel_s1"); await process_frame
		check(console.address_url()=="https://motornet.cyber/vehiculos/kestrel-s1","car has own site and path")
		console.handle_back(); await process_frame
		check(console.address_url()==home_address,"back restores page address")
		console._activate("history_forward"); await create_timer(0.3).timeout
		check(console.route=="vehicle" and console.address_url().contains("motornet.cyber"),"forward restores address")
		console.open_url("search","","clínica & turno / #?"+" búsqueda".repeat(15)); await process_frame
		check(console.address_url().contains("?q=") and not console.address_url().contains(" & "),"search query encoded safely")
		for destination: String in ["habgrid","motornet","story","search"]:
			console.open_url(destination,"walls" if destination=="story" else "","búsqueda larga".repeat(15) if destination=="search" else "")
			await process_frame; await RenderingServer.frame_post_draw
			check(root.get_texture().get_image().save_png(ProjectSettings.globalize_path("user://address_review/"+destination+"_"+str(dimensions.x)+".png"))==OK,"capture "+destination)
		console.open_url("property","missing-definition"); await process_frame
		check(console.address_url().ends_with("/no-disponible"),"invalid destination never exposes internal id")
	bootstrap.queue_free(); await process_frame; await process_frame
	print("INTERNET ADDRESSES: %d checks, %d failures" % [checks,failures])
	quit(1 if failures>0 else 0)
