extends Control

const VisualAssetRegistry = preload("res://ui/visual_asset_registry.gd")
const MapProjection = preload("res://ui/map_projection.gd")

## Measured 720x1280 console composition; data and navigation remain in shell.
signal navigate(destination: StringName)

const ART := "res://assets/characters/nexus_v2/"
var snapshot: Dictionary = {}
var palette: Dictionary = {}
var canvas: Control
var primary := Color("20d5eb")
var ink := Color("d8dfe2")
var muted := Color("829097")
var danger := Color("ed426a")
var mono: Font
var display: Font
var elapsed := 0.0
var active_id := ""
var hot_id := ""
var focus_id := ""
var pending := false
var reduced := false
var activation_time := 0.0
var activation_duration := 0.8
var feedback: Control
var plates: Dictionary = {
	"character": Rect2(30, 85, 368, 148),
	"map": Rect2(30, 252, 400, 452),
	"missions": Rect2(442, 252, 244, 452),
	"internet": Rect2(30, 720, 346, 302),
	"recruitment": Rect2(388, 720, 298, 302),
	"nia": Rect2(30, 1038, 656, 140),
}
var targets: Dictionary = {}
var map_points: Array[Vector2] = []
var map_overlay: Control
var current_sector_point := Vector2.ZERO
var map_image_rect := Rect2()


func setup(data: Dictionary, theme_palette: Dictionary) -> void:
	snapshot = data
	palette = theme_palette
	primary = palette.get("primary", primary)
	reduced = bool(palette.get("reduced_motion", false))
	# Distance-field text stays crisp when the design canvas scales to 540 px.
	var scalable_mono := NexusTheme.font_mono().duplicate() as FontFile
	scalable_mono.multichannel_signed_distance_field = true
	mono = scalable_mono
	var bold := FontVariation.new()
	bold.base_font = NexusTheme.font_display()
	bold.variation_embolden = 1.6
	bold.variation_opentype = {"wght": 700.0}
	display = bold


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	canvas = Control.new()
	canvas.size = Vector2(720, 1280)
	canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(canvas)
	canvas.draw.connect(_draw_console)
	resized.connect(_resize_canvas)
	_build_content()
	feedback = Control.new()
	feedback.size = Vector2(720,1280)
	feedback.mouse_filter = Control.MOUSE_FILTER_IGNORE
	feedback.draw.connect(_draw_activation)
	canvas.add_child(feedback)
	_resize_canvas()
	var return_id := str(snapshot.get("return_focus", ""))
	if targets.has(return_id): targets[return_id].grab_focus()
	modulate.a = 0.0
	create_tween().tween_property(self,"modulate:a",1.0,0.18 if reduced else 0.22)


func _resize_canvas() -> void:
	if canvas == null: return
	var factor := minf(size.x / 720.0, size.y / 1280.0)
	canvas.scale = Vector2.ONE * factor
	canvas.position = (size - Vector2(720, 1280) * factor) * 0.5
	canvas.queue_redraw()


func _process(delta: float) -> void:
	if not reduced: elapsed += delta
	if pending: activation_time += delta
	if canvas != null: canvas.queue_redraw()
	if feedback != null: feedback.queue_redraw()
	if map_overlay != null: map_overlay.queue_redraw()


