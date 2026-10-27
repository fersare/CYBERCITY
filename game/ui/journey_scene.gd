extends Control

## Layered 2.5D scenery. No clock, money, route choice or reward logic here.
const ART := "res://assets/transport/v7/"
const DRIFT_SHADER = preload("res://ui/journey_scenery.gdshader")
var snapshot: Dictionary = {}
var mode := ""
var elapsed := 0.0
var phase := 0
var reduced := false
var scenery: TextureRect
var world: Control
var foreground: Control
var material_fx: ShaderMaterial
var textures: Dictionary = {}
var motion_distance := 0.0
var speed := 0.0
var palette: Dictionary = {}

func setup(data: Dictionary, reduce_motion: bool, colors: Dictionary = {}) -> void:
	snapshot = data
	palette = colors
	mode = str(data.get("mode","walk"))
	reduced = reduce_motion

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	clip_contents = true
	for key: String in ["road","metro","walk","underground","cockpit","train_frame","taxi_frame","road_lamp","street_foreground"]:
		var path := ART+key+".png"
		if ResourceLoader.exists(path): textures[key] = load(path)
	for key: String in ["departure","arrival"]:
		var path := str(snapshot.get(key+"_image",""))
		if ResourceLoader.exists(path): textures[key] = load(path)
	scenery = TextureRect.new()
	scenery.size = size
	scenery.mouse_filter = MOUSE_FILTER_IGNORE
	scenery.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	scenery.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	material_fx = ShaderMaterial.new()
	material_fx.shader = DRIFT_SHADER
	scenery.material = material_fx
	add_child(scenery)
	world = Control.new()
	world.size = size
	world.mouse_filter = MOUSE_FILTER_IGNORE
	world.draw.connect(_draw_world)
	add_child(world)
	if mode in ["walk","taxi","vehicle"]:
		var weather := preload("res://ui/map_weather.gd").new()
		weather.size = size
		weather.mouse_filter = MOUSE_FILTER_IGNORE
		weather.apply_theme(palette)
		weather.set_weather(str(snapshot.get("weather","clear")))
		weather.set_process(not reduced)
		add_child(weather)
	foreground = Control.new()
	foreground.size = size
	foreground.mouse_filter = MOUSE_FILTER_IGNORE
	foreground.draw.connect(_draw_foreground)
	add_child(foreground)
	_set_shot()

func advance(time: float, next_phase: int, delta: float) -> void:
	elapsed = time
	var old := phase
	phase = next_phase
	speed = 0 if reduced else smoothstep(1.8,3.8,time) * (1.0-smoothstep(9.0,10.8,time))
	motion_distance += delta * speed
	if old != phase: _set_shot()
	material_fx.set_shader_parameter("distance",motion_distance)
	material_fx.set_shader_parameter("sideways",mode=="metro" and phase in [1,2])
	material_fx.set_shader_parameter("moving",speed)
	world.queue_redraw()
	foreground.queue_redraw()

func _set_shot() -> void:
	var key := "metro" if mode=="metro" else "road" if mode in ["vehicle","taxi"] else mode
	if phase==0: key="departure" if textures.has("departure") else key
	if phase>=3 or reduced: key="arrival" if textures.has("arrival") else key
	scenery.texture = textures.get(key,textures.get("walk"))
	scenery.modulate = Color(.86,.91,.95)

func _draw_world() -> void:
	if reduced or phase not in [1,2]: return
	var center := Vector2(size.x*.5,size.y*.49)
	if mode=="metro":
		var texture: Texture2D = textures.get("metro")
		if texture != null:
			for i in range(4):
				var x := fposmod(i*280.0-motion_distance*360,size.x+280)-140
				world.draw_texture_rect_region(texture,Rect2(x,0,44,size.y),Rect2(590,0,90,texture.get_height()),Color(.65,.7,.75))
		return
	if mode=="walk":
		var kiosk: Texture2D = textures.get("street_foreground")
		if kiosk != null:
			var x := -120-motion_distance*85
			world.draw_texture_rect(kiosk,Rect2(x,0,size.x,size.y),false)
		return
	# Props are painted alpha cutouts projected by depth, never schematic HUD bars.
	for i in range(6):
		var depth := fposmod(float(i)/6.0+motion_distance*.19,1)
		var perspective := depth*depth
		if perspective < .02: continue
		var y := center.y + perspective*size.y*.52
		var distance_x := 70+perspective*420
		var height := 12+perspective*210
		for side: float in [-1.0,1.0]:
			var x := center.x + side*distance_x
			if mode=="underground":
				var texture: Texture2D = textures.get("metro")
				if texture != null:
					var width := 3+perspective*26
					world.draw_texture_rect_region(texture,Rect2(x-width,y-height,width*2,height),Rect2(590,0,90,texture.get_height()),Color(.6,.64,.67,smoothstep(.02,.06,perspective)))
			else:
				var texture: Texture2D = textures.get("road_lamp")
				if texture != null:
					var width := height*texture.get_width()/texture.get_height()
					world.draw_set_transform(Vector2(x,y),0,Vector2(side,1))
					world.draw_texture_rect(texture,Rect2(-width*.66,-height*.96,width,height),false,Color(.86,.91,.95,smoothstep(.02,.06,perspective)))
					world.draw_set_transform(Vector2.ZERO)
	if mode in ["vehicle","taxi"]:
		for i in range(16):
			var d := fposmod(float(i)/16+motion_distance*.35,1)
			var scale_at := d*d
			var y := center.y + scale_at*size.y*.52
			for side: float in [-1.0,1.0]:
				var x := center.x+side*(8+scale_at*135)
				world.draw_colored_polygon(PackedVector2Array([Vector2(x-1,y),Vector2(x+1,y),Vector2(x+2+scale_at*3,y+4+scale_at*18),Vector2(x-2-scale_at*3,y+4+scale_at*18)]),Color(.82,.88,.9,.42))

func _draw_foreground() -> void:
	if reduced: return
	if mode in ["vehicle","taxi"] and phase in [1,2,3]:
		var texture: Texture2D = textures.get("cockpit" if mode=="vehicle" else "taxi_frame")
		if texture != null:
			var lift := (1-smoothstep(1.7,2.4,elapsed))*48
			var retract := smoothstep(9.0,10.6,elapsed)*size.y*.62
			foreground.draw_texture_rect(texture,Rect2(Vector2(0,lift+retract),size),false)
	elif mode=="metro" and phase in [1,2,3]:
		var texture: Texture2D = textures.get("train_frame")
		if texture != null:
			var opening := 1-smoothstep(1.7,2.6,elapsed) if phase<3 else smoothstep(9,10.6,elapsed)
			for side in range(2):
				var shift := (1 if side==1 else -1)*opening*size.x*.48
				foreground.draw_texture_rect_region(texture,Rect2(side*size.x*.5+shift,0,size.x*.5,size.y),Rect2(side*texture.get_width()*.5,0,texture.get_width()*.5,texture.get_height()))
	# A passing structure motivates shot changes; not a flash or a global fade.
	for boundary: float in [1.7,9.0]:
		var local := elapsed-boundary
		if absf(local)<.34:
			var x := lerpf(-size.x,size.x,(local+.34)/.68)
			foreground.draw_rect(Rect2(x,0,size.x*.8,size.y),Color("080f16"))
			foreground.draw_rect(Rect2(x+size.x*.77,0,size.x*.025,size.y),Color("253b48"))
