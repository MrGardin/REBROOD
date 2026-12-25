extends RefCounted
const A=preload("Illustration.gd")
const J=preload("Tasks.gd")
const Art=preload("res://mutations/BroodArt.gd")
const INK=Color("3b203d")
const GOLD=Color("ffe184")
const PINK=Color("ffaed1")
const MINT=Color("8affd0")

static func ground(c: CanvasItem, s) -> void:
	var t: float=s.t
	var p: Vector2=s.pos
	var h: Vector2=s.home
	match s.kind:
		J.DUCK,J.BROTHER,J.FISH:
			A.pond(c,h,244.,t,s.kind==J.FISH,sin(s.flash*PI),s.score/float(s.goal))
		J.CATCH:
			if not s.flight.is_empty() and not s.flight.taken:
				var u:=clampf(s.flight.elapsed/s.flight.time,0.,1.)
				A.oval(c,p,74.,1.,Color("46254384"))
				A.oval(c,p,74.,1.,INK,8.)
				A.oval(c,p,74.,1.,MINT if s.near(p,74.) else GOLD,4.)
				A.oval(c,p,74.+(1.-u)*48.,1.,Color("ff96d4ce"),3.)
				A.oval(c,p,13.+23.*u,.46,Color("281a2a9c"))
		J.RAM:
			if s.state=="warn":
				c.draw_line(p,s.aim,Color("a6335599"),55,true)
				for i in [-1,1]:
					var side: Vector2=p.direction_to(s.aim).orthogonal()*27.*i
					c.draw_line(p+side,s.aim+side,Color("ff9278"),3,true)
				for j in 7:
					var step:=p.lerp(s.aim,(j+fposmod(t*3.,1.))/7.)
					var dir:=p.direction_to(s.aim)*13.
					c.draw_polyline([step-dir+dir.orthogonal(),step,step-dir-dir.orthogonal()],GOLD,4.,true)
		J.LOOP:
			if s.path.size()>1:
				c.draw_polyline(s.path,Color("522353d8"),18.,true)
				c.draw_polyline(s.path,Color("c586fc"),12.,true)
				c.draw_polyline(s.path,Color("ffe8ee"),3.,true)
			for e in s.events:
				if e.key=="loop":
					var pts: PackedVector2Array=e.points.duplicate()
					pts.append(pts[0])
					c.draw_polyline(pts,Color(1,.9,.63,1.-e.life/e.span),23.,true)
		J.BUBBLE:
			for spike in s.objects:
				A.oval(c,spike,68.,.92,Color("ae304465"))
				A.oval(c,spike,68.,.92,Color("ff8a75"),2.)
				A.pic(c,4,spike-Vector2(0,19),119)
		J.COIL:
			for coil in [p,h]:
				A.oval(c,coil,64.,.64,Color("4effffc0"),3.)
				A.pic(c,13,coil-Vector2(0,27),116.,.025*sin(t*5.))
			if s.held:
				A.oval(c,h,790.,1.,Color("9eedff6e"),3.)
	for row in s.pins:
		if row[1] in [4,0,3,13]: continue
		A.oval(c,row[0],42.+sin(t*5.)*3.,.58,Color("ffed9ec9"),3.)

static func shadow(c: CanvasItem, p: Vector2, w: float) -> void:
	A.oval(c,p,w*.46,.32,Color("32183362"))

static func beacon(c: CanvasItem,p: Vector2,t: float,big:=false) -> void:
	var at:=p+Vector2.UP*(6.+6.*sin(t*5))
	if big:
		c.draw_circle(at-Vector2(0,32),23.,INK,true,-1,true)
		c.draw_circle(at-Vector2(0,32),20.,Color("d33055"),true,-1,true)
		c.draw_line(at-Vector2(0,45),at-Vector2(0,31),GOLD,6.,true)
		c.draw_circle(at-Vector2(0,23),3.3,GOLD,true,-1,true)
	for col in [INK,GOLD]:
		c.draw_polyline([at-Vector2(13,10),at,at+Vector2(13,-10)],col,11. if col==INK else 5.,true)

