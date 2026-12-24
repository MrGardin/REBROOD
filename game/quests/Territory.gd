extends Node2D
## One bit of coverage per sample. The texture and the counter share a mask.
const BRUSH := 40.0
const CELL := 2.0
const UI = preload("res://scripts/BroodUI.gd")
const MARK = preload("res://art/game/fields/royal_nectar.svg")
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
	surface.show_behind_parent = true
	add_child(surface)

func reset(center: Vector2, seconds: float) -> void:
	if fade and fade.is_valid(): fade.kill()
	modulate.a = 1.0
	global_position = center
	# Area grows with the time available. Snap the diameter to whole texels.
	var n := roundi(516.0 * sqrt(seconds / 37.0) / CELL)
	radius = n * CELL * .5
	mask = Image.create(n,n,false,Image.FORMAT_L8)
	mask.fill(Color.BLACK)
	surface.texture = ImageTexture.create_from_image(mask)
	surface.scale = Vector2.ONE * CELL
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
	queue_redraw()

func trace(point: Vector2) -> void:
	var p := to_local(point)
	if won or p.length_squared() > radius*radius:
		tracking = false
		return
	if tracking and last == p: return
	# Do not draw a chord across the zone on re-entry or teleportation.
	var a := last if tracking and last.distance_to(p) <= BRUSH*2.0 else p
	tracking = true
	last = p
	var before := covered
	var offset := Vector2.ONE * (radius - CELL*.5)
	var lo := ((p.min(a) + offset - Vector2.ONE*BRUSH)/CELL).ceil().max(Vector2.ZERO)
	var hi := ((p.max(a) + offset + Vector2.ONE*BRUSH)/CELL).floor().min(Vector2.ONE*(mask.get_width()-1))
	var delta := p-a
	var length_sq := maxf(.00001,delta.length_squared())
	for y in range(int(lo.y),int(hi.y)+1):
		for x in range(int(lo.x),int(hi.x)+1):
			if mask.get_pixel(x,y).r > 0: continue
			var sample := Vector2(x,y)*CELL - offset
			if sample.length_squared() > radius*radius: continue
			var t := clampf((sample-a).dot(delta)/length_sq,0,1)
			if sample.distance_squared_to(a+delta*t) <= BRUSH*BRUSH:
				mask.set_pixel(x,y,Color.WHITE)
				covered += 1
	if before != covered:
		(surface.texture as ImageTexture).update(mask)

func seal() -> void:
	won = true
	fade = create_tween()
	fade.tween_property(ink,"shader_parameter/won",1.0,.65)
	fade.tween_property(self,"modulate:a",0.0,.52)
	fade.tween_callback(hide)
	queue_redraw()

func _draw() -> void:
	if radius<=0: return
	var rim := UI.UP if won else Color("ffda89")
	draw_circle(Vector2(0,3),radius,UI.CAST,false,9,true)
	draw_circle(Vector2.ZERO,radius,UI.INK,false,7,true)
	draw_circle(Vector2.ZERO,radius,rim,false,3.5,true)
	for i in 48:
		var a := TAU*i/48.
		draw_arc(Vector2.ZERO,radius-9,a+.027,a+.102,8,Color(rim,.76),2,true)
		if i%6==0:
			draw_set_transform(Vector2.from_angle(a)*radius,PI*.25)
			draw_rect(Rect2(-7,-7,14,14),UI.INK)
			draw_rect(Rect2(-4.5,-4.5,9,9),rim)
			draw_set_transform(Vector2.ZERO)
	draw_set_transform(Vector2.ZERO)
	UI.stamp(self,MARK,Rect2(-34,-radius-47,68,68))
