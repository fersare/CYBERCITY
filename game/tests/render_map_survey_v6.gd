extends SceneTree

var data: PlayerDataManager
var canvas: Control
var image: Texture2D
var sector_image: Texture2D
var font: Font
var region := Rect2(0,0,1,1)
var show_geometry := true
var rail_line := ""
var raster_paths: Dictionary = {}
var measurement_grid := false

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	data = PlayerDataManager.new()
	if not data.load_all(): printerr(data.errors); quit(1); return
	var candidate := OS.get_environment("CYBERCITY_SURVEY_CANDIDATE").replace("\\","/")
	if not candidate.is_empty():
		var routes: Dictionary=JSON.parse_string(FileAccess.get_file_as_string(candidate+"/map_routes.json"))
		var locations: Dictionary=JSON.parse_string(FileAccess.get_file_as_string(candidate+"/locations.json"))
		data._route_graphs.clear()
		for graph: Dictionary in routes.sectors:data._route_graphs[str(graph.sector_id)]=graph
		data._route_portals=routes.portals
		data._metro_lines=routes.metro_lines
		for sector: Dictionary in locations.sectors:data._sectors[str(sector.sector_id)]=sector
	root.size=Vector2i(1254,1254)
	root.content_scale_size=Vector2i(1254,1254)
	canvas=Control.new()
	canvas.size=Vector2(1254,1254)
	root.add_child(canvas)
	image=load(data.global_map_image())
	font=NexusTheme.font_mono()
	canvas.draw.connect(_draw_survey)
	await process_frame
	await RenderingServer.frame_post_draw
	var output:=OS.get_environment("CYBERCITY_CAPTURE_ROOT").replace("\\","/")
	root.get_texture().get_image().save_png(output+"/survey_network.png")
	for id: String in data.sector_ids():
		var b: Array=data.sector(id).global_bounds
		region=Rect2(float(b[0]),float(b[1]),float(b[2]),float(b[3]))
		canvas.queue_redraw()
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(output+"/survey_"+id+".png")
		show_geometry=false
		canvas.queue_redraw()
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(output+"/source_master_"+id+".png")
		show_geometry=true
		var override_dir:=OS.get_environment("CYBERCITY_SURVEY_ART_OVERRIDE").replace("\\","/")
		var override_path:=override_dir+"/"+id+"_registration_v2.png"
		var overridden:=not override_dir.is_empty() and FileAccess.file_exists(override_path)
		raster_paths[id]=override_path if overridden else str(data.sector(id).image)
		sector_image=ImageTexture.create_from_image(Image.load_from_file(override_path)) if overridden else load(str(data.sector(id).image))
		canvas.queue_redraw()
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(output+"/survey_detail_"+id+".png")
		show_geometry=false
		canvas.queue_redraw()
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(output+"/source_detail_"+id+".png")
		show_geometry=true
		sector_image=null
	var details := {"industrial_mid":Rect2(.24,.58,.16,.17),"port_access":Rect2(.62,.58,.20,.16),"street_north":Rect2(.52,.05,.25,.30),"corporate_lanes":Rect2(.085,.12,.14,.20),"corporate_south":Rect2(.075,.27,.18,.23),"corporate_east":Rect2(.28,.10,.15,.32),"corporate_river":Rect2(.30,.24,.26,.26),"street_west":Rect2(.50,.12,.21,.34),"corporate_north":Rect2(.23,.03,.17,.18)}
	details["corporate_bank_north"]=Rect2(.33,.04,.13,.13)
	details["corporate_border"]=Rect2(.28,.37,.15,.23)
	details["street_blocks"]=Rect2(.53,.29,.105,.125)
	details["street_border"]=Rect2(.50,.36,.12,.20)
	details["industrial_west"]=Rect2(0,.50,.27,.32)
	details["industrial_south"]=Rect2(0,.72,.50,.28)
	details["industrial_east"]=Rect2(.25,.50,.25,.50)
	details["industrial_lower_east"]=Rect2(.25,.80,.25,.20)
	details["industrial_factory_east"]=Rect2(.25,.65,.25,.25)
	details["industrial_north_ramp"]=Rect2(.28,.50,.18,.12)
	details["industrial_service_north"]=Rect2(.16,.54,.20,.20)
	details["industrial_pump_access"]=Rect2(.085,.755,.115,.13)
	details["industrial_scrap_access"]=Rect2(.30,.81,.16,.15)
	details["port_bay_junction"]=Rect2(.60,.60,.10,.10)
	details["port_streets"]=Rect2(.50,.50,.50,.50)
	details["port_inner"]=Rect2(.58,.62,.22,.22)
	for id: String in details:
		region=details[id]
		canvas.queue_redraw()
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(output+"/survey_"+id+".png")
		show_geometry=false
		canvas.queue_redraw()
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(output+"/source_"+id+".png")
		if id in ["industrial_mid","industrial_factory_east","industrial_service_north","industrial_pump_access","industrial_scrap_access","port_streets","port_inner"]:
			measurement_grid=true
			canvas.queue_redraw()
			await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(output+"/measure_"+id+".png")
			measurement_grid=false
		show_geometry=true
	# Rail captures are isolated from roads so overlap cannot conceal a bad leg.
	for service: Dictionary in data._metro_lines:
		rail_line=str(service.line_id)
		region=Rect2(0,0,1,1)
		canvas.queue_redraw()
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(output+"/survey_metro_"+rail_line+".png")
		for sector_id: String in ["sector_industrial","sector_port"]:
			var b: Array=data.sector(sector_id).global_bounds
			region=Rect2(float(b[0]),float(b[1]),float(b[2]),float(b[3]))
			canvas.queue_redraw()
			await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(output+"/survey_metro_"+rail_line+"_"+sector_id+".png")
	rail_line=""
	var network_path:=candidate+"/map_routes.json" if not candidate.is_empty() else "res://content/definitions/map_routes.json"
	var manifest := {"status":"QA_NOT_GEOGRAPHIC_APPROVAL","candidate_directory":candidate,"network_sha256":FileAccess.get_sha256(network_path),"master_sha256":FileAccess.get_sha256(data.global_map_image()),"viewport":[1254,1254],"sector_sha256":{},"sector_sources":raster_paths}
	for id: String in data.sector_ids():manifest.sector_sha256[id]=FileAccess.get_sha256(str(raster_paths[id]))
	var record:=FileAccess.open(output+"/capture_manifest.json",FileAccess.WRITE)
	if record!=null:record.store_string(JSON.stringify(manifest,"\t")+"\n")
	print("CAPTURE survey_network")
	canvas.queue_free()
	await process_frame
	quit()

