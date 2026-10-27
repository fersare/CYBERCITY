extends Control

signal target_requested(id: String)
signal impact_requested(kind: String)
signal pointer_requested(event: InputEvent)

var simulator: CombatSimulator
var identities: Dictionary = {}
var art := CombatArtLibrary.new()
var background: Texture2D
var palette: Dictionary = {}
var primary := Color("20d5eb")
var enemy_color := Color("f84b69")
var elapsed := 0.0
var intro := 0.0
var reduced := false
var hit_stop := 0.0
var _cursor := 0
var _effects: Array[Dictionary] = []
var _hit: Dictionary = {}
var _fallen: Dictionary = {}
var _poses: Dictionary = {}
var _positions: Dictionary = {}
var _font: Font
var _shake := 0.0
var _camera_offset := Vector2.ZERO
var weather := "clear"

func setup(sim: CombatSimulator, cast: Dictionary, location_id: String, theme: Dictionary, weather_id := "clear") -> void:
	simulator = sim
	identities = cast
	palette = theme
	weather = weather_id
	primary = palette.get("primary",primary)
	reduced = bool(palette.get("reduced_motion",false))
	background = art.texture(str(Dictionary(art.assets.get("arena_"+location_id,{})).get("file","")))
	_font = NexusTheme.font_mono()
	mouse_filter = MOUSE_FILTER_STOP
	clip_contents = true
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	gui_input.connect(_input_scene)
	_positions = {"player":Vector2(204,614),"squad_0":Vector2(86,472),"squad_1":Vector2(194,390),"hostile_0":Vector2(454,420),"hostile_1":Vector2(558,545)}

func _process(delta: float) -> void:
	if simulator == null: return
	intro = minf(intro+delta,1.4)
	if not simulator.paused:
		elapsed += delta
		hit_stop = maxf(0,hit_stop-delta)
		_shake = maxf(0,_shake-delta)
		_consume_events()
		_effects = _effects.filter(func(e: Dictionary) -> bool: return elapsed-float(e.time)<float(e.duration))
	queue_redraw()

func _consume_events() -> void:
	while _cursor < simulator.event_log.size():
		var event: Dictionary = simulator.event_log[_cursor]
		_cursor += 1
		var type := str(event.get("event",event.get("name","")))
		var actor_id := str(event.get("actor_id",""))
		match type:
			"hit_confirmed", "blocked_hit", "guard_broken":
				var target := str(event.get("target_id",""))
				_hit[target] = elapsed
				_effects.append({"type":"impact","id":target,"source":actor_id,"time":elapsed,"duration":.65,"damage":int(event.get("damage",0)),"blocked":type=="blocked_hit"})
				hit_stop = .035 if not reduced else 0.0
				_shake = .14 if not reduced else 0.0
				impact_requested.emit("block" if type == "blocked_hit" else "hit")
			"attack_active":
				_effects.append({"type":"shot","id":actor_id,"target":str(event.get("target_id","")),"action":str(event.get("action_id","")),"time":elapsed,"duration":.38})
				var family := str(Dictionary(identities.get(actor_id,{})).get("family",""))
				var action_id := str(event.get("action_id",""))
				var special := family in ["neural","drone"] or action_id==CombatTempoProfile.SPECIAL_ID or action_id.begins_with("scene_skill_") or action_id.begins_with("scene_ultimate")
				impact_requested.emit("neural" if special else ("melee" if family in ["unarmed","blade","blunt"] else ("fire" if family=="pistol" else "rifle")))
			"actor_defeated", "actor_downed": _fallen[actor_id] = elapsed
			"actor_revived": _fallen.erase(actor_id)
			"perfect_parry", "dodged", "attack_evaded", "perfect_dodge":
				_effects.append({"type":"shield","id":actor_id,"time":elapsed,"duration":.65,"caption":"DESVÍO PERFECTO" if type == "perfect_parry" else "EVASIÓN"})
				if type=="perfect_parry": impact_requested.emit("block")
			"actor_healed":
				_effects.append({"type":"heal","id":actor_id,"time":elapsed,"duration":1.0,"damage":int(event.get("healing",0))})
				impact_requested.emit("heal")
			"weapon_reloaded": impact_requested.emit("reload")

