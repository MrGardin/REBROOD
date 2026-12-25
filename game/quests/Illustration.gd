extends RefCounted
## Atlas coordinates are in native pixels. Store tight bounds, preserve the aspect ratio.
const PAGE = preload("res://art/quests/Nursery.png")
const PUP = preload("res://art/menu/pup.svg")
const R = preload("res://art/units/parade/scouts.png")
const T = preload("res://art/units/parade/leaders.png")
const Q = preload("res://art/queen/portrait.png")
const BABY = preload("res://art/units/zergs/grublet.png")
const EGG = preload("res://art/units/zergs/egg.png")
const BOX := [
	Rect2(9,53,301,235),Rect2(340,33,266,257),Rect2(633,23,306,274),Rect2(955,34,281,268),
	Rect2(26,329,265,276),Rect2(337,377,269,177),Rect2(654,347,266,254),Rect2(1002,344,195,254),
	Rect2(25,693,265,204),Rect2(343,663,254,237),Rect2(656,645,249,268),Rect2(956,627,283,293),
	Rect2(9,944,290,282),Rect2(324,934,293,298),Rect2(633,941,276,292),Rect2(939,948,314,277)]
static var icons := {}

static func region(sheet: Texture2D, box: Rect2) -> AtlasTexture:
	var a := AtlasTexture.new()
	a.atlas=sheet
	a.region=box
	a.filter_clip=true
	return a

static func icon(i: int) -> Texture2D:
	if i==16: return BABY
	if i==17: return Q
	if i==18: return EGG
	if not icons.has(i):
		match i:
			19: icons[i]=region(T,Rect2(512,0,512,512))
			20: icons[i]=region(R,Rect2(1024,0,512,512))
			21: icons[i]=region(R,Rect2(0,0,512,512))
			22,24,25:
				var b: Rect2={22:Rect2(20,258,260,252),24:Rect2(286,258,251,252),25:Rect2(540,258,250,252)}[i]
				var k:=PUP.get_width()/1344.
				icons[i]=region(PUP,Rect2(b.position*k,b.size*k))
			23: icons[i]=preload("res://art/shop/elements/nectar.png")
			_: icons[i]=region(PAGE,BOX[i])
	return icons[i]

static func sprite(c: CanvasItem, tex: Texture2D, p: Vector2, w: float, angle:=0., scale:=Vector2.ONE, color:=Color.WHITE) -> void:
	if w<.1: return
	var size:=tex.get_size()
	size*=w/maxf(size.x,size.y)
	c.draw_set_transform(p,angle,scale)
	c.draw_texture_rect(tex,Rect2(-size*.5,size),false,color)
	c.draw_set_transform(Vector2.ZERO)

static func pic(c: CanvasItem, i: int, p: Vector2, w: float, angle:=0., scale:=Vector2.ONE, color:=Color.WHITE) -> void:
	sprite(c,icon(i),p,w,angle,scale,color)

static func oval(c: CanvasItem, p: Vector2, r: float, ratio: float, tint: Color, thick: float=-1.) -> void:
	c.draw_set_transform(p,0,Vector2(1,ratio))
	c.draw_circle(Vector2.ZERO,r,tint,thick<0,thick,true)
	c.draw_set_transform(Vector2.ZERO)

static func pond(c: CanvasItem, p: Vector2, w: float, time: float, seal: bool, eating:=0., fed:=0.) -> void:
	pic(c,0,p,w)
	var at:=p+Vector2(sin(time*1.7)*.09,cos(time*2.4)*.028)*w
	for i in 2:
		var u:=fposmod(time*.68+i*.5,1.)
		oval(c,at,w*(.055+.157*u),.44,Color(.83,1,.87,.72*(1-u)),maxf(1.,w*.012))
	if seal:
		if fed>=1. and eating<.3:
			# The reclining silhouette and its neighbour overlap only at the flippers.
			var k:=PUP.get_width()/1344.
			var size:=w*.51/294.
			c.draw_set_transform(at-Vector2.DOWN*39.*size,.05*sin(time*3.),Vector2.ONE*size)
			for src in [Rect2(800,258,250,190),Rect2(780,448,293,62)]:
				c.draw_texture_rect_region(PUP,Rect2(src.position-Vector2(926,383),src.size),Rect2(src.position*k,src.size*k))
			c.draw_set_transform(Vector2.ZERO)
		else:
			pic(c,24 if eating>0 else 22,at-Vector2.DOWN*w*(.07+.14*eating),w*(.415+.08*eating+.08*fed),sin(time*2)*.09,Vector2(1.+.1*eating,1.-.1*eating))
		c.draw_arc(at+Vector2.DOWN*w*.045,w*.165,.52,2.62,20,Color("a1ffdc"),w*.014,true)

static func bubble(c: CanvasItem,p: Vector2,w: float,t: float) -> void:
	var r:=w*.49
	oval(c,p,r,1.,Color("5595cca5"))
	pic(c,16,p+Vector2.DOWN*sin(t*3)*w*.045,w*.73,.13*sin(t*3))
	c.draw_circle(p,r,Color("43245a"),false,w*.057,true)
	c.draw_circle(p,r,Color("94faff"),false,w*.036,true)
	c.draw_arc(p,r*.84,3.55,4.34,18,Color("ffffff"),w*.057,true)
	c.draw_circle(p+Vector2(.12,-.36)*w,w*.039,Color.WHITE,true,-1,true)
	c.draw_arc(p,r*.87,.55,1.7,16,Color("fface1"),w*.05,true)

static func arc_link(c: CanvasItem,a: Vector2,b: Vector2,t: float,w: float) -> void:
	if a.distance_squared_to(b)<9: return
	var n:=clampi(ceili(a.distance_to(b)/15.),5,45)
	var pts:=PackedVector2Array()
	for j in n+1:
		var phase:=floorf(t*16.)*.77+j*24.15
		var h:=sin(phase)*cos(phase*.65)*w*2.8 if j>0 and j<n else 0.
		pts.append(a.lerp(b,j/float(n))+a.direction_to(b).orthogonal()*h)
	for pair in [[3.9,"56388baa"],[2.1,"41d9ff"],[.65,"fffee1"]]:
		c.draw_polyline(pts,Color(pair[1]),w*pair[0],true)

static func stars(c: CanvasItem,p: Vector2,t: float,r: float) -> void:
	for j in 3:
		var a:=t*5+j*TAU/3.
		var at:=p+Vector2(cos(a),sin(a)*.28)*r
		var pts:=PackedVector2Array()
		for k in 10:
			pts.append(at+Vector2.from_angle(k*PI/5.+a)*r*(.4 if k%2==0 else .19))
		c.draw_colored_polygon(pts,Color("ffe67a"))
		pts.append(pts[0])
		c.draw_polyline(pts,Color("7c3a38"),1.4,true)
