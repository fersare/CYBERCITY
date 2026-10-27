class_name CyberWindowBackdrop
extends Control

var CYAN := Color("20e6dc")
var MAGENTA := Color("d62d65")
var AMBER := Color("f4b942")
var LINE := Color("285365")
var TEXT := Color("f2f7fa")
var MUTED := Color("7893a3")
var GLITCH_ALPHA: float = 1.0
var _tokens: Dictionary = {}

var mode: String = "hub"
var _elapsed: float = 0.0


func apply_theme(theme_palette: Dictionary) -> void:
	CYAN = theme_palette.get("primary", CYAN)
	MAGENTA = theme_palette.get("secondary", MAGENTA)
	AMBER = theme_palette.get("warning", AMBER)
	LINE = theme_palette.get("line", LINE)
	TEXT = theme_palette.get("text_primary", TEXT)
	MUTED = theme_palette.get("muted", MUTED)
	GLITCH_ALPHA = clampf(float(theme_palette.get("glitch_intensity", 1.0)), 0.0, 1.0)
	_tokens = theme_palette.get("visual_tokens", NexusTheme.visual_tokens(theme_palette))
	queue_redraw()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	resized.connect(queue_redraw)


func set_mode(value: String) -> void:
	mode = value
	queue_redraw()


func _process(delta: float) -> void:
	_elapsed += delta
	queue_redraw()


func _draw() -> void:
	if size.x < 100.0 or size.y < 100.0:
		return
	match mode:
		"armory", "equipment_slot":
			_draw_armory()
		"neural", "cyberware_slot":
			_draw_neural()
		"character":
			_draw_identity()
		"map", "field":
			_draw_map()
		"missions":
			_draw_missions()
		"news":
			_draw_news()
		"settings":
			_draw_settings()
		"combat_warning", "combat":
			_draw_combat()
		"creator", "theme_calibration", "load_game", "store":
			_draw_identity()
		_:
			_draw_nexus()
	_draw_system_frame()


func _draw_nexus() -> void:
	var drift: float = fmod(_elapsed * 13.0, 90.0)
	var ambient_alpha: float = float(_tokens.get("ambient_alpha", 0.075))
	for index: int in range(6):
		var x: float = fmod(47.0 + float(index) * 97.0 + drift, size.x + 40.0) - 20.0
		var y: float = 70.0 + fmod(float(index * 83), maxf(size.y - 120.0, 80.0))
		draw_circle(Vector2(x, y), 3.0, Color(CYAN, ambient_alpha * 1.9))
		draw_line(Vector2(x, y), Vector2(size.x * 0.5, size.y * 0.42), Color(CYAN, ambient_alpha * 0.42), 1.0)
	draw_arc(size * Vector2(0.5, 0.42), minf(size.x, size.y) * 0.22, -1.0, 4.6, 64, Color(CYAN, ambient_alpha), 1.0)


func _draw_armory() -> void:
	for x: int in range(-80, int(size.x) + 100, 70):
		draw_line(Vector2(float(x), 0.0), Vector2(float(x) + size.y * 0.32, size.y), Color(CYAN, 0.032), 1.0)
	for y: int in range(34, int(size.y), 72):
		draw_line(Vector2(0.0, float(y)), Vector2(size.x, float(y)), Color(CYAN, 0.045), 1.0)
	var scan_x: float = fmod(_elapsed * 46.0, size.x)
	draw_line(Vector2(scan_x, 0.0), Vector2(scan_x, size.y), Color(AMBER, 0.09), 2.0)
	draw_rect(Rect2(size * Vector2(0.08, 0.16), size * Vector2(0.84, 0.36)), Color(CYAN, 0.045), false, 2.0)


func _draw_neural() -> void:
	var center := size * Vector2(0.5, 0.39)
	for index: int in range(4):
		var radius: float = 80.0 + float(index) * 62.0 + sin(_elapsed * 0.7 + float(index)) * 5.0
		draw_arc(center, radius, -1.4, 4.7, 64, Color(CYAN if index % 2 == 0 else MAGENTA, 0.045), 1.0)
	draw_line(Vector2(center.x, 20.0), Vector2(center.x, size.y - 20.0), Color(CYAN, 0.055), 1.0)
	var pulse_y: float = fmod(_elapsed * 58.0, size.y)
	draw_line(Vector2(size.x * 0.18, pulse_y), Vector2(size.x * 0.82, pulse_y), Color(CYAN, 0.10), 2.0)


func _draw_identity() -> void:
	var center := size * Vector2(0.72, 0.30)
	for index: int in range(5):
		draw_arc(center, 45.0 + float(index) * 28.0, 0.25, 5.7, 48, Color(MAGENTA, 0.04 + float(index) * 0.006), 1.0)
	for y: int in range(90, int(size.y), 96):
		var width: float = size.x * (0.18 + 0.08 * sin(float(y) + _elapsed))
		draw_line(Vector2(24.0, float(y)), Vector2(24.0 + width, float(y)), Color(CYAN, 0.065), 2.0)