func _base(id: String) -> Vector2:
	return _positions.get(id,Vector2(400,460))

func _height(id: String) -> float:
	if bool(Dictionary(identities.get(id,{})).get("hover",false)): return 128.0
	if bool(Dictionary(identities.get(id,{})).get("quadruped",false)): return 156.0
	return {"player":330.0,"squad_0":247.0,"squad_1":210.0,"hostile_0":258.0,"hostile_1":279.0}.get(id,250.0)

func _pose(id: String) -> Dictionary:
	var actor := simulator.actor(id)
	var kind := "attack"
	var frame := 0
	var action := simulator.data.action(actor.action_id)
	var tick := float(actor.action_tick)
	var start := maxf(1,float(action.get("startup_ticks",CombatTempoProfile.PLAYER_STARTUP)))
	if _fallen.has(id):
		kind = "defeat"
		frame = mini(2,int((elapsed-float(_fallen[id]))/.38))
	elif _hit.has(id) and elapsed-float(_hit[id])<.42:
		kind = "hit"
		frame = mini(2,int((elapsed-float(_hit[id]))/.14))
	elif actor.state in ["block","parry"]:
		kind = "guard" if actor.team == "player" else "attack"
		frame = 1 if actor.state == "block" else mini(2,int(tick / maxf(1.0, float(action.get("active_ticks",24)) / 3.0)))
	elif actor.state == "dodge":
		kind = "evade" if actor.team == "player" else "attack"
		var total := float(action.get("active_ticks",30)) + float(action.get("recovery_ticks",12))
		frame = mini(2,int(tick / maxf(1.0, total / 3.0)))
	elif str(action.get("kind","")) in ["reload","revive"]:
		kind = "guard" if actor.team=="player" else "attack"
		frame = 2 if actor.state=="recovery" else (1 if tick/start>.25 else 0)
	elif actor.action_id.begins_with("scene_skill") or actor.action_id.begins_with("scene_ultimate") or actor.action_id == CombatTempoProfile.SPECIAL_ID:
		kind = "special" if actor.team == "player" else "attack"
		frame = 2 if actor.state in ["active","recovery"] else (1 if tick/start>.45 else 0)
	elif actor.state == "startup": frame = 0 if tick/start<.2 else (1 if tick/start<.64 else 2)
	elif actor.state == "active": frame = 2
	elif actor.state == "recovery":
		var recovery := maxf(1.0,float(action.get("recovery_ticks",18)))
		frame = 2 if tick-start-float(action.get("active_ticks",8))<recovery*.4 else 1
	return {"id":art.sequence_id(identities[id],kind),"frame":frame,"kind":kind}

func _actor_position(id: String) -> Vector2:
	var p := _base(id)
	var actor := simulator.actor(id)
	var entrance := clampf((intro-(.12 if actor.team=="enemy" else 0.0))/.8,0,1)
	if not reduced: p.x += (-80 if actor.team=="player" else 80)*pow(1-entrance,3)
	if actor.state == "dodge" and not reduced:
		var action := simulator.data.action(actor.action_id)
		var duration := maxf(1.0,float(action.get("active_ticks",30))+float(action.get("recovery_ticks",12)))
		p += Vector2(-63,15)*sin(clampf(float(actor.action_tick)/duration,0,1)*PI)
	if str(identities[id].family) in ["unarmed","blade","blunt"] and actor.state in ["startup","active","recovery"] and not actor.action_id.contains("skill") and not actor.action_id.contains("interference"):
		var target := _base(actor.action_target_id)
		var action := simulator.data.action(actor.action_id)
		var duration := float(action.get("startup_ticks",CombatTempoProfile.PLAYER_STARTUP))+float(action.get("active_ticks",8))+float(action.get("recovery_ticks",CombatTempoProfile.PLAYER_RECOVERY))
		var travel := sin(clampf(float(actor.action_tick)/duration,0,1)*PI)
		if not reduced: p = p.lerp(target+(Vector2(-105,55) if actor.team=="player" else Vector2(110,-35)),travel*.75)
	if not reduced and _hit.has(id):
		var age := elapsed-float(_hit[id])
		if age<.25: p.x += (14 if actor.team=="enemy" else -14)*sin(age/.25*PI)
	return p

