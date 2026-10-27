class_name NexusRouteLayer
extends Control

var _points: Array = []
var _road_ids: Array = []
var _accent: Color = Color("20e6dc")
var _pulse: float = 0.0
var _tokens: Dictionary = NexusTheme.visual_tokens(NexusTheme.palette(NexusTheme.DEFAULT_ID))


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(true)


func apply_route_theme(accent: Color) -> void:
	_accent = accent
	queue_redraw()


func apply_theme(theme_palette: Dictionary) -> void:
	_tokens = theme_palette.get("visual_tokens", NexusTheme.visual_tokens(theme_palette))
	queue_redraw()


func set_route(points: Array, road_ids: Array = []) -> void:
	_points = points.duplicate(true)
	_road_ids = road_ids.duplicate()
	queue_redraw()


func clear_route() -> void:
	_points.clear()
	_road_ids.clear()
	queue_redraw()


func _process(delta: float) -> void:
	if not visible or _points.is_empty():
		return
	_pulse = fmod(_pulse + delta * 0.55 * float(_tokens.get("motion_speed", 1.0)), 1.0)
	if not _points.is_empty():
		queue_redraw()


func _draw() -> void:
	if _points.size() < 2:
		return
	var scaled: PackedVector2Array = PackedVector2Array()
	for point_value: Variant in _points:
		var point: Vector2 = point_value if point_value is Vector2 else Vector2(float(Array(point_value)[0]), float(Array(point_value)[1]))
		scaled.append(Vector2(point.x / 100.0 * size.x, point.y / 100.0 * size.y))
	var signal_alpha: float = float(_tokens.get("signal_alpha", 0.72))
	draw_polyline(scaled, Color(_accent, signal_alpha * 0.16), 5.0, true)
	draw_polyline(scaled, Color(_accent, signal_alpha * 0.94), 2.0, true)
	for point in scaled:
		draw_circle(point, 3.0, Color(_accent, signal_alpha * 0.98))
		draw_circle(point, 7.0, Color(_accent, signal_alpha * 0.16))
	var cursor: Vector2 = _sample_path(scaled, _pulse)
	draw_circle(cursor, 4.0, Color("ffffff", signal_alpha))
	draw_circle(cursor, 9.0, Color(_accent, signal_alpha * 0.24))


func _sample_path(points: PackedVector2Array, amount: float) -> Vector2:
	if points.size() < 2:
		return points[0] if points.size() == 1 else Vector2.ZERO
	var lengths: Array[float] = []
	var total: float = 0.0
	for index: int in range(points.size() - 1):
		var length: float = points[index].distance_to(points[index + 1])
		lengths.append(length)
		total += length
	if total <= 0.01:
		return points[0]
	var cursor: float = fmod(amount * total, total)
	for index: int in range(lengths.size()):
		if cursor <= lengths[index]:
			return points[index].lerp(points[index + 1], cursor / maxf(lengths[index], 0.01))
		cursor -= lengths[index]
	return points[points.size() - 1]
