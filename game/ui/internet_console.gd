extends "res://ui/operations_console.gd"

signal context_changed(context: Dictionary)
signal social_submitted(action: String, id: String, payload: String)
const GhostPages = preload("res://ui/ghostline_pages.gd")
const SITES := ["index","ghostline","exchange","habgrid","motornet","darknet"]
const SITE_NAMES := ["INDEX","GHOSTLINE","EXCHANGE","HABGRID","MOTORNET","DARKNET"]
const TITLES := {"home":"INTERNET","index":"INDEX","article":"INDEX","ghostline":"GHOSTLINE","forum":"GHOSTLINE","message":"GHOSTLINE","messages":"GHOSTLINE","exchange":"EXCHANGE","habgrid":"HABGRID","property":"HABGRID","residence":"HABGRID","storage":"HABGRID","compare":"HABGRID","motornet":"MOTORNET","vehicle":"MOTORNET","darknet":"DARKNET","search":"INTERNET","favorites":"INTERNET"}
const ADDRESSES := {"home":"PORTADA","index":"ACTUALIDAD Y ARCHIVO","article":"ARTÍCULO","ghostline":"COMUNIDADES","forum":"COMUNIDAD","message":"CONVERSACIÓN PRIVADA","messages":"MENSAJES","exchange":"CATÁLOGO","habgrid":"VIVIENDAS","property":"ANUNCIO","residence":"MI RESIDENCIA","storage":"ALMACÉN","compare":"COMPARAR","motornet":"VEHÍCULOS","vehicle":"FICHA DEL VEHÍCULO","darknet":"ACCESO RESTRINGIDO","search":"BÚSQUEDA","favorites":"FAVORITOS"}
const DISPLAY_URLS := {
	"work":"https://exchange.cyber/trabajos", "job":"https://exchange.cyber/trabajos", "trunk":"https://motornet.cyber/garaje",
	"home":"https://nexus.cyber/inicio", "index":"https://index.cyber/noticias", "article":"https://index.cyber/archivo",
	"ghostline":"https://ghostline.cyber/comunidades", "forum":"https://ghostline.cyber/comunidades", "story":"https://ghostline.cyber/historias",
	"messages":"https://ghostline.cyber/mensajes", "message":"https://ghostline.cyber/mensajes",
	"exchange":"https://exchange.cyber/catalogo", "habgrid":"https://habgrid.cyber/viviendas", "property":"https://habgrid.cyber/viviendas",
	"residence":"https://habgrid.cyber/mi-casa", "storage":"https://habgrid.cyber/mi-casa", "compare":"https://habgrid.cyber/comparar",
	"motornet":"https://motornet.cyber/vehiculos", "vehicle":"https://motornet.cyber/vehiculos", "darknet":"https://blacknet.cyber/mercado",
	"search":"https://nexus.cyber/buscar", "favorites":"https://nexus.cyber/favoritos"
}
var route := "home"
var subject := ""
var query := ""
var browser_history: Array = []
var history_index := -1
var compare_ids: Array = []
var search_field: LineEdit
var confirmation := ""
var content_generation := 0
var mouse_origin := Vector2.ZERO
var mouse_down := false
var mouse_dragged := false
var news_filter := "actualidad"
const EDITORIAL_INK := Color("f0ece3")
const EDITORIAL_MUTED := Color("b9b4ab")
const EDITORIAL_ACCENT := Color("d6b976")
const MISSION_ACCENT := Color("ffbd60")
const SitePages = preload("res://ui/internet_site_pages.gd")
var social_filter := "all"
var housing_filter := "all"
var vehicle_filter := "all"
var market_filter := "all"
var vehicle_view := "main"
var publication_draft := {"id":"","text":"","photo_id":""}
var comment_drafts: Dictionary={}
var publication_editor: TextEdit
var comment_editor: TextEdit
var editor_touch := false

func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		mouse_down=event.pressed
		if event.pressed: mouse_origin=event.position; mouse_dragged=false
		elif event.position.distance_to(mouse_origin)>10: mouse_dragged=true
	elif event is InputEventMouseMotion and mouse_down and event.position.distance_to(mouse_origin)>10:
		mouse_dragged=true
	elif event is InputEventKey and event.pressed:
		mouse_dragged=false
	elif event is InputEventScreenTouch and event.pressed:
		mouse_dragged=false

func _text(parent: Control, value: String, rect: Rect2, px: int = 16, color: Color = Color("d8dfe2"), heading := false) -> Label:
	var site_theme := SitePages.theme(route)
	var inner := is_instance_valid(body) and (parent==body or body.is_ancestor_of(parent))
	if inner and not site_theme.is_empty():
		if color==primary: color=site_theme.accent
		elif color==muted: color=site_theme.muted
		elif color==ink: color=site_theme.ink
	var label := super._text(parent,value.replace("//"," "),rect,px,color,heading)
	if inner and (route in ["index","article"] or not site_theme.is_empty()) and not heading:
		label.add_theme_font_override("font",NexusTheme.font_body())
	return label

