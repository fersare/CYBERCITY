class_name SceneEncounterBuilder
extends RefCounted

const GROUPS := {"sector_corporate":["corporate","ccpd_cero","transhuman_networks"],"sector_street":["deadline_mercenaries","red_veil","neural_anomalies"],"sector_industrial":["industrial","iron_serpents"],"sector_port":["port","drones_robots"]}
const GROUP_NAMES := {"corporate":"Seguridad corporativa","ccpd_cero":"Unidad CERO","deadline_mercenaries":"Deadline","red_veil":"Red Veil","industrial":"Guardia industrial","iron_serpents":"Iron Serpents","port":"Patrulla portuaria","drones_robots":"Unidad autónoma","neural_anomalies":"Anomalía neural","transhuman_networks":"Red transhumana"}
var art := CombatArtLibrary.new()

func configure(service: CombatEncounterService, life: LifeState, context: Dictionary, player_data: PlayerDataManager, city: LivingCityData) -> Dictionary:
	var runtime := CombatTempoProfile.make_data(service.data)
	_add_actions(runtime)
	var sim := CombatSimulator.new(runtime,int(context.get("seed",life.world_seed ^ life.total_minutes)),service.events)
	sim.scene_mode = true
	var identities: Dictionary = {}
	var enemy_catalog: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/definitions/combat_enemy_profiles_v3.json"))
	var profile := service.gear.equipped_combat_profile(life.player) if service.gear != null else {}
	var player := sim.create_actor("training_player","player")
	service._apply_player_stats(player,life.player)
	service._apply_gear_profile(player,profile)
	service._apply_neural_profile(player,life.player)
	player.hp = maxi(1,int(player.max_hp*float(life.metadata.get("combat_health",1.0))))
	player.action_ids.append_array([CombatTempoProfile.SPECIAL_ID,"scene_ultimate","scene_reload"])
	var weapon: Dictionary = player_data.weapon(str(Dictionary(life.player.loadout.get("weapon",{})).get("definition_id","")))
	var family := _family(weapon)
	player.range_id = "close" if family in ["unarmed","blade","blunt"] else "mid"
	player.magazine_capacity = int(profile.get("magazine_capacity",weapon.get("magazine_size",0)))
	var ammo_id := str(weapon.get("ammo_item_id",""))
	for item: Dictionary in life.player.inventory:
		if str(item.get("definition_id","")) == ammo_id: player.ammo_reserve += int(item.get("quantity",1))
	var appearance := life.player.appearance_id
	if appearance.begins_with("appearance_"): appearance = appearance.trim_prefix("appearance_")
	if not art.assets.has("protagonist_"+appearance+"_"+family): appearance = "yuna" if life.player.gender == "feminine" else "ren"
	identities.player = {"kind":"protagonist","entity":appearance,"family":family,"name":life.player.character_name,"skill":"Interferencia","ultimate":"Sobrecarga","portrait":"res://assets/characters/protagonists/v4/"+appearance+".png","ammo_id":ammo_id,"reserve_before":player.ammo_reserve,"weapon_name":str(weapon.get("name",weapon.get("label_key","Sin arma")))}
	var allies: Array = life.crew.get("active",[])
	for i in range(mini(allies.size(),2)):
		var entry := city.character(str(allies[i]))
		if entry.is_empty(): continue
		var id := "squad_%d" % i
		var ally := sim.create_actor("training_ally",id)
		ally.max_hp = 85 + 12*int(entry.rarity) + 3*life.player.level
		ally.hp = ally.max_hp
		ally.hp = maxi(1,int(ally.max_hp*float(Dictionary(life.metadata.get("crew_health",{})).get(str(allies[i]),1.0))))
		ally.max_stamina = 120
		ally.stamina = 120
		ally.damage_multiplier = 1.0 + float(entry.rarity)*.1
		ally.action_ids.append_array(["training_parry","training_counter","training_change_range","scene_skill_"+str(entry.role),"scene_ultimate_"+str(entry.role)])
		var ally_family := str(entry.equipment_tags[0])
		ally.range_id = "close" if ally_family in ["blade","blunt","unarmed"] else "mid"
		var support_attack := runtime.action("training_basic_attack")
		support_attack.action_id = "scene_crew_attack_"+str(allies[i])
		support_attack.range_ids = ["close"] if ally_family in ["blade","blunt","unarmed"] else ["close","mid","far"]
		support_attack.base_damage = 16+int(entry.rarity)*2
		support_attack.damage_type = "electric" if ally_family=="drone" else "kinetic"
		runtime._actions[support_attack.action_id] = support_attack
		ally.action_ids.append(str(support_attack.action_id))
		ally.equipped_action_id = str(support_attack.action_id)
		identities[id] = {"kind":"crew","entity":str(allies[i]),"name":str(entry.name),"family":ally_family,"skill":str(entry.skill),"ultimate":str(entry.ultimate),"skill_id":"scene_skill_"+str(entry.role),"ultimate_id":"scene_ultimate_"+str(entry.role),"portrait":str(entry.get("portrait",entry.get("portrait_image","")))}
	var sector := str(player_data.location(str(context.location_id)).get("sector_id","sector_street"))
	var groups: Array = GROUPS.get(sector,["corporate"])
	var group := str(context.get("enemy_group",groups[abs(int(life.world_seed+life.total_minutes/1440))%groups.size()]))
	var candidates: Array[String] = []
	for i in range(1,9):
		var entity := "%s_%02d" % [group,i]
		if art.usable_enemy(entity): candidates.append(entity)
	if candidates.is_empty(): return {"ok":false,"code":"enemy_art_unavailable"}
	var count := 2 if str(context.source) == "mission" or life.player.level >= 3 else 1
	var offset: int = abs(int(life.world_seed+life.total_minutes/1440))%candidates.size()
	for i in range(count):
		var id := "hostile_%d" % i
		var hostile := sim.create_actor("training_guard",id)
		hostile.max_hp = 65+life.player.level*6+i*15
		hostile.hp = hostile.max_hp
		hostile.armor = 3+mini(life.player.level,15)
		hostile.poise = 25
		hostile.range_id = player.range_id
		var entity := candidates[(offset+i)%candidates.size()]
		var enemy_profile: Dictionary = enemy_catalog.profiles.get(entity,{"family":"unarmed"})
		var heavy := bool(enemy_profile.get("heavy",false))
		var attack := runtime.action("training_enemy_jab")
		attack.action_id = "scene_enemy_"+entity
		attack.startup_ticks = 102 if heavy else CombatTempoProfile.ENEMY_STARTUP
		attack.base_damage = 20 if heavy else 14
		attack.impact = 30 if heavy else 12
		attack.damage_type = "neural" if str(enemy_profile.family)=="neural" else "kinetic"
		attack.cooldown_ticks = int(attack.startup_ticks)+8+CombatTempoProfile.ENEMY_RECOVERY+72
		var charged := attack.duplicate(true)
		charged.action_id = attack.action_id+"_charged"
		charged.startup_ticks = CombatTempoProfile.HEAVY_STARTUP
		charged.base_damage = 30 if heavy else 22
		charged.tags = ["unblockable"]
		charged.cooldown_ticks = 300
		runtime._actions[attack.action_id] = attack
		runtime._actions[charged.action_id] = charged
		hostile.action_ids = [str(attack.action_id),str(charged.action_id)]
		hostile.max_hp += 25 if heavy else 0
		hostile.hp = hostile.max_hp
		identities[id] = {"kind":"enemy","entity":entity,"family":str(enemy_profile.family),"hover":bool(enemy_profile.get("hover",false)),"quadruped":bool(enemy_profile.get("quadruped",false)),"name":str(GROUP_NAMES.get(group,group))+" · "+str(i+1)}
		for actor: CombatActorState in sim.actors.values():
			if actor.team == "player": actor.selected_target_id = "hostile_0"
		hostile.selected_target_id = "player"
	var leader := str(life.crew.get("leader_id","protagonist"))
	for id: String in identities:
		if not art.supports(identities[id]): return {"ok":false,"code":"actor_art_incomplete","actor_id":id}
		if str(identities[id].entity) == leader and sim.actor(id).team == "player": sim.controlled_actor_id = id
	return {"ok":true,"simulator":sim,"identities":identities,"context":context.duplicate(true),"reward_credits":80+20*count+life.player.level*10,"reward_xp":35+count*20}

