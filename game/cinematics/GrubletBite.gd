extends CanvasLayer
## The same painting and tray as the shop. Animate in a 1600 × 900 design space.
const PET := preload("res://art/units/zergs/grublet.png")
const TRAY := preload("res://art/shop/04-podium.svg")
const SHADOW := preload("res://art/game/contact.tres")
const GLINT := preload("res://art/shop/glint.svg")
const TO_SHOP := 1.84
const TO_WAVE := 1.61
const SIZE := Vector2(1600,900)
var motion: Tween
@onready var plate: Node2D = $Table/Plate
var hero: Sprite2D
var shade: Sprite2D
var face := preload("res://mutations/Hatchling.gd").new()
var sweets: Array[Node2D] = []
var glints: Array[Sprite2D] = []
var caption := ""
var market := true
var running := false
var eaten := 0
var mouth := Vector2.ZERO
var cue_index := 0
var first_x := 0.0
var spread := 1.0
const R = preload("res://units/robots/parade/Roster.gd")
const SHEETS = preload("res://units/robots/tierA/Pulse.gd").SHEETS
const WARNING_TIME := 2.48
var leader := -1
var challenger := Node2D.new()
var rig := preload("res://units/robots/parade/Joints.gd").new()
var alert: Sprite2D
var footprint: Sprite2D

class Treat extends Node2D:
	const DISPLAY := preload("res://luckiestguyrus_bel_ukr.otf")
	const W := preload("res://menu/Widgets.gd")
	var label: String
	var font: Font
	var fs: int
	var number: bool
	var width: float
	var resting_x := 0.0
	func _init(s: String, wave: bool) -> void:
		label = s
		font = BroodUI.FONT if s.unicode_at(0)>3000 else DISPLAY
		number = wave
		fs = 164 if number else 178
		width = font.get_string_size(s,0,-1,fs).x
		while number and width>154:
			fs-=2
			width=font.get_string_size(s,0,-1,fs).x

	func _draw() -> void:
		if number:
			W.relief(self,Rect2(-101,-101,202,202),W.GREEN,BroodUI.RIM,29,11)
			draw_style_box(BroodUI.box(Color.TRANSPARENT,BroodUI.INK,29,5),Rect2(-101,-101,202,214))
		var baseline := fs*.332 if font==DISPLAY else (font.get_ascent(fs)-font.get_descent(fs))*.5
		var pos := Vector2(-width*.5,baseline).round()
		var depth := 7 if number else 12
		var stroke := 12 if number else 18
		draw_string_outline(font,pos+Vector2(0,depth+7),label,0,-1,fs,stroke+3,BroodUI.CAST)
		draw_string_outline(font,pos+Vector2(0,depth),label,0,-1,fs,stroke,BroodUI.INK)
		draw_string_outline(font,pos,label,0,-1,fs,stroke,BroodUI.INK)
		draw_string(font,pos+Vector2(0,depth),label,0,-1,fs,Color("a14f50"))
		draw_string(font,pos+Vector2(0,5),label,0,-1,fs,Color("e89b64"))
		draw_string(font,pos,label,0,-1,fs,Color("fff0c4"))

func _sprite(parent: Node, texture: Texture2D, at: Vector2, size: Vector2) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = texture
	sprite.position = at
	sprite.scale = size/texture.get_size()
	parent.add_child(sprite)
	return sprite

func _ready() -> void:
	hide()
	footprint=_sprite($Table,SHADOW,Vector2.ZERO,Vector2(490,136))
	$Table.add_child(challenger)
	challenger.draw.connect(_leader_art)
	alert=_sprite($Table,preload("res://art/morph/quest/14.png"),Vector2.ZERO,Vector2.ONE*106)
	_sprite(plate,SHADOW,Vector2(0,132),Vector2(543,207))
	_sprite(plate,TRAY,Vector2.ZERO,Vector2(486,406))
	shade = _sprite(plate,SHADOW,Vector2(0,80),Vector2(432,110))
	hero = _sprite(plate,PET,Vector2(0,87),Vector2.ONE*450)
	hero.name = "PodiumGrublet"
	hero.self_modulate.a = 0.
	face.preview=false
	hero.add_child(face)
	face.manual = true
	face.position = Vector2(0,-149)
	face.dress(0)
	face.layers.transform = Transform2D.IDENTITY
	for i in 8:
		glints.append(_sprite($Table/Highlights,GLINT,Vector2.ZERO,Vector2.ONE))
	get_viewport().size_changed.connect(_layout)
	_layout()
	if get_tree().current_scene==self:
		_preview.call_deferred()

