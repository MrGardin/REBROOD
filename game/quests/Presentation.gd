extends RefCounted
const A=preload("Illustration.gd")
const J=preload("Tasks.gd")
const Art=preload("res://mutations/BroodArt.gd")
const FX=preload("res://units/robots/parade/Ripples.gd")
const CONTACT=preload("res://art/game/contact.tres")

static func ground(c: CanvasItem, s) -> void:
	var t: float=s.t
	var p: Vector2=s.pos
	var h: Vector2=s.home
	match s.kind:
		J.DUCK,J.BROTHER,J.FISH:
			A.pond(c,h,264.,t,false)
			if s.kind==J.BROTHER and s.spin>.2:
				for i in [-1,1]:
					var f:=fposmod(t*2.+.23*i,1.)
					FX._stamp(c,FX.DUST,p+Vector2(i*(48.+f*40.),54.)-s.v*.46,44.*f,0.,(1.-f)*s.spin)
		J.CATCH:
			if not s.flight.is_empty() and not s.flight.taken:
				var u:=clampf(s.flight.elapsed/s.flight.time,0.,1.)
				var ready: bool=((s.player-p)/Vector2(80,53)).length_squared()<=1.
				shadow(c,p+Vector2.DOWN*14.,200.)
				A.pic(c,27,p,168.,0.,Vector2(1.,.9+.05*sin(7.*t)),Color("a5ffd1") if ready else Color.WHITE)
				for i in 6:
					var v:=Vector2.from_angle(i*TAU/6.+t*.66)*Vector2(1,.66)
					FX._stamp(c,FX.GLINT,p+v*(82.+(1.-u)*36.),14.+u*9.,t)
				shadow(c,p,35.+52.*u)
		J.LOOP:
			for chip in s.scraps:
				FX._stamp(c,FX.CHIP,chip.at,29.,.23*sin(t*7.),minf(1.,chip.until-t))
				FX._stamp(c,FX.GLINT,chip.at+Vector2(11,-10),12.+4.*sin(t*5.),t)
		J.RAM:
			if s.state=="warn": A.lane(c,p,s.aim,1.-s.cooldown/(1.06-.19*s.factor),48.)
		J.BUBBLE:
			for spike in s.objects: shadow(c,spike+Vector2.DOWN*24.,132.)
		J.COIL:
			for coil in [p,h]: shadow(c,coil+Vector2.DOWN*27.,132.)

static func shadow(c: CanvasItem, p: Vector2, w: float) -> void:
	var size:=Vector2(w,w*.34)
	c.draw_texture_rect(CONTACT,Rect2(p-size*.5,size),false,Color(1,1,1,.62))

static func beacon(c: CanvasItem,p: Vector2,t: float,big:=false) -> void:
	var at:=p+Vector2.UP*(13.+4.*sin(t*4.))
	A.sprite(c,preload("res://art/morph/quest/12.png"),at,53. if big else 41.,PI*.5+.06*sin(3.*t))
	if big: FX._stamp(c,FX.GLINT,at+Vector2(17,-13),14.,t)

