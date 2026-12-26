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
	for i in range(1,6):
		var card: Button=board.cards[i]
		check(card.disabled and card.has_node("Lock") and card.focus_mode==Control.FOCUS_NONE,"locked")
		click(card)
		board.choose(i+1)
		check(not board.leaving,"locked mode guard")
	check(board.cards[0].get_node("Mode").text.contains(LocaleManager.text("MODE0")),"difficulty title")
	click(board.cards[0])
	await get_tree().scene_changed
	var game=get_tree().current_scene
	game.forage.forced=0
	while game.hatching or not game.wave_manager.is_wave_running: await get_tree().process_frame
	check(RunSession.difficulty==1 and game.forage.need==60,"base difficulty")
	game.forage.dismiss()
	var robot=game.enemy_spawner.deploy(0,0,game.queen.global_position+Vector2.RIGHT*450.)
	check(robot.runtime_stats.max_health==96 and robot.runtime_stats.damage==43,"base enemies")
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
	check(pet.cap.visible and queen.winter_hat.visible and not queen.hat.visible and queen.winter_hat.texture==pet.cap.texture,"both wear hats")
	var before_swing: Vector2=queen.winter_hat.pom_motion
	queen.winter_hat.sway(1.7,2.,.7,.1)
	check(not before_swing.is_equal_approx(queen.winter_hat.pom_motion),"pompom swing")
	check(RunSession.award_hat().is_empty(),"cannot replay a settled spin")
	for mask in 128:
		pet.dress(mask)
		check(pet.cap.visible and pet.cap.scale.x>0 and pet.cap.position.is_finite(),"cap "+str(mask))
	pet.dress(0)
	click(shop.wardrobe_button)
	check(shop.wardrobe.visible,"open wardrobe by click")
	for key in ["winter","crown"]:
		var btn=shop.wardrobe.actions.get_node("Pick1" if key=="winter" else "Pick0")
		check(btn.get_node("Title").text.length()>0 and btn.has_node("Art"),"wardrobe label")
	click(shop.wardrobe.actions.get_node("Pick0"))
	click(shop.wardrobe.actions.get_node("Apply"))
	check(RunSession.outfit==&"crown" and not pet.cap.visible and queen.hat.texture==queen.CROWN,"crown toggle")
	check(RunSession.owned_hats.size()==1 and RunSession.mutation_sockets.loose[0].kind=="copy","keeps bonus")
	check(not shop.wardrobe.visible,"apply returns to shop")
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
	var common: Dictionary={"kind":"gain","parameter":&"damage","tier":0,"value":1,"growth":0}
	ctrl.receive_prizes([common])
	click(ctrl._inventory_slots[0])
	check(shop.wardrobe.visible,"select from inventory")
	check(shop.wardrobe.options[0].record.tier==2,"rarity descending")
	click(shop.wardrobe.actions.get_node("BY_STAT"))
	check(shop.wardrobe.options[0].record.parameter==&"damage","sort by parameter")
	click(shop.wardrobe.actions.get_node("BY_STAT"))
	check(shop.wardrobe.options[0].record.parameter==&"max_health","reverse parameter")
	click(shop.wardrobe.actions.get_node("BY_RARITY"))
	check(shop.wardrobe.options[0].record.tier==2,"return to rarity")
	if shop.wardrobe.actions.has_node("Source0"):
		check(shop.wardrobe.actions.get_node("Source0/Title").text.contains("+9"),"copy label")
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
