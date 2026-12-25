extends Control
## The claim is atomic. Reels only reveal pre-rolled records, never reroll them.
const W = preload("res://menu/Widgets.gd")
const UI = preload("res://scripts/BroodUI.gd")
const QUEEN = preload("res://art/units/zergs/queen1.png")
const EGG = preload("res://art/units/zergs/egg.png")
const GLINT = preload("res://art/shop/glint.svg")
const KNOB := Vector2(512,191)
const MINIMIZE := Rect2(154,438,215,47)
const STOP := [.76,1.18,1.63]
var queen := preload("res://scripts/QueenPortrait.gd").new()
var crest := Control.new()
var slots: MutationSlotsController
var results: Array[Dictionary] = []
var clock := 0.0
var elapsed := 0.0
var lever := 0.0
var grab_y := 0.0
var held := false
var expanded := true
var stopped := 0
var reels: Array[ModifierTile] = []

func _ready() -> void:
	add_to_group("mutation_drag")
	crest.mouse_filter = MOUSE_FILTER_IGNORE
	crest.position = Vector2(0,-50)
	crest.size = Vector2(490,170)
	crest.clip_contents = true
	add_child(crest)
	crest.add_child(queen)
	_pose_queen()
	for i in 3:
		var well := Control.new()
		well.position = Vector2(78+i*125,208)
		well.size = Vector2(114,112)
		well.clip_contents = true
		well.mouse_filter = MOUSE_FILTER_IGNORE
		add_child(well)
		var tile := ModifierTile.new()
		tile.setup({"tier":0,"parameter":MutationSockets.PARAMETERS[i],"kind":"gain"})
		tile.size = Vector2.ONE*86
		tile.position = Vector2(14,13)
		well.add_child(tile)
		reels.append(tile)
	get_viewport().size_changed.connect(layout)
	layout()

func layout() -> void:
	var screen := get_viewport_rect().size
	var k := minf(screen.x/1360,screen.y/768)
	size = Vector2(560,500) if expanded else Vector2(260,67)
	scale = Vector2.ONE*k
	position = ((screen-size*k)*.5 if expanded else Vector2(590,671)*k).round()
	crest.visible = expanded
	for tile in reels: tile.get_parent().visible = expanded
	queue_redraw()

func cancel_drag() -> void:
	held = false

func _notification(what: int) -> void:
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT: cancel_drag()

func _gui_input(e: InputEvent) -> void:
	if not results.is_empty(): return
	if e is InputEventMouseMotion and held:
		lever = clampf((e.position.y-grab_y)/122,0,1)
		if lever>=.78: spin()
	if not e is InputEventMouseButton or e.button_index!=MOUSE_BUTTON_LEFT: return
	accept_event()
	if e.pressed:
		if not expanded:
			if slots.is_busy: return
			expanded = true
			layout()
		elif MINIMIZE.has_point(e.position):
			expanded = false
			layout()
		elif e.position.distance_to(KNOB)<44:
			held = true
			grab_y = e.position.y
			Foley.cue("lift")
	elif held:
		held = false
		if absf(e.position.y-grab_y)<8 or e.position.y-grab_y>88: spin()

func spin() -> void:
	held = false
	if not expanded or slots.is_busy or not results.is_empty(): return
	results = RunSession.claim_spin()
	if results.is_empty(): return
	Foley.cue("deal")
	lever = 1

func _process(dt: float) -> void:
	if not visible: return
	clock += dt
	if expanded: _pose_queen()
	var point := get_local_mouse_position()
	var hot := not expanded or MINIMIZE.has_point(point) or point.distance_to(KNOB)<44
	mouse_default_cursor_shape = CURSOR_POINTING_HAND if hot else CURSOR_ARROW
	if not held: lever = move_toward(lever,0,dt*3.2)
	if not results.is_empty():
		elapsed += dt
		for i in range(stopped,3):
			var tile := reels[i]
			var remaining := float(STOP[i])-elapsed
			if remaining<=0:
				tile._record = results[i]
				tile.position.y = 13
				tile.bloom = 0
				tile.create_tween().tween_property(tile,"bloom",1.0,.52)
				stopped+=1
				Foley.cue("insert")
			else:
				var travel := remaining*7.5 + remaining*remaining*3.2
				tile.position.y = 13+110*(roundf(travel)-travel)
				tile._record.parameter = MutationSockets.PARAMETERS[(i+roundi(travel))%4]
				tile._record.tier = (i+floori(travel))%4
				tile.queue_redraw()
		if elapsed>=3.12:
			hide()
			expanded = false
			slots.receive_prizes(results)
			Foley.cue("collect")
			set_process(false)
	queue_redraw()

