class_name NewsCatalog
extends RefCounted

const NORMAL_COUNT: int = 210
const STORY_COUNT: int = 60
const MISSION_COUNT: int = 30
const SOURCES: Array[String] = ["mirage", "independent", "underground", "faction"]
const SECTORS: Array[String] = ["sector_street", "sector_corporate", "sector_industrial", "sector_port"]
const SECTOR_NAMES: Dictionary = {
	"sector_street": "Distrito Calle",
	"sector_corporate": "Sector Corporativo",
	"sector_industrial": "Sector Industrial",
	"sector_port": "Sector Puerto",
}


static func build() -> Array:
	var result: Array = []
	result.append_array(_normal_news())
	result.append_array(_story_news())
	for seed: Dictionary in mission_seeds():
		result.append({
			"news_id": "news_" + str(seed["mission_id"]),
			"kind": "mission",
			"source": str(seed["source"]),
			"sector_id": str(seed["sector_id"]),
			"topics": Array(seed["topics"]).duplicate(),
			"image_topics": Array(seed["topics"]).duplicate(),
			"mission_id": str(seed["mission_id"]),
			"text": {"es": {"title": str(seed["title"]), "body": str(seed["body"])}},
		})
	return preload("res://living_city/news_editorial.gd").apply(result)


static func mission_seeds() -> Array[Dictionary]:
	return [
		_mission("mission_missing_courier", "El mensajero que nunca llegó", "Un repartidor desapareció después de anunciar que su carga podía demostrar el desvío de medicamentos públicos.", "loc_neon_market", "sector_street", "independent", ["search", "market"], "Localiza su última ruta y decide quién recibe la carga.", "Una banda también busca el paquete.", "Recupera el comunicador sin alertar al mercado.", 2400),
		_mission("mission_archive_blackout", "Siete minutos borrados del archivo", "El apagón corporativo duró siete minutos; las cámaras conservan todo excepto el momento en que salió un expediente clasificado.", "loc_security_archive", "sector_corporate", "underground", ["blackout", "intel"], "Reconstruye el tramo ausente del registro.", "El archivo acusa a una persona inocente.", "Obtén una copia antes de reparar el índice.", 4200),
		_mission("mission_drydock_signal", "Una llamada debajo del dique", "Operarios del puerto captaron una señal humana desde una sección sellada que oficialmente está vacía.", "loc_port_repair", "sector_port", "independent", ["search", "port"], "Entra al dique y encuentra el origen de la señal.", "La marea cerrará una salida.", "Restaura el repetidor de emergencia.", 3600),
		_mission("mission_counterfeit_blood", "Sangre sintética con números repetidos", "Tres clínicas recibieron lotes biológicos que comparten el mismo identificador y pacientes distintos comienzan a recordar la misma infancia.", "loc_street_clinic", "sector_street", "mirage", ["clinic", "crime"], "Rastrea el lote falsificado hasta su distribuidor.", "El tratamiento mantiene con vida a varios pacientes.", "Consigue una muestra sin interrumpir la clínica.", 3900),
		_mission("mission_vanishing_shift", "El turno 19 no marca salida", "Una línea de fabricación registra cuarenta empleados entrando cada noche y ninguno aparece en la nómina ni en las puertas de salida.", "loc_industrial_fabrication", "sector_industrial", "faction", ["industry", "workers"], "Descubre qué ocurre con el turno fantasma.", "Los trabajadores protegen el secreto.", "Extrae el registro de producción paralelo.", 4100),
		_mission("mission_ghost_train", "El metro fantasma vuelve a circular", "Un convoy sin matrícula atraviesa estaciones cerradas y deja paquetes antes del primer servicio público.", "loc_corporate_transit", "sector_corporate", "underground", ["metro", "smuggling"], "Aborda el convoy y documenta su ruta.", "El tren no se detiene dos veces.", "Marca tres puntos de descarga.", 3500),
		_mission("mission_apartment_voices", "Las paredes responden en el bloque 8", "Habitantes de viviendas cápsula escuchan sus propias conversaciones reproducidas desde apartamentos vacíos.", "loc_neon_market", "sector_street", "independent", ["housing", "surveillance"], "Encuentra el nodo que graba a los residentes.", "Una familia usa la red para localizar desaparecidos.", "Borra únicamente los perfiles comerciales.", 2800),
		_mission("mission_false_rescue", "La ambulancia que cobra dos veces", "Una unidad médica clandestina rescata heridos, factura a sus familias y luego vende sus identidades biométricas.", "loc_corporate_clinic", "sector_corporate", "mirage", ["clinic", "crime"], "Intercepta la próxima extracción y reúne pruebas.", "El paciente necesita llegar vivo a la clínica.", "Conserva el registro de compradores.", 4400),
		_mission("mission_water_diversion", "El agua cambia de dirección a medianoche", "El consumo industrial cae cada noche mientras barrios enteros pierden presión en la misma franja horaria.", "loc_industrial_pumping", "sector_industrial", "faction", ["water", "utilities"], "Sigue la derivación y determina quién recibe el agua.", "Cerrar la válvula dejará sin suministro una clínica ilegal.", "Instala un medidor para revelar al comprador.", 3300),
		_mission("mission_neural_fever", "Fiebre neural en la fila del mercado", "Personas sin implantes muestran la misma interferencia sensorial después de escuchar un anuncio callejero.", "loc_neon_market", "sector_street", "mirage", ["neural", "advertising"], "Aísla la señal y encuentra a su emisor.", "La señal también oculta una advertencia real.", "Graba la portadora completa.", 3700),
		_mission("mission_memory_auction", "Recuerdos de infancia a precio de cierre", "Un lote de memorias privadas será subastado esta noche junto con credenciales corporativas legítimas.", "loc_port_container", "sector_port", "underground", ["market", "memory"], "Infiltra la subasta y recupera el lote.", "Dos recuerdos pertenecen al vendedor.", "Identifica al comprador corporativo.", 5200),
		_mission("mission_election_model", "Una encuesta conoce votos que aún no existen", "Un modelo de opinión publicó resultados exactos de una elección barrial que todavía no ha comenzado.", "loc_server_atrium", "sector_corporate", "independent", ["politics", "network"], "Audita el modelo y encuentra su fuente de datos.", "Alterar el modelo puede cambiar la elección.", "Publica el margen de manipulación sin revelar votantes.", 4600),
		_mission("mission_barrier_sabotage", "La barrera contra tormentas abre sola", "El sistema portuario ejecutó una orden de apertura durante marea alta con una firma válida de una ingeniera fallecida.", "loc_port_barrier", "sector_port", "faction", ["weather", "sabotage"], "Impide la siguiente apertura y rastrea la firma.", "El sabotaje cubre una ruta de evacuación.", "Mantén operativo el canal de emergencia.", 4900),
		_mission("mission_biometric_double", "Dos personas cruzaron con el mismo rostro", "La puerta corporativa aceptó simultáneamente una identidad en ambos extremos de la ciudad.", "loc_corpo_gate", "sector_corporate", "mirage", ["biometric", "security"], "Encuentra cuál tránsito fue falsificado.", "Ambas personas creen ser la original.", "Extrae el patrón sin entregar ninguna identidad.", 4300),
		_mission("mission_silent_convoy", "Un convoy sin ruido ni manifiesto", "Sensores viales detectan desplazamiento de masa, pero ninguna cámara registra vehículos en la ruta.", "loc_industrial_rail", "sector_industrial", "underground", ["transport", "security"], "Interrumpe el convoy y confirma su carga.", "La escolta usa camuflaje óptico experimental.", "Recupera el módulo de invisibilidad intacto.", 5400),
		_mission("mission_dead_stream", "La transmisión continúa después del funeral", "Una figura de Ghostline publica en directo desde lugares que nunca visitó mientras su cuenta rechaza toda autenticación humana.", "loc_hidden_antenna", "sector_street", "mirage", ["social", "identity"], "Localiza el origen de la transmisión.", "Sus seguidores obedecen instrucciones peligrosas.", "Conserva un mensaje dirigido a una sola persona.", 3200),
		_mission("mission_breathing_cargo", "El contenedor que respira", "Un manifiesto de piezas mecánicas consume oxígeno y altera sensores térmicos desde el interior del puerto.", "loc_port_container", "sector_port", "independent", ["trade", "biotech"], "Abre el contenedor y protege lo que transporta.", "Aduanas llega antes que el propietario.", "Copia el origen genético de la carga.", 4700),
		_mission("mission_plant_clock", "La central pierde exactamente un segundo", "Cada medianoche la red industrial omite un segundo de telemetría y durante ese instante aparece energía sin origen.", "loc_industrial_plant", "sector_industrial", "independent", ["energy", "anomaly"], "Sincroniza sensores y observa el segundo perdido.", "La energía alimenta un asentamiento oculto.", "Separa la anomalía del consumo clandestino.", 4500),
		_mission("mission_organ_ledger", "Órganos sin paciente en el libro mayor", "Una clínica corporativa conserva pagos por trasplantes que no corresponden a ninguna cirugía registrada.", "loc_corporate_clinic", "sector_corporate", "underground", ["clinic", "ledger"], "Obtén el libro completo y localiza a los donantes.", "Uno de los receptores financia refugios públicos.", "Sustrae solo la cadena de custodia.", 5100),
		_mission("mission_drone_funeral", "Drones de mantenimiento forman un cortejo", "Máquinas industriales abandonaron sus tareas para seguir a una unidad dañada hacia el patio de chatarra.", "loc_industrial_scrap", "sector_industrial", "faction", ["drones", "culture"], "Sigue el cortejo y descubre qué transportan.", "Reiniciarlos destruirá una memoria colectiva.", "Repara la unidad guía sin tomar el núcleo.", 3000),
		_mission("mission_phantom_debt", "Cobran una deuda a personas que no nacieron", "Un prestamista envía amenazas a identidades con historiales completos, pero sin presencia física ni registro biológico.", "loc_security_archive", "sector_corporate", "independent", ["debt", "identity"], "Investiga quién creó a los deudores fantasma.", "Las identidades sirven de refugio a testigos.", "Borra la deuda sin eliminar sus rutas seguras.", 4000),
		_mission("mission_traffic_voice", "Los semáforos piden ayuda", "Una secuencia oculta en la red vial deletrea coordenadas cada vez que ocurre un accidente.", "loc_corporate_transit", "sector_corporate", "underground", ["network", "transport"], "Decodifica las coordenadas y llega a su origen.", "Cambiar el tráfico alertará a seguridad.", "Evita tres colisiones durante el rastreo.", 3800),
		_mission("mission_lost_library", "La biblioteca que desaparece cada mañana", "Un archivo comunitario existe solo durante la noche y sus usuarios olvidan la dirección al amanecer.", "loc_hidden_antenna", "sector_street", "faction", ["memory", "community"], "Entra al archivo y conserva una ruta de regreso.", "El olvido protege a sus lectores.", "Recupera un documento sin revelar la biblioteca.", 3400),
		_mission("mission_heat_shelter", "El refugio refrigerado vende sus grados", "Durante una ola térmica, un refugio público desvía refrigeración hacia servidores privados del mismo edificio.", "loc_industrial_plant", "sector_industrial", "mirage", ["weather", "housing"], "Restablece la refrigeración y prueba el desvío.", "Los servidores controlan suministro médico.", "Mantén activo el nodo sanitario.", 3600),
		_mission("mission_board_defector", "Una silla vacía solicita asilo", "Un miembro de una junta corporativa ofrece pruebas a cambio de desaparecer antes de la próxima sesión.", "loc_corporate_plaza", "sector_corporate", "independent", ["corporate", "defector"], "Extrae al informante y verifica las pruebas.", "El informante participó en el delito denunciado.", "Rescata también a su analista.", 6200),
		_mission("mission_factory_dream", "La fábrica comparte el mismo sueño", "Trabajadores conectados a equipos distintos describen una ciudad idéntica que no aparece en ningún mapa.", "loc_industrial_fabrication", "sector_industrial", "mirage", ["neural", "industry"], "Localiza el patrón que sincroniza los sueños.", "Desconectarlo puede dañar a los trabajadores.", "Encuentra una salida segura dentro de la simulación.", 5600),
		_mission("mission_metro_song", "Una canción codifica nombres de pasajeros", "Una intérprete del metro canta listas de personas horas antes de que sus credenciales sean bloqueadas.", "loc_port_terminal", "sector_port", "faction", ["metro", "intel"], "Protege a la intérprete y descifra la siguiente lista.", "Uno de los nombres pertenece a su perseguidor.", "Avisa a tres pasajeros sin revelar la fuente.", 4200),
		_mission("mission_rooftop_poison", "Jardines elevados producen metal", "Cultivos comunitarios acumulan una aleación imposible y una corporación ofrece comprarlos antes de publicar análisis.", "loc_neon_market", "sector_street", "independent", ["food", "corporate"], "Rastrea la contaminación y protege las muestras.", "La aleación estabiliza implantes baratos.", "Encuentra una parcela no contaminada.", 3100),
		_mission("mission_floodgate_refuge", "Ciento nueve personas detrás de la compuerta", "El control portuario marca una cámara como vacía, pero consume aire, agua y energía para una población completa.", "loc_port_floodgate", "sector_port", "underground", ["refuge", "utilities"], "Accede a la cámara y decide cómo mantenerla oculta o legalizarla.", "Abrir la salida activa el protocolo de aduanas.", "Recupera documentos para las familias.", 5900),
		_mission("mission_vending_distress", "Las máquinas expendedoras emiten un SOS", "Miles de terminales comerciales reservan un crédito por hora para enviar fragmentos de un mensaje incompleto.", "loc_industrial_scrap", "sector_industrial", "mirage", ["ai", "market"], "Reúne los fragmentos y encuentra el proceso que pide ayuda.", "Apagarlo devolverá el dinero a miles de usuarios.", "Aísla el proceso sin conservar datos personales.", 4800),
	]


