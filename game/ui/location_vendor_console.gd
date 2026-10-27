extends Control
signal action_requested(id: String, value: String)
const HUD := preload("res://ui/journey_presentation.gd")
var snapshot: Dictionary = {}
var palette: Dictionary = {}
var canvas: Control
var scroll: ScrollContainer
var targets: Dictionary = {}
var primary := Color("20d5eb")
var ink := Color("e2e8eb")
var muted := Color("879aa4")
var fonts: Dictionary
var selected := ""
var quantity := 1
var _touch_index := -1
var _touch_origin := Vector2.ZERO
var _touch_last := Vector2.ZERO
var _receipt_age := -1.0
var _receipt_ok := false
var _busy := false

func setup(data: Dictionary, theme: Dictionary) -> void:
	snapshot=data
	palette=theme
	fonts=HUD.fonts()
	primary=theme.get("primary",primary)
	selected=str(data.get("selected",""))

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	canvas=Control.new(); canvas.size=Vector2(720,1280); canvas.mouse_filter=MOUSE_FILTER_IGNORE
	add_child(canvas)
	canvas.draw.connect(_draw_chrome)
	resized.connect(_resize)
	_build()
	_resize()

func _resize() -> void:
	var factor := minf(size.x/720,size.y/1280)
	canvas.scale=Vector2.ONE*factor
	canvas.position=(size-Vector2(720,1280)*factor)*.5

func refresh(data: Dictionary) -> void:
	snapshot=data
	if data.has("selected"): selected=str(data.selected)
	quantity=1
	_build()

func play_receipt(data: Dictionary, result: Dictionary) -> void:
	snapshot=data
	_receipt_ok=bool(result.get("ok",false))
	_receipt_age=0
	_busy=true
	_build()

func handle_touch(event: InputEvent) -> bool:
	if event is InputEventScreenTouch:
		if event.pressed:
			if _touch_index<0: _touch_index=event.index; _touch_origin=event.position; _touch_last=event.position
			return true
		if event.index!=_touch_index: return true
		_touch_index=-1
		if event.position.distance_to(_touch_origin)>14*canvas.scale.x: return true
		for button: Button in targets.values():
			if button.disabled or not button.is_visible_in_tree(): continue
			if button.get_global_rect().has_point(event.position) and (not button.get_parent() is VBoxContainer or scroll.get_global_rect().has_point(event.position)): button.pressed.emit(); break
		return true
	if event is InputEventScreenDrag and event.index==_touch_index:
		if is_instance_valid(scroll) and scroll.get_global_rect().has_point(_touch_origin): scroll.scroll_vertical-=roundi((event.position.y-_touch_last.y)/canvas.scale.y)
		_touch_last=event.position
		return true
	return false

func _label(text: String, rect: Rect2, px: int, color: Color) -> Label:
	var label := Label.new(); label.position=rect.position; label.size=rect.size; label.text=text
	label.add_theme_font_override("font",fonts.display if px>=22 else fonts.mono)
	label.add_theme_font_size_override("font_size",px); label.add_theme_color_override("font_color",color)
	label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART; label.clip_text=true; label.mouse_filter=MOUSE_FILTER_IGNORE
	canvas.add_child(label)
	return label

func _button(id: String, text: String, rect: Rect2, value := "", active := false) -> Button:
	var button := Button.new(); button.position=rect.position; button.size=rect.size; button.text=text
	HUD.button_style(button,primary,active,fonts.display,16)
	button.disabled=_busy and id not in ["back","hub"]
	button.pressed.connect(func() -> void: _activate(id,value))
	canvas.add_child(button); targets[id+":"+value]=button
	return button

func _activate(id: String, value: String = "") -> void:
	if _busy and id not in ["back","hub"]: return
	match id:
		"select": selected=value; quantity=1; _build()
		"quantity":
			var row := _selected_row()
			quantity=clampi(quantity+int(value),1,mini(99,int(row.get("stock",1))))
			_build()
		"confirm":
			_busy=true
			for button: Button in targets.values():
				if button!=targets.get("back:") and button!=targets.get("hub:"): button.disabled=true
			action_requested.emit("confirm",JSON.stringify({"id":selected,"quantity":quantity}))
		_: action_requested.emit(id,value)

func _selected_row() -> Dictionary:
	for row: Dictionary in snapshot.get("rows",[]):
		if str(row.id)==selected: return row
	return {}

