extends Control
const W = preload("res://menu/Widgets.gd")
const B = preload("res://game/scripts/Balance.gd")
const U = preload("res://scripts/BroodUI.gd")
const DESIGN := Vector2(1232,706)
const COLORS := ["357765","346887","69508e","974957","a44734","652c50"]
const MASKS := [0,1,10,17,77,95]
var board := Control.new()
var cards: Array[Button] = []
var leaving := false

func _ready() -> void:
	add_to_group("title_screen")
	add_child(board)
	board.size=DESIGN
	board.draw.connect(_heading)
	var back := W.make(board,Rect2(37,32,164,52),"Return",W.WALNUT,22,"",_close_guide)
	back.caption=LocaleManager.text("BACK")
	for i in 6:
		var pos := Vector2(38+(i%3)*394,121+floori(i/3.)*274)
		var card := W.make(board,Rect2(pos,Vector2(368,247)),"Level"+str(i+1),Color(COLORS[i]),20,"",choose.bind(i+1))
		if i>0:
			card.disabled=true
			card.focus_mode=FOCUS_NONE
			card.mouse_default_cursor_shape=CURSOR_ARROW
			card.mouse_filter=MOUSE_FILTER_IGNORE
			card.face=card.face.darkened(.35)
		_content(card,i)
		var pet := preload("res://mutations/Hatchling.gd").new()
		pet.manual=true
		pet.preview=true
		pet.dress(MASKS[i])
		pet.position=Vector2(66,144)
		if i>0: pet.modulate=Color("b5a6bc")
		pet.scale=Vector2.ONE*.245
		card.add_child(pet)
		cards.append(card)
	cards[0].grab_focus()
	resized.connect(_layout)
	_layout()
	add_child(preload("res://scripts/ScanlineOverlay.gd").new())

func _process(dt: float) -> void:
	for item in cards:
		var doll = item.get_node("Hatchling")
		doll.running=item.lift*.82
		doll.animate(dt)
		doll.scale=Vector2.ONE*(.245+item.lift*.032)

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO,size),Color("201624"))

func _heading() -> void:
	U.text(board,Rect2(221,20,790,76),LocaleManager.text("DIFFICULTY"),46,Color("ffdda0"))

func _content(c: Button, i: int) -> void:
	var title:=LocaleManager.text("MODE"+str(i))
	W.label_on(c,"Mode",Rect2(14,11,340,48),title,29,Color("ffe1ac") if i==0 else Color("e2c8be"))
	var inlay:=Panel.new()
	inlay.mouse_filter=MOUSE_FILTER_IGNORE
	inlay.add_theme_stylebox_override("panel",U.box(Color("25192d9f"),Color("ffce9466"),17,2))
	inlay.position=Vector2(127,66)
	inlay.size=Vector2(229,159)
	c.add_child(inlay)
	if i>0:
		W.picture_on(c,"Lock",Rect2(209,82,100,95),preload("res://art/shop/icon_lock.png"))
		W.label_on(c,"Locked",Rect2(174,178,170,34),LocaleManager.text("MODE_LOCKED"),20,Color("f4d7b6"))
		return
	var icons := [ModifierTile.ICONS.max_health,ModifierTile.ICONS.damage,ModifierTile.ICONS.haste,ModifierTile.ICONS.quests]
	var values := [str(B.HP[i])+"%",str(B.HIT[i])+"%",str(B.SPEED[i])+"%",LocaleManager.text("TASK_TIER"+str(i))]
	for j in 4:
		var y := 72+37*j
		var badge:=W.picture_on(c,"Badge"+str(j),Rect2(132,y,32,32),icons[j])
		badge.mouse_filter=Control.MOUSE_FILTER_PASS
		badge.tooltip_text=LocaleManager.text(["ENEMY_HP","ENEMY_HIT","ENEMY_PACE","QUESTS"][j]).replace("%d%%","").strip_edges()
		W.label_on(c,"Stat"+str(j),Rect2(165,y,116,34),LocaleManager.text("DSTAT"+str(j)),14,U.PAPER)
		W.label_on(c,"Detail"+str(j),Rect2(280 if j<3 else 251,y,71 if j<3 else 99,34),values[j],18 if j<3 else 15,U.UP if j==3 else U.PAPER)

func _layout() -> void:
	var k := minf(size.x/DESIGN.x,size.y/DESIGN.y)
	board.scale=Vector2.ONE*k
	board.position=((size-DESIGN*k)*.5).round()
	queue_redraw()

func choose(level: int) -> void:
	if leaving or level!=1: return
	leaving=true
	RunSession.start_new_run(level)
	get_tree().change_scene_to_file("res://game/scenes/Game.tscn")

func _close_guide() -> void:
	if not leaving:
		leaving=true
		get_tree().change_scene_to_file("res://menu/Title.tscn")
