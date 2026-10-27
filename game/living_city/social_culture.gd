extends RefCounted

# Original residents; verified identity is neither moral authority nor a paid badge.
const ACCOUNTS := [
	{"account_id":"luma_vale","name":"Luma Vale","kind":"creator","voice":"independent","bio":"Ropa recuperada, pisos pequeños y planes que salen regular. Colaboraciones siempre marcadas.","verified":true,"verification":"Identidad de creadora comprobada por Ghostline.","followers":18340},
	{"account_id":"nino_turno","name":"Nino","kind":"resident","voice":"independent","bio":"Mantenimiento nocturno. Si estoy despierto a las nueve, algo se rompió.","followers":184},
	{"account_id":"byte_pan","name":"Byte con pan","kind":"humor","voice":"underground","bio":"El futuro era esto: reiniciar la nevera. Memes propios y cero soporte técnico.","followers":6210},
	{"account_id":"tess_alba","name":"Tess Alba","kind":"journalist","voice":"independent","bio":"Reportera de movilidad. Lo que vi, lo que pregunté y lo que aún no pude confirmar.","verified":true,"verification":"Identidad profesional acreditada por Señal Cívica.","followers":8250},
	{"account_id":"mono_late","name":"Mono Late","kind":"musician","voice":"underground","bio":"Pincho desde mi cuarto. Si suena la alarma, no es parte del set.","followers":2340},
	{"account_id":"sol_rin","name":"Sol Rin","kind":"resident","voice":"independent","bio":"Plantas, gatos y alguna foto que no salió movida. Vivo aquí, no en un anuncio.","followers":73},
	{"account_id":"rhea_patch","name":"Rhea Patch","kind":"maker","voice":"independent","bio":"Reparo drones pequeños y documentamos los fallos, también los míos. No vendo milagros.","followers":1450},
	{"account_id":"cafe_lio","name":"Café Lío","kind":"business","voice":"independent","bio":"Café de barrio. Se nos acaba el pan antes que las ganas. Anuncios identificados.","verified":true,"verification":"Titularidad del comercio comprobada por Ghostline.","followers":930}
]

const PHOTOS := [
	["01_rooftop","Ventana al amanecer"],["02_noodles","Cena de turno"],["03_cat","Dueño del teclado"],["04_metro","De camino"],["05_rain","Lluvia en la ventana"],["06_coffee","Café de madrugada"],["07_dock","Fin de turno"],["08_selfie","Nos vemos fuera"],["09_ad","Estreno de auriculares"],["10_market","Mercado de noche"],["11_repairs","Por fin funciona"],["12_fog","Niebla en el puente"],["13_music","Sesión en casa"],["14_bakery","Antes de abrir"],["15_gym","Un intento cuenta"],["16_streetwear","Me lo quedo"],["17_game","Una partida más"],["18_lunch","Pausa breve"],["19_scooter","Mi primer arreglo"],["20_plant","Sigue viva"],["21_outage","Luces de emergencia"],["22_billboard","Publicidad hasta aquí"],["23_petdrone","Nuevo compañero"],["24_vintage","Todavía aguanta"],["25_sunset","Diez minutos de calma"],["26_puddle","Después de la lluvia"],["27_festival","Esta noche"],["28_meme","Reiniciando la paciencia"],["29_fashion","Antes de salir"],["30_breakfast","Día libre"]
]

