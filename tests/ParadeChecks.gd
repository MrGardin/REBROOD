extends Node
const R = preload("res://units/robots/parade/Roster.gd")
var failures := 0
var checks := 0
func check(ok: bool, label: String) -> void:
	checks+=1
	if not ok:
		failures+=1
		push_error(label)

func _ready() -> void:
	await get_tree().process_frame
	seed(771)
	RunSession.start_new_run()
	RunSession.current_wave=16
	var game = preload("res://game/scenes/Game.tscn").instantiate()
	get_tree().root.add_child(game)
	get_tree().current_scene=game
	var sp: EnemyWaveSpawner = game.enemy_spawner
	while not game.forage.intro: await get_tree().process_frame
	game.forage.dismiss()
	# Exercise all 16 spawn tables under one live arena without ending its timer.
	game.wave_manager.set_process(false)
	var stats: QueenRuntimeStats = game._get_queen_stats()
	stats.set_max_health(100000)
	stats.set_health(100000)
	var seen: Dictionary={}
	for wave in range(1,17):
		sp.start_wave(wave)
		sp._elapsed=15.
		for i in R.WAVES[wave-1].size():
			sp.next_spawn=0
			sp._update_population_targets()
		await get_tree().physics_frame
		var count:=0
		for actor in get_tree().get_nodes_in_group("wave_spawned_enemies"):
			if actor.is_queued_for_deletion(): continue
			seen[actor.kind]=true
			count+=1
			check(actor.visual.texture is AtlasTexture and actor.visual.texture.atlas!=null,"sheet")
			check(actor.visual.width<105 if not actor.rank else actor.visual.width>170,"rank size")
			if actor.rank==2: check(actor.visual.width>=300,"boss")
		check(count==R.WAVES[wave-1].size()+int(wave%4==0),"population "+str(wave))
		check(sp.leader_spawned==(wave%4==0),"leader")
		var start := stats.health
		for f in (960 if wave==16 else 390):
			game.queen.position=Vector2.from_angle(f*.013)*126.
			await get_tree().physics_frame
		print("PARADE ",wave," sample loss ",start-stats.health," count ",count)
		if wave%4==0:
			check(is_instance_valid(sp.leader) and sp.leader.brain.sequence>0,"leader acted")
			if wave==16:
				sp.leader.runtime_stats.set_health(2345)
				sp.suspend_combat(true)
				sp.stop_wave()
				await get_tree().process_frame
				sp.start_wave(16,true)
				check(sp.leader.runtime_stats.health==2345,"boss HP")
				check(sp.stage.shots.is_empty(),"clear old shots")
			var hp: float=sp.leader.runtime_stats.health
			sp.leader.runtime_stats.take_damage(hp)
			check(sp.leader.runtime_stats.health>hp*.6 and sp.leader.runtime_stats.guarding>0.,"burst guard")
			if wave==16: sp._wave_active=false # Isolated despawn check. GardenFinale covers the live win.
			sp.leader.runtime_stats.set_health(0.)
			for f in 46: await get_tree().physics_frame
			check(sp.leader_down and not is_instance_valid(sp.leader),"no leader respawn")
	check(seen.size()==19,"complete roster")
	sp.start_wave(7)
	sp.set_process(false)
	for other in get_tree().get_nodes_in_group("wave_spawned_enemies"): other.queue_free()
	await get_tree().physics_frame
	var runner:=sp.deploy(R.HORN,1,Vector2(-156.,0.))
	var blocker:=sp.deploy(R.SCOUT,2,Vector2(-34.,9.))
	blocker.set_physics_process(false)
	runner.brain.move="ram"
	runner.brain.charge=Vector2(500.,0.)
	runner.brain.run=.64
	for f in 33: await get_tree().physics_frame
	check(runner.global_position.x>78. and absf(runner.global_position.y)<.2,"straight through teammate")
	check(runner.collision_mask==2,"mask restored")
	sp.start_wave(7)
	var twin:=sp.deploy(R.PAIR,0,Vector2(240,0))
	twin.runtime_stats.take_damage(9999)
	await get_tree().process_frame
	await get_tree().process_frame
	var babies:=0
	for bot in get_tree().get_nodes_in_group("enemies"):
		if bot.mini: babies+=1
	check(babies==2,"pair splits")
	sp.stop_wave()
	await get_tree().process_frame
	sp.start_wave(10)
	sp.set_process(false)
	game.queen.get_node("SwarmSpawner").suspended=true
	var thief:=sp.deploy(R.PINCH,0,Vector2(-420,100))
	var egg:=GrubletBirthEffect.new()
	egg.setup(load("res://units/zergs/grublet/Grublet.tscn"))
	egg.egg_spawn_radius_min_px=0
	egg.egg_spawn_radius_max_px=0
	egg.incubation_time=1.2
	egg.egg_flight_duration=.1
	game.add_child(egg)
	egg.add_to_group("brood_eggs")
	egg.global_position=thief.global_position
	egg.play()
	thief.set_physics_process(false)
	while not egg._idle_active: await get_tree().physics_frame
	var original:=egg.global_position
	thief.brain.wait=0.
	thief.set_physics_process(true)
	for i in 15: await get_tree().physics_frame
	check(egg.has_meta("carried") and egg.global_position.distance_to(original)>10.,"thief carries a live egg")
	thief.runtime_stats.take_damage(99999)
	check(not egg.has_meta("carried") and egg._idle_active,"egg released")
	var m:=sp.deploy(R.BELL,1,Vector2(160,100))
	sp.stage.spread(m,Vector2.RIGHT,1,100.,0.,15.)
	preload("res://effects/Resonance.gd").tag(m,&"web")
	await get_tree().physics_frame
	await get_tree().physics_frame
	check(sp.stage.shots.is_empty(),"web cancels shots")
	for i in 102: await get_tree().physics_frame
	check(egg.ripple>=0.,"stolen egg hatches")
	sp.stop_wave()
	await get_tree().process_frame
	check(get_tree().get_node_count_in_group("wave_spawned_enemies")==0,"cleanup")
	print("PARADE CHECKS ",checks," failures=",failures)
	game.queue_free()
	await get_tree().process_frame
	Score.shutdown(1 if failures else 0)
