extends Control
signal passage_finished
signal cue_requested(id: String)
const PASSAGE := preload("res://ui/shaders/exploration_passage.gdshader")
var image: TextureRect
var material_fx: ShaderMaterial
var current: Dictionary = {}
var incoming: Dictionary = {}
var progress := 1.0
var moving := false
var duration := 1.55
var elapsed := 0.0
var direction := Vector2(0,-1)
var doorway := false
var reduced := false
var primary := Color("20d5eb")
var _ambient := 0.0
var _cue_index := 0

func _ready() -> void:
	mouse_filter=MOUSE_FILTER_IGNORE
	clip_contents=true
	image=TextureRect.new()
	image.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	image.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode=TextureRect.STRETCH_SCALE
	image.mouse_filter=MOUSE_FILTER_IGNORE
	material_fx=ShaderMaterial.new()
	material_fx.shader=PASSAGE
	image.material=material_fx
	add_child(image)
	resized.connect(_sync_regions)
	if not current.is_empty(): show_scene(current)

func _region(texture: Texture2D, focus: Array) -> Vector4:
	if texture==null or size.y<=0: return Vector4(0,0,1,1)
	var tex_size := texture.get_size()
	var scale_cover := maxf(size.x/tex_size.x,size.y/tex_size.y)
	var crop := size/(tex_size*scale_cover)
	var center := Vector2(float(focus[0]),float(focus[1]))
	var origin := (center-crop*.5).clamp(Vector2.ZERO,Vector2.ONE-crop)
	return Vector4(origin.x,origin.y,crop.x,crop.y)

func _texture(row: Dictionary) -> Texture2D:
	var path := str(row.get("image",""))
	return load(path) as Texture2D if ResourceLoader.exists(path) else null

func show_scene(row: Dictionary) -> void:
	current=row.duplicate(true)
	incoming=current.duplicate(true)
	moving=false
	progress=1.0
	if not is_instance_valid(image): return
	image.texture=_texture(current)
	material_fx.set_shader_parameter("destination",image.texture)
	material_fx.set_shader_parameter("progress",1.0)
	_sync_regions()
	queue_redraw()

func present_passage(row: Dictionary, exit: Dictionary, theme: Dictionary) -> void:
	if moving: return
	incoming=row.duplicate(true)
	moving=true
	elapsed=0
	progress=0
	_cue_index=0
	direction=Vector2(-1,0) if exit.get("direction","")=="left" else (Vector2(1,0) if exit.get("direction","")=="right" else Vector2(0,1) if exit.get("direction","")=="back" else Vector2(0,-1))
	doorway=str(exit.get("kind",""))=="door"
	reduced=bool(theme.get("reduced_motion",false))
	duration=.18 if reduced else (1.7 if doorway else 1.55)
	primary=theme.get("primary",primary)
	material_fx.set_shader_parameter("destination",_texture(incoming))
	material_fx.set_shader_parameter("direction",direction)
	material_fx.set_shader_parameter("doorway",doorway)
	material_fx.set_shader_parameter("motion_strength",0.0 if reduced else 1.0)
	_sync_regions()

func _sync_regions() -> void:
	if not is_instance_valid(image): return
	material_fx.set_shader_parameter("source_region",_region(image.texture,current.get("image_focus",[.5,.67])))
	material_fx.set_shader_parameter("target_region",_region(_texture(incoming),incoming.get("image_focus",[.5,.67])))

func finish_immediately() -> void:
	if not moving: return
	show_scene(incoming)
	passage_finished.emit()

func _process(delta: float) -> void:
	_ambient+=delta
	if moving:
		elapsed+=delta
		progress=clampf(elapsed/duration,0,1)
		if not reduced:
			var cues := [.18] if doorway else [.14,.43,.73]
			while _cue_index<cues.size() and progress>=float(cues[_cue_index]):
				cue_requested.emit("exploration_door" if doorway else "exploration_step")
				_cue_index+=1
		material_fx.set_shader_parameter("progress",progress)
		if progress>=1:
			show_scene(incoming)
			passage_finished.emit()
	queue_redraw()

func _draw() -> void:
	if moving and not reduced:
		var opening := smoothstep(.36,.88,progress)
		if doorway and opening>0 and opening<1:
			var width := size.x*(1-opening)*.5
			for x: float in [0.0,size.x-width]:
				draw_rect(Rect2(x,0,width,size.y),Color("080e13"))
				var edge := x+width if x==0 else x
				draw_line(Vector2(edge,0),Vector2(edge,size.y),Color("8a9a9f"),2,true)
				for notch in range(6):
					var y := size.y*(.15+float(notch)*.12)
					draw_line(Vector2(edge-6,y),Vector2(edge+6,y),Color(primary,.45),1,true)
		# Foreground edge occluders drift faster than the background during passage.
		var strength := sin(progress*PI)
		for side: float in [-1,1]:
			var width := 12+strength*26
			var x := 0.0 if side<0 else size.x-width
			draw_rect(Rect2(x,0,width,size.y),Color(.015,.035,.045,strength*.58))
		var travel_y := size.y*(.84-progress*.48)
		for side: float in [-1,1]:
			draw_line(Vector2(size.x*.5+side*22,travel_y),Vector2(size.x*.5+side*42,travel_y+18),Color(primary,strength*.6),1.4,true)
	# Vignette frames the ground plane without dimming the central scene.
	for edge in range(12):
		draw_rect(Rect2(0,size.y-12+edge,size.x,1),Color(0,0,0,float(edge)*.018))
