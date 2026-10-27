class_name NexusTransitionTelemetry
extends Control

## Visual-only data rails for Nexus handoffs. Real values are supplied by the
## shell; packet motion and route labels are deterministic atmosphere.

const MATRIX_GLYPHS: String = "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ<>[]{}+/\\|=~"

var _palette: Dictionary = NexusTheme.palette(NexusTheme.DEFAULT_ID)
var _context: Dictionary = {}
var _stage: String = "HANDSHAKE"
var _elapsed: float = 0.0
var _font_mono: Font
var _tokens: Dictionary = NexusTheme.visual_tokens(NexusTheme.palette(NexusTheme.DEFAULT_ID))


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_font_mono = NexusTheme.font_mono()
	resized.connect(queue_redraw)
	queue_redraw()


func apply_theme(theme_palette: Dictionary) -> void:
	_palette = theme_palette.duplicate(true)
	_tokens = theme_palette.get("visual_tokens", NexusTheme.visual_tokens(theme_palette))
	_font_mono = NexusTheme.font_mono()
	queue_redraw()


func set_context(context: Dictionary) -> void:
	_context = context.duplicate(true)
	queue_redraw()


func set_stage(stage: String) -> void:
	_stage = stage.to_upper()
	queue_redraw()


func _process(delta: float) -> void:
	if not visible:
		return
	_elapsed += delta * float(_tokens.get("motion_speed", 1.0))
	queue_redraw()


func _draw() -> void:
	if size.x < 180.0 or size.y < 260.0:
		return
	var primary: Color = _palette.get("primary", Color("20e6dc"))
	var secondary: Color = _palette.get("secondary", Color("d62d65"))
	var line: Color = _palette.get("line", Color("285365"))
	var text: Color = _palette.get("text_secondary", Color("b5c7d1"))
	var muted: Color = _palette.get("muted", Color("7893a3"))
	var warning: Color = _palette.get("warning", Color("f4b942"))
	var matrix: Color = _palette.get("success", Color("66e39a"))
	var signal_alpha: float = float(_tokens.get("signal_alpha", 0.72))
	var ambient_alpha: float = float(_tokens.get("ambient_alpha", 0.075))
	var left_x: float = size.x * 0.08
	var right_x: float = size.x * 0.92
	var top_y: float = size.y * 0.24
	var bottom_y: float = size.y * 0.76
	var rail_width: float = minf(size.x * 0.30, 190.0)

	# Matrix-style data rain is an atmospheric transition layer. It falls in
	# straight vertical columns and leaves the central handoff readable.
	_draw_matrix_rain(matrix)

	# Side rails frame the central handoff without competing with its title.
	draw_line(Vector2(left_x, top_y), Vector2(left_x + rail_width, top_y), Color(primary, signal_alpha * 0.52), 1.0)
	draw_line(Vector2(right_x - rail_width, top_y), Vector2(right_x, top_y), Color(secondary, signal_alpha * 0.46), 1.0)
	draw_line(Vector2(left_x, bottom_y), Vector2(left_x + rail_width * 0.72, bottom_y), Color(line, signal_alpha * 0.52), 1.0)
	draw_line(Vector2(right_x - rail_width * 0.72, bottom_y), Vector2(right_x, bottom_y), Color(line, signal_alpha * 0.46), 1.0)
	draw_line(Vector2(left_x, top_y), Vector2(left_x, top_y + 30.0), Color(primary, ambient_alpha * 4.0), 1.0)
	draw_line(Vector2(right_x, top_y), Vector2(right_x, top_y + 30.0), Color(secondary, ambient_alpha * 3.5), 1.0)

	var clock_text: String = _clip(str(_context.get("clock", "DAY --  --:--")), 17)
	var location_text: String = _clip(str(_context.get("location", "NEXUS NODE")), 19).to_upper()
	var life_text: String = _clip(str(_context.get("life", "LIFE --------")), 17).to_upper()
	var destination: String = _clip(str(_context.get("destination", "NEXUS")), 17).to_upper()
	var theme_text: String = _clip(str(_context.get("theme", "NEXUS // CYAN")), 18).to_upper()
	var left_lines: Array[String] = [
		"STATE // %s" % clock_text,
		"NODE // %s" % location_text,
		"LIFE // %s" % life_text,
		"REV // %03d" % int(_context.get("revision", 0)),
		"NEURAL // %03d%%" % int(_context.get("neural_stability", 100.0)),
	]
	var right_lines: Array[String] = [
		"DEST // %s" % destination,
		"CRED // %06d" % int(_context.get("credits", 0)),
		"EVENT // %04d" % int(_context.get("event_sequence", 0)),
		"THEME // %s" % theme_text,
		"AUTH // NEXUS-2099",
	]
	for index: int in range(left_lines.size()):
		_draw_mono(Vector2(left_x + 8.0, top_y + 22.0 + float(index) * 19.0), left_lines[index], text if index < 3 else muted, 10, rail_width - 8.0)
		_draw_mono(Vector2(right_x - rail_width + 8.0, top_y + 22.0 + float(index) * 19.0), right_lines[index], secondary if index == 0 else muted, 10, rail_width - 8.0)

	# Moving route packets are deterministic and purely presentational. Each
	# packet travels on a straight horizontal lane from a side source to the
	# central link, so the route never shears diagonally across the telemetry.
	var center_x: float = size.x * 0.5
	var route_top: float = top_y + 78.0
	var route_bottom: float = bottom_y - 74.0
	for index: int in range(5):
		var lane: float = float(index) / 4.0
		var route_y: float = lerpf(route_top, route_bottom, lane)
		var left_start := Vector2(left_x + 8.0, route_y)
		var left_target := Vector2(center_x - 22.0, route_y)
		var right_start := Vector2(right_x - 8.0, route_y)
		var right_target := Vector2(center_x + 22.0, route_y)
		var packet_t: float = fmod(_elapsed * (0.25 + float(index) * 0.025) + lane * 0.7, 1.0)
		var left_packet := left_start.lerp(left_target, packet_t)
		var right_packet := right_start.lerp(right_target, packet_t)
		var packet_color := primary if index % 2 == 0 else secondary
		draw_line(left_start, left_target, Color(packet_color, ambient_alpha * 4.0), 1.0)
		draw_line(right_start, right_target, Color(packet_color, ambient_alpha * 4.0), 1.0)
		draw_circle(left_start, 1.7, Color(packet_color, signal_alpha * 0.48))
		draw_circle(right_start, 1.7, Color(packet_color, signal_alpha * 0.48))
		draw_circle(left_packet, 2.0, Color(packet_color, signal_alpha))
		draw_circle(left_packet, 5.0, Color(packet_color, ambient_alpha))
		draw_circle(right_packet, 2.0, Color(packet_color, signal_alpha))
		draw_circle(right_packet, 5.0, Color(packet_color, ambient_alpha))

	var right_packet_y: float = top_y + 16.0 + fmod(_elapsed * 38.0, maxf(bottom_y - top_y - 26.0, 20.0))
	draw_line(Vector2(right_x - 28.0, top_y + 8.0), Vector2(right_x - 28.0, bottom_y - 8.0), Color(line, 0.30), 1.0)
	draw_circle(Vector2(right_x - 28.0, right_packet_y), 2.5, Color(warning, 0.78))

	var stages := ["HANDSHAKE", "ROUTING", "VERIFYING", "MOUNTING", "LINK STABLE"]
	var ticker := "  >  ".join(stages)
	_draw_mono(Vector2(size.x * 0.12, size.y - 74.0), ticker, muted, 10, size.x * 0.76)
	_draw_mono(Vector2(size.x * 0.12, size.y - 54.0), "ACTIVE // %s" % _stage, warning if _stage == "VERIFYING" else primary, 11, size.x * 0.76)


