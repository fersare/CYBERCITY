class_name SocialCatalog
extends RefCounted

const Culture = preload("res://living_city/social_culture.gd")

const ACCOUNTS: Array[Dictionary] = [
	{"account_id":"mirage_wire","name":"Mirage Wire","kind":"media","voice":"corporate"},
	{"account_id":"civic_signal","name":"Señal Cívica","kind":"media","voice":"independent"},
	{"account_id":"ghost_report","name":"Ghost Report","kind":"media","voice":"underground"},
	{"account_id":"aegis_city","name":"Aegis CitySec","kind":"faction","voice":"corporate"},
	{"account_id":"heliox_systems","name":"Heliox Systems","kind":"corporation","voice":"corporate"},
	{"account_id":"dock_union","name":"Sindicato 47","kind":"faction","voice":"faction"},
	{"account_id":"red_circuit","name":"Circuito Rojo","kind":"faction","voice":"underground"},
	{"account_id":"nia_public","name":"Observatorio NIA","kind":"system","voice":"independent"},
	{"account_id":"mara_voss","name":"Mara Voss","kind":"character","voice":"independent"},
	{"account_id":"zero_kai","name":"Zero Kai","kind":"character","voice":"underground"},
	{"account_id":"dr_sato","name":"Dra. Sato","kind":"character","voice":"independent"},
	{"account_id":"ivo_kestrel","name":"Ivo Kestrel","kind":"character","voice":"corporate"},
]

const EVENT_KINDS: Array[String] = ["news", "mission", "weather", "purchase", "world"]

