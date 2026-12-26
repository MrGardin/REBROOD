extends Control
## An outer lane for each pair keeps intervening sockets readable.
var pairs: Dictionary
var clock := 0.0
var ratio: float

func _process(dt: float) -> void:
	clock+=dt
	queue_redraw()

func _draw() -> void:
	var c := size*0.5
	var unit := size.x*ratio
	var lane := 0
	for i in pairs:
		var j: int = pairs[i]
		var a := -PI/2+TAU*int(i)/5
		var sweep := TAU*posmod(j-int(i),5)/5
		var points := PackedVector2Array()
		var n := ceili(22*sweep)
		for k in n+1:
			var t := float(k)/n
			var angle := a+0.31+(sweep-0.62)*t
			var radius := 0.626+(0.139+lane*0.065)*sin(t*PI)
			points.append(c+Vector2.from_angle(angle)*unit*radius)
		lane+=1
		var w := maxf(1.7,unit*0.034)
		# A travelling chain of droplets marks the clockwise receiver.
		var tex:=preload("res://art/morph/quest/15.png")
		for step in 9:
			var phase:=fposmod(clock*.53+step/9.,1.)
			var pos:=points[roundi(phase*n)]
			var span:=Vector2.ONE*w*(1.4+1.76*phase)*sin(phase*PI)
			draw_texture_rect(tex,Rect2(pos-span*.5,span),false)
		var badge:=Vector2.ONE*w*4.4
		draw_texture_rect(preload("res://art/morph/shop/double.png"),Rect2(points[-1]-badge*.5,badge),false)
