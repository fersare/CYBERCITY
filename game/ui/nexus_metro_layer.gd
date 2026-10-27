class_name NexusMetroLayer
extends Control

## Static transit network rendered independently from the currently selected
## route. It uses explicit points supplied by the content catalog, so the
## rail never attempts to infer a path through building artwork.

var _lines: Array = []
var _scope: String = "global"
var _active: bool = false
var _pulse: float = 0.0
var _font: Font
var _tokens: Dictionary = NexusTheme.visual_tokens(NexusTheme.palette(NexusTheme.DEFAULT_ID))


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_font = NexusTheme.font_mono()
	set_process(true)


func set_network(lines: Array, scope: String, active: bool) -> void:
	_lines = lines.duplicate(true)
	_scope = scope
	_active = active
	queue_redraw()


func apply_theme(theme_palette: Dictionary) -> void:
	_tokens = theme_palette.get("visual_tokens", NexusTheme.visual_tokens(theme_palette))
	queue_redraw()


func set_active(active: bool) -> void:
	_active = active
	queue_redraw()


func has_line_for_scope(scope: String = _scope) -> bool:
	for line_value: Variant in _lines:
		var line: Dictionary = line_value
		if scope == "global" and Array(line.get("global_points", [])).size() >= 2:
			return true
		for segment_value: Variant in Array(line.get("segments", [])):
			var segment: Dictionary = segment_value
			if str(segment.get("sector_id", "")) == scope and Array(segment.get("points", [])).size() >= 2:
				return true
	return false


func _process(delta: float) -> void:
	if not visible or not has_line_for_scope():
		return
	_pulse = fmod(_pulse + delta * (0.26 if _active else 0.13) * float(_tokens.get("motion_speed", 1.0)), 1.0)
	if has_line_for_scope():
		queue_redraw()


func _draw() -> void:
	for line_value: Variant in _lines:
		var line: Dictionary = line_value
		var scope_data: Dictionary = _scope_data(line)
		var points: PackedVector2Array = _scaled_points(Array(scope_data.get("points", [])))
		if points.size() < 2:
			continue
		var accent: Color = Color(str(line.get("color", "#b8ff38")))
		var alpha: float = float(_tokens.get("signal_alpha", 0.72)) * (0.30 if _active else 0.17)
		# A branch is still an explicit rail corridor. It is drawn before the
		# trunk so the junction reads as part of the same M1 system instead of a
		# line inferred across the district art.
		for branch_value: Variant in Array(scope_data.get("branches", [])):
			var branch: Dictionary = branch_value
			var branch_points: PackedVector2Array = _scaled_points(Array(branch.get("points", [])))
			if branch_points.size() < 2:
				continue
			_draw_track(branch_points, accent, alpha * 0.80, 0.84)
			_draw_stations(Array(branch.get("stations", [])), accent, alpha * 0.88)
		_draw_track(points, accent, alpha)
		_draw_stations(Array(scope_data.get("stations", [])), accent, alpha)
		var vehicle: Vector2 = _sample_path(points, _pulse)
		draw_circle(vehicle, 6.0, Color("02090a"))
		draw_circle(vehicle, 3.0, Color("f5ffe9", 0.68))
		draw_circle(vehicle, 8.0, Color(accent, 0.07 + 0.06 * sin(_pulse * TAU)))
		_draw_line_label(points[0], str(line.get("label", "M1")), accent, alpha)


func _draw_track(points: PackedVector2Array, accent: Color, alpha: float, scale: float = 1.0) -> void:
	draw_polyline(points, Color("01050a").lerp(accent.darkened(0.65), 0.20), 5.0 * scale, true)
	draw_polyline(points, Color(accent, alpha), 1.35 * scale, true)
	draw_polyline(points, Color("d8edc8", alpha * 0.22), 0.45 * scale, true)


func _scope_data(line: Dictionary) -> Dictionary:
	if _scope == "global":
		return {
			"points": Array(line.get("global_points", [])),
			"stations": Array(line.get("global_stations", [])),
		}
	for segment_value: Variant in Array(line.get("segments", [])):
		var segment: Dictionary = segment_value
		if str(segment.get("sector_id", "")) == _scope:
			return segment
	return {}


func _scaled_points(raw_points: Array) -> PackedVector2Array:
	var result := PackedVector2Array()
	for raw_point: Variant in raw_points:
		var point: Array = Array(raw_point)
		if point.size() < 2:
			continue
		result.append(Vector2(float(point[0]) / 100.0 * size.x, float(point[1]) / 100.0 * size.y))
	return result


func _draw_stations(stations: Array, accent: Color, alpha: float) -> void:
	for station_value: Variant in stations:
		var station: Dictionary = station_value
		var center := Vector2(float(station.get("x", 0.0)) / 100.0 * size.x, float(station.get("y", 0.0)) / 100.0 * size.y)
		draw_circle(center, 6.0, Color("02060a"))
		draw_circle(center, 3.8, Color(accent, alpha * 0.62))
		draw_circle(center, 1.8, Color("ffffff", alpha * 0.70))
		draw_arc(center, 10.0, -PI * 0.18, PI * 1.32, 14, Color(accent, alpha * 0.28), 0.8, true)


func _draw_line_label(position_value: Vector2, label: String, accent: Color, alpha: float) -> void:
	if _font == null or label.is_empty():
		return
	var display_label: String = label if _scope == "global" else "M1"
	var label_width: float = 142.0 if _scope == "global" else 30.0
	var label_position := position_value + Vector2(12.0, -10.0)
	draw_rect(Rect2(label_position - Vector2(4.0, 12.0), Vector2(label_width, 18.0)), Color("02070b", 0.66))
	draw_string(_font, label_position, display_label, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 10, Color(accent, alpha * 0.82))


func _sample_path(points: PackedVector2Array, amount: float) -> Vector2:
	if points.size() == 1:
		return points[0]
	if points.size() < 2:
		return Vector2.ZERO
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
