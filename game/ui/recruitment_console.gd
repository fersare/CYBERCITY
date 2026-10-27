extends "res://ui/nexus_console.gd"

signal action_requested(action: String, params: Dictionary)
signal sound_requested(sound: StringName)
const ROLE_NAMES := {"netrunner":"NETRUNNER", "vanguard":"VANGUARDIA", "support":"APOYO", "infiltrator":"INFILTRACIÓN", "saboteur":"SABOTAJE", "scout":"EXPLORACIÓN", "striker":"ASALTO", "engineer":"INGENIERÍA", "marksman":"PRECISIÓN", "controller":"CONTROL", "guardian":"GUARDIÁN", "medic":"MEDICINA"}
const TABS := ["Corporativo", "Subterráneo", "Independiente", "Facciones"]
static var equipment_cache: Dictionary = {}
var view := "banner"
var inspected := ""
var batch: Array = []
var reward_index := 0
var sequence_time := 0.0
var phase := -1
var busy := false
var message := ""
var page_body: Control
var page_scroll: ScrollContainer
var motion_art: TextureRect
var art_origin := Vector2.ZERO
var trial: RecruitmentTrial
var trial_finished := false
var trial_label: Label
var sequence_label: Label
var delivery_ok := true
var previous_views: Array[String] = []
var balance_label: Label
var control_labels: Dictionary = {}

func setup(data: Dictionary, theme_palette: Dictionary) -> void:
	super.setup(data, theme_palette)
	plates = {}

func open(params: Dictionary = {}) -> void:
	previous_views.clear()
	if delivery_ok: message=""
	view = str(params.get("view", "banner"))
	inspected = str(params.get("id", ""))
	if is_instance_valid(canvas): _rebuild()

func refresh(data: Dictionary) -> void:
	snapshot = data
	if is_instance_valid(canvas) and not busy: _rebuild()

func _rebuild() -> void:
	for child in canvas.get_children():
		canvas.remove_child(child)
		child.queue_free()
	targets.clear()
	plates.clear()
	control_labels.clear()
	feedback = null
	motion_art = null
	page_body = null
	trial_label = null
	sequence_label = null
	_build_content()
	canvas.queue_redraw()

func _build_content() -> void:
	_label("RECRUITMENT", Rect2(30,85,440,40),29,ink,true)
	balance_label = _label("CIPHER  %s" % snapshot.get("account",{}).get("cipher",0),Rect2(429,29,250,24),17,primary)
	_control("cipher","CÓMO OBTENER",Rect2(484,65,196,60),14)
	_target("back",Rect2(78,1200,116,55))
	_target("hub",Rect2(298,1195,127,65))
	_target("notifications",Rect2(555,1200,83,55))
	targets.back.tooltip_text="Regresar"
	targets.hub.tooltip_text="Nexus"
	targets.notifications.tooltip_text="Notificaciones"
	if view == "banner": _banner()
	elif view == "sequence": _sequence()
	elif view == "reveal": _reveal()
	elif view == "results": _results()
	elif view == "trial": _trial_view()
	else:
		_start_scroll()
		match view:
			"details": _details()
			"history": _history()
			"collection": _collection()
			"character": _character()
			"weapon": _weapon()
			"cipher": _cipher()
			"currency_reward": _currency_reward()
	if not message.is_empty():
		_label(message,Rect2(38,1157,645,35),14,danger if not delivery_ok else primary)

func _banner_data() -> Dictionary:
	for banner: Dictionary in snapshot.get("banners",[]):
		if banner.banner_id == snapshot.get("selected_banner","banner_corporate"): return banner
	return {}

func _member(id: String) -> Dictionary:
	for member: Dictionary in snapshot.get("characters",[]):
		if member.character_id == id: return member
	return {}

func _recruit_art(id: String, bust := false) -> Texture2D:
	var art_id := id
	for banner: Dictionary in snapshot.get("banners",[]):
		if banner.get("protagonist","")==id: art_id=str(banner.get("figure_id",id))
	var source := VisualAssetRegistry.load_art("recruitment_figure",art_id)
	if source == null: source=VisualAssetRegistry.load_art("crew_card",id)
	if source == null: return null
	if not bust: return source
	var atlas := AtlasTexture.new()
	atlas.atlas = source
	atlas.region = Rect2(0,0,source.get_width(),source.get_height()*0.66)
	return atlas

func _background_art(id: String) -> Texture2D:
	var art_id := id
	for banner: Dictionary in snapshot.get("banners",[]):
		if banner.get("protagonist","")==id: art_id=str(banner.get("background_id",id))
	var source := VisualAssetRegistry.load_art("recruitment_background",art_id)
	if source!=null: return source
	var member := _member(id)
	for banner: Dictionary in snapshot.get("banners",[]):
		if banner.get("alignment","")==member.get("alignment",""):
			return VisualAssetRegistry.load_art("recruitment_background",str(banner.get("background_id",banner.featured[0])))
	return null

func _result_character(id: String) -> Texture2D:
	var source := VisualAssetRegistry.load_art("recruitment_figure",id)
	if source==null: source=VisualAssetRegistry.load_art("crew_card",id)
	if source==null: return null
	var atlas := AtlasTexture.new()
	atlas.atlas=source
	atlas.region=Rect2(0,0,source.get_width(),source.get_height()*0.35)
	return atlas

func _control(id: String, title: String, rect: Rect2, pixels := 15, accent: Color = Color.TRANSPARENT) -> void:
	plates[id] = rect
	_target(id,rect)
	targets[id].tooltip_text = title
	control_labels[id] = _label(title,Rect2(rect.position+Vector2(14,11),rect.size-Vector2(24,12)),pixels,primary if accent == Color.TRANSPARENT else accent)