func _build() -> void:
	var previous_scroll := scroll.scroll_vertical if is_instance_valid(scroll) else 0
	for child: Node in canvas.get_children(): canvas.remove_child(child); child.queue_free()
	targets.clear()
	_label(str(snapshot.get("name","Comercio")).to_upper(),Rect2(32,30,540,44),32,ink)
	_label(str(snapshot.get("contact_name","")),Rect2(34,84,408,28),18,primary)
	_label("%d CR" % int(snapshot.get("credits",0)),Rect2(537,75,149,37),21,ink)
	var hero := Control.new(); hero.position=Vector2(24,145); hero.size=Vector2(672,342); hero.clip_contents=true; hero.mouse_filter=MOUSE_FILTER_IGNORE
	canvas.add_child(hero)
	var scene := TextureRect.new(); scene.size=hero.size; scene.expand_mode=TextureRect.EXPAND_IGNORE_SIZE; scene.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED; scene.mouse_filter=MOUSE_FILTER_IGNORE
	if ResourceLoader.exists(str(snapshot.get("image",""))): scene.texture=load(str(snapshot.image))
	hero.add_child(scene)
	var contact_path := str(snapshot.get("contact",""))
	if ResourceLoader.exists(contact_path):
		var contact := TextureRect.new(); contact.position=Vector2(33,-12); contact.size=Vector2(333,550)
		contact.expand_mode=TextureRect.EXPAND_IGNORE_SIZE; contact.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		contact.texture=load(contact_path); contact.mouse_filter=MOUSE_FILTER_IGNORE; hero.add_child(contact)
		if not bool(palette.get("reduced_motion",false)):
			var gesture := contact.create_tween().set_loops()
			gesture.tween_property(contact,"position:y",-9.0,2.7).set_trans(Tween.TRANS_SINE)
			gesture.tween_property(contact,"position:y",-12.0,2.7).set_trans(Tween.TRANS_SINE)
	_label(str(snapshot.get("greeting","")),Rect2(38,507,646,43),16,ink)
	var tabs: Array = snapshot.get("tabs",[])
	for i in range(tabs.size()):
		var width := 652.0/maxi(1,tabs.size())
		_button("tab",str(tabs[i].name),Rect2(34+i*width,564,width-8,48),str(tabs[i].id),snapshot.get("mode","buy")==str(tabs[i].id))
	scroll=ScrollContainer.new(); scroll.position=Vector2(34,635); scroll.size=Vector2(235,421); scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	canvas.add_child(scroll)
	var list := VBoxContainer.new(); list.size_flags_horizontal=SIZE_EXPAND_FILL; list.add_theme_constant_override("separation",8)
	scroll.add_child(list)
	var rows: Array = snapshot.get("rows",[])
	if _selected_row().is_empty() and not rows.is_empty(): selected=str(rows[0].id)
	for row: Dictionary in rows:
		var button := Button.new(); button.text=str(row.name)+"\n%d CR · %d disp." % [int(row.price),int(row.stock)]
		button.custom_minimum_size=Vector2(220,76); button.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		HUD.button_style(button,primary,selected==str(row.id),fonts.display,15)
		button.disabled=_busy; button.pressed.connect(_activate.bind("select",str(row.id)))
		list.add_child(button); targets["select:"+str(row.id)]=button
	scroll.set_deferred("scroll_vertical",previous_scroll)
	var row := _selected_row()
	if row.is_empty():
		_label("Sin equipo disponible",Rect2(300,652,375,54),22,ink)
		_label(str({"sell":"No hay objetos vendibles sin modificaciones ni munición cargada.","repair":"Tus armas no requieren reparación.","install":"No tienes implantes en el inventario.","remove":"No tienes implantes instalados."}.get(str(snapshot.get("mode","")),"El catálogo no está disponible.")),Rect2(300,727,368,166),17,muted)
	else:
		_label(str(row.name).to_upper(),Rect2(301,638,373,51),24,primary)
		var art := TextureRect.new(); art.position=Vector2(308,700); art.size=Vector2(358,157)
		art.expand_mode=TextureRect.EXPAND_IGNORE_SIZE; art.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		art.texture=IconRegistry.load_profile_equipment(str(row.item_id),str(row.kind))
		if art.texture==null: art.texture=preload("res://ui/visual_asset_registry.gd").load_art("item",str(row.item_id))
		var composite := ShaderMaterial.new()
		composite.shader=preload("res://ui/shaders/product_display.gdshader")
		art.material=composite
		art.mouse_filter=MOUSE_FILTER_IGNORE; canvas.add_child(art)
		_label(str(row.description),Rect2(302,869,367,72),15,ink)
		var mode := str(snapshot.get("mode","buy"))
		var verb := str({"buy":"COMPRAR","sell":"VENDER","repair":"REPARAR","install":"INSTALAR","remove":"EXTRAER","treatment":"RECIBIR TERAPIA"}.get(mode,"CONFIRMAR"))
		_label("%d CR" % (int(row.price)*quantity),Rect2(304,951,163,45),26,ink)
		if mode in ["buy","sell"]:
			_button("quantity","−",Rect2(490,945,50,50),"-1")
			_label(str(quantity),Rect2(549,957,49,31),20,ink).horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
			_button("quantity","+",Rect2(614,945,50,50),"1")
		else: _label(HUD.duration_text(int(row.get("service_minutes",0)))+(" · requiere materiales" if mode=="repair" else ""),Rect2(480,951,183,42),13,muted)
		var confirm := _button("confirm",verb,Rect2(304,1008,360,48),"",true)
		confirm.disabled=_busy or int(row.stock)<quantity or (mode!="sell" and int(snapshot.get("credits",0))<int(row.price)*quantity)
		confirm.tooltip_text="Saldo insuficiente" if mode!="sell" and int(snapshot.get("credits",0))<int(row.price)*quantity else ""
	var message := str(snapshot.get("message",""))
	_label(message,Rect2(38,1100,645, 60),15,Color("66ddb0") if _receipt_ok and not snapshot.get("error",false) else Color("f4bf69") if snapshot.get("error",false) else muted)
	_button("back","SALIR AL RECORRIDO",Rect2(38,1200,250,54))
	var hub := _button("hub","",Rect2(326,1197,120,58))
	hub.draw.connect(func() -> void: HUD.rail_icon(hub,hub.size*.5,"hub",primary))
	_button("equipment","EQUIPO",Rect2(520,1200,161,54))
	canvas.queue_redraw()


