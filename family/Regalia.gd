extends Node2D
# Joint coordinates match the 1,330 px queen rig. No changes to collision shapes.
const KEYS=["head","face","neck","back","body","tail","trail","pet","egg"]
const NAMES=["Голова","Лицо","Шея","Спина","Тело","Хвост","След","Спутник","Яйцо"]
const LABELS=[["Светоусики", "Гребешок", "Завитые рожки", "Приманка"], ["Клычки", "Светящиеся щёчки", "Третий глаз", "Жаберки"], ["Волны", "Огонёк", "Пластины"], ["Панцирь", "Кислотные пузыри", "Стрекоза", "Шипы", "Выводковый мешок"], ["Разряд", "Светляк", "Прибой", "Пятнышки", "Сердцевина"], ["Хвост с каплями", "Двойной плавник", "Жало"], ["Пенка", "Янтарная слизь", "Грозовой след", "Розовая волна", "Спираль"], ["Кусик", "Маячок", "Медузка"], ["Бутон", "Рогатый кокон", "Крылатая капля", "Двойня"]]
const TINT=["ffffff","cdf4ff","c790ff","83ffd5","ffcb90","d1f7ffab"]
static func label(i:int,n:int,pick:=false)->String:
	if i==9 and n<2: return LocaleManager.text("KID"+str(n))
	if not n: return LocaleManager.text("CROWN_DEFAULT" if i==0 else ("TAKE_OFF" if pick else "EMPTY_PART"))
	return LocaleManager.text("LOOK_%d_%d"%[i,n])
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
	if d.get("head",0): return [1,2,5,10,7][int(d.head)]
	if d.get("face")==3: return 3
	if d.get("neck")==1 or d.get("face")==4: return 4
	if d.get("back")==3: return 8
	if d.get("tail")==2: return 9
	if d.get("back")==5: return 6
	return 1
static func shell(d:Dictionary)->Texture2D:
	return badge(8,d.egg) if d.get("egg",0) else preload("res://art/units/zergs/egg.png")
static func badge(i:int,n:int)->Texture2D:
	if i==9 and n<=1: return preload("res://art/units/zergs/grublet.png")
	if n==0: return preload("res://art/queen/crown.svg") if i==0 else preload("res://art/morph/quest/0.png")
	return load("res://art/morph/%s_%d.png"%[KEYS[i] if i<9 else "kid",n])
static func detail(n:int)->Texture2D:
	return load("res://art/morph/rig/%d.png"%n)

