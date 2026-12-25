extends Node2D
## Distances are measured on the ground plane. Projection only happens at
## the boundary between that plane and the rest of the 2D game.
const BRUSH := 34.0
const CELL := 2.0
const PLANE := Vector2(1.0,0.66)
const PAD := 26.0
const FEATHER := 6.0
const PAINT = preload("res://game/quests/Nectar.gdshader")
var radius := 0.0
var covered := 0
var area := 0
var mask: Image
var surface := Sprite2D.new()
var ink := ShaderMaterial.new()
var last := Vector2.ZERO
var tracking := false
var won := false
var fade: Tween

func _init() -> void:
	z_index = -3996
	ink.shader = PAINT
	surface.material = ink
	surface.texture_filter = TEXTURE_FILTER_LINEAR
	surface.texture_repeat = TEXTURE_REPEAT_DISABLED
	add_child(surface)

func ground_to_world(p: Vector2) -> Vector2:
	return to_global(p * PLANE)

func contains_world(point: Vector2) -> bool:
	return (to_local(point) / PLANE).length_squared() <= radius*radius

func reset(center: Vector2, seconds: float) -> void:
	if fade and fade.is_valid(): fade.kill()
	modulate.a = 1.0
	global_position = center
	var n := roundi(718.0 * sqrt(seconds / 37.0) / CELL)
	radius = n * CELL * .5
	mask = Image.create(n,n,false,Image.FORMAT_L8)
	mask.fill(Color.BLACK)
	surface.texture = ImageTexture.create_from_image(mask)
	# The border extends beyond the mask and never contributes to the score.
	var extent := (radius + PAD) * PLANE
	surface.scale = 2.0 * extent / n
	ink.set_shader_parameter("extent",extent)
	ink.set_shader_parameter("axes",radius * PLANE)
	area = 0
	covered = 0
	won = false
	tracking = false
	for y in n:
		var row := (y + .5) * CELL - radius
		var half_row := sqrt(radius * radius - row * row)
		area += floori((radius + half_row)/CELL - .5) - ceili((radius - half_row)/CELL - .5) + 1
	ink.set_shader_parameter("won",0.0)
	ink.set_shader_parameter("age",0.0)
	show()

func trace(point: Vector2) -> void:
	if won or not contains_world(point):
		tracking = false
		return
	var p := to_local(point) / PLANE
	if tracking and last == p: return
	# The threshold is in world units, independent of travel direction.
	var a := last if tracking and ((last-p)*PLANE).length() <= BRUSH*2.0 else p
	tracking = true
	last = p
	var changed := false
	var offset := Vector2.ONE * (radius - CELL*.5)
	var reach := Vector2.ONE * (BRUSH + FEATHER)
	var lo := ((p.min(a) + offset - reach)/CELL).ceil().max(Vector2.ZERO)
	var hi := ((p.max(a) + offset + reach)/CELL).floor().min(Vector2.ONE*(mask.get_width()-1))
	var delta := p-a
	var length_sq := maxf(.00001,delta.length_squared())
	for y in range(int(lo.y),int(hi.y)+1):
		for x in range(int(lo.x),int(hi.x)+1):
			var old := mask.get_pixel(x,y).r8
			if old == 255: continue
			var sample := Vector2(x,y)*CELL - offset
			if sample.length_squared() > radius*radius: continue
			var t := clampf((sample-a).dot(delta)/length_sq,0,1)
			var distance := sample.distance_to(a+delta*t)
			# A narrow distance ramp makes a smooth contour at any zoom.
			# The high bit is exactly the old binary coverage test.
			var value := clampi(floori(128.0 + (BRUSH-distance)*128.0/FEATHER),0,255)
			if value <= old: continue
			if old < 128 and value >= 128: covered += 1
			mask.set_pixel(x,y,Color8(value,value,value))
			changed = true
	if changed: (surface.texture as ImageTexture).update(mask)

func seal() -> void:
	won = true
	fade = create_tween()
	fade.tween_property(ink,"shader_parameter/won",1.0,.65)
	fade.tween_property(self,"modulate:a",0.0,.52)
	fade.tween_callback(hide)