func _family(weapon: Dictionary) -> String:
	var value := str(weapon.get("family",weapon.get("weapon_type",weapon.get("type",weapon.get("category",""))))).to_lower()
	var id := str(weapon.get("weapon_id",""))
	if weapon.is_empty(): return "unarmed"
	for family in ["pistol","shotgun","blade","blunt"]:
		if value.contains(family) or id.contains(family): return family
	if value.contains("melee") or value.contains("blades"): return "blade" if value.contains("blade") else "blunt"
	if id.contains("baton"): return "blunt"
	return "rifle"

func _add_actions(data: CombatDataManager) -> void:
	var reload := data.action("training_change_range")
	reload.action_id = "scene_reload"
	reload.kind = "reload"
	reload.startup_ticks = 54
	reload.active_ticks = 1
	reload.recovery_ticks = 18
	reload.cooldown_ticks = 84
	reload.stamina_cost = 8
	data._actions[reload.action_id] = reload
	var ultimate := data.action(CombatTempoProfile.SPECIAL_ID)
	ultimate.action_id = "scene_ultimate"
	ultimate.tags = ["neural","ultimate"]
	ultimate.base_damage = 55
	data._actions[ultimate.action_id] = ultimate
	for role in ["netrunner","vanguard","support","infiltrator","saboteur","scout","striker","engineer","marksman","controller","guardian","medic"]:
		var skill := data.action(CombatTempoProfile.SPECIAL_ID)
		skill.action_id = "scene_skill_"+role
		skill.range_ids = ["close","mid","far"]
		skill.cooldown_ticks = 720
		skill.stamina_cost = 25
		skill.base_damage = 24 if role in ["netrunner","controller"] else 32
		skill.impact = 38 if role in ["saboteur","vanguard","guardian"] else 20
		skill.damage_type = "neural" if role in ["netrunner","controller"] else "physical"
		if role in ["medic","support","engineer","vanguard","guardian"]:
			skill.kind = "heal"
			skill.healing = 24 if role in ["medic","support","engineer"] else 8
			skill.armor_bonus = 2 if role in ["guardian","vanguard"] else 0
		data._actions[skill.action_id] = skill
		var powerful := skill.duplicate(true)
		powerful.action_id = "scene_ultimate_"+role
		powerful.tags = ["ultimate"]
		powerful.base_damage = 60
		powerful.healing = 50
		powerful.cooldown_ticks = 1200
		data._actions[powerful.action_id] = powerful
