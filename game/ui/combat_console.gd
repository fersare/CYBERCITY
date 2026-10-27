extends Control

signal action_requested(id: String)
signal sound_requested(id: String)

const HUD := preload("res://ui/journey_presentation.gd")
const Stage := preload("res://ui/combat_stage.gd")
var simulator: CombatSimulator
var presentation: Dictionary = {}
var palette: Dictionary = {}
var canvas: Control
var stage: Control
var controls: Dictionary = {}
var labels: Dictionary = {}
var primary := Color("20d5eb")
var ink := Color("dce5e8")
var muted := Color("889ca6")
var warning := Color("f14b6e")
var fonts: Dictionary
var intro_elapsed := 0.0
var resolved_elapsed := 0.0
var result: Dictionary = {}
var commit_requested := false
var error := ""
var message := "Selecciona un objetivo. Anticipa el impacto antes de defenderte."
var paused_panel: Control
var result_panel: Control
var retreat_panel: Control
var _hud_elapsed := 0.0
var _event_cursor := 0
var _touch_origin := Vector2.ZERO
var _touch_index := -1
var _touch_button := ""
var gestures := CombatGestureInput.new()
var _guard_actor := ""
var _gesture_feedback := ""
var _gesture_feedback_left := 0.0

func _active_modal() -> Control:
	return result_panel if is_instance_valid(result_panel) else (retreat_panel if is_instance_valid(retreat_panel) else (paused_panel if simulator.paused else null))

func _control_at(point: Vector2) -> String:
	var modal := _active_modal()
	var keys: Array = controls.keys()
	keys.reverse()
	for id: String in keys:
		var button: Button = controls[id]
		if not is_instance_valid(button) or button.disabled or not button.is_visible_in_tree(): continue
		if modal!=null and not modal.is_ancestor_of(button): continue
		if button.get_global_rect().has_point(point): return id
	return ""

func _arena_point(point: Vector2) -> Vector2:
	return stage.get_global_transform_with_canvas().affine_inverse() * point

func _can_gesture() -> bool:
	return input_ready() and not simulator.paused and not simulator.resolved and _active_modal() == null

func handle_touch(event: InputEvent) -> bool:
	if event is InputEventScreenDrag:
		if event.index == _touch_index: gestures.move(event.index, _arena_point(event.position))
		return true
	if not event is InputEventScreenTouch: return false
	if event.pressed:
		if _touch_index >= 0: return true
		_touch_origin = event.position
		_touch_index = event.index
		_touch_button = _control_at(event.position)
		if _touch_button.is_empty() and _can_gesture() and stage.get_global_rect().has_point(event.position):
			gestures.begin(event.index, _arena_point(event.position))
		return true
	if event.index != _touch_index: return true
	gestures.end(event.index, _arena_point(event.position), event.canceled or not stage.get_global_rect().has_point(event.position))
	if not event.canceled and not _touch_button.is_empty() and event.position.distance_to(_touch_origin) <= 14 * canvas.scale.x and _control_at(event.position) == _touch_button:
		controls[_touch_button].pressed.emit()
	_touch_index = -1
	_touch_button = ""
	return true

func handle_pointer(event: InputEvent) -> bool:
	if event is InputEventScreenTouch or event is InputEventScreenDrag: return handle_touch(event)
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		# Godot can synthesize mouse events from touch; that pointer is handled above.
		if event.device == InputEvent.DEVICE_ID_EMULATION: return true
		if event.pressed:
			if _touch_index >= 0 or not _can_gesture() or not stage.get_global_rect().has_point(event.position): return false
			return gestures.begin(-2, _arena_point(event.position))
		if gestures.pointer_id == -2:
			gestures.end(-2, _arena_point(event.position), not stage.get_global_rect().has_point(event.position))
			return true
	if event is InputEventMouseMotion and gestures.pointer_id == -2:
		gestures.move(-2, _arena_point(event.position))
		return true
	return false

func _cancel_gesture() -> void:
	gestures.cancel()
	if not _guard_actor.is_empty(): simulator.release_guard(_guard_actor)
	_guard_actor = ""
	_touch_index = -1
	_touch_button = ""

