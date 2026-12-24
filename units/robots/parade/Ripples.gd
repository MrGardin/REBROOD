extends Node2D
## Arena-owned hostile bubbles and projected landing marks. Orphan shots pop
## immediately when their owner is defeated, converted or put in a cocoon.
const P := Vector2(1.,.66)
const INK := Color("361e38")
const HOT := Color("ff786e")
const LIGHT := Color("ffe3bc")
var queen: Node2D
var shots: Array[Dictionary] = []
var effects: Array[Dictionary] = []
var gate := 0.
var ground: Node2D

func _ready() -> void:
	z_index=3030
	ground=Node2D.new()
	ground.z_as_relative=false
	ground.z_index=-3100
	add_child(ground)
	ground.draw.connect(_ground)

func spread(bot, direction: Vector2, n: int, speed: float, gap: float, power: float) -> void:
	for i in n:
		var heading := direction.rotated((i-(n-1)*.5)*gap)
		shots.append({"by":bot,"p":bot.global_position+heading*(26.+bot.rank*22.),"v":heading*speed,"life":3.7,"power":power})

func mark(bot, p: Vector2, size: float, duration: float, power: float, end:=Vector2.INF, tone:=HOT) -> void:
	effects.append({"by":bot,"p":p,"r":size,"life":duration,"span":duration,"power":power,"end":end,"tone":tone})

func hit(bot, power: float) -> void:
	if gate>0. or not RobotChaser.targetable(bot): return
	var area := queen.get_node("ContactDamageArea") as QueenContactDamageArea
	if not area.monitoring or not area.is_inside_tree(): return
	gate=.43
	area.receive_attack(bot,power)

func _physics_process(dt: float) -> void:
	if not is_instance_valid(queen) or RunSession.defeated or is_queued_for_deletion(): return
	gate=maxf(0.,gate-dt)
	if shots.is_empty() and effects.is_empty(): return
	for i in range(shots.size()-1,-1,-1):
		var shot := shots[i]
		shot.life-=dt
		if shot.life<=0. or not RobotChaser.targetable(shot.by):
			shots.remove_at(i)
			continue
		shot.p+=shot.v*dt
		if shot.p.distance_squared_to(queen.global_position)<34.*34.:
			hit(shot.by,shot.power)
			shots.remove_at(i)
	for i in range(effects.size()-1,-1,-1):
		var fx := effects[i]
		fx.life-=dt
		if not RobotChaser.targetable(fx.by):
			effects.remove_at(i)
		elif fx.life<=0.:
			if fx.power>0.:
				if ((queen.global_position-fx.p)/P).length()<=fx.r: hit(fx.by,fx.power)
				Foley.cue("bot_bounce")
			effects.remove_at(i)
	queue_redraw()
	ground.queue_redraw()

func _ground() -> void:
	for fx in effects:
		var t: float = 1.-fx.life/fx.span
		var c: Color = fx.tone
		if fx.end!=Vector2.INF:
			ground.draw_line(fx.p,fx.end,Color(c,.19),fx.r*2.,true)
			ground.draw_line(fx.p,fx.p.lerp(fx.end,t),Color(c,.63),4.,true)
			continue
		ground.draw_set_transform(fx.p,0.,P)
		ground.draw_circle(Vector2.ZERO,fx.r,Color(c,.13+.13*t))
		ground.draw_arc(Vector2.ZERO,fx.r,0.,TAU,64,Color(INK,.82),5.,true)
		ground.draw_arc(Vector2.ZERO,fx.r,0.,TAU,64,c,2.,true)
		ground.draw_arc(Vector2.ZERO,fx.r*maxf(.01,t),0.,TAU,64,Color(LIGHT,.86),2.8,true)
		ground.draw_set_transform(Vector2.ZERO,0.,Vector2.ONE)

func _draw() -> void:
	for shot in shots:
		var p: Vector2=shot.p
		draw_circle(p-shot.v*.036,8.,Color("ff927952"),true,-1.,true)
		draw_circle(p,11.,INK,true,-1.,true)
		draw_circle(p,8.8,HOT,true,-1.,true)
		draw_circle(p+Vector2(-2,-3),3.5,LIGHT,true,-1.,true)
	for fx in effects:
		if fx.power<=0.: continue
		var t: float=1.-fx.life/fx.span
		var p: Vector2=fx.by.global_position.lerp(fx.p,t)-Vector2.DOWN*110.*sin(t*PI)
		draw_circle(p,13.,INK,true,-1.,true)
		draw_circle(p,10.,HOT,true,-1.,true)
		draw_circle(p+Vector2(-3,-4),4.,LIGHT,true,-1.,true)
