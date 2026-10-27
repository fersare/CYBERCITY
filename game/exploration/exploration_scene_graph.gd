class_name ExplorationSceneGraph
extends RefCounted

const CATALOG := "res://content/definitions/exploration_v4.json"
const VIEWS := ["approach", "primary", "focus", "branch", "shop"]
const HOSTILE_SITES := {
	"loc_corpo_gate": {"name":"Control armado","group":"corporate","index":1},
	"loc_security_archive": {"name":"Perímetro de seguridad","group":"ccpd_cero","index":1},
	"loc_server_atrium": {"name":"Acceso intervenido","group":"transhuman_networks","index":1},
	"loc_hidden_antenna": {"name":"Señal hostil","groups":["red_veil","neural_anomalies"],"index":1},
	"loc_industrial_rail": {"name":"Intercepción de carga","group":"industrial","index":2},
	"loc_industrial_scrap": {"name":"Zona ocupada","group":"iron_serpents","index":1},
	"loc_port_customs": {"name":"Control del muelle","group":"port","index":1},
	"loc_port_container": {"name":"Carga mercenaria","group":"deadline_mercenaries","index":1},
	"loc_port_floodgate": {"name":"Vigilancia autónoma","group":"drones_robots","index":1},
}
static var _catalog: Dictionary = {}
var data: PlayerDataManager
var time_service: ActionTimeService
var _busy := false

func _init(player_data: PlayerDataManager, action_time: ActionTimeService = null) -> void:
	data = player_data
	time_service = action_time
	if _catalog.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(CATALOG))
		if parsed is Dictionary and int(parsed.get("schema_version",0)) == 4:
			for row: Dictionary in parsed.get("locations",[]): _catalog[str(row.location_id)] = row

func graph(location_id: String) -> Dictionary:
	if data.location(location_id).is_empty() or not _catalog.has(location_id): return {}
	var result: Dictionary = _catalog[location_id].duplicate(true)
	result["sector_id"] = data.location(location_id).sector_id
	var nodes := {}
	for row: Dictionary in result.nodes:
		var node := row.duplicate(true)
		node["neighbors"] = []
		node["media_available"] = ResourceLoader.exists(str(node.image))
		for exit: Dictionary in node.exits: node.neighbors.append(str(exit.to))
		nodes[str(node.id)] = node
	result["nodes"] = nodes
	return result

func validate_catalog() -> Array[String]:
	var errors: Array[String] = []
	for location_id: String in data.locations():
		var result := graph(location_id)
		if result.is_empty(): errors.append("missing graph: "+location_id); continue
		var reached: Array[String] = []
		var pending: Array[String] = [str(result.entry)]
		while not pending.is_empty():
			var id: String = pending.pop_back()
			if reached.has(id): continue
			if not result.nodes.has(id): errors.append("unknown node: "+location_id+"/"+id); continue
			reached.append(id)
			var node: Dictionary = result.nodes[id]
			if not node.media_available: errors.append("missing media: "+str(node.image))
			for exit: Dictionary in node.exits:
				var target := str(exit.to)
				if not result.nodes.has(target): errors.append("unknown exit: "+location_id+"/"+target); continue
				if not Array(result.nodes[target].neighbors).has(id): errors.append("one way exit: "+location_id+"/"+id)
				var anchor: Array = exit.anchor
				if anchor.size()!=2 or float(anchor[0])<0 or float(anchor[0])>1 or float(anchor[1])<0 or float(anchor[1])>1: errors.append("invalid anchor: "+location_id+"/"+id)
				pending.append(target)
		if reached.size()!=result.nodes.size(): errors.append("unreachable nodes: "+location_id)
	return errors

func current_node(life: LifeState, location_id: String) -> String:
	var result := graph(location_id)
	if result.is_empty(): return ""
	var entry: Dictionary = Dictionary(life.player.world.travel.get("exploration_nodes",{})).get(location_id,{})
	var id := str(entry.get("node",result.entry))
	return id if result.nodes.has(id) else str(result.entry)

func snapshot(life: LifeState, location_id: String) -> Dictionary:
	var result := graph(location_id)
	if result.is_empty() or life == null: return {}
	result["node"] = current_node(life,location_id)
	result["current"] = result.nodes[result.node].duplicate(true)
	result["description"] = result.current.description
	result["on_site"] = str(life.player.world.travel.get("current_location",data.default_location()))==location_id
	result["visited"] = Dictionary(Dictionary(life.player.world.travel.get("exploration_nodes",{})).get(location_id,{})).get("visited",[str(result.entry)])
	result["hostile"] = HOSTILE_SITES.get(location_id,{}).duplicate(true)
	if not result.hostile.get("groups",[]).is_empty():
		var groups: Array = result.hostile.groups
		result.hostile["group"] = groups[abs(int(life.world_seed+life.total_minutes/1440))%groups.size()]
	var cleared: Dictionary = life.player.world.travel.get("cleared_encounters",{})
	if cleared.has(location_id+":hostile") and int(cleared[location_id+":hostile"])>=int(life.total_minutes/1440): result.hostile={}
	var claims: Dictionary = life.metadata.get("exploration_claims",{})
	var interactions: Array = []
	for interaction: Dictionary in result.current.interactions:
		if interaction.condition=="unclaimed" and claims.has(str(interaction.value)): continue
		if interaction.condition=="mission": continue # Shell resolves current operation and stage.
		interactions.append(interaction.duplicate(true))
	result["interactions"] = interactions
	return result