# account, optional photo, authored post, two specific replies [author, text].
const POSTS := [
	["luma_vale","01_rooftop","El alquiler sube. Mi sueldo sigue en modo avión.",[["nino_turno","Mi casero ya actualizó a cobro automático. Yo sigo en manual."],["sol_rin","El gato tiene cara de que tampoco va a contribuir."]]],
	["nino_turno","06_coffee","El café ya se instaló. Falta que arranque el empleado.",[["byte_pan","prueba reiniciarte sin sueldo"],["rhea_patch","No te actualices antes del turno. Hablo por experiencia."]]],
	["sol_rin","03_cat","Le compré una cama. Eligió el teclado. Bien invertidos esos créditos.",[["mara_voss","Ahora el ordenador tiene administrador."],["luma_vale","La cama es para ti. Te está dando opciones."]]],
	["cafe_lio","14_bakery","Hoy sacamos pan de verdad. Se nota porque pesa y porque nadie quiere compartirlo. Abrimos cuando salga la primera tanda.",[["sol_rin","Reservaría dos pero sé que acabaría comiéndome cuatro."],["nino_turno","El café de verdad también existe o eso ya es ciencia ficción?"]]],
	["tess_alba","04_metro","Una cosa que no entra en los comunicados: a esta hora la gente necesita volver a casa, no una presentación de cuarenta diapositivas. Estoy reuniendo testimonios sobre accesibilidad, sin publicar datos personales.",[["dock_union","Pregunta también al personal de limpieza; sale después del último turno."],["civic_signal","Te escribimos por el canal de redacción, no en comentarios."]]],
	["mono_late","13_music","Ensayo nuevo. Mi vecina dice que el bajo está muy bien y que ojalá estuviera en otra casa.",[["byte_pan","crítica de proximidad"],["luma_vale","Ese set merece una sala. Y tu vecina unas vacaciones."]]],
	["rhea_patch","11_repairs","Luma trajo su dron. Voló nueve segundos y aterrizó por decisión propia. Vamos mejorando.",[["zero_kai","Lo importante es que las piezas cayeran juntas."],["nino_turno","Eso ya es más autonomía que la que tengo yo."]]],
	["byte_pan","28_meme","Yo: esta vez será una reparación rápida.\nLa reparación:",[["rhea_patch","La foto ofende porque es precisa."],["zero_kai","Falta la pieza que sobra al montarlo."]]],
	["luma_vale","09_ad","Publicidad. Probé estos auriculares durante el viaje. Aíslan bastante, pero el aviso del andén sigue entrando. No son un implante ni te dan reflejos: son auriculares.",[["dr_sato","Gracias por no venderlos como una mejora médica."],["mono_late","La gente necesita más reseñas donde no todo sea revolucionario."]]],
	["sol_rin","20_plant","Tercer mes y sigue viva. No sé si cuidé bien la planta o si ella me está cuidando a mí.",[["mara_voss","Las dos cosas pueden ser verdad."],["byte_pan","No la conectes a la red. Déjala tener paz."]]],
	["nino_turno","18_lunch","Comida de turno. Mi nutricionista dice que coma más colores y este táper tiene al menos tres.",[["dr_sato","Es una foto, no una consulta, pero verduras sí veo."],["cafe_lio","El café no cuenta como cuarto color. Ya preguntamos."]]],
	["luma_vale","29_fashion","Iba a salir cinco minutos. Llevo media hora eligiendo chaqueta. La eficiencia humana no ha mejorado.",[["sol_rin","La chaqueta sí mejoró."],["byte_pan","Ponlo en el currículo como planificación estratégica."]]],
	["mirage_wire","","La ciudad también se explica en las respuestas. Estamos preparando una pieza sobre trabajo nocturno. Los testimonios se recogen en privado y se publican solo con autorización.",[["nino_turno","Pregunten cuánto tarda uno en volver, no solo cuánto trabaja."],["tess_alba","Y qué pasa cuando el transporte no coincide con el cierre."]]],
	["civic_signal","","Recordatorio de redacción: una foto sin fecha puede ser reciente, vieja o de otro sitio. Si enviamos una corrección, la dejamos junto al artículo, no escondida en el pie.",[["tess_alba","El pie suele leerlo quien ya estaba dudando."],["ivo_kestrel","Una corrección visible es mejor que borrar el historial."]]],
	["ghost_report","","Hay gente que solo puede hablar después del turno. Si no respondemos enseguida, no es que la historia no importe. Estamos protegiendo el canal de la fuente.",[["dock_union","Hablar de un turno no significa entregar su lista de nombres."],["mara_voss","Bien. La presión no debe caer sobre quien se animó a hablar."]]],
	["aegis_city","","Esta cuenta informa, pero no recibe llamadas de emergencia. No publiques documentos de identidad ni rutas personales en una respuesta.",[["byte_pan","Primer consejo de seguridad que no pide descargar otra app."],["tess_alba","Los formularios deberían explicar eso antes de pedir el documento."]]],
	["heliox_systems","","Preguntan si un conector nuevo sirve en cualquier implante. No. La compatibilidad se comprueba por modelo y la instalación corresponde a una clínica. La etiqueta no reemplaza el diagnóstico.",[["dr_sato","Ni una actualización instala una pieza física."],["rhea_patch","Marquen mejor los conectores; parecen iguales hasta que dejan de serlo."]]],
	["dock_union","07_dock","Lo bonito de salir de turno: el cielo. Lo menos bonito: que el cielo no paga las horas extra.",[["nino_turno","Se acepta amanecer como complemento emocional, no salarial."],["tess_alba","La segunda frase debería salir en la nota, tal cual."]]],
	["red_circuit","","No todo lo que lleva luces rojas es clandestino. A veces solo es un router barato pasándola mal.",[["zero_kai","A veces soy yo."],["byte_pan","Ciberpunk es cuando el módem también tiene deudas."]]],
	["nia_public","","Un mapa actualizado ayuda más que una captura bonita. Cuando consultes una ruta, mira también la hora y las condiciones de tu sector. Los avisos cambian; una captura no.",[["rhea_patch","Mi última captura tenía una calle cerrada. Confirmo."],["tess_alba","Y que la información distinga observación de estimación."]]],
	["mara_voss","10_market","Hoy alguien preguntó si aceptábamos pago con exposición. La caja sigue sin reconocer esa moneda.",[["luma_vale","A nosotros el casero tampoco."],["cafe_lio","Intentamos pagar harina con un repost. No hubo acuerdo."]]],
	["zero_kai","24_vintage","Lo arreglé sin actualizarlo. Ahora reproduce música y no me recomienda comprar otro.",[["mono_late","La función más avanzada: dejarte escuchar."],["rhea_patch","Guarda el esquema de reparación, esa pieza ya no se encuentra fácil."]]],
	["dr_sato","","No instaléis parches de procedencia desconocida para ahorrar una consulta. Y no subáis una foto de vuestra historia clínica a un comentario para preguntar si está bien.",[["rhea_patch","Puedo reparar el dron. El brazo, mejor contigo."],["byte_pan","Mi brazo no necesita una tienda de aplicaciones."]]],
	["ivo_kestrel","","Me enviaron un contrato de vivienda con diecisiete páginas y una foto del salón. La foto era muy buena. Sigo leyendo las diecisiete páginas.",[["mara_voss","Lee primero lo que te dejan llevarte cuando te vas."],["luma_vale","La foto nunca enseña la letra pequeña del alquiler."]]],
	["sol_rin","08_selfie","Fuimos por noodles. Volvimos con noodles y una foto donde nadie miró a tiempo. Perfecto.",[["luma_vale","Las fotos buenas son las que no hubo que repetir seis veces."],["cafe_lio","El hambre se nota. Eso no se puede editar."]]],
	["mono_late","27_festival","Esto es lo que quiero: una sala pequeña y gente que vino a escuchar. Sin fuegos artificiales, que ya falla bastante la instalación.",[["zero_kai","Llevo cable de repuesto por si acaso."],["byte_pan","El DJ que conoce el presupuesto del local."]]],
	["rhea_patch","19_scooter","Otro reparto hecho. La batería ya no vibra y el freno sigue donde debe estar. Antes de preguntar: sí, lo probé sin carga.",[["nino_turno","Finalmente alguien hace pruebas sin usarme como peso muerto."],["dock_union","Así se empieza. Primero frenos, luego potencia."]]],
	["sol_rin","25_sunset","Diez minutos sin notificaciones. Me costó más de lo que pensaba.",[["luma_vale","Voy a intentarlo cuando cierre esta app."],["byte_pan","Nos avisas por aquí cuando lo consigas. Perdón."]]],
	["byte_pan","22_billboard","La ciudad: optimizamos cada centímetro.\nTambién la ciudad: un anuncio de cincuenta metros diciéndome que desconecte.",[["tess_alba","El espacio público necesita algo más que mensajes de bienestar."],["nino_turno","Si apagan el anuncio ya tendré menos luz para dormir."]]],
	["cafe_lio","30_breakfast","Publicidad del local. Hoy el café sale con pan y sin discurso sobre productividad. Puedes sentarte sin comprar una segunda taza.",[["mara_voss","Eso sí es una oferta."],["sol_rin","Se agradece lo de no convertir el desayuno en un objetivo."]]]
]

