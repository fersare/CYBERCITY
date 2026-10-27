extends SceneTree

var checks := 0
var failures := 0
var received: Array[String] = []
var taps: Array[Vector2] = []
var base: CombatDataManager
var pd: PlayerDataManager
var city: LivingCityData

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, title: String) -> void:
	checks += 1
	if not ok: failures += 1; printerr("FAIL ",title)

func recognizer() -> CombatGestureInput:
	received.clear(); taps.clear()
	var input := CombatGestureInput.new()
	input.action_requested.connect(func(id: String) -> void: received.append(id))
	input.tap_requested.connect(func(point: Vector2) -> void: taps.append(point))
	return input

func _recognition() -> void:
	for direction: Vector2 in [Vector2(0,-80),Vector2(0,80),Vector2(-80,0)]:
		var input := recognizer()
		check(input.begin(4,Vector2(300,300)),"recognizer begins pointer")
		input.move(4,Vector2(300,300)+direction)
		var expected := "attack" if direction.y < 0 else ("dodge" if direction.y > 0 else "parry")
		check(received==[expected],"swipe triggers "+expected+" before finger release")
		input.move(4,Vector2(300,300)+direction*2)
		input.advance(2.0)
		input.end(4,Vector2(300,300)+direction*2)
		check(received==[expected] and taps.is_empty(),"one action per swipe, no hold or tap")
	var input := recognizer()
	input.begin(0,Vector2.ZERO); input.advance(.1); input.end(0,Vector2(3,4))
	check(received.is_empty() and taps==[Vector2(3,4)],"short tap only selects")
	input=recognizer(); input.begin(0,Vector2.ZERO); input.move(0,Vector2(30,-30)); input.end(0,Vector2(30,-30))
	check(received.is_empty() and taps.is_empty(),"short diagonal is neither attack nor tap")
	input=recognizer(); input.begin(0,Vector2.ZERO); input.move(0,Vector2(100,-100)); input.advance(1); input.end(0,Vector2(100,-100))
	check(received.is_empty() and taps.is_empty(),"ambiguous diagonal cannot turn into cover")
	input=recognizer(); input.begin(0,Vector2.ZERO); input.move(0,Vector2(80,0)); input.end(0,Vector2(80,-90))
	check(received.is_empty(),"unsupported right swipe is consumed without another action")
	input=recognizer(); input.begin(0,Vector2.ZERO)
	check(not input.begin(1,Vector2(40,40)),"second finger cannot take ownership")
	input.move(1,Vector2(0,-200)); input.end(1,Vector2.ZERO)
	check(input.pointer_id==0 and received.is_empty(),"foreign pointer is ignored")
	input.advance(.23)
	check(received.is_empty() and input.hold_progress()>0,"cover threshold has progress without premature block")
	input.advance(.02); input.advance(1)
	check(received==["guard_start"] and input.cover_active,"hold enables cover once")
	input.end(0,Vector2.ZERO)
	check(received==["guard_start","guard_end"] and taps.is_empty(),"lifting releases cover without selecting")
	input=recognizer(); input.begin(0,Vector2.ZERO); input.advance(.25); input.move(0,Vector2(0,90)); input.end(0,Vector2(0,90))
	check(received==["guard_start","guard_end","dodge"],"swiping out of cover releases before dodge")
	input=recognizer(); input.begin(0,Vector2.ZERO); input.advance(.25); input.cancel(); input.cancel()
	check(received==["guard_start","guard_end"] and input.pointer_id==-1,"cancel releases exactly once")
	input=recognizer(); input.begin(0,Vector2.ZERO); input.end(0,Vector2(0,-100),true)
	check(received.is_empty() and taps.is_empty(),"canceled touch cannot trigger final swipe")
	input=recognizer(); input.begin(0,Vector2.ZERO); input.move(0,Vector2(19,0)); input.move(0,Vector2.ZERO); input.advance(1)
	check(received.is_empty(),"moving past slop never becomes a delayed accidental hold")
	input.end(0,Vector2.ZERO)
	check(taps.is_empty(),"dragging back to origin is not a tap")

