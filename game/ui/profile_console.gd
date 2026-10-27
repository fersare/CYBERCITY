extends "res://ui/nexus_console.gd"

const SECTIONS := ["summary","progression","equipment","neural","crew","city"]
const TITLES := ["RESUMEN","PROGRESIÓN","EQUIPO","NEURAL","CREW","CIUDAD"]
const PagesScript = preload("res://ui/profile_pages.gd")
var section_body: VBoxContainer
var pages: Control
var detail_controls: Control
var summary_panels := {
	"attributes":Rect2(26,430,265,210), "operation":Rect2(304,430,390,210),
	"loadout":Rect2(26,653,402,233), "squad":Rect2(441,653,253,233),
	"properties":Rect2(26,899,318,139), "vehicles":Rect2(357,899,337,139),
	"chronicle":Rect2(26,1051,668,127)
}

func setup(data: Dictionary, theme_palette: Dictionary) -> void:
	super.setup(data,theme_palette)
	plates = {}
	for i in range(6): plates[SECTIONS[i]] = Rect2(27+i*111,278,108,44)

func _build_content() -> void:
	_label(str(snapshot.get("clock","")),Rect2(504,24,175,22),11,muted)
	_image(snapshot.get("portrait"),Rect2(34,83,221,175))
	_label("NEXUS ID",Rect2(285,96,380,20),12,muted)
	_label(str(snapshot.get("alias","")),Rect2(285,120,380,35),28,primary,true)
	_label("CLASE",Rect2(285,165,180,20),11,muted)
	_label(str(snapshot.get("background","OPERADOR URBANO")),Rect2(285,187,380,24),15,ink)
	_label("NIVEL %02d" % int(snapshot.get("level",1)),Rect2(285,219,160,23),14,ink)
	_label("%d / %d XP" % [int(snapshot.get("xp",0)),int(snapshot.get("xp_next",1))],Rect2(504,240,175,20),11,muted)
	for i in range(6):
		_label(TITLES[i],Rect2(35+i*111,291,99,24),12,primary if SECTIONS[i]==snapshot.get("section","summary") else ink)
		_target(SECTIONS[i],plates[SECTIONS[i]])
		targets[SECTIONS[i]].tooltip_text = TITLES[i]
	if snapshot.get("section","summary") == "summary":
		_build_summary()
	else:
		var scroll := ScrollContainer.new()
		scroll.position = Vector2(40,345)
		scroll.size = Vector2(640,814)
		if not Dictionary(snapshot.get("detail",{})).is_empty(): scroll.size.y=628
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		canvas.add_child(scroll)
		section_body = VBoxContainer.new()
		section_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		section_body.add_theme_constant_override("separation",16)
		scroll.add_child(section_body)
		pages = PagesScript.new()
		pages.setup(snapshot,self)
		pages.action_requested.connect(func(action: String): navigate.emit(StringName("action:"+action)))
		section_body.add_child(pages)
		if not Dictionary(snapshot.get("detail",{})).is_empty():
			detail_controls=PagesScript.new()
			var footer_snapshot := snapshot.duplicate()
			footer_snapshot["footer_mode"]=true
			detail_controls.setup(footer_snapshot,self)
			detail_controls.position=Vector2(40,986)
			detail_controls.size=Vector2(620,173)
			detail_controls.action_requested.connect(func(action: String): navigate.emit(StringName("action:"+action)))
			canvas.add_child(detail_controls)
	_target("back",Rect2(78,1200,116,55))
	_target("hub",Rect2(298,1195,127,65))
	_target("notifications",Rect2(555,1200,83,55))

