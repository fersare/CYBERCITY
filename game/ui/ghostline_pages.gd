extends RefCounted

const Culture = preload("res://living_city/social_culture.gd")
const Art = preload("res://ui/visual_asset_registry.gd")
const ACCENT := Color("c697fb")
const INK := Color("f3edf9")
const MUTED := Color("ada0bd")
var ui: Control

func build(console: Control) -> void:
	ui=console
	ui.body.set_meta("site_identity","ghostline")
	match str(ui.route):
		"ghostline": _feed()
		"profile", "myprofile": _profile()
		"post": _conversation()
		"compose": _compose()

func _text(parent: Control, value: String, rect: Rect2, px := 18, color := INK, heading := false, literal := false) -> Label:
	var label: Label=ui._text(parent,value,rect,px,color,heading)
	# Literal user text is not a production separator; preserve URLs and punctuation.
	if literal:
		label.text=value; label.set_meta("social_user_text",true)
	return label

func _button(parent: Control, id: String, label: String, rect: Rect2, primary := false, disabled := false) -> Button:
	ui._control(parent,id,label,rect,disabled,16)
	var last: Button
	for target: Button in ui.targets.values():
		if target.get_parent()==parent and str(target.get_meta("action_id",""))==id: last=target
	last.set_meta("social_action",true)
	last.set_meta("social_primary",primary)
	return last

func _rule(parent: Control, y: float, width := 648.0) -> void:
	var layer := Control.new(); layer.position=Vector2(0,y); layer.size=Vector2(width,1); layer.mouse_filter=Control.MOUSE_FILTER_IGNORE; parent.add_child(layer)
	layer.draw.connect(func(): layer.draw_line(Vector2.ZERO,Vector2(width,0),Color("403149"),1))

func _header(title := "") -> float:
	var mark := Control.new(); mark.position=Vector2(2,6); mark.size=Vector2(33,39); mark.mouse_filter=Control.MOUSE_FILTER_IGNORE; ui.body.add_child(mark)
	mark.draw.connect(func():
		var shape := PackedVector2Array([Vector2(16,0),Vector2(31,10),Vector2(31,36),Vector2(23,30),Vector2(16,36),Vector2(8,30),Vector2(1,36),Vector2(1,10),Vector2(16,0)])
		mark.draw_polyline(shape,ACCENT,2.5,true)
		mark.draw_line(Vector2(10,15),Vector2(10,20),ACCENT,3)
		mark.draw_line(Vector2(22,15),Vector2(22,20),ACCENT,3)
	)
	_text(ui.body,"ghostline",Rect2(48,0,300,64),40,INK,true)
	var profile_button := _button(ui.body,"open:myprofile","Mi perfil",Rect2(339,4,120,56))
	profile_button.set_meta("social_author_link",true)
	var avatar_button := _button(ui.body,"open:myprofile","",Rect2(459,8,42,46))
	avatar_button.set_meta("social_author_link",true)
	_avatar(avatar_button,ui.snapshot.get("own_profile",{}),Rect2(1,2,40,40))
	var publish := _button(ui.body,"open:compose","Publicar",Rect2(511,4,137,56),true)
	for child: Node in publish.get_children():
		if child is Label: child.position.x=41; child.size.x=92; child.add_theme_font_size_override("font_size",19); child.add_theme_color_override("font_color",Color("170c21")); child.add_theme_font_override("font",ui.display)
	_icon(publish,"pencil",Rect2(12,17,22,22),Color("170c21"))
	_rule(ui.body,77)
	var signal_layer := Control.new(); signal_layer.position=Vector2(0,76); signal_layer.size=Vector2(648,3); signal_layer.mouse_filter=Control.MOUSE_FILTER_IGNORE; ui.body.add_child(signal_layer); ui.panel_nodes.append(signal_layer)
	signal_layer.draw.connect(func():
		var x: float=0 if ui.reduced else fmod(ui.elapsed*24,595)
		signal_layer.draw_line(Vector2(x,0),Vector2(x+45,0),Color(ACCENT,0.6),1)
	)
	if title.is_empty(): return 93
	_text(ui.body,title,Rect2(0,96,648,42),26,INK,true)
	return 155

