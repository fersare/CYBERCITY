class_name RecruitmentTrial
extends RefCounted

var simulator: CombatSimulator
var character: Dictionary
var accumulator := 0.0
var block_until_tick := -1

static func damage_name(kind: String) -> String:
	return str({"kinetic":"cinético","thermal":"térmico","electric":"eléctrico","neural":"neural","chemical":"químico"}.get(kind,kind))

static func ability_description(member: Dictionary, key: String) -> String:
	var stats := profile(member)
	var role := str(member.get("role",""))
	if key=="attack": return "%d de daño %s. Energía: 12. Recarga: 0,5 s." % [stats.damage,damage_name(stats.damage_type)]
	if key=="skill":
		if role in ["support","medic","engineer"]: return "Restaura 35 de vida en la prueba. Energía: 24. Recarga: 4 s."
		if role in ["vanguard","guardian"]: return "Bloqueo reforzado durante 2 s. Energía: 24. Recarga: 4 s."
		if role in ["infiltrator","striker","scout"]: return "Desplazamiento evasivo con ventana de invulnerabilidad. Energía: 24. Recarga: 4 s."
		return "%d de daño %s. Energía: 24. Recarga: 4 s." % [int(stats.damage)*2,damage_name(stats.damage_type)]
	if key=="ultimate":
		if role in ["support","medic","engineer"]: return "Restaura 75 de vida en la prueba. Energía: 36. Recarga: 8 s."
		return "%d de daño %s con penetración reforzada. Energía: 36. Recarga: 8 s." % [int(stats.damage)*3,damage_name(stats.damage_type)]
	return ""

static func profile(member: Dictionary) -> Dictionary:
	var role := str(member.get("role", ""))
	var heavy := role in ["vanguard", "guardian", "controller"]
	var tech := role in ["netrunner", "engineer", "medic", "support", "saboteur"]
	return {"hp": 150 if heavy else 120, "stamina": 120, "armor": 10 if heavy else 6, "damage": 24 if heavy else 22, "damage_type": "neural" if role=="netrunner" else ("electric" if tech else "kinetic")}

func _init(member: Dictionary) -> void:
	character = member.duplicate(true)
	var data := CombatDataManager.new()
	data.load_all()
	var p := profile(character)
	var role := str(character.get("role",""))
	for index in range(3):
		var attack := data.action("training_basic_attack")
		if index==1 and role in ["infiltrator","striker","scout"]: attack=data.action("training_dodge")
		elif index==1 and role in ["vanguard","guardian"]:
			attack=data.action("training_block")
			attack["active_ticks"]=120
		attack["action_id"] = "trial_attack_" + str(index)
		attack["base_damage"] = int(p.damage) * [1, 2, 3][index]
		attack["damage_type"] = p.damage_type
		attack["stamina_cost"] = [12, 24, 36][index]
		attack["cooldown_ticks"] = [30, 240, 480][index]
		if index==2: attack["armor_penetration"]=8
		attack["range_ids"] = ["close", "mid", "far"]
		data._actions[attack.action_id] = attack
	simulator = CombatSimulator.new(data, 2099)
	var operator := simulator.create_actor("training_player", "trial_player")
	operator.max_hp = int(p.hp)
	operator.hp = operator.max_hp
	operator.max_stamina = float(p.stamina)
	operator.stamina = operator.max_stamina
	operator.armor = float(p.armor)
	operator.action_ids.assign(["trial_attack_0", "trial_attack_1", "trial_attack_2", "training_dodge", "training_block"])
	var rival := simulator.create_actor("training_guard", "trial_enemy")
	rival.max_hp = 180
	rival.hp = 180
	for id: String in rival.action_ids:
		var training_attack := data.action(id)
		training_attack["cooldown_ticks"]=90 if id=="training_enemy_jab" else 240
		training_attack["base_damage"]=10 if id=="training_enemy_jab" else 18
		training_attack["impact"]=6 if id=="training_enemy_jab" else 12
		training_attack["startup_ticks"]=18 if id=="training_enemy_jab" else 36
		data._actions[id]=training_attack

func advance(delta: float) -> void:
	accumulator += minf(delta, 0.1)
	while accumulator >= 1.0/60.0 and not simulator.resolved:
		accumulator -= 1.0/60.0
		if block_until_tick>=0 and simulator.current_tick>=block_until_tick:
			if simulator.actor("trial_player").state==CombatActorState.STATE_BLOCK:
				simulator.submit_command("trial_player","block_end","trial_player")
			block_until_tick=-1
		simulator.queue_ai_commands()
		simulator.step()

func command(action: String) -> Dictionary:
	if simulator.resolved: return {"ok": false}
	var role := str(character.get("role",""))
	if action in ["trial_attack_1","trial_attack_2"] and role in ["support","medic","engineer"]:
		var actor := simulator.actor("trial_player")
		var cost := 24 if action=="trial_attack_1" else 36
		if actor.state!=CombatActorState.STATE_IDLE or actor.stamina<cost or int(actor.cooldowns.get(action,0))>0: return {"ok":false,"code":"not_ready"}
		actor.stamina-=cost
		actor.stamina_regen_delay_ticks=30
		actor.cooldowns[action]=240 if action=="trial_attack_1" else 480
		actor.hp=mini(actor.max_hp,actor.hp+(35 if action=="trial_attack_1" else 75))
		return {"ok":true,"code":"healed"}
	var kind := str(simulator.data.action(action).get("kind","attack"))
	var result := simulator.submit_command("trial_player", "block_start" if kind=="block" else kind, "trial_enemy", {"action_id": action})
	if result.get("ok",false) and kind=="block":
		block_until_tick=simulator.current_tick+(120 if action=="trial_attack_1" else 60)
	return result
