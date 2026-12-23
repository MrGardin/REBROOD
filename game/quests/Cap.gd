extends Node2D
## A nectar bonnet. World, compass and quest use the same small illustration.
const INK := Color("31192b")
const UI = preload("res://scripts/BroodUI.gd")
var age := 0.0
var picked := -1.0
var queen: Node2D


static func _blob(c: CanvasItem, path: PackedVector2Array, color: Color, weight := 0.0) -> void:
	var pts := PackedVector2Array()
	for i in path.size():
		var b := path[i]
		var a := (path[i-1]+b)*.5
		var d := (path[(i+1)%path.size()]+b)*.5
		for j in 5:
			var t := j*.2
			pts.append(a.lerp(b,t).lerp(b.lerp(d,t),t))
	c.draw_colored_polygon(pts,color)
	if weight>0:
		pts.append(pts[0])
		c.draw_polyline(pts,INK,weight,true)

static func leaf(c: CanvasItem, p: Vector2, angle: float, k: float) -> void:
	c.draw_set_transform(p,angle,Vector2.ONE*k)
	_blob(c,[Vector2(0,0),Vector2(3,-11),Vector2(22,-10),Vector2(26,-11),Vector2(18,1),Vector2(5,4)],Color("81c972"),2.6)
	c.draw_line(Vector2(1,1),Vector2(17,-6),Color("39675a"),2,true)
	c.draw_set_transform(Vector2.ZERO)

static func paint(c: CanvasItem, pos: Vector2, k: float, sway: float) -> void:
	c.draw_set_transform(pos,sway,Vector2.ONE*k)
	_blob(c,[Vector2(-13,-3),Vector2(-19,16),Vector2(-13,24),Vector2(9,24),Vector2(18,15),Vector2(10,-6)],Color("e9926f"),3.6)
	_blob(c,[Vector2(-12,1),Vector2(-17,15),Vector2(-10,21),Vector2(8,19),Vector2(12,9),Vector2(8,2)],Color("fff1be"))
	for x in [-8,6]:
		c.draw_circle(Vector2(x,11),2.55,INK,true,-1,true)
		c.draw_circle(Vector2(x-.55,10),.84,Color.WHITE,true,-1,true)
		c.draw_circle(Vector2(x*1.42,15),2,Color("f99180"),true,-1,true)
	c.draw_arc(Vector2(-1,13),2.7,0,PI,9,INK,1.4,true)
	# Slanted cap, rolled plum underside and a hanging bead of syrup.
	_blob(c,[Vector2(-35,3),Vector2(-29,-18),Vector2(-17,-31),Vector2(2,-38),Vector2(19,-34),Vector2(31,-23),Vector2(37,-7),Vector2(27,-1),Vector2(8,4),Vector2(-17,8)],Color("803958"),4)
	_blob(c,[Vector2(-32,2),Vector2(-27,-16),Vector2(-17,-28),Vector2(2,-36),Vector2(19,-31),Vector2(33,-16),Vector2(33,-9),Vector2(22,-11),Vector2(-3,-8),Vector2(-18,-2)],Color("eb4767"))
	_blob(c,[Vector2(-25,-9),Vector2(-18,-27),Vector2(2,-35),Vector2(16,-31),Vector2(28,-21),Vector2(6,-23),Vector2(-10,-18)],Color("ff896e"))
	_blob(c,[Vector2(-30,1),Vector2(-10,-8),Vector2(14,-12),Vector2(33,-11),Vector2(25,-7),Vector2(-1,-3)],Color("ffb65e"))
	_blob(c,[Vector2(-17,-20),Vector2(-12,-30),Vector2(0,-31),Vector2(3,-24),Vector2(-5,-18)],Color("fff2b9"))
	c.draw_circle(Vector2(15,-21),4.4,Color("ffdc92"),true,-1,true)
	c.draw_circle(Vector2(-21,-12),2.85,Color("fff8cc"),true,-1,true)
	_blob(c,[Vector2(23,-9),Vector2(28,-10),Vector2(32,4),Vector2(25,10),Vector2(21,5)],Color("ffbc56"),2.5)
	c.draw_circle(Vector2(25,2),1.9,Color("fff2c8"),true,-1,true)
	c.draw_set_transform(Vector2.ZERO)

func collect(target: Node2D) -> void:
	picked = 0
	queen = target
	z_index = 3000
	scale = Vector2.ONE

func _process(dt: float) -> void:
	age+=dt
	if picked>=0:
		picked += dt
		if picked>=.63: queue_free()
	queue_redraw()

func _draw() -> void:
	if picked>=0:
		var u := minf(1,picked/.42)
		var end := to_local(queen.global_position)+Vector2(0,-32)
		var p := end*u*u+Vector2.UP*74*sin(PI*u)
		if u<1: paint(self,p,1+.22*sin(PI*u)-u*u,.66*u)
		for i in 7:
			var t := picked/.63
			var a := i*TAU/7+t*.63
			leaf(self,Vector2.from_angle(a)*(12+48*t)+Vector2.UP*39*sin(PI*t),a+t*3,.86*(1-t))
		var label := Vector2(-19,-39-105*picked)
		draw_string_outline(UI.FONT,label,"+1",0,-1,28,7,INK)
		draw_string(UI.FONT,label,"+1",0,-1,28,Color("fff5ab"))
		return
	var bob := sin(age*3.2)
	draw_set_transform(Vector2(0,12),0,Vector2(1,.35))
	draw_circle(Vector2.ZERO,39,Color("41213474"),true,-1,true)
	leaf(self,Vector2(-6,12),-2.44+.07*bob,1.14)
	leaf(self,Vector2(7,12),-.25-.06*bob,1.16)
	leaf(self,Vector2(-9,13),-3.15,.83)
	paint(self,Vector2(0,-9+1.8*bob),1,.05*bob)
