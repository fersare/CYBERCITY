extends Control
signal action_requested(id: String, value: String)
signal sound_requested(id: String)
const HUD := preload("res://ui/journey_presentation.gd")
const Stage := preload("res://ui/exploration_stage.gd")
var snapshot: Dictionary = {}
var palette: Dictionary = {}
var canvas: Control
var chrome: Control
var stage: Control
var weather: Control
var primary := Color("20d5eb")
var ink := Color("dce5e8")
var muted := Color("879aa4")
var fonts: Dictionary
var targets: Dictionary = {}
var transitioning := false
var elapsed := 0.0
var _pending: Dictionary = {}
var _touch_origin := Vector2.ZERO
var _touch_index := -1

func setup(data: Dictionary, theme: Dictionary) -> void:
	snapshot=data
	palette=theme
	primary=theme.get("primary",primary)
	fonts=HUD.fonts()

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	canvas=Control.new()
	canvas.size=Vector2(720,1280)
	canvas.mouse_filter=MOUSE_FILTER_IGNORE
	add_child(canvas)
	stage=Stage.new()
	stage.position=Vector2(24,146)
	stage.size=Vector2(672,664)
	canvas.add_child(stage)
	stage.show_scene(snapshot.get("current",{}))
	stage.passage_finished.connect(_finish_passage)
	stage.cue_requested.connect(func(id: String) -> void: sound_requested.emit(id))
	chrome=Control.new()
	chrome.size=canvas.size
	chrome.mouse_filter=MOUSE_FILTER_IGNORE
	canvas.add_child(chrome)
	chrome.draw.connect(_draw_chrome)
	_build_ui()
	resized.connect(_resize)
	_resize()

func _resize() -> void:
	var factor := minf(size.x/720,size.y/1280)
	canvas.scale=Vector2.ONE*factor
	canvas.position=(size-Vector2(720,1280)*factor)*.5

func refresh(data: Dictionary) -> void:
	snapshot=data
	stage.show_scene(snapshot.get("current",{}))
	_build_ui()

func present_move(data: Dictionary, exit: Dictionary) -> void:
	if transitioning: return
	transitioning=true
	_pending=data
	for key: String in targets:
		if not key.begins_with("map:") and not key.begins_with("hub:"): targets[key].disabled=true
	if is_instance_valid(weather): weather.visible=false
	stage.present_passage(data.current,exit,palette)

func _finish_passage() -> void:
	transitioning=false
	if not _pending.is_empty(): snapshot=_pending; _pending={}
	_build_ui()

func handle_touch(event: InputEventScreenTouch) -> bool:
	if event.pressed:
		if _touch_index<0: _touch_origin=event.position; _touch_index=event.index
		return true
	if event.index!=_touch_index: return true
	_touch_index=-1
	if event.position.distance_to(_touch_origin)>14*canvas.scale.x: return true
	for button: Button in targets.values():
		if not button.disabled and button.is_visible_in_tree() and button.get_global_rect().has_point(event.position):
			button.pressed.emit()
			break
	return true

func _label(text: String, rect: Rect2, px: int, color: Color, parent: Control = null) -> Label:
	var label := Label.new()
	label.position=rect.position
	label.size=rect.size
	label.text=text
	label.add_theme_font_override("font",fonts.display if px>=23 else fonts.mono)
	label.add_theme_font_size_override("font_size",px)
	label.add_theme_color_override("font_color",color)
	label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	label.clip_text=true
	label.mouse_filter=MOUSE_FILTER_IGNORE
	(chrome if parent==null else parent).add_child(label)
	return label

func _button(id: String, text: String, rect: Rect2, value := "", accent := Color.TRANSPARENT) -> Button:
	var button := Button.new()
	button.position=rect.position
	button.size=rect.size
	button.text=text
	var color := primary if accent==Color.TRANSPARENT else accent
	HUD.button_style(button,color,false,fonts.display,16)
	button.pressed.connect(func() -> void:
		if transitioning and id not in ["map","hub"]: return
		if transitioning: stage.finish_immediately()
		action_requested.emit(id,value)
	)
	chrome.add_child(button)
	targets[id+":"+value]=button
	return button

