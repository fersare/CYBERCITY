class_name RecruitmentService
extends RefCounted

const SINGLE_COST := 100
const TEN_COST := 1000
const BASE := {"character5": 0.015, "character4": 0.08, "weapon4": 0.04, "character3": 0.165, "weapon3": 0.60, "credits": 0.10}
var _data: LivingCityData
var _account: LocalAccountProvider
var _events: EventHub
var _rng := RandomNumberGenerator.new()
var weapons: Array = []
var _pool := {3: [], 4: []}
var _characters := {3: [], 4: [], 5: []}
var _featured := {}

func _init(data: LivingCityData, account: LocalAccountProvider, events: EventHub = null, seed_value: int = 2099) -> void:
	_data = data
	_account = account
	_events = events
	_rng.seed = seed_value
	var saved := str(state().get("rng_state", ""))
	if not saved.is_empty(): _rng.state = int(saved)
	weapons = JSON.parse_string(FileAccess.get_file_as_string("res://content/definitions/weapons.json")).get("weapons", [])
	for weapon: Dictionary in weapons:
		var tier := 3 if weapon.get("quality", "") in ["civilian", "professional"] else 4
		weapon["recruitment_rarity"] = tier
		_pool[tier].append(str(weapon.weapon_id))
	for character: Dictionary in data.all("characters"):
		_characters[int(character.rarity)].append(str(character.character_id))
	for banner: Dictionary in data.all("banners"): _featured[str(banner.banner_id)] = banner.featured

func state() -> Dictionary:
	return _account.recruitment_state()

func next_rates() -> Dictionary:
	var current := state()
	var pity := int(current.pity)+1
	var beginner := int(current.beginner_count)+1
	if pity>=50 or beginner in [30,50]: return {"character5":1.0,"character4":0.0,"weapon4":0.0,"character3":0.0,"weapon3":0.0,"credits":0.0}
	var five := minf(0.915,0.015+maxi(0,pity-39)*0.09)
	var rates := BASE.duplicate()
	rates.character5=five
	for key: String in rates:
		if key!="character5": rates[key]=float(BASE[key])*(1.0-five)/0.985
	if beginner==10:
		for key: String in rates:
			if key!="character5": rates[key]=0.0
		rates.character4=1.0-five
	elif int(current.four_pity)>=9:
		var common := float(rates.character3)+float(rates.weapon3)+float(rates.credits)
		rates.character4+=common*2.0/3.0
		rates.weapon4+=common/3.0
		rates.character3=0.0
		rates.weapon3=0.0
		rates.credits=0.0
	return rates

func set_target(banner_id: String, character_id: String) -> Dictionary:
	if character_id != _default_target(banner_id): return {"ok": false, "code": "invalid_target"}
	return _account.set_target(banner_id, character_id)

func select_banner(banner_id: String) -> bool:
	return not _data.banner(banner_id).is_empty() and _account.update_fields({"last_banner": banner_id})

func pull(banner_id: String, count: int, operation_id := "", life_id := "") -> Dictionary:
	if count not in [1, 10] or _data.banner(banner_id).is_empty(): return {"ok": false, "code": "invalid_pull"}
	if operation_id.is_empty(): operation_id = LifeState.create_id()
	var existing := _account.recruitment_result(operation_id)
	if not existing.is_empty(): return existing
	var current := state()
	var cost := SINGLE_COST * count
	if int(current.cipher) < cost: return {"ok": false, "code": "insufficient_cipher"}
	var before := _rng.state
	var counters := {"pity": int(current.pity), "four_pity": int(current.four_pity), "beginner_count": int(current.beginner_count), "guaranteed_target": bool(current.guaranteed_target)}
	var pulls: Array = []
	for i in range(count):
		var prize := _draw_reward(banner_id, counters, true)
		prize.merge({"reward_id": operation_id + ":" + str(i), "banner_id": banner_id, "index": i, "life_id": life_id, "quantity": prize.get("quantity", 1), "conversion": {}})
		pulls.append(prize)
	var committed := _account.commit_recruitment(operation_id, cost, pulls, int(counters.pity), bool(counters.guaranteed_target), int(counters.beginner_count), {"four_pity": counters.four_pity, "rng_state": str(_rng.state), "last_banner": banner_id})
	if not committed.get("ok", false): _rng.state = before
	elif _events != null: _events.publish(&"recruitment_completed", {"operation_id": operation_id, "banner_id": banner_id, "count": count, "pulls": committed.pulls})
	return committed

