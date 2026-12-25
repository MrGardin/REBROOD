extends Node
## Scripted presentation. The menu and shop use production controls.
func wait(s: float) -> void:
	await get_tree().create_timer(s).timeout

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	seed(192)
	await get_tree().process_frame
	get_viewport().warp_mouse(Vector2(9,9))
	var title = preload("res://menu/Title.tscn").instantiate()
	get_tree().root.add_child(title)
	get_tree().current_scene=title
	await wait(2.25)
	title.buttons.START.pressed.emit()
	await get_tree().scene_changed
	await get_tree().process_frame
	get_tree().current_scene.cards[0].pressed.emit()
	await get_tree().scene_changed
	var game = get_tree().current_scene
	await wait(2.9)
	game.forage.dismiss()
	LocaleManager.pause_game()
	await wait(1.5)
	LocaleManager.panel.get_node("SETTINGS").pressed.emit()
	await wait(1.2)
	LocaleManager.adjust(0,1)
	await wait(.98)
	LocaleManager.adjust(0,1)
	await wait(1.18)
	LocaleManager.adjust(0,1)
	await wait(.72)
	LocaleManager.back()
	await wait(.6)
	LocaleManager.resume()
	await wait(1.35)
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
	await wait(.5)
	LocaleManager._select_locale("en")
	card.show_info(target.get_global_rect().get_center(),shop._get_scale_factor(),shop._offered_elements[1],{},-1,true)
	await wait(1.55)
	LocaleManager._select_locale("zh_CN")
	card.show_info(target.get_global_rect().get_center(),shop._get_scale_factor(),shop._offered_elements[1],{},-1,true)
	await wait(1.55)
	card.hide()
	LocaleManager._select_locale("ru")
	await wait(.72)
	await shop._on_continue_pressed()
	while game._shop_transition_in_progress: await get_tree().process_frame
	await wait(2.15)
	Score.shutdown()
