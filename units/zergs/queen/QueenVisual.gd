class_name QueenVisual
extends AnimatedSprite2D
## Default frame is the editor portrait and egg mask. The live puppet also
## plays the intro. In combat movement is measured after collisions.
const Doll = preload("res://units/zergs/queen/rig/Doll.gd")
const Wake = preload("res://units/zergs/queen/rig/Wake.gd")
enum Hat { CROWN, USHANKA, BARE }
@export var headwear: Hat = Hat.CROWN:
	set(value):
		headwear = value
		if is_node_ready(): dress_doll(doll)
@export var slime_scarf := false:
	set(value):
		slime_scarf = value
		if is_node_ready(): dress_doll(doll)
@export var leave_trail := true
@export_group("Custom clothing")
## Use crown.svg (700 × 640) and collar.svg (600 × 270) as layer templates.
## A custom texture overrides its preset. Clear the texture to restore it.
@export var custom_hat: Texture2D:
	set(value):
		custom_hat = value
		if is_node_ready(): dress_doll(doll)
@export var custom_wrap: Texture2D:
	set(value):
		custom_wrap = value
		if is_node_ready(): dress_doll(doll)
@export var custom_ribbon: Texture2D:
	set(value):
		custom_ribbon = value
		if is_node_ready(): dress_doll(doll)

var doll := Doll.new()
var wake := Wake.new()
var clock := 0.
var stride := 0.
var pace := 0.
var sample_dt := 0.
var vertical := 0.
var gaze := Vector2.ZERO
var last := Vector2.ZERO
var hp := 0.
var hurt := 0.
var cheer := 0.
var turn := 0.
var rest_time := 0.
var running := 0.
var shadow: Sprite2D
var cast_scale: Vector2
var facing := -1.

func dress_doll(target: Doll) -> void:
	target.dress(headwear,slime_scarf)
	if custom_hat:
		target.hat.texture = custom_hat
		target.hat.position = Vector2(470,380)-Doll.HEAD
		target.hat.show()
	if custom_wrap:
		target.collar.texture = custom_wrap
		target.collar.show()
	if custom_ribbon:
		target.streamer.texture = custom_ribbon
		target.streamer.show()
	target.glint.hide()
	target.jewels.solo=true
	target.adorn(RunSession.family.wardrobe,RunSession.family)
	if not RunSession.family.wardrobe.get("head",0):
		target.hat.visible=headwear!=Hat.BARE or custom_hat!=null
	if not RunSession.family.wardrobe.get("neck",0):
		target.collar.visible=slime_scarf or custom_wrap!=null
		target.streamer.visible=slime_scarf or custom_ribbon!=null

func _ready() -> void:
	self_modulate.a = 0.
	add_child(wake)
	add_child(doll)
	RunSession.outfit_changed.connect(dress_doll.bind(doll))
	dress_doll(doll)
	_place(1.)
	var stats := get_node("../QueenRuntimeStats") as QueenRuntimeStats
	hp = stats.health
	stats.health_changed.connect(_health)
	stats.level_up.connect(_level)
	shadow = get_node("../Shadow")
	cast_scale = shadow.scale
	last = global_position
	visibility_changed.connect(_reset_motion)

func _reset_motion() -> void:
	wake.clear()
	last = global_position
	pace = 0.
	sample_dt = 0.
	stride = 0.
	if not is_visible_in_tree():
		facing = -1.
		hurt = 0.
		cheer = 0.
		turn = 0.
		clock = 0.
		rest_time = 0.
		running = 0.
		vertical = 0.
		gaze = Vector2.ZERO
		doll.pose(0.,0.,0.,0.,&"joy",gaze,0.,0.,0.)
		_place(1.)

func _health(value: float, _maximum: float) -> void:
	if value<hp and is_visible_in_tree(): hurt = .42
	hp = value

func _level(_value: int) -> void:
	cheer = .91

func _place(width: float) -> void:
	flip_h = facing>0.
	var g:=RunSession.family
	var fat:=.05*g.stage(2)+(.12 if g.has("glutton") else 0.)
	var dash:=.09*pace if g.stage(5)>=2 else 0.
	dash+=.26*g.dash
	if g.stage(2)>=2: fat+=.025*pace*sin(stride*2.)
	var lay:=.09*g.pulse if g.stages[1]>=2 else 0.
	doll.scale = Vector2(-facing*width*(1.+fat+dash+.26*g.molt+lay),1.+fat*.5-dash*.42-.49*g.molt+lay)*Doll.SIZE
	if g.has("only"): doll.scale*=.87
	doll.position = -Doll.CENTER*doll.scale

