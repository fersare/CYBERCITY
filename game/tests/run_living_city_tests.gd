extends SceneTree

const VisualAssetRegistry = preload("res://ui/visual_asset_registry.gd")

var _failures: int = 0
var _checks: int = 0
var _test_root: String


func _initialize() -> void:
	_test_root = "user://test_runs/living_city_%d" % Time.get_ticks_usec()
	_test_catalogs()
	_test_visual_asset_registry()
	_test_news_missions_notifications()
	_test_world_and_social()
	_test_recruitment()
	_test_transactions_and_routes()
	_remove_tree(_test_root)
	if _failures == 0:
		print("PASS: %d Living City checks" % _checks)
	else:
		printerr("FAIL: %d of %d Living City checks" % [_failures, _checks])
	quit(_failures)


func _test_catalogs() -> void:
	var data := LivingCityData.new()
	_expect_true(data.load_all(), "living city catalogs validate")
	if not data.errors.is_empty():
		printerr(data.errors)
	_expect_equal(data.all("properties").size(), 6, "six properties exist")
	_expect_equal(data.all("vehicles").size(), 8, "eight vehicles exist")
	_expect_equal(data.all("characters").size(), 12, "twelve recruitable characters exist")
	_expect_equal(data.all("banners").size(), 4, "four permanent banners exist")
	_expect_equal(data.all("weather").size(), 5, "five weather states exist")
	var player_data := PlayerDataManager.new()
	_expect_true(player_data.load_all(), "player catalog loads for vendor cross-check")
	var offered: Dictionary = {}
	for vendor_value: Variant in data.all("vendors"):
		for offer_value: Variant in Dictionary(vendor_value).get("offers", []):
			var item_id: String = str(Dictionary(offer_value).get("item_id", ""))
			offered[item_id] = true
			_expect_true(not player_data.item(item_id).is_empty(), "vendor item exists: " + item_id)
	_expect_equal(offered.size(), 48, "all 18 items, 13 cyberware, 13 weapons and 4 armor are distributed once")


func _test_visual_asset_registry() -> void:
	var city := LivingCityData.new()
	_expect_true(city.load_all(), "living city visual assets attach to catalogs")
	var used_paths: Dictionary = {}
	for value: Variant in city.all("characters"):
		var character: Dictionary = Dictionary(value)
		for field: String in ["portrait", "card"]:
			_assert_visual_path(str(character.get(field, "")), "crew %s: %s" % [character.get("character_id", ""), field], used_paths)
	for value: Variant in city.all("vehicles"):
		var vehicle: Dictionary = Dictionary(value)
		for field: String in ["image", "front_image"]:
			_assert_visual_path(str(vehicle.get(field, "")), "vehicle %s: %s" % [vehicle.get("vehicle_id", ""), field], used_paths)
	for value: Variant in city.all("properties"):
		var property_data: Dictionary = Dictionary(value)
		_assert_visual_path(str(property_data.get("image", "")), "property art: %s" % property_data.get("property_id", ""), used_paths)
	var player_data := PlayerDataManager.new()
	_expect_true(player_data.load_all(), "equipment visual assets load with player catalogs")
	for item_id: String in player_data.item_ids():
		_assert_visual_path(VisualAssetRegistry.path_for("item", item_id), "item art: %s" % item_id, used_paths)
	for cyberware_id: String in player_data.cyberware_ids():
		_assert_visual_path(VisualAssetRegistry.path_for("cyberware", cyberware_id), "cyberware art: %s" % cyberware_id, used_paths)
	for weapon_id: String in player_data.weapon_ids():
		_assert_visual_path(VisualAssetRegistry.path_for("weapon", weapon_id), "weapon art: %s" % weapon_id, used_paths)
	for armor_id: String in player_data.armor_piece_ids():
		_assert_visual_path(VisualAssetRegistry.path_for("armor", armor_id), "armor art: %s" % armor_id, used_paths)
	for nia_state: String in VisualAssetRegistry.nia_state_ids():
		_assert_visual_path(VisualAssetRegistry.path_for("nia", nia_state), "NIA state art: %s" % nia_state, used_paths)
	for player_presentation: String in ["masculine", "feminine"]:
		_assert_visual_path(VisualAssetRegistry.path_for("player", player_presentation), "player full body: %s" % player_presentation, used_paths)


func _assert_visual_path(path: String, label: String, used_paths: Dictionary) -> void:
	_expect_true(not path.is_empty() and FileAccess.file_exists(path), label + " exists")
	_expect_true(ResourceLoader.exists(path), label + " imports as a Godot resource")
	_expect_true(not used_paths.has(path), label + " is unique")
	used_paths[path] = true
	var image := Image.load_from_file(ProjectSettings.globalize_path(path))
	_expect_true(not image.is_empty() and image.get_width() >= 900 and image.get_height() >= 900, label + " has production resolution")