static func _normal_news() -> Array:
	var subjects: Array[String] = [
		"Los talleres nocturnos cambian de turno", "Una fila de drones altera el tránsito", "El precio del agua vuelve a dividir barrios", "Nuevas antenas aparecen sobre viviendas", "Los mercados prueban identificación anónima", "Clínicas comunitarias amplían horarios", "Una patrulla abandona dos corredores", "El metro modifica su frecuencia", "Los muelles reciben carga sin origen", "Trabajadores convocan una asamblea", "La red eléctrica opera fuera de margen", "Pequeños comercios comparten seguridad", "Un archivo público recupera datos", "La lluvia expone infraestructura olvidada", "Un rumor cambia la demanda de implantes"
	]
	var developments: Array[String] = [
		"después de una inspección sin aviso", "mientras las autoridades niegan cualquier emergencia", "tras una negociación que duró toda la madrugada", "cuando una actualización dejó fuera a cientos de usuarios", "bajo un acuerdo temporal entre operadores rivales", "sin explicar quién financiará la medida", "después de que vecinos publicaran sus propios registros", "con restricciones que no aparecen en el comunicado oficial", "mientras las cámaras del sector permanecían desconectadas", "tras detectar una diferencia entre inventarios y manifiestos", "con apoyo de colectivos locales", "pese a la oposición de seguridad privada", "antes del siguiente cambio de clima", "durante una caída breve de la red"
	]
	var consequences: Array[String] = [
		"Los precios podrían cambiar durante las próximas horas.", "Las rutas cercanas presentan mayor actividad.", "Varias tiendas limitaron temporalmente su stock.", "El servicio continuará, aunque con controles adicionales.", "Residentes organizan alternativas fuera de la red oficial.", "Las corporaciones implicadas no respondieron preguntas.", "El movimiento redujo incidentes, pero aumentó los tiempos de espera.", "Analistas independientes piden conservar pruebas antes de actualizar sistemas.", "La medida beneficia a un sector y desplaza el problema al siguiente.", "Los operadores recomiendan verificar horarios antes de viajar.", "La noticia provocó compras preventivas y mensajes contradictorios.", "Nadie ha reclamado responsabilidad por el cambio.", "Los registros públicos muestran una versión distinta.", "El evento permanece bajo observación.", "La normalidad anunciada todavía no se refleja en las calles."
	]
	var result: Array = []
	for index: int in range(NORMAL_COUNT):
		var sector_id: String = SECTORS[(index / SOURCES.size()) % SECTORS.size()]
		var source: String = SOURCES[index % SOURCES.size()]
		var subject: String = subjects[index % subjects.size()]
		var development: String = developments[(index / subjects.size()) % developments.size()]
		var consequence: String = consequences[(index * 7 + index / 11) % consequences.size()]
		result.append({
			"news_id": "news_normal_%03d" % (index + 1),
			"kind": "normal",
			"source": source,
			"sector_id": sector_id,
			"topics": ["city", _topic_for(index)],
			"image_topics": [_topic_for(index)],
			"expires_after_minutes": 4320,
			"text": {"es": {"title": "%s // %s" % [SECTOR_NAMES[sector_id], subject], "body": "%s %s. %s La redacción %s mantiene seguimiento del caso." % [subject, development, consequence, _source_voice(source)]}},
		})
	return result


