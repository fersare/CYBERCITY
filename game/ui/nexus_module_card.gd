class_name NexusModuleCard
extends PanelContainer

## Full-surface technical module used by the Nexus console. Content never
## moves: hover, press and routing feedback live exclusively in the frame.

signal activated

var _palette: Dictionary = NexusTheme.palette(NexusTheme.DEFAULT_ID)
var _tokens: Dictionary = NexusTheme.visual_tokens(_palette)
var _accent: Color = Color("20e6dc")
var _surface: Color = Color("091722")
var _line: Color = Color("285365")
var _muted: Color = Color("7893a3")
var _hit_target: Button
var _hover_amount: float = 0.0
var _press_amount: float = 0.0
var _elapsed: float = 0.0
var _activating: bool = false


func setup(theme_palette: Dictionary, accent_color: Color, accessible_label: String, action: Callable) -> void:
	_palette = theme_palette.duplicate(true)
	_tokens = _palette.get("visual_tokens", NexusTheme.visual_tokens(_palette))
	_accent = accent_color
	_surface = _palette.get("surface", _surface)
	_line = _palette.get("line", _line)
	_muted = _palette.get("muted", _muted)
	tooltip_text = accessible_label
	if action.is_valid():
		activated.connect(action)
	queue_redraw()


func _ready() -> void:
	add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	clip_contents = false
	resized.connect(queue_redraw)
	_hit_target = Button.new()
	_hit_target.name = "FullSurfaceTapTarget"
	_hit_target.text = ""
	_hit_target.flat = true
	_hit_target.focus_mode = Control.FOCUS_ALL
	_hit_target.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_hit_target.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hit_target.z_index = 40
	_hit_target.tooltip_text = tooltip_text
	for state: String in ["normal", "hover", "pressed", "focus", "disabled"]:
		_hit_target.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	_hit_target.mouse_entered.connect(func() -> void: queue_redraw())
	_hit_target.mouse_exited.connect(func() -> void: queue_redraw())
	_hit_target.focus_entered.connect(func() -> void: queue_redraw())
	_hit_target.focus_exited.connect(func() -> void: queue_redraw())
	_hit_target.button_down.connect(_on_button_down)
	_hit_target.button_up.connect(_on_button_up)
	_hit_target.pressed.connect(_on_pressed)
	add_child(_hit_target)
	queue_redraw()


func _process(delta: float) -> void:
	_elapsed += delta
	if not is_instance_valid(_hit_target):
		return
	var target: float = 1.0 if _hit_target.is_hovered() or _hit_target.has_focus() or _activating else 0.0
	var speed: float = 12.0 / maxf(float(_tokens.get("motion_speed", 1.0)), 0.01)
	_hover_amount = move_toward(_hover_amount, target, delta * speed)
	_press_amount = move_toward(_press_amount, 0.0, delta * 7.0)
	queue_redraw()


func _draw() -> void:
	if size.x < 28.0 or size.y < 28.0:
		return
	var cut: float = minf(float(_tokens.get("cut_size", 10.0)), minf(size.x, size.y) * 0.16)
	var points := PackedVector2Array([
		Vector2(cut, 0.5), Vector2(size.x - cut, 0.5), Vector2(size.x - 0.5, cut),
		Vector2(size.x - 0.5, size.y - cut), Vector2(size.x - cut, size.y - 0.5),
		Vector2(cut, size.y - 0.5), Vector2(0.5, size.y - cut), Vector2(0.5, cut),
	])
	var fill_alpha: float = float(_tokens.get("surface_alpha", 0.88)) + _hover_amount * 0.055
	var fill := Color(_surface, clampf(fill_alpha, 0.0, 0.97))
	var colors := PackedColorArray()
	for _point: Vector2 in points:
		colors.append(fill)
	draw_polygon(points, colors)
	var frame := PackedVector2Array(points)
	frame.append(points[0])
	var border: Color = _line.lerp(_accent, 0.35 + _hover_amount * 0.65)
	draw_polyline(frame, Color(border, 0.78 + _hover_amount * 0.22), 1.0 + _hover_amount, true)

	# The active corner and signal packet carry all feedback. Child labels and
	# images stay perfectly still throughout the interaction.
	var rail_width: float = minf(size.x * (0.16 + _hover_amount * 0.12), 132.0)
	draw_line(Vector2(cut + 3.0, 3.0), Vector2(cut + rail_width, 3.0), Color(_accent, 0.46 + _hover_amount * 0.48), 2.0)
	draw_line(Vector2(3.0, cut + 2.0), Vector2(3.0, cut + 32.0 + _hover_amount * 12.0), Color(_accent, 0.42 + _hover_amount * 0.52), 2.0)
	var packet_span: float = maxf(size.x - cut * 2.0 - 42.0, 10.0)
	var packet_x: float = cut + 16.0 + fmod(_elapsed * (24.0 + _hover_amount * 68.0), packet_span)
	draw_rect(Rect2(packet_x, size.y - 4.0, 10.0 + _hover_amount * 12.0, 2.0), Color(_accent, 0.24 + _hover_amount * 0.68), true)
	if _press_amount > 0.0:
		draw_line(Vector2(cut, size.y - 1.0), Vector2(size.x - cut, size.y - 1.0), Color(_accent, _press_amount), 3.0)


func _on_button_down() -> void:
	_press_amount = 1.0
	queue_redraw()


func _on_button_up() -> void:
	_press_amount = maxf(_press_amount, 0.72)
	queue_redraw()


func _on_pressed() -> void:
	if _activating:
		return
	_activating = true
	_press_amount = 1.0
	queue_redraw()
	var confirmation_duration: float = clampf(NexusTheme.duration(_palette, &"selection_duration", 0.14), 0.09, 0.18)
	await get_tree().create_timer(confirmation_duration).timeout
	activated.emit()
