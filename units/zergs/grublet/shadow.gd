extends Sprite2D

@export_range(0.0, 0.15, 0.005) var pulse_strength: float = 0.025
@export_range(0.1, 5.0, 0.1) var pulse_frequency: float = 1.4

@export_group("Jump Shadow")
## Scale multiplier at the top of the jump. 0.68 means the shadow becomes 32% smaller.
@export_range(0.1, 1.0, 0.01) var airborne_scale: float = 0.68
## Opacity multiplier at the top of the jump.
@export_range(0.0, 1.0, 0.01) var airborne_alpha: float = 0.72

var _base_scale: Vector2
var _base_self_modulate: Color
var _pulse_time: float = 0.0
var _airborne_amount: float = 0.0


func _ready() -> void:
	_base_scale = scale
	_base_self_modulate = self_modulate


## Called by Grublet while its visual sprite follows the jump arc.
## The shadow itself is never moved vertically, only scaled/faded.
func set_airborne_amount(amount: float) -> void:
	_airborne_amount = clampf(amount, 0.0, 1.0)


func _process(delta: float) -> void:
	_pulse_time += delta * pulse_frequency * TAU

	var pulse: float = sin(_pulse_time) * pulse_strength
	var jump_scale: float = lerpf(1.0, airborne_scale, _airborne_amount)
	scale = Vector2(
		_base_scale.x * (1.0 + pulse) * jump_scale,
		_base_scale.y * (1.0 - pulse) * jump_scale
	)

	var alpha_multiplier := lerpf(1.0, airborne_alpha, _airborne_amount)
	self_modulate = Color(
		_base_self_modulate.r,
		_base_self_modulate.g,
		_base_self_modulate.b,
		_base_self_modulate.a * alpha_multiplier
	)
