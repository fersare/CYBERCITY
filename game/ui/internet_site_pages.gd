extends RefCounted

# The browser owns navigation and transactions; pages own their composition only.
const THEMES := {
	"ghostline":{"accent":Color("c79bfd"),"surface":Color("12101b"),"line":Color("3c304a"),"ink":Color("f0eafb"),"muted":Color("b3a7c5")},
	"exchange":{"accent":Color("9ad4b3"),"surface":Color("0e1714"),"line":Color("344a3e"),"ink":Color("e4f0e8"),"muted":Color("a3b9ad")},
	"habgrid":{"accent":Color("d7ab85"),"surface":Color("191512"),"line":Color("4a3c30"),"ink":Color("f1e9df"),"muted":Color("bcad9e")},
	"motornet":{"accent":Color("92bde9"),"surface":Color("10161d"),"line":Color("334458"),"ink":Color("e5edf6"),"muted":Color("a6b8c9")},
	"darknet":{"accent":Color("df8684"),"surface":Color("190f12"),"line":Color("533037"),"ink":Color("efe0e0"),"muted":Color("bba0a3")}
}
const VEHICLE_COPY := {
	"veh_kestrel_s1":["Ciudad sin prisa","Compacto para trayectos cotidianos. Buen manejo y espacio limitado para herramientas."],
	"veh_volk_runner":["Una jornada más larga","Más capacidad que un compacto. Una elección para combinar desplazamientos y equipo."],
	"veh_mirage_lumen":["Un perfil más discreto","Prioriza manejo y sigilo frente al espacio de carga. Elige qué necesitas llevar."],
	"veh_heliox_courier":["Hecho para llevarlo","Su depósito amplio admite carga industrial. No confundir capacidad con velocidad."],
	"veh_frsare_ghost":["Menos exposición","Velocidad, sigilo y manejo con poco margen para carga. Una inversión en movilidad."],
	"veh_aegis_interceptor":["Movilidad protegida","Blindaje y velocidad elevados; no te concede permisos ni altera el combate."],
	"veh_dock_mastiff":["El peso del turno","Gran capacidad y protección. Sacrifica rapidez y discreción para mover equipo."],
	"veh_onom_vector":["La ciudad a otro ritmo","El mayor índice de velocidad del catálogo. Su precio no sustituye una ruta bien elegida."]
}
var ui: Control
var accent: Color
var ink: Color
var muted: Color
var surface: Color
var line: Color

static func site(route: String) -> String:
	if route in ["ghostline","forum","story","messages","message","profile","post","myprofile","compose"]: return "ghostline"
	if route in ["exchange","product","work","job"]: return "exchange"
	if route in ["habgrid","property","residence","storage","compare"]: return "habgrid"
	if route in ["motornet","vehicle","trunk"]: return "motornet"
	if route in ["darknet","darkproduct"]: return "darknet"
	return ""

static func theme(route: String) -> Dictionary:
	return THEMES.get(site(route),{})

func build(console: Control) -> void:
	ui=console
	var colors := theme(ui.route)
	accent=colors.accent; ink=colors.ink; muted=colors.muted; surface=colors.surface; line=colors.line
	ui.body.set_meta("site_identity",site(ui.route))
	match ui.route:
		"habgrid": _housing()
		"motornet": _motors()
		"vehicle": _vehicle()
		"exchange": _market(false)
		"darknet": _market(true)
		"product", "darkproduct": _product()

func _text(parent: Control, value: String, rect: Rect2, px := 16, color := Color.TRANSPARENT, heading := false) -> void:
	ui._text(parent,value,rect,px,ink if color==Color.TRANSPARENT else color,heading)

func _copy(parent: Control, text: String, x: float, y: float, width: float, px := 16) -> float:
	return ui._paragraph(parent,text,x,y,width,px,muted)

func _rule(y: float) -> void:
	var control := Control.new(); control.position=Vector2(0,y); control.size=Vector2(648,1); control.mouse_filter=Control.MOUSE_FILTER_IGNORE
	ui.body.add_child(control)
	control.draw.connect(func(): control.draw_line(Vector2.ZERO,Vector2(648,0),line,1))