func _icon(parent: Control, kind: String, rect: Rect2, color := MUTED) -> void:
	var glyph := Control.new(); glyph.position=rect.position; glyph.size=rect.size; glyph.mouse_filter=Control.MOUSE_FILTER_IGNORE; parent.add_child(glyph)
	glyph.draw.connect(func():
		var points := PackedVector2Array()
		match kind:
			"heart": points=PackedVector2Array([Vector2(12,22),Vector2(2,12),Vector2(1,7),Vector2(4,3),Vector2(8,3),Vector2(12,7),Vector2(16,3),Vector2(20,3),Vector2(23,7),Vector2(22,12),Vector2(12,22)])
			"reply": points=PackedVector2Array([Vector2(2,2),Vector2(23,2),Vector2(23,17),Vector2(10,17),Vector2(4,23),Vector2(4,17),Vector2(2,17),Vector2(2,2)])
			"save": points=PackedVector2Array([Vector2(4,2),Vector2(20,2),Vector2(20,23),Vector2(12,17),Vector2(4,23),Vector2(4,2)])
			"pencil": points=PackedVector2Array([Vector2(3,17),Vector2(17,3),Vector2(22,8),Vector2(8,22),Vector2(3,22),Vector2(3,17)])
			"image":
				points=PackedVector2Array([Vector2(1,2),Vector2(23,2),Vector2(23,23),Vector2(1,23),Vector2(1,2)])
				glyph.draw_polyline(PackedVector2Array([Vector2(2,21),Vector2(9,12),Vector2(14,18),Vector2(18,14),Vector2(23,20)]),color,1.7,true)
				glyph.draw_circle(Vector2(17,8),2,color)
			"send": points=PackedVector2Array([Vector2(1,10),Vector2(24,1),Vector2(16,24),Vector2(11,14),Vector2(1,10),Vector2(24,1),Vector2(11,14)])
		if not points.is_empty(): glyph.draw_polyline(points,color,1.8,true)
	)

func _metric(parent: Control, id: String, kind: String, count: String, rect: Rect2, active := false) -> void:
	var button := _button(parent,id,"",rect)
	button.set_meta("social_metric",true); button.tooltip_text={"heart":"Me gusta","reply":"Respuestas","save":"Guardar"}.get(kind,kind)
	_icon(button,kind,Rect2(10,12,24,24),ACCENT if active else MUTED)
	_text(button,count,Rect2(48,9,rect.size.x-52,32),20,INK)

# A curated feed mixes everyday life with events, rather than burying thirty
# authored photo posts below a stack of old system broadcasts. No post is deleted.
func _feed_rows() -> Array:
	var own: Array=[]; var everyday: Array=[]; var events: Array=[]; var result: Array=[]
	for row: Dictionary in ui.snapshot.get("posts",[]):
		var account := _account(str(row.get("account_id","")))
		if ui.social_filter=="following" and not bool(account.get("following",false)): continue
		if ui.social_filter=="saved" and not bool(row.get("saved",false)): continue
		if str(row.get("account_id",""))=="protagonist": own.append(row)
		elif bool(row.get("editorial",false)): everyday.append(row)
		else: events.append(row)
	result.append_array(own)
	if ui.social_filter=="saved": result.append_array(events); result.append_array(everyday); return result
	var i := 0; var j := 0
	while i<everyday.size() or j<events.size():
		for _slot in range(2):
			if i<everyday.size(): result.append(everyday[i]); i+=1
		if j<events.size(): result.append(events[j]); j+=1
	return result

