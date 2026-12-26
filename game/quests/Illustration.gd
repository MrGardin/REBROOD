extends RefCounted
## Atlas coordinates are in native pixels. Store tight bounds, preserve the aspect ratio.
const NEW=preload("res://art/quests/Meadow.png")
const FX=preload("res://units/robots/parade/Ripples.gd")
const CROPS:={0:Rect2(14,69,392,287),4:Rect2(428,19,401,375),12:Rect2(874,23,347,366),26:Rect2(19,437,387,381),27:Rect2(423,484,405,291),28:Rect2(890,427,313,392),29:Rect2(849,860,383,376)}
const PAGE = preload("res://art/quests/Nursery.png")
const PupArt = preload("res://art/menu/SealFrames.gd")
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
	if i>=40:
		var job:=i-40
		# Use the exact parade cells for the horn, thief and scout.
		if job in [4,5,7]: return icon({4:20,5:19,7:21}[job])
		if not icons.has(i): icons[i]=load("res://art/morph/quest/%d.png"%job)
		return icons[i]
	if i==15: return preload("res://art/morph/quest/11.png")
	if i==16: return BABY
	if i==17: return Q
	if i==18: return EGG
	if not icons.has(i):
		if CROPS.has(i):
			icons[i]=region(NEW,CROPS[i])
			return icons[i]
		match i:
			19: icons[i]=region(T,Rect2(512,0,512,512))
			20: icons[i]=region(R,Rect2(1024,0,512,512))
			21: icons[i]=region(R,Rect2(0,0,512,512))
			22: icons[i]=region(PupArt.SHEET,PupArt.FRAMES[PupArt.REST])
			24: icons[i]=region(PupArt.SHEET,PupArt.FRAMES[PupArt.BEG])
			25: icons[i]=region(PupArt.SHEET,PupArt.FRAMES[PupArt.DIZZY])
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

static func flare(c: Node2D,p: Vector2,t: float,w: float,tile:=FX.GLINT) -> void:
	for j in 3:
		var u:=fposmod(.72*t+j/3.,1.)
		var offset:=Vector2(cos(j*2.4+.3*t)*.6,.22-u*.86)*w
		FX._stamp(c,tile,p+offset,w*.24*sin(PI*u),.65*u,sin(PI*u))

static func lane(c: CanvasItem,a: Vector2,b: Vector2,progress: float,w: float) -> void:
	var path:=b-a
	var n:=maxi(3,roundi(path.length()/(w*1.14)))
	for i in n:
		var u:=(i+.6)/n
		var pulse:=smoothstep(-.24,.06,progress-u)
		FX._stamp(c,FX.RUSH,a+u*path,w*(.74+.26*pulse),path.angle(),.46+.54*pulse)

static func pond(c: CanvasItem, p: Vector2, w: float, time: float, seal: bool, eating:=0., _fed:=0.) -> void:
	if w<150.: oval(c,p,.42*w,.58,Color("32b9b3"))
	pic(c,0,p,w,0.,Vector2(1,.85))
	if seal: swimmer(c,p,w,time,eating)

static func waterline(time: float) -> float:
	return .043*cos(time*1.33)+.034+.02*sin(time*4.3)

static func pup_position(p: Vector2,w: float,time: float) -> Vector2:
	return p+w*Vector2(sin(time*1.33)*.075+.045*cos(time*1.33),waterline(time))

static func swimmer(c: CanvasItem,p: Vector2,w: float,time: float,eating: float) -> void:
	var phase:=time*1.33
	var dive:=pow(maxf(0.,sin(time*1.83)),5.)*(1.-eating)
	var at:=pup_position(p,w,time)
	var catch_fish:=eating>.37
	var src: Rect2=PupArt.FRAMES[PupArt.CATCH_FISH if catch_fish else PupArt.PADDLE]
	# Anchor the face, not the raised tail, to keep it steady on turns.
	var pivot:=.35 if catch_fish else .335
	var width:=w*(.395+.036*eating if catch_fish else .43)
	var depth:=lerpf(.625,.89,eating) if catch_fish else .755
	var height:=width*src.size.y/src.size.x
	var flip:= -1. if cos(phase)>0. else 1.
	c.draw_set_transform(at,0.,Vector2(flip,1.))
	_water_edge(c,src,Vector2(width,height),pivot,depth*(1.-.81*dive),time)
	c.draw_set_transform(Vector2.ZERO)
	for i in 3:
		var u:=fposmod(time*1.2+i/3.,1.)
		var center:=at-Vector2(cos(phase)*u*w*.066,0)
		for j in [-1.,1.]:
			var points:=PackedVector2Array()
			for k in 12:
				var a:=.14+k*.175
				points.append(center+Vector2(j*cos(a),.2*sin(a))*(.089+.105*u)*w)
			c.draw_polyline(points,Color(.74,1.,.97,.78*(1.-u)),maxf(1.,w*.01),true)