func _test_news_missions_notifications() -> void:
	var notifications := NotificationService.new()
	var events := EventHub.new()
	var missions := MissionService.new(events, notifications)
	var news := NewsService.new(missions, notifications, events)
	var life := LifeState.create_new(424242)
	_expect_equal(news.counts(), {"all":300,"normal":210,"story":60,"mission":30}, "news catalog contains exact requested split")
	_expect_equal(missions.count(), 30, "thirty handcrafted journalistic missions exist")
	news.initialize(life, 480)
	var initial: Array = news.active_articles(life)
	_expect_equal(initial.size(), 8, "new life publishes six normal, one story and one mission article")
	var normal_ids: Array[String] = []
	var mission_news_id: String = ""
	for value: Variant in initial:
		var article: Dictionary = Dictionary(value)
		if str(article.get("kind", "")) == "normal": normal_ids.append(str(article.get("news_id", "")))
		if str(article.get("kind", "")) == "mission": mission_news_id = str(article.get("news_id", ""))
	_expect_equal(normal_ids.size(), 6, "initial normal article count is exact")
	_expect_true(news.mark_read(life, mission_news_id, 500).get("ok", false), "reading mission article unlocks its mission")
	var mission_id: String = str(news.article(mission_news_id).get("mission_id", ""))
	_expect_true(not missions.state_for(life, mission_id).is_empty(), "mission state persists in life")
	_expect_true(missions.start(life, mission_id).get("ok", false), "unlocked mission starts")
	_expect_true(missions.advance(life, mission_id, true).get("ok", false), "mission advances with optional objective")
	var processed: Dictionary = news.process_until(life, 480 + 4320)
	_expect_true(processed.get("ok", false), "news timeline processes three days")
	for news_id: String in normal_ids:
		_expect_true(not Dictionary(life.news.get("published", {})).has(news_id), "normal news expires exactly after 4320 minutes")
	_expect_true(Dictionary(life.news.get("published", {})).has(mission_news_id), "mission news remains archived")
	_expect_true(notifications.unread_count(life, 480 + 4320) > 0, "notification center reports unread deep links")


func _test_world_and_social() -> void:
	var data := LivingCityData.new()
	data.load_all()
	var events := EventHub.new()
	var world := WorldDirectorService.new(data, events)
	var first := LifeState.create_new(7711)
	var second := LifeState.create_new(7711)
	world.process_until(first, 3600)
	world.process_until(second, 3600)
	_expect_equal(CanonicalJson.stringify(first.world_director), CanonicalJson.stringify(second.world_director), "world and weather are deterministic for the life seed")
	_expect_equal(Dictionary(first.world_director.get("sectors", {})).size(), 4, "world director tracks four sectors")
	var social := SocialService.new(events)
	_expect_equal(social.counts(), {"accounts":20,"templates":100}, "social network has twenty accounts and one hundred authored event templates")
	var post: Dictionary = social.react(first, "weather_changed", {"sector_id":"sector_port","to":"storm"}, 900)
	_expect_true(post.get("ok", false), "world event creates deterministic social reaction")
	var duplicate: Dictionary = social.react(first, "weather_changed", {"sector_id":"sector_port","to":"storm"}, 900)
	_expect_equal(duplicate.get("code"), "deduplicated", "social reactions deduplicate by event window")


func _test_recruitment() -> void:
	var data := LivingCityData.new()
	data.load_all()
	var account := LocalAccountProvider.new("living_recruitment", _test_root)
	account.grant_cipher(10000, "grant-audit")
	var recruitment := RecruitmentService.new(data, account, EventHub.new(), 991)
	_expect_true(recruitment.set_target("banner_corporate", "crew_iris_vale").get("ok", false), "five-star banner target can be selected")
	var first: Dictionary = recruitment.pull("banner_corporate", 10, "pull-idempotent")
	var balance: int = account.cipher_balance()
	var history_size: int = Array(account.recruitment_state().get("history", [])).size()
	var second: Dictionary = recruitment.pull("banner_corporate", 10, "pull-idempotent")
	_expect_equal(CanonicalJson.stringify(first.get("pulls", [])), CanonicalJson.stringify(second.get("pulls", [])), "recruitment retry returns identical pulls")
	_expect_equal(account.cipher_balance(), balance, "recruitment retry never charges twice")
	_expect_equal(Array(account.recruitment_state().get("history", [])).size(), history_size, "recruitment retry never duplicates history")
	for index: int in range(4):
		recruitment.pull("banner_corporate", 10, "beginner-%d" % index)
	var state: Dictionary = account.recruitment_state()
	var five_count: int = 0
	for history_value: Variant in state.get("history", []):
		for pull_value: Variant in Dictionary(history_value).get("pulls", []):
			if int(Dictionary(pull_value).get("rarity", 0)) == 5: five_count += 1
	_expect_true(five_count >= 2, "beginner recruitment guarantees five-stars at 30 and 50")
	var audit: Dictionary = recruitment.audit_distribution(2000000, 2099)
	_expect_equal(audit.get("max_pity"), 50, "two million deterministic pulls never pass hard pity 50")
	_expect_true(float(Dictionary(audit.get("rates", {})).get(5, 0.0)) > 0.015, "soft pity raises effective five-star rate")
	_expect_true(float(audit.get("target_rate_with_guarantee", 0.0)) >= 0.68, "55 percent target rule plus guarantee is statistically enforced")


