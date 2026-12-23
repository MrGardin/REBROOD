extends Control
const W = preload("res://menu/Widgets.gd")
const STORE := "https://store.steampowered.com/app/5043030"
const DESIGN := Vector2(1232,706)
var canvas := Control.new()
var buttons := {}
var art := preload("res://menu/Nursery.gd").new()

func _ready() -> void:
	add_to_group("title_screen")
	Score.switch("title")
	add_child(canvas)
	canvas.size = DESIGN
	canvas.add_child(art)
	buttons.START = W.make(canvas,Rect2(342,461,548,65),"Start",W.GREEN,34,"play",_start)
	buttons.SETTINGS = W.make(canvas,Rect2(342,541,320,56),"Options",W.COPPER,25,"settings",LocaleManager.settings)
	buttons.QUIT = W.make(canvas,Rect2(674,541,216,56),"Quit",W.BERRY,25,"quit",Score.shutdown)
	buttons.STEAM = W.make(canvas,Rect2(393,616,446,50),"Steam",W.OCEAN,21,"steam",_store)
	_retranslate_interface()
	resized.connect(_layout)
	_layout()
	add_child(preload("res://scripts/ScanlineOverlay.gd").new())
	buttons.START.grab_focus()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO,size),Color("211824"))

func _layout() -> void:
	var k := minf(size.x/DESIGN.x,size.y/688.0)
	canvas.scale = Vector2.ONE*k
	canvas.position = ((size-DESIGN*k)*.5).round()

func _retranslate_interface() -> void:
	for key in buttons:
		buttons[key].caption = LocaleManager.text(key)
		buttons[key].queue_redraw()

func _store() -> void:
	if OS.shell_open(STORE) != OK:
		DisplayServer.clipboard_set(STORE)
		buttons.STEAM.caption = LocaleManager.text("COPIED")
		buttons.STEAM.queue_redraw()

func _start() -> void:
	if LocaleManager._menu.visible: return
	RunSession.start_new_run()
	get_tree().change_scene_to_file("res://game/scenes/Game.tscn")