static func paint(s) -> void:
	var c: CanvasItem=s
	var t: float=s.t
	var h: Vector2=s.home
	var p: Vector2=s.pos
	var q: Vector2=s.player
	var bob:=sin(t*4.)
	var alive: bool=s.score<s.goal
	match s.kind:
		J.DUCK:
			for kid in s.objects:
				shadow(c,kid+Vector2.DOWN*26,72)
				A.pic(c,1,kid,78.,.05*sin(t*8),Vector2(1.+.03*sin(t*11),1.-.044*sin(t*11)))
				for j in [-1,1]:
					var f:=fposmod(t*1.75+j*.22,1.)
					var at: Vector2=kid+Vector2(j*(18.+f*7.),6.+f*f*26.)
					A.pic(c,7,at,12.*(1-f*.65))
				beacon(c,kid-Vector2(0,44),t)
			for i in s.kids.size():
				var k: Vector2=s.kids[i]
				var u:=absf(sin(t*8.-i*.96))
				shadow(c,k+Vector2.DOWN*24,64.)
				A.pic(c,16,k+Vector2.UP*22*u,74.,.11*sin(t*8.-i),Vector2(1.12-u*.18,.82+.24*u))
		J.CATCH:
			if not s.flight.is_empty():
				var e: Dictionary=s.flight
				var u:=minf(1.,e.elapsed/e.time)
				var dest: Vector2=e.from.lerp(p,u)+Vector2.UP*600.*u*(1.-u)
				if e.taken:
					var f:=clampf((e.elapsed-e.lock*e.time)/.58,0.,1.)
					dest=e.grab.lerp(q+Vector2(33,-25),smoothstep(0.,.48,f))
					A.pic(c,3,q+Vector2(33,-25),97.*smoothstep(0.,.16,f),-.14,Vector2(1.-.3*f,1.+.16*f))
					A.sprite(c,Art.unit(e.skin),dest,74.*(1.-smoothstep(.47,.89,f)),f*.23)
					A.pic(c,18,q+Vector2(33,-25),85.*smoothstep(.55,1.,f))
				else:
					A.sprite(c,Art.unit(e.skin),dest,79.+23.*sin(u*PI),u*TAU)
					if u<.67: beacon(c,p-Vector2(0,11),t)
		J.BROTHER:
			if alive:
				shadow(c,p+Vector2.DOWN*58,163.)
				A.pic(c,2,p,169.,s.angle,Vector2(1.+.046*bob,1.-.046*bob))
				if s.v.length()<12.: beacon(c,p-Vector2(0,84),t)
		J.RAM:
			if alive:
				shadow(c,h+Vector2.DOWN*39,113.)
				A.pic(c,12,h,108.)
				beacon(c,h-Vector2(0,59),t)
				var squeeze:=.15*absf(sin(14.*t)) if s.state=="warn" else 0.
				shadow(c,p+Vector2.DOWN*37,97.)
				A.pic(c,20,p+Vector2.DOWN*(squeeze*20+2*bob),109.,-.06*bob,Vector2((1.+squeeze)*(-1 if s.aim.x>p.x else 1),1.-squeeze))
		J.THIEF:
			if alive:
				var u:=smoothstep(0.,.8,.8-s.cooldown)
				A.oval(c,p,57.+5.*bob,.79,Color("b2255081"))
				A.oval(c,p,61.+5.*bob,.79,GOLD,4.)
				shadow(c,p+Vector2.DOWN*37.,98.)
				A.pic(c,19,p+Vector2.UP*absf(sin(11.*t))*7.,107.,sin(t*11.)*.086,Vector2(-1 if s.v.x>0 else 1,1))
				A.pic(c,18,p+Vector2(48*(1-u),-53*u-22*sin(u*PI)),61.,bob*.17)
				beacon(c,p-Vector2(0,98),t,true)
		J.COIL:
			if s.held:
				A.arc_link(c,h-Vector2(0,51),q,t,4.)
				A.pic(c,7,q+Vector2(35,-34),29.,.26*bob)
				c.draw_arc(q,55.,-PI*.5,-PI*.5+TAU*s.cooldown/8.,42,MINT,4.,true)
		J.BUBBLE:
			if alive:
				shadow(c,p+Vector2.DOWN*48.,89.)
				A.bubble(c,p+Vector2.UP*5.*bob,103.,t)
		J.GARDEN,J.FISH:
			var fish: bool=s.kind==J.FISH
			if not fish:
				var stage:=floori(3.*s.score/s.goal)
				var w:=81.+stage*33.+sin(s.flash*PI)*28.
				shadow(c,h+Vector2.DOWN*24.,w)
				A.pic(c,8+stage,h+Vector2.UP*(w*.28-8.),w,.066*bob,Vector2(1.+.034*bob,1.-.04*bob))
			if alive:
				if s.held:
					A.pic(c,5 if fish else 6,q+Vector2(46.,9.+bob*2.),53.,-.12+.13*bob)
					beacon(c,h-Vector2(0,96),t)
				else:
					shadow(c,p+Vector2.DOWN*24.,65.)
					A.pic(c,5 if fish else 7,p+Vector2.UP*(10.+8.*bob),78.,.18*bob)
					beacon(c,p-Vector2(0,51),t)
					if not fish and s.cooldown<=0: A.pic(c,6,q+Vector2(44,11),46.,.08*bob,Vector2.ONE,Color(1,1,1,.73))
	if s.kind in [J.COIL,J.LOOP]:
		if alive:
			for drone in s.couriers:
				shadow(c,drone+Vector2.DOWN*25.,61.)
				A.oval(c,drone+Vector2.DOWN*24.,33.,.46,GOLD,2.)
				A.pic(c,21,drone,66.,.07*sin(t*12.),Vector2(-1 if drone.x<q.x else 1,1))
				A.pic(c,14 if s.kind==J.LOOP else 13,drone+Vector2(0,-40.+bob*3.),29.)
		for bot in s._enemies():
			if bot.quest_stun<=0.: continue
			var radius: float=bot.visual.width*.39
			var center: Vector2=bot.global_position
			if s.kind==J.COIL:
				A.arc_link(c,center-Vector2(radius,0),center+Vector2(radius,0),t,2.)
			else:
				A.oval(c,center,radius*1.15,.86,Color("da83ed70"))
				A.oval(c,center,radius*1.15,.86,Color("ecacf9"),2.)
			A.stars(c,center+Vector2.UP*radius,t,21.)
	_effects(c,s)

