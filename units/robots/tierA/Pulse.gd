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
const SOLE := [469, 416, 459, 425, 401, 428, 427, 416, 436, 415, 430, 420, 443, 426, 446, 413, 407, 423, 408]
const FOOTPRINT := [
	[Vector2(136,431),Vector2(152,444),Vector2(168,450),Vector2(184,434),Vector2(200,432),Vector2(216,437),Vector2(232,440),Vector2(248,443),Vector2(264,443),Vector2(280,443),Vector2(296,465),Vector2(312,469),Vector2(328,469),Vector2(344,467),Vector2(360,420)],
	[Vector2(88,366),Vector2(104,379),Vector2(120,389),Vector2(136,397),Vector2(152,403),Vector2(168,407),Vector2(184,410),Vector2(200,411),Vector2(216,409),Vector2(232,406),Vector2(248,401),Vector2(264,404),Vector2(280,410),Vector2(296,414),Vector2(312,416),Vector2(328,416),Vector2(344,414),Vector2(360,407)],
	[Vector2(88,439),Vector2(104,440),Vector2(120,434),Vector2(136,413),Vector2(152,417),Vector2(168,420),Vector2(184,422),Vector2(200,423),Vector2(216,457),Vector2(232,459),Vector2(248,456),Vector2(264,442),Vector2(280,418),Vector2(296,416),Vector2(312,412),Vector2(328,418),Vector2(344,418),Vector2(360,432),Vector2(376,436),Vector2(392,433)],
	[Vector2(136,378),Vector2(152,388),Vector2(168,406),Vector2(184,421),Vector2(200,425),Vector2(216,414),Vector2(232,406),Vector2(248,404),Vector2(264,401),Vector2(280,396),Vector2(296,389),Vector2(312,383),Vector2(328,389),Vector2(344,380)],
	[Vector2(56,383),Vector2(72,392),Vector2(88,395),Vector2(104,395),Vector2(120,392),Vector2(136,385),Vector2(152,384),Vector2(168,387),Vector2(184,389),Vector2(200,390),Vector2(216,390),Vector2(232,389),Vector2(248,387),Vector2(264,390),Vector2(280,399),Vector2(296,401),Vector2(312,401),Vector2(328,400),Vector2(344,395),Vector2(360,379),Vector2(376,372),Vector2(392,356)],
	[Vector2(104,394),Vector2(120,400),Vector2(136,396),Vector2(152,381),Vector2(200,418),Vector2(216,428),Vector2(232,426),Vector2(296,395),Vector2(312,408),Vector2(328,411),Vector2(344,402)],
	[Vector2(136,385),Vector2(152,399),Vector2(168,410),Vector2(184,417),Vector2(200,422),Vector2(216,426),Vector2(232,427),Vector2(248,426),Vector2(264,424),Vector2(280,419),Vector2(296,413),Vector2(312,403),Vector2(328,390)],
	[Vector2(88,372),Vector2(104,384),Vector2(120,393),Vector2(136,401),Vector2(152,407),Vector2(168,411),Vector2(184,414),Vector2(200,415),Vector2(216,416),Vector2(232,415),Vector2(248,414),Vector2(264,411),Vector2(280,407),Vector2(296,403),Vector2(312,397),Vector2(328,390),Vector2(344,383),Vector2(360,373)],
	[Vector2(56,385),Vector2(72,417),Vector2(88,426),Vector2(104,423),Vector2(120,412),Vector2(136,413),Vector2(152,434),Vector2(168,436),Vector2(184,429),Vector2(200,405),Vector2(216,398),Vector2(232,389),Vector2(264,385),Vector2(280,394),Vector2(296,411),Vector2(312,422),Vector2(328,418),Vector2(344,405),Vector2(360,414),Vector2(376,425),Vector2(392,424),Vector2(408,405)],
	[Vector2(88,384),Vector2(104,396),Vector2(120,402),Vector2(136,403),Vector2(168,382),Vector2(184,383),Vector2(200,374),Vector2(216,408),Vector2(232,415),Vector2(248,415),Vector2(264,412),Vector2(280,408),Vector2(296,403),Vector2(312,396),Vector2(328,386),Vector2(344,374),Vector2(360,378),Vector2(376,387),Vector2(392,389),Vector2(408,383)],
	[Vector2(168,424),Vector2(184,430),Vector2(200,423),Vector2(216,396),Vector2(232,400),Vector2(248,423),Vector2(264,430),Vector2(280,423)],
	[Vector2(56,375),Vector2(72,384),Vector2(88,405),Vector2(104,420),Vector2(120,419),Vector2(136,408),Vector2(152,401),Vector2(168,402),Vector2(184,402),Vector2(200,401),Vector2(216,399),Vector2(232,397),Vector2(248,407),Vector2(264,417),Vector2(280,419),Vector2(296,412),Vector2(312,381),Vector2(328,375)],
	[Vector2(152,412),Vector2(168,418),Vector2(184,412),Vector2(216,420),Vector2(232,442),Vector2(248,443),Vector2(296,408),Vector2(312,417),Vector2(328,417)],
	[Vector2(40,396),Vector2(56,409),Vector2(72,415),Vector2(88,415),Vector2(152,389),Vector2(168,391),Vector2(184,387),Vector2(216,423),Vector2(232,426),Vector2(248,426),Vector2(264,423),Vector2(280,419),Vector2(296,414),Vector2(312,406),Vector2(328,395),Vector2(344,378),Vector2(360,377),Vector2(376,391),Vector2(392,394),Vector2(408,391)],
	[Vector2(120,440),Vector2(136,445),Vector2(152,442),Vector2(168,433),Vector2(184,424),Vector2(200,425),Vector2(216,425),Vector2(232,423),Vector2(248,420),Vector2(264,437),Vector2(280,445),Vector2(296,446),Vector2(312,439),Vector2(328,395)],
	[Vector2(136,407),Vector2(152,409),Vector2(168,408),Vector2(184,401),Vector2(200,390),Vector2(216,381),Vector2(232,381),Vector2(248,381),Vector2(264,381),Vector2(280,408),Vector2(296,413),Vector2(312,413),Vector2(328,407),Vector2(344,376),Vector2(360,374),Vector2(376,372),Vector2(392,387),Vector2(408,394),Vector2(424,396),Vector2(440,394)],
	[Vector2(88,362),Vector2(104,377),Vector2(120,388),Vector2(136,396),Vector2(152,401),Vector2(168,405),Vector2(184,407),Vector2(200,407),Vector2(216,405),Vector2(232,401),Vector2(248,396),Vector2(264,388),Vector2(280,378),Vector2(296,363),Vector2(312,365),Vector2(328,364),Vector2(344,360)],
	[Vector2(8,384),Vector2(24,396),Vector2(40,381),Vector2(88,415),Vector2(104,419),Vector2(120,387),Vector2(152,377),Vector2(168,380),Vector2(264,375),Vector2(280,420),Vector2(296,423),Vector2(312,400),Vector2(360,390),Vector2(376,411),Vector2(392,404),Vector2(424,380),Vector2(440,380)],[]]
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
var rig := preload("../parade/Joints.gd").new()
var contact := 0.
var latch := 0.
var hold := 0.
var dying := false
var exit_age := 0.
var exit_span := .5
var was_airborne := 0.
var pop_at := .62
var popped := false
var hit_time := 0.
var reach := 0.
# Cadence, pitch, body lift, wind-up compression, kick, death tilt, last hop.
const STYLE := [
	[11.,.087,.049,.11, .10,-.75,.18], [8.,.073,.034,.09,.11,-1.13,.12],
	[8.,.043,.025,.135,.075,.36,.08], [12.,.083,.075,.235,.15,-.86,.24],
	[6.,.031,.023,.09,.06,-.36,.065], [5.,.066,.086,.17,.135,.31,.20],
	[16.,.048,.064,.12,.11,.84,.19], [6.,.09,.05,.10,.09,-.77,.16],
	[12.,.056,.034,.135,.11,.27,.12], [8.,.054,.043,.09,.08,.67,.11],
	[7.,.068,.06,.115,.10,-.68,.14], [5.,.033,.024,.16,.15,.83,.095],
	[9.,.074,.063,.11,.11,-1.02,.12], [13.,.063,.03,.08,.08,-.38,.10],
	[6.,.036,.024,.20,.16,.22,.14], [7.,.054,.034,.13,.075,-.43,.12],
	[26.,.047,.045,.11,.081,.79,.135], [9.,.035,.028,.12,.10,-.30,.11],
	[4.,.051,.046,.075,.054,-.26,.095]
]
@onready var shadow: Sprite2D = $"../Shadow"