func _process(delta: float) -> void:
	if _receipt_age>=0:
		_receipt_age+=delta
		var limit := .15 if bool(palette.get("reduced_motion",false)) else 1.15
		if _receipt_age>=limit:
			_receipt_age=-1
			_busy=false
			_build()
	if is_instance_valid(canvas): canvas.queue_redraw()

func _draw_chrome() -> void:
	HUD.plate(canvas,Rect2(14,18,692,106),primary)
	HUD.plate(canvas,Rect2(22,143,676,346),primary,false,Color.TRANSPARENT)
	HUD.plate(canvas,Rect2(24,497,672,57),primary)
	HUD.plate(canvas,Rect2(24,624,255,450),primary)
	HUD.plate(canvas,Rect2(291,624,405,450),primary)
	HUD.plate(canvas,Rect2(24,1086,672,87),primary)
	HUD.plate(canvas,Rect2(24,1186,672,80),primary)
	if str(snapshot.get("mode",""))=="treatment":
		var center := Vector2(480,780)
		canvas.draw_arc(center,56,0,TAU,64,Color(primary,.15),1,true)
		canvas.draw_arc(center,48,-PI*.5,-PI*.5+TAU*float(snapshot.get("health",1)),64,primary,3,true)
		canvas.draw_line(center-Vector2(0,20),center+Vector2(0,20),ink,2,true)
		canvas.draw_line(center-Vector2(20,0),center+Vector2(20,0),ink,2,true)
		canvas.draw_string(fonts.mono,center+Vector2(-45,75),"SALUD %d%%" % roundi(float(snapshot.get("health",1))*100),HORIZONTAL_ALIGNMENT_LEFT,-1,14,muted)
	if _receipt_age>=0 and not bool(palette.get("reduced_motion",false)):
		var color := Color("67ddb0") if _receipt_ok else Color("ed4969")
		var t := clampf(_receipt_age/1.15,0,1)
		var path := PackedVector2Array([Vector2(658,1044),Vector2(680,1044),Vector2(680,1105),Vector2(44,1105)])
		canvas.draw_polyline(path,Color(color,.25),1,true)
		var head := preload("res://ui/map_console.gd").route_head(path,t*710)
		canvas.draw_circle(head,3,color)
		for i in range(3): canvas.draw_line(Vector2(303+t*360-i*8,1008),Vector2(303+t*360-i*8,1013),Color(color,.7-float(i)*.2),1,true)
