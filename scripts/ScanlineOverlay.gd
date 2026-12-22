extends CanvasLayer
# Transparent ink pass, no screen copy and no displacement of text or input.
func _ready() -> void:
	layer = 180
	var surface := ColorRect.new()
	surface.mouse_filter = Control.MOUSE_FILTER_IGNORE
	surface.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var ink := ShaderMaterial.new()
	ink.shader = preload("res://scripts/Patina.gdshader")
	surface.material = ink
	add_child(surface)
