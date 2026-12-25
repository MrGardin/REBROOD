extends Node2D
## The white cuff is rigid. Only the independent pompom swings.
const SHEET=preload("res://art/quests/Meadow.png")
const CLOTH:=Rect2(9,870,393,357)
const POM:=Rect2(480,915,288,274)
const FIT := {
	0:Vector3(201,177,375),
	1:Vector3(146,211,288),
	2:Vector3(179,159,357),
	3:Vector3(154,208,301),
	4:Vector3(181,132,365),
	8:Vector3(169,196,351),
	10:Vector3(183,217,315),
	16:Vector3(119,230,251),
	18:Vector3(143,204,304),
	24:Vector3(139,212,310),
	26:Vector3(132,219,300),
	32:Vector3(170,160,324),
	64:Vector3(195,117,316),
	66:Vector3(190,151,350),
	72:Vector3(211,215,329),
	74:Vector3(156,211,306),
	80:Vector3(139,194,299),
	82:Vector3(136,203,293),
	88:Vector3(139,208,293),
	90:Vector3(133,211,294),
}
static var shared:=AtlasTexture.new()
var texture:=shared
var pom_motion:=Vector2.ZERO

func _init() -> void:
	name="WinterCap"
	texture_filter=TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if texture.atlas: return
	texture.atlas=SHEET
	texture.region=CLOTH
	texture.filter_clip=true

func fit(anchor: Dictionary, origin: Vector2) -> void:
	var f: Vector3=FIT[anchor.key]
	# Measure the cuff adjustment in head widths, before mirroring the puppet.
	var offset:=Vector2(.066,.052) if anchor.key==0 else Vector2(.041,.038)
	position=Vector2(anchor.x,anchor.y)+(Vector2(f.x,f.y)+offset*f.z)*anchor.k-origin
	scale=Vector2(1.,.84)*(f.z*anchor.k/texture.get_width())

func sway(t: float, stride: float, pace: float, impulse: float) -> void:
	if not visible: return
	var arc:=sin(t*4.85-.45)
	var step:=sin(stride-1.1)
	pom_motion=Vector2(12.*arc+10.*pace*step+13.*impulse,
		19.*cos(t*4.85)+7.*sin(t*8.1)+18.*pace*cos(stride-.6)-20.*impulse)
	queue_redraw()

func _draw() -> void:
	draw_texture_rect_region(SHEET,Rect2(-177,-331,393,337),CLOTH)
	var bob:=Vector2(183,-74)+pom_motion*.66
	draw_texture_rect_region(SHEET,Rect2(bob-Vector2(56,53),Vector2(112,106)),POM)
