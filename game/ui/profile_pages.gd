extends Control

const NEURAL_SCHEMATIC_SHADER = preload("res://ui/neural_schematic.gdshader")

signal action_requested(action: String)

var data: Dictionary
var ink := Color("dce5e7")
var muted := Color("829ba5")
var primary := Color("20d5eb")
var danger := Color("ed426a")
var font: Font
var display: Font
var reduced := false
var elapsed := 0.0
var panels: Array = []
var bars: Array = []
var targets: Dictionary = {}
var hot := ""
var focused := ""
var pending := false
var selected_inventory := 0
var confirmation := ""

func rebuild() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	panels.clear()
	bars.clear()
	targets.clear()
	_build()

func setup(snapshot: Dictionary, owner_console: Control) -> void:
	data = snapshot
	font = owner_console.mono
	display = owner_console.display
	primary = owner_console.primary
	reduced = owner_console.reduced

func _ready() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build()

func _process(delta: float) -> void:
	if not reduced: elapsed += delta
	queue_redraw()

func label(text_value: String, rect: Rect2, pixels := 14, color := Color("dce5e7")) -> Label:
	var node := Label.new()
	node.text = text_value
	node.add_theme_font_override("font",font)
	node.add_theme_font_size_override("font_size",pixels)
	node.add_theme_color_override("font_color",color)
	node.add_theme_constant_override("line_spacing",3)
	node.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	node.text_overrun_behavior = TextServer.OVERRUN_TRIM_WORD_ELLIPSIS
	node.max_lines_visible = maxi(1,int(rect.size.y/(font.get_height(pixels)+3)))
	node.clip_text = true
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.position = rect.position
	node.size = rect.size
	add_child(node)
	return node

func picture(texture: Texture2D, rect: Rect2, neural_schematic := false) -> void:
	if texture == null: return
	var node := TextureRect.new()
	node.texture = texture
	if neural_schematic:
		node.name = "NeuralSchematic"
		var composite := ShaderMaterial.new()
		composite.shader = NEURAL_SCHEMATIC_SHADER
		composite.set_shader_parameter("signal_color", primary)
		node.material = composite
	elif texture.resource_path.begins_with("res://assets/equipment/") or texture.resource_path.begins_with("res://assets/characters/player_v2/"):
		# Black-backed presentation art: black contributes nothing to the dark plate.
		# This is runtime compositing, not a claim of source-image transparency.
		var composite := CanvasItemMaterial.new()
		composite.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		node.material = composite
	node.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	node.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	node.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.position = rect.position
	node.size = rect.size
	add_child(node)

func panel(rect: Rect2, title: String, action := "", enabled := true) -> void:
	panels.append({"rect":rect,"action":action})
	if not title.is_empty(): label(title,Rect2(rect.position+Vector2(14,10),Vector2(rect.size.x-28,28)),17,primary if enabled else muted)
	if action.is_empty(): return
	var button := Button.new()
	button.position = rect.position
	button.size = rect.size
	button.flat = true
	button.disabled = not enabled
	button.focus_mode = Control.FOCUS_ALL
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if enabled else Control.CURSOR_FORBIDDEN
	button.tooltip_text = title
	for state in ["normal","hover","pressed","focus","disabled"]: button.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	button.mouse_entered.connect(func(): hot=action)
	button.mouse_exited.connect(func(): if hot==action: hot="")
	button.focus_entered.connect(func(): focused=action)
	button.focus_exited.connect(func(): if focused==action: focused="")
	button.pressed.connect(_press.bind(action))
	add_child(button)
	targets[action]=button

func _press(action: String) -> void:
	if pending: return
	if action.begins_with("confirm:"):
		confirmation=action.trim_prefix("confirm:")
		rebuild()
		return
	if action=="cancel_confirmation":
		confirmation=""
		rebuild()
		return
	if action.begins_with("inspect:"):
		selected_inventory=int(action.get_slice(":",1))
		for child in get_children():
			remove_child(child)
			child.queue_free()
		panels.clear()
		bars.clear()
		targets.clear()
		_build()
		if targets.has(action): targets[action].grab_focus()
		return
	pending=true
	await get_tree().create_timer(0.18 if reduced else 0.22).timeout
	action_requested.emit(action)
	if is_inside_tree(): pending=false

