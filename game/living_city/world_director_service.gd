class_name WorldDirectorService
extends RefCounted

const DAY_MINUTES: int = 1440
const WEATHER_INTERVAL: int = 360
const SECTORS: Array[String] = ["sector_street", "sector_corporate", "sector_industrial", "sector_port"]
const WEATHER_IDS: Array[String] = ["clear", "rain", "fog", "storm", "blackout"]

var _data: LivingCityData
var _events: EventHub


func _init(data: LivingCityData, events: EventHub = null) -> void:
	_data = data
	_events = events


func initialize(life: LifeState) -> void:
	if life == null:
		return
	if not life.world_director is Dictionary:
		life.world_director = {}
	var sectors: Dictionary = Dictionary(life.world_director.get("sectors", {}))
	for index: int in range(SECTORS.size()):
		var sector_id: String = SECTORS[index]
		if not sectors.has(sector_id):
			sectors[sector_id] = {
				"security": 42 + index * 9,
				"crime": 58 - index * 5,
				"infrastructure": 48 + index * 6,
				"supply": 55,
				"unrest": 35 + index * 4,
				"influence": 50,
				"weather": "clear",
				"weather_since": life.total_minutes,
			}
	life.world_director["sectors"] = sectors
	if not life.world_director.has("last_daily_tick"):
		life.world_director["last_daily_tick"] = life.total_minutes / DAY_MINUTES
	if not life.world_director.has("last_weather_tick"):
		life.world_director["last_weather_tick"] = life.total_minutes / WEATHER_INTERVAL
	if not life.world_director.get("active_events", []) is Array:
		life.world_director["active_events"] = []


func process_until(life: LifeState, target_minutes: int) -> Dictionary:
	initialize(life)
	var results: Array = []
	var target_day: int = target_minutes / DAY_MINUTES
	var last_day: int = int(life.world_director.get("last_daily_tick", -1))
	while last_day < target_day:
		last_day += 1
		results.append_array(_daily_tick(life, last_day))
	life.world_director["last_daily_tick"] = target_day
	var target_weather_tick: int = target_minutes / WEATHER_INTERVAL
	var last_weather_tick: int = int(life.world_director.get("last_weather_tick", -1))
	while last_weather_tick < target_weather_tick:
		last_weather_tick += 1
		results.append_array(_weather_tick(life, last_weather_tick))
	life.world_director["last_weather_tick"] = target_weather_tick
	return {"ok": true, "code": "processed", "events": results}


func sector_state(life: LifeState, sector_id: String) -> Dictionary:
	initialize(life)
	return Dictionary(Dictionary(life.world_director.get("sectors", {})).get(sector_id, {})).duplicate(true)


func weather_id(life: LifeState, sector_id: String) -> String:
	return str(sector_state(life, sector_id).get("weather", "clear"))


func weather_definition(life: LifeState, sector_id: String) -> Dictionary:
	return _data.weather(weather_id(life, sector_id))


func route_modifiers(life: LifeState, sector_id: String, mode_id: String) -> Dictionary:
	var definition: Dictionary = weather_definition(life, sector_id)
	var time_multiplier: float = float(definition.get("metro_time", 1.0)) if mode_id == "metro" else float(definition.get("surface_time", 1.0))
	return {
		"weather_id": str(definition.get("weather_id", "clear")),
		"time_multiplier": time_multiplier,
		"risk_multiplier": float(definition.get("risk", 1.0)),
		"confidence": float(definition.get("confidence", 1.0)),
		"unlocks_underground": bool(definition.get("unlocks_underground", false)),
	}


func record_event(life: LifeState, event_name: StringName, payload: Dictionary) -> void:
	if life == null:
		return
	initialize(life)
	var sector_id: String = str(payload.get("sector_id", ""))
	if sector_id.is_empty() and payload.has("destination_sector"):
		sector_id = str(payload.get("destination_sector", ""))
	if sector_id not in SECTORS:
		return
	var sectors: Dictionary = Dictionary(life.world_director["sectors"])
	var state: Dictionary = Dictionary(sectors[sector_id])
	match str(event_name):
		"mission_resolved":
			state["unrest"] = clampi(int(state.get("unrest", 50)) - 2, 0, 100)
			state["influence"] = clampi(int(state.get("influence", 50)) + 1, 0, 100)
		"property_purchased":
			state["infrastructure"] = clampi(int(state.get("infrastructure", 50)) + 1, 0, 100)
		"vehicle_purchased":
			state["supply"] = clampi(int(state.get("supply", 50)) - 1, 0, 100)
		"travel_completed":
			state["security"] = clampi(int(state.get("security", 50)) + (1 if int(payload.get("risk", 0)) <= 10 else -1), 0, 100)
	sectors[sector_id] = state
	life.world_director["sectors"] = sectors


func _daily_tick(life: LifeState, day: int) -> Array:
	var sectors: Dictionary = Dictionary(life.world_director["sectors"])
	var generated: Array = []
	for index: int in range(SECTORS.size()):
		var sector_id: String = SECTORS[index]
		var state: Dictionary = Dictionary(sectors[sector_id])
		var pulse: int = _stable_roll(life.world_seed, day, index, 5) - 2
		state["crime"] = clampi(int(state.get("crime", 50)) + pulse, 0, 100)
		state["unrest"] = clampi(int(state.get("unrest", 50)) + _stable_roll(life.world_seed, day, index + 11, 3) - 1, 0, 100)
		state["supply"] = clampi(int(state.get("supply", 50)) + _stable_roll(life.world_seed, day, index + 23, 5) - 2, 0, 100)
		sectors[sector_id] = state
		if abs(pulse) >= 2:
			generated.append({"event_type": "district_shift", "sector_id": sector_id, "day": day, "delta": pulse})
	life.world_director["sectors"] = sectors
	for event: Variant in generated:
		_publish("world_director_event", Dictionary(event))
	return generated


func _weather_tick(life: LifeState, tick: int) -> Array:
	var sectors: Dictionary = Dictionary(life.world_director["sectors"])
	var changed: Array = []
	for index: int in range(SECTORS.size()):
		var sector_id: String = SECTORS[index]
		var state: Dictionary = Dictionary(sectors[sector_id])
		var previous: String = str(state.get("weather", "clear"))
		var roll: int = _stable_roll(life.world_seed, tick, index + 47, 100)
		var next: String = "clear"
		if roll >= 88:
			next = "blackout"
		elif roll >= 72:
			next = "storm"
		elif roll >= 47:
			next = "fog"
		elif roll >= 20:
			next = "rain"
		if next != previous:
			state["weather"] = next
			state["weather_since"] = tick * WEATHER_INTERVAL
			changed.append({"event_type": "weather_changed", "sector_id": sector_id, "from": previous, "to": next, "tick": tick})
		sectors[sector_id] = state
	life.world_director["sectors"] = sectors
	for event: Variant in changed:
		_publish("weather_changed", Dictionary(event))
	return changed


func _stable_roll(seed_value: int, tick: int, salt: int, modulus: int) -> int:
	var value: int = abs(int(seed_value) ^ (tick * 1103515245) ^ (salt * 2654435761))
	return value % maxi(modulus, 1)


func _publish(event_name: StringName, payload: Dictionary) -> void:
	if _events != null:
		_events.publish(event_name, payload)
