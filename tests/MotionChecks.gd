extends Node
## Run with Godot --headless --fixed-fps 60 res://tests/MotionChecks.tscn
const R = preload("res://units/robots/parade/Roster.gd")
var checks:=0
var failures:=0

func check(ok: bool, title: String) -> void:
	checks+=1
	if not ok:
		failures+=1
		push_error(title)

func _ready() -> void:
	await get_tree().process_frame
	seed(9721)
	RunSession.start_new_run()
	var game=preload("res://game/scenes/Game.tscn").instantiate()
	get_tree().root.add_child(game)
	get_tree().current_scene=game
	while not game.forage.intro: await get_tree().process_frame
	game.forage.dismiss()
	game.wave_manager.set_process(false)
	game.queen.get_node("SwarmSpawner").suspended=true
	game.queen.get_node("ContactDamageArea").monitoring=false
	var sp: EnemyWaveSpawner=game.enemy_spawner
	sp.start_wave(6)
	sp.set_process(false)
	var bots: Array=[]
	var fx=sp.stage
	for k in R.DATA.size():
		var bot=sp.deploy(k,k,Vector2(200.+100.*(k%5),100.*floori(k/5.)))
		bot.set_physics_process(false)
		bot.visual.set_process(false)
		bot.velocity=Vector2.LEFT*100.
		var v=bot.visual
		var b=bot.brain
		bots.append(bot)
		v._process(.04)
		var walked: PackedVector2Array=v.rig.points
		v._process(.135)
		check(walked!=v.rig.points,"stride "+str(k))
		check(v.rig.uv.size()==walked.size() and v.rig.triangles.size()==6144,"mesh "+str(k))
		var from: Vector2=bot.position
		var ready_move: bool=b._prepare(from,Vector2.LEFT,150.)
		if ready_move:
			b.wind=b.duration*.25
			b.tick(.01)
			check(v.charge>.7,"windup "+str(k))
		else:
			v.bump()
			check(k in [R.SCOUT,R.PAIR,R.PINCH],"melee "+str(k))
		var idle: PackedVector2Array=v.rig.points
		v._process(.07)
		check(idle!=v.rig.points,"attack "+str(k))
		if ready_move:
			b.tick(b.wind+.003)
			check(b.sequence==1 and v.surge>.8,"release "+str(k))
		v._process(.07)
		if k==R.SHELL:
			check(b.fortify>2.34 and bot.runtime_stats.armor==25.,"armor ON")
			var hp: float=bot.runtime_stats.health
			var before: int=fx.motes.size()
			bot.runtime_stats.take_damage(12.)
			check(fx.motes.size()>before and bot.runtime_stats.health==hp,"block cue")
			bot.runtime_stats.take_damage(35.)
			check(bot.runtime_stats.health==hp-10.,"partial block")
			v._process(.09)
			check(v.latch>.9,"shell closed")
			b.tick(2.36)
			v._process(.16)
			check(bot.runtime_stats.armor==0. and v.latch==0.,"armor OFF")
		if k==R.CURL:
			var origin: Vector2=fx.effects.back().start
			bot.position.x+=130.
			check(fx.effects.back().start==origin,"lob independent of caster")
		if k==R.TIDE:
			for move in ["ram","rain","spray","hatch"]:
				b._prepare(from,Vector2.LEFT,150.)
				check(b.move==move,"boss "+move)
				b.wind=0.
				b._fire()
				v._process(.06)
	# Rehearse every pose in both directions. Measure the transformed feet
	# independently against the shadow position at multiple stride phases.
	for bot in bots:
		var view=bot.visual
		for frame in 36:
			view.flip_h=frame>=18
			view.charge=absf(sin(frame*.19))
			if bot.kind==R.HARE: view.lift=0.
			view._process(.024)
			if view.hover: continue
			var bottom:=-INF
			for sample in view.FOOTPRINT[bot.kind]:
				var id:=roundi(sample.y/16.)*33+roundi(sample.x/16.)
				var xy: Vector2=view.rig.points[id]+sample-Vector2(256,256)-view.rig.rest[id]
				if view.flip_h: xy.x=-xy.x
				bottom=maxf(bottom,(view.transform*(view.offset+xy)).y)
			var contact: float=bottom-view.shadow.position.y
			check(contact>=0.0 and contact<=view.width*.04,"foot contact "+str(bot.kind))
	await get_tree().process_frame
	check(not fx.shots.is_empty() and not fx.effects.is_empty(),"ranged VFX")
	for bot in bots:
		bot.runtime_stats.set_health(0.)
		check(bot.visual.dying and not RobotChaser.targetable(bot),"untargetable on shutdown")
	for i in 29: await get_tree().physics_frame
	for bot in bots:
		check(is_instance_valid(bot) and bot.visual.popped,"part release")
	for i in 30: await get_tree().physics_frame
	for bot in bots: check(not is_instance_valid(bot),"freed")
	check(fx.shots.is_empty() and fx.effects.is_empty(),"no ghost damage")
	sp.stop_wave()
	await get_tree().process_frame
	game.queue_free()
	await get_tree().process_frame
	print("MOTION CHECKS ",checks," failures=",failures)
	Score.shutdown(1 if failures else 0)
