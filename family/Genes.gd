class_name Genes
extends RefCounted
const STATS=["Урон","Кладка","Здоровье","Лечение","Уворот","Скорость"]
const GRADES=["Обычный","Редкий","Эпический","Легендарный","Проклятый","Квестовый"]
const RARE=["feed","double","luck","honey","purse","clock"]
const EPIC=["bond","tune","butterfly","dice","maw","mirror"]
const GOLD=["dragon","tiara","phoenix","hive","galaxy","hour","rose","treasure"]
const HEX=["rage","barren","factory","heavy","glass","glutton","hunger","only"]
const QUEST=["copy","pearl","seed","overload","bubble","mother","plush","gear","nectar_q","candy","wing","dna"]
const REWARDS=["nectar_q","mother","candy","plush","gear","wing","overload","dna","bubble","seed","pearl"]
const ICON={"luck":2,"honey":3,"purse":4,"clock":5,"bond":6,"tune":7,"butterfly":8,"dice":9,"maw":10,"mirror":11,
"dragon":12,"tiara":13,"phoenix":14,"hive":15,"galaxy":16,"hour":17,"rose":18,"treasure":56,"rage":20,"barren":21,"factory":22,"heavy":23,"glass":24,"glutton":25,"hunger":26,"only":27,
"pearl":19,"seed":28,"overload":29,"bubble":30,"mother":31,"plush":32,"gear":33,"nectar_q":34,"candy":35,"wing":48,"dna":72}
const BOOK={
"feed":["Подкормка","Рост всех чисел на мутации на 10% базы за волну."],
"double":["Удвоение","Удваивает следующее число или подкормку по часовой стрелке."],
"luck":["Клевер","Каждая пятая атака наносит ещё 35% урона."],
"honey":["Липовый мёд","Королева получает на 20% больше лечения."],
"purse":["Кошелёк","При выходе из магазина вернёт 2 монеты."],
"clock":["Будильник","Яйца созревают на 30% быстрее."],
"bond":["Связка","Соединяет два ближайших числовых кружка по сторонам на одной мутации."],
"tune":["Камертон","Ещё 1 к начислению каждого числа в этом гнезде."],
"butterfly":["Лёгкость","Даёт 6% уворота и 10% скорости."],
"dice":["Чёт и нечёт","На чётных волнах удваивает все числа гнезда."],
"maw":["Хищник","Каждое третье попадание лечит на 2 HP."],
"mirror":["Зазеркалье","Повторяет самое сильное начисление этой мутации."],
"dragon":["Дракончик","Урон всего выводка выше на 45%."],
"tiara":["Диадема","Все числа в гнезде получают рост 30% базы за волну."],
"phoenix":["Феникс","Раз за волну вместо смерти возвращает 35% здоровья."],
"hive":["Золотой улей","Ещё один малыш в каждой третьей кладке."],
"galaxy":["Космос","Все числовые начисления этой мутации выше на 50%."],
"hour":["Пески времени","Интервал между кладками короче на 25%."],
"rose":["Вечная роза","Лечит на 2% запаса HP при каждой кладке."],
"treasure":["Сокровище","Даёт один бесплатный перевыбор в следующем магазине."],
"rage":["Бешенство","Урон +80%. Весь входящий урон +35%."],
"barren":["Бесплодие","Кладка вдвое реже. Урон вдвое выше."],
"factory":["Конвейер","Кладка вдвое чаще. Урон −40%."],
"heavy":["Тяжеловес","Урон по королеве −35%. Скорость −25%."],
"glass":["Хрупкость","Уворот +20%. Входящий урон +65%."],
"glutton":["Обжорство","Лечение вдвое сильнее. При выходе из магазина теряете до 3 монет."],
"hunger":["Голодный рой","Вместо пассивной регенерации каждое попадание возвращает 3 HP."],
"only":["Последний малыш","Один растущий малыш. Урон от ×3 до ×6. Новая кладка усиливает его."],
"copy":["Новогодний шар","Копирует число с редкостью и всем ростом."],
"pearl":["Жемчужина","Выберите один из трёх особых кружочков."],
"seed":["Волшебное семечко","Поднимает редкость числа на ступень."],
"overload":["Перегрузка","Повторно начисляет числа мутации без нового роста."],
"bubble":["Мыльный пузырёк","Заменяет параметр с сохранением редкости и доли роста."],
"mother":["Заботливая мама","Два обычных числа выбранного параметра."],
"plush":["Плюшевое сердце","Два одинаковых числа одной редкости становятся одним рангом выше."],
"gear":["Украденная шестерёнка","Открывает ячейку бесплатно. При полном наборе даёт эпическое число."],
"nectar_q":["Чистый нектар","Добавляет к росту 50% базы."],
"candy":["Счастливая конфета","Три бесплатных обновления магазина."],
"wing":["Крылышко","Одна из трёх новых мутаций бесплатно. Если собраны все, даёт особый кружок."],
"dna":["Запутанная ДНК","Связка или один из двух особых кружков."]}
# Stat indices are unordered. One recipe per unordered pair, including doubles.
const LINKS=[
[1,2,"Тяжёлый выводок","Крупные яйца, урон малышей +20%."],
[0,4,"Колючая шкура","Уворот выпускает осколки на 65 урона."],
[0,3,"Вампиризм","Возвращает 5% нанесённого урона."],
[0,2,"Обратка","Отражает двойной урон обидчику."],
[0,5,"С разбега","Во время бега рой бьёт на 30% сильнее."],
[0,1,"Мамина охрана","Каждая четвёртая кладка даёт стража и блок удара."],
[1,3,"Сытные яйца","Кладка восстанавливает 6 HP."],
[1,4,"Подмена","После удара приманка отвлекает роботов на 2 с."],
[1,5,"На ходу","При движении кладка на 25% чаще."],
[2,3,"Второе дыхание","При HP ниже половины лечение удваивается."],
[3,4,"Линька","После уворота 1 с неуязвимости."],
[2,5,"Живая торпеда","Таран на бегу наносит 95 урона."],
[4,5,"Не задело!","Уворот возвращает 15 HP."],
[3,5,"Лечебная слизь","Лечит на 4 HP за секунду бега."],
[4,4,"Фантом","Уворот +10%, после него возникает двойник."],
[0,0,"Мясорубка","Каждый четвёртый удар наносит тройной урон."],
[1,1,"Детский сад","Каждая третья кладка даёт двух дополнительных малышей."],
[2,2,"Мамонт","Получаете на 25% меньше урона."],
[3,3,"Передозировка","Излишек лечения обжигает ближайших врагов."],
[2,4,"Скользкая","При увороте скорость +40% на 1,5 с."],
[5,5,"Разгон","Через 2 с бега скорость +25%."]]
const IDS=["dragonfly_egg","spit","artillery","mines","shockwave","twins","vortex","fire","spark","web","curse","slime","nectar"]
const EVO=["Рывок","Плевок","Артиллерия","Мины","Ударная волна","Двойная кладка","Воронка","Огонь","Цепная молния","Паутина","Проклятие","Слизь","Фиолетовая слизь"]
const NEED=[5,0,0,2,2,1,4,0,5,4,3,1,3]
const POWER=["Дальше и сильнее","Два снаряда","Второй залп","Расширенный подрыв","Радиус +35%","Третий близнец","Дольше и шире","Горение дольше","Дополнительная цель","Кокон вылупляется раньше","Продление проклятия","Крупные лужи","Больше нектара"]
const THRESH=[[80,140,200],[40,75,110],[350,500,700],[50,95,150],[10,25,40],[15,30,45]]
static func make(k:String) -> Dictionary:
	var t:=1 if k in RARE else (2 if k in EPIC else (3 if k in GOLD else (4 if k in HEX else 5)))
	return {"kind":k,"tier":t,"parameter":&"","value":0,"growth":0}
