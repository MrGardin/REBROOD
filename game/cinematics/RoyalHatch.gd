extends Node2D
## Royal jelly opens in three layers. The last pose is the exact flight-free
## idle frame and transform of the real Queen, including her ground shadow.
signal hatched
const EGG := preload("res://art/hatchlings/shell.png")
const SHINE := preload("res://art/shop/glint.svg")
const CAST := preload("res://art/game/contact.tres")
const MEMBRANE := preload("res://game/cinematics/Membrane.gdshader")
const LENGTH := 2.36
var shell := Node2D.new()
var petals: Array[Sprite2D] = []
var baby := Node2D.new()
var puppet := preload("res://units/zergs/queen/rig/Doll.gd").new()
var shade := Sprite2D.new()
var halo := Sprite2D.new()
var crown := Sprite2D.new()
var glints: Array[Sprite2D] = []
var cam: Camera2D
var home: Vector2
var closeup: Vector2
var resting_scale: Vector2
var foot: Vector2
var rest_shadow: Vector2
var rest_offset: Vector2
var fired := 0
var split := 0.
var opening := 0.

func play(actor: Node2D, camera: Camera2D) -> void:
	global_position = actor.global_position
	cam = camera
	home = cam.zoom
	var screen := get_viewport_rect().size
	closeup = Vector2.ONE*clampf(minf(screen.y/332.,screen.x/406.),home.x,6.)
	var visual := actor.get_node("Visual") as QueenVisual
	var shadow := actor.get_node("Shadow") as Sprite2D
	resting_scale=actor.scale*visual.scale
	rest_shadow=shadow.scale*actor.scale
	rest_offset=shadow.position*actor.scale
	foot = Vector2(0,128)*resting_scale
	visual.dress_doll(puppet)
	puppet.scale = Vector2.ONE*puppet.SIZE
	puppet.position = -puppet.CENTER*puppet.scale
	baby.add_child(puppet)
	baby.name="EmergingQueen"
	shade.texture=CAST
	add_child(shade)
	halo.texture=_light()
	halo.position=Vector2(0,-24)
	add_child(halo)
	shell.position=foot
	add_child(shell)
	for i in 3:
		var petal := Sprite2D.new()
		petal.texture=EGG
		petal.name=["Left","Right","Cup"][i]
		var ink:=ShaderMaterial.new()
		ink.shader=MEMBRANE
		ink.set_shader_parameter("petal",i)
		ink.set_shader_parameter("queen",visual.sprite_frames.get_frame_texture(&"default",0))
		petal.material=ink
		petal.offset = Vector2(0,-190)
		shell.add_child(petal)
		petals.append(petal)
	# The front rim must occlude the abdomen throughout the lift.
	petals[2].z_index=2
	baby.z_index=1
	add_child(baby)
	for i in 13:
		var star := Sprite2D.new()
		star.texture=SHINE
		star.z_index=3 if i%3 else 0
		add_child(star)
		glints.append(star)
	crown.texture=SHINE
	crown.z_index=4
	add_child(crown)
	_frame(0.)
	var tween:=create_tween()
	tween.tween_method(_frame,0.,LENGTH,LENGTH)
	tween.tween_callback(_end)

func _light() -> GradientTexture2D:
	var light := GradientTexture2D.new()
	light.width=256
	light.height=256
	light.fill=GradientTexture2D.FILL_RADIAL
	light.fill_from=Vector2(.5,.5)
	light.fill_to=Vector2(1.,.5)
	light.gradient=Gradient.new()
	light.gradient.offsets=PackedFloat32Array([0.,.24,.53,1.])
	light.gradient.colors=PackedColorArray([Color("fff4b9f5"),Color("ffe598db"),Color("ffb8675c"),Color("ff839300")])
	return light

func _end() -> void:
	cam.zoom=home
	hide()
	hatched.emit()
	queue_free()

func _bump(t:float, center:float, width:float) -> float:
	return exp(-pow((t-center)/width,2.))

