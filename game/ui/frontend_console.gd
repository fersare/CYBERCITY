extends "res://ui/nexus_console.gd"

const FrontendEnvironment = preload("res://ui/frontend_environment.gd")
signal action_requested(action: String, params: Dictionary)
signal sound_requested(sound: StringName)

var view := "menu"
var settings_tab := "audio"
var surfaces: Dictionary = {}
var surface_layer: Control
var atmosphere: Control
var background: TextureRect
var background_incoming: TextureRect
var hero: TextureRect
var hero_ground: Control
var hero_contacts: Array[Vector2] = []
var clock_label: Label
var period_label: Label
var message_label: Label
var message := ""
var modal: Control
var modal_kind := ""
var modal_focus: Control
var modal_elapsed := 0.0
var clock_accumulator := 0.0
var lighting_tween: Tween
var name_input: LineEdit
var load_scroll: ScrollContainer
var sliders: Dictionary = {}
var _environment_override: Dictionary = {}
var focus_order: Array[Control] = []
var touch_target := ""
var touch_start := Vector2.ZERO
var touch_index := -1
var modal_buttons: Dictionary = {}
var sky_material: ShaderMaterial


func _ready() -> void:
	super._ready()
	if view != "menu" or reduced: return
	# Illustrated depth, not screen shake. Typography remains at fixed coordinates.
	if background != null:
		background.scale = Vector2.ONE*1.008
		background.position = Vector2(-2.88,-5.12)
		var approach := create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		approach.tween_property(background,"scale",Vector2.ONE,0.8)
		approach.tween_property(background,"position",Vector2.ZERO,0.8)
	if hero != null:
		hero.modulate.a = 0
		hero_ground.modulate.a = 0
		var entrance := create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		entrance.tween_property(hero,"modulate:a",1.0,0.65)
		entrance.tween_property(hero_ground,"modulate:a",1.0,0.65)


func _build_content() -> void:
	view = str(snapshot.get("view", "menu"))
	settings_tab = str(snapshot.get("settings_tab", "audio"))
	plates.clear()
	var environment: Dictionary = snapshot.get("environment", FrontendEnvironment.current())
	_environment_override = snapshot.get("environment", {})
	background = _image(VisualAssetRegistry.load_art("frontend", "city_" + str(environment.period)), Rect2(0,0,720,1280))
	background_incoming = TextureRect.new()
	background_incoming.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background_incoming.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	background_incoming.size = Vector2(720,1280)
	background_incoming.mouse_filter = Control.MOUSE_FILTER_IGNORE
	background_incoming.modulate.a = 0.0
	canvas.add_child(background_incoming)
	var shade := ColorRect.new()
	shade.size = Vector2(720,1280)
	shade.color = Color(0.006,0.012,0.025,0.12 if view == "menu" else 0.36)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.add_child(shade)
	var sky_shade := ColorRect.new()
	sky_shade.size = Vector2(720,1280)
	sky_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sky_material = ShaderMaterial.new()
	sky_material.shader = preload("res://ui/frontend_sky_shade.gdshader")
	sky_material.set_shader_parameter("strength",0.44 if environment.period == "day" else 0.24)
	sky_shade.material = sky_material
	canvas.add_child(sky_shade)
	atmosphere = Control.new()
	atmosphere.size = Vector2(720,1280)
	atmosphere.mouse_filter = Control.MOUSE_FILTER_IGNORE
	atmosphere.draw.connect(_draw_atmosphere)
	canvas.add_child(atmosphere)
	var clock_plate := Control.new()
	clock_plate.size = Vector2(720,1280)
	clock_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clock_plate.draw.connect(func(): _plate_on(clock_plate,Rect2(556,16,139,80),Color("899aa7")))
	canvas.add_child(clock_plate)
	if view in ["menu", "theme_calibration"]:
		var design := PlayerAppearanceCatalog.definition(str(snapshot.get("hero_appearance","")),str(snapshot.get("hero_gender","masculine")))
		# Both soles belong to the terrace, not the skyline or sloping parapet.
		hero_contacts.assign(design.contacts)
		hero_ground = Control.new()
		hero_ground.name = "HeroGround"
		hero_ground.size = Vector2(720,1280)
		hero_ground.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hero_ground.draw.connect(_draw_hero_ground)
		canvas.add_child(hero_ground)
		hero = _image(PlayerAppearanceCatalog.body(str(snapshot.get("hero_appearance","")),str(snapshot.get("hero_gender","masculine"))),design.box,true)
	var logo := AtlasTexture.new()
	logo.atlas = VisualAssetRegistry.load_art("frontend","logo")
	# Transparent padding only: keep the individual source PNG unmodified.
	logo.region = Rect2(44,104,1894,575)
	var wordmark := _image(logo,Rect2(28,38,644,172) if view == "menu" else Rect2(29,42,418,127),true)
	wordmark.name = "GameLogo"
	surface_layer = Control.new()
	surface_layer.size = Vector2(720,1280)
	surface_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	surface_layer.draw.connect(_draw_surfaces)
	canvas.add_child(surface_layer)
	period_label = _label(_period_name(str(environment.period)),Rect2(566,27,125,23),13,ink)
	period_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	clock_label = _label(str(environment.clock),Rect2(584,55,106,32),23,primary)
	clock_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	match view:
		"menu": _build_menu()
		"load_game": _build_load()
		"creator": _build_creator()
		"theme_calibration": _build_themes()
		"settings": _build_settings()
		"store": _build_store()
	message_label = _label(message,Rect2(36,834,410,54) if view == "menu" else Rect2(36,1105,648,39),14,danger)
	for i in range(focus_order.size()):
		var target: Control = focus_order[i]
		target.focus_next = target.get_path_to(focus_order[(i+1)%focus_order.size()])
		target.focus_previous = target.get_path_to(focus_order[posmod(i-1,focus_order.size())])