static func _effects(c: CanvasItem,s) -> void:
	for e in s.events:
		if e.key=="loop": continue
		var u: float=e.life/e.span
		var p: Vector2=e.a.lerp(e.b,u)
		var arc:=sin(u*PI)
		match e.key:
			"jump","return":
				var w:=155. if e.art==2 else 74.
				A.pic(c,e.art,p+Vector2.UP*arc*106.,w*(1.-smoothstep(.7,1.,u)),u*TAU)
			"burst","splash":
				var color:=MINT if e.key=="splash" else GOLD
				A.oval(c,p,23.+u*68.,.59,Color(color,1.-u),4.)
				for i in 9:
					var a:=Vector2.from_angle(TAU*i/9.)*Vector2(1,.5)
					var at:=p+a*(12.+65.*u)+Vector2.UP*arc*(51.+14.*(i%3))
					c.draw_circle(at,7.*(1.-u),color,true,-1,true)
			"stars","miss":
				if e.key=="miss": A.sprite(c,Art.unit(e.art),p,76.,.18*sin(u*22.),Vector2(1.24,.74))
				else: A.pic(c,e.art,p,105.,.22*sin(u*20.))
				A.stars(c,p+Vector2.UP*43.,s.t,32.)
			"zap": A.arc_link(c,p+Vector2(-34,-20),p+Vector2(35,19),s.t,3.)
			"pour":
				A.pic(c,6,p+Vector2(27,-58*arc),55.,-1.36*arc)
				for j in 4:
					var at:=p+Vector2(10-j*4.,arc*(-51.+fposmod(u*2.+.25*j,1.)*60.))
					A.pic(c,7,at,17.*arc)
			"eat":
				A.sprite(c,e.tex,e.a.lerp(e.b,1.-pow(1.-u,3.))+Vector2.UP*120.*arc,e.width*(1.-u),TAU*u)