func _gesture_action(id: String) -> void:
	if id == "guard_end":
		if not _guard_actor.is_empty(): simulator.release_guard(_guard_actor)
		_guard_actor = ""
		return
	if not _can_gesture(): return
	_gesture_feedback = "guard" if id == "guard_start" else id
	_gesture_feedback_left = .22
	if id == "guard_start":
		_guard_actor = simulator.controlled_actor_id
		simulator.submit_command(_guard_actor, "block_start", simulator.actor(_guard_actor).selected_target_id)
	else: _act(id)
	canvas.queue_redraw()

func setup(sim: CombatSimulator, data: Dictionary, theme_palette: Dictionary) -> void:
	simulator = sim
	presentation = data
	palette = theme_palette
	primary = palette.get("primary",primary)
	fonts = HUD.fonts()

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	canvas = Control.new()
	canvas.size = Vector2(720,1280)
	canvas.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(canvas)
	canvas.draw.connect(_draw_hud)
	stage = Stage.new()
	stage.position = Vector2(24,174)
	stage.size = Vector2(672,670)
	stage.setup(simulator,presentation.identities,str(presentation.context.location_id),palette,str(presentation.get("weather","clear")))
	stage.target_requested.connect(_select_target)
	stage.pointer_requested.connect(func(event: InputEvent) -> void: handle_pointer(event))
	stage.impact_requested.connect(func(id: String) -> void: sound_requested.emit(id))
	canvas.add_child(stage)
	gestures.action_requested.connect(_gesture_action)
	gestures.tap_requested.connect(func(point: Vector2) -> void:
		if _can_gesture(): stage.select_target_at(point)
	)
	_build()
	resized.connect(_resize)
	_resize()
	_refresh()

func _resize() -> void:
	var factor := minf(size.x/720,size.y/1280)
	canvas.scale = Vector2.ONE*factor
	canvas.position = (size-Vector2(720,1280)*factor)*.5

func simulation_ready() -> bool:
	return input_ready() and stage.hit_stop <= 0.0

func input_ready() -> bool:
	return intro_elapsed >= (.18 if bool(palette.get("reduced_motion",false)) else 1.4)

func _process(delta: float) -> void:
	if simulator == null: return
	if not _can_gesture() or (not _guard_actor.is_empty() and _guard_actor != simulator.controlled_actor_id):
		if gestures.pointer_id != -1 or not _guard_actor.is_empty(): _cancel_gesture()
	else: gestures.advance(delta)
	_gesture_feedback_left = maxf(0.0, _gesture_feedback_left - delta)
	if not simulator.paused: intro_elapsed += delta
	_hud_elapsed += delta
	if _hud_elapsed >= .08:
		_hud_elapsed = 0
		_refresh()
		canvas.queue_redraw()
	while _event_cursor < simulator.event_log.size():
		var event: Dictionary = simulator.event_log[_event_cursor]
		_event_cursor += 1
		if str(event.get("event","")) == "action_rejected" and str(event.get("actor_id","")) == simulator.controlled_actor_id:
			message = _error_text(str(event.get("reason","")))
	if simulator.resolved:
		resolved_elapsed += delta
		if resolved_elapsed >= (.2 if bool(palette.get("reduced_motion",false)) else 1.35) and not commit_requested:
			commit_requested = true
			action_requested.emit("commit")
			_show_result()
	if paused_panel != null: paused_panel.visible = simulator.paused and not simulator.resolved

func set_result(value: Dictionary) -> void:
	result = value.duplicate(true)
	error = "" if result.get("ok",false) else "No se guardó el resultado. Puedes reintentar: no se repetirá el combate ni la recompensa."
	_show_result()

