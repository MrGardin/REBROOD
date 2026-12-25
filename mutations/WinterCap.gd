extends Node2D
## Texture coordinates follow the original hat. Local origin is the centre of
## the lower edge of the white brim, so tilting the tip cannot lift the hat.
const FABRIC = preload("res://art/winter/hat.png")
const ROOT := Vector2(.37,.95)
const NX := 18
const NY := 13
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
static var triangles:=PackedInt32Array()
static var uv:=PackedVector2Array()
static var rest:=PackedVector2Array()
static var weights:=PackedFloat32Array()
static var white:=PackedColorArray([Color.WHITE])
var points:=PackedVector2Array()
var texture:=FABRIC
var pom_motion:=Vector2.ZERO

func _init() -> void:
	name="WinterCap"
	texture_filter=TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if rest.is_empty(): _bind()
	points=rest.duplicate()

static func _bind() -> void:
	for j in NY+1:
		for i in NX+1:
			var v:=Vector2(i/float(NX),j/float(NY))
			# The velvet tip carries the pompom. Keep the left edge of the
			# cuff fixed and distribute the bend along the red fold.
			var tip:=smoothstep(.52,.81,v.x)*smoothstep(.19,.72,v.y)
			var lean:=.135*(1.-smoothstep(.08,.74,v.y))
			rest.append(((v-ROOT)+Vector2(lean+.043*tip,.024*tip))*FABRIC.get_size())
			weights.append(tip)
			uv.append(v)
			if j==NY or i==NX: continue
			var a:=j*(NX+1)+i
			triangles.append_array(PackedInt32Array([a,a+1,a+NX+1,a+1,a+NX+2,a+NX+1]))

func fit(anchor: Dictionary, origin: Vector2) -> void:
	var f: Vector3=FIT[anchor.key]
	position=Vector2(anchor.x,anchor.y)+Vector2(f.x,f.y)*anchor.k-origin
	scale=Vector2(1.,.84)*(f.z*anchor.k/texture.get_width())

func sway(t: float, stride: float, pace: float, impulse: float) -> void:
	if not visible: return
	var arc:=sin(t*4.85-.45)
	var step:=sin(stride-1.1)
	pom_motion=Vector2(12.*arc+10.*pace*step+13.*impulse,
		19.*cos(t*4.85)+7.*sin(t*8.1)+18.*pace*cos(stride-.6)-20.*impulse)
	for i in points.size():
		points[i]=rest[i]+weights[i]*pom_motion
	queue_redraw()

func _draw() -> void:
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(),triangles,points,white,uv,
		PackedInt32Array(),PackedFloat32Array(),texture.get_rid())