static func number(i:int,t:int) -> Dictionary:
	return {"kind":"gain","tier":t,"parameter":MutationSockets.PARAMETERS[i],"value":MutationSockets.STEP[i]*(t+1),"growth":0}
static func special() -> Array:
	return RARE+EPIC+GOLD
static func title(r:Dictionary) -> String:
	return STATS[MutationSockets.PARAMETERS.find(r.parameter)] if r.kind=="gain" else BOOK[r.kind][0]

var active:Dictionary={}
var pairs:Dictionary={}
var evolved:Dictionary={}
var curses:=0
var stages:=[0,0,0,0,0,0]
var leaders:=[]
var free:=0
var quest:=-1
var wardrobe:={}
var favorite:={}
var extra:={&"dodge":0,&"haste":0}
var hits:=0
var lays:=0
var shield:=false
var reborn:=false
var running:=0.
var slip:=0.
var invulnerable:=0.
var clock:=0.
var last_ram:=-2.
var charge:=0.
var pulse:=0.
var restore:=0.
var struck:=0.
var attack:=0.
var molt:=0.
var dash:=0.
var ghost:Node2D
func has(k:String)->bool: return active.has(k)
func link(i:int)->bool: return pairs.has(i)
func evo(i:int)->bool: return evolved.has(i)
func scan(sockets,stats:Dictionary) -> void:
	active.clear()
	pairs.clear()
	evolved.clear()
	for id in sockets.equipped:
		if id==&"": continue
		var ring:Dictionary=sockets.faces(id)
		var index:=IDS.find(String(id))
		var need:=0
		for j in ring:
			var r:Dictionary=ring[j]
			if r.kind=="gain":
				if index>=0 and r.parameter==MutationSockets.PARAMETERS[NEED[index]]: need+=1
			else: active[r.kind]=true
			if r.kind!="bond": continue
			var ends:=[]
			for dir in [-1,1]:
				for n in range(1,5):
					var p:=posmod(j+dir*n,5)
					if ring.has(p) and ring[p].kind=="gain":
						ends.append(p)
						break
			if ends.size()!=2 or ends[0]==ends[1]: continue
			var a:=MutationSockets.PARAMETERS.find(ring[ends[0]].parameter)
			var b:=MutationSockets.PARAMETERS.find(ring[ends[1]].parameter)
			for l in LINKS.size():
				if LINKS[l][0]==mini(a,b) and LINKS[l][1]==maxi(a,b): pairs[l]=true
		if need>=3: evolved[index]=true
	curses=HEX.filter(has).size()
	leaders.clear()
	for i in 6:
		var v:float=stats[MutationSockets.PARAMETERS[i]]
		if i==1 and &"twins" in sockets.equipped: v*=3 if evo(5) else 2
		stages[i]=THRESH[i].filter(func(x):return v>=x).size()
		if stages[i]: leaders.append(i)
	leaders.sort_custom(func(a,b): return stages[a]>stages[b] or (stages[a]==stages[b] and a<b))
	leaders=leaders.slice(0,2)
