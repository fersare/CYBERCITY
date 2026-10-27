class_name NexusTransportAuthorizer
extends Control

## A diegetic payment/ignition surface. It only authorizes a trip; the caller
## remains responsible for TravelService.travel so credits and persistence are
## committed once, atomically.

signal authorized(context: Dictionary)
signal cancelled()

const CARD_THRESHOLD: float = 160.0
const IGNITION_TARGET: float = 90.0

var _palette: Dictionary = NexusTheme.palette(NexusTheme.DEFAULT_ID)
var _context: Dictionary = {}
var _audio: AudioManager
var _mode_id: String = ""
var _state: StringName = &"idle"
var _card_offset: float = 0.0
var _turn_degrees: float = 0.0
var _dragging: bool = false
var _drag_start: Vector2 = Vector2.ZERO
var _start_angle: float = 0.0
var _serial: int = 0
var _elapsed: float = 0.0
var _font_display: Font
var _font_body: Font
var _font_mono: Font
var _tokens: Dictionary = NexusTheme.visual_tokens(NexusTheme.palette(NexusTheme.DEFAULT_ID))


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	_font_display = preload("res://ui/journey_presentation.gd").fonts().display
	_font_body = NexusTheme.font_body()
	_font_mono = NexusTheme.font_mono()
	visible = false
	set_process(true)


func apply_theme(palette: Dictionary) -> void:
	_palette = palette.duplicate(true)
	_tokens = palette.get("visual_tokens", NexusTheme.visual_tokens(palette))
	queue_redraw()


func request_trip(context: Dictionary, audio: AudioManager) -> void:
	_context = context.duplicate(true)
	_audio = audio
	_mode_id = str(_context.get("mode_id", ""))
	_state = &"ready"
	_card_offset = 0.0
	_turn_degrees = 0.0
	_dragging = false
	_serial += 1
	_elapsed = 0.0
	visible = true
	grab_focus()
	queue_redraw()


func is_open() -> bool:
	return visible


func cancel() -> void:
	if not visible:
		return
	_serial += 1
	visible = false
	_dragging = false
	_state = &"idle"
	if _audio != null:
		_audio.stop_channel(&"ignition", 0.06)
	cancelled.emit()


## Hides the terminal after its caller has accepted the authorization. This
## intentionally emits no cancellation signal and invalidates any delayed
## validation coroutine before the real TravelService transaction begins.
func dismiss() -> void:
	_serial += 1
	visible = false
	_dragging = false
	_state = &"idle"
	if _audio != null:
		_audio.stop_channel(&"ignition", 0.06)


func handle_key(event: InputEventKey) -> bool:
	if not visible or not event.pressed or event.echo:
		return false
	if event.keycode in [KEY_ESCAPE, KEY_BACK]:
		cancel()
		return true
	if event.keycode in [KEY_SPACE, KEY_ENTER]:
		if _state != &"ready":
			return true
		if _mode_id == "vehicle":
			_turn_degrees = IGNITION_TARGET
			_start_vehicle_validation()
		else:
			_card_offset = CARD_THRESHOLD + 16.0
			_start_payment_validation()
		return true
	return false


func _process(delta: float) -> void:
	if not visible:
		return
	_elapsed += delta * float(_tokens.get("motion_speed", 1.0))
	if _state == &"ready" and not _dragging:
		if _mode_id == "vehicle":
			_turn_degrees = maxf(0.0, _turn_degrees - delta * 85.0)
		else:
			_card_offset = maxf(0.0, _card_offset - delta * 220.0)
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		if _cancel_rect().has_point(event.position):
			cancel()
			accept_event()
			return
	if event is InputEventScreenTouch and event.pressed and _cancel_rect().has_point(event.position):
		cancel()
		accept_event()
		return
	if _state != &"ready":
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_handle_pointer(Vector2(event.position), event.pressed)
		accept_event()
	elif event is InputEventMouseMotion and _dragging:
		_handle_motion(Vector2(event.position))
		accept_event()
	elif event is InputEventScreenTouch:
		_handle_pointer(Vector2(event.position), event.pressed)
		accept_event()
	elif event is InputEventScreenDrag and _dragging:
		_handle_motion(Vector2(event.position))
		accept_event()


