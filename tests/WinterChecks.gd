extends Node
const B = preload("res://game/scripts/Balance.gd")
var failures := 0
var assertions := 0

func check(ok: bool, label: String) -> void:
	assertions+=1
	if not ok:
		failures+=1
		push_error(label)

func click(c: Control) -> void:
	var where := c.get_global_rect().get_center()
	var move := InputEventMouseMotion.new()
	move.position=where
	get_viewport().push_input(move,true)
	for down in [true,false]:
		var e := InputEventMouseButton.new()
		e.position=where
		e.pressed=down
		e.button_index=MOUSE_BUTTON_LEFT
		get_viewport().push_input(e,true)

func _ready() -> void:
	await get_tree().process_frame
	var board=load("res://menu/Difficulty.tscn").instantiate()
	get_tree().root.add_child(board)
	get_tree().current_scene=board
	await get_tree().process_frame
	check(board.cards.size()==6,"six difficulties")
	click(board.cards[5])
	await get_tree().scene_changed
	var game=get_tree().current_scene
	while game.hatching or not game.wave_manager.is_wave_running: await get_tree().process_frame
	check(RunSession.difficulty==6 and game.forage.need==70,"last difficulty")
	game.forage.dismiss()
	var robot=game.enemy_spawner.deploy(0,0,game.queen.global_position+Vector2.RIGHT*450.)
	check(robot.runtime_stats.max_health>=136 and robot.runtime_stats.damage>=49,"tougher enemies")
	RunSession.robots_destroyed=4
	var stats: QueenRuntimeStats=game._get_queen_stats()
	stats.set_health(103)
	RunSession.coins=27
	RunSession.prize_wave=1
	game.wave_manager._finish_wave()
	while not game._shop_instance or game._shop_instance._busy: await get_tree().process_frame
	var shop=game._shop_instance
	var ctrl: MutationSlotsController=shop._slots_controller
	check(RunSession.receipt.hp==51 and RunSession.coins==40,"pay pre-heal kills, HP, quest and savings")
	shop.machine.spin()
	while shop.machine.visible: await get_tree().process_frame
	var pet=shop._podium_grublet.get_node("Hatchling")
	var queen=game.queen.get_node("Visual").doll
	check(pet.cap.visible and queen.hat.texture==pet.cap.texture,"both wear hats")
	for mask in 128:
		pet.dress(mask)
		check(pet.cap.visible and pet.cap.scale.x>0 and pet.cap.position.is_finite(),"cap "+str(mask))
	pet.dress(0)
	click(shop.wardrobe_button)
	check(shop.wardrobe.visible,"open wardrobe by click")
	click(shop.wardrobe.actions.get_node("crown"))
	check(RunSession.outfit==&"crown" and not pet.cap.visible and queen.hat.texture==queen.CROWN,"crown toggle")
	check(RunSession.owned_hats.size()==1 and RunSession.mutation_sockets.loose[0].kind=="copy","keeps bonus")
	click(shop.wardrobe.actions.get_node("Back"))
	click(ctrl._inventory_slots[0])
	check(shop.wardrobe.visible and shop.wardrobe.options.is_empty(),"empty chooser")
	shop.wardrobe.close()
	var original := {"kind":"gain","parameter":&"max_health","tier":2,"value":9,"growth":9}
	var feed := {"kind":"feed","parameter":&"damage","tier":1,"value":1,"growth":0}
	ctrl.receive_prizes([original,feed])
	check(not ctrl.copy_orb(0,original.duplicate()) and not ctrl.copy_orb(0,feed),"forged and special rejected")
	await shop._purchase_element(0)
	var slot: int=ElementInventory.unlock_order()[0]
	ctrl._start_drag(3,true)
	await ctrl._finish_drag(false,ctrl._slots[slot].get_global_rect().get_center())
	ctrl._start_drag(1,true)
	await ctrl._finish_drag(false,ctrl._face_center(ctrl._slot_items[slot],0))
	check(ctrl.copy_options().size()==1 and ctrl.copy_options()[0].id!=&"","attached source")
	click(ctrl._inventory_slots[0])
	check(shop.wardrobe.visible,"select from inventory")
	if shop.wardrobe.actions.has_node("Source0"):
		click(shop.wardrobe.actions.get_node("Source0"))
	var copy: Dictionary=RunSession.mutation_sockets.loose[0]
	check(copy==original and not is_same(copy,original) and not shop.wardrobe.visible,"copy epic HP from mutation")
	check(not ctrl.copy_orb(0,original),"single use")
	shop.wardrobe.close()
	RunSession.coins=1
	var before:=ElementInventory.get_owned_ids()
	await shop._purchase_element(1)
	await ctrl._on_upgrade_pressed()
	var e:=InputEventMouseButton.new()
	e.pressed=true
	e.button_index=MOUSE_BUTTON_LEFT
	await shop._modifier_input(e,0)
	check(RunSession.coins==1 and ElementInventory.get_owned_ids()==before and ctrl._unlocked_count==3 and shop._modifier_cards[0].visible,"unaffordable")
	await shop._on_reset_pressed()
	check(RunSession.coins==0 and shop.reset_cost==2,"reroll")
	await shop._on_reset_pressed()
	check(RunSession.coins==0 and shop.reset_cost==2,"no unpaid reroll")
	game.queue_free()
	await get_tree().process_frame
	print("WINTER CHECKS ",assertions," failures=",failures)
	Score.shutdown(1 if failures else 0)
