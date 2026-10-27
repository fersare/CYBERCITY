class_name AdvisorService
extends RefCounted

const MAX_RECOMMENDATIONS: int = 3

var _data: LivingCityData
var _player_data: PlayerDataManager
var _travel: TravelService
var _world: WorldDirectorService
var _markets: MarketService


func _init(data: LivingCityData, player_data: PlayerDataManager, travel: TravelService, world: WorldDirectorService, markets: MarketService) -> void:
	_data = data
	_player_data = player_data
	_travel = travel
	_world = world
	_markets = markets


func recommendations(life: LifeState, now_minutes: int) -> Array:
	var candidates: Array = []
	var current_id: String = _travel.current_location(life)
	var current: Dictionary = _player_data.location(current_id)
	var sector_id: String = str(current.get("sector_id", "sector_street"))
	var weather: String = _world.weather_id(life, sector_id)
	var health := float(life.metadata.get("combat_health",1.0))
	if health<.6:
		var hostile: Dictionary = ExplorationSceneGraph.new(_player_data).snapshot(life,current_id).get("hostile",{})
		candidates.append(_rec(103,"combat_recovery","Recupérate antes del siguiente encuentro","Tu salud está al %d%%. %s" % [int(health*100),"Puedes descansar quince minutos aquí y recuperar un 25%." if hostile.is_empty() else "Hay un control armado en esta ubicación; busca un lugar seguro antes de descansar."],"nexus://city/field" if hostile.is_empty() else "nexus://city/map"))
	if weather in ["storm", "blackout", "fog"]:
		candidates.append(_rec(100, "route_weather", "Revisa la ruta antes de salir", "El sector registra %s; el tiempo y el riesgo de viaje cambiaron." % weather, "nexus://city/map?scan=1"))
	var stress: int = int(life.player.neural.stress) if life.player != null and life.player.neural != null else 0
	if stress>=20:
		for property_id: String in preload("res://living_city/livelihood_service.gd").residence_ids(life,now_minutes+60):
			var property := _data.property(property_id)
			if str(property.get("location_id",""))==current_id and _travel.can_access(life,current_id,now_minutes) and _travel.can_access(life,current_id,now_minutes+60):
				candidates.append(_rec(96,"home_rest","Puedes descansar en tu vivienda","Estás en %s. Una hora de descanso reduce 20 puntos de estrés sin gastar Credits." % property.name,"nexus://internet/residence?id="+property_id))
				break
	if stress >= 65:
		candidates.append(_rec(95, "neural_stress", "Reduce la carga neural", "Tu estrés neural está en %d. Una clínica o un consumible son opciones reales ahora." % stress, "nexus://profile/neural"))
	var credits: int = int(life.economy.get("credits", 0))
	var livelihood := preload("res://living_city/livelihood_service.gd")
	for job: Dictionary in livelihood.snapshot(life,_travel,_data,_player_data):
		if bool(job.active):
			candidates.append(_rec(91,"pending_delivery","Tienes una entrega pendiente",str(job.name)+" paga al entregar. "+str(job.reason),"nexus://internet/job?id="+str(job.id)))
			break
		if credits<1000 and bool(job.can_act) and int(job.cargo)==0:
			candidates.append(_rec(92,"local_work","Puedes cobrar un turno aquí","%s: %d CR, %d minutos y +%d estrés. Hay cupo y el lugar estará abierto." % [job.name,int(job.pay),int(job.minutes),int(job.stress)],"nexus://internet/job?id="+str(job.id)))
			break
	if life.properties.is_empty() and not livelihood.lease_active(life,"prop_cheap_room",now_minutes) and credits>=360 and stress>=20:
		candidates.append(_rec(72,"rent_room","Puedes alquilar antes de comprar","La cápsula cuesta 360 CR por tres días de juego. Revisa condiciones; no hay cobro automático.","nexus://internet/property?id=prop_cheap_room"))
	if credits < 200:
		candidates.append(_rec(90, "low_credits", "Evita transporte de pago", "Tu saldo es bajo. Caminar o usar un vehículo propio mantiene la ruta viable.", "nexus://city/map"))
	var tracked_id: String = str(life.missions.get("tracked_id", ""))
	for story: Dictionary in preload("res://living_city/internet_stories.gd").snapshot(life):
		if bool(story.state.get("introduced",false)) and not bool(story.state.get("acknowledged",false)) and str(story.operation.get("status","")) in ["completed","failed"]:
			candidates.append(_rec(83,"story_followup_"+str(story.id),"Tu contacto tiene una respuesta",str(story.name)+" conoce el resultado del caso. Puedes hablar sin comprar una vivienda ni repetir la misión.","nexus://internet/story?id="+str(story.id)))
			break
	var tracked: Dictionary = Dictionary(Dictionary(life.missions.get("states",{})).get(tracked_id,{}))
	if not tracked.is_empty() and str(tracked.get("status","")) not in ["completed","failed"]:
		var reason := "Puedes iniciar la operación que estás siguiendo." if str(tracked.get("status","")) in ["available","tracked","discovered"] else "Consulta el objetivo pendiente y los requisitos de ubicación antes de continuar."
		candidates.append(_rec(88, "tracked_mission", "Continúa la investigación seguida", reason, "nexus://operations/mission?id=" + tracked_id))
	if life.vehicles.is_empty() and credits >= int(_data.vehicle("veh_kestrel_s1").get("price", 18000)):
		candidates.append(_rec(65, "first_vehicle", "Hay un vehículo accesible", "Tu saldo cubre un vehículo personal; sus trayectos no cobran tarifa.", "nexus://internet/motornet?id=veh_kestrel_s1"))
	if life.properties.is_empty() and credits>=12000:
		candidates.append(_rec(70,"first_home","Puedes investigar una vivienda","Tu saldo cubre la cápsula del mercado. Contrasta el anuncio y sus condiciones antes de gastar; no necesitas comprarla para hablar con el barrio.","nexus://internet/property?id=prop_cheap_room"))
	if _markets.vendors_at(current_id).size() > 0:
		candidates.append(_rec(45, "local_vendor", "Hay servicios en esta ubicación", "El catálogo local está abierto y su stock fue actualizado hoy.", "nexus://internet/exchange?location=" + current_id))
	if candidates.is_empty():
		candidates.append(_rec(10, "city_stable", "La red está estable", "No detecto riesgos urgentes. Puedes explorar noticias, contactos o el mapa.", "nexus://internet/index"))
	candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.get("priority", 0)) > int(b.get("priority", 0)))
	return candidates.slice(0, mini(MAX_RECOMMENDATIONS, candidates.size()))


func _rec(priority: int, recommendation_id: String, title: String, reason: String, deep_link: String) -> Dictionary:
	return {"priority": priority, "recommendation_id": recommendation_id, "title": title, "reason": reason, "deep_link": deep_link}