func _masthead(name: String, title: String, description: String) -> float:
	_text(ui.body,name,Rect2(0,4,648,35),21,accent,true)
	var y := 48.0
	if not title.is_empty():
		var title_height: float=ui._height(title,648,34)
		_text(ui.body,title,Rect2(0,y,648,title_height),34,ink,true)
		y+=title_height+9
	y+=_copy(ui.body,description,0,y,638)+14
	_rule(y)
	# A quiet perimeter signal. No flicker, shaking text or invented live data.
	var signal_layer := Control.new(); signal_layer.position=Vector2(0,y-2); signal_layer.size=Vector2(648,4); signal_layer.mouse_filter=Control.MOUSE_FILTER_IGNORE
	ui.body.add_child(signal_layer); ui.panel_nodes.append(signal_layer)
	signal_layer.draw.connect(func():
		var offset: float=0 if ui.reduced else fmod(ui.elapsed*32,600)
		signal_layer.draw_line(Vector2(offset,0),Vector2(offset+42,0),Color(accent,0.65),1)
	)
	return y+22

func _portal_header() -> float:
	var identity := site(ui.route)
	var brands := {"exchange":"EXCHANGE","habgrid":"HABGRID","motornet":"MOTORNET","darknet":"BLACKNET"}
	var straps := {"exchange":"NEXUS · EQUIPO Y SUMINISTROS","habgrid":"ESPACIOS PARA HABITAR","motornet":"MOVILIDAD PERSONAL","darknet":"CANAL RESTRINGIDO"}
	_text(ui.body,str(brands[identity]),Rect2(0,1,540,72),53,ink,true)
	_text(ui.body,str(straps[identity]),Rect2(2,79,580,26),13,accent)
	var mark := Control.new(); mark.position=Vector2(574,7); mark.size=Vector2(72,72); mark.mouse_filter=Control.MOUSE_FILTER_IGNORE; ui.body.add_child(mark)
	mark.draw.connect(func():
		match identity:
			"habgrid":
				mark.draw_polyline(PackedVector2Array([Vector2(4,35),Vector2(35,5),Vector2(66,35),Vector2(66,65),Vector2(4,65),Vector2(4,35)]),accent,2,true)
				mark.draw_rect(Rect2(29,42,15,23),accent,false,2)
				mark.draw_line(Vector2(20,29),Vector2(51,29),Color(accent,0.45),1)
			"motornet":
				for i in range(16):
					if (i/4+i%4)%2==0: mark.draw_rect(Rect2((i%4)*15+5,(i/4)*15+5,13,13),accent)
			"exchange":
				mark.draw_polyline(PackedVector2Array([Vector2(7,20),Vector2(35,5),Vector2(63,20),Vector2(63,52),Vector2(35,67),Vector2(7,52),Vector2(7,20),Vector2(35,35),Vector2(63,20)]),accent,2,true)
				mark.draw_line(Vector2(35,35),Vector2(35,67),accent,2)
			"darknet":
				mark.draw_circle(Vector2(35,35),24,accent,false,1.5)
				mark.draw_line(Vector2(35,19),Vector2(35,51),accent,2)
				mark.draw_line(Vector2(21,35),Vector2(49,35),accent,2)
	)
	_rule(121)
	var signal_layer := Control.new(); signal_layer.position=Vector2(0,120); signal_layer.size=Vector2(648,2); signal_layer.mouse_filter=Control.MOUSE_FILTER_IGNORE
	ui.body.add_child(signal_layer); ui.panel_nodes.append(signal_layer)
	signal_layer.draw.connect(func():
		var x: float=0 if ui.reduced else fmod(ui.elapsed*24,590)
		signal_layer.draw_line(Vector2(x,0),Vector2(x+55,0),accent,1.5)
	)
	return 144

func _tabs(values: Array, selected: String, prefix: String, y: float) -> float:
	var width := (648.0-(values.size()-1)*8)/values.size()
	for i in range(values.size()):
		var id: String=prefix+str(values[i][0])
		ui._control(ui.body,id,str(values[i][1]),Rect2(i*(width+8),y,width,48),false,13)
		var target: Button=ui.targets[id]
		target.set_meta("site_selected",str(values[i][0])==selected)
	return y+64

