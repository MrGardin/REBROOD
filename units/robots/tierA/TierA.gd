extends CharacterBody2D
class_name RobotChaser

@export var queen_group: StringName = &"queen"
@export var target_search_interval: float = 1.0

@export_group("Реакция на урон")
@export var hit_shake_strength: float = 4.0
@export var critical_shake_strength: float = 7.0
@export var hit_flash_color: Color = Color(1.0, 0.25, 0.2, 1.0)

@export_group("Смерть")
@export var death_duration: float = 0.5
@export var death_spin_degrees: float = 240.0

@onready var runtime_stats: RobotRuntimeStats = \
	get_node_or_null("RobotRuntimeStats") as RobotRuntimeStats
@onready var visual: Node2D = get_node_or_null("Visual") as Node2D

@export_enum("Normal", "Elite", "Boss") var rank := 0
const R = preload("../parade/Roster.gd")
var kind := -1
var mini := false
var director
var brain
var ailments: Node
var _queen: Node2D
var _search_timer: float = 0.0

var _is_dying: bool = false
var _visual_base_position: Vector2 = Vector2.ZERO
var _visual_base_scale: Vector2 = Vector2.ONE
var _visual_base_rotation: float = 0.0
var _visual_base_modulate: Color = Color.WHITE

var _flash_tween: Tween
var _shake_tween: Tween


# Called at selection and again on impact. A cached target may turn friendly mid-frame.
static func targetable(unit) -> bool:
	return (is_instance_valid(unit) and unit is RobotChaser
		and not unit.is_queued_for_deletion() and unit.is_in_group(&"enemies")
		and is_instance_valid(unit.runtime_stats) and unit.runtime_stats.hostile())

func _ready() -> void:
	add_to_group("enemies")
	if kind>=0:
		motion_mode=MOTION_MODE_FLOATING
		scale=Vector2.ONE
		rank=2 if kind==R.TIDE else int(kind>=R.STAG)
		if rank>0: add_to_group("boss" if rank==2 else "elite")
		var d: Array=R.DATA[kind]
		var level: int=director.number-1
		runtime_stats.set_max_health(roundf(R.hp(kind,director.number)*(.34 if mini else 1.)),true)
		if rank>0:
			runtime_stats.shell_rate=runtime_stats.max_health*(.042 if rank==2 else .086)
			runtime_stats.reserve=runtime_stats.shell_rate
		runtime_stats.damage=roundf((d[2]+(0 if rank else level*1.7))*(.69 if mini else 1.))
		runtime_stats.move_speed=d[3]+(0 if rank else level*1.8)
		runtime_stats.experience_reward=0 if mini else d[4]
		var disk:=CircleShape2D.new()
		disk.radius=visual.width*(.22 if rank==2 else .249)
		$CollisionShape2D.shape=disk
		brain=preload("../parade/Instinct.gd").new()
		brain.setup(self)
		death_spin_degrees=35. if rank else 127.
		if kind==R.SCOUT and not mini: Foley.cue("bot_hello")


	if visual == null:
		push_warning("RobotChaser: не найдена дочерняя нода Visual.")
	else:
		_visual_base_position = visual.position
		_visual_base_scale = visual.scale
		_visual_base_rotation = visual.rotation
		_visual_base_modulate = visual.self_modulate

	if runtime_stats == null:
		push_warning("RobotChaser: не найдена дочерняя нода RobotRuntimeStats.")
	else:
		runtime_stats.died.connect(_on_died)
		runtime_stats.hit_received.connect(_on_hit_received)

	_find_queen()


func _physics_process(delta: float) -> void:
	if _is_dying:
		return

	if is_instance_valid(ailments) and ailments.advance(delta):
		if brain: brain.release_egg()
		return
	if brain:
		if is_instance_valid(_queen) and director._wave_active: brain.tick(delta)
		return
	if not is_instance_valid(_queen):
		_search_timer -= delta
		if _search_timer <= 0.0:
			_find_queen()

		velocity = Vector2.ZERO
		move_and_slide()
		return

	var direction := global_position.direction_to(_queen.global_position)
	var speed := 100.0

	if runtime_stats != null:
		speed = runtime_stats.move_speed

	_update_facing(direction)

	velocity = direction * speed
	move_and_slide()


func _update_facing(direction: Vector2) -> void:
	if visual == null or absf(direction.x) < 0.01:
		return

	# Без отражения робот смотрит влево.
	# Если цель справа — отражаем спрайт.
	var should_flip := direction.x > 0.0

	if visual is Sprite2D:
		(visual as Sprite2D).flip_h = should_flip
	elif visual is AnimatedSprite2D:
		(visual as AnimatedSprite2D).flip_h = should_flip


