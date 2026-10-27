class_name NexusTransitionDirector
extends Control

signal finished(kind: StringName)

var _palette: Dictionary = NexusTheme.palette(NexusTheme.DEFAULT_ID)
var _overlay: Control
var _scrim: ColorRect
var _scanline: ColorRect
var _secondary_scanline: ColorRect
var _title: Label
var _detail: Label
var _progress: Label
var _telemetry: NexusTransitionTelemetry
var _busy: bool = false
var _serial: int = 0
var _direction: int = 1
var _kind: StringName = &"tab"
var _loading_tween: Tween
var _font_display: Font
var _font_mono: Font
var _context: Dictionary = {}
var _glitch_bands: Array[ColorRect] = []
var _tokens: Dictionary = NexusTheme.visual_tokens(NexusTheme.palette(NexusTheme.DEFAULT_ID))


func _ready() -> void:
	# The director fills the viewport, but must be transparent to input while
	# idle. It captures touches only during an active handoff/load operation.
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_font_display = NexusTheme.font_display()
	_font_mono = NexusTheme.font_mono()
	_build_overlay()
	apply_theme(_palette)


func apply_theme(theme_palette: Dictionary) -> void:
	_palette = theme_palette.duplicate(true)
	if not is_instance_valid(_overlay):
		return
	var primary: Color = _palette.get("primary", Color("20e6dc"))
	var secondary: Color = _palette.get("secondary", Color("d62d65"))
	var glitch_factor: float = clampf(float(_palette.get("glitch_intensity", 1.0)), 0.0, 1.0)
	var flash_factor: float = clampf(float(_palette.get("flash_intensity", 1.0)), 0.0, 1.0)
	_tokens = _palette.get("visual_tokens", NexusTheme.visual_tokens(_palette))
	_scrim.color = Color(_palette.get("background", Color("050a11")), 0.96)
	_scanline.color = Color(primary, 0.40 * flash_factor)
	_secondary_scanline.color = Color(secondary, 0.34 * flash_factor)
	for index: int in range(_glitch_bands.size()):
		var band: ColorRect = _glitch_bands[index]
		if is_instance_valid(band):
			band.color = Color(secondary if index % 2 == 0 else primary, (0.08 + float(index % 3) * 0.025) * glitch_factor)
	var grid: CyberOverlay = _overlay.get_node_or_null("ThemeGrid")
	if grid != null:
		grid.apply_theme(_palette)
	if is_instance_valid(_telemetry):
		_telemetry.apply_theme(_palette)
	if _title != null:
		_title.add_theme_color_override("font_color", primary)
		_detail.add_theme_color_override("font_color", _palette.get("muted", Color("7893a3")))
		_progress.add_theme_color_override("font_color", _palette.get("warning", Color("f4b942")))


func play(kind: StringName, title_text: String, direction: int = 1, context: Dictionary = {}) -> void:
	if _busy or not is_instance_valid(_overlay):
		return
	_busy = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	_serial += 1
	var serial: int = _serial
	_kind = kind
	_direction = 1 if direction >= 0 else -1
	_context = context.duplicate(true)
	_telemetry.set_context(_context)
	_telemetry.set_stage("HANDSHAKE")
	_title.text = title_text
	_detail.text = _detail_for(kind)
	_progress.text = "[■■■□□□□□□□]"
	_overlay.visible = true
	_overlay.modulate = Color(1.0, 1.0, 1.0, 0.0)
	_scrim.color = Color(_palette.get("background", Color("050a11")), 0.96)
	call_deferred("_run", serial)


