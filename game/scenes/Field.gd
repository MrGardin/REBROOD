extends Node2D
## The camera's framing is independent of the art's overscan.
const SHOP_FRAME := Vector2(3888.2,3888.2)
const FLOOR = preload("res://art/game/fields/sunmeadow.svg")
const ROCK = preload("res://art/game/fields/shale.svg")
const BLOOM = preload("res://art/game/fields/buttercups.svg")
const SPROUT = preload("res://art/game/fields/seedling.svg")
const TUFTS = [
	preload("res://art/game/fields/grass0.svg"),
	preload("res://art/game/fields/grass1.svg"),
	preload("res://art/game/fields/grass2.svg")]
const TREES = preload("res://art/game/fields/ancients.png")
const UNDERSTORY = preload("res://art/game/fields/understory.png")
const WIND = preload("res://game/scenes/Canopy.gdshader")
const LIGHT = preload("res://game/scenes/Glade.gdshader")
const CONTACT = preload("res://art/game/contact.tres")
const CELL := 512.0
# Bottom of the visible silhouette inside each 512px tile. Transparent
# padding below the roots must not change which neighbour is in front.
const TREE_FEET := [487,481,487,491,488,491]
const PLANT_FEET := [485,473,449,479,460,482]
const BLEED := 64.0
var rng := RandomNumberGenerator.new()
var forest_rect: Rect2
var lighting := ShaderMaterial.new()
var layers: Array[ShaderMaterial] = []
var clock := 0.0

func _ready() -> void:
	rng.seed = 482533
	get_viewport().size_changed.connect(_resize)
	_resize()
	var lawn := playable_rect()
	var floor_sprite := Sprite2D.new()
	floor_sprite.name = "Clearing"
	floor_sprite.texture = FLOOR
	floor_sprite.position = lawn.get_center()
	var extent := lawn.size + Vector2.ONE * (BLEED * 2.0)
	floor_sprite.scale = extent / FLOOR.get_size()
	lighting.shader = LIGHT
	lighting.set_shader_parameter("extent",extent)
	floor_sprite.material = lighting
	add_child(floor_sprite)
	# Static draw commands are cached separately from the moving canopy.
	var herbs := Node2D.new()
	herbs.name = "GroundCover"
	herbs.draw.connect(_draw_herbs.bind(herbs,lawn))
	add_child(herbs)
	_woodland(lawn)
	_process(0.0)

func _process(delta: float) -> void:
	clock += delta
	var camera := get_viewport().get_camera_2d()
	var eye := camera.get_screen_center_position() if camera else Vector2.ZERO
	lighting.set_shader_parameter("clock",clock)
	for layer in layers:
		layer.set_shader_parameter("clock",clock)
		layer.set_shader_parameter("eye",eye)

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
	var tile := Vector2(512,512)
	var margin := ((half_view+Vector2.ONE*1500)/tile).ceil()*tile
	return Rect2(-margin,2*margin)

func _draw() -> void:
	draw_rect(forest_rect,Color("102331"))

func _herb(canvas: Node2D, tex: Texture2D, at: Vector2, w: float, angle: float) -> void:
	var size := tex.get_size() * (w / tex.get_width())
	canvas.draw_set_transform(at,angle)
	canvas.draw_texture_rect(tex,Rect2(-size*.5,size),false,Color(.88,1,.94,.82))

func _draw_herbs(canvas: Node2D, lawn: Rect2) -> void:
	var scatter := RandomNumberGenerator.new()
	scatter.seed = 45228
	for i in 380:
		var p := lawn.position + Vector2(scatter.randf(),scatter.randf()) * lawn.size
		if p.length() < 100: continue
		var tex: Texture2D = ROCK if i%5 == 0 else TUFTS[i%3]
		if i%7 == 0: tex = SPROUT
		if i%11 == 0: tex = BLOOM
		_herb(canvas,tex,p,scatter.randf_range(18,43),scatter.randf_range(-.19,.19))
		if i%3 == 0: _herb(canvas,TUFTS[(i+1)%3],p+Vector2(23,8),19,-.17)
	for side in 4:
		var edge := _edge(lawn,side)
		var t := 0.0
		while t < edge.size.length():
			var p := edge.position + edge.size.normalized() * t - edge.size.normalized().orthogonal() * scatter.randf_range(12,64)
			var id := scatter.randi_range(0,2)
			_herb(canvas,ROCK if scatter.randf()<.17 else TUFTS[id],p,scatter.randf_range(21,49),scatter.randf_range(-.17,.17))
			t += scatter.randf_range(28,79)
	canvas.draw_set_transform(Vector2.ZERO)

func _wind(lift: float, breeze: float) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = WIND
	mat.set_shader_parameter("lift",lift)
	mat.set_shader_parameter("breeze",breeze)
	layers.append(mat)
	return mat

func _plant(parent: Node2D, sheet: Texture2D, id: int, root: Vector2, width: float,
		height: float, mat: ShaderMaterial, tint: Color) -> void:
	var sprite := Sprite2D.new()
	sprite.texture = sheet
	sprite.texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	sprite.texture_repeat = TEXTURE_REPEAT_DISABLED
	sprite.region_enabled = true
	sprite.region_rect = Rect2((id%3)*CELL,floori(id/3.0)*CELL,CELL,CELL)
	sprite.region_filter_clip_enabled = true
	sprite.centered = false
	var foot_y: float = TREE_FEET[id] if sheet == TREES else PLANT_FEET[id]
	sprite.offset = Vector2(-CELL*.5,-foot_y)
	sprite.position = root - Vector2.DOWN * height * (1.0 - foot_y/CELL)
	sprite.scale = Vector2(width if rng.randf()<.5 else -width,height) / CELL
	sprite.material = mat
	sprite.self_modulate = tint
	parent.add_child(sprite)
	# Include the maximum shader sway in the visibility bounds.
	RenderingServer.canvas_item_set_custom_rect(sprite.get_canvas_item(),true,sprite.get_rect().grow(90.0))