func _layout() -> void:
	var area := get_viewport().get_visible_rect().size
	var k := minf(area.x/SIZE.x,area.y/SIZE.y)
	$Table.scale = Vector2.ONE*k
	$Table.position = (area-SIZE*k)*.5

func _preview() -> void:
	var loop := create_tween().set_loops()
	loop.tween_callback(begin.bind(true,1))
	loop.tween_interval(TO_SHOP+.38)
	loop.tween_callback(begin.bind(false,2))
	loop.tween_interval(TO_WAVE+.64)
	for wave in [4,8,12,16]:
		loop.tween_callback(begin.bind(false,wave))
		loop.tween_interval(WARNING_TIME+.5)

func _prepare(label: String, shop: bool) -> void:
	if caption==label and market==shop: return
	market = shop
	caption = label
	for item in sweets: item.free()
	sweets.clear()
	var width := 0.0
	for i in (label.length() if market else 1):
		var item := Treat.new(label.substr(i,1) if market else label,not market)
		$Table/Food.add_child(item)
		item.resting_x = width+item.width*.5
		width += item.width+20.
		sweets.append(item)
	width -= 20.
	spread = minf(1.18,813./maxf(1.,width))
	first_x = 534.-width*spread*.5

func begin(shop: bool, wave: int) -> float:
	_prepare(LocaleManager.text("SHOP_TITLE") if shop else str(wave),shop)
	leader=-1 if shop else R.LEADERS.get(wave,-1)
	challenger.visible=leader>=0
	footprint.visible=leader>=0
	alert.visible=leader>=0
	if leader>=0:
		rig.setup(leader)
		for star in glints: star.hide()
	eaten = 0
	cue_index = 0
	running = true
	show()
	_pose(0.)
	var duration := WARNING_TIME if leader>=0 else (TO_SHOP if market else TO_WAVE)
	if motion and motion.is_valid(): motion.kill()
	motion = create_tween()
	motion.tween_method(_pose,0.,1.,duration)
	motion.tween_callback(_finish)
	return duration

func _finish() -> void:
	hide()
	running=false

func _pose(t: float) -> void:
	if leader>=0:
		_warning(t)
		return
	var arrive := 1.-pow(1.-clampf(t/.212,0.,1.),3.)
	var leave := smoothstep(.861,1.,t)
	var stretch := smoothstep(.314,.46,t)*(1.-smoothstep(.716,.78,t))
	var close := .761 if market else .716
	var chomp := exp(-pow((t-close)*29.,2.))
	var swallow := exp(-pow((t-close-.05)*30.,2.))
	var tap := 0. if market else exp(-pow((t-.285)*36.,2.))
	var kick := exp(-pow((t-.175)*34.,2.))
	var hungry := smoothstep(.38 if market else .48,.483 if market else .585,t)*(1.-smoothstep(close-.025,close+.018,t))
	var rhythm := sin(PI*2.*(t-.478)/.089)*hungry if market else 0.
	$Dusk.modulate.a = smoothstep(0.,.14,t)*(1.-smoothstep(.84,1.,t))
	$Table.modulate.a = smoothstep(0.,.105,t)*(1.-smoothstep(.92,1.,t))
	var x := 1201. if market else 921.
	plate.position=Vector2(x+215.*(1.-arrive)-leave*75.,(486. if market else 544.)+570.*(1.-arrive)+530.*leave)
	plate.rotation = .076*(1.-arrive)-.095*leave
	var hop := sin(PI*clampf((t-.18)/.16,0.,1.))*29.
	var squash := .13*kick+.19*tap+.119*chomp-.08*swallow+.026*rhythm
	hero.scale = Vector2(1.+squash*.72,1.-squash)*.90
	hero.position = Vector2(-18.*stretch,87.-47.*hero.scale.y-hop-25.*swallow)
	hero.rotation = -.133*stretch+.069*swallow+.019*sin(19.*t)
	shade.scale = Vector2(.86-hop*.004,.22)
	face.expression(hungry*(.9+.1*rhythm),maxf(chomp,maxf(kick,tap)),t*3.)
	face.layers.scale=Vector2(1.+.06*swallow,1.-.04*swallow)
	# Track the animated jaw even when the design canvas is letterboxed.
	mouth = $Table.to_local(face.jaw.global_position)
	if market:
		_word(t)
	else:
		_number(t)
	_sparkles(t,close)
	if cue_index==0 and t>=.123:
		cue_index=1
		Foley.cue("deal")
	if cue_index==1 and not market and t>=.285:
		cue_index=2
		Foley.cue("drop")
	if cue_index<3 and t>=close+.031:
		cue_index=3
		Foley.cue("collect")

