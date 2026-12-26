extends Control
## One continuous strip per clipped well. At offset zero the hat is centred.
const HAT = preload("res://art/winter/hat.png")
const SYMBOLS := [HAT,preload("res://art/winter/bauble.png"),preload("res://art/shop/glint.svg")]
var offset := 0.0
var won := false

func _ready() -> void:
	size=Vector2(114,112)
	mouse_filter=MOUSE_FILTER_IGNORE
	texture_filter=TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

func slide(t: float) -> void:
	offset=t
	queue_redraw()

func land() -> void:
	slide(0)
	won=true
	pivot_offset=size*.5
	scale=Vector2.ONE*.78
	create_tween().tween_property(self,"scale",Vector2.ONE,.34).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _draw() -> void:
	var start := floori(offset)
	for j in range(start,start+2):
		var tex: Texture2D=ModifierTile.glyph(Genes.make(RunSession.prize_kind())) if posmod(j,3)==0 else SYMBOLS[posmod(j,3)]
		var span := tex.get_size()*(97./maxf(tex.get_width(),tex.get_height()))
		var c:=Vector2(57,56+(float(j)-offset)*112)
		BroodUI.stamp(self,tex,Rect2(c-span*.5,span),4.)