func stage(i:int)->int: return stages[i] if i in leaders else 0
func build()->String:
	if has("only"): return "Последний малыш"
	if curses>=3: return "Маленькая дьяволица"
	if link(2): return "Кровавая королева"
	if link(18) or link(13): return "Мать природы"
	if link(14) or evo(8): return "Электрический призрак"
	if wardrobe.get("head")==1: return "Зимняя семья"
	if not leaders: return "Первый выводок"
	return ["Рубиновая буря","Мать роя","Мамонт","Живая роса","Мираж","Комета"][leaders[0]]

# All timers here use simulated time, so a paused game freezes the effects.
var last_fx:={}
var celebrate:=0.
var boss_bloom:=0.
func world()->Node:
	return (Engine.get_main_loop() as SceneTree).current_scene
func queen()->Node2D:
	return (Engine.get_main_loop() as SceneTree).get_first_node_in_group("queen")
func particle(id:int,a:Vector2,b:Vector2,w:float,life:=.53,spin:=.46,arc:=34.)->void:
	var scene:=world()
	if not scene or wardrobe.get("quiet",false) or scene.get_tree().get_node_count_in_group("gene_fx")>=65: return
	var s:=RoyalArt.piece(scene,id,a,w)
	s.add_to_group("gene_fx")
	s.z_index=3142
	var size:=s.scale
	var tw:=s.create_tween()
	tw.tween_method(func(u:float):
		s.global_position=a.lerp(b,u)+Vector2.UP*4.*arc*u*(1.-u)
		s.scale=size*(.52+.58*sin(PI*pow(u,.64)))
		s.rotation=spin*(u-.45)
		s.modulate.a=1.-smoothstep(.64,1.,u),0.,1.,life)
	tw.tween_callback(s.queue_free)