func _word(t: float) -> void:
	var n := sweets.size()
	for i in n:
		var piece: Treat = sweets[i]
		var order := float(n-1-i)/maxf(1.,n-1.)
		var f := (i-(n-1)*.5)/maxf(1.,(n-1)*.5)
		var entry := clampf((t-.009*i)/.145,0.,1.)
		var at := lerpf(.505,.751,order)
		var p := clampf(1.+(t-at)/(.13+.115*order),0.,1.)
		var base := Vector2(first_x+piece.resting_x*spread,417.+51.*f*f+7.*sin(i*.95+t*17.))
		base.y -= 254.*pow(1.-entry,3.)
		var k := p*p*(3.-2.*p)
		piece.position = base.bezier_interpolate(base+Vector2(36,-128),mouth+Vector2(-126,40),mouth,k)
		var pop := 1.+2.5*pow(entry-1.,3.)+1.5*pow(entry-1.,2.)
		piece.scale = Vector2.ONE*spread*maxf(.001,pop)*(1.-.945*k)
		piece.rotation = .192*f+.032*sin(18.*t+i)+.38*sin(PI*p)-.6*(1.-entry)
		piece.modulate.a = smoothstep(0.,.46,entry)*(1.-smoothstep(.91,1.,p))
		piece.visible = t<at
		if t>=at and eaten<n-i:
			eaten=n-i
			if i%3==0: Foley.cue("feed")

func _number(t: float) -> void:
	var card := sweets[0]
	var drop := clampf((t-.019)/.266,0.,1.)
	var rebound := clampf((t-.285)/.234,0.,1.)
	var catch := clampf((t-.519)/.187,0.,1.)
	# The bottom rim depresses the soft forelock before springing off it.
	var top := plate.transform*(hero.transform*Vector2(-27,-348))
	var contact := Vector2(897.,248.)
	if t<=.285:
		card.position=Vector2(575.,-128.).lerp(top-Vector2(0,96.),drop)
		card.position.y -= 110.*sin(PI*drop)
	else:
		card.position=contact.bezier_interpolate(Vector2(801.,63.),Vector2(474.,123.),Vector2(520.,355.),rebound)
		if rebound<.31:
			card.position += (top-Vector2(0,96.)-contact)*(1.-smoothstep(0.,.31,rebound))
	if catch>0.:
		card.position=Vector2(520.,355.).bezier_interpolate(Vector2(538.,536.),mouth+Vector2(-102,11),mouth,catch)
	card.rotation=.62*(1.-drop)-.21*sin(rebound*PI)+.34*sin(catch*PI)
	card.scale=Vector2.ONE*(1.-.945*catch)
	card.visible=t<.706
	card.modulate.a=1.-smoothstep(.90,1.,catch)
	if t>=.706 and eaten==0:
		eaten=1
		Foley.cue("feed")

func _sparkles(t: float, close: float) -> void:
	for i in glints.size():
		var star := glints[i]
		var early := i<3
		var p := (t-(.218 if market else .28) if early else t-close+.015)-.016*(i%3)
		p=clampf(p/(.144 if early else .119),0.,1.)
		var center := mouth
		if early:
			center=Vector2(155.+i*366.,310.) if market else Vector2(894.,315.)
		var angle := -2.79+i*1.16 if early else -3.35+(i-3)*.63
		star.position=center+Vector2.from_angle(angle)*(49.+p*90.)
		star.rotation=.5*p
		star.scale=Vector2.ONE*(.3+.27*(i%2))*sin(PI*p)
		star.visible=p>0. and p<1.