func _draw_map_signals() -> void:
	# Survey grid, not invented roads or metro connections.
	for x in range(66, 417, 44):
		map_overlay.draw_line(Vector2(x,325),Vector2(x,654),Color(primary,0.055),0.6)
	for y in range(332, 655, 44):
		map_overlay.draw_line(Vector2(46,y),Vector2(412,y),Color(primary,0.055),0.6)
	# The master HUD has a compact instrument rail over the city viewport. These
	# are display-only survey controls; the whole CIUDAD plate remains the target.
	var rail := Rect2(48, 350, 38, 174)
	map_overlay.draw_rect(rail, Color("02070be6"))
	map_overlay.draw_rect(rail, Color(primary, 0.48), false, 0.8)
	for divider_y in [393.0, 436.0, 479.0]:
		map_overlay.draw_line(Vector2(52, divider_y), Vector2(82, divider_y), Color(primary, 0.22), 0.8)
	var reticle := Vector2(67, 372)
	map_overlay.draw_arc(reticle, 8, 0, TAU, 24, primary, 1.1, true)
	map_overlay.draw_circle(reticle, 2, primary)
	map_overlay.draw_line(reticle + Vector2(-13, 0), reticle + Vector2(-6, 0), primary, 1)
	map_overlay.draw_line(reticle + Vector2(6, 0), reticle + Vector2(13, 0), primary, 1)
	map_overlay.draw_line(reticle + Vector2(0, -13), reticle + Vector2(0, -6), primary, 1)
	map_overlay.draw_line(reticle + Vector2(0, 6), reticle + Vector2(0, 13), primary, 1)
	for layer in range(3):
		var yy := 411.0 + layer * 6.0
		map_overlay.draw_polyline(PackedVector2Array([Vector2(57, yy), Vector2(67, yy + 5), Vector2(77, yy), Vector2(67, yy - 5), Vector2(57, yy)]), Color(primary, 0.9 - layer * 0.2), 1, true)
	map_overlay.draw_polyline(PackedVector2Array([Vector2(57, 451), Vector2(77, 451), Vector2(70, 459), Vector2(70, 469), Vector2(64, 469), Vector2(64, 459), Vector2(57, 451)]), primary, 1.1, true)
	map_overlay.draw_line(Vector2(59, 499), Vector2(75, 499), ink, 1.4)
	map_overlay.draw_line(Vector2(67, 491), Vector2(67, 507), ink, 1.4)
	map_overlay.draw_line(Vector2(59, 516), Vector2(75, 516), ink, 1.4)
	for point: Vector2 in map_points:
		if point == current_sector_point:
			map_overlay.draw_arc(point,20,0,TAU,40,Color(primary,0.65),1.2,true)
			map_overlay.draw_line(point+Vector2(-26,0),point+Vector2(-15,0),primary,1)
			map_overlay.draw_line(point+Vector2(15,0),point+Vector2(26,0),primary,1)
		map_overlay.draw_circle(point,9,Color("020b10"))
		map_overlay.draw_arc(point,9,0,TAU,24,primary,1.2,true)
		map_overlay.draw_polyline(PackedVector2Array([point+Vector2(0,-4),point+Vector2(4,0),point+Vector2(0,4),point+Vector2(-4,0),point+Vector2(0,-4)]),ink,1,true)
		if not reduced:
			var phase := fmod(elapsed*0.3,1.0)
			map_overlay.draw_arc(point,10+phase*9,0,TAU,32,Color(primary,(1-phase)*0.22),1,true)