# Five authored voices per account, in EVENT_KINDS order. No invented metrics.
const VOICES := {
	"mirage_wire": ["Nueva actualización en portada. La respuesta oficial está junto al artículo; no hemos añadido respuestas que todavía no llegaron.","Pedimos la versión de las partes. Si llega una respuesta, actualizaremos la misma pieza en vez de abrir cinco titulares.","Movilidad: hay un cambio de condiciones en el sector indicado. Consulta el estado del trayecto, no solo la foto del cielo.","El catálogo publica condiciones y existencias. La disponibilidad de una oferta no acredita quién la compró.","Seguimos el estado de los sectores. El gráfico de una jornada no basta para llamar recuperada a toda la ciudad."],
	"civic_signal": ["El titular ocupa dos líneas. Lo que falta comprobar ocupa bastante más. El enlace conserva ambas cosas.","Abrir una investigación es hacer preguntas, no tener una condena lista. Las fuentes reservadas siguen reservadas.","El clima también se vive esperando transporte. Si nos cuentan su trayecto, no publiquen la dirección de casa.","Precio, capacidad y condiciones: tres cosas que conviene leer antes de enamorarse de la foto del anuncio.","Queremos saber cómo se nota el cambio en los bloques. Un comunicado no puede hablar por todos los residentes."],
	"ghost_report": ["Compartimos el artículo, no un recorte sin fecha. Guardamos las correcciones donde se vea qué cambió.","El caso sigue su propio proceso. No vamos a rellenar las partes desconocidas con nombres de la sección de comentarios.","Cambio de condiciones en el sector. Quien cierre tarde, mire la ruta antes de salir; la imagen bonita no muestra la demora.","No publicamos listas de compradores. Conocer un catálogo no convierte la vida privada en información pública.","Estamos reuniendo registros del distrito. La captura más compartida no necesariamente es la más reciente."],
	"aegis_city": ["Comunicado: la publicación de una denuncia no constituye resolución administrativa. Las consultas se atienden por su canal correspondiente.","Un caso abierto no habilita accesos a instalaciones restringidas. No publique documentos personales en este perfil.","Aviso de movilidad en el sector indicado. Mantenga margen para el desplazamiento y consulte las condiciones vigentes.","Adquirir equipo no concede permisos de acceso o uso. Revise las condiciones aplicables antes de desplazarse.","Las condiciones del sector se revisan junto con su infraestructura. Los controles vigentes no cambian por una publicación."],
	"heliox_systems": ["Recibimos consultas a partir del artículo. Conserve la referencia del equipo: ayuda más que una foto del conector sin modelo.","Si detecta diferencias en un registro, guarde el original. Editarlo dificulta distinguir una avería de una manipulación.","Aviso técnico: las conexiones exteriores y el transporte pueden responder de forma distinta a las condiciones del sector.","La compatibilidad depende del modelo. Comprar un implante no incluye diagnóstico ni instalación clínica.","El mantenimiento forma parte de la continuidad del servicio. Sustituir una pieza sin diagnóstico puede conservar el mismo fallo."],
	"dock_union": ["Lean el artículo y también a quienes salen del turno. No todo lo que ocurre cabe en el comunicado de la empresa.","No suban una lista de nombres para demostrar que conocen el caso. Lo importante es la evidencia, no exponer a la plantilla.","Cambio de tiempo y vuelta a casa. El turno termina cuando termina; la ruta necesita comprobarse otra vez.","Para llevar herramientas, miren las plazas disponibles. Un coche rápido con el maletero lleno sigue teniendo el maletero lleno.","El suministro se nota en el turno antes que en el titular. Las incidencias importan incluso cuando no salen en la foto."],
	"red_circuit": ["Abrí el enlace antes de opinar. Ha sido una experiencia radical para mis veinte pestañas de navegador.","No le pongas una cara al culpable antes de tener evidencia. La gente que sale en la captura también vive aquí.","Cambió el tiempo. La ciudad puede actualizar su estética; nosotros seguimos necesitando llegar enteros a casa.","Si la caja promete volverte invisible, lee la letra pequeña. Casi siempre significa que desaparece tu dinero.","La calle no se queda quieta mientras discutimos. Y un cambio de distrito tampoco nos pone de acuerdo de repente."],
	"nia_public": ["Fecha, fuente y alcance figuran en el artículo. El observatorio distingue datos publicados de información aún no comprobada.","El estado de una operación distingue pistas de resultados. Consultarlo no requiere divulgar identidades personales.","Condiciones registradas por sector. Una estimación de ruta no constituye garantía sobre cada tramo del desplazamiento.","La comparación debe considerar coste y utilidad: capacidad, acceso y condiciones del acuerdo pueden cambiar la decisión.","Un cambio en un indicador no determina por sí solo su causa. Los sectores se analizan junto con sus demás condiciones."],
	"mara_voss": ["Leído en el descanso. La gente en comentarios ya resolvió todo; el artículo, bastante más prudente.","No prometas arreglarle la vida a alguien por una conversación. Escucha primero qué quiere que hagas con lo que cuenta.","Miraré el camino antes de cerrar. Quiero llegar a casa, no ganar una carrera contra la estimación del mapa.","La foto del piso no enseña dónde metes todas las cajas. Lo digo por experiencia, no por espíritu inmobiliario.","El barrio cambia también cuando una pieza no llega. Desde lejos parece un indicador; desde el puesto es todo el día."],
	"zero_kai": ["Abrí el artículo y acabé buscando el registro original. Mi descanso ha presentado una queja formal.","Prefiero que digas «aún no lo sé» a que me prometas una solución que no puedes comprobar.","Revisaré la ruta al salir. La caja de herramientas pesa lo mismo aunque el mapa diga que el camino es fácil.","La presentación es impecable. Ahora necesito saber si la pieza encaja en lo que estoy reparando.","Con suministro justo, reparar es también decidir qué deja de esperar. Eso no sale en una foto del taller."],
	"dr_sato": ["Un titular no es un diagnóstico. Tampoco lo son cuarenta personas dándole me gusta al mismo consejo médico.","Documentar un problema no exige enseñar la historia clínica de alguien. Los pacientes conservan su privacidad.","Voy a revisar el trayecto antes de salir. Necesitar atención no quita los minutos que tarda el transporte.","Si compras cyberware, cuenta también el tiempo de clínica. No, la caja no lo instala mientras duermes.","Consultar disponibilidad antes del viaje evita algunas vueltas. Digo algunas, porque a todos se nos olvida a veces."],
	"ivo_kestrel": ["Una respuesta oficial puede estar muy bien redactada y no contestar la pregunta. Estoy leyendo el enlace completo.","Un informe puede ayudar sin publicarlo entero. No todos los implicados quieren que su problema se vuelva contenido.","Saldré con margen. Ojalá el control de acceso leyera la estimación de mi mapa, pero son cosas distintas.","Diecisiete páginas de condiciones, una foto magnífica. La foto tarda menos, pero no abre la puerta.","Un sector estable tampoco hace que todos los servicios respondan igual. Prefiero preguntar por lo que voy a usar."],
	"luma_vale": ["Lo estoy leyendo. Mi opinión puede esperar a que termine el artículo, cosa que mi dedo a veces no recuerda.","Antes de convertir un caso en una colaboración, piensa si la gente implicada pidió salir en tu perfil.","Cambio de clima. La chaqueta más bonita sigue perdiendo contra llegar seca. Desafortunado para mi armario.","La foto de producto puede ser increíble. Una reseña útil también explica qué no hace y quién la pagó.","«Todo cambia» es una frase fácil. Lo difícil es explicar qué cambia para quien vive en un piso pequeño."],
	"nino_turno": ["Leído al salir. Necesito el café antes de discutir el artículo, no después de haber discutido con todos.","Si necesitan saber algo del turno, pregunten sin publicar nombres. Trabajamos aquí mañana también.","El pronóstico se actualiza; las botas siguen siendo las mismas. Voy a revisar la ruta de todas formas.","La pieza cuesta eso. Mi sueldo ha solicitado volver a mirar el precio después del desayuno.","Cuando cambia el suministro, aparece trabajo que no estaba en la lista. La lista no ofrece hacerse cargo."],
	"byte_pan": ["He abierto el artículo, increíble avance respecto a opinar por el título. Mi navegador merece una medalla.","Recordatorio: una teoría con mucho entusiasmo sigue necesitando evidencia. Aunque la escribas en mayúsculas.","Cambió el clima. El futuro prometía controlarlo todo y seguimos consultando si conviene salir con chaqueta.","Qué presentación tan bonita. Voy a abrir las condiciones para comprobar cuánto cuesta que me guste.","La ciudad se actualiza. Mi nevera también. Solo una de las dos me pidió reiniciar en mitad de la cena."],
	"tess_alba": ["Estamos leyendo la pieza y buscando qué no responde. Una buena pregunta no necesita fingir que ya sabe el resultado.","El estado del caso está en Operaciones. Mi publicación no sustituye la evidencia ni identifica fuentes reservadas.","Nuevo estado de condiciones en el sector. La foto cuenta cómo se ve; el trayecto cuenta cómo se vive.","Un catálogo no es una reseña. Si pruebo algo, explicaré qué recibí y si alguien pagó esa prueba.","El mismo indicador puede sentirse distinto en dos bloques. Seguimos reuniendo testimonios sin publicar domicilios."],
	"mono_late": ["Lo leo después de guardar la sesión. Mi opinión puede esperar; el programa abierto sin guardar, no.","Un caso real no necesita una banda sonora épica para importar. Ni que enseñemos la cara de quien habló.","Cambiaron las condiciones fuera. Dentro sigo buscando el cable que dejé «donde se veía fácil».","La foto del aparato es magnífica. Antes de comprar quiero saber qué conectores usa y cuánto espacio necesita.","Si cambia la ciudad, también cambia dónde nos podemos reunir. El cartel no sustituye preguntar por el acceso."],
	"sol_rin": ["Leído. Intento no usar una noticia como excusa para pelear con desconocidos, aunque algunos se esfuerzan.","Ojalá el caso ayude a alguien. También ojalá podamos hablar de él sin convertir a esa persona en una captura.","El tiempo cambia. Mis plantas no consultan el mapa; yo sí, porque no me pueden recoger si llego tarde.","Antes de decidir abriré el anuncio entero. Ya compré una cosa «pequeña» que no cabía donde quería ponerla.","A veces el cambio del barrio se nota en cosas pequeñas. No todo necesita convertirse en una gran publicación."],
	"rhea_patch": ["Tengo abierto el artículo y el esquema de un dron. Voy por partes: ni uno ni otro se entiende solo por la portada.","Guardad el registro original si hay que comprobar algo. El archivo editado puede ocultar justo lo que falló.","Cambio de condiciones. Revisaré el camino antes de llevar equipo; las herramientas no saben nadar mejor por ser nuevas.","Quiero ver compatibilidad, no solo la carcasa. Lo bonito no hace que aparezca el conector que falta.","El suministro afecta también a las reparaciones pequeñas. A veces la pieza barata es la que más cuesta encontrar."],
	"cafe_lio": ["Estamos leyendo el artículo detrás de la barra. El café acompaña la conversación; no acredita ninguna versión.","Si una persona habla de un problema aquí, no subimos su cara para demostrar que tenemos una historia.","Cambió el tiempo fuera. Antes de salir conviene consultar el camino; la taza para llevar no viene con transporte.","La foto ayuda a decidir, pero las condiciones también. En nuestro caso, cuando se acaba el pan se acaba.","Los cambios del barrio se notan hasta en lo que tarda en llegar una caja. No todo se ve desde el escaparate."],
}
const BIOS := {
	"mirage_wire":"Información corporativa y comunicados de la ciudad.","civic_signal":"Periodismo independiente. Preguntas antes que certezas.","ghost_report":"Archivo ciudadano y fuentes protegidas.","aegis_city":"Comunicaciones de seguridad urbana.","heliox_systems":"Infraestructura, mantenimiento y tecnología Heliox.","dock_union":"Trabajadores del puerto. La voz del turno.","red_circuit":"Cultura de calle y organización subterránea.","nia_public":"Observatorio público de información urbana.","mara_voss":"El mercado, el bloque y un lugar al que volver.","zero_kai":"Herramientas, turnos y cosas que todavía se pueden reparar.","dr_sato":"Salud de barrio. Los pacientes no son un titular.","ivo_kestrel":"Accesos, contratos y decisiones que conviene leer dos veces."
}
const INTRO := {
	"mirage_wire":"Una corrección también es noticia. Conservamos el enlace original al publicar una actualización.","civic_signal":"¿Qué parte de tu camino a casa nunca aparece en los comunicados? Nos interesa escucharla, sin publicar tu dirección.","ghost_report":"Si envían documentos, borren los datos personales que no hagan falta para contrastar la denuncia.","aegis_city":"Este perfil publica comunicaciones. No es un canal de atención de emergencias.","heliox_systems":"Conserve la referencia de una pieza antes de desmontarla. Un conector parecido no garantiza compatibilidad.","dock_union":"El último en salir revisa la puerta. La ciudad también funciona gracias a quien se queda cuando ya no hay fotos.","red_circuit":"El ruido del distrito no es una sola voz. Escucha a quien no tiene una pantalla gigante para hablar.","nia_public":"Un dato sin fecha pierde contexto. Una recomendación sin motivo no permite decidir.","mara_voss":"Cerré el puesto y todavía me quedé charlando en la escalera. A veces el barrio es eso, no el nombre que sale en el mapa.","zero_kai":"Rescaté una caja de tornillos de tres aparatos distintos. El orden durará hasta el próximo turno.","dr_sato":"La pausa de la consulta: té tibio, extractor de fondo y cinco minutos sin mirar una gráfica.","ivo_kestrel":"La mejor vista no arregla una puerta incómoda. Hoy volví a pensarlo al subir con dos cajas."
}


