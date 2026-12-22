extends Control
func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	show_behind_parent = true
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)

func _draw() -> void:
	var texture: Texture2D = get_parent().texture_normal if get_parent() is TextureButton else get_parent().texture
	if texture == null: return
	for i in 4:
		var pad := float(i)*size.y*0.006
		draw_texture_rect(texture,Rect2(Vector2(1,3)+Vector2(0,pad),size).grow(pad),false,Color(0.08,0.035,0.07,0.135-0.024*i))
