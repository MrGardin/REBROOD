extends Control
const RUBY = preload("res://art/shop/elements/web.svg")
const FLAMES = preload("res://art/shop/hearth.svg")
const POOL = preload("res://art/shop/gel.svg")
var bits := 0
var time := 0.0
func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	show_behind_parent = true
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
func set_items(items: Array) -> void:
	bits = 0
	for item in items: bits |= int(preload("res://effects/Infusion.gd").FLAGS.get(item.element_id,0))
	queue_redraw()
func _process(delta: float) -> void:
	time += delta
	if bits & 51: queue_redraw()
func _draw() -> void:
	draw_set_transform(Vector2.ZERO,0,size/Vector2(200,160))
	var pulse := sin(time*3.4)
	if bits&1: draw_texture_rect(FLAMES,Rect2(6,30+4*pulse,188,108-4*pulse),false)
	if bits&32: draw_texture_rect(RUBY,Rect2(16,79,60,58),false,Color(1,1,1,.86))
	draw_texture_rect(preload("res://art/game/contact.tres"),Rect2(24,107,152,45),false,Color(0.16,0.06,0.11,.67))
	if bits&2: draw_texture_rect(POOL,Rect2(12,95+2*pulse,175,55),false)
	if bits&16: draw_texture_rect(preload("res://art/shop/violet.svg"),Rect2(59 if bits&2 else 16,100-2*pulse,126 if bits&2 else 168,54),false)