static func accounts() -> Array:
	return ACCOUNTS.duplicate(true)+Culture.ACCOUNTS.duplicate(true)


static func templates() -> Array:
	var result: Array = []
	for account: Dictionary in accounts():
		for event_index: int in range(EVENT_KINDS.size()):
			var kind: String = EVENT_KINDS[event_index]
			result.append({
				"template_id": "%s_%s" % [account.get("account_id", "account"), kind],
				"account_id": account.get("account_id", ""),
				"event_kind": kind,
				"text": VOICES[str(account.account_id)][event_index],
			})
	return result

static func profile(id: String) -> Dictionary:
	for account: Dictionary in accounts():
		if str(account.account_id)==id:
			var result := account.duplicate(true)
			result["id"]=id; result["handle"]="@"+id.replace("_","."); result["bio"]=str(result.get("bio",BIOS.get(id,"")))
			result["verified"]=bool(result.get("verified",str(result.kind) in ["media","corporation","system"] or id in ["aegis_city","dock_union","dr_sato"]))
			result["verification"]=str(result.get("verification","Identidad institucional acreditada por Ghostline." if bool(result.verified) else "Esta cuenta no tiene identidad verificada."))
			result["followers"]=int(result.get("followers",[12520,9040,4250,6500,7040,1300,415,2099,214,165,560,980][ACCOUNTS.find(account)] if ACCOUNTS.has(account) else 0))
			result["avatar_id"]=id if str(result.kind) in ["character","creator","resident","humor","journalist","musician","maker","business"] else ""
			return result
	return {}

static func seed_posts() -> Array:
	return Culture.posts()


