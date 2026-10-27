class_name InternetService
extends RefCounted

var _data: LivingCityData
var _player_data: PlayerDataManager
var _saves: SaveCoordinator
var _events: EventHub
var _clock: WorldClock
var _travel: TravelService
var _busy := false
const Art = preload("res://ui/visual_asset_registry.gd")
const Stories = preload("res://living_city/internet_stories.gd")
const Livelihood = preload("res://living_city/livelihood_service.gd")
const Culture = preload("res://living_city/social_culture.gd")
const Presence = preload("res://living_city/social_presence.gd")

func _init(data: LivingCityData, player_data: PlayerDataManager, saves: SaveCoordinator, events: EventHub, clock: WorldClock, travel: TravelService) -> void:
	_data=data; _player_data=player_data; _saves=saves; _events=events; _clock=clock; _travel=travel
	_travel.bind_city_data(data)

func memory(life: LifeState) -> Dictionary:
	return Dictionary(life.metadata.get("internet_v3",{"version":3,"favorites":[],"homes":{},"primary":"","journal":[],"receipts":{}})).duplicate(true)

func housing(life: LifeState, id: String) -> Dictionary:
	var row := _data.property(id)
	if row.is_empty(): return {}
	row.merge(HousingCatalog.entry(id),true)
	row["storage_capacity"]=int(row.get("storage",0))
	var web := memory(life)
	var state: Dictionary=Dictionary(web.get("homes",{})).get(id,{})
	row["state"]=state.duplicate(true); row["owned"]=life.properties.has(id)
	row["rent_rate"]=int(Livelihood.RENT_RATES.get(id,0))
	row["rented"]=Livelihood.lease_active(life,id,life.total_minutes)
	row["residential"]=bool(row.owned) or bool(row.rented)
	row["lease_remaining"]=maxi(0,int(state.get("lease_until",0))-life.total_minutes)
	row["vendor_id"]=str(HousingCatalog.VENDORS.get(id,"")); row["vendor_name"]=str(_data.vendor(str(row.vendor_id)).get("name",""))
	row["primary"]=str(web.get("primary",""))==id and bool(row.residential)
	row["capacity"]=int(row.storage_capacity)*4/5 if str(state.get("agreement","private"))=="community" else int(row.storage_capacity)
	var read_only := LifeState.from_dict(life.to_dict(),life.life_id,life.revision)
	row["on_site"]=_travel.current_location(read_only)==str(row.location_id)
	row["open_now"]=_travel.can_access(life,str(row.location_id),life.total_minutes)
	row["cooperative_available"]=bool(state.get("contacted",false)) and bool(state.get("visited",false))
	row["job_available"]=row.cooperative_available and str(state.get("job_approach","")).is_empty()
	return row