func _draw_map() -> void:
	for x: int in range(20, int(size.x), 54):
		draw_line(Vector2(float(x), 0.0), Vector2(float(x), size.y), Color(CYAN, 0.024), 1.0)
	for y: int in range(20, int(size.y), 54):
		draw_line(Vector2(0.0, float(y)), Vector2(size.x, float(y)), Color(CYAN, 0.024), 1.0)
	var radar := size * Vector2(0.5, 0.46)
	var angle: float = _elapsed * 0.45
	draw_line(radar, radar + Vector2(cos(angle), sin(angle)) * minf(size.x, size.y) * 0.38, Color(CYAN, float(_tokens.get("signal_alpha", 0.72)) * 0.16), 2.0)


func _draw_missions() -> void:
	var points := PackedVector2Array([size * Vector2(0.08, 0.18), size * Vector2(0.36, 0.29), size * Vector2(0.26, 0.53), size * Vector2(0.73, 0.69), size * Vector2(0.88, 0.42)])
	draw_polyline(points, Color(AMBER, 0.10), 2.0)
	for index: int in range(points.size()):
		var pulse: float = 3.0 + sin(_elapsed * 1.7 + float(index)) * 1.2
		draw_circle(points[index], pulse, Color(AMBER, 0.22))


func _draw_news() -> void:
	for y: int in range(18, int(size.y), 24):
		draw_line(Vector2(0.0, float(y)), Vector2(size.x, float(y)), Color(CYAN, 0.026), 1.0)
	var band_y: float = fmod(_elapsed * 34.0, size.y + 80.0) - 40.0
	draw_rect(Rect2(0.0, band_y, size.x, 38.0), Color(CYAN, 0.035))
	for index: int in range(5):
		var width: float = size.x * (0.24 + float(index % 3) * 0.11)
		draw_rect(Rect2(24.0, 80.0 + float(index) * 105.0, width, 2.0), Color(MAGENTA, 0.075))


func _draw_settings() -> void:
	for index: int in range(7):
		var y: float = 70.0 + float(index) * 88.0
		draw_line(Vector2(30.0, y), Vector2(size.x - 30.0, y), Color(CYAN, 0.045), 1.0)
		var knob_x: float = 60.0 + fmod(float(index) * 73.0 + _elapsed * 8.0, maxf(size.x - 120.0, 20.0))
		draw_circle(Vector2(knob_x, y), 3.0, Color(CYAN, 0.14))


func _draw_combat() -> void:
	var center := size * Vector2(0.5, 0.38)
	var radius: float = minf(size.x, size.y) * 0.22
	draw_arc(center, radius, _elapsed * 0.4, _elapsed * 0.4 + 4.8, 64, Color(AMBER, 0.13), 2.0)
	draw_arc(center, radius * 0.72, -_elapsed * 0.65, -_elapsed * 0.65 + 4.4, 64, Color(MAGENTA, 0.10), 1.0)
	draw_line(center - Vector2(radius + 22.0, 0.0), center + Vector2(radius + 22.0, 0.0), Color(AMBER, 0.08), 1.0)
	draw_line(center - Vector2(0.0, radius + 22.0), center + Vector2(0.0, radius + 22.0), Color(AMBER, 0.08), 1.0)
	var lock_pulse: float = 0.5 + 0.5 * sin(_elapsed * 3.0)
	draw_circle(center, 7.0 + lock_pulse * 3.0, Color(MAGENTA, 0.10 + lock_pulse * 0.08))


func _draw_system_frame() -> void:
	if size.x < 100.0 or size.y < 100.0:
		return
	var pulse: float = 0.5 + 0.5 * sin(_elapsed * 1.4)
	var right_x: float = size.x - 18.0
	draw_line(Vector2(14.0, 14.0), Vector2(92.0, 14.0), Color(CYAN, 0.28), 1.0)
	draw_line(Vector2(14.0, 14.0), Vector2(14.0, 42.0), Color(CYAN, 0.28), 1.0)
	draw_line(Vector2(right_x - 74.0, 14.0), Vector2(right_x, 14.0), Color(MAGENTA, 0.24), 1.0)
	draw_line(Vector2(right_x, 14.0), Vector2(right_x, 42.0), Color(MAGENTA, 0.24), 1.0)
	for index: int in range(3):
		var y: float = size.y - 42.0 + float(index) * 8.0
		var width: float = 24.0 + fmod(_elapsed * (9.0 + index * 3.0) + index * 31.0, 72.0)
		draw_line(Vector2(18.0, y), Vector2(18.0 + width, y), Color(MUTED, 0.16 + pulse * 0.04), 1.0)
	var packet_x: float = fmod(_elapsed * 42.0, maxf(size.x - 40.0, 20.0)) + 20.0
	draw_circle(Vector2(packet_x, 26.0), 2.0, Color(CYAN, 0.34))
