class_name CyberAnatomyOverlay
extends Control

var CYAN := Color("20e6dc")
var MAGENTA := Color("d62d65")

var _elapsed: float = 0.0
var _tokens: Dictionary = NexusTheme.visual_tokens(NexusTheme.palette(NexusTheme.DEFAULT_ID))


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	resized.connect(queue_redraw)


func apply_theme(theme_palette: Dictionary) -> void:
	CYAN = theme_palette.get("primary", CYAN)
	MAGENTA = theme_palette.get("secondary", MAGENTA)
	_tokens = theme_palette.get("visual_tokens", NexusTheme.visual_tokens(theme_palette))
	queue_redraw()


func _process(delta: float) -> void:
	if not visible:
		return
	_elapsed += delta * float(_tokens.get("motion_speed", 1.0))
	queue_redraw()


func _draw() -> void:
	if size.x < 200.0 or size.y < 300.0:
		return
	var ambient_alpha: float = float(_tokens.get("ambient_alpha", 0.075))
	var signal_alpha: float = float(_tokens.get("signal_alpha", 0.72))
	var grid := Color(CYAN, ambient_alpha * 0.46)
	for x: float in range(24, int(size.x), 48):
		draw_line(Vector2(x, 0.0), Vector2(x, size.y), grid, 1.0)
	for y: float in range(20, int(size.y), 46):
		draw_line(Vector2(0.0, y), Vector2(size.x, y), grid, 1.0)

	var left_targets := [Vector2(0.47, 0.11), Vector2(0.47, 0.18), Vector2(0.42, 0.34), Vector2(0.39, 0.47), Vector2(0.45, 0.60)]
	var right_targets := [Vector2(0.53, 0.29), Vector2(0.53, 0.36), Vector2(0.53, 0.43), Vector2(0.54, 0.55), Vector2(0.54, 0.78)]
	_draw_connectors(left_targets, true)
	_draw_connectors(right_targets, false)

	var scan_y: float = fmod(_elapsed * 52.0, size.y)
	draw_line(Vector2(size.x * 0.28, scan_y), Vector2(size.x * 0.72, scan_y), Color(CYAN, signal_alpha * 0.18), 2.0)
	draw_arc(size * Vector2(0.5, 0.31), minf(size.x, size.y) * 0.12, 0.0, TAU, 48, Color(MAGENTA, signal_alpha * 0.14), 1.0)


func _draw_connectors(targets: Array, from_left: bool) -> void:
	for index: int in range(targets.size()):
		var start_x: float = 142.0 if from_left else size.x - 142.0
		var start_y: float = size.y * (0.16 + float(index) * 0.17)
		var target: Vector2 = Vector2(size.x * targets[index].x, size.y * targets[index].y)
		var elbow_x: float = size.x * (0.31 if from_left else 0.69)
		var points := PackedVector2Array([Vector2(start_x, start_y), Vector2(elbow_x, start_y), target])
		draw_polyline(points, Color(CYAN, 0.20), 1.0)
		draw_circle(target, 3.0, Color(CYAN, 0.65))
