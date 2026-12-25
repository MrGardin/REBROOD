extends Node
## Travel budget test. Paint parallel strips at normal speed without dodging.
var game
var time := 0.0
var route := 0.0
var finished := false
var laps := 0
var failures := 0
var path: Array[Vector2] = []

func _ready() -> void:
	await get_tree().process_frame
	seed(4499)
	RunSession.start_new_run()
	game = preload("res://game/scenes/Game.tscn").instantiate()
	game.forage.forced=0 # Exercise the original coverage path deterministically.
	get_tree().root.add_child(game)
	get_tree().current_scene=game
	# Measure travel time without dodging. DefeatChecks covers lethal contact.
	game.queen.get_node("ContactDamageArea").monitoring = false
	game.forage.rng.seed=73299
	game.forage.completed.connect(_done)
	game.wave_manager.wave_started.connect(_begin)
	while not RunSession.run_completed:
		await get_tree().process_frame
		if game._shop_instance and not game._shop_instance._busy:
			var shop=game._shop_instance
			if shop.machine:
				shop.machine.spin()
				while shop.machine.visible: await get_tree().process_frame
			else: failures+=1
			await shop._on_continue_pressed()
			while game._shop_transition_in_progress: await get_tree().process_frame
			if laps==16 and not RunSession.run_completed:
				var sp=game.enemy_spawner
				if RobotChaser.targetable(sp.leader): sp.leader.runtime_stats.set_health(0.)
	if laps!=16: failures+=1
	print("PACE CHECKS ",laps," failures=",failures)
	game.queue_free()
	await get_tree().process_frame
	Engine.max_fps=60
	Score.shutdown(1 if failures else 0)

func _begin(_wave: int,_seconds: float) -> void:
	game.forage.dismiss()
	path = preload("res://tests/NectarRoute.gd").route(game.forage.field)
	time=0
	route=0
	finished=false

func _done() -> void:
	laps+=1
	finished=true
	print(laps," percent=",game.forage.need," reached=",snappedf(time,.1)," travel=",snappedf(route,.1)," duration=",game.forage.duration)
	if time>game.forage.duration*.85: failures+=1

func _physics_process(dt: float) -> void:
	if not game or not is_instance_valid(game) or finished or not game.wave_manager.is_wave_running: return
	time+=dt
	if time<3 or path.is_empty(): return
	var queen=game.queen
	var current: Vector2=queen.global_position
	queen.global_position=current.move_toward(path[0],game._get_queen_stats().move_speed*dt)
	if queen.global_position==path[0]: path.pop_front()
	route+=dt
