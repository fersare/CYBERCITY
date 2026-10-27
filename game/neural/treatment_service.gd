class_name TreatmentService
extends RefCounted

var _data: PlayerDataManager
var _inventory: InventoryService
var _economy: EconomyService


func _init(data: PlayerDataManager, inventory: InventoryService, economy: EconomyService) -> void:
	_data = data
	_inventory = inventory
	_economy = economy


func apply(player: PlayerState, life: LifeState, treatment_id: String, clinic_id: String = "") -> Dictionary:
	var treatment: Dictionary = _data.treatment(treatment_id)
	if treatment.is_empty():
		return {"ok": false, "code": "unknown_treatment"}
	if bool(treatment.get("clinic_required", false)) and clinic_id.is_empty():
		return {"ok": false, "code": "clinic_required"}
	var clinic: Dictionary = _data.clinic(clinic_id) if not clinic_id.is_empty() else {}
	if not clinic_id.is_empty() and clinic.is_empty():
		return {"ok": false, "code": "unknown_clinic"}
	if not clinic.is_empty():
		var allowed: Array = treatment.get("clinics", [])
		if not allowed.is_empty() and not allowed.has(clinic_id):
			return {"ok": false, "code": "clinic_not_offered"}
		var services: Array = clinic.get("services", [])
		if not services.has("all") and not services.has(treatment_id):
			return {"ok": false, "code": "clinic_not_offered"}
	var credits_cost: int = int(treatment.get("credits_cost", 0))
	if _economy.credits(life) < credits_cost:
		return {"ok": false, "code": "insufficient_credits"}
	for material_id: Variant in Dictionary(treatment.get("material_costs", {})).keys():
		if _reserve_quantity(player, str(material_id)) < int(treatment["material_costs"][material_id]):
			return {"ok": false, "code": "missing_materials"}
	for item_id: Variant in Dictionary(treatment.get("item_costs", {})).keys():
		if _reserve_quantity(player, str(item_id)) < int(treatment["item_costs"][item_id]):
			return {"ok": false, "code": "missing_item"}
	if credits_cost > 0:
		_economy.spend_credits(life, credits_cost)
	for material_id: Variant in Dictionary(treatment.get("material_costs", {})).keys():
		_consume(player, str(material_id), int(treatment["material_costs"][material_id]))
	for item_id: Variant in Dictionary(treatment.get("item_costs", {})).keys():
		_consume(player, str(item_id), int(treatment["item_costs"][item_id]))
	player.neural.stress = clampf(player.neural.stress + float(treatment.get("stress_delta", 0.0)), 0.0, 100.0)
	var degradation: float = player.neural.degradation + float(treatment.get("degradation_delta", 0.0))
	var floor_value: int = int(treatment.get("degradation_floor", -1))
	if float(treatment.get("degradation_delta", 0.0)) < 0.0 and floor_value >= 0:
		degradation = maxf(degradation, minf(player.neural.degradation,float(floor_value)))
	player.neural.degradation = clampf(degradation, 0.0, 100.0)
	return {"ok": true, "code": "treatment_applied", "treatment_id": treatment_id}


func _reserve_quantity(player: PlayerState, item_id: String) -> int:
	var total: int = 0
	for entry: Variant in player.inventory:
		if str(Dictionary(entry).get("definition_id", "")) == item_id:
			total += int(Dictionary(entry).get("quantity", 0))
	return total


func _consume(player: PlayerState, item_id: String, quantity: int) -> void:
	var remaining: int = quantity
	for index: int in range(player.inventory.size() - 1, -1, -1):
		if remaining <= 0:
			break
		var entry: Dictionary = player.inventory[index]
		if str(entry.get("definition_id", "")) != item_id:
			continue
		var taken: int = mini(int(entry.get("quantity", 0)), remaining)
		entry["quantity"] = int(entry.get("quantity", 0)) - taken
		remaining -= taken
		if int(entry.get("quantity", 0)) <= 0:
			player.inventory.remove_at(index)
