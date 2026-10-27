class_name CyberButtonFX
extends Control

## Flat technical signal plate used by every interactive Button. The Button
## keeps ownership of text and input; this layer only draws a clipped surface,
## state markers and a restrained animated packet.

var CYAN := Color("20e6dc")
var MAGENTA := Color("d62d65")
var MUTED := Color("53636d")
var SURFACE := Color("091722")

var _tokens: Dictionary = {}
var _elapsed: float = 0.0
var _phase: float = 0.0
var _redraw_accumulator: float = 0.0
var _visual_state: StringName = &"idle"


func apply_theme(theme_palette: Dictionary) -> void:
	CYAN = theme_palette.get("primary", CYAN)
	MAGENTA = theme_palette.get("secondary", MAGENTA)
	MUTED = theme_palette.get("muted", MUTED)
	SURFACE = theme_palette.get("surface", SURFACE)
	_tokens = theme_palette.get("visual_tokens", NexusTheme.visual_tokens(theme_palette))
	queue_redraw()


func set_visual_state(state: StringName) -> void:
	_visual_state = state
	queue_redraw()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	offset_left = -3.0
	offset_top = -3.0
	offset_right = 3.0
	offset_bottom = 3.0
	_phase = float(get_instance_id() % 97) * 0.071
	resized.connect(queue_redraw)
	queue_redraw()


func _process(delta: float) -> void:
	var button := get_parent() as BaseButton
	if button == null or not button.visible:
		return
	_elapsed += delta
	_redraw_accumulator += delta
	var active: bool = button.is_hovered() or button.button_pressed or _visual_state in [&"selected", &"active", &"error"]
	var interval: float = 0.033 if active else 0.095
	if _redraw_accumulator >= interval:
		_redraw_accumulator = 0.0
		queue_redraw()


func _draw() -> void:
	if size.x < 20.0 or size.y < 20.0:
		return
	var button := get_parent() as BaseButton
	if button == null:
		return
	var disabled: bool = button.disabled or _visual_state == &"disabled"
	var active: bool = not disabled and (button.is_hovered() or button.button_pressed or _visual_state in [&"selected", &"active", &"error"])
	_draw_plate(active, disabled)
	_draw_rails(active, disabled)
	_draw_markers(active, disabled)
	_draw_packet(active, disabled)


func _draw_plate(active: bool, disabled: bool) -> void:
	var inset: float = 4.0
	var cut: float = float(_tokens.get("cut_size", 10.0))
	var points := _cut_points(inset, cut)
	var fill_alpha: float = 0.035 if disabled else (0.045 if not active else 0.075)
	var fill := Color(SURFACE, fill_alpha)
	var colors := PackedColorArray()
	for _index in range(points.size()):
		colors.append(fill)
	draw_polygon(points, colors)
	var border_alpha: float = 0.18 if disabled else (0.34 if active else 0.24)
	var border_color: Color = MUTED if disabled else (CYAN if active else Color(CYAN, border_alpha))
	var frame := PackedVector2Array([points[0], points[1], points[2], points[3], points[4], points[5], points[6], points[7], points[0]])
	draw_polyline(frame, Color(border_color, border_alpha if border_color != CYAN else 0.72), 1.0, true)


func _draw_rails(active: bool, disabled: bool) -> void:
	var alpha: float = 0.12 if disabled else (0.34 if active else 0.20)
	var primary := Color(CYAN, alpha)
	var secondary := Color(MAGENTA, alpha * 0.78)
	var left_y: float = size.y * 0.64
	var right_y: float = size.y * 0.30
	draw_line(Vector2(7.0, left_y), Vector2(20.0, left_y), primary, 1.0)
	draw_line(Vector2(20.0, left_y), Vector2(27.0, left_y - 8.0), primary, 1.0)
	draw_line(Vector2(size.x - 7.0, right_y), Vector2(size.x - 19.0, right_y), secondary, 1.0)
	draw_line(Vector2(size.x - 19.0, right_y), Vector2(size.x - 27.0, right_y + 8.0), secondary, 1.0)
	var rail_y: float = size.y - 8.0
	draw_line(Vector2(18.0, rail_y), Vector2(minf(size.x * 0.45, 88.0), rail_y), Color(CYAN, alpha + (0.12 if active else 0.0)), 2.0)
	draw_line(Vector2(size.x - minf(48.0, size.x * 0.22), 8.0), Vector2(size.x - 18.0, 8.0), Color(MAGENTA, alpha * 0.84), 1.0)


func _draw_markers(active: bool, disabled: bool) -> void:
	var color: Color = MUTED if disabled else (CYAN if active else Color(CYAN, 0.52))
	var alpha: float = 0.32 if disabled else (0.82 if active else 0.46)
	var marker_size: float = 4.0 if active else 3.0
	draw_rect(Rect2(9.0, 9.0, marker_size, 2.0), Color(color, alpha), true)
	draw_rect(Rect2(size.x - 13.0, size.y - 11.0, marker_size, 2.0), Color(MAGENTA if active else color, alpha * 0.84), true)
	if _visual_state == &"error":
		draw_line(Vector2(size.x - 17.0, 13.0), Vector2(size.x - 9.0, 21.0), Color(MAGENTA, 0.9), 2.0)
		draw_line(Vector2(size.x - 9.0, 13.0), Vector2(size.x - 17.0, 21.0), Color(MAGENTA, 0.9), 2.0)


func _draw_packet(active: bool, disabled: bool) -> void:
	if disabled:
		return
	var signal_alpha: float = float(_tokens.get("signal_alpha", 0.72))
	var alpha: float = signal_alpha * (0.48 if active else 0.24)
	var span: float = maxf(size.x - 54.0, 18.0)
	var packet_x: float = 24.0 + fmod((_elapsed + _phase) * (74.0 if active else 26.0), span)
	draw_rect(Rect2(packet_x, 7.0, 12.0 if active else 8.0, 2.0), Color(CYAN, alpha), true)
	if active:
		var cycle: float = fmod(_elapsed + _phase, 2.8)
		if cycle < 0.16:
			draw_line(Vector2(14.0, size.y - 2.0), Vector2(minf(size.x - 14.0, 58.0), size.y - 2.0), Color(MAGENTA, alpha * 0.86), 1.0)


func _cut_points(inset: float, cut: float) -> PackedVector2Array:
	var right: float = size.x - inset
	var bottom: float = size.y - inset
	return PackedVector2Array([
		Vector2(inset + cut, inset), Vector2(right - cut, inset), Vector2(right, inset + cut), Vector2(right, bottom - cut),
		Vector2(right - cut, bottom), Vector2(inset + cut, bottom), Vector2(inset, bottom - cut), Vector2(inset, inset + cut),
	])
