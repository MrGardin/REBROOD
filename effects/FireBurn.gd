extends Node
## Timed fire DoT attached to one enemy. Reapplying refreshes duration and
## updates damage/source; multiple attackers do not create parallel stacks.
class_name FireBurn

const COAT_SCRIPT: Script = preload("res://effects/FireCoat.gd")
const DEFAULT_TINT := Color(1.0, 0.31, 0.025, 0.92)

var _stats_ref: WeakRef
var _source_ref: WeakRef
var _damage_per_tick := 0.0
var _interval := 0.5
var _remaining := 0.0
var _tick_clock := 0.0
var _coat: FireCoat


static func apply_to(
	victim_stats: Node,
	attacker: Node2D,
	damage_per_tick: float,
	duration: float,
	interval: float,
	tint: Color = DEFAULT_TINT
) -> void:
	if not is_instance_valid(victim_stats) or damage_per_tick <= 0.0:
		return

	var enemy_root: Node = victim_stats
	while enemy_root != null and not enemy_root.is_in_group(&"enemies"):
		enemy_root = enemy_root.get_parent()

	if not RobotChaser.targetable(enemy_root):
		return

	var burn := enemy_root.get_node_or_null("FireBurn") as FireBurn
	if burn == null:
		burn = FireBurn.new()
		burn.name = "FireBurn"
		enemy_root.add_child(burn)

	burn.apply_burn(
		victim_stats,
		attacker,
		damage_per_tick,
		duration,
		interval,
		tint
	)


func apply_burn(
	victim_stats: Node,
	attacker: Node2D,
	damage_per_tick: float,
	duration: float,
	interval: float,
	tint: Color
) -> void:
	_stats_ref = weakref(victim_stats)
	_source_ref = weakref(attacker) if is_instance_valid(attacker) else null
	_damage_per_tick = maxf(damage_per_tick, 0.0)
	_interval = maxf(interval, 0.05)
	_remaining = maxf(duration*(1.55 if RunSession.family.evo(7) else 1.), _interval)
	_tick_clock = 0.0
	_ensure_coat(tint)


func _process(delta: float) -> void:
	var stats := _get_stats()

	if (
		stats == null
		or not RobotChaser.targetable(get_parent())
		or float(stats.get("health")) <= 0.0
	):
		_finish()
		return

	var active_delta := minf(maxf(delta, 0.0), _remaining)
	_tick_clock += active_delta
	_remaining -= maxf(delta, 0.0)

	while _tick_clock + 0.00001 >= _interval:
		_tick_clock -= _interval
		_deal_tick(stats)

		if not is_instance_valid(self) or is_queued_for_deletion():
			return

		if float(stats.get("health")) <= 0.0:
			_finish()
			return

	if _remaining <= 0.0:
		_finish()


func _deal_tick(stats: Node) -> void:
	var before := float(stats.get("health"))
	if before <= 0.0:
		return

	stats.call("take_damage", _damage_per_tick, false)

	if not is_instance_valid(stats):
		return

	var after := float(stats.get("health"))
	var dealt := maxf(0.0, before - after)
	if dealt <= 0.0:
		return

	var source := (
		_source_ref.get_ref() as Node2D
		if _source_ref != null
		else null
	)

	if (
		not is_instance_valid(source)
		or not source.has_method("show_element_damage_number")
	):
		return

	# FireBurn extends Node, so get the position from the enemy Node2D instead.
	var enemy_root := get_parent() as Node2D
	var point: Vector2 = (
		enemy_root.global_position
		if enemy_root != null
		else Vector2.ZERO
	)

	if enemy_root != null:
		var collision := enemy_root.get_node_or_null(
			"CollisionShape2D"
		) as Node2D
		if collision != null:
			point = collision.global_position

	source.call("show_element_damage_number", point, dealt, false)


func _get_stats() -> Node:
	if _stats_ref == null:
		return null

	return _stats_ref.get_ref() as Node


func _ensure_coat(tint: Color) -> void:
	var enemy_root := get_parent() as Node
	if enemy_root == null:
		return

	var host := enemy_root.get_node_or_null("Visual") as Node2D
	if not (host is Sprite2D or host is AnimatedSprite2D):
		return

	var existing: FireCoat = null
	if host.has_meta(COAT_SCRIPT.TAG):
		var ref := host.get_meta(COAT_SCRIPT.TAG) as WeakRef
		if ref != null:
			existing = ref.get_ref() as FireCoat

	if existing == null or existing.is_queued_for_deletion():
		_coat = COAT_SCRIPT.new() as FireCoat
		_coat.setup(host, tint)
	else:
		_coat = existing
		_coat.show()


func _finish() -> void:
	set_process(false)

	if is_instance_valid(_coat):
		_coat.stop()

	queue_free()


func _exit_tree() -> void:
	if is_instance_valid(_coat) and not _coat.is_queued_for_deletion():
		_coat.stop()
