extends Control
## Wave quest controller. The world layer owns the coverage mask.
const Cap = preload("res://game/quests/Cap.gd")
const UI = preload("res://scripts/BroodUI.gd")
signal completed
var queen: Node2D
var manager: WaveManager
var field := preload("res://game/quests/Territory.gd").new()
const J = preload("Tasks.gd")
const A = preload("Illustration.gd")
const Play = preload("Play.gd")
var play
var kind:=0
var deck: Array[int]=[]
var last:=-1
var forced:=-1

func draw_task() -> int:
	if forced>=0: return forced
	if deck.is_empty():
		for i in J.MARKS.size():
			deck.insert(rng.randi_range(0,deck.size()),i)
		if deck.back()==last: deck.reverse()
	last=deck.pop_back()
	return last

var need := 60
var count := 0
var elapsed := 0.0
var duration := 0.0
var pulse := 0.0
var rng := RandomNumberGenerator.new()
var finished := false
var intro: Control
var world_mode := PROCESS_MODE_INHERIT
var arena: Node2D

func setup(world: Node2D, actor: Node2D, waves: WaveManager) -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	add_to_group("wave_quest")
	arena = world
	queen = actor
	manager = waves
	field.name = "NectarZone"
	world.add_child(field)
	manager.wave_finished.connect(stop)
	stop(0)

func start(wave: int, seconds: float) -> void:
	stop(wave)
	kind=draw_task()
	need=J.goal(kind,wave,RunSession.difficulty)
	duration = seconds
	count = 0
	elapsed = 0
	pulse = 0
	finished = false
	show()
	set_process(true)
	if kind==J.NECTAR:
		_nectar()
	else:
		play=Play.new()
		arena.add_child(play)
		play.begin(self,kind,wave)
	# Freeze this arena only. Esc can still pause / resume the entire tree
	# independently without losing the pre-wave reading state.
	world_mode = arena.process_mode
	process_mode = PROCESS_MODE_PAUSABLE
	arena.process_mode = PROCESS_MODE_DISABLED
	intro = preload("res://game/quests/QuestCard.gd").new()
	add_child(intro)
	intro.position = Vector2(960,540)-Vector2(315,262)*1.24
	intro.scale=Vector2.ONE*1.24
	intro.setup(self,true)
	queue_redraw()

func dismiss() -> void:
	if not intro: return
	intro.hide()
	intro.queue_free()
	intro=null
	arena.process_mode = world_mode
	process_mode = PROCESS_MODE_INHERIT
	queue_redraw()

func _input(e: InputEvent) -> void:
	if not intro or LocaleManager._menu.visible or not e is InputEventKey or not e.pressed or e.echo: return
	if e.keycode in [KEY_SPACE,KEY_ENTER,KEY_KP_ENTER] or e.is_action_pressed("move_left") or e.is_action_pressed("move_right") or e.is_action_pressed("move_up") or e.is_action_pressed("move_down"):
		get_viewport().set_input_as_handled()
		Foley.cue("drop")
		dismiss()

func set_overlay(active: bool) -> void:
	if intro: intro.visible = not active
	queue_redraw()

func stop(_wave: int) -> void:
	dismiss()
	if is_instance_valid(play):
		if RunSession.final_stop and finished and kind==J.GARDEN:
			play.hide()
			hide()
			set_process(false)
			return
		if play.is_in_group("rebound"): play.remove_from_group("rebound")
		if finished and play.visible and play.t-play.end_time<1.:
			play.finish_effects()
		else:
			play.hide()
			play.queue_free()
		play=null
	field.hide()
	hide()
	set_process(false)

func resume_garden() -> void:
	if is_instance_valid(play) and kind==J.GARDEN and finished:
		play.show()
		set_process(true)