func _avatar(parent: Control, account: Dictionary, rect: Rect2) -> void:
	var texture: Texture2D=account.get("avatar")
	if texture!=null:
		var frame := Control.new(); frame.position=rect.position; frame.size=rect.size; frame.clip_contents=true; frame.mouse_filter=Control.MOUSE_FILTER_IGNORE; parent.add_child(frame)
		var image := TextureRect.new(); image.expand_mode=TextureRect.EXPAND_IGNORE_SIZE; image.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
		image.size=rect.size; image.texture=texture; image.mouse_filter=Control.MOUSE_FILTER_IGNORE
		var shader := Shader.new(); shader.code="shader_type canvas_item; uniform vec2 uv_origin=vec2(0.0); uniform vec2 uv_extent=vec2(1.0); void fragment(){ vec4 c=texture(TEXTURE,UV); vec2 mask_uv=(UV-uv_origin)/uv_extent; c.a *= 1.0-smoothstep(0.485,0.5,length(mask_uv-vec2(0.5))); COLOR=c; }"
		var material := ShaderMaterial.new(); material.shader=shader
		if texture is AtlasTexture:
			var atlas: AtlasTexture=texture
			material.set_shader_parameter("uv_origin",atlas.region.position/atlas.atlas.get_size())
			material.set_shader_parameter("uv_extent",atlas.region.size/atlas.atlas.get_size())
		image.material=material; frame.add_child(image)
		frame.draw.connect(func(): frame.draw_arc(rect.size/2,rect.size.x/2-1,0,TAU,48,Color(ACCENT,0.5),1,true))
	else:
		var badge := Control.new(); badge.position=rect.position; badge.size=rect.size; badge.mouse_filter=Control.MOUSE_FILTER_IGNORE; parent.add_child(badge)
		badge.draw.connect(func():
			badge.draw_circle(rect.size/2,rect.size.x/2,Color("24192f"))
			badge.draw_arc(rect.size/2,rect.size.x/2-1,0,TAU,32,Color(ACCENT,0.4),1,true)
		)
		var initials := ""
		for word: String in str(account.get("name","?")).split(" ",false):
			if initials.length()<2: initials+=word.left(1)
		_text(badge,initials.to_upper(),Rect2(9,rect.size.y/2-14,rect.size.x-14,31),18,ACCENT,true)

func _verified(parent: Control, rect: Rect2, account: Dictionary) -> void:
	if not bool(account.get("verified",false)): return
	var badge := Control.new(); badge.position=rect.position; badge.size=rect.size; badge.mouse_filter=Control.MOUSE_FILTER_IGNORE; parent.add_child(badge)
	badge.draw.connect(func():
		badge.draw_colored_polygon(PackedVector2Array([Vector2(11,0),Vector2(22,11),Vector2(11,22),Vector2(0,11)]),ACCENT)
		badge.draw_polyline(PackedVector2Array([Vector2(6,11),Vector2(10,15),Vector2(16,7)]),Color("16101d"),2,true)
	)

func _account(id: String) -> Dictionary:
	return ui._get_row("profiles",id)

