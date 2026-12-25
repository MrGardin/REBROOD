extends Node
## A real arena with live spawn, combat, collisions, skills and effects.
## Damage to the queen is disabled here to measure opportunities, not win rate.
const J=preload("res://game/quests/Tasks.gd")
const S=preload("res://mutations/Styles.gd")
var g
var q
var hero: Node2D
var failures:=0
var time:=0.
var moving:=false
var sample:=0
func _ready() -> void:
	await get_tree().process_frame
	seed(540)
	RunSession.start_new_run()
	g=preload("res://game/scenes/Game.tscn").instantiate()
	get_tree().root.add_child(g)
	get_tree().current_scene=g
	q=g.forage
	hero=g.queen
	while not q.intro: await get_tree().process_frame
	g.wave_manager.set_process(false)
	hero.get_node("ContactDamageArea").monitoring=false
	hero.get_node("QueenWASD").input_enabled=false
	q.rng.seed=4664
	RunSession.coins=99
	for item in S.IDS: ElementInventory.purchase(ElementInventory.find_element(item))
	for id in [J.CATCH,J.COIL,J.LOOP]:
		for mask in ([0,1,2,4,8,16,32,64,127] if id==J.CATCH else [0,127]):
			var wave:=1 if mask==0 else 8
			var board: Array[StringName]=[]
			for i in 7:
				if mask & (1<<i): board.append(S.IDS[i])
			var empty: Array[StringName]=[]
			ElementInventory.set_mutation_slot_state(empty,board,8)
			hero.position=Vector2.ZERO
			g.enemy_spawner.start_wave(wave)
			q.forced=id
			q.start(wave,g.wave_manager.duration_for_wave(wave))
			q.dismiss()
			time=0.
			moving=true
			while not q.finished and time<q.duration:
				await get_tree().physics_frame
				if id==J.CATCH and mask!=0 and mask!=127 and q.count>=2: break
			moving=false
			print("LIVE id=",id," bits=",mask," progress=",q.count,"/",q.need," time=",snappedf(time,.1))
			if q.count==0: failures+=1
			q.stop(wave)
			g.enemy_spawner.stop_wave()
			get_tree().call_group("grublets","queue_free")
			get_tree().call_group("brood_eggs","queue_free")
			if g.has_node("BroodArena"): g.get_node("BroodArena").queue_free()
			await get_tree().process_frame
	g.queue_free()
	await get_tree().process_frame
	print("COMBAT SAMPLES failures=",failures)
	Score.shutdown(int(failures>0))

func _physics_process(dt: float) -> void:
	if not moving: return
	time+=dt
	var s=q.play
	var dest: Vector2=hero.position
	match q.kind:
		J.CATCH:
			if not s.flight.is_empty(): dest=s.pos
		J.COIL:
			dest=s.home
			if s.held: dest=s.home+Vector2.from_angle(time*.52)*412.
		J.LOOP:
			dest=Vector2.from_angle(time*1.85)*113.
	hero.position=hero.position.move_toward(dest,220.*dt)