func _handle_pointer(position_value: Vector2, pressed: bool) -> void:
	if pressed:
		if _mode_id == "vehicle":
			if _key_center().distance_to(position_value) <= 126.0:
				_dragging = true
				_drag_start = position_value
				_start_angle = _key_center().angle_to_point(position_value)
				_play_ui(&"terminal_contact", 0.92)
		else:
			if _card_rect().grow(16.0).has_point(position_value):
				_dragging = true
				_drag_start = position_value
				_play_ui(&"terminal_contact", 1.0)
		return
	if not _dragging:
		return
	_dragging = false
	if _mode_id == "vehicle":
		if _turn_degrees >= IGNITION_TARGET - 4.0:
			_start_vehicle_validation()
		else:
			_play_ui(&"terminal_reject", 0.68)
	else:
		if _card_offset >= CARD_THRESHOLD:
			_start_payment_validation()
		else:
			_play_ui(&"terminal_reject", 0.72)


func _handle_motion(position_value: Vector2) -> void:
	if _mode_id == "vehicle":
		var arc_degrees: float = rad_to_deg(wrapf(_key_center().angle_to_point(position_value) - _start_angle, -PI, PI))
		var horizontal_degrees: float = (position_value.x - _drag_start.x) * 0.72
		_turn_degrees = clampf(maxf(arc_degrees, horizontal_degrees), 0.0, IGNITION_TARGET)
	else:
		_card_offset = clampf(position_value.x - _drag_start.x, 0.0, CARD_THRESHOLD + 72.0)
	queue_redraw()


func _start_payment_validation() -> void:
	if _state != &"ready":
		return
	_state = &"validating"
	_dragging = false
	_serial += 1
	var serial: int = _serial
	_play_ui(&"terminal_validate", 1.0)
	_validate_payment(serial)


func _start_vehicle_validation() -> void:
	if _state != &"ready":
		return
	_state = &"validating"
	_dragging = false
	_serial += 1
	var serial: int = _serial
	_play_sfx(&"vehicle_ignition", &"ignition", 1.0)
	_validate_vehicle(serial)


func _validate_payment(serial: int) -> void:
	await get_tree().create_timer(0.82).timeout
	if serial != _serial or not visible:
		return
	if _has_available_credits():
		_state = &"approved"
		_play_ui(&"terminal_contact", 1.24)
		queue_redraw()
		await get_tree().create_timer(0.70).timeout
		if serial == _serial and visible:
			authorized.emit(_context.duplicate(true))
	else:
		_state = &"rejected"
		_play_ui(&"terminal_reject", 0.58)
		queue_redraw()


func _validate_vehicle(serial: int) -> void:
	await get_tree().create_timer(0.72).timeout
	if serial != _serial or not visible:
		return
	if _has_available_credits():
		_state = &"approved"
		queue_redraw()
		await get_tree().create_timer(0.58).timeout
		if serial == _serial and visible:
			authorized.emit(_context.duplicate(true))
	else:
		_state = &"rejected"
		_play_ui(&"terminal_reject", 0.58)
		queue_redraw()


func _has_available_credits() -> bool:
	if _mode_id == "vehicle":
		return true
	return int(_context.get("credits", 0)) >= int(_context.get("fare", 0))