func _shadow(parent: Node2D, at: Vector2, width: float, depth: float) -> void:
	var cast := Sprite2D.new()
	cast.position = at
	cast.texture = CONTACT
	cast.scale = Vector2(width,depth) / CONTACT.get_size()
	cast.self_modulate.a = .66
	parent.add_child(cast)

# Clockwise edges, so the orthogonal of each tangent points out into the woods.
func _edge(lawn: Rect2, side: int) -> Rect2:
	var corners := [lawn.position,Vector2(lawn.end.x,lawn.position.y),
			lawn.end,Vector2(lawn.position.x,lawn.end.y)]
	return Rect2(corners[side],corners[(side+1)%4]-corners[side])

func _woodland(lawn: Rect2) -> void:
	var shadows := Node2D.new()
	shadows.name = "RootShadows"
	add_child(shadows)
	var distant := _wind(15.0,4.0)
	var canopy := _wind(65.0,8.0)
	var leaves := _wind(27.0,17.0)
	var near := _wind(46.0,20.0)
	var forest := Node2D.new()
	forest.name = "Woodland"
	# All standing plants are siblings on the same canvas Z. Godot sorts
	# their fixed root positions independently of wind and camera motion.
	forest.y_sort_enabled = true
	add_child(forest)
	# Back rows are cooler. Stagger the corners to avoid diagonal seams.
	for band in 4:
		var depth: float = [770.0,461.0,215.0,0.0][band]
		var size: float = [540.0,435.0,330.0,295.0][band]
		var tint: Color = [Color("25374b"),Color("365565"),Color("587980"),Color("a5b6ad")][band]
		if band == 3:
			# Shadowed foliage behind the exposed trunks, well outside the play area.
			var state := rng.state
			for side in 4:
				var back := _edge(lawn.grow(52.0),side)
				var along := back.size.normalized()
				var cursor := -70.0
				while cursor < back.size.length()+78.0:
					var p := back.position + along * cursor
					var w := rng.randf_range(175,250)
					if side==2: p.y += w*.76
					if side%2==1: p += along.orthogonal()*w*.31 + Vector2.DOWN*w*.5
					_plant(forest,UNDERSTORY,[0,1,3][rng.randi_range(0,2)],p,w,w,distant,Color("405966"))
					cursor += w*.55
			rng.state = state
		for side in [0,3,1,2]:
			var edge := _edge(lawn.grow(depth),side)
			var tangent := edge.size.normalized()
			var out := tangent.orthogonal()
			var t := -size*.22
			var previous := -1
			while t < edge.size.length()+size*.24:
				var id := rng.randi_range(0,5)
				if id == previous: id = (id + 1) % 6
				previous = id
				var w := size * rng.randf_range(.82,1.26)
				var h := w * rng.randf_range(.94,1.17)
				var at := edge.position + tangent*t
				var shift := rng.randf_range(-.09,.09)*w
				if side == 2:
					# Only the top of a foreground crown peeks into the clearing.
					at.y += h*.92 + shift
				elif side == 0:
					at.y += shift + 10
				else:
					at += out * (w*.42 + shift)
					at.y += h*.34
				if band == 3:
					# Leave a strip of understory visible in front of the tree line.
					at += out * (12.0 if side==0 else 45.0)
					_shadow(shadows,at-Vector2(0,h*.07),w*.94,h*.26)
				_plant(forest,TREES,id,at,w,h,canopy if band==3 else distant,tint)
				t += w * (rng.randf_range(.57,.83) if band==3 else .47)
	# Hide empty wedges between offset trees without extending the collision walls.
	for x in [lawn.position.x,lawn.end.x]:
		_plant(forest,UNDERSTORY,3,Vector2(x,lawn.end.y+175),254,188,leaves,Color("608777"))
	for row in 2:
		for side in 4:
			var edge := _edge(lawn,side)
			var tangent := edge.size.normalized()
			var out := tangent.orthogonal()
			var t := 0.0
			var prev := -1
			while t < edge.size.length():
				var id := rng.randi_range(0,5)
				if row==0 or id==prev: id = [0,1,3][rng.randi_range(0,2)]
				prev = id
				var w := rng.randf_range(130,218) if row==0 else rng.randf_range(65,137)
				if id==5: w *= .78
				var h := w*rng.randf_range(.75,1.03)
				var root := edge.position + tangent*t + out*rng.randf_range(-13,9)
				if row==0:
					root += out * (12 if side==0 else 42)
					if side==0:
						w *= .74
						h *= .54
				if side==0 and row==1:
					root.y += 11
					h *= .82
				if side==2: root.y += h*.88 - (24.0 if row==0 else 0.0)
				if side%2==1: root += out*w*.39 + Vector2.DOWN*h*.46
				var color := Color("628882") if row==0 else Color("c4d3bf")
				var over := row==1 and side==2
				if row==1: _shadow(shadows,root-Vector2(0,h*.10),w,h*.28)
				_plant(forest,UNDERSTORY,id,root,w,h,near if over else leaves,color)
				if side==0:
					t += rng.randf_range(104,202) if row==0 else rng.randf_range(75,151)
				else:
					t += w*rng.randf_range(.48,.72) if row==0 else rng.randf_range(62,128)
