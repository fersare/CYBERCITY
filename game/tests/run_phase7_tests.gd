extends SceneTree

const MAP_ICONS: Array[String] = [
	"node_location", "node_mission", "node_danger", "node_travel",
	"node_property", "node_shop", "node_intel", "node_faction",
	"node_transport", "node_discovered", "node_undiscovered", "node_objective",
	"node_fast_travel", "node_time_event", "node_crisis", "node_current_position",
]
const MAP_ICON_ASSIGNMENTS: Dictionary = {
	"loc_neon_market": "node_shop",
	"loc_street_clinic": "node_location",
	"loc_hidden_antenna": "node_intel",
	"loc_corpo_gate": "node_danger",
	"loc_corporate_clinic": "node_location",
	"loc_corporate_plaza": "node_faction",
	"loc_security_archive": "node_intel",
	"loc_server_atrium": "node_objective",
	"loc_corporate_transit": "node_fast_travel",
	"loc_industrial_fabrication": "node_mission",
	"loc_industrial_rail": "node_transport",
	"loc_industrial_plant": "node_property",
	"loc_industrial_pumping": "node_discovered",
	"loc_industrial_scrap": "node_shop",
	"loc_port_terminal": "node_travel",
	"loc_port_container": "node_shop",
	"loc_port_customs": "node_danger",
	"loc_port_floodgate": "node_crisis",
	"loc_port_repair": "node_property",
	"loc_port_barrier": "node_time_event",
}
const RUNTIME_MAP_ICONS: Array[String] = ["node_current_position", "node_undiscovered"]

var _failures: int = 0
var _checks: int = 0
var _test_root: String


func _initialize() -> void:
	_test_root = "user://test_runs/phase7_%d" % Time.get_ticks_usec()
	_test_map_icon_coverage()
	_test_location_media_coverage()
	_test_travel_data_validation()
	_test_travel()
	_test_travel_events()
	_test_rest()
	_test_action_time_coherence_and_rollback()
	_remove_tree(_test_root)
	if _failures == 0:
		print("PASS: %d Phase 7 checks" % _checks)
	else:
		printerr("FAIL: %d of %d Phase 7 checks" % [_failures, _checks])
	quit(_failures)


func _test_map_icon_coverage() -> void:
	var missing: Array[String] = []
	for icon_id: String in MAP_ICONS:
		var path: String = IconRegistry.path_for(icon_id, "map")
		if path.is_empty() or not FileAccess.file_exists(path):
			missing.append(icon_id)
			printerr("  missing map icon: %s" % icon_id)
	_expect_true(missing.is_empty(), "every map icon file exists")
	var data := PlayerDataManager.new()
	_expect_true(data.load_all(), "map icon catalog loads")
	var used_icons: Dictionary = {}
	for location_id: String in data.locations():
		var definition: Dictionary = data.location(location_id)
		var icon_id: String = str(definition.get("node_icon", ""))
		used_icons[icon_id] = true
		_expect_equal(icon_id, str(MAP_ICON_ASSIGNMENTS.get(location_id, "")), "location has its semantic map icon: %s" % location_id)
		_expect_true(FileAccess.file_exists(IconRegistry.path_for(icon_id, "map")), "location icon asset exists: %s" % location_id)
	for icon_id: String in MAP_ICONS:
		if icon_id in RUNTIME_MAP_ICONS:
			continue
		_expect_true(used_icons.has(icon_id), "map catalog uses icon class: %s" % icon_id)