func _test_transactions_and_routes() -> void:
	var living := LivingCityData.new()
	living.load_all()
	var player_data := PlayerDataManager.new()
	player_data.load_all()
	var economy := EconomyService.new()
	var inventory := InventoryService.new(player_data)
	var progression := ProgressionService.new(player_data)
	var neural := NeuralService.new(player_data, economy, progression)
	var events := EventHub.new()
	var saves := SaveCoordinator.new("living_transactions", _test_root)
	var life := LifeState.create_new(7733)
	life.economy["credits"] = 500000
	_expect_true(saves.create_life(life).get("ok", false), "transaction test life is persisted")
	var clock := WorldClock.new(life.total_minutes)
	var travel := TravelService.new(player_data, economy, neural, clock, saves, events, RandomService.new(7733))
	var markets := MarketService.new(living, player_data, inventory, economy, saves, events)
	markets.initialize(life)
	_expect_true(markets.buy(life, "vendor_neon_market", "medkit", 1, "market-op").get("ok", false), "vendor purchase commits inventory and credits")
	var after_market: int = economy.credits(life)
	markets.buy(life, "vendor_neon_market", "medkit", 1, "market-op")
	_expect_equal(economy.credits(life), after_market, "vendor transaction is idempotent")
	var properties := PropertyService.new(living, economy, saves, events)
	_expect_true(properties.buy(life, "prop_cheap_room", "property-op").get("ok", false), "property purchase persists ownership")
	var vehicles := VehicleService.new(living, economy, travel, saves, events)
	_expect_true(vehicles.buy(life, "veh_kestrel_s1", "vehicle-op").get("ok", false), "vehicle purchase persists ownership")
	_expect_true(travel.has_owned_vehicle(life), "purchased vehicle unlocks personal transport")
	_expect_equal(int(travel.estimate("loc_neon_market", "loc_street_clinic", "vehicle", life).get("fare", -1)), 0, "personal vehicle route has zero fare")
	var world := WorldDirectorService.new(living, events)
	world.initialize(life)
	var action_time := ActionTimeService.new(clock, life, saves, DataManager.new(), events, AppLogger.new(_test_root + "/living.log"), LocalTelemetry.new())
	var tactical := TacticalRouteService.new(player_data, travel, world, action_time, events)
	var plan: Dictionary = tactical.compose(life, "loc_street_clinic", "vehicle", false)
	_expect_true(plan.get("ok", false), "tactical route composer offers routes")
	_expect_equal(Array(plan.get("alternatives", [])).size(), 3, "route composer produces fast, safe and discreet alternatives")


func _expect_true(value: bool, message: String) -> void:
	_checks += 1
	if not value:
		_failures += 1
		printerr("  FAIL: " + message)


func _expect_equal(actual: Variant, expected: Variant, message: String) -> void:
	_checks += 1
	if actual != expected:
		_failures += 1
		printerr("  FAIL: %s (expected %s, got %s)" % [message, expected, actual])


func _remove_tree(path: String) -> void:
	var absolute: String = ProjectSettings.globalize_path(path)
	if not DirAccess.dir_exists_absolute(absolute):
		return
	var directory := DirAccess.open(path)
	if directory == null:
		return
	directory.list_dir_begin()
	var entry: String = directory.get_next()
	while not entry.is_empty():
		var child: String = path.path_join(entry)
		if directory.current_is_dir():
			_remove_tree(child)
		else:
			DirAccess.remove_absolute(ProjectSettings.globalize_path(child))
		entry = directory.get_next()
	directory.list_dir_end()
	DirAccess.remove_absolute(absolute)