func _label(id: String, text: String, rect: Rect2, pixels: int, color: Color, parent: Control = null) -> Label:
	var label := Label.new()
	label.text = text
	label.position = rect.position
	label.size = rect.size
	label.add_theme_font_override("font",fonts.display if pixels>=23 else fonts.mono)
	label.add_theme_font_size_override("font_size",pixels)
	label.add_theme_color_override("font_color",color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.clip_text = true
	label.mouse_filter = MOUSE_FILTER_IGNORE
	(parent if parent != null else canvas).add_child(label)
	if not id.is_empty(): labels[id] = label
	return label

func _button(id: String, text: String, rect: Rect2, parent: Control = null) -> Button:
	var button := Button.new()
	button.position = rect.position
	button.size = rect.size
	button.text = text
	button.name = "Combat_"+id
	HUD.button_style(button,warning if id == "retreat" else primary,false,fonts.display,17)
	if id in ["skill","ultimate","reload","revive"]:
		button.draw.connect(func() -> void:
			var actor := simulator.actor(simulator.controlled_actor_id)
			var identity: Dictionary=presentation.identities[actor.actor_id]
			var action_id := str(identity.get(id+"_id",CombatTempoProfile.SPECIAL_ID if id=="skill" else ("scene_ultimate" if id=="ultimate" else ("scene_reload" if id=="reload" else "training_revive"))))
			var duration := maxf(1,float(simulator.data.action(action_id).get("cooldown_ticks",0)))
			var remaining := float(actor.cooldowns.get(action_id,0))
			if remaining>0:
				button.draw_rect(Rect2(13,button.size.y-4,button.size.x-26,2),Color("24363e"))
				button.draw_rect(Rect2(13,button.size.y-4,(button.size.x-26)*clampf(1-remaining/duration,0,1),2),Color(primary,.55))
		)
	button.pressed.connect(_act.bind(id))
	(parent if parent != null else canvas).add_child(button)
	controls[id] = button
	return button

func _build() -> void:
	_label("title","COMBATE",Rect2(34,18,270,38),32,ink)
	_label("objective",str(presentation.get("location_label","Encuentro")),Rect2(332,25,350,30),15,primary)
	_label("agent","",Rect2(40,69,295,31),22,primary)
	_label("player_hp","",Rect2(40,105,285,25),16,ink)
	_label("enemy","",Rect2(379,69,291,31),17,warning)
	_label("enemy_hp","",Rect2(379,105,283,25),16,ink)
	_label("intro","Identificando amenazas",Rect2(207,782,322,36),17,primary)
	var allies: Array[String] = []
	for id: String in presentation.identities:
		if simulator.actor(id).team == "player": allies.append(id)
	for i in range(allies.size()):
		var id := allies[i]
		var button := _button("actor:"+id,"",Rect2(24+i*228,860,216,68))
		button.draw.connect(func() -> void:
			if simulator.controlled_actor_id==id:
				button.draw_line(Vector2(70,button.size.y-5),Vector2(button.size.x-12,button.size.y-5),primary,2,true)
		)
		var portrait_path := str(presentation.identities[id].get("portrait",""))
		if ResourceLoader.exists(portrait_path):
			var image := TextureRect.new()
			image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			var texture: Texture2D = load(portrait_path)
			if str(presentation.identities[id].kind)=="protagonist":
				var head := AtlasTexture.new()
				head.atlas = texture
				head.region = Rect2(texture.get_width()*.31,0,texture.get_width()*.43,texture.get_height()*.24)
				image.texture = head
			else: image.texture = texture
			image.position = Vector2(7,6)
			image.size = Vector2(56,56)
			image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
			image.mouse_filter = MOUSE_FILTER_IGNORE
			button.add_child(image)
		button.clip_contents = true
		_label("cast:"+id,"",Rect2(71,8,138,53),15,ink,button)
	_label("resources","",Rect2(34,937,652,28),15,muted)
	var hints := [["attack", "↑", "ATACAR"], ["dodge", "↓", "ESQUIVAR"], ["guard", "●", "MANTENER"], ["parry", "←", "DESVIAR"]]
	for i in range(hints.size()):
		_label("gesture:" + hints[i][0], hints[i][1] + "  " + hints[i][2], Rect2(36+i*166,988,156,36), 14, muted)
	_label("gesture_help", "Desliza sobre la escena · Mantén para cubrirte · Toca al enemigo para elegirlo", Rect2(36,1024,648,30), 12, muted)
	var choices := [["skill","HABILIDAD"],["ultimate","DEFINITIVA"],["reload","RECARGAR"],["revive","REANIMAR"]]
	for i in range(choices.size()):
		_button(choices[i][0],choices[i][1],Rect2(24+i*171,1066,159,66))
	_label("message",message,Rect2(36,1146,648,45),13,muted)
	_button("range","DISTANCIA",Rect2(24,1205,215,50))
	_button("pause","PAUSA",Rect2(253,1205,215,50))
	_button("retreat","RETIRARSE",Rect2(482,1205,214,50))
	paused_panel = _modal("PAUSA", "El combate está detenido. Ninguna amenaza avanzará mientras estás aquí.")
	_button("resume","CONTINUAR",Rect2(52,227,300,56),paused_panel)
	_button("confirm_retreat","RETIRARSE",Rect2(366,227,222,56),paused_panel)
	paused_panel.visible = false

func _modal(title: String, text: String) -> Control:
	var blocker := Control.new()
	blocker.position = Vector2(40,410)
	blocker.size = Vector2(640,320)
	blocker.mouse_filter = MOUSE_FILTER_STOP
	blocker.draw.connect(func() -> void: HUD.plate(blocker,Rect2(Vector2.ZERO,blocker.size),primary,true,Color("02090d")))
	canvas.add_child(blocker)
	_label("",title,Rect2(26,22,588,54),30,primary,blocker)
	_label("",text,Rect2(26,91,588,108),18,ink,blocker)
	return blocker

func _draw_hud() -> void:
	canvas.draw_rect(Rect2(0,0,720,1280),Color("02070b"))
	HUD.plate(canvas,Rect2(12,12,696,1256),primary)
	HUD.plate(canvas,Rect2(24,61,322,98),primary)
	HUD.plate(canvas,Rect2(364,61,332,98),warning)
	HUD.plate(canvas,Rect2(21,171,678,676),primary)
	HUD.plate(canvas,Rect2(24,966,672,226),primary)
	var player := simulator.actor(simulator.controlled_actor_id)
	if player == null: return
	_bar(Rect2(40,139,288,4),float(player.hp)/player.max_hp,primary)
	var enemy := simulator.actor(player.selected_target_id)
	if enemy != null: _bar(Rect2(379,139,300,4),float(enemy.hp)/enemy.max_hp,warning)
	_bar(Rect2(38,961,300,2),player.stamina/player.max_stamina,primary)
	_bar(Rect2(380,961,300,2),player.focus/100,Color("bb80dc"))
	var hint_ids := ["attack", "dodge", "guard", "parry"]
	for i in range(hint_ids.size()):
		var id: String = hint_ids[i]
		var selected := (_gesture_feedback_left > 0.0 and _gesture_feedback == id) or (id == "guard" and not _guard_actor.is_empty() and player.state == "block")
		if selected:
			canvas.draw_line(Vector2(36+i*166,1020),Vector2(186+i*166,1020),primary,2,true)
			canvas.draw_circle(Vector2(33+i*166,1004),2,primary)
	if gestures.hold_progress() > 0.0:
		_bar(Rect2(368,1020,148,2),gestures.hold_progress(),primary)
	for i in range(13):
		var x := 280+i*5
		canvas.draw_line(Vector2(x,52),Vector2(x+3,56),Color(primary,.65),1,true)

func _bar(rect: Rect2, fraction: float, color: Color) -> void:
	canvas.draw_rect(rect,Color("24363e"))
	canvas.draw_rect(Rect2(rect.position,Vector2(rect.size.x*clampf(fraction,0,1),rect.size.y)),color)

func _refresh() -> void:
	if is_instance_valid(paused_panel): paused_panel.visible=simulator.paused and not simulator.resolved and not is_instance_valid(retreat_panel)
	var actor := simulator.actor(simulator.controlled_actor_id)
	if actor == null: return
	if not actor.is_operational() and not simulator.resolved:
		for id: String in presentation.identities:
			if simulator.actor(id).team=="player" and simulator.actor(id).is_operational():
				simulator.controlled_actor_id = id
				actor = simulator.actor(id)
				break
	var target := simulator.actor(actor.selected_target_id)
	if target == null or not target.is_operational():
		for id: String in presentation.identities:
			if simulator.actor(id).team=="enemy" and simulator.actor(id).is_operational():
				actor.selected_target_id = id
				target = simulator.actor(id)
				break
	labels.agent.text = str(presentation.identities[actor.actor_id].name)
	labels.player_hp.text = "SALUD %d/%d   BLINDAJE %d" % [actor.hp,actor.max_hp,int(actor.armor)]
	labels.enemy.text = str(presentation.identities.get(actor.selected_target_id,{}).get("name","Sin amenazas"))
	labels.enemy_hp.text = "SALUD %d/%d   BLINDAJE %d" % [target.hp,target.max_hp,int(target.armor)] if target != null else ""
	var identity: Dictionary = presentation.identities[actor.actor_id]
	var weapon_status := "MUNICIÓN %d · RESERVA %d" % [actor.ammo_remaining,actor.ammo_reserve] if actor.ammo_remaining>=0 else ("CUERPO A CUERPO" if str(identity.family) in ["unarmed","blade","blunt"] else ("DRON DE APOYO" if str(identity.family)=="drone" else "ARMA DE APOYO"))
	labels.resources.text = "ENERGÍA %d/%d   CARGA %d%%   %s" % [int(actor.stamina),int(actor.max_stamina),int(actor.focus),weapon_status]
	labels.message.text = message
	labels.intro.visible = not input_ready()
	controls.range.text = str({"close":"CERCA","mid":"MEDIA","far":"LEJOS"}.get(actor.range_id,"MEDIA"))+"  ⇆"
	labels["gesture:attack"].text = "↑  CONTRAATACAR" if actor.counter_window_ticks>0 else "↑  ATACAR"
	labels["gesture:guard"].text = "●  CUBIERTO" if actor.state=="block" else "●  MANTENER"
	for id: String in ["skill","ultimate"]:
		var action_id := str(identity.get(id+"_id",CombatTempoProfile.SPECIAL_ID if id=="skill" else "scene_ultimate"))
		var ticks := int(actor.cooldowns.get(action_id,0))
		controls[id].text = ("HABILIDAD" if id=="skill" else "DEFINITIVA")+("\n%.1f s" % (float(ticks)/60) if ticks>0 else "\n"+str(identity.get(id,"")))
	for id: String in controls:
		if not is_instance_valid(controls[id]): continue
		if id in ["resume","cancel_retreat","confirm_retreat","retry","leave"]: continue
		var disable := simulator.resolved or is_instance_valid(retreat_panel) or (simulator.paused and id!="pause") or (not input_ready() and id not in ["pause","retreat"])
		if id=="reload": disable = disable or actor.ammo_remaining<0 or actor.ammo_reserve<=0 or actor.ammo_remaining>=actor.magazine_capacity
		if id=="ultimate": disable = disable or actor.focus<100
		if id=="revive": disable = disable or _downed_ally().is_empty()
		if id.begins_with("actor:"):
			var ally := simulator.actor(id.trim_prefix("actor:"))
			disable = disable or not ally.is_operational()
			labels["cast:"+ally.actor_id].text = ("◆ " if ally.actor_id==simulator.controlled_actor_id else "")+str(presentation.identities[ally.actor_id].name)+"\n%d/%d" % [ally.hp,ally.max_hp]
		controls[id].disabled = disable
		controls[id].queue_redraw()

func _downed_ally() -> String:
	for id: String in presentation.identities:
		if simulator.actor(id).team=="player" and simulator.actor(id).state=="downed": return id
	return ""

func _select_target(id: String) -> void:
	if simulator.resolved or simulator.paused: return
	simulator.submit_command(simulator.controlled_actor_id,"select_target",id)
	message = "Objetivo: "+str(presentation.identities[id].name)

func _act(id: String) -> void:
	if id in ["pause","resume"]:
		if simulator.resolved: return
		_cancel_gesture()
		if is_instance_valid(retreat_panel): _act("cancel_retreat"); return
		simulator.set_paused(not simulator.paused)
		_refresh()
		return
	if id=="leave": action_requested.emit("leave"); return
	if id=="retry": action_requested.emit("commit"); return
	if id=="retreat":
		if simulator.resolved or is_instance_valid(retreat_panel): return
		_cancel_gesture()
		simulator.set_paused(true)
		retreat_panel = _modal("RETIRARSE DEL ENCUENTRO", "Conservarás el daño y la munición consumida. No se entregarán premios de victoria.")
		_button("cancel_retreat","SEGUIR AQUÍ",Rect2(26,227,285,56),retreat_panel)
		_button("confirm_retreat","CONFIRMAR",Rect2(326,227,285,56),retreat_panel)
		_refresh()
		return
	if id=="cancel_retreat":
		if is_instance_valid(retreat_panel): retreat_panel.queue_free(); retreat_panel=null
		simulator.set_paused(false)
		return
	if id=="confirm_retreat":
		if is_instance_valid(retreat_panel): retreat_panel.queue_free(); retreat_panel=null
		simulator.set_paused(false)
		simulator.retreat()
		return
	if not input_ready() or simulator.resolved or simulator.paused: return
	if id.begins_with("actor:"):
		_cancel_gesture()
		var next := id.trim_prefix("actor:")
		if simulator.actor(next).is_operational(): simulator.controlled_actor_id = next
		message = "Controlas a "+str(presentation.identities[next].name)
		_refresh()
		return
	var actor := simulator.actor(simulator.controlled_actor_id)
	var identity: Dictionary = presentation.identities[actor.actor_id]
	var command := id
	var target := actor.selected_target_id
	var payload: Dictionary = {}
	match id:
		"attack":
			if actor.counter_window_ticks>0: payload.action_id="training_counter"
		"guard": command = "block_end" if actor.state=="block" else "block_start"
		"skill", "ultimate":
			var action_id := str(identity.get(id+"_id",CombatTempoProfile.SPECIAL_ID if id=="skill" else "scene_ultimate"))
			payload.action_id = action_id
			command = str(simulator.data.action(action_id).kind)
		"range":
			command = "change_range"
			payload = {"action_id":"training_change_range","range_id":{"close":"mid","mid":"far","far":"close"}[actor.range_id]}
		"revive": target = _downed_ally()
		"reload": payload.action_id = "scene_reload"
	var accepted := simulator.submit_command(actor.actor_id,command,target,payload)
	message = "" if accepted.get("ok",false) else _error_text(str(accepted.get("code","")))

func _show_result() -> void:
	if not simulator.resolved: return
	if is_instance_valid(result_panel): result_panel.queue_free()
	var title := str({"victory":"ENCUENTRO DESPEJADO","defeat":"EQUIPO NEUTRALIZADO","retreated":"RETIRADA"}.get(simulator.outcome,"ENCUENTRO TERMINADO"))
	var text := "Guardando las consecuencias del encuentro…"
	if not error.is_empty(): text = error
	elif result.get("ok",false):
		text = "%d Credits · %d XP\nSalud y munición actualizadas. %s" % [int(result.get("credits",0)),int(result.get("xp",0)),"La investigación continúa." if not str(result.get("mission_id","")).is_empty() else "Puedes continuar desde tu ubicación."]
	result_panel = _modal(title,text)
	if not error.is_empty(): _button("retry","REINTENTAR GUARDADO",Rect2(26,227,588,56),result_panel)
	elif result.get("ok",false): _button("leave","CONTINUAR",Rect2(26,227,588,56),result_panel)

func _error_text(code: String) -> String:
	return str({"insufficient_stamina":"Necesitas más energía; espera o reduce la presión.","magazine_empty":"Cargador vacío. Recarga o cambia de combatiente.","no_reserve_ammo":"No hay munición en reserva.","cooldown":"La habilidad aún se está recuperando.","state_locked":"Completa la recuperación antes de encadenar esta acción.","buffer_expired":"La acción no pudo ejecutarse durante la recuperación.","out_of_range":"Ese ataque no alcanza al objetivo. Cambia la distancia.","focus_required":"La definitiva necesita un 100% de carga.","invalid_target":"Selecciona un objetivo disponible."}.get(code,"La acción no está disponible ahora."))

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.keycode == KEY_E and not event.echo:
		_gesture_action("guard_start" if event.pressed else "guard_end")
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var action := str({KEY_ESCAPE:"pause",KEY_SPACE:"attack",KEY_Q:"dodge",KEY_F:"parry",KEY_R:"reload",KEY_C:"skill",KEY_V:"ultimate"}.get(event.keycode,""))
		if not action.is_empty(): _act(action); get_viewport().set_input_as_handled()

func _notification(what: int) -> void:
	if what in [NOTIFICATION_WM_WINDOW_FOCUS_OUT, NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED] and simulator != null:
		_cancel_gesture()

func _exit_tree() -> void:
	if simulator != null: _cancel_gesture()