func _post(row: Dictionary, y: float) -> float:
	var account := _account(str(row.get("account_id","")))
	if account.is_empty(): account={"name":str(row.get("author","Residente")),"handle":"@resident"}
	var text := str(row.get("text",row.get("body","")))
	var text_height: float=ui._height(text,616,22)
	var photo: Texture2D=row.get("image")
	var photo_height := 346.5 if photo!=null else 0.0
	var link := str(row.get("deep_link",""))
	var link_height := 64.0 if not link.is_empty() else 0.0
	var height := 204+text_height+photo_height+link_height
	var panel: Control=ui._panel(ui.body,Rect2(0,y,648,height),ACCENT)
	panel.set_meta("social_post",str(row.id))
	panel.set_meta("social_editorial",true)
	_avatar(panel,account,Rect2(16,17,82,82))
	var name := str(account.name)
	var name_width := minf(360,ui.display.get_string_size(name,HORIZONTAL_ALIGNMENT_LEFT,-1,25).x+30)
	var author := _button(panel,"open:myprofile" if str(row.get("account_id",""))=="protagonist" else "open:profile:"+str(account.id),name,Rect2(105,19,maxf(125,name_width),42))
	for child: Node in author.get_children():
		if child is Label: child.add_theme_font_size_override("font_size",25); child.add_theme_font_override("font",ui.display)
	author.set_meta("social_author_link",true); author.tooltip_text=str(account.get("verification",""))
	_verified(panel,Rect2(113+maxf(125,name_width),30,22,22),account)
	var age := maxi(0,int(ui.snapshot.get("total_minutes",0))-int(row.get("created_at",row.get("posted_at",0))))
	var stamp := "Patrocinado" if bool(row.get("sponsored",false)) else ("Ahora" if age<1 else "%d min" % age if age<60 else "%d h" % (age/60))
	_text(panel,str(account.handle)+" · "+stamp,Rect2(120,67,508,30),17,MUTED)
	var details := _button(panel,"open:post:"+str(row.id),"···",Rect2(584,19,48,44))
	details.set_meta("social_author_link",true); details.tooltip_text="Abrir publicación y conversación"
	_text(panel,text,Rect2(16,113,616,text_height),22,INK,false,bool(row.get("player_post",false)))
	var bottom := 123+text_height
	if photo!=null:
		var image_button := _button(panel,"open:post:"+str(row.id),"",Rect2(16,bottom,616,photo_height))
		image_button.set_meta("social_media",true)
		ui._picture(image_button,photo,Rect2(0,0,616,photo_height))
		var media: Control=image_button.get_child(image_button.get_child_count()-1)
		media.set_meta("social_photo_frame",true)
		var image: TextureRect=media.get_child(0)
		var shader := Shader.new(); shader.code="shader_type canvas_item; void fragment(){ vec4 c=texture(TEXTURE,UV); vec2 e=min(UV,vec2(1.0)-UV)*vec2(616.0,346.5); c.a*=smoothstep(10.0,11.0,e.x+e.y); COLOR=c; }"
		var material := ShaderMaterial.new(); material.shader=shader; image.material=material
		var border := Control.new(); border.size=media.size; border.mouse_filter=Control.MOUSE_FILTER_IGNORE; media.add_child(border)
		border.draw.connect(func():
			border.draw_polyline(PackedVector2Array([Vector2(0,11),Vector2(11,0),Vector2(605,0),Vector2(616,11),Vector2(616,photo_height-11),Vector2(605,photo_height),Vector2(11,photo_height),Vector2(0,photo_height-11),Vector2(0,11)]),Color("8b749c"),1.3,true)
		)
		bottom+=photo_height+10
	if not link.is_empty():
		var title := "Leer artículo ↗" if link.begins_with("nexus://internet/article") else "Ver ruta ↗" if link.begins_with("nexus://city/") else "Ver operación ↗" if link.begins_with("nexus://operations/") else "Ver enlace ↗"
		var link_button := _button(panel,"link:"+link,title,Rect2(16,bottom,616,48))
		link_button.set_meta("social_author_link",true)
		bottom+=link_height
	_rule(panel,bottom,648)
	var liked := bool(row.get("liked",false)); var saved := bool(row.get("saved",false))
	_metric(panel,"social:social_like:"+str(row.id).uri_encode()+":"+("off" if liked else "on"),"heart",str(int(row.get("reaction_count",0))),Rect2(16,bottom+6,180,50),liked)
	_metric(panel,"open:post:"+str(row.id),"reply",str(Array(row.get("conversation",[])).size()),Rect2(228,bottom+6,180,50))
	_metric(panel,"social:social_save:"+str(row.id).uri_encode()+":"+("off" if saved else "on"),"save","Guardado" if saved else "Guardar",Rect2(440,bottom+6,192,50),saved)
	return y+height+20

