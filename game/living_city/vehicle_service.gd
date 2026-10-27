class_name VehicleService
extends RefCounted

var _data: LivingCityData
var _economy: EconomyService
var _travel: TravelService
var _saves: SaveCoordinator
var _events: EventHub


func _init(data: LivingCityData, economy: EconomyService, travel: TravelService, saves: SaveCoordinator, events: EventHub = null) -> void:
	_data = data
	_travel = travel
	_travel.bind_city_data(data)
	_economy = economy
	_saves = saves
	_events = events


func buy(life: LifeState, vehicle_id: String, operation_id: String = "") -> Dictionary:
	var definition_value: Dictionary = _data.vehicle(vehicle_id)
	if life == null or definition_value.is_empty():
		return {"ok": false, "code": "unknown_vehicle"}
	if life.vehicles.has(vehicle_id):
		return {"ok": true, "code": "already_owned", "vehicle_id": vehicle_id}
	if operation_id.is_empty():
		operation_id = LifeState.create_id()
	if life.resolved_operations.has(operation_id):
		return {"ok": true, "code": "already_completed", "vehicle_id": vehicle_id}
	var price: int = int(definition_value.get("price", 0))
	if _economy.credits(life) < price:
		return {"ok": false, "code": "insufficient_credits"}
	var previous_economy: Dictionary = life.economy.duplicate(true)
	var previous_vehicles: Array = life.vehicles.duplicate(true)
	var previous_travel: Dictionary = life.player.world.travel.duplicate(true)
	var previous_operations: Array[String] = life.resolved_operations.duplicate()
	_economy.spend_credits(life, price)
	life.vehicles.append(vehicle_id)
	_travel.register_owned_vehicle(life, vehicle_id)
	life.resolved_operations.append(operation_id)
	var saved: Dictionary = _saves.save_life(life, life.revision)
	if not saved.get("ok", false):
		life.economy = previous_economy
		life.vehicles = previous_vehicles
		life.player.world.travel = previous_travel
		life.resolved_operations = previous_operations
		return saved
	_publish("vehicle_purchased", {"vehicle_id": vehicle_id, "sector_id": "sector_port", "credits": price})
	return {"ok": true, "code": "purchased", "vehicle_id": vehicle_id, "credits": price, "travel_fare": 0}


func owned(life: LifeState) -> Array:
	var result: Array = []
	for vehicle_id: Variant in life.vehicles:
		result.append(_data.vehicle(str(vehicle_id)))
	return result


func _publish(event_name: StringName, payload: Dictionary) -> void:
	if _events != null:
		_events.publish(event_name, payload)