func _find_queen() -> void:
	_search_timer = maxf(target_search_interval, 0.1)
	_queen = get_tree().get_first_node_in_group(queen_group) as Node2D


func _on_hit_received(
	_applied_damage: float,
	critical: bool,
	_health_before: float,
	_health_after: float
) -> void:
	if _is_dying or visual == null:
		return

	if rank>0 and is_instance_valid(_flash_tween) and _flash_tween.is_running(): return
	visual.hurt=.48 if rank else 1.
	if critical: Foley.cue("bot_hiccup")
	_play_hit_flash()
	_play_hit_shake(critical)


func _play_hit_flash() -> void:
	if _flash_tween != null and _flash_tween.is_running():
		_flash_tween.kill()

	visual.self_modulate = _visual_base_modulate

	_flash_tween = create_tween()
	_flash_tween.tween_property(
		visual,
		"self_modulate",
		hit_flash_color,
		0.045
	)
	_flash_tween.tween_property(
		visual,
		"self_modulate",
		_visual_base_modulate,
		0.14
	)


func _play_hit_shake(critical: bool) -> void:
	if _shake_tween != null and _shake_tween.is_running():
		_shake_tween.kill()

	visual.position = _visual_base_position

	var strength := hit_shake_strength
	if critical:
		strength = critical_shake_strength

	var direction := -1.0 if randf() < 0.5 else 1.0

	_shake_tween = create_tween()
	_shake_tween.tween_property(
		visual,
		"position",
		_visual_base_position + Vector2(strength * direction, -strength * 0.25),
		0.035
	)
	_shake_tween.tween_property(
		visual,
		"position",
		_visual_base_position + Vector2(-strength * direction, strength * 0.2),
		0.04
	)
	_shake_tween.tween_property(
		visual,
		"position",
		_visual_base_position + Vector2(strength * direction * 0.35, 0.0),
		0.035
	)
	_shake_tween.tween_property(
		visual,
		"position",
		_visual_base_position,
		0.045
	)


func _on_died() -> void:
	if _is_dying:
		return

	_is_dying = true
	if brain:
		brain.release_egg()
		if kind==R.PAIR and not mini:
			Foley.cue("bot_twins")
			director.helpers.call_deferred(global_position,R.SCOUT,2)
	if is_instance_valid(ailments): ailments.on_kill()
	if is_in_group("wave_spawned_enemies") and not RunSession.shop_pending:
		var queen := get_tree().get_first_node_in_group("queen")
		if queen:
			var stats := queen.get_node_or_null("QueenRuntimeStats") as QueenRuntimeStats
			if stats and not stats.is_dead():
				RunSession.robots_destroyed += 1
				stats.add_experience(runtime_stats.experience_reward)
	velocity = Vector2.ZERO
	set_physics_process(false)

	# Мёртвый робот сразу перестаёт быть целью для роя.
	remove_from_group("enemies")

	# Отключаем все CollisionShape2D внутри робота.
	for node in find_children("*", "CollisionShape2D", true, false):
		var collision := node as CollisionShape2D
		if collision != null:
			collision.set_deferred("disabled", true)

	if _flash_tween != null and _flash_tween.is_running():
		_flash_tween.kill()
	if _shake_tween != null and _shake_tween.is_running():
		_shake_tween.kill()

	if visual != null:
		# Приостанавливаем, например, скрипт пульсации масштаба на Visual,
		# чтобы он не конфликтовал с анимацией смерти.
		visual.set_process(false)
		visual.position = _visual_base_position
		visual.self_modulate = hit_flash_color

	_play_death_animation()


func _play_death_animation() -> void:
	Foley.cue("bot_puff" if brain else "fall")
	var duration := maxf(death_duration, 0.1)

	var fade_tween := create_tween()
	fade_tween.set_parallel(true)

	# Исчезает весь робот, включая Shadow и остальные дочерние ноды.
	fade_tween.tween_property(
		self,
		"modulate:a",
		0.0,
		duration
	).set_delay(0.08)

	if visual != null:
		var scale_tween := create_tween()
		scale_tween.tween_property(
			visual,
			"scale",
			_visual_base_scale * 1.22,
			0.09
		).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		scale_tween.tween_property(
			visual,
			"scale",
			Vector2.ZERO,
			maxf(duration - 0.09, 0.1)
		).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)

		fade_tween.tween_property(
			visual,
			"rotation",
			_visual_base_rotation + deg_to_rad(death_spin_degrees),
			duration
		).set_delay(0.06)

		fade_tween.tween_property(
			visual,
			"self_modulate:a",
			0.0,
			duration
		).set_delay(0.08)

	fade_tween.finished.connect(queue_free)