func show_loading(title_text: String, detail_text: String, context: Dictionary = {}) -> void:
	if not is_instance_valid(_overlay):
		return
	cancel()
	_busy = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	_serial += 1
	_context = context.duplicate(true)
	_telemetry.set_context(_context)
	_telemetry.set_stage("MOUNTING")
	_title.text = title_text
	_detail.text = detail_text
	_progress.text = "[■■□□□□□□□]"
	_overlay.visible = true
	_overlay.modulate = Color.WHITE
	_scrim.color = Color(_palette.get("background", Color("050a11")), 0.98)
	_loading_tween = create_tween().set_loops()
	_loading_tween.tween_property(_scanline, "position:y", get_viewport_rect().size.y, 0.62 / maxf(float(_tokens.get("motion_speed", 1.0)), 0.01))
	_loading_tween.tween_property(_scanline, "position:y", 0.0, 0.06)


func hide_loading() -> void:
	if not is_instance_valid(_overlay):
		return
	_serial += 1
	if _loading_tween != null and _loading_tween.is_valid():
		_loading_tween.kill()
	_loading_tween = null
	var serial: int = _serial
	var tween := create_tween()
	tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(_overlay, "modulate:a", 0.0, 0.34 / maxf(float(_tokens.get("motion_speed", 1.0)), 0.01))
	await tween.finished
	if serial == _serial:
		_overlay.visible = false
		_busy = false
		mouse_filter = Control.MOUSE_FILTER_IGNORE


func cancel() -> void:
	_serial += 1
	if _loading_tween != null and _loading_tween.is_valid():
		_loading_tween.kill()
	_loading_tween = null
	if is_instance_valid(_overlay):
		_overlay.visible = false
	_busy = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func is_busy() -> bool:
	return _busy


func _run(serial: int) -> void:
	if serial != _serial:
		return
	var timings: Dictionary = _timings_for(_kind)
	var motion_speed: float = maxf(float(_tokens.get("motion_speed", 1.0)), 0.01)
	var fade_in := create_tween()
	fade_in.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	fade_in.tween_property(_overlay, "modulate:a", 1.0, float(timings["fade_in"]) / motion_speed)
	await fade_in.finished
	if serial != _serial:
		return
	_progress.text = "[■■■■■□□□□□]"
	_detail.text = "ABRIENDO CANAL DE DATOS"
	_telemetry.set_stage("ROUTING")
	_start_scanlines()
	await get_tree().create_timer(float(timings["verify"]) / motion_speed).timeout
	if serial != _serial:
		return
	_progress.text = "[■■■■■■■□□□]"
	_detail.text = "VERIFICANDO DEPENDENCIAS"
	_telemetry.set_stage("VERIFYING")
	await get_tree().create_timer(float(timings["apply"]) / motion_speed).timeout
	if serial != _serial:
		return
	_progress.text = "[■■■■■■■■■□]"
	_detail.text = "APLICANDO CAPA VISUAL"
	_telemetry.set_stage("MOUNTING")
	await get_tree().create_timer(float(timings["settle"]) / motion_speed).timeout
	if serial != _serial:
		return
	_progress.text = "[■■■■■■■■■■]"
	_detail.text = "ENLACE ESTABLE // ACCESO CONCEDIDO"
	_telemetry.set_stage("LINK STABLE")
	var fade_out := create_tween()
	fade_out.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	fade_out.tween_property(_overlay, "modulate:a", 0.0, float(timings["fade_out"]) / motion_speed)
	await fade_out.finished
	if serial != _serial:
		return
	_overlay.visible = false
	_busy = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	finished.emit(_kind)


func _timings_for(kind: StringName) -> Dictionary:
	match kind:
		&"micro": return {"fade_in": 0.06, "verify": 0.02, "apply": 0.04, "settle": 0.02, "fade_out": 0.08}
		&"combat": return {"fade_in": 0.14, "verify": 0.08, "apply": 0.10, "settle": 0.08, "fade_out": 0.18}
		&"map": return {"fade_in": 0.22, "verify": 0.20, "apply": 0.20, "settle": 0.14, "fade_out": 0.26}
		&"critical": return {"fade_in": 0.42, "verify": 0.42, "apply": 0.42, "settle": 0.30, "fade_out": 0.52}
		_: return {"fade_in": 0.18, "verify": 0.14, "apply": 0.14, "settle": 0.08, "fade_out": 0.22}