func _test_location_media_coverage() -> void:
	var data := PlayerDataManager.new()
	_expect_true(data.load_all(), "location media catalog loads")
	var used_paths: Dictionary = {}
	for location_id: String in data.locations():
		var media: Dictionary = data.location_media(location_id)
		_expect_equal(media.keys().size(), 6, "location media has four assets and navigation: %s" % location_id)
		for view_id: String in ["primary", "approach", "focus", "contact"]:
			var path: String = data.location_view_path(location_id, view_id)
			_expect_true(not path.is_empty() and FileAccess.file_exists(path), "location media exists: %s/%s" % [location_id, view_id])
			_expect_true(not used_paths.has(path), "location media path is unique: %s/%s" % [location_id, view_id])
			used_paths[path] = true
			var image := Image.load_from_file(path)
			var expected_size := Vector2i(1024, 1536) if view_id == "contact" else Vector2i(941, 1672)
			_expect_equal(image.get_size(), expected_size, "location media dimensions: %s/%s" % [location_id, view_id])
		_expect_equal(data.location_view_neighbor(location_id, "primary"), "approach", "primary advances to approach: %s" % location_id)
		_expect_equal(data.location_view_neighbor(location_id, "approach"), "focus", "approach advances to focus: %s" % location_id)
		_expect_equal(data.location_view_neighbor(location_id, "focus", false), "approach", "focus returns to approach: %s" % location_id)
		_expect_equal(data.location_view_neighbor(location_id, "approach", false), "primary", "approach returns to primary: %s" % location_id)
	_expect_equal(data.location_view_path("loc_hidden_antenna", "primary"), "res://assets/locations/v2_missing/loc_hidden_antenna.png", "hidden antenna uses its unique primary art")
	_expect_equal(data.location_view_path("loc_corpo_gate", "primary"), "res://assets/locations/v2_missing/loc_corpo_gate.png", "corporate gate no longer reuses the plaza")


func _test_travel_data_validation() -> void:
	var data := PlayerDataManager.new()
	_expect_true(data.load_all(), "travel catalogs load")
	_expect_equal(data.locations().size(), 20, "four-sector location catalog exists")
	_expect_true(not data.location("loc_neon_market").is_empty(), "market location exists")
	_expect_equal(data.sector_ids().size(), 4, "four map sectors exist")
	_expect_true(not data.road_graph("sector_street").is_empty(), "street road graph exists")
	_expect_true(not data.travel_mode("metro").is_empty(), "metro mode exists")
	_expect_equal(data.travel_events().size(), 3, "three fixture travel events exist")
	_copy_catalogs(_test_root)
	_write_text(_test_root + "/travel_modes.json", '{"schema_version":1,"mystery":1}')
	var invalid := PlayerDataManager.new()
	_expect_equal(invalid.load_all(_test_root), false, "invalid travel catalog is rejected")
	_expect_true(not invalid.errors.is_empty(), "invalid travel data includes diagnostics")


