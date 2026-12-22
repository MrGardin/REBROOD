extends Node
class_name SwarmRuntimeStats

signal stats_changed
signal expired

@export var stats_data: SwarmStatsData

const LIFETIME: float = 3.0
var damage: float = 1.0
var attack_range: float = 24.0
var attack_speed: float = 1.0
var move_speed: float = 180.0

var lifetime := LIFETIME
var age := 0.0
var _expiration_emitted: bool = false


func _ready() -> void:

	if stats_data != null:
		apply_starting_data(stats_data)


	RunSession.apply_swarm_profile(self)


func apply_starting_data(data: SwarmStatsData) -> void:
	if data == null:
		return

	stats_data = data
	damage = maxf(data.damage, 0.0)
	attack_range = maxf(data.attack_range, 0.0)
	attack_speed = maxf(data.attack_speed, 0.1)
	move_speed = maxf(data.move_speed, 0.0)

	stats_changed.emit()


func get_attack_interval() -> float:
	return 1.0 / maxf(attack_speed, 0.1)


func set_damage(value: float) -> void:
	damage = maxf(value, 0.0)
	stats_changed.emit()


func set_attack_range(value: float) -> void:
	attack_range = maxf(value, 0.0)
	stats_changed.emit()


func set_attack_speed(value: float) -> void:
	attack_speed = maxf(value, 0.1)
	stats_changed.emit()


func set_move_speed(value: float) -> void:
	move_speed = maxf(value, 0.0)
	stats_changed.emit()


func _physics_process(delta: float) -> void:
	age += delta
	if age + 0.0000001 >= lifetime:
		set_physics_process(false)
		_on_lifetime_timeout()

func _on_lifetime_timeout() -> void:
	if _expiration_emitted:
		return
	_expiration_emitted = true

	expired.emit()

	var grublet: Node = get_parent()
	if not is_instance_valid(grublet):
		return

	if not grublet.has_node("DeathEffect"):
		grublet.queue_free()