func _banner() -> void:
	var banner := _banner_data()
	if banner.is_empty(): return
	var id := str(banner.featured[0])
	var member := _member(id)
	for i in range(4):
		var entry: Dictionary = snapshot.banners[i]
		_control("banner:"+str(entry.banner_id),TABS[i].to_upper(),Rect2(30+i*166,138,158,60),12,primary if entry.banner_id==banner.banner_id else ink)
	plates["hero"] = Rect2(30,206,656,592)
	_image(_background_art(id),Rect2(34,210,648,584))
	var veil := ColorRect.new()
	veil.color = Color(0.005,0.012,0.025,0.75)
	veil.position = Vector2(34,552)
	veil.size = Vector2(361,240)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.add_child(veil)
	motion_art = _image(_recruit_art(id,true),Rect2(350,210,332,584))
	art_origin = motion_art.position
	_label(str(banner.name).to_upper(),Rect2(52,573,301,66),27,ink,true)
	_label(str(member.get("name","")).to_upper(),Rect2(52,648,295,38),24,primary,true)
	_label("★ ★ ★ ★ ★  ·  "+str(ROLE_NAMES.get(member.get("role",""),"")),Rect2(52,692,320,25),13,Color("ebbb52"))
	_label(str(banner.description),Rect2(52,720,302,72),12,ink)
	_target("inspect:"+id,Rect2(385,219,291,563))
	var account: Dictionary = snapshot.account
	_label("DESTACADO  %02d / 50" % int(account.pity),Rect2(44,815,329,27),18,ink)
	_label("4★ O SUPERIOR  %02d / 10" % int(account.four_pity),Rect2(390,818,285,27),14,ink)
	_label("Al llegar a 50: "+str(member.name)+". Los contadores se comparten.",Rect2(44,864,620,26),13,muted)
	_label("Próximo 5★: destacado garantizado." if account.guaranteed_target else "5★: 55 % destacado. Si no sale, el siguiente está garantizado.",Rect2(44,902,620,35),13,primary)
	for i in range(4):
		_control(["details","history","collection","trial"][i],["DETALLES","HISTORIAL","COLECCIÓN","PRUEBA"][i],Rect2(30+i*166,953,158,60),14)
	if delivery_ok:
		_control("pull:1","TIRADA ×1     ◇ 100",Rect2(30,1058,314,76),19)
		_control("pull:10","TIRADA ×10   ◇ 1.000",Rect2(359,1058,327,76),19,Color("f078ae"))
	else: _control("retry","REINTENTAR ENTREGA · SIN COSTE",Rect2(30,1058,656,76),20,danger)

func _start_scroll() -> void:
	page_scroll = ScrollContainer.new()
	page_scroll.position = Vector2(36,141)
	page_scroll.size = Vector2(648,995)
	page_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	canvas.add_child(page_scroll)
	page_body = Control.new()
	page_body.custom_minimum_size = Vector2(625,995)
	page_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page_scroll.add_child(page_body)

func _text(value: String, rect: Rect2, pixels := 16, color: Color = Color.TRANSPARENT) -> Label:
	var label := _label(value,rect,pixels,ink if color==Color.TRANSPARENT else color,pixels>=22)
	canvas.remove_child(label)
	page_body.add_child(label)
	return label

func _page_image(texture: Texture2D, rect: Rect2, contain := true) -> TextureRect:
	var image := _image(texture,rect,contain)
	if image==null: return null
	canvas.remove_child(image)
	page_body.add_child(image)
	return image

func _page_panel(rect: Rect2, accent: Color = Color.TRANSPARENT) -> void:
	var panel := Control.new()
	panel.position=rect.position
	panel.size=rect.size
	panel.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var color := primary if accent==Color.TRANSPARENT else accent
	panel.draw.connect(func():
		var w := rect.size.x
		var h := rect.size.y
		var polygon := PackedVector2Array([Vector2(9,0),Vector2(w-9,0),Vector2(w,9),Vector2(w,h-9),Vector2(w-9,h),Vector2(9,h),Vector2(0,h-9),Vector2(0,9),Vector2(9,0)])
		panel.draw_colored_polygon(polygon,Color("041015"))
		panel.draw_polyline(polygon,Color(ink,0.44),1,true)
		panel.draw_line(Vector2(10,2),Vector2(60,2),color,2)
	)
	page_body.add_child(panel)

func _equipment_art(id: String) -> Texture2D:
	if equipment_cache.has(id): return equipment_cache[id]
	var source := VisualAssetRegistry.load_art("weapon",id)
	if source==null: return null
	var pixels := source.get_image()
	var lo := Vector2i(pixels.get_width(),pixels.get_height())
	var hi := Vector2i.ZERO
	# The old square specimens have opaque empty borders. Crop only at render
	# time so a panoramic weapon fills its slot without distortion or lost parts.
	var step := maxi(1,pixels.get_width()/256)
	for y in range(0,pixels.get_height(),step):
		for x in range(0,pixels.get_width(),step):
			var color := pixels.get_pixel(x,y)
			if color.a>0.05 and maxf(color.r,maxf(color.g,color.b))>0.055:
				lo.x=mini(lo.x,x)
				lo.y=mini(lo.y,y)
				hi.x=maxi(hi.x,x)
				hi.y=maxi(hi.y,y)
	var atlas := AtlasTexture.new()
	atlas.atlas=source
	var region := Rect2(Vector2(lo)-Vector2.ONE*(step+12),Vector2(hi-lo)+Vector2.ONE*(step*2+24))
	atlas.region=region.intersection(Rect2(Vector2.ZERO,source.get_size())) if hi.x>lo.x and hi.y>lo.y else Rect2(Vector2.ZERO,source.get_size())
	equipment_cache[id]=atlas
	return atlas

func _transparent_weapon(image: TextureRect) -> void:
	if image==null: return
	var shader := Shader.new()
	shader.code="shader_type canvas_item; void fragment(){vec4 p=texture(TEXTURE,UV); float v=max(p.r,max(p.g,p.b)); p.a*=smoothstep(0.015,0.09,v); COLOR=p;}"
	var material := ShaderMaterial.new()
	material.shader=shader
	image.material=material

