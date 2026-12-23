extends Node2D
## Short double discharge. Geometry is stable between pulses and uses a local RNG.
const LIFE := 0.265
var span := 0.0
var age := 0.0
var paths := []
var rng := RandomNumberGenerator.new()
var delay := 0.0

func strike(a: Vector2, b: Vector2, hop: int) -> void:
	top_level = true
	global_position = a
	global_rotation = a.direction_to(b).angle()
	z_index = 3340
	span = maxf(1.0,a.distance_to(b))
	delay = hop*0.034
	rng.randomize()
	_shape(1.0)

func _shape(side: float) -> void:
	paths.clear()
	var h := minf(span*0.175,22.0)*side
	var spine := PackedVector2Array()
	for raw in [Vector2.ZERO,Vector2(.18,-.33),Vector2(.27,-.09),Vector2(.52,-.86),Vector2(.436,.48),Vector2(.70,-.1),Vector2(.68,.62),Vector2(.86,.24),Vector2(1,0)]:
		spine.append(Vector2(raw.x*span,raw.y*h*rng.randf_range(.82,1.15)))
	paths.append(spine)
	if span<47: return
	for j in [1,4,6]:
		var start := spine[j]
		var sign_y := -1.0 if j==1 else 1.0
		var l := h*sign_y*rng.randf_range(0.83,1.25)
		var reach := absf(l)
		paths.append(PackedVector2Array([start,start+Vector2(.45*reach,.53*l),start+Vector2(.23*reach,.59*l),start+Vector2(reach,1.35*l)]))

func _process(dt: float) -> void:
	var before := age-delay
	age+=dt
	if age-delay>=LIFE:
		queue_free()
		return
	if before<.105 and age-delay>=.105: _shape(-.74)
	queue_redraw()

func _draw() -> void:
	var t := age-delay
	if t<0: return
	var intensity := maxf(1.0-smoothstep(.01,.112,t),.84*smoothstep(.094,.12,t)*(1.0-smoothstep(.13,LIFE,t)))
	# Avoid degenerate polygons at the very end of the fade.
	if intensity<.02: return
	var weight := minf(1.0,span/70)*(.54+.46*intensity)
	var core := Color("fff8cd",intensity)
	var aqua := Color("77f5ff",intensity)
	for j in paths.size():
		var p: PackedVector2Array = paths[j]
		var w := weight*(1.0 if j==0 else .39)
		draw_polyline(p,Color("399bff",.17*intensity),19*w,true)
		draw_polyline(p,Color("23409e",.85*intensity),10*w,true)
		draw_polyline(p,aqua,7*w,true)
		draw_polyline(p,core,3.4*w,true)
		if j==0:
			# Pointed facets on the two bends, like the lightning badge.
			for i in [3,6]:
				var dir := (p[i]-p[i+1]).normalized()
				var wing := dir.orthogonal()*3.4*w
				draw_colored_polygon(PackedVector2Array([p[i]+dir*4*w,p[i]-dir*8*w+wing,p[i]-dir*8*w-wing]),core)
	var end := Vector2(span,0)
	for pos in [Vector2.ZERO,end]:
		for ring in 4:
			draw_circle(pos,(9.0+ring*4)*intensity,Color("70efff",.11*intensity),true,-1,true)
		draw_circle(pos,5.5*intensity,core,true,-1,true)
	for i in 7:
		var dir := Vector2.from_angle(i*TAU/7+span)
		var pos := end+dir*(8.0+(t*112.0)*(0.81+0.17*(i%3)))
		var v := dir.orthogonal()*1.9*intensity
		draw_colored_polygon(PackedVector2Array([pos+dir*7.0*intensity,pos+v,pos-dir*4.0*intensity,pos-v]),aqua if i%2 else core)