func _process(dt: float) -> void:
	if intro or not manager.is_wave_running: return
	elapsed += dt
	pulse = maxf(0,pulse-dt*1.8)
	var progress:=count
	if play:
		if play.visible: progress=play.step(dt)
	elif not finished:
		field.ink.set_shader_parameter("age",elapsed)
		field.trace(queen.global_position)
		progress=clampi(floori(100.0*field.covered/field.area),int(field.covered>0),need)
	if not finished and count!=progress:
		if play or floori(progress/25.)>floori(count/25.):
			pulse=1
			if not play and progress<need: Foley.cue("collect")
		count=progress
		if count>=need:
			finished=true
			pulse=1
			if not play: field.seal()
			Foley.cue("unlock")
			completed.emit()
	queue_redraw()

func _draw() -> void:
	if not visible: return
	if intro:
		if intro.visible: draw_rect(Rect2(-1920,-1080,5760,3240),Color("1e0d206a"))
		return
	var k := 1+.12*sin(PI*pulse)
	var icon := Vector2(1660,94)
	draw_style_box(UI.box(Color("382030e6"),UI.INK,19,4,3),Rect2(1646,54,246,83))
	draw_style_box(UI.box(Color.TRANSPARENT,UI.RIM,15,2),Rect2(1650,58,238,75))
	preload("res://menu/Widgets.gd").relief(self,Rect2(icon-Vector2(41,41),Vector2(82,82)),Color("275a58"),UI.RIM,21,5)
	A.pic(self,J.MARKS[kind],icon,68*k)
	var pt := Vector2(1706,98)
	var label := J.progress(kind,count,need)
	draw_string_outline(UI.FONT,pt,label,HORIZONTAL_ALIGNMENT_CENTER,176,32,8,UI.INK)
	draw_string(UI.FONT,pt,label,HORIZONTAL_ALIGNMENT_CENTER,176,32,UI.UP if finished else UI.PAPER)
	Cap.bar(self,Rect2(1712,110,159,15),count,need)
	if finished: return
	var pins: Array=play.pins if play else [[field.global_position,14]]
	if not play and field.contains_world(queen.global_position): return
	var used: Array[Vector2]=[]
	var mapping:=get_global_transform_with_canvas().affine_inverse()*arena.get_canvas_transform()
	for pin in pins: _arrow(mapping*pin[0],pin[1],used)

func _arrow(p: Vector2,art: int,used: Array[Vector2]) -> void:
	if Rect2(48,70,1824,940).has_point(p): return
	var v := p-Vector2(960,540)
	var edge := v/maxf(absf(v.x)/885,absf(v.y)/447)
	var center := Vector2(960,540)+edge
	if center.y<218:
		if center.x<435: center.y=282
		elif center.x>1560: center.y=218
		elif absf(center.x-960)<152: center.y=216
	if center.y>927 and absf(center.x-960)<310: center.y=910
	for attempt in 9:
		var blocked:=false
		for other in used:
			if center.distance_to(other)<93.: blocked=true
		if not blocked: break
		if absf(edge.x)>882.: center.y+=-96. if edge.y>0 else 96.
		else: center.x+=-96. if edge.x>0 else 96.
	used.append(center)
	var angle := (p-center).angle()
	var dir:=Vector2.from_angle(angle)
	var nose:=center+dir*(47.+3.*sin(elapsed*4.))
	A.sprite(self,preload("res://art/morph/quest/12.png"),nose,51.,angle)
	A.sprite(self,ModifierTile.RIMS[5],center,79.)
	A.pic(self,art,center,49.)

func _nectar() -> void:
	field.reset(queen.global_position,duration)
	var bounds: Rect2 = arena.get_node("Field").playable_rect().grow(-field.radius-85)
	# Keep the whole ring accessible, even when a wave starts at a corner.
	var origin := queen.global_position
	var best := -INF
	for i in 24:
		var distance := field.radius+rng.randf_range(135,235)
		var point := origin + Vector2.from_angle(rng.randf_range(0,TAU))*distance
		point = point.clamp(bounds.position,bounds.end)
		var score := point.distance_to(origin)
		if score > best:
			best = score
			field.global_position = point.round()
		if score > field.radius+115: break