func _height(value: String, width: float, px := 16) -> float:
	if route not in ["index","article"] and SitePages.theme(route).is_empty(): return super._height(value,width,px)
	var font: Font=display if px>=23 and route!="article" else NexusTheme.font_body()
	var lines := 1
	var used := 0.0
	for word: String in value.replace("\n"," \n ").split(" "):
		if word=="\n": lines+=1; used=0; continue
		var length := font.get_string_size(word+" ",HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
		if length>width:
			if used>0: lines+=1
			lines+=maxi(1,int(ceil(length/width)))-1
			used=fmod(length,width)
		else:
			if used+length>width: lines+=1; used=0
			used+=length
	return maxf(32,lines*(font.get_height(px)+4)+10)

func _picture(parent: Control, texture: Texture2D, rect: Rect2) -> void:
	if texture==null: return
	super._picture(parent,texture,rect)
	if (route in ["index","article"] or not SitePages.theme(route).is_empty()) and not reduced:
		var image_layer := parent.get_child(parent.get_child_count()-1) as Control
		image_layer.modulate.a=0
		image_layer.create_tween().tween_property(image_layer,"modulate:a",1.0,0.22)

func _control(parent: Control, id: String, title: String, rect: Rect2, disabled := false, px := 15) -> void:
	# Separate hit targets when the same destination also appears in the fixed rail.
	var target_id := id if not targets.has(id) else id+"@"+str(targets.size())
	super._control(parent,target_id,title,rect,disabled,px)
	targets[target_id].set_meta("action_id",id)
	if parent==body and route in ["index","article"]:
		for child: Node in targets[target_id].get_children():
			if child is Label: child.add_theme_color_override("font_color",EDITORIAL_MUTED if disabled else EDITORIAL_INK)

func _outline(node: Control, rect: Rect2, accent: Color, selected := false) -> void:
	var colors := SitePages.theme(route)
	if bool(node.get_meta("browser_control",false)):
		node.draw_rect(rect,Color("0a0f13"))
		node.draw_line(rect.position+Vector2(0,rect.size.y),rect.end,ink if selected or bool(node.get_meta("current_site",false)) else Color("34424a"),2 if selected else 1)
		return
	if bool(node.get_meta("social_editorial",false)):
		var cut := 10.0
		var points := PackedVector2Array([rect.position+Vector2(cut,0),rect.position+Vector2(rect.size.x-cut,0),rect.position+Vector2(rect.size.x,cut),rect.end-Vector2(0,cut),rect.end-Vector2(cut,0),rect.position+Vector2(cut,rect.size.y),rect.position+Vector2(0,rect.size.y-cut),rect.position+Vector2(0,cut)])
		node.draw_colored_polygon(points,Color("090811")); points.append(points[0])
		node.draw_polyline(points,Color("80758d"),1,true)
		for corner: PackedVector2Array in [PackedVector2Array([Vector2(1,27),Vector2(1,10),Vector2(10,1),Vector2(27,1)]),PackedVector2Array([Vector2(rect.size.x-27,1),Vector2(rect.size.x-10,1),Vector2(rect.size.x-1,10),Vector2(rect.size.x-1,27)]),PackedVector2Array([Vector2(1,rect.size.y-27),Vector2(1,rect.size.y-10),Vector2(10,rect.size.y-1),Vector2(27,rect.size.y-1)]),PackedVector2Array([Vector2(rect.size.x-27,rect.size.y-1),Vector2(rect.size.x-10,rect.size.y-1),Vector2(rect.size.x-1,rect.size.y-10),Vector2(rect.size.x-1,rect.size.y-27)])]:
			node.draw_polyline(corner,Color("c9c2d2"),1.6,true)
		return
	if bool(node.get_meta("social_primary",false)):
		var cut := 7.0
		var points := PackedVector2Array([Vector2(cut,0),Vector2(rect.size.x-cut,0),Vector2(rect.size.x,cut),Vector2(rect.size.x,rect.size.y-cut),Vector2(rect.size.x-cut,rect.size.y),Vector2(cut,rect.size.y),Vector2(0,rect.size.y-cut),Vector2(0,cut)])
		node.draw_colored_polygon(points,Color("dab8ff") if selected else Color("bd70ef")); points.append(points[0])
		node.draw_polyline(points,Color("eddbff"),1.2,true)
		if selected: node.draw_line(Vector2(12,rect.size.y-4),Vector2(rect.size.x-12,rect.size.y-4),Color("321745"),2)
		return
	if bool(node.get_meta("social_metric",false)):
		if selected:
			node.draw_rect(rect,Color("c697fb",0.08))
			node.draw_line(Vector2(8,rect.size.y-3),Vector2(rect.size.x-8,rect.size.y-3),Color("c697fb"),2)
		return
	if is_instance_valid(body) and body.is_ancestor_of(node) and not colors.is_empty():
		if bool(node.get_meta("social_author_link",false)):
			if selected: node.draw_line(rect.position+Vector2(15,rect.size.y-3),rect.end-Vector2(15,3),colors.accent,2)
			return
		if bool(node.get_meta("social_action",false)):
			if bool(node.get_meta("social_media",false)):
				node.draw_rect(rect,colors.surface)
				if selected or bool(node.get_meta("site_selected",false)): node.draw_rect(rect,colors.accent,false,2)
			else:
				if selected: node.draw_rect(rect,Color("c697fb",0.08))
				if selected or bool(node.get_meta("site_selected",false)): node.draw_line(rect.position+Vector2(9,rect.size.y-3),rect.end-Vector2(9,3),colors.accent,3)
			return
		selected=selected or bool(node.get_meta("site_selected",false))
		node.draw_rect(rect,colors.surface)
		node.draw_rect(rect,colors.accent if selected else colors.line,false,1.6 if selected else 1)
		if selected: node.draw_rect(Rect2(rect.position+Vector2(0,rect.size.y-4),Vector2(rect.size.x,3)),colors.accent)
		if SitePages.site(route)=="ghostline": node.draw_line(rect.position,rect.position+Vector2(0,rect.size.y),Color(colors.accent,0.45),2)
		if SitePages.site(route)=="darknet":
			for i in range(3): node.draw_rect(Rect2(rect.position+Vector2(rect.size.x-13-i*9,3),Vector2(4,2)),colors.accent)
	elif is_instance_valid(body) and body.is_ancestor_of(node) and route in ["index","article"]:
		node.draw_rect(rect,Color("111315"))
		node.draw_line(rect.position,rect.position+Vector2(rect.size.x,0),EDITORIAL_ACCENT if selected else Color("49443c"),2 if selected else 1)
		node.draw_line(rect.position+Vector2(0,rect.size.y),rect.end,EDITORIAL_ACCENT if selected else Color("49443c"),2 if selected else 1)
	else: super._outline(node,rect,accent,selected)

func setup(data: Dictionary, theme_palette: Dictionary) -> void:
	super.setup(data,theme_palette)
	var context: Dictionary=data.get("context",{})
	route=str(context.get("route","home")); subject=str(context.get("id","")); query=str(context.get("query",""))
	browser_history=context.get("history",[]).duplicate(true); history_index=int(context.get("index",-1))
	compare_ids=context.get("compare",[]).duplicate()
	news_filter=str(context.get("news_filter","actualidad"))
	social_filter=str(context.get("social_filter","all")); housing_filter=str(context.get("housing_filter","all"))
	vehicle_filter=str(context.get("vehicle_filter","all")); market_filter=str(context.get("market_filter","all")); vehicle_view=str(context.get("vehicle_view","main"))
	publication_draft=context.get("publication_draft",publication_draft).duplicate(true); comment_drafts=context.get("comment_drafts",{}).duplicate(true)
	if browser_history.is_empty(): _push_history()

func context() -> Dictionary:
	return {"route":route,"id":subject,"query":query,"history":browser_history.duplicate(true),"index":history_index,"compare":compare_ids.duplicate(),"news_filter":news_filter,"social_filter":social_filter,"housing_filter":housing_filter,"vehicle_filter":vehicle_filter,"market_filter":market_filter,"vehicle_view":vehicle_view,"publication_draft":publication_draft.duplicate(true),"comment_drafts":comment_drafts.duplicate(true)}

func refresh(data: Dictionary) -> void:
	snapshot=data
	if is_instance_valid(canvas): _rebuild()

func _rebuild() -> void:
	content_generation+=1
	pending=false
	editor_touch=false
	publication_editor=null; comment_editor=null
	super._rebuild()

func open(params: Dictionary = {}) -> void:
	open_url(str(params.get("route","home")),str(params.get("id","")),str(params.get("query","")))

func open_url(destination: String, id: String = "", text: String = "") -> void:
	snapshot["message"]=""; snapshot["error"]=false; snapshot["can_retry"]=false
	route=destination; subject=id; query=text; saved_scroll=0; confirmation=""; confirm_action=""
	_push_history(); context_changed.emit(context())
	if is_instance_valid(canvas): _rebuild()

func _push_history() -> void:
	var entry := {"route":route,"id":subject,"query":query}
	if history_index>=0 and history_index<browser_history.size() and browser_history[history_index]==entry: return
	browser_history=browser_history.slice(0,history_index+1)
	browser_history.append(entry)
	if browser_history.size()>32: browser_history.pop_front()
	history_index=browser_history.size()-1

func _link(destination: String, id: String = "") -> String:
	if destination=="darknet": return "nexus://internet/darknet"
	return "nexus://internet/"+destination+("?id="+id if not id.is_empty() else "")

func _get_row(group: String, id: String) -> Dictionary:
	for row: Dictionary in snapshot.get(group,[]):
		if str(row.get("id",""))==id: return row
	return {}

func _url_slug(value: String) -> String:
	var normalized := value.to_lower()
	for pair: Array in [["á","a"],["é","e"],["í","i"],["ó","o"],["ú","u"],["ü","u"],["ñ","n"]]: normalized=normalized.replace(pair[0],pair[1])
	var result := ""
	var separator := false
	for character: String in normalized:
		if "abcdefghijklmnopqrstuvwxyz0123456789".contains(character):
			if separator and not result.is_empty(): result+="-"
			result+=character; separator=false
		else: separator=true
	return result if not result.is_empty() else "detalle"

func address_url() -> String:
	# Fictional display address only; internal links and navigation stay local.
	var url: String=DISPLAY_URLS.get(route,"https://nexus.cyber/no-disponible")
	if route=="ghostline": url="https://ghostline.cyber/inicio"
	if route=="myprofile": url="https://ghostline.cyber/me"
	if route=="compose": url="https://ghostline.cyber/compose"
	if route=="profile": url="https://ghostline.cyber/personas/"+_url_slug(subject)
	if route=="post": url="https://ghostline.cyber/conversacion/"+str(absi(subject.hash()))
	if route in ["product","darkproduct"]:
		var vendor := _get_row("vendors",subject.get_slice("~",0))
		var name_value := "no-disponible"
		for offer: Dictionary in vendor.get("offers",[]):
			if str(offer.item_id)==subject.get_slice("~",1): name_value=str(offer.name)
		if route=="darkproduct" and not bool(snapshot.get("darknet_access",false)): name_value="no-disponible"
		url=("https://blacknet.cyber/productos/" if route=="darkproduct" else "https://exchange.cyber/productos/" )+_url_slug(name_value)
	var groups := {"article":"articles","forum":"properties","message":"properties","property":"properties","residence":"properties","storage":"properties","vehicle":"vehicles","trunk":"vehicles","job":"jobs","exchange":"vendors","story":"stories"}
	if groups.has(route) and not subject.is_empty():
		var row := _get_row(str(groups[route]),subject)
		var label: String=str(row.get("contact_name","")) if route=="message" else str(row.get("title",row.get("name","")))
		if route in ["property","residence","storage"]: label=str(row.get("name",""))
		url+="/"+(_url_slug(label) if not row.is_empty() else "no-disponible")
		if route=="storage": url+="/almacen"
		if route=="trunk": url+="/maletero"
	if route=="search" and not query.is_empty(): url+="?q="+query.uri_encode()
	return url

func _build_content() -> void:
	var brand := SitePages.site(route)
	_label("INTERNET",Rect2(27,24,385,43),34,ink,true)
	_label("%s CR" % int(snapshot.get("credits",0)),Rect2(425,30,259,31),20,primary)
	_control(canvas,"history_back","‹",Rect2(26,81,45,46),history_index<=0,22)
	_control(canvas,"history_forward","›",Rect2(76,81,45,46),history_index>=browser_history.size()-1,22)
	var address := _panel(canvas,Rect2(128,81,450,46))
	var address_label := super._text(address,address_url(),Rect2(14,11,420,25),14,muted)
	address_label.name="BrowserAddress"
	address_label.autowrap_mode=TextServer.AUTOWRAP_OFF
	address_label.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	address_label.tooltip_text=address_url()
	var favorite := Array(snapshot.get("favorites",[])).has(_link(route,subject))
	_control(canvas,"favorite","★" if favorite else "☆",Rect2(585,81,47,46),route in ["search","storage","compare","favorites","compose"],20)
	_control(canvas,"saved","⋮",Rect2(639,81,54,46),false,22)
	for i in range(6):
		_control(canvas,"site:"+SITES[i],SITE_NAMES[i],Rect2(26+(i%3)*224,137+(i/3)*47,219,41),false,13)
		targets["site:"+SITES[i]].set_meta("current_site",SITES[i]==brand or (SITES[i]=="index" and route in ["index","article"]))
		var tab: Button=targets["site:"+SITES[i]]
		tab.draw.connect(func():
			if bool(tab.get_meta("current_site",false)): tab.draw_rect(Rect2(14,tab.size.y-4,tab.size.x-28,3),ink)
		)
	search_field=LineEdit.new()
	search_field.position=Vector2(26,237); search_field.size=Vector2(562,49)
	search_field.placeholder_text="Noticias, viviendas, vehículos, comunidades…"; search_field.text=query
	search_field.add_theme_font_override("font",mono); search_field.add_theme_font_size_override("font_size",15)
	search_field.add_theme_color_override("font_color",ink); search_field.add_theme_color_override("caret_color",primary)
	var style := StyleBoxFlat.new(); style.bg_color=Color("071218"); style.border_color=Color("51646e")
	style.set_border_width_all(1); style.content_margin_left=14; style.content_margin_right=14
	search_field.add_theme_stylebox_override("normal",style); search_field.add_theme_stylebox_override("focus",style)
	search_field.text_submitted.connect(func(value: String): open_url("search","",value.strip_edges()))
	canvas.add_child(search_field)
	search_field.visible=route in ["home","search"]
	_control(canvas,"search","BUSCAR" if search_field.visible else "⌕",Rect2(595,237,98,49) if search_field.visible else Rect2(630,24,63,43),false,13 if search_field.visible else 24)
	for id: String in targets:
		if id in ["history_back","history_forward","favorite","saved","search"] or id.begins_with("site:"): targets[id].set_meta("browser_control",true)
	_start_scroll(302 if search_field.visible else 237)
	var site_theme := SitePages.theme(route)
	if not site_theme.is_empty():
		body.draw.connect(func(): body.draw_rect(Rect2(Vector2.ZERO,body.size),Color(site_theme.surface,0.25)))
	match route:
		"home": _home_page()
		"index": _index_page()
		"article": _article_page()
		"ghostline","profile","post","myprofile","compose": GhostPages.new().build(self)
		"habgrid","motornet","vehicle","exchange","darknet","product","darkproduct": SitePages.new().build(self)
		"property", "residence": _property_page()
		"forum": _forum_page()
		"message": _message_page()
		"messages": _messages_page()
		"story": _story_page()
		"storage": _storage_page()
		"trunk": _trunk_page()
		"work", "job": _work_page()
		"search": _search_page()
		"favorites": _favorites_page()
		"compare": _compare_page()
		_: _notice("ENLACE NO DISPONIBLE","Este destino no existe. Puedes volver o abrir otro sitio.")
	_footer_band()
	if bool(snapshot.get("can_retry",false)):
		for editor: TextEdit in [publication_editor,comment_editor]:
			if is_instance_valid(editor): editor.editable=false
		for key: String in targets:
			if key.begins_with("photo:") or key in ["submit_publication","submit_comment"]: targets[key].disabled=true
	_target("back",Rect2(78,1200,116,55)); _target("hub",Rect2(298,1195,127,65)); _target("notifications",Rect2(555,1200,83,55))
	if not confirmation.is_empty(): _confirm_overlay()
	elif _acceptance_visible(): _accepted_overlay()
	if page_scroll!=null: page_scroll.set_deferred("scroll_vertical",saved_scroll)

func _section(title: String, subtitle: String = "", y := 0.0) -> float:
	var height := maxf(46,_height(title,628,29))
	_text(body,title,Rect2(8,y,628,height),29,ink,true)
	return y+height+6+(_paragraph(body,subtitle,8,y+height+6,628,15,muted) if not subtitle.is_empty() else 0)

func _card(title: String, copy: String, y: float, action := "", texture: Texture2D = null) -> float:
	var image_height := 224 if texture!=null else 0
	var text_height := _height(copy,610,16)
	var title_width := 578 if not action.is_empty() else 610
	var title_height := maxf(39,_height(title,title_width,21))
	var top := title_height+20
	var height := top+4+image_height+text_height+14
	var panel: Control
	if action.is_empty():
		panel=_panel(body,Rect2(0,y,648,height))
	else:
		var card_id := action if not targets.has(action) else action+"@"+str(targets.size())
		_control(body,card_id,"",Rect2(0,y,648,height))
		panel=targets[card_id]
		panel.set_meta("action_id",action)
		panel.tooltip_text=title
		panel.set_meta("navigation_card",true)
		panel_nodes.append(panel)
		_text(panel,"›",Rect2(604,13,26,39),26,primary)
	_text(panel,title,Rect2(18,13,title_width,title_height),21,primary,true)
	if texture!=null: _picture(panel,texture,Rect2(14,top,620,224))
	_paragraph(panel,copy,18,top+4+image_height,610,16,ink)
	return y+height+15

func _chat(name_value: String, text: String, y: float, outgoing := false) -> float:
	var colors := SitePages.theme("message")
	var width := 590.0
	var height := _height(text,width-38,18)+61
	var bubble := _panel(body,Rect2(58 if outgoing else 0,y,width,height),colors.accent)
	_text(bubble,name_value,Rect2(18,13,width-36,27),14,colors.accent,true)
	_paragraph(bubble,text,18,48,width-38,18,colors.ink)
	return y+height+18

func _finish(y: float) -> void:
	body.custom_minimum_size.y=maxf(781,y+14)

func _notice(title: String, text: String) -> void:
	_finish(_card(title,text,0))

func _home_page() -> void:
	var y := _section("TU CIUDAD, TUS DECISIONES","Encuentra un lugar para vivir, contrasta lo que lees y habla con quienes conocen el barrio.")
	var row := _get_row("properties","prop_cheap_room")
	y=_card("UN LUGAR AL QUE VOLVER","Consulta el anuncio, investiga su entorno o habla con Mara antes de decidir.",y,"open:property:prop_cheap_room",row.get("image"))
	_control(body,"open:messages","MENSAJES Y CONTACTOS",Rect2(0,y,319,56),false,15)
	_control(body,"open:favorites","TUS FAVORITOS",Rect2(329,y,319,56),false,15); y+=72
	y=_card("GANARSE LA VIDA","Turnos presenciales y repartos. Consulta condiciones, viaja al lugar y cobra por trabajo real.",y,"open:work")
	var primary_id := str(snapshot.get("primary_home",""))
	if not primary_id.is_empty():
		var home := _get_row("properties",primary_id)
		y=_card("TU RESIDENCIA" if bool(home.get("residential",false)) else "ALQUILER VENCIDO",str(home.get("name","")),y,"open:residence:"+primary_id)
	var articles: Array=snapshot.get("articles",[])
	if not articles.is_empty():
		var article: Dictionary=articles[0]
		y=_card(str(article.title),str(article.body).left(200)+"…",y,"open:article:"+str(article.id),article.get("image"))
	_finish(y)

func _index_page() -> void:
	_text(body,"I N D E X",Rect2(8,0,470,64),43,EDITORIAL_INK,true)
	_text(body,"LA CIUDAD NO TIENE UNA SOLA VERSIÓN",Rect2(9,68,620,25),13,EDITORIAL_ACCENT)
	_editorial_rule(106)
	for i in range(3):
		var filters := ["actualidad","historias","investigaciones"]
		_control(body,"news_filter:"+filters[i],["ACTUALIDAD","HISTORIAS","INVESTIGACIONES"][i],Rect2(i*220,124,208,44),false,12)
		if news_filter==filters[i]: targets["news_filter:"+filters[i]].draw.connect(func(): targets["news_filter:"+filters[i]].draw_rect(Rect2(14,39,180,3),EDITORIAL_ACCENT))
	var y := 190.0
	var count := 0
	for row: Dictionary in snapshot.get("articles",[]):
		var kind := str(row.get("kind","normal"))
		if (news_filter=="actualidad" and kind!="normal") or (news_filter=="historias" and kind!="story") or (news_filter=="investigaciones" and kind!="mission"): continue
		if count==0:
			_text(body,{"actualidad":"EN PORTADA","historias":"SEGUIMIENTO Y ARCHIVO","investigaciones":"CASOS ABIERTOS"}[news_filter],Rect2(8,y,630,27),13,EDITORIAL_ACCENT)
			y+=38
		y=_news_card(row,y,count==0)
		count+=1
	if count==0: y+=_paragraph(body,"No hay publicaciones en esta sección todavía. Las historias y los casos aparecen a medida que avanza la ciudad.",8,y,624,18,EDITORIAL_MUTED)
	_finish(y)

func _editorial_rule(y: float) -> void:
	var rule := ColorRect.new(); rule.position=Vector2(8,y); rule.size=Vector2(628,1)
	rule.color=Color("49443c"); rule.mouse_filter=Control.MOUSE_FILTER_IGNORE; body.add_child(rule)

func _news_date(minutes: int) -> String:
	return "DÍA %d · %02d:%02d" % [minutes/1440+1,(minutes/60)%24,minutes%60]

func _news_card(row: Dictionary, y: float, featured := false) -> float:
	var title := str(row.get("title",""))
	var deck := str(row.get("deck",row.get("body",""))).get_slice("\n",0)
	if deck.length()>220: deck=deck.left(217)+"…"
	var title_height := maxf(40,_height(title,590,27 if featured else 23))
	var deck_height := _height(deck,590,16)
	var texture: Texture2D=row.get("image")
	var height := maxf(278 if featured else 244,118+title_height+deck_height) if texture!=null else 118+title_height+deck_height
	var action := "open:article:"+str(row.id)
	_control(body,action,"",Rect2(0,y,648,height))
	var card: Button=targets[action]
	card.set_meta("navigation_card",true); card.set_meta("news_card",true); card.tooltip_text=title
	card.set_meta("has_illustration",texture!=null)
	if texture!=null:
		_picture(card,texture,Rect2(0,0,648,height))
		var gradient := Gradient.new()
		gradient.offsets=PackedFloat32Array([0,0.25,0.58,1])
		gradient.colors=PackedColorArray([Color(0.015,0.019,0.022,0.25),Color(0.015,0.019,0.022,0.6),Color(0.015,0.019,0.022,0.91),Color(0.015,0.019,0.022,0.98)])
		var fade := GradientTexture2D.new(); fade.gradient=gradient; fade.fill_from=Vector2(0,0); fade.fill_to=Vector2(0,1)
		var shade := TextureRect.new(); shade.texture=fade; shade.size=card.size; shade.mouse_filter=Control.MOUSE_FILTER_IGNORE
		card.add_child(shade)
	_text(card,str(row.get("source_name",""))+" · "+str(row.get("format",row.get("kind_name",""))).to_upper(),Rect2(24,20,590,28),12,EDITORIAL_ACCENT)
	_text(card,title,Rect2(24,59,590,title_height),27 if featured else 23,EDITORIAL_INK,true)
	_text(card,deck,Rect2(24,65+title_height,590,deck_height),16,EDITORIAL_INK)
	_text(card,_news_date(int(row.get("published_at",0))),Rect2(24,height-29,580,23),12,EDITORIAL_MUTED)
	# Focus outlines live above the picture, not underneath it.
	var focus := Control.new(); focus.size=card.size; focus.mouse_filter=Control.MOUSE_FILTER_IGNORE; card.add_child(focus)
	focus.draw.connect(func():
		if card.has_focus() or card.is_hovered():
			focus.draw_rect(Rect2(2,2,card.size.x-4,card.size.y-4),EDITORIAL_ACCENT,false,2)
			focus.draw_line(Vector2(14,card.size.y-8),Vector2(card.size.x-14,card.size.y-8),EDITORIAL_INK,2)
	)
	card.mouse_entered.connect(focus.queue_redraw); card.mouse_exited.connect(focus.queue_redraw)
	card.focus_entered.connect(focus.queue_redraw); card.focus_exited.connect(focus.queue_redraw)
	return y+height+20

func _article_page() -> void:
	var row := _get_row("articles",subject)
	if row.is_empty(): _notice("ARTÍCULO RETIRADO","Este artículo ya no está publicado. El archivo conserva las historias y las investigaciones, no las noticias ordinarias caducadas."); return
	_text(body,"INDEX  /  "+str(row.get("format",row.kind_name)).to_upper(),Rect2(8,0,628,27),13,EDITORIAL_ACCENT)
	var y := 46.0
	y+=_paragraph(body,str(row.title),8,y,628,31,EDITORIAL_INK)+10
	y+=_paragraph(body,str(row.get("deck","")),8,y,628,19,EDITORIAL_MUTED)+20
	y+=_paragraph(body,str(row.get("byline",row.source_name))+" · "+_news_date(int(row.get("published_at",0))),8,y,628,13,EDITORIAL_ACCENT)+18
	_editorial_rule(y); y+=24
	if row.get("image")!=null:
		_picture(body,row.image,Rect2(0,y,648,216)); y+=230
		y+=_paragraph(body,str(row.get("image_caption","Ilustración")),8,y,628,12,EDITORIAL_MUTED)+24
	var blocks: Array=row.get("blocks",[])
	if blocks.is_empty():
		for paragraph: String in str(row.body).split("\n\n",false):
			y+=_paragraph(body,paragraph,15,y,610,19,EDITORIAL_INK)+24
	else:
		for block: Dictionary in blocks:
			var kind := str(block.get("type","paragraph"))
			var copy := str(block.get("text",""))
			if kind=="heading":
				y+=12; y+=_paragraph(body,copy,15,y,610,23,EDITORIAL_INK)+14
			elif kind=="quote":
				y+=_paragraph(body,"“"+copy+"”",30,y,580,21,EDITORIAL_ACCENT)+10
				if not str(block.get("attribution","")).is_empty(): y+=_paragraph(body,"— "+str(block.attribution),30,y,580,14,EDITORIAL_MUTED)+18
			else: y+=_paragraph(body,copy,15,y,610,19,EDITORIAL_INK)+24
	_editorial_rule(y); y+=24
	if not str(row.get("mission_id","")).is_empty():
		var status := str(Dictionary(row.get("mission_state",{})).get("status","available"))
		var available := status in ["available","tracked","discovered",""]
		var terminal := status in ["completed","failed"]
		y+=_paragraph(body,"Una pista sigue abierta" if available else ("Investigación cerrada" if terminal else "Investigación en curso"),15,y,610,22,MISSION_ACCENT)+12
		var invitation := "Puedes aceptar investigar este caso. Leer el artículo no te compromete; la investigación permanece disponible y sus decisiones se toman en Operaciones."
		if not available: invitation="El caso ya tiene un resultado. Puedes consultar tus decisiones en Operaciones." if terminal else "Ya aceptaste este caso. Consulta la evidencia y continúa tu investigación en Operaciones."
		y+=_paragraph(body,invitation,15,y,610,17,EDITORIAL_MUTED)+20
		var action := "confirm:accept_article" if status in ["available","tracked","discovered",""] else "mission:"+str(row.mission_id)
		_mission_button(body,action,"ACEPTAR INVESTIGACIÓN" if action.begins_with("confirm:") else ("VER CASO CERRADO" if status in ["completed","failed"] else "CONTINUAR INVESTIGACIÓN"),Rect2(0,y,648,60)); y+=80
	_finish(y)

func _mission_button(parent: Control, id: String, title: String, rect: Rect2) -> void:
	_control(parent,id,title,rect,false,14)
	var target_id := id if targets[id].get_parent()==parent else ""
	if target_id.is_empty():
		for key: String in targets:
			if str(targets[key].get_meta("action_id",key))==id and targets[key].get_parent()==parent: target_id=key
	var button: Button=targets[target_id]
	for child: Node in button.get_children():
		if child is Label:
			child.add_theme_color_override("font_color",MISSION_ACCENT)
			child.position.x+=18; child.size.x-=18
	button.draw.connect(func():
		button.draw_rect(Rect2(2,2,button.size.x-4,button.size.y-4),Color("624316"),false,1)
		button.draw_rect(Rect2(2,2,5,button.size.y-4),MISSION_ACCENT)
		var center := Vector2(20,button.size.y/2)
		button.draw_polyline(PackedVector2Array([center+Vector2(0,-6),center+Vector2(6,0),center+Vector2(0,6),center+Vector2(-6,0),center+Vector2(0,-6)]),MISSION_ACCENT,1.5,true)
	)


func _property_page() -> void:
	var row := _get_row("properties",subject)
	if row.is_empty(): _notice("VIVIENDA NO DISPONIBLE","El anuncio no existe."); return
	var owned := bool(row.owned)
	var state: Dictionary=row.state
	var lease_expired := not owned and not bool(row.get("rented",false)) and int(state.get("lease_until",0))>0
	var y := _section(str(row.name),str(row.district)+(" · RESIDENCIA PRINCIPAL" if bool(row.primary) else "")+("\nALQUILER VENCIDO · EQUIPO CONSERVADO" if lease_expired else ""))
	_picture(body,row.get("image"),Rect2(0,y,648,365)); y+=381
	var residential := owned or bool(row.get("rented",false))
	if residential:
		var stored := Array(state.get("storage",[])).size()
		var values := ["%d / 100" % int(snapshot.get("stress",0)),"%d / %d" % [stored,int(row.capacity)],str(int(row.security))]
		var fractions := [float(snapshot.get("stress",0))/100.0,float(stored)/maxi(1,int(row.capacity)),float(row.security)/5.0]
		for i in range(3):
			var cell := _panel(body,Rect2(i*220,y,208,113))
			_text(cell,["ESTRÉS NEURAL","ALMACÉN","SEGURIDAD"][i],Rect2(15,13,178,24),13,muted)
			_text(cell,str(values[i]),Rect2(15,45,178,34),25,ink,true)
			var fraction: float=fractions[i]
			cell.draw.connect(func():
				cell.draw_rect(Rect2(15,94,177,4),Color("253840"))
				cell.draw_rect(Rect2(15,94,177*clampf(fraction,0,1),4),primary)
			)
		y+=128
		y+=_paragraph(body,("Alquiler prepagado: %d h restantes. Sin cobro automático." % int(ceil(float(row.lease_remaining)/60))) if not owned else ("Acuerdo cooperativo: 20% de plazas reservadas." if str(state.get("agreement","private"))=="community" else "Compra independiente: almacén completo."),8,y,628,14,muted)+10
		_control(body,"do:primary", "ELEGIR COMO RESIDENCIA",Rect2(0,y,648,51),bool(row.primary)); y+=64
		_control(body,"do:rest","DESCANSAR 60 MIN",Rect2(0,y,319,56),not bool(row.on_site) or not bool(row.open_now) or (not owned and int(row.lease_remaining)<=60),14)
		_control(body,"open:storage:"+subject,"ALMACÉN ›",Rect2(329,y,319,56),not bool(row.on_site) or not bool(row.open_now),14); y+=71
		y=_card("DESCANSO","Una hora reduce 20 puntos de estrés neural."+(" Aquí también reduce Amenaza 2 puntos." if Array(row.benefits).has("heat_decay") else "")+" Debes estar en el lugar. "+("Tu acceso residencial es permanente." if owned else "El descanso debe terminar antes del vencimiento del contrato."),y)
	else:
		y=_card("EL ANUNCIO",str(row.summary)+"\n%d CR · %d plazas · Seguridad %d" % [int(row.price),int(row.storage_capacity),int(row.security)],y)
		_control(body,"confirm:buy_home:private","COMPRA INDEPENDIENTE",Rect2(0,y,648,54)); y+=69
		if bool(row.cooperative_available):
			_control(body,"confirm:buy_home:community","ACUERDO COOPERATIVO",Rect2(0,y,648,54)); y+=69
			y=_card("CONDICIONES","Independiente: %d CR y %d plazas. Cooperativo: %d CR y %d plazas. Sin cuotas periódicas. El acuerdo se elige al comprar y no cambia después." % [int(row.price),int(row.storage_capacity),int(row.price)*9/10,int(row.storage_capacity)*4/5],y)
	if not owned and int(row.get("rent_rate",0))>0:
		y=_card("ALQUILER","%d CR por día de juego. Tres días: %d CR. Descanso y almacén con acceso residencial mientras dure el contrato. Al vencer, el equipo permanece guardado; puedes recuperarlo en horario público. Comprar conserva el almacén, sin reembolso del alquiler." % [int(row.rent_rate),int(row.rent_rate)*3],y)
		_control(body,"confirm:rent_home","RENOVAR TRES DÍAS" if residential else "ALQUILAR TRES DÍAS",Rect2(0,y,648,55)); y+=70
		if residential: _control(body,"confirm:buy_home:private","COMPRAR ESTA VIVIENDA",Rect2(0,y,648,55)); y+=70
		elif int(state.get("lease_until",0))>0: y=_card("TU EQUIPO SIGUE AQUÍ","Recupera tus objetos durante el horario público del lugar o renueva el acceso residencial.",y,"open:storage:"+subject)
	_control(body,"open:forum:"+subject,"INVESTIGAR EL BARRIO",Rect2(0,y,319,56),false,14)
	_control(body,"open:message:"+subject,"HABLAR CON EL CONTACTO",Rect2(329,y,319,56),false,13); y+=71
	_control(body,"compare_toggle","AÑADIR A COMPARACIÓN" if not compare_ids.has(subject) else "QUITAR DE COMPARACIÓN",Rect2(0,y,648,50)); y+=65
	if not compare_ids.is_empty(): _control(body,"open:compare","COMPARAR ANUNCIOS",Rect2(0,y,648,50)); y+=65
	if bool(state.get("visited",false)): y=_card("COMPROBADO EN PERSONA",str(row.inspection),y)
	_finish(y)

func _forum_page() -> void:
	var row := _get_row("properties",subject)
	if row.is_empty(): _notice("HILO NO DISPONIBLE","Puedes buscar otra comunidad."); return
	var state: Dictionary=row.state
	var y := _section(str(row.title),"GHOSTLINE · Comunidad de "+str(row.district))
	y=_chat(str(row.contact_name),str(row.testimony),y)
	_control(body,"open:message:"+subject,"CONVERSAR EN PRIVADO",Rect2(0,y,648,51)); y+=66
	if bool(state.get("registry_checked",false)): y=_card("CONSULTA REGISTRAL",str(row.registry),y)
	else:
		_control(body,"do:registry","CONSULTAR EL REGISTRO",Rect2(0,y,648,54)); y+=69
	y=_card("LO QUE SABES","Contacto: "+("conectado" if bool(state.get("contacted",false)) else "pendiente")+"\nRegistro: "+("consultado" if bool(state.get("registry_checked",false)) else "sin consultar")+"\nVisita: "+("comprobada" if bool(state.get("visited",false)) else "pendiente"),y)
	if bool(state.get("visited",false)):
		y=_card("TU COMPROBACIÓN",str(row.inspection),y)
		_control(body,"confirm:publish","COMPARTIR COMPROBACIÓN",Rect2(0,y,648,56),bool(state.get("shared",false))); y+=71
	else: y=_card("NO ES LO MISMO LEER QUE VER","La consulta registral no verifica el estado físico. Puedes ir al lugar antes de decidir.",y)
	_finish(y)

func _message_page() -> void:
	var row := _get_row("properties",subject)
	if row.is_empty(): _notice("CONTACTO NO DISPONIBLE","No hay conversación para este enlace."); return
	var state: Dictionary=row.state
	var y := _section(str(row.contact_name),"CONVERSACIÓN PRIVADA · "+str(row.district))
	for story: Dictionary in snapshot.get("stories",[]):
		if str(story.contact)==str(row.contact): y=_card(str(story.title),str(story.relation_label)+" · "+str(story.status_name),y,"open:story:"+str(story.id))
	y=_chat(str(row.contact_name),str(row.testimony),y)
	if not bool(state.get("contacted",false)):
		_control(body,"do:contact","PEDIR DETALLES Y GUARDAR CONTACTO",Rect2(0,y,648,57)); y+=72
	else:
		var reply := "Cuando llegues, revisa el acceso. Si decides comprar, podemos hablar de reservar parte del almacén para el bloque."
		if bool(state.get("visited",false)): reply="Ya conoces el acceso. El acuerdo cooperativo reduce el precio a cambio de reservar el 20% del almacén. También hay un trabajo que puedes hacer sin comprar."
		if bool(row.owned): reply="Tienes tu propio espacio. Si quieres contribuir al barrio, revisa el encargo; no estás obligado a aceptarlo."
		if not str(state.get("job_approach","")).is_empty(): reply="Tu trabajo queda registrado. El contacto te respalda para un %d%% de descuento en %s. Se aplica al precio del catálogo y no se acumula con otros favores del mismo comercio." % [5 if str(state.job_approach)=="repair" else 2,row.vendor_name]
		y=_chat(str(snapshot.get("player_name","Tú")),"Quisiera saber más sobre el acceso y las condiciones del lugar.",y,true)
		y=_chat(str(row.contact_name),reply,y)
		if not str(state.get("job_approach","")).is_empty():
			_control(body,"open:exchange:"+str(row.vendor_id),"VER EL CATÁLOGO DEL CONTACTO",Rect2(0,y,648,54)); y+=69
		if bool(state.get("visited",false)):
			y=_card(str(row.job),str(row.problem)+"\nDiagnóstico: 45 min, 90 CR y 2% de descuento vecinal. Reparación: 45 min, 1 componente mecánico, 160 CR, 5% de descuento y +1 infraestructura. El descuento se aplica en "+str(row.vendor_name)+"; no se acumula con otros favores.",y)
			_control(body,"confirm:job:report","DOCUMENTAR EL PROBLEMA",Rect2(0,y,648,54),not bool(row.job_available)); y+=69
			_control(body,"confirm:job:repair","REPARAR CON UN COMPONENTE",Rect2(0,y,648,54),not bool(row.job_available) or not bool(snapshot.get("has_mechanical",false))); y+=69
			if not bool(row.job_available): y=_card("TRABAJO TERMINADO","El contacto conserva el resultado. No necesitas repetir este encargo para mantener tu vivienda.",y)
	for record: Dictionary in snapshot.get("journal",[]):
		if str(record.property_id)==subject: y=_chat("Registro de la conversación",str(record.body),y)
	_finish(y)

func _messages_page() -> void:
	var y := _section("MENSAJES","Contactos con memoria del lugar, tus visitas y las decisiones compartidas.")
	for story: Dictionary in snapshot.get("stories",[]):
		if bool(story.state.get("introduced",false)):
			y=_card(str(story.name),str(story.title)+" · "+str(story.status_name)+"\n"+str(story.relation_label),y,"open:story:"+str(story.id))
	for row: Dictionary in snapshot.get("properties",[]):
		if bool(row.state.get("contacted",false)): y=_card(str(row.contact_name),str(row.title),y,"open:message:"+str(row.id))
	if y<180: y=_card("SIN CONVERSACIONES","Puedes pedir detalles al contacto de un anuncio de HABGRID.",y,"open:habgrid")
	_finish(y)


func _story_page() -> void:
	var row := _get_row("stories",subject)
	if row.is_empty(): _notice("HILO NO DISPONIBLE","Vuelve a Ghostline para encontrar otra historia."); return
	var state: Dictionary=row.state
	var operation: Dictionary=row.operation
	var y := _section(str(row.title),str(row.intro))
	y=_card(str(row.name),str(row.relation_label)+"\n"+str(row.status_name)+". Lo leído aquí no sustituye las comprobaciones presenciales de Operaciones.",y)
	var read: Array=state.get("read",[])
	for source: Dictionary in row.sources:
		var seen := read.has(str(source.id))
		y=_card(str(source.author),str(source.text) if seen else str(source.label)+" · Contrastar: 5 min",y,"" if seen else "do:story_read:"+str(source.id))
	if not bool(state.get("introduced",false)):
		y=_card("ANTES DE RESPONDER","Contrasta los dos documentos. Puedes ofrecer discreción o explicar que considerarás un resultado público. La fuente recordará tu compromiso; no es un contrato que sustituya tu elección final en Operaciones.",y)
		_control(body,"confirm:story_reply:discreet","OFRECER DISCRECIÓN · 10 MIN",Rect2(0,y,648,56),read.size()<2); y+=71
		_control(body,"confirm:story_reply:transparent","EXPLICAR QUE PODRÍA PUBLICARSE · 10 MIN",Rect2(0,y,648,56),read.size()<2,14); y+=71
	else:
		y=_card("TU COMPROMISO","Resultado reservado." if str(state.get("stance",""))=="discreet" else "Resultado público posible, sin revelar identidades.",y)
	if not operation.is_empty():
		y=_card("EL EXPEDIENTE",str(operation.get("outcome_label","Consulta objetivos, evidencia y acceso en Operaciones.")),y,"mission:"+str(row.mission))
	if bool(state.get("introduced",false)) and str(operation.get("status","")) in ["completed","failed"]:
		var result_text := str(row.failed) if str(operation.status)=="failed" else str(row.public if str(operation.outcome_id)=="public" else row.protected)
		y=_card("LA RESPUESTA DEL CONTACTO",result_text,y)
		if not bool(state.get("acknowledged",false)):
			if str(operation.status)=="failed":
				_control(body,"do:story_settle:accept","RESPONDER AL CONTACTO · 5 MIN",Rect2(0,y,648,56)); y+=71
			else:
				var vendor_name: String=str(_get_row("vendors",str(row.vendor)).get("name","el comercio del contacto"))
				if not bool(row.kept_promise): y=_card("LA PROMESA IMPORTA","Habías ofrecido mantener el resultado reservado. La fuente recuerda que lo hiciste público y reduce su oferta, sin bloquearte el regreso ni el comercio.",y)
				y=_card("CÓMO CONTINUAR","Elige un respaldo permanente del %d%% en %s o %d CR por tu tiempo. No puedes cobrar ambos ni repetir el acuerdo. Se aplica el mejor descuento, sin sumarlos." % [int(row.favor_percent),vendor_name,int(row.fee)],y)
				_control(body,"confirm:story_settle:favor","ACEPTAR RESPALDO · 5 MIN",Rect2(0,y,648,56)); y+=71
				_control(body,"confirm:story_settle:fee","PEDIR %d CR POR TU TIEMPO · 5 MIN" % int(row.fee),Rect2(0,y,648,56)); y+=71
		else:
			y=_card("DECISIÓN CONSERVADA",str(state.get("result","")),y)
			if str(state.get("settlement",""))=="favor": y=_card("EL COMERCIO DEL CONTACTO","El descuento ya está aplicado al precio del catálogo.",y,"open:exchange:"+str(row.vendor))
		if str(operation.get("outcome_id",""))=="public" and not bool(state.get("shared",false)):
			_control(body,"confirm:story_share","COMPARTIR EL RESULTADO PÚBLICO",Rect2(0,y,648,56),false,14); y+=71
	for record: Dictionary in state.get("messages",[]): y=_card("CONVERSACIÓN PRIVADA",str(record.text),y)
	_finish(y)

func _storage_page() -> void:
	var row := _get_row("properties",subject)
	if row.is_empty() or (not bool(row.get("residential",false)) and int(Dictionary(row.get("state",{})).get("lease_until",0))<=0): _notice("ALMACÉN NO DISPONIBLE","Necesitas una vivienda propia o alquilada."); return
	var available := bool(row.on_site) and bool(row.open_now)
	var hint := "Guarda o recupera equipo sin perder cantidad ni estado." if bool(row.get("residential",false)) else "Contrato vencido: solo puedes recuperar equipo en horario público."
	if not available: hint+=" Viaja a la vivienda antes de actuar."
	var y := _section("ALMACÉN",str(row.name)+" · %d/%d plazas\n" % [Array(row.state.get("storage",[])).size(),int(row.capacity)]+hint)
	for group: String in ["storage","inventory"]:
		y=_section("GUARDADO" if group=="storage" else "EN TU EQUIPO", "", y)
		var items: Array=row.get("stored_items",[]) if group=="storage" else snapshot.get("inventory",[])
		for item: Dictionary in items:
			var panel := _panel(body,Rect2(0,y,648,120))
			_text(panel,str(item.name),Rect2(17,10,410,46),18,ink,true)
			var condition: String=str({"good":"Buen estado","worn":"Desgastado","damaged":"Dañado","broken":"Roto","pristine":"Impecable"}.get(str(item.get("condition","")),"Estado no disponible"))
			_text(panel,"%d unidades · %s" % [int(item.quantity),condition],Rect2(17,62,400,43),14,muted)
			_control(panel,"do:"+("withdraw:" if group=="storage" else "deposit:")+str(item.instance_id),"RECUPERAR" if group=="storage" else "GUARDAR",Rect2(438,36,192,55),not available or (group=="inventory" and (not bool(row.get("residential",false)) or Array(row.state.get("storage",[])).size()>=int(row.capacity) or (not bool(row.owned) and int(row.lease_remaining)<=10))),14)
			y+=135
		if items.is_empty(): y=_card("VACÍO","No hay equipo en esta sección.",y)
	_finish(y)



func _trunk_page() -> void:
	var row := _get_row("vehicles",subject)
	if row.is_empty() or not bool(row.owned): _notice("MALETERO NO DISPONIBLE","Necesitas un vehículo propio."); return
	var used := Array(row.get("stored_items",[])).size()+int(row.get("reserved_cargo",0))
	var y := _section("MALETERO",str(row.name)+" · %d / %d plazas\nCada traslado consume cinco minutos. El equipo equipado no se puede guardar." % [used,int(row.storage)])
	if int(row.get("reserved_cargo",0))>0: y=_card("CARGA ASIGNADA","%d plazas reservadas hasta entregar o devolver el reparto." % int(row.reserved_cargo),y,"open:work")
	for group: String in ["stored_items","inventory"]:
		y=_section("EN EL VEHÍCULO" if group=="stored_items" else "EN TU EQUIPO","",y)
		var items: Array=row.get(group,[]) if group=="stored_items" else snapshot.get("inventory",[])
		for item: Dictionary in items:
			var panel := _panel(body,Rect2(0,y,648,125))
			_text(panel,str(item.name),Rect2(17,10,405,45),18,ink,true)
			var condition: String=str({"good":"Buen estado","worn":"Desgastado","damaged":"Dañado","broken":"Roto","pristine":"Impecable"}.get(str(item.get("condition","")),"Estado no disponible"))
			_text(panel,"%d unidades · %s" % [int(item.quantity),condition],Rect2(17,61,405,45),14,muted)
			_control(panel,"do:"+("trunk_withdraw:" if group=="stored_items" else "trunk_deposit:")+str(item.instance_id),"RECUPERAR" if group=="stored_items" else "GUARDAR",Rect2(438,36,192,55),group=="inventory" and used>=int(row.storage),14)
			y+=140
		if items.is_empty(): y=_card("VACÍO","No hay equipo en esta sección.",y)
	_finish(y)

func _work_page() -> void:
	var selected := _get_row("jobs",subject)
	if route=="job" and selected.is_empty(): _notice("ENCARGO NO DISPONIBLE","Puedes volver al tablón para elegir otro trabajo."); return
	var y := _section(str(selected.get("name","")) if route=="job" else "GANARSE LA VIDA",str(selected.get("contact","")) if route=="job" else "Turnos y repartos con tiempo, esfuerzo y pago real. Los cupos se renuevan por día de juego; no hay recompensas por ausencia.")
	if route=="job" and not str(snapshot.get("message","")).is_empty():
		y=_card("NO SE COMPLETÓ" if bool(snapshot.get("error",false)) else "CONFIRMADO",str(snapshot.message),y)
		_control(body,"retry" if bool(snapshot.get("can_retry",false)) else "dismiss","REINTENTAR" if bool(snapshot.get("can_retry",false)) else "CERRAR AVISO",Rect2(0,y,648,50)); y+=65
	for row: Dictionary in snapshot.get("jobs",[]):
		if route=="job" and str(row.id)!=subject: continue
		if route=="work":
			y=_card(str(row.name),"%d CR · %s\n%s" % [int(row.pay),"REPARTO EN CURSO" if bool(row.active) else ("CUPO DE HOY" if bool(row.available_today) else "CUPO UTILIZADO"),str(row.description)],y,"open:job:"+str(row.id))
		else:
			_picture(body,row.get("image"),Rect2(0,y,648,250)); y+=265
			y=_card(str(row.contact),str(row.description),y)
			y=_card("CONDICIONES","Pago: %d CR al terminar · +%d estrés\n%s\nLugar de la siguiente acción: %s\n%s" % [int(row.pay),int(row.stress),("Carga y descarga: %d min cada una, más el viaje. Carga sin caducidad. Cancelar devuelve el paquete al origen y no reinicia el cupo." % int(row.minutes)) if int(row.cargo)>0 else ("Turno presencial: %d min. Un turno por día." % int(row.minutes)),str(row.location_name),str(row.reason) if not bool(row.can_act) else "Puedes realizar la siguiente acción."],y)
			_control(body,"confirm:work","ENTREGAR Y COBRAR" if bool(row.active) else ("RECOGER CARGA" if int(row.cargo)>0 else "REALIZAR TURNO"),Rect2(0,y,648,56),not bool(row.can_act)); y+=71
			_control(body,"do:locate_job","IR AL DESTINO" if bool(row.active) else "IR AL ENCARGO",Rect2(0,y,648,56)); y+=71
			if bool(row.active):
				y=_card("DEVOLVER LA CARGA","Para cancelar, regresa al origen en su horario público. Puedes seguir usando el resto del juego mientras el encargo está pendiente.",y)
				_control(body,"do:locate_job:origin","VOLVER AL ORIGEN",Rect2(0,y,648,56)); y+=71
				_control(body,"confirm:cancel_delivery","DEVOLVER Y CANCELAR",Rect2(0,y,648,56),not bool(row.get("can_cancel",false))); y+=71
	if route=="work":
		for entry: Dictionary in Array(snapshot.get("work_journal",[])).slice(0,8): y=_card("ACTIVIDAD RECIENTE",str(entry.body),y)
	_finish(y)


func search_results(text: String) -> Array:
	var result: Array=[]
	var terms := text.to_lower().strip_edges().split(" ",false)
	if terms.is_empty(): return result
	for group: String in ["articles","properties","vehicles"]:
		for row: Dictionary in snapshot.get(group,[]):
			var title := str(row.get("title",row.get("name","")))
			var content := (title+" "+str(row.get("summary",row.get("body","")))+" "+str(row.get("district",""))).to_lower()
			var matches := true
			for term: String in terms:
				if not content.contains(term): matches=false; break
			if matches: result.append({"title":title,"route":"article" if group=="articles" else ("property" if group=="properties" else "vehicle"),"id":row.id,"group":group})
	for row: Dictionary in snapshot.get("properties",[]):
		var content := (str(row.title)+" "+str(row.testimony)+" "+str(row.contact_name)).to_lower()
		var matches := true
		for term: String in terms:
			if not content.contains(term): matches=false; break
		if matches: result.append({"title":row.title,"route":"forum","id":row.id,"group":"Comunidad"})
	for vendor: Dictionary in snapshot.get("vendors",[]):
		if bool(vendor.darknet) and not bool(snapshot.get("darknet_access",false)): continue
		for offer: Dictionary in vendor.offers:
			var content := (str(vendor.name)+" "+str(offer.name)).to_lower()
			var matches := true
			for term: String in terms:
				if not content.contains(term): matches=false; break
			if matches: result.append({"title":offer.name,"route":"darkproduct" if bool(vendor.darknet) else "product","id":str(vendor.id)+"~"+str(offer.item_id),"group":vendor.name})
	for profile: Dictionary in snapshot.get("profiles",[]):
		var content := (str(profile.name)+" "+str(profile.handle)+" "+str(profile.bio)).to_lower()
		var matches := true
		for term: String in terms:
			if not content.contains(term): matches=false; break
		if matches: result.append({"title":profile.name,"route":"profile","id":profile.id,"group":"Persona en Ghostline"})
	for post: Dictionary in snapshot.get("posts",[]):
		var content := (str(post.get("author",""))+" "+str(post.get("text",post.get("body","")))).to_lower()
		var matches := true
		for term: String in terms:
			if not content.contains(term): matches=false; break
		if matches: result.append({"title":str(post.get("author",""))+" · "+str(post.get("text",post.get("body",""))).left(75),"route":"post","id":post.id,"group":"Publicación en Ghostline"})
	for story: Dictionary in snapshot.get("stories",[]):
		var content := (str(story.title)+" "+str(story.intro)+" "+str(story.name)).to_lower()
		var matches := true
		for term: String in terms:
			if not content.contains(term): matches=false; break
		if matches: result.append({"title":story.title,"route":"story","id":story.id,"group":"Historia comunitaria"})
	for job: Dictionary in snapshot.get("jobs",[]):
		var content := (str(job.name)+" "+str(job.contact)+" "+str(job.description)).to_lower()
		var matches := true
		for term: String in terms:
			if not content.contains(term): matches=false; break
		if matches: result.append({"title":job.name,"route":"job","id":job.id,"group":"Trabajo"})
	return result

func _search_page() -> void:
	var y := _section("BÚSQUEDA",query)
	var results := search_results(query)
	for row: Dictionary in results: y=_card(str(row.title),str(row.group),y,"open:"+str(row.route)+":"+str(row.id))
	if results.is_empty(): y=_card("SIN RESULTADOS","Prueba con un nombre o barrio. La búsqueda solo muestra información publicada o anuncios públicos.",y)
	_finish(y)

func _favorites_page() -> void:
	var y := _section("FAVORITOS","Tus enlaces guardados se conservan al cargar la partida.")
	for link: String in snapshot.get("favorites",[]):
		var path := link.trim_prefix("nexus://internet/").get_slice("?",0)
		var id := link.get_slice("?id=",1) if link.contains("?id=") else ""
		var title := "Mi perfil de Ghostline" if path=="myprofile" else str(ADDRESSES.get(path,"Favorito"))
		for group: String in ["properties","vehicles","articles","vendors","stories","jobs","profiles","posts"]:
			var row := _get_row(group,id)
			if not row.is_empty(): title=str(row.get("title",row.get("name",title)))
		if path=="post":
			var row := _get_row("posts",id)
			title=str(row.get("author","Publicación"))+" · "+str(row.get("text",row.get("body",""))).left(100) if not row.is_empty() else "Publicación no disponible"
		if path in ["product","darkproduct"]:
			var vendor := _get_row("vendors",id.get_slice("~",0))
			title="Producto no disponible"
			if not bool(vendor.get("darknet",false)) or bool(snapshot.get("darknet_access",false)):
				for offer: Dictionary in vendor.get("offers",[]):
					if str(offer.item_id)==id.get_slice("~",1): title=str(offer.name)
		y=_card(title,str(TITLES.get(path,"Internet"))+" · "+str(ADDRESSES.get(path,"Enlace guardado")),y,"link:"+link)
	if Array(snapshot.get("favorites",[])).is_empty(): y=_card("SIN FAVORITOS","Usa la estrella del navegador para guardar un anuncio o artículo.",y)
	_finish(y)

func _compare_page() -> void:
	var y := _section("COMPARAR VIVIENDAS","Hasta dos anuncios. No hay una propiedad correcta para todas las vidas.")
	for id: String in compare_ids:
		var row := _get_row("properties",id)
		if row.is_empty(): continue
		y=_card(str(row.name),"%d CR · %d plazas · Seguridad %d\n%s\n%s" % [int(row.price),int(row.storage_capacity),int(row.security),str(row.district),str(row.summary)],y,"open:property:"+id,row.get("image"))
	_finish(y)

func _footer_band() -> void:
	var message := str(snapshot.get("message",""))
	if not message.is_empty() and route!="job":
		var panel := _panel(canvas,Rect2(26,1092,668,95),danger if bool(snapshot.get("error",false)) else primary)
		var social_retry := route in ["ghostline","compose","post"] and bool(snapshot.get("can_retry",false))
		_text(panel,message.left(142)+("…" if message.length()>142 else ""),Rect2(16,11,348 if social_retry else 478,77),14,ink)
		if social_retry:
			_control(panel,"retry","REINTENTAR",Rect2(374,19,135,57),false,12)
			_control(panel,"dismiss","EDITAR",Rect2(519,19,133,57),false,12)
		else: _control(panel,"retry" if bool(snapshot.get("can_retry",false)) else "dismiss","REINTENTAR" if bool(snapshot.get("can_retry",false)) else "CERRAR",Rect2(513,19,139,57),false,12)
	elif route=="index":
		_control(canvas,"news_filter:actualidad","ACTUALIDAD",Rect2(26,1097,330,70))
		_control(canvas,"news_filter:historias","ARCHIVO DE HISTORIAS",Rect2(369,1097,325,70),false,14)
	elif route=="article":
		var article := _get_row("articles",subject)
		_control(canvas,"open:index","VOLVER A INDEX",Rect2(26,1097,330,70))
		if not str(article.get("mission_id","")).is_empty():
			var status := str(Dictionary(article.get("mission_state",{})).get("status","available"))
			var action := "confirm:accept_article" if status in ["available","tracked","discovered",""] else "mission:"+str(article.mission_id)
			_mission_button(canvas,action,"ACEPTAR CASO" if action.begins_with("confirm:") else "VER OPERACIÓN",Rect2(369,1097,325,70))
		else: _control(canvas,"favorite","GUARDAR ARTÍCULO",Rect2(369,1097,325,70))
	elif route in ["property","residence","forum","message","storage"] and not _get_row("properties",subject).is_empty():
		var row := _get_row("properties",subject)
		_control(canvas,"route","IR AL LUGAR" if not bool(row.on_site) else "VER UBICACIÓN",Rect2(26,1097,330,70))
		_control(canvas,"do:visit","COMPROBAR ACCESO",Rect2(369,1097,325,70),not bool(row.on_site) or not bool(row.open_now),14)
	elif route=="story":
		var row := _get_row("stories",subject)
		_control(canvas,"open:ghostline","COMUNIDADES",Rect2(26,1097,330,70))
		if not Dictionary(row.get("operation",{})).is_empty(): _control(canvas,"mission:"+str(row.mission),"VER OPERACIÓN",Rect2(369,1097,325,70))
		else: _control(canvas,"open:messages","MENSAJES",Rect2(369,1097,325,70))
	elif route=="job" and not _get_row("jobs",subject).is_empty():
		var job := _get_row("jobs",subject)
		_control(canvas,"do:locate_job","IR AL DESTINO" if bool(job.active) else "IR AL ENCARGO",Rect2(26,1097,330,70),false,14)
		_control(canvas,"confirm:work","ENTREGAR Y COBRAR" if bool(job.active) else ("RECOGER CARGA" if int(job.cargo)>0 else "REALIZAR TURNO"),Rect2(369,1097,325,70),not bool(job.can_act),14)
	elif route=="compose":
		_control(canvas,"open:myprofile","CANCELAR",Rect2(26,1097,330,70))
		_control(canvas,"submit_publication","PUBLICAR",Rect2(369,1097,325,70),str(publication_draft.text).strip_edges().is_empty() or str(publication_draft.text).length()>500)
		targets.submit_publication.set_meta("social_primary",true)
	elif route=="ghostline":
		GhostPages.new().quick_composer(self)
	elif route in ["profile","post","myprofile"]:
		_control(canvas,"open:ghostline","FEED",Rect2(26,1097,330,70))
		_control(canvas,"open:messages","CONVERSACIONES",Rect2(369,1097,325,70),false,14)
	elif route in ["vehicle","trunk","motornet"]:
		_control(canvas,"open:motornet","CATÁLOGO Y GARAJE",Rect2(26,1097,330,70),false,13)
		var vehicle := _get_row("vehicles",subject)
		if route=="vehicle" and not vehicle.is_empty() and not bool(vehicle.owned): _control(canvas,"confirm:buy_vehicle","COMPRAR · %d CR" % int(vehicle.price),Rect2(369,1097,325,70),false,14)
		else: _control(canvas,"open:work","TRABAJOS Y REPARTOS",Rect2(369,1097,325,70),false,13)
	elif route in ["product","darkproduct","exchange","darknet"]:
		var dark := route in ["darkproduct","darknet"]
		_control(canvas,"open:"+("darknet" if dark else "exchange"),"VOLVER AL CATÁLOGO",Rect2(26,1097,330,70),false,14)
		_control(canvas,"open:favorites","FAVORITOS",Rect2(369,1097,325,70),false,14)
	else:
		_control(canvas,"open:home","PORTADA",Rect2(26,1097,330,70))
		_control(canvas,"open:messages","MENSAJES",Rect2(369,1097,325,70))

func _confirm_overlay() -> void:
	var shade := ColorRect.new(); shade.position=Vector2.ZERO; shade.size=Vector2(720,1190); shade.color=Color(0,0,0,0.88); shade.mouse_filter=Control.MOUSE_FILTER_STOP; canvas.add_child(shade)
	var panel := _panel(canvas,Rect2(35,405,650,375))
	var row := _get_row("properties",subject)
	var text := ""
	var action := confirmation.get_slice(":",0)
	match action:
		"accept_article":
			var article := _get_row("articles",subject)
			text=str(article.get("title",""))+"\nAceptar inicia y sigue esta investigación en Operaciones. No cuesta Credits ni consume tiempo. Puedes seguir leyendo después; las decisiones y consecuencias se resuelven dentro del caso."
		"rent_home": text="%s\nTres días de juego: %d CR, pagados ahora. Sin deuda ni renovación automática. Renovar añade tiempo al contrato vigente. El equipo nunca se borra al vencer." % [row.name,int(row.get("rent_rate",0))*3]
		"work":
			var job := _get_row("jobs",subject)
			text="%s\n%d minutos. " % [job.name,int(job.minutes)]+("Cobrarás %d CR y aumentarás %d puntos de estrés." % [int(job.pay),int(job.stress)] if bool(job.active) or int(job.cargo)==0 else "Recogerás la carga y reservarás el cupo de hoy. El pago solo se recibe al entregar.")
		"cancel_delivery": text="Devuelve el paquete en el origen. La devolución consume tiempo de descarga; no cobra ni devuelve un pago y el cupo diario sigue utilizado."
		"story_reply":
			var discreet := confirmation.get_slice(":",1)=="discreet"
			text="10 minutos. "+("Prometes mantener el resultado reservado. La fuente confiará más en ti y recordará si luego lo haces público." if discreet else "Adviertes que podrías hacer público el resultado, sin revelar identidades. La fuente sabe qué esperar.")+"\nSe abrirá el caso real en Operaciones. Puedes decidir su resultado después."
		"story_settle":
			var story := _get_row("stories",subject)
			var vendor_name: String=str(_get_row("vendors",str(story.vendor)).get("name","el comercio del contacto"))
			text="5 minutos. "+("Respaldo del %d%% en %s. Permanente; se aplica el mejor favor y no se acumulan descuentos. No recibes los %d CR." % [int(story.favor_percent),vendor_name,int(story.fee)] if confirmation.get_slice(":",1)=="favor" else "Recibes %d CR una sola vez. Renuncias al respaldo del %d%% de este acuerdo. No altera los otros favores que ya tengas." % [int(story.fee),int(story.favor_percent)])
		"story_share": text="Publicarás únicamente que completaste un caso público. No se comparten datos de testigos, compras ni domicilios. Una sola publicación."
		"buy_home":
			var cooperative := confirmation.get_slice(":",1)=="community"
			text="%s\nCoste: %d CR\nAlmacén: %d plazas. %s\nNo te traslada. Acuerdo permanente sin cuotas." % [row.name,int(row.price)*9/10 if cooperative else int(row.price),int(row.storage_capacity)*4/5 if cooperative else int(row.storage_capacity),"20% reservado al bloque." if cooperative else "Capacidad completa."]
			if bool(row.get("rented",false)): text+=" El almacén se conserva; el alquiler prepagado no se reembolsa."
		"buy_vehicle":
			var vehicle := _get_row("vehicles",subject)
			text="%s\nCoste: %d CR.\n" % [vehicle.name,int(vehicle.price)]+("Se añade al garaje. Conservas el coche asignado a la carga hasta entregar o devolver el reparto." if bool(vehicle.get("cargo_vehicle_active",false)) else "Se seleccionará para transporte personal, sin tarifa.")
		"buy_item":
			for vendor: Dictionary in snapshot.get("vendors",[]):
				if str(vendor.id)!=confirmation.get_slice(":",1): continue
				for offer: Dictionary in vendor.offers:
					if str(offer.item_id)==confirmation.get_slice(":",2): text="%s\n1 unidad · %d CR\nEntrega inmediata en Equipo. Instalación y servicios no incluidos." % [offer.name,int(offer.price)]
		"job": text="45 minutos. "+("Consume 1 componente mecánico. 160 CR, 5% vecinal y +1 infraestructura." if confirmation.get_slice(":",1)=="repair" else "Sin materiales. 90 CR y 2% vecinal. Documenta el problema; no lo repara.")+"\nEl descuento se aplica en "+str(row.vendor_name)+". Una resolución por encargo."
		"publish": text="Publicarás tu comprobación del acceso en Ghostline. Cualquiera podrá leerla. No se publica tu compra ni residencia."
	_text(panel,"CONFIRMAR DECISIÓN",Rect2(23,20,602,42),25,ink,true)
	_text(panel,text,Rect2(23,81,602,195),18,ink)
	_control(panel,"commit","CONFIRMAR",Rect2(23,297,287,58)); _control(panel,"cancel_confirm","CANCELAR",Rect2(329,297,298,58))
	targets.cancel_confirm.grab_focus()
	_lock_modal_targets(["commit","cancel_confirm","back"])

func _acceptance_visible() -> bool:
	var status := str(Dictionary(_get_row("articles",subject).get("mission_state",{})).get("status",""))
	return route=="article" and status in ["active","partial"] and not bool(snapshot.get("error",false)) and str(snapshot.get("message","")).begins_with("Misión aceptada:")

func _accepted_overlay() -> void:
	var shade := ColorRect.new(); shade.size=Vector2(720,1190); shade.color=Color(0,0,0,0.88); shade.mouse_filter=Control.MOUSE_FILTER_STOP; canvas.add_child(shade)
	var panel := _panel(canvas,Rect2(35,407,650,341),MISSION_ACCENT)
	_text(panel,"MISIÓN ACEPTADA",Rect2(24,24,602,42),27,MISSION_ACCENT,true)
	var article := _get_row("articles",subject)
	_text(panel,str(article.get("title","")),Rect2(24,88,602,110),23,EDITORIAL_INK,true)
	_text(panel,"Guardada y seguida en Operaciones.",Rect2(24,212,602,30),15,EDITORIAL_MUTED)
	_mission_button(panel,"accepted_operations","IR A OPERACIONES",Rect2(24,267,291,55))
	_control(panel,"accepted_reading","SEGUIR LEYENDO",Rect2(333,267,293,55),false,13)
	targets.accepted_reading.grab_focus()
	_lock_modal_targets(["accepted_operations","accepted_reading","back","hub","notifications"])

func _lock_modal_targets(allowed: Array) -> void:
	for key: String in targets:
		if not allowed.has(key): targets[key].disabled=true
	if is_instance_valid(search_field):
		search_field.editable=false
		search_field.focus_mode=Control.FOCUS_NONE

func handle_back() -> void:
	if not confirmation.is_empty(): confirmation=""; confirm_action=""; _rebuild(); return
	if history_index>0:
		history_index-=1; _restore_history()
	else: navigate.emit(&"back")

func _restore_history() -> void:
	snapshot["message"]=""; snapshot["error"]=false; snapshot["can_retry"]=false
	var entry: Dictionary=browser_history[history_index]
	route=str(entry.route); subject=str(entry.id); query=str(entry.query); saved_scroll=0
	context_changed.emit(context()); _rebuild()

func _activate(id: String) -> void:
	if pending or mouse_dragged or not targets.has(id) or targets[id].disabled: return
	if _acceptance_visible() and id not in ["accepted_operations","accepted_reading","back","hub","notifications"]: return
	if not confirmation.is_empty() and id not in ["commit","cancel_confirm","back"]: return
	var action_id: String=str(targets[id].get_meta("action_id",id))
	var activation_generation := content_generation
	pending=true; active_id=id; activation_time=0
	await get_tree().create_timer(0.12 if reduced else 0.22).timeout
	if not is_inside_tree(): return
	if activation_generation!=content_generation: return
	pending=false
	id=action_id
	if id=="submit_publication":
		if str(publication_draft.id).is_empty(): publication_draft["id"]=LifeState.create_id()
		context_changed.emit(context())
		social_submitted.emit("social_publish",str(publication_draft.id),JSON.stringify({"text":publication_draft.text,"photo_id":publication_draft.photo_id})); return
	if id=="submit_comment":
		social_submitted.emit("social_comment",subject,str(comment_drafts.get(subject,""))); return
	if id.begins_with("photo:"):
		publication_draft["photo_id"]="" if id=="photo:none" else id.trim_prefix("photo:")
		context_changed.emit(context()); saved_scroll=page_scroll.scroll_vertical; _rebuild(); return
	if id in ["accepted_operations","accepted_reading"]:
		var mission_id := str(_get_row("articles",subject).get("mission_id",""))
		action_requested.emit("dismiss",subject,0)
		if id=="accepted_operations": action_requested.emit("mission:"+mission_id,subject,0)
		return
	if id.begins_with("news_filter:"):
		news_filter=id.get_slice(":",1); saved_scroll=0; context_changed.emit(context()); _rebuild(); return
	if id.begins_with("social:"):
		saved_scroll=page_scroll.scroll_vertical
		action_requested.emit(id.get_slice(":",1)+":"+id.get_slice(":",3),id.get_slice(":",2).uri_decode(),0); return
	if id.begins_with("social_filter:") or id.begins_with("housing_filter:") or id.begins_with("vehicle_filter:") or id.begins_with("market_filter:") or id.begins_with("vehicle_view:"):
		var filter := id.get_slice(":",0); var value := id.get_slice(":",1)
		set(filter,value); saved_scroll=0; context_changed.emit(context()); _rebuild(); return
	if id=="back" or id=="history_back": handle_back(); return
	if id in ["hub","notifications"]: context_changed.emit(context()); navigate.emit(StringName(id)); return
	if id=="history_forward": history_index+=1; _restore_history(); return
	if id=="search": open_url("search","",search_field.text.strip_edges()); return
	if id=="saved": open_url("favorites"); return
	if id.begins_with("site:"): open_url(id.get_slice(":",1)); return
	if id.begins_with("open:"):
		var destination := id.get_slice(":",1)
		open_url(destination,id.trim_prefix("open:"+destination+":") if id.count(":")>=2 else "")
		if route=="article": action_requested.emit("read",subject,0)
		return
	if id.begins_with("link:"): action_requested.emit(id,subject,0); return
	if id.begins_with("mission:"): action_requested.emit(id,subject,0); return
	if id=="compare_toggle":
		if compare_ids.has(subject): compare_ids.erase(subject)
		else:
			if compare_ids.size()==2: compare_ids.pop_front()
			compare_ids.append(subject)
		context_changed.emit(context()); saved_scroll=page_scroll.scroll_vertical; _rebuild(); return
	if id.begins_with("confirm:"):
		confirmation=id.trim_prefix("confirm:"); confirm_action=confirmation; saved_scroll=page_scroll.scroll_vertical; _rebuild(); return
	if id=="cancel_confirm": confirmation=""; confirm_action=""; _rebuild(); return
	var action := id.trim_prefix("do:")
	if id=="commit": action=confirmation; confirmation=""; confirm_action=""
	saved_scroll=page_scroll.scroll_vertical
	action_requested.emit(action,_link(route,subject) if action=="favorite" else subject,0)

func update_publication_text(value: String) -> void:
	publication_draft["text"]=value; context_changed.emit(context())
	if targets.has("submit_publication"): targets.submit_publication.disabled=value.strip_edges().is_empty() or value.length()>500

func update_comment_text(value: String) -> void:
	comment_drafts[subject]=value; context_changed.emit(context())
	if targets.has("submit_comment"): targets.submit_comment.disabled=value.strip_edges().is_empty() or value.length()>280

func social_committed(action: String, id: String) -> void:
	if action=="social_publish":
		publication_draft={"id":"","text":"","photo_id":""}; open_url("post",id)
	elif action=="social_comment": comment_drafts.erase(id)
	context_changed.emit(context())

func handle_touch(event: InputEvent) -> bool:
	if not confirmation.is_empty() or _acceptance_visible():
		if event is InputEventScreenDrag: return true
		if event is InputEventScreenTouch:
			if event.pressed: touch_origin=event.position; touch_down=true; return true
			if not touch_down: return true
			touch_down=false
			if event.position.distance_to(touch_origin)>10: return true
			for key: String in targets:
				var button: Button=targets[key]
				if not button.disabled and button.get_global_rect().has_point(event.position) and button.get_global_rect().has_point(touch_origin): _activate(key); break
			return true
	if editor_touch:
		if event is InputEventScreenTouch and not event.pressed: editor_touch=false
		return false
	if event is InputEventScreenTouch and event.pressed:
		for editor: TextEdit in [publication_editor,comment_editor]:
			if is_instance_valid(editor) and editor.is_visible_in_tree() and editor.get_global_rect().has_point(event.position) and (page_scroll.get_global_rect().has_point(event.position) or (route=="ghostline" and canvas.is_ancestor_of(editor) and not body.is_ancestor_of(editor))):
				editor.grab_focus(); editor_touch=true; touch_down=false
				return false
	if event is InputEventScreenTouch and is_instance_valid(search_field) and search_field.is_visible_in_tree() and search_field.get_global_rect().has_point(event.position):
		if event.pressed: search_field.grab_focus()
		return false
	if event is InputEventScreenTouch and not event.pressed:
		if event.position.distance_to(touch_origin)>10: touch_scrolled=true
		var pressed_target := ""
		var released_target := ""
		for id: String in targets:
			var button: Button=targets[id]
			if button.disabled: continue
			if button.get_global_rect().has_point(touch_origin): pressed_target=id
			if button.get_global_rect().has_point(event.position): released_target=id
		if pressed_target!=released_target: touch_scrolled=true
	return super.handle_touch(event)

func _draw_console() -> void:
	canvas.draw_rect(Rect2(0,0,720,1280),Color.BLACK)
	_frame(Rect2(12,12,690,1250),ink)
	canvas.draw_line(Vector2(28,74),Vector2(690,74),Color(primary,0.5),1)
	for i in range(6):
		if SITE_NAMES[i]==("GHOSTLINE" if route=="story" else str(TITLES.get(route,""))): canvas.draw_rect(Rect2(40+(i%3)*224,173+(i/3)*47,188,3),primary)
	if not reduced:
		var x := 28+fmod(elapsed*60,635)
		canvas.draw_line(Vector2(x,1190),Vector2(x+28,1190),Color(primary,0.6),1)
	for pair in [["back",Rect2(78,1200,116,55)],["hub",Rect2(298,1195,127,65)],["notifications",Rect2(555,1200,83,55)]]: _frame(pair[1],primary,hot_id==pair[0] or focus_id==pair[0])
	canvas.draw_polyline(PackedVector2Array([Vector2(115,1210),Vector2(95,1227),Vector2(115,1244)]),ink,3,true)
	canvas.draw_line(Vector2(96,1227),Vector2(140,1227),ink,3)
	canvas.draw_polyline(PackedVector2Array([Vector2(345,1240),Vector2(345,1219),Vector2(361,1206),Vector2(378,1219),Vector2(378,1240),Vector2(345,1240)]),primary,3,true)
	canvas.draw_arc(Vector2(590,1221),11,PI,TAU,24,ink,2,true)
	canvas.draw_polyline(PackedVector2Array([Vector2(579,1221),Vector2(577,1235),Vector2(603,1235),Vector2(601,1221)]),ink,2,true)
	var unread := int(snapshot.get("unread",0))
	if unread>0: canvas.draw_rect(Rect2(608,1201,25,22),danger); canvas.draw_string(mono,Vector2(610,1217),str(mini(unread,99)),HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color.BLACK)
