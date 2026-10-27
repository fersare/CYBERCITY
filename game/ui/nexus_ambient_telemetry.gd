class_name NexusAmbientTelemetry
extends Control

## Ambient Nexus readout. It is deliberately visual-only: it never owns input
## or mutates gameplay state, and its snapshot is supplied by the app shell.

var _palette: Dictionary = NexusTheme.palette(NexusTheme.DEFAULT_ID)
var _context: Dictionary = {}
var _tokens: Dictionary = {}
var _elapsed: float = 0.0
var _font_mono: Font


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


func set_context(snapshot: Dictionary) -> void:
	_context = snapshot.duplicate(true)
	queue_redraw()


func _process(delta: float) -> void:
	if not visible:
		return
	_elapsed += delta
	if int(_elapsed * 30.0) % 2 == 0:
		queue_redraw()


func _draw() -> void:
	if size.x < 180.0 or size.y < 260.0:
		return
	var primary: Color = _palette.get("primary", Color("20e6dc"))
	var secondary: Color = _palette.get("secondary", Color("d62d65"))
	var line: Color = _palette.get("line", Color("285365"))
	var text: Color = _palette.get("text_secondary", Color("b5c7d1"))
	var muted: Color = _palette.get("muted", Color("7893a3"))
	var glow: float = clampf(float(_tokens.get("glitch_alpha", 0.5)), 0.0, 1.0)
	var ambient_alpha: float = float(_tokens.get("ambient_alpha", 0.075))
	var signal_alpha: float = float(_tokens.get("signal_alpha", 0.72))
	var center := Vector2(size.x * 0.5, size.y * 0.43)
	var safe_left: float = size.x * 0.09
	var safe_right: float = size.x * 0.91
	var safe_top: float = 112.0
	var safe_bottom: float = size.y - 132.0

	# A quiet technical frame gives the background image an active device edge.
	draw_line(Vector2(safe_left, safe_top), Vector2(safe_left + 74.0, safe_top), Color(primary, 0.36), 1.0)
	draw_line(Vector2(safe_left, safe_top), Vector2(safe_left, safe_top + 26.0), Color(primary, 0.36), 1.0)
	draw_line(Vector2(safe_right - 74.0, safe_top), Vector2(safe_right, safe_top), Color(secondary, 0.32), 1.0)
	draw_line(Vector2(safe_right, safe_top), Vector2(safe_right, safe_top + 26.0), Color(secondary, 0.32), 1.0)
	draw_line(Vector2(safe_left, safe_bottom), Vector2(safe_left + 96.0, safe_bottom), Color(primary, 0.24), 1.0)
	draw_line(Vector2(safe_right - 96.0, safe_bottom), Vector2(safe_right, safe_bottom), Color(secondary, 0.24), 1.0)

	# Three restrained telemetry bands. They remain behind the content panels.
	var clock_text: String = _clip_text(str(_context.get("clock", "DAY --  --:--")), 18)
	var location_text: String = _clip_text(str(_context.get("location", "NEXUS NODE")), 18).to_upper()
	var life_text: String = _clip_text(str(_context.get("life", "LIFE --------")), 18).to_upper()
	var revision_text: String = "REV %03d" % int(_context.get("revision", 0))
	var neural_text: String = "NEURAL %03d%%" % int(_context.get("neural_stability", 100.0))
	var credits_text: String = "CRED %06d" % int(_context.get("credits", 0))
	var sequence_text: String = "EVENT %04d" % int(_context.get("event_sequence", 0))
	_draw_mono(Vector2(safe_left + 10.0, safe_top + 22.0), "LINK // STABLE", primary, 11)
	_draw_mono(Vector2(safe_left + 10.0, safe_top + 42.0), clock_text, text, 11)
	_draw_mono(Vector2(safe_right - 156.0, safe_top + 22.0), location_text, secondary, 11, 146.0)
	_draw_mono(Vector2(safe_right - 156.0, safe_top + 42.0), life_text, muted, 11, 146.0)
	_draw_mono(Vector2(safe_left + 10.0, safe_bottom - 18.0), revision_text, muted, 11)
	_draw_mono(Vector2(safe_left + 82.0, safe_bottom - 18.0), neural_text, primary, 11)
	_draw_mono(Vector2(safe_right - 156.0, safe_bottom - 18.0), credits_text, secondary, 11, 146.0)
	_draw_mono(Vector2(safe_right - 156.0, safe_bottom - 38.0), sequence_text, muted, 10, 146.0)

	# Data paths and moving packets make the static illustration feel connected.
	for index: int in range(5):
		var lane: float = float(index) / 4.0
		var start := Vector2(safe_left + lane * (safe_right - safe_left), safe_top + 56.0)
		var target := center + Vector2((lane - 0.5) * size.x * 0.32, (lane - 0.5) * size.y * 0.12)
		var path_color := primary if index % 2 == 0 else secondary
		draw_line(start, target, Color(path_color, ambient_alpha * 0.72), 1.0)
		var packet_phase: float = fmod(_elapsed * (0.13 + float(index) * 0.017) + lane, 1.0)
		var packet := start.lerp(target, packet_phase)
		draw_circle(packet, 2.0 + glow * 1.2, Color(path_color, signal_alpha * 0.28))
		draw_circle(packet, 0.8, Color(path_color, signal_alpha * 0.86))

	# Slow orbital rings stay below the interactive focal area.
	var orbit_center := Vector2(size.x * 0.5, size.y * 0.74)
	for index: int in range(2):
		var radius: float = 74.0 + float(index) * 34.0 + sin(_elapsed * 0.75 + index) * 3.0
		var orbit_color := primary if index != 1 else secondary
		draw_arc(orbit_center, radius, -1.2 + _elapsed * 0.08, 3.9 + _elapsed * 0.08, 48, Color(orbit_color, ambient_alpha * 0.62), 1.0)

	# Deterministic side ticks read as a live instrument panel without claiming
	# to be a separate gameplay system.
	for index: int in range(4):
		var y: float = safe_top + 78.0 + float(index) * 24.0
		var width: float = 28.0 + fmod(_elapsed * (8.0 + index) + float(index * 17), 78.0)
		draw_line(Vector2(safe_left - 2.0, y), Vector2(safe_left + width, y), Color(line, 0.20), 1.0)
		draw_line(Vector2(safe_right - width, y), Vector2(safe_right + 2.0, y), Color(line, 0.15), 1.0)


func _draw_mono(position: Vector2, value: String, color: Color, font_size: int, width: float = -1.0) -> void:
	if _font_mono == null:
		return
	var quiet_color: Color = color
	quiet_color.a *= 0.16
	draw_string(_font_mono, position, value, HORIZONTAL_ALIGNMENT_LEFT, width, font_size, quiet_color)


func _clip_text(value: String, maximum: int) -> String:
	var normalized := value.replace("\n", " ")
	return normalized.substr(0, maximum) if normalized.length() > maximum else normalized
