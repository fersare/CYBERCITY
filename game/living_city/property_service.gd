class_name PropertyService
extends RefCounted

var _data: LivingCityData
var _economy: EconomyService
var _saves: SaveCoordinator
var _events: EventHub


func _init(data: LivingCityData, economy: EconomyService, saves: SaveCoordinator, events: EventHub = null) -> void:
	_data = data
	_economy = economy
	_saves = saves
	_events = events


func buy(life: LifeState, property_id: String, operation_id: String = "") -> Dictionary:
	var definition_value: Dictionary = _data.property(property_id)
	if life == null or definition_value.is_empty():
		return {"ok": false, "code": "unknown_property"}
	if life.properties.has(property_id):
		return {"ok": true, "code": "already_owned", "property_id": property_id}
	if operation_id.is_empty():
		operation_id = LifeState.create_id()
	if life.resolved_operations.has(operation_id):
		return {"ok": true, "code": "already_completed", "property_id": property_id}
	var price: int = int(definition_value.get("price", 0))
	if _economy.credits(life) < price:
		return {"ok": false, "code": "insufficient_credits"}
	var previous_economy: Dictionary = life.economy.duplicate(true)
	var previous_properties: Array = life.properties.duplicate(true)
	var previous_operations: Array[String] = life.resolved_operations.duplicate()
	_economy.spend_credits(life, price)
	life.properties.append(property_id)
	life.resolved_operations.append(operation_id)
	var saved: Dictionary = _saves.save_life(life, life.revision)
	if not saved.get("ok", false):
		life.economy = previous_economy
		life.properties = previous_properties
		life.resolved_operations = previous_operations
		return saved
	_publish("property_purchased", {"property_id": property_id, "sector_id": definition_value.get("sector_id", ""), "credits": price})
	return {"ok": true, "code": "purchased", "property_id": property_id, "credits": price}


func owned(life: LifeState) -> Array:
	var result: Array = []
	for property_id: Variant in life.properties:
		result.append(_data.property(str(property_id)))
	return result


func _publish(event_name: StringName, payload: Dictionary) -> void:
	if _events != null:
		_events.publish(event_name, payload)
