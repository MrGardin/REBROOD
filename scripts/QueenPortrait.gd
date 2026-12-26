extends Node2D
## Menu and reels use the combat puppet without creating a character or timers.
var doll := preload("res://units/zergs/queen/rig/Doll.gd").new()

func _init() -> void:
	name = "RoyalPortrait"
	add_child(doll)
	doll.position = -Vector2(665,615)
	doll.texture_filter = TEXTURE_FILTER_LINEAR

func _ready() -> void:
	RunSession.outfit_changed.connect(_dress)
	_dress()

var costume:Dictionary={}
var model:Genes
func preview(d:Dictionary,g:Genes)->void:
	costume=d
	model=g
	_dress()

func _dress() -> void:
	doll.dress(0,false)
	doll.adorn(costume if model else RunSession.family.wardrobe,model if model else RunSession.family)

func present(clock: float, center: Vector2, width: float, tilt: float, look: Vector2,
		reaction: StringName = &"", bounce := 0.) -> void:
	position = center
	rotation = tilt
	scale = Vector2(1.-.11*bounce,1.+.14*bounce)*width/1110.
	var phase := fmod(clock,7.8)
	var blink := 1.-smoothstep(.04,.13,absf(fmod(clock,3.25)-1.14))
	var mood := reaction
	if mood==&"":
		mood = &"joy"
		if phase>2.4 and phase<3.03: mood = &"wink"
		if phase>5.3 and phase<5.94: mood = &"glee"
	doll.pose(clock,0.,0.,0.,mood,look,blink,-.25*bounce,.026*sin(3.*clock))
