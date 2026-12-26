class_name MutationTotals
extends Control
var labels := {}
var titles: Array[Label] = []
var previous := {}
var anim := {}
func setup(_font: Font) -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	size = Vector2(400,148)
	for i in 6:
		var key: StringName = MutationSockets.PARAMETERS[i]
		var p := Vector2(8+129*(i%3),12+63*floori(i/3.0))
		var icon := TextureRect.new()
		icon.texture = ModifierTile.ICONS[key]
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		icon.position = p+Vector2(2,10)
		icon.size = Vector2.ONE*33
		icon.pivot_offset = icon.size*0.5
		icon.mouse_filter = MOUSE_FILTER_IGNORE
		add_child(icon)
		var idle := icon.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
		idle.tween_property(icon,"rotation",0.05,1.6+i*0.08)
		idle.tween_property(icon,"rotation",-0.05,1.6+i*0.08)
		for j in 2:
			var l := Label.new()
			l.position = p+Vector2(36,21 if j else 2)
			l.size = Vector2(88,37 if j else 21)
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			l.pivot_offset = l.size*0.5
			l.mouse_filter = MOUSE_FILTER_IGNORE
			add_child(l)
			BroodUI.style(l,23 if j else 13)
			if j: labels[key] = l
			else:
				titles.append(l)
				l.text = LocaleManager.text("STAT"+str(i)) if i<4 else Genes.STATS[i]
				l.modulate = BroodUI.RIM
	refresh()

func refresh() -> void:
	var v := MutationSockets.current()
	if &"twins" in ElementInventory.get_game_slot_ids(): v.summon_rate*=3 if RunSession.family.evo(5) else 2
	var g:=RunSession.family
	v.damage=roundi(g.steady_damage(v.damage))
	v.dodge=g.dodge()
	v.haste=roundi((100.+v.haste+(10 if g.has("butterfly") else 0))*(.75 if g.has("heavy") else 1.)-100.)
	v.summon_rate=roundi(v.summon_rate/g.interval(false))
	if g.has("hunger"): v.health_regen=0
	if g.has("honey"): v.health_regen=roundi(v.health_regen*1.2)
	if g.has("glutton"): v.health_regen*=2
	for k in labels:
		var l: Label = labels[k]
		l.text = str(v[k])+("%" if k in [&"dodge",&"haste"] else "")
		var fs := 26
		while fs>13 and BroodUI.FONT.get_string_size(l.text,0,-1,fs).x>85: fs-=1
		BroodUI.style(l,fs)
		var diff := float(v[k])-float(previous.get(k,v[k]))
		if is_zero_approx(diff): continue
		if anim.has(k): anim[k].kill()
		l.modulate = BroodUI.change(diff)
		var tw := l.create_tween()
		anim[k] = tw
		tw.tween_property(l,"scale",Vector2.ONE*1.1,0.11)
		tw.tween_property(l,"scale",Vector2.ONE,0.25).set_trans(Tween.TRANS_SINE)
		tw.tween_property(l,"modulate",Color.WHITE,0.35).set_delay(0.82)
	previous=v

func reward(_delta: Dictionary) -> void:
	refresh()
	Foley.cue("gain")

func _retranslate_interface() -> void:
	for i in titles.size(): titles[i].text = LocaleManager.text("STAT"+str(i)) if i<4 else Genes.STATS[i]
	refresh()
