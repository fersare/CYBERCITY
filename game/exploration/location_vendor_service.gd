class_name LocationVendorService
extends RefCounted
var data: PlayerDataManager
var city: LivingCityData
var market: MarketService
var inventory: InventoryService
var economy: EconomyService
var crafting: CraftingService
var neural: NeuralService
var treatments: TreatmentService
var time_service: ActionTimeService
var _busy := false
const WOUND_CARE := "clinic_wound_care"

func _init(player_data: PlayerDataManager, living_data: LivingCityData, markets: MarketService, items: InventoryService, credits: EconomyService, repairs: CraftingService, implants: NeuralService, care: TreatmentService, clock_gateway: ActionTimeService) -> void:
	data=player_data; city=living_data; market=markets; inventory=items; economy=credits
	crafting=repairs; neural=implants; treatments=care; time_service=clock_gateway

func access(life: LifeState, vendor_id: String, finish_minutes := 0) -> Dictionary:
	var vendor := city.vendor(vendor_id)
	if vendor.is_empty(): return {"ok":false,"code":"unknown_vendor"}
	var state := ExplorationSceneGraph.new(data).snapshot(life,str(vendor.location_id))
	if state.is_empty() or not state.on_site: return {"ok":false,"code":"wrong_location"}
	if str(state.node)!="shop" or str(state.vendor_id)!=vendor_id: return {"ok":false,"code":"wrong_scene"}
	var hour := int((life.total_minutes+finish_minutes)/60)%24
	var opens := int(vendor.get("opens",0)); var closes := int(vendor.get("closes",24))
	var open_now := hour>=opens and hour<closes if opens<closes else hour>=opens or hour<closes
	if not open_now: return {"ok":false,"code":"vendor_closed"}
	return {"ok":true,"vendor":vendor,"scene":state}

func _base_price(definition_id: String) -> int:
	var result := 0
	for vendor: Dictionary in city.all("vendors"):
		for offer: Dictionary in vendor.get("offers",[]):
			if str(offer.item_id)!=definition_id: continue
			var price := int(offer.price)
			result=price if result==0 else mini(result,price)
	return result

func _sale_quote(instance: Dictionary) -> int:
	if not Dictionary(instance.get("mods",{})).is_empty() or int(instance.get("ammo_loaded",0))>0: return 0
	return maxi(0,floori(_base_price(str(instance.get("definition_id","")))*.35*(1-clampf(float(instance.get("wear",0))/100,0,.8))))

func _fee(definition: Dictionary, clinic: Dictionary, removal := false) -> int:
	var fees: Dictionary = data.neural_config().get("removal_fee" if removal else "install_fee",{})
	return roundi(int(fees.get(str(definition.get("quality","")),0))*float(clinic.get("price_multiplier",1)))

