class_name CombatEncounterService
extends RefCounted

var data: CombatDataManager
var progression: ProgressionService
var saves: SaveCoordinator
var events: EventHub
var telemetry: LocalTelemetry
var logger: AppLogger
var current: CombatSimulator
var gear: GearService
var neural: NeuralService
var action_time: ActionTimeService
var scene_presentation: Dictionary = {}
var _scene_commit: Dictionary = {}

func start_scene_encounter(life: LifeState, context: Dictionary, player_data: PlayerDataManager, city: LivingCityData) -> Dictionary:
	if life == null or life.player == null: return {"ok":false,"code":"missing_player"}
	if life.active_encounter is Dictionary: return {"ok":false,"code":"encounter_already_active"}
	if str(context.get("location_id","")) != str(life.player.world.travel.get("current_location",player_data.default_location())): return {"ok":false,"code":"wrong_location"}
	var validation := ExplorationSceneGraph.new(player_data).encounter_context(life,str(context.get("source","")),str(context.get("location_id","")),str(context.get("mission_id","")))
	if not validation.get("ok",false): return validation
	context = validation.context
	if neural != null and neural.nids(life.player).get("critical",false): return {"ok":false,"code":"neural_critical"}
	var built := SceneEncounterBuilder.new().configure(self,life,context,player_data,city)
	if not built.get("ok",false): return built
	var checkpoint := {"encounter_operation_id":LifeState.create_id(),"rules_version":"scene_combat_v3","resume_policy":"pre_encounter_checkpoint","started_at_world_minutes":life.total_minutes,"world_context":context.duplicate(true)}
	life.active_encounter = checkpoint
	var saved := saves.save_life(life,life.revision) if saves != null else {"ok":true}
	if not saved.get("ok",false):
		life.active_encounter = null
		return saved
	current = built.simulator
	current.encounter_id = checkpoint.encounter_operation_id
	scene_presentation = built
	_scene_commit = {}
	return {"ok":true,"code":"encounter_started","simulator":current,"presentation":built}


func resume_scene_checkpoint(life: LifeState, player_data: PlayerDataManager, city: LivingCityData) -> Dictionary:
	if not life.active_encounter is Dictionary or str(life.active_encounter.get("rules_version",""))!="scene_combat_v3": return {"ok":false,"code":"no_scene_checkpoint"}
	var previous: Dictionary = life.active_encounter.duplicate(true)
	var context: Dictionary = previous.get("world_context",{})
	life.active_encounter=null
	var result := start_scene_encounter(life,context,player_data,city)
	if not result.get("ok",false): life.active_encounter=previous
	return result

func _init(
	combat_data: CombatDataManager,
	progression_service: ProgressionService = null,
	save_coordinator: SaveCoordinator = null,
	event_hub: EventHub = null,
	local_telemetry: LocalTelemetry = null,
	app_logger: AppLogger = null,
	gear_service: GearService = null,
	neural_service: NeuralService = null,
	action_time_service: ActionTimeService = null
) -> void:
	data = combat_data
	progression = progression_service
	saves = save_coordinator
	events = event_hub
	telemetry = local_telemetry
	logger = app_logger
	gear = gear_service
	neural = neural_service
	action_time = action_time_service


func start_fixture(life: LifeState, seed_value: int = 0, include_ally: bool = false, boss: bool = false) -> Dictionary:
	return start_encounter(life, "training_boss" if boss else "training_guard", "", seed_value, include_ally)