func _draw() -> void:
	if simulator == null: return
	var shake_intensity := float(palette.get("screen_shake",0.0))
	var shake := Vector2(sin(elapsed*105),cos(elapsed*94))*_shake*35*shake_intensity
	_camera_offset=shake
	draw_set_transform(shake)
	if background != null:
		var factor := maxf(size.x/background.get_width(),size.y/background.get_height())
		var image_size := background.get_size()*factor
		draw_texture_rect(background,Rect2(Vector2((size.x-image_size.x)*.5,size.y-image_size.y),image_size),false,Color(.7,.8,.86))
	draw_rect(Rect2(Vector2.ZERO,size),Color(.015,.035,.045,.16))
	_draw_weather()
	draw_set_transform(_camera_offset)
	_draw_threats()
	var ids: Array = identities.keys()
	ids.sort_custom(func(a: String,b: String) -> bool: return _base(a).y < _base(b).y)
	for id: String in ids:
		_draw_actor(id)
		_draw_support(id)
	for effect: Dictionary in _effects: _draw_effect(effect)
	draw_set_transform(Vector2.ZERO)
	if intro<1 and not reduced:
		var scan_y := size.y*intro
		draw_line(Vector2(0,scan_y),Vector2(size.x,scan_y),Color(primary,.35),2,true)
		for x in range(0,int(size.x),38): draw_line(Vector2(x,scan_y-4),Vector2(x+14,scan_y-4),Color(primary,.18),1)

func _draw_weather() -> void:
	if weather in ["rain","storm"]:
		for i in range(44):
			var t := 0.0 if reduced else elapsed
			var p := Vector2(fposmod(i*137.4-t*45,size.x),fposmod(i*83.1+t*260,size.y))
			draw_line(p,p+Vector2(-4,16),Color("85a9bd32"),1,true)
		if not reduced:
			for i in range(8):
				var life := fposmod(elapsed+i*.41,1.7)/1.7
				var origin := Vector2(38+i*79,450+(i%3)*70)
				draw_set_transform(origin,0,Vector2(1,.2))
				draw_arc(Vector2.ZERO,5+life*14,0,TAU,16,Color(primary,(1-life)*.13),1,true)
			draw_set_transform(Vector2.ZERO)
	elif weather=="fog":
		for i in range(4):
			var x := 0.0 if reduced else sin(elapsed*.14+i)*50
			draw_rect(Rect2(x-70,130+i*95,size.x+140,66),Color(.33,.48,.57,.075))
	elif weather=="blackout":
		draw_rect(Rect2(Vector2.ZERO,size),Color(0,0,0,.23))

func _draw_support(id: String) -> void:
	if str(identities[id].entity)!="crew_yuna_tess": return
	var actor := simulator.actor(id)
	if not actor.is_operational(): return
	var active := actor.state in ["startup","active","recovery"]
	var repair := actor.action_id.contains("skill") or actor.action_id.contains("ultimate")
	var index := 0
	if active:
		var action := simulator.data.action(actor.action_id)
		index = 0 if actor.action_tick < int(action.get("startup_ticks",CombatTempoProfile.PLAYER_STARTUP))*.5 else (2 if actor.state in ["active","recovery"] else 1)
	var f := art.frame("support_yuna_tess_repair" if repair else "support_yuna_tess_attack",index)
	if f.is_empty(): return
	var p := _actor_position(id)+Vector2(74,-_height(id)*.8)
	if active and not reduced and not repair:
		var target := _actor_position(actor.action_target_id)-Vector2(0,130)
		var action := simulator.data.action(actor.action_id)
		var duration := maxf(1.0,float(action.get("startup_ticks",18))+float(action.get("active_ticks",8))+float(action.get("recovery_ticks",18)))
		p = p.lerp(target,sin(clampf(float(actor.action_tick)/duration,0,1)*PI)*.58)
	var b: Rect2 = f.bounds
	var factor := 80/maxf(b.size.x,b.size.y)
	draw_texture_rect_region(f.texture,Rect2(p-b.get_center()*factor,Rect2(f.region).size*factor),f.region,Color.WHITE,false)

