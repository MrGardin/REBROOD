extends Node2D
# Joint coordinates match the 1,330 px queen rig. No changes to collision shapes.
const KEYS=["head","face","neck","back","body","tail","trail","pet","egg"]
const NAMES=["Голова","Лицо","Шея","Спина","Тело","Хвост","След","Спутник","Яйцо"]
const LABELS=[
["Помпон","Звезда","Чародейка","Подсолнух"],
["Суперзвезда","Профессор","Корсар","Барон"],
["Тёплый шарф","Утиный бант","Жемчуг"],
["Кусачка","Ключ","Крылья","Раковина","Ранец"],
["Разряд","Нектар","Мята","Персик","Стекло"],
["Малыш","Плавник","Листья"],
["Пузыри","Пыльца","Разряды","Лепестки","Искры"],
["Тюлень","Пчёлка","Звёздочка"],
["Утиное","Кристалл","Нектар","В крапинку"]]
const PICS=[[ -2,36,37,38],[39,40,41,42],[43,44,45],[46,47,48,49,50],[29,34,64,51,30],[51,52,53],[30,38,29,70,56],[54,55,56],[57,58,59,21]]
const TINT=["ffffff","cdf4ff","c790ff","83ffd5","ffcb90","d1f7ffab"]
const CHILD=["По наследству","Без украшений","Помпон","Очки","Шарф","Росток","Утёнок","Антенна","Крылья","Хвост","Корона"]
const MINI=[-1,-1,-2,39,43,53,71,74,48,51,36]
const Seal=preload("res://art/menu/SealFrames.gd")
static var poses:={}
static func seal_pose(n:int)->Texture2D:
	if not poses.has(n):
		var tex:=AtlasTexture.new()
		tex.atlas=Seal.SHEET
		tex.region=Seal.FRAMES[n]
		tex.filter_clip=true
		poses[n]=tex
	return poses[n]
var look:Dictionary
var host
var g:Genes
var pins:={}
var quiet:=false
var last_head:=0
var idle:=0.
var drive:=0.
var key_turn:=0.
var solo:=false
var open_time:=0.
var glaze:=ShaderMaterial.new()
var hatchling
var facing:=1.
var lag:=0.
var tail_gaze:=1.
var phase:=0.
static func random_look()->Dictionary:
	var rng:=RandomNumberGenerator.new()
	rng.randomize()
	var d:={}
	for i in KEYS.size():
		d[KEYS[i]]=rng.randi_range(1,LABELS[i].size()) if i in [0,4,6,8] or rng.randf()<.57 else 0
	if d.get("back") in [1,3] and d.head in [3,4]: d.head=2
	if d.get("face")==4 and d.get("neck")==1: d.face=0
	d.kid=rng.randi_range(2,10)
	return d
static func child(d:Dictionary)->int:
	if d.get("kid",0): return d.kid
	if d.get("head")==1: return 2
	if d.get("neck")==2: return 6
	if d.get("face")==1: return 3
	if d.get("neck")==1: return 4
	if d.get("back",0) in [1,2,3]: return [0,5,7,8][d.back]
	if d.get("tail")==1: return 9
	if d.get("head",0)>1: return 10
	return 1
static func shell(d:Dictionary)->Texture2D:
	var i:int=d.get("egg",0)
	if i==0 and d.get("neck")==2: i=1
	if i==0 and d.get("body")==2: i=3
	if i==0 and d.get("pet")==1: i=1
	return RoyalArt.get_pic(PICS[8][i-1]) if i else preload("res://art/units/zergs/egg.png")
static func badge(i:int,n:int)->Texture2D:
	if i==7 and n==1: return seal_pose(0)
	if n==0: return preload("res://art/queen/crown.svg") if i==0 else preload("res://art/shop/glint.svg")
	var pic:int=MINI[n] if i==9 else PICS[i][n-1]
	return preload("res://art/winter/hat.png") if pic==-2 else RoyalArt.get_pic(pic)

func pin(key:String,parent:Node,id:int,at:Vector2,w:float,behind:=false)->Sprite2D:
	var s:=RoyalArt.piece(parent,id,at,w)
	s.show_behind_parent=behind
	s.set_meta("base",s.scale.x)
	s.set_meta("origin",at)
	pins[key]=s
	return s