func _draw_survey() -> void:
	var tint:=Color(.6,.6,.6) if show_geometry else Color.WHITE
	if sector_image!=null:canvas.draw_texture_rect(sector_image,Rect2(0,0,1254,1254),false,tint)
	else:canvas.draw_texture_rect_region(image,Rect2(0,0,1254,1254),Rect2(region.position*1254,region.size*1254),tint)
	if not show_geometry:
		if measurement_grid:
			for tick: int in range(100,1254,100):
				canvas.draw_line(Vector2(tick,0),Vector2(tick,1254),Color(1,.8,.3,.22))
				canvas.draw_line(Vector2(0,tick),Vector2(1254,tick),Color(1,.8,.3,.22))
				canvas.draw_string(font,Vector2(tick+2,18),str(tick),HORIZONTAL_ALIGNMENT_LEFT,-1,16,Color.WHITE)
				canvas.draw_string(font,Vector2(2,tick-2),str(tick),HORIZONTAL_ALIGNMENT_LEFT,-1,16,Color.WHITE)
		return
	if not rail_line.is_empty():
		for service: Dictionary in data._metro_lines:
			if str(service.line_id)!=rail_line:continue
			_path(service.global_points,Color(str(service.color)))
			for station: Dictionary in service.global_stations:
				var at:Vector2=(Vector2(float(station.x),float(station.y))/100.0-region.position)/region.size*1254
				canvas.draw_arc(at,5,0,TAU,20,Color.WHITE,1.5,true)
				canvas.draw_string(font,at+Vector2(8,-5),str(station.label),HORIZONTAL_ALIGNMENT_LEFT,-1,13,Color.WHITE)
		return
	for sector_id: String in data.sector_ids():
		for edge: Dictionary in data.road_graph(sector_id).get("edges",[]):
			if str(edge.get("metro_line",""))!="": continue
			_path(edge.get("global_points",[]),Color("ffcc69"))
		var b: Array=data.sector(sector_id).global_bounds
		for node: Dictionary in data.road_graph(sector_id).nodes:
			if str(node.node_id).begins_with("metro_"):continue
			var point:Vector2=(Vector2(float(b[0]),float(b[1]))+Vector2(float(node.x),float(node.y))*Vector2(float(b[2]),float(b[3]))/100.0-region.position)/region.size*1254
			canvas.draw_circle(point,3,Color.WHITE)
			canvas.draw_string(font,point+Vector2(4,-4),str(node.node_id),HORIZONTAL_ALIGNMENT_LEFT,-1,13,Color.WHITE)
	for portal: Dictionary in data.route_portals():
		if str(portal.get("metro_line",""))=="":_path(portal.get("global_points",[]),Color("ed678c"))

func _path(points: Array,color:Color) -> void:
	var p:=PackedVector2Array()
	for point: Array in points:p.append((Vector2(point[0],point[1])/100.0-region.position)/region.size*1254)
	if p.size()>1:canvas.draw_polyline(p,color,1.5,true)
