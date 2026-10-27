extends SceneTree

const MapConsole = preload("res://ui/map_console.gd")
const Transit = preload("res://ui/map_transit_console.gd")
const Journey = preload("res://ui/journey_presentation.gd")
var checks := 0
var failures := 0
var finished_count := 0

func _initialize() -> void:
	call_deferred("_run")

func _check(value: bool, message: String) -> void:
	checks += 1
	if not value: failures += 1; printerr("FAIL ",message)

func _settle() -> void:
	for i: int in range(3): await process_frame

func _click(button: Button) -> void:
	var center := button.get_global_rect().get_center()
	var motion := InputEventMouseMotion.new()
	motion.position = center
	root.push_input(motion,true)
	for pressed: bool in [true,false]:
		var event := InputEventMouseButton.new()
		event.position = center
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		root.push_input(event,true)
	await _settle()

func _run() -> void:
	root.size = Vector2i(720,1280)
	root.content_scale_size = Vector2i(720,1280)
	for minutes: int in [0,35,59,60,61,200,450]:
		var expected: String = {0:"0 min",35:"35 min",59:"59 min",60:"1 h",61:"1 h 01 min",200:"3 h 20 min",450:"7 h 30 min"}[minutes]
		_check(Journey.duration_text(minutes)==expected,"readable duration "+str(minutes))
	var unequal := PackedVector2Array([Vector2.ZERO,Vector2(10,0),Vector2(110,0)])
	_check(MapConsole.route_head(unequal,60).is_equal_approx(Vector2(60,0)),"route signal uses physical distance, not vertex count")
	_check(MapConsole.route_head(unequal,170).is_equal_approx(Vector2(60,0)),"route signal loops without jumping")
	_check(MapConsole.route_head(PackedVector2Array([Vector2.ONE,Vector2.ONE]),100)==Vector2.ONE,"zero length safe")
	var bootstrap: Node = load("res://core/bootstrap/bootstrap.tscn").instantiate()
	root.add_child(bootstrap)
	for i: int in range(15): await process_frame
	var shell = bootstrap.get_node("CyberCityPhase0")
	for id: String in shell._player_data.locations(): shell._travel.discover(shell._life,id)
	shell._life.economy.credits = 5000
	shell._life.player.world.travel.current_location = "loc_neon_market"
	shell._map_mode = "walk"
	shell._show_hub()
	shell._show_map()
	await _settle()
	_check(shell._nexus_console.snapshot.zoom=="global","actual shell mounts global map")
	_check(shell._nexus_console.metro_visible(),"global metro remains a subordinate visible layer")
	_check(shell._nexus_console.tray_bounds.position.y>shell._nexus_console.map_bounds.end.y,"legend has its own lower tray")
	var mission: Dictionary = MissionCatalog.build()[0]
	var mission_id := str(mission.mission_id)
	shell._missions.unlock(shell._life,mission_id,shell._clock.total_minutes)
	shell._life.missions.states[mission_id].status = "available"
	shell._life.missions.tracked_id = mission_id
	shell._show_map()
	await _settle()
	_check(shell._nexus_console.snapshot.has("mission_anchor"),"tracked operation appears on map")
	_check(shell._nexus_console.snapshot.get("mission_anchor",Vector2(-1,-1)).is_equal_approx(shell._map_anchor(str(mission.location_id))),"operation marker uses the destination road anchor")
	shell._life.missions.states[mission_id].status = "completed"
	shell._show_map()
	await _settle()
	_check(not shell._nexus_console.snapshot.has("mission_anchor"),"completed operation clears marker")
	for sector: String in shell._player_data.sector_ids():
		shell._on_map_action("sector",sector)
		await _settle()
		_check(shell._nexus_console.snapshot.zoom==sector,"sector tap opens "+sector)
		for pin: Dictionary in shell._nexus_console.snapshot.pins:
			_check(shell._nexus_console.targets.has("location:"+str(pin.id)),"discovered location has a real tap target")
	for viewport: Vector2i in [Vector2i(720,1280),Vector2i(540,960)]:
		root.size = viewport
		shell._on_map_action("back","")
		await _settle()
		await _click(shell._nexus_console.targets["sector:sector_port"])
		_check(shell._nexus_console.snapshot.zoom=="sector_port","physical sector click at "+str(viewport.x))
		await _click(shell._nexus_console.targets["location:loc_port_terminal"])
		_check(shell._nexus_console.snapshot.selected=="loc_port_terminal","physical location click at "+str(viewport.x))
		await _click(shell._nexus_console.targets["mode:metro"])
		_check(shell._nexus_console.snapshot.mode=="metro","physical mode click at "+str(viewport.x))
		await _click(shell._nexus_console.targets["cancel:"])
		_check(shell._nexus_console.snapshot.selected.is_empty(),"physical cancellation at "+str(viewport.x))
	root.size = Vector2i(720,1280)
	shell._show_map("loc_street_clinic")
	await _settle()
	_check(shell._nexus_console.snapshot.selected=="loc_street_clinic","destination deep link selects location")
	_check(not shell._nexus_console.metro_visible(),"metro is hidden during destination actions")
	shell._on_map_action("mode","vehicle")
	await _settle()
	_check(not shell._nexus_console.snapshot.can_travel,"car requires ownership")
	_check(not shell._nexus_console.targets["cancel:"].disabled,"blocked car retains cancellation")
	_check(not shell._nexus_console.targets["back:"].disabled,"blocked car retains back")
	shell._life.economy.credits = 0
	shell._on_map_action("mode","taxi")
	await _settle()
	_check(not shell._nexus_console.snapshot.can_travel,"insufficient taxi balance blocks travel only")
	shell._perform_map_travel_confirmed()
	await _settle()
	_check(shell._travel.current_location(shell._life)=="loc_neon_market","rejection preserves origin")
	_check(shell._life.economy.credits==0,"rejection does not debit")
	shell._on_map_action("mode","walk")
	await _settle()
	_check(shell._nexus_console.snapshot.can_travel,"can change to free walking after rejection")
	shell._life.economy.credits = 5000
	shell._on_map_action("mode","metro")
	await _settle()
	_check(not Array(shell._nexus_console.snapshot.route.rail_lines).is_empty(),"metro choice includes actual rail")
	_check(shell._nexus_console.snapshot.profile=="fast","one shortest valid route per transport")
	for id: String in shell._nexus_console.targets:
		_check(not id.begins_with("route:"),"no fast/safe/discreet route controls")
	_check(shell._nexus_console.snapshot.route.ok,"single itinerary has physical geometry")
	_check(shell._nexus_console.snapshot.estimate.minutes>0,"itinerary exposes real time")
	var sector_before: String = shell._map_zoom
	var roads_before: Array = shell._nexus_console.snapshot.route.road_ids.duplicate()
	await _click(shell._nexus_console.targets["overview:"])
	_check(shell._nexus_console.snapshot.zoom=="global" and shell._nexus_console.snapshot.selected=="loc_street_clinic","route overview preserves destination")
	_check(shell._nexus_console.snapshot.route.road_ids==roads_before,"route overview preserves itinerary")
	shell._map_zoom = sector_before
	shell._show_map()
	await _settle()
	var before: int = shell._clock.total_minutes
	shell._on_map_action("scan","")
	await _settle()
	_check(shell._clock.total_minutes==before+10,"scan commits exactly ten game minutes")
	_check(shell._nexus_console.snapshot.alternatives[0].revealed,"scan reveals route estimates")
	shell._on_map_action("cancel","")
	await _settle()
	_check(shell._nexus_console.snapshot.selected.is_empty(),"cancel restores unselected map")
	shell._on_map_action("back","")
	await _settle()
	_check(shell._nexus_console.snapshot.zoom=="global","back restores global atlas")
	shell._show_map("loc_street_clinic")
	shell._on_map_action("mode","walk")
	await _settle()
	var chosen: Array = shell._nexus_console.snapshot.route.road_ids.duplicate()
	shell._perform_map_travel_confirmed()
	await _settle()
	_check(shell._current_view==&"transition","committed trip mounts transit console")
	_check(shell._nexus_console.snapshot.route.road_ids==chosen,"transit follows selected committed streets")
	_check(shell._travel.current_location(shell._life)=="loc_street_clinic","destination persisted before animation")
	shell._nexus_console._finish()
	await _settle()
	_check(shell._current_view==&"map" and shell._nexus_console.snapshot.on_site,"skip reaches actual arrival map")
	_check(shell._nexus_console.targets.has("enter:"),"arrival exposes location continuation")
	for mode: String in ["metro","taxi","vehicle","underground"]:
		shell._life.player.world.travel.current_location = "loc_street_clinic"
		shell._clock.total_minutes = 600
		shell._life.total_minutes = 600
		shell._life.economy.credits = 5000
		if mode=="vehicle": shell._travel.register_owned_vehicle(shell._life,"fixture_car")
		shell._show_map("loc_neon_market")
		shell._on_map_action("mode",mode)
		await _settle()
		_check(shell._nexus_console.snapshot.can_travel,"mode can commit "+mode)
		var actual: Array = shell._nexus_console.snapshot.route.road_ids.duplicate()
		shell._perform_map_travel_confirmed()
		await _settle()
		_check(shell._current_view==&"transition","mode mounts sequence "+mode)
		_check(shell._nexus_console.snapshot.route.road_ids==actual,"mode sequence matches committed geometry "+mode)
		if mode=="vehicle": _check(shell._nexus_console.snapshot.fare==0,"owned car sequence never charges fare")
		shell._nexus_console._finish()
		await _settle()
		_check(shell._travel.current_location(shell._life)=="loc_neon_market" and shell._nexus_console.snapshot.on_site,"mode reaches destination "+mode)
	# Isolated component: no life mutation and completion can only fire once.
	var transit := Transit.new()
	transit.setup({"route":{"global_points":[Vector2.ZERO,Vector2.ONE]},"mode":"vehicle","origin_label":"A","destination_label":"B","texture":load(shell._player_data.global_map_image()),"minutes":1,"fare":0}, {"reduced_motion":true,"glitch_intensity":0,"flash_intensity":0,"screen_shake":0})
	transit.finished.connect(func() -> void: finished_count += 1)
	root.add_child(transit)
	await _settle()
	_check(transit.duration==.4,"reduced-motion trip is brief")
	for p: float in [.0,.2,.4,.8,.95]:
		_check(Transit.phase_for(p)==[.0,.2,.4,.8,.95].find(p),"five ordered journey phases")
	_check(transit.scenery.textures.has("cockpit"),"layered cockpit asset imports")
	for asset: String in ["road","metro","walk","underground","train_frame","taxi_frame","road_lamp","street_foreground"]:
		_check(transit.scenery.textures.has(asset),"journey art imports "+asset)
	_check(transit.scenery.speed==0 and transit.scenery.motion_distance==0,"reduced motion has no scenery movement")
	_check(transit.phase==4 and transit.progress_label.text=="100 %","reduced motion presents a stable arrival")
	_check(transit.skip.mouse_filter!=Control.MOUSE_FILTER_IGNORE,"skip remains interactive")
	transit._finish(); transit._finish()
	_check(finished_count==1,"double skip emits completion only once")
	transit.queue_free(); bootstrap.queue_free()
	await _settle()
	print("MAP CONSOLE INTEGRATION ",checks," checks; ",failures," failures")
	# Quit after coroutine locals have released the native script/font references.
	call_deferred("quit",failures)
