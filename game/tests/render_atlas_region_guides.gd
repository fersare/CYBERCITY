extends SceneTree

const AtlasView = preload("res://ui/map_atlas_view.gd")
const ArtRegistry = preload("res://ui/visual_asset_registry.gd")


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var output := OS.get_environment("CYBERCITY_CAPTURE_ROOT").replace("\\","/")
	if output.is_empty() or root.get_texture()==null:
		quit(2)
		return
	DirAccess.make_dir_recursive_absolute(output)
	root.size=Vector2i(1254,1254)
	root.content_scale_size=Vector2i(1254,1254)
	var texture := ArtRegistry.load_art("map_atlas_v6","global")
	if texture==null:
		quit(1)
		return
	var view := AtlasView.new()
	view.size=Vector2(1254,1254)
	root.add_child(view)
	var regions := {
		"street":Rect2(0.5,0,0.5,0.5),
		"industrial":Rect2(0,0.5,0.5,0.5),
		"port":Rect2(0.5,0.5,0.5,0.5),
	}
	for key: String in regions:
		view.configure(texture,regions[key])
		await process_frame
		await RenderingServer.frame_post_draw
		var error := root.get_texture().get_image().save_png(output+"/guide_"+key+".png")
		if error != OK:
			quit(1)
			return
		print("REFERENCE GUIDE ",key)
	view.queue_free()
	await process_frame
	quit(0)