func _free_hotspot(center: Vector2, dimensions: Vector2) -> Rect2:
	var preferred := center-dimensions*.5
	for offset: Vector2 in [Vector2.ZERO,Vector2(0,-80),Vector2(0,80),Vector2(-222,0),Vector2(222,0),Vector2(0,-160),Vector2(0,160),Vector2(-222,-80),Vector2(222,80)]:
		var rect := Rect2((preferred+offset).clamp(Vector2(34,170),Vector2(686,796)-dimensions),dimensions)
		var occupied := false
		for button: Button in targets.values():
			if button.position.y>=810: continue
			if rect.grow(6).intersects(Rect2(button.position,button.size)): occupied=true; break
		if not occupied: return rect
	return Rect2(preferred.clamp(Vector2(34,170),Vector2(686,796)-dimensions),dimensions)

func _build_ui() -> void:
	for child: Node in chrome.get_children(): chrome.remove_child(child); child.queue_free()
	targets.clear()
	if is_instance_valid(weather): stage.remove_child(weather); weather.queue_free()
	var current: Dictionary = snapshot.get("current",{})
	if not current.is_empty() and not bool(current.get("indoor",false)):
		weather=preload("res://ui/map_weather.gd").new()
		weather.size=stage.size
		weather.apply_theme(palette)
		weather.set_weather(str(snapshot.get("weather","clear")))
		stage.add_child(weather)
		if bool(palette.get("reduced_motion",false)): weather.set_process(false)
	_label(str(snapshot.get("label",snapshot.get("name","Exploración"))).to_upper(),Rect2(32,30,532,48),32,ink)
	_label(str(current.get("name","")).to_upper(),Rect2(34,83,505,31),20,primary)
	_label(str(snapshot.get("clock","")),Rect2(549,33,145,28),13,muted)
	var weather_name := str({"rain":"Lluvia","fog":"Niebla","storm":"Tormenta","blackout":"Apagón","clear":"Despejado"}.get(str(snapshot.get("weather","clear")),"Despejado"))
	_label("INTERIOR" if current.get("indoor",false) else weather_name.to_upper(),Rect2(550,81,144,23),12,muted)
	if not bool(current.get("media_available",true)):
		_label("No se pudo cargar este escenario. Puedes volver al mapa.",Rect2(85,400,550,100),24,ink)
	if not transitioning:
		for exit: Dictionary in current.get("exits",[]):
			var target: Dictionary = snapshot.nodes.get(str(exit.to),{})
			var anchor: Array = exit.anchor
			var center := Vector2(24+float(anchor[0])*672,146+float(anchor[1])*664)
			var rect := _free_hotspot(center,Vector2(210,72))
			var glyph := str({"forward":"↑","back":"↓","left":"←","right":"→"}.get(str(exit.direction),"→"))
			var btn := _button("move",glyph+"  "+str(target.get("name","")).to_upper()+"\n"+HUD.duration_text(int(exit.minutes)),rect,str(exit.to))
			btn.add_theme_font_size_override("font_size",14)
			btn.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
			btn.tooltip_text=str(target.get("name",""))+" · "+HUD.duration_text(int(exit.minutes))
		for action: Dictionary in snapshot.get("actions",[]):
			var anchor: Array = action.get("anchor",[.5,.6])
			var center := Vector2(24+float(anchor[0])*672,146+float(anchor[1])*664)
			var rect := _free_hotspot(center,Vector2(244,58))
			var accent := Color("ef4968") if str(action.id)=="combat" else Color("f4bf69") if str(action.id)=="mission" else primary
			_button(str(action.id),str(action.label),rect,str(action.get("value","")),accent)
	_label(str(current.get("name","")).to_upper(),Rect2(40,835,420,29),23,primary)
	_label(str(snapshot.get("description",current.get("description",""))),Rect2(40,875,380,104),16,ink)
	var note := str(snapshot.get("message",""))
	_label(note if not note.is_empty() else str(snapshot.get("objective","Selecciona una salida para continuar.")),Rect2(40,998,622,65),15,Color("f4bf69") if not note.is_empty() else muted)
	_label("RECORRIDO",Rect2(462,835,198,23),12,muted)
	_label("SALUD",Rect2(40,1107,112,24),12,muted)
	_label("%d%%" % roundi(float(snapshot.get("health",1))*100),Rect2(40,1131,130,30),22,ink)
	_label("NEURAL",Rect2(212,1107,122,24),12,muted)
	_label("%d%%" % int(snapshot.get("neural",100)),Rect2(212,1131,130,30),22,ink)
	_label("CRÉDITOS",Rect2(385,1107,129,24),12,muted)
	_label("%s CR" % str(snapshot.get("credits",0)),Rect2(385,1131,240,30),22,ink)
	for id: String in ["map","hub","profile"]:
		var rect: Rect2 = {"map":Rect2(38,1200,156,54),"hub":Rect2(300,1197,120,58),"profile":Rect2(530,1200,152,54)}[id]
		var button := _button(id,"",rect)
		button.tooltip_text={"map":"Regresar al mapa","hub":"Nexus","profile":"Equipo"}[id]
		button.draw.connect(func() -> void:
			if id=="profile":
				button.draw_rect(Rect2(button.size*.5-Vector2(15,14),Vector2(30,28)),ink,false,2)
				button.draw_line(button.size*.5+Vector2(-10,-5),button.size*.5+Vector2(10,-5),ink,1)
			else: HUD.rail_icon(button,button.size*.5,"back" if id=="map" else "hub",primary if id=="hub" else ink)
		)
	chrome.queue_redraw()

