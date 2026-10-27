extends RefCounted

# Public leads are not the physical evidence required by Operations.
const CASES := {
	"walls": {
		"title":"¿Quién escucha al bloque 8?", "sector":"sector_street", "contact":"mara_voss", "name":"Mara Voss", "home":"prop_cheap_room", "vendor":"vendor_neon_market", "mission":"mission_apartment_voices",
		"intro":"Varias personas oyen sus conversaciones desde viviendas vacías. Unos quieren desconectar todo; otros dicen que esa red ayuda a encontrar desaparecidos.",
		"sources":[
			{"id":"resident","author":"Vecina del bloque 8","label":"Lo que oyó una residente","text":"Escuché mi discusión del lunes al otro lado del pasillo. No vi quién controla el altavoz. Mi hermana dice que el mismo nodo encontró el comunicador de su hijo."},
			{"id":"maintenance","author":"Tablón de mantenimiento","label":"El contrato del edificio","text":"El servicio anunciado es acústica comunitaria. El contrato no autoriza vender perfiles de voz. No demuestra qué hace ahora el nodo: hace falta comprobarlo allí."}
		],
		"reply":"Puedo indicarte el bloque. No prometas borrar toda la red sin saber a quién perjudicarías. Mi ayuda no demuestra quién está detrás de las grabaciones.",
		"public":"El bloque conoce el resultado de tu investigación. Hay presión para cambiar la red, pero también vecinos preocupados por sus familiares.",
		"protected":"La evidencia quedó en manos de los implicados. Mara agradece que no difundieras conversaciones privadas; el debate del bloque sigue abierto.",
		"failed":"Mara sabe que retiraste la investigación. No te pagará por un resultado inexistente, pero puedes seguir comprando y viviendo en el barrio."
	},
	"shift": {
		"title":"Los nombres que faltan en el turno 19", "sector":"sector_industrial", "contact":"zero_kai", "name":"Zero Kai", "home":"prop_workshop", "vendor":"vendor_industrial_scrap", "mission":"mission_vanishing_shift",
		"intro":"La fábrica registra entradas de trabajadores que no aparecen en la nómina. La explicación más fácil es un fraude; quienes hacen ese turno no quieren que se publiquen sus nombres.",
		"sources":[
			{"id":"worker","author":"Trabajador con identidad reservada","label":"La petición del turno","text":"Entramos por una puerta que sí tiene lector. Cobrar fuera de la nómina no significa que hayamos desaparecido. Si envías nuestros nombres a seguridad, algunos no volverán."},
			{"id":"ledger","author":"Archivo laboral público","label":"Nómina y control de entrada","text":"El listado oficial no contiene un turno 19. El lector registra entradas agregadas. Es una contradicción comprobable, no una prueba de secuestro ni un permiso para divulgar identidades."}
		],
		"reply":"Ve a fabricación y contrasta el registro paralelo. No lleves una conclusión comprada de antemano. Yo te paso el contacto, no una autorización para entrar fuera de horario.",
		"public":"Kai ha visto que el caso salió a la luz. La fábrica ya no puede ignorarlo, aunque los trabajadores temen quién reutilizará los datos.",
		"protected":"Kai reconoce que entregaste la evidencia sin exponer a todo el turno. Eso no convierte a la fábrica en segura: conserva sus controles y horarios.",
		"failed":"Kai conserva tu retirada. No hay favor ni honorarios por el caso, y la situación del turno sigue sin resolver."
	},
	"rescue": {
		"title":"Una factura después del rescate", "sector":"sector_corporate", "contact":"ivo_kestrel", "name":"Ivo Kestrel", "home":"prop_secure_condo", "vendor":"vendor_corporate_clinic", "mission":"mission_false_rescue",
		"intro":"Familias reciben cargos de una ambulancia clandestina. Hay indicios de tráfico biométrico, pero cancelar la extracción de golpe puede dejar a un paciente sin atención.",
		"sources":[
			{"id":"family","author":"Familiar de un paciente","label":"El segundo cargo","text":"Pagamos el traslado y llegó otra factura por custodia de identidad. Mi padre sigue necesitando la clínica. Quiero saber qué vendieron, no que lo saquen de una camilla para hacer una denuncia."},
			{"id":"policy","author":"Registro de prestaciones","label":"Lo que cubre el traslado","text":"El servicio de transporte no incluye cesión de biometría. Una factura no identifica al comprador. El registro de la próxima extracción puede aclararlo sin interrumpir el tratamiento."}
		],
		"reply":"Puedo ponerte sobre la pista en la clínica corporativa. Mi llave no te concede acceso médico. Investiga durante su horario y decide qué información puedes entregar sin comprometer al paciente.",
		"public":"Ivo ha recibido tu resultado público. La denuncia hace visible el cobro, pero no sustituye la atención que aún necesita el paciente.",
		"protected":"Ivo confirma que el expediente llegó por un canal reservado. La familia mantiene su privacidad; la clínica no pasa a ser un servicio gratuito.",
		"failed":"Ivo acepta que te retiraras. La factura sigue sin aclararse. No se desbloquean honorarios ni recomendaciones comerciales."
	},
	"drydock": {
		"title":"Una voz bajo el dique", "sector":"sector_port", "contact":"dock_union", "name":"Sindicato 47", "home":"prop_safehouse", "vendor":"vendor_port_container", "mission":"mission_drydock_signal",
		"intro":"Un repetidor recoge una llamada desde una sección oficialmente vacía. La empresa habla de eco; un operario afirma haber oído una petición de ayuda.",
		"sources":[
			{"id":"operator","author":"Operario de guardia","label":"La escucha del operario","text":"Oí una voz pedir que no cerraran el paso. No pude comprobar si era una grabación. Tengo un fragmento, no una lista de personas atrapadas."},
			{"id":"manifest","author":"Parte portuario","label":"La versión del puerto","text":"El parte marca la sección como sellada y sin ocupantes. El repetidor sigue consumiendo energía. Para distinguir una avería de una llamada real hay que comprobar el origen en el taller del puerto."}
		],
		"reply":"Te indicamos el taller del puerto. Comprueba la señal antes de difundir una lista de supuestas víctimas. La marea y los accesos siguen siendo un problema real.",
		"public":"El sindicato ha leído el resultado público. La señal ya no es un rumor, aunque difundirla aumenta la atención sobre el dique.",
		"protected":"El sindicato recibió la información sin convertir a los operarios en un espectáculo. Conserva tu ayuda y la discreción con que trataste la llamada.",
		"failed":"El sindicato registra tu retirada. No hay recompensa de contacto por una llamada que no terminaste de investigar."
	}
}