func _page_button(id: String, title: String, rect: Rect2, pixels := 15) -> void:
	var button := Button.new()
	button.name = "Page_"+id.replace(":","_")
	button.position = rect.position
	button.size = rect.size
	button.tooltip_text = title
	for state: String in ["normal","hover","focus","pressed","disabled"]:
		button.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	button.draw.connect(func():
		var w := button.size.x
		var h := button.size.y
		var outline := PackedVector2Array([Vector2(8,0),Vector2(w-8,0),Vector2(w,8),Vector2(w,h-8),Vector2(w-8,h),Vector2(8,h),Vector2(0,h-8),Vector2(0,8),Vector2(8,0)])
		var active := button.has_focus() or button.is_hovered() or button.is_pressed()
		button.draw_colored_polygon(outline,Color("051015"))
		button.draw_polyline(outline,ink if active else Color(primary,0.55),2 if active else 1,true)
		button.draw_line(Vector2(9,2),Vector2(47,2),primary,2)
		if active: button.draw_line(Vector2(12,h-3),Vector2(w-12,h-3),primary,2)
	)
	var caption := _label(title,Rect2(12,5,rect.size.x-24,rect.size.y-10),pixels,primary)
	canvas.remove_child(caption)
	caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	caption.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	button.add_child(caption)
	button.pressed.connect(_activate.bind(id))
	page_body.add_child(button)

func _details() -> void:
	_page_panel(Rect2(0,0,618,307))
	_page_panel(Rect2(0,317,618,518))
	_text("PROBABILIDADES BASE",Rect2(8,8,610,38),25,primary)
	var rows := [["Personaje 5★","1,5 %"],["Personaje 4★","8 %"],["Arma 4★","4 %"],["Personaje 3★","16,5 %"],["Arma 3★","60 %"],["Credits: 100, 200 o 300","10 %"]]
	for i in range(rows.size()):
		_text(rows[i][0],Rect2(8,62+i*41,460,36),17)
		_text(rows[i][1],Rect2(506,62+i*41,110,36),19,primary)
	_text("GARANTÍAS COMPARTIDAS",Rect2(8,330,610,38),23,primary)
	_text("4★ o superior cada 10 tiradas sin uno. Personaje destacado en la 50 desde el último destacado. Armas, Credits y otros personajes no reinician ese contador.\n\nLa tasa de 5★ aumenta desde la tirada 40. Antes de la 50: 55 % destacado / 45 % otros 5★; perder garantiza el siguiente 5★ destacado. Cambiar de banner conserva todo.\n\nIniciación: personaje de al menos 4★ en 10, 5★ en 30 y destacado en 50. Nunca rebaja un premio superior.\n\nEntre los 4★, el acompañante del banner tiene 50 %; los otros tres comparten el resto. Los 3★ y armas de igual rareza tienen igual peso. Credits: tres cantidades equiprobables.\n\nDuplicados: Neural Link hasta 5; después, 20 Black Credits. Cada arma crea una copia utilizable. No hay refinamiento.",Rect2(8,382,602,453),16)
	var account: Dictionary = snapshot.account
	var next := int(account.pity)+1
	var rates: Dictionary = snapshot.get("next_rates",{})
	var chance := float(rates.get("character5",0.015))
	_text("PRÓXIMA TIRADA",Rect2(8,854,610,32),22,primary)
	_text("5★: %s · Garantía 4★: %s · Iniciación: %d/50" % ["DESTACADO GARANTIZADO" if next>=50 else ("%.1f %%" % (chance*100)), "ACTIVA" if int(account.four_pity)>=9 else "NO ACTIVA",mini(50,int(account.beginner_count))],Rect2(8,899,610,70),15)
	var next_text := "Tasas actuales: "
	for pair in [["character5","personaje 5★"],["character4","personaje 4★"],["weapon4","arma 4★"],["character3","personaje 3★"],["weapon3","arma 3★"],["credits","Credits"]]:
		next_text += "%s %.2f %%  ·  " % [pair[1],float(rates.get(pair[0],0))*100]
	_text(next_text.trim_suffix("  ·  "),Rect2(8,980,606,114),15,muted)
	var y := 1125.0
	_text("CATÁLOGO DE PERSONAJES",Rect2(8,y,610,36),23,primary)
	y += 55
	for member: Dictionary in snapshot.characters:
		_page_image(_recruit_art(str(member.character_id),true),Rect2(8,y,100,127))
		_text(str(member.name).to_upper(),Rect2(123,y+8,480,32),20)
		var featured: Array = _banner_data().get("featured",[])
		var status := " · DESTACADO" if featured.size()>0 and featured[0]==member.character_id else (" · ACOMPAÑANTE 50 %" if featured.size()>1 and featured[1]==member.character_id else "")
		_text("%d★ · %s%s" % [int(member.rarity),ROLE_NAMES.get(member.role,""),status],Rect2(123,y+44,480,28),15,muted)
		_page_button("inspect:"+str(member.character_id),"VER FICHA",Rect2(124,y+83,468,42))
		y += 145
	_text("ARMAS DISPONIBLES",Rect2(8,y,610,38),23,primary)
	y += 52
	for weapon: Dictionary in snapshot.weapons:
		_transparent_weapon(_page_image(_equipment_art(str(weapon.weapon_id)),Rect2(8,y,155,100)))
		_text("%s · %d★" % [str(weapon.name),int(weapon.recruitment_rarity)],Rect2(180,y+5,425,39),17)
		_page_button("weapon:"+str(weapon.weapon_id),"VER ARMA",Rect2(181,y+51,411,43))
		y += 121
	page_body.custom_minimum_size.y = y+30

