extends Node
## Deterministic capture scene. Only the loadout and pointer actions are scripted.
func _ready() -> void:
	seed(746)
	RunSession.start_new_run()
	var game = load("res://game/scenes/Game.tscn").instantiate()
	await get_tree().process_frame
	get_tree().root.add_child(game)
	get_tree().current_scene=game
	await get_tree().process_frame
	while game.hatching or not game.wave_manager.is_wave_running: await get_tree().process_frame
	game.forage.dismiss()
	get_viewport().warp_mouse(Vector2(9,9))
	await get_tree().create_timer(0.46).timeout
	var chain := preload("res://effects/Resonance.gd").new()
	chain.bind_data(ElementInventory.find_element(&"spark"))
	var group := []
	for offset in [Vector2(-195,98),Vector2(-79,174),Vector2(48,100),Vector2(175,172)]:
		var robot := preload("res://units/robots/tierA/TierA.tscn").instantiate()
		robot.collision_layer=0
		robot.collision_mask=0
		robot.position=game.queen.global_position+offset
		game.add_child(robot)
		robot.set_physics_process(false)
		robot.runtime_stats.set_max_health(80,true)
		group.append(robot)
	await get_tree().create_timer(.45).timeout
	for i in 3:
		var r = group[0 if i%2==0 else 3]
		r.runtime_stats.take_damage(4)
		chain.modify_damage(game.queen,r.runtime_stats,4,false)
		chain.on_hit(game.queen,r.runtime_stats,r.global_position,4,false)
		await get_tree().create_timer(.59).timeout
	for r in group: r.queue_free()
	var board: Array[StringName]=[&"fire",&"", &"slime",&"", &"", &"", &"", &"spark"]
	RunSession.coins=99
	for id in [&"fire",&"slime",&"spark"]: ElementInventory.purchase(ElementInventory.find_element(id))
	RunSession.set_meta(ElementInventory.ORDER_KEY,[0,2,7,1,3,4,6,5])
	ElementInventory.set_mutation_slot_state([],board,3)
	var a := MutationSockets.roll(1)
	a.parameter=&"damage"
	a.value=1
	var b := a.duplicate()
	b.kind="double"
	b.tier=1
	var c := b.duplicate()
	c.kind="feed"
	RunSession.mutation_sockets.attachments[&"fire"]={0:b,4:c}
	RunSession.coins=37
	await get_tree().create_timer(0.4).timeout
	game.wave_manager._finish_wave()
	while game._shop_instance==null or game._shop_instance._busy: await get_tree().process_frame
	var shop=game._shop_instance
	var ctrl: MutationSlotsController=shop._slots_controller
	shop._modifier_stock[0]=a
	for tile in shop._modifier_cards[0].get_children():
		if tile is ModifierTile:
			tile._record=a
			tile.queue_redraw()
	var card := preload("res://shop/Inspect.gd").new()
	shop._podium_grublet_layer.add_child(card)
	var target: Control = shop._element_cards[1]
	shop._on_hover_entered(target)
	card.show_info(target.get_global_rect().get_center(),shop._get_scale_factor(),shop._offered_elements[1],{},-1,true)
	await get_tree().create_timer(1.95).timeout
	shop._on_hover_exited(target)
	card.hide()
	var click := InputEventMouseButton.new()
	click.pressed=true
	click.button_index=MOUSE_BUTTON_LEFT
	var offer: Control = shop._modifier_cards[0]
	card.show_info(offer.get_global_rect().get_center(),shop._get_scale_factor(),null,a,-1,true)
	await get_tree().create_timer(.85).timeout
	card.hide()
	await shop._modifier_input(click,0)
	await get_tree().create_timer(.36).timeout
	ctrl.set_process(false)
	ctrl._start_drag(0,true)
	var host := ctrl._slot_items[0]
	var start := ctrl._inventory_slots[0].get_global_rect().get_center()
	var end := ctrl._face_center(host,2)
	var tween := create_tween()
	tween.tween_method(func(t: float):
		ctrl._drag_icon.position=start.lerp(end-Vector2(15,10),t)+Vector2.UP*sin(t*PI)*55-ctrl._drag_icon.pivot_offset
	,0.0,1.0,0.72).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await tween.finished
	await ctrl._finish_drag(false,end)
	ctrl.set_process(true)
	await get_tree().create_timer(0.68).timeout
	card.show_info(ctrl._face_center(host,0),shop._get_scale_factor(),ElementInventory.find_element(&"fire"),b,0,false)
	await get_tree().create_timer(1.55).timeout
	card.hide()
	await ctrl._on_upgrade_pressed()
	await get_tree().create_timer(0.38).timeout
	await shop._on_continue_pressed()
	while game._shop_transition_in_progress: await get_tree().process_frame
	await get_tree().create_timer(0.86).timeout
	get_tree().quit()