func execute(life: LifeState, action: String, id: String, argument: String = "", operation_id: String = "") -> Dictionary:
	if life==null or _busy: return {"ok":false,"code":"busy"}
	if operation_id.is_empty(): operation_id=LifeState.create_id()
	var fingerprint := action+"|"+id+"|"+argument
	var web := memory(life)
	var receipt: Dictionary=Dictionary(web.get("receipts",{})).get(operation_id,{})
	if not receipt.is_empty():
		return {"ok":str(receipt.fingerprint)==fingerprint,"code":"already_completed" if str(receipt.fingerprint)==fingerprint else "operation_conflict","message":receipt.get("message",""),"location_id":receipt.get("location_id","")}
	var candidate := LifeState.from_dict(life.to_dict(),life.life_id,life.revision)
	var homes: Dictionary=web.get("homes",{}).duplicate(true)
	var state: Dictionary=Dictionary(homes.get(id,{})).duplicate(true)
	var row := housing(life,id)
	var minutes := 0
	var message := ""
	var event_name: StringName=&"internet_updated"
	var payload := {"action":action,"id":id,"visibility":"private","effects_persisted":true}
	var property_actions := ["registry","contact","visit","locate","buy_home","rent_home","primary","rest","deposit","withdraw","job","publish"]
	if action in property_actions and row.is_empty(): return {"ok":false,"code":"unknown_property"}
	var on_site := action in ["visit","rest","deposit","withdraw","job"]
	if on_site and not bool(row.on_site): return {"ok":false,"code":"wrong_location"}
	if on_site and not bool(row.open_now): return {"ok":false,"code":"location_closed"}
	if action in ["primary","rest","deposit"] and not bool(row.residential): return {"ok":false,"code":"not_owned"}
	if action=="withdraw" and not bool(row.residential) and int(state.get("lease_until",0))<=0: return {"ok":false,"code":"not_owned"}
	if action in ["rest","deposit"] and not bool(row.owned) and not Livelihood.lease_active(life,id,life.total_minutes+(60 if action=="rest" else 10)): return {"ok":false,"code":"lease_ending"}
	if on_site and not _travel.can_access(life,str(row.location_id),life.total_minutes+(60 if action=="rest" else (45 if action=="job" else 10))): return {"ok":false,"code":"closing_soon"}
	match action:
		"social_follow", "social_like", "social_save", "social_reply", "social_publish", "social_comment":
			var social_result := SocialService.new().interact(candidate,action,id,argument)
			if not social_result.get("ok",false): return social_result
			message=str(social_result.message)
		"work", "cancel_delivery", "locate_job":
			var work_result := Livelihood.apply(candidate,action,id,_travel,_data,_player_data,argument)
			if not work_result.get("ok",false): return work_result
			minutes=int(work_result.get("minutes",0)); message=str(work_result.get("message",""))
			if int(work_result.get("paid",0))>0:
				event_name=&"work_completed"; payload["job_id"]=id; payload["credits"]=work_result.paid
			if work_result.has("location_id"): payload["location_id"]=work_result.location_id
		"trunk_deposit", "trunk_withdraw":
			if not candidate.vehicles.has(id): return {"ok":false,"code":"not_owned"}
			var vehicle := _data.vehicle(id)
			if vehicle.is_empty(): return {"ok":false,"code":"unknown_vehicle"}
			var storage := Livelihood.vehicle_storage(candidate,id)
			if action=="trunk_deposit" and storage.size()+Livelihood.reserved_cargo(candidate,id)>=int(vehicle.storage): return {"ok":false,"code":"storage_full"}
			var source: Array=candidate.player.inventory if action=="trunk_deposit" else storage
			var index := -1
			for i in range(source.size()):
				if str(source[i].get("instance_id",""))==argument: index=i; break
			if index<0: return {"ok":false,"code":"item_not_available"}
			if action=="trunk_deposit":
				for equipped: Variant in candidate.player.loadout.values():
					if equipped is Dictionary and str(equipped.get("instance_id",""))==argument: return {"ok":false,"code":"item_equipped"}
			else:
				for item: Dictionary in candidate.player.inventory:
					if str(item.instance_id)==argument: return {"ok":false,"code":"duplicate_instance"}
			var instance: Dictionary=source.pop_at(index)
			if action=="trunk_deposit": storage.append(instance)
			else: candidate.player.inventory.append(instance)
			var trunks: Dictionary=Dictionary(candidate.metadata.get("vehicle_storage_v1",{})).duplicate(true)
			trunks[id]={"items":storage}; candidate.metadata["vehicle_storage_v1"]=trunks
			minutes=5; message="Equipo guardado en el maletero." if action=="trunk_deposit" else "Equipo recuperado del maletero."
		"rent_home":
			if bool(row.owned): return {"ok":false,"code":"already_owned"}
			var rate := int(row.rent_rate)
			if rate<=0: return {"ok":false,"code":"rent_unavailable"}
			if int(candidate.economy.get("credits",0))<rate*3: return {"ok":false,"code":"insufficient_credits"}
			candidate.economy["credits"]=int(candidate.economy.get("credits",0))-rate*3
			state["lease_until"]=maxi(candidate.total_minutes,int(state.get("lease_until",0)))+Livelihood.LEASE_MINUTES
			state["storage"]=state.get("storage",[])
			message="Tres días de alquiler por %d CR. Sin renovación automática; tu equipo se conserva si vence." % (rate*3)
		"story_read", "story_reply", "story_settle", "story_share":
			var story_result := Stories.apply(candidate,web,action,id,argument)
			if not story_result.get("ok",false): return story_result
			minutes=int(story_result.get("minutes",0)); message=str(story_result.get("message",""))
			payload["story_id"]=id; payload["mission_id"]=story_result.get("mission_id","")
			if action=="story_reply":
				candidate.metadata["internet_v3"]=web
				Stories.reconcile(candidate,str(payload.mission_id)); web=memory(candidate)
		"favorite":
			if not _valid_link(life,id): return {"ok":false,"code":"unknown_link"}
			var favorites: Array=web.get("favorites",[]).duplicate()
			if favorites.has(id): favorites.erase(id); message="Favorito eliminado."
			else: favorites.append(id); message="Guardado en favoritos."
			web["favorites"]=favorites
		"read":
			var runtime: Dictionary=Dictionary(candidate.news.get("published",{})).get(id,{})
			if int(runtime.get("expires_at",0))>0 and int(runtime.expires_at)<=candidate.total_minutes: return {"ok":false,"code":"news_not_published"}
			var read_result := _quiet_news().mark_read(candidate,id,candidate.total_minutes)
			if not read_result.get("ok",false): return read_result
			message="Artículo leído."
		"accept_article":
			var published: Dictionary=candidate.news.get("published",{})
			var definition := _quiet_news().article(id)
			if not published.has(id) or str(definition.get("kind",""))!="mission": return {"ok":false,"code":"news_not_published"}
			var mission_id := str(definition.get("mission_id",""))
			var missions := MissionService.new()
			var unlocked := missions.unlock(candidate,mission_id,candidate.total_minutes,id)
			if not unlocked.get("ok",false): return unlocked
			var mission_state := missions.state_for(candidate,mission_id)
			if str(mission_state.get("status","")) in ["active","partial","completed","failed"]: return {"ok":false,"code":"mission_already_accepted"}
			var started := missions.start(candidate,mission_id)
			if not started.get("ok",false): return started
			mission_state=missions.state_for(candidate,mission_id)
			mission_state["started_at"]=candidate.total_minutes
			candidate.missions["states"][mission_id]=mission_state
			var located := _travel.discover(candidate,str(missions.definition(mission_id).get("location_id","")))
			if not located.get("ok",false): return located
			message="Misión aceptada: "+str(definition.text.es.title)
			event_name=&"mission_started"; payload["mission_id"]=mission_id; payload["source_news_id"]=id
			NotificationService.new().push(candidate,"mission","MISIÓN ACEPTADA",str(definition.text.es.title),"nexus://operations/mission?id="+mission_id,2,"accepted:"+mission_id,candidate.total_minutes)
		"registry":
			state["registry_checked"]=true; message=str(row.registry)
		"contact":
			state["contacted"]=true
			var contacts: Dictionary=candidate.social.get("contacts",{}).duplicate(true)
			var contact: Dictionary=Dictionary(contacts.get(str(row.contact),{})).duplicate(true)
			contact["status"]="connected"; contact["last_housing_id"]=id
			contacts[str(row.contact)]=contact; candidate.social["contacts"]=contacts
			message="Ya tienes a %s en tus contactos. %s" % [row.contact_name,row.testimony]
		"locate":
			var located := _travel.discover(candidate,str(row.location_id))
			if not located.get("ok",false): return located
			message="Dirección localizada en el mapa."
		"visit":
			state["visited"]=true; state["visited_at"]=candidate.total_minutes; minutes=10
			message=str(row.inspection)
		"buy_home":
			if life.properties.has(id): return {"ok":false,"code":"already_owned"}
			if argument not in ["private","community"]: return {"ok":false,"code":"invalid_agreement"}
			if argument=="community" and not bool(row.cooperative_available): return {"ok":false,"code":"contact_and_visit_required"}
			var price := int(row.price)*9/10 if argument=="community" else int(row.price)
			if int(candidate.economy.get("credits",0))<price: return {"ok":false,"code":"insufficient_credits"}
			candidate.economy["credits"]=int(candidate.economy.get("credits",0))-price
			candidate.properties.append(id); state["agreement"]=argument; state["paid"]=price; state["purchased_at"]=candidate.total_minutes
			state["lease_until"]=0
			state["storage"]=state.get("storage",[])
			message="%s adquirida por %d CR. Elige si será tu residencia principal." % [row.name,price]
			event_name=&"property_purchased"; payload["property_id"]=id; payload["sector_id"]=row.sector_id; payload["credits"]=price
			WorldDirectorService.new(_data).record_event(candidate,event_name,payload)
		"primary":
			web["primary"]=id; message="Residencia principal: "+str(row.name)+". Tu ubicación no cambia."
		"rest":
			minutes=60; candidate.player.neural.stress=maxf(0,candidate.player.neural.stress-20)
			if Array(row.benefits).has("heat_decay"): candidate.reputation["heat"]=maxi(0,int(candidate.reputation.get("heat",0))-2)
			message="Has descansado una hora. Estrés neural: %d/100." % int(candidate.player.neural.stress)
		"deposit", "withdraw":
			var storage: Array=state.get("storage",[]).duplicate(true)
			if action=="deposit" and storage.size()>=int(row.capacity): return {"ok":false,"code":"storage_full"}
			var source: Array=candidate.player.inventory if action=="deposit" else storage
			var index := -1
			for i in range(source.size()):
				if str(source[i].get("instance_id",""))==argument: index=i; break
			if index<0: return {"ok":false,"code":"item_not_available"}
			if action=="deposit":
				for equipped: Variant in candidate.player.loadout.values():
					if equipped is Dictionary and str(equipped.get("instance_id",""))==argument: return {"ok":false,"code":"item_equipped"}
			if action=="withdraw":
				for item: Dictionary in candidate.player.inventory:
					if str(item.instance_id)==argument: return {"ok":false,"code":"duplicate_instance"}
			var instance: Dictionary=source.pop_at(index)
			if action=="deposit": storage.append(instance)
			else: candidate.player.inventory.append(instance)
			state["storage"]=storage; message="Equipo guardado." if action=="deposit" else "Equipo recuperado."
		"job":
			if not bool(row.cooperative_available): return {"ok":false,"code":"contact_and_visit_required"}
			if not bool(row.job_available): return {"ok":false,"code":"job_already_done"}
			if argument not in ["report","repair"]: return {"ok":false,"code":"invalid_approach"}
			if argument=="repair":
				var material := ""
				for item: Dictionary in candidate.player.inventory:
					if str(item.get("definition_id",""))=="mat_mechanical" and int(item.get("quantity",0))>0: material=str(item.instance_id); break
				if material.is_empty(): return {"ok":false,"code":"material_required"}
				InventoryService.new(_player_data).remove_item(candidate.player,material,1)
			minutes=45; state["job_day"]=candidate.total_minutes/1440; state["job_approach"]=argument
			state["trust"]=int(state.get("trust",0))+(2 if argument=="repair" else 1)
			var contacts: Dictionary=candidate.social.get("contacts",{}).duplicate(true)
			var contact: Dictionary=Dictionary(contacts.get(str(row.contact),{})).duplicate(true)
			contact["trust"]=clampi(int(contact.get("trust",0))+(2 if argument=="repair" else 1),-5,10)
			contacts[str(row.contact)]=contact; candidate.social["contacts"]=contacts
			candidate.economy["credits"]=int(candidate.economy.get("credits",0))+(160 if argument=="repair" else 90)
			if argument=="repair":
				var sectors: Dictionary=candidate.world_director.get("sectors",{})
				if sectors.has(str(row.sector_id)): sectors[str(row.sector_id)]["infrastructure"]=mini(100,int(sectors[str(row.sector_id)].get("infrastructure",0))+1)
			message=str(row.repair if argument=="repair" else row.report)
			message+=" Recibiste %d CR." % (160 if argument=="repair" else 90)
			message+=" El contacto te recomienda para un %d%% de descuento en %s." % [5 if argument=="repair" else 2,row.vendor_name]
		"publish":
			if not bool(state.get("visited",false)): return {"ok":false,"code":"visit_required"}
			if bool(state.get("shared",false)): return {"ok":false,"code":"already_shared"}
			state["shared"]=true
			var posts: Array=candidate.social.get("posts",[]).duplicate(true)
			posts.push_front({"post_id":"housing:"+id,"account_id":"protagonist","body":row.inspection,"posted_at":candidate.total_minutes,"deep_link":"nexus://internet/forum?id="+id,"visibility":"public"})
			candidate.social["posts"]=posts; message="Comprobación publicada. No se ha publicado tu compra ni tu domicilio."
		"buy_vehicle":
			var vehicle := _data.vehicle(id)
			if vehicle.is_empty(): return {"ok":false,"code":"unknown_vehicle"}
			if life.vehicles.has(id): return {"ok":false,"code":"already_owned"}
			var price := int(vehicle.price)
			if int(candidate.economy.get("credits",0))<price: return {"ok":false,"code":"insufficient_credits"}
			candidate.economy["credits"]=int(candidate.economy.get("credits",0))-price
			candidate.vehicles.append(id)
			var delivery: Dictionary=Livelihood.state(candidate).get("delivery",{})
			if str(delivery.get("vehicle_id","")).is_empty(): _travel.register_owned_vehicle(candidate,id)
			message="%s adquirido. Transporte personal disponible sin tarifa." % vehicle.name
			if not str(delivery.get("vehicle_id","")).is_empty(): message+=" Se conserva el coche asignado a tu carga actual."
			event_name=&"vehicle_purchased"; payload["vehicle_id"]=id
			payload["sector_id"]="sector_port"
			WorldDirectorService.new(_data).record_event(candidate,event_name,payload)
		"select_vehicle":
			if not life.vehicles.has(id): return {"ok":false,"code":"not_owned"}
			var delivery: Dictionary=Livelihood.state(life).get("delivery",{})
			if not str(delivery.get("vehicle_id","")).is_empty() and str(delivery.vehicle_id)!=id: return {"ok":false,"code":"cargo_vehicle_assigned"}
			_travel.register_owned_vehicle(candidate,id); message="Vehículo seleccionado: "+str(_data.vehicle(id).name)
		"buy_item":
			var vendor := _data.vendor(id)
			if vendor.is_empty(): return {"ok":false,"code":"unknown_vendor"}
			if str(vendor.kind)=="darknet" and not _travel.discovered(candidate).has(str(vendor.location_id)): return {"ok":false,"code":"access_locked"}
			var market := MarketService.new(_data,_player_data,InventoryService.new(_player_data),EconomyService.new(),null)
			var offer: Dictionary={}
			for value: Dictionary in market.catalog(candidate,id):
				if str(value.item_id)==argument: offer=value; break
			if offer.is_empty(): return {"ok":false,"code":"unknown_item"}
			if int(offer.get("stock",0))<1: return {"ok":false,"code":"out_of_stock"}
			if int(candidate.economy.get("credits",0))<int(offer.price): return {"ok":false,"code":"insufficient_credits"}
			var added := InventoryService.new(_player_data).add_item(candidate.player,argument,1)
			if not added.get("ok",false): return added
			candidate.economy["credits"]=int(candidate.economy.get("credits",0))-int(offer.price)
			candidate.markets.stock[id+":"+argument]=int(offer.stock)-1
			message="Compra recibida en Equipo. No incluye instalación ni reparación."
			event_name=&"market_purchase"; payload["vendor_id"]=id; payload["item_id"]=argument; payload["quantity"]=1
		_:
			return {"ok":false,"code":"unknown_action"}
	if action in property_actions:
		homes[id]=state; web["homes"]=homes
		if action in ["contact","visit","buy_home","rent_home","job"]:
			var journal: Array=web.get("journal",[]).duplicate(true)
			journal.push_front({"property_id":id,"action":action,"body":message,"time":candidate.total_minutes+minutes})
			web["journal"]=journal.slice(0,100)
	var receipts: Dictionary=web.get("receipts",{}).duplicate(true)
	receipts[operation_id]={"fingerprint":fingerprint,"message":message,"location_id":payload.get("location_id","")}; web["receipts"]=receipts
	candidate.metadata["internet_v3"]=web
	candidate.total_minutes+=minutes
	var scheduled := WorldScheduleService.new().process_due(candidate,candidate.total_minutes)
	if not scheduled.get("ok",false): return scheduled
	WorldDirectorService.new(_data).process_until(candidate,candidate.total_minutes)
	_quiet_news().process_until(candidate,candidate.total_minutes)
	MarketService.new(_data,_player_data,InventoryService.new(_player_data),EconomyService.new(),null).process_until(candidate,candidate.total_minutes)
	Livelihood.new().process_until(candidate,candidate.total_minutes)
	if action=="rent_home":
		NotificationService.new().push(candidate,"housing","ALQUILER CONFIRMADO",message,"nexus://internet/residence?id="+id,1,"rent:%s:%d" % [id,int(state.get("lease_until",0))],candidate.total_minutes)
	if action in ["buy_home","buy_vehicle","contact","job"]:
		NotificationService.new().push(candidate,"internet","COMPRA CONFIRMADA" if action.begins_with("buy_") else ("RESPUESTA DEL CONTACTO" if action=="contact" else "ENCARGO RESUELTO"),message,"nexus://internet/"+("vehicle" if action=="buy_vehicle" else ("residence" if action=="buy_home" else "message"))+"?id="+id,1,"internet:"+action+":"+id,candidate.total_minutes)
	candidate.resolved_operations.append(operation_id)
	_busy=true
	var saved := _saves.save_life(candidate,life.revision)
	_busy=false
	if not saved.get("ok",false): return {"ok":false,"code":"save_failed","operation_id":operation_id}
	life.revision=candidate.revision; life.total_minutes=candidate.total_minutes
	life.metadata=candidate.metadata; life.economy=candidate.economy; life.properties=candidate.properties; life.vehicles=candidate.vehicles
	life.resolved_operations=candidate.resolved_operations; life.reputation=candidate.reputation; life.markets=candidate.markets
	life.news=candidate.news; life.missions=candidate.missions; life.notifications=candidate.notifications; life.social=candidate.social; life.world_director=candidate.world_director
	life.player.inventory=candidate.player.inventory; life.player.neural.stress=candidate.player.neural.stress
	life.player.world.travel=candidate.player.world.travel; life.player.world.scheduled_events=candidate.player.world.scheduled_events; life.player.world.processed_schedule_ids=candidate.player.world.processed_schedule_ids
	_clock.reset(life.total_minutes)
	if _events!=null:
		_events.publish(event_name,payload)
		if minutes>0: _events.publish(&"world_time_advanced",{"action_id":"internet_"+action,"minutes":minutes,"total_minutes":life.total_minutes,"effects_persisted":true})
		for due: Dictionary in scheduled.get("events",[]): _events.publish(&"world_schedule_due",{"schedule_id":due.schedule_id,"event_type":due.event_type,"payload":due.payload,"effects_persisted":true})
	return {"ok":true,"code":"committed","message":message,"operation_id":operation_id,"location_id":payload.get("location_id","")}