func _contain(parent: Control, texture: Texture2D, rect: Rect2) -> void:
	if texture==null: return
	var viewport := Control.new(); viewport.position=rect.position; viewport.size=rect.size; viewport.clip_contents=true
	viewport.mouse_filter=Control.MOUSE_FILTER_IGNORE; parent.add_child(viewport)
	var image := TextureRect.new()
	image.expand_mode=TextureRect.EXPAND_IGNORE_SIZE; image.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	image.texture=texture; image.size=rect.size
	image.mouse_filter=Control.MOUSE_FILTER_IGNORE; viewport.add_child(image)
	if not ui.reduced:
		image.modulate.a=0; image.create_tween().tween_property(image,"modulate:a",1.0,0.24)

func _navigation(action: String, rect: Rect2) -> Control:
	ui._control(ui.body,action,"",rect)
	var card: Button=ui.targets[action]
	card.set_meta("navigation_card",true)
	# Draw focus above photography instead of hiding it beneath the image.
	var focus := Control.new(); focus.size=rect.size; focus.mouse_filter=Control.MOUSE_FILTER_IGNORE
	card.add_child(focus); focus.z_index=4
	focus.draw.connect(func():
		if card.has_focus() or card.is_hovered():
			focus.draw_rect(Rect2(Vector2(2,2),rect.size-Vector2(4,4)),accent,false,2)
			focus.draw_line(Vector2(12,rect.size.y-8),Vector2(rect.size.x-12,rect.size.y-8),ink,2)
	)
	card.mouse_entered.connect(focus.queue_redraw); card.mouse_exited.connect(focus.queue_redraw)
	card.focus_entered.connect(focus.queue_redraw); card.focus_exited.connect(focus.queue_redraw)
	return card


func _listing(row: Dictionary, y: float, vehicle := false) -> float:
	var action := "open:"+("vehicle:" if vehicle else "property:")+str(row.id)
	var title := str(row.name)
	var title_height: float=ui._height(title,610,25)
	var description := str(VEHICLE_COPY.get(str(row.id),["",""])[1]) if vehicle else str(row.summary)
	var copy_height: float=ui._height(description,610,17)
	var image_height := 365.0
	var card := _navigation(action,Rect2(0,y,648,image_height+title_height+copy_height+102))
	card.set_meta("catalog_listing","vehicle" if vehicle else "property")
	if vehicle: _contain(card,row.get("image"),Rect2(0,0,648,image_height))
	else: ui._picture(card,row.get("image"),Rect2(0,0,648,image_height))
	var badge := "EN TU GARAJE" if vehicle and bool(row.owned) else ("TU VIVIENDA" if bool(row.owned) else ("ALQUILER ACTIVO" if bool(row.get("rented",false)) else "VENTA"))
	_text(card,badge,Rect2(18,image_height+10,450,25),13,accent)
	_text(card,title,Rect2(18,image_height+43,610,title_height),25,ink,true)
	_text(card,description,Rect2(18,image_height+51+title_height,610,copy_height),17,muted)
	var price := "%s CR" % _money(int(row.price))
	_text(card,price,Rect2(18,image_height+61+title_height+copy_height,310,33),23,accent,true)
	_text(card,("%d plazas · %d velocidad" % [int(row.storage),int(row.speed)]) if vehicle else ("%d plazas · Seguridad %d" % [int(row.storage_capacity),int(row.security)]),Rect2(332,image_height+66+title_height+copy_height,297,30),15,muted)
	return y+card.size.y+22

func _money(value: int) -> String:
	var text := str(value)
	var result := ""
	for i in range(text.length()):
		if i>0 and (text.length()-i)%3==0: result+=" "
		result+=text[i]
	return result

func _housing() -> void:
	var y := _portal_header()
	y=_tabs([["all","TODOS"],["rent","ALQUILER"],["owned","MIS ESPACIOS"]],ui.housing_filter,"housing_filter:",y)
	var count := 0
	for row: Dictionary in ui.snapshot.get("properties",[]):
		if ui.housing_filter=="rent" and int(row.get("rent_rate",0))<=0: continue
		if ui.housing_filter=="owned" and not bool(row.owned) and not bool(row.get("rented",false)): continue
		y=_listing(row,y); count+=1
	if count==0: y=ui._card("TU PRIMER ESPACIO","Aquí aparecerán las viviendas compradas o con alquiler vigente.",y)
	ui._finish(y)

