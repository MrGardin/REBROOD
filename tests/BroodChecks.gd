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
	RunSession.coins=99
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
	check(Art.cache.size()==8,"reference set loads lazily")
	check(Art.portrait(32)!=Art.unit(32),"twins in book")
	check(Style.form(5,null)==load("res://mutations/forms/005.png"),"baked hybrid")
	check(Style.form(37,null)==Style.form(5,null),"shared twin hybrid")
	ElementInventory.set_mutation_slot_state(none,none,3)
	baby.refresh_elements()
	shop._update_podium_skin()
	check(baby.visual.texture==Art.LARVA and shop._podium_grublet.texture==Art.LARVA,"unequip")
	# Exercise every reachable style with eight available sockets.
	var fingerprints := {}
	for bits in 128:
		var board: Array[StringName]=[]
		for i in 7:
			if bits & (1<<i): board.append(Style.IDS[i])
		ElementInventory.set_mutation_slot_state(none,board,8)
		baby.refresh_elements()
		shop._update_podium_skin()
		var puppet = baby.visual.actor
		var card = shop._podium_grublet.get_node("Hatchling")
		check(puppet.mask==bits and card.mask==bits,"bits "+str(bits))
		check((baby.brood.bits if baby.brood else 0)==bits,"behavior "+str(bits))
		check(shop._twin.visible==bool(bits&32),"second sibling")
		check(puppet.body.texture==card.body.texture and puppet.body.texture!=null,"skin on podium")
		check(puppet.far.visible==bool(bits&1) and puppet.near.visible==bool(bits&1),"wing joints")
		if bits&1: _verify_hinges(puppet,bits)
		var picture := Art.unit(bits)
		check(picture.get_size()==Vector2(500,500) and baby.visual.texture==picture,"portrait "+str(bits))
		if not (bits & 32) or bits==32:
			var pixels := picture.get_image()
			var signature := hash(pixels.get_data())
			check(not fingerprints.has(signature),"duplicate portrait "+str(bits))
			fingerprints[signature]=true
			check(Rect2i(1,1,498,498).encloses(pixels.get_used_rect()),"cropped outline")
		for i in 7:
			if bits & (1<<i): puppet.react(1<<i)
		puppet.animate(.05)
		check(puppet.jaw.texture and puppet.eyes[0].texture and puppet.eyes[1].texture,"expression")
		if bits&6: check(puppet.jaw.texture==puppet.ROAR,"open mouth")
		puppet.expression(0,1,0)
		check(puppet.eyes[0].texture==puppet.LID,"blink")
	check(fingerprints.size()==65,"64 base forms and one single twin")
	var saved := MutationSockets.current().duplicate(true)
	var slots := ElementInventory.get_game_slot_ids()
	for j in 6:
		shop._start_pastime()
		var prop=shop._pastime
		prop.advance(.8)
		if prop.style==2:
			check(prop.turn>.4 and prop.turn<.6,"curled leaf at midpoint")
			await get_tree().process_frame
		prop.advance(.3)
		check(prop.visible and (prop.actor.reading>0 if prop.style==2 else prop.bites>0),"pastime")
		prop.advance(4.5)
		check(not prop.visible and not prop.active,"restored")
		check(saved==MutationSockets.current() and slots==ElementInventory.get_game_slot_ids(),"loadout preserved")
	shop._start_pastime()
	shop._pastime.advance(.97)
	shop._busy=true
	shop._process(.016)
	check(not shop._pastime.active and not shop._pastime.visible,"instant cancel on shop exit")
	baby.get_node("GrubletDeathEffect").play_death()
	check(not baby.visible and has_node("GrubletSlimeBurst"),"death cutout transferred")
	shop.queue_free()
	await get_tree().process_frame
	print("BROOD CHECKS ",tests," failures=",errors)
	Score.shutdown(1 if errors else 0)

func _verify_hinges(doll: Node2D, bits: int) -> void:
	var image: Image=doll.body.texture.get_image()
	var prev: float=doll.urge[0]
	for wing in [doll.far,doll.near]:
		var far: bool=wing==doll.far
		var points: Array=[Vector2(60,167),Vector2(106,154),Vector2(155,163)] if far else [Vector2(6,205)]
		check(wing.get_index()<doll.body.get_index(),"wing depth")
		for dash in [0.,.25,.5,.75,1.]:
			doll.urge[0]=dash
			for tick in 17:
				doll._flap(wing,doll.anchor.far if far else doll.anchor.near,tick*.125-1.,1. if far else -1.)
				for p in points:
					var q: Vector2=doll.body.transform.affine_inverse()*(wing.transform*(p+wing.offset-wing.texture.get_size()*.5))+Vector2(250,250)
					check(image.get_pixelv(Vector2i(q)).a>.75,"exposed wing root "+str(bits))
	doll.urge[0]=prev