func _draw_actor(id: String) -> void:
	var p := _actor_position(id)
	var body_position := p-Vector2(0,30+(0 if reduced else sin(elapsed*2.5)*3)) if bool(identities[id].get("hover",false)) and not _fallen.has(id) else p
	var pose := _pose(id)
	var actor := simulator.actor(id)
	var color := primary if actor.team=="player" else enemy_color
	var alive := actor.is_operational()
	if alive:
		draw_set_transform(p+_camera_offset,0,Vector2(1,.23))
		draw_circle(Vector2.ZERO,40 if id=="player" else 29,Color(0,0,0,.42))
		if id == simulator.controlled_actor_id: draw_arc(Vector2.ZERO,45,0,TAU,40,Color(primary,.7),2,true)
		draw_set_transform(_camera_offset)
	var current: Dictionary = _poses.get(id,{})
	if current.get("id","") != pose.id or current.get("frame",-1) != pose.frame:
		_poses[id] = {"id":pose.id,"frame":pose.frame,"time":elapsed}
		current = _poses[id]
	# Original key poses stay opaque. Crossfading whole bodies creates ghost limbs.
	var settle := 0.0 if reduced else sin(clampf((elapsed-float(current.time))/.16,0,1)*PI)*2
	_draw_pose(str(pose.id),int(pose.frame),body_position+Vector2(0,-settle),_height(id),1.0)
	if alive and actor.team=="enemy":
		var head := p-Vector2(0,_height(id)+13)
		draw_rect(Rect2(head-Vector2(36,0),Vector2(72,3)),Color("18252e"))
		draw_rect(Rect2(head-Vector2(36,0),Vector2(72*float(actor.hp)/actor.max_hp,3)),color)
		if _selected_target()==id:
			var center := p-Vector2(0,_height(id)*.6)
			for s in [-1,1]:
				draw_polyline(PackedVector2Array([center+Vector2(s*46,-33),center+Vector2(s*60,-33),center+Vector2(s*60,-19)]),primary,2,true)
				draw_polyline(PackedVector2Array([center+Vector2(s*46,33),center+Vector2(s*60,33),center+Vector2(s*60,19)]),primary,2,true)
			_draw_text("OBJETIVO",head+Vector2(-37,-8),11,primary)

func _draw_pose(id: String, frame_index: int, foot: Vector2, height: float, alpha: float) -> void:
	var f := art.frame(id,frame_index)
	var first := art.frame(id,0)
	if f.is_empty() or first.is_empty(): return
	var baseline: Rect2 = first.bounds
	var b: Rect2 = f.bounds
	var scale_factor := height/maxf(baseline.size.y,1)
	var region: Rect2 = f.region
	var pivot := Vector2(b.position.x+b.size.x*.5,b.end.y)
	var rect := Rect2(foot-pivot*scale_factor,region.size*scale_factor)
	draw_texture_rect_region(f.texture,rect,region,Color(1,1,1,alpha),false)

func _selected_target() -> String:
	var player := simulator.actor(simulator.controlled_actor_id)
	return player.selected_target_id if player != null else ""

func _draw_threats() -> void:
	for id: String in identities:
		var actor := simulator.actor(id)
		if simulator.resolved or actor.team != "enemy" or actor.state != "startup": continue
		var action := simulator.data.action(actor.action_id)
		var progress := clampf(float(actor.action_tick)/maxf(1,float(action.get("startup_ticks",1))),0,1)
		var origin := _actor_position(id)
		var target := _actor_position(actor.action_target_id)
		var width := 23.0 + 22.0*progress
		var normal := (target-origin).normalized().orthogonal()*width
		var fill := Color("e6ab4c") if not Array(action.get("tags",[])).has("unblockable") else enemy_color
		var path := PackedVector2Array([origin-normal*.4,origin+normal*.4,target+normal,target-normal])
		draw_colored_polygon(path,Color(fill,.04+progress*.12))
		path.append(path[0])
		draw_polyline(path,Color(fill,.25+progress*.4),1,true)
		var moving := origin.lerp(target,progress)
		draw_line(moving-normal,moving+normal,Color(fill,.75),2,true)
		var timer := float(int(action.get("startup_ticks",1))-actor.action_tick)/simulator.data.tick_rate
		var label := origin-Vector2(80,_height(id)+47)
		draw_rect(Rect2(label-Vector2(6,17),Vector2(180,24)),Color("03090df0"))
		_draw_text(("NO BLOQUEABLE " if Array(action.get("tags",[])).has("unblockable") else "IMPACTO ")+"%.1f s" % timer,label,13,fill)