func _feed() -> void:
	var y := _header()
	for i in range(4):
		var tabs := [["all","Para ti"],["following","Siguiendo"],["saved","Guardados"],["people","Personas"]]
		var button := _button(ui.body,"social_filter:"+str(tabs[i][0]),str(tabs[i][1]),Rect2(i*164,y,156,45))
		button.set_meta("site_selected",ui.social_filter==str(tabs[i][0]))
		button.set_meta("social_tab",true)
		for child: Node in button.get_children():
			if child is Label: child.add_theme_font_size_override("font_size",19); child.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER; child.add_theme_color_override("font_color",ACCENT if ui.social_filter==str(tabs[i][0]) else MUTED)
	y+=63
	if ui.social_filter=="people":
		for account: Dictionary in ui.snapshot.get("profiles",[]):
			if str(account.id)=="protagonist": continue
			var height: float=ui._height(str(account.bio),504,17)+107
			var button := _button(ui.body,"open:profile:"+str(account.id),"",Rect2(0,y,648,height))
			button.set_meta("navigation_card",true)
			_avatar(button,account,Rect2(18,18,72,72))
			_text(button,str(account.name),Rect2(109,19,397,31),21,INK,true)
			_verified(button,Rect2(558,20,22,22),account)
			_text(button,str(account.handle),Rect2(109,57,500,25),14,MUTED)
			_text(button,str(account.bio),Rect2(109,91,504,height-99),17,MUTED)
			y+=height+16
	else:
		var count := 0
		for row: Dictionary in _feed_rows():
			y=_post(row,y); count+=1
		if count==0: y=ui._card("Aún no hay publicaciones aquí","Sigue una cuenta desde su perfil." if ui.social_filter=="following" else "Guarda una publicación para volver a ella.",y)
	# Optional real leads remain in a dedicated discovery section, not every post.
	_button(ui.body,"open:messages","Tus conversaciones",Rect2(0,y,648,48)); y+=64
	y=ui._section("Conversaciones abiertas","",y+10)
	for story: Dictionary in ui.snapshot.get("stories",[]): y=ui._card(str(story.name),str(story.intro),y,"open:story:"+str(story.id))
	y=ui._section("Comunidades","",y+14)
	for home: Dictionary in ui.snapshot.get("properties",[]): y=ui._card(str(home.title),str(home.district),y,"open:forum:"+str(home.id))
	ui._finish(y)

func quick_composer(console: Control) -> void:
	ui=console
	var tray: Control=ui._panel(ui.canvas,Rect2(26,1097,668,82),ACCENT)
	tray.set_meta("social_editorial",true)
	tray.set_meta("social_composer",true)
	_avatar(tray,ui.snapshot.get("own_profile",{}),Rect2(15,15,52,52))
	var editor := TextEdit.new(); editor.position=Vector2(84,16); editor.size=Vector2(406,52)
	editor.text=str(ui.publication_draft.text); editor.placeholder_text="¿Qué está pasando?"
	editor.wrap_mode=TextEdit.LINE_WRAPPING_BOUNDARY
	editor.add_theme_font_override("font",NexusTheme.font_body()); editor.add_theme_font_size_override("font_size",19)
	editor.add_theme_color_override("font_color",INK); editor.add_theme_color_override("caret_color",ACCENT)
	for state: String in ["normal","focus","read_only"]: editor.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	tray.add_child(editor); ui.publication_editor=editor
	editor.text_changed.connect(func(): ui.update_publication_text(editor.text))
	var photo := _button(tray,"open:compose","",Rect2(498,15,70,54))
	photo.set_meta("social_metric",true); photo.tooltip_text="Elegir una foto o ampliar el editor"
	_icon(photo,"image",Rect2(22,15,24,24))
	var send := _button(tray,"submit_publication","",Rect2(578,15,73,54),true,editor.text.strip_edges().is_empty() or editor.text.length()>500)
	send.tooltip_text="Publicar"; _icon(send,"send",Rect2(23,15,24,24),Color("170c21"))
	if not str(ui.publication_draft.photo_id).is_empty():
		photo.tooltip_text="Foto seleccionada. Toca para cambiarla."
		_text(photo,"1",Rect2(49,2,18,22),13,ACCENT,true)

