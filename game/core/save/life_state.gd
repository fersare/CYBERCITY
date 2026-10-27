class_name LifeState
extends RefCounted

var life_id: String = ""
var revision: int = 0
var total_minutes: int = 8 * 60
var world_seed: int = 0
var rng_streams: Dictionary = {}
var resolved_operations: Array[String] = []
var metadata: Dictionary = {}
var economy: Dictionary = {"credits": 0}
var news: Dictionary = {}
var missions: Dictionary = {}
var notifications: Array = []
var crew: Dictionary = {}
var properties: Array = []
var vehicles: Array = []
var reputation: Dictionary = {}
var markets: Dictionary = {}
var social: Dictionary = {}
var world_director: Dictionary = {}
var player: PlayerState
var active_encounter: Variant = null
var _preserved: Dictionary = {}


static func create_new(seed_value: int = 0) -> LifeState:
	var life := LifeState.new()
	life.life_id = create_id()
	life.world_seed = seed_value if seed_value != 0 else int(Time.get_unix_time_from_system())
	life.metadata = {"status": "active", "phase": 8, "gameplay_state_version": 2}
	life.economy = {"credits": 0}
	life.news = {"published": {}, "normal_history": [], "last_daily_tick": -1}
	life.missions = {"states": {}, "tracked_id": ""}
	life.notifications = []
	life.crew = {"active": [], "leader_id": "protagonist", "affinity": {}}
	life.properties = []
	life.vehicles = []
	life.reputation = {"global": 0, "factions": {}, "heat": 0}
	life.markets = {"day": -1, "stock": {}, "price_modifiers": {}}
	life.social = {"posts": [], "contacts": {}, "responses": []}
	life.world_director = {"last_daily_tick": -1, "last_weather_tick": -1, "sectors": {}, "active_events": []}
	life.player = PlayerState.create_default()
	return life


static func create_id() -> String:
	var crypto := Crypto.new()
	var bytes: PackedByteArray = crypto.generate_random_bytes(16)
	bytes[6] = (bytes[6] & 15) | 64
	bytes[8] = (bytes[8] & 63) | 128
	var hex: String = bytes.hex_encode()
	return "%s-%s-%s-%s-%s" % [hex.substr(0, 8), hex.substr(8, 4), hex.substr(12, 4), hex.substr(16, 4), hex.substr(20, 12)]


func to_dict() -> Dictionary:
	var player_data: Dictionary = player.to_dict() if player != null else {}
	var metadata_payload: Dictionary = metadata.duplicate(true)
	metadata_payload["world_seed"] = world_seed
	var result: Dictionary = {
		"identity": {"life_id": life_id},
		"protagonist": player_data.get("protagonist", {}),
		"progression": player_data.get("progression", {}),
		"inventory": player_data.get("inventory", []),
		"loadout": player_data.get("loadout", {}),
		"neural": player_data.get("neural", {}),
		"world": player_data.get("world", {}),
		"crew_references": [],
		"factions": {},
		"economy": economy.duplicate(true),
		"news": news.duplicate(true),
		"missions": missions.duplicate(true),
		"notifications": notifications.duplicate(true),
		"crew": crew.duplicate(true),
		"properties": properties.duplicate(true),
		"vehicles": vehicles.duplicate(true),
		"reputation": reputation.duplicate(true),
		"markets": markets.duplicate(true),
		"social": social.duplicate(true),
		"world_director": world_director.duplicate(true),
		"time": {"total_minutes": total_minutes},
		"rng_streams": rng_streams.duplicate(true),
		"resolved_operations": resolved_operations.duplicate(),
		"active_encounter": active_encounter.duplicate(true) if active_encounter is Dictionary else null,
		"metadata": metadata_payload,
	}
	for key: Variant in _preserved:
		if key not in ["identity", "protagonist", "progression", "inventory", "loadout", "neural", "world", "economy", "news", "missions", "notifications", "crew", "properties", "vehicles", "reputation", "markets", "social", "world_director", "time", "rng_streams", "resolved_operations", "active_encounter", "metadata"]:
			result[key] = _preserved[key]
	return result


static func from_dict(data: Dictionary, envelope_life_id: String, envelope_revision: int) -> LifeState:
	var life := LifeState.new()
	life._preserved = data.duplicate(true)
	var identity: Dictionary = data.get("identity", {})
	life.life_id = str(identity.get("life_id", envelope_life_id))
	life.revision = envelope_revision
	var time_data: Dictionary = data.get("time", {})
	life.total_minutes = maxi(int(time_data.get("total_minutes", 8 * 60)), 0)
	var metadata_data: Dictionary = data.get("metadata", {})
	life.world_seed = int(metadata_data.get("world_seed", 0))
	life.metadata = metadata_data.duplicate(true)
	life.economy = Dictionary(data.get("economy", {"credits": 0})).duplicate(true)
	if life.economy.get("credits") == null:
		life.economy["credits"] = 0
	life.news = Dictionary(data.get("news", {"published": {}, "normal_history": [], "last_daily_tick": -1})).duplicate(true)
	life.missions = Dictionary(data.get("missions", {"states": {}, "tracked_id": ""})).duplicate(true)
	life.notifications = Array(data.get("notifications", [])).duplicate(true)
	life.crew = Dictionary(data.get("crew", {"active": [], "leader_id": "protagonist", "affinity": {}})).duplicate(true)
	life.properties = Array(data.get("properties", [])).duplicate(true)
	life.vehicles = Array(data.get("vehicles", [])).duplicate(true)
	life.reputation = Dictionary(data.get("reputation", {"global": 0, "factions": {}, "heat": 0})).duplicate(true)
	life.markets = Dictionary(data.get("markets", {"day": -1, "stock": {}, "price_modifiers": {}})).duplicate(true)
	life.social = Dictionary(data.get("social", {"posts": [], "contacts": {}, "responses": []})).duplicate(true)
	life.world_director = Dictionary(data.get("world_director", {"last_daily_tick": -1, "last_weather_tick": -1, "sectors": {}, "active_events": []})).duplicate(true)
	if data.get("active_encounter") is Dictionary:
		life.active_encounter = Dictionary(data["active_encounter"]).duplicate(true)
	life.player = PlayerState.from_dict({
		"protagonist": data.get("protagonist", {}),
		"progression": data.get("progression", {}),
		"inventory": data.get("inventory", []),
		"loadout": data.get("loadout", {}),
		"neural": data.get("neural", {}),
		"world": data.get("world", {}),
	})
	life.rng_streams = Dictionary(data.get("rng_streams", {})).duplicate(true)
	for operation: Variant in data.get("resolved_operations", []):
		life.resolved_operations.append(str(operation))
	return life
