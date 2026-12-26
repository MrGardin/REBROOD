extends Node2D
## Local cutout puppet. Coordinates follow the same 500px sheet as the portraits.
## No collision, timers, target selection or access to the game's random stream.
const Art = preload("res://mutations/BroodArt.gd")
const Bind = preload("res://mutations/Anchors.gd")
const S = preload("res://mutations/Styles.gd")
const ROAR = preload("res://art/hatchlings/roar.png")
const LID = preload("res://art/queen/lids.svg")
const FAR = preload("res://art/hatchlings/far.png")
const NEAR = preload("res://art/hatchlings/near.png")
const CENTER := Vector2(250,250)
var body := Sprite2D.new()
var far := Sprite2D.new()
var near := Sprite2D.new()
var jaw := Sprite2D.new()
var eyes := [Sprite2D.new(),Sprite2D.new()]
var layers := Node2D.new()
var anchor: Dictionary
var mask := -1
var phase := 0.
var stride := 0.
var running := 0.
var urge := PackedFloat32Array([0.,0.,0.,0.,0.,0.,0.,0.])
var ink := ShaderMaterial.new()
var grin: Texture2D
var irises: Array[Texture2D] = []
var manual := false
var cap := preload("res://mutations/WinterCap.gd").new()
var reading := 0.
var ornaments:=preload("res://family/Inheritance.gd").new()
var costume:Dictionary={}
var model:Genes
func try_on(d:Dictionary,g:Genes)->void:
	model=g
	costume=d
	_outfit()
var preview := false
var sibling := false
var wink := 0.
var dying := false
var last_position := Vector2.ZERO
var followed := false
var pose_time := 0.

func _init() -> void:
	name = "Hatchling"
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(layers)
	for piece in [far,near,body,eyes[0],eyes[1],jaw]:
		layers.add_child(piece)
	layers.add_child(cap)
	ornaments.host=self
	layers.add_child(ornaments)
	ink.shader = preload("res://effects/Infusion.gdshader")
	body.material = ink
	phase = float(get_instance_id() % 101)*.061

func _ready() -> void:
	RunSession.outfit_changed.connect(_outfit)
	_outfit()

func _outfit() -> void:
	if mask<0: return
	if model: ornaments.fit(costume,model)
	elif preview: ornaments.fit({},Genes.new())
	else: ornaments.fit(RunSession.family.wardrobe,RunSession.family)

func _part(tex: Texture2D, cell: int, bounds: Array) -> AtlasTexture:
	var tile := AtlasTexture.new()
	tile.atlas = tex
	tile.region = Rect2(144*cell,0,bounds[2],bounds[3])
	tile.filter_clip = true
	return tile

func dress(bits: int, coat: Material = null) -> void:
	var flags := 0
	if coat is ShaderMaterial and coat.shader==ink.shader:
		flags = int(coat.get_shader_parameter("traits"))
	ink.set_shader_parameter("traits",flags)
	if mask==bits: return
	mask=bits
	ink.set_shader_parameter("feet",0.)
	urge.fill(0.)
	anchor=Bind.MAP[Art.key(bits)]
	var id: int=anchor.key
	cap.fit(anchor,CENTER)
	body.texture=load("res://art/hatchlings/skin%d.png"%id)
	var face: Texture2D=load("res://art/hatchlings/face%d.png"%id)
	body.scale=Vector2.ONE*anchor.k
	body.position=Vector2(anchor.x,anchor.y)+CENTER*anchor.k-CENTER
	irises.clear()
	for i in 2: irises.append(_part(face,i,anchor.eyes[i]))
	grin=_part(face,2,anchor.mouth)
	far.visible=bool(bits&S.DASH)
	near.visible=far.visible
	near.z_index=0
	layers.move_child(near,1)
	if far.visible:
		_hinge(far,FAR,anchor.far,Vector2(.78,.88))
		_hinge(near,NEAR,anchor.near,Vector2(.09,.86))
	animate(0.)
	_outfit()

func _hinge(wing: Sprite2D, pic: Texture2D, r: Array, pivot: Vector2) -> void:
	wing.texture=pic
	wing.offset=(Vector2(.5,.5)-pivot)*pic.get_size()
	wing.position=Vector2(r[0],r[1])+Vector2(r[2],r[3])*pivot-CENTER

func _flap(wing: Sprite2D, r: Array, beat: float, side: float) -> void:
	wing.scale=Vector2(r[2],r[3])/wing.texture.get_size()*Vector2(1.-.11*beat,.84+.21*beat)
	wing.rotation=side*(.17*beat-.08+.3*urge[0])

func react(flag: int) -> void:
	var channel := S.IDS.size()
	for j in S.IDS.size():
		if flag==(1<<j):
			channel=j
			break
	urge[channel]=1.

