extends Node2D
## The drawing board is in SVG pixels. Every accessory is positioned relative
## to a joint in that space. The parent applies mirroring and world scale once.
const BODY = preload("res://art/queen/mantle.svg")
const CROWN = preload("res://art/queen/crown.svg")
const CAP = preload("res://art/queen/ushanka.svg")
const COLLAR = preload("res://art/queen/collar.svg")
const SASH = preload("res://art/queen/sash.svg")
const EYE = preload("res://art/queen/eye.svg")
const LIDS = preload("res://art/queen/lids.svg")
const FLINCH = preload("res://art/queen/flinch.svg")
const BROW = preload("res://art/queen/brow.svg")
const BLUSH = preload("res://art/queen/blush.svg")
const LAUGH = preload("res://art/queen/laugh.svg")
const TONGUE = preload("res://art/queen/tongue.svg")
const GRIN = preload("res://art/queen/grin.svg")
const SMILE = preload("res://art/queen/smile.svg")
const GASP = preload("res://art/queen/gasp.svg")
const GRIMACE = preload("res://art/queen/grimace.svg")
const HEAD := Vector2(400,520)
const THROAT := Vector2(410,706)
const CENTER := Vector2(665,670)
const SIZE := .30
const GRID := Vector2i(44,30)
var white := PackedColorArray([Color.WHITE])
var rest := PackedVector2Array()
var weights := PackedVector4Array()
var points := PackedVector2Array()
var coords := PackedVector2Array()
var indices := PackedInt32Array()
var head := Node2D.new()
var neck := Node2D.new()
var headdress := Node2D.new()
var face := Node2D.new()
var streamer: Sprite2D
var glint: Sprite2D
var hat: Sprite2D
var winter_hat:=preload("res://mutations/WinterCap.gd").new()
var collar: Sprite2D
var mouth: Sprite2D
var tongue: Sprite2D
var eyes: Array[Sprite2D] = []
var brows: Array[Sprite2D] = []
var jewels:=preload("res://family/Regalia.gd").new()
func adorn(d:Dictionary,g:Genes)->void:
	jewels.host=self
	jewels.fit(d,g)

var expression := &"joy"

func _sprite(host: Node2D, part: String, tex: Texture2D, at: Vector2) -> Sprite2D:
	var s := Sprite2D.new()
	s.name = part
	s.texture = tex
	s.position = at
	host.add_child(s)
	return s

func _init() -> void:
	name = "Doll"
	add_child(jewels)
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_bind_skin()
	neck.name = "Neck"
	add_child(neck)
	streamer = _sprite(neck,"Ribbon",SASH,Vector2(609,672)-THROAT)
	streamer.offset = Vector2(231,-67)
	collar = _sprite(neck,"Wrap",COLLAR,Vector2(440,725)-THROAT)
	head.name = "Head"
	add_child(head)
	headdress.name = "Headwear"
	head.add_child(headdress)
	hat = _sprite(headdress,"Hat",CROWN,Vector2(470,380)-HEAD)
	headdress.add_child(winter_hat)
	winter_hat.position=Vector2(407,429)-HEAD
	winter_hat.rotation=.125
	winter_hat.scale=Vector2(1.,.82)*724./winter_hat.texture.get_width()
	glint = _sprite(headdress,"Glint",preload("res://art/queen/flare.svg"),Vector2(-23,-228))
	face.name = "Face"
	head.add_child(face)
	_sprite(face,"Cheeks",BLUSH,Vector2(380,523)-HEAD)
	for i in 2:
		eyes.append(_sprite(face,"Eye"+str(i),EYE,Vector2.ZERO))
		brows.append(_sprite(face,"Brow"+str(i),BROW,Vector2.ZERO))
		brows[i].flip_h = i==1
	mouth = _sprite(face,"Mouth",LAUGH,Vector2(371,548)-HEAD)
	mouth.offset.y = 63.
	tongue = _sprite(face,"Tongue",TONGUE,Vector2(370,621)-HEAD)
	tongue.offset = Vector2(-4,34.5)
	dress(0,false)
	pose(0.,0.,0.,0.,&"joy",Vector2.ZERO,0.,0.,0.)

func winter() -> void:
	hat.hide()
	winter_hat.show()
	glint.hide()

func dress(style: int, scarf: bool) -> void:
	winter_hat.hide()
	hat.scale=Vector2.ONE
	hat.visible = style!=2
	hat.texture = CAP if style==1 else CROWN
	hat.position = (Vector2(440,410) if style==1 else Vector2(470,380))-HEAD
	collar.texture = COLLAR
	streamer.texture = SASH
	collar.visible = scarf
	streamer.visible = scarf

func _bind_skin() -> void:
	for y in GRID.y+1:
		for x in GRID.x+1:
			var uv := Vector2(x,y)/Vector2(GRID)
			var p := uv*BODY.get_size()+Vector2(60,280)
			coords.append(uv)
			rest.append(p)
			var skull := (1.-smoothstep(605.,962.,p.y))*(1.-smoothstep(560.,787.,p.x))
			var foot := smoothstep(947.,1100.,p.y+maxf(0.,p.x-490.)*.115)
			foot *= 1.-smoothstep(812.,1120.,p.x)
			var hump := smoothstep(514.,784.,p.x)*(1.-smoothstep(700.,1050.,p.y))
			var tip := smoothstep(945.,1205.,p.x)
			weights.append(Vector4(skull,foot,hump,tip))
			if x==GRID.x or y==GRID.y: continue
			var a := y*(GRID.x+1)+x
			var b := a+GRID.x+1
			indices.append_array(PackedInt32Array([a,a+1,b,b,a+1,b+1]))
	points.resize(rest.size())

