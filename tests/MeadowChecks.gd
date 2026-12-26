extends Node
const J=preload("res://game/quests/Tasks.gd")
var game
var q
var hero: Node2D
var sp
var fails:=0
var checks:=0

func check(value: bool, why: String) -> void:
	checks+=1
	if not value:
		fails+=1
		push_error(why)

func launch(id: int,n:=1) -> void:
	q.forced=id
	q.start(n,game.wave_manager.duration_for_wave(n))
	for lang in ["en","ru","zh_CN"]:
		LocaleManager._select_locale(lang)
		check(q.intro.kind==id and q.intro.total==q.need and LocaleManager.text("JOB"+str(id))!="JOB"+str(id),"lesson")
		for frame in 9:
			q.intro.clock=frame*.46
			q.intro.queue_redraw()
			await get_tree().process_frame
	q.dismiss()
	q.set_process(false)
	await get_tree().process_frame

func move_to(p: Vector2,dt:=.05) -> void:
	hero.global_position=p
	q._process(dt)

func bot(p: Vector2,k:=0):
	var b=sp.deploy(k,-30,p)
	b.set_physics_process(false)
	b.global_position=p
	return b

func _ready() -> void:
	await get_tree().process_frame
	seed(944)
	RunSession.start_new_run()
	game=preload("res://game/scenes/Game.tscn").instantiate()
	get_tree().root.add_child(game)
	get_tree().current_scene=game
	q=game.forage
	hero=game.queen
	sp=game.enemy_spawner
	while not q.intro: await get_tree().process_frame
	q.dismiss()
	sp.set_process(false)
	game.wave_manager.set_process(false)
	hero.get_node("SwarmSpawner").suspended=true
	hero.get_node("QueenWASD").input_enabled=false
	hero.get_node("QueenRuntimeStats").set_max_health(30000)
	hero.get_node("QueenRuntimeStats").set_health(30000)
	check(J.progress(J.NECTAR,45,63)=="71%" and J.progress(J.NECTAR,63,63)=="100%","normalized progress")
	q.rng.seed=8421
	q.deck.clear()
	var previous:=-1
	for batch in 8:
		var seen:={}
		for n in 11:
			var id: int=q.draw_task()
			check(id!=previous and not seen.has(id),"shuffle bag")
			seen[id]=true
			previous=id
	for id in 11:
		hero.position=Vector2.ZERO
		await launch(id)
		var s=q.play
		var count: int=q.need
		match id:
			J.NECTAR: preload("res://tests/NectarRoute.gd").complete(q)
			J.DUCK:
				move_to(s.objects[0])
				move_to(s.home)
				check(q.count==1 and s.objects.size()==2,"single rescue")
				for i in 2: move_to(s.objects[0])
				check(s.kids.size()==2,"both in train")
				move_to(s.home)
			J.CATCH:
				s.rebound(null,Vector2(255,0))
				move_to(s.pos+Vector2.ONE*120,2.5)
				check(s.flight.is_empty() and q.count==0,"miss")
				for i in count:
					q._process(2.)
					var actor=preload("res://units/zergs/grublet/Grublet.tscn").instantiate()
					game.add_child(actor)
					var victim=bot(Vector2(380,-50))
					actor._damage_robot(victim,victim.position)
					check(not s.flight.is_empty(),"hit")
					for f in 15:
						move_to(s.pos,.1)
						await get_tree().process_frame
					check(s.flight.taken,"locked")
					for f in 7: move_to(s.pos+Vector2(160,0),.1)
					check(q.count==i+1,"catch while leaving")
					victim.queue_free()
				check(get_tree().get_node_count_in_group("brood_eggs")>0,"new eggs")
				for f in 122: await get_tree().physics_frame
				check(get_tree().get_node_count_in_group("grublets")>0,"rebirth")
				get_tree().call_group("grublets","queue_free")
			J.BROTHER:
				var victim=bot(s.pos.move_toward(s.home,150))
				for f in 650:
					if q.finished: break
					move_to(s.pos+s.home.direction_to(s.pos)*92.)
				check(q.elapsed<32,"roll")
				if is_instance_valid(victim): victim.queue_free()
			J.RAM:
				for i in count:
					move_to(s.home,1.2)
					await get_tree().process_frame
					move_to(s.home+(s.home-s.pos).orthogonal().normalized()*131,1.2)
					for f in 14:
						q._process(.05)
						if q.count>i: break
					check(q.count==i+1,"ram cage")
			J.THIEF:
				for i in count:
					for f in 300:
						move_to(hero.position.move_toward(s.pos,11))
						if q.count>i: break
					check(q.count==i+1,"thief")
				check(get_tree().get_node_count_in_group("brood_eggs")>=count,"stolen eggs released")
				get_tree().call_group("brood_eggs","queue_free")
			J.COIL:
				move_to(s.home)
				var bots:=[]
				for i in count: bots.append(bot((s.home-Vector2(0,62)).lerp(Vector2(34.*s.tail_sign(),13.),(i+1)/float(count+1))))
				move_to(Vector2.ZERO)
				for b in bots:
					check(b.quest_stun>0,"shock")
					b.queue_free()
			J.LOOP:
				var bots:=[]
				for i in count: bots.append(bot(Vector2(0,i*6)))
				for f in 91:
					move_to(Vector2.from_angle(f*TAU/88.)*109.)
					if q.finished: break
				for b in bots:
					if is_instance_valid(b): b.queue_free()
			J.BUBBLE:
				var hp: float=hero.get_node("QueenRuntimeStats").health
				move_to(s.objects[1])
				check(hero.get_node("QueenRuntimeStats").health<hp,"cactus")
				for i in count:
					var cactus: Vector2=s.objects[i%4]
					for f in 120:
						move_to(s.pos+cactus.direction_to(s.pos)*92.)
						if q.count>i: break
					check(q.count==i+1,"pop")
			J.GARDEN,J.FISH:
				var boss
				var egg=GrubletBirthEffect.new()
				game.add_child(egg)
				egg.global_position=s.home
				egg.egg_spawn_radius_max_px=0
				egg.egg_spawn_radius_min_px=0
				egg.play()
				check(s.free_landing(egg.to_global(egg._landing_position)),"relocate egg")
				egg.queue_free()
				var visual:=hero.get_node("Visual") as QueenVisual
				for side in [-1.,1.]:
					visual.facing=side
					visual._place(1.)
					var offset: Vector2=s.carry_point()-hero.global_position
					check(offset.x*side>18. and offset.x*side<48. and offset.y>6. and offset.y<40.,"cargo at chest")
				if id==J.GARDEN: boss=bot(Vector2(541,230),18)
				for i in count:
					move_to(s.pos,1.)
					check(s.held,"carry")
					for turn in [-1.,1.,-1.]:
						visual.facing=turn
						visual._place(1.)
						s._sort_props()
						check(s.props[2].visible and s.props[2].z_index>hero.z_index and s.carry_point().is_finite(),"cargo above queen at turn")
					move_to(s.home,1.)
					await get_tree().process_frame
				if id==J.GARDEN:
					var meal=bot(s.home+Vector2.RIGHT*170.)
					q._process(.8)
					check(s.eaten==0 and not RobotChaser.targetable(meal) and RobotChaser.targetable(boss),"only ordinary robots are edible")
					var second=bot(s.home+Vector2.LEFT*200.)
					q._process(3.8)
					check(s.visible and not RobotChaser.targetable(second),"grow once, keep hunting")
					boss.queue_free()
		check(q.finished and q.count==count,"completion "+str(id))
		print("TASK ",id," done ",q.count,"/",count)
		for f in 27:
			q._process(.06)
			await get_tree().process_frame
		q.stop(1)
		await get_tree().process_frame
		check(not get_tree().has_group("rebound"),"cleanup")
	game.queue_free()
	await get_tree().process_frame
	print("MEADOW CHECKS ",checks," failures=",fails)
	Score.shutdown(int(fails>0))