func _test_travel() -> void:
	var data := PlayerDataManager.new()
	data.load_all()
	var economy := EconomyService.new()
	var progression := ProgressionService.new(data)
	var neural := NeuralService.new(data, economy, progression)
	var clock := WorldClock.new(600)
	var saves := SaveCoordinator.new("phase7_travel", _test_root)
	var life := LifeState.create_new(777000)
	_expect_true(saves.create_life(life).get("ok", false), "travel test life is created")
	var travel := TravelService.new(data, economy, neural, clock, saves, EventHub.new(), RandomService.new(4242))
	life.economy["credits"] = 500
	_expect_equal(travel.current_location(life), "loc_neon_market", "travel starts at the market")
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var expected: Dictionary = travel.estimate("loc_neon_market","loc_street_clinic","metro",life)
	var trip: Dictionary = travel.travel(life, "loc_street_clinic", "metro", rng, "op-metro-1", "none")
	_expect_true(trip.get("ok", false), "metro trip succeeds")
	_expect_equal(trip.get("minutes"), expected.minutes, "metro includes foot access and rail time")
	_expect_equal(int(life.economy.get("credits", 0)), 500-int(expected.fare), "metro charges rail distance, not foot access")
	_expect_equal(travel.current_location(life), "loc_street_clinic", "arrival updates current location")
	var cross_sector: Dictionary = travel.find_route("loc_neon_market", "loc_corpo_gate", "metro")
	_expect_true(cross_sector.get("ok", false), "cross-sector route uses registered portal")
	var crosses := false
	for portal: Dictionary in data.route_portals():
		if Array(cross_sector.road_ids).has(str(portal.portal_id)): crosses=true
	_expect_true(crosses, "cross-sector route includes a registered crossing")
	_expect_true(Array(cross_sector.get("sector_path", [])).has("sector_street") and Array(cross_sector.get("sector_path", [])).has("sector_corporate"), "cross-sector route reports both sectors")
	_expect_equal(travel.travel(life, "loc_street_clinic", "metro", rng, "op-metro-2", "none").get("code"), "already_there", "same location rejects travel")
	var back: Dictionary = travel.travel(life, "loc_neon_market", "metro", rng, "op-metro-3", "none")
	_expect_true(back.get("ok", false), "return trip succeeds")
	var credits_after: int = int(life.economy.get("credits", 0))
	var retry: Dictionary = travel.travel(life, "loc_neon_market", "metro", rng, "op-metro-3", "none")
	_expect_equal(retry.get("code"), "already_completed", "operation retry is idempotent")
	_expect_equal(int(life.economy.get("credits", 0)), credits_after, "retry charges nothing")
	_expect_equal(travel.travel(life, "nope", "metro", rng, "", "none").get("code"), "unknown_destination", "unknown destination rejected")
	_expect_equal(travel.travel(life, "loc_corpo_gate", "nope", rng, "", "none").get("code"), "unknown_mode", "unknown mode rejected")
	_expect_equal(travel.travel(life, "loc_hidden_antenna", "walk", rng, "", "none").get("code"), "undiscovered", "hidden location rejects blind travel")
	clock.reset(120)
	_expect_equal(travel.travel(life, "loc_corpo_gate", "taxi", rng, "", "none").get("code"), "closed", "night arrival at a gated location is rejected")
	life.economy["credits"] = 0
	clock.reset(600)
	_expect_equal(travel.travel(life, "loc_corpo_gate", "taxi", rng, "", "none").get("code"), "insufficient_credits", "fare without credits is rejected")
	var vehicle_life := LifeState.create_new(777004)
	vehicle_life.economy["credits"] = 500
	_expect_true(saves.create_life(vehicle_life).get("ok", false), "owned vehicle fixture life is created")
	var vehicle_before: String = CanonicalJson.stringify(vehicle_life.to_dict())
	_expect_equal(travel.has_owned_vehicle(vehicle_life), false, "new life does not start with a personal vehicle")
	_expect_equal(travel.estimate("loc_neon_market", "loc_street_clinic", "vehicle", vehicle_life).get("code"), "vehicle_not_owned", "personal vehicle estimate is blocked without ownership")
	_expect_equal(travel.travel(vehicle_life, "loc_street_clinic", "vehicle", rng, "vehicle-not-owned", "none").get("code"), "vehicle_not_owned", "personal vehicle travel is blocked without ownership")
	_expect_equal(CanonicalJson.stringify(vehicle_life.to_dict()), vehicle_before, "blocked vehicle travel leaves life unchanged")
	_expect_true(travel.register_owned_vehicle(vehicle_life, "street_runner").get("ok", false), "vehicle ownership can be registered explicitly")
	var owned_estimate: Dictionary = travel.estimate("loc_neon_market", "loc_street_clinic", "vehicle", vehicle_life)
	_expect_true(owned_estimate.get("ok", false), "owned vehicle estimate succeeds")
	_expect_equal(int(owned_estimate.get("fare", -1)), 0, "owned vehicle has no transit fare")
	var owned_trip: Dictionary = travel.travel(vehicle_life, "loc_street_clinic", "vehicle", rng, "vehicle-owned", "none")
	_expect_true(owned_trip.get("ok", false), "owned vehicle travel succeeds")
	_expect_equal(int(owned_trip.get("fare", -1)), 0, "owned vehicle travel commits with zero fare")
	_expect_equal(int(vehicle_life.economy.get("credits", -1)), 500, "owned vehicle does not debit credits")


func _make_travel(data: PlayerDataManager, clock: WorldClock, saves: SaveCoordinator, life: LifeState) -> TravelService:
	var economy := EconomyService.new()
	var progression := ProgressionService.new(data)
	var neural := NeuralService.new(data, economy, progression)
	return TravelService.new(data, economy, neural, clock, saves, EventHub.new(), RandomService.new(4242))


