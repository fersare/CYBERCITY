extends RefCounted

const RENT_RATES := {"prop_cheap_room":120,"prop_apartment":380}
const LEASE_MINUTES := 4320
const JOBS := [
	{"id":"market_shift","name":"Turno de logística","contact":"Cooperativa del Mercado","origin":"loc_neon_market","destination":"","minutes":120,"pay":260,"stress":10,"cargo":0,"description":"Recibe mercancía, revisa los lotes y organiza los pedidos de los puestos. El turno se paga al terminar; no exige comprar una vivienda."},
	{"id":"scrap_shift","name":"Clasificación de componentes","contact":"Patio de recuperación","origin":"loc_industrial_scrap","destination":"","minutes":90,"pay":210,"stress":8,"cargo":0,"description":"Separa piezas reutilizables del descarte industrial. Además del jornal recibes un componente mecánico para reparaciones."},
	{"id":"clinic_delivery","name":"Suministros para la clínica","contact":"Dispensario de Calle","origin":"loc_neon_market","destination":"loc_street_clinic","minutes":10,"pay":180,"stress":3,"cargo":2,"description":"Recoge un paquete sellado de material clínico y entrégalo en recepción. Puedes llevarlo a pie; el trayecto consume su tiempo y tarifa habituales."},
	{"id":"industrial_delivery","name":"Carga para mantenimiento","contact":"Muelle de Contenedores","origin":"loc_port_container","destination":"loc_industrial_plant","minutes":20,"pay":650,"stress":6,"cargo":30,"description":"Transporta treinta plazas de repuestos hasta la planta. Necesitas un vehículo propio con espacio suficiente y debes llegar conduciendo el coche asignado."}
]

static func lease_active(life: LifeState, id: String, at: int) -> bool:
	var state: Dictionary=Dictionary(Dictionary(life.metadata.get("internet_v3",{})).get("homes",{})).get(id,{})
	return not life.properties.has(id) and int(state.get("lease_until",0))>at

static func residence_ids(life: LifeState, at: int) -> Array:
	var result: Array=life.properties.duplicate()
	for id: String in RENT_RATES:
		if lease_active(life,id,at) and not result.has(id): result.append(id)
	return result

func process_until(life: LifeState, now: int) -> Dictionary:
	preload("res://living_city/social_presence.gd").new().process_until(life,now)
	var web: Dictionary=Dictionary(life.metadata.get("internet_v3",{})).duplicate(true)
	var homes: Dictionary=Dictionary(web.get("homes",{})).duplicate(true)
	for id: String in RENT_RATES:
		if life.properties.has(id) or not homes.has(id): continue
		var state: Dictionary=homes[id]
		var until := int(state.get("lease_until",0))
		if until<=0: continue
		var expired := now>=until
		if not expired and now<until-360: continue
		var marker := "lease_expired_notice" if expired else "lease_warning_notice"
		if int(state.get(marker,0))==until: continue
		NotificationService.new().push(life,"housing","ALQUILER VENCIDO" if expired else "RENOVACIÓN DISPONIBLE","El contrato terminó. Tu equipo sigue guardado; puedes recuperarlo en horario público o renovar." if expired else "Quedan como máximo seis horas de juego. Renueva solo si quieres continuar; no habrá cobro automático.","nexus://internet/residence?id="+id,2,"lease:%s:%s:%d" % [id,marker,until],now)
		state[marker]=until; homes[id]=state
	web["homes"]=homes
	if not web.is_empty() and life.metadata.has("internet_v3"): life.metadata["internet_v3"]=web
	return {"ok":true}

static func job(id: String) -> Dictionary:
	for row: Dictionary in JOBS:
		if str(row.id)==id: return row.duplicate(true)
	return {}

static func state(life: LifeState) -> Dictionary:
	return Dictionary(life.metadata.get("livelihood_v1",{"claims":{},"delivery":{},"journal":[]})).duplicate(true)

static func vehicle_storage(life: LifeState, id: String) -> Array:
	return Array(Dictionary(Dictionary(life.metadata.get("vehicle_storage_v1",{})).get(id,{})).get("items",[])).duplicate(true)

static func reserved_cargo(life: LifeState, id: String) -> int:
	var delivery: Dictionary=state(life).get("delivery",{})
	return int(delivery.get("cargo",0)) if str(delivery.get("vehicle_id",""))==id and not id.is_empty() else 0

