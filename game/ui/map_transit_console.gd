extends Control

signal finished

const Atlas = preload("res://ui/map_atlas_view.gd")
const HUD = preload("res://ui/journey_presentation.gd")
const JourneyScene = preload("res://ui/journey_scene.gd")
var snapshot: Dictionary = {}
var palette: Dictionary = {}
var canvas: Control
var scene_frame: Control
var atlas: Control
var overlay: Control
var phase_label: Label
var detail_label: Label
var progress_label: Label
var phase := -1
var elapsed := 0.0
var duration := 12.4
var reduced := false
var completed := false
var lengths: Array[float] = [0.0]
var points: Array = []
var total_length := 0.0
var primary := Color("20d5eb")
var ink := Color("d8dfe2")
var muted := Color("829097")
var mono: Font
var display: Font
var scenery: Control
var skip: Button

func setup(data: Dictionary, colors: Dictionary) -> void:
	snapshot = data.duplicate(true)
	palette = colors
	primary = colors.get("primary",primary)
	reduced = bool(colors.get("reduced_motion",false))
	duration = .4 if reduced else 14.4 if snapshot.mode=="metro" else 12.4
	points = snapshot.get("route",{}).get("global_points",[])
	lengths = [0.0]
	total_length = 0
	for i in range(1,points.size()):
		total_length += Vector2(points[i]).distance_to(Vector2(points[i-1]))
		lengths.append(total_length)
	var fonts := HUD.fonts()
	mono = fonts.mono
	display = fonts.display

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	canvas = Control.new()
	canvas.size = Vector2(720,1280)
	canvas.mouse_filter = MOUSE_FILTER_IGNORE
	canvas.texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	canvas.draw.connect(_draw_chrome)
	add_child(canvas)
	resized.connect(_resize)
	_label("EN TRÁNSITO",Rect2(30,23,466,54),39,ink,true)
	_label(str(snapshot.get("mode_label",snapshot.mode)).to_upper(),Rect2(506,36,180,33),17,primary,true)
	_label("ORIGEN",Rect2(40,94,277,20),11,muted)
	_label("DESTINO",Rect2(396,94,278,20),11,muted)
	_label(str(snapshot.origin_label).to_upper(),Rect2(40,114,277,53),20,primary,true)
	_label(str(snapshot.destination_label).to_upper(),Rect2(396,114,278,53),20,ink,true)
	scenery = JourneyScene.new()
	scenery.position = Vector2(24,178)
	scenery.size = Vector2(672,448)
	scenery.setup(snapshot,reduced,palette)
	canvas.add_child(scenery)
	scene_frame = scenery
	var captions := Control.new()
	captions.size = Vector2(720,1280)
	captions.mouse_filter = MOUSE_FILTER_IGNORE
	captions.draw.connect(func() -> void:
		captions.draw_rect(Rect2(32,186,305,39),Color("02080edc"))
		captions.draw_rect(Rect2(32,570,656,52),Color("02080eb0"))
	)
	canvas.add_child(captions)
	phase_label = _label("",Rect2(40,190,282,31),18,primary,true)
	detail_label = _label("",Rect2(40,576,635,44),14,ink)
	for i in range(5):
		_label(["SALIDA","ACCESO","TRAYECTO","APROX.","LLEGADA"][i],Rect2(44+i*128,694,120,24),12,muted,true)
	_label("RUTA EN EL MAPA",Rect2(40,772,275,28),18,primary,true)
	atlas = Atlas.new()
	atlas.position = Vector2(40,814)
	atlas.size = Vector2(288,270)
	canvas.add_child(atlas)
	atlas.configure(snapshot.texture)
	atlas.modulate = Color(.75,.85,.9)
	_label("DETALLES DEL VIAJE",Rect2(372,772,307,28),18,primary,true)
	_label("TIEMPO DE VIAJE",Rect2(372,821,297,22),12,muted)
	_label(HUD.duration_text(int(snapshot.minutes)),Rect2(372,845,297,42),30,ink,true)
	_label("TARIFA" if snapshot.mode!="vehicle" else "COCHE PROPIO",Rect2(372,906,297,22),12,muted)
	_label("%d Credits" % int(snapshot.fare) if snapshot.mode!="vehicle" else "Sin tarifa",Rect2(372,930,297,40),25,ink,true)
	_label("RECORRIDO",Rect2(372,991,297,22),12,muted)
	progress_label = _label("0 %",Rect2(372,1015,297,41),29,primary,true)
	_label("PROGRESO DEL TRAYECTO",Rect2(40,1112,450,22),13,muted)
	overlay = Control.new()
	overlay.size = Vector2(720,1280)
	overlay.mouse_filter = MOUSE_FILTER_IGNORE
	overlay.clip_contents = true
	overlay.draw.connect(_draw_motion)
	canvas.add_child(overlay)
	skip = Button.new()
	skip.text = "OMITIR Y VER LLEGADA  →"
	skip.position = Vector2(24,1204)
	skip.size = Vector2(672,52)
	HUD.button_style(skip,primary,false,display,21)
	skip.pressed.connect(_finish)
	canvas.add_child(skip)
	_resize()
	_update_phase(4 if reduced else 0)
	if reduced: progress_label.text = "100 %"
	scenery.advance(12.4 if reduced else 0,phase,0)

func _label(text: String, rect: Rect2, pixels: int, color: Color, heading := false) -> Label:
	var label := Label.new()
	label.text = text
	label.position = rect.position
	label.size = rect.size
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.clip_text = true
	label.add_theme_font_override("font",display if heading else mono)
	label.add_theme_font_size_override("font_size",pixels)
	label.add_theme_color_override("font_color",color)
	label.mouse_filter = MOUSE_FILTER_IGNORE
	canvas.add_child(label)
	return label

