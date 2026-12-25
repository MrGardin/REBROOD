extends Control
## Editor-only F6 picker. The game uses the regular wave, live enemies and reward.
## This scene never loads from Title and the tests directory is excluded from export.
const J=preload("res://game/quests/Tasks.gd")
const A=preload("res://game/quests/Illustration.gd")
const W=preload("res://menu/Widgets.gd")
var board:=Control.new()
var wave:=1
var label: Label
var started:=false
func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(board)
	board.size=Vector2(1260,704)
	label=W.label_on(board,"Stage",Rect2(393,19,474,76),"",34,BroodUI.RIM)
	W.make(board,Rect2(285,25,92,60),"Less",W.COPPER,23,"left",change.bind(-1))
	W.make(board,Rect2(885,25,92,60),"More",W.COPPER,23,"right",change.bind(1))
	for i in 11:
		var at:=Vector2(19+410*(i%3),117+142*floori(i/3.))
		var button:=W.make(board,Rect2(at,Vector2(392,124)),"Task"+str(i),W.GREEN if i%2==0 else W.OCEAN,23,"",launch.bind(i))
		W.picture_on(button,"Icon",Rect2(17,21,82,82),A.icon(J.MARKS[i]))
		W.label_on(button,"Job",Rect2(104,30,272,60),LocaleManager.text("JOB"+str(i)),23)
	var back:=W.make(board,Rect2(839,543,392,124),"Return",W.WALNUT,25,"",back_to_menu)
	back.caption=LocaleManager.text("BACK")
	resized.connect(_layout)
	change(0)
	_layout()
func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO,size),Color("241625"))
func _layout() -> void:
	var k:=minf(size.x/1260.,size.y/704.)
	board.scale=Vector2.ONE*k
	board.position=(size-board.size*k)*.5
func change(by: int) -> void:
	wave=1+posmod(wave-1+by,16)
	label.text=LocaleManager.text("RUN_WAVE")+"  "+str(wave)+" / 16"
func back_to_menu() -> void:
	get_tree().change_scene_to_file("res://menu/Title.tscn")
func launch(id: int) -> void:
	if started: return
	started=true
	RunSession.start_new_run()
	RunSession.current_wave=wave
	var game=preload("res://game/scenes/Game.tscn").instantiate()
	game.forage.forced=id
	get_tree().root.add_child(game)
	get_tree().current_scene=game
	hide()
	while not game.forage.intro: await get_tree().process_frame
	game.forage.forced=-1
	game.forage.last=id
	queue_free()
