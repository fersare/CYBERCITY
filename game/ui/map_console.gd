extends Control

signal action(id: String, value: String)

const Atlas = preload("res://ui/map_atlas_view.gd")
const HUD = preload("res://ui/journey_presentation.gd")
var snapshot: Dictionary = {}
var palette: Dictionary = {}
var canvas: Control
var atlas: Control
var layers: Control
var targets: Dictionary = {}
var primary := Color("20d5eb")
var ink := Color("d8dfe2")
var muted := Color("829097")
var elapsed := 0.0
var reduced := false
var mono: Font
var display: Font
var map_bounds := Rect2(24,146,672,672)
var tray_bounds := Rect2(24,836,672,342)
var interest_leaders: Array = []

func setup(data: Dictionary, theme_palette: Dictionary) -> void:
	snapshot = data.duplicate(true)
	palette = theme_palette
	primary = palette.get("primary",primary)
	reduced = bool(palette.get("reduced_motion",false))
	var fonts := HUD.fonts()
	mono = fonts.mono
	display = fonts.display

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	canvas = Control.new()
	canvas.size = Vector2(720,1280)
	canvas.mouse_filter = MOUSE_FILTER_IGNORE
	canvas.texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(canvas)
	canvas.draw.connect(_draw_chrome)
	resized.connect(_resize)
	atlas = Atlas.new()
	atlas.position = map_bounds.position
	atlas.size = map_bounds.size
	canvas.add_child(atlas)
	var b: Array = snapshot.get("bounds",[0,0,1,1])
	var region := Rect2(float(b[0]),float(b[1]),float(b[2]),float(b[3]))
	atlas.configure(snapshot.texture,region,region)
	atlas.modulate = Color(.82,.9,.94)
	var weather := preload("res://ui/map_weather.gd").new()
	weather.position = map_bounds.position
	weather.size = map_bounds.size
	weather.mouse_filter = MOUSE_FILTER_IGNORE
	weather.apply_theme(palette)
	weather.set_weather(str(snapshot.get("weather","clear")))
	weather.set_process(not reduced)
	canvas.add_child(weather)
	layers = Control.new()
	layers.position = map_bounds.position
	layers.size = map_bounds.size
	layers.mouse_filter = MOUSE_FILTER_IGNORE
	layers.clip_contents = true
	layers.draw.connect(_draw_layers)
	canvas.add_child(layers)
	_build()
	_resize()
	modulate.a = 0
	create_tween().tween_property(self,"modulate:a",1.0,.12 if reduced else NexusTheme.duration(palette,&"entry_duration",.22))

func _resize() -> void:
	var factor := minf(size.x/720.0,size.y/1280.0)
	canvas.scale = Vector2.ONE*factor
	canvas.position = (size-Vector2(720,1280)*factor)*.5

func _process(delta: float) -> void:
	if not reduced: elapsed += delta
	if layers != null: layers.queue_redraw()
	if canvas != null: canvas.queue_redraw()

func _draw_chrome() -> void:
	canvas.draw_rect(Rect2(0,0,720,1280),Color("010508"))
	HUD.plate(canvas,Rect2(12,12,696,1256),Color("b4bec0"))
	HUD.plate(canvas,map_bounds.grow(3),primary)
	HUD.plate(canvas,tray_bounds,primary)
	HUD.plate(canvas,Rect2(24,1194,672,62),primary)
	canvas.draw_line(Vector2(263,61),Vector2(391,61),primary,2,true)
	for i in range(6):
		canvas.draw_line(Vector2(337+i*7,58),Vector2(342+i*7,64),primary,2,true)
	for x in [270,486]:
		canvas.draw_line(Vector2(x,91),Vector2(x,129),Color("283941"),1,true)
	var north := Vector2(668,176)
	canvas.draw_polyline(PackedVector2Array([north+Vector2(-7,13),north+Vector2(0,-6),north+Vector2(7,13),north,north+Vector2(-7,13)]),ink,1.4,true)
	for i in range(14):
		var x := 40.0+i*47
		canvas.draw_line(Vector2(x,827),Vector2(x+22,827),Color(primary,.25),1,true)
	for a in [Rect2(40,1202,150,46),Rect2(300,1199,120,54),Rect2(550,1202,128,46)]:
		HUD.plate(canvas,a,primary)
	canvas.draw_polyline(PackedVector2Array([Vector2(200,1236),Vector2(257,1236),Vector2(287,1214)]),Color(primary,.65),2,true)
	canvas.draw_polyline(PackedVector2Array([Vector2(433,1214),Vector2(464,1236),Vector2(538,1236)]),Color(primary,.65),2,true)