func _motors() -> void:
	var y := _portal_header()
	y=_tabs([["all","CATÁLOGO"],["owned","MI GARAJE"],["cargo","CARGA"]],ui.vehicle_filter,"vehicle_filter:",y)
	var count := 0
	for row: Dictionary in ui.snapshot.get("vehicles",[]):
		if ui.vehicle_filter=="owned" and not bool(row.owned): continue
		if ui.vehicle_filter=="cargo" and int(row.storage)<30: continue
		y=_listing(row,y,true); count+=1
	if count==0: y=ui._card("EL GARAJE ESTÁ VACÍO","Un coche propio habilita transporte sin tarifa. Puedes consultar todos los modelos antes de decidir.",y)
	ui._finish(y)

func _metrics(values: Array, y: float) -> float:
	for i in range(values.size()):
		var x := (i%3)*220
		var top := y+(i/3)*112
		var cell: Control=ui._panel(ui.body,Rect2(x,top,208,96),accent)
		_text(cell,str(values[i][0]),Rect2(14,12,180,25),13,muted)
		_text(cell,str(values[i][1]),Rect2(14,42,180,35),25,ink,true)
	return y+ceil(values.size()/3.0)*112

func _vehicle() -> void:
	var row: Dictionary=ui._get_row("vehicles",ui.subject)
	if row.is_empty(): ui._notice("VEHÍCULO NO DISPONIBLE","Vuelve al catálogo para elegir otro modelo."); return
	var copy: Array=VEHICLE_COPY.get(str(row.id),["Movilidad personal",""])
	var y := _masthead("MOTORNET · "+str(copy[0]).to_upper(),str(row.name),str(copy[1]))
	_contain(ui.body,row.get("front") if ui.vehicle_view=="front" else row.get("image"),Rect2(0,y,648,340)); y+=350
	y=_tabs([["main","EXTERIOR"],["front","VISTA FRONTAL"]],ui.vehicle_view,"vehicle_view:",y)
	_text(ui.body,"EN TU GARAJE" if bool(row.owned) else _money(int(row.price))+" CR",Rect2(0,y,648,44),29,accent,true); y+=60
	y=_metrics([["VELOCIDAD",str(int(row.speed))],["BLINDAJE",str(int(row.armor))],["CAPACIDAD",str(int(row.storage))+" plazas"],["SIGILO",str(int(row.stealth))],["MANEJO",str(int(row.handling))],["SEGURIDAD",str(int(row.security))]],y)
	var effects: Dictionary=row.get("effects",{})
	y=ui._card("EN TUS TRAYECTOS","Transporte personal: 0 CR. Tiempo ×%.2f y riesgo de demora ×%.2f. El sigilo reduce %d puntos el aumento de Amenaza de rutas rápidas. No modifica combate ni concede permisos." % [float(effects.get("time_multiplier",1)),float(effects.get("risk_multiplier",1)),int(effects.get("heat_reduction",0))],y)
	if bool(row.owned):
		ui._control(ui.body,"do:select_vehicle","CARGA ASIGNADA A OTRO COCHE" if bool(row.get("selection_locked",false)) else ("VEHÍCULO SELECCIONADO" if bool(row.selected) else "USAR ESTE VEHÍCULO"),Rect2(0,y,648,55),bool(row.selected) or bool(row.get("selection_locked",false)),14); y+=71
		y=ui._card("TU MALETERO","%d / %d plazas · %d reservadas para reparto." % [Array(row.get("stored_items",[])).size(),int(row.storage),int(row.get("reserved_cargo",0))],y,"open:trunk:"+str(row.id))
	else:
		ui._control(ui.body,"confirm:buy_vehicle","COMPRAR POR "+_money(int(row.price))+" CR",Rect2(0,y,648,55)); y+=71
	ui._finish(y)