func _draw() -> void:
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(),indices,points,
		white,coords,PackedInt32Array(),PackedFloat32Array(),BODY.get_rid())

func _skin(t: float, stride: float, pace: float, bounce: float) -> void:
	# The sole grips in successive waves. The hump keeps going after the head
	# reverses. All three regions share vertices across the neck.
	var back := Vector2(34.*cos(stride-1.35)*pace,
		-15.*sin(t*3.1-.7)+44.*pace*sin(stride-1.62)+bounce*40.)
	var tail := Vector2(25.*sin(stride-2.3)*pace,
		-11.*sin(t*3.1-1.3)+36.*pace*sin(stride-2.9)-18.*pace)
	jewels.pose(t,stride,pace,expression,back,tail)
	var grip := Vector2.ZERO
	for column in GRID.x+1:
		var phase := stride-rest[column].x*.011
		grip.x = 32.*sin(phase)*pace
		grip.y = -41.*pow(maxf(0.,-cos(phase)),2.)*pace
		for row in GRID.y+1:
			var i := row*(GRID.x+1)+column
			var p := rest[i]
			var w := weights[i]
			var posed := head.transform*(p-HEAD)
			points[i] = p.lerp(posed,w.x)+grip*w.y+back*w.z+tail*w.w
	queue_redraw()

func pose(t: float, stride: float, pace: float, vertical: float, mood: StringName,
		gaze: Vector2, blink: float, bounce: float, tilt: float) -> void:
	var breath := sin(t*3.1)
	var step_y := sin(stride)
	var weight := pace*step_y
	head.position = HEAD+Vector2(-10.*breath+pace*(-36.+29.*cos(stride)),
		-19.*breath+41.*weight+34.*pace+vertical*17.+bounce*62.)
	head.rotation = -.022*breath-.081*pace+.048*weight+tilt
	head.scale = Vector2(1.+.035*weight+.085*bounce,1.-.04*weight-.095*bounce)
	headdress.position = Vector2(0,3.*breath+12.*pace*sin(stride-1.1)+bounce*12.)
	headdress.rotation = .018*sin(t*3.)+.042*pace*cos(stride-.52)-.36*tilt
	winter_hat.sway(t,stride,pace,bounce+.42*vertical)
	var flash := fmod(t,5.63)-3.32
	var light := maxf(1.-smoothstep(.0,.31,absf(flash)),1.-smoothstep(.0,.33,absf(bounce+.74)))
	glint.visible = light>.01 and hat.visible and hat.texture==CROWN
	glint.scale = Vector2.ONE*light*.76
	glint.rotation = flash*.81
	neck.position = THROAT.lerp(head.transform*(THROAT-HEAD),.78)
	neck.rotation = head.rotation*.74
	neck.scale = Vector2(1.+.048*pace,1.)
	streamer.rotation = .07*sin(t*4.)-.15*pace+.13*pace*sin(stride-1.35)
	streamer.scale.x = .80+.27*pace+.045*sin(t*4.)
	face.position = gaze*5.+Vector2(0,vertical*4.)
	_face(t,stride,pace,mood,gaze,blink)
	_skin(t,stride,pace,bounce)

func _face(t: float, stride: float, pace: float, mood: StringName, gaze: Vector2, blink: float) -> void:
	expression = mood
	for i in 2:
		var eye := eyes[i]
		var pinched := mood==&"ouch"
		var closed := mood==&"glee" or (mood==&"wink" and i==1) or blink>.82
		eye.texture = FLINCH if pinched else (LIDS if closed else EYE)
		eye.flip_h = pinched and i==1
		eye.position = Vector2(277 if i==0 else 477,483)-HEAD+gaze*8.
		eye.scale = Vector2(.86 if i==0 else 1.,1.)
		if not closed and not pinched:
			if winter_hat.visible: eye.scale*=1.15
			if mood==&"wonder": eye.scale*=1.11
			if mood==&"focus": eye.scale.y*=.83
			eye.scale.y *= 1.-blink
		var brow := brows[i]
		brow.visible = mood==&"focus" or mood==&"ouch"
		brow.position = eye.position-Vector2(0,28)
		brow.rotation = (.18 if i==0 else -.18) if pinched else 0.
		brow.scale.x = eye.scale.x
	match mood:
		&"wonder": mouth.texture = GASP
		&"ouch": mouth.texture = GRIMACE
		&"calm", &"wink": mouth.texture = SMILE
		&"focus", &"run": mouth.texture = GRIN
		_: mouth.texture = LAUGH
	var stretch := .045*sin(4.*t)+.092*pace*sin(stride-.6)
	mouth.scale = Vector2(1.-.2*stretch,1.+stretch)
	if winter_hat.visible and mouth.texture==LAUGH: mouth.scale*=Vector2(.91,.88)
	tongue.visible = mouth.texture==LAUGH
	tongue.position.y = 101.+73.*stretch
	tongue.rotation = .07*sin(t*4.5)+.26*pace*sin(stride-.4)
	tongue.scale.y = 1.+.056*sin(t*4.8)+.14*pace*cos(stride)
