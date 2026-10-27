class_name MarketService
extends RefCounted

const DAY_MINUTES: int = 1440

var _data: LivingCityData
var _player_data: PlayerDataManager
var _inventory: InventoryService
var _economy: EconomyService
var _saves: SaveCoordinator
var _events: EventHub


func _init(data: LivingCityData, player_data: PlayerDataManager, inventory: InventoryService, economy: EconomyService, saves: SaveCoordinator, events: EventHub = null) -> void:
	_data = data
	_player_data = player_data
	_inventory = inventory
	_economy = economy
	_saves = saves
	_events = events


func initialize(life: LifeState) -> void:
	if not life.markets is Dictionary:
		life.markets = {}
	if not life.markets.get("stock", {}) is Dictionary:
		life.markets["stock"] = {}
	if not life.markets.get("price_modifiers", {}) is Dictionary:
		life.markets["price_modifiers"] = {}
	if int(life.markets.get("day", -1)) < 0:
		_refresh_day(life, life.total_minutes / DAY_MINUTES)


func process_until(life: LifeState, target_minutes: int) -> Dictionary:
	initialize(life)
	var day: int = target_minutes / DAY_MINUTES
	if int(life.markets.get("day", -1)) < day:
		_refresh_day(life, day)
	return {"ok": true, "code": "processed", "day": day}


func vendors_at(location_id: String) -> Array:
	var result: Array = []
	for value: Variant in _data.all("vendors"):
		var vendor_value: Dictionary = Dictionary(value)
		if str(vendor_value.get("location_id", "")) == location_id:
			result.append(vendor_value.duplicate(true))
	return result


func catalog(life: LifeState, vendor_id: String) -> Array:
	initialize(life)
	var vendor_value: Dictionary = _data.vendor(vendor_id)
	var result: Array = []
	var stocks: Dictionary = Dictionary(life.markets.get("stock", {}))
	var modifiers: Dictionary = Dictionary(life.markets.get("price_modifiers", {}))
	var neighborhood_discount := HousingCatalog.vendor_discount(life,vendor_id)
	for offer_value: Variant in vendor_value.get("offers", []):
		var offer: Dictionary = Dictionary(offer_value).duplicate(true)
		var item_id: String = str(offer.get("item_id", ""))
		offer["stock"] = int(stocks.get(_stock_key(vendor_id, item_id), 0))
		offer["price"] = maxi(1, int(round(float(offer.get("price", 1)) * float(modifiers.get(vendor_id, 1.0))*(1.0-neighborhood_discount))))
		offer["neighborhood_discount"]=int(round(neighborhood_discount*100))
		offer["definition"] = _player_data.item(item_id)
		result.append(offer)
	return result


func buy(life: LifeState, vendor_id: String, item_id: String, quantity: int, operation_id: String = "") -> Dictionary:
	if life == null or quantity <= 0 or _data.vendor(vendor_id).is_empty():
		return {"ok": false, "code": "invalid_purchase"}
	if operation_id.is_empty():
		operation_id = LifeState.create_id()
	if life.resolved_operations.has(operation_id):
		return {"ok": true, "code": "already_completed"}
	var selected: Dictionary = {}
	for offer_value: Variant in catalog(life, vendor_id):
		if str(Dictionary(offer_value).get("item_id", "")) == item_id:
			selected = Dictionary(offer_value)
			break
	if selected.is_empty() or int(selected.get("stock", 0)) < quantity:
		return {"ok": false, "code": "out_of_stock"}
	var total: int = int(selected.get("price", 0)) * quantity
	if _economy.credits(life) < total:
		return {"ok": false, "code": "insufficient_credits"}
	var previous_economy: Dictionary = life.economy.duplicate(true)
	var previous_inventory: Array = life.player.inventory.duplicate(true)
	var previous_markets: Dictionary = life.markets.duplicate(true)
	var previous_operations: Array[String] = life.resolved_operations.duplicate()
	_economy.spend_credits(life, total)
	var granted: Dictionary = _inventory.add_item(life.player, item_id, quantity)
	if not granted.get("ok", false):
		life.economy = previous_economy
		life.player.inventory = previous_inventory
		return granted
	var stocks: Dictionary = Dictionary(life.markets["stock"])
	var key: String = _stock_key(vendor_id, item_id)
	stocks[key] = int(stocks.get(key, 0)) - quantity
	life.markets["stock"] = stocks
	life.resolved_operations.append(operation_id)
	var saved: Dictionary = _saves.save_life(life, life.revision)
	if not saved.get("ok", false):
		life.economy = previous_economy
		life.player.inventory = previous_inventory
		life.markets = previous_markets
		life.resolved_operations = previous_operations
		return saved
	_publish("market_purchase", {"vendor_id": vendor_id, "item_id": item_id, "quantity": quantity, "credits": total})
	return {"ok": true, "code": "purchased", "item_id": item_id, "quantity": quantity, "credits": total}


func _refresh_day(life: LifeState, day: int) -> void:
	var stocks: Dictionary = {}
	var modifiers: Dictionary = {}
	for vendor_value: Variant in _data.all("vendors"):
		var vendor_data: Dictionary = Dictionary(vendor_value)
		var vendor_id: String = str(vendor_data.get("vendor_id", ""))
		var fluctuation: float = float(_stable_roll(life.world_seed, day, vendor_id, 21) - 10) / 100.0
		modifiers[vendor_id] = 1.0 + fluctuation
		for offer_value: Variant in vendor_data.get("offers", []):
			var offer: Dictionary = Dictionary(offer_value)
			var base_stock: int = int(offer.get("stock", 0))
			var available: int = maxi(0, base_stock + _stable_roll(life.world_seed, day, str(offer.get("item_id", "")), 3) - 1)
			stocks[_stock_key(vendor_id, str(offer.get("item_id", "")))] = available
	life.markets = {"day": day, "stock": stocks, "price_modifiers": modifiers}
	_publish("market_refreshed", {"day": day})


func _stable_roll(seed_value: int, day: int, salt: String, modulus: int) -> int:
	var value: int = seed_value ^ (day * 1103515245)
	for byte: int in salt.to_utf8_buffer():
		value = (value ^ byte) * 16777619
	return posmod(value, maxi(modulus, 1))


func _stock_key(vendor_id: String, item_id: String) -> String:
	return vendor_id + ":" + item_id


func _publish(event_name: StringName, payload: Dictionary) -> void:
	if _events != null:
		_events.publish(event_name, payload)