func _draw_effect(effect: Dictionary) -> void:
	var age := elapsed-float(effect.time)
	var progress := age/float(effect.duration)
	var id := str(effect.id)
	var p := _actor_position(id)
	match str(effect.type):
		"shot":
			var actor := simulator.actor(id)
			var target_id := str(effect.get("target",actor.action_target_id))
			var origin := p+Vector2(58,-_height(id)*.56) if actor.team=="player" else p+Vector2(-39,-_height(id)*.55)
			var target := _actor_position(target_id)-Vector2(0,_height(target_id)*.55)
			var action_id := str(effect.get("action",actor.action_id))
			var special := str(identities[id].family)=="neural" or action_id==CombatTempoProfile.SPECIAL_ID or action_id.begins_with("scene_skill_") or action_id.begins_with("scene_ultimate")
			var melee := str(identities[id].family) in ["blade","blunt","unarmed"]
			if age<.13 and not melee:
				var start := origin.lerp(target,clampf(age/.13,0,1))
				draw_line(start,origin.lerp(target,minf(1,age/.13+.18)),Color(primary if special else Color("f7dba3"),1-progress),2,true)
			if not melee and float(palette.get("flash_intensity",.5))>0:
				var muzzle := "vfx_muzzle_pistol" if str(identities[id].family)=="pistol" else "vfx_muzzle_rifle"
				_vfx("vfx_neural_interference" if special else muzzle,origin,age/.35,95,float(palette.get("flash_intensity",.5)))
			if melee and age<.23:
				draw_arc(target,50,-PI*.85,-PI*.15,30,Color(primary,1-progress),4,true)
			if special:
				var spin := 0.0 if reduced else age*3
				for i in range(3): draw_arc(origin,30+i*12,-PI+spin,spin,24,Color(primary,(1-progress)*.6),1,true)
		"impact":
			p -= Vector2(0,_height(id)*.56)
			_vfx("vfx_shield_contact" if effect.blocked else "vfx_impact_armor",p,progress,100,1-progress)
			_draw_text(str(effect.damage),p+Vector2(20,-40-age*30),22,Color("f4c16b") if effect.blocked else Color("f6efdd"))
		"shield":
			p -= Vector2(0,_height(id)*.45)
			_vfx("vfx_shield_contact",p,progress,130,1-progress)
			_draw_text(str(effect.caption),p+Vector2(-70,-35),13,primary)
		"heal":
			_vfx("vfx_medical_mist",p-Vector2(0,_height(id)*.35),progress,180,1-progress)
			_draw_text("+%d" % int(effect.damage),p-Vector2(0,_height(id)+24),18,Color("70e6ab"))

func _vfx(id: String, origin: Vector2, progress: float, span: float, opacity: float) -> void:
	var f := art.frame(id,mini(2,int(progress*3)))
	if f.is_empty(): return
	var bounds: Rect2 = f.bounds
	var factor := span/maxf(bounds.size.x,bounds.size.y)
	var rect := Rect2(origin-bounds.get_center()*factor,Rect2(f.region).size*factor)
	draw_texture_rect_region(f.texture,rect,f.region,Color(1,1,1,opacity),false)

func _draw_text(text: String, point: Vector2, pixels: int, color: Color) -> void:
	draw_string(_font,point,text,HORIZONTAL_ALIGNMENT_LEFT,-1,pixels,color)

func _input_scene(event: InputEvent) -> void:
	if event is InputEventMouseButton or event is InputEventMouseMotion:
		var translated := event.duplicate() as InputEvent
		translated.position = get_global_transform_with_canvas() * event.position
		pointer_requested.emit(translated)
		accept_event()

func select_target_at(point: Vector2) -> bool:
	if simulator.paused or simulator.resolved: return false
	for id: String in identities:
		if simulator.actor(id).team=="enemy" and simulator.actor(id).is_operational():
			var p := _actor_position(id)
			if Rect2(p-Vector2(70,_height(id)),Vector2(140,_height(id))).has_point(point):
				target_requested.emit(id)
				return true
	return false