static func profile(id: String) -> Dictionary:
	for account: Dictionary in ACCOUNTS:
		if str(account.account_id)==id: return account.duplicate(true)
	return {}

static func photo(id: String) -> Dictionary:
	for row: Array in PHOTOS:
		if str(row[0])==id: return {"id":id,"title":str(row[1]),"path":"res://assets/social/ghostline_v5/photos/"+id+".png"}
	return {}

static func posts() -> Array:
	var result: Array=[]
	var seen := {}
	for i in range(POSTS.size()):
		var row: Array=POSTS[i]
		var author := str(row[0])
		var id := "culture_"+str(i)
		# Preserve the twelve older stable welcome IDs for saved links and reactions.
		if author in ["mirage_wire","civic_signal","ghost_report","aegis_city","heliox_systems","dock_union","red_circuit","nia_public","mara_voss","zero_kai","dr_sato","ivo_kestrel"] and not seen.has(author): id="welcome_"+author
		seen[author]=true
		var replies: Array=[]
		for j in range(Array(row[3]).size()):
			var reply: Array=row[3][j]
			replies.append({"reply_id":id+"_"+str(j),"author":str(reply[0]),"text":str(reply[1]),"created_at":0,"authored":true})
		result.append({"post_id":id,"account_id":author,"text":str(row[2]),"photo_id":str(row[1]),"created_at":0,"deep_link":"","dedupe_key":id,"editorial":true,"sponsored":i in [8,29],"baseline_likes":[28,12,47,8,92,24,17,132][i%8],"authored_replies":replies})
	return result
