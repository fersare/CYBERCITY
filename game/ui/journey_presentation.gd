extends RefCounted

## Presentation only. Travel services and the world clock still use minutes.
static func duration_text(minutes: int) -> String:
	var value := maxi(0, minutes)
	if value < 60: return "%d min" % value
	var hours := value / 60
	var remainder := value % 60
	return "%d h" % hours if remainder == 0 else "%d h %02d min" % [hours, remainder]

static func fonts() -> Dictionary:
	var mono := NexusTheme.font_mono().duplicate() as FontFile
	mono.multichannel_signed_distance_field = true
	var title := FontVariation.new()
	title.base_font = NexusTheme.font_display()
	title.variation_embolden = 1.6
	title.variation_opentype = {"wght": 700.0}
	return {"mono": mono, "display": title}

static func plate(surface: CanvasItem, rect: Rect2, accent: Color, active := false, fill := Color("040b10")) -> void:
	var cut := minf(12, rect.size.y * .22)
	var p := PackedVector2Array([rect.position + Vector2(cut,0), rect.position + Vector2(rect.size.x-cut,0), rect.position + Vector2(rect.size.x,cut), rect.end - Vector2(0,cut), rect.end - Vector2(cut,0), rect.position + Vector2(cut,rect.size.y), rect.position + Vector2(0,rect.size.y-cut), rect.position + Vector2(0,cut)])
	surface.draw_colored_polygon(p, fill)
	p.append(p[0])
	surface.draw_polyline(p, accent if active else Color("68767f"), 1.8 if active else 1.0, true)
	surface.draw_line(rect.position + Vector2(0,cut), rect.position + Vector2(0,minf(rect.size.y-cut,cut+28)), accent, 3, true)
	for i in range(3):
		var x := rect.end.x - 38 + i * 6
		surface.draw_line(Vector2(x,rect.position.y),Vector2(x+4,rect.position.y+4),accent,1,true)

static func button_style(button: Button, accent: Color, selected: bool, font: Font, font_size := 16) -> void:
	button.add_theme_font_override("font", font)
	button.add_theme_font_size_override("font_size", font_size)
	button.add_theme_color_override("font_color", Color("d8dfe2"))
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	button.add_theme_color_override("font_disabled_color", Color("71808a"))
	for state in ["normal","hover","pressed","focus","disabled"]:
		button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	var background := Control.new()
	background.size = button.size
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	background.show_behind_parent = true
	button.add_child(background)
	background.draw.connect(func() -> void:
		var active := selected or button.has_focus() or button.is_hovered()
		plate(background,Rect2(Vector2.ZERO,button.size),Color("71808a") if button.disabled else accent,active,Color("091a22") if active else Color("040b10"))
		if selected:
			background.draw_line(Vector2(14,button.size.y-5),Vector2(button.size.x-14,button.size.y-5),accent,2,true)
	)
	button.mouse_entered.connect(background.queue_redraw)
	button.mouse_exited.connect(background.queue_redraw)
	button.focus_entered.connect(background.queue_redraw)
	button.focus_exited.connect(background.queue_redraw)

static func rail_icon(surface: CanvasItem, center: Vector2, id: String, color: Color) -> void:
	match id:
		"back":
			surface.draw_polyline(PackedVector2Array([center+Vector2(-1,-13),center+Vector2(-15,0),center+Vector2(-1,13)]),color,3,true)
			surface.draw_line(center+Vector2(-13,0),center+Vector2(18,0),color,3,true)
		"hub":
			surface.draw_polyline(PackedVector2Array([center+Vector2(-16,15),center+Vector2(-16,-4),center+Vector2(0,-18),center+Vector2(16,-4),center+Vector2(16,15),center+Vector2(-16,15)]),color,3,true)
		"notifications":
			surface.draw_arc(center+Vector2(0,-7),10,PI,TAU,20,color,2,true)
			surface.draw_polyline(PackedVector2Array([center+Vector2(-10,-7),center+Vector2(-13,10),center+Vector2(13,10),center+Vector2(10,-7)]),color,2,true)
			surface.draw_circle(center+Vector2(0,15),2,color)

static func transport_icon(surface: CanvasItem, center: Vector2, mode: String, color: Color) -> void:
	match mode:
		"walk":
			surface.draw_circle(center+Vector2(1,-10),2.5,color)
			for pair in [[Vector2(0,-5),Vector2(-2,3)],[Vector2(-2,3),Vector2(-9,11)],[Vector2(-2,3),Vector2(6,11)],[Vector2(0,-5),Vector2(8,0)],[Vector2(0,-5),Vector2(-8,0)]]:
				surface.draw_line(center+pair[0],center+pair[1],color,1.8,true)
		"metro":
			surface.draw_rect(Rect2(center-Vector2(9,11),Vector2(18,20)),color,false,1.5)
			surface.draw_rect(Rect2(center-Vector2(6,7),Vector2(12,7)),color,false,1)
			for side: float in [-1,1]:
				surface.draw_circle(center+Vector2(side*5,5),1.5,color)
				surface.draw_line(center+Vector2(side*5,10),center+Vector2(side*10,14),color,1.5,true)
		"vehicle","taxi":
			surface.draw_polyline(PackedVector2Array([center+Vector2(-12,5),center+Vector2(-11,-2),center+Vector2(-6,-8),center+Vector2(6,-8),center+Vector2(11,-2),center+Vector2(12,5),center+Vector2(-12,5)]),color,1.5,true)
			surface.draw_line(center+Vector2(-9,-1),center+Vector2(9,-1),color,1.2,true)
			for side: float in [-1,1]:
				surface.draw_rect(Rect2(center+Vector2(side*8-2,6),Vector2(4,4)),color)
			if mode=="taxi": surface.draw_line(center+Vector2(-4,-12),center+Vector2(4,-12),color,2,true)
		"underground":
			surface.draw_polyline(PackedVector2Array([center+Vector2(-11,12),center+Vector2(-11,-6),center+Vector2(-6,-11),center+Vector2(7,-11),center+Vector2(12,-6),center+Vector2(12,12)]),color,1.5,true)
			surface.draw_polyline(PackedVector2Array([center+Vector2(-5,3),center+Vector2(0,7),center+Vector2(5,3)]),color,2,true)