# Use the same moving edge for the visible silhouette and its submerged part.
static func _water_edge(c: CanvasItem,src: Rect2,extent: Vector2,pivot: float,cut: float,t: float) -> void:
	var origin:=-extent*Vector2(pivot,cut)
	var sheet_size:=PupArt.SHEET.get_size()
	var line:=PackedVector2Array()
	var coords:=PackedVector2Array()
	var count:=18
	for j in count+1:
		var x:=float(j)/count
		var y:=cut+.021*sin(x*11.+t*4.3)+.017*sin(x*5.-t*3.)-.26*(x-.5)*(x-.5)
		var uv:=Vector2(x,y)
		line.append(origin+extent*uv)
		coords.append((src.position+src.size*uv)/sheet_size)
	var top:=line.duplicate()
	var uv_top:=coords.duplicate()
	top.append(origin+Vector2(extent.x,0))
	top.append(origin)
	uv_top.append((src.position+Vector2(src.size.x,0))/sheet_size)
	uv_top.append(src.position/sheet_size)
	c.draw_colored_polygon(top,Color.WHITE,uv_top,PupArt.SHEET)
	var tint:=PackedColorArray()
	tint.resize(count+1)
	tint.fill(Color(.44,1.,.94,.56))
	for j in range(count,-1,-1):
		line.append(line[j]+Vector2(0,extent.y*.086))
		coords.append(coords[j]+Vector2(0,src.size.y*.086/sheet_size.y))
		tint.append(Color(.23,.82,.89,0.))
	c.draw_polygon(line,tint,coords,PupArt.SHEET)

static func bubble(c: CanvasItem,p: Vector2,w: float,t: float) -> void:
	var u:=sin(t*3.)
	pic(c,16,p+Vector2.DOWN*u*w*.045,w*.70,.15*u)
	pic(c,26,p,w*1.14,.16*sin(t*1.6),Vector2(1.+u*.033,1.-u*.033))
	FX._stamp(c,FX.GLINT,p+Vector2(-.31,-.33)*w,w*(.15+.09*sin(t*5.)),t)

static func arc_link(c: CanvasItem,a: Vector2,b: Vector2,t: float,w: float) -> void:
	var d:=a.distance_to(b)
	if d<3.: return
	var n:=clampi(ceili(d/7.),6,100)
	var side:=a.direction_to(b).orthogonal()
	var clock:=floorf(t*21.)
	var points:=PackedVector2Array()
	var energy:=w*.42

	for j in n+1:
		var u:=j/float(n)
		var noise:=sin(j*53.3+clock*17.)*.76+sin(j*.68+clock*2.2)
		var shift: float=(noise*3.8+sin(11.*u-14.*t)*5.)*sin(PI*u)*energy
		var at:=a.lerp(b,u)+side*shift
		points.append(at)
		if j%8==3 and j<n-4:
			var ray:=side*signf(noise)*energy
			var end:=at+ray*13.+(b-a)*.031
			c.draw_polyline([at,at+ray*7.,end-ray*5.,end],Color("9effffcd"),1.25,true)

	for pair in [[8.,"5654ff28"],[4.,"18edf955"],[1.9,"54eeff"],[.84,"fffef1"]]:
		c.draw_polyline(points,Color(pair[1]),maxf(.65,energy*pair[0]),true)

	for i in 3:
		var u:=fposmod(t*1.73+i/3.,1.)
		var peak:=points[floori(u*n)]
		var arm:=Vector2(0,energy*(3.+sin(t*12.+i)))
		c.draw_polyline([peak-arm,peak+arm],Color("fffeef"),1.35,true)
		c.draw_polyline([peak-arm.orthogonal(),peak+arm.orthogonal()],Color("fffeef"),1.35,true)

static func stars(c: CanvasItem,p: Vector2,t: float,r: float) -> void:
	for j in 3:
		var a:=t*5+j*TAU/3.
		FX._stamp(c,FX.GLINT,p+Vector2(cos(a),sin(a)*.28)*r,r*.92,a)
