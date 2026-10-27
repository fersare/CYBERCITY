extends "res://ui/nexus_console.gd"

signal action_requested(action: String, mission_id: String, stage: int)
signal feedback_dismissed(cancel_error: bool)
const FILTERS := ["tracked","available","active","archive"]
const FILTER_TITLES := ["SEGUIDA","DISPONIBLES","ACTIVAS","ARCHIVO"]
const STATUS_NAMES := {"available":"DISPONIBLE","discovered":"DESCUBIERTA","tracked":"DISPONIBLE","active":"ACTIVA","partial":"EN RESOLUCIÓN","completed":"COMPLETADA","failed":"RETIRADA"}
var filter_id := "tracked"
var selected_id := ""
var page := "summary"
var listing := false
var page_scroll: ScrollContainer
var body: Control
var panel_nodes: Array[Control] = []
var confirm_action := ""
var saved_scroll := 0
var touch_origin := Vector2.ZERO
var touch_scrolled := false
var touch_down := false

func handle_touch(event: InputEvent) -> bool:
	if event is InputEventScreenDrag:
		if touch_down and confirm_action.is_empty() and page_scroll.get_global_rect().has_point(touch_origin):
			if event.position.distance_to(touch_origin)>10: touch_scrolled=true
			page_scroll.scroll_vertical-=int(event.relative.y/canvas.scale.y)
		return true
	if not event is InputEventScreenTouch: return false
	if event.pressed:
		touch_origin=event.position; touch_scrolled=false; touch_down=true
		return true
	if not touch_down: return true
	touch_down=false
	if touch_scrolled or pending: return true
	for id: String in targets:
		var button: Button=targets[id]
		if button.disabled or not button.get_global_rect().has_point(event.position): continue
		if body.is_ancestor_of(button) and not page_scroll.get_global_rect().has_point(event.position): continue
		_activate(id); break
	return true

func setup(data: Dictionary, theme_palette: Dictionary) -> void:
	super.setup(data,theme_palette)
	plates={}
	filter_id=str(data.get("filter","tracked"))
	selected_id=str(data.get("selected_id",""))
	page=str(data.get("page","summary"))
	listing=bool(data.get("listing",false))

func open(params: Dictionary = {}) -> void:
	selected_id=str(params.get("id",selected_id))
	page=str(params.get("page","summary")); listing=bool(params.get("listing",false))
	if is_instance_valid(canvas): _rebuild()

func refresh(data: Dictionary) -> void:
	snapshot=data
	if _mission().is_empty() and not _rows().is_empty(): selected_id=str(_rows()[0].mission_id)
	if is_instance_valid(canvas): _rebuild()

func _mission() -> Dictionary:
	for entry: Dictionary in snapshot.get("missions",[]):
		if str(entry.mission_id)==selected_id: return entry
	return {}

func _rows() -> Array:
	var rows: Array=[]
	for entry: Dictionary in snapshot.get("missions",[]):
		var status := str(entry.state.get("status","available"))
		if (filter_id=="tracked" and str(entry.mission_id)==str(snapshot.get("tracked_id",""))) or (filter_id=="available" and status in ["available","tracked","discovered"]) or (filter_id=="active" and status in ["active","partial"]) or (filter_id=="archive" and status in ["completed","failed"]): rows.append(entry)
	return rows

func _rebuild() -> void:
	for child in canvas.get_children():
		canvas.remove_child(child); child.queue_free()
	targets.clear(); plates.clear(); panel_nodes.clear()
	feedback=null; body=null; page_scroll=null
	_build_content()
	canvas.queue_redraw()

func _text(parent: Control, value: String, rect: Rect2, px: int = 16, color: Color = Color("d8dfe2"), heading := false) -> Label:
	var label := Label.new()
	label.text=value
	label.add_theme_font_override("font",display if heading else mono)
	label.add_theme_font_size_override("font_size",px)
	label.add_theme_color_override("font_color",color)
	label.add_theme_constant_override("line_spacing",4)
	label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	label.position=rect.position; label.size=rect.size
	label.mouse_filter=Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label