func _draw_matrix_rain(matrix_color: Color) -> void:
	if _font_mono == null:
		return
	var column_step: float = 22.0
	var columns: int = int(ceil(size.x / column_step))
	for column: int in range(columns):
		var x: float = 10.0 + float(column) * column_step
		var speed: float = 22.0 + float(column % 5) * 5.0
		var stream_y: float = fmod(_elapsed * speed + float(column * 47), size.y + 180.0) - 90.0
		for row: int in range(9):
			var y: float = stream_y - float(row) * 18.0
			if y < 104.0 or y > size.y - 84.0:
				continue
			# Keep the title, progress bar and stage ticker clear of the rain.
			if x > size.x * 0.28 and x < size.x * 0.72 and y > size.y * 0.39 and y < size.y * 0.62:
				continue
			var glyph_index: int = posmod(column * 13 + row * 7 + int(_elapsed * speed * 0.12), MATRIX_GLYPHS.length())
			var glyph: String = MATRIX_GLYPHS.substr(glyph_index, 1)
			var alpha: float = 0.045 + float(8 - row) * 0.012
			if row == 0:
				alpha = 0.26
			draw_string(_font_mono, Vector2(x, y), glyph, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 10, Color(matrix_color, alpha))


func _draw_mono(position: Vector2, value: String, color: Color, font_size: int, width: float = -1.0) -> void:
	if _font_mono == null:
		return
	draw_string(_font_mono, position, value, HORIZONTAL_ALIGNMENT_LEFT, width, font_size, color)


func _clip(value: String, maximum: int) -> String:
	var normalized := value.replace("\n", " ")
	return normalized.substr(0, maximum) if normalized.length() > maximum else normalized
