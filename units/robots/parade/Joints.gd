extends RefCounted
## Each joint is specified in local cell pixels, before mirroring.
## [hinge x/y, tip x/y, soft skin radius]. Short joints can translate as well
## as rotate. The hinge falls off into the parent plate rather than sliding.
const R = preload("Roster.gd")
const MAP = [
	# Scout – aerial, two alternating feet
	[[282,120,373,103,74],[181,390,145,430,53],[310,420,300,456,54]],
	# Fish – tail fork, dorsal and side fins
	[[335,290,423,279,94],[204,210,312,151,65],[218,335,339,386,56]],
	# Horn, left toes, near boot, trailing boot
	[[145,259,135,151,78],[133,395,119,434,55],[264,389,237,438,59],[354,373,382,415,47]],
	# Hopper – separate hinges and tips on each ear and two feet
	[[200,194,316,66,75],[244,213,438,164,75],[195,374,210,409,51],[312,328,315,372,47]],
	# Shell – feet, head, far and near rim
	[[104,343,81,384,69],[327,347,314,395,79],[190,313,174,346,85],[183,254,58,285,90],[283,240,416,274,96]],
	# Bell – three feelers and the edges of the hood
	[[160,316,117,389,48],[220,319,204,415,45],[285,309,324,398,48],[150,253,69,288,74],[330,241,393,277,67]],
	# Medic – leading edges and short feather fans
	[[156,233,120,132,67],[309,259,448,133,79],[306,289,430,262,56],[153,267,83,240,40]],
	# Glider – both swept tips
	[[136,311,45,221,72],[335,305,462,163,77]],
	# Pair – bodies, two feet on each half
	[[223,320,99,305,164],[229,310,345,311,154],[103,383,99,414,41],[183,387,165,425,42],[312,388,300,419,48],[374,366,393,403,44]],
	# Collector – two heavy pincers, back feet
	[[154,299,98,374,73],[325,305,244,391,94],[149,343,142,386,41],[365,329,378,369,60]],
	# Jammer – each spiral has its own pivot
	[[205,142,139,74,75],[236,127,305,58,78],[188,384,167,415,40],[253,382,244,418,43]],
	# Mortar – spiral casing, head, crawling feet
	[[307,300,289,181,206],[184,309,93,273,99],[136,377,126,406,51],[270,374,275,407,54]],
	# Commander – two vanes and three boots
	[[223,211,392,101,78],[282,258,440,207,66],[198,331,166,392,42],[253,336,256,425,45],[304,321,347,383,45]],
	# Thief – left and right claws, feet
	[[130,292,59,371,80],[319,288,234,392,98],[168,332,172,371,47],[367,320,378,368,60]],
	# Nest – two leaves and feet
	[[185,356,87,254,83],[228,353,294,241,82],[159,387,150,433,55],[292,388,291,433,53]],
	# Stag – two separate horns and heavy gait
	[[136,266,118,131,76],[235,269,302,111,77],[188,361,160,403,66],[301,370,292,404,59],[392,345,421,382,50]],
	# Dragonfly – fore and aft wing pairs, abdomen
	[[192,205,176,74,75],[221,219,401,83,88],[252,242,433,227,65],[160,235,61,196,54],[249,334,363,329,66]],
	# Spider – left tripod and right tripod
	[[107,292,34,372,47],[141,322,104,402,42],[179,326,177,375,33],[277,319,297,401,43],[326,286,387,386,50],[363,267,437,356,49]],
	# Great Ray – forked tail and both fins (additional key poses in tide.png)
	[[349,283,447,293,68],[253,260,416,116,91],[129,204,131,112,75]]
]
const N := 32
const SIDE := N+1
static var library := {}
static var rest := PackedVector2Array()
static var triangles := PackedInt32Array()
static var uv_bank := {}
var weights: Array
var kind: int
var points := PackedVector2Array()
var uv := PackedVector2Array()

static func _grid() -> void:
	for y in SIDE:
		for x in SIDE:
			rest.append(Vector2(x,y)*512./N-Vector2(256,256))
			if x==N or y==N: continue
			var a:=y*SIDE+x
			triangles.append_array(PackedInt32Array([a,a+1,a+SIDE,a+SIDE,a+1,a+SIDE+1]))

