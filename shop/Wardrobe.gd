extends Control
## The picker keeps references to live items. Confirming revalidates ownership.
const W = preload("res://menu/Widgets.gd")
const U = preload("res://scripts/BroodUI.gd")
const HAT = preload("res://art/winter/hat.png")
const CROWN = preload("res://art/queen/crown.svg")
const ORNAMENT = preload("res://art/winter/bauble.png")
const DESIGN := Vector2(844,528)
const PAGE := 8
var slots: MutationSlotsController
var board := Control.new()
var index := -1
var page := 0
var by_stat:=false
var reverse_order:=false
var options: Array[Dictionary]=[]
var portrait := preload("res://scripts/QueenPortrait.gd").new()
var actions := Control.new()
var time := 0.

func _ready() -> void:
	hide()
	add_to_group("outfit_picker")
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(board)
	board.size=DESIGN
	board.draw.connect(_paint)
	board.add_child(portrait)
	board.add_child(actions)
	actions.size=DESIGN
	actions.mouse_filter=MOUSE_FILTER_IGNORE
	resized.connect(layout)
	layout()

func layout() -> void:
	var k := minf(size.x/936.,size.y/640.)
	board.scale=Vector2.ONE*k
	board.position=((size-DESIGN*k)*.5).round()
	queue_redraw()

func open(slot := -1) -> void:
	index=slot
	page=0
	show()
	_refresh()
	Foley.cue("open")

func close() -> void:
	hide()
	options.clear()

func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed:
		accept_event()
		if e.button_index==MOUSE_BUTTON_RIGHT or not board.get_global_rect().has_point(e.position):
			close()

func _process(dt: float) -> void:
	if not visible: return
	time+=dt
	if portrait.visible:
		var phase:=fmod(time,6.)
		var mood:=&"wink" if phase>4.6 and phase<5.05 else (&"joy" if phase>2. and phase<2.75 else &"calm")
		portrait.present(time,Vector2(221,232),259,.018*sin(time*2.),Vector2(.48,.02),mood)

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO,size),Color("110a1dc4"))

func _paint() -> void:
	W.relief(board,Rect2(Vector2.ZERO,DESIGN),Color("633950"),U.RIM,31,10)
	board.draw_style_box(U.box(Color("2a1c36"),Color("af7364"),24,2),Rect2(17,18,810,491))
	var title := LocaleManager.text("WARDROBE" if index<0 else "PICK_ORB")
	U.text(board,Rect2(79,27,686,61),title,34,Color("ffdf9b"))
	if index<0:
		U.stamp(board,ORNAMENT,Rect2(48,366,53,53))
		U.text(board,Rect2(108,365,680,43),LocaleManager.text("BONUS" if RunSession.owned_hats.has(&"winter") else "LOCKED_HAT"),21)
		U.text(board,Rect2(53,408,738,39),LocaleManager.text("PERKS"),20,U.UP)
	else:
		U.text(board,Rect2(46,68,752,32),LocaleManager.text("COPY_RULE"),20,U.UP)
		if options.is_empty():
			U.stamp(board,ORNAMENT,Rect2(338,136,168,168))
			U.text(board,Rect2(66,324,712,53),LocaleManager.text("NO_ORB"),23)
		if options.size()>PAGE:
			U.text(board,Rect2(232,447,81,47),"%d / %d"%[page+1,ceili(options.size()/float(PAGE))],18)

