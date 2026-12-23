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
		var tip := points[-1]
		var dir := points[-4].direction_to(tip)
		var wing := dir.orthogonal()*w*1.9
		var arrow := PackedVector2Array([tip+dir*w,tip-dir*w*2.4+wing,tip-dir*w*2.4-wing,tip+dir*w])
		draw_polyline(points,BroodUI.INK,w+2.8,true)
		draw_polyline(arrow,BroodUI.INK,2.8,true)
		draw_polyline(points,Color("74e1ff"),w,true)
		draw_colored_polygon(arrow,Color("ffe195"))
		# Five small pixels travel along the actual curve. Leave a pause at the tip.
		var travel := fposmod(clock*0.53+lane*0.25,1.0)*1.45
		if travel < 1.0:
			var p := points[roundi(n*travel)].round()
			var dot := maxf(1.0,roundf(w*0.48))
			var light := Color("fff6c4")
			light.a = smoothstep(0.0,0.12,travel)*smoothstep(0.0,0.12,1.0-travel)
			for side in [Vector2.UP,Vector2.DOWN,Vector2.LEFT,Vector2.RIGHT,Vector2.ZERO]:
				draw_rect(Rect2(p+(side-Vector2.ONE*0.5)*dot,Vector2.ONE*dot),light)
