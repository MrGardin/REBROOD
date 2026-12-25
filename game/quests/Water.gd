extends Node2D
const EXTENT:=Vector2(124,89)
var water:=ShaderMaterial.new()
func _init() -> void:
	z_as_relative=false
	z_index=-3310
	water.shader=preload("Water.gdshader")
	material=water

func advance(t: float, flash: float) -> void:
	water.set_shader_parameter("clock",t)
	water.set_shader_parameter("splash",flash)

func _draw() -> void:
	draw_rect(Rect2(-EXTENT,EXTENT*2.),Color.WHITE)
