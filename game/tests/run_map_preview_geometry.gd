extends SceneTree

const NexusConsole = preload("res://ui/nexus_console.gd")
const AtlasView = preload("res://ui/map_atlas_view.gd")
const ArtRegistry = preload("res://ui/visual_asset_registry.gd")
var checks := 0
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(value: bool, message: String) -> void:
	checks += 1
	if not value:
		failures += 1
		printerr("FAIL ", message)


func _run() -> void:
	var bounds := Rect2(42, 317, 376, 345)
	for source_size: Vector2 in [Vector2(1254,1254), Vector2(941,1672), Vector2(1920,1080), Vector2(1,1)]:
		var fitted := NexusConsole.fit_map_rect(source_size, bounds)
		_check(fitted.get_center().is_equal_approx(bounds.get_center()), "centered atlas")
		_check(is_equal_approx(fitted.size.x/source_size.x, fitted.size.y/source_size.y), "uniform scale")
		_check(bounds.encloses(fitted), "entire atlas contained")
		_check(NexusConsole.project_map_anchor(Vector2.ZERO,fitted).is_equal_approx(fitted.position), "northwest stays northwest")
		_check(NexusConsole.project_map_anchor(Vector2.ONE,fitted).is_equal_approx(fitted.end), "southeast stays southeast")
		_check(NexusConsole.project_map_anchor(Vector2(0.5,0.5),fitted).is_equal_approx(fitted.get_center()), "center matches")
		var west := NexusConsole.project_map_anchor(Vector2(0.28,0.32),fitted)
		var east := NexusConsole.project_map_anchor(Vector2(0.72,0.32),fitted)
		_check(is_equal_approx(west.y,east.y) and west.x<east.x, "no decorative rotation")
	_check(NexusConsole.fit_map_rect(Vector2.ZERO,bounds).size==Vector2.ZERO, "invalid source has no area")
	var camera := AtlasView.new()
	root.add_child(camera)
	var camera_texture := GradientTexture2D.new()
	camera_texture.width=1254
	camera_texture.height=1254
	for viewport: Vector2 in [Vector2(720,720),Vector2(540,500),Vector2(720,400)]:
		camera.size=viewport
		for area: Rect2 in [Rect2(0,0,1,1),Rect2(0,0,0.5,0.5),Rect2(0.5,0,0.5,0.5),Rect2(0,0.5,0.5,0.5),Rect2(0.5,0.5,0.5,0.5)]:
			_check(camera.configure(camera_texture,area), "valid camera bounds")
			var fitted := camera.map_rect()
			_check(Rect2(Vector2.ZERO,viewport).encloses(fitted), "sector camera contained")
			_check(is_equal_approx(fitted.size.x,fitted.size.y), "square region never stretched")
			for coordinate: Vector2 in [area.position,area.end,area.get_center()]:
				_check(camera.screen_to_global(camera.global_to_screen(coordinate)).is_equal_approx(coordinate), "global/sector round trip")
			_check(camera.global_to_screen(area.get_center()).is_equal_approx(fitted.get_center()), "camera region center")
			_check(camera.contains_screen_point(fitted.get_center()), "map point detected")
			if fitted.position.y>0:
				_check(not camera.contains_screen_point(Vector2(1,0)), "letterbox doesn't count as geography")
			_check(camera.configure(camera_texture,area,area), "standalone sector texture bounds")
			_check(camera.source_rect().is_equal_approx(Rect2(Vector2.ZERO,camera_texture.get_size())), "sector image uses full texture, not another quarter")
			_check(camera.map_rect().is_equal_approx(fitted), "master zoom and independent sector share world projection")
	var previous_region := camera.region
	_check(not camera.configure(camera_texture,Rect2(-0.1,0,0.5,0.5)), "negative region rejected")
	_check(not camera.configure(camera_texture,Rect2(0,0,0,1)), "empty region rejected")
	_check(camera.region==previous_region, "invalid camera setup preserves prior region")
	_check(camera.mouse_filter==Control.MOUSE_FILTER_IGNORE, "camera never captures input")
	for id: String in ["global","sector_corporate","sector_street","sector_industrial","sector_port"]:
		_check(ArtRegistry.exists("map_atlas_v6",id), "versioned map asset exists: "+id)
		var imported := ArtRegistry.load_art("map_atlas_v6",id)
		_check(imported!=null, "map imported as texture: "+id)
		var image: Image = imported.get_image() if imported!=null else null
		_check(image!=null and not image.is_empty() and image.get_width()==1254 and image.get_height()==1254, "map raster decodes: "+id)
	_check(ArtRegistry.path_for("map_atlas_v6","../city_master_candidate").is_empty(), "rejected and arbitrary maps cannot resolve")
	camera.queue_free()
	await process_frame
	for viewport_size: Vector2i in [Vector2i(720,1280), Vector2i(540,960)]:
		root.size = viewport_size
		root.content_scale_size = Vector2i(720,1280)
		var console := NexusConsole.new()
		var texture := GradientTexture2D.new()
		texture.width = 1254
		texture.height = 1254
		var nodes: Array = [
			{"anchor":Vector2(0.28,0.32),"label":"Corporativo"},
			{"anchor":Vector2(0.72,0.32),"label":"Calle","current":true},
			{"anchor":Vector2(0.28,0.70),"label":"Industrial"},
			{"anchor":Vector2(0.72,0.70),"label":"Puerto"},
		]
		console.setup({"map":texture,"map_nodes":nodes},{"reduced_motion":true})
		root.add_child(console)
		await process_frame
		var image := console.canvas.get_node("CityAtlasPreview") as TextureRect
		_check(is_zero_approx(image.rotation), "rendered atlas north up")
		_check(image.position.is_equal_approx(console.map_image_rect.position) and image.size.is_equal_approx(console.map_image_rect.size), "render uses fitted rectangle: %s vs %s" % [Rect2(image.position,image.size),console.map_image_rect])
		_check(image.mouse_filter==Control.MOUSE_FILTER_IGNORE, "decorative map doesn't capture input")
		_check(console.map_points.size()==nodes.size(), "all real sector anchors rendered")
		for i in range(nodes.size()):
			_check(console.map_points[i].is_equal_approx(NexusConsole.project_map_anchor(nodes[i].anchor,console.map_image_rect)), "pin and raster share transform")
		_check(console.current_sector_point==console.map_points[1], "current sector retained")
		_check(console.targets.has("map"), "whole city plate remains navigable")
		console.queue_free()
		await process_frame
	print("MAP PREVIEW: ", checks, " checks, ", failures, " failures")
	quit(1 if failures else 0)
