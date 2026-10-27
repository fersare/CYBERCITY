class_name CyberOverlay
extends Control

var accent: Color = Color("20e6dc")
var secondary: Color = Color("d62d65")
var line: Color = Color("285365")
var glitch_intensity: float = 1.0
var _tokens: Dictionary = {}


func apply_theme(theme_palette: Dictionary) -> void:
	accent = theme_palette.get("primary", accent)
	secondary = theme_palette.get("secondary", secondary)
	line = theme_palette.get("line", line)
	glitch_intensity = clampf(float(theme_palette.get("glitch_intensity", 1.0)), 0.0, 1.0)
	_tokens = theme_palette.get("visual_tokens", NexusTheme.visual_tokens(theme_palette))
	queue_redraw()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)
	queue_redraw()


func _draw() -> void:
	var width: float = size.x
	var height: float = size.y
	var ambient_alpha: float = float(_tokens.get("ambient_alpha", 0.075))
	var signal_alpha: float = float(_tokens.get("signal_alpha", 0.72))
	for y: int in range(0, int(height), 12):
		draw_line(Vector2(0.0, float(y)), Vector2(width, float(y)), Color(accent, ambient_alpha * 0.30 * glitch_intensity), 1.0)
	for x: int in range(28, int(width), 120):
		draw_line(Vector2(float(x), 0.0), Vector2(float(x), height), Color(line, ambient_alpha * 0.44), 1.0)
	draw_line(Vector2(0.0, 92.0), Vector2(width * 0.34, 92.0), Color(accent, signal_alpha * 0.52), 2.0)
	draw_line(Vector2(width * 0.72, height - 74.0), Vector2(width, height - 74.0), Color(secondary, signal_alpha * 0.72), 2.0)
	_draw_corner(Vector2(10.0, 10.0), Vector2(1.0, 1.0))
	_draw_corner(Vector2(width - 10.0, 10.0), Vector2(-1.0, 1.0))
	_draw_corner(Vector2(10.0, height - 10.0), Vector2(1.0, -1.0))
	_draw_corner(Vector2(width - 10.0, height - 10.0), Vector2(-1.0, -1.0))


func _draw_corner(origin: Vector2, direction: Vector2) -> void:
	var points := PackedVector2Array([
		origin + Vector2(0.0, 22.0 * direction.y),
		origin,
		origin + Vector2(22.0 * direction.x, 0.0),
	])
	draw_polyline(points, Color(accent, 0.7), 2.0)
