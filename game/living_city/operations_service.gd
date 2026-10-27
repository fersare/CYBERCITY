class_name OperationsService
extends RefCounted

const TERMINAL := ["completed", "failed"]
const InternetStories = preload("res://living_city/internet_stories.gd")
var _data: LivingCityData
var _player_data: PlayerDataManager
var _saves: SaveCoordinator
var _events: EventHub
var _clock: WorldClock
var _travel: TravelService
var _busy := false

func _init(data: LivingCityData, player_data: PlayerDataManager, saves: SaveCoordinator, events: EventHub, clock: WorldClock, travel: TravelService) -> void:
	_data=data; _player_data=player_data; _saves=saves; _events=events; _clock=clock; _travel=travel

func execute(life: LifeState, mission_id: String, action: String, expected_stage: int = -1) -> Dictionary:
	if _busy or life == null: return {"ok":false,"code":"busy"}
	var quiet := MissionService.new()
	var definition := quiet.definition(mission_id)
	var before := quiet.state_for(life,mission_id)
	if definition.is_empty() or before.is_empty(): return {"ok":false,"code":"unknown_mission"}
	var status := str(before.get("status","available"))
	if status in TERMINAL: return {"ok":false,"code":"mission_finished"}
	var stage := int(before.get("stage_index",0))
	if expected_stage>=0 and expected_stage!=stage: return {"ok":false,"code":"stale_action"}
	var on_site := action not in ["start","track","untrack","locate"]
	var destination := str(definition.location_id)
	if on_site:
		if status not in ["active","partial"]: return {"ok":false,"code":"mission_not_active"}
		if _travel.current_location(life)!=destination: return {"ok":false,"code":"wrong_location"}
		if not _travel.is_open(destination,life.total_minutes): return {"ok":false,"code":"location_closed"}
	var candidate := LifeState.from_dict(life.to_dict(),life.life_id,life.revision)
	var state := before.duplicate(true)
	var minutes := 0
	var event_name: StringName = &"mission_advanced"
	var result_text := ""
	var reward := 0
	match action:
		"locate":
			var located := _travel.discover(candidate,destination)
			if not located.get("ok",false): return located
			if located.get("code","")=="already_discovered": return {"ok":true,"code":"already_discovered"}
			event_name=&"mission_destination_revealed"; result_text="Destino localizado."
		"start":
			if status not in ["available","tracked","discovered"]: return {"ok":false,"code":"mission_not_available"}
			state["status"]="active"; candidate.missions["tracked_id"]=mission_id
			state["started_at"]=candidate.total_minutes
			_travel.discover(candidate,destination)
			event_name=&"mission_started"; result_text="Investigación iniciada."
		"track":
			if str(candidate.missions.get("tracked_id",""))==mission_id: return {"ok":true,"code":"already_tracked"}
			candidate.missions["tracked_id"]=mission_id
			event_name=&"mission_tracked"; result_text="Operación seguida."
		"untrack":
			if str(candidate.missions.get("tracked_id",""))!=mission_id: return {"ok":false,"code":"not_tracked"}
			candidate.missions["tracked_id"]=""
			event_name=&"mission_untracked"; result_text="Seguimiento desactivado. El progreso se conserva."
		"probe:lead_a", "probe:lead_b":
			if stage!=0: return {"ok":false,"code":"wrong_stage"}
			var evidence: Dictionary = state.get("evidence",{}).duplicate(true)
			var probe_id := action.get_slice(":",1)
			if evidence.has(probe_id): return {"ok":false,"code":"already_collected"}
			for probe: Dictionary in MissionInteractionCatalog.probes(mission_id):
				if str(probe.id)==probe_id:
					evidence[probe_id]={"label":probe.label,"text":probe.evidence,"collected_at":candidate.total_minutes}
					minutes=int(probe.minutes); result_text=str(probe.evidence)
			if minutes==0: return {"ok":false,"code":"unknown_probe"}
			state["evidence"]=evidence
			if evidence.has("lead_a") and evidence.has("lead_b"): state["stage_index"]=1
		"optional":
			if stage<1: return {"ok":false,"code":"evidence_required"}
			if bool(state.get("optional_completed",false)): return {"ok":false,"code":"already_collected"}
			state["optional_completed"]=true; minutes=10
			state["optional_evidence"]=str(definition.optional.objective)
			result_text="Objetivo opcional cumplido. La bonificación se entrega al cerrar el caso."
		"complication:verify", "complication:shield":
			if stage!=1: return {"ok":false,"code":"wrong_stage"}
			state["approach"]=action.get_slice(":",1); state["stage_index"]=2; minutes=15
			state["approach_heat"]=1 if state.approach=="verify" else -1
			result_text="Evidencia contrastada; mayor exposición de la investigación." if state.approach=="verify" else "Fuente protegida; parte de la evidencia permanecerá reservada."
			state["approach_record"]=result_text
		"resolve:public", "resolve:protected":
			if stage<2: return {"ok":false,"code":"evidence_required"}
			var outcome_id := action.get_slice(":",1)
			var outcome: Dictionary = {}
			for value: Dictionary in definition.outcomes:
				if str(value.outcome_id)==outcome_id: outcome=value
			if outcome.is_empty(): return {"ok":false,"code":"unknown_outcome"}
			state["status"]="completed"; state["stage_index"]=Array(definition.stages).size()
			state["outcome_id"]=outcome_id; state["outcome_label"]=outcome.label
			reward=int(definition.reward_credits)+(int(definition.optional.reward_credits) if bool(state.get("optional_completed",false)) else 0)
			state["reward_received"]=reward; state["resolved_at"]=candidate.total_minutes+5
			candidate.economy["credits"]=int(candidate.economy.get("credits",0))+reward
			candidate.reputation["global"]=int(candidate.reputation.get("global",0))+int(outcome.reputation)
			var heat_delta := int(outcome.heat)+int(state.get("approach_heat",0))
			var previous_heat := int(candidate.reputation.get("heat",0))
			candidate.reputation["heat"]=clampi(previous_heat+heat_delta,0,100)
			state["reputation_delta"]=int(outcome.reputation)
			state["heat_delta"]=int(candidate.reputation.heat)-previous_heat
			candidate.missions["tracked_id"]="" if str(candidate.missions.get("tracked_id",""))==mission_id else candidate.missions.get("tracked_id","")
			minutes=5; event_name=&"mission_resolved"; result_text="Caso cerrado. Recompensa recibida: %d CR." % reward
		"withdraw":
			state["status"]="failed"; state["outcome_id"]="withdrawn"; state["outcome_label"]="INVESTIGACIÓN RETIRADA"
			state["reward_received"]=0; state["resolved_at"]=candidate.total_minutes
			candidate.missions["tracked_id"]="" if str(candidate.missions.get("tracked_id",""))==mission_id else candidate.missions.get("tracked_id","")
			event_name=&"mission_resolved"; result_text="Investigación retirada. El expediente conserva la evidencia; no hay recompensa."
		_:
			return {"ok":false,"code":"unknown_action"}
	state["last_action_text"]=result_text
	candidate.missions.states[mission_id]=state
	candidate.total_minutes+=minutes
	var scheduled := WorldScheduleService.new().process_due(candidate,candidate.total_minutes)
	if not scheduled.get("ok",false): return scheduled
	var world := WorldDirectorService.new(_data)
	var social := SocialService.new()
	var notifications := NotificationService.new()
	var payload := {"mission_id":mission_id,"sector_id":definition.sector_id,"status":state.status,"stage_index":state.get("stage_index",0),"outcome_id":state.get("outcome_id",""),"reward_credits":reward,"effects_persisted":true}
	if not InternetStories.origin(candidate,mission_id).is_empty():
		# A private conversation is not permission to broadcast every investigation step.
		payload["visibility"]="public" if event_name==&"mission_resolved" and str(state.get("outcome_id",""))=="public" else "private"
	if event_name==&"mission_resolved":
		InternetStories.reconcile(candidate,mission_id)
		if state.status=="completed": world.record_event(candidate,event_name,payload)
		var archive: Array = candidate.metadata.get("operation_chronicle",[]).duplicate(true)
		archive.push_front({"mission_id":mission_id,"title":definition.title,"outcome":state.outcome_label,"reward":reward,"time":candidate.total_minutes})
		candidate.metadata["operation_chronicle"]=archive
	world.process_until(candidate,candidate.total_minutes)
	var news := NewsService.new(quiet,notifications)
	news.process_until(candidate,candidate.total_minutes)
	var market := MarketService.new(_data,_player_data,InventoryService.new(_player_data),EconomyService.new(),null)
	market.process_until(candidate,candidate.total_minutes)
	preload("res://living_city/livelihood_service.gd").new().process_until(candidate,candidate.total_minutes)
	social.react(candidate,event_name,payload,candidate.total_minutes)
	if on_site:
		notifications.push(candidate,"mission","CASO CERRADO" if event_name==&"mission_resolved" else "INVESTIGACIÓN ACTUALIZADA",str(definition.title),"nexus://operations/mission?id="+mission_id,2,"operation:%s:%s" % [mission_id,action],candidate.total_minutes)
	_busy=true
	var saved := _saves.save_life(candidate,life.revision)
	_busy=false
	if not saved.get("ok",false): return {"ok":false,"code":"save_failed","save_code":saved.get("code","")}
	# Keep the life and player identities: shell, travel and event bridge hold them.
	life.revision=candidate.revision; life.total_minutes=candidate.total_minutes
	life.missions=candidate.missions; life.economy=candidate.economy; life.reputation=candidate.reputation
	life.news=candidate.news; life.notifications=candidate.notifications; life.social=candidate.social
	life.world_director=candidate.world_director; life.markets=candidate.markets; life.metadata=candidate.metadata
	life.player.world.scheduled_events=candidate.player.world.scheduled_events
	life.player.world.processed_schedule_ids=candidate.player.world.processed_schedule_ids
	life.player.world.travel=candidate.player.world.travel
	_clock.reset(life.total_minutes)
	if _events!=null:
		_events.publish(event_name,payload)
		if minutes>0: _events.publish(&"world_time_advanced",{"action_id":"investigation","minutes":minutes,"total_minutes":life.total_minutes,"effects_persisted":true})
		for due: Dictionary in scheduled.get("events",[]):
			_events.publish(&"world_schedule_due",{"life_id":life.life_id,"schedule_id":due.schedule_id,"event_type":due.event_type,"due_minutes":due.due_minutes,"payload":due.payload,"effects_persisted":true})
	return {"ok":true,"code":"committed","message":result_text,"reward":reward,"minutes":minutes}
