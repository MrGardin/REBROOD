extends Control
## Two possible routes, paced by wave time. Positions stay fixed until collected.
const Cap = preload("res://game/quests/Cap.gd")
const UI = preload("res://scripts/BroodUI.gd")
signal completed
var queen: Node2D
var manager: WaveManager
var field: Node2D
var caps: Array[Node2D] = []
var need := 0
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
	field = Node2D.new()
	field.name = "Mushrooms"
	world.add_child(field)
	manager.wave_finished.connect(stop)
	stop(0)

func start(wave: int, seconds: float) -> void:
	stop(wave)
	duration = seconds
	need = 5 + floori((wave-1)/2.0)
	count = 0
	elapsed = 0
	pulse = 0
	finished = false
	show()
	set_process(true)
	_spawn()
	_spawn()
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
	for cap in field.get_children(): cap.queue_free()
	caps.clear()
	hide()
	set_process(false)

func _spawn() -> void:
	var cap := Cap.new()
	field.add_child(cap)
	var best := -INF
	var origin := queen.global_position
	for attempt in 24:
		var p := origin+Vector2.from_angle(rng.randf_range(0,TAU))*rng.randf_range(380,590)
		p = p.clamp(Vector2(-1080,-1080),Vector2(1080,1080))
		var score := p.distance_to(origin)
		for other in caps: score = minf(score,p.distance_to(other.global_position))
		if score>best:
			best = score
			cap.global_position = p
		if score>370: break
	cap.z_index = roundi(cap.global_position.y)+14
	cap.scale = Vector2.ONE*.05
	cap.create_tween().tween_property(cap,"scale",Vector2.ONE,.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	caps.append(cap)

func _process(dt: float) -> void:
	if intro or not manager.is_wave_running: return
	elapsed += dt
	pulse = maxf(0,pulse-dt*1.8)
	if not finished:
		for cap in caps:
			if cap.global_position.distance_squared_to(queen.global_position) <= 60*60:
				_collect(cap)
				break
		# Last target is available by 60% of the wave. No waiting for overdue spawns.
		var released := 2+floori(elapsed*(need-2)/(.60*duration))
		while not finished and caps.size()<2 and count+caps.size()<mini(need,released): _spawn()
	queue_redraw()

func _collect(cap: Node2D) -> void:
	if finished or not caps.has(cap): return
	caps.erase(cap)
	cap.collect(queen)
	count += 1
	pulse = 1
	Foley.cue("collect")
	if count==need:
		finished = true
		Foley.cue("unlock")
		completed.emit()

func _draw() -> void:
	if not visible or need==0: return
	if intro:
		if intro.visible: draw_rect(Rect2(-1920,-1080,5760,3240),Color("1e0d206a"))
		return
	var goal := Vector2(1810,93)
	var k := 1+.12*sin(PI*pulse)
	Cap.paint(self,goal-Vector2(105,0),1.2*k,.1*sin(elapsed*3))
	var s := LocaleManager.text("DONE") if finished else "%d / %d"%[count,need]
	var fs := 28 if finished else 36
	var pt := goal+Vector2(-71,11)
	draw_string_outline(UI.FONT,pt,s,HORIZONTAL_ALIGNMENT_CENTER,144,fs,8,UI.INK)
	draw_string(UI.FONT,pt,s,HORIZONTAL_ALIGNMENT_CENTER,144,fs,UI.UP if finished else UI.PAPER)
	if not finished and caps.is_empty():
		var delay := ceili(.60*duration*(count-1)/(need-2)-elapsed)
		var hint := LocaleManager.text("NEXT_CAP")%maxi(1,delay)
		draw_string_outline(UI.FONT,Vector2(1502,151),hint,HORIZONTAL_ALIGNMENT_RIGHT,375,24,6,UI.INK)
		draw_string(UI.FONT,Vector2(1502,151),hint,HORIZONTAL_ALIGNMENT_RIGHT,375,24,UI.PAPER)
	# Merge nearby bearings so the two pointers never obscure each other.
	var marks: Array[Vector2] = []
	for cap in caps:
		var p := get_global_transform_with_canvas().affine_inverse()*cap.get_global_transform_with_canvas().origin
		if Rect2(36,50,1848,996).has_point(p): continue
		var v := p-Vector2(960,540)
		var edge := v/maxf(absf(v.x)/885,absf(v.y)/447)
		var center := Vector2(960,540)+edge
		if center.y<218:
			if center.x<435: center.y=282
			elif center.x>1560: center.y=218
			elif absf(center.x-960)<152: center.y=216
		if not marks.is_empty() and center.distance_to(marks.front())<102: continue
		marks.append(center)
		var angle := (p-center).angle()
		draw_circle(center+Vector2.DOWN*4,36,UI.CAST,true,-1,true)
		for layer in [[36,UI.INK],[32,UI.RIM],[29,Color("23524b")]]:
			draw_circle(center,layer[0],layer[1],true,-1,true)
		draw_set_transform(center,angle)
		var nose := 51+3*sin(5*elapsed)
		var points := PackedVector2Array([Vector2(nose-10,-14),Vector2(nose,0),Vector2(nose-10,14)])
		draw_polyline(points,UI.INK,13,true)
		draw_polyline(points,Color("ffdf8d"),6,true)
		Cap.paint(self,center+Vector2.DOWN*3,.69,0.0)