func _process(delta: float) -> void:
	elapsed+=delta
	if is_instance_valid(chrome): chrome.queue_redraw()

func _draw_chrome() -> void:
	HUD.plate(chrome,Rect2(14,18,692,106),primary)
	HUD.plate(chrome,Rect2(22,144,676,668),primary,false,Color.TRANSPARENT)
	HUD.plate(chrome,Rect2(24,826,672,250),primary)
	HUD.plate(chrome,Rect2(24,1092,672,80),primary)
	HUD.plate(chrome,Rect2(24,1186,672,80),primary)
	var nodes: Dictionary = snapshot.get("nodes",{})
	var visited: Array = snapshot.get("visited",[])
	for id: String in nodes:
		var node: Dictionary = nodes[id]
		var p: Array = node.position
		var point := Vector2(454+float(p[0])*214,879+float(p[1])*100)
		for exit: Dictionary in node.exits:
			var next: Dictionary = nodes.get(str(exit.to),{})
			if next.is_empty(): continue
			var q: Array = next.position
			var end := Vector2(454+float(q[0])*214,879+float(q[1])*100)
			chrome.draw_line(point,end,Color(primary,.44) if visited.has(id) and visited.has(str(exit.to)) else Color("394a54"),1,true)
		var active := id==str(snapshot.get("node",""))
		chrome.draw_circle(point,7 if active else 4,Color("071017"))
		chrome.draw_arc(point,6 if active else 3,0,TAU,20,primary if active else muted,2 if active else 1,true)
		if active: chrome.draw_circle(point,2,ink)
		var short_name := str(node.get("short_name",node.get("name","")))
		if short_name.length()>12: short_name=short_name.left(11)+"…"
		var label_x := clampf(point.x-float(short_name.length())*3.5,448,664-float(short_name.length())*7.0)
		chrome.draw_string(fonts.mono,Vector2(label_x,point.y-12),short_name,HORIZONTAL_ALIGNMENT_LEFT,-1,12,primary if active else muted)
	chrome.draw_line(Vector2(438,856),Vector2(438,978),Color("34464e"),1)