func _draw() -> void:
	if not visible:
		return
	var background: Color = Color(_palette.get("background", Color("050a11")), 0.93)
	draw_rect(Rect2(Vector2.ZERO, size), background)
	var panel := _terminal_rect()
	var primary: Color = Color(_palette.get("primary", Color("20e6dc")))
	var warning: Color = Color(_palette.get("warning", Color("f4b942")))
	var danger: Color = Color(_palette.get("danger", Color("ff365e")))
	var success: Color = Color(_palette.get("success", Color("66e39a")))
	var border: Color = danger if _state == &"rejected" else success if _state == &"approved" else primary
	draw_rect(panel.grow(5.0), Color(border, 0.08), false, 1.0)
	draw_rect(panel, Color(_palette.get("surface", Color("091722")), 0.96), true)
	_draw_cut_frame(panel, border)
	_draw_panel_tracks(panel, border)
	if _mode_id == "vehicle":
		_draw_ignition(panel, primary, warning, danger, success)
	else:
		_draw_payment_terminal(panel, primary, warning, danger, success)


func _draw_payment_terminal(panel: Rect2, primary: Color, warning: Color, danger: Color, success: Color) -> void:
	var metro: bool = _mode_id == "metro"
	var services: Array = Dictionary(_context.get("route",{})).get("rail_lines",[])
	var title: String = "METRO  "+", ".join(services) if metro else "TAXI  AUTORIZACIÓN"
	_draw_display(panel.position + Vector2(24.0, 44.0), title, 22, primary)
	_draw_mono(panel.position + Vector2(24.0, 72.0), "ORIGEN  %s" % str(_context.get("origin_label", "--")).to_upper(), 11, _muted())
	_draw_mono(panel.position + Vector2(24.0, 90.0), "DESTINO  %s" % str(_context.get("destination_label", "--")).to_upper(), 11, _muted())
	var fare: int = int(_context.get("fare", 0))
	var credits: int = int(_context.get("credits", 0))
	_draw_mono(panel.position + Vector2(24.0, 122.0), "TARIFA  %03d CR        SALDO  %03d CR" % [fare, credits], 13, warning)
	_draw_mono(panel.position + Vector2(24.0, 146.0), "TIEMPO DE VIAJE  %s" % preload("res://ui/journey_presentation.gd").duration_text(int(_context.get("minutes",0))), 11, _muted())
	var terminal_rect := Rect2(panel.position + Vector2(28.0, 170.0), Vector2(panel.size.x - 56.0, 122.0))
	draw_rect(terminal_rect, Color("02070c"), true)
	draw_rect(terminal_rect, Color(primary, 0.58), false, 1.0)
	draw_line(terminal_rect.position + Vector2(26.0, terminal_rect.size.y * 0.5), terminal_rect.position + Vector2(terminal_rect.size.x - 28.0, terminal_rect.size.y * 0.5), Color(primary, 0.32), 2.0)
	_draw_payment_scan(terminal_rect, primary, warning, danger, success)
	var arrow_x: float = terminal_rect.position.x + terminal_rect.size.x - 52.0
	draw_line(Vector2(arrow_x - 18.0, terminal_rect.get_center().y), Vector2(arrow_x + 14.0, terminal_rect.get_center().y), Color(primary, 0.92), 2.0)
	draw_line(Vector2(arrow_x + 14.0, terminal_rect.get_center().y), Vector2(arrow_x + 5.0, terminal_rect.get_center().y - 8.0), Color(primary, 0.92), 2.0)
	draw_line(Vector2(arrow_x + 14.0, terminal_rect.get_center().y), Vector2(arrow_x + 5.0, terminal_rect.get_center().y + 8.0), Color(primary, 0.92), 2.0)
	var card := _card_rect()
	var card_color: Color = Color(primary, 0.94) if _state != &"rejected" else Color(danger, 0.94)
	draw_rect(card, Color("06131a"), true)
	draw_rect(card, card_color, false, 2.0)
	draw_rect(Rect2(card.position + Vector2(18.0, 22.0), Vector2(42.0, 26.0)), Color(warning, 0.88), true)
	draw_line(card.position + Vector2(22.0, 72.0), card.position + Vector2(card.size.x - 22.0, 72.0), Color(card_color, 0.44), 1.0)
	_draw_display(card.position + Vector2(18.0, 100.0), "NEXUS TRANSIT", 13, Color("f6ffff"))
	_draw_mono(card.position + Vector2(18.0, 120.0), "CREDENCIAL  2099", 9, _muted())
	var state_color: Color = danger if _state == &"rejected" else success if _state == &"approved" else warning if _state == &"validating" else primary
	_draw_display(panel.position + Vector2(24.0, panel.size.y - 110.0), _payment_state_text(), 16, state_color)
	_draw_mono(panel.position + Vector2(24.0, panel.size.y - 82.0), _payment_hint(), 11, _muted())
	_draw_mono(panel.position + Vector2(24.0, panel.size.y - 44.0), "ESC  CANCELAR     ENTER  ACCESO ASISTIDO", 10, Color(primary, 0.72))
	_draw_cancel_action(panel, primary)