func _t(es: String, en: String) -> String:
	return en if snapshot.get("language", "es") == "en" else es


func _period_name(id: String) -> String:
	return {"dawn":_t("AMANECER","DAWN"),"day":_t("DÍA","DAY"),"sunset":_t("ATARDECER","SUNSET"),"night":_t("NOCHE","NIGHT")}.get(id, "")


func _heading(title: String, subtitle := "") -> void:
	_label(title,Rect2(36,222,650,70),43,ink,true)
	if not subtitle.is_empty(): _label(subtitle,Rect2(39,298,635,52),15,ink)


func _button(id: String, title: String, rect: Rect2, selected := false, pixels := 18) -> void:
	surfaces[id] = {"rect":rect,"selected":selected}
	_target(id,rect)
	targets[id].tooltip_text = title
	var label := _label(title,Rect2(rect.position+Vector2(21,6),rect.size-Vector2(50,10)),pixels,primary if selected else ink,true)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER


func _target(id: String, rect: Rect2) -> void:
	super._target(id,rect)
	focus_order.append(targets[id])


func _build_menu() -> void:
	var name_value := str(snapshot.get("alias", ""))
	_label(name_value.to_upper(),Rect2(37,905,411,29),18,ink,true)
	_button("continue",_t("CONTINUAR","CONTINUE") if not name_value.is_empty() else _t("JUGAR","PLAY"),Rect2(27,970,422,66),true,28)
	_button("new",_t("NUEVA PARTIDA","NEW GAME"),Rect2(27,1050,204,57),false,16)
	_button("load",_t("PARTIDAS","SAVED GAMES"),Rect2(243,1050,206,57),false,16)
	_button("settings",_t("AJUSTES","SETTINGS"),Rect2(27,1121,204,56),false,16)
	_button("store",_t("TIENDA","STORE"),Rect2(243,1121,206,56),false,16)
	_button("exit",_t("SALIR","QUIT"),Rect2(27,1191,150,48),false,14)
	message_label = null


