extends Node2D
const Fashion=preload("res://family/Regalia.gd")
var host
var extra:={}
var clasp:Sprite2D
var crest:Sprite2D
var guard:Sprite2D
var tier:=0
var speed_mark:Sprite2D
var aura:Sprite2D
var inherited:=0
var beat:=0.
var giant:=false
var large:=false
const DETAILS=[
[48,90,-118,222],[64,-54,24,83],[73,135,-94,109],[63,112,-79,138],[33,84,62,139],
[36,43,-82,124],[16,87,25,163],[14,6,-114,114],[29,-72,-116,78],[75,123,88,105],
[62,167,0,160],[64,74,106,84],[34,142,59,96]]
func organ(tex:Texture2D,at:Vector2,w:float,rear:=false,flip:=false)->Sprite2D:
	var s:=Sprite2D.new()
	s.texture=tex
	s.position=at
	s.flip_h=flip
	s.scale=Vector2.ONE*w/tex.get_width()
	if rear: s.z_index=-1
	add_child(s)
	return s
func fit(d:Dictionary,g:Genes)->void:
	for s in get_children(): s.free()
	extra.clear()
	clasp=null
	crest=null
	guard=null
	speed_mark=null
	aura=null
	inherited=Fashion.child(d)
	host.cap.hide()
	host.body.self_modulate=Color(Fashion.TINT[d.get("body",0)]).lerp(Color.WHITE,.36)
	if host.mask<0: return
	var mid:Vector2=(host.eyes[0].position+host.eyes[1].position)*.5
	var width:=clampf(absf(host.eyes[1].position.x-host.eyes[0].position.x)*1.96,90,229)
	var k:float=host.anchor.k
	var top:Vector2=host.cap.position
	var skull:=minf(width*1.28,float(host.anchor.cap[2])*k)
	var flank:Vector2=host.body.position+Vector2(116,-13)*k
	match inherited:
		2,7,10:
			var n:=1 if inherited==2 else (4 if inherited==7 else 3)
			var w:=skull*(.85 if inherited==7 else 1.)
			clasp=organ(Fashion.badge(0,n),Vector2(top.x,minf(top.y,mid.y-width*.33)-w*.28),w)
		3: clasp=organ(Fashion.detail(2),mid-Vector2(0,width*.33),width*.32)
		4:
			organ(Fashion.detail(3),mid-Vector2(width*.62,-width*.13),width*.63,true,true)
			clasp=organ(Fashion.detail(3),mid+Vector2(width*.61,width*.13),width*.68)
		5: clasp=organ(Fashion.badge(3,4),flank+Vector2(-2,-94)*k,208*k,true)
		6: clasp=organ(Fashion.detail(7),flank+Vector2(0,82)*k,162*k)
		8:
			if host.mask&1:
				clasp=organ(Fashion.detail(6),flank+Vector2(34,-44)*k,142*k,true)
			else: clasp=organ(Fashion.detail(6),flank+Vector2(19,-95)*k,240*k,true)
		9: clasp=organ(Fashion.badge(5,2),flank+Vector2(76,45)*k,174*k,true)
	for i in g.evolved:
		var row:Array=DETAILS[i]
		var s:=RoyalArt.piece(self,row[0],mid+Vector2(row[1],row[2]),row[3])
		if i in [4,6]: s.modulate.a=.65
		if i==0: s.modulate=Color("ffe7a2")
		if i==2: RoyalArt.piece(self,73,mid+Vector2(78,-103),86)
		if i==8: RoyalArt.piece(self,29,mid+Vector2(8,-131),77)
		if i==10: RoyalArt.piece(self,61,host.jaw.position-Vector2(0,13),66)
		extra[i]=s
	if g.link(4): speed_mark=RoyalArt.piece(self,69,Vector2(95,6),161)
	if g.link(2) and not extra.has(10): RoyalArt.piece(self,62,Vector2(126,-51),131)
	if d.get("body")==1: aura=RoyalArt.piece(self,29,Vector2(100,55),67)
	if giant: grow(tier)
	if large: protect()
func protect()->void:
	large=true
	if not guard: guard=RoyalArt.piece(self,67,Vector2(-118,71),201)
func grow(n:int)->void:
	giant=true
	tier=n
	scale=Vector2.ONE
	host.scale.y=1.25+minf(1.45,n*.12)
	if is_instance_valid(crest): crest.free()
	crest=RoyalArt.piece(self,27 if n<3 else (60 if n<7 else 13),Vector2(71,-145),115+mini(12,n)*8)
func move(t:float,stride:float)->void:
	if clasp: clasp.rotation=(.14 if inherited==8 else .038)*sin(stride+.2)
	if speed_mark: speed_mark.modulate.a=.52+.44*sin(t*11.)
	if aura: aura.modulate.a=pow(absf(cos(t*5.)),6.)
	for i in extra:
		var a:Sprite2D=extra[i]
		if i==6: a.rotation=t*2.
		elif i in [0,10]: a.rotation=sin(t*23.)*.41
		else: a.rotation=sin(t*5.+i)*.16
		if i in [1,4,7,8,12]: a.modulate.a=.68+.31*cos(t*9.+i)