func _leader_art()->void:
	if leader<0: return
	RenderingServer.canvas_item_add_triangle_array(challenger.get_canvas_item(),rig.triangles,rig.points,
		PackedColorArray([Color.WHITE]),rig.uv,PackedInt32Array(),PackedFloat32Array(),SHEETS[floori(leader/6.)].get_rid())

func _warning(t:float)->void:
	var entry:=smoothstep(0.,.17,t)
	var exit:=smoothstep(.87,1.,t)
	var reveal:=smoothstep(.11,.36,t)
	var flinch:=smoothstep(.31,.42,t)
	var jump:=sin(PI*clampf((t-.32)/.19,0.,1.))
	var brace:=smoothstep(.42,.56,t)*(1.-smoothstep(.56,.63,t))
	var lunge:=smoothstep(.55,.63,t)*(1.-smoothstep(.63,.82,t))
	var tremor:=sin(t*119.)*flinch
	var air:=leader in [R.BEE,R.TIDE]
	$Dusk.modulate.a=entry*(1.-exit)
	$Table.modulate.a=entry*(1.-exit)
	var lift:=52.+22.*sin(t*19.) if air else absf(sin(t*23.))*11.
	challenger.position=Vector2(-286.+746.*reveal-40.*brace+123.*lunge,463.-lift+30.*brace-32.*lunge)
	challenger.scale=Vector2(-1.,1.)*(1.31 if leader==R.TIDE else 1.12)
	challenger.rotation=.04*sin(18.*t)-.1*brace+.14*lunge
	footprint.position=Vector2(challenger.position.x,660.)
	footprint.modulate.a=.84-lift*.005
	if leader==R.TIDE: rig.set_cell([0,1,2,3,4,3,2,1][int(t*16.)%8])
	rig.pose(t*21.,1.-.66*reveal,brace,lunge,0.,0.,float(air))
	challenger.queue_redraw()
	plate.position=Vector2(1090.+107.*flinch,537.+350.*(1.-entry)+380.*exit)
	plate.rotation=0.
	hero.position=Vector2(28.*lunge+6.*tremor,45.-93.*jump-23.*lunge)
	hero.rotation=.16*flinch+.025*tremor+.07*lunge
	var squash:=.16*exp(-pow((t-.51)*36.,2.))-.12*jump
	hero.scale=Vector2(1.+squash,1.-squash)*.90
	shade.scale=Vector2(.86-jump*.26,.22)
	face.layers.scale=Vector2.ONE
	face.expression(.83*flinch,exp(-pow((t-.505)*61.,2.)),t)
	for eye in face.eyes:
		eye.position+=Vector2(-11.,-5.)*reveal
		eye.scale*=1.+flinch*.2
	if t>.305:
		face.jaw.texture=preload("res://art/queen/gasp.svg")
		face.jaw.scale=Vector2.ONE*(.48+.09*tremor)
		face.jaw.position+=Vector2(-13.,-8.)
	alert.position=plate.position+Vector2(-154.,-372.-66.*jump)
	alert.rotation=-.2+.06*tremor
	alert.modulate.a=flinch*(1.-smoothstep(.68,.83,t))
	var card:=sweets[0]
	card.show()
	card.modulate=Color.WHITE
	card.scale=Vector2.ONE*.74
	card.position=Vector2(800,134.-200.*(1.-entry))
	card.rotation=.04*sin(t*9.)
	if cue_index==0 and t>.16:
		cue_index=1
		Foley.cue("alarm")
	if cue_index==1 and t>.33:
		cue_index=2
		Foley.cue("pup_chirp")
	if cue_index==2 and t>.56:
		cue_index=3
		Foley.cue("bot_whoosh" if air else "bot_puff")
	if cue_index==3 and t>.72:
		cue_index=4
		Foley.cue("pup_sigh")