func snapshot(life: LifeState, vendor_id: String, mode := "buy", labeler: Callable = Callable()) -> Dictionary:
	var check := access(life,vendor_id)
	if not check.ok: return check
	var vendor: Dictionary = check.vendor
	var scene: Dictionary = check.scene
	var clinic_id := str(data.location(str(vendor.location_id)).get("clinic_id",""))
	var clinic := data.clinic(clinic_id)
	var tabs := [{"id":"buy","name":"COMPRAR"},{"id":"sell","name":"VENDER"}]
	if vendor.kind in ["market","workshop"]: tabs.append({"id":"repair","name":"REPARAR"})
	if vendor.kind=="clinic": tabs.append_array([{"id":"install","name":"INSTALAR"},{"id":"remove","name":"EXTRAER"},{"id":"treatment","name":"TERAPIAS"}])
	var allowed: Array = []
	for tab: Dictionary in tabs: allowed.append(str(tab.id))
	if not allowed.has(mode): mode="buy"
	var rows: Array = []
	if mode=="buy":
		for offer: Dictionary in market.catalog(life,vendor_id):
			if str(Dictionary(offer.definition).get("category",""))=="weapon" and data.weapon(str(offer.item_id)).is_empty(): continue
			var row := offer.duplicate(true)
			row["id"]=str(offer.item_id)
			rows.append(row)
	elif mode in ["sell","install","repair"]:
		var instances := life.player.inventory.duplicate(true)
		if mode=="repair": instances.append_array(life.player.loadout.values())
		for instance: Dictionary in instances:
			var definition := data.item(str(instance.get("definition_id","")))
			var id := str(instance.get("instance_id",""))
			if definition.is_empty(): continue
			var price := _sale_quote(instance) if mode=="sell" else 0
			if mode=="sell" and price<=0: continue
			if mode=="install":
				definition=data.cyberware(str(instance.definition_id))
				if definition.is_empty(): continue
				price=_fee(definition,clinic)
			if mode=="repair":
				if data.weapon(str(instance.definition_id)).is_empty() or float(instance.get("wear",0))<=0: continue
				var config: Dictionary = data.repair_config()
				price=mini(int(config.get("wear_restored",0)),int(instance.wear))*int(config.get("credits_per_wear_point",0))
			rows.append({"id":id,"item_id":str(instance.definition_id),"definition":definition,"price":price,"stock":int(instance.get("quantity",1)),"instance":instance.duplicate(true)})
	elif mode=="treatment":
		rows.append({"id":WOUND_CARE,"item_id":WOUND_CARE,"definition":{"display_name":"Atención de heridas","description":"Limpieza, cierre de heridas y recuperación de 50 puntos porcentuales de salud. Intervención de 20 minutos.","category":"treatment"},"price":roundi(300*float(clinic.get("price_multiplier",1))),"stock":1 if float(life.metadata.get("combat_health",1))<1 else 0})
		for treatment_id: String in data.treatment_ids():
			var definition := data.treatment(treatment_id)
			if not bool(definition.get("clinic_required",false)): continue
			var eligible_clinics: Array = definition.get("clinics",[])
			if not eligible_clinics.is_empty() and not eligible_clinics.has(clinic_id): continue
			var services: Array = clinic.get("services",[])
			if not services.has("all") and not services.has(treatment_id): continue
			var applicable := float(life.player.neural.stress)>0 and float(definition.get("stress_delta",0))<0
			applicable=applicable or (float(life.player.neural.degradation)>maxf(0,float(definition.get("degradation_floor",0))) and float(definition.get("degradation_delta",0))<0)
			rows.append({"id":treatment_id,"item_id":treatment_id,"definition":definition,"price":int(definition.credits_cost),"stock":1 if applicable else 0})
	elif mode=="remove":
		for slot: String in life.player.neural.cyberware:
			var instance: Dictionary = life.player.neural.cyberware[slot]
			var definition := data.cyberware(str(instance.definition_id))
			rows.append({"id":slot,"item_id":str(instance.definition_id),"definition":definition,"price":_fee(definition,clinic,true),"stock":1,"instance":instance.duplicate(true)})
	for row: Dictionary in rows:
		var definition: Dictionary = row.definition
		row["name"]=str(definition.display_name) if definition.has("display_name") else labeler.call(str(definition.get("label_key","")),str(row.item_id)) if labeler.is_valid() else str(row.item_id)
		row["category"]=str(definition.get("category",data.definition_kind(str(row.item_id))))
		row["kind"]="treatment" if mode=="treatment" else "cyberware" if not data.cyberware(str(row.item_id)).is_empty() else ("weapon" if row.category=="weapon" else "armor" if row.category=="armor" else "item")
		row["description"]=str(definition.get("description",definition.get("description_key","")))
		if labeler.is_valid() and definition.has("description_key"): row.description=labeler.call(str(definition.description_key),"")
		row["quality"]=str(definition.get("quality",""))
		row["service_minutes"]=20 if str(row.id)==WOUND_CARE else 30 if mode=="treatment" else 15 if mode in ["install","remove"] else 5 if mode=="repair" else 0
		var weapon := data.weapon(str(row.item_id))
		if not weapon.is_empty():
			row.description="Daño %d · Penetración %d · Impacto %d." % [int(weapon.get("base_damage",0)),int(weapon.get("armor_penetration",0)),int(weapon.get("impact",0))]
			if int(weapon.get("magazine_size",0))>0: row.description+=" Cargador: %d." % int(weapon.magazine_size)
		var effect: Dictionary = definition.get("effect",{})
		if not effect.is_empty():
			row.description=str({"heal":"Botiquín para tratar heridas durante el combate.","stress_relief":"Reduce el estrés neural en %d puntos.","ammo":"Munición de reserva para armas compatibles. Se consume al recargar."}.get(str(effect.get("type","")),""))
			if str(effect.get("type",""))=="stress_relief": row.description=row.description % int(effect.get("amount",0))
		if mode=="treatment" and str(row.id)!=WOUND_CARE:
			row.description+=" Estrés: %d → %d. Degradación: %d → %d." % [int(life.player.neural.stress),clampi(int(life.player.neural.stress)+int(definition.get("stress_delta",0)),0,100),int(life.player.neural.degradation),clampi(maxi(int(life.player.neural.degradation)+int(definition.get("degradation_delta",0)),mini(int(life.player.neural.degradation),maxi(0,int(definition.get("degradation_floor",0))))),0,100)]
		if row.description.is_empty():
			row.description=str({"weapon":"Arma utilizable desde Equipo. Cada unidad conserva su condición y desgaste.","armor":"Protección equipable desde tu perfil.","consumable":"Suministro consumible de tu inventario.","ammo":"Munición compatible con el arma correspondiente.","material":"Material para reparación y mantenimiento.","cyberware":"Implante neural. La compra no incluye instalación."}.get(row.category,"Equipo disponible en este comercio."))
	return {"ok":true,"vendor_id":vendor_id,"name":vendor.name,"location_id":vendor.location_id,"contact":scene.contact,"contact_name":scene.contact_name,"greeting":scene.greeting,"image":scene.current.image,"mode":mode,"tabs":tabs,"rows":rows,"credits":economy.credits(life),"clinic_id":clinic_id,"health":float(life.metadata.get("combat_health",1)),"stress":float(life.player.neural.stress),"degradation":float(life.player.neural.degradation)}