func move(life: LifeState, location_id: String, node_id: String, operation_id: String = "") -> Dictionary:
	if _busy or life == null: return {"ok":false,"code":"busy"}
	if not operation_id.is_empty() and life.resolved_operations.has(operation_id): return {"ok":true,"code":"already_completed","minutes":0}
	var state := snapshot(life,location_id)
	if state.is_empty(): return {"ok":false,"code":"unknown_location"}
	if not state.on_site: return {"ok":false,"code":"wrong_location"}
	if node_id == str(state.node): return {"ok":true,"code":"already_there","minutes":0}
	var selected := {}
	for exit: Dictionary in state.current.exits:
		if str(exit.to)==node_id: selected=exit; break
	if selected.is_empty(): return {"ok":false,"code":"not_connected"}
	if not state.nodes[node_id].media_available: return {"ok":false,"code":"media_unavailable"}
	var before: Dictionary = Dictionary(life.player.world.travel.get("exploration_nodes",{})).duplicate(true)
	var nodes := before.duplicate(true)
	var visited: Array = Dictionary(nodes.get(location_id,{})).get("visited",[str(state.entry)]).duplicate()
	if not visited.has(node_id): visited.append(node_id)
	nodes[location_id]={"node":node_id,"visited":visited}
	life.player.world.travel["exploration_nodes"]=nodes
	_busy=true
	var result: Dictionary = time_service.perform_dynamic("local_scene_move",int(selected.minutes),operation_id) if time_service!=null else {"ok":true,"code":"moved","minutes":int(selected.minutes)}
	_busy=false
	if not result.get("ok",false): life.player.world.travel["exploration_nodes"]=before
	else: result["transition"]=selected.duplicate(true)
	return result

func collect(life: LifeState, location_id: String, claim_id: String, inventory: InventoryService, operation_id: String = "") -> Dictionary:
	if life==null or _busy: return {"ok":false,"code":"busy"}
	if not operation_id.is_empty() and life.resolved_operations.has(operation_id): return {"ok":true,"code":"already_completed"}
	var state := snapshot(life,location_id)
	if state.is_empty() or not state.on_site: return {"ok":false,"code":"wrong_location"}
	if Dictionary(life.metadata.get("exploration_claims",{})).has(claim_id): return {"ok":false,"code":"already_claimed"}
	var selected := {}
	for row: Dictionary in state.interactions:
		if str(row.id)=="collect" and str(row.value)==claim_id: selected=row; break
	if selected.is_empty(): return {"ok":false,"code":"wrong_scene"}
	if time_service==null: return {"ok":false,"code":"saving_required"}
	var before_inventory := life.player.inventory.duplicate(true)
	var before_claims: Dictionary = Dictionary(life.metadata.get("exploration_claims",{})).duplicate(true)
	var reward := inventory.add_item(life.player,str(selected.item_id),int(selected.quantity))
	if not reward.ok: return reward
	var claims := before_claims.duplicate(true)
	claims[claim_id]={"item_id":str(selected.item_id),"quantity":int(selected.quantity),"at":life.total_minutes}
	life.metadata["exploration_claims"]=claims
	_busy=true
	var result := time_service.perform_dynamic("scene_collect",2,operation_id)
	_busy=false
	if not result.get("ok",false):
		life.player.inventory=before_inventory
		life.metadata["exploration_claims"]=before_claims
	else: result["reward"]=selected.duplicate(true)
	return result

func encounter_context(life: LifeState, source: String, location_id: String, mission_id: String = "") -> Dictionary:
	if source not in ["mission","exploration","map_interest"]: return {"ok":false,"code":"invalid_source"}
	var state := snapshot(life,location_id)
	if state.is_empty() or not state.on_site: return {"ok":false,"code":"wrong_location"}
	if source=="mission":
		var mission := MissionService.new()
		var definition := mission.definition(mission_id)
		var progress := mission.state_for(life,mission_id)
		if definition.is_empty() or str(definition.get("location_id",""))!=location_id: return {"ok":false,"code":"wrong_mission_location"}
		if str(progress.get("status","")) not in ["active","partial"]: return {"ok":false,"code":"mission_not_active"}
		if progress.has("combat_clearance"): return {"ok":false,"code":"encounter_cleared"}
	elif state.hostile.is_empty(): return {"ok":false,"code":"no_hostile_interest"}
	var context := {"source":source,"location_id":location_id,"node_id":str(state.hostile_node) if source=="map_interest" else str(state.node),"mission_id":mission_id,"return_view":"missions" if source=="mission" else ("map" if source=="map_interest" else "field"),"interest_id":location_id+":hostile","mission_auto_complete":false}
	if not state.hostile.is_empty(): context["enemy_group"]=state.hostile.group
	return {"ok":true,"context":context}