func _build() -> void:
	custom_minimum_size=Vector2(620,810)
	if data.get("footer_mode",false):
		_detail_footer()
		return
	if not Dictionary(data.get("detail",{})).is_empty():
		_detail()
	else: match str(data.get("section","")):
		"progression": _progression()
		"equipment": _equipment()
		"neural": _neural()
		"crew": _crew()
		"city": _city()
	var message := str(data.get("profile_message",""))
	if not message.is_empty():
		for child: Node in get_children():
			if child is Control: child.position.y+=92
		for item: Dictionary in panels: item["rect"].position.y+=92
		for item: Array in bars: item[0].position.y+=92
		panel(Rect2(0,0,620,80),"NO SE COMPLETÓ EL CAMBIO")
		label(message,Rect2(14,35,590,38),13,danger)
		custom_minimum_size.y+=92

func _progression() -> void:
	panel(Rect2(0,0,620,105),"PUNTOS DISPONIBLES")
	label("%d PUNTOS DE ATRIBUTO     %d PUNTOS DE HABILIDAD" % [int(data.get("attribute_points",0)),int(data.get("skill_points",0))],Rect2(14,42,592,30),15)
	label("Cada mejora consume puntos de atributo.",Rect2(14,76,592,24),11,muted)
	var rows: Array=data.get("attribute_rows",[])
	for i in range(rows.size()):
		var row: Dictionary=rows[i]
		var y := 118+i*82
		panel(Rect2(0,y,620,72),"")
		label(str(row["name"]),Rect2(14,y+10,275,26),15)
		label("%02d / %02d" % [int(row["value"]),int(row["max"])],Rect2(298,y+10,135,26),15,primary)
		bars.append([Rect2(14,y+49,398,4),float(row["value"])/maxf(1,float(row["max"])),primary])
		var can_spend := bool(row["can_spend"])
		panel(Rect2(448,y+10,158,51),"+ %d PT" % int(row["cost"]),"attribute:"+str(row["id"]),can_spend)
		if not can_spend: label("LÍMITE" if int(row["value"])>=int(row["max"]) else "SIN PUNTOS",Rect2(452,y+40,146,22),10,muted)
	var top := 130+rows.size()*82
	panel(Rect2(0,top,620,92),"HABILIDADES")
	label(str(data.get("skills_text","SIN HABILIDADES")),Rect2(14,top+40,590,42),13,muted)
	custom_minimum_size.y=maxf(810,top+106)

func _equipment() -> void:
	var gear: Array=data.get("equipment",[])
	for i in range(gear.size()):
		var row: Dictionary=gear[i]
		var x := i*316
		panel(Rect2(x,0,304,270),str(row["slot"]),"slot:"+str(row["slot_id"]))
		label(str(row["name"]),Rect2(x+14,45,276,45),16)
		picture(row.get("icon"),Rect2(x+14,80,276,140))
		if str(row.get("name","")) != "SIN EQUIPAR":
			label(str(row.get("status","")),Rect2(x+14,221,276,40),12,muted)
	panel(Rect2(0,284,620,62),"INVENTARIO")
	var inventory_count := int(data.get("inventory_count",0))
	label("%d %s" % [inventory_count,"OBJETO" if inventory_count==1 else "OBJETOS"],Rect2(400,300,204,25),13,muted)
	var inventory: Array=data.get("inventory_rows",[])
	for i in range(inventory.size()):
		var row: Dictionary=inventory[i]
		var x := (i%3)*210
		var y := 360+(i/3)*165
		panel(Rect2(x,y,200,153),"","inspect:"+str(i))
		label(str(row["name"]),Rect2(x+12,y+10,176,41),13,primary if selected_inventory==i else ink)
		picture(row.get("icon"),Rect2(x+26,y+56,148,60))
		label("x%d · %s" % [int(row["quantity"]),str(row["kind"]).to_upper()],Rect2(x+12,y+124,176,23),11,muted)
	var detail_top := 360+maxi(1,ceili(inventory.size()/3.0))*165
	panel(Rect2(0,detail_top,620,235),"DETALLES")
	if inventory.is_empty():
		label("SIN OBJETOS EN POSESIÓN",Rect2(14,detail_top+49,590,36),17)
		label("Consigue equipo en tiendas y misiones.",Rect2(14,detail_top+97,590,53),13,muted)
	else:
		var row: Dictionary=inventory[clampi(selected_inventory,0,inventory.size()-1)]
		label(str(row["name"]),Rect2(14,detail_top+47,590,31),19,primary)
		label(str(row.get("details","")),Rect2(14,detail_top+88,590,63),13,muted)
		var action := str(row.get("manage",""))
		if not action.is_empty():
			panel(Rect2(14,detail_top+166,592,54),"GESTIONAR EQUIPO", "preview:"+action.get_slice(":",1)+":"+str(row.get("instance_id","")))
	custom_minimum_size.y=maxf(810,detail_top+249)