static func prop(c: Node2D,s,i: int) -> void:
	var t: float=s.t
	var h: Vector2=s.home
	var p: Vector2=s.pos
	var bob:=sin(t*4.)
	var alive: bool=s.score<s.goal
	if s.kind==J.FISH and i==0:
		var meal: float=1.-s.flash
		var rise:=smoothstep(.04,.61,meal)*(1.-smoothstep(.83,1.,meal))
		A.swimmer(c,h,264.,t,rise)
		return
	if not alive and s.kind!=J.GARDEN: return
	match s.kind:
		J.DUCK:
			if i<s.objects.size():
				var kid: Vector2=s.objects[i]
				var sob:=pow(absf(sin(t*5.+i)),5.)
				shadow(c,kid+Vector2.DOWN*31.,82.)
				var at:=kid+Vector2(1.7*sin(t*23.)*sob,-4.*sob)
				A.pic(c,1,at,79.,.048*sin(t*5.),Vector2(1.-.064*sob,1.+.1*sob))
				for j in [-1,1]:
					var f:=fposmod(t*1.54+i+.19*j,1.)
					var drop:=at+Vector2(j*(20.+26.*f),3.-18.*sin(PI*f)+35.*f*f)
					A.pic(c,7,drop,14.*sin(PI*f),j*.9*(1.-2.*f))
				beacon(c,kid-Vector2(0,51),t)
			else:
				var j: int=i-s.objects.size()
				var k: Vector2=s.kids[j]
				var u:=absf(sin(t*8.-j*.96))
				shadow(c,k+Vector2.DOWN*24,64.)
				A.pic(c,16,k+Vector2.UP*22*u,74.,.11*sin(t*8.-j),Vector2(1.12-u*.18,.82+.24*u))
		J.BROTHER:
			var u: float=absf(sin(s.roll*2.))
			var spin: float=s.spin
			shadow(c,p+Vector2.DOWN*60,180.-u*19.)
			var squash:=sin(t*3.)*.034+spin*(.14-.22*u)
			var center:=p+Vector2.UP*(spin*16.*u-4.)
			var angle: float=s.angle+.05*bob
			var mixin:=smoothstep(.17,.75,spin)
			for k in 2:
				A.pic(c,2 if k==0 else 29,center,165. if k==0 else 174.,angle,Vector2(1.+squash,1.-squash),Color(1,1,1,1.-mixin if k==0 else mixin))
			if spin<.2: beacon(c,p-Vector2(0,89),t)
		J.RAM:
			if i==0:
				shadow(c,h+Vector2.DOWN*46,119.)
				A.pic(c,12,h,113.,.032*sin(t*27.)*pow(maxf(0.,bob),4.))
				beacon(c,h-Vector2(0,67),t)
			else:
				var squeeze:=.15*absf(sin(14.*t)) if s.state=="warn" else 0.
				shadow(c,p+Vector2.DOWN*37,103.)
				A.pic(c,20,p+Vector2.DOWN*(squeeze*20+2*bob),109.,-.06*bob,Vector2((1.+squeeze)*(-1 if s.aim.x>p.x else 1),1.-squeeze))
		J.THIEF:
			var u:=smoothstep(0.,.8,.8-s.cooldown)
			shadow(c,p+Vector2.DOWN*37.,112.)
			A.pic(c,19,p+Vector2.UP*absf(sin(11.*t))*7.,107.,sin(t*11.)*.086,Vector2(-1 if s.v.x>0 else 1,1))
			A.pic(c,18,p+Vector2(48*(1-u),-53*u-22*sin(u*PI)),61.,bob*.17)
			beacon(c,p-Vector2(0,98),t,true)
			A.flare(c,p,t,98.)
		J.COIL:
			var coil:=h if i==0 else p
			A.pic(c,13,coil-Vector2(0,27),116.,.025*sin(t*5.))
			var orb:=coil-Vector2(0,62)
			A.flare(c,orb,t*2.,58.,FX.MINT)
			if s.held and i==0:
				FX._stamp(c,FX.FLARE,orb,48.+bob*13.,t,.6)
		J.BUBBLE:
			if i==4:
				shadow(c,p+Vector2.DOWN*48.,89.)
				A.bubble(c,p+Vector2.UP*5.*bob,111.,t)
			else:
				var k:=sin(3.9*t+i*2.)
				var at: Vector2=s.objects[i]+Vector2(0,25)
				var sway: float=.064*k+.15*sin(20.*t)*s.danger
				A.pic(c,4,at+Vector2.UP.rotated(sway)*(48.+k*3.),117.,sway,Vector2(1.-.035*k,1.+.054*k))
		J.GARDEN,J.FISH:
			var fish: bool=s.kind==J.FISH
			if i==0 and not fish:
				var stage:=floori(3.*s.score/s.goal)
				var w:=81.+stage*32.+sin(s.flash*PI)*18.
				var snap:=sin(PI*s.bite)
				var chew:=sin(PI*s.bite*6.)*snap
				var height:=1.-.036*bob+.22*snap+.12*chew
				var lean:=.06*bob-.24*snap
				var foot:=h+Vector2.DOWN*23.
				var span: float=float(w)*[.35,.41,.43,.44][stage]
				shadow(c,foot-Vector2(0,4),w*1.04)
				A.pic(c,8+stage,foot+Vector2.UP.rotated(lean)*span*height,w,lean,Vector2(1.+.029*bob-.12*chew,height))
				if s.bite>.06: A.flare(c,h-Vector2(6,70),t,95.)
			if not alive: return
			if i==1 and not s.held:
				shadow(c,p+Vector2.DOWN*(12. if fish else 25.),74.)
				A.pic(c,5 if fish else 7,p+Vector2.UP*((2.+2.*bob if fish else 8.+5.*bob)),76.,.14*bob,Vector2(1.,1.+.036*bob))
				A.flare(c,p,t,86.)
				beacon(c,p-Vector2(0,55),t)
			if i==2 and (s.held or (not fish and s.cooldown<=0.)):
				var side: float=s.tail_sign()
				var tilt:=side*(.09+.06*bob)
				A.pic(c,5 if fish else 6,s.carry_point(),45. if fish else (37. if s.held else 33.),tilt,Vector2(side,1.),Color.WHITE if s.held else Color("ffe6d6d9"))

