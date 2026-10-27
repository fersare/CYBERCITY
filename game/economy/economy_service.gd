class_name EconomyService
extends RefCounted


func credits(life: LifeState) -> int:
	return int(Dictionary(life.economy).get("credits", 0))


func add_credits(life: LifeState, amount: int) -> Dictionary:
	if amount <= 0:
		return {"ok": false, "code": "invalid_credit_amount"}
	life.economy["credits"] = credits(life) + amount
	return {"ok": true, "code": "credits_added", "credits": credits(life)}


func spend_credits(life: LifeState, amount: int) -> Dictionary:
	if amount <= 0:
		return {"ok": false, "code": "invalid_credit_amount"}
	if credits(life) < amount:
		return {"ok": false, "code": "insufficient_credits"}
	life.economy["credits"] = credits(life) - amount
	return {"ok": true, "code": "credits_spent", "credits": credits(life)}
