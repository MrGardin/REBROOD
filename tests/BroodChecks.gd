extends Node
const Style = preload("res://mutations/Styles.gd")
const Art = preload("res://mutations/BroodArt.gd")
var tests := 0
var errors := 0

func check(ok: bool, label: String) -> void:
	tests += 1
	if not ok:
		errors += 1
		push_error(label)

func _ready() -> void:
	await get_tree().process_frame
	RunSession.start_new_run()
	RunSession.set_meta(ElementInventory.ORDER_KEY,[0,1,2,3,4,5,6,7])
	for id in Style.IDS: ElementInventory.purchase(ElementInventory.find_element(id))
	RunSession.finish_wave(1,{})
	var shop = preload("res://shop/Shop.tscn").instantiate()
	shop.configure_embedded_shop(self)
	add_child(shop)
	var baby = preload("res://units/zergs/grublet/Grublet.tscn").instantiate()
	add_child(baby)
	var none: Array[StringName] = []
	var seen := {}
	for bit in Art.PILOT:
		var board: Array[StringName] = []
		for j in 7:
			if bit & (1<<j): board.append(Style.IDS[j])
		ElementInventory.set_mutation_slot_state(none,board,3)
		shop._update_podium_skin()
		baby.refresh_elements()
		var tex := Art.unit(bit)
		check(tex.get_size()==Vector2(500,500),"frame size")
		check(baby.visual.texture==tex and baby.brood.bits==bit,"live loadout "+str(bit))
		check(shop._podium_grublet.texture==tex and shop._twin.visible==(bit==32),"shop "+str(bit))
		check(not seen.has(tex),"unique skin")
		seen[tex]=true
		if bit==3:
			board.reverse()
			ElementInventory.set_mutation_slot_state(none,board,3)
			baby.refresh_elements()
			shop._update_podium_skin()
			check(baby.visual.texture==tex and shop._podium_grublet.texture==tex,"slot order")
		else:
			var egg := ElementInventory.find_element(board[0]).icon
			check(egg.get_size()==Vector2(500,500),"new egg")
	check(Art.cache.size()==8,"only the eight validated masks")
	check(Art.portrait(32)!=Art.unit(32),"twins in book")
	check(Style.form(5,null)==load("res://mutations/forms/005.png"),"legacy multi")
	check(Style.form(37,null)==Style.form(5,null),"legacy twin multi")
	ElementInventory.set_mutation_slot_state(none,none,3)
	baby.refresh_elements()
	shop._update_podium_skin()
	check(baby.visual.texture==Art.LARVA and shop._podium_grublet.texture==Art.LARVA,"unequip")
	baby.queue_free()
	shop.queue_free()
	await get_tree().process_frame
	print("BROOD CHECKS ",tests," failures=",errors)
	Score.shutdown(1 if errors else 0)