static func _bind(id: int) -> Array:
	var skin: Array=[]
	for joint in MAP[id]:
		var origin:=Vector2(joint[0],joint[1])-Vector2(256,256)
		var end:=Vector2(joint[2],joint[3])-Vector2(256,256)
		var axis:=end-origin
		var vertices:=PackedInt32Array()
		var influence:=PackedFloat32Array()
		for i in rest.size():
			var p:=rest[i]
			var t: float=(p-origin).dot(axis)/axis.length_squared()
			var delta:=p-origin-axis*clampf(t,0.,1.)
			var weight:=smoothstep(-.45,.59,t)*(1.-smoothstep(.30,1.43,delta.length()/joint[4]))
			if weight<.004: continue
			vertices.append(i)
			influence.append(weight)
		skin.append([origin,vertices,influence,axis.length(),float(joint[4])])
	# Adjacent moving plates blend into one another at shared seams.
	var total:=PackedFloat32Array()
	total.resize(rest.size())
	for part in skin:
		for j in part[1].size():
			total[part[1][j]]+=part[2][j]
	for part in skin:
		for j in part[1].size():
			part[2][j]/=maxf(1.,total[part[1][j]])
	return skin

func setup(id: int) -> void:
	if rest.is_empty(): _grid()
	kind=id
	if not library.has(kind): library[kind]=_bind(kind)
	weights=library[kind]
	points=rest.duplicate()
	set_cell(0)

func set_cell(n: int) -> void:
	var k:=kind+n
	if not uv_bank.has(k):
		var origin:=Vector2(k%3,floori((k%6)/3.))*512.
		var coords:=PackedVector2Array()
		for v in rest:
			var px: Vector2=(v+Vector2(256,256)).clamp(Vector2.ONE*1.5,Vector2(510,510))
			if k==22: px.x=minf(px.x,504.)
			coords.append((origin+px)/Vector2(1536,1024))
		uv_bank[k]=coords
	uv=uv_bank[k]

func joint(index: int, angle: float, x:=0., y:=0.) -> void:
	var data: Array=weights[index]
	var pivot: Vector2=data[0]
	var ids: PackedInt32Array=data[1]
	var strength: PackedFloat32Array=data[2]
	# Limit the sweep relative to the length and width of each limb.
	var radius: float=data[4]
	var reach: float=data[3]
	var limit:=radius*(.38 if kind in [R.PULL,R.PINCH,R.DART] else .48)/(reach+radius*.68)
	var rot:=Transform2D(limit*tanh(angle/limit),Vector2.ZERO)
	rot.origin=pivot-rot*pivot+Vector2(x,y)
	for j in ids.size():
		var i:=ids[j]
		var p:=rest[i]
		points[i]+=(rot*p-p)*strength[j]

func foot(index: int, wave: float, stride: float, tuck:=0.) -> void:
	var side:=1. if index%2==0 else -1.
	joint(index,side*wave*.21*stride,side*wave*13.*stride,-maxf(0.,side*wave)*12.*stride-tuck)