func fit(d:Dictionary,model:Genes)->void:
	for item in pins.values():
		item.free()
	pins.clear()
	look=d.duplicate()
	g=model
	quiet=look.get("quiet",false)
	open_time=0.
	hatchling=null
	glaze.shader=preload("res://family/Glaze.gdshader")
	glaze.set_shader_parameter("recipe",int(d.get("body",0)))
	glaze.set_shader_parameter("frost",1. if g.has("glass") else 0.)
	host.material=glaze if d.get("body",0) or g.has("glass") or g.stage(0)==3 or g.stage(3)==3 else null
	host.self_modulate=Color(TINT[d.get("body",0)])
	host.streamer.modulate=Color.WHITE
	if g.curses>=2: host.self_modulate*=Color("eb9dcc" if g.curses<4 else "dc6389ed")
	elif g.link(2): host.self_modulate*=Color("f1879c")
	elif g.has("glass"): host.self_modulate*=Color("bdfaffb0")
	var hat:int=d.get("head",0)
	if hat==1: host.winter()
	elif hat>1:
		host.winter_hat.hide()
		host.hat.hide()
		pin("hat",host.headdress,PICS[0][hat-1],Vector2(-10,-202 if hat==2 else -258),485 if hat==2 else 536)
	if d.get("face",0):
		var f:int=d.face
		var a:=pin("face",host.face,PICS[1][f-1],Vector2(22 if f==3 else -22,22 if f==4 else -38),[0,394,383,317,210][f])
		if f<3:
			a.modulate.a=.72
			pin("shine",host.face,-1,Vector2(-87,-75),61)
	if d.get("face")==1:
		for j in 2: pin("joy"+str(j),host.face,32,Vector2(-122+j*200,-39),105)
	if d.get("neck",0):
		var n:int=d.neck
		if n==1:
			host.streamer.show()
			host.streamer.texture=preload("res://family/wool.svg")
			var second:=pin("second",host.neck,-1,Vector2(179,44),397)
			second.texture=host.streamer.texture
			second.offset=Vector2(237,-62)
			second.scale=Vector2(.68,.72)
			pin("ribbon",host.neck,43,Vector2(38,46),492).scale.y*=.75
		else: pin("neck",host.neck,PICS[2][n-1],Vector2(1,56),257 if n==2 else 419)
	var b:int=d.get("back",0)
	if b==3:
		for i in 2:
			var wing:=pin("wing"+str(i),host,48,Vector2(806+46*i,665+62*i),564-i*30,i==0)
			wing.offset=wing.texture.get_size()*Vector2(.41,-.43)
			wing.modulate=Color("91deffdc" if i==0 else "ffffffcc")
	elif b:
		pin("back",host,PICS[3][b-1],Vector2(891,462 if b<=2 else 645),417 if b!=4 else 537)
	if b==1: pin("fly",host,8,Vector2(871,301),90)
	if d.get("tail",0): pin("tip",host,PICS[5][d.tail-1],Vector2(1193,854),276)
	if d.get("tail")==1:
		hatchling=load("res://mutations/Hatchling.gd").new()
		hatchling.manual=true
		hatchling.preview=true
		hatchling.dress(0)
		hatchling.phase=.17
		pins.tip.self_modulate.a=0.
		pins.tip.add_child(hatchling)
		hatchling.scale=Vector2.ONE*.46
	if d.get("pet",0): pin("pet",host,PICS[7][d.pet-1],Vector2(1540 if d.get("tail",0) else 1390,961),414 if d.pet==1 else 280)
	if d.get("body") in [1,2,5]:
		for i in 3:
			pin("fill"+str(i),host,29 if d.body==1 else (30 if d.body==5 else 65),Vector2(610+i*151,805+i%2*87),94).modulate=Color("86ecff90" if d.body!=2 else "ec8aff85")
	if g.stage(2)==3:
		for i in 2: pin("fold"+str(i),host,51,Vector2(637+i*184,1001),168).modulate.a=.53
	if g.stage(0)>=2: pin("ruby",host,63,Vector2(703,634),226)
	for i in g.stage(1):
		var egg:=pin("egg"+str(i),host,57,Vector2(768+92*i,(594.-38*i if g.stage(1)==3 else 826.-44*i)),100)
		egg.modulate.a=.59
	if g.stage(3)>=2 or g.link(9): pin("heart",host,32,Vector2(428,850),156)
	if g.has("rage") or g.has("hunger") or g.curses>=4: pin("fang",host.face,61,Vector2(-25,53),166)
	if g.curses>=3: pin("horns",host.head,60,Vector2(-13,-247),655)
	if g.curses>=4: pin("bat",host,62,Vector2(1035,476),522,true)
	if g.has("heavy"): pin("rock",host,23,Vector2(952,773),259)
	if g.has("factory"): pin("gear",host,22,Vector2(994,773),226)
	if g.has("glass"): pin("glass",host,58,Vector2(761,823),283).modulate.a=.53
	if g.has("hunger") or g.curses>=3:
		for i in 3: pin("drop"+str(i),host,65,Vector2(546+i*176,907),87).modulate=Color("7d3a6ba4")
	if g.link(17) or g.link(10) or g.link(5):
		pin("shield",host,67,Vector2(613,664),1140).modulate.a=.24
	if d.get("trail",0) and not solo:
		for j in 4: pin("dust"+str(j),host,PICS[6][d.trail-1],Vector2(1084,963),95,true)
