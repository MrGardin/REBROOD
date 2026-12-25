extends Sprite2D
## Movement and recoil are composed below the jump transform.
var actor := preload("res://mutations/Hatchling.gd").new()

func _ready() -> void:
	add_child(actor)
	self_modulate.a=0.
	actor.dress(0)

func dress(bits: int, coat: Material) -> void:
	actor.dress(bits,coat)
	actor._process(0.)

func react(flag: int) -> void:
	actor.react(flag)
