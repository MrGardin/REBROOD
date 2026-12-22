extends SwarmBehavior

const CROUCH := 0.09
const SETTLE := 0.10
enum Phase { RUN, CROUCHING, AIR, LAND }
var _phase := Phase.RUN
var _elapsed := 0.0
var _flight_velocity := Vector2.ZERO
var _spent := false

func tick(u, delta: float) -> void:
	_elapsed += delta

	match _phase:
		Phase.RUN:
			u._search_left -= delta

			if not u._has_target() and u._search_left <= 0.0:
				u._find_robot()
				u._search_left = u.target_search_interval

			if not u._has_target():
				u.velocity = Vector2.ZERO
				return

			var aim: Vector2 = u._body_shape.global_position - u.global_position
			u._face(aim)

			if aim.length() > u.launch_range:
				u.velocity = (
					aim.limit_length(maxf(u.stats.move_speed, 0.0) * delta)
					/ delta
				)
				u.move_and_slide()
			else:
				u.velocity = Vector2.ZERO
				_phase = Phase.CROUCHING
				_elapsed = 0.0

		Phase.CROUCHING:
			if not u._has_target():
				u._pose(0.0, 0.0, 0.0)
				_phase = Phase.RUN
				return

			u._pose(0.0, 0.25 * minf(_elapsed / CROUCH, 1.0), 0.0)

			if _elapsed >= CROUCH:
				_launch(u)

		Phase.AIR:
			var step := minf(
				delta,
				maxf(0.0, u.flight_time - (_elapsed - delta))
			)
			var motion := _flight_velocity * step
			var xf := Transform2D(0.0, u.global_position)

			u.global_position += motion

			var t := clampf(_elapsed / u.flight_time, 0.0, 1.0)
			var arc := 4.0 * t * (1.0 - t)
			u._pose(
				u.jump_height * arc,
				-0.14 * arc,
				0.16 * (2.0 * t - 1.0)
			)

			if (
				not _spent
				and u._has_target()
				and u._bite.collide_with_motion(
					xf,
					motion,
					u._body_shape.shape,
					u._body_shape.global_transform,
					Vector2.ZERO
				)
			):
				_spent = true
				u._cooldown = u.stats.get_attack_interval()
				u._hit()

			if t >= 1.0:
				_phase = Phase.LAND
				_elapsed = 0.0
				u._pose(0.0, 0.20, 0.0)

		Phase.LAND:
			u._pose(
				0.0,
				0.20 * maxf(0.0, 1.0 - _elapsed / SETTLE),
				0.0
			)

			if _elapsed >= SETTLE and u._cooldown <= 0.0:
				_phase = Phase.RUN


func _launch(u) -> void:
	var aim: Vector2 = u._body_shape.global_position - u.global_position
	var direction := aim.normalized()

	if direction.is_zero_approx():
		direction = (
			Vector2.RIGHT
			if u.visual == null or u.visual.flip_h
			else Vector2.LEFT
		)

	var travel: Vector2 = aim + u._robot.get_real_velocity() * u.flight_time + direction * u.overshoot
	_flight_velocity = travel / u.flight_time
	u._bite.radius = maxf(1.0, u.stats.attack_range)

	u._face(travel)
	u._play_jump_sound()

	_spent = false
	_elapsed = 0.0
	_phase = Phase.AIR

func can_dash() -> bool:
	return _phase == Phase.RUN

func can_roam() -> bool:
	return _phase == Phase.LAND
