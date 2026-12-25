extends Node
## End to end. Finishing the garden preserves the leader. Only killing it ends combat.
func _ready() -> void:
	await get_tree().process_frame
	var menu=preload("res://tests/QuestGallery.tscn").instantiate()
	get_tree().root.add_child(menu)
	get_tree().current_scene=menu
	await get_tree().process_frame
	menu.change(-1)
	menu.board.get_node("Task9").pressed.emit()
	await get_tree().process_frame
	var game=get_tree().current_scene
	var q=game.forage
	while not q.intro: await get_tree().process_frame
	assert(q.kind==9 and RunSession.current_wave==16)
	q.dismiss()
	var sp=game.enemy_spawner
	sp.set_process(false)
	sp._elapsed=2.55
	sp.next_spawn=10.
	sp._update_population_targets()
	assert(is_instance_valid(sp.leader))
	game.queen.get_node("SwarmSpawner").suspended=true
	game.wave_manager.set_process(false)
	q.set_process(false)
	var play=q.play
	for j in q.need:
		game.queen.global_position=play.pos
		q._process(.8)
		game.queen.global_position=play.home
		q._process(.8)
	assert(not sp.leader_down and RunSession.prize_wave==16 and RunSession.final_stop)
	while not game._shop_instance or game._shop_instance._busy: await get_tree().process_frame
	assert(game._shop_instance.machine!=null and RunSession.quests_completed==1)
	game._shop_instance.machine.spin()
	while game._shop_instance.machine.visible: await get_tree().process_frame
	var cash:=RunSession.coins
	await game._shop_instance._on_continue_pressed()
	while game._shop_transition_in_progress: await get_tree().process_frame
	assert(q.play==play and play.visible and RobotChaser.targetable(sp.leader))
	game.wave_manager._process(150.)
	assert(game.wave_manager.is_wave_running and not RunSession.run_completed)
	var meal=sp.deploy(0,-20,play.home+Vector2.LEFT*125.)
	q._process(.8)
	assert(not RobotChaser.targetable(meal) and RobotChaser.targetable(sp.leader))
	sp.leader.runtime_stats.set_health(0.)
	assert(RunSession.run_completed and not RunSession.defeated and get_tree().paused)
	await get_tree().process_frame
	await get_tree().process_frame
	assert(game.game_hud.has_node("Results/Victory"))
	get_tree().paused=false
	assert(not RunSession.shop_pending and RunSession.coins==cash and not sp._wave_active)
	print("GARDEN FINALE OK")
	game.queue_free()
	await get_tree().process_frame
	Score.shutdown()