func _detail_for(kind: StringName) -> String:
	match kind:
		&"micro": return "CONFIRMANDO SEÑAL"
		&"combat": return "BLOQUEO DE AMENAZA"
		&"map": return "RECIBIENDO CARTOGRAFÍA"
		&"critical": return "MONTANDO MÓDULO DE INTERFAZ"
		_: return "SINCRONIZANDO INTERFAZ"


func _start_scanlines() -> void:
	var viewport_height: float = get_viewport_rect().size.y
	var start_y: float = 0.0 if _direction > 0 else viewport_height
	var end_y: float = viewport_height if _direction > 0 else 0.0
	_scanline.position.y = start_y
	_secondary_scanline.position.y = viewport_height - start_y
	var scan := create_tween()
	scan.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	scan.tween_property(_scanline, "position:y", end_y, 0.58 / maxf(float(_tokens.get("motion_speed", 1.0)), 0.01))
	var secondary_scan := create_tween()
	secondary_scan.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	secondary_scan.tween_interval(0.16)
	secondary_scan.tween_property(_secondary_scanline, "position:y", start_y, 0.48 / maxf(float(_tokens.get("motion_speed", 1.0)), 0.01))


func _build_overlay() -> void:
	_overlay = Control.new()
	_overlay.name = "TransitionOverlay"
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_overlay.visible = false
	add_child(_overlay)
	_scrim = ColorRect.new()
	_scrim.name = "Scrim"
	_scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.add_child(_scrim)
	var grid := CyberOverlay.new()
	grid.name = "ThemeGrid"
	grid.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay.add_child(grid)
	_telemetry = NexusTransitionTelemetry.new()
	_telemetry.name = "TransitionTelemetry"
	_telemetry.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay.add_child(_telemetry)
	_scanline = ColorRect.new()
	_scanline.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_scanline.offset_top = 0.0
	_scanline.offset_bottom = 3.0
	_scanline.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.add_child(_scanline)
	_secondary_scanline = ColorRect.new()
	_secondary_scanline.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_secondary_scanline.offset_top = 0.0
	_secondary_scanline.offset_bottom = 2.0
	_secondary_scanline.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.add_child(_secondary_scanline)
	for index: int in range(5):
		var glitch := ColorRect.new()
		glitch.color = Color(Color("d62d65") if index % 2 == 0 else Color("20e6dc"), 0.0)
		glitch.set_anchors_preset(Control.PRESET_TOP_WIDE)
		var glitch_y: float = 170.0 + float(index) * 137.0
		glitch.offset_top = glitch_y
		glitch.offset_bottom = glitch_y + (2.0 if index % 2 == 0 else 1.0)
		glitch.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_overlay.add_child(glitch)
		_glitch_bands.append(glitch)
	var center := VBoxContainer.new()
	center.set_anchors_preset(Control.PRESET_CENTER)
	center.offset_left = -210.0
	center.offset_right = 210.0
	center.offset_top = -58.0
	center.offset_bottom = 58.0
	center.alignment = BoxContainer.ALIGNMENT_CENTER
	center.add_theme_constant_override("separation", 9)
	_overlay.add_child(center)
	_title = Label.new()
	_title.text = "NEXUS LINK // CARGANDO"
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.add_theme_font_size_override("font_size", 21)
	if _font_display != null:
		_title.add_theme_font_override("font", _font_display)
	center.add_child(_title)
	_detail = Label.new()
	_detail.text = "SINCRONIZANDO INTERFAZ"
	_detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_detail.add_theme_font_size_override("font_size", 13)
	if _font_mono != null:
		_detail.add_theme_font_override("font", _font_mono)
	center.add_child(_detail)
	_progress = Label.new()
	_progress.text = "[■■■□□□□□□□]"
	_progress.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_progress.add_theme_font_size_override("font_size", 14)
	if _font_mono != null:
		_progress.add_theme_font_override("font", _font_mono)
	center.add_child(_progress)