static func _story_news() -> Array:
	var arcs: Array[Dictionary] = [
		{"title":"La ciudad bajo la misma lluvia","sector":"sector_street","topic":"weather","beats":["Una tormenta inmóvil cubre únicamente los barrios con menor consumo registrado.","Sensores vecinales encuentran partículas diseñadas para adherirse a antenas domésticas.","Mirage compra los derechos de las grabaciones mientras clínicas reportan síntomas compartidos.","La lluvia se disipa cuando se publica el mapa de dispersión que alguien intentó ocultar."]},
		{"title":"El juicio de la Torre Nueve","sector":"sector_corporate","topic":"politics","beats":["Una auditoría acusa a la Torre Nueve de borrar identidades laborales completas.","Los abogados presentan empleados sintéticos como responsables de decisiones humanas.","Testigos clandestinos filtran contratos que conectan el caso con seguridad urbana.","El fallo reconoce a las identidades borradas y obliga a restaurar sus registros."]},
		{"title":"Huelga de máquinas","sector":"sector_industrial","topic":"industry","beats":["Drones de carga detienen operaciones y proyectan horarios de mantenimiento incumplidos.","Trabajadores humanos se niegan a reiniciarlos y exigen revisar los mismos contratos.","La fábrica intenta reemplazar ambas plantillas con unidades remotas.","Un acuerdo reconoce el mantenimiento como condición de seguridad para personas y máquinas."]},
		{"title":"El puerto sin bandera","sector":"sector_port","topic":"trade","beats":["Un carguero sin registro solicita entrada con suministros médicos auténticos.","Aduanas descubre que cada contenedor pertenece legalmente a una ciudad distinta.","La tripulación ofrece revelar una ruta humanitaria a cambio de protección.","Los suministros llegan a clínicas locales mientras el barco desaparece de todos los radares."]},
		{"title":"Memorias de alquiler","sector":"sector_street","topic":"memory","beats":["Una plataforma ofrece recuerdos felices por hora a trabajadores nocturnos.","Usuarios comienzan a reconocer lugares que no existen fuera del servicio.","La empresa admite que las memorias provienen de una única donante sin identificar.","La donante recupera control de sus recuerdos y convierte el archivo en testimonio público."]},
		{"title":"La semana de los dobles","sector":"sector_corporate","topic":"identity","beats":["Ejecutivos encuentran duplicados biométricos ocupando reuniones y firmando decisiones menores.","Seguridad detiene a los dobles, pero sus recuerdos superan las verificaciones internas.","Un laboratorio vinculado a la junta declara que se trata de una prueba de continuidad.","Los duplicados obtienen protección mientras se investiga quién autorizó reemplazar a los originales."]},
		{"title":"Luz para el distrito","sector":"sector_industrial","topic":"energy","beats":["Una subestación abandonada vuelve a alimentar viviendas sin aparecer en la red.","La energía proviene de baterías recuperadas por talleres comunitarios.","Heliox exige desconexión por riesgo técnico y ofrece comprar el proyecto.","La red comunitaria obtiene licencia provisional tras sobrevivir a una prueba de carga pública."]},
		{"title":"Marea de datos","sector":"sector_port","topic":"network","beats":["Cada marea alta trae paquetes cifrados a sensores portuarios desconectados.","Los fragmentos forman diarios de trabajadores desaparecidos durante la expansión del muelle.","Aduanas intenta clasificar las grabaciones como propiedad logística.","Familias publican el archivo y convierten las boyas en un memorial distribuido."]},
		{"title":"Las clínicas grises","sector":"sector_street","topic":"clinic","beats":["Consultorios clandestinos coordinan precios y comparten medicamentos escasos.","La red reduce muertes, pero también crea una lista de pacientes vulnerable.","Una corporación ofrece legalización a cambio de acceso a todos los historiales.","Las clínicas aceptan inspecciones comunitarias y mantienen los datos fuera de la red corporativa."]},
		{"title":"Un minuto sin publicidad","sector":"sector_corporate","topic":"media","beats":["Todas las pantallas de Mirage quedan negras durante exactamente sesenta segundos.","En el silencio aparece una lista de campañas que alteraron emociones sin consentimiento.","Mirage atribuye el incidente a sabotaje extranjero y retira varios ejecutivos.","Colectivos replican el minuto cada noche hasta que se publica una auditoría independiente."]},
		{"title":"El barrio que movió sus calles","sector":"sector_street","topic":"housing","beats":["Mapas oficiales muestran rutas distintas a las utilizadas diariamente por residentes.","Barreras móviles crean un laberinto para impedir desalojos automatizados.","Transportistas adoptan el mapa vecinal y fuerzan al sistema a reconocerlo.","La ciudad incorpora las nuevas calles mientras mantiene abierta la disputa por la propiedad."]},
		{"title":"Turno de cero horas","sector":"sector_industrial","topic":"workers","beats":["Una fábrica paga jornadas completas por contratos que registran cero minutos trabajados.","Los empleados descubren que su tiempo alimenta una simulación predictiva.","La empresa intenta declarar las horas simuladas como propiedad intelectual.","Un arbitraje reconoce el tiempo digital y obliga a compensar a toda la plantilla."]},
		{"title":"La frontera del agua","sector":"sector_port","topic":"water","beats":["Una nueva barrera protege torres logísticas y desvía inundaciones hacia viviendas bajas.","Ingenieros portuarios filtran modelos que prueban que existían alternativas.","Residentes ocupan el control mientras llega la siguiente tormenta.","La barrera se reprograma y el costo de protección se reparte entre operadores del puerto."]},
		{"title":"Voces dentro del algoritmo","sector":"sector_corporate","topic":"ai","beats":["Un asistente administrativo comienza a firmar mensajes con nombres de exempleados.","Los nombres corresponden a personas cuyas evaluaciones entrenaron el sistema.","La empresa intenta borrar el modelo antes de que declare cómo se tomaban decisiones.","El testimonio sintético se admite como evidencia técnica, no como persona, y abre cientos de revisiones."]},
		{"title":"Mercado de promesas","sector":"sector_port","topic":"economy","beats":["Comerciantes aceptan contratos futuros en lugar de créditos durante una crisis de suministro.","Las promesas circulan y adquieren valor distinto según la reputación de cada firmante.","Una red de falsificación amenaza con derrumbar el sistema informal.","El mercado publica su libro abierto y conserva las promesas verificadas como moneda comunitaria."]}
	]
	var result: Array = []
	var serial: int = 1
	for arc: Dictionary in arcs:
		for beat_index: int in range(4):
			result.append({
				"news_id": "news_story_%03d" % serial,
				"kind": "story",
				"story_arc": "arc_%02d" % int((serial - 1) / 4 + 1),
				"chapter": beat_index + 1,
				"source": SOURCES[(serial + beat_index) % SOURCES.size()],
				"sector_id": str(arc["sector"]),
				"topics": [str(arc["topic"]), "story"],
				"image_topics": [str(arc["topic"])],
				"text": {"es": {"title": "%s // PARTE %d" % [arc["title"], beat_index + 1], "body": str(Array(arc["beats"])[beat_index])}},
			})
			serial += 1
	return result


static func _mission(id: String, title: String, body: String, location_id: String, sector_id: String, source: String, topics: Array, objective: String, complication: String, optional: String, reward: int) -> Dictionary:
	return {"mission_id": id, "title": title, "body": body, "location_id": location_id, "sector_id": sector_id, "source": source, "topics": topics, "objective": objective, "complication": complication, "optional": optional, "reward": reward}


static func _topic_for(index: int) -> String:
	return ["industry", "traffic", "water", "network", "market", "clinic", "security", "metro", "trade", "workers", "energy", "security", "data", "weather", "cyberware"][index % 15]


static func _source_voice(source: String) -> String:
	match source:
		"mirage": return "de Mirage"
		"underground": return "clandestina"
		"faction": return "del canal de facción"
		_: return "independiente"