func _detail() -> void:
	var detail: Dictionary=data["detail"]
	var piece: Dictionary=detail.get("selected",{})
	var neural := bool(detail.get("neural",false))
	panel(Rect2(0,0,620,350),str(detail["title"]))
	if piece.is_empty():
		label("SIN EQUIPO COMPATIBLE",Rect2(18,92,580,40),23)
		label("No tienes equipo para esta ranura. Puedes volver a Perfil o consultar las tiendas.",Rect2(18,153,580,70),14,muted)
	else:
		picture(piece.get("icon"),Rect2(25,45,570,220))
		label(str(piece["name"]),Rect2(18,267,580,36),24,primary)
		label(("INSTALADO" if neural else "EQUIPADO") if piece.get("installed",false) else "EN INVENTARIO",Rect2(18,309,285,24),12,primary)
		label(str(piece.get("condition","")),Rect2(330,309,272,24),12,muted)
	var y := 364
	if not piece.is_empty():
		var stats: Array=piece.get("stats",[])
		var h := 48+stats.size()*31
		panel(Rect2(0,y,620,h),"EFECTOS" if neural else "ESTADÍSTICAS")
		for i in range(stats.size()):
			label(str(stats[i][0]),Rect2(18,y+43+i*31,405,27),13,muted)
			label(str(stats[i][1]),Rect2(440,y+43+i*31,162,27),16,ink)
		y+=h+14
		if neural:
			var report: Dictionary=data.get("neural_report",{})
			panel(Rect2(0,y,620,90),"CARGA NEURAL")
			label("%d → %d / %d" % [int(report.get("load",0)),int(detail.get("projected_load",report.get("load",0))),int(report.get("capacity",1))],Rect2(18,y+39,580,25),17)
			bars.append([Rect2(18,y+73,584,4),float(report.get("load",0))/maxf(1,float(report.get("capacity",1))),primary])
			y+=104
	var candidates: Array=detail.get("candidates",[])
	panel(Rect2(0,y,620,48),"IMPLANTES COMPATIBLES" if neural else "EQUIPO DISPONIBLE")
	y+=60
	if candidates.is_empty():
		label("SIN OBJETOS DISPONIBLES",Rect2(18,y,580,30),13,muted)
		y+=44
	for i in range(candidates.size()):
		var row: Dictionary=candidates[i]
		panel(Rect2(0,y,620,94),"","preview:"+str(detail["slot"])+":"+str(row["id"]))
		picture(row.get("icon"),Rect2(12,y+8,116,78))
		label(str(row["name"]),Rect2(144,y+14,460,32),17,primary if row["id"]==piece.get("id","") else ink)
		label(("INSTALADO" if neural else "EQUIPADO") if row.get("installed",false) else "EN INVENTARIO",Rect2(144,y+53,460,26),12,muted)
		y+=106
	var note := str(detail.get("note",""))
	if not note.is_empty():
		panel(Rect2(0,y,620,94),"INTERVENCIÓN" if neural else "MANTENIMIENTO")
		label(note,Rect2(18,y+40,580,46),13,muted)
		y+=108
	custom_minimum_size.y=maxf(628,y)

func _detail_footer() -> void:
	var detail: Dictionary=data["detail"]
	custom_minimum_size=Vector2(620,173)
	if not confirmation.is_empty():
		panel(Rect2(0,0,620,83),"AUTORIZAR INTERVENCIÓN")
		label("Se descontarán %d CR. Confirma o cancela." % int(detail.get("fee",0)),Rect2(14,39,592,31),13)
		panel(Rect2(0,97,304,56),"CONFIRMAR",confirmation)
		panel(Rect2(316,97,304,56),"CANCELAR","cancel_confirmation")
		return
	var actions: Array=detail.get("actions",[])
	var width := (620.0-maxi(0,actions.size()-1)*12)/maxi(1,actions.size())
	for i in range(actions.size()):
		var row: Dictionary=actions[i]
		panel(Rect2(i*(width+12),0,width,64),str(row["label"]),str(row["action"]),bool(row.get("enabled",true)))
	panel(Rect2(0,78,620,56),"VOLVER A NEURAL" if detail.get("neural",false) else "VOLVER A EQUIPO","neural" if detail.get("neural",false) else "equipment")
	label(str(detail.get("note","")),Rect2(8,140,604,32),11,muted)

