class_name MutationTotals
extends Control
var labels := {}
func setup(font: Font) -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	size = Vector2(400,148)
	for i in 4:
		var key: StringName = MutationSockets.PARAMETERS[i]
		var p := Vector2(15+190*(i%2),13+61*floori(i/2.0))
		var icon := TextureRect.new()
		icon.texture = ModifierTile.ICONS[key]
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.position = p+Vector2(0,6)
		icon.size = Vector2.ONE*47
		icon.mouse_filter = MOUSE_FILTER_IGNORE
		add_child(icon)
		for j in 2:
			var l := Label.new()
			l.add_theme_font_override("font",font)
			l.add_theme_font_size_override("font_size",16 if j==0 else 27)
			l.add_theme_color_override("font_color",Color("e2bc81") if j==0 else Color("fff5da"))
			l.add_theme_constant_override("outline_size",4)
			l.position = p + Vector2(47,0 if j==0 else 19)
			l.size = Vector2(129,21 if j==0 else 35)
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			l.pivot_offset = l.size*0.5
			l.mouse_filter = MOUSE_FILTER_IGNORE
			add_child(l)
			if j==0: l.text = MutationSockets.NAMES[i]
			else: labels[key] = l
	refresh()

func refresh() -> void:
	var v := MutationSockets.current()
	var twins: bool = &"twins" in ElementInventory.get_game_slot_ids()
	for k in labels:
		var rate: bool = k==&"summon_rate" and twins
		labels[k].text = String.num(v[k]*(2.0 if rate else 1.0),3)

func reward(delta: Dictionary) -> void:
	refresh()
	for k in delta:
		var l: Label = labels[k]
		l.scale = Vector2.ONE*1.28
		l.modulate = Color("acff76")
		var tw := create_tween().set_parallel().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(l,"scale",Vector2.ONE,0.43)
		tw.tween_property(l,"modulate",Color.WHITE,0.43)
		var gain := l.duplicate() as Label
		add_child(gain)
		gain.position = l.position
		var twins: bool = k==&"summon_rate" and &"twins" in ElementInventory.get_game_slot_ids()
		gain.text = "+"+String.num(delta[k]*(2.0 if twins else 1.0),3)
		gain.add_theme_font_size_override("font_size",20)
		gain.z_index = 8
		gain.position.y -= 22
		tw.tween_property(gain,"position:y",gain.position.y-22,0.63)
		tw.tween_property(gain,"modulate:a",0.0,0.25).set_delay(0.38)
		tw.chain().tween_callback(gain.queue_free)
