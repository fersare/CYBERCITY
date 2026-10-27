class_name NexusWeatherLayer
extends Control

var _weather_id: String = "clear"
var _elapsed: float = 0.0
var _primary: Color = Color("20e6dc")
var _muted: Color = Color("7893a3")
var _tokens: Dictionary = NexusTheme.visual_tokens(NexusTheme.palette(NexusTheme.DEFAULT_ID))


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(true)
	resized.connect(queue_redraw)


func apply_theme(palette: Dictionary) -> void:
	_primary = palette.get("primary", _primary)
	_muted = palette.get("muted", _muted)
	_tokens = palette.get("visual_tokens", NexusTheme.visual_tokens(palette))
	queue_redraw()


func set_weather(weather_id: String) -> void:
	_weather_id = weather_id
	visible = weather_id != "clear"
	queue_redraw()


func _process(delta: float) -> void:
	if not visible:
		return
	_elapsed = fmod(_elapsed + delta * float(_tokens.get("motion_speed", 1.0)), 1000.0)
	queue_redraw()


func _draw() -> void:
	match _weather_id:
		"rain": _draw_rain(28, 0.14)
		"fog": _draw_fog(0.16)
		"storm":
			_draw_rain(46, 0.20)
			_draw_fog(0.08)
			var flash_cycle: float = fmod(_elapsed, 6.0)
			if flash_cycle < 0.08:
				draw_rect(Rect2(Vector2.ZERO, size), Color(_primary, 0.035 * float(_tokens.get("flash_alpha", 0.5))))
		"blackout": _draw_blackout()


func _draw_rain(count: int, alpha: float) -> void:
	for index: int in range(count):
		var x: float = fmod(float(index * 97) + _elapsed * (82.0 + float(index % 5) * 9.0), maxf(size.x + 80.0, 1.0)) - 40.0
		var y: float = fmod(float(index * 53) + _elapsed * (150.0 + float(index % 7) * 8.0), maxf(size.y + 60.0, 1.0)) - 30.0
		draw_line(Vector2(x, y), Vector2(x - 8.0, y + 22.0), Color(_muted, alpha), 1.0)


func _draw_fog(alpha: float) -> void:
	for index: int in range(5):
		var y: float = size.y * (0.18 + float(index) * 0.16)
		var offset: float = sin(_elapsed * 0.18 + float(index) * 1.7) * 34.0
		draw_rect(Rect2(Vector2(-50.0 + offset, y), Vector2(size.x + 100.0, 44.0)), Color(_muted, alpha * (0.55 + float(index % 2) * 0.20)))


func _draw_blackout() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("02040678"))
	for index: int in range(9):
		var x: float = size.x * float(index + 1) / 10.0
		var pulse: float = 0.06 + 0.04 * sin(_elapsed * 1.4 + index)
		draw_line(Vector2(x, 0), Vector2(x, size.y), Color(_primary, pulse), 0.7)