func _character() -> void:
	var member := _member(inspected)
	if member.is_empty(): return
	_page_image(_background_art(inspected),Rect2(8,4,606,448),false)
	_page_image(_recruit_art(inspected,true),Rect2(130,4,480,448),false)
	_page_panel(Rect2(0,460,618,115))
	_text(str(member.name).to_upper(),Rect2(8,469,606,48),34,primary)
	_text("%d★ · %s" % [int(member.rarity),ROLE_NAMES.get(member.role,"")],Rect2(8,527,606,32),19,Color("ebbb52"))
	_page_panel(Rect2(0,589,302,239))
	_text("HISTORIA",Rect2(12,601,278,34),23,primary)
	_text(str(member.bio),Rect2(12,647,278,167),16)
	_page_panel(Rect2(316,589,302,239))
	var stats := RecruitmentTrial.profile(member)
	_text("ATRIBUTOS",Rect2(328,601,278,34),23,primary)
	var attributes := [["VIDA",stats.hp],["ENERGÍA",stats.stamina],["ARMADURA",stats.armor],["DAÑO BASE",stats.damage]]
	for index in range(attributes.size()):
		_text("%s   %d" % attributes[index],Rect2(328,647+index*34,278,29),16)
	_text(RecruitmentTrial.damage_name(stats.damage_type).to_upper(),Rect2(328,788,278,28),14,muted)
	var y := 846.0
	for entry in [["attack","ATAQUE"],["skill","HABILIDAD"],["ultimate","DEFINITIVA"]]:
		_page_panel(Rect2(0,y,302,194))
		_text(entry[1],Rect2(12,y+12,278,24),13,muted)
		_text(str(member.get(entry[0],"")),Rect2(12,y+43,278,53),19)
		_text(RecruitmentTrial.ability_description(member,entry[0]),Rect2(12,y+105,278,78),14,muted)
		y+=208
	_page_panel(Rect2(316,846,302,146))
	_text("PASIVA",Rect2(328,858,278,33),22,primary)
	_text(str(member.passive),Rect2(328,907,278,69),18)
	_page_panel(Rect2(316,1006,302,146))
	_text("RASGO DE CAMPO",Rect2(328,1018,278,33),19,primary)
	_text(str(member.field_trait),Rect2(328,1067,278,69),18)
	var owned: Dictionary = snapshot.account.roster.get(inspected,{})
	_page_panel(Rect2(316,1166,302,186))
	_text("NEURAL LINK",Rect2(328,1178,278,34),23,primary)
	_text("%d / 5" % int(owned.get("neural_link",0)),Rect2(328,1220,278,34),21,ink)
	_text("SIN OBTENER" if owned.is_empty() else "EN COLECCIÓN",Rect2(328,1316,278,26),14,muted)
	var links := Control.new()
	links.position=Vector2(328,1281)
	links.size=Vector2(278,20)
	links.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var link_level := int(owned.get("neural_link",0))
	links.draw.connect(func():
		for index in range(5):
			var point := Vector2(10+index*63,10)
			links.draw_circle(point,7,primary if index<link_level else Color("142229"))
			links.draw_arc(point,7,0,TAU,24,ink,1,true)
			if index<4: links.draw_line(point+Vector2(8,0),point+Vector2(55,0),Color(primary,0.4),1)
	)
	page_body.add_child(links)
	_page_button("trial:"+inspected,"PRUEBA GRATUITA",Rect2(8,y+8,606,66),20)
	if not owned.is_empty():
		_page_button("crew:"+inspected,"RETIRAR DEL CREW" if snapshot.get("crew",[]).has(inspected) else "AÑADIR AL CREW",Rect2(8,y+90,606,66),20)
	page_body.custom_minimum_size.y = y+179

func _weapon() -> void:
	for weapon: Dictionary in snapshot.weapons:
		if weapon.weapon_id != inspected: continue
		_transparent_weapon(_page_image(_equipment_art(inspected),Rect2(8,20,606,376)))
		_page_panel(Rect2(0,426,618,512))
		_text(str(weapon.name).to_upper(),Rect2(8,437,606,57),29,primary)
		var quality := str({"civilian":"CIVIL","professional":"PROFESIONAL","security":"SEGURIDAD","military":"MILITAR","prototype":"PROTOTIPO","experimental":"EXPERIMENTAL"}.get(weapon.quality,weapon.quality))
		_text("%d★ · %s" % [int(weapon.recruitment_rarity),quality],Rect2(8,508,606,35),18)
		_text("Daño: %d\nPenetración: %d\nImpacto: %d\nCoste de energía: %d\nTipo: %s\n\nCada copia se entrega a Equipo. La rareza de Recruitment no cambia sus estadísticas." % [weapon.base_damage,weapon.armor_penetration,weapon.impact,weapon.stamina_cost,RecruitmentTrial.damage_name(weapon.damage_type)],Rect2(8,577,606,339),19)

func _history() -> void:
	_text("HISTORIAL",Rect2(8,8,606,42),28,primary)
	var y := 69.0
	for entry: Dictionary in snapshot.account.history:
		var date := Time.get_datetime_string_from_unix_time(int(entry.timestamp)).replace("T"," ")
		var pulls: Array = entry.get("pulls",[])
		var banner_id := str(Dictionary(pulls[0]).get("banner_id","")) if not pulls.is_empty() else ""
		var banner_title := ""
		for banner: Dictionary in snapshot.banners:
			if banner.banner_id==banner_id: banner_title=str(banner.name)
		_text(date+"  ·  ◇ "+str(entry.cost)+"\n"+banner_title,Rect2(8,y,606,59),16)
		y += 71
		for reward: Dictionary in entry.get("pulls",[]):
			var type := str(reward.get("type","character"))
			var id := str(reward.get("definition_id",reward.get("character_id","")))
			_text("%s · %d★ · %s" % [_reward_name(reward),int(reward.get("rarity",3)),_conversion(reward)],Rect2(15,y,599,59),15)
			if type!="credits": _page_button(("inspect:" if type=="character" else "weapon:")+id,"VER DETALLE",Rect2(15,y+62,591,37),13)
			y += 113 if type!="credits" else 72
		y += 24
	if y==69: _text("Todavía no has realizado tiradas.",Rect2(8,y,606,63),19,muted)
	page_body.custom_minimum_size.y=maxf(995,y+30)

func _collection() -> void:
	_text("COLECCIÓN",Rect2(8,8,606,42),28,primary)
	var y := 70.0
	for member: Dictionary in snapshot.characters:
		var owned: Dictionary = snapshot.account.roster.get(member.character_id,{})
		_page_panel(Rect2(0,y-7,618,209))
		_page_image(_recruit_art(str(member.character_id),true),Rect2(8,y,156,197))
		_text(str(member.name).to_upper(),Rect2(181,y+18,420,47),23)
		_text("%d★ · %s" % [int(member.rarity), "SIN OBTENER" if owned.is_empty() else "NEURAL LINK %d/5" % int(owned.neural_link)],Rect2(181,y+77,420,36),15,muted)
		_page_button("inspect:"+str(member.character_id),"VER FICHA",Rect2(181,y+130,414,55))
		y += 224
	page_body.custom_minimum_size.y=y+30

