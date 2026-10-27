extends SceneTree

var output: String
var movie_frame := 0
var done: Dictionary = {}

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	output=ProjectSettings.globalize_path("res://../design/combat_runtime_review_v3/motion")
	DirAccess.make_dir_recursive_absolute(output)
	root.size=Vector2i(540,960); root.content_scale_size=Vector2i(720,1280)
	var bootstrap: Node=load("res://core/bootstrap/bootstrap.tscn").instantiate()
	root.add_child(bootstrap)
	for i in range(15): await process_frame
	var shell=bootstrap.get_node("CyberCityPhase0")
	shell.set_process(false)
	var life := LifeState.create_new(1030)
	life.player.character_name="Yuna"; life.player.appearance_id="yuna"
	life.player.world.travel["current_location"]="loc_port_customs"
	life.crew.active=["crew_yuna_tess","crew_lia_morrow"]
	shell._saves.create_life(life); shell._bind_life_session(life)
	shell._game_entered=true
	var weapon: Dictionary = shell._weapons.create_instance(life.player,"w_kestrel_rifle_k7")
	shell._inventory_service.equip(life.player,str(weapon.instance_id),"weapon")
	life.player.loadout.weapon.ammo_loaded=4
	shell._inventory_service.add_item(life.player,"ammo_rifle",30)
	shell._save_life_snapshot()
	shell._theme_palette.reduced_motion=false; shell._theme_palette.screen_shake=.35; shell._theme_palette.flash_intensity=.45
	shell._begin_scene_encounter("exploration","loc_port_customs")
	var console: Control=shell._nexus_console
	var sim: CombatSimulator=shell._combat
	var hostile := sim.actor("hostile_0")
	hostile.max_hp=3000; hostile.hp=3000; hostile.poise=1000
	sim.submit_command("hostile_0","attack","player",{"action_id":hostile.action_ids[0]})
	for i in range(820):
		await process_frame
		# Recording runs unattended; the live shell still pauses on focus loss.
		if sim.paused: sim.set_paused(false)
		if console.simulation_ready() and not sim.resolved:
			var tick := sim.current_tick
			var schedule := {30:"attack",128:"guard",180:"guard",400:"dodge",530:"engineer",830:"reload",970:"medic",1180:"ultimate",1420:"victory"}
			for at: int in schedule:
				if tick>=at and not done.has(at):
					done[at]=true
					match str(schedule[at]):
						"engineer":
							console._act("actor:squad_0"); sim.actor("player").hp=60; console._act("skill")
						"medic":
							console._act("actor:squad_1"); sim.actor("player").hp=50; console._act("skill")
						"reload": console._act("actor:player"); console._act("reload")
						"ultimate":
							console._act("actor:player"); sim.actor("player").focus=100; console._act("ultimate")
						"victory":
							hostile.hp=0; sim._defeat_or_down(hostile); sim.step()
						_: console._act(str(schedule[at]))
			if tick>=210 and not done.has("charged"):
				done["charged"]=true
				sim.submit_command("hostile_0","attack","player",{"action_id":hostile.action_ids[1]})
			sim.queue_companion_commands()
			sim.advance_ticks(2)
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(output+"/frame%04d.png" % movie_frame)
		if movie_frame in [65,115,185,315,395,515,695,795]:
			root.get_texture().get_image().save_png(output+"/../motion_moment_%04d.png" % movie_frame)
		movie_frame+=1
		if movie_frame%150==0: print("MOTION ",movie_frame," tick ",sim.current_tick)
	print("MOTION COMPLETE ",movie_frame," frames, ",output)
	bootstrap.queue_free()
	for i in range(5): await process_frame
	quit()
