class_name NexusFingerprintPad
extends Control

signal decision_committed(decision: StringName)
signal hold_progress_changed(progress: float)
signal hold_cancelled

const DEFAULT_HOLD_DURATION: float = 0.8

var hold_duration: float = DEFAULT_HOLD_DURATION
var _palette: Dictionary = NexusTheme.palette(NexusTheme.DEFAULT_ID)
var _decision: StringName = &"yes"
var _holding: bool = false
var _progress: float = 0.0
var _elapsed: float = 0.0
var _font_mono: Font
var _tokens: Dictionary = NexusTheme.visual_tokens(NexusTheme.palette(NexusTheme.DEFAULT_ID))


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	custom_minimum_size = Vector2(184.0, 184.0)
	_font_mono = NexusTheme.font_mono()
	queue_redraw()


func apply_theme(theme_palette: Dictionary) -> void:
	_palette = theme_palette.duplicate(true)
	_tokens = theme_palette.get("visual_tokens", NexusTheme.visual_tokens(theme_palette))
	_font_mono = NexusTheme.font_mono()
	queue_redraw()


func set_decision(decision: StringName) -> void:
	_decision = &"no" if decision == &"no" else &"yes"
	if _holding:
		reset_hold()
	queue_redraw()


func decision() -> StringName:
	return _decision


func is_holding() -> bool:
	return _holding


func progress() -> float:
	return _progress


func begin_hold() -> void:
	if _holding:
		return
	grab_focus()
	_holding = true
	_progress = 0.0
	hold_progress_changed.emit(_progress)
	queue_redraw()


func end_hold() -> void:
	if not _holding:
		return
	_holding = false
	if _progress < 1.0:
		_progress = 0.0
		hold_cancelled.emit()
		hold_progress_changed.emit(_progress)
	queue_redraw()


func reset_hold() -> void:
	_holding = false
	_progress = 0.0
	hold_progress_changed.emit(_progress)
	queue_redraw()


func _process(delta: float) -> void:
	_elapsed += delta * float(_tokens.get("motion_speed", 1.0))
	if _holding:
		_progress = minf(_progress + delta / maxf(hold_duration, 0.05), 1.0)
		hold_progress_changed.emit(_progress)
		if _progress >= 1.0:
			_holding = false
			decision_committed.emit(_decision)
	if visible:
		queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			begin_hold()
		else:
			end_hold()
		accept_event()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			begin_hold()
		else:
			end_hold()
		accept_event()
	elif event is InputEventKey and event.keycode in [KEY_SPACE, KEY_ENTER]:
		if event.pressed and not event.echo:
			begin_hold()
		elif not event.pressed:
			end_hold()
		accept_event()


func _draw() -> void:
	var primary: Color = _palette.get("primary", Color("20e6dc"))
	var danger: Color = _palette.get("danger", Color("ff365e"))
	var muted: Color = _palette.get("muted", Color("7893a3"))
	var signal_alpha: float = float(_tokens.get("signal_alpha", 0.72))
	var color: Color = danger if _decision == &"no" else primary
	var pulse: float = 0.5 + 0.5 * sin(_elapsed * 2.4)
	var center := size * 0.5
	var radius: float = minf(size.x, size.y) * 0.42

	# Outer state rings and progress arc.
	draw_circle(center, radius + 6.0, Color(color, 0.025 + pulse * 0.018))
	draw_arc(center, radius + 6.0, -PI * 0.5, -PI * 0.5 + TAU * _progress, 64, Color(color, signal_alpha), 3.0)
	draw_arc(center, radius + 6.0, -PI * 0.5 + TAU * _progress, PI * 1.5, 64, Color(muted, 0.34), 1.0)
	draw_arc(center, radius - 4.0, -2.65, 0.95, 48, Color(color, 0.34), 1.0)
	draw_arc(center, radius - 4.0, 1.55, 3.95, 48, Color(color, 0.22), 1.0)

	# Fingerprint-like segmented ridges; intentionally abstract and original.
	for index: int in range(7):
		var ridge_radius: float = 12.0 + float(index) * 6.5
		var start_angle: float = -2.75 + float(index % 2) * 0.16
		var end_angle: float = 0.78 + float(index) * 0.08
		var alpha: float = 0.78 - float(index) * 0.055
		draw_arc(center + Vector2(0.0, float(index) * 1.7 - 5.0), ridge_radius, start_angle, end_angle, 28, Color(color, alpha), 1.55)
		if index > 1:
			draw_arc(center + Vector2(-float(index) * 1.3, 5.0), ridge_radius - 3.0, 2.10, 5.20, 24, Color(color, alpha * 0.72), 1.2)

	var scan_y: float = center.y - radius * 0.68 + fmod(_elapsed * 38.0, radius * 1.36)
	draw_line(Vector2(center.x - radius * 0.66, scan_y), Vector2(center.x + radius * 0.66, scan_y), Color(color, signal_alpha * (0.32 + pulse * 0.16)), 1.5)
	draw_circle(center, 4.0 + pulse * 1.5, Color(color, 0.12 + pulse * 0.08))
	draw_circle(center, 1.7, Color(color, 0.86))

	if _font_mono != null:
		var code: String = "AUTH %02d%%" % int(round(_progress * 100.0))
		draw_string(_font_mono, Vector2(0.0, size.y - 8.0), code, HORIZONTAL_ALIGNMENT_CENTER, size.x, 10, Color(color, 0.82))
