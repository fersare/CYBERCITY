class_name CipherEconomyService
extends RefCounted

var account: LocalAccountProvider

func _init(provider: LocalAccountProvider) -> void:
	account = provider

# Called only with a successfully persisted life, or one loaded from disk.
func reconcile(life: LifeState) -> bool:
	for id: String in life.missions.get("states", {}):
		var mission: Dictionary = life.missions.states[id]
		if mission.get("status", "") == "completed":
			if not account.earn_cipher("mission:"+id, 100, {"life_id": life.life_id}).get("ok", false): return false
	for level in range(5, life.player.level+1, 5):
		if not account.earn_cipher("level:"+str(level), 200, {"life_id": life.life_id}).get("ok", false): return false
	for id: String in life.metadata.get("trial_wins", {}):
		if not account.earn_cipher("trial:"+id, 50, {"life_id": life.life_id}).get("ok", false): return false
	for record: Dictionary in life.metadata.get("cipher_activity", []):
		if not record_activity(str(record.category), str(record.date)): return false
	var daily: Dictionary = account.recruitment_state().daily
	if Array(daily.get("categories", [])).size() >= 2:
		return bool(account.earn_cipher("daily:"+str(daily.date), 100, {"categories": daily.categories}).get("ok", false))
	return true

func record_activity(category: String, date: String) -> bool:
	if category not in ["travel", "combat", "purchase"]: return false
	var daily: Dictionary = account.recruitment_state().daily.duplicate(true)
	var last := str(daily.get("date", ""))
	if date < last: return true
	if date > last:
		if Array(daily.get("categories", [])).size() >= 2:
			if not account.earn_cipher("daily:"+last, 100).get("ok", false): return false
		daily = {"date": date, "categories": [], "paid": false}
	var categories: Array = daily.get("categories", [])
	if not categories.has(category):
		categories.append(category)
		daily["categories"] = categories
		if not account.update_fields({"daily": daily}): return false
	if categories.size() >= 2:
		return bool(account.earn_cipher("daily:"+date, 100, {"categories": categories}).get("ok", false))
	return true

static func local_date() -> String:
	return Time.get_date_string_from_system(false)