func _build_load() -> void:
	_heading(_t("PARTIDAS","SAVED GAMES"))
	load_scroll = ScrollContainer.new()
	load_scroll.position = Vector2(27,399)
	load_scroll.size = Vector2(666,680)
	load_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	load_scroll.follow_focus = true
	canvas.add_child(load_scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation",16)
	load_scroll.add_child(list)
	var lives: Array = snapshot.get("lives", [])
	if lives.is_empty():
		_label(_t("AÚN NO HAY PARTIDAS","NO SAVED GAMES YET"),Rect2(60,480,590,55),27,ink,true)
		_label(_t("Crea una identidad y empieza tu historia en la ciudad.","Create an identity and begin your story in the city."),Rect2(60,551,590,92),18,muted)
	for entry: Dictionary in lives:
		var card := Control.new()
		card.custom_minimum_size = Vector2(640,202)
		list.add_child(card)
		var id := "life:" + str(entry.id)
		card.draw.connect(func():
			_plate_on(card,Rect2(0,0,640,202),primary if entry.get("current",false) else Color("8a9aa8"),hot_id == id or focus_id == id or entry.get("current",false))
			if not entry.get("ok",false):
				card.draw_polyline(PackedVector2Array([Vector2(46,117),Vector2(77,61),Vector2(108,117),Vector2(46,117)]),muted,2,true)
				card.draw_line(Vector2(77,83),Vector2(77,99),muted,3,true)
				card.draw_circle(Vector2(77,107),2,muted)
		)
		if entry.get("portrait") != null: _image_in(entry.portrait,Rect2(12,12,135,178),card)
		if entry.get("location_art") != null:
			var art := _image_in(entry.location_art,Rect2(415,12,211,178),card)
			art.modulate = Color(0.65,0.72,0.8,1)
		_label_in(str(entry.get("name",_t("NO DISPONIBLE","UNAVAILABLE"))),Rect2(161,17,245,51),24,ink,card,true)
		if entry.get("ok",false):
			_label_in(_t("NIVEL %d","LEVEL %d") % int(entry.get("level",1)),Rect2(161,76,247,29),17,primary,card)
			_label_in(str(entry.get("location","")),Rect2(161,112,247,51),14,ink,card)
			_label_in(str(entry.get("clock", "")),Rect2(161,166,247,26),12,muted,card)
		_target(id,Rect2(0,0,640,202))
		targets[id].reparent(card,false)
		targets[id].tooltip_text = str(entry.get("name",""))
		targets[id].disabled = not bool(entry.get("ok",false))
		if targets[id].disabled: _label_in(_t("No se puede abrir. Puedes crear otra partida.","Cannot open. You can create a new game."),Rect2(161,96,455,63),14,danger,card)
	_button("back",_t("VOLVER","BACK"),Rect2(27,1150,248,66))
	_button("new",_t("NUEVA PARTIDA","NEW GAME"),Rect2(289,1150,403,66),true)


func _build_creator() -> void:
	_heading(_t("TU IDENTIDAD","YOUR IDENTITY"))
	if bool(snapshot.get("full_body_preview",false)):
		surfaces["portrait"] = {"rect":Rect2(29,290,662,803),"selected":false}
		var body_view := _image(snapshot.get("body"),Rect2(39,299,642,708),true)
		if body_view != null: body_view.name = "SelectedAppearance"
		_label(str(snapshot.get("design_label","")),Rect2(52,1020,354,43),28,ink,true)
		_button("preview",_t("VER RETRATO","PORTRAIT"),Rect2(426,1020,246,47),false,14)
		_button("back",_t("VOLVER","BACK"),Rect2(27,1150,240,66))
		_button("create",_t("CREAR IDENTIDAD","CREATE IDENTITY"),Rect2(280,1150,412,66),true,20)
		return
	surfaces["portrait"] = {"rect":Rect2(29,290,662,440),"selected":false}
	var full_body := bool(snapshot.get("full_body_preview",false))
	if not full_body: _image(background.texture,Rect2(39,299,642,371))
	var presentation := _image(snapshot.get("body") if full_body else snapshot.get("portrait"),Rect2(39,299,642,371),true)
	if presentation != null:
		presentation.name = "SelectedAppearance"
		if not reduced:
			presentation.modulate.a = 0
			create_tween().tween_property(presentation,"modulate:a",1.0,0.22)
	_label(str(snapshot.get("design_label","")),Rect2(52,681,354,39),26,ink,true)
	_button("preview",_t("VER RETRATO","PORTRAIT") if full_body else _t("CUERPO COMPLETO","FULL BODY"),Rect2(426,678,246,42),false,14)
	_label(_t("PERSONAJE","CHARACTER"),Rect2(39,750,635,29),19,ink,true)
	_choices("gender",["masculine","feminine"],[_t("MASCULINOS","MASCULINE"),_t("FEMENINOS","FEMININE")],str(snapshot.get("gender","masculine")),Rect2(39,791,642,52))
	var designs: Array = snapshot.get("designs",[])
	for i in range(designs.size()):
		var row: Dictionary = designs[i]
		var rect := Rect2(39+i*164,858,150,145)
		var id := "design:"+str(row.id)
		surfaces[id] = {"rect":rect,"selected":str(snapshot.get("appearance_id","")) == str(row.id)}
		_image(row.get("portrait"),Rect2(rect.position+Vector2(5,5),Vector2(140,104)),true)
		_label(str(row.label),Rect2(rect.position+Vector2(9,113),Vector2(130,24)),16,ink)
		_target(id,rect)
		targets[id].tooltip_text = str(row.label)
	_label(_t("NOMBRE","NAME"),Rect2(39,1013,635,29),19,ink,true)
	name_input = LineEdit.new()
	name_input.position = Vector2(39,1050)
	name_input.size = Vector2(642,51)
	name_input.text = str(snapshot.get("name",""))
	name_input.placeholder_text = _t("Tu nombre","Your name")
	name_input.max_length = 24
	name_input.add_theme_font_override("font",mono)
	name_input.add_theme_font_size_override("font_size",22)
	for state in ["normal","focus"]:
		var style := StyleBoxFlat.new()
		style.bg_color = Color("041018ed")
		style.border_color = primary if state == "focus" else Color("8295a5")
		style.set_border_width_all(1)
		style.content_margin_left = 18
		name_input.add_theme_stylebox_override(state,style)
	name_input.add_theme_color_override("font_color",ink)
	name_input.add_theme_color_override("caret_color",primary)
	name_input.text_changed.connect(func(value: String): action_requested.emit("name",{"value":value}))
	name_input.text_submitted.connect(func(_value: String): _activate("create"))
	canvas.add_child(name_input)
	focus_order.append(name_input)
	_button("back",_t("VOLVER","BACK"),Rect2(27,1150,240,66))
	_button("create",_t("CREAR IDENTIDAD","CREATE IDENTITY"),Rect2(280,1150,412,66),true,20)


func _choices(prefix: String, ids: Array, labels: Array, selected: String, rect: Rect2) -> void:
	var width := (rect.size.x-(ids.size()-1)*10)/ids.size()
	for i in range(ids.size()): _button(prefix+":"+str(ids[i]),str(labels[i]),Rect2(rect.position+Vector2(i*(width+10),0),Vector2(width,rect.size.y)),str(ids[i]) == selected,16)


func _build_themes() -> void:
	_heading(_t("APARIENCIA","APPEARANCE"),_t("Elige el color de tu Nexus.","Choose your Nexus color."))
	var theme_ids := NexusTheme.ids()
	for i in range(theme_ids.size()):
		var id := str(theme_ids[i])
		var rect := Rect2(28,455+i*115,510,98)
		var selected := id == str(snapshot.get("theme_preview",NexusTheme.DEFAULT_ID))
		_button("theme:"+id,NexusTheme.label(id).replace(" // "," "),rect,selected,20)
		var colors := NexusTheme.palette(id)
		for j in range(4):
			var swatch := ColorRect.new()
			swatch.position = rect.position+Vector2(315+j*40,38)
			swatch.size = Vector2(28,28)
			swatch.color = colors[["primary","secondary","text_primary","line"][j]]
			swatch.mouse_filter = Control.MOUSE_FILTER_IGNORE
			canvas.add_child(swatch)
	_button("back",_t("VOLVER","BACK"),Rect2(27,1150,245,66))
	_button("apply",_t("APLICAR","APPLY"),Rect2(285,1150,406,66),true,23)


func _build_settings() -> void:
	_heading(_t("AJUSTES","SETTINGS"))
	_choices("tab",["audio","accessibility","system"],[_t("AUDIO","AUDIO"),_t("ACCESIBILIDAD","ACCESSIBILITY"),_t("SISTEMA","SYSTEM")],settings_tab,Rect2(29,396,662,58))
	surfaces["settings_panel"] = {"rect":Rect2(28,476,664,587),"selected":false}
	var values: Dictionary = snapshot.get("settings",{})
	if settings_tab == "audio":
		var keys := ["master_volume","music_volume","sfx_volume","ui_volume"]
		var labels := [_t("GENERAL","MASTER"),_t("MÚSICA","MUSIC"),_t("EFECTOS","EFFECTS"),_t("INTERFAZ","INTERFACE")]
		for i in range(keys.size()): _slider(str(keys[i]),str(labels[i]),float(values.get(keys[i],0.85)),Vector2(65,516+i*112))
	elif settings_tab == "accessibility":
		var keys := ["haptics_intensity","screen_shake","flash_intensity","glitch_intensity"]
		var labels := [_t("VIBRACIÓN","HAPTICS"),_t("MOVIMIENTO DE CÁMARA","SCREEN SHAKE"),_t("DESTELLOS","FLASHES"),_t("DISTORSIÓN VISUAL","GLITCH")]
		for i in range(keys.size()):
			_label(str(labels[i]),Rect2(55,501+i*104,610,27),16,ink,true)
			var levels := ["0","1","2","3"] if i == 0 else ["0","1","2"]
			var titles := [_t("NO","OFF"),_t("BAJA","LOW"),_t("MEDIA","MEDIUM"),_t("ALTA","HIGH")] if i == 0 else [_t("NO","OFF"),_t("BAJO","LOW"),_t("NORMAL","NORMAL")]
			_choices("setting:"+str(keys[i]),levels,titles,str(int(values.get(keys[i],1))),Rect2(55,539+i*104,610,44))
		_label(_t("MOVIMIENTO REDUCIDO","REDUCED MOTION"),Rect2(55,934,386,30),16,ink,true)
		_button("motion",_t("ACTIVADO","ON") if reduced else _t("DESACTIVADO","OFF"),Rect2(446,925,218,51),reduced,14)
	else:
		_label(_t("IDIOMA","LANGUAGE"),Rect2(55,511,610,29),18,ink,true)
		_choices("language",["es","en"],["ESPAÑOL","ENGLISH"],str(snapshot.get("language","es")),Rect2(55,556,610,60))
		_label(_t("TEMA DEL NEXUS","NEXUS THEME"),Rect2(55,660,610,29),18,ink,true)
		_button("appearance",NexusTheme.label(str(snapshot.get("theme",NexusTheme.DEFAULT_ID))).replace(" // "," "),Rect2(55,708,610,66),true,22)
		_label(_t("La ciudad del menú cambia con la hora local.\nNo modifica el tiempo de tu partida.","The menu city follows your local time.\nIt does not change your game clock."),Rect2(55,842,610,100),17,muted)
	_label(_t("Los cambios se guardan automáticamente.","Changes are saved automatically."),Rect2(55,1003,610,40),14,muted)
	_button("back",_t("VOLVER","BACK"),Rect2(28,1150,214,66))
	if snapshot.get("in_game",false):
		_button("save",_t("GUARDAR","SAVE"),Rect2(253,1150,203,66),false,17)
		_button("menu",_t("MENÚ","MAIN MENU"),Rect2(470,1150,220,66),false,17)


func _slider(id: String, title: String, value: float, origin: Vector2) -> void:
	_label(title,Rect2(origin,Vector2(460,33)),20,ink,true)
	var percent := _label("%d%%" % roundi(value*100),Rect2(origin+Vector2(495,35),Vector2(100,43)),25,ink,true)
	var slider := HSlider.new()
	slider.position = origin+Vector2(0,37)
	slider.size = Vector2(470,47)
	slider.min_value = 0
	slider.max_value = 1
	slider.step = 0.01
	slider.value = value
	slider.add_theme_stylebox_override("slider",StyleBoxEmpty.new())
	var fill := StyleBoxFlat.new()
	fill.bg_color = primary
	fill.content_margin_top = 4
	fill.content_margin_bottom = 4
	slider.add_theme_stylebox_override("grabber_area",fill)
	slider.add_theme_stylebox_override("grabber_area_highlight",fill)
	var gradient := Gradient.new()
	gradient.colors = PackedColorArray([primary,primary])
	var thumb := GradientTexture2D.new()
	thumb.gradient = gradient
	thumb.width = 14
	thumb.height = 28
	for state in ["grabber","grabber_highlight","grabber_disabled"]: slider.add_theme_icon_override(state,thumb)
	slider.draw.connect(func():
		for i in range(28): slider.draw_rect(Rect2(5+i*16.5,19,14,8),primary if i/28.0 <= slider.value else Color("415160"))
		if slider.has_focus(): slider.draw_rect(Rect2(0,4,470,39),ink,false,1.5)
	)
	slider.value_changed.connect(func(changed: float):
		percent.text = "%d%%" % roundi(changed*100)
		slider.queue_redraw()
		action_requested.emit("volume",{"key":id,"value":changed})
	)
	slider.tooltip_text = title
	canvas.add_child(slider)
	focus_order.append(slider)
	sliders[id] = slider


func _build_store() -> void:
	_heading(_t("TIENDA","STORE"))
	surfaces["store_panel"] = {"rect":Rect2(29,475,662,335),"selected":false}
	_label(_t("SIN PRODUCTOS DISPONIBLES","NO PRODUCTS AVAILABLE"),Rect2(60,526,594,98),30,ink,true)
	_label(_t("No hay compras disponibles en esta tienda.\nLos mercados de la ciudad están en Internet, dentro de tu partida.","This store has no purchases available.\nCity markets are in Internet, inside your game."),Rect2(60,664,594,112),18,muted)
	_button("back",_t("VOLVER","BACK"),Rect2(29,1150,260,66))


func _label_in(value: String, rect: Rect2, pixels: int, color: Color, parent: Control, heading := false) -> Label:
	var label := _label(value,rect,pixels,color,heading)
	label.reparent(parent,false)
	return label


func _image_in(texture: Texture2D, rect: Rect2, parent: Control) -> TextureRect:
	var image_value := _image(texture,rect)
	if image_value != null: image_value.reparent(parent,false)
	return image_value


func set_message(value: String, error := true) -> void:
	message = value
	if error and not value.is_empty(): sound_requested.emit(&"terminal_reject")
	if is_instance_valid(message_label):
		message_label.text = value
		message_label.add_theme_color_override("font_color",danger if error else primary)
		if view == "menu" and not value.is_empty():
			surfaces["notice"] = {"rect":Rect2(27,827,422,67),"selected":false}


func _activate(id: String) -> void:
	if not modal_kind.is_empty() or pending or not targets.has(id) or targets[id].disabled: return
	pending = true
	active_id = id
	sound_requested.emit(&"terminal_contact")
	await get_tree().create_timer(0.10 if reduced else 0.18).timeout
	if not is_inside_tree(): return
	action_requested.emit(id,{})
	pending = false
	active_id = ""


func handle_back() -> void:
	if modal_kind == "confirmation": action_requested.emit("cancel",{}); return
	if modal_kind == "loading": return
	_activate("exit" if view == "menu" else "back")


func handle_touch(event: InputEventScreenTouch) -> bool:
	if modal_kind == "loading": return true
	if event.pressed:
		if touch_index >= 0: return false
		touch_index = event.index
		touch_start = event.position
		touch_target = ""
		var candidates: Dictionary = modal_buttons if modal_kind == "confirmation" else targets
		for id: String in candidates:
			var button: Button = candidates[id]
			if not button.disabled and button.is_visible_in_tree() and button.get_global_rect().has_point(event.position):
				if id.begins_with("life:") and not load_scroll.get_global_rect().has_point(event.position): continue
				touch_target = id
				break
		return false
	if event.index != touch_index: return false
	var selected := touch_target
	touch_index = -1
	touch_target = ""
	if selected.is_empty() or touch_start.distance_to(event.position) > 14*canvas.scale.x: return false
	var candidates: Dictionary = modal_buttons if modal_kind == "confirmation" else targets
	if not candidates.has(selected) or not candidates[selected].get_global_rect().has_point(event.position): return false
	if modal_kind == "confirmation": action_requested.emit(selected,{})
	else: _activate(selected)
	return true


func _process(delta: float) -> void:
	if not reduced: elapsed += delta
	if is_instance_valid(atmosphere): atmosphere.queue_redraw()
	if is_instance_valid(surface_layer): surface_layer.queue_redraw()
	if is_instance_valid(load_scroll):
		for child: Node in load_scroll.get_child(0).get_children(): child.queue_redraw()
	if is_instance_valid(modal):
		if not reduced: modal_elapsed += delta
		modal.queue_redraw()
	clock_accumulator += delta
	if clock_accumulator >= 1.0:
		clock_accumulator = 0
		var environment: Dictionary = _environment_override if not _environment_override.is_empty() else FrontendEnvironment.current()
		clock_label.text = str(environment.clock)
		if period_label.text != _period_name(str(environment.period)):
			period_label.text = _period_name(str(environment.period))
			set_environment(environment)


func set_environment(environment: Dictionary, preview := false) -> void:
	if preview: _environment_override = environment
	var texture := VisualAssetRegistry.load_art("frontend","city_"+str(environment.period))
	if texture == null: return
	if lighting_tween != null and lighting_tween.is_valid():
		lighting_tween.kill()
		if background_incoming.modulate.a >= 0.5: background.texture = background_incoming.texture
	background_incoming.texture = texture
	background_incoming.modulate.a = 0
	clock_label.text = str(environment.clock)
	period_label.text = _period_name(str(environment.period))
	sky_material.set_shader_parameter("strength",0.44 if environment.period == "day" else 0.24)
	lighting_tween = create_tween()
	lighting_tween.tween_property(background_incoming,"modulate:a",1.0,0.12 if reduced else 1.2)
	lighting_tween.tween_callback(func(): background.texture = texture; background_incoming.modulate.a = 0)


func _plate_on(node: Control, rect: Rect2, color: Color, selected := false, actionable := true) -> void:
	var cut := 13.0
	var x := rect.position.x
	var y := rect.position.y
	var w := rect.end.x
	var h := rect.end.y
	var polygon := PackedVector2Array([Vector2(x+cut,y),Vector2(w-cut,y),Vector2(w,y+cut),Vector2(w,h-cut),Vector2(w-cut,h),Vector2(x+cut,h),Vector2(x,h-cut),Vector2(x,y+cut)])
	node.draw_colored_polygon(polygon,Color("030b12ee"))
	polygon.append(polygon[0])
	node.draw_polyline(polygon,color,1.8 if selected else 0.9,true)
	if selected:
		node.draw_line(Vector2(x,y+cut),Vector2(x+cut,y),color,4,true)
		node.draw_line(Vector2(x+cut,h),Vector2(x+cut+50,h),color,3,true)
		if actionable: node.draw_polyline(PackedVector2Array([Vector2(w-26,y+rect.size.y/2-5),Vector2(w-21,y+rect.size.y/2),Vector2(w-26,y+rect.size.y/2+5)]),ink,2,true)


func _draw_surfaces() -> void:
	for id: String in surfaces:
		var surface: Dictionary = surfaces[id]
		var selected: bool = surface.get("selected",false) or id == hot_id or id == focus_id or id == active_id
		_plate_on(surface_layer,surface.rect,primary if selected else Color("8e9da7"),selected)
		if id == active_id:
			surface_layer.draw_line(surface.rect.position+Vector2(18,4),Vector2(surface.rect.end.x-18,surface.rect.position.y+4),primary,3,true)
		if surface.get("selected",false) and id.contains(":"):
			var marker: Vector2 = surface.rect.position+Vector2(11,surface.rect.size.y/2)
			surface_layer.draw_arc(marker,4,0,TAU,16,ink,1,true)
			surface_layer.draw_circle(marker,2,ink)
	# Fine corner rails leave the skyline and the character readable.
	for line: PackedVector2Array in [PackedVector2Array([Vector2(13,96),Vector2(13,29),Vector2(31,14),Vector2(212,14)]),PackedVector2Array([Vector2(707,96),Vector2(707,29),Vector2(689,14),Vector2(533,14)]),PackedVector2Array([Vector2(13,1227),Vector2(13,1251),Vector2(31,1266),Vector2(171,1266)]),PackedVector2Array([Vector2(707,1227),Vector2(707,1251),Vector2(689,1266),Vector2(549,1266)])]:
		surface_layer.draw_polyline(line,Color("96a3ab"),1.2,true)
	if not reduced:
		var x := 184+fmod(elapsed*29,330)
		surface_layer.draw_line(Vector2(x,1266),Vector2(x+26,1266),primary,2,true)


func _draw_hero_ground() -> void:
	# Layered soft penumbra and a dense sole contact, native and palette-neutral.
	for i in range(hero_contacts.size()):
		var foot := hero_contacts[i]
		var width := 65.0 if i == 0 else 91.0
		for band in range(14,0,-1):
			var spread := float(band)/14.0
			var points := PackedVector2Array()
			for segment in range(48):
				var angle := TAU*float(segment)/48.0
				points.append(foot+Vector2(-12,2)+Vector2(cos(angle)*(width+spread*24),sin(angle)*(4+spread*10)))
			hero_ground.draw_colored_polygon(points,Color(0.003,0.006,0.012,0.025))
		var contact := PackedVector2Array()
		for segment in range(48):
			var angle := TAU*float(segment)/48.0
			contact.append(foot+Vector2(cos(angle)*width,sin(angle)*4))
		hero_ground.draw_colored_polygon(contact,Color(0.003,0.006,0.012,0.36))


func _draw_atmosphere() -> void:
	if reduced: return
	# Quiet moving haze stays over the water, below the reading surfaces.
	for layer in range(2):
		var ribbon := PackedVector2Array()
		for i in range(31):
			var x := i*24.0
			var y := 829+layer*51+sin(i*0.22+elapsed*0.11+layer)*12
			ribbon.append(Vector2(x,y))
		for i in range(30,-1,-1):
			var x := i*24.0
			var y := 858+layer*51+sin(i*0.22+elapsed*0.11+layer)*12
			ribbon.append(Vector2(x,y))
		atmosphere.draw_colored_polygon(ribbon,Color(0.5,0.66,0.8,0.025))
	# Lights follow the bridge and aircraft move in open sky, not across the HUD.
	for i in range(7):
		var p := fmod(elapsed*0.018+i/7.0,1.0)
		var point := Vector2(11,706).lerp(Vector2(640,821),p)
		atmosphere.draw_line(point-Vector2(5,0),point+Vector2(5,1),Color("ffe0ad99"),1.5,true)
	for i in range(3):
		var p := fmod(elapsed*0.006+i*0.31,1.0)
		var point := Vector2(-60+840*p,350+i*57)
		var hull := PackedVector2Array([point+Vector2(-17,0),point+Vector2(-9,-4),point+Vector2(6,-3),point+Vector2(13,0),point+Vector2(3,3),point+Vector2(-9,3)])
		atmosphere.draw_colored_polygon(hull,Color("07111a"))
		atmosphere.draw_line(point-Vector2(9,0),point+Vector2(-14,7),Color("162637"),2,true)
		atmosphere.draw_line(point+Vector2(6,0),point+Vector2(11,0),primary,1.5,true)
		atmosphere.draw_line(point-Vector2(17,0),point-Vector2(10,0),Color(primary,0.19),1,true)


func _draw_console() -> void:
	pass


func _draw_activation() -> void:
	pass


func show_confirmation(title: String, detail: String) -> void:
	_show_modal(title,detail,false)


func show_loading(title: String, detail: String) -> void:
	_show_modal(title,detail,true)


func _show_modal(title: String, detail: String, loading: bool) -> void:
	close_modal()
	modal_focus = get_viewport().gui_get_focus_owner()
	modal_kind = "loading" if loading else "confirmation"
	modal_elapsed = 0
	modal = Control.new()
	modal.size = Vector2(720,1280)
	modal.mouse_filter = Control.MOUSE_FILTER_STOP
	modal.draw.connect(func():
		modal.draw_rect(Rect2(0,0,720,1280),Color("02050cda"))
		_plate_on(modal,Rect2(49,441,622,354),primary,true,false)
		if loading:
			for i in range(20): modal.draw_rect(Rect2(80+i*28,727,23,5),primary if reduced or i == int(modal_elapsed*13)%20 else Color("243e4a"))
		else:
			for button: Button in modal_buttons.values(): _plate_on(modal,Rect2(button.position,button.size),primary if button.has_focus() else Color("8e9da7"),button.has_focus())
	)
	canvas.add_child(modal)
	_label_in(title,Rect2(79,480,560,83),28,ink,modal,true)
	_label_in(detail,Rect2(79,578,560,113),18,muted,modal)
	if not loading:
		for spec: Array in [["cancel",_t("CANCELAR","CANCEL"),Rect2(79,710,249,58)],["confirm",_t("CONFIRMAR","CONFIRM"),Rect2(349,710,290,58)]]:
			var button := Button.new()
			button.position = spec[2].position
			button.size = spec[2].size
			button.text = spec[1]
			button.add_theme_font_override("font",display)
			button.add_theme_font_size_override("font_size",18)
			for state in ["normal","hover","pressed","focus"]: button.add_theme_stylebox_override(state,StyleBoxEmpty.new())
			button.pressed.connect(func(): action_requested.emit(str(spec[0]),{}))
			modal.add_child(button)
			modal_buttons[str(spec[0])] = button
			if spec[0] == "cancel": button.grab_focus()
	for target: Button in targets.values(): target.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for control: Control in focus_order: control.focus_mode = Control.FOCUS_NONE
	for slider: HSlider in sliders.values(): slider.editable = false
	if name_input != null: name_input.editable = false
	modal.modulate.a = 0
	create_tween().tween_property(modal,"modulate:a",1.0,0.12 if reduced else 0.18)


func close_modal() -> void:
	if is_instance_valid(modal):
		canvas.remove_child(modal)
		modal.queue_free()
	modal = null
	modal_kind = ""
	modal_buttons.clear()
	for target: Button in targets.values(): target.mouse_filter = Control.MOUSE_FILTER_STOP
	for control: Control in focus_order: control.focus_mode = Control.FOCUS_ALL
	for slider: HSlider in sliders.values(): slider.editable = true
	if name_input != null: name_input.editable = true
	if is_instance_valid(modal_focus): modal_focus.grab_focus()