func _profile() -> void:
	var own := str(ui.route)=="myprofile" or str(ui.subject)=="protagonist"
	var account: Dictionary=ui.snapshot.get("own_profile",{}) if own else _account(str(ui.subject))
	if account.is_empty(): ui._notice("Perfil no disponible","Puedes volver al feed."); return
	var y := _header()
	var cover := Art.load_art("social_photo","25_sunset")
	ui._picture(ui.body,cover,Rect2(0,y,648,230)); y+=244
	_avatar(ui.body,account,Rect2(14,y,104,104))
	_text(ui.body,str(account.name),Rect2(142,y+6,426,41),29,INK,true)
	_verified(ui.body,Rect2(610,y+16,22,22),account)
	_text(ui.body,str(account.handle),Rect2(142,y+55,482,28),16,MUTED)
	y+=126
	y+=ui._paragraph(ui.body,str(account.bio),12,y,624,18,MUTED)+15
	if bool(account.get("verified",false)): y+=ui._paragraph(ui.body,str(account.verification),12,y,624,14,ACCENT)+14
	var post_count := 0
	for post: Dictionary in ui.snapshot.get("posts",[]):
		if str(post.get("account_id",""))==str(account.id): post_count+=1
	var metrics := [[str(int(account.get("followers",0))),"Seguidores"],[str(int(account.get("following_count",0))),"Siguiendo"],[str(post_count),"Publicaciones"]] if own else [[str(int(account.get("followers",0))),"Seguidores"],[str(post_count),"Publicaciones"],["Sí" if bool(account.get("verified",false)) else "No","Verificada"]]
	for i in range(metrics.size()):
		_text(ui.body,str(metrics[i][0]),Rect2(i*220+12,y,198,38),26,INK,true)
		_text(ui.body,str(metrics[i][1]),Rect2(i*220+12,y+42,198,26),15,MUTED)
	y+=89; _rule(ui.body,y); y+=23
	if own:
		y+=ui._paragraph(ui.body,"Las publicaciones reciben alcance durante un día de juego. Una resolución pública de misión puede atraer seguidores después de tres horas; los resultados reservados no se comparten.",12,y,624,15,MUTED)+18
	else:
		_button(ui.body,"social:social_follow:"+str(account.id)+":"+("off" if bool(account.get("following",false)) else "on"),"Dejar de seguir" if bool(account.get("following",false)) else "Seguir",Rect2(0,y,648,49),true); y+=65
		for home: Dictionary in ui.snapshot.get("properties",[]):
			if str(home.contact)==str(account.id) and bool(home.state.get("contacted",false)):
				_button(ui.body,"open:message:"+str(home.id),"Conversación sobre "+str(home.name),Rect2(0,y,648,52)); y+=66
		for story: Dictionary in ui.snapshot.get("stories",[]):
			if str(story.contact)==str(account.id): y=ui._card(str(story.title),str(story.intro),y,"open:story:"+str(story.id))
	if post_count==0: y=ui._card("Tu primera publicación empieza aquí","Comparte algo con o sin foto. Solo se publica lo que decidas escribir.",y,"open:compose")
	for row: Dictionary in ui.snapshot.get("posts",[]):
		if str(row.get("account_id",""))==str(account.id): y=_post(row,y)
	ui._finish(y)

func _editor(parent: Control, rect: Rect2, value: String, limit: int, hint: String, changed: Callable) -> TextEdit:
	var editor := TextEdit.new(); editor.position=rect.position; editor.size=rect.size; editor.text=value
	editor.placeholder_text=hint; editor.wrap_mode=TextEdit.LINE_WRAPPING_BOUNDARY
	editor.add_theme_font_override("font",NexusTheme.font_body()); editor.add_theme_font_size_override("font_size",20)
	editor.add_theme_color_override("font_color",INK); editor.add_theme_color_override("caret_color",ACCENT)
	var style := StyleBoxFlat.new(); style.bg_color=Color("16101f"); style.border_color=Color("574166"); style.set_border_width_all(1); style.set_content_margin_all(14)
	editor.add_theme_stylebox_override("normal",style)
	var focus := style.duplicate(); focus.border_color=ACCENT; focus.set_border_width_all(2); editor.add_theme_stylebox_override("focus",focus)
	parent.add_child(editor)
	var counter := _text(parent,"%d/%d" % [value.length(),limit],Rect2(rect.position.x,rect.end.y+8,rect.size.x,27),14,MUTED)
	editor.text_changed.connect(func():
		counter.text="%d/%d" % [editor.text.length(),limit]
		counter.add_theme_color_override("font_color",Color("e69ba7") if editor.text.length()>limit else MUTED)
		changed.call(editor.text)
	)
	return editor