func _height(value: String, width: float, px := 16) -> float:
	var lines := 1
	var used := 0.0
	for word: String in value.replace("\n"," \n ").split(" "):
		if word=="\n": lines+=1; used=0; continue
		var length := mono.get_string_size(word+" ",HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
		if used+length>width: lines+=1; used=0
		used+=length
	return maxf(32,lines*(mono.get_height(px)+4)+10)

func _paragraph(parent: Control, value: String, x: float, y: float, width: float, px := 16, color: Color = Color("d8dfe2")) -> float:
	var height := _height(value,width,px)
	_text(parent,value,Rect2(x,y,width,height),px,color)
	return height

func _panel(parent: Control, rect: Rect2, accent: Color = Color.TRANSPARENT) -> Control:
	if accent==Color.TRANSPARENT: accent=primary
	var panel := Control.new()
	panel.position=rect.position; panel.size=rect.size
	panel.mouse_filter=Control.MOUSE_FILTER_IGNORE
	parent.add_child(panel); panel_nodes.append(panel)
	panel.draw.connect(func(): _outline(panel,Rect2(Vector2.ZERO,panel.size),accent))
	return panel

func _outline(node: Control, rect: Rect2, accent: Color, selected := false) -> void:
	var x := rect.position.x; var y := rect.position.y
	var r := rect.end.x; var b := rect.end.y
	var points := PackedVector2Array([Vector2(x+10,y),Vector2(r-10,y),Vector2(r,y+10),Vector2(r,b-10),Vector2(r-10,b),Vector2(x+10,b),Vector2(x,b-10),Vector2(x,y+10)])
	node.draw_colored_polygon(points,Color("030a0e")); points.append(points[0])
	node.draw_polyline(points,accent if selected else Color("596b73"),1.3 if selected else 0.8,true)
	node.draw_line(Vector2(x+2,y+11),Vector2(x+2,y+38),accent,2)
	node.draw_line(Vector2(r-10,y+2),Vector2(r-43,y+2),accent,2)
	if not reduced:
		var packet := fmod(elapsed*26,maxf(1,rect.size.x-36))
		node.draw_line(Vector2(x+14+packet,b-2),Vector2(x+22+packet,b-2),Color(accent,0.6),1)

func _picture(parent: Control, texture: Texture2D, rect: Rect2) -> void:
	if texture==null: return
	var viewport := Control.new()
	viewport.position=rect.position; viewport.size=rect.size
	viewport.clip_contents=true; viewport.mouse_filter=Control.MOUSE_FILTER_IGNORE
	parent.add_child(viewport)
	var image := TextureRect.new()
	image.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	image.texture=texture
	image.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
	image.position=Vector2.ZERO; image.size=rect.size
	image.mouse_filter=Control.MOUSE_FILTER_IGNORE
	viewport.add_child(image)

func _control(parent: Control, id: String, title: String, rect: Rect2, disabled := false, px := 15) -> void:
	var button := Button.new()
	button.position=rect.position; button.size=rect.size; button.flat=true
	button.disabled=disabled; button.focus_mode=Control.FOCUS_ALL
	button.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	button.tooltip_text=title; button.name="Operation_"+id
	var selected := id=="filter:"+filter_id or id=="page:"+page
	for state in ["normal","hover","pressed","focus","disabled"]: button.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	button.draw.connect(func():
		_outline(button,Rect2(Vector2.ZERO,button.size),muted if button.disabled else primary,selected or button.has_focus() or button.is_hovered())
		if selected: button.draw_rect(Rect2(13,button.size.y-5,button.size.x-26,3),primary)
		if pending and active_id==id:
			var progress := 1.0 if reduced else clampf(activation_time/0.22,0,1)
			button.draw_rect(Rect2(13,button.size.y-8,(button.size.x-26)*progress,2),ink)
	)
	button.mouse_entered.connect(button.queue_redraw); button.mouse_exited.connect(button.queue_redraw)
	button.focus_entered.connect(button.queue_redraw); button.focus_exited.connect(button.queue_redraw)
	button.pressed.connect(_activate.bind(id))
	parent.add_child(button); targets[id]=button
	_text(button,title,Rect2(15,10,rect.size.x-30,rect.size.y-15),px,muted if disabled else (primary if selected else ink))

func _start_scroll(top := 203.0) -> void:
	page_scroll=ScrollContainer.new()
	page_scroll.position=Vector2(26,top); page_scroll.size=Vector2(668,1084-top)
	page_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	canvas.add_child(page_scroll)
	body=Control.new(); body.custom_minimum_size=Vector2(648,884)
	body.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	page_scroll.add_child(body)

func _build_content() -> void:
	_label("OPERACIONES",Rect2(27,29,450,43),35,ink,true)
	_label(str(snapshot.get("clock","")),Rect2(476,40,210,25),12,muted)
	for i in range(4):
		_control(canvas,"filter:"+FILTERS[i],FILTER_TITLES[i],Rect2(26+i*168,94,164,54),false,14)
	if listing:
		_start_scroll(166); _list_page()
	else:
		for i in range(3): _control(canvas,"page:"+["summary","dossier","investigation"][i],["RESUMEN","EXPEDIENTE","INVESTIGACIÓN"][i],Rect2(26+i*224,158,219,36),false,12)
		_start_scroll()
		if _mission().is_empty(): _empty()
		else:
			match page:
				"dossier": _dossier()
				"investigation": _investigation()
				_: _summary()
	_footer()
	_target("back",Rect2(78,1200,116,55)); _target("hub",Rect2(298,1195,127,65)); _target("notifications",Rect2(555,1200,83,55))
	var message := str(snapshot.get("message",""))
	if not message.is_empty():
		_label(message,Rect2(32,1090,651,45),13,danger if bool(snapshot.get("error",false)) else primary)
	if not confirm_action.is_empty(): _confirmation()
	if saved_scroll>0 and page_scroll!=null: page_scroll.set_deferred("scroll_vertical",saved_scroll)

func _header(parent: Control, entry: Dictionary, y := 0.0) -> float:
	var title := str(entry.title).to_upper()
	var height := _height(title,605,24)+10
	_text(parent,title,Rect2(17,y+13,613,height),24,ink,true)
	var state: Dictionary=entry.state
	_text(parent,STATUS_NAMES.get(str(state.status),"DISPONIBLE"),Rect2(17,y+height+12,402,27),14,primary)
	return height+53

func _hero(entry: Dictionary, y := 0.0) -> float:
	var title_height := _height(str(entry.title).to_upper(),605,24)+10
	var height := title_height+387
	var panel := _panel(body,Rect2(0,y,648,height))
	var top := _header(panel,entry)
	_picture(panel,entry.get("image"),Rect2(17,top,358,201))
	_text(panel,"UBICACIÓN",Rect2(395,top,232,24),12,primary)
	_text(panel,str(entry.get("location_name","")),Rect2(395,top+27,232,55),16,ink)
	_text(panel,str(entry.get("sector_name","")),Rect2(395,top+82,232,50),12,muted)
	var closed := str(entry.state.status) in ["completed","failed"]
	_text(panel,"RECIBIDA" if closed else "RECOMPENSA",Rect2(395,top+139,232,22),12,primary)
	_text(panel,"%d CR" % int(entry.state.get("reward_received",0) if closed else entry.reward_credits),Rect2(395,top+167,232,31),24,ink)
	_text(panel,str(entry.description),Rect2(17,top+218,610,95),15,muted)
	return height

func _timeline(entry: Dictionary, y: float) -> float:
	var panel := _panel(body,Rect2(0,y,648,183))
	_text(panel,"LÍNEA DE OPERACIÓN",Rect2(17,10,615,26),18,primary)
	var stage := int(entry.state.get("stage_index",0))
	var terminal := str(entry.state.status) in ["completed","failed"]
	panel.draw.connect(func():
		panel.draw_line(Vector2(61,88),Vector2(587,88),Color("44565f"),1)
		for i in range(3):
			var point := Vector2(61+i*260,88)
			panel.draw_circle(point,14,Color("030a0e"))
			panel.draw_arc(point,14,0,TAU,6,primary if i<=stage else muted,1.6,true)
			if i<stage:
				panel.draw_polyline(PackedVector2Array([point+Vector2(-6,0),point+Vector2(-1,5),point+Vector2(7,-5)]),primary,2,true)
			elif i==stage and not terminal:
				panel.draw_circle(point,5,primary)
				if not reduced: panel.draw_arc(point,18+sin(elapsed*2)*2,0,TAU,32,Color(primary,0.3),1,true)
			else: panel.draw_rect(Rect2(point-Vector2(4,4),Vector2(8,8)),muted,false,1)
	)
	for i in range(3):
		_text(panel,["01 INVESTIGAR","02 COMPLICACIÓN","03 RESOLVER"][i],Rect2(17+i*214,45,198,23),14,primary if i==stage else muted)
	var objective := str(entry.stages[mini(stage,Array(entry.stages).size()-1)].objective)
	if str(entry.state.status) in ["completed","failed"]: objective=str(entry.state.get("outcome_label","Expediente cerrado."))
	_text(panel,objective,Rect2(17,119,613,57),15,ink)
	return 183

func _summary() -> void:
	var entry := _mission()
	var y := _hero(entry)+15
	y+=_timeline(entry,y)+15
	var intel := _panel(body,Rect2(0,y,648,164))
	_text(intel,"INTELIGENCIA TÁCTICA",Rect2(17,10,615,24),17,primary)
	for i in range(3):
		_text(intel,["CLIMA","SEGURIDAD DEL SECTOR","FUENTE"][i],Rect2(17+i*212,47,204,24),12,muted)
		var values := [str(entry.get("weather_name","")),"%d / 100" % int(entry.get("security",0)),"%s · %d%%" % [str(entry.get("source_name","")),int(entry.reliability)]]
		_text(intel,values[i],Rect2(17+i*212,124,204,32),14,ink)
	intel.draw.connect(func():
		for x in [219,431]: intel.draw_line(Vector2(x,47),Vector2(x,149),Color("33454c"),1)
		_draw_weather(intel,Vector2(37,92),str(entry.get("weather_name","DESPEJADO")))
		var shield := PackedVector2Array([Vector2(240,75),Vector2(251,79),Vector2(251,98),Vector2(240,108),Vector2(229,98),Vector2(229,79),Vector2(240,75)])
		intel.draw_polyline(shield,ink,1.6,true)
		intel.draw_line(Vector2(240,79),Vector2(240,101),primary,2)
		_draw_meter(intel,Vector2(268,92),143,float(entry.get("security",0))/100.0)
		intel.draw_arc(Vector2(459,92),16,0,TAU,48,Color("33454c"),2,true)
		intel.draw_arc(Vector2(459,92),16,-PI/2,-PI/2+TAU*float(entry.reliability)/100,48,primary,2,true)
		intel.draw_circle(Vector2(459,92),4,ink)
		_draw_meter(intel,Vector2(492,92),130,float(entry.reliability)/100.0)
	)
	y+=179
	var optional := _panel(body,Rect2(0,y,648,109))
	_text(optional,"OBJETIVO OPCIONAL",Rect2(17,10,410,24),16,primary)
	_text(optional,str(entry.optional.objective),Rect2(17,42,475,61),15,ink)
	var optional_status := "CUMPLIDO" if bool(entry.state.get("optional_completed",false)) else ("NO REALIZADO" if str(entry.state.status) in ["completed","failed"] else "+%d CR" % int(entry.optional.reward_credits))
	_text(optional,optional_status,Rect2(507,43,125,52),14,primary)
	body.custom_minimum_size.y=y+124

func _draw_meter(node: Control, origin: Vector2, width: float, fraction: float) -> void:
	for i in range(12):
		var active := float(i)/12.0<clampf(fraction,0,1)
		node.draw_rect(Rect2(origin+Vector2(i*width/12.0,-4),Vector2(width/12.0-3,8)),primary if active else Color("23363e"))

func _draw_weather(node: Control, center: Vector2, weather: String) -> void:
	if weather=="DESPEJADO":
		node.draw_arc(center,8,0,TAU,32,ink,1.5,true)
		for i in range(8):
			var direction := Vector2.from_angle(i*TAU/8)
			node.draw_line(center+direction*12,center+direction*18,primary,1.5,true)
	elif weather=="NIEBLA":
		for i in range(3): node.draw_line(center+Vector2(-17+i*3,-9+i*9),center+Vector2(17-i*3,-9+i*9),primary,1.6,true)
	elif weather=="APAGÓN":
		node.draw_arc(center,14,0,TAU,6,ink,1.5,true)
		node.draw_polyline(PackedVector2Array([center+Vector2(3,-12),center+Vector2(-5,1),center+Vector2(4,1),center+Vector2(-2,13)]),primary,2,true)
	else:
		node.draw_arc(center+Vector2(-8,-3),7,PI,TAU,24,ink,1.5,true)
		node.draw_arc(center+Vector2(3,-7),10,PI,TAU,24,ink,1.5,true)
		node.draw_arc(center+Vector2(13,-2),6,-PI/2,PI/2,24,ink,1.5,true)
		node.draw_line(center+Vector2(-15,4),center+Vector2(13,4),ink,1.5,true)
		for i in range(3): node.draw_line(center+Vector2(-10+i*9,9),center+Vector2(-13+i*9,16),primary,1.5,true)
		if weather=="TORMENTA": node.draw_polyline(PackedVector2Array([center+Vector2(0,4),center+Vector2(-5,12),center+Vector2(1,12),center+Vector2(-3,22)]),Color("e9b759"),1.8,true)

func _dossier() -> void:
	var entry := _mission()
	var y := _hero(entry)+15
	y+=_timeline(entry,y)+15
	var chunks: Array=[
		["EL CASO",str(entry.description)],
		["FUENTE",str(entry.get("source_name",""))+". Fiabilidad inicial: %d%%. Esta cifra no es una probabilidad de éxito." % int(entry.reliability)],
		["OBJETIVO OPCIONAL",str(entry.optional.objective)+"\nBonificación al cerrar el caso: %d CR." % int(entry.optional.reward_credits)]
	]
	var evidence: Dictionary=entry.state.get("evidence",{})
	if not str(entry.get("thread_contact","")).is_empty(): chunks.append(["CONTACTO EN GHOSTLINE",str(entry.thread_contact)+" conserva tu conversación. El hilo no sustituye la evidencia de este expediente."])
	for key: String in evidence:
		chunks.append([str(evidence[key].label).to_upper(),str(evidence[key].text)])
	if evidence.is_empty(): chunks.append(["EVIDENCIA","Todavía no has verificado ninguna pista."])
	if not str(entry.state.get("approach_record","")).is_empty(): chunks.append(["DECISIÓN REGISTRADA",str(entry.state.approach_record)])
	if str(entry.state.status) in ["completed","failed"]:
		chunks.append(["RESULTADO",str(entry.state.get("outcome_label",""))+"\nRecompensa recibida: %d CR.\nReputación %+d · Amenaza %+d" % [int(entry.state.get("reward_received",0)),int(entry.state.get("reputation_delta",0)),int(entry.state.get("heat_delta",0))]])
	for chunk: Array in chunks:
		var height := _height(str(chunk[1]),609)+53
		var panel := _panel(body,Rect2(0,y,648,height))
		_text(panel,str(chunk[0]),Rect2(17,11,609,28),17,primary)
		_paragraph(panel,str(chunk[1]),17,45,609)
		y+=height+13
	_control(body,"source",str(entry.get("source_caption","LEER ARTÍCULO ORIGINAL")),Rect2(0,y,648,56)); y+=70
	body.custom_minimum_size.y=y

func _investigation() -> void:
	var entry := _mission()
	var state: Dictionary=entry.state
	var stage := int(state.get("stage_index",0))
	var y := _hero(entry)+15
	y+=_timeline(entry,y)+15
	var terminal := str(state.status) in ["completed","failed"]
	var can_act := bool(entry.get("on_site",false)) and bool(entry.get("open_now",false)) and str(state.status) in ["active","partial"]
	if terminal:
		var panel := _panel(body,Rect2(0,y,648,132))
		_text(panel,"EXPEDIENTE CERRADO",Rect2(17,12,607,29),20,primary)
		_text(panel,str(state.get("outcome_label",""))+"\nRecompensa recibida: %d CR" % int(state.get("reward_received",0)),Rect2(17,50,607,75),17,ink)
		y+=148
	else:
		var notice := "EN LA UBICACIÓN" if can_act else ("INICIA LA INVESTIGACIÓN" if str(state.status) in ["available","tracked","discovered"] else ("UBICACIÓN CERRADA" if bool(entry.get("on_site",false)) else "DESPLÁZATE A "+str(entry.get("location_name","")).to_upper()))
		_text(body,notice,Rect2(17,y,611,38),17,primary if can_act else Color("e9b759")); y+=47
		if bool(entry.get("combat_available",false)):
			y+=_paragraph(body,"Un control armado permanece en esta ubicación. Despejarlo recupera un acceso y aumenta tu amenaza en 2. Investigar por otra vía sigue siendo posible; tú decides cómo cerrar el caso.",17,y,609,16,Color("e9b759"))+12
			_control(body,"do:combat","DESPEJAR EL CONTROL",Rect2(0,y,648,62),not can_act,16); y+=75
		if stage==0:
			for probe: Dictionary in entry.probes:
				var found := Dictionary(state.get("evidence",{})).has(str(probe.id))
				_control(body,"do:probe:"+str(probe.id),("✓ " if found else "")+str(probe.label).to_upper()+" · 10 MIN",Rect2(0,y,648,62),not can_act or found,16); y+=75
		elif stage==1:
			y+=_paragraph(body,str(entry.stages[1].objective),17,y,610,18)+14
			for choice: Array in [["verify","CONTRASTAR LA EVIDENCIA","Mantienes el expediente verificable. Exposición al cerrar: +1."],["shield","PROTEGER LA FUENTE","Reservas información identificable. Exposición al cerrar: −1."]]:
				_control(body,"do:complication:"+str(choice[0]),str(choice[1])+" · 15 MIN",Rect2(0,y,648,60),not can_act,16)
				y+=69; y+=_paragraph(body,str(choice[2]),17,y,609,15,muted)+13
		else:
			_text(body,"ELIGE EL DESTINO DE LA EVIDENCIA",Rect2(17,y,611,30),18,primary); y+=43
			for outcome: Dictionary in entry.outcomes:
				var heat := _heat_change(entry,outcome)
				_control(body,"confirm:resolve:"+str(outcome.outcome_id),str(outcome.label),Rect2(0,y,648,61),not can_act,16)
				y+=70
				y+=_paragraph(body,"Reputación %+d · Amenaza %+d · %d CR · 5 MIN" % [int(outcome.reputation),heat,int(entry.reward_credits)+(int(entry.optional.reward_credits) if bool(state.get("optional_completed",false)) else 0)],17,y,609,15,muted)+14
		if stage>=1:
			var found := bool(state.get("optional_completed",false))
			y+=_paragraph(body,str(entry.optional.objective),17,y,609,16)+12
			_control(body,"do:optional","OPCIONAL CUMPLIDO" if found else "CUMPLIR OBJETIVO OPCIONAL · 10 MIN",Rect2(0,y,648,60),not can_act or found,15); y+=74
		_control(body,"confirm:withdraw","RETIRAR LA INVESTIGACIÓN",Rect2(0,y,648,56),not can_act,14); y+=70
	var evidence: Dictionary=state.get("evidence",{})
	for key: String in evidence:
		var value: Dictionary=evidence[key]
		var height := _height(str(value.text),609)+55
		var panel := _panel(body,Rect2(0,y,648,height))
		_text(panel,str(value.label).to_upper(),Rect2(17,11,609,30),16,primary)
		_paragraph(panel,str(value.text),17,48,609); y+=height+13
	body.custom_minimum_size.y=y

func _list_page() -> void:
	var rows := _rows()
	_text(body,FILTER_TITLES[FILTERS.find(filter_id)]+"  %02d" % rows.size(),Rect2(17,12,608,34),23,primary,true)
	if rows.is_empty(): _empty(65); return
	var y := 64.0
	for entry: Dictionary in rows:
		var id := "select:"+str(entry.mission_id)
		_control(body,id,"",Rect2(0,y,648,143))
		var row: Control=targets[id]
		row.tooltip_text=str(entry.title)
		_picture(row,entry.get("image"),Rect2(13,13,141,113))
		_text(row,str(entry.title).to_upper(),Rect2(171,14,456,59),19,ink,true)
		_text(row,STATUS_NAMES.get(str(entry.state.status),"DISPONIBLE")+" · "+str(entry.get("sector_name","")),Rect2(171,77,456,26),12,primary)
		var closed := str(entry.state.status) in ["completed","failed"]
		_text(row,("RECIBIDOS " if closed else "")+"%d CR" % int(entry.state.get("reward_received",0) if closed else entry.reward_credits),Rect2(171,109,456,26),15,muted)
		y+=157
	body.custom_minimum_size.y=y

func _empty(y := 80.0) -> void:
	var panel := _panel(body,Rect2(0,y,648,304))
	_text(panel,"SIN OPERACIONES "+("ARCHIVADAS" if filter_id=="archive" else ("SEGUIDAS" if filter_id=="tracked" else FILTER_TITLES[FILTERS.find(filter_id)])),Rect2(27,54,594,88),26,ink,true)
	_text(panel,"El archivo conserva tus resultados." if filter_id=="archive" else "Lee investigaciones en CYBER://INDEX o selecciona una operación disponible.",Rect2(27,156,594,99),17,muted)
	_control(body,"internet","ABRIR NOTICIAS",Rect2(0,y+324,648,62))
	body.custom_minimum_size.y=884

func _footer() -> void:
	if bool(snapshot.get("error",false)):
		_control(canvas,"retry","REINTENTAR",Rect2(26,1139,326,48),not bool(snapshot.get("can_retry",false)))
		_control(canvas,"cancel_error","CANCELAR",Rect2(364,1139,330,48)); return
	var entry := _mission()
	if entry.is_empty() or listing:
		_control(canvas,"internet","NOTICIAS",Rect2(26,1139,668,48)); return
	var state: Dictionary=entry.state
	if str(state.status) not in ["completed","failed"]:
		var first := "do:start" if str(state.status) in ["available","tracked","discovered"] else "page:investigation"
		_control(canvas,first,"INICIAR" if first=="do:start" else "INVESTIGAR",Rect2(26,1139,213,48))
		_control(canvas,"do:untrack" if str(snapshot.get("tracked_id",""))==selected_id else "do:track","DEJAR DE SEGUIR" if str(snapshot.get("tracked_id",""))==selected_id else "SEGUIR",Rect2(249,1139,213,48),false,12)
	else:
		_label("RECIBIDOS %d CR" % int(state.get("reward_received",0)),Rect2(34,1149,410,32),17,primary)
	_control(canvas,"route","TRAZAR RUTA",Rect2(472,1139,222,48),false,13)

func _confirmation() -> void:
	for button: Button in targets.values(): button.disabled=true
	var shade := ColorRect.new()
	shade.color=Color(0,0,0,0.87); shade.size=Vector2(720,1280); shade.mouse_filter=Control.MOUSE_FILTER_STOP
	canvas.add_child(shade)
	var entry := _mission()
	var panel := _panel(shade,Rect2(41,430,638,369),danger)
	var message := "Retirar el caso lo cierra sin recompensa. La evidencia queda archivada."
	if confirm_action.begins_with("resolve:"):
		for outcome: Dictionary in entry.outcomes:
			if str(outcome.outcome_id)==confirm_action.get_slice(":",1):
				message="%s\nReputación %+d · Amenaza %+d\nRecompensa: %d CR\nEsta elección cierra el caso." % [outcome.label,int(outcome.reputation),_heat_change(entry,outcome),int(entry.reward_credits)+(int(entry.optional.reward_credits) if bool(entry.state.get("optional_completed",false)) else 0)]
	_text(panel,"CONFIRMAR DESENLACE",Rect2(23,23,584,42),25,ink,true)
	_text(panel,message,Rect2(23,84,584,185),18,ink)
	_control(panel,"commit","CONFIRMAR",Rect2(23,288,282,58))
	_control(panel,"cancel_confirm","CANCELAR",Rect2(322,288,292,58))
	targets.cancel_confirm.grab_focus()

func handle_back() -> void:
	if not confirm_action.is_empty(): confirm_action=""; _rebuild()
	elif not listing and page!="summary": _clear_feedback(); page="summary"; saved_scroll=0; _rebuild()
	elif not listing and filter_id!="tracked": _clear_feedback(); listing=true; saved_scroll=0; _rebuild()
	else: navigate.emit(&"back")

func _heat_change(entry: Dictionary, outcome: Dictionary) -> int:
	var current := int(entry.get("current_heat",0))
	return clampi(current+int(outcome.heat)+int(entry.state.get("approach_heat",0)),0,100)-current

func _clear_feedback(cancel_error := false) -> void:
	if bool(snapshot.get("error",false)) and not cancel_error: return
	snapshot["message"]=""; snapshot["error"]=false; snapshot["can_retry"]=false
	feedback_dismissed.emit(cancel_error)

func _activate(id: String) -> void:
	if pending or not targets.has(id): return
	if not confirm_action.is_empty() and id not in ["commit","cancel_confirm","back"]: return
	pending=true
	active_id=id; activation_time=0
	await get_tree().create_timer(0.18 if reduced else 0.22).timeout
	if not is_inside_tree(): return
	pending=false
	if id=="back": handle_back(); return
	if id in ["hub","notifications"]: navigate.emit(StringName(id)); return
	if id.begins_with("filter:"):
		_clear_feedback(true)
		filter_id=id.get_slice(":",1); saved_scroll=0
		var rows := _rows()
		selected_id=str(rows[0].mission_id) if not rows.is_empty() else ""
		listing=filter_id!="tracked"; page="summary"; _rebuild()
	elif id.begins_with("select:"):
		_clear_feedback(true)
		selected_id=id.trim_prefix("select:"); page="summary"; listing=false; saved_scroll=0; _rebuild()
	elif id.begins_with("page:"):
		_clear_feedback()
		page=id.get_slice(":",1); saved_scroll=0; _rebuild()
	elif id.begins_with("confirm:"):
		confirm_action=id.trim_prefix("confirm:"); saved_scroll=page_scroll.scroll_vertical; _rebuild()
	elif id=="cancel_confirm": confirm_action=""; _rebuild()
	else:
		var action := id.trim_prefix("do:")
		if id=="commit": action=confirm_action; confirm_action=""
		saved_scroll=page_scroll.scroll_vertical if page_scroll!=null else 0
		action_requested.emit(action,selected_id,int(_mission().get("state",{}).get("stage_index",0)))

func _process(delta: float) -> void:
	super._process(delta)
	if pending:
		for button: Button in targets.values(): button.queue_redraw()
	for panel: Control in panel_nodes:
		if is_instance_valid(panel): panel.queue_redraw()

func _draw_activation() -> void:
	pass

func _draw_console() -> void:
	canvas.draw_rect(Rect2(0,0,720,1280),Color.BLACK)
	_frame(Rect2(12,12,690,1250),ink)
	canvas.draw_line(Vector2(28,77),Vector2(690,77),Color(primary,0.5),1)
	for i in range(4):
		if FILTERS[i]==filter_id: canvas.draw_rect(Rect2(39+i*168,145,136,4),primary)
	if not listing:
		for i in range(3):
			if ["summary","dossier","investigation"][i]==page: canvas.draw_rect(Rect2(36+i*224,190,199,3),primary)
	for pair in [["back",Rect2(78,1200,116,55)],["hub",Rect2(298,1195,127,65)],["notifications",Rect2(555,1200,83,55)]]: _frame(pair[1],primary,hot_id==pair[0] or focus_id==pair[0])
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