func _market(dark: bool) -> void:
	var y := _portal_header()
	if dark and not bool(ui.snapshot.get("darknet_access",false)):
		var gate: Control=ui._panel(ui.body,Rect2(0,y,648,446),accent)
		gate.draw.connect(func():
			var center := Vector2(324,116)
			for i in range(3): gate.draw_arc(center,38+i*24,PI*0.1,PI*0.9,24,Color(accent,0.22+i*0.12),1.2,true)
			gate.draw_polyline(PackedVector2Array([Vector2(302,195),Vector2(324,105),Vector2(346,195),Vector2(302,195)]),accent,2,true)
			gate.draw_line(Vector2(315,158),Vector2(333,158),accent,2)
			gate.draw_circle(center,5,accent)
			gate.draw_line(Vector2(24,230),Vector2(624,230),line,1)
		)
		_text(gate,"ACCESO NO DESCUBIERTO",Rect2(24,254,600,43),27,accent,true)
		_copy(gate,"La conexión necesita una antena que aún no conoces. Búscala mediante exploración o información del mundo. El catálogo y su ubicación no se revelan desde aquí.",24,318,600,18)
		ui._finish(y+470); return
	if dark:
		y=ui._card("CONDICIONES DEL CANAL","Credits, no Cipher. La compra entrega equipo; no borra su procedencia ni incluye instalación. Revisar un catálogo no publica tu actividad.",y)
	else:
		var work := _navigation("open:work",Rect2(0,y,648,84))
		_text(work,"TRABAJOS Y REPARTOS",Rect2(18,10,594,30),21,accent,true)
		_text(work,"Consulta los turnos y entregas disponibles  ›",Rect2(18,47,594,26),15,muted)
		y+=100
	y=_tabs([["all","TODO"],["weapon","ARMAS"],["cyberware","IMPLANTES"],["supplies","SUMINISTROS"]],ui.market_filter,"market_filter:",y)
	var count := 0
	for vendor: Dictionary in ui.snapshot.get("vendors",[]):
		if bool(vendor.darknet)!=dark or (not ui.subject.is_empty() and str(vendor.id)!=ui.subject): continue
		var offers: Array=[]
		for offer: Dictionary in vendor.get("offers",[]):
			if ui.market_filter=="supplies" and str(offer.get("category","")) not in ["material","consumable","tool","armor"]: continue
			if ui.market_filter in ["weapon","cyberware"] and str(offer.get("category",""))!=ui.market_filter: continue
			offers.append(offer)
		if offers.is_empty(): continue
		y=ui._section(str(vendor.name).replace("//"," "),str(vendor.get("location_name","")),y+10)
		var index := 0
		while index<offers.size():
			var row_height := 0.0
			for column in range(2):
				if index+column>=offers.size(): continue
				row_height=maxf(row_height,_offer(vendor,offers[index+column],column*330,y,dark))
			y+=row_height+18; index+=2; count+=2
	if count==0: y=ui._card("SIN PRODUCTOS EN ESTA CATEGORÍA","Prueba otro filtro. No se muestran artículos fuera de este catálogo.",y)
	ui._finish(y)

func _offer(vendor: Dictionary, offer: Dictionary, x: float, y: float, dark: bool) -> float:
	var title_height: float=ui._height(str(offer.name),282,20)
	var image_height := 172
	var height: float=116+image_height+title_height
	var action := "open:"+("darkproduct:" if dark else "product:")+str(vendor.id)+"~"+str(offer.item_id)
	var card := _navigation(action,Rect2(x,y,318,height))
	card.set_meta("product_card",true)
	var showcase := Control.new(); showcase.position=Vector2(12,12); showcase.size=Vector2(294,160); showcase.mouse_filter=Control.MOUSE_FILTER_IGNORE; card.add_child(showcase)
	showcase.draw.connect(func(): showcase.draw_rect(Rect2(Vector2.ZERO,showcase.size),Color("050709")))
	if offer.get("image")!=null: _contain(showcase,offer.image,Rect2(0,0,294,160))
	else:
		# A category mark is a fallback, not fabricated product photography.
		showcase.draw.connect(func():
			var points := PackedVector2Array([Vector2(121,58),Vector2(147,42),Vector2(173,58),Vector2(173,99),Vector2(147,115),Vector2(121,99),Vector2(121,58)])
			showcase.draw_polyline(points,Color(accent,0.65),2,true)
			showcase.draw_line(Vector2(121,58),Vector2(147,76),accent,1)
			showcase.draw_line(Vector2(147,76),Vector2(173,58),accent,1)
			showcase.draw_line(Vector2(147,76),Vector2(147,115),accent,1)
		)
	_text(card,str(offer.category_name).to_upper(),Rect2(18,18+image_height,282,23),12,muted)
	_text(card,str(offer.name),Rect2(18,48+image_height,282,title_height),20,ink,true)
	_text(card,_money(int(offer.price))+" CR",Rect2(18,57+image_height+title_height,282,30),21,accent,true)
	_text(card,"AGOTADO" if int(offer.stock)<1 else "%d disponibles" % int(offer.stock),Rect2(18,93+image_height+title_height,282,23),13,muted)
	return height

