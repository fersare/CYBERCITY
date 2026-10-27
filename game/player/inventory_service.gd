class_name InventoryService
extends RefCounted

var _data: PlayerDataManager


func _init(data: PlayerDataManager) -> void:
	_data = data


func add_item(player: PlayerState, item_id: String, quantity: int = 1) -> Dictionary:
	var definition: Dictionary = _data.item(item_id)
	if definition.is_empty():
		return {"ok": false, "code": "unknown_item"}
	if quantity <= 0:
		return {"ok": false, "code": "invalid_quantity"}
	var granted: int = 0
	var last_instance: String = ""
	if bool(definition.get("stackable", false)):
		var remaining: int = quantity
		for entry: Variant in player.inventory:
			if remaining <= 0:
				break
			var instance: Dictionary = entry
			if str(instance.get("definition_id", "")) == item_id:
				var room: int = int(definition.get("max_stack", 1)) - int(instance.get("quantity", 0))
				if room > 0:
					var moved: int = mini(room, remaining)
					instance["quantity"] = int(instance.get("quantity", 0)) + moved
					remaining -= moved
					granted += moved
					last_instance = str(instance.get("instance_id", ""))
		while remaining > 0:
			var moved: int = mini(int(definition.get("max_stack", 1)), remaining)
			last_instance = LifeState.create_id()
			player.inventory.append({"instance_id": last_instance, "definition_id": item_id, "quantity": moved, "condition": str(definition.get("condition", "good"))})
			remaining -= moved
			granted += moved
	else:
		for _index: int in range(quantity):
			last_instance = LifeState.create_id()
			player.inventory.append({"instance_id": last_instance, "definition_id": item_id, "quantity": 1, "condition": str(definition.get("condition", "good"))})
			granted += 1
	return {"ok": true, "code": "item_added", "instance_id": last_instance, "quantity": granted}


func remove_item(player: PlayerState, instance_id: String, quantity: int = 1) -> Dictionary:
	if quantity <= 0:
		return {"ok": false, "code": "invalid_quantity"}
	var index: int = _find_index(player, instance_id)
	if index < 0:
		return {"ok": false, "code": "instance_not_found"}
	var instance: Dictionary = player.inventory[index]
	if int(instance.get("quantity", 0)) < quantity:
		return {"ok": false, "code": "insufficient_quantity"}
	instance["quantity"] = int(instance.get("quantity", 0)) - quantity
	if int(instance.get("quantity", 0)) <= 0:
		player.inventory.remove_at(index)
	return {"ok": true, "code": "item_removed", "instance_id": instance_id, "quantity": quantity}


func equip(player: PlayerState, instance_id: String, slot: String) -> Dictionary:
	var index: int = _find_index(player, instance_id)
	if index < 0:
		return {"ok": false, "code": "instance_not_found"}
	var instance: Dictionary = player.inventory[index]
	var definition: Dictionary = _data.item(str(instance.get("definition_id", "")))
	if definition.is_empty():
		return {"ok": false, "code": "unknown_item"}
	if not Array(definition.get("slots", [])).has(slot):
		return {"ok": false, "code": "cannot_equip"}
	player.inventory.remove_at(index)
	if player.loadout.has(slot):
		player.inventory.append(player.loadout[slot])
	player.loadout[slot] = instance
	return {"ok": true, "code": "equipped", "instance_id": instance_id, "slot": slot}


func unequip(player: PlayerState, slot: String) -> Dictionary:
	if not player.loadout.has(slot):
		return {"ok": false, "code": "slot_empty"}
	var instance: Dictionary = player.loadout[slot]
	player.loadout.erase(slot)
	player.inventory.append(instance)
	return {"ok": true, "code": "unequipped", "instance_id": str(instance.get("instance_id", "")), "slot": slot}


func use_consumable(player: PlayerState, instance_id: String) -> Dictionary:
	var index: int = _find_index(player, instance_id)
	if index < 0:
		return {"ok": false, "code": "instance_not_found"}
	var instance: Dictionary = player.inventory[index]
	var definition: Dictionary = _data.item(str(instance.get("definition_id", "")))
	if definition.is_empty():
		return {"ok": false, "code": "unknown_item"}
	if str(definition.get("category", "")) != "consumable":
		return {"ok": false, "code": "not_consumable"}
	instance["quantity"] = int(instance.get("quantity", 0)) - 1
	if int(instance.get("quantity", 0)) <= 0:
		player.inventory.remove_at(index)
	return {"ok": true, "code": "consumable_used", "instance_id": instance_id, "effect": Dictionary(definition.get("effect", {})).duplicate(true)}


func _find_index(player: PlayerState, instance_id: String) -> int:
	for index: int in range(player.inventory.size()):
		if str(Dictionary(player.inventory[index]).get("instance_id", "")) == instance_id:
			return index
	return -1