func attach(key:String,parent:Node,tex:Texture2D,at:Vector2,w:float,rear:=false,flip:=false)->Sprite2D:
	var s:=Sprite2D.new()
	s.texture=tex
	s.flip_h=flip
	s.position=at
	s.scale=Vector2.ONE*w/tex.get_width()
	s.show_behind_parent=rear
	parent.add_child(s)
	s.set_meta("base",s.scale.x)
	s.set_meta("origin",at)
	pins[key]=s
	if not rear and not key.begins_with("dust") and key!="pet":
		var shadow:=Sprite2D.new()
		shadow.texture=tex
		shadow.position=Vector2(2,tex.get_height()*.038)
		shadow.flip_h=flip
		shadow.self_modulate=Color(.22,.06,.25,.33)
		shadow.show_behind_parent=true
		s.add_child(shadow)
	return s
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
	host.winter_hat.hide()
	host.hat.visible=hat==0
	host.collar.hide()
	host.streamer.hide()
	if hat:
		var w:float=[0,402,346,484,330][hat]
		attach("hat",host.headdress,badge(0,hat),Vector2(28,-128-w*.31),w)
	var f:int=d.get("face",0)
	if f==1:
		for j in 2: attach("tooth"+str(j),host.face,detail(0),Vector2(-93+j*122,56),53)
	elif f==2:
		for j in 2: attach("spot"+str(j),host.face,detail(1),Vector2(-157+j*287,28),60,false,j==0)
	elif f==3: attach("third",host.face,detail(2),Vector2(-20,-98),100)
	elif f==4:
		attach("finFar",host,detail(3),Vector2(177,532),191,true,true)
		attach("fin",host.head,detail(3),Vector2(248,6),227)
	var neck:int=d.get("neck",0)
	if neck==2:
		attach("throat",host.neck,detail(8),Vector2(-48,148),226).self_modulate.a=.75
	elif neck:
		var tex:=detail(4 if neck==1 else 5)
		attach("farCollar",host,tex,Vector2(229,730),260,true,true)
		attach("collar",host.neck,tex,Vector2(179,17),298)
	var b:int=d.get("back",0)
	if b==3:
		for i in 2:
			var wing:=attach("wing"+str(i),host,detail(6),Vector2(805+70*i,675+46*i),477-i*40,i==0)
			wing.offset=wing.texture.get_size()*Vector2(.34,-.34)
			if wing.get_child_count(): wing.get_child(0).offset=wing.offset
	else:
		if b: attach("back",host,badge(3,b),Vector2(879,626),[0,401,330,0,344,315][b])
	if d.get("tail",0):
		var tip:=attach("tip",host,badge(5,d.tail),Vector2(1158,944),245,true)
		tip.offset=tip.texture.get_size()*Vector2(.37,-.36)
	if d.get("pet",0): attach("pet",host,badge(7,d.pet),Vector2(1430,743),255)
	if d.get("body")==5: attach("core",host,preload("res://art/morph/max_health.png"),Vector2(395,899),167).modulate.a=.68
	if g.stage(2)==3:
		for i in 2: pin("fold"+str(i),host,51,Vector2(637+i*184,1001),168).modulate.a=.53
	if g.stage(0)>=2: attach("ruby",host,detail(8),Vector2(721,687),173)
	for i in g.stage(1):
		var egg:=attach("egg"+str(i),host,shell(d),Vector2(768+92*i,(594.-38*i if g.stage(1)==3 else 826.-44*i)),100)
		egg.modulate.a=.59
	if g.stage(3)>=2 or g.link(9): attach("heart",host,preload("res://art/morph/max_health.png"),Vector2(428,850),135)
	if g.has("rage") or g.has("hunger") or g.curses>=4: pin("fang",host.face,61,Vector2(-25,53),166)
	if g.curses>=3: pin("horns",host.head,60,Vector2(-13,-247),655)
	if g.curses>=4: pin("bat",host,62,Vector2(1035,476),522,true)
	if g.has("heavy"): attach("rock",host,badge(3,1),Vector2(952,773),238)
	if g.has("factory"): attach("gear",host,preload("res://art/morph/shop/factory.png"),Vector2(994,773),226)
	if g.has("glass"): attach("glass",host,preload("res://art/morph/body_5.png"),Vector2(761,823),283).modulate.a=.53
	if g.has("hunger") or g.curses>=3:
		for i in 3: pin("drop"+str(i),host,65,Vector2(546+i*176,907),87).modulate=Color("7d3a6ba4")
	if g.link(17) or g.link(10) or g.link(5):
		pin("shield",host,67,Vector2(613,664),1140).modulate.a=.24
	if d.get("trail",0) and not solo:
		for j in 4: attach("dust"+str(j),host,badge(6,d.trail),Vector2(1084,963),125,true)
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
	if pins.has("back"):
		pins.back.position=pins.back.get_meta("origin")+back
		pins.back.rotation=.04*beat
	for key in ["farCollar","finFar"]:
		if pins.has(key): pins[key].position=pins[key].get_meta("origin")+(host.head.position-Vector2(400,520))*.78
	if pins.has("wing0"):
		for i in 2:
			var s:Sprite2D=pins["wing"+str(i)]
			s.position=s.get_meta("origin")+back
			s.rotation=.1-.19*drive+sin(stride*2.3+t*6.+i*.69)*(.09+.18*drive)-.32*(1-i)
	if pins.has("tip"):
		pins.tip.position=pins.tip.get_meta("origin")+tail
		pins.tip.rotation=.096*beat-.11*drive
	if pins.has("pet"):
		var s:Sprite2D=pins.pet
		s.position=Vector2((1510 if look.get("tail",0) else 1400)-45*drive+25*beat,710.+88.*sin(t*3.5)-90*pain)
		s.rotation=beat*.095
	for i in 3:
		for prefix in ["fill","drop","egg"]:
			var k:String=prefix+str(i)
			if not pins.has(k): continue
			var part:Sprite2D=pins[k]
			part.position=part.get_meta("origin")+Vector2(15*sin(t*2.+i),29*sin(t*3.+i))+back*.55
			if prefix=="fill" and look.body==1: part.modulate.a=.12+.65*pow(absf(sin(t*4.+i)),9.)
	if pins.has("heart"): pins.heart.scale=Vector2.ONE*float(pins.heart.get_meta("base"))*(1.+.18*sin(t*7.))
	if pins.has("ruby"): pins.ruby.scale=Vector2.ONE*float(pins.ruby.get_meta("base"))*(1.+(.085*beat+g.attack*.23 if g.stage(0)==3 else 0.))
	if pins.has("gear"): pins.gear.rotation=.07*beat
	if pins.has("shield"): pins.shield.modulate.a=.21 if g.link(17) else (.35 if g.shield or g.invulnerable>0 else 0.)
	if pins.has("dust0"):
		for i in 4:
			var a:Sprite2D=pins["dust"+str(i)]
			var u:=fmod(t*.78+i*.25,1.)
			a.position=Vector2(1084+428*u,942-254*u*u+47*sin(i+t*3.))
			a.rotation=.08*beat
			a.modulate.a=0. if quiet else sin(u*PI)*.85