func _draw_reward(banner_id: String, c: Dictionary, beginner: bool) -> Dictionary:
	c.pity += 1
	c.four_pity += 1
	c.beginner_count += 1
	var chance := 0.015
	if int(c.pity) >= 40: chance = minf(0.915, 0.015 + (int(c.pity)-39)*0.09)
	var roll := _rng.randf()
	var kind := "character5"
	if roll >= chance:
		var remainder := (roll-chance)/(1.0-chance)*0.985
		if remainder < 0.08: kind = "character4"
		elif remainder < 0.12: kind = "weapon4"
		elif remainder < 0.285: kind = "character3"
		elif remainder < 0.885: kind = "weapon3"
		else: kind = "credits"
	var hard := int(c.pity) >= 50 or (beginner and int(c.beginner_count) == 50)
	if hard or (beginner and int(c.beginner_count) == 30): kind = "character5"
	elif beginner and int(c.beginner_count) == 10 and kind != "character5": kind = "character4"
	elif int(c.four_pity) >= 10 and kind not in ["character5", "character4", "weapon4"]:
		kind = "character4" if _rng.randf() < 2.0/3.0 else "weapon4"
	var target := _default_target(banner_id)
	var result := {"type": "credits", "definition_id": "credits", "rarity": 2, "quantity": 100 * _rng.randi_range(1,3), "target": false}
	if kind.begins_with("character"):
		var tier := int(kind.right(1))
		var hit := tier == 5 and (hard or bool(c.guaranteed_target) or _rng.randf() < 0.55)
		var excluded := target if tier == 5 and not hit else ""
		var id := target if hit else _random_character(tier, excluded)
		if tier == 4:
			id = str(_featured[banner_id][1]) if _rng.randf() < 0.5 else _random_character(4, str(_featured[banner_id][1]))
		result = {"type": "character", "definition_id": id, "character_id": id, "rarity": tier, "target": hit}
		if tier == 5:
			c.guaranteed_target = not hit
			if hit: c.pity = 0
	elif kind.begins_with("weapon"):
		var tier := int(kind.right(1))
		var options: Array = _pool[tier]
		result = {"type": "weapon", "definition_id": options[_rng.randi_range(0,options.size()-1)], "rarity": tier, "target": false}
	if int(result.rarity) >= 4: c.four_pity = 0
	return result

func _random_character(tier: int, excluded := "") -> String:
	var options: Array = _characters[tier].duplicate()
	options.erase(excluded)
	return str(options[_rng.randi_range(0,options.size()-1)])

func _default_target(banner_id: String) -> String:
	return str(_featured.get(banner_id, [""])[0])

func deliver_pending(life: LifeState, saves: Variant) -> Dictionary:
	var previous_player := life.player.to_dict()
	var previous_economy := life.economy.duplicate(true)
	var previous_metadata := life.metadata.duplicate(true)
	var delivered: Array = life.metadata.get("recruitment_rewards", [])
	var ack: Array = []
	var changed := false
	for reward: Dictionary in state().get("entitlements", []):
		if str(reward.get("life_id", "")) not in ["", life.life_id]: continue
		var id := str(reward.get("reward_id", ""))
		if id.is_empty(): continue
		ack.append(id)
		if delivered.has(id): continue
		if reward.type == "credits": life.economy["credits"] = int(life.economy.get("credits", 0)) + int(reward.quantity)
		elif reward.type == "weapon":
			life.player.inventory.append({"instance_id": id, "definition_id": reward.definition_id, "quantity": 1, "condition": "good", "wear": 0, "mods": {}, "ammo_loaded": 0})
		else: continue
		delivered.append(id)
		changed = true
	life.metadata["recruitment_rewards"] = delivered
	if changed and not saves.save_life(life, life.revision).get("ok", false):
		life.player = PlayerState.from_dict(previous_player)
		life.economy = previous_economy
		life.metadata = previous_metadata
		return {"ok": false, "code": "life_save_failed"}
	if not ack.is_empty() and not _account.acknowledge_rewards(ack): return {"ok": false, "code": "account_ack_failed"}
	return {"ok": true, "code": "delivered", "count": ack.size()}

func trial(character_id: String) -> Dictionary:
	var character := _data.character(character_id)
	if character.is_empty(): return {"ok": false, "code": "unknown_character"}
	return {"ok": true, "character": character, "encounter_id": "trial_"+character_id}

func audit_distribution(samples: int, seed_value := 2099, effective := true) -> Dictionary:
	var before := _rng.state
	_rng.seed = seed_value
	var counts := {3: 0, 4: 0, 5: 0, 2: 0}
	var categories := {"character5": 0, "character4": 0, "weapon4": 0, "character3": 0, "weapon3": 0, "credits": 0}
	var c := {"pity": 0, "four_pity": 0, "beginner_count": 51, "guaranteed_target": false}
	var max_pity := 0
	var wins := 0
	for i in range(samples):
		if not effective: c = {"pity": 0, "four_pity": 0, "beginner_count": 51, "guaranteed_target": false}
		max_pity = maxi(max_pity, int(c.pity)+1)
		var r := _draw_reward("banner_corporate", c, false)
		counts[int(r.rarity)] += 1
		categories[str(r.type)+str(r.rarity) if r.type != "credits" else "credits"] += 1
		if r.target: wins += 1
	_rng.state = before
	return {"ok": true, "samples": samples, "counts": counts, "categories": categories, "rates": {3: float(counts[3])/samples, 4: float(counts[4])/samples, 5: float(counts[5])/samples}, "max_pity": max_pity, "target_rate_with_guarantee": float(wins)/maxi(1,counts[5])}
