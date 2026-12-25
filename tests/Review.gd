extends Node
var shop
func snap(key: String) -> void:
	await RenderingServer.frame_post_draw
	var file := "user://reb_rood_"+key+".png"
	get_viewport().get_texture().get_image().save_png(file)
	print("FRAME ",key)

func _ready() -> void:
	seed(345)
	RunSession.start_new_run()
	var game = load("res://game/scenes/Game.tscn").instantiate()
	await get_tree().process_frame
	get_tree().root.add_child(game)
	get_tree().current_scene=game
	await get_tree().process_frame
	while game.hatching or not game.wave_manager.is_wave_running: await get_tree().process_frame
	game.forage.dismiss()
	await get_tree().create_timer(0.85).timeout
	for idx in 4:
		StatGainNotification.spawn(game,game.queen.global_position+Vector2((idx-1.5)*137,-76),MutationSockets.PARAMETERS[idx],MutationSockets.STEP[idx])
	await get_tree().create_timer(0.28).timeout
	await snap("combat")
	var inv: Array[StringName]=[&"web"]
	var board: Array[StringName]=[&"fire",&"", &"slime",&"", &"", &"", &"", &"spark"]
	RunSession.coins=99
	for id in [&"fire",&"slime",&"web",&"spark"]: ElementInventory.purchase(ElementInventory.find_element(id))
	RunSession.set_meta(ElementInventory.ORDER_KEY,[0,2,7,1,3,4,6,5])
	ElementInventory.set_mutation_slot_state(inv,board,3)
	var a := MutationSockets.roll(1)
	a.parameter=&"damage"
	a.value=1
	var b := a.duplicate()
	b.kind="double"
	b.tier=1
	var c := b.duplicate()
	c.kind="feed"
	RunSession.mutation_sockets.attachments[&"fire"]={0:b,2:a,4:c}
	RunSession.coins=37
	game.wave_manager._finish_wave()
	while not is_instance_valid(game._shop_instance) or game._shop_instance._busy: await get_tree().process_frame
	shop=game._shop_instance
	shop.set_process(false)
	await snap("shop")
	shop._inspect.show_info(get_viewport().get_visible_rect().size*Vector2(0.75,0.36),shop._get_scale_factor(),ElementInventory.find_element(&"curse"),{},-1,true)
	await get_tree().create_timer(0.24).timeout
	await snap("card")
	shop._inspect.show_info(get_viewport().get_visible_rect().size*Vector2(0.28,0.17),shop._get_scale_factor(),ElementInventory.find_element(&"fire"),b,0,false)
	await get_tree().create_timer(0.24).timeout
	await snap("pair")
	get_tree().quit()
