extends ElementEffect
const STATE = preload("res://effects/Ailments.gd")

static func tag(robot, id: StringName) -> void:
	if not is_instance_valid(robot) or not robot.is_in_group("enemies"): return
	if not is_instance_valid(robot.ailments):
		robot.ailments = STATE.new()
		robot.ailments.bind(robot)
	robot.ailments.apply(id)

func modify_damage(_unit: Node2D,victim: Node,amount: float,_critical: bool) -> float:
	var id := data.element_id
	if id != &"curse" or randf()<0.2: tag(victim.get_parent(),id)
	return amount

func on_hit(attacker: Node2D, victim: Node, _p: Vector2, damage: float, _crit: bool) -> void:
	if data.element_id != &"spark": return
	if damage<=0.0: return
	var origin := victim.get_parent() as Node2D
	var seen := [origin]
	var field := attacker.get_tree().current_scene.get_node_or_null("BroodArena")
	var power := damage*0.5
	for hop in 3:
		var near: Array = field.nearby(origin.global_position,160) if field else attacker.get_tree().get_nodes_in_group("enemies")
		var distance := 160.0*160.0
		var next: Node2D
		for other in near:
			if other in seen or not other is RobotChaser: continue
			var d := origin.global_position.distance_squared_to(other.global_position)
			if d<distance:
				distance = d
				next = other
		if not next: break
		seen.append(next)
		tag(next,&"spark")
		arc(attacker.get_tree().current_scene,origin.global_position,next.global_position)
		next.runtime_stats.take_damage(power)
		power *= 0.65
		origin = next

static func arc(root: Node, a: Vector2,b: Vector2) -> void:
	if root.get_tree().get_node_count_in_group("spark_links") >= 32: return
	var bolt := Line2D.new()
	root.add_child(bolt)
	bolt.add_to_group("spark_links")
	bolt.z_index = 3340
	bolt.width = 5.0
	bolt.antialiased = true
	bolt.default_color = Color("348eb8af")
	var perp := a.direction_to(b).orthogonal()
	for i in 7:
		bolt.add_point(a.lerp(b,float(i)/6)+perp*(randf_range(-8,8) if i>0 and i<6 else 0.0))
	var core := Line2D.new()
	bolt.add_child(core)
	core.points = bolt.points
	core.width = 2
	core.default_color = Color("c1ffff")
	var tw := bolt.create_tween()
	tw.tween_property(bolt,"modulate:a",0.0,0.18)
	tw.tween_callback(bolt.queue_free)