func _valid_link(life: LifeState, link: String) -> bool:
	if not link.begins_with("nexus://internet/"): return false
	var route := link.trim_prefix("nexus://internet/").get_slice("?",0)
	var id := link.get_slice("?id=",1) if link.contains("?id=") else ""
	if route in ["home","index","ghostline","myprofile","habgrid","motornet","exchange","darknet","messages","work"] and id.is_empty(): return true
	if route=="job": return not Livelihood.job(id).is_empty()
	if route=="exchange": return not _data.vendor(id).is_empty() and str(_data.vendor(id).get("kind",""))!="darknet"
	if route in ["property","residence","forum","message"]: return not _data.property(id).is_empty()
	if route=="vehicle": return not _data.vehicle(id).is_empty()
	if route=="trunk": return life.vehicles.has(id)
	if route=="article": return Dictionary(life.news.get("published",{})).has(id)
	if route=="story": return not Stories.entry(id).is_empty()
	if route=="profile": return id=="protagonist" or not SocialCatalog.profile(id).is_empty()
	if route=="post":
		var copy := LifeState.from_dict(life.to_dict(),life.life_id,life.revision)
		for post: Dictionary in SocialService.new().posts(copy):
			if str(post.get("post_id",""))==id: return true
	if route in ["product","darkproduct"]:
		var vendor := _data.vendor(id.get_slice("~",0))
		if vendor.is_empty(): return false
		if str(vendor.kind)=="darknet" and not _travel.discovered(life).has(str(vendor.location_id)): return false
		for offer: Dictionary in vendor.get("offers",[]):
			if str(offer.item_id)==id.get_slice("~",1): return true
	return false