func _build_summary() -> void:
	var vitals: Array = snapshot.get("vitals",[])
	for i in range(mini(4,vitals.size())):
		_label(str(vitals[i][0]),Rect2(41+i*166,345,152,20),11,muted)
		_label(str(vitals[i][1]),Rect2(41+i*166,370,152,31),23,danger if i==3 else ink)
	for pair in [["ATRIBUTOS",42,439],["MISIÓN ACTUAL",317,439],["EQUIPO ACTUAL",42,663],["CREW ACTIVO",455,663],["PROPIEDADES",42,908],["VEHÍCULO",371,908],["AVISOS RECIENTES",42,1060]]:
		_label(pair[0],Rect2(pair[1],pair[2],250,27),18,primary)
	var attributes: Array = snapshot.get("attributes",[])
	for i in range(mini(6,attributes.size())):
		_label(str(attributes[i][0]),Rect2(42,475+i*25,170,23),12,ink)
		_label(str(attributes[i][1]),Rect2(243,475+i*25,34,23),13,primary)
	_label(str(snapshot.get("mission_title","SIN OPERACIÓN SEGUIDA")),Rect2(317,476,225,46),15,ink)
	_image(snapshot.get("mission_image"),Rect2(555,476,124,143))
	_label("OBJETIVO",Rect2(317,528,221,20),10,muted)
	_label(str(snapshot.get("objective","Sigue una investigación desde Operaciones.")),Rect2(317,551,225,62),12,ink)
	if snapshot.has("mission_reward"):
		_label("RECOMPENSA %d CR" % int(snapshot["mission_reward"]),Rect2(317,617,230,19),10,primary)
	var equipment: Array = snapshot.get("equipment",[])
	for i in range(mini(2,equipment.size())):
		var row: Dictionary = equipment[i]
		_label(str(row.get("slot","")),Rect2(42+i*196,700,180,18),10,muted)
		_label(str(row.get("name","SIN EQUIPAR")),Rect2(42+i*196,721,173,39),12,ink)
		_image(row.get("icon"),Rect2(47+i*196,769,164,80),true)
	var inventory_count := int(snapshot.get("inventory_count",0))
	_label("%d %s EN INVENTARIO" % [inventory_count,"OBJETO" if inventory_count==1 else "OBJETOS"],Rect2(42,857,369,20),11,muted)
	var crew: Array = snapshot.get("crew",[])
	_label("%d / 2 RECLUTAS" % crew.size(),Rect2(455,695,220,19),11,muted)
	if crew.is_empty():
		_label("SIN RECLUTAS ASIGNADOS",Rect2(455,731,218,42),14,ink)
		_label("Añade compañeros desde Recruitment.",Rect2(455,789,218,75),12,muted)
	for i in range(mini(2,crew.size())):
		var member: Dictionary = crew[i]
		_image(member.get("portrait"),Rect2(454,723+i*75,52,67),true)
		_label(str(member.get("name","")),Rect2(515,726+i*75,165,25),13,ink)
		_label(str(member.get("role","")),Rect2(515,754+i*75,165,36),11,muted)
	_label("CRÉDITOS  %d" % int(snapshot.get("credits",0)),Rect2(42,945,285,25),14,ink)
	_label(str(snapshot.get("properties","SIN PROPIEDADES")),Rect2(42,980,285,46),12,muted)
	_label(str(snapshot.get("vehicles","SIN VEHÍCULO PROPIO")),Rect2(371,945,303,43),14,ink)
	_label(str(snapshot.get("vehicle_note","")),Rect2(371,991,303,34),11,muted)
	var records: Array = snapshot.get("chronicle",[])
	if records.is_empty(): _label("SIN AVISOS RECIENTES",Rect2(42,1101,630,30),13,muted)
	for i in range(mini(3,records.size())):
		_label(str(records[i]),Rect2(42+i*217,1098,203,63),12,ink)

func _activate(id: String) -> void:
	if pending or not targets.has(id): return
	pending = true
	active_id = id
	activation_time = 0
	activation_duration = 0.18 if reduced else 0.22
	await get_tree().create_timer(activation_duration).timeout
	navigate.emit(StringName(id))
	if is_inside_tree():
		pending = false
		active_id = ""

func _draw_activation() -> void:
	# Internal tabs fade briefly; never expand or shake a page of text.
	if pending: feedback.draw_rect(Rect2(26,335,668,843),Color(0.005,0.015,0.02,0.3*clampf(activation_time/activation_duration,0,1)))

func _draw_console() -> void:
	canvas.draw_rect(Rect2(0,0,720,1280),Color.BLACK)
	_frame(Rect2(12,12,690,1248),ink)
	canvas.draw_rect(Rect2(17,17,680,1238),Color.BLACK)
	canvas.draw_string(display,Vector2(26,63),"PERFIL",HORIZONTAL_ALIGNMENT_LEFT,-1,46,ink)
	canvas.draw_line(Vector2(249,67),Vector2(390,67),primary,2)
	_frame(Rect2(26,80,668,184),primary)
	_bar(Rect2(285,240,202,4),float(snapshot.get("xp",0))/maxf(1,float(snapshot.get("xp_next",1))),primary)
	for id: String in plates:
		_frame(plates[id],primary,id==snapshot.get("section","summary") or id==hot_id or id==focus_id)
		if id==snapshot.get("section","summary"):
			var selected_rect: Rect2=plates[id]
			canvas.draw_rect(Rect2(selected_rect.position+Vector2(9,selected_rect.size.y-5),Vector2(selected_rect.size.x-18,4)),primary)
	if snapshot.get("section","summary") == "summary":
		_frame(Rect2(26,335,668,82),primary)
		for rect: Rect2 in summary_panels.values(): _frame(rect,primary)
		for i in range(3): canvas.draw_line(Vector2(202+i*166,348),Vector2(202+i*166,405),Color("26383d"),1)
		canvas.draw_line(Vector2(229,700),Vector2(229,850),Color("26383d"),1)
	else: _frame(Rect2(26,335,668,843),primary)
	for pair in [["back",Rect2(78,1200,116,55)],["hub",Rect2(298,1195,127,65)],["notifications",Rect2(555,1200,83,55)]]:
		_frame(pair[1],primary,hot_id==pair[0] or focus_id==pair[0])
	canvas.draw_polyline(PackedVector2Array([Vector2(115,1210),Vector2(95,1227),Vector2(115,1244)]),ink,3,true)
	canvas.draw_line(Vector2(96,1227),Vector2(140,1227),ink,3)
	canvas.draw_polyline(PackedVector2Array([Vector2(345,1240),Vector2(345,1219),Vector2(361,1206),Vector2(378,1219),Vector2(378,1240),Vector2(345,1240)]),primary,3,true)
	canvas.draw_arc(Vector2(590,1221),11,PI,TAU,24,ink,2,true)
	canvas.draw_polyline(PackedVector2Array([Vector2(579,1221),Vector2(577,1235),Vector2(603,1235),Vector2(601,1221)]),ink,2,true)
	canvas.draw_circle(Vector2(590,1240),2,ink)
	var unread := int(snapshot.get("unread",0))
	if unread>0:
		canvas.draw_rect(Rect2(608,1201,25,22),danger)
		canvas.draw_string(mono,Vector2(610,1217),str(mini(unread,99)),HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color.BLACK)