func _label(text: String, rect: Rect2, pixels := 16, color := Color.WHITE, heading := false) -> Label:
	var label := Label.new()
	label.text = text
	label.position = rect.position
	label.size = rect.size
	label.add_theme_font_override("font",display if heading else mono)
	label.add_theme_font_size_override("font_size",pixels)
	label.add_theme_color_override("font_color",color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.clip_text = true
	label.mouse_filter = MOUSE_FILTER_IGNORE
	canvas.add_child(label)
	return label

func _button(text: String, rect: Rect2, id: String, value := "", selected := false, disabled := false) -> Button:
	var button := Button.new()
	button.text = text
	button.position = rect.position
	button.size = rect.size
	button.disabled = disabled
	HUD.button_style(button,primary,selected,display)
	button.pressed.connect(func() -> void: action.emit(id,value))
	canvas.add_child(button)
	targets[id+":"+value] = button
	return button

func _build() -> void:
	_label("MAPA",Rect2(30,23,228,46),42,ink,true)
	if not str(snapshot.get("selected","")).is_empty() and snapshot.get("plan_ok",false) and snapshot.zoom!="global":
		_button("VER RECORRIDO",Rect2(270,27,207,34),"overview")
	else:
		_label(str(snapshot.title).to_upper(),Rect2(270,28,210,28),17,primary,true)
	_label(str(snapshot.clock),Rect2(490,30,194,30),14,muted)
	_label("UBICACIÓN ACTUAL",Rect2(34,84,230,20),11,muted)
	_label(str(snapshot.get("current_label","Cyber City")),Rect2(34,105,227,27),15,primary,true)
	_label("CONDICIONES",Rect2(286,84,185,20),11,muted)
	var weather := str({"clear":"Despejado","rain":"Lluvia","fog":"Niebla","storm":"Tormenta","blackout":"Apagón"}.get(str(snapshot.get("weather","clear")),"Despejado"))
	_label(weather,Rect2(286,105,185,27),15,ink,true)
	_label("CRÉDITOS",Rect2(502,84,172,20),11,muted)
	_label("%s Cr" % str(snapshot.credits),Rect2(502,105,172,27),17,ink)
	if snapshot.zoom == "global":
		for sector: Dictionary in snapshot.sectors:
			var pos: Vector2 = atlas.global_to_screen(sector.anchor)+map_bounds.position
			var text := str(sector.label).to_upper().replace("SECTOR ","")
			var btn := _button(text,Rect2(pos-Vector2(89,24),Vector2(178,48)),"sector",str(sector.id))
			btn.tooltip_text = "Explorar "+str(sector.label)
			var hostile_count := 0
			for interest: Dictionary in snapshot.get("enemy_pins",[]):
				if str(interest.sector_id)==str(sector.id): hostile_count+=1
			if hostile_count>0: _label("%d encuentros" % hostile_count,Rect2(pos.x-86,pos.y+27,174,22),12,Color("ef4968"))
	else:
		for pin: Dictionary in snapshot.pins:
			var pos: Vector2 = atlas.global_to_screen(pin.anchor)+map_bounds.position
			var btn := _button("",Rect2(pos-Vector2(24,24),Vector2(48,48)),"location",str(pin.id),str(snapshot.selected)==str(pin.id))
			btn.tooltip_text = str(pin.label)
			var icon := TextureRect.new()
			icon.name = "SemanticIcon"
			icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			icon.texture = IconRegistry.load_nexus_icon(str(pin.icon),"map")
			icon.position = Vector2(7,7)
			icon.size = Vector2(34,34)
			icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			icon.mouse_filter = MOUSE_FILTER_IGNORE
			icon.modulate = Color("f4c36a") if pin.get("mission",false) else ink
			btn.add_child(icon)
			if bool(pin.get("hostile",false)):
				var badge := Control.new()
				badge.position = Vector2(33,-8)
				badge.size = Vector2(20,22)
				badge.mouse_filter = MOUSE_FILTER_IGNORE
				badge.draw.connect(func() -> void:
					badge.draw_colored_polygon(PackedVector2Array([Vector2(10,1),Vector2(19,19),Vector2(1,19)]),Color("ee496c"))
					badge.draw_line(Vector2(10,6),Vector2(10,12),Color("071016"),2)
					badge.draw_circle(Vector2(10,16),1,Color("071016"))
				)
				btn.add_child(badge)
				btn.tooltip_text += " · Presencia hostil"
	_build_enemy_interests()
	var message := str(snapshot.get("message",""))
	var selected := str(snapshot.get("selected",""))
	if selected.is_empty():
		_label("EXPLORAR LA CIUDAD",Rect2(40,852,632,32),22,primary,true)
		_label(str(snapshot.get("mission_hint","Elige un sector; después toca el lugar al que quieres ir.")),Rect2(40,894,632,64),17,ink)
		_label("RED DE METRO",Rect2(40,974,390,24),12,muted)
		for i in range(snapshot.metro.size()):
			var service: Dictionary = snapshot.metro[i]
			_label(str(service.label),Rect2(40+i*214,1004,205,52),14,Color(str(service.color)))
		_label("◎ Tu posición     ◇ Ubicación     ◆ Operación\n— Metro            ━ Trayecto",Rect2(40,1080,632,60),14,muted)
		if not message.is_empty(): _label(message,Rect2(40,1141,632,32),13,Color("f4c36a"))
	elif snapshot.get("on_site",false):
		_label("HAS LLEGADO",Rect2(40,857,632,34),25,primary,true)
		_label(str(snapshot.destination),Rect2(40,900,632,70),26,ink,true)
		_label(message,Rect2(40,982,632,67),16,muted)
		if not str(snapshot.get("selected_interest","")).is_empty() and not Dictionary(snapshot.get("hostile",{})).is_empty():
			_label("◆ Presencia hostil: "+str(snapshot.hostile.name),Rect2(40,1018,632,30),16,Color("ef4a6b"))
			_button("INICIAR ENCUENTRO",Rect2(40,1094,244,58),"combat")
			_button("EXPLORAR",Rect2(296,1094,170,58),"enter")
			_button("CANCELAR",Rect2(478,1094,198,58),"cancel")
		else:
			_button("EXPLORAR",Rect2(40,1094,422,58),"enter")
			_button("OTRO DESTINO",Rect2(474,1094,204,58),"cancel")
	else:
		var picture_path := str(snapshot.get("destination_image",""))
		var title_x := 40.0
		if ResourceLoader.exists(picture_path):
			var picture := TextureRect.new()
			picture.texture = load(picture_path)
			picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
			picture.position = Vector2(40,851)
			picture.size = Vector2(136,73)
			picture.mouse_filter = MOUSE_FILTER_IGNORE
			canvas.add_child(picture)
			title_x = 192
		_label("DESTINO",Rect2(title_x,850,480,19),11,muted)
		_label(str(snapshot.destination).to_upper(),Rect2(title_x,871,678-title_x,53),23,ink,true)
		var modes := [{"id":"walk","label":"A PIE"},{"id":"metro","label":"METRO"},{"id":"taxi","label":"TAXI"},{"id":"vehicle","label":"COCHE"},{"id":"underground","label":"PASAJES"}]
		for i in range(modes.size()):
			var mode_id := str(modes[i].id)
			var mode_button := _button("",Rect2(40+i*129,937,122,58),"mode",mode_id,snapshot.mode==mode_id)
			var caption := Label.new()
			caption.text = str(modes[i].label)
			caption.position = Vector2(3,32)
			caption.size = Vector2(116,21)
			caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			caption.add_theme_font_override("font",display)
			caption.add_theme_font_size_override("font_size",13)
			caption.add_theme_color_override("font_color",primary if snapshot.mode==mode_id else ink)
			caption.mouse_filter = MOUSE_FILTER_IGNORE
			mode_button.add_child(caption)
			mode_button.draw.connect(func() -> void: HUD.transport_icon(mode_button,Vector2(61,17),mode_id,primary if snapshot.mode==mode_id else ink))
		var estimate: Dictionary = snapshot.get("estimate",{})
		_label("TIEMPO DE VIAJE",Rect2(40,1008,268,20),11,muted)
		_label(HUD.duration_text(int(estimate.get("minutes",0))) if not estimate.is_empty() else "Sin ruta",Rect2(40,1028,290,34),27,primary,true)
		_label("TARIFA" if snapshot.mode!="vehicle" else "COCHE PROPIO",Rect2(342,1008,220,20),11,muted)
		_label("%d Cr" % int(estimate.get("fare",0)) if not estimate.is_empty() else "No disponible",Rect2(342,1028,220,34),24,ink,true)
		var status := message
		if status.is_empty():
			status = "Ruta escaneada · Riesgo estimado %d%%" % int(float(estimate.get("risk",0))*100) if estimate.get("revealed",false) else "Consulta las condiciones del recorrido antes de salir."
		_label(status,Rect2(40,1070,632,35),14,Color("f4c36a") if not message.is_empty() else muted)
		_button("ESCANEAR · 10 min",Rect2(40,1112,220,50),"scan","",false,not snapshot.get("plan_ok",false))
		_button("VIAJAR  →",Rect2(272,1112,260,50),"travel","",true,not snapshot.get("can_travel",false))
		_button("CANCELAR",Rect2(544,1112,134,50),"cancel")
	for id in ["back","hub","notifications"]:
		var rect: Rect2 = {"back":Rect2(40,1202,150,46),"hub":Rect2(300,1199,120,54),"notifications":Rect2(550,1202,128,46)}[id]
		var btn := _button("",rect,id)
		btn.tooltip_text = {"back":"Regresar" if snapshot.zoom=="global" else "Mapa de la ciudad","hub":"Nexus","notifications":"Notificaciones"}[id]
		btn.draw.connect(func() -> void: HUD.rail_icon(btn,btn.size*.5,id,primary if id=="hub" else ink))
	var count := int(snapshot.get("unread",0))
	if count>0: _label("%02d" % mini(count,99),Rect2(642,1204,30,26),17,Color("ed426a"),true)

func _build_enemy_interests() -> void:
	interest_leaders.clear()
	if str(snapshot.zoom)=="global": return
	var occupied: Array[Rect2] = []
	for button: Button in targets.values():
		if button.position.y>=map_bounds.position.y and button.position.y<map_bounds.end.y: occupied.append(Rect2(button.position,button.size).grow(5))
	for interest: Dictionary in snapshot.get("enemy_pins",[]):
		if str(interest.sector_id)!=str(snapshot.zoom): continue
		var point: Vector2 = atlas.global_to_screen(interest.anchor)+map_bounds.position
		var chosen := Rect2((point+Vector2(42,-48)).clamp(map_bounds.position+Vector2(4,4),map_bounds.end-Vector2(52,52)),Vector2(48,48))
		for offset: Vector2 in [Vector2(66,-30),Vector2(-66,-30),Vector2(66,36),Vector2(-66,36),Vector2(0,-72),Vector2(0,72)]:
			var center := (point+offset).clamp(map_bounds.position+Vector2(28,28),map_bounds.end-Vector2(28,28))
			var rect := Rect2(center-Vector2(24,24),Vector2(48,48))
			var collision := false
			for existing: Rect2 in occupied:
				if existing.intersects(rect.grow(4)): collision=true; break
			if not collision: chosen=rect; break
		occupied.append(chosen.grow(4))
		var button := _button("",chosen,"interest",str(interest.id),str(snapshot.get("selected_interest",""))==str(interest.id))
		button.tooltip_text=str(interest.label)+" · Viajar abre el combate al llegar"
		HUD.button_style(button,Color("ef4968"),str(snapshot.get("selected_interest",""))==str(interest.id),display)
		var icon := TextureRect.new(); icon.position=Vector2(7,7); icon.size=Vector2(34,34)
		icon.texture=IconRegistry.load_nexus_icon("node_danger","map")
		icon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE; icon.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.mouse_filter=MOUSE_FILTER_IGNORE; icon.modulate=Color("ef4968")
		button.add_child(icon)
		interest_leaders.append({"from":point-map_bounds.position,"to":chosen.get_center()-map_bounds.position})

func _screen(point: Variant) -> Vector2:
	var p: Vector2 = point if point is Vector2 else Vector2(float(point[0]),float(point[1]))
	return atlas.global_to_screen(p/100.0)


func _draw_layers() -> void:
	for leader: Dictionary in interest_leaders:
		layers.draw_line(leader.from,leader.to,Color("ef496875"),1,true)
		layers.draw_circle(leader.from,2.5,Color("ef4968"))
	# Infrastructure is subordinate and disappears when destination actions open.
	if metro_visible():
		for line: Dictionary in snapshot.metro:
			var p := PackedVector2Array()
			for point: Array in line.global_points: p.append(_screen(point))
			layers.draw_polyline(p,Color("03070cb8"),3.6,true)
			var offset := 0.0
			for i: int in range(1,p.size()):
				var segment := p[i-1].distance_to(p[i])
				if segment < .001: continue
				var distance := 0.0
				while distance < segment:
					var cycle := fposmod(offset+distance,10.0)
					var step := minf((6.0-cycle) if cycle < 6.0 else (10.0-cycle),segment-distance)
					step = maxf(step,.001)
					if cycle < 6.0:
						layers.draw_line(p[i-1].lerp(p[i],distance/segment),p[i-1].lerp(p[i],minf(distance+step,segment)/segment),Color(Color(str(line.color)),.6),1.6,true)
					distance += step
				offset += segment
			for station: Dictionary in line.global_stations:
				var pos := _screen([station.x,station.y])
				layers.draw_circle(pos,5,Color("080e13"))
				layers.draw_arc(pos,4,0,TAU,16,Color(str(line.color)),1,true)
				layers.draw_circle(pos,1,ink)
	var route: Dictionary = snapshot.get("route",{})
	var route_points := PackedVector2Array()
	for point: Variant in route.get("global_points",[]): route_points.append(_screen(point))
	if route_points.size()>1:
		layers.draw_polyline(route_points,Color("031016"),5,true)
		layers.draw_polyline(route_points,primary,2,true)
		var destination := route_points[-1]
		layers.draw_circle(destination,9,Color("030a10"))
		layers.draw_polyline(PackedVector2Array([destination+Vector2(0,-10),destination+Vector2(10,0),destination+Vector2(0,10),destination+Vector2(-10,0),destination+Vector2(0,-10)]),primary,2,true)
		if not reduced: layers.draw_circle(route_head(route_points,elapsed*56.0),3,ink)
	var current: Vector2 = atlas.global_to_screen(snapshot.current_anchor)
	layers.draw_arc(current,11,0,TAU,32,primary,2,true)
	layers.draw_line(current-Vector2(16,0),current+Vector2(16,0),primary,1,true)
	layers.draw_line(current-Vector2(0,16),current+Vector2(0,16),primary,1,true)
	if snapshot.has("mission_anchor"):
		var pos: Vector2 = atlas.global_to_screen(snapshot.mission_anchor)
		var diamond := PackedVector2Array([pos+Vector2(0,-16),pos+Vector2(16,0),pos+Vector2(0,16),pos+Vector2(-16,0),pos+Vector2(0,-16)])
		layers.draw_polyline(diamond,Color("f4c36a"),2,true)


static func route_head(path: PackedVector2Array, distance: float) -> Vector2:
	if path.is_empty(): return Vector2.ZERO
	var total := 0.0
	for i: int in range(1,path.size()): total += path[i-1].distance_to(path[i])
	if total <= .001: return path[0]
	var remaining := fposmod(distance,total)
	for i: int in range(1,path.size()):
		var segment := path[i-1].distance_to(path[i])
		if segment > .001 and remaining <= segment: return path[i-1].lerp(path[i],remaining/segment)
		remaining -= segment
	return path[-1]


func metro_visible() -> bool:
	return str(snapshot.get("selected","")).is_empty()
