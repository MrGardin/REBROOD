extends Node
## Economic simulation, not a combat win rate. Inputs describe three performance profiles.
const B=preload("res://game/scripts/Balance.gd")
const MS=preload("res://shop/modifiers/MutationSockets.gd")
const R=preload("res://units/robots/parade/Roster.gd")
const COUNT=500
var failures := 0

func check(ok: bool, why: String) -> void:
	if not ok:
		failures+=1
		push_error(why)

func _ready() -> void:
	await get_tree().process_frame
	seed(114542)
	check(B.income(2,30,8,1.,true).gross==17,"ceiling")
	check(B.income(3,99,8,1.,true).net==0,"bank cap")
	check(B.income(1,0,0,.02,false).net==3,"floor")
	check(B.income(12,29,8,.74,false).net==9,"thresholds")
	for d in ElementInventory.get_catalog(): check(d.price>=4 and d.price<=9,"prices")
	for level in range(1,7):
		for wave in range(1,17):
			check(B.goal(wave,level)<=86 and B.goal(wave,level)>=60,"targets")
			if wave>2: check(R.hp(0,wave)>R.hp(0,wave-1),"HP ramp")
			if level>1: check(B.HP[level-1]>B.HP[level-2] and B.HIT[level-1]>B.HIT[level-2] and B.SPEED[level-1]>B.SPEED[level-2],"mode order")
	for wave in [1,8,16]:
		var buckets := [0,0,0,0,0]
		for i in 50000:
			var r:=MS.offer(wave)
			buckets[r.tier]+=1
			if r.kind=="gain": check(r.value==MS.STEP[MS.PARAMETERS.find(r.parameter)]*(r.tier+1),"tier value")
			check(B.cost(r)>0,"paid")
		print("Shop ",wave," ",buckets)
	for skill in 3:
		var mean := Vector4.ZERO
		var hosts := 0.
		var modifiers := 0.
		var wallet := 0.
		var bosses := Vector4.ZERO
		for n in COUNT:
			RunSession.start_new_run()
			var sockets := RunSession.mutation_sockets
			sockets.equipped.clear()
			var used := 0
			var stock := ElementInventory.get_catalog()
			var bonus := false
			for wave in range(1,16):
				var step:=1+floori((wave-1)/4.)
				RunSession.robots_destroyed+=step*[1,3,5][skill]
				if skill==2 or (skill==1 and wave%2):
					RunSession.prize_wave=wave
				var hp: float=[.32,.68,.96][skill]
				RunSession.finish_wave(wave,RunSession.get_queen_snapshot(),hp)
				if RunSession.machine_ready():
					RunSession.claim_spin()
					if not RunSession.award_hat().is_empty(): bonus=true
				var count:=sockets.equipped.size()
				if count<8 and used+3>count*5:
					var data:=stock[(wave-1)*3%stock.size()]
					var unlock:=B.unlock(count) if count>=3 else 0
					if data.price+unlock<=RunSession.coins:
						if unlock: RunSession.spend(unlock)
						check(ElementInventory.purchase(data),"host")
						stock.erase(data)
						sockets.equipped.append(data.element_id)
						sockets.attachments[data.element_id]={}
				for i in 3:
					if used>=sockets.equipped.size()*5: break
					var rec:=MS.offer(wave)
					if not RunSession.spend(B.cost(rec)): continue
					sockets.attachments[sockets.equipped[floori(used/5.)]][used%5]=rec
					used+=1
					if bonus and rec.kind=="gain" and used<sockets.equipped.size()*5:
						sockets.attachments[sockets.equipped[floori(used/5.)]][used%5]=rec.duplicate()
						used+=1
						bonus=false
				check(RunSession.coins>=0 and RunSession.coins<=99,"wallet")
				RunSession.settle_shop()
				RunSession.continue_from_shop()
				if wave%4==3: bosses[floori(wave/4.)]+=used/float(COUNT)
			var result:=MS.current()
			for i in 4:
				var k: StringName=MS.PARAMETERS[i]
				check(result[k]<=MS.CAPS[k],"caps")
				mean[i]+=result[k]/float(COUNT)
			wallet+=RunSession.coins/float(COUNT)
			hosts+=sockets.equipped.size()/float(COUNT)
			modifiers+=used/float(COUNT)
		print("Profile ",skill," means ",mean," hosts ",hosts," orbs ",modifiers," bank ",wallet," orbs before leaders ",bosses)
	print("BALANCE CHECKS failures=",failures)
	Score.shutdown(1 if failures else 0)