func start_encounter(life: LifeState, enemy_definition_id: String, world_npc_id: String = "", seed_value: int = 0, include_ally: bool = false) -> Dictionary:
	if life == null or life.player == null:
		return {"ok": false, "code": "missing_player"}
	if life.active_encounter is Dictionary:
		return {"ok": false, "code": "encounter_already_active"}
	if data.actor(enemy_definition_id).is_empty():
		return {"ok": false, "code": "unknown_enemy"}
	if neural != null and bool(neural.nids(life.player).get("critical", false)):
		return {"ok": false, "code": "neural_critical"}
	var operation_id: String = LifeState.create_id()
	var actual_seed: int = seed_value if seed_value != 0 else life.world_seed ^ life.revision ^ life.total_minutes
	var checkpoint: Dictionary = {
		"encounter_operation_id": operation_id,
		"encounter_seed": str(actual_seed),
		"rules_version": CombatSimulator.RULES_VERSION,
		"resume_policy": "pre_encounter_checkpoint",
		"started_at_world_minutes": life.total_minutes,
		"world_context": {
			"map_id": life.player.world.map_id if life.player.world != null else "",
			"npc_id": world_npc_id,
		},
	}
	life.active_encounter = checkpoint
	if saves != null:
		var saved: Dictionary = saves.save_life(life, life.revision)
		if not saved.get("ok", false):
			life.active_encounter = null
			_log_error("Combat checkpoint could not be saved", saved)
			return saved
	current = CombatSimulator.new(data, actual_seed, events)
	scene_presentation.clear()
	_scene_commit.clear()
	current.encounter_id = operation_id
	var player_actor: CombatActorState = current.create_actor("training_player", "player")
	_apply_player_stats(player_actor, life.player)
	_apply_gear_profile(player_actor, gear.equipped_combat_profile(life.player) if gear != null else {})
	_apply_neural_profile(player_actor, life.player)
	if include_ally:
		current.create_actor("training_ally", "ally")
	var enemy_id: String = "boss" if bool(data.actor(enemy_definition_id).get("boss", false)) else "enemy"
	current.create_actor(enemy_definition_id, enemy_id)
	player_actor.selected_target_id = enemy_id
	if include_ally:
		current.actor("ally").selected_target_id = enemy_id
	current.actor(enemy_id).selected_target_id = "player"
	if telemetry != null:
		telemetry.increment("combat_started")
	return {"ok": true, "code": "encounter_started", "operation_id": operation_id, "simulator": current}


func commit_result(life: LifeState) -> Dictionary:
	if current == null or not current.resolved:
		return {"ok": false, "code": "encounter_not_resolved"}
	var operation_id: String = current.encounter_id
	if life.resolved_operations.has(operation_id):
		return {"ok": true, "code": "already_applied", "operation_id": operation_id, "outcome": current.outcome}
	var previous_player: Dictionary = life.player.to_dict()
	var previous_metadata := life.metadata.duplicate(true)
	var previous_economy := life.economy.duplicate(true)
	var previous_missions := life.missions.duplicate(true)
	var previous_reputation := life.reputation.duplicate(true)
	var previous_director := life.world_director.duplicate(true)
	var previous_minutes: int = life.total_minutes
	var previous_checkpoint: Variant = life.active_encounter.duplicate(true) if life.active_encounter is Dictionary else life.active_encounter
	var neural_before: String = str(neural.nids(life.player).get("state", "stable")) if neural != null else ""
	_apply_result_state(life, previous_checkpoint)
	if current.scene_mode: _apply_scene_result(life)
	life.active_encounter = null
	var committed: Dictionary
	if action_time != null:
		committed = action_time.perform_dynamic("combat_result", data.encounter_world_minutes, operation_id)
	else:
		life.total_minutes += data.encounter_world_minutes
		life.resolved_operations.append(operation_id)
		committed = saves.save_life(life, life.revision) if saves != null else {"ok": true}
	if not committed.get("ok", false):
		life.player = PlayerState.from_dict(previous_player)
		life.metadata = previous_metadata
		life.economy = previous_economy
		life.missions = previous_missions
		life.reputation = previous_reputation
		life.world_director = previous_director
		life.total_minutes = previous_minutes
		life.resolved_operations.erase(operation_id)
		life.active_encounter = previous_checkpoint
		_log_error("Combat result rolled back after save failure", committed)
		return committed
	var neural_after: String = str(neural.nids(life.player).get("state", "stable")) if neural != null else ""
	var result: Dictionary = {
		"ok": true,
		"version": 1,
		"code": "result_committed",
		"operation_id": operation_id,
		"life_id": life.life_id,
		"outcome": current.outcome,
		"world_minutes": data.encounter_world_minutes,
		"credits":int(_scene_commit.get("credits",0)),
		"xp":int(_scene_commit.get("xp",0)),
		"mission_id":str(Dictionary(scene_presentation.get("context",{})).get("mission_id","")),
	}
	if events != null:
		if not neural_before.is_empty() and neural_before != neural_after:
			events.publish(&"neural_state_changed", {"version": 1, "previous_state": neural_before, "state": neural_after, "life_id": life.life_id})
		events.publish(&"combat_result_committed", result)
	if telemetry != null:
		telemetry.increment("combat_completed")
	return result