func _frame(t: float) -> void:
	var beat := .64*_bump(t,.284,.082)+_bump(t,.674,.102)
	var wind := smoothstep(.724,.919,t)*(1.-smoothstep(.919,1.05,t))
	var spark := _bump(t,1.043,.144)
	split=smoothstep(.566,1.01,t)
	opening=smoothstep(.947,1.51,t)
	var ease := smoothstep(1.66,LENGTH,t)
	cam.zoom=closeup.lerp(home,ease)
	var glow := .22*beat+.31*split+.49*spark+.26*opening
	halo.scale=Vector2.ONE*(.91+.30*split+.15*spark)
	halo.modulate.a = minf(1.,glow)*(1.-smoothstep(1.35,1.96,t))
	# Two heartbeats, a dip and a release. All three shell samples share a pivot.
	shell.scale=Vector2(.403-.021*beat+.049*wind,.401+.033*beat-.065*wind)
	shell.rotation = -.046*_bump(t,.28,.127)+.069*_bump(t,.63,.12)-.033*wind
	var vision := smoothstep(.246,.725,t)
	for i in 3:
		var piece := petals[i]
		var ink := piece.material as ShaderMaterial
		ink.set_shader_parameter("beat",beat)
		ink.set_shader_parameter("split",split)
		ink.set_shader_parameter("opening",opening)
		ink.set_shader_parameter("vision",vision)
		if i<2:
			var sign_x := -1. if i==0 else 1.
			var u := smoothstep(.947+.035*i,1.55+.03*i,t)
			# The soft halves unfurl from the bottom, never shooting off screen.
			piece.rotation=sign_x*1.15*u
			piece.scale=Vector2(1.-.19*u,1.-.33*u)
			piece.position=Vector2(sign_x*20.*u,-62.*u)
			piece.modulate.a=1.-smoothstep(1.235+.028*i,1.575+.028*i,t)
		else:
			var melt := smoothstep(1.046,1.739,t)
			piece.scale=Vector2(1.+.23*melt,1.-.897*melt)
			piece.modulate.a=1.-smoothstep(1.44,1.86,t)
		piece.visible=piece.modulate.a>.001

	var lift := smoothstep(.952,1.375,t)
	var arc := sin(PI*clampf((t-1.053)/.495,0.,1.))
	var land := _bump(t,1.554,.059)
	var recoil := _bump(t,1.658,.068)
	var body := .46+.54*lift
	baby.visible=t>.963
	baby.modulate.a=smoothstep(.963,1.068,t)
	baby.scale=resting_scale*body*Vector2(1.-.092*arc+.143*land-.04*recoil,1.+.154*arc-.156*land+.058*recoil)
	baby.rotation=.13*(1.-lift)-.079*arc+.048*land
	baby.position=foot-Vector2(0,128)*baby.scale+Vector2(9.*(1.-lift),-47.*arc)
	# She opens her eyes on the second beat. Settle into the exact combat pose.
	var blink := 1.-smoothstep(1.685,1.795,t)
	puppet.pose(0.,0.,0.,0.,&"joy",Vector2.ZERO,blink,0.,0.)
	shade.position=Vector2(0,34).lerp(rest_offset,smoothstep(1.28,1.817,t))
	shade.scale=Vector2(.424-.083*arc,.12-.042*arc).lerp(rest_shadow,smoothstep(1.30,1.78,t))
	_dust(t)
	_sound(t)

func _dust(t:float) -> void:
	for i in glints.size():
		var star:=glints[i]
		var early:=i<4
		var dir:=(-1. if i%2==0 else 1.)
		var start:=.245+.129*i if early else .963+.024*(i-4)
		var p:=clampf((t-start)/(.52 if early else .58+.064*(i%3)),0.,1.)
		star.visible=p>0. and p<1.
		if not star.visible: continue
		if early:
			star.position=Vector2(dir*(51.+9.*sin(PI*p)),-4.-86.*p+7.*i)
		else:
			var a:=-2.95+2.78*(i-4)/8.
			star.position=Vector2(0,-27)+Vector2.from_angle(a)*(18.+(107.+12.*(i%3))*(1.-pow(1.-p,2.)))+Vector2.DOWN*91.*p*p
		star.scale=Vector2.ONE*(.113+.057*(i%4))*sin(PI*p)
		star.rotation=dir*(.14+p*.635)
	var shine := _bump(t,1.788,.092)
	crown.position=baby.transform*Vector2(-79,-111)
	crown.scale=Vector2.ONE*.547*shine
	crown.rotation=(t-1.788)*3.7
	crown.visible=shine>.008 and puppet.hat.visible and puppet.hat.texture==puppet.CROWN

func _sound(t:float) -> void:
	const MARKS := [.236,.618,.966,1.525,1.754]
	const SOUNDS := ["lift","feed","hatch","land","unlock"]
	while fired<MARKS.size() and t>=MARKS[fired]:
		Foley.cue(SOUNDS[fired])
		fired+=1