func _draw_ignition(panel: Rect2, primary: Color, warning: Color, danger: Color, success: Color) -> void:
	_draw_display(panel.position + Vector2(24.0, 44.0), "VEHÍCULO  PANEL DE ARRANQUE", 22, primary)
	_draw_mono(panel.position + Vector2(24.0, 72.0), "DESTINO  %s" % str(_context.get("destination_label", "--")).to_upper(), 11, _muted())
	_draw_mono(panel.position + Vector2(24.0, 96.0), "PROPIEDAD VERIFICADA     SIN TARIFA", 11, warning)
	_draw_mono(panel.position + Vector2(24.0, 118.0), "TIEMPO DE VIAJE  %s" % preload("res://ui/journey_presentation.gd").duration_text(int(_context.get("minutes", 0))), 11, _muted())
	var center := _key_center()
	var active_color: Color = danger if _state == &"rejected" else success if _state == &"approved" else primary
	draw_circle(center, 132.0, Color("02070c"))
	draw_circle(center, 128.0, Color(active_color, 0.38), false, 2.0)
	var ignition_progress: float = _vehicle_progress()
	draw_arc(center, 106.0, -PI * 0.76, -PI * 0.76 + TAU * ignition_progress, 48, Color(active_color, 0.90), 4.0, true)
	for index: int in range(12):
		var tick_angle: float = -PI * 0.76 + TAU * float(index) / 12.0
		var tick_inner: Vector2 = center + Vector2.from_angle(tick_angle) * 114.0
		var tick_outer: Vector2 = center + Vector2.from_angle(tick_angle) * 124.0
		draw_line(tick_inner, tick_outer, Color(warning, 0.76), 2.0)
	_draw_vehicle_telemetry(panel, active_color, warning)
	draw_set_transform(center, deg_to_rad(_turn_degrees), Vector2.ONE)
	draw_circle(Vector2.ZERO, 42.0, Color("091821"))
	draw_circle(Vector2.ZERO, 38.0, active_color, false, 2.0)
	draw_rect(Rect2(34.0, -11.0, 142.0, 22.0), Color("cad6dd"), true)
	draw_rect(Rect2(112.0, -28.0, 22.0, 56.0), Color("cad6dd"), true)
	draw_circle(Vector2.ZERO, 10.0, Color("02070b"))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	_draw_mono(center + Vector2(-94.0, 164.0), "GIRA A LA DERECHA  %03d° / 090°" % int(_turn_degrees), 12, active_color)
	_draw_display(panel.position + Vector2(24.0, panel.size.y - 86.0), _vehicle_state_text(), 16, active_color)
	_draw_mono(panel.position + Vector2(24.0, panel.size.y - 56.0), "MANTÉN LA LLAVE Y GÍRALA 90° A LA DERECHA", 11, _muted())
	_draw_mono(panel.position + Vector2(24.0, panel.size.y - 30.0), "ESC  CANCELAR     ENTER  ARRANQUE ASISTIDO", 10, Color(primary, 0.72))
	_draw_cancel_action(panel, primary)