func abandon_to_checkpoint(life: LifeState) -> Dictionary:
	if not life.active_encounter is Dictionary:
		return {"ok": false, "code": "no_active_checkpoint"}
	var previous_checkpoint: Variant = life.active_encounter
	var previous_simulator := current
	life.active_encounter = null
	current = null
	if saves != null:
		var saved: Dictionary = saves.save_life(life, life.revision)
		if not saved.get("ok", false):
			life.active_encounter = previous_checkpoint
			current = previous_simulator
			return saved
	return {"ok": true, "code": "checkpoint_restored"}

func _apply_scene_result(life: LifeState) -> void:
	_scene_commit = {"credits":0,"xp":0}
	var crew_health: Dictionary = life.metadata.get("crew_health",{}).duplicate(true)
	for id: String in scene_presentation.identities:
		var member: Dictionary = scene_presentation.identities[id]
		if str(member.kind)=="crew":
			var ally := current.actor(id)
			crew_health[str(member.entity)] = maxf(.12,float(ally.hp)/ally.max_hp)
	life.metadata["crew_health"] = crew_health
	var actor := current.actor("player")
	if actor != null:
		life.metadata["combat_health"] = maxf(.12,float(actor.hp)/actor.max_hp)
		var identity: Dictionary = scene_presentation.identities.player
		var consumed := maxi(0,int(identity.get("reserve_before",0))-actor.ammo_reserve)
		for item: Dictionary in life.player.inventory:
			if consumed <= 0: break
			if str(item.get("definition_id","")) == str(identity.get("ammo_id","")):
				var delta := mini(consumed,int(item.get("quantity",1)))
				item["quantity"] = int(item.get("quantity",1))-delta
				consumed -= delta
		life.player.inventory = life.player.inventory.filter(func(item: Dictionary) -> bool: return int(item.get("quantity",1))>0)
	if current.outcome != "victory": return
	var context: Dictionary = scene_presentation.context
	var key := "mission:"+str(context.mission_id) if not str(context.get("mission_id","")).is_empty() else str(context.interest_id)
	var cleared: Dictionary = life.player.world.travel.get("cleared_encounters",{}).duplicate(true)
	var first := not cleared.has(key) or (not key.begins_with("mission:") and int(cleared[key])<int(life.total_minutes/1440))
	if not first: return
	cleared[key] = int(life.total_minutes/1440)
	life.player.world.travel["cleared_encounters"] = cleared
	_scene_commit = {"credits":int(scene_presentation.reward_credits),"xp":int(scene_presentation.reward_xp)}
	life.economy["credits"] = int(life.economy.get("credits",0))+int(_scene_commit.credits)
	if progression != null: progression.add_xp(life.player,int(_scene_commit.xp))
	var mission_id := str(context.get("mission_id",""))
	if not mission_id.is_empty():
		var state: Dictionary = Dictionary(life.missions.get("states",{})).get(mission_id,{})
		state["combat_clearance"] = {"operation_id":current.encounter_id,"location_id":context.location_id,"world_minutes":life.total_minutes,"outcome":"victory"}
		# A cleared encounter supplies access/evidence; it never silently closes the case.
		state["evidence"] = Dictionary(state.get("evidence",{})).duplicate(true)
		state.evidence["combat_access"] = {"label":"Acceso despejado","text":"El control armado ha sido neutralizado. Puedes continuar la investigación sin ese obstáculo."}
		for probe: Dictionary in MissionInteractionCatalog.probes(mission_id):
			if str(probe.id)=="lead_b" and not state.evidence.has("lead_b"):
				state.evidence["lead_b"] = {"label":probe.label,"text":probe.evidence,"collected_at":life.total_minutes,"source":"combat_access"}
		if state.evidence.has("lead_a") and state.evidence.has("lead_b") and int(state.get("stage_index",0))==0: state["stage_index"] = 1
		life.reputation["heat"] = mini(100,int(life.reputation.get("heat",0))+2)


func suspension_policy() -> Dictionary:
	return {
		"exact_mid_combat_resume": false,
		"policy": "pre_encounter_checkpoint",
		"reason": "mid-combat tick/contacts/input snapshot is not yet persisted",
	}