# TravelService preloads this helper. Do not reference its script type here:
# that creates a circular resource dependency and leaks scripts on shutdown.
static func snapshot(life: LifeState, travel: RefCounted, data: LivingCityData, player_data: PlayerDataManager) -> Array:
	var result: Array=[]
	var memory := state(life)
	var delivery: Dictionary=memory.get("delivery",{})
	var today := life.total_minutes/1440
	for definition: Dictionary in JOBS:
		var row := definition.duplicate(true)
		var started := str(delivery.get("id",""))==str(row.id)
		row["active"]=started
		row["delivery"]=delivery.duplicate(true) if started else {}
		row["on_site"]=travel.current_location(life)==str(row.destination if started else row.origin)
		row["location_id"]=str(row.destination if started else row.origin)
		row["location_name"]=str(player_data.location(str(row.location_id)).get("label_key",""))
		row["available_today"]=int(Dictionary(memory.get("claims",{})).get(str(row.id),-1))<today
		row["can_cancel"]=started and travel.current_location(life)==str(row.origin) and public_window(travel,str(row.origin),life.total_minutes,int(row.minutes))
		var reason := ""
		if not started and not bool(row.available_today): reason="El cupo de hoy ya se utilizó."
		elif not started and int(row.cargo)>0 and not delivery.is_empty(): reason="Termina o devuelve el reparto que ya llevas."
		elif int(row.cargo)>=30:
			var vehicle := data.vehicle(travel.owned_vehicle_id(life))
			if vehicle.is_empty() or not life.vehicles.has(travel.owned_vehicle_id(life)): reason="Necesitas un vehículo propio."
			elif not started and int(vehicle.storage)-vehicle_storage(life,str(vehicle.vehicle_id)).size()<int(row.cargo): reason="Necesitas treinta plazas libres en el maletero."
			elif started and (travel.owned_vehicle_id(life)!=str(delivery.get("vehicle_id","")) or str(life.player.world.travel.get("last_mode",""))!="vehicle" or str(life.player.world.travel.get("last_vehicle_id",""))!=str(delivery.get("vehicle_id",""))): reason="Llega conduciendo el vehículo asignado."
		if reason.is_empty() and not bool(row.on_site): reason="Viaja al lugar del encargo."
		if reason.is_empty() and not public_window(travel,str(row.location_id),life.total_minutes,int(row.minutes)): reason="El lugar no estará abierto durante toda la acción."
		if reason.is_empty() and life.player.neural.stress+int(row.stress)>100: reason="Descansa antes de trabajar: el turno supera tu límite de estrés."
		row["reason"]=reason; row["can_act"]=reason.is_empty(); result.append(row)
	return result

static func public_window(travel: RefCounted, location: String, start: int, minutes: int) -> bool:
	# End is exclusive: a shift finishing exactly at closing is valid.
	for at in range(start,start+maxi(1,minutes)): 
		if not travel.is_open(location,at): return false
	return true

static func apply(life: LifeState, action: String, id: String, travel: RefCounted, data: LivingCityData, player_data: PlayerDataManager, argument: String = "") -> Dictionary:
	var row := job(id)
	if row.is_empty(): return {"ok":false,"code":"unknown_job"}
	var memory := state(life)
	var delivery: Dictionary=memory.get("delivery",{})
	if action=="locate_job":
		if argument not in ["","origin"]: return {"ok":false,"code":"invalid_destination"}
		var location := str(row.destination) if str(delivery.get("id",""))==id and argument!="origin" else str(row.origin)
		var discovered: Dictionary=travel.discover(life,location)
		if not discovered.get("ok",false): return discovered
		return {"ok":true,"minutes":0,"message":"Dirección del encargo localizada.","location_id":location}
	var current: String=travel.current_location(life)
	var minutes := int(row.minutes)
	var day := life.total_minutes/1440
	var claims: Dictionary=memory.get("claims",{}).duplicate(true)
	var pay := 0
	if action=="cancel_delivery":
		if str(delivery.get("id",""))!=id: return {"ok":false,"code":"no_delivery"}
		if current!=str(row.origin): return {"ok":false,"code":"return_cargo_to_origin"}
		if not public_window(travel,current,life.total_minutes,minutes): return {"ok":false,"code":"closing_soon"}
		memory["delivery"]={}
	elif action=="work":
		var view: Dictionary={}
		for value: Dictionary in snapshot(life,travel,data,player_data):
			if str(value.id)==id: view=value; break
		if not bool(view.get("can_act",false)): return {"ok":false,"code":"work_unavailable","message":view.get("reason","Encargo no disponible.")}
		if int(row.cargo)>0 and delivery.is_empty():
			var vehicle_id: String=travel.owned_vehicle_id(life) if int(row.cargo)>=30 else ""
			memory["delivery"]={"id":id,"accepted_at":life.total_minutes,"cargo":row.cargo,"vehicle_id":vehicle_id}
			claims[id]=day
		elif int(row.cargo)>0:
			memory["delivery"]={}; pay=int(row.pay)
		else:
			claims[id]=day; pay=int(row.pay)
			if id=="scrap_shift":
				var added := InventoryService.new(player_data).add_item(life.player,"mat_mechanical",1)
				if not added.get("ok",false): return added
		if pay>0: life.player.neural.stress+=int(row.stress)
	else: return {"ok":false,"code":"unknown_action"}
	life.economy["credits"]=int(life.economy.get("credits",0))+pay
	memory["claims"]=claims
	var message := "Carga devuelta. El cupo de hoy no se reinicia." if action=="cancel_delivery" else ("Recibiste %d CR por %s." % [pay,row.name] if pay>0 else "Carga recogida. Viaja al destino y entrégala para cobrar.")
	var journal: Array=memory.get("journal",[]).duplicate(true)
	journal.push_front({"job_id":id,"body":message,"credits":pay,"time":life.total_minutes+minutes})
	memory["journal"]=journal.slice(0,100); life.metadata["livelihood_v1"]=memory
	NotificationService.new().push(life,"work","ENCARGO ACTUALIZADO",message,"nexus://internet/job?id="+id,1,"work:%s:%s:%d" % [id,action,life.total_minutes],life.total_minutes+minutes)
	return {"ok":true,"minutes":minutes,"message":message,"paid":pay}