func _product() -> void:
	var vendor: Dictionary=ui._get_row("vendors",ui.subject.get_slice("~",0))
	var offer: Dictionary={}
	var dark := bool(vendor.get("darknet",false))
	if vendor.is_empty() or (dark and not bool(ui.snapshot.get("darknet_access",false))) or dark!=(ui.route=="darkproduct"):
		ui._notice("PRODUCTO NO DISPONIBLE","Vuelve al catálogo. Este enlace no concede acceso a un canal restringido."); return
	for value: Dictionary in vendor.get("offers",[]):
		if str(value.item_id)==ui.subject.get_slice("~",1): offer=value; break
	if offer.is_empty(): ui._notice("PRODUCTO NO DISPONIBLE","El producto no está en este catálogo."); return
	var y := _masthead(str(vendor.name).replace("//"," "),str(offer.name),str(offer.category_name)+" · "+str(vendor.get("location_name","")))
	if offer.get("image")!=null: _contain(ui.body,offer.image,Rect2(0,y,648,300)); y+=318
	_text(ui.body,_money(int(offer.price))+" CR",Rect2(0,y,648,42),29,accent,true); y+=55
	y+=_copy(ui.body,"Agotado" if int(offer.stock)<1 else "%d unidades disponibles" % int(offer.stock),0,y,648)+10
	if int(offer.get("neighborhood_discount",0))>0: y+=_copy(ui.body,"Precio con %d%% de respaldo del contacto incluido." % int(offer.neighborhood_discount),0,y,648)+10
	var definition: Dictionary=offer.get("definition",{})
	var description := str(offer.get("description",""))
	if description.is_empty():
		description={"weapon":"Se entrega una unidad utilizable en Equipo. Equípala desde Perfil antes de entrar en combate.","armor":"Protección para tu equipamiento. La compra no la equipa automáticamente.","cyberware":"Recibes el implante en Equipo. Necesitas una clínica para instalarlo; revisa su carga neural y compatibilidad.","tool":"Una herramienta que se entrega a tu inventario. Los servicios del vendedor no están incluidos.","material":"Componente de inventario para los procesos que lo requieren. Revisa cantidades antes de trabajar.","consumable":"Suministro entregado a tu inventario. Comprar no lo consume automáticamente."}.get(str(offer.category),"Entrega inmediata en Equipo.")
	y+=_copy(ui.body,description,0,y,648,18)+14
	var stats: Array=[]
	if definition.has("base_damage"): stats.append(["DAÑO BASE",str(int(definition.base_damage))])
	if definition.has("armor_penetration"): stats.append(["PENETRACIÓN",str(int(definition.armor_penetration))])
	if definition.has("load"): stats.append(["CARGA NEURAL",str(int(definition.load))])
	if definition.has("armor"): stats.append(["PROTECCIÓN",str(int(definition.armor))])
	if not stats.is_empty(): y=_metrics(stats,y)
	y=ui._card("CONDICIONES DE ENTREGA","Una unidad por compra, al precio confirmado. Se guarda en Equipo; no incluye reparación, instalación ni traslado. Sin cobros periódicos.",y)
	ui._control(ui.body,"confirm:buy_item:"+str(vendor.id)+":"+str(offer.item_id),"COMPRAR POR "+_money(int(offer.price))+" CR",Rect2(0,y,648,56),int(offer.stock)<1); y+=72
	ui._finish(y)
