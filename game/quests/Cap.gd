extends Node2D
const INK := Color("311a32")
const STAR := preload("res://art/shop/glint.svg")
var age := 0.0


static func paint(c: CanvasItem, pos: Vector2, k: float, sway: float) -> void:
	c.draw_set_transform(pos,sway,Vector2.ONE*k)
	c.draw_circle(Vector2(0,5),15,INK,true,-1,true)
	c.draw_circle(Vector2(0,5),12,Color("ffc285"),true,-1,true)
	c.draw_circle(Vector2(-2,3),10,Color("fff3b6"),true,-1,true)
	for x in [-5,5]: c.draw_circle(Vector2(x,6),2,INK,true,-1,true)
	c.draw_set_transform(pos+Vector2(0,-10)*k,sway,Vector2(1,.76)*k)
	for layer in [[0,26,INK],[0,22,Color("b44046")],[-4,20,Color("ff7746")]]:
		c.draw_circle(Vector2(0,layer[0]),layer[1],layer[2],true,-1,true)
	for dot in [Vector3(-11,-12,5),Vector3(7,-9,6),Vector3(-3,4,4),Vector3(15,4,3)]:
		c.draw_circle(Vector2(dot.x,dot.y),dot.z,Color("fff7bd"),true,-1,true)
	c.draw_set_transform(Vector2.ZERO)

func _process(dt: float) -> void:
	age+=dt
	queue_redraw()

func _draw() -> void:
	var bob := sin(age*3.8)
	draw_set_transform(Vector2(0,10),0,Vector2(1,.42))
	draw_circle(Vector2.ZERO,32,Color("33152b69"),true,-1,true)
	draw_arc(Vector2.ZERO,38+bob*4,0,TAU,48,Color("ffdf86bd"),3,true)
	draw_set_transform(Vector2.ZERO)
	paint(self,Vector2(0,-9+bob*3),1,.065*bob)
	for i in 3:
		var u := fposmod(age*.62+i*.333,1)
		var p := Vector2(cos(i*3+u)*31,5-u*65)
		var s := Vector2.ONE*16*sin(PI*u)
		draw_texture_rect(STAR,Rect2(p-s*.5,s),false)