func _test_travel_events() -> void:
	var data := PlayerDataManager.new()
	data.load_all()
	var clock := WorldClock.new(600)
	var saves := SaveCoordinator.new("phase7_events", _test_root)
	var life := LifeState.create_new(777001)
	saves.create_life(life)
	var travel := _make_travel(data, clock, saves, life)
	life.economy["credits"] = 500
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	var found: Dictionary = travel.travel(life, "loc_street_clinic", "metro", rng, "op-ev-1", "ev_found_credits")
	_expect_true(found.get("ok", false), "forced credit event trip succeeds")
	var gained: int = int(life.economy.get("credits", 0)) - (500-int(found.get("fare",0)))
	_expect_true(gained >= 20 and gained <= 60, "credit event pays within range")
	_expect_equal(str(Dictionary(found.get("event", {})).get("event_id", "")), "ev_found_credits", "forced event is reported")
	var informed: Dictionary = travel.travel(life, "loc_neon_market", "metro", rng, "op-ev-2", "ev_informant")
	_expect_true(informed.get("ok", false), "informant trip succeeds")
	_expect_true("loc_hidden_antenna" in travel.discovered(life), "informant discovers the hidden antenna")
	_expect_equal(travel.travel(life, "loc_hidden_antenna", "walk", rng, "op-ev-3", "none").get("ok", true), true, "discovered antenna accepts travel")
	_expect_equal(travel.travel(life, "loc_street_clinic", "metro", rng, "", "ev_nope").get("code"), "unknown_forced_event", "unknown forced event rejected")


func _test_rest() -> void:
	var data := PlayerDataManager.new()
	data.load_all()
	var clock := WorldClock.new(600)
	var saves := SaveCoordinator.new("phase7_rest", _test_root)
	var life := LifeState.create_new(777002)
	saves.create_life(life)
	var travel := _make_travel(data, clock, saves, life)
	life.player.neural.stress = 50.0
	var rested: Dictionary = travel.rest(life, 8)
	_expect_true(rested.get("ok", false), "rest succeeds")
	_expect_true(absf(life.player.neural.stress - 41.2) < 0.01, "rest recovers neural stress")
	_expect_equal(clock.total_minutes, 1080, "rest advances the clock")
	_expect_equal(life.total_minutes, 1080, "rest syncs life minutes")
	_expect_equal(travel.rest(life, 0).get("code"), "invalid_hours", "zero hours rejected")
	_expect_equal(travel.rest(life, 25).get("code"), "invalid_hours", "overlong rest rejected")
	life.player.neural.stress = 10.0
	travel._neural.overclock_start(life.player, 1080)
	travel.rest(life, 8)
	_expect_equal(life.player.neural.overclock_active(), false, "rest past expiry clears overclock")