func fixture() -> Dictionary:
	var life := LifeState.create_new(12019)
	life.player.world.travel["current_location"]="loc_corpo_gate"
	life.crew.active=["crew_iris_vale","crew_sena_cho"]
	return SceneEncounterBuilder.new().configure(CombatEncounterService.new(base),life,{"source":"exploration","location_id":"loc_corpo_gate"},pd,city)

func touch(console: Control, pressed: bool, point: Vector2, id := 0, canceled := false) -> void:
	var event := InputEventScreenTouch.new()
	event.index=id; event.pressed=pressed; event.position=point; event.canceled=canceled
	console.handle_pointer(event)

func drag(console: Control, point: Vector2, id := 0) -> void:
	var event := InputEventScreenDrag.new()
	event.index=id; event.position=point
	console.handle_pointer(event)

func mouse(console: Control, pressed: bool, point: Vector2) -> void:
	var event := InputEventMouseButton.new()
	event.button_index=MOUSE_BUTTON_LEFT; event.pressed=pressed; event.position=point
	console.handle_pointer(event)

func clean(console: Control) -> void:
	console._cancel_gesture()
	console.simulator.advance_ticks(100)
	console.simulator.actor(console.simulator.controlled_actor_id).stamina=120
	console._refresh()

func _console_cases() -> void:
	for dimensions: Vector2i in [Vector2i(720,1280),Vector2i(540,960)]:
		root.size=dimensions; root.content_scale_size=dimensions
		var built := fixture()
		var sim: CombatSimulator=built.simulator
		var console := preload("res://ui/combat_console.gd").new()
		console.setup(sim,built,{"primary":Color("20d5eb"),"reduced_motion":true,"screen_shake":0.0,"flash_intensity":0.0})
		root.add_child(console)
		for i in range(4): await process_frame
		console.set_process(false); console.stage.set_process(false); console.intro_elapsed=2; console.stage.intro=2; console._refresh()
		var point: Vector2=console.stage.get_global_rect().get_center()
		var scale: float=console.canvas.scale.x
		check(not console.controls.has("attack") and console.controls.has("skill"),"gesture-only basics and retained abilities at "+str(dimensions.x))
		for expected: String in ["attack","dodge","parry"]:
			clean(console)
			var offset: Vector2={"attack":Vector2(0,-80),"dodge":Vector2(0,80),"parry":Vector2(-80,0)}[expected]*scale
			touch(console,true,point); drag(console,point+offset); drag(console,point+offset*1.1); touch(console,false,point+offset*1.1)
			check(sim.command_log.back().type==expected,"touch mapped to "+expected)
			sim.step()
			check(str(sim.data.action(sim.actor("player").action_id).kind)==expected,"gesture starts domain "+expected)
		clean(console)
		mouse(console,true,point)
		var motion := InputEventMouseMotion.new(); motion.position=point+Vector2(0,-80)*scale
		console.handle_pointer(motion); mouse(console,false,motion.position); sim.step()
		check(sim.actor("player").state=="startup","mouse swipe starts real attack")
		clean(console)
		touch(console,true,point); console._process(.25); sim.step()
		check(sim.actor("player").state=="block","hold gives real defense")
		touch(console,false,point); sim.step()
		check(sim.actor("player").state=="idle","release ends defense")
		touch(console,true,point); console._process(.25)
		check(sim._commands.any(func(c: Dictionary) -> bool: return c.type=="block_start"),"hold queued before next simulation tick")
		touch(console,false,point); sim.advance_ticks(30)
		check(sim.actor("player").state=="idle" and sim._commands.is_empty(),"early release cancels buffered cover")
		touch(console,true,point); console._process(.25); sim.step(); console._act("pause")
		check(sim.paused and sim.actor("player").state=="idle" and console.gestures.pointer_id==-1,"pause cancels held cover")
		touch(console,false,point); console._act("resume"); sim.step()
		check(not sim.paused and sim.actor("player").state=="idle","resume never restores released cover")
		touch(console,true,point); console._process(.25); sim.step(); console._act("actor:squad_0")
		check(sim.controlled_actor_id=="squad_0" and sim.actor("player").state=="idle","crew switch releases old actor")
		console._act("actor:player")
		mouse(console,true,point); console._process(.25); sim.step()
		console._notification(Control.NOTIFICATION_APPLICATION_FOCUS_OUT)
		check(sim.actor("player").state=="idle" and console.gestures.pointer_id==-1,"focus loss releases mouse cover")
		touch(console,true,point); console._process(.25); sim.step()
		touch(console,false,point+Vector2(-900,0))
		check(sim.actor("player").state=="idle" and sim._commands.is_empty(),"release outside scene cancels without unintended attack")
		clean(console)
		var commands_before := sim.command_log.size()
		var header: Vector2=console.get_global_rect().position+Vector2(20,20)*scale
		touch(console,true,header); drag(console,header+Vector2(0,300)*scale); touch(console,false,header+Vector2(0,300)*scale)
		check(sim.command_log.size()==commands_before,"gesture cannot originate on HUD")
		console.intro_elapsed=0; touch(console,true,point); drag(console,point+Vector2(0,-80)*scale); touch(console,false,point+Vector2(0,-80)*scale)
		check(sim.command_log.size()==commands_before,"intro blocks gestures")
		console.intro_elapsed=2
		console._act("pause"); touch(console,true,point); drag(console,point+Vector2(0,-80)*scale); touch(console,false,point+Vector2(0,-80)*scale)
		check(sim.command_log.size()==commands_before,"paused panel cannot trigger background attack")
		console._act("resume")
		console.simulator.actor("player").focus=100; console._refresh()
		var button: Button=console.controls.ultimate
		touch(console,true,button.get_global_rect().get_center()); touch(console,false,button.get_global_rect().get_center()); sim.step()
		check(sim.actor("player").action_id=="scene_ultimate","retained button works without gesture")
		console.queue_free()
		for i in range(2): await process_frame