func _process(dt: float) -> void:
	if dt<=0. or not is_visible_in_tree(): return
	var travel := global_position-last
	last = global_position
	if travel.length()>maxf(65.,dt*1150.) or dt>.24:
		travel = Vector2.ZERO
		wake.clear()
	var distance := travel.length()
	sample_dt += dt
	var elapsed := sample_dt
	if distance>.01 or sample_dt>=.034:
		if leave_trail: wake.advance(last,travel,sample_dt)
		sample_dt = 0.
	if not leave_trail and (wake.visible or not wake.history.is_empty()): wake.clear()
	clock += dt
	hurt = maxf(0.,hurt-dt)
	cheer = maxf(0.,cheer-dt)
	turn = maxf(0.,turn-dt)
	var dir := travel.normalized()
	if absf(dir.x)>.12 and signf(dir.x)!=facing:
		facing = signf(dir.x)
		var g:=RunSession.family
		if g.wardrobe.get("body")==1: g.spray(29,last,4,29,71)
		elif g.wardrobe.get("trail")==1: g.spray(30,last,5,36,67)
		turn = .19
	# Filter sub-physics frames at high display refresh rates.
	if distance>.01:
		rest_time = 0.
		running += elapsed
		stride = fmod(stride+TAU*distance/105.,TAU)
		vertical = lerpf(vertical,dir.y,1.-exp(-elapsed*16.))
		pace = lerpf(pace,clampf(distance/elapsed/194.,.53,1.2),1.-exp(-elapsed*20.))
	else:
		rest_time += dt
		if rest_time>.034:
			pace *= exp(-dt*15.)
			vertical *= exp(-dt*13.)
		if rest_time>.16: running = 0.
	var mood := &"joy"
	var look := Vector2(-.77,vertical*.67)
	var tilt := .04*sin(clock*2.)
	var bounce := 0.
	var idle := fmod(rest_time,10.9)
	if rest_time>.15:
		look = Vector2.ZERO
		if idle>1.55 and idle<2.93:
			look = Vector2(.93,-.33)
			tilt += .108*sin(PI*(idle-1.55)/1.38)
			mood = &"calm"
		elif idle>=2.93 and idle<3.61:
			mood = &"wonder"
			look = Vector2(-.55,-.52)
			tilt -= .09
		elif idle>4.15 and idle<4.88:
			mood = &"glee"
			bounce = .38*sin((idle-4.15)*TAU*3.)
		elif idle>6.32 and idle<7.64:
			look = Vector2(-.71,.54)
			mood = &"calm"
		elif idle>8.16 and idle<8.73:
			mood = &"wink"
			tilt -= .13*sin(PI*(idle-8.16)/.57)
	elif running>.1:
		var loop := fmod(running,4.52)
		if loop<.84 or (loop>2.78 and loop<3.32): mood = &"focus"
		elif loop<1.85: mood = &"run"
		elif loop>3.87: mood = &"glee"
	if turn>0.:
		bounce = .66*turn/.19
		tilt += .14*turn/.19
	if cheer>0.:
		mood = &"glee"
		bounce = -.74*absf(sin(cheer*TAU/.91))
	if hurt>0.:
		mood = &"ouch" if hurt>.13 else &"wonder"
		bounce = sin((.42-hurt)*16.)*hurt/.42
		tilt += .14*hurt/.42
	gaze = gaze.lerp(look,1.-exp(-dt*12.))
	var blink := 0.
	var cycle := fmod(clock,8.85)
	for mark: float in [1.26,3.80,6.23,6.52]:
		blink = maxf(blink,1.-smoothstep(.026,.102,absf(cycle-mark)))
	_place(1.-.153*turn/.19)
	doll.pose(clock,stride,pace,vertical,mood,gaze,blink,bounce,tilt)
	shadow.scale = cast_scale*Vector2(1.+.043*pace*cos(stride),1.+.041*bounce)