func spray(id:int,p:Vector2,n:int,w:float,radius:float,inward:=false)->void:
	for j in n:
		var b:=p+Vector2.from_angle(TAU*j/n+clock*2.)*Vector2(1.,.64)*radius
		particle(id,b if inward else p,p if inward else b,w,.41+j*.036,1.85,26.+8.*j)
func allow(key:String,period:float)->bool:
	if clock-float(last_fx.get(key,-10.))<period: return false
	last_fx[key]=clock
	return true
func echo(q:Node2D,time:float,decoy:bool,shift:Vector2)->void:
	if not world(): return
	var a=load("res://scripts/QueenPortrait.gd").new()
	world().add_child(a)
	a.present(clock,q.global_position+shift+Vector2(0,-28),132.,.0,Vector2.ZERO)
	a.z_index=clampi(int(q.global_position.y),-3100,3100)
	a.modulate=Color("90cdfbae" if decoy else "a7ffe38c")
	if decoy: ghost=a
	var tw:Tween=a.create_tween()
	tw.tween_property(a,"modulate:a",0.,time).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw.tween_callback(a.queue_free)
func focus(q:Node2D)->Vector2:
	return ghost.global_position if is_instance_valid(ghost) else q.global_position
func area(q:Node2D,power:float,radius:float)->void:
	for r in q.get_tree().get_nodes_in_group("enemies"):
		if not RobotChaser.targetable(r): continue
		if ((r.global_position-q.global_position)*Vector2(1.,1.27)).length()<radius: r.runtime_stats.take_damage(power,false)
func tick(q:CharacterBody2D,stats,dt:float,moving:bool)->float:
	clock+=dt
	celebrate=maxf(0.,celebrate-dt)
	boss_bloom=maxf(0.,boss_bloom-dt)
	for prop in ["struck","attack","pulse","molt","dash","restore"]:
		set(prop,maxf(0.,float(get(prop))-dt*3.6))
	slip=maxf(0.,slip-dt)
	invulnerable=maxf(0.,invulnerable-dt)
	running=running+dt if moving else 0.
	if moving:
		var p:=q.global_position+Vector2(0,19)
		if link(11) and clock-last_ram>=.95 and running>.3:
			dash=clampf((clock-last_ram-.95)*5.,0.,1.)
			if dash>=1.:
				last_ram=clock
				area(q,95,123)
				particle(69,p,p+q.velocity.normalized()*99.,88,.27)
		if link(13) and allow("dew",1.):
			stats.heal(4.)
			particle(64,p,p+Vector2(0,-51),47)
		if link(20) and running>2. and allow("turbo",.12):
			particle(69,p,p-q.velocity.normalized()*82,78,.43,3.5,9)
		if (wardrobe.get("trail",0) or stages[5] or stages[3]>=3) and allow("trail",.15):
			var pic:int=[65,30,38,29,70,56][wardrobe.get("trail",0)]
			if not wardrobe.get("trail",0):
				pic=38 if stages[3]>=3 else (69 if stages[5]>=3 else 30)
			var tail:=p-q.velocity.normalized()*37.
			particle(pic,tail,tail+Vector2(sin(clock*12.)*29,-17.),18.+3.*sin(clock*17.),.56,2.,13.)
		if stages[5]>=3 and allow("speed",.2): spray(-1,p,2,28,55)
	var mult:float=1.+extra.haste*.01+(.1 if has("butterfly") else 0.)
	if slip>0.: mult+=.4
	if running>=2. and link(20): mult+=.25
	return mult*(.75 if has("heavy") else 1.)
func dodge()->int:
	return mini(75,extra.dodge+(20 if has("glass") else 0)+(6 if has("butterfly") else 0)+(10 if link(14) else 0))
