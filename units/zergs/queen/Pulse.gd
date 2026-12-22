extends AnimatedSprite2D

@export_range(0.0, 0.15, 0.005) var pulse_strength: float = 0.025
@export_range(0.1, 5.0, 0.1) var pulse_frequency: float = 1.4

var _base_scale: Vector2
var _pulse_time: float = 0.0


func _ready() -> void:
	_base_scale = scale


func _process(delta: float) -> void:
	_pulse_time += delta * pulse_frequency * TAU

	var pulse: float = sin(_pulse_time) * pulse_strength
	scale = Vector2(
		_base_scale.x * (1.0 + pulse),
		_base_scale.y * (1.0 - pulse)
	)
