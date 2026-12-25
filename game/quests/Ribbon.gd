extends Node2D
## Share the queen's wake shader. Bound each draw to 18 short segments.
const Wake=preload("res://units/zergs/queen/rig/Wake.gd")
var strips: Array[Node2D]=[]

func _init() -> void:
	z_as_relative=false
	z_index=-3280

func advance(path: PackedVector2Array, events: Array) -> void:
	var count:=0
	for event in events:
		if event.key=="loop":
			var ring: PackedVector2Array=event.points.duplicate()
			ring.append(ring[0])
			count=_emit_path(ring,count,event.life/event.span)
	count=_emit_path(path,count,0.)
	for i in range(count,strips.size()): strips[i].hide()

func _emit_path(path: PackedVector2Array,start: int,age: float) -> int:
	var distance:=0.
	for at in range(0,path.size()-1,Wake.N-1):
		if strips.size()==start:
			var strip:=Wake.new()
			strip.top_level=false
			strip.z_index=-3280
			strips.append(strip)
			add_child(strip)
		var segment=strips[start]
		var n:=mini(Wake.N,path.size()-at)
		segment.position=path[at]+Wake.FOOT
		var box:=Rect2()
		for i in n:
			var local: Vector2=path[at+i]-path[at]
			if i: distance+=path[at+i].distance_to(path[at+i-1])
			box=box.expand(local)
			var v:=local/Wake.PROJECTION
			segment.knots[i]=Vector4(v.x,v.y,age+.2*(1.-(at+i)/float(path.size())),distance)
		segment.bounds=box.grow(27.)
		segment.ink.set_shader_parameter("samples",segment.knots)
		segment.ink.set_shader_parameter("count",n)
		segment.show()
		segment.queue_redraw()
		start+=1
	return start
