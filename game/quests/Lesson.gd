extends RefCounted
const A=preload("Illustration.gd")
const J=preload("Tasks.gd")
const PERIOD:=6.6
const SHADOW=preload("res://art/game/contact.tres")
const FERN=preload("res://art/game/fields/fern.svg")
## Same assets and action order as the outdoor quests. Local time is independent
## of the frozen wave, both before play and on the pause page.
static func show_case(c: CanvasItem,id: int,clock: float) -> void:
	var t:=fposmod(clock,PERIOD)/PERIOD
	var u:=smoothstep(.06,.78,t)
	var r:=smoothstep(.19,.65,t)
	var f:=smoothstep(.59,.86,t)
	var left:=Vector2(77,201)
	var mid:=Vector2(156,201)
	var right:=Vector2(233,201)
	var queen:=left.lerp(right,u)
	var tilt:=.06*sin(clock*10.)
	var hop:=absf(sin(clock*6.))
	var p:=Vector2.ZERO
	for i in 7:
		p=Vector2(51+(i*137)%221,123+(i*71)%137)
		A.sprite(c,FERN,p,19.+i%3*5.,.32*sin(clock+i),Vector2.ONE,Color(1.,1.,1.,.54))
	match id:
		J.NECTAR:
			A.oval(c,mid-Vector2(0,11),93.,.62,Color("27483f"))
			A.oval(c,mid-Vector2(0,11),93.,.62,Color("ffda8b"),2.)

			for j in range(1+floori(u*96)):
				queen=mid-Vector2(0,11)+Vector2(1.,.56)*Vector2.from_angle(j*.182)*(78.-j*.77)
				if j%2==0: A.pic(c,23,queen,32.,tilt,Vector2(1.,.82))
		J.DUCK:
			A.pond(c,right,80.,clock,false)
			queen=left.lerp(right-Vector2(31,0),r)
			for j in 3:
				var a:=Vector2(96+j*29,198)
				if queen.x<a.x-4.: A.pic(c,1,a,30.)
				else:
					p=queen-Vector2(27.+j*20.,hop*8.)
					A.pic(c,16,p.lerp(right,f)-Vector2.DOWN*sin(PI*f)*48.,33.*(1.-f),tilt)
		J.CATCH:
			A.pic(c,21,left,49.)
			A.pic(c,27,right,69.,0.,Vector2(1,.86))
			queen=mid.lerp(right,smoothstep(.21,.58,t))
			var h:=smoothstep(.08,.69,t)
			A.sprite(c,SHADOW,queen+Vector2(0,16),53.,0.,Vector2(1.,.35))
			A.pic(c,17,queen,57.,tilt,Vector2.ONE if id==J.GARDEN and t<.3 or id==J.FISH and t<.3 else Vector2(-1,1))
			A.pic(c,3,queen+Vector2(0,12),53.*smoothstep(.49,.59,t))
			A.pic(c,16,left.lerp(right,h)+Vector2.UP*67.*sin(PI*h),39.*(1.-smoothstep(.69,.76,t)),h*TAU)
			A.pic(c,18,right,60.*smoothstep(.69,.79,t))
			return
		J.BROTHER:
			A.pond(c,right,79.,clock,false)
			queen=left.lerp(right-Vector2(54,0),u)
			A.pic(c,29 if u>.02 else 2,queen+Vector2(52,-37*sin(PI*f)),67.*(1.-f),TAU*u)
		J.RAM:
			queen=right+Vector2(-3,-58*smoothstep(.31,.48,t))
			if t<.43: A.lane(c,left,right,t/.43,23.)
			var h:=smoothstep(.43,.63,t)
			A.pic(c,12,right,62.*(1.-f))
			A.pic(c,20,left.lerp(right-Vector2(21,0),h),63.,tilt,Vector2(-1.,1.))
			if t>.63:
				A.stars(c,right-Vector2(21,33),clock,23.)
				A.pic(c,16,right.lerp(mid,f)-Vector2(0,41*sin(f*PI)),36.)
		J.THIEF:
			queen=left.lerp(right-Vector2(30,0),u)
			p=mid.lerp(right,r)
			A.pic(c,19,p,58.,tilt,Vector2(-1.,1.))
			A.pic(c,18,(p-Vector2(0,29)).lerp(queen-Vector2(0,29),f),38.)
			if f>.8: A.stars(c,p-Vector2(0,34),clock,20.)
		J.COIL:
			A.pic(c,13,left,69.)
			queen=left.lerp(right,u)+Vector2(0,sin(TAU*u)*48.)
			A.pic(c,21,mid,54.,tilt)
			if t>.13: A.arc_link(c,left-Vector2(0,17),queen,clock,2.)
			if t>.47: A.stars(c,mid-Vector2(0,32),clock,21.)
		J.LOOP:
			mid.y-=12.
			A.pic(c,21,mid,52.,tilt)
			for j in range(1+int(38*u)):
				var at:=mid+Vector2.from_angle(PI+TAU*j/38.)*Vector2(75,46)
				A.pic(c,23,at,16.,0.,Vector2(1,.74))
			queen=mid+Vector2.from_angle(PI+TAU*u)*Vector2(75,46)
			if u>.98: A.stars(c,mid-Vector2(0,31),clock,22.)
		J.BUBBLE:
			queen=left.lerp(mid,r)
			A.pic(c,4,right,62.,tilt)
			if t<.59: A.bubble(c,queen+Vector2(43,-3),53.,clock)
			else:
				A.oval(c,right-Vector2(32,3),27.+14.*f,.95,Color(1,1,1,1.-f),2.)
				A.pic(c,16,right-Vector2(31,55*sin(f*PI)),40.*(1.-f))
		J.GARDEN,J.FISH:
			var fish:=id==J.FISH
			queen=mid.lerp(left,smoothstep(.05,.29,t)).lerp(right-Vector2(36,0),smoothstep(.32,.69,t))
			if fish: A.pond(c,right,78.,clock,true,sin(PI*f))
			else: A.pic(c,8+floori(3.*f),right,61.)
			queen.y-=hop*4.
			A.sprite(c,SHADOW,queen+Vector2(0,16),53.,0.,Vector2(1.,.35))
			A.pic(c,17,queen,57.,tilt,Vector2.ONE if id==J.GARDEN and t<.3 or id==J.FISH and t<.3 else Vector2(-1,1))
			if t<.26: A.pic(c,5 if fish else 7,left,42.)
			else:
				var prop: Vector2=(queen+Vector2(16,14)).lerp(right,f)-Vector2(0,32*sin(f*PI))
				A.pic(c,5 if fish else 6,prop,(24. if fish else 20.)*(1.-f),f,Vector2(-1,1))
				if not fish: A.pic(c,7,right-Vector2(6,42*(1.-f)),19.*sin(PI*f))
			return
	A.sprite(c,SHADOW,queen+Vector2(0,16),53.,0.,Vector2(1.,.35))
	var facing:=Vector2(-1,1)
	if id==J.LOOP and u>.5: facing.x=1.
	A.pic(c,17,queen-Vector2.DOWN*hop*4.,57.,tilt,facing)