func _draw_payment_scan(terminal_rect: Rect2, primary: Color, warning: Color, danger: Color, success: Color) -> void:
	var scan_color: Color = danger if _state == &"rejected" else success if _state == &"approved" else primary
	var scan_progress: float = fmod(_elapsed * (1.9 if _state == &"validating" else 0.55), 1.0)
	var scan_y: float = terminal_rect.position.y + 12.0 + scan_progress * (terminal_rect.size.y - 24.0)
	draw_line(Vector2(terminal_rect.position.x + 10.0, scan_y), Vector2(terminal_rect.end.x - 10.0, scan_y), Color(scan_color, 0.82), 2.0)
	draw_line(Vector2(terminal_rect.position.x + 10.0, scan_y - 5.0), Vector2(terminal_rect.end.x - 10.0, scan_y - 5.0), Color(scan_color, 0.16), 1.0)
	for index: int in range(7):
		var width: float = 18.0 + fmod(float(index * 31) + _elapsed * 28.0, 54.0)
		var y: float = terminal_rect.position.y + 16.0 + float(index) * 14.0
		draw_rect(Rect2(terminal_rect.position.x + 18.0, y, width, 3.0), Color(warning if index % 3 == 0 else primary, 0.24), true)
	_draw_mono(terminal_rect.position + Vector2(22.0, terminal_rect.size.y - 12.0), "LINK  %s" % ("VERIFIED" if _state == &"approved" else "SCANNING"), 9, Color(scan_color, 0.82))


func _draw_vehicle_telemetry(panel: Rect2, active_color: Color, warning: Color) -> void:
	var telemetry := Rect2(panel.position + Vector2(28.0, 474.0), Vector2(panel.size.x - 56.0, 58.0))
	draw_rect(telemetry, Color("02070c", 0.92), true)
	draw_rect(telemetry, Color(active_color, 0.44), false, 1.0)
	_draw_mono(telemetry.position + Vector2(12.0, 17.0), "IGN  %03d%%" % int(_vehicle_progress() * 100.0), 9, Color(active_color, 0.86))
	_draw_mono(telemetry.position + Vector2(112.0, 17.0), "VOLT  12.4", 9, Color(warning, 0.78))
	_draw_mono(telemetry.position + Vector2(222.0, 17.0), "LINK  %s" % ("LOCK" if _state == &"approved" else "SYNC"), 9, Color(active_color, 0.86))
	var bars: int = int(round(_vehicle_progress() * 8.0))
	for index: int in range(8):
		var bar_color: Color = active_color if index < bars else Color(_palette.get("line", Color("285365")), 0.34)
		draw_rect(Rect2(telemetry.position.x + 12.0 + float(index) * 22.0, telemetry.position.y + 31.0, 14.0, 10.0), bar_color, true)


func _draw_cancel_action(panel: Rect2, primary: Color) -> void:
	var cancel_rect := _cancel_rect()
	draw_rect(cancel_rect, Color("02070c", 0.86), true)
	draw_rect(cancel_rect, Color(primary, 0.74), false, 1.0)
	_draw_mono(cancel_rect.position + Vector2(13.0, 23.0), "VOLVER  CAMBIAR", 10, Color(primary, 0.96))


func _draw_panel_tracks(panel: Rect2, color: Color) -> void:
	for offset: float in [18.0, panel.size.x - 18.0]:
		draw_line(panel.position + Vector2(offset, 14.0), panel.position + Vector2(offset, panel.size.y - 14.0), Color(color, 0.24), 1.0)
	for y: float in [14.0, panel.size.y - 14.0]:
		draw_line(panel.position + Vector2(14.0, y), panel.position + Vector2(panel.size.x - 14.0, y), Color(color, 0.20), 1.0)


