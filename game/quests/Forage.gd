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

func setup(world: Node2D, actor: Node2D, waves: WaveManager) -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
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

func stop(_wave: int) -> void:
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
	if not manager.is_wave_running: return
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
	var tw := cap.create_tween().set_parallel()
	tw.tween_property(cap,"position:y",cap.position.y-50,.26).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(cap,"scale",Vector2.ONE*.05,.26).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(cap.queue_free)
	count += 1
	pulse = 1
	Foley.cue("collect")
	if count==need:
		finished = true
		Foley.cue("unlock")
		completed.emit()

func _draw() -> void:
	if not visible or need==0: return
	var t := clampf((elapsed-2.6)/.38,0,1)
	if t<1:
		var pos := Vector2(960,394-52*t)
		draw_set_transform(pos,0,Vector2.ONE*(1-.16*t))
		draw_style_box(UI.box(Color("301e32"),UI.RIM,28,4,9),Rect2(-359,-91,718,182))
		draw_style_box(UI.box(Color("20584e"),Color("ffc687"),18,3,5),Rect2(-215,-118,430,56))
		UI.text(self,Rect2(-203,-118,406,56),LocaleManager.text("FORAGE"),30)
		UI.text(self,Rect2(-334,-54,668,53),LocaleManager.text("COLLECT")%need,35,Color("ffce81"))
		var reward := "FINAL_REWARD" if manager.get_current_wave_number()==RunSession.TOTAL_WAVES else "PRIZE"
		UI.text(self,Rect2(-340,0,680,39),LocaleManager.text(reward),23,Color("a1f6c3"))
		UI.text(self,Rect2(-334,40,668,34),LocaleManager.text("OPTIONAL"),22)
		draw_set_transform(Vector2.ZERO)
		Cap.paint(self,pos+Vector2(-287,-27),1.17,.14)
	else:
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
	for cap in caps:
		var p := get_global_transform_with_canvas().affine_inverse()*cap.get_global_transform_with_canvas().origin
		if Rect2(32,32,1856,1016).has_point(p): continue
		var v := p-Vector2(960,540)
		var edge := v/maxf(absf(v.x)/889,absf(v.y)/410)
		var center := Vector2(960,540)+edge
		draw_set_transform(center,v.angle())
		draw_colored_polygon(PackedVector2Array([Vector2(38,0),Vector2(12,-13),Vector2(12,13)]),UI.INK)
		draw_colored_polygon(PackedVector2Array([Vector2(31,0),Vector2(13,-9),Vector2(13,9)]),UI.RIM)
		Cap.paint(self,center,.77,0)
