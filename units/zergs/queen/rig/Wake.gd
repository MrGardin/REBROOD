extends Node2D
## World-space history in ground coordinates. At most 18 segments, one draw.
const SHADER = preload("res://units/zergs/queen/rig/Wake.gdshader")
const LIFE := .59
const PERIOD := 1./30.
const N := 19
const FOOT := Vector2(0.,30.)
const PROJECTION := Vector2(1.,.66)
var ink := ShaderMaterial.new()
var knots := PackedVector4Array()
var history := PackedVector4Array()
var bounds := Rect2()
var timer := 0.
var travel := 0.

func _init() -> void:
	name = "JellyWake"
	top_level = true
	z_as_relative = false
	z_index = -3210
	ink.shader = SHADER
	material = ink
	knots.resize(N)
	hide()

func clear() -> void:
	history.clear()
	timer = 0.
	travel = 0.
	hide()

func advance(current: Vector2, delta_pos: Vector2, dt: float) -> void:
	var g:=RunSession.family
	var tint:int=g.wardrobe.get("trail",0)
	if tint==0 and g.wardrobe.get("body")==2: tint=6
	ink.set_shader_parameter("pigment",Color(["ffffff","8cdafa","eaf870","64dcff","ff88ac","ffb342","c450ff"][tint]))
	var here := (current+FOOT)/PROJECTION
	var delta_ground := delta_pos/PROJECTION
	var path := delta_ground.length()
	# Bound the visible length, including after speed upgrades.
	while not history.is_empty() and travel+path-history[0].w>165.+g.stage(5)*31.:
		history.remove_at(0)
	var moving := path>.01
	if history.is_empty() and not moving: return
	for i in range(history.size()-1,-1,-1):
		history[i].z += dt
		if history[i].z >= LIFE: history.remove_at(i)
	if moving:
		if history.is_empty():
			history.append(Vector4(here.x-delta_ground.x,here.y-delta_ground.y,dt,travel))
			timer = 0.
		timer += dt
		while timer>=PERIOD:
			timer -= PERIOD
			var u := 1.-timer/maxf(dt,.00001)
			var p := here-delta_ground*(1.-u)
			history.push_back(Vector4(p.x,p.y,timer,travel+path*u))
		travel += path
	elif timer>0.:
		history.append(Vector4(here.x,here.y,dt,travel))
		timer = 0.
	if history.is_empty():
		clear()
		return
	while history.size()>N-1: history.remove_at(0)
	# Localize before sending the points to keep precision on large maps.
	global_position = current+FOOT
	bounds = Rect2(Vector2.ZERO,Vector2.ZERO)
	for i in history.size():
		var k := history[i]
		var d := Vector2(k.x,k.y)-here
		bounds = bounds.expand(d*PROJECTION)
		knots[i] = Vector4(d.x,d.y,k.z/LIFE,k.w)
	var n := history.size()
	if moving:
		knots[n] = Vector4(0,0,0,travel)
		n+=1
	visible = n>1
	if visible:
		ink.set_shader_parameter("samples",knots)
		ink.set_shader_parameter("count",n)
		bounds = bounds.grow(27.)
		queue_redraw()

func _draw() -> void:
	draw_rect(bounds,Color.WHITE)