func _cipher() -> void:
	var featured := str(_banner_data().get("featured",["crew_iris_vale"])[0])
	_page_panel(Rect2(0,0,618,405))
	_page_image(_background_art(featured),Rect2(299,4,313,336),false)
	_page_image(_recruit_art(featured,true),Rect2(303,4,309,336),false)
	_text("CÓMO OBTENER\nCIPHER",Rect2(14,16,282,67),26,primary)
	_text("Cipher paga tiradas. Credits compra bienes de la ciudad.",Rect2(14,98,278,73),16,muted)
	var crystal := Control.new()
	crystal.position=Vector2(70,180)
	crystal.size=Vector2(151,129)
	crystal.mouse_filter=Control.MOUSE_FILTER_IGNORE
	crystal.draw.connect(func():
		var center := Vector2(76,62)
		var outline := PackedVector2Array([center+Vector2(0,-55),center+Vector2(52,-16),center+Vector2(42,39),center+Vector2(0,61),center+Vector2(-42,39),center+Vector2(-52,-16),center+Vector2(0,-55)])
		crystal.draw_colored_polygon(outline,Color(primary,0.09))
		crystal.draw_polyline(outline,primary,2,true)
		for offset in [Vector2(0,-55),Vector2(52,-16),Vector2(42,39),Vector2(0,61),Vector2(-42,39),Vector2(-52,-16)]:
			crystal.draw_line(center,center+offset,Color(primary,0.58),1.2)
		crystal.draw_circle(center,4,ink)
	)
	page_body.add_child(crystal)
	_text(str(snapshot.account.cipher),Rect2(20,326,266,66),46,ink)
	_text("CREDITS   %d" % int(snapshot.get("credits",0)),Rect2(322,343,280,33),19,ink)
	_text("BLACK CREDITS  %d" % int(snapshot.account.black_credits),Rect2(322,381,280,22),12,muted)
	var rows := [
		["MISIONES",100,"Primera vez por misión y cuenta.","crew_rook_ash"],
		["PRUEBAS",50,"Primer triunfo con cada compañero.","crew_iris_vale"],
		["PROGRESIÓN",200,"Cada múltiplo de cinco niveles.","crew_kael_orbit"],
		["ACTIVIDAD DIARIA",100,"Dos categorías distintas al día.","crew_vesper_kade"]
	]
	var mission_claims := 0
	var trial_claims := 0
	var next_level := 5
	for key: String in snapshot.account.cipher_sources:
		if key.begins_with("mission:"): mission_claims+=1
		elif key.begins_with("trial:"): trial_claims+=1
	while Dictionary(snapshot.account.cipher_sources).has("level:"+str(next_level)): next_level+=5
	var daily: Dictionary = snapshot.account.daily
	var today := CipherEconomyService.local_date()
	var categories: Array = daily.get("categories",[]) if str(daily.get("date",""))==today else []
	var paid := Dictionary(snapshot.account.cipher_sources).has("daily:"+today)
	var metrics := ["%d misiones recompensadas" % mission_claims,"%d / 12 pruebas recompensadas" % trial_claims,("Todos los hitos recibidos" if next_level>int(snapshot.get("level_cap",60)) else "Nivel %d / hito %d" % [int(snapshot.get("level",1)),next_level]),"%d / 2 categorías" % mini(2,categories.size())]
	for index in range(rows.size()):
		var row: Array = rows[index]
		var x := 2.0+(index%2)*315
		var y := 431.0+floori(index/2.0)*222
		_page_panel(Rect2(x,y,300,204))
		_page_image(VisualAssetRegistry.load_art("recruitment_background",row[3]),Rect2(x+8,y+8,284,75),false)
		_text(row[0],Rect2(x+12,y+91,220,26),17,primary)
		_text("+%d" % row[1],Rect2(x+219,y+90,70,31),19,ink)
		_text(row[2],Rect2(x+12,y+126,275,44),14)
		_text(metrics[index],Rect2(x+12,y+177,275,22),12,primary)
	_page_panel(Rect2(0,895,618,147))
	_text("ACTIVIDAD  %d / 2" % mini(2,categories.size()),Rect2(12,910,592,33),23,primary)
	_text("RECOMPENSA RECIBIDA" if paid else "EN PROGRESO · "+today,Rect2(12,952,592,25),14,muted)
	for index in range(3):
		var key: String = ["travel","combat","purchase"][index]
		var title: String = ["VIAJE","VICTORIA","COMPRA"][index]
		_text(("✓ " if categories.has(key) else "○ ")+title,Rect2(12+index*203,996,197,28),15,primary if categories.has(key) else muted)
	_text("Sin rachas ni pérdida por ausencia. Compartido entre vidas. No hay dinero real ni conversión de Credits. Black Credits conserva su función de excedentes.",Rect2(8,1068,602,97),16,muted)
	if str(daily.get("date",""))>today:
		_text("El reloj ha retrocedido: la actividad vuelve a estar disponible desde "+str(daily.date)+".",Rect2(8,1178,602,74),16,danger)
	var source_y := 1277.0
	_text("RECOMPENSAS RECIBIDAS",Rect2(8,source_y,606,38),22,primary)
	source_y += 51
	for id: String in snapshot.account.cipher_sources:
		var source: Dictionary = snapshot.account.cipher_sources[id]
		var title := "Misión completada"
		if id.begins_with("trial:"): title="Prueba de "+str(_member(id.trim_prefix("trial:")).get("name","compañero"))
		elif id.begins_with("level:"): title="Nivel "+id.trim_prefix("level:")
		elif id.begins_with("daily:"): title="Actividad "+id.trim_prefix("daily:")
		_text("%s   +%d" % [title,int(source.amount)],Rect2(8,source_y,606,44),14)
		source_y += 49
	page_body.custom_minimum_size.y=source_y+30

func show_roll(result: Dictionary, delivered: bool) -> void:
	busy = false
	if not result.get("ok",false):
		message = "Cipher insuficiente." if result.get("code","")=="insufficient_cipher" else "No se pudo guardar la tirada. No se ha cobrado."
		sound_requested.emit(&"terminal_reject")
		_rebuild()
		return
	batch = result.get("pulls",[]).duplicate(true)
	delivery_ok = delivered
	message = "" if delivered else "Premios pendientes: reintenta la entrega sin volver a pagar."
	if batch.is_empty():
		message = "Esta operación ya fue procesada."
		_rebuild()
		return
	reward_index = 0
	view = "sequence"
	sequence_time = 0
	phase = -1
	_rebuild()