func _neural() -> void:
	panel(Rect2(0,0,282,452),"MAPA NEURAL")
	picture(data.get("anatomy"),Rect2(22,44,238,389),true)
	panel(Rect2(296,0,324,452),"TELEMETRÍA")
	var report: Dictionary=data.get("neural_report",{})
	var values := [["ESTABILIDAD",100.0-float(data.get("stress",0)),100.0],["DEGRADACIÓN",float(data.get("degradation",0)),100.0],["CARGA NEURAL",float(report.get("load",0)),float(report.get("capacity",1))]]
	for i in range(values.size()):
		var y := 56+i*92
		label(str(values[i][0]),Rect2(312,y,286,25),13,muted)
		label("%d / %d" % [int(values[i][1]),int(values[i][2])],Rect2(312,y+28,286,31),23)
		var ratio := float(values[i][1])/maxf(1,float(values[i][2]))
		var signal_color := danger if (i==1 and ratio>0) or (i==2 and ratio>1) else primary
		bars.append([Rect2(312,y+66,288,5),ratio,signal_color])
	label("NIDS",Rect2(312,348,286,23),12,muted)
	label(str(data.get("neural_state","ESTABLE")),Rect2(312,378,286,31),18,primary)
	panel(Rect2(0,466,620,71),"INTERVENCIÓN")
	label(str(data.get("clinic_note","")),Rect2(14,503,592,27),12,muted)
	var slots: Array=data.get("neural_slots",[])
	for i in range(slots.size()):
		var row: Dictionary=slots[i]
		var x := (i%2)*316
		var y := 550+(i/2)*98
		panel(Rect2(x,y,304,86),str(row["name"]),"implant:"+str(row["id"]))
		label(str(row["installed"]),Rect2(x+14,y+43,276,35),12,muted)
	custom_minimum_size.y=550+ceili(slots.size()/2.0)*98

func _crew() -> void:
	panel(Rect2(0,0,620,118),"FORMACIÓN")
	label("LÍDER: "+str(data.get("leader_name","PROTAGONISTA")),Rect2(14,43,592,32),20)
	label("Toca un integrante para elegir al líder.",Rect2(14,85,592,25),12,muted)
	panel(Rect2(0,132,620,300),"PROTAGONISTA","leader:protagonist")
	picture(data.get("full_body",data.get("portrait")),Rect2(14,172,208,246))
	label(str(data.get("alias","")),Rect2(242,190,358,32),22,primary)
	label("NIVEL %02d · %s" % [int(data.get("level",1)),str(data.get("background",""))],Rect2(242,239,358,58),14,muted)
	if str(data.get("leader_id","protagonist")) == "protagonist":
		label("LÍDER DEL EQUIPO",Rect2(242,320,358,24),12,primary)
	var crew: Array=data.get("crew",[])
	for i in range(2):
		var y := 446+i*205
		var occupied := i<crew.size()
		var row: Dictionary=crew[i] if occupied else {}
		panel(Rect2(0,y,620,191),"RECLUTA %02d" % (i+1),"leader:"+str(row.get("id","")) if occupied else "")
		if occupied:
			if str(row.get("id","")) == str(data.get("leader_id","protagonist")):
				label("LÍDER",Rect2(510,y+12,96,24),12,primary)
			picture(row.get("portrait"),Rect2(14,y+43,116,132))
			label(str(row.get("name","")),Rect2(146,y+43,455,32),22,primary)
			label(str(row.get("role","")),Rect2(146,y+82,455,26),14)
			label(str(row.get("trait","")),Rect2(146,y+117,455,56),13,muted)
		else:
			label("PLAZA DISPONIBLE",Rect2(18,y+60,580,33),20,muted)
			label("Añade un compañero desde Recruitment.",Rect2(18,y+113,580,42),14,muted)
	panel(Rect2(0,870,620,60),"RECRUITMENT","recruitment")
	custom_minimum_size.y=946

