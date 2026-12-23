extends Node
func _ready() -> void:
	RunSession.start_new_run()
	var board := ColorRect.new()
	board.color=Color("201922")
	add_child(board)
	board.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var idx := 0
	for item in ElementInventory.get_catalog():
		add_card(idx,item,{})
		idx+=1
	for i in 6:
		var r := MutationSockets.roll(1)
		if i<4:
			r.parameter=MutationSockets.PARAMETERS[i]
			r.value=MutationSockets.STEP[i]
		else:
			r.tier=1
			r.kind="feed" if i==4 else "double"
		add_card(idx,null,r)
		idx+=1
	var legendary := MutationSockets.roll(10,true)
	legendary.parameter=&"damage"
	legendary.value=0.32
	add_card(idx,null,legendary)
	await get_tree().create_timer(0.26).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://reb_rood_cards.png")
	get_tree().quit()

func add_card(i: int, data: ElementData, r: Dictionary) -> void:
	var card := preload("res://shop/Inspect.gd").new()
	add_child(card)
	card.show_info(Vector2.ZERO,1.0,data,r,-1,true)
	card.position=Vector2(15+384*(i%5),floori(i/5.0)*270+(270-card.size.y)*0.5)
