extends Node
## godot --headless --fixed-fps 60 res://tests/QueenChecks.tscn
var n := 0
var failures := 0
var queen := preload("res://units/zergs/queen/Queen.tscn").instantiate()
var v: QueenVisual

func check(ok: bool, label: String) -> void:
	n += 1
	if not ok:
		push_error(label)
		failures += 1

func _ready() -> void:
	await get_tree().process_frame
	RunSession.start_new_run()
	add_child(queen)
	queen.get_node("SwarmSpawner").suspended = true
	v = queen.get_node("Visual")
	v.set_process(false)
	queen.get_node("QueenWASD").set_physics_process(false)
	var stats: QueenRuntimeStats = queen.get_node("QueenRuntimeStats")
	check(v.doll.hat.texture==v.Doll.CROWN and not v.doll.collar.visible,"crown")
	var idle := {}
	for i in 670:
		v._process(1./60.)
		idle[v.doll.expression] = true
	check(idle.has_all([&"calm",&"wonder",&"glee",&"wink",&"joy"]),"idle acting")
	check(v.wake.history.is_empty(),"no standing trail")
	var start: Vector2 = queen.position
	for hz: int in [30,60,120,240]:
		queen.hide()
		queen.position = start
		queen.show()
		var motion := {}
		for i in hz*3:
			if i%maxi(1,hz/60)==0:
				queen.position.x += 220./minf(60.,hz)
			v._process(1./hz)
			motion[v.doll.expression] = true
		check(v.flip_h and motion.has_all([&"focus",&"run",&"joy"]),"run %d" % hz)
		check(v.wake.visible and v.wake.history.size() in [17,18],"sample budget %d" % hz)
		check(v.wake.bounds.size.x>155. and v.wake.bounds.size.x<190.,"length %d" % hz)
		check(absf(v.stride-fmod(TAU*660./105.,TAU))<.002,"step phase %d" % hz)
		for i in hz: v._process(1./hz)
		check(v.wake.history.is_empty() and not v.wake.visible,"fade %d" % hz)
	v.headwear = QueenVisual.Hat.USHANKA
	v.slime_scarf = true
	check(v.doll.hat.texture==v.Doll.CAP and v.doll.streamer.visible and v.doll.collar.visible,"dress")
	queen.position.x -= 3.5
	v._process(.016)
	check(v.doll.scale.x>0. and v.doll.hat.global_scale.x>0.,"mirror")
	var neck := v.doll.neck.transform
	for i in 10:
		queen.position.y += 3.5
		v._process(.016)
	check(neck!=v.doll.neck.transform and v.vertical>.5,"neck follow")
	stats.take_damage(5.)
	v._process(.016)
	check(v.hurt==0.,"armor")
	stats.take_damage(20.)
	v._process(.016)
	check(v.doll.expression==&"ouch","damage")
	for i in 30: v._process(.016)
	stats.add_experience(6)
	v._process(.016)
	check(v.doll.expression==&"glee","level up")
	queen.position = Vector2(800,-900)
	v._process(.016)
	check(not v.wake.visible and v.wake.history.is_empty(),"no teleport chord")
	v.headwear = QueenVisual.Hat.BARE
	check(not v.doll.hat.visible,"empty slot")
	v.slime_scarf = false
	v.custom_hat = v.Doll.CROWN
	v.custom_wrap = v.Doll.COLLAR
	v.custom_ribbon = v.Doll.SASH
	check(v.doll.hat.visible and v.doll.collar.visible and v.doll.streamer.visible,"custom clothing")
	v.custom_hat = null
	v.custom_wrap = null
	v.custom_ribbon = null
	check(not v.doll.hat.visible and not v.doll.collar.visible and not v.doll.streamer.visible,"remove custom clothing")
	# The two triangles in every visible tail cell must keep their winding.
	var smallest:=INF
	for step in 120:
		var t:=step*TAU/60.
		v.doll.pose(t,t*2.,1.,sin(t),&"run",Vector2.ZERO,0.,.12*cos(t),.08*sin(t))
		var vertices: PackedVector2Array=v.doll.points
		var indices: PackedInt32Array=v.doll.indices
		for i in range(0,indices.size(),3):
			var a:=indices[i]
			if v.doll.rest[a].x<700 or v.doll.rest[a].y<560: continue
			var u:=vertices[indices[i+1]]-vertices[a]
			var w:=vertices[indices[i+2]]-vertices[a]
			smallest=minf(smallest,u.cross(w))
	check(smallest>0.,"no folded tail cells")
	print("TAIL min signed double area ",smallest)
	var before := v.doll.points
	v.set_process(true)
	get_tree().paused = true
	for i in 5: await get_tree().process_frame
	check(before==v.doll.points,"pause")
	get_tree().paused = false
	var feedback: QueenContactDamageArea = queen.get_node("ContactDamageArea")
	feedback._show_amount_number(20,false)
	feedback._show_amount_number(15,false)
	feedback._show_amount_number(2,true)
	var hurt: Label = feedback.get_node("DamageNumber")
	var healed: Label = feedback.get_node("HealingNumber")
	check(hurt.text=="-35" and healed.text=="+2","burst totals per sign")
	check(not hurt.get_rect().intersects(healed.get_rect()),"healing and damage lanes")
	await get_tree().create_timer(feedback.damage_number_duration+.1).timeout
	check(not feedback.has_node("DamageNumber"),"combat text expires")
	feedback._show_amount_number(12,false)
	check(feedback.has_node("DamageNumber") and feedback.get_node("DamageNumber").text=="-12","next burst starts cleanly")
	queen.queue_free()
	await get_tree().process_frame
	print("QUEEN CHECKS ",n," failures=",failures)
	Score.shutdown(1 if failures else 0)