static func entry(id: String) -> Dictionary:
	return Dictionary(CASES.get(id,{})).duplicate(true)

static func state(life: LifeState, id: String) -> Dictionary:
	return Dictionary(Dictionary(life.metadata.get("internet_v3",{})).get("stories",{})).get(id,{}).duplicate(true)

static func origin(life: LifeState, mission_id: String) -> Dictionary:
	for id: String in CASES:
		if str(CASES[id].mission)==mission_id and bool(state(life,id).get("introduced",false)):
			return {"id":id,"title":CASES[id].title,"name":CASES[id].name,"link":"nexus://internet/story?id="+id}
	return {}

static func relationship(life: LifeState, account: String) -> Dictionary:
	return Dictionary(Dictionary(life.social.get("contacts",{})).get(account,{})).duplicate(true)

static func relationship_label(value: int) -> String:
	return "Confianza" if value>=3 else ("Acercamiento" if value>0 else ("Reservas" if value<0 else "Sin compromiso"))

static func snapshot(life: LifeState) -> Array:
	var result: Array=[]
	var missions := MissionService.new()
	for id: String in CASES:
		var row := entry(id)
		row["id"]=id; row["state"]=state(life,id)
		row["relationship"]=relationship(life,str(row.contact))
		row["relation_label"]=relationship_label(int(row.relationship.get("trust",0)))
		row["operation"]=missions.state_for(life,str(row.mission))
		row["kept_promise"]=str(row.state.get("stance",""))!="discreet" or str(row.operation.get("outcome_id",""))!="public"
		row["favor_percent"]=3 if bool(row.kept_promise) else 2
		row["fee"]=250 if bool(row.kept_promise) else 150
		row["status_name"]="Resultado recibido" if bool(row.state.get("acknowledged",false)) else ("Respuesta pendiente" if str(row.operation.get("status","")) in ["completed","failed"] and bool(row.state.get("introduced",false)) else ("Investigación disponible" if not row.operation.is_empty() else "Por contrastar"))
		result.append(row)
	return result

