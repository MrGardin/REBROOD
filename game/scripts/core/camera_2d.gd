extends Camera2D
class_name GameCamera

const STATS_PATH := ^"../QueenRuntimeStats"

@export var field: Sprite2D
@export var debug: bool = false

# Эти @export оставлены для совместимости, но в _ready() перезаписываются.
@export_group("Shake")
@export var max_offset_pixels: float = 7.0
@export var max_roll_radians: float = 0.012
@export var trauma_decay: float = 6.0
@export var trauma_power: float = 1.5
@export var max_trauma: float = 1.0

@export_subgroup("Damage Mapping")
@export var trauma_per_damage: float = 0.35
@export var min_trauma_per_hit: float = 0.40
@export var max_trauma_per_hit: float = 0.85

var _trauma: float = 0.0
var _base_offset: Vector2
var _base_rotation: float
var _stats: Node = null

# Импульсные параметры (рассчитываются при ударе)
var _impulse_dir: Vector2 = Vector2.ZERO
var _impulse_roll: float = 0.0


func _ready() -> void:
	_apply_defaults()

	if debug:
		print("[GameCamera] _ready, self=", get_path())

	_setup_limits()
	_setup_shake()


# Жёстко перезаписываем значения, чтобы инспектор не мешал.
func _apply_defaults() -> void:
	max_offset_pixels   = 7.0
	max_roll_radians    = 0.012
	trauma_decay        = 6.0
	trauma_power        = 1.5
	max_trauma          = 1.0
	trauma_per_damage   = 0.35
	min_trauma_per_hit  = 0.40
	max_trauma_per_hit  = 0.85


func _setup_limits() -> void:
	if field == null or field.texture == null:
		return

	var tex_size: Vector2 = field.texture.get_size() * field.scale
	var half_size := tex_size / 2.0
	var center := field.global_position

	limit_left = int(center.x - half_size.x)
	limit_right = int(center.x + half_size.x)
	limit_top = int(center.y - half_size.y)
	limit_bottom = int(center.y + half_size.y)

	if debug:
		print("[GameCamera] limits: L=%d R=%d T=%d B=%d" % [limit_left, limit_right, limit_top, limit_bottom])


func _setup_shake() -> void:
	_base_offset = offset
	_base_rotation = rotation

	_stats = get_node_or_null(STATS_PATH)
	if _stats == null:
		push_warning("[GameCamera] QueenRuntimeStats NOT FOUND at %s" % STATS_PATH)
		set_process(false)
		return

	if not _stats.has_signal("damaged"):
		push_error("[GameCamera] stats has no signal 'damaged'")
		set_process(false)
		return

	var err := _stats.connect("damaged", _on_damaged)
	if err != OK:
		push_error("[GameCamera] connect failed, err=%d" % err)
	elif debug:
		print("[GameCamera] connected to 'damaged' OK")


func _on_damaged(amount: float) -> void:
	var add := clampf(amount * trauma_per_damage, min_trauma_per_hit, max_trauma_per_hit)
	_trauma = minf(_trauma + add, max_trauma)

	# Новое направление импульса на каждый удар (случайно, но единым вектором).
	var angle := randf() * TAU
	_impulse_dir = Vector2(cos(angle), sin(angle))
	_impulse_roll = randf_range(-1.0, 1.0)

	if debug:
		print("[GameCamera] hit amount=", amount, " trauma=", _trauma, " dir=", _impulse_dir)


func _process(delta: float) -> void:
	if _trauma <= 0.0:
		if offset != _base_offset or rotation != _base_rotation:
			offset = _base_offset
			rotation = _base_rotation
		return

	# Импульсный шейк: смещение по направлению, амплитуда = trauma^power.
	# Лёгкий джиттер добавляем поверх, чтобы не было «слайда».
	var shake: float = pow(_trauma, trauma_power)

	var jitter := Vector2(randf_range(-0.25, 0.25), randf_range(-0.25, 0.25))
	var dir := (_impulse_dir + jitter).normalized()

	offset = _base_offset + dir * max_offset_pixels * shake
	rotation = _base_rotation + _impulse_roll * max_roll_radians * shake

	_trauma = maxf(_trauma - trauma_decay * delta, 0.0)


func add_trauma(amount: float) -> void:
	_on_damaged(amount / trauma_per_damage)
