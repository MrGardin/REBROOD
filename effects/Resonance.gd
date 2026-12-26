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
	var id := data.element_id
	if id != &"spark": return
	if damage<=0.0: return
	var origin := victim.get_parent() as Node2D
	var seen := [origin]
	var field := attacker.get_tree().current_scene.get_node_or_null("BroodArena")
	var power := damage*0.5
	for hop in (5 if RunSession.family.evo(8) else 3):
		var near: Array = field.nearby(origin.global_position,160) if field else attacker.get_tree().get_nodes_in_group("enemies")
		var distance := 160.0*160.0
		var next: Node2D
		for other in near:
			if other in seen or not RobotChaser.targetable(other): continue
			var d := origin.global_position.distance_squared_to(other.global_position)
			if d<distance:
				distance = d
				next = other
		if not next: break
		seen.append(next)
		tag(next,&"spark")
		arc(attacker.get_tree().current_scene,origin.global_position,next.global_position,hop)
		next.runtime_stats.take_damage(power)
		power *= 0.65
		origin = next

static func arc(root: Node, a: Vector2,b: Vector2, hop := 0) -> void:
	if root.get_tree().get_node_count_in_group("spark_links") >= 32 or a.distance_squared_to(b)<1: return
	var bolt := preload("res://effects/ChainBolt.gd").new()
	root.add_child(bolt)
	bolt.add_to_group("spark_links")
	bolt.strike(a,b,hop)
