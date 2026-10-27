extends SceneTree

var checks := 0
var failures := 0

func _initialize() -> void:
	var data := PlayerDataManager.new()
	_check(data.load_all(),"catalog loads")
	if not data.errors.is_empty(): printerr(data.errors); quit(1); return
	var candidate := OS.get_environment("CYBERCITY_SURVEY_CANDIDATE").replace("\\","/")
	if not candidate.is_empty():
		data._locations.clear()
		data._sectors.clear()
		data._route_graphs.clear()
		data._route_portals.clear()
		data._metro_lines.clear()
		data._load_locations(candidate+"/locations.json")
		data._load_map_routes(candidate+"/map_routes.json")
		_check(data.errors.is_empty(),"candidate catalog validates without publication")
		if not data.errors.is_empty(): printerr(data.errors); quit(1); return
		print("CANDIDATE ONLY: ",candidate,"; no runtime catalog is replaced.")
	var economy := EconomyService.new()
	var clock := WorldClock.new(600)
	var saves := SaveCoordinator.new("atlas_graph_qa","user://test_runs/atlas_%d" % Time.get_ticks_usec())
	var travel := TravelService.new(data,economy,NeuralService.new(data,economy,ProgressionService.new(data)),clock,saves,EventHub.new(),RandomService.new(19))
	var modes := ["walk","metro","taxi","vehicle","underground"]
	var profiles := ["fast","safe","discreet"]
	var distinct := 0
	var pairs := 0
	for from_id: String in data.locations():
		for to_id: String in data.locations():
			if from_id == to_id: continue
			for mode: String in modes:
				var variants: Dictionary = {}
				for profile: String in profiles:
					var route: Dictionary = travel.find_route(from_id,to_id,mode,profile)
					_check(bool(route.get("ok",false)),"route %s/%s/%s/%s" % [from_id,to_id,mode,profile])
					if not route.get("ok",false):continue
					var geometry: Array = route.global_points
					_check(geometry.size()>1,"nonempty physical path")
					_check(Vector2(geometry[0]).distance_to(_anchor(data,from_id))<.001,"origin on actual node")
					_check(Vector2(geometry[-1]).distance_to(_anchor(data,to_id))<.001,"destination on actual node")
					_check(float(route.distance)>0 and float(route.travel_units)>=float(route.distance),"positive access-aware distance")
					if mode=="metro":
						_check(not Array(route.rail_lines).is_empty(),"metro requires train leg")
						_check(float(route.fare_distance)<=float(route.distance),"foot access is not charged as rail")
					variants[",".join(route.road_ids)] = true
				pairs += 1
				if variants.size()>1: distinct+=1
	_check(distinct>0,"profiles can choose physically different streets")
	var life := LifeState.create_new(880045)
	life.economy.credits = 500
	_check(bool(saves.create_life(life).get("ok",false)),"isolated life created")
	var car := travel.estimate("loc_neon_market","loc_street_clinic","vehicle",life)
	_check(car.get("code","")=="vehicle_not_owned","no starting car")
	travel.register_owned_vehicle(life,"fixture_car")
	_check(travel.estimate("loc_neon_market","loc_street_clinic","vehicle",life,"safe").fare==0,"own car always free")
	var route := travel.find_route("loc_neon_market","loc_street_clinic","walk","safe")
	var rng := RandomNumberGenerator.new()
	rng.seed=77
	var trip := travel.travel(life,"loc_street_clinic","walk",rng,"atlas_op","none",{"profile":"safe"})
	_check(trip.get("ok",false),"travel commits selected profile")
	_check(trip.get("route",{}).get("road_ids",[])==route.road_ids,"returned committed geometry matches planner")
	var balance := economy.credits(life)
	var repeat := travel.travel(life,"loc_street_clinic","walk",rng,"atlas_op","none",{"profile":"safe"})
	_check(repeat.get("code","")=="already_completed" and economy.credits(life)==balance,"idempotent operation")
	print("PHYSICAL VARIANTS ",distinct,"/",pairs," origin/destination/mode groups")
	print("ATLAS GRAPH ",checks," checks; ",failures," failures. GRAPH QA IS NOT GEOGRAPHIC ACCEPTANCE.")
	quit(1 if failures else 0)

func _anchor(data: PlayerDataManager,id: String) -> Vector2:
	var loc := data.location(id)
	var b: Array=data.sector(loc.sector_id).global_bounds
	return Vector2(float(b[0]),float(b[1]))*100+Vector2(float(loc.x),float(loc.y))*Vector2(float(b[2]),float(b[3]))

func _check(value: bool,message: String) -> void:
	checks+=1
	if not value:
		failures+=1
		printerr("FAIL ",message)