func _sequence() -> void:
	_label("GASTO CONFIRMADO   ◇ %d" % (batch.size()*100),Rect2(66,189,588,37),17,ink)
	sequence_label = _label("CONECTANDO",Rect2(66,862,588,61),31,primary,true)
	_label("Señal en curso. Omitir muestra todos los resultados.",Rect2(62,958,600,50),16,muted)
	_control("skip","OMITIR",Rect2(160,1078,400,62),20)

func _reveal() -> void:
	if batch.is_empty(): return
	var reward: Dictionary = batch[reward_index]
	if reward.get("type","")=="character":
		var id := str(reward.definition_id)
		_image(_background_art(id),Rect2(35,149,647,649))
		if VisualAssetRegistry.exists("recruitment_figure",id): motion_art=_image(_recruit_art(id),Rect2(78,159,565,640),true)
		else: motion_art=_image(_recruit_art(id,true),Rect2(35,149,647,649))
		art_origin=motion_art.position
	elif reward.type=="weapon":
		motion_art=_image(_equipment_art(str(reward.definition_id)),Rect2(60,228,602,455),true)
		_transparent_weapon(motion_art)
		art_origin=motion_art.position
	else:
		_label("⬡",Rect2(233,335,300,216),144,primary)
		_label("%d CREDITS" % int(reward.quantity),Rect2(87,627,559,77),42,ink,true)
	_label("★ ".repeat(int(reward.rarity)) if reward.type!="credits" else "RECOMPENSA COMÚN",Rect2(52,812,600,45),25,_rarity(int(reward.rarity)))
	_label(_reward_name(reward).to_upper(),Rect2(52,876,620,83),35,ink,true)
	_label(_conversion(reward),Rect2(52,974,618,56),18,primary)
	_control("next","CONTINUAR  ›",Rect2(354,1066,332,73),21)
	_control("reward_detail","DETALLES",Rect2(30,1066,308,73),18)
	if is_instance_valid(motion_art):
		motion_art.modulate.a=0
		create_tween().tween_property(motion_art,"modulate:a",1.0,0.12 if reduced else 0.24)

func _results() -> void:
	_label("%d RECOMPENSAS" % batch.size(),Rect2(40,145,637,43),29,ink,true)
	for i in range(batch.size()):
		var r: Dictionary = batch[i]
		var x := 30.0+(i%2)*334
		var y := 212.0+floori(i/2.0)*163
		plates["result:"+str(i)] = Rect2(x,y,322,151)
		_target("result:"+str(i),plates["result:"+str(i)])
		if r.type=="character":
			_image(_result_character(str(r.definition_id)),Rect2(x+158,y+5,156,113))
			_label(_reward_name(r).to_upper(),Rect2(x+14,y+47,145,65),17,ink)
		elif r.type=="weapon": _transparent_weapon(_image(_equipment_art(str(r.definition_id)),Rect2(x+39,y+9,267,77),true))
		else: _label("⬡  %d" % int(r.quantity),Rect2(x+84,y+27,218,56),28,primary)
		_label("%02d · %d★" % [i+1,int(r.rarity)],Rect2(x+14,y+8,101,23),13,_rarity(int(r.rarity)))
		if r.type!="character": _label(_reward_name(r).to_upper(),Rect2(x+14,y+90,295,29),16,ink)
		_label(_conversion(r),Rect2(x+14,y+124,299,22),10,muted)
	_control("done","CONTINUAR",Rect2(30,1051,322,81),23)
	_control("history","VER HISTORIAL",Rect2(367,1051,319,81),17)

func _reward_name(reward: Dictionary) -> String:
	if reward.get("type","character")=="credits": return str(reward.get("quantity",0))+" Credits"
	var id := str(reward.get("definition_id",reward.get("character_id","")))
	if reward.get("type","character")=="character": return str(_member(id).get("name",id))
	for weapon: Dictionary in snapshot.weapons:
		if weapon.weapon_id==id: return str(weapon.name)
	return id

func _conversion(reward: Dictionary) -> String:
	var conversion: Dictionary = reward.get("conversion",{})
	if not conversion.is_empty():
		if conversion.get("type","")=="neural_link": return "DUPLICADO · NEURAL LINK %d/5" % int(conversion.level)
		return "DUPLICADO · +20 BLACK CREDITS"
	if reward.get("type","character")=="credits": return "CRÉDITOS RECIBIDOS" if delivery_ok else "ENTREGA PENDIENTE"
	if reward.get("type","character")=="weapon": return "NUEVA COPIA EN EQUIPO" if delivery_ok else "ENTREGA PENDIENTE"
	return "NUEVO COMPAÑERO" if not reward.get("duplicate",false) else "DUPLICADO"

func _rarity(tier: int) -> Color:
	return Color("eac158") if tier==5 else (Color("cf75e8") if tier==4 else primary)

func _trial_view() -> void:
	if trial==null: return
	_image(_recruit_art(str(trial.character.character_id)),Rect2(57,188,345,518),true)
	_label("PRUEBA · "+str(trial.character.name),Rect2(40,145,637,37),23,primary)
	_label("RIVAL DE ENTRENAMIENTO",Rect2(410,298,244,88),23,ink,true)
	trial_label=_label("",Rect2(42,729,638,92),20,ink)
	_label("No consume salud, munición, objetos ni tiempo de tu vida.",Rect2(42,838,638,46),15,muted)
	var commands := ["trial_attack_0","trial_attack_1","trial_attack_2","training_dodge","training_block"]
	for i in range(5):
		var title: String = str(trial.character.get(["attack","skill","ultimate"][i],"")) if i<3 else ["ESQUIVAR","BLOQUEAR"][i-3]
		_control("combat:"+commands[i],title.to_upper(),Rect2(30+(i%2)*334,907+floori(i/2.0)*75,322,65),14)
	_control("trial_restart","REINICIAR",Rect2(364,1057,322,65),16)