func _ready() -> void:
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mat.shader = preload("../parade/Lens.gdshader")
	material = mat
	clock = fmod(float(get_parent().get_instance_id()%997)*.127,6.0)
	blink_at = clock + .8 + fmod(clock,2.9)
	kind = maxi(0,get_parent().kind)
	rig.setup(kind)
	width = R.DATA[kind][0]
	if get_parent().mini: width *= .69
	hover = kind in [R.FIN,R.BELL,R.WING,R.RAY,R.BEE,R.TIDE]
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
	shadow.position.y = width * (.38 if hover else (SOLE[kind]-256.)/512.-.018)
	shadow.modulate.a = .67
	$"../Marker2D".position.y = shadow.position.y
	position = Vector2.ZERO

func _set_cell(n: int) -> void:
	if n==cell: return
	cell = n
	rig.set_cell(n)
	texture = frames[n]
	mat.set_shader_parameter("eye",EYES[kind+n])

# Sprite2D remains the portrait/overlay source. Render the indexed skin instead
# of the default quad. Fire and slime overlays share exactly the same pose.
func paint_skin(item: Sprite2D) -> void:
	if not texture or rig.points.is_empty(): return
	var rid:=item.get_canvas_item()
	RenderingServer.canvas_item_clear(rid)
	item.draw_set_transform(offset,0.,Vector2(-1. if flip_h else 1.,1.))
	RenderingServer.canvas_item_add_triangle_array(rid,rig.triangles,rig.points,
		PackedColorArray([Color.WHITE]),rig.uv,PackedInt32Array(),PackedFloat32Array(),texture.atlas.get_rid())

