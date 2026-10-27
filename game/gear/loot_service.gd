class_name LootService
extends RefCounted

var _data: PlayerDataManager
var _weapons: WeaponService
var _inventory: InventoryService
var _economy: EconomyService


func _init(data: PlayerDataManager, weapons: WeaponService, inventory: InventoryService, economy: EconomyService) -> void:
	_data = data
	_weapons = weapons
	_inventory = inventory
	_economy = economy


func roll(table_id: String, context_tags: Array, rng: RandomNumberGenerator) -> Dictionary:
	var table: Dictionary = _data.loot_table(table_id)
	if table.is_empty():
		return {"ok": false, "code": "unknown_table"}
	var context: Dictionary = {}
	for tag: Variant in context_tags:
		context[str(tag)] = true
	var grants: Array = []
	var rolls: int = int(table.get("rolls", 1))
	for _roll: int in range(maxi(rolls, 1)):
		var grant: Dictionary = _roll_once(table, context, rng, 0)
		if not grant.is_empty():
			grants.append(grant)
	return {"ok": true, "code": "rolled", "table_id": table_id, "grants": grants}


func grant_loot(life: LifeState, grants: Array, operation_id: String, saves: SaveCoordinator = null) -> Dictionary:
	if life == null or life.player == null:
		return {"ok": false, "code": "missing_player"}
	if life.resolved_operations.has(operation_id):
		return {"ok": true, "code": "already_applied", "operation_id": operation_id}
	var player: PlayerState = life.player
	var backup_inventory: Array = player.inventory.duplicate(true)
	var backup_loadout: Dictionary = player.loadout.duplicate(true)
	var backup_credits: int = int(life.economy.get("credits", 0))
	var granted_items: int = 0
	var granted_credits: int = 0
	for grant: Variant in grants:
		var result: Dictionary = _apply_grant(player, life, grant)
		if not result.get("ok", false):
			player.inventory = backup_inventory
			player.loadout = backup_loadout
			life.economy["credits"] = backup_credits
			return result
		granted_items += int(result.get("items", 0))
		granted_credits += int(result.get("credits", 0))
	life.resolved_operations.append(operation_id)
	if saves != null:
		var saved: Dictionary = saves.save_life(life, life.revision)
		if not saved.get("ok", false):
			player.inventory = backup_inventory
			player.loadout = backup_loadout
			life.economy["credits"] = backup_credits
			life.resolved_operations.erase(operation_id)
			return saved
	return {"ok": true, "code": "loot_granted", "operation_id": operation_id, "items": granted_items, "credits": granted_credits}


func _roll_once(table: Dictionary, context: Dictionary, rng: RandomNumberGenerator, depth: int) -> Dictionary:
	if depth > 8:
		return {}
	var eligible: Array = []
	var total_weight: float = 0.0
	for entry: Variant in table.get("entries", []):
		if _entry_eligible(entry, context):
			eligible.append(entry)
			total_weight += float(entry.get("weight", 0.0))
	if eligible.is_empty() or total_weight <= 0.0:
		return {}
	var cursor: float = rng.randf_range(0.0, total_weight)
	var picked: Dictionary = eligible[0]
	for entry: Variant in eligible:
		cursor -= float(entry.get("weight", 0.0))
		if cursor <= 0.0:
			picked = entry
			break
	var kind: String = str(picked.get("kind", ""))
	if kind == "table":
		var nested: Dictionary = _data.loot_table(str(picked.get("table_id", "")))
		if nested.is_empty():
			return {}
		return _roll_once(nested, context, rng, depth + 1)
	var quantity: int = rng.randi_range(int(picked.get("min_qty", 1)), int(picked.get("max_qty", 1)))
	var grant: Dictionary = {"kind": kind, "quantity": quantity}
	match kind:
		"item":
			grant["id"] = str(picked.get("item_id", ""))
		"weapon":
			grant["id"] = str(picked.get("weapon_id", ""))
		"armor":
			grant["id"] = str(picked.get("armor_id", ""))
		"mod":
			grant["id"] = str(picked.get("mod_id", ""))
		"credits":
			grant["id"] = "credits"
	if kind in ["weapon", "armor"] and picked.has("condition_pool"):
		var pool: Array = picked["condition_pool"]
		grant["condition"] = str(pool[rng.randi_range(0, pool.size() - 1)])
	return grant


func _entry_eligible(entry: Variant, context: Dictionary) -> bool:
	for tag: Variant in Dictionary(entry).get("context_tags", []):
		if not context.has(str(tag)):
			return false
	return true


func _apply_grant(player: PlayerState, life: LifeState, grant: Variant) -> Dictionary:
	if typeof(grant) != TYPE_DICTIONARY:
		return {"ok": false, "code": "invalid_grant"}
	var kind: String = str(grant.get("kind", ""))
	var quantity: int = maxi(int(grant.get("quantity", 0)), 0)
	if quantity <= 0:
		return {"ok": false, "code": "invalid_grant"}
	match kind:
		"credits":
			var added: Dictionary = _economy.add_credits(life, quantity)
			if not added.get("ok", false):
				return added
			return {"ok": true, "code": "grant_applied", "items": 0, "credits": quantity}
		"item":
			var item_id: String = str(grant.get("id", ""))
			if _data.definition_kind(item_id) != "item":
				return {"ok": false, "code": "unknown_item"}
			var added: Dictionary = _inventory.add_item(player, item_id, quantity)
			if not added.get("ok", false):
				return added
			return {"ok": true, "code": "grant_applied", "items": 1, "credits": 0}
		"weapon":
			var weapon_id: String = str(grant.get("id", ""))
			if _data.weapon(weapon_id).is_empty():
				return {"ok": false, "code": "unknown_weapon"}
			if bool(_data.weapon(weapon_id).get("signature", false)):
				return {"ok": false, "code": "signature_not_lootable"}
			for _index: int in range(quantity):
				var created: Dictionary = _weapons.create_instance(player, weapon_id, str(grant.get("condition", "")))
				if not created.get("ok", false):
					return created
			return {"ok": true, "code": "grant_applied", "items": quantity, "credits": 0}
		"armor", "mod":
			var definition_id: String = str(grant.get("id", ""))
			if _data.definition_kind(definition_id) not in ["armor", "mod"]:
				return {"ok": false, "code": "unknown_definition"}
			for _index: int in range(quantity):
				player.inventory.append({"instance_id": LifeState.create_id(), "definition_id": definition_id, "quantity": 1, "condition": str(grant.get("condition", str(_data.item(definition_id).get("condition", "good"))))})
			return {"ok": true, "code": "grant_applied", "items": quantity, "credits": 0}
	return {"ok": false, "code": "unknown_grant_kind"}