func pose(t:float,stride:float,pace:float,mood:StringName,back:Vector2,tail:Vector2)->void:
	if not g: return
	var dt:=clampf(t-phase,0.,.1)
	phase=t
	open_time+=dt
	idle=idle+dt if pace<.1 else 0.
	drive=lerpf(drive,pace,minf(1.,dt*7.))
	key_turn+=dt*(pace*5.-.56)
	var beat:=sin(t*4.)
	var pain:=1. if mood==&"ouch" else g.struck
	if host.material:
		glaze.set_shader_parameter("seconds",t)
		glaze.set_shader_parameter("impulse",maxf(g.attack if g.stage(0)==3 else 0.,g.restore if g.stage(3)==3 else 0.))
	if signf(host.scale.x)!=facing:
		lag=1.
		facing=signf(host.scale.x)
	lag=move_toward(lag,0.,dt*3.2)
	for eye in host.eyes:
		eye.modulate=Color("ff667f") if g.stage(0) or g.curses>=2 or g.has("rage") else Color.WHITE
		if g.curses>=2: eye.scale.x*=.78
	if g.has("rage"):
		for brow in host.brows: brow.show()
	if g.has("glutton"): host.face.get_child(0).scale=Vector2(1.25,1.51)
	else: host.face.get_child(0).scale=Vector2.ONE
	if pins.has("face"):
		pins.face.position.y=(22 if look.face==4 else -38)+42*pain
		if look.face==1 and pins.has("joy0"):
			for j in 2: pins["joy"+str(j)].visible=g.celebrate>0.
	if pins.has("shine"):
		var v:=fmod(t,3.45)
		pins.shine.position.x=-185+v*711.
		pins.shine.visible=v<.49 and not quiet
	if pins.has("second"):
		host.streamer.scale.x*=1.-1.38*lag
		pins.second.scale.x=.68*(1.-1.32*lag*lag)
		pins.second.rotation=.33-.21*drive+.12*sin(stride-1.78)
		host.streamer.rotation+=.18*(1.-drive)
	if pins.has("back"):
		var a:Sprite2D=pins.back
		a.position=a.get_meta("origin")+back
		a.rotation=key_turn if look.back==2 else beat*.106
		if look.back==1:
			var wing:Sprite2D=pins.fly
			var step:=fmod(t,6.)
			wing.visible=step<2.2 and not quiet
			wing.position=a.position+Vector2((step-1.1)*260.,-177.+75.*cos((step-1.1)*4.))
			wing.scale.x=float(wing.get_meta("base"))*(.65+.32*sin(t*28.))
			var snap:=maxf(maxf(pain,1.-smoothstep(0.,.22,absf(step-1.1))),pow(maxf(0.,sin(t*3.9)),14.))
			a.scale=Vector2(1.+snap*.14,1.-snap*.33)*(1.+.21*g.boss_bloom)*float(a.get_meta("base"))*smoothstep(0.,.32,open_time)
	if pins.has("wing0"):
		for i in 2:
			var s:Sprite2D=pins["wing"+str(i)]
			s.position=s.get_meta("origin")+back
			s.rotation=.54-.74*drive+sin(stride*2.3+t*6.+i*.69)*(.1+.48*drive)-.22*(1-i)
			s.scale.y=float(s.get_meta("base"))*(.6+drive*.4)
	if look.get("back")==2 and fmod(t,3.)<.26: host.eyes[1].modulate=Color("ff3b52")
	if pins.has("tip"):
		pins.tip.position=Vector2(1160.+100*drive,851)+tail+Vector2(26*cos(t*3.),29*sin(t*4.))
		pins.tip.rotation=.18*beat-.4*drive
		if hatchling:
			tail_gaze=move_toward(tail_gaze,-1. if fmod(t,6.)>4.4 else 1.,dt*10.)
			hatchling.scale.x=.46*tail_gaze
			if pain>.5: hatchling.react(0)
			hatchling.animate(dt)
		pins.tip.scale.y=float(pins.tip.get_meta("base"))*(.98+.2*pain)
	if pins.has("pet"):
		var s:Sprite2D=pins.pet
		var seal:bool=look.pet==1
		var sleep:bool=seal and (RunSession.shop_pending and idle>2. or idle>4.)
		var ride:bool=seal and drive>.5 and not look.get("back",0) and fmod(t,10.)<3.
		var hop:=absf(sin(t*(6.8 if seal else 3.5)))
		if seal:
			var state:int=Seal.REST
			if pain>.18: state=Seal.DIZZY
			elif g.celebrate>0: state=Seal.BEG
			elif sleep: state=Seal.FLOP
			elif not ride and drive>.1: state=Seal.LEAP if hop>.45 else Seal.REST
			s.texture=seal_pose(state)
			s.set_meta("base",416./s.texture.get_width())
		var aim:=Vector2((1540 if look.get("tail",0) else 1390)-50*drive+28*beat,(994. if sleep else (934.-hop*(83.+137.*drive) if seal else 588.+beat*93.))-128*pain)
		if ride: aim=Vector2(882,410)+back
		if lag>.95 and solo: s.position.x=1330.-s.position.x
		s.show_behind_parent=solo and lag>.17
		s.position=s.position.lerp(aim,minf(1.,dt*8.))
		s.rotation=beat*.094+pain*.48
		s.scale=Vector2(1.+.09*hop,.9+.035*beat if sleep else 1.+pain*.24-.11*hop)*float(s.get_meta("base"))
	for i in 3:
		for prefix in ["fill","drop","egg"]:
			var k:String=prefix+str(i)
			if not pins.has(k): continue
			var part:Sprite2D=pins[k]
			part.position=part.get_meta("origin")+Vector2(15*sin(t*2.+i),29*sin(t*3.+i))+back*.55
			if prefix=="fill" and look.body==1: part.modulate.a=.12+.65*pow(absf(sin(t*4.+i)),9.)
	if pins.has("heart"): pins.heart.scale=Vector2.ONE*float(pins.heart.get_meta("base"))*(1.+.18*sin(t*7.))
	if pins.has("ruby"): pins.ruby.scale=Vector2.ONE*float(pins.ruby.get_meta("base"))*(1.+(.085*beat+g.attack*.23 if g.stage(0)==3 else 0.))
	if pins.has("gear"): pins.gear.rotation=-t*1.7
	if pins.has("shield"): pins.shield.modulate.a=.21 if g.link(17) else (.35 if g.shield or g.invulnerable>0 else 0.)
	if pins.has("dust0"):
		for i in 4:
			var a:Sprite2D=pins["dust"+str(i)]
			var u:=fmod(t*.78+i*.25,1.)
			a.position=Vector2(1084+428*u,942-254*u*u+47*sin(i+t*3.))
			a.rotation=u*2
			a.modulate.a=0. if quiet else sin(u*PI)*.85
