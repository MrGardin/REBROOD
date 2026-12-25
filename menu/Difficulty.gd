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
		card.draw.connect(_paint.bind(card,i))
		var pet := preload("res://mutations/Hatchling.gd").new()
		pet.manual=true
		pet.preview=true
		pet.dress(MASKS[i])
		pet.position=Vector2(90,132)
		pet.scale=Vector2.ONE*.33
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
		doll.scale=Vector2.ONE*(.33+item.lift*.032)

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO,size),Color("201624"))

func _heading() -> void:
	U.text(board,Rect2(221,20,790,76),LocaleManager.text("DIFFICULTY"),46,Color("ffdda0"))
	U.text(board,Rect2(146,659,940,36),LocaleManager.text("LEVEL_RULE"),19,Color("f4c9ca"))

func _paint(c: Button, i: int) -> void:
	var dy := 4. if c.button_pressed else -2.*float(c.lift)
	c.draw_set_transform(Vector2(0,dy))
	c.draw_style_box(U.box(Color("271d33b9"),Color("ffce9470"),16,2),Rect2(164,68,185,153))
	U.text(c,Rect2(17,10,334,49),str(i+1)+"   "+LocaleManager.text("MODE"+str(i)),30,Color("fff0bc"))
	var lines := [LocaleManager.text("ENEMY_HP") % B.HP[i],LocaleManager.text("ENEMY_HIT") % B.HIT[i],
		LocaleManager.text("ENEMY_PACE") % B.SPEED[i],LocaleManager.text("ZONE_GOAL") % [B.goal(1,i+1),B.goal(16,i+1)]]
	for j in 4:
		U.text(c,Rect2(172,76+34*j,169,32),lines[j],19,U.UP if j==3 else U.PAPER)

func _layout() -> void:
	var k := minf(size.x/DESIGN.x,size.y/DESIGN.y)
	board.scale=Vector2.ONE*k
	board.position=((size-DESIGN*k)*.5).round()
	queue_redraw()

func choose(level: int) -> void:
	if leaving: return
	leaving=true
	RunSession.start_new_run(level)
	get_tree().change_scene_to_file("res://game/scenes/Game.tscn")

func _close_guide() -> void:
	if not leaving:
		leaving=true
		get_tree().change_scene_to_file("res://menu/Title.tscn")