func _refresh() -> void:
	for child in actions.get_children():
		actions.remove_child(child)
		child.queue_free()
	portrait.visible=index<0
	board.queue_redraw()
	var back:=W.make(actions,Rect2(321,450,202,44),"Back",W.WALNUT,19,"",close)
	back.caption=LocaleManager.text("BACK")
	back.grab_focus()
	if index<0:
		for i in 2:
			var key: StringName=[&"crown",&"winter"][i]
			var locked := i==1 and not RunSession.owned_hats.has(key)
			var active := key==RunSession.outfit
			var b:=W.make(actions,Rect2(413,126+i*114,360,92),key,W.GREEN if active else W.OCEAN,22,"",_wear.bind(key))
			_hat_label(b,i,active)
			if locked:
				b.disabled=true
				b.focus_mode=FOCUS_NONE
				b.mouse_default_cursor_shape=CURSOR_ARROW
				b.modulate=Color("afa2af")
				W.picture_on(b,"Lock",Rect2(68,47,39,39),preload("res://art/shop/icon_lock.png"))
		return
	options=slots.copy_options()
	if not options.is_empty():
		options.sort_custom(_precedes)
		for i in 2:
			var active:=by_stat==(i==1)
			var key: String=["BY_RARITY","BY_STAT"][i]
			var button:=W.make(actions,Rect2(109+321*i,105,305,34),key,W.GREEN if active else W.OCEAN,17,"",_sort.bind(i==1))
			button.caption=LocaleManager.text(key)
			if active: button.symbol="ascending" if reverse_order else "descending"
	page=clampi(page,0,maxi(0,ceili(options.size()/float(PAGE))-1))
	for i in mini(PAGE,options.size()-page*PAGE):
		var choice := options[page*PAGE+i]
		var pos := Vector2(49+380*(i%2),152+72*floori(i/2.))
		var btn:=W.make(actions,Rect2(pos,Vector2(364,61)),"Source"+str(i),Color("513856"),18,"",_choose.bind(choice.record))
		_source_label(btn,choice)
		if i==0: btn.grab_focus()
	if page>0:
		W.make(actions,Rect2(161,450,61,44),"Prev",W.OCEAN,24,"left",_page.bind(-1))
	if (page+1)*PAGE<options.size():
		W.make(actions,Rect2(626,450,61,44),"Next",W.OCEAN,24,"right",_page.bind(1))

func _hat_label(b: Button,i: int,active: bool) -> void:
	W.picture_on(b,"HatArt",Rect2(14,9,90,73),HAT if i else CROWN)
	W.label_on(b,"HatName",Rect2(106,16,237,58),LocaleManager.text("WINTER" if i else "CROWN"),23,U.UP if active else U.PAPER)

func _source_label(b: Button,choice: Dictionary) -> void:
	var record: Dictionary=choice.record
	var param := LocaleManager.text("GAIN"+str(MutationSockets.PARAMETERS.find(record.parameter)))
	var grade := LocaleManager.text("GRADE"+str(record.tier))
	var source := LocaleManager.text("BAG_SOURCE" if choice.id==&"" else "TITLE_"+choice.id)
	var amount := int(record.value)+float(record.growth)/10.
	W.picture_on(b,"Orb",Rect2(11,7,51,51),ModifierTile.glyph(record))
	W.label_on(b,"Stat",Rect2(66,6,282,27),param+"  +"+U.num(amount),19)
	W.label_on(b,"Source",Rect2(66,32,282,25),"%s  •  %s  %d"%[grade,source,choice.slot],16,MutationSockets.TINT[record.tier])

func _wear(key: StringName) -> void:
	RunSession.wear(key)
	_refresh()

func _sort(stat: bool) -> void:
	reverse_order=not reverse_order if by_stat==stat else false
	by_stat=stat
	page=0
	_refresh()
	actions.get_node("BY_STAT" if by_stat else "BY_RARITY").grab_focus()

func _precedes(a: Dictionary,b: Dictionary) -> bool:
	var x: Dictionary=a.record
	var y: Dictionary=b.record
	var i:=MutationSockets.PARAMETERS.find(x.parameter)
	var j:=MutationSockets.PARAMETERS.find(y.parameter)
	if by_stat and i!=j: return i>j if reverse_order else i<j
	if x.tier!=y.tier: return x.tier<y.tier if reverse_order and not by_stat else x.tier>y.tier
	if i!=j: return i<j
	if x.value!=y.value: return x.value>y.value
	if x.growth!=y.growth: return x.growth>y.growth
	if a.id!=b.id: return str(a.id)<str(b.id)
	return a.slot<b.slot

func _page(direction: int) -> void:
	page+=direction
	_refresh()

func _choose(record: Dictionary) -> void:
	if slots.copy_orb(index,record): close()
	else: _refresh()

func _retranslate_interface() -> void:
	if visible: _refresh()