static func paint(s) -> void:
	var c: CanvasItem=s
	var t: float=s.t
	var h: Vector2=s.home
	var p: Vector2=s.pos
	var q: Vector2=s.player
	var alive: bool=s.score<s.goal
	match s.kind:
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
				else: A.sprite(c,Art.unit(e.skin),dest,79.+23.*sin(u*PI),u*TAU)
		J.GARDEN,J.FISH:
			if alive and s.held: beacon(c,h-Vector2(0,97 if s.kind==J.FISH else 132),t)
		J.COIL,J.LOOP:
			var stunned: Array=[]
			for bot in s._enemies():
				if bot.quest_stun>0.: stunned.append(bot)
			# Finish all polylines before switching to transformed stamps.
			if s.kind==J.COIL:
				if s.held and alive: A.arc_link(c,h-Vector2(0,62),s.socket(),t,3.1)
				for bot in stunned:
					var offset:=Vector2.RIGHT*float(bot.visual.width)*.39
					A.arc_link(c,bot.global_position-offset,bot.global_position+offset,t,2.)
				if s.held and alive:
					FX._stamp(c,FX.MINT,s.socket(),17.+s.cooldown*1.8,t)
					if s.cooldown<2. or q.distance_to(h)>670.:
						FX._stamp(c,FX.ROSE,s.socket(),26.+10.*sin(t*15.),t)
			for bot in stunned:
				var radius: float=bot.visual.width*.39
				var center: Vector2=bot.global_position
				if s.kind==J.LOOP: FX._stamp(c,FX.SWIRL,center,2.*radius,t,.78)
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
				if e.key=="return":
					w=lerpf(45.,74.,smoothstep(0.,.5,u))
					# Aim for the moving mouth as the fish descends.
					p=e.a.lerp(A.pup_position(e.b,264.,s.t),smoothstep(0.,.82,u))
					arc=sin(PI*minf(u,.89))
				A.pic(c,e.art,p+Vector2.UP*arc*106.,w*(1.-smoothstep(.7,1.,u)),u*TAU,Vector2(e.get("mirror",1.),1.))
			"burst","splash":
				FX._stamp(c,FX.POP,p,(54.+78.*u),u,1.-u,Vector2(1,.66))
				for i in 9:
					var a:=Vector2.from_angle(TAU*i/9.)*Vector2(1,.5)
					var at:=p+a*(12.+65.*u)+Vector2.UP*arc*(51.+14.*(i%3))
					if e.key=="splash": A.pic(c,7,at,19.*(1.-u),a.angle())
					else: FX._stamp(c,FX.GLINT,at,18.*(1.-u),u*5.)
			"stars","miss":
				if e.key=="miss": A.sprite(c,Art.unit(e.art),p,76.,.18*sin(u*22.),Vector2(1.24,.74))
				else: A.pic(c,e.art,p,105.,.22*sin(u*20.))
				A.stars(c,p+Vector2.UP*43.,s.t,32.)
			"zap": FX._stamp(c,FX.GLINT,p,42.*arc,u*3.)
			"pour":
				var side: float=-e.mirror
				var lip: Vector2=e.a.lerp(e.b+Vector2(-24.*side,-75.),smoothstep(.06,.67,u))
				lip.y-=108.*sin(PI*smoothstep(0.,.9,u))
				var amount:=smoothstep(.39,.66,u)
				A.pic(c,6,lip,lerpf(37.,53.,amount)*(1.-smoothstep(.86,1.,u)),side*1.34*amount,Vector2(-side,1.))
				for j in 4:
					var f:=clampf((u-.42-j*.062)*2.65,0.,1.)
					A.pic(c,7,(lip+Vector2(22.*side,0)).lerp(e.b,f),18.*sin(PI*f))
			"eat":
				A.sprite(c,e.tex,e.a.lerp(e.b,smoothstep(.04,.91,u))+Vector2.UP*49.*arc,e.width*(1.-smoothstep(.56,.98,u)),TAU*u)
