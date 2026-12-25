class_name ShopRelief
extends Control
## Local silhouette inherits the owner's transform, alpha, z-index and visibility.
static func mount(host: Control) -> void:
	if host is ModifierTile or host.has_node("Relief") or host.has_node("Hatchling"): return
	if host is TextureRect or host is TextureButton:
		var relief := ShopRelief.new()
		relief.name = "Relief"
		host.add_child(relief)

static func decorate(root: Node) -> void:
	for child in root.get_children():
		if child is TextureRect or child is TextureButton:
			mount(child)
		if child is Label and child.self_modulate.a>0:
			BroodUI.style(child,child.get_theme_font_size("font_size"))
		decorate(child)

var previous: Texture2D
func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	show_behind_parent = true
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	resized.connect(queue_redraw)
	_process(0)

func _process(_dt: float) -> void:
	var host := get_parent()
	var tex: Texture2D = host.texture_normal if host is TextureButton else host.texture
	if previous!=tex:
		previous = tex
		queue_redraw()

func _draw() -> void:
	if previous==null or size.x<1 or size.y<1: return
	var area := size
	var host := get_parent()
	if host is TextureRect and host.stretch_mode==TextureRect.STRETCH_KEEP_ASPECT_CENTERED:
		var fit := size/previous.get_size()
		area = previous.get_size()*minf(fit.x,fit.y)
	var h := clampf(minf(size.x,size.y)*0.062,2,8)
	var r := Rect2((size-area)*0.5,area)
	for i in [2,1,0]:
		var footprint := r.grow(h*0.18*i)
		footprint.position.y+=h*(1.0+i*0.19)
		draw_texture_rect(previous,footprint,false,Color(BroodUI.CAST,0.43 if i==0 else 0.105))