func _label(value: String, rect: Rect2, pixels: int, color: Color, heading := false) -> Label:
	var label := Label.new()
	label.text = value
	label.add_theme_font_override("font", display if heading else mono)
	label.add_theme_font_size_override("font_size", pixels)
	label.add_theme_color_override("font_color", color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.clip_text = true
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_WORD_ELLIPSIS
	label.add_theme_constant_override("line_spacing",2)
	var used_font := display if heading else mono
	label.max_lines_visible = maxi(1,int(rect.size.y/(used_font.get_height(pixels)+2)))
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.position = rect.position
	label.size = Vector2(rect.size.x, maxf(rect.size.y, pixels * 1.65))
	canvas.add_child(label)
	return label


func _image(texture: Texture2D, rect: Rect2, contain := false) -> TextureRect:
	if texture == null: return null
	var image := TextureRect.new()
	image.texture = texture
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED if contain else TextureRect.STRETCH_KEEP_ASPECT_COVERED
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	image.position = rect.position
	image.size = rect.size
	canvas.add_child(image)
	return image


func _art(name_value: String) -> Texture2D:
	var path := ART + name_value + ".png"
	return load(path) as Texture2D if ResourceLoader.exists(path) else null


static func fit_map_rect(source_size: Vector2, bounds: Rect2) -> Rect2:
	return MapProjection.fit_rect(source_size,bounds)


static func project_map_anchor(anchor: Vector2, fitted_rect: Rect2) -> Vector2:
	return MapProjection.project_anchor(anchor,fitted_rect)


func _build_content() -> void:
	_label(str(snapshot.get("clock", "")), Rect2(530, 21, 140, 20), 11, muted)
	_image(snapshot.get("portrait"), Rect2(39, 91, 145, 135))
	_label("NEXUS ID", Rect2(199, 98, 176, 19), 12, muted)
	_label(str(snapshot.get("alias", "AGENTE")), Rect2(199, 118, 188, 28), 22, primary, true)
	_label("CLASE", Rect2(199, 148, 160, 17), 10, muted)
	_label("OPERADOR URBANO", Rect2(199, 167, 184, 19), 12, ink)
	_label("NIVEL  %02d" % int(snapshot.get("level", 1)), Rect2(199, 190, 170, 19), 12, muted)
	_label("PERFIL", Rect2(322, 217, 62, 12), 8, primary)
	var values := [str(snapshot.get("credits", 0)), "%d/100" % int(snapshot.get("stability", 100)), str(int(snapshot.get("reputation", 0))), "%d%%" % int(snapshot.get("heat", 0))]
	for i in range(4):
		_label(["CRÉDITOS", "NEURAL", "REPUTACIÓN", "AMENAZA"][i], Rect2(478, 88+i*37, 94, 22), 11, ink)
		_label(values[i], Rect2(578, 88+i*37, 97, 22), 13, ink)
	_label("CIUDAD", Rect2(45, 264, 220, 25), 20, primary)
	_label(str(snapshot.get("location", "CIUDAD")), Rect2(46, 295, 358, 24), 12, ink)
	var map_texture: Texture2D = snapshot.get("map")
	var map_bounds := Rect2(42, 317, 376, 345)
	# North-up geography and pins share a single uniform, uncropped transform.
	var map_fit := map_bounds
	if map_texture != null:
		map_fit = fit_map_rect(map_texture.get_size(), map_bounds)
		var map_image := _image(map_texture, map_fit, true)
		map_image.name = "CityAtlasPreview"
		map_image.modulate = Color(0.8,1.15,1.25)
		var tactical_shader := Shader.new()
		tactical_shader.code = """shader_type canvas_item;
void fragment() {
    vec4 source = texture(TEXTURE, UV);
    float light = dot(source.rgb, vec3(0.2126, 0.7152, 0.0722));
    vec2 edge = min(UV, vec2(1.0)-UV);
    float boundary = smoothstep(0.0,0.06,min(edge.x,edge.y));
    float signal = smoothstep(0.012,0.30,light);
    COLOR = vec4(mix(vec3(0.025,0.10,0.14),vec3(0.18,0.48,0.57),signal), 0.72 * boundary * smoothstep(0.008,0.11,light));
}"""
		var tactical_material := ShaderMaterial.new()
		tactical_material.shader = tactical_shader
		map_image.material = tactical_material
	map_image_rect = map_fit
	map_overlay = Control.new()
	map_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	map_overlay.draw.connect(_draw_map_signals)
	canvas.add_child(map_overlay)
	for marker: Dictionary in snapshot.get("map_nodes", []):
		var anchor: Vector2 = marker.get("anchor", Vector2(0.5,0.5))
		var point := project_map_anchor(anchor, map_fit)
		map_points.append(point)
		if bool(marker.get("current", false)): current_sector_point = point
		var label_x := clampf(point.x-40,46,307)
		var sector_label := _label(str(marker.get("label", "")).trim_prefix("SECTOR "), Rect2(label_x,point.y+14,105,20), 11, ink)
		var caption := StyleBoxFlat.new()
		caption.bg_color = Color(0.005,0.025,0.035,0.85)
		sector_label.add_theme_stylebox_override("normal",caption)
	_label("● SECTOR ACTUAL    ◇ DISTRITO", Rect2(46, 660, 366, 20), 11, muted)
	_label("OPERACIONES", Rect2(457, 264, 215, 25), 20, primary)
	_label(str(snapshot.get("mission_status", "SIN SEGUIR")), Rect2(457, 301, 211, 16), 10, danger)
	_label(str(snapshot.get("mission_title", "INVESTIGACIONES DISPONIBLES")), Rect2(457, 326, 210, 55), 16, ink)
	_image(snapshot.get("mission_image"), Rect2(453, 382, 222, 108))
	_label("OBJETIVO", Rect2(457, 503, 200, 18), 11, muted)
	_label(str(snapshot.get("objective", "")), Rect2(457, 525, 214, 70), 12, ink)
	_label("UBICACIÓN", Rect2(457, 601, 200, 18), 11, muted)
	_label(str(snapshot.get("mission_location", "POR DESCUBRIR")), Rect2(457, 623, 210, 30), 12, ink)
	_label(str(snapshot.get("mission_footer", "")), Rect2(457, 664, 210, 35), 10, primary)
	_label("INTERNET", Rect2(44, 733, 265, 25), 19, primary)
	_label("‹   ›    ▪  cyber://index", Rect2(45, 768, 310, 20), 10, muted)
	_label("PORTADA", Rect2(49, 795, 72, 20), 10, Color.BLACK)
	_label("NOTICIAS    ARCHIVO", Rect2(141, 795, 204, 20), 10, ink)
	_image(snapshot.get("news_image"), Rect2(45, 825, 145, 97))
	var articles: Array = snapshot.get("articles", [])
	for i in range(mini(articles.size(), 3)):
		_label(str(articles[i]), Rect2(203, 825 + i * 55, 154, 51), 11, danger if i == 0 else ink)
	_label(str(snapshot.get("news_title", "SEÑALES DE LA CIUDAD")), Rect2(45, 928, 147, 78), 11, ink)
	_label("RECRUITMENT", Rect2(402, 733, 272, 25), 19, primary)
	var featured := str(snapshot.get("recruitment_character","crew_iris_vale"))
	_image(VisualAssetRegistry.load_art("recruitment_background",str(snapshot.get("recruitment_background",featured))),Rect2(401,776,271,172))
	var figure := VisualAssetRegistry.load_art("recruitment_figure",str(snapshot.get("recruitment_figure",featured)))
	if figure != null:
		var bust := AtlasTexture.new()
		bust.atlas=figure
		bust.region=Rect2(0,0,figure.get_width(),figure.get_height()*0.32)
		_image(bust,Rect2(520,784,152,164))
	_label(str(snapshot.get("recruitment_category","CORPORATIVO")),Rect2(411,793,156,28),11,muted)
	_label(str(snapshot.get("recruitment_name","IRIS VALE")),Rect2(411,830,143,64),20,ink,true)
	_label("★ ★ ★ ★ ★",Rect2(411,913,149,20),11,Color("eac158"))
	_label("DESTACADO  %02d/50" % int(snapshot.get("pity", 0)), Rect2(402, 953, 266, 21), 12, muted)
	_label("CIPHER  %d" % int(snapshot.get("cipher", 0)), Rect2(402, 992, 266, 21), 13, primary)
	_image(VisualAssetRegistry.load_art("nia", "neutral"), Rect2(46, 1047, 116, 119), true)
	_label("NIA", Rect2(39, 1049, 51, 26), 17, primary)
	_label("RECOMENDACIÓN", Rect2(176, 1052, 259, 18), 10, primary)
	_label(str(snapshot.get("advice_title", "RED ESTABLE")), Rect2(176, 1079, 254, 33), 13, ink)
	_label(str(snapshot.get("advice", "")), Rect2(176, 1119, 257, 49), 11, muted)
	for id: String in plates: _target(id, plates[id])
	_target("back", Rect2(78, 1200, 116, 55))
	_target("hub", Rect2(298, 1195, 127, 65))
	_target("notifications", Rect2(555, 1200, 83, 55))
	_target("settings", Rect2(655, 48, 32, 30))
	var order: Array = targets.keys()
	for i in range(order.size()):
		var target: Button = targets[order[i]]
		target.focus_next = target.get_path_to(targets[order[(i+1)%order.size()]])
		target.focus_previous = target.get_path_to(targets[order[posmod(i-1,order.size())]])


func _target(id: String, rect: Rect2) -> void:
	var button := Button.new()
	button.name = "Tap_" + id
	button.position = rect.position
	button.size = rect.size
	button.flat = true
	button.focus_mode = Control.FOCUS_ALL
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.tooltip_text = {"character":"Perfil", "map":"Ciudad", "missions":"Operaciones", "internet":"Internet", "recruitment":"Reclutamiento", "nia":"NIA", "back":"Regresar", "hub":"Nexus", "notifications":"Notificaciones", "settings":"Ajustes"}.get(id, id)
	for state in ["normal", "hover", "pressed", "focus"]: button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	button.mouse_entered.connect(func(): hot_id = id)
	button.mouse_exited.connect(func(): if hot_id == id: hot_id = "")
	button.focus_entered.connect(func(): focus_id = id)
	button.focus_exited.connect(func(): if focus_id == id: focus_id = "")
	button.pressed.connect(_activate.bind(id))
	canvas.add_child(button)
	targets[id] = button


func _activate(id: String) -> void:
	if pending or not targets.has(id): return
	pending = true
	activation_time = 0.0
	active_id = id
	activation_duration = 0.18 if reduced else (0.36 if snapshot.get("opened_modules", {}).has(id) else 0.8)
	if not plates.has(id): activation_duration = 0.18
	await get_tree().create_timer(activation_duration).timeout
	navigate.emit(StringName(id))
	# Settings/back may be a no-op; allow another activation if still present.
	if is_inside_tree():
		pending = false
		active_id = ""


func _draw_activation() -> void:
	if not pending or not plates.has(active_id): return
	var rect: Rect2 = plates[active_id]
	# Normalize the protocol for reconnects; reduced motion never expands.
	var protocol_time := activation_time * 0.8 / activation_duration
	var opacity := 0.55 * clampf((protocol_time-0.09)/0.15,0,1)
	for area: Rect2 in [Rect2(0,0,720,rect.position.y),Rect2(0,rect.end.y,720,1280-rect.end.y),Rect2(0,rect.position.y,rect.position.x,rect.size.y),Rect2(rect.end.x,rect.position.y,720-rect.end.x,rect.size.y)]:
		feedback.draw_rect(area,Color(0,0,0,opacity))
	var stage := "ENLACE"
	if protocol_time >= 0.24: stage = "ROUTING"
	if protocol_time >= 0.38: stage = "HANDSHAKE"
	if protocol_time >= 0.52: stage = "MOUNTING"
	if protocol_time >= 0.72: stage = "ONLINE"
	if reduced: stage = "ENLACE"
	var expansion := 0.0 if reduced else smoothstep(0.52,0.8,protocol_time)
	var outline := Rect2(rect.position.lerp(Vector2(20,80),expansion),rect.size.lerp(Vector2(680,1100),expansion))
	var x := outline.position.x
	var y := outline.position.y
	var r := outline.end.x
	var b := outline.end.y
	if expansion > 0.0:
		# Mount an opaque surface rather than drawing a hollow frame over content.
		var surface := PackedVector2Array([Vector2(x+12,y),Vector2(r-12,y),Vector2(r,y+12),Vector2(r,b-12),Vector2(r-12,b),Vector2(x+12,b),Vector2(x,b-12),Vector2(x,y+12)])
		feedback.draw_colored_polygon(surface,Color(0.008,0.022,0.028,expansion))
	feedback.draw_polyline(PackedVector2Array([Vector2(x+12,y),Vector2(r-12,y),Vector2(r,y+12),Vector2(r,b-12),Vector2(r-12,b),Vector2(x+12,b),Vector2(x,b-12),Vector2(x,y+12),Vector2(x+12,y)]),Color(primary,0.8),2,true)
	var progress_width := (rect.size.x-32)*clampf(protocol_time/0.8,0,1)
	feedback.draw_line(rect.position+Vector2(16,rect.size.y-25),rect.position+Vector2(16+progress_width,rect.size.y-25),primary,2)
	feedback.draw_rect(Rect2(rect.position+Vector2(10,rect.size.y-22),Vector2(rect.size.x-20,19)),Color.BLACK)
	feedback.draw_string(mono,rect.position+Vector2(16,rect.size.y-8),stage,HORIZONTAL_ALIGNMENT_LEFT,-1,10,primary)


func _frame(rect: Rect2, accent: Color, selected := false) -> void:
	var x := rect.position.x
	var y := rect.position.y
	var r := rect.end.x
	var b := rect.end.y
	var c := 12.0
	var points := PackedVector2Array([Vector2(x+c,y),Vector2(r-c,y),Vector2(r,y+c),Vector2(r,b-c),Vector2(r-c,b),Vector2(x+c,b),Vector2(x,b-c),Vector2(x,y+c)])
	canvas.draw_colored_polygon(points, Color("020608"))
	points.append(points[0])
	canvas.draw_polyline(points, accent if selected else Color("a6b1b3"), 1.5 if selected else 0.9, true)
	canvas.draw_line(Vector2(x+3,y+c),Vector2(x+3,y+48),Color(accent,0.9),2)
	canvas.draw_line(Vector2(x+3,y+c),Vector2(x+c,y+3),accent,2)
	for i in range(4):
		var px := r - 18 - i * 7
		canvas.draw_line(Vector2(px,y+1),Vector2(px+4,y+4),Color(accent,0.85),2)
	if selected:
		canvas.draw_line(Vector2(x+c,b-3),Vector2(r-c,b-3),accent,2)
	# Edge machining and asymmetric corner signals match the master HUD.
	canvas.draw_line(Vector2(x+c+4,y+2),Vector2(x+c+44,y+2),Color(ink,0.3),1)
	canvas.draw_line(Vector2(r-2,b-c-5),Vector2(r-2,b-c-34),Color(accent,0.65),2)
	var packet := fmod(elapsed * 31.0, maxf(rect.size.x-40,1))
	canvas.draw_line(Vector2(x+18+packet,b-1),Vector2(x+26+packet,b-1),Color(accent,0.7),1)


func _panel_field(rect: Rect2, accent: Color, grid_step := 34.0) -> void:
	var inner := Rect2(rect.position + Vector2(4, 4), rect.size - Vector2(8, 8))
	canvas.draw_rect(inner, Color("03090d"))
	var x := inner.position.x + grid_step
	while x < inner.end.x:
		canvas.draw_line(Vector2(x, inner.position.y), Vector2(x, inner.end.y), Color(accent, 0.035), 0.55)
		x += grid_step
	var y := inner.position.y + grid_step
	while y < inner.end.y:
		canvas.draw_line(Vector2(inner.position.x, y), Vector2(inner.end.x, y), Color(accent, 0.035), 0.55)
		y += grid_step
	if not reduced:
		var scan_y := inner.position.y + fmod(elapsed * 23.0 + rect.position.y * 0.17, maxf(inner.size.y, 1.0))
		canvas.draw_line(Vector2(inner.position.x + 7, scan_y), Vector2(inner.end.x - 7, scan_y), Color(accent, 0.075), 0.8)


func _bar(rect: Rect2, value: float, accent: Color, segments := 1) -> void:
	for i in range(segments):
		var w := (rect.size.x - (segments-1)*2)/segments
		var part := Rect2(rect.position + Vector2(i*(w+2),0),Vector2(w,rect.size.y))
		canvas.draw_rect(part, Color("192227"))
		var amount := clampf(value*segments-i,0,1)
		if amount > 0: canvas.draw_rect(Rect2(part.position, Vector2(w*amount,part.size.y)),accent)


func _draw_console() -> void:
	canvas.draw_rect(Rect2(0,0,720,1280),Color.BLACK)
	_frame(Rect2(12,12,690,1248),Color("b4bec0"))
	canvas.draw_rect(Rect2(17,17,680,1238),Color("010508"))
	for x in range(33, 698, 48):
		canvas.draw_line(Vector2(x, 18), Vector2(x, 1254), Color(primary, 0.018), 0.5)
	for y in range(34, 1255, 48):
		canvas.draw_line(Vector2(18, y), Vector2(696, y), Color(primary, 0.018), 0.5)
	_draw_wordmark()
	for id: String in plates:
		var accent: Color = danger if id in ["missions","recruitment"] else primary
		_frame(plates[id],accent,hot_id==id or focus_id==id or active_id==id)
		_panel_field(plates[id], accent)
	_frame(Rect2(442,62,244,171),primary)
	_panel_field(Rect2(442,62,244,171), primary, 28.0)
	# Narrow system-status rail mirrors the master composition without stealing
	# space from the four readable metrics.
	canvas.draw_line(Vector2(692, 82), Vector2(692, 229), Color(ink, 0.42), 0.8)
	for i in range(7):
		var rail_y := 91.0 + i * 19.0
		canvas.draw_line(Vector2(690, rail_y), Vector2(696, rail_y), Color(primary, 0.42 if i % 2 == 0 else 0.18), 1)
	for i in range(3): _bar(Rect2(578,151+i*37,91,3),float(snapshot.get(["stability","reputation","heat"][i],0))/100.0,[primary,Color("d6a241"),danger][i])
	for i in range(4):
		var center := Vector2(461,99+i*37)
		canvas.draw_line(Vector2(454,117+i*37),Vector2(675,117+i*37),Color("253139"),0.7)
		match i:
			0:
				canvas.draw_polyline(PackedVector2Array([center+Vector2(0,-7),center+Vector2(6,-3),center+Vector2(6,4),center+Vector2(0,8),center+Vector2(-6,4),center+Vector2(-6,-3),center+Vector2(0,-7),center+Vector2(0,8)]),ink,1.2,true)
			1:
				canvas.draw_colored_polygon(PackedVector2Array([center+Vector2(-2,-8),center+Vector2(5,-8),center+Vector2(1,-1),center+Vector2(6,-1),center+Vector2(-4,9),center+Vector2(-1,2),center+Vector2(-6,2)]),ink)
			2:
				canvas.draw_arc(center,7,0.3,2.8,16,ink,1.2,true)
				canvas.draw_arc(center,7,3.4,5.9,16,ink,1.2,true)
				canvas.draw_circle(center,2,ink)
			3:
				canvas.draw_polyline(PackedVector2Array([center+Vector2(0,-8),center+Vector2(8,6),center+Vector2(-8,6),center+Vector2(0,-8)]),danger,1.2,true)
				canvas.draw_line(center+Vector2(0,-3),center+Vector2(0,1),danger,1.5)
				canvas.draw_circle(center+Vector2(0,4),1,danger)
	for i in range(3):
		var yy := 55+i*6
		canvas.draw_line(Vector2(660,yy),Vector2(679,yy),ink,1)
		canvas.draw_rect(Rect2(664+i*4,yy-2,3,4),primary)
	if hot_id == "settings" or focus_id == "settings":
		canvas.draw_rect(Rect2(655,48,32,30),primary,false,1.5)
	_bar(Rect2(266,214,107,3), float(snapshot.get("xp_fraction",0)), primary)
	for yy in [146,187]: canvas.draw_line(Vector2(198,yy),Vector2(378,yy),Color("29373d"),0.7)
	canvas.draw_line(Vector2(251,66),Vector2(390,66),primary,2)
	for i in range(5): canvas.draw_line(Vector2(320+i*8,63),Vector2(326+i*8,69),primary,2)
	for yy in [293,496,594,658]: canvas.draw_line(Vector2(454,yy),Vector2(674,yy),Color("283238"),1)
	for rect: Rect2 in [Rect2(43,767,319,24),Rect2(402,805,84,141),Rect2(493,805,84,141),Rect2(584,805,84,141)]:
		canvas.draw_rect(rect,Color("27353c"),false,1)
	canvas.draw_rect(Rect2(43,795,83,23),primary)
	canvas.draw_line(Vector2(198,826),Vector2(198,1008),Color("24353e"),1)
	for yy in [879,934]: canvas.draw_line(Vector2(203,yy),Vector2(359,yy),Color("24353e"),0.7)
	for i in range(3):
		var rarity: Color = [Color("b58adf"),Color("d5a44d"),Color("6eabbc")][i]
		canvas.draw_rect(Rect2(402+i*91,805,84,141),Color(rarity,0.7),false,1)
		canvas.draw_line(Vector2(407+i*91,948),Vector2(479+i*91,948),rarity,2)
	_bar(Rect2(402,981,270,5),float(snapshot.get("pity",0))/50.0,danger,25)
	# Ambient graph reports activity without pretending to be a travel route.
	for region: Rect2 in [Rect2(46,685,366,12),Rect2(459,1062,209,77)]:
		var points := PackedVector2Array()
		for i in range(60):
			var v := sin(float(i)*0.21+elapsed*0.55)*sin(float(i)*0.67+elapsed*0.3)
			points.append(region.position+Vector2(float(i)/59*region.size.x,region.size.y*(0.5+v*0.32)))
		canvas.draw_polyline(points,Color(primary,0.7),1,true)
	for i in range(5): canvas.draw_line(Vector2(459,1054+i*20),Vector2(668,1054+i*20),Color("142127"),0.5)
	for xx in [170,445]: canvas.draw_line(Vector2(xx,1049),Vector2(xx,1169),Color("283941"),1)
	# Connected rail, with broad whole-control hit areas rather than extra buttons.
	canvas.draw_line(Vector2(17,1190),Vector2(296,1190),Color("49616b"),1)
	canvas.draw_line(Vector2(428,1190),Vector2(697,1190),Color("49616b"),1)
	canvas.draw_polyline(PackedVector2Array([Vector2(199,1239),Vector2(254,1239),Vector2(289,1208)]),Color(primary,0.7),2,true)
	canvas.draw_polyline(PackedVector2Array([Vector2(434,1208),Vector2(468,1239),Vector2(547,1239)]),Color(primary,0.7),2,true)
	_frame(Rect2(78,1200,116,55),primary,hot_id=="back" or focus_id=="back")
	_frame(Rect2(298,1195,127,65),primary,hot_id=="hub" or focus_id=="hub")
	_frame(Rect2(555,1200,83,55),primary,hot_id=="notifications" or focus_id=="notifications")
	canvas.draw_polyline(PackedVector2Array([Vector2(109,1212),Vector2(94,1227),Vector2(109,1242)]),ink,3,true)
	canvas.draw_line(Vector2(96,1227),Vector2(128,1227),ink,3)
	canvas.draw_polyline(PackedVector2Array([Vector2(346,1240),Vector2(346,1219),Vector2(361,1207),Vector2(378,1219),Vector2(378,1240),Vector2(346,1240)]),primary,4,true)
	canvas.draw_arc(Vector2(590,1220),10,PI,TAU,20,ink,2,true)
	canvas.draw_polyline(PackedVector2Array([Vector2(580,1220),Vector2(578,1234),Vector2(602,1234),Vector2(600,1220)]),ink,2,true)
	canvas.draw_circle(Vector2(590,1239),2,ink)
	var count := int(snapshot.get("unread",0))
	if count>0:
		canvas.draw_rect(Rect2(606,1199,25,22),danger)
		canvas.draw_string(mono,Vector2(609,1215),"%02d"%mini(count,99),HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color.BLACK)
	if active_id in plates:
		var r: Rect2 = plates[active_id]
		canvas.draw_line(r.position+Vector2(14,6),Vector2(r.end.x-14,r.position.y+6),primary,3)


func _draw_wordmark() -> void:
	var glyphs: Array = [
		[Vector2(0,0),Vector2(8,0),Vector2(34,27),Vector2(34,0),Vector2(42,0),Vector2(42,40),Vector2(34,40),Vector2(8,13),Vector2(8,40),Vector2(0,40)],
		[Vector2(0,0),Vector2(42,0),Vector2(42,8),Vector2(8,8),Vector2(8,16),Vector2(36,16),Vector2(36,24),Vector2(8,24),Vector2(8,32),Vector2(42,32),Vector2(42,40),Vector2(0,40)],
		[Vector2(0,0),Vector2(11,0),Vector2(21,13),Vector2(31,0),Vector2(42,0),Vector2(26,20),Vector2(42,40),Vector2(31,40),Vector2(21,27),Vector2(11,40),Vector2(0,40),Vector2(16,20)],
		[Vector2(0,0),Vector2(8,0),Vector2(8,30),Vector2(10,32),Vector2(32,32),Vector2(34,30),Vector2(34,0),Vector2(42,0),Vector2(42,34),Vector2(36,40),Vector2(6,40),Vector2(0,34)],
		[Vector2(6,0),Vector2(36,0),Vector2(42,6),Vector2(42,10),Vector2(34,10),Vector2(32,8),Vector2(10,8),Vector2(8,10),Vector2(8,16),Vector2(36,16),Vector2(42,22),Vector2(42,34),Vector2(36,40),Vector2(6,40),Vector2(0,34),Vector2(0,30),Vector2(8,30),Vector2(10,32),Vector2(32,32),Vector2(34,30),Vector2(34,24),Vector2(6,24),Vector2(0,18),Vector2(0,6)]
	]
	for i in range(glyphs.size()):
		var polygon := PackedVector2Array()
		for point: Vector2 in glyphs[i]: polygon.append(point+Vector2(30+i*49,31))
		canvas.draw_colored_polygon(polygon,Color("f0f3f3"))