func _draw() -> void:
	paint_skin(self)

func bump() -> void:
	contact=.34
	hit_time=.12

func shutdown() -> void:
	dying=true
	material=mat
	self_modulate=Color.WHITE
	charge=0.
	surge=0.
	contact=0.
	hurt=0.
	was_airborne=lift
	exit_span=.55 if kind<R.STAG else (.66 if kind!=R.TIDE else .735)
	set_process(true)

func _process(dt: float) -> void:
	var actor = get_parent()
	var style: Array=STYLE[kind]
	var speed:=clampf(actor.velocity.length()/126.,0.,1.4)
	var brain=actor.brain
	var standing: bool=not dying and actor.runtime_stats!=null and actor.runtime_stats.webbed
	clock+=dt
	hurt=maxf(0.,hurt-dt*5.5)
	hit_time=maxf(0.,hit_time-dt)
	contact=maxf(0.,contact-dt)
	var cycle: float=style[0]*(1. if hover else .34+.68*speed)
	phase+=dt*cycle*(.05 if standing else 1.)
	var beat:=sin(phase)
	var hoverbeat:=sin(clock*(3.35 if kind!=R.TIDE else 2.35))
	var blink:=1.-smoothstep(.024,.097,absf(clock-blink_at))
	if clock>blink_at+.12: blink_at=clock+2.+absf(sin(clock*1.87))*2.32
	var gaze:=Vector2.ZERO
	if is_instance_valid(actor._queen):
		gaze=actor.global_position.direction_to(actor._queen.global_position)*.29
		if flip_h: gaze.x*=-1.
	var busy: bool=brain!=null and not dying and not standing and not actor.runtime_stats.allied
	var braced: bool=busy and kind==R.SHELL and brain.fortify>0.
	latch=move_toward(latch,1. if braced else 0.,dt*7.)
	var holding: bool=busy and (brain.pull>0. or brain.carry>0.)
	hold=move_toward(hold,1. if holding else 0.,dt*8.)
	var bash:=1.-contact/.34
	var windup:=maxf(charge if busy else 0.,sin(PI*minf(1.,bash*3.)))
	var strike:=maxf(surge if busy else 0.,sin(PI*clampf((bash-.3)/.7,0.,1.)))
	# A short crouch as melee units come within touching distance.
	if kind in [R.SCOUT,R.PAIR,R.PINCH]:
		var distance:=INF
		if busy and is_instance_valid(actor._queen) and contact<=0. and not holding:
			distance=actor.global_position.distance_to(actor._queen.global_position)
		reach=move_toward(reach,.68*(1.-smoothstep(48.,107.,distance)),dt*5.)
		if contact<=0.: windup=maxf(windup,reach)
	var stride:=minf(speed,1.) if not hover else 1.
	var height: float=width*style[2]*(.97+.65*hoverbeat if hover else absf(beat)*stride)
	var lean: float=style[1]*(hoverbeat if hover else beat*stride)
	var squash: float=.021*sin(phase*.91)+style[3]*windup-style[4]*strike+.06*hurt
	var facing: float=-1. if flip_h else 1.
	var x: float=width*(.052*windup-.074*strike)
	var air: float=height+lift
	var tuck:=0.
	var power:=1.
	var dim:=0.
	if kind==R.SHELL:
		squash=.23*latch+.072*windup+.038*hurt
		lean*=1.-latch
		x*=.32
		blink=maxf(blink,latch*.66)
	elif kind==R.CURL:
		lean+=.25*windup-.21*strike
	elif kind in [R.HORN,R.STAG]:
		lean-=.20*windup-.09*strike
	elif kind==R.HARE:
		lean+=.23*lift/54.-.18*windup
	elif kind in [R.WING,R.BEE,R.BELL,R.DART]:
		air+=width*(.07*windup-.05*strike)
	elif kind==R.PINCH:
		lean+=hold*.13
	if busy and brain.wind>0. and actor.rank>0:
		# Distinct silhouettes for attacks sharing the same boss artwork.
		match brain.move:
			"ram":
				lean-=.19*windup
				x+=width*.045*windup
			"fan":
				air+=width*.065*windup
				squash+=.055*windup
			"rain":
				lean+=.23*windup
				air+=width*.083*windup
			"spray":
				lean+=sin(phase*2.)*.12*windup
				squash-=.15*windup
			"hatch":
				squash+=windup*(.09+.035*sin(clock*19.))
				air-=width*.06*windup
	if standing:
		air=0.
		lean=0.
		squash=.01*sin(clock*4.)
		stride=0.
	if dying:
		exit_age+=dt
		var t:=minf(exit_age/exit_span,1.)
		dim=smoothstep(.04,.22,t)
		windup=0.
		strike=sin(PI*minf(1.,t*4.))
		tuck=smoothstep(.11,.61,t)
		lean=style[5]*tuck
		var flight:=sin(PI*minf(1.,t/.61))
		air=was_airborne*(1.-tuck)+width*style[6]*flight
		squash=.22*sin(PI*minf(1.,t*6.))-.11*flight+.28*tuck
		x=width*style[5]*.14*flight
		power=1.-.98*smoothstep(.59,.94,t)
		if kind in [R.HUSH,R.RAY,R.FIN]: lean+=.4*sin(t*PI*3.)
		if kind==R.BEE: phase+=dt*18.*(1.-tuck)
		if kind==R.STAG: lean+=.17*sin(PI*tuck)
		if kind==R.SPIDER: squash+=.12*tuck
		if kind==R.HARE: air+=width*.1*flight
		if kind==R.POD: squash-=.1*sin(PI*tuck)
		if kind==R.CURL: lean+=.86*tuck
		if kind==R.PAIR: x=0.
		if kind==R.TIDE: air+=width*.048*(1.-tuck)
		if not popped and t>=pop_at:
			popped=true
			actor.break_apart()
		actor.modulate.a=1.-smoothstep(.61,.95,t)
		if t>=1.:
			actor.queue_free()
			return
	if kind==R.TIDE:
		var frame_id: int=[0,1,2,1][int(clock*6.)%4]
		if dying: frame_id=5 if tuck>.3 else 4
		elif windup>.15: frame_id=3
		elif strike>.01: frame_id=4
		elif blink>.52: frame_id=5
		_set_cell(frame_id)
		x+=float([-14,6,1,4,4,4][cell])*width/512.
		if cell>=3: air-=width*.05
	scale=base*Vector2(1.+squash,1.-squash)*power
	offset=Vector2(x*facing,-air+width*.31*squash)/scale
	rotation=(lean+.05*strike-.05*windup)*facing
	shadow.scale=Vector2(.86,.31)*width/maxf(1.,shadow.texture.get_width())*clampf(1.-air/155.,.48,1.)*power
	rig.pose(phase,stride,windup,strike,maxf(latch,hold),tuck,clampf(air/54.,0.,1.))
	if not hover and not dying:
		# Use the deformed bottom of the actual feet, including pitch and scale.
		var low := -INF
		for pt in FOOTPRINT[kind]:
			var source: Vector2 = pt
			var col := clampi(roundi(source.x/16.),0,32)
			var row := clampi(roundi(source.y/16.),0,32)
			var index := row*33+col
			var point: Vector2 = source-Vector2(256,256)+rig.points[index]-rig.rest[index]
			point.x *= facing
			low=maxf(low,(transform*(point+offset)).y)
		var shift := shadow.position.y+width*.018-lift-low
		offset+=Vector2(0,shift).rotated(-rotation)/scale
		shadow.scale=Vector2(.91,.24)*width/shadow.texture.get_width()*clampf(1.-lift/128.,.45,1.)
	mat.set_shader_parameter("motion",Vector4(beat,maxf(blink,hurt),windup,gaze.y))
	mat.set_shader_parameter("glance",gaze.x+.055*beat)
	mat.set_shader_parameter("boost",float(boosted and not dying))
	mat.set_shader_parameter("state",Vector3(latch,dim,maxf(hit_time/.12,strike)))
	queue_redraw()