func snapshot(life: LifeState, labeler: Callable = Callable()) -> Dictionary:
	life=LifeState.from_dict(life.to_dict(),life.life_id,life.revision)
	var web := memory(life)
	var properties: Array=[]
	for definition: Dictionary in _data.all("properties"):
		var row := housing(life,str(definition.property_id))
		row["id"]=row.property_id; row["image"]=Art.load_art("property",str(row.id))
		row["stored_items"]=_named_items(row.state.get("storage",[]),labeler)
		properties.append(row)
	var vehicles: Array=[]
	for definition: Dictionary in _data.all("vehicles"):
		var row := definition.duplicate(true)
		row["id"]=row.vehicle_id; row["owned"]=life.vehicles.has(str(row.id)); row["selected"]=_travel.owned_vehicle_id(life)==str(row.id)
		row["stored_items"]=_named_items(Livelihood.vehicle_storage(life,str(row.id)),labeler)
		row["reserved_cargo"]=Livelihood.reserved_cargo(life,str(row.id))
		var cargo_vehicle := str(Dictionary(Livelihood.state(life).get("delivery",{})).get("vehicle_id",""))
		row["selection_locked"]=not cargo_vehicle.is_empty() and cargo_vehicle!=str(row.id)
		row["cargo_vehicle_active"]=not cargo_vehicle.is_empty()
		row["effects"]=_travel.vehicle_effects(life,str(row.id))
		row["image"]=Art.load_art("vehicle",str(row.id)); row["front"]=Art.load_art("vehicle_front",str(row.id)); vehicles.append(row)
	var articles: Array=[]
	var mission_reader := MissionService.new()
	for definition: Dictionary in NewsService.new(mission_reader,NotificationService.new()).active_articles(life):
		var row := definition.duplicate(true)
		var runtime: Dictionary=row.get("runtime",{})
		if int(runtime.get("expires_at",0))>0 and int(runtime.expires_at)<=life.total_minutes: continue
		row["id"]=row.news_id
		var text: Dictionary=Dictionary(row.get("text",{})).get("es",{})
		row["title"]=text.get("title",""); row["body"]=text.get("body","")
		row["deck"]=text.get("deck",str(row.body).get_slice("\n",0))
		row["blocks"]=text.get("blocks",[])
		row["published_at"]=int(runtime.get("published_at",0))
		row["mission_state"]=mission_reader.state_for(life,str(row.get("mission_id",""))) if not str(row.get("mission_id","")).is_empty() else {}
		row["source_name"]={"mirage":"Mirage","independent":"Señal Cívica","underground":"Ghost Report","faction":"Canal de facción"}.get(str(row.source),"Fuente")
		row["kind_name"]={"normal":"Actualidad","story":"Archivo","mission":"Investigación"}.get(str(row.kind),"Archivo")
		row["image"]=_article_image(row)
		row["image_caption"]="Ilustración · "+str(NewsCatalog.SECTOR_NAMES.get(str(row.get("sector_id","")),"Cyber City"))
		articles.append(row)
	var vendors: Array=[]
	var market := MarketService.new(_data,_player_data,InventoryService.new(_player_data),EconomyService.new(),null)
	for definition: Dictionary in _data.all("vendors"):
		var row := definition.duplicate(true)
		row["id"]=row.vendor_id; row["darknet"]=str(row.kind)=="darknet"; row["offers"]=market.catalog(life,str(row.id))
		row["location_name"]=_item_label(str(_player_data.location(str(row.location_id)).get("label_key","")),labeler)
		for offer: Dictionary in row.offers:
			offer["name"]=_item_name(str(offer.item_id),labeler)
			var item := _player_data.item(str(offer.item_id))
			var category := str(item.get("category",""))
			if item.has("cyberware_id"): category="cyberware"
			elif item.has("weapon_id"): category="weapon"
			elif item.has("armor_id"): category="armor"
			offer["category"]=category; offer["definition"]=item
			offer["category_name"]={"weapon":"Armas","armor":"Protección","cyberware":"Implantes","tool":"Herramientas","material":"Materiales","consumable":"Suministros"}.get(category,"Equipo")
			offer["description"]=str(labeler.call(str(item.description_key),"")) if item.has("description_key") and labeler.is_valid() else ""
			# Item-category weapons (knives, batons) use the item pack, not firearm IDs.
			var art_family := "item" if item.has("item_id") else (category if category in ["weapon","armor","cyberware"] else "item")
			offer["image"]=Art.load_art(art_family,str(offer.item_id))
		vendors.append(row)
	var posts := SocialService.new().posts(life)
	for post: Dictionary in posts:
		post["id"]=str(post.get("post_id",post.get("dedupe_key","")))
		post["author"]=life.player.character_name if str(post.get("account_id",""))=="protagonist" else str(post.get("account_id",""))
		for account: Dictionary in SocialCatalog.accounts():
			if str(account.account_id)==str(post.get("account_id","")): post["author"]=account.name
		post["liked"]=bool(life.social.likes.get(str(post.id),false)); post["saved"]=bool(life.social.saved_posts.get(str(post.id),false))
		post["replies"]=life.social.post_replies.get(str(post.id),[]).duplicate(true)
		post["conversation"]=Array(post.get("authored_replies",[])).duplicate(true)+Array(post.replies)
		post["reaction_count"]=int(post.get("likes_received",post.get("baseline_likes",0)))+(1 if bool(post.liked) else 0)
		post["image"]=Art.load_art("social_photo",str(post.get("photo_id","")))
	var profiles: Array=[]
	for account: Dictionary in SocialCatalog.accounts():
		var profile := SocialCatalog.profile(str(account.account_id))
		profile["following"]=bool(life.social.following.get(str(profile.id),false))
		profile["avatar"]=Art.load_art("social_avatar",str(profile.get("avatar_id","")))
		profiles.append(profile)
	var own_profile := Presence.snapshot(life)
	own_profile["avatar"]=PlayerAppearanceCatalog.portrait(life.player.appearance_id,life.player.gender)
	profiles.append(own_profile)
	var social_photos: Array=[]
	for photo_row: Array in Culture.PHOTOS:
		var photo := Culture.photo(str(photo_row[0])); photo["image"]=Art.load_art("social_photo",str(photo.id)); social_photos.append(photo)
	var has_mechanical := false
	for item: Dictionary in life.player.inventory:
		if str(item.get("definition_id",""))=="mat_mechanical" and int(item.get("quantity",0))>0: has_mechanical=true
	var jobs := Livelihood.snapshot(life,_travel,_data,_player_data)
	for job: Dictionary in jobs:
		job["location_name"]=_item_label(str(job.location_name),labeler)
		var image_path := str(_player_data.location(str(job.location_id)).get("image",""))
		job["image"]=load(image_path) as Texture2D if ResourceLoader.exists(image_path) else null
	return {"total_minutes":life.total_minutes,"player_name":life.player.character_name,"profiles":profiles,"own_profile":own_profile,"social_photos":social_photos,"credits":int(life.economy.get("credits",0)),"stress":life.player.neural.stress,"properties":properties,"vehicles":vehicles,"articles":articles,"vendors":vendors,"posts":posts,"stories":Stories.snapshot(life),"jobs":jobs,"work_journal":Livelihood.state(life).get("journal",[]),"inventory":_named_items(life.player.inventory,labeler),"favorites":web.get("favorites",[]),"primary_home":web.get("primary",""),"journal":web.get("journal",[]),"has_mechanical":has_mechanical,"darknet_access":_travel.discovered(life).has("loc_hidden_antenna"),"unread":NotificationService.new().unread_count(life,life.total_minutes)}

func _item_label(key: String, labeler: Callable) -> String:
	return str(labeler.call(key,key)) if labeler.is_valid() else key.trim_prefix("loc.").replace("_"," ").capitalize()

func _item_name(id: String, labeler: Callable) -> String:
	var definition := _player_data.item(id)
	return str(labeler.call(str(definition.get("label_key","")),id)) if labeler.is_valid() else id.replace("_"," ").capitalize()

func _named_items(items: Array, labeler: Callable) -> Array:
	var result := items.duplicate(true)
	for item: Dictionary in result: item["name"]=_item_name(str(item.get("definition_id","")),labeler)
	return result

func _quiet_news() -> NewsService:
	var notifications := NotificationService.new()
	return NewsService.new(MissionService.new(null,notifications),notifications)

func _article_image(article: Dictionary) -> Texture2D:
	return preload("res://living_city/news_image_registry.gd").texture(article)
