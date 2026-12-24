extends Node2D
## The camera's framing is independent of the art's overscan.
const SHOP_FRAME := Vector2(3888.2,3888.2)
const FLOOR = preload("res://art/game/fields/sunmeadow.svg")
const WOODS = preload("res://art/game/fields/deepwood.svg")
const ROCK = preload("res://art/game/fields/shale.svg")
const BLOOM = preload("res://art/game/fields/buttercups.svg")
const FERN = preload("res://art/game/fields/fern.svg")
const SPROUT = preload("res://art/game/fields/seedling.svg")
const TUFTS = [
	preload("res://art/game/fields/grass0.svg"),
	preload("res://art/game/fields/grass1.svg"),
	preload("res://art/game/fields/grass2.svg")]
const BUSHES = [
	preload("res://art/game/fields/thicket0.svg"),
	preload("res://art/game/fields/thicket1.svg"),
	preload("res://art/game/fields/thicket2.svg")]
const LEAVES = [
	preload("res://art/game/fields/rosette0.svg"),
	preload("res://art/game/fields/rosette1.svg"),
	preload("res://art/game/fields/rosette2.svg"),
	preload("res://art/game/fields/rosette3.svg")]
var rng := RandomNumberGenerator.new()
var forest_rect: Rect2

func _ready() -> void:
	get_viewport().size_changed.connect(_resize)
	_resize()

func playable_rect() -> Rect2:
	var borders := get_node_or_null("../Borders")
	if not borders: return Rect2(-1216,-1224,2451,2453)
	var faces: Array[Rect2] = []
	for key in ["WallLeft","WallTop","WallRight","WallBottom"]:
		var wall := borders.get_node(key) as CollisionShape2D
		faces.append(wall.global_transform * wall.shape.get_rect())
	var corner := Vector2(faces[0].end.x,faces[1].end.y)
	return Rect2(corner,Vector2(faces[2].position.x,faces[3].position.y)-corner)

static func shop_zoom(screen: Vector2, combat_zoom: float) -> float:
	return minf(maxf(screen.x / SHOP_FRAME.x, screen.y / SHOP_FRAME.y)*2.1, combat_zoom*.78)

func _resize() -> void:
	# At the pullback the view spans at most SHOP_FRAME/2.1 unless zoom
	# is capped at 78% of combat zoom. Round out to whole tiles for stability.
	var screen := get_viewport_rect().size
	var camera := get_viewport().get_camera_2d()
	var zoom := camera.zoom.x if camera else 1.495
	forest_rect = forest_bounds(screen,zoom)
	queue_redraw()

static func forest_bounds(screen: Vector2, zoom: float) -> Rect2:
	# A resize can occur while a smaller window's shop zoom is still active.
	var half_view := screen*.5/minf(zoom,shop_zoom(screen,1.495))
	var tile := WOODS.get_size()
	var margin := ((half_view+Vector2.ONE*1500)/tile).ceil()*tile
	return Rect2(-margin,2*margin)

func _stamp(tex: Texture2D, at: Vector2, width: float, angle: float, tint := Color.WHITE) -> void:
	var size := tex.get_size()*(width/tex.get_width())
	draw_set_transform(at,angle,Vector2(-1 if rng.randi() % 2 else 1,1))
	draw_texture_rect(tex,Rect2(-size*.5,size),false,tint)

func _draw() -> void:
	# Draw once per viewport size. No gameplay random numbers or foliage nodes.
	rng.seed = 482533
	var lawn := playable_rect()
	draw_texture_rect(WOODS,forest_rect,true)
	draw_texture_rect(FLOOR,lawn.grow(3),false)
	for i in 304:
		var p := lawn.position+Vector2(rng.randf(),rng.randf())*lawn.size
		if p.length()<100: continue
		var tex: Texture2D = ROCK if i%5==0 else TUFTS[i%3]
		if i%7==0: tex = SPROUT
		if i%11==0: tex = BLOOM
		_stamp(tex,p,rng.randf_range(19,47),rng.randf_range(-.24,.24),Color(1,1,1,.8))
		if i%3==0: _stamp(TUFTS[(i+1)%3],p+Vector2(23,8),rng.randf_range(13,25),-.17)
	draw_set_transform(Vector2.ZERO)
	var corners := [lawn.position,Vector2(lawn.end.x,lawn.position.y),lawn.end,Vector2(lawn.position.x,lawn.end.y)]
	for band in 5:
		for side in 4:
			var start: Vector2 = corners[side]
			var span: Vector2 = corners[(side+1)%4]-start
			var dir := span.normalized()
			var out := dir.orthogonal()
			var t := 0.0
			while t<span.length():
				var p := start+dir*t
				var w := rng.randf_range(150,235)
				var angle := rng.randf_range(-.25,.25)
				match band:
					0,1:
						var color := Color("69779c") if band==0 else Color("9aa7b3")
						_stamp(BUSHES[rng.randi_range(0,2)],p+out*(225-112*band+rng.randf_range(-36,36)),w*1.43,angle,color)
						t+=rng.randf_range(90,152)
					2:
						draw_set_transform(Vector2.ZERO)
						draw_circle(p+out*32,65,Color("48313274"),true,-1,true)
						_stamp(BUSHES[rng.randi_range(0,2)],p+out*(w*(.37 if side%2 else .255)-17),w,angle)
						t+=rng.randf_range(65,95)
					3:
						var pick := rng.randi_range(0,3)
						var size := rng.randf_range(67,145)
						var plant: Texture2D = FERN if rng.randf()<.29 else LEAVES[pick]
						_stamp(plant,p+out*rng.randf_range(2,47),size,angle*1.4)
						t+=rng.randf_range(54,146)
					4:
						var tex: Texture2D = ROCK if rng.randf()<.18 else TUFTS[rng.randi_range(0,2)]
						if rng.randf()<.17: tex = BLOOM
						_stamp(tex,p-out*rng.randf_range(17,54),rng.randf_range(27,61),angle)
						t+=rng.randf_range(26,91)
	draw_set_transform(Vector2.ZERO)
