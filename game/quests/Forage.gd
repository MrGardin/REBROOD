extends Control
## Wave quest controller. The world layer owns the coverage mask.
const Cap = preload("res://game/quests/Cap.gd")
const UI = preload("res://scripts/BroodUI.gd")
signal completed
var queen: Node2D
var manager: WaveManager
var field := preload("res://game/quests/Territory.gd").new()
const B = preload("res://game/scripts/Balance.gd")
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
	need = B.goal(wave,RunSession.difficulty)
	duration = seconds
	count = 0
	elapsed = 0
	pulse = 0
	finished = false
	show()
	set_process(true)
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
	# Freeze this arena only. Esc can still pause / resume the entire tree
	# independently without losing the pre-wave reading state.
	world_mode = arena.process_mode
	process_mode = PROCESS_MODE_PAUSABLE
	arena.process_mode = PROCESS_MODE_DISABLED
	intro = preload("res://game/quests/QuestCard.gd").new()
	add_child(intro)
	intro.position = Vector2(645,278)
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
	field.hide()
	hide()
	set_process(false)

func _process(dt: float) -> void:
	if intro or not manager.is_wave_running: return
	elapsed += dt
	pulse = maxf(0,pulse-dt*1.8)
	if not finished:
		field.ink.set_shader_parameter("age",elapsed)
		field.trace(queen.global_position)
		var progress := mini(need,floori(100.0 * field.covered / field.area))
		if progress != count:
			if floori(progress / 25.0) > floori(count / 25.0) and progress < need:
				Foley.cue("collect")
				pulse = 1
			count = progress
			if count >= need:
				finished = true
				pulse = 1
				field.seal()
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
	draw_circle(icon,46,UI.INK,true,-1,true)
	draw_circle(icon,42,UI.RIM,true,-1,true)
	draw_circle(icon,39,Color("265955"),true,-1,true)
	UI.stamp(self,Cap.MARK,Rect2(icon-Vector2.ONE*38*k,Vector2.ONE*76*k))
	var pt := Vector2(1706,98)
	var label := Cap.label(count,need)
	draw_string_outline(UI.FONT,pt,label,HORIZONTAL_ALIGNMENT_CENTER,176,32,8,UI.INK)
	draw_string(UI.FONT,pt,label,HORIZONTAL_ALIGNMENT_CENTER,176,32,UI.UP if finished else UI.PAPER)
	Cap.bar(self,Rect2(1712,110,159,15),count,need)
	if finished: return
	var p := get_global_transform_with_canvas().affine_inverse()*field.get_global_transform_with_canvas().origin
	if Rect2(36,50,1848,996).has_point(p) or field.contains_world(queen.global_position): return
	var v := p-Vector2(960,540)
	var edge := v/maxf(absf(v.x)/885,absf(v.y)/447)
	var center := Vector2(960,540)+edge
	if center.y<218:
		if center.x<435: center.y=282
		elif center.x>1560: center.y=218
		elif absf(center.x-960)<152: center.y=216
	var angle := (p-center).angle()
	draw_circle(center+Vector2.DOWN*4,36,UI.CAST,true,-1,true)
	for layer in [[36,UI.INK],[32,UI.RIM],[29,Color("23524b")]]:
		draw_circle(center,layer[0],layer[1],true,-1,true)
	draw_set_transform(center,angle)
	var nose := 51+3*sin(5*elapsed)
	var points := PackedVector2Array([Vector2(nose-10,-14),Vector2(nose,0),Vector2(nose-10,14)])
	draw_polyline(points,UI.INK,13,true)
	draw_polyline(points,Color("ffdf8d"),6,true)
	draw_set_transform(Vector2.ZERO)
	UI.stamp(self,Cap.MARK,Rect2(center-Vector2.ONE*27,Vector2.ONE*54))
