extends Sprite2D
const R = preload("../parade/Roster.gd")
const SHEETS := [preload("res://art/units/parade/scouts.png"),preload("res://art/units/parade/pods.png"),
	preload("res://art/units/parade/leaders.png"),preload("res://art/units/parade/tide.png")]
# Pixel coordinates inside the 512 px cells. A negative radius selects twin optics.
const EYES := [
	Vector3(208,262,68),Vector3(169,293,62),Vector3(190,307,60),
	Vector3(169,281,62),Vector3(181,311,54),Vector3(186,206,55),
	Vector3(180,285,55),Vector3(151,321,50),Vector3(0,0,-1),
	Vector3(219,230,54),Vector3(183,245,57),Vector3(105,297,49),
	Vector3(197,271,53),Vector3(196,267,55),Vector3(172,249,55),
	Vector3(187,297,45),Vector3(135,280,49),Vector3(172,238,56),
	Vector3(155,275,52),Vector3(135,277,52),Vector3(138,277,52),
	Vector3(139,255,46),Vector3(135,248,51),Vector3(0,0,0)]
var base: Vector2
var kind := 0
var clock := 0.0
var phase := 0.0
var blink_at := 0.0
var hurt := 0.0
var charge := 0.0
var surge := 0.0
var lift := 0.0
var boosted := false
var mat := ShaderMaterial.new()
var cell := -1
var frames: Array[AtlasTexture] = []
var hover := false

var width := 72.0
@onready var shadow: Sprite2D = $"../Shadow"

func _ready() -> void:
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mat.shader = preload("../parade/Lens.gdshader")
	material = mat
	clock = fmod(float(get_parent().get_instance_id()%997)*.127,6.0)
	blink_at = clock + .8 + fmod(clock,2.9)
	kind = maxi(0,get_parent().kind)
	width = R.DATA[kind][0]
	if get_parent().mini: width *= .69
	hover = kind in [R.FIN,R.BELL,R.WING,R.RAY,R.HUSH,R.DART,R.BEE,R.TIDE]
	for i in (6 if kind==R.TIDE else 1):
		var frame := AtlasTexture.new()
		frame.atlas = SHEETS[floori(kind/6.0)]
		var n := (kind+i)%6
		frame.region = Rect2(512*(n%3),512*floori(n/3.0),512,512)
		# One tip of the lowered wing straddles a tile boundary.
		if kind==R.TIDE and i==4:
			frame.region.size.x-=6
			frame.margin=Rect2(0,0,6,0)
		if kind==R.TIDE and i==5:
			frame.region.position.x-=4
			frame.region.size.x+=4
		frame.filter_clip = true
		frames.append(frame)
	_set_cell(0)
	base = Vector2.ONE * (width / 512.0)
	scale = base
	shadow.position.y = width * (.255 if kind==R.SHELL else (.29 if hover else .34))
	shadow.modulate.a = .67
	$"../Marker2D".position.y = shadow.position.y
	position = Vector2.ZERO

func _set_cell(n: int) -> void:
	if n==cell: return
	cell = n
	texture = frames[n]
	mat.set_shader_parameter("eye",EYES[kind+n])

func _process(dt: float) -> void:
	clock += dt
	hurt = maxf(0,hurt-dt*5.)
	var actor := get_parent() as CharacterBody2D
	var pace := clampf(actor.velocity.length()/125.,.12,1.6)
	phase += dt * (5.0+pace*5.0 if not hover else (5.1 if kind!=R.BEE else 19.))
	var step := sin(phase+2.*clock*.1)
	var sway := sin(phase*.5)
	var blink := 1.-smoothstep(.025,.115,absf(clock-blink_at))
	if clock>blink_at+.13: blink_at=clock+2.1+absf(sin(clock*1.9))*2.6
	var gaze := Vector2.ZERO
	var q = actor._queen
	if is_instance_valid(q):
		gaze = actor.global_position.direction_to(q.global_position)*.26
		if flip_h: gaze.x *= -1
	if kind==R.TIDE:
		var cycle := int(clock*6.)%4
		_set_cell(3 if charge>.15 else (4 if surge>.0 else (5 if blink>.4 else [0,1,2,1][cycle])))
	var bounce := (.042+.039*sway) if hover else .038*absf(step)*pace
	var squash := .035*step+.14*charge-.11*surge+.08*hurt
	if kind==R.SHELL: squash*=.63
	var air := lift + width*bounce
	scale = base * Vector2(1.+squash,1.-squash)
	if kind==R.TIDE:
		offset.x=[-14.,6.,1.,4.,4.,4.][cell]
		air-=width*float([0.,-1.,-1.,26.,26.,26.][cell])/512.0
	offset.y = (-air + width*.29*squash)/scale.y
	rotation = (.052*sway-.13*charge+.11*surge)*(-1. if flip_h else 1.)
	shadow.scale = Vector2(.86,.31)*width/maxf(1,shadow.texture.get_width())*clampf(1.-air/155.,.48,1.)
	var tail := 13. if kind in [R.FIN,R.HARE,R.BEE,R.RAY,R.WING] else 2.5
	var foot := 12. if kind in [R.BELL,R.DART,R.SPIDER] else 5.
	mat.set_shader_parameter("flex",Vector2(foot*step,tail*sway))
	mat.set_shader_parameter("motion",Vector4(step,maxf(blink,hurt),charge,gaze.y))
	mat.set_shader_parameter("glance",gaze.x+.07*sway)
	mat.set_shader_parameter("boost",1. if boosted else 0.)