func _test_action_time_coherence_and_rollback() -> void:
	var data := PlayerDataManager.new()
	data.load_all()
	var core_data := DataManager.new()
	core_data.load_action_definitions()
	var economy := EconomyService.new()
	var neural := NeuralService.new(data, economy, ProgressionService.new(data))
	var saves := SaveCoordinator.new("phase7_action_time", _test_root)
	var life := LifeState.create_new(777003)
	life.economy["credits"] = 500
	_expect_true(saves.create_life(life).get("ok", false), "coherence test life is created")
	var clock := WorldClock.new(600)
	var events := EventHub.new()
	var published: Array[String] = []
	var due_ids: Array[String] = []
	events.event_published.connect(func(event_name: StringName, payload: Dictionary) -> void:
		published.append(str(event_name))
		if event_name == &"world_schedule_due":
			due_ids.append(str(payload.get("schedule_id", "")))
	)
	var random := RandomService.new(life.world_seed)
	var logger := AppLogger.new(_test_root + "/phase7_action_time.log")
	var action_time := ActionTimeService.new(clock, life, saves, core_data, events, logger, LocalTelemetry.new())
	action_time.random_service = random
	var schedules := WorldScheduleService.new()
	action_time.schedule_service = schedules
	var travel := TravelService.new(data, economy, neural, clock, saves, events, random)
	travel.set_action_time(action_time)
	schedules.schedule(life, "schedule-low", 610, "fixture", {}, 1)
	schedules.schedule(life, "schedule-high", 610, "fixture", {}, 5)
	var trip: Dictionary = travel.travel(life, "loc_street_clinic", "metro", random.stream("travel"), "coherent-trip", "none")
	_expect_true(trip.get("ok", false), "travel commits through ActionTimeService")
	_expect_equal(published.count("world_time_advanced"), 1, "travel publishes one confirmed time event")
	_expect_equal(due_ids, ["schedule-high", "schedule-low"], "due schedules publish in deterministic priority order after save")
	var persisted: LifeState = saves.load_life(life.life_id)["life"]
	_expect_equal(persisted.player.world.processed_schedule_ids.has("schedule-high"), true, "processed schedule state persists with the action")
	var before_location: String = travel.current_location(life)
	var before_minutes: int = life.total_minutes
	var before_credits: int = economy.credits(life)
	var before_rng: Dictionary = random.snapshot()
	schedules.schedule(life, "schedule-on-failed-trip", before_minutes + 1, "fixture")
	saves.inject_failure_once("after_temporary_verification")
	var failed: Dictionary = travel.travel(life, "loc_neon_market", "metro", random.stream("travel"), "failed-trip", "none")
	_expect_equal(failed.get("ok", true), false, "failed travel save rejects the operation")
	_expect_equal(travel.current_location(life), before_location, "failed travel restores location")
	_expect_equal(life.total_minutes, before_minutes, "failed travel restores world time")
	_expect_equal(economy.credits(life), before_credits, "failed travel restores credits")
	_expect_equal(random.snapshot(), before_rng, "failed travel restores deterministic RNG streams")
	_expect_equal(life.resolved_operations.has("failed-trip"), false, "failed travel leaves no idempotency marker")
	_expect_equal(life.player.world.processed_schedule_ids.has("schedule-on-failed-trip"), false, "failed action rolls schedule processing back")
	_expect_equal(life.player.world.scheduled_events.size(), 1, "failed action restores pending schedules")


func _copy_catalogs(target_dir: String) -> void:
	for catalog: String in ["attributes.json", "progression.json", "backgrounds.json", "starting_situations.json", "skills.json", "items.json", "derived_stats.json", "manufacturers.json", "weapons.json", "mods.json", "armor.json", "loot_tables.json", "recipes.json", "cyberware.json", "neural.json", "treatments.json", "clinics.json", "transitions.json", "local_maps.json", "npcs.json", "stealth.json", "locations.json", "map_routes.json", "travel_modes.json", "travel_events.json"]:
		var source: String = ProjectSettings.globalize_path("res://content/definitions/" + catalog)
		var target: String = ProjectSettings.globalize_path(target_dir + "/" + catalog)
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(target_dir))
		if DirAccess.copy_absolute(source, target) != OK:
			_failures += 1
			printerr("  copy %s: failed" % catalog)


func _write_text(path: String, content: String) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path.get_base_dir()))
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		_failures += 1
		return
	file.store_string(content)
	file.close()


func _remove_tree(path: String) -> void:
	var directory := DirAccess.open(path)
	if directory == null:
		return
	directory.list_dir_begin()
	var entry: String = directory.get_next()
	while not entry.is_empty():
		if entry != "." and entry != "..":
			var child: String = path.path_join(entry)
			if directory.current_is_dir():
				_remove_tree(child)
			else:
				DirAccess.remove_absolute(ProjectSettings.globalize_path(child))
		entry = directory.get_next()
	directory.list_dir_end()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _expect_true(value: bool, message: String) -> void:
	_checks += 1
	if value:
		return
	_failures += 1
	printerr("  %s: expected true" % message)


func _expect_equal(actual: Variant, expected: Variant, message: String) -> void:
	_checks += 1
	if actual == expected:
		return
	_failures += 1
	printerr("  %s: expected %s, got %s" % [message, str(expected), str(actual)])