func incoming(stats,attacker,amount:int)->int:
	var q:Node2D=stats.get_parent() as Node2D
	if not q or amount<=0: return amount
	if invulnerable>0.: return 0
	if shield:
		shield=false
		spray(67,q.global_position,3,53,72)
		return 0
	if dodge()>0 and randf()*100.<dodge():
		var p:=q.global_position
		if link(14) or stages[4]>0: echo(q,.53,link(14),Vector2(35,0))
		if stages[4]>=2: spray(30,p,7,34,96)
		if stages[4]>=3:
			for j in 2: echo(q,.39+j*.19,false,Vector2(-51-j*39,0))
		if link(1):
			spray(63,p,7,61,166)
			area(q,65,180)
		if link(10): invulnerable=1.
		if link(12):
			stats.heal(15)
			spray(65,p,5,32,82,true)
			particle(32,p,p-Vector2(0,88),68,.77)
		if link(19):
			molt=1.
			slip=1.5
		return 0
	struck=1.
	if link(17): amount=roundi(amount*.75)
	if has("rage"): amount=roundi(amount*1.35)
	if has("glass"): amount=roundi(amount*1.65)
	if has("heavy"): amount=roundi(amount*.65)
	if link(3) and is_instance_valid(attacker) and RobotChaser.targetable(attacker):
		particle(66,q.global_position,attacker.global_position,94,.24,.2,14)
		attacker.runtime_stats.take_damage(2.*amount,false)
	if link(7) and allow("double",3.): echo(q,2.,true,Vector2(86,0))
	if amount>=stats.health and has("phoenix") and not reborn:
		reborn=true
		invulnerable=1.
		stats.set_health(stats.max_health*.35)
		spray(14,q.global_position,8,67,124)
		return 0
	return amount
func healing(stats,amount:float)->float:
	if stats.health<stats.max_health: restore=1.
	if has("honey"): amount*=1.2
	if has("glutton"): amount*=2.
	if link(9) and stats.health<stats.max_health*.5: amount*=2.
	var q:=stats.get_parent() as Node2D
	if q and link(18) and stats.health+amount>stats.max_health and allow("petals",.55):
		spray(70,q.global_position,9,61,151)
		area(q,34.,162.)
	if q and stages[3] and allow("leaves",.58): spray(64,q.global_position,stages[3]+1,31,64)
	return amount
func damage(base:float,where:Vector2)->float:
	hits+=1
	attack=1.
	base=steady_damage(base)
	if has("luck") and hits%5==0: base*=1.35
	if link(4) and running>.05: base*=1.3
	if link(15) and hits%4==0:
		base*=3.
		particle(68,where,where+Vector2.UP*27,133,.37)
	return base
func steady_damage(base:float)->float:
	if has("dragon"): base*=1.45
	if has("rage"): base*=1.8
	if has("barren"): base*=2.
	if has("factory"): base*=.6
	if has("only"): base*=3.+minf(3.,charge*.25)
	if link(0): base*=1.2
	return base
func hit(where:Vector2,dealt:float)->void:
	if dealt<=0.: return
	var heal:=3. if has("hunger") else 0.
	if has("maw") and hits%3==0: heal+=2.
	if link(2): heal+=dealt*.05
	if heal<=0.: return
	var q:=queen()
	if not q: return
	if allow("blood",.09): particle(65,where,q.global_position,36,.4,-.7,68)
	q.get_node("QueenRuntimeStats").heal(heal)
func interval(on_move:=true)->float:
	var mult:=.75 if has("hour") else 1.
	if has("barren"): mult*=2.
	if has("factory"): mult*=.5
	if on_move and link(8) and running>0: mult*=.8
	return mult
func clutch(stats,count:int)->int:
	lays+=1
	pulse=1.
	if has("rose"): stats.heal(stats.max_health*.02)
	if link(6): stats.heal(6.)
	if link(5) and lays%4==0: shield=true
	if lays%3==0:
		if link(16): count+=2
		if has("hive"): count+=1
	if evo(5): count+=1
	return 1 if has("only") else count
func merge_child(scene:Node,p:Vector2)->bool:
	if not has("only"): return false
	for u in scene.get_tree().get_nodes_in_group("grublets"):
		if not is_instance_valid(u) or u.is_queued_for_deletion() or not u.is_physics_processing(): continue
		charge=minf(12.,charge+1.)
		u.stats.lifetime=999.
		u.visual.actor.ornaments.grow(int(charge))
		particle(27,p,u.global_position,64,.45)
		return true
	return false