func execute(life: LifeState, vendor_id: String, action: String, id: String, quantity := 1, operation_id := "") -> Dictionary:
	if life==null or _busy: return {"ok":false,"code":"busy"}
	if operation_id.is_empty(): operation_id=LifeState.create_id()
	var fingerprint := "%s|%s|%s|%d" % [vendor_id,action,id,quantity]
	var receipts: Dictionary = life.metadata.get("location_vendor_receipts",{})
	if receipts.has(operation_id):
		return {"ok":str(receipts[operation_id].fingerprint)==fingerprint,"code":"already_completed" if str(receipts[operation_id].fingerprint)==fingerprint else "operation_conflict"}
	var minutes := (20 if id==WOUND_CARE else 30) if action=="treatment" else 15 if action in ["install","remove"] else 5 if action=="repair" else 1 if action=="sell" else 0
	var check := access(life,vendor_id,minutes)
	if not check.ok: return check
	if action not in ["buy","sell","repair","install","remove","treatment"]: return {"ok":false,"code":"unknown_action"}
	if quantity<1 or quantity>99: return {"ok":false,"code":"invalid_quantity"}
	var view := snapshot(life,vendor_id,action)
	var offer := {}
	for row: Dictionary in view.get("rows",[]):
		if str(row.id)==id: offer=row; break
	if offer.is_empty(): return {"ok":false,"code":"item_not_available"}
	if action=="treatment" and int(offer.stock)==0: return {"ok":false,"code":"treatment_not_needed"}
	if action!="buy" and action!="sell" and quantity!=1: return {"ok":false,"code":"invalid_quantity"}
	var before_player := life.player.to_dict()
	var before_economy := life.economy.duplicate(true)
	var before_metadata := life.metadata.duplicate(true)
	var before_markets := life.markets.duplicate(true)
	var updated := receipts.duplicate(true)
	updated[operation_id]={"fingerprint":fingerprint,"at":life.total_minutes,"action":action,"vendor_id":vendor_id,"definition_id":offer.item_id,"quantity":quantity,"price":offer.price}
	life.metadata["location_vendor_receipts"]=updated
	_busy=true
	var result := {}
	match action:
		"buy": result=market.buy(life,vendor_id,id,quantity,operation_id)
		"sell":
			result=inventory.remove_item(life.player,id,quantity)
			if result.get("ok",false): result=economy.add_credits(life,int(offer.price)*quantity)
		"repair": result=crafting.repair(life.player,life,id)
		"install": result=neural.install(life.player,life,id,str(view.clinic_id))
		"remove": result=neural.remove(life.player,life,id,str(view.clinic_id))
		"treatment":
			if id==WOUND_CARE:
				result=economy.spend_credits(life,int(offer.price))
				if result.get("ok",false): life.metadata["combat_health"]=minf(1,float(life.metadata.get("combat_health",1))+.5)
			else: result=treatments.apply(life.player,life,id,str(view.clinic_id))
	if result.get("ok",false) and action!="buy":
		result=time_service.perform_dynamic("location_vendor_"+action,minutes,operation_id) if time_service!=null else {"ok":false,"code":"saving_required"}
	_busy=false
	if not result.get("ok",false):
		var previous := PlayerState.from_dict(before_player)
		life.player.inventory=previous.inventory; life.player.loadout=previous.loadout; life.player.neural=previous.neural
		life.economy=before_economy; life.metadata=before_metadata; life.markets=before_markets
	else:
		result["message"]=str({"buy":"Compra guardada. El objeto está en tu equipo.","sell":"Venta guardada. Recibiste %d CR." % (int(offer.price)*quantity),"repair":"Reparación guardada. Se han descontado los materiales y la tarifa.","install":"Intervención guardada. El implante ya está instalado.","remove":"Extracción guardada. El implante vuelve a tu inventario.","treatment":"Terapia completada. Tu estado neural se ha actualizado."}.get(action,"Servicio completado."))
		if id==WOUND_CARE: result.message="Heridas tratadas. Salud: %d%%." % roundi(float(life.metadata.combat_health)*100)
	result["operation_id"]=operation_id
	return result
