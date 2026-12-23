extends Control
@export_range(0.1,1.0,0.01) var icon_size_ratio := 0.437
@export var lock_icon: Texture2D = preload("res://art/shop/icon_lock.png")
var phase := 0.0
func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	phase = get_parent().get_index()*0.78
func _process(dt: float) -> void:
	if visible:
		phase+=dt
		queue_redraw()
func _draw() -> void:
	var rect := lock_icon.get_size()
	var s := rect*minf(size.x,size.y)*icon_size_ratio/maxf(rect.x,rect.y)
	draw_set_transform(size*0.5+Vector2.DOWN*sin(phase*1.8)*1.1,0.046*sin(phase*1.45))
	BroodUI.stamp(self,lock_icon,Rect2(-s*0.5,s),s.y*0.105)
