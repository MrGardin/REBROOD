class_name StatGainNotification
extends Control
## Show matching shop glyphs in screen space, even when the world camera zooms.
var amount := 0.0
var param: StringName
var flight: Tween
var origin: Vector2

static func spawn(world: Node, at: Vector2, key: StringName, gain: float) -> void:
	var layer := world.get_node_or_null("StatRewards") as CanvasLayer
	if not layer:
		layer = CanvasLayer.new()
		layer.name = "StatRewards"
		layer.layer = 9
		world.add_child(layer)
	var screen := world.get_viewport().get_visible_rect().size
	var point := world.get_viewport().get_canvas_transform()*at
	var k := clampf(minf(screen.x/1360,screen.y/768),0.82,1.4)
	var box := Vector2(104,36)*k
	var spot := point-Vector2(box.x*0.5,88*k)
	spot = spot.clamp(Vector2(8,44),screen-box-Vector2.ONE*8)
	for item in layer.get_children():
		if item.param==key and item.origin.distance_to(spot)<125*k:
			item.flash(gain)
			return
	for step in 8:
		var taken := false
		for item in layer.get_children():
			if Rect2(item.origin,box).grow(3).intersects(Rect2(spot,box)):
				taken = true
				break
		if not taken: break
		spot.y-=box.y+6
		if spot.y<44:
			spot.y = clampf(point.y+26,44,screen.y-box.y-8)
			spot.x = clampf(spot.x+box.x+6,8,screen.x-box.x-8)
	var badge := StatGainNotification.new()
	badge.param = key
	badge.origin = spot.round()
	badge.mouse_filter = MOUSE_FILTER_IGNORE
	badge.size = Vector2(104,36)
	badge.scale = Vector2.ONE*k
	badge.texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	layer.add_child(badge)
	badge.flash(gain)

func flash(gain: float) -> void:
	if flight: flight.kill()
	amount+=gain
	Foley.cue("gain")
	position = origin
	modulate.a = 0.0
	queue_redraw()
	flight = create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	flight.tween_property(self,"modulate:a",1.0,0.12)
	flight.tween_property(self,"position:y",origin.y-7,0.21).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	flight.tween_property(self,"position:y",origin.y-31,0.38).set_delay(0.98)
	flight.tween_property(self,"modulate:a",0.0,0.33).set_delay(1.03)
	flight.chain().tween_callback(queue_free)

func _draw() -> void:
	var accent: Color = BroodUI.ACCENTS[MutationSockets.PARAMETERS.find(param)]
	draw_style_box(BroodUI.box(Color("30222bf8"),accent,10,2,3),Rect2(Vector2.ZERO,size))
	BroodUI.stamp(self,ModifierTile.ICONS[param],Rect2(5,4,28,28))
	BroodUI.text(self,Rect2(33,0,65,36),BroodUI.signed_amount(amount),19,BroodUI.change(amount))