func _pose_queen() -> void:
	var mood := &""
	if stopped==3: mood = &"glee"
	elif held or not results.is_empty(): mood = &"wonder"
	var eye := Vector2(.87,.4) if held else Vector2((stopped-1)*.6,.73)
	var kick := .23*sin(clock*16.) if stopped==3 else -.32*lever
	queen.present(clock,Vector2(258,108.+3.*sin(clock*3.)),156.,.036*sin(clock*2.),eye,mood,kick)

func _draw() -> void:
	if not expanded:
		W.relief(self,Rect2(0,0,260,61),Color("784872"),UI.RIM,16,5)
		UI.stamp(self,QUEEN,Rect2(2,-4,64,64))
		UI.text(self,Rect2(66,0,183,61),LocaleManager.text("REELS"),21)
		return
	draw_rect(Rect2(-4000,-4000,8000,8000),Color("140f20a8"))
	# Brass crank and translucent jelly knob.
	var hub := Vector2(464,264)
	var tip := KNOB+Vector2(16*sin(lever*PI),lever*144)
	for band in [[UI.INK,24],[Color("ae673f"),16],[Color("ffe499"),7]]:
		draw_line(hub,tip,band[0],band[1],true)
	for layer in [[40,UI.INK],[34,Color("96522f")],[27,UI.RIM]]:
		draw_circle(hub,layer[0],layer[1],true,-1,true)
	for layer in [[32,UI.INK],[27,Color("9d3261")],[23,Color("fc6293")]]:
		draw_circle(tip,layer[0],layer[1],true,-1,true)
	draw_circle(tip-Vector2(8,10),8,Color("ffdbbe"),true,-1,true)
	if results.is_empty() and not held:
		var y := 252+9*sin(clock*6)
		draw_polyline(PackedVector2Array([Vector2(498,y),Vector2(514,y+14),Vector2(530,y)]),UI.RIM,6,true)
	W.relief(self,Rect2(31,126,447,286),Color("683c63"),UI.RIM,47,12)
	W.relief(self,Rect2(47,174,416,177),Color("402335"),Color("d19154"),25,5)
	for i in 3:
		var r := Rect2(72+i*125,202,125,125)
		draw_style_box(UI.box(Color("201728"),Color("995b62"),19,3),r.grow(-3))
		if i<stopped:
			var tint: Color = MutationSockets.TINT[results[i].tier]
			draw_style_box(UI.box(Color("391d34"),tint,10,2),Rect2(101+i*125,309,66,33))
			UI.text(self,Rect2(102+i*125,309,64,33),"+"+str(results[i].value),22,tint)
	for j in 14:
		var p := Vector2(76+j*27.6,188)
		var lit := int(clock*6+j)%4==0
		draw_circle(p,6,UI.INK,true,-1,true)
		draw_circle(p,4,Color("ffffc7") if lit else Color("da905d"),true,-1,true)
		if lit: draw_texture_rect(GLINT,Rect2(p-Vector2.ONE*11,Vector2.ONE*22),false)
	for x in [106,316]: UI.stamp(self,EGG,Rect2(x,57,91,100),5)
	W.relief(self,Rect2(84,120,342,55),W.GREEN,UI.RIM,17,5)
	UI.text(self,Rect2(98,120,314,55),LocaleManager.text("REELS"),32)
	var key := "PULL" if results.is_empty() else ("WON" if stopped==3 else "ROLLING")
	UI.text(self,Rect2(65,353,380,55),LocaleManager.text(key),27,UI.UP if stopped==3 else UI.PAPER)
	if results.is_empty():
		W.relief(self,MINIMIZE,W.WALNUT,UI.RIM,13,4)
		UI.text(self,MINIMIZE,LocaleManager.text("LATER"),21)