func _activate(id: String) -> void:
	if id.begins_with("pull:") and (view!="banner" or not delivery_ok): return
	if delivery_ok and not (id.begins_with("crew:") or id.begins_with("combat:") or id.begins_with("pull:") or id=="retry"): message=""
	if id in ["hub","notifications"]:
		navigate.emit(StringName(id))
		return
	if id=="back":
		if view=="banner": navigate.emit(&"back")
		else:
			busy=false
			view=previous_views.pop_back() if not previous_views.is_empty() else "banner"
			trial=null
			_rebuild()
		return
	if busy: return
	sound_requested.emit(&"terminal_contact")
	if id.begins_with("banner:"):
		action_requested.emit("banner",{"id":id.trim_prefix("banner:")})
	elif id.begins_with("pull:"):
		busy=true
		action_requested.emit("pull",{"count":int(id.trim_prefix("pull:"))})
	elif id=="retry": action_requested.emit("retry",{})
	elif id=="skip": view="results"; _rebuild()
	elif id in ["done","cipher","details","history","collection"]:
		view="banner" if id=="done" else id
		_rebuild()
	elif id.begins_with("inspect:"): previous_views.append(view); inspected=id.trim_prefix("inspect:"); view="character"; _rebuild()
	elif id.begins_with("weapon:"): previous_views.append(view); inspected=id.trim_prefix("weapon:"); view="weapon"; _rebuild()
	elif id.begins_with("result:"): previous_views.append(view); reward_index=int(id.trim_prefix("result:")); view="reveal"; _rebuild()
	elif id=="reward_detail":
		var r: Dictionary = batch[reward_index]
		previous_views.append(view)
		if r.type=="credits": view="currency_reward"
		else:
			inspected=str(r.definition_id)
			view="character" if r.type=="character" else "weapon"
		_rebuild()
	elif id=="next":
		reward_index+=1
		if reward_index>=batch.size(): view="results" if batch.size()>1 else "banner"
		else: view="reveal"
		_rebuild()
	elif id=="trial" or id.begins_with("trial:") or id=="trial_restart":
		if id=="trial": inspected=str(_banner_data().featured[0])
		elif id.begins_with("trial:"): inspected=id.trim_prefix("trial:")
		trial=RecruitmentTrial.new(_member(inspected))
		trial_finished=false
		view="trial"
		_rebuild()
	elif id.begins_with("combat:") and trial!=null:
		var result := trial.command(id.trim_prefix("combat:"))
		if not result.get("ok",false): message="La habilidad aún no está disponible."
	elif id.begins_with("crew:"): action_requested.emit("crew",{"id":id.trim_prefix("crew:")})

func _process(delta: float) -> void:
	super._process(delta)
	if is_instance_valid(balance_label): balance_label.text="CIPHER  %s" % snapshot.get("account",{}).get("cipher",0)
	if is_instance_valid(motion_art) and not reduced: motion_art.position=art_origin+Vector2(sin(elapsed*0.4)*2,cos(elapsed*0.5)*1.5)
	if view=="sequence":
		sequence_time+=delta
		var duration := 0.32 if reduced else 6.0
		var next_phase := mini(3,floori(sequence_time/duration*4))
		if next_phase!=phase:
			phase=next_phase
			sound_requested.emit([&"terminal_contact",&"terminal_contact",&"terminal_validate",&"terminal_validate"][phase])
			if is_instance_valid(sequence_label): sequence_label.text=["CONECTANDO","BUSCANDO SEÑAL","SEÑAL IDENTIFICADA","ENLACE AUTORIZADO"][phase]
		if sequence_time>=duration:
			view="reveal"
			_rebuild()
	if view=="trial" and trial!=null:
		trial.advance(delta)
		var player := trial.simulator.actor("trial_player")
		var enemy := trial.simulator.actor("trial_enemy")
		for action: String in ["trial_attack_0","trial_attack_1","trial_attack_2","training_dodge","training_block"]:
			var id: String = "combat:"+action
			if not targets.has(id): continue
			var definition := trial.simulator.data.action(action)
			var ready := not trial.simulator.resolved and player.state in [CombatActorState.STATE_IDLE,CombatActorState.STATE_BLOCK] and player.stamina>=float(definition.get("stamina_cost",0)) and int(player.cooldowns.get(action,0))<=0
			if action in ["trial_attack_1","trial_attack_2"] and trial.character.role in ["support","medic","engineer"]:
				ready=ready and player.state==CombatActorState.STATE_IDLE
			targets[id].disabled=not ready
			if control_labels.has(id): control_labels[id].modulate.a=1.0 if ready else 0.4
		if is_instance_valid(trial_label):
			trial_label.text="VIDA %d/%d · ENERGÍA %d/%d\nRIVAL %d/%d · %s" % [player.hp,player.max_hp,int(player.stamina),int(player.max_stamina),enemy.hp,enemy.max_hp, "VICTORIA" if trial.simulator.outcome=="victory" else ("DERROTA" if trial.simulator.resolved else "EN COMBATE")]
		if trial.simulator.resolved and not trial_finished:
			trial_finished=true
			if trial.simulator.outcome=="victory": action_requested.emit("trial_win",{"id":inspected})

func _draw_activation() -> void:
	pass