# Called only on a candidate LifeState; InternetService owns the disk commit.
static func apply(life: LifeState, web: Dictionary, action: String, id: String, argument: String) -> Dictionary:
	var row := entry(id)
	if row.is_empty(): return {"ok":false,"code":"unknown_story"}
	var stories: Dictionary=web.get("stories",{}).duplicate(true)
	var progress: Dictionary=Dictionary(stories.get(id,{})).duplicate(true)
	var contacts: Dictionary=life.social.get("contacts",{}).duplicate(true)
	var contact: Dictionary=Dictionary(contacts.get(str(row.contact),{})).duplicate(true)
	var minutes := 0
	var message := ""
	var operation := MissionService.new().state_for(life,str(row.mission))
	match action:
		"story_read":
			var found: Dictionary={}
			for source: Dictionary in row.sources:
				if str(source.id)==argument: found=source
			if found.is_empty(): return {"ok":false,"code":"unknown_source"}
			var read: Array=progress.get("read",[]).duplicate()
			if read.has(argument): return {"ok":false,"code":"already_collected"}
			read.append(argument); progress["read"]=read; minutes=5
			message=str(found.text)
		"story_reply":
			if Array(progress.get("read",[])).size()<2: return {"ok":false,"code":"sources_required"}
			if not str(progress.get("stance","")).is_empty(): return {"ok":false,"code":"decision_recorded"}
			if argument not in ["discreet","transparent"]: return {"ok":false,"code":"invalid_approach"}
			progress["stance"]=argument; progress["introduced"]=true; minutes=10
			contact["status"]="connected"; contact["last_story_id"]=id
			contact["trust"]=int(contact.get("trust",0))+(2 if argument=="discreet" else 1)
			contact["intel"]=int(contact.get("intel",0))+1
			var unlocked := MissionService.new(null,NotificationService.new()).unlock(life,str(row.mission),life.total_minutes+minutes,"ghostline:"+id)
			if not unlocked.get("ok",false): return unlocked
			message=str(row.reply)+(" Has prometido mantener el resultado reservado y preservar la identidad de la fuente." if argument=="discreet" else " Has advertido que considerarás un resultado público, sin revelar su identidad.")
		"story_settle":
			if not bool(progress.get("introduced",false)): return {"ok":false,"code":"contact_required"}
			if not str(operation.get("status","")) in ["completed","failed"]: return {"ok":false,"code":"case_not_finished"}
			if bool(progress.get("acknowledged",false)): return {"ok":false,"code":"decision_recorded"}
			if operation.status=="failed":
				if argument!="accept": return {"ok":false,"code":"no_result_reward"}
				message=str(row.failed)
			else:
				if argument not in ["favor","fee"]: return {"ok":false,"code":"invalid_approach"}
				message=str(row.public if str(operation.outcome_id)=="public" else row.protected)
				var fulfilled := str(progress.get("stance",""))!="discreet" or str(operation.outcome_id)=="protected"
				contact["trust"]=int(contact.get("trust",0))+(1 if fulfilled else -2)
				if not fulfilled: message+=" La fuente recuerda que prometiste mantener el resultado reservado; su confianza ha bajado."
				if argument=="favor":
					contact["trust"]=int(contact.get("trust",0))+1
					var favors: Dictionary=contact.get("vendor_favors",{}).duplicate(true)
					var discount := 0.03 if fulfilled else 0.02
					favors[str(row.vendor)]=maxf(float(favors.get(str(row.vendor),0)),discount)
					contact["vendor_favors"]=favors
					message+=" Elegiste respaldo: %d%% de descuento en el comercio asociado, sin sumar otros favores." % int(round(discount*100))
				else:
					var fee := 250 if fulfilled else 150
					life.economy["credits"]=int(life.economy.get("credits",0))+fee
					message+=" Recibiste %d CR por tu tiempo. No recibes el descuento de este acuerdo." % fee
			progress["acknowledged"]=true; progress["settlement"]=argument; progress["result"]=message; minutes=5
		"story_share":
			if not bool(progress.get("introduced",false)) or str(operation.get("status",""))!="completed": return {"ok":false,"code":"verified_result_required"}
			if bool(progress.get("shared",false)): return {"ok":false,"code":"already_shared"}
			if str(operation.get("outcome_id",""))!="public": return {"ok":false,"code":"protected_result"}
			progress["shared"]=true
			var posts: Array=life.social.get("posts",[]).duplicate(true)
			posts.push_front({"post_id":"story:"+id,"account_id":"protagonist","body":str(row.title)+". He completado la investigación y entregado el resultado público. No publico nombres de testigos ni datos personales.","posted_at":life.total_minutes,"deep_link":"nexus://internet/story?id="+id,"visibility":"public"})
			# Never truncate the player's timeline when voluntarily sharing a case.
			life.social["posts"]=posts
			message="Resultado compartido sin identidades. El informe reservado nunca se convierte en una publicación."
		_:
			return {"ok":false,"code":"unknown_action"}
	contact["trust"]=clampi(int(contact.get("trust",0)),-5,10)
	if action in ["story_reply","story_settle"]:
		contacts[str(row.contact)]=contact; life.social["contacts"]=contacts
		var messages: Array=progress.get("messages",[]).duplicate(true)
		messages.append({"text":message,"time":life.total_minutes+minutes,"action":action})
		progress["messages"]=messages.slice(-24)
	stories[id]=progress; web["stories"]=stories
	return {"ok":true,"message":message,"minutes":minutes,"mission_id":row.mission}

# Runs before the Operations transaction saves, never from rendering a snapshot.
static func reconcile(life: LifeState, mission_id: String) -> void:
	var found := origin(life,mission_id)
	if found.is_empty(): return
	var mission := MissionService.new().state_for(life,mission_id)
	if str(mission.get("status","")) not in ["completed","failed"]: return
	var web: Dictionary=Dictionary(life.metadata.get("internet_v3",{})).duplicate(true)
	var stories: Dictionary=web.get("stories",{}).duplicate(true)
	var progress: Dictionary=Dictionary(stories.get(str(found.id),{})).duplicate(true)
	if bool(progress.get("notified",false)) or bool(progress.get("acknowledged",false)): return
	progress["notified"]=true; stories[str(found.id)]=progress; web["stories"]=stories
	life.metadata["internet_v3"]=web
	NotificationService.new().push(life,"internet","RESPUESTA DE "+str(found.name).to_upper(),"El contacto quiere hablar del resultado de "+str(found.title)+".",str(found.link),2,"story_followup:"+str(found.id),life.total_minutes)