# Local choreography. Beat is an actual stride cycle and strike is a one-shot
# impulse. Anticipation, recovery, defensive hold and collapse are independent.
func pose(phase: float, stride: float, load_up: float, strike: float, hold: float, fall: float, air: float) -> void:
	points=rest.duplicate()
	var l:=load_up
	var d:=fall
	var a:=strike
	var s:=sin(phase)
	var c:=cos(phase)
	var lag:=sin(phase-1.08)
	match kind:
		R.SCOUT:
			joint(0,.25*lag-.42*l+.34*a+.57*d,0.,-8.*a)
			foot(1,s,stride,12.*d)
			foot(2,s,stride,13.*d)
		R.FIN:
			joint(0,.24*s-.24*l+.19*a+.34*d,-9.*l)
			joint(1,.13*lag+.21*l-.25*a+.52*d)
			joint(2,.19*c-.32*l+.24*a+.46*d)
		R.HORN:
			joint(0,-.09*c-.27*l+.25*a+.34*d,3.*l-9.*a,12.*l)
			for i in range(1,4): foot(i,s,stride,16.*d+9.*l)
		R.HARE:
			joint(0,.17*lag+.43*l-.38*air+.25*a+.59*d)
			joint(1,.15*s+.34*l-.2*air-.22*a+.5*d)
			foot(2,s,stride,12.*l+9.*air+17.*d)
			foot(3,s,stride,9.*l-10.*air+16.*d)
		R.SHELL:
			var close:=clampf(hold+.7*l+d,0.,1.)
			foot(0,s,stride*(1.-close),20.*close)
			foot(1,s,stride*(1.-close),20.*close)
			joint(2,0.,14.*close,7.*close)
			joint(3,-.095*close+.03*c,-6.*close,10.*close)
			joint(4,.095*close+.03*s,6.*close,10.*close)
		R.BELL:
			for i in 3:
				var side: float=i-1.
				joint(i,.23*sin(phase-.83*i)+side*(.34*l-.32*a+.44*d),0.,13.*l-11.*a+16.*d)
			joint(3,.13*c+.17*l-.18*a)
			joint(4,-.13*c-.17*l+.18*a)
		R.WING:
			joint(0,-.22*c+.21*l-.24*a-.48*d)
			joint(1,.25*c+.31*l-.34*a+.48*d)
			joint(2,.2*lag+.22*l-.21*a+.39*d)
			joint(3,-.16*lag+.28*a-.31*d)
		R.RAY:
			joint(0,.24*s+.2*l-.3*a-.41*d)
			joint(1,.23*lag-.36*l+.18*a+.42*d)
		R.PAIR:
			joint(0,-.065*s+.13*l,-5.*s+8.*l-10.*a-26.*d,-9.*c-7.*a)
			joint(1,.085*s-.13*l,5.*s-7.*l+14.*a+26.*d,9.*c)
			for i in range(2,6): foot(i,s if i<4 else lag,stride,12.*d)
		R.PULL,R.PINCH:
			var pinch:=.14*s-.29*l+.35*a+.21*hold-.25*d
			joint(0,-pinch,-5.*l-6.*a,-10.*hold)
			joint(1,pinch,7.*l-6.*a,-13.*hold)
			foot(2,c,stride,14.*d)
			foot(3,c,stride,12.*d)
		R.HUSH:
			joint(0,.25*c+.34*l-.29*a-.49*d)
			joint(1,-.25*lag-.34*l+.29*a+.49*d)
			foot(2,c,.53,14.*d)
			foot(3,c,.53,14.*d)
		R.CURL:
			joint(0,.105*lag+.27*l-.23*a+.36*d,5.*s,6.*l)
			joint(1,.08*s+.27*l-.19*a,11.*l-13.*a,14.*d-9.*l)
			foot(2,c,stride,12.*d)
			foot(3,c,stride,14.*d)
		R.DART:
			joint(0,.11*lag-.23*l+.25*a+.34*d)
			joint(1,-.13*s+.19*l-.24*a+.26*d)
			for i in 3: joint(i+2,.2*sin(phase+.84*i),0.,9.*l-10.*a+12.*d)
		R.POD:
			joint(0,.05*c+.125*l-.33*a+.16*d)
			joint(1,-.05*c-.125*l+.38*a-.16*d)
			foot(2,s,stride,8.*l+17.*d)
			foot(3,s,stride,8.*l+16.*d)
		R.STAG:
			joint(0,.04*lag-.20*l+.22*a+.31*d,0.,16.*l-10.*a)
			joint(1,-.04*lag+.16*l-.21*a-.29*d,0.,16.*l-10.*a)
			for i in range(2,5): foot(i,s,stride,14.*l+16.*d)
		R.BEE:
			joint(0,-.24*s+.2*l-.31*d)
			joint(1,.23*s+.22*l-.23*a+.36*d)
			joint(2,.18*lag+.18*l-.23*a+.31*d)
			joint(3,-.2*lag-.14*l+.16*a-.36*d)
			joint(4,.11*sin(phase*.3)-.22*l+.17*a+.37*d)
		R.SPIDER:
			for i in 6:
				var side: float=signf(i-2.5)
				var beat:=phase+i*2.64
				joint(i,.18*sin(beat)*stride+side*(.17*l-.18*a+.35*d),side*(12.*a-12.*d),-16.*maxf(0.,cos(beat))*stride+9.*a-16.*l-23.*d)
		R.TIDE:
			joint(0,.22*lag+.13*l-.18*a+.28*d)
			joint(1,.085*s+.16*d)
			joint(2,-.11*s-.2*d)
