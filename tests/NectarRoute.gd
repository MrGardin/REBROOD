extends RefCounted
## Follow successive chords. Uses the production brush diameter, no progress cheats.
static func route(zone: Node2D) -> Array[Vector2]:
	var points: Array[Vector2] = []
	var r: float = zone.radius - zone.BRUSH*.65
	var y := -r
	var sign_x := 1
	while y<=r:
		var x := sqrt(maxf(0,r*r-y*y))*sign_x
		points.append(zone.global_position + Vector2(-x,y))
		points.append(zone.global_position + Vector2(x,y))
		y += zone.BRUSH*1.72
		sign_x = -sign_x
	return points

static func complete(q: Control) -> void:
	for point in route(q.field):
		while not q.finished and q.queen.global_position!=point:
			q.queen.global_position = q.queen.global_position.move_toward(point,25)
			q._process(.1)
