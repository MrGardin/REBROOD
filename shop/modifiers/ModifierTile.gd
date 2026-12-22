class_name ModifierTile
extends TextureRect
const ICONS := {&"double":preload("res://art/shop/stat-double.svg"), &"feed":preload("res://art/shop/stat-feed.svg"),&"damage":preload("res://art/shop/stat-damage.svg"),
	&"summon_rate":preload("res://art/shop/stat-summon_rate.svg"),
	&"max_health":preload("res://art/shop/stat-max_health.svg"),
	&"health_regen":preload("res://art/shop/stat-health_regen.svg")}
const FONT := preload("res://AminahsSchoolbookSansSerif-Bold_mmt.ttf")
var _record: Dictionary

var bloom := 1.0:
	set(value):
		bloom = value
		queue_redraw()

static func glyph(r: Dictionary) -> Texture2D:
	return ICONS[r.parameter if r.kind == "gain" else StringName(r.kind)]

func setup(record: Dictionary, _offer := false) -> void:
	_record = record
	if _offer: add_child(preload("res://shop/Relief.gd").new())
	texture = preload("res://art/shop/socket-idle.svg")
	expand_mode = EXPAND_IGNORE_SIZE
	mouse_filter = MOUSE_FILTER_IGNORE
	resized.connect(func(): pivot_offset = size*0.5; queue_redraw())

func _draw() -> void:
	var d := minf(size.x,size.y)
	if d < 3: return
	var c := size*0.5
	if _record.is_empty():
		draw_circle(c,d*0.4,Color("ffdf9955"),false,d*0.045,true)
		return
	var col: Color = MutationSockets.TINT[_record.tier]
	draw_circle(c,d*0.435,col,false,d*0.06,true)
	draw_circle(c,d*0.39,Color("342417").lerp(col,0.15),true,-1,true)
	var s := Vector2.ONE*d*0.69
	draw_texture_rect(glyph(_record),Rect2(c-s*0.5,s),false)
	if bloom < 1.0:
		var gold := Color("ffea9a")
		gold.a = 1.0-bloom
		draw_arc(c,d*(0.41+bloom*0.31),0,TAU,48,gold,d*0.055,true)
		for j in 8:
			var v := Vector2.UP.rotated(j*TAU/8.0+bloom*0.45)*d
			draw_line(c+v*(0.46+bloom*0.3),c+v*(0.63+bloom*0.22),gold,d*0.06,true)

static func clear_faces(host: Control) -> void:
	for child in host.get_children():
		if child is ModifierTile:
			host.remove_child(child)
			child.queue_free()

static func add_faces(host: Control, ring: Dictionary, ratio := 1.0, flash := -1) -> void:
	clear_faces(host)
	for i in MutationSockets.COUNT:
		var tile := ModifierTile.new()
		tile.setup(ring.get(i,{}))
		tile.set_meta("face",i)
		tile.z_index = 4
		host.add_child(tile)
		var offset := MutationSockets.offset(i)*ratio
		var half := 0.19*ratio
		tile.anchor_left = 0.5+offset.x-half
		tile.anchor_right = 0.5+offset.x+half
		tile.anchor_top = 0.5+offset.y-half
		tile.anchor_bottom = 0.5+offset.y+half
		if not ring.has(i): tile.modulate.a = 0.55
		if i == flash:
			tile.bloom = 0.0
			tile.scale = Vector2.ONE*0.8
			var tw := tile.create_tween().set_parallel().set_ease(Tween.EASE_OUT)
			tw.tween_property(tile,"scale",Vector2.ONE,0.26).set_trans(Tween.TRANS_BACK)
			tw.tween_property(tile,"bloom",1.0,0.44)