func _process(dt: float) -> void:
	if manual or mask<0: return
	var host := get_parent()
	if host is Sprite2D:
		position=host.offset
		if ornaments.large and not ornaments.giant: scale.y=1.36
		scale.x=(-1. if host.flip_h else 1.)*scale.y
		if followed and dt>0:
			var dist := last_position.distance_to(host.get_parent().global_position)
			running=lerpf(running,clampf(dist/(dt*120.),0,1),minf(1.,14.*dt))
		last_position=host.get_parent().global_position
		followed=true
	elif host is TextureRect:
		position=host.size*.5
		rotation=reading*.055*sin(pose_time*4.)
		scale=Vector2.ONE*minf(host.size.x,host.size.y)/500.
		if mask&S.TWIN:
			scale*=.76
			position.x+=host.size.x*(.18 if sibling else -.18)
			if not sibling: scale.x=-scale.x
	animate(dt)

func animate(dt: float) -> void:
	pose_time+=dt
	stride+=dt*(4.3+running*10.)
	wink=maxf(0,wink-dt*3.8)
	for j in 8:
		urge[j]=maxf(0.,urge[j]-dt*float([3.6,4.2,2.9,3.1,4.,2.,1.9,5.][j]))
	var t := pose_time+phase
	var bite := maxf(urge[7],maxf(urge[1],urge[2]))
	var sing := maxf(bite,urge[3]*.83)
	var beat := sin(stride+phase)
	var bounce := sin(PI*urge[3])
	var thrust := urge[1]+urge[2]*1.3
	var flutter := sin(t*(18. if get_parent() is TextureRect else 29.)+urge[0]*2.)
	var bob := 9.*absf(beat)*running
	if far.visible:
		_flap(far,anchor.far,flutter,1.)
		_flap(near,anchor.near,sin(t*(18. if get_parent() is TextureRect else 29.)+urge[0]*2.+.55),-1.)
		bob+=13.+8.*sin(t*5.)
	elif mask&S.WELL: bob+=8.+8.*sin(t*4.1)
	var breath := .027*sin(3.6*t)+running*.036*beat
	var extend := breath+.125*bounce-.11*urge[4]+.07*urge[5]
	layers.scale=Vector2(1.-extend*.67+.065*urge[0],1.+extend)
	layers.position=Vector2(19.*thrust+10.*urge[4]-13.*urge[7],-bob-extend*146.-19.*urge[2])
	layers.rotation=.026*sin(t*3.)+.045*running*beat+.16*urge[2]-.13*urge[4]-.08*urge[0]
	cap.rotation=.078+.024*beat-.085*thrust+.035*running*sin(stride-1.)
	cap.sway(t,stride,running,thrust+.6*urge[7])
	var tail := (.014+.025*running)*sin(stride+phase)+.068*urge[4]
	if mask&S.MINE: tail+=.031*sin(t*9.)
	ink.set_shader_parameter("tail_motion",Vector2(tail,cos(stride+phase)*(.007+.012*running)))
	if anchor.key in [1,3]:
		ink.set_shader_parameter("feet",cos(stride*2.+phase)*(.012+running*.017))
	var blink := maxf(0.,1.-absf(fposmod(t,2.47)-1.21)*11.)
	if dying: blink=1.
	expression(sing,maxf(blink,wink),t)
	ornaments.move(t,stride)

func _local(r: Array) -> Vector2:
	return (Vector2(r[0],r[1])+Vector2(r[2],r[3])*.5)*anchor.k+Vector2(anchor.x,anchor.y)-CENTER

func expression(open: float, blink: float, t: float) -> void:
	var arc := bool(mask&S.ARC)
	for j in 2:
		var eye: Sprite2D=eyes[j]
		var box: Array=anchor.eyes[j]
		var close := blink if j==1 or wink<.01 or manual or dying else 0.
		var shut := close>.60
		eye.texture=LID if shut else irises[j]
		eye.position=_local(box)+Vector2(7.*sin(t*4.),8.)*reading+Vector2(2.6*sin(2.3*t)-4.*open,2.*sin(3.1*t)-3.*urge[2])*anchor.k
		var intensity := 1.+.16*urge[6]
		eye.rotation=sin(4.*t)*.10+urge[6]*TAU if mask&S.WELL and not shut else 0.
		eye.scale=Vector2(box[2],box[3])/eye.texture.get_size()*anchor.k*Vector2(intensity,.62 if shut else intensity*(1.-close))
		eye.modulate=Color.WHITE*(1.+.42*urge[6])
		eye.modulate.a=1.
	var big := arc or open>.14
	var r: Array=anchor.open if big else anchor.mouth
	jaw.texture=ROAR if big else grin
	jaw.position=_local(r)
	var sy := .89+.19*open+.06*sin(5.*t) if arc else (.29+.71*open if big else 1.+.093*sin(5.3*t))
	if dying: sy=.46
	jaw.scale=Vector2(r[2],r[3])/jaw.texture.get_size()*Vector2(1.+.065*open,sy)*anchor.k
	jaw.position.y+=float(r[3])*anchor.k*(sy-1.)*.18