func _draw_console() -> void:
	canvas.draw_rect(Rect2(0,0,720,1280),Color("010609"))
	_frame(Rect2(12,12,690,1248),ink)
	_draw_wordmark()
	canvas.draw_line(Vector2(30,128),Vector2(686,128),Color(ink,0.3),1)
	for id: String in plates:
		var accent := danger if id.begins_with("pull:10") else primary
		if id.begins_with("result:") and not batch.is_empty(): accent=_rarity(int(batch[int(id.trim_prefix("result:"))].rarity))
		_frame(plates[id],accent,hot_id==id or focus_id==id or id=="banner:"+str(snapshot.get("selected_banner","")))
	_draw_navigation_rail()
	var emblem := Vector2(410,42)
	canvas.draw_polyline(PackedVector2Array([emblem+Vector2(0,-12),emblem+Vector2(11,0),emblem+Vector2(0,12),emblem+Vector2(-11,0),emblem+Vector2(0,-12)]),primary,1.5,true)
	canvas.draw_polyline(PackedVector2Array([emblem+Vector2(0,-5),emblem+Vector2(5,0),emblem+Vector2(0,5),emblem+Vector2(-5,0),emblem+Vector2(0,-5)]),ink,1,true)
	canvas.draw_line(emblem+Vector2(-16,0),emblem+Vector2(-11,0),primary,1)
	canvas.draw_line(emblem+Vector2(11,0),emblem+Vector2(16,0),primary,1)
	if view=="banner":
		var account: Dictionary = snapshot.account
		_bar(Rect2(44,852,320,4),float(account.pity)/50.0,Color("cf75e8"),25)
		_bar(Rect2(390,852,280,4),float(account.four_pity)/10.0,primary,10)
	if view=="reveal" and not batch.is_empty() and batch[reward_index].type!="character":
		var accent := _rarity(int(batch[reward_index].rarity))
		_panel_field(Rect2(34,153,648,641),accent,49)
		var center := Vector2(360,472)
		for radius in [186.0,217.0,251.0]:
			canvas.draw_arc(center,radius,elapsed*0.09,elapsed*0.09+PI*1.7,100,Color(accent,0.18),1,true)
		for point in [Vector2(63,221),Vector2(657,221),Vector2(63,740),Vector2(657,740)]:
			canvas.draw_line(point,point+Vector2(0,14),accent,1)
	if view=="sequence":
		var highest := 2
		for reward: Dictionary in batch: highest=maxi(highest,int(reward.rarity))
		var accent := _rarity(highest) if phase>=2 else primary
		var center := Vector2(360,505)
		for ring in range(4):
			var radius := 74.0+ring*37
			var angle := elapsed*(0.21 if ring%2==0 else -0.29)
			canvas.draw_arc(center,radius,angle,angle+PI*1.7,96,Color(accent,0.78-ring*0.15),1.5,true)
		for i in range(24):
			var a := TAU*i/24.0
			var offset := 165+fmod(elapsed*21+i*7,65)
			canvas.draw_line(center+Vector2.from_angle(a)*offset,center+Vector2.from_angle(a)*(offset+10),Color(accent,0.32),1)
		_bar(Rect2(126,788,468,7),sequence_time/(0.32 if reduced else 6.0),accent,30)
	if view=="trial" and trial!=null:
		var enemy := trial.simulator.actor("trial_enemy")
		var center := Vector2(533,480)
		canvas.draw_arc(center,74,0,TAU,80,Color(primary,0.3),1,true)
		canvas.draw_arc(center,81,-PI/2,-PI/2+TAU*float(enemy.hp)/enemy.max_hp,80,danger,3,true)
		for angle in [0.0,PI/2,PI,PI*1.5]:
			var offset := Vector2.from_angle(angle)
			canvas.draw_line(center+offset*57,center+offset*92,ink,1)
		var actor := trial.simulator.actor("trial_player")
		_bar(Rect2(52,703,314,5),float(actor.hp)/actor.max_hp,primary)
		_bar(Rect2(425,590,222,5),float(enemy.hp)/enemy.max_hp,danger)
		if enemy.state in [CombatActorState.STATE_STARTUP,CombatActorState.STATE_ACTIVE]:
			canvas.draw_line(Vector2(437,635),Vector2(645,635),danger,2)
		var flash := float(palette.get("flash_intensity",0.5))
		if actor.state==CombatActorState.STATE_ACTIVE and not reduced and flash>0:
			canvas.draw_line(Vector2(293,530),center,Color(primary,0.5*flash),1.5)

func _draw_navigation_rail() -> void:
	canvas.draw_line(Vector2(17,1190),Vector2(296,1190),Color("49616b"),1)
	canvas.draw_line(Vector2(428,1190),Vector2(697,1190),Color("49616b"),1)
	canvas.draw_polyline(PackedVector2Array([Vector2(199,1239),Vector2(254,1239),Vector2(289,1208)]),primary,2,true)
	canvas.draw_polyline(PackedVector2Array([Vector2(434,1208),Vector2(468,1239),Vector2(547,1239)]),primary,2,true)
	for entry in [["back",Rect2(78,1200,116,55)],["hub",Rect2(298,1195,127,65)],["notifications",Rect2(555,1200,83,55)]]:
		_frame(entry[1],primary,hot_id==entry[0] or focus_id==entry[0])
	canvas.draw_polyline(PackedVector2Array([Vector2(109,1212),Vector2(94,1227),Vector2(109,1242)]),ink,3,true)
	canvas.draw_line(Vector2(96,1227),Vector2(128,1227),ink,3)
	canvas.draw_polyline(PackedVector2Array([Vector2(346,1240),Vector2(346,1219),Vector2(361,1207),Vector2(378,1219),Vector2(378,1240),Vector2(346,1240)]),primary,4,true)
	canvas.draw_arc(Vector2(590,1220),10,PI,TAU,20,ink,2,true)
	canvas.draw_polyline(PackedVector2Array([Vector2(580,1220),Vector2(578,1234),Vector2(602,1234),Vector2(600,1220)]),ink,2,true)
	canvas.draw_circle(Vector2(590,1239),2,ink)
	var count := int(snapshot.get("unread",0))
	if count>0:
		canvas.draw_rect(Rect2(606,1199,25,22),danger)
		canvas.draw_string(mono,Vector2(609,1215),"%02d" % mini(count,99),HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color.BLACK)

func _currency_reward() -> void:
	if batch.is_empty(): return
	var reward: Dictionary = batch[reward_index]
	_page_panel(Rect2(0,10,618,403))
	_text("CREDITS RECIBIDOS" if delivery_ok else "CREDITS PENDIENTES",Rect2(17,36,584,48),25,primary)
	_text("⬡",Rect2(230,119,198,138),88,primary)
	_text(str(reward.quantity)+" CREDITS",Rect2(17,304,584,74),43,ink)
	_page_panel(Rect2(0,431,618,273))
	_text("SALDO DE ESTA VIDA",Rect2(17,453,584,41),22,primary)
	_text(str(snapshot.get("credits",0))+" CR",Rect2(17,516,584,64),37,ink)
	_text("Los Credits se usan para equipo, vehículos, propiedades y servicios. No se convierten en Cipher.",Rect2(17,607,584,84),18,muted)
	if not delivery_ok: _page_button("retry","REINTENTAR ENTREGA",Rect2(12,742,594,71),20)
