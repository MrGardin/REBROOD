extends RefCounted
## The same fraction drives both the pause card and HUD.
const UI = preload("res://scripts/BroodUI.gd")
static func bar(c: CanvasItem, rect: Rect2, value: int, goal: int) -> void:
	c.draw_style_box(UI.box(UI.INK,UI.RIM,7,2),rect)
	if value <= 0: return
	var inner := rect.grow(-3)
	inner.size.x *= minf(1.,value/float(goal))
	var tint := UI.UP if value >= goal else Color("9565ee")
	c.draw_style_box(UI.box(tint,tint,4,0),inner)
	if inner.size.x>8:
		c.draw_line(inner.position+Vector2(3,2),inner.position+Vector2(inner.size.x-3,2),Color("fff2d4a8"),2,true)
