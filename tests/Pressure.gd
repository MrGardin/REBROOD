extends Node
## Reproducible combat samples. Use -- 16 dodge for evasive play, -- 16 safe for a damage benchmark.
const S=preload("res://mutations/Styles.gd")
func _ready() -> void:
	process_mode=PROCESS_MODE_ALWAYS
	await get_tree().process_frame
	var args:=OS.get_cmdline_user_args()
	var wave:=clampi(int(args[0]),1,16) if args.size() else 1
	seed(2126)
	RunSession.start_new_run()
	RunSession.current_wave=wave
	var g=preload("res://game/scenes/Game.tscn").instantiate()
	g.forage.forced=9
	get_tree().root.add_child(g)
	get_tree().current_scene=g
	while not g.forage.intro: await get_tree().process_frame
	g.forage.dismiss()
	if "safe" in args: g.queen.get_node("ContactDamageArea").monitoring=false
	g.wave_manager.set_process(false)
	var stat: QueenRuntimeStats=g._get_queen_stats()
	g.queen.get_node("QueenWASD").input_enabled=false
	if wave>1:
		RunSession.coins=99
		var items: Array[StringName]=[]
		for item in S.IDS:
			ElementInventory.purchase(ElementInventory.find_element(item))
			items.append(item)
		var empty: Array[StringName]=[]
		ElementInventory.set_mutation_slot_state(empty,items,8)
		stat.set_max_health(570.)
		stat.set_health(570.)
		stat.health_regen=138.
		stat.set_spawn_after_time(.508)
		RunSession.set_swarm_profile({"damage":160.})
	var sp=g.enemy_spawner
	var frames:=0
	var start:=Time.get_ticks_msec()
	var low:=stat.health
	var peak:=0
	var heading:=Vector2.RIGHT
	while not RunSession.run_completed and frames<(2220 if wave==1 else 6120):
		var time:=frames/60.
		var angle:=time*.42
		if "dodge" in args:
			if frames%8==0: heading=steer(sp,g.queen.position,heading)
			g.queen.move_and_collide(heading*220./60.)
		else: g.queen.position=g.queen.position.move_toward(Vector2.from_angle(angle)*500.,220./60.)
		await get_tree().physics_frame
		frames+=1
		low=minf(low,stat.health)
		peak=maxi(peak,get_tree().get_node_count_in_group("enemies"))
		if frames%300==0 or RunSession.run_completed:
			var boss: float=sp.leader.runtime_stats.health if is_instance_valid(sp.leader) else -1.
			if g.has_node("BroodArena"):
				var live: Array=g.get_node("BroodArena").events
				print("effects=",live.size()," mines=",live.filter(func(e): return e.kind=="mine").size())
			print("wave=",wave," t=",snappedf(time,.1)," hp=",stat.health," low=",low," peak=",peak," kills=",RunSession.robots_destroyed," boss=",boss," ms/tick=",snappedf((Time.get_ticks_msec()-start)/float(frames),.01))
	print("Victory=",RunSession.run_completed and not RunSession.defeated," Defeat=",RunSession.defeated)
	get_tree().paused=false
	g.queue_free()
	await get_tree().process_frame
	Score.shutdown()

# Sample 16 movement directions against nearby contacts and visible shots.
func steer(sp: EnemyWaveSpawner,p: Vector2,old: Vector2) -> Vector2:
	var threats: Array[Vector4]=[]
	var radii: Array[float]=[]
	for bot in get_tree().get_nodes_in_group("enemies"):
		if not RobotChaser.targetable(bot) or bot.quest_stun>0.: continue
		var at: Vector2=bot.global_position-p
		if at.length()>540.: continue
		var v: Vector2=bot.velocity
		if bot.brain.wind>0. and bot.brain.move=="ram":
			v=bot.brain.charge
			at-=v*bot.brain.wind
		threats.append(Vector4(at.x,at.y,v.x,v.y))
		radii.append(50.+bot.visual.width*.26)
	for shot in sp.stage.shots:
		var at: Vector2=shot.p-p
		if at.length()>310.: continue
		threats.append(Vector4(at.x,at.y,shot.v.x,shot.v.y))
		radii.append(46.)
	var best:=-INF
	var chosen:=old
	for i in 16:
		var dir:=Vector2.from_angle(TAU*i/16.)
		var ahead:=p+dir*175.
		var score:=dir.dot(old)*.38-ahead.length()*.002
		if not sp._spawn_rect.grow(-48).has_point(ahead): score-=15.
		for j in threats.size():
			var d:=threats[j]
			var offset:=Vector2(d.x,d.y)
			var dv:=Vector2(d.z,d.w)-dir*220.
			var u:=clampf(-offset.dot(dv)/maxf(.01,dv.length_squared()),.075,.8)
			var dist:=(offset+dv*u).length()/radii[j]
			score-=(maxf(0.,2.-dist)+12.*maxf(0.,1.08-dist))*(1.-u*.58)
		if score>best:
			best=score
			chosen=dir
	return chosen
