extends Node2D
## Low-density highlights pass behind moving units. Does not consume gameplay RNG.
const GLINT := preload("res://art/shop/glint.svg")
var clock := 0.0

func _ready() -> void:
	z_index = -3650
	z_as_relative = false

func _process(dt: float) -> void:
	if RunSession.shop_pending:
		visible=false
		return
	visible=true
	clock+=dt
	queue_redraw()

func _draw() -> void:
	var view := get_viewport()
	var inv := view.get_canvas_transform().affine_inverse()
	var screen := view.get_visible_rect().size
	for i in 32:
		var age := fposmod(clock*(0.084+0.013*(i%4))+i*0.31,1.0)
		var seed_pos := Vector2(fposmod(0.17+0.618034*i,1.0),fposmod(0.6+0.75488*i,1.0))
		var pos := inv*(seed_pos*screen+Vector2(sin(clock*0.67+i)*17,45-90*age))
		var side := (6+i%7)*(1.0+0.25*sin(clock*2.2+i))
		var alpha := pow(sin(PI*age),2.0)*0.49
		draw_texture_rect(GLINT,Rect2(pos-Vector2.ONE*side*0.5,Vector2.ONE*side),false,Color(1,0.94,0.69,alpha))
