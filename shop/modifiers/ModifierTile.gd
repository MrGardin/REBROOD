class_name ModifierTile
extends TextureRect
static var ICONS := {
	&"max_health":preload("res://art/morph/max_health.png"),
	&"damage":preload("res://art/morph/damage.png"),
	&"haste":preload("res://art/morph/haste.png"),
	&"quests":preload("res://art/morph/quests.png"),
	&"summon_rate":preload("res://art/morph/summon_rate.png"),
	&"health_regen":preload("res://art/morph/health_regen.png"),
	&"dodge":preload("res://art/morph/dodge.png"),
	&"feed":preload("res://art/morph/shop/feed.png"),
	&"double":preload("res://art/morph/shop/double.png"),
	&"luck":preload("res://art/morph/shop/luck.png"),
	&"honey":preload("res://art/morph/shop/honey.png"),
	&"purse":preload("res://art/morph/shop/purse.png"),
	&"clock":preload("res://art/morph/shop/clock.png"),
	&"bond":preload("res://art/morph/shop/bond.png"),
	&"tune":preload("res://art/morph/shop/tune.png"),
	&"butterfly":preload("res://art/morph/shop/butterfly.png"),
	&"dice":preload("res://art/morph/shop/dice.png"),
	&"maw":preload("res://art/morph/shop/maw.png"),
	&"mirror":preload("res://art/morph/shop/mirror.png"),
	&"dragon":preload("res://art/morph/shop/dragon.png"),
	&"tiara":preload("res://art/morph/shop/tiara.png"),
	&"phoenix":preload("res://art/morph/shop/phoenix.png"),
	&"hive":preload("res://art/morph/shop/hive.png"),
	&"galaxy":preload("res://art/morph/shop/galaxy.png"),
	&"hour":preload("res://art/morph/shop/hour.png"),
	&"rose":preload("res://art/morph/shop/rose.png"),
	&"treasure":preload("res://art/morph/shop/treasure.png"),
	&"rage":preload("res://art/morph/shop/rage.png"),
	&"barren":preload("res://art/morph/shop/barren.png"),
	&"factory":preload("res://art/morph/shop/factory.png"),
	&"heavy":preload("res://art/morph/shop/heavy.png"),
	&"glass":preload("res://art/morph/shop/glass.png"),
	&"glutton":preload("res://art/morph/shop/glutton.png"),
	&"hunger":preload("res://art/morph/shop/hunger.png"),
	&"only":preload("res://art/morph/shop/only.png"),
	&"copy":preload("res://art/morph/shop/copy.png"),
	&"pearl":preload("res://art/morph/shop/pearl.png"),
	&"seed":preload("res://art/morph/shop/seed.png"),
	&"overload":preload("res://art/morph/shop/overload.png"),
	&"bubble":preload("res://art/morph/shop/bubble.png"),
	&"mother":preload("res://art/morph/shop/mother.png"),
	&"plush":preload("res://art/morph/shop/plush.png"),
	&"gear":preload("res://art/morph/shop/gear.png"),
	&"nectar_q":preload("res://art/morph/shop/nectar_q.png"),
	&"candy":preload("res://art/morph/shop/candy.png"),
	&"wing":preload("res://art/morph/shop/wing.png"),
	&"dna":preload("res://art/morph/shop/dna.png")}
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

const RIMS=[preload("res://art/morph/0-cream.png"),preload("res://art/morph/1-azure.png"),preload("res://art/morph/2-amethyst.png"),preload("res://art/morph/3-honey.png"),preload("res://art/morph/4-fang.png"),preload("res://art/morph/5-pearl.png")]
var clock:=0.
func _process(dt:float)->void:
	if _record.is_empty() or _record.tier==0 or not is_visible_in_tree(): return
	clock+=dt
	queue_redraw()

func _draw() -> void:
	var d:=minf(size.x,size.y)
	if d<3: return
	var c:=size*.5
	var grade:int=_record.get("tier",0)
	var pulse:=sin(clock*4.)
	if grade==4: d*=1.+.037*pulse
	var box:=Rect2(c-Vector2.ONE*d*.5,Vector2.ONE*d)
	draw_texture_rect(RIMS[grade],box,false)
	if _record.is_empty(): return
	var tex:=glyph(_record)
	var side:=(.55 if grade==3 else .62)*d*(1.+(.06*pulse if grade==5 else 0.))
	var s:=tex.get_size()*side/maxf(tex.get_width(),tex.get_height())
	var y:float=.054*d if grade==3 else (.014*d*sin(clock*3.2) if grade==5 else 0.)
	BroodUI.stamp(self,tex,Rect2(c-s*.5+Vector2(0,y),s),d*.039)
	if bloom<1:
		# Warm reflection on the rim and staggered drifting glints.
		draw_texture_rect(GLINT,box,false,Color(MutationSockets.TINT[grade],.48*(1.-bloom)))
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
