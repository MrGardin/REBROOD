class_name ModifierTile
extends TextureRect
const ICONS := {
	&"copy":preload("res://art/winter/bauble.png"),
	&"double":preload("res://art/shop/stat-double.png"),
	&"feed":preload("res://art/shop/stat-feed.png"),
	&"damage":preload("res://art/shop/damage.tres"),
	&"summon_rate":preload("res://art/shop/summon_rate.tres"),
	&"max_health":preload("res://art/shop/max_health.tres"),
	&"health_regen":preload("res://art/shop/health_regen.tres")}
const FONT := BroodUI.FONT
const LINK = preload("res://shop/modifiers/Links.gd")
const GLINT = preload("res://art/shop/glint.svg")
var _record: Dictionary
var bloom := 1.0:
	set(value):
		bloom = value
		queue_redraw()

static func glyph(r: Dictionary) -> Texture2D:
	return ICONS[r.parameter if r.kind == "gain" else StringName(r.kind)]

func setup(record: Dictionary, _offer := false) -> void:
	_record = record
	expand_mode = EXPAND_IGNORE_SIZE
	mouse_filter = MOUSE_FILTER_IGNORE
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	resized.connect(func(): pivot_offset = size*0.5; queue_redraw())

func _draw() -> void:
	var d := minf(size.x,size.y)
	if d<3: return
	var c := size*0.5
	var empty := _record.is_empty()
	var col: Color = Color("d7ad75") if empty else MutationSockets.TINT[_record.tier]
	draw_circle(c+Vector2.DOWN*d*0.047,d*0.49,BroodUI.CAST,true,-1,true)
	draw_circle(c,d*0.49,BroodUI.INK,true,-1,true)
	draw_circle(c,d*0.45,col.darkened(0.32),true,-1,true)
	draw_circle(c-Vector2.DOWN*d*0.025,d*0.439,col,true,-1,true)
	draw_circle(c,d*0.376,Color("39252a").lerp(col,0.09),true,-1,true)
	draw_arc(c,d*0.413,3.7,5.2,18,Color("fff5cf"),d*0.043,true)
	if empty: return
	var s := Vector2.ONE*d*0.655
	BroodUI.stamp(self,glyph(_record),Rect2(c-s*0.5,s),d*0.036)
	if bloom<1:
		# Warm reflection on the rim and staggered drifting glints.
		draw_circle(c,d*0.45,Color(col,0.48*(1-bloom)),true,-1,true)
		for j in 3:
			var u := clampf((bloom-j*0.105)/0.79,0,1)
			var v := Vector2.UP.rotated([-0.93,0.68,0.04][j]+u*0.23)
			var pos := c+v*d*(0.31+0.54*u)
			var span := Vector2.ONE*d*(0.38-0.05*j)*sin(u*PI)
			draw_texture_rect(GLINT,Rect2(pos-span*0.5,span),false)

static func clear_faces(host: Control) -> void:
	for child in host.get_children():
		if child is ModifierTile or child.get_script()==LINK:
			host.remove_child(child)
			child.queue_free()

static func add_faces(host: Control, ring: Dictionary, ratio := 1.0, flash := -1) -> void:
	clear_faces(host)
	var pairs := MutationSockets.links(ring)
	if not pairs.is_empty():
		var link := LINK.new()
		link.pairs = pairs
		link.ratio = ratio
		link.mouse_filter = MOUSE_FILTER_IGNORE
		link.z_index = 3
		host.add_child(link)
		link.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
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
		if not ring.has(i): tile.modulate.a = 0.52
		if i==flash:
			Foley.cue("insert")
			tile.bloom = 0.0
			tile.scale = Vector2(1.16,0.79)
			var tw := tile.create_tween().set_trans(Tween.TRANS_SINE)
			tw.tween_property(tile,"scale",Vector2(0.94,1.09),0.095)
			tw.tween_property(tile,"scale",Vector2.ONE,0.19)
			tile.create_tween().tween_property(tile,"bloom",1.0,0.47)
		if flash>=0 and (pairs.get(flash,-1)==i or (pairs.has(flash)==false and i in pairs.values() and i==flash)):
			tile.create_tween().tween_callback(Foley.cue.bind("link")).set_delay(0.14)
			if i!=flash:
				var ripple := tile.create_tween()
				ripple.tween_property(tile,"scale",Vector2.ONE*1.16,0.12).set_delay(0.12)
				ripple.tween_property(tile,"scale",Vector2.ONE,0.22)