func _compose() -> void:
	var y := _header("Nueva publicación")
	var account: Dictionary=ui.snapshot.get("own_profile",{})
	_avatar(ui.body,account,Rect2(0,y,56,56)); _text(ui.body,str(account.get("name","Tú")),Rect2(75,y+10,535,34),21,INK,true); y+=77
	ui.publication_editor=_editor(ui.body,Rect2(0,y,648,180),str(ui.publication_draft.text),500,"¿Qué quieres compartir?",func(value: String): ui.update_publication_text(value)); y+=226
	if not str(ui.publication_draft.photo_id).is_empty():
		var row := Culture.photo(str(ui.publication_draft.photo_id))
		ui._picture(ui.body,Art.load_art("social_photo",str(row.id)),Rect2(0,y,648,300)); y+=316
		_button(ui.body,"photo:none","Quitar foto",Rect2(448,y,200,45)); y+=61
	_text(ui.body,"Elegir foto",Rect2(0,y,430,36),24,INK,true)
	_text(ui.body,"30 disponibles · opcional",Rect2(428,y+6,219,27),14,MUTED); y+=58
	var photos: Array=ui.snapshot.get("social_photos",[])
	for i in range(photos.size()):
		var row: Dictionary=photos[i]
		var x := (i%3)*220; var top := y+(i/3)*157
		var button := _button(ui.body,"photo:"+str(row.id),"",Rect2(x,top,208,145))
		button.set_meta("social_media",true); button.set_meta("site_selected",str(ui.publication_draft.photo_id)==str(row.id)); button.tooltip_text=str(row.title)
		ui._picture(button,row.get("image"),Rect2(3,3,202,114))
		_text(button,str(row.title),Rect2(9,121,190,22),12,MUTED)
	y+=ceil(photos.size()/3.0)*157+12
	y+=ui._paragraph(ui.body,"Se publicará con tu nombre. La foto es opcional y se añade desde esta galería; no se publican tus compras, domicilio ni contactos privados.",0,y,648,16,MUTED)
	ui._finish(y)

func _conversation() -> void:
	var row: Dictionary=ui._get_row("posts",str(ui.subject))
	if row.is_empty(): ui._notice("Publicación no disponible","Puedes volver al feed."); return
	var y := _header("Conversación")
	y=_post(row,y)
	for reply: Dictionary in row.get("conversation",[]):
		var account := _account(str(reply.get("author","protagonist")))
		if account.is_empty(): account=ui.snapshot.get("own_profile",{})
		var height: float=ui._height(str(reply.text),540,18)+68
		var bubble: Control=ui._panel(ui.body,Rect2(22,y,626,height),ACCENT); bubble.set_meta("social_editorial",true)
		_avatar(bubble,account,Rect2(13,14,44,44))
		_text(bubble,str(account.get("name","Tú")),Rect2(73,14,532,30),18,INK,true)
		_text(bubble,str(reply.text),Rect2(73,53,540,height-58),18,MUTED,false,not bool(reply.get("authored",false)))
		y+=height+12
	_text(ui.body,"Responder",Rect2(0,y+14,648,36),24,INK,true); y+=63
	ui.comment_editor=_editor(ui.body,Rect2(0,y,648,128),str(ui.comment_drafts.get(str(ui.subject),"")),280,"Escribe una respuesta",func(value: String): ui.update_comment_text(value)); y+=172
	_button(ui.body,"submit_comment","Responder",Rect2(412,y,236,52),true,str(ui.comment_drafts.get(str(ui.subject),"")).strip_edges().is_empty() or str(ui.comment_drafts.get(str(ui.subject),"")).length()>280)
	ui._finish(y+76)