func _apply_player_stats(actor: CombatActorState, player: PlayerState) -> void:
	if actor == null or progression == null:
		return
	var stats: Dictionary = progression.derived_stats(player)
	actor.max_hp = maxi(int(round(float(stats.get("hp", actor.max_hp)))), 1)
	actor.hp = actor.max_hp
	actor.max_stamina = maxf(float(stats.get("stamina", actor.max_stamina)), 1.0)
	actor.stamina = actor.max_stamina
	actor.armor = maxf(float(stats.get("armor", actor.armor)), 0.0)
	actor.action_cost_overrides["training_dodge"] = maxf(float(stats.get("dodge_cost", 18.0)), 0.0)
	actor.critical_chance_bonus = clampf(float(stats.get("critical_chance", 5.0)) / 100.0, 0.0, 1.0)
	actor.critical_multiplier = maxf(float(stats.get("critical_damage", 150.0)) / 100.0, 1.0)
	var strength: int = int(player.attributes.get("strength", 1))
	var melee_rank: int = int(player.skills.get("melee_mastery", 0))
	actor.damage_multiplier = 1.0 + maxf(float(strength - 1), 0.0) * 0.02 + float(melee_rank) * 0.05


func _apply_gear_profile(actor: CombatActorState, profile: Dictionary) -> void:
	if actor == null or profile.is_empty():
		return
	actor.armor = maxf(actor.armor + float(profile.get("armor_value", 0.0)), 0.0)
	for damage_type: Variant in Dictionary(profile.get("resistances", {})).keys():
		actor.resistances[str(damage_type)] = float(actor.resistances.get(str(damage_type), 0.0)) + float(profile["resistances"][damage_type])
	if str(profile.get("weapon_instance_id", "")).is_empty():
		return
	actor.equipped_action_id = str(profile.get("action_id", ""))
	actor.equipped_instance_id = str(profile.get("weapon_instance_id", ""))
	actor.base_damage_override = float(profile.get("base_damage", -1.0))
	actor.damage_type_override = str(profile.get("damage_type", ""))
	actor.armor_penetration_override = float(profile.get("armor_penetration", -1.0))
	actor.impact_override = float(profile.get("impact", -1.0))
	actor.equipped_critical_chance_bonus = float(profile.get("critical_chance_bonus", 0.0))
	actor.ammo_remaining = int(profile.get("ammo_loaded", -1)) if bool(profile.get("uses_ammo", false)) else -1
	actor.damage_multiplier *= maxf(float(profile.get("damage_multiplier", 1.0)), 0.0)
	if not actor.equipped_action_id.is_empty():
		if not actor.action_ids.has(actor.equipped_action_id):
			actor.action_ids.append(actor.equipped_action_id)
		actor.action_cost_overrides[actor.equipped_action_id] = maxf(float(profile.get("stamina_cost", 0.0)), 0.0)


func _apply_neural_profile(actor: CombatActorState, player: PlayerState) -> void:
	if actor == null or neural == null or player.neural == null or not player.neural.overclock_active():
		return
	var bonuses: Dictionary = Dictionary(neural.combat_profile(player).get("overclock_bonuses", {}))
	actor.damage_multiplier *= float(bonuses.get("damage_mult", 1.0))
	actor.action_cost_overrides["training_dodge"] = float(actor.action_cost_overrides.get("training_dodge", 18.0)) * float(bonuses.get("dodge_cost_mult", 1.0))


func _apply_result_state(life: LifeState, checkpoint: Variant) -> void:
	var player_actor: CombatActorState = current.actor("player")
	if player_actor != null and not player_actor.equipped_instance_id.is_empty() and player_actor.ammo_remaining >= 0:
		for slot: Variant in life.player.loadout.keys():
			var instance: Dictionary = life.player.loadout[slot]
			if str(instance.get("instance_id", "")) == player_actor.equipped_instance_id:
				instance["ammo_loaded"] = player_actor.ammo_remaining
				break
	if neural != null:
		var stress: float = neural.combat_result_stress()
		if stress > 0.0:
			neural.add_stress(life.player, stress)
	if current.outcome != "victory" or not checkpoint is Dictionary or life.player.world == null:
		return
	var context: Dictionary = Dictionary(checkpoint).get("world_context", {})
	if str(context.get("map_id", "")) != life.player.world.map_id:
		return
	var npc_id: String = str(context.get("npc_id", ""))
	for entry: Variant in life.player.world.npcs:
		if str(Dictionary(entry).get("npc_id", "")) == npc_id:
			Dictionary(entry)["state"] = "down"
			Dictionary(entry)["meter"] = 0.0
			break


func _log_error(message: String, context: Dictionary) -> void:
	if logger != null:
		logger.error("combat", message, context)
