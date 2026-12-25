extends Node
## End to end. The plant eats a real solo leader, followed by the last shop and victory.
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
	assert(sp.leader_down and RunSession.prize_wave==16 and RunSession.final_stop)
	while not game._shop_instance or game._shop_instance._busy: await get_tree().process_frame
	assert(game._shop_instance.machine!=null and RunSession.quests_completed==1)
	game._shop_instance.machine.spin()
	while game._shop_instance.machine.visible: await get_tree().process_frame
	var cash:=RunSession.coins
	await game._shop_instance._on_continue_pressed()
	while not RunSession.run_completed: await get_tree().process_frame
	assert(not RunSession.shop_pending and RunSession.coins==cash and not sp._wave_active)
	print("GARDEN FINALE OK")
	game.queue_free()
	await get_tree().process_frame
	Score.shutdown()
