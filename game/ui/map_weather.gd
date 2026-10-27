extends NexusWeatherLayer

var fog: ColorRect
var fog_material: ShaderMaterial
var colors: Dictionary = {}

func _ready() -> void:
	super._ready()
	fog = ColorRect.new()
	fog.mouse_filter = MOUSE_FILTER_IGNORE
	fog.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fog_material = ShaderMaterial.new()
	fog_material.shader = preload("res://ui/map_fog.gdshader")
	fog.material = fog_material
	add_child(fog)
	_sync_fog()

func apply_theme(palette: Dictionary) -> void:
	colors = palette
	super.apply_theme(palette)
	if fog_material != null: _sync_fog()

func set_weather(weather_id: String) -> void:
	super.set_weather(weather_id)
	if fog != null: _sync_fog()

func _sync_fog() -> void:
	fog.visible = _weather_id in ["fog","storm"]
	fog_material.set_shader_parameter("density",.12 if _weather_id=="fog" else .055)
	fog_material.set_shader_parameter("tint",colors.get("muted",Color("7893a3")))

func _process(delta: float) -> void:
	super._process(delta)
	if fog_material != null: fog_material.set_shader_parameter("age",_elapsed)

func _draw_fog(_alpha: float) -> void:
	# The soft cloud layer replaces the old opaque horizontal bands.
	pass