func _draw_cut_frame(panel: Rect2, color: Color) -> void:
	var cut: float = float(_tokens.get("cut_size", 10.0))
	var points := PackedVector2Array([
		panel.position + Vector2(cut, 0.0), panel.position + Vector2(panel.size.x - cut, 0.0),
		panel.position + Vector2(panel.size.x, cut), panel.position + Vector2(panel.size.x, panel.size.y - cut),
		panel.position + Vector2(panel.size.x - cut, panel.size.y), panel.position + Vector2(cut, panel.size.y),
		panel.position + Vector2(0.0, panel.size.y - cut), panel.position + Vector2(0.0, cut),
		panel.position + Vector2(cut, 0.0),
	])
	draw_polyline(points, Color(color, 0.86), 1.5, true)


func _terminal_rect() -> Rect2:
	var width: float = minf(size.x - 32.0, 584.0)
	var height: float = minf(size.y - 110.0, 650.0)
	return Rect2(Vector2((size.x - width) * 0.5, (size.y - height) * 0.5), Vector2(width, height))


func _card_rect() -> Rect2:
	var panel := _terminal_rect()
	var width: float = minf(290.0, panel.size.x - 82.0)
	# The credential sits inside the lateral read rail, so its horizontal drag
	# visibly carries it through the scanner rather than along a disconnected
	# lower strip.
	return Rect2(Vector2(panel.position.x + 32.0 + _card_offset, panel.position.y + 160.0), Vector2(width, 142.0))


func _key_center() -> Vector2:
	var panel := _terminal_rect()
	return Vector2(panel.get_center().x, panel.position.y + 320.0)


func _cancel_rect() -> Rect2:
	var panel := _terminal_rect()
	return Rect2(panel.position + Vector2(panel.size.x - 192.0, panel.size.y - 64.0), Vector2(176.0, 36.0))


func _vehicle_progress() -> float:
	match _state:
		&"validating", &"approved": return 1.0
		_: return clampf(_turn_degrees / IGNITION_TARGET, 0.0, 1.0)


func _payment_state_text() -> String:
	match _state:
		&"validating": return "VALIDANDO PAGO  RED NEXUS"
		&"approved": return "PAGO AUTORIZADO  ACCESO ABIERTO"
		&"rejected": return "PAGO RECHAZADO  SALDO INSUFICIENTE"
		_: return "DESLIZA LA TARJETA HACIA EL VALIDADOR"


func _payment_hint() -> String:
	match _state:
		&"validating": return "COMPROBANDO TARIFA, SALDO Y ENLACE DE TRÁNSITO"
		&"approved": return "VIAJE AUTORIZADO  REGISTRO SEGURO EN CURSO"
		&"rejected": return "NO SE HA COBRADO NADA  VUELVE PARA CAMBIAR DE TRANSPORTE"
		_: return "MANTÉN, DESLIZA A LA DERECHA Y SUELTA"


func _vehicle_state_text() -> String:
	match _state:
		&"validating": return "IGNICIÓN  SINCRONIZANDO SISTEMAS"
		&"approved": return "PROPULSIÓN AUTORIZADA  RUTA FIJADA"
		&"rejected": return "ARRANQUE DETENIDO  VUELVE Y CAMBIA"
		_: return "CONTACTO  GIRA LA LLAVE PARA INICIAR"


func _draw_display(position_value: Vector2, text_value: String, font_size: int, color: Color) -> void:
	if _font_display != null:
		draw_string(_font_display, position_value, text_value, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size, color)


func _draw_mono(position_value: Vector2, text_value: String, font_size: int, color: Color) -> void:
	if _font_mono != null:
		draw_string(_font_mono, position_value, text_value, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size, color)


func _muted() -> Color:
	return Color(_palette.get("muted", Color("8ca5b8")))


func _play_ui(sound_id: StringName, pitch: float) -> void:
	if _audio != null:
		_audio.play_ui(sound_id, &"transport_ui", pitch)


func _play_sfx(sound_id: StringName, channel: StringName, pitch: float) -> void:
	if _audio != null:
		_audio.play_sfx(sound_id, channel, pitch)