func _tempo_cases() -> void:
	var built := fixture()
	var sim: CombatSimulator=built.simulator
	var player := sim.actor("player")
	var hostile := sim.actor("hostile_0")
	var hp := hostile.hp
	sim.submit_command("player","attack","hostile_0"); sim.advance_ticks(18)
	check(hostile.hp==hp,"attack retains visible preparation before hit")
	sim.step()
	check(hostile.hp<hp,"basic attack lands after .3 seconds")
	sim.advance_ticks(25)
	check(player.state=="idle","basic recovery finishes within .74 seconds")
	check(base.action("training_basic_attack").startup_ticks==4,"legacy timing remains isolated")
	check(sim.data.action(hostile.action_ids[0]).startup_ticks>=84 and sim.data.action(hostile.action_ids[1]).startup_ticks==126,"enemy telegraphs still have readable windows")
	built=fixture(); sim=built.simulator; player=sim.actor("player")
	sim.submit_command("player","attack","hostile_0"); sim.advance_ticks(4)
	sim.submit_command("player","dodge","hostile_0"); sim.step()
	check(player.state=="dodge","defense cancels early basic windup")
	sim.advance_ticks(42)
	check(player.state=="idle","dodge returns control in .7 seconds")
	built=fixture(); sim=built.simulator; player=sim.actor("player"); hostile=sim.actor("hostile_0")
	var action := sim.data.action(hostile.action_ids[0])
	sim.submit_command("hostile_0","attack","player",{"action_id":action.action_id})
	sim.advance_ticks(int(action.startup_ticks)-20)
	sim.submit_command("player","dodge","hostile_0"); sim.advance_ticks(35)
	check(player.counter_window_ticks>45,"perfect dodge grants time for a deliberate counter gesture")
	sim.submit_command("player","attack","hostile_0",{"action_id":"training_counter"}); sim.step()
	check(player.action_id=="training_counter","counter can start before window expires")

func _run() -> void:
	base=CombatDataManager.new(); check(base.load_all(),"combat data")
	pd=PlayerDataManager.new(); check(pd.load_all(),"world data")
	city=LivingCityData.new(); check(city.load_all(),"crew data")
	_recognition()
	await _console_cases()
	_tempo_cases()
	print("COMBAT GESTURES V3: ",checks," checks; ",failures," failures")
	quit(1 if failures else 0)
