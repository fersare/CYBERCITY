class_name CraftingService
extends RefCounted

var _data: PlayerDataManager
var _inventory: InventoryService
var _economy: EconomyService


func _init(data: PlayerDataManager, inventory: InventoryService, economy: EconomyService) -> void:
	_data = data
	_inventory = inventory
	_economy = economy


func craft(player: PlayerState, life: LifeState, recipe_id: String) -> Dictionary:
	var recipe: Dictionary = _data.recipe(recipe_id)
	if recipe.is_empty():
		return {"ok": false, "code": "unknown_recipe"}
	var credits_cost: int = int(recipe.get("credits_cost", 0))
	if _economy.credits(life) < credits_cost:
		return {"ok": false, "code": "insufficient_credits"}
	for material_id: Variant in Dictionary(recipe.get("inputs", {})).keys():
		if _reserve_quantity(player, str(material_id)) < int(recipe["inputs"][material_id]):
			return {"ok": false, "code": "missing_materials"}
	if credits_cost > 0:
		_economy.spend_credits(life, credits_cost)
	for material_id: Variant in Dictionary(recipe.get("inputs", {})).keys():
		_consume(player, str(material_id), int(recipe["inputs"][material_id]))
	for output: Variant in recipe.get("outputs", []):
		_inventory.add_item(player, str(output.get("item_id", "")), int(output.get("quantity", 1)))
	return {"ok": true, "code": "crafted", "recipe_id": recipe_id}


func repair(player: PlayerState, life: LifeState, instance_id: String) -> Dictionary:
	var location: Dictionary = _locate_instance(player, instance_id)
	if location.is_empty():
		return {"ok": false, "code": "instance_not_found"}
	var instance: Dictionary = location["instance"]
	if _data.weapon(str(instance.get("definition_id", ""))).is_empty():
		return {"ok": false, "code": "cannot_repair"}
	var wear: int = int(instance.get("wear", 0))
	if wear <= 0:
		return {"ok": false, "code": "nothing_to_repair"}
	var config: Dictionary = _data.repair_config()
	var restored: int = mini(int(config.get("wear_restored", 25)), wear)
	var credits_cost: int = restored * int(config.get("credits_per_wear_point", 0))
	var material_id: String = str(config.get("material_item_id", ""))
	var material_qty: int = int(config.get("material_per_repair", 1))
	if _economy.credits(life) < credits_cost:
		return {"ok": false, "code": "insufficient_credits"}
	if _reserve_quantity(player, material_id) < material_qty:
		return {"ok": false, "code": "missing_materials"}
	if credits_cost > 0:
		_economy.spend_credits(life, credits_cost)
	_consume(player, material_id, material_qty)
	instance["wear"] = wear - restored
	return {"ok": true, "code": "repaired", "instance_id": instance_id, "wear": wear - restored}


func dismantle(player: PlayerState, instance_id: String) -> Dictionary:
	var location: Dictionary = _locate_instance(player, instance_id)
	if location.is_empty():
		return {"ok": false, "code": "instance_not_found"}
	var definition_id: String = str(location["instance"].get("definition_id", ""))
	var definition: Dictionary = _data.weapon(definition_id)
	if definition.is_empty():
		definition = _data.armor_piece(definition_id)
	if definition.is_empty():
		return {"ok": false, "code": "cannot_dismantle"}
	_remove_instance(player, location)
	var yields: Dictionary = _data.dismantle_yield().get(str(definition.get("quality", "")), {})
	for material_id: Variant in yields.keys():
		_inventory.add_item(player, str(material_id), int(yields[material_id]))
	for slot: Variant in Dictionary(location["instance"].get("mods", {})).keys():
		player.inventory.append(location["instance"]["mods"][slot])
	var ammo_item_id: String = str(definition.get("ammo_item_id", ""))
	var ammo_loaded: int = int(location["instance"].get("ammo_loaded", 0))
	if not ammo_item_id.is_empty() and ammo_loaded > 0:
		_inventory.add_item(player, ammo_item_id, ammo_loaded)
	return {"ok": true, "code": "dismantled", "instance_id": instance_id}


func _locate_instance(player: PlayerState, instance_id: String) -> Dictionary:
	for entry: Variant in player.inventory:
		var candidate: Dictionary = entry
		if str(candidate.get("instance_id", "")) == instance_id:
			return {"instance": candidate, "equipped": false}
	for slot: Variant in player.loadout.keys():
		var equipped: Dictionary = player.loadout[slot]
		if str(equipped.get("instance_id", "")) == instance_id:
			return {"instance": equipped, "equipped": true, "slot": str(slot)}
	return {}


func _remove_instance(player: PlayerState, location: Dictionary) -> void:
	if bool(location.get("equipped", false)):
		player.loadout.erase(str(location.get("slot", "")))
		return
	for index: int in range(player.inventory.size()):
		if str(Dictionary(player.inventory[index]).get("instance_id", "")) == str(location["instance"].get("instance_id", "")):
			player.inventory.remove_at(index)
			return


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