func _city() -> void:
	panel(Rect2(0,0,620,110),"PATRIMONIO")
	label("CRÉDITOS  %d" % int(data.get("credits",0)),Rect2(14,47,286,33),23)
	label("REPUTACIÓN %d · AMENAZA %d%%" % [int(data.get("reputation",0)),int(data.get("heat",0))],Rect2(318,51,288,45),13,muted)
	var y := 126
	for category: String in ["property_rows","vehicle_rows"]:
		var property_group := category=="property_rows"
		var rows: Array=data.get(category,[])
		panel(Rect2(0,y,620,54),"VIVIENDAS" if property_group else "VEHÍCULOS")
		y+=67
		if rows.is_empty():
			panel(Rect2(0,y,620,90),"")
			label("SIN PROPIEDADES" if property_group else "SIN VEHÍCULOS",Rect2(14,y+14,592,31),18,muted)
			label("Encuentra una vivienda en HABGRID." if property_group else "Con un vehículo propio puedes viajar sin pagar tarifa.",Rect2(14,y+50,592,31),12,muted)
			y+=103
		for row: Dictionary in rows:
			panel(Rect2(0,y,620,116),str(row.get("name","")),"home:"+str(row.get("property_id","")) if property_group else "")
			var details := "ALMACENAMIENTO %d · SEGURIDAD %d" % [int(row.get("capacity",row.get("storage_capacity",row.get("storage",0)))),int(row.get("security",0))]
			if property_group and bool(row.get("rented",false)): details+="\nALQUILER · %d h restantes" % int(ceil(float(row.get("lease_remaining",0))/60))
			if not property_group: details+="\nVELOCIDAD %d · BLINDAJE %d · TARIFA 0 CR" % [int(row.get("speed",0)),int(row.get("armor",0))]
			label(details,Rect2(14,y+45,592,61),13,muted)
			y+=129
		panel(Rect2(0,y,620,55),"HABGRID" if property_group else "MOTORNET","habgrid" if property_group else "motornet")
		y+=72
	panel(Rect2(0,y,620,54),"AVISOS RECIENTES")
	y+=67
	for record: String in data.get("chronicle",[]):
		panel(Rect2(0,y,620,79),"")
		label(record,Rect2(14,y+10,592,59),13)
		y+=91
	custom_minimum_size.y=maxf(810,y)

func _draw() -> void:
	for value: Dictionary in panels:
		var rect: Rect2=value["rect"]
		var x:=rect.position.x
		var y:=rect.position.y
		var r:=rect.end.x
		var b:=rect.end.y
		var points:=PackedVector2Array([Vector2(x+9,y),Vector2(r-9,y),Vector2(r,y+9),Vector2(r,b-9),Vector2(r-9,b),Vector2(x+9,b),Vector2(x,b-9),Vector2(x,y+9)])
		draw_colored_polygon(points,Color("02090c"))
		points.append(points[0])
		var action:=str(value["action"])
		var active:=not action.is_empty() and (hot==action or focused==action or action=="inspect:"+str(selected_inventory))
		var detail: Dictionary=data.get("detail",{})
		if action.begins_with("preview:") and not detail.is_empty():
			active=active or action.get_slice(":",2)==str(Dictionary(detail.get("selected",{})).get("id",""))
		draw_polyline(points,primary if active else Color("40565f"),2 if active else 1,true)
		draw_line(Vector2(x+9,y+1),Vector2(x+40,y+1),primary,2)
		if active: draw_line(Vector2(x+12,b-3),Vector2(r-12,b-3),primary,2)
		if active: draw_line(Vector2(x+3,y+12),Vector2(x+3,b-12),ink,2)
		if not reduced and rect.size.y>90:
			var travel := fmod(elapsed*28, maxf(1,rect.size.x-45))
			draw_line(Vector2(x+12+travel,y+1),Vector2(x+28+travel,y+1),Color(primary,0.55),1)
	for bar: Array in bars:
		var rect: Rect2=bar[0]
		draw_rect(rect,Color("1b2a30"))
		draw_rect(Rect2(rect.position,Vector2(rect.size.x*clampf(float(bar[1]),0,1),rect.size.y)),bar[2])