func _resize() -> void:
	var factor := minf(size.x/720.0,size.y/1280.0)
	canvas.scale = Vector2.ONE*factor
	canvas.position = (size-Vector2(720,1280)*factor)*.5

static func phase_for(progress: float) -> int:
	if progress<1.7/12.4: return 0
	if progress<3.5/12.4: return 1
	if progress<9.0/12.4: return 2
	if progress<10.6/12.4: return 3
	return 4

func route_progress() -> float:
	return 1.0 if reduced else smoothstep(.18,.855,clampf(elapsed/duration,0,1))

func _process(delta: float) -> void:
	if completed: return
	elapsed += delta
	var progress := clampf(elapsed/duration,0,1)
	_update_phase(4 if reduced else phase_for(progress))
	scenery.advance(progress*12.4,phase,delta*12.4/duration)
	progress_label.text = "%d %%" % int(route_progress()*100)
	canvas.queue_redraw()
	overlay.queue_redraw()
	if elapsed>=duration: _finish()

func _update_phase(next: int) -> void:
	if phase==next: return
	phase = next
	var mode := str(snapshot.mode)
	var departure := {"walk":"Salida a pie","metro":"En el andén","taxi":"Taxi en el punto de recogida","vehicle":"Vehículo preparado","underground":"Acceso a los pasajes"}
	var access := {"walk":"Entrando en el barrio","metro":"Embarque","taxi":"A bordo","vehicle":"Incorporación","underground":"Bajo la ciudad"}
	var moving := {"walk":"Recorriendo las calles","metro":"Tren en circulación","taxi":"En carretera","vehicle":"Conducción","underground":"Paso de servicio"}
	phase_label.text = str(departure.get(mode,"Salida")) if phase==0 else str(access.get(mode,"Acceso")) if phase==1 else str(moving.get(mode,"En tránsito")) if phase==2 else "Aproximación" if phase==3 else "Has llegado"
	var lines: Array = snapshot.get("route",{}).get("rail_lines",[])
	detail_label.text = str(snapshot.origin_label) if phase==0 else ("Líneas "+", ".join(lines)+" · Accesos a pie incluidos" if mode=="metro" else "Destino: "+str(snapshot.destination_label)) if phase in [1,2] else str(snapshot.destination_label)

func _draw_chrome() -> void:
	canvas.draw_rect(Rect2(0,0,720,1280),Color("010508"))
	HUD.plate(canvas,Rect2(12,12,696,1256),Color("b4bec0"))
	HUD.plate(canvas,Rect2(24,84,308,81),primary)
	HUD.plate(canvas,Rect2(380,84,316,81),primary)
	canvas.draw_polyline(PackedVector2Array([Vector2(344,115),Vector2(355,126),Vector2(344,137)]),primary,3,true)
	canvas.draw_polyline(PackedVector2Array([Vector2(356,115),Vector2(367,126),Vector2(356,137)]),Color(primary,.45),3,true)
	HUD.plate(canvas,Rect2(23,177,674,450),primary)
	HUD.plate(canvas,Rect2(24,644,672,96),primary)
	HUD.plate(canvas,Rect2(24,756,320,340),primary)
	HUD.plate(canvas,Rect2(356,756,340,340),primary)
	HUD.plate(canvas,Rect2(24,1104,672,73),primary)
	canvas.draw_line(Vector2(374,896),Vector2(677,896),Color("26383f"),1,true)
	canvas.draw_line(Vector2(374,981),Vector2(677,981),Color("26383f"),1,true)

func _draw_motion() -> void:
	var progress := route_progress()
	for i in range(5):
		var center := Vector2(103+i*128,674)
		var color := primary if i<=phase else Color("4b5a65")
		if i<4: overlay.draw_line(center+Vector2(11,0),center+Vector2(117,0),Color(primary,.6) if i<phase else Color("283942"),1.5,true)
		overlay.draw_circle(center,9,Color("071016"))
		overlay.draw_arc(center,9,0,TAU,24,color,2,true)
		if i<phase:
			overlay.draw_polyline(PackedVector2Array([center+Vector2(-4,0),center+Vector2(-1,3),center+Vector2(5,-4)]),color,1.5,true)
		elif i==phase: overlay.draw_circle(center,3,color)
	overlay.draw_rect(Rect2(40,1150,632,4),Color("233941"))
	overlay.draw_rect(Rect2(40,1150,632*progress,4),primary)
	var projected := PackedVector2Array()
	for p: Vector2 in points: projected.append(atlas.position+atlas.global_to_screen(p/100.0))
	if projected.size()>1:
		overlay.draw_polyline(projected,Color(primary,.25),2,true)
		var distance := total_length*progress
		var traversed := PackedVector2Array([projected[0]])
		var head: Vector2 = projected[0]
		for i in range(1,projected.size()):
			if distance>=lengths[i]:
				traversed.append(projected[i])
				head = projected[i]
			else:
				head = projected[i-1].lerp(projected[i],(distance-lengths[i-1])/maxf(lengths[i]-lengths[i-1],.001))
				traversed.append(head)
				break
		if traversed.size()>1: overlay.draw_polyline(traversed,primary,2,true)
		overlay.draw_circle(head,5,Color("031016"))
		overlay.draw_arc(head,5,0,TAU,24,ink,2,true)
		for end: Vector2 in [projected[0],projected[-1]]: overlay.draw_arc(end,3,0,TAU,20,primary,1,true)

func _finish() -> void:
	if completed: return
	completed = true
	finished.emit()
