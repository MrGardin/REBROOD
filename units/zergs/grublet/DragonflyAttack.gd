extends SwarmBehavior

func _init() -> void:
	emits_trail = true
	idle_height = 12.0
	allow_pulse = false

# One instance per flyer. No Node references retained between ticks.
enum State { HOVER, WINDUP, DASH, RECOVER }
const START_RANGE := 125.0
const PASS_BEYOND := 86.0
const WINDUP := 0.16
const DASH_TIME := 0.30
const RECOVERY := 0.16
var state := State.HOVER
var clock := 0.0
var anim := 0.0
var direction := Vector2.LEFT
var distance := 0.0
var struck := {}

func tick(u, dt: float) -> void:
	anim += dt
	clock += dt
	var hover := 12.0 + 2.3 * sin(anim * 8.0)
	match state:
		State.HOVER:
			u._pose(hover, 0.0, 0.03*sin(anim*8.0))
			u._search_left -= dt
			if not u._has_target() and u._search_left <= 0.0:
				u._find_robot()
				u._search_left = u.target_search_interval
			u.velocity = Vector2.ZERO
			if not u._has_target(): return
			var aim: Vector2 = u._body_shape.global_position - u.global_position
			u._face(aim)
			if aim.length() > START_RANGE:
				u.velocity = aim.normalized()*minf(u.stats.move_speed, (aim.length()-START_RANGE)/dt)
				u.move_and_slide()
			elif u._cooldown <= 0.0:
				state = State.WINDUP
				clock = 0.0
		State.WINDUP:
			if not u._has_target():
				state = State.HOVER
				return
			var aim: Vector2 = u._body_shape.global_position - u.global_position
			u._face(aim)
			var k := minf(clock/WINDUP, 1.0)
			u._pose(hover+5.0*k, -0.14*k, -0.22*k)
			if k >= 1.0:
				direction = aim.normalized() if not aim.is_zero_approx() else Vector2.RIGHT
				distance = minf(aim.length(), START_RANGE)+PASS_BEYOND
				struck.clear()
				state = State.DASH
				clock = 0.0
		State.DASH:
			var t0 := clampf((clock-dt)/DASH_TIME, 0.0, 1.0)
			var t1 := minf(clock/DASH_TIME, 1.0)
			var start: Vector2 = u.global_position
			var motion := direction * distance * (t1*t1-t0*t0)
			u.global_position = start + motion
			u._pose(lerpf(16.0,5.0,t1),0.16,0.19)
			u.emit_trail(start,u.global_position,is_zero_approx(t0),t1>=1.0)
			u._bite.radius = maxf(1.0, u.stats.attack_range)
			for node in u.get_tree().get_nodes_in_group(u.target_group):
				var robot := node as RobotChaser
				if not is_instance_valid(robot) or robot.is_queued_for_deletion() or robot.get_world_2d()!=u.get_world_2d(): continue
				var id := robot.get_instance_id()
				if struck.has(id) or not is_instance_valid(robot.runtime_stats) or robot.runtime_stats.health<=0.0: continue
				var shape := robot.get_node_or_null("CollisionShape2D") as CollisionShape2D
				if shape == null or shape.disabled or shape.shape == null: continue
				if u._bite.collide_with_motion(Transform2D(0.0,start), motion, shape.shape, shape.global_transform, Vector2.ZERO):
					struck[id] = true
					u._damage_robot(robot, shape.global_position)
			if t1 >= 1.0:
				u._cooldown = u.stats.get_attack_interval()
				state = State.RECOVER
				clock = 0.0
		State.RECOVER:
			var k := minf(clock/RECOVERY, 1.0)
			u._pose(lerpf(5.0,hover,k),0.12*(1.0-k),0.18*(1.0-k))
			if k>=1.0: state = State.HOVER
