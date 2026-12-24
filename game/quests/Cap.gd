extends RefCounted
## The HUD and pause snapshot both show the actual area percentage up to the goal.
const UI = preload("res://scripts/BroodUI.gd")
const MARK = preload("res://art/game/fields/royal_nectar.svg")
const TARGET := 75

static func label(value: int) -> String:
	return LocaleManager.text("DONE") if value >= TARGET else "%d%% / %d%%" % [value,TARGET]

static func bar(c: CanvasItem, rect: Rect2, value: int) -> void:
	c.draw_style_box(UI.box(UI.INK,UI.RIM,7,2),rect)
	if value <= 0: return
	var inner := rect.grow(-3)
	inner.size.x *= minf(1.,value/float(TARGET))
	var tint := UI.UP if value >= TARGET else Color("f574b5")
	c.draw_style_box(UI.box(tint,tint,4,0),inner)
	if inner.size.x>8:
		c.draw_line(inner.position+Vector2(3,2),inner.position+Vector2(inner.size.x-3,2),Color("fff2d4a8"),2,true)
