extends Node
const MS := preload("res://shop/modifiers/MutationSockets.gd")
var failures := 0
func _ready() -> void:
	await get_tree().process_frame
	seed(114542)
	for wave in [1,8,16]:
		var buckets := [0,0,0,0]
		for i in 50000:
			var record := MS.prize(wave)
			buckets[record.tier]+=1
			if record.value!=MS.STEP[MS.PARAMETERS.find(record.parameter)]*(record.tier+1): failures+=1
		if buckets.min()==0 or absf(buckets[3]/50000.0-MS.jackpot_odds(wave))>.006: failures+=1
		print("Machine ",wave," ",buckets)
	for bonus in [false,true]:
		var means := Vector4.ZERO
		var highs := Vector4.ZERO
		for n in 500:
			RunSession.start_new_run()
			var sockets := RunSession.mutation_sockets
			sockets.equipped.clear()
			var used := 0
			for wave in range(1,16):
				RunSession.finish_wave(wave,RunSession.get_queen_snapshot())
				# One new host per wave up to eight. Fill free sockets without rerolls.
				for i in (6 if bonus else 3):
					if used>=mini(8,wave)*5: break
					var key := StringName(str(floori(used/5.0)))
					if not sockets.attachments.has(key):
						sockets.equipped.append(key)
						sockets.attachments[key]={}
					sockets.attachments[key][used%5] = MS.prize(wave) if i<3 and bonus else MS.roll(wave)
					used+=1
				RunSession.settle_shop()
				RunSession.continue_from_shop()
			var result := MS.current()
			for i in 4:
				var k: StringName=MS.PARAMETERS[i]
				var value: int=result[k]
				if value>MS.CAPS[k] or not result[k] is int: failures+=1
				means[i]+=value*.002
				highs[i]=maxf(value,highs[i])
		print("Quest=",bonus," wave 16 mean ",means," max ",highs)
	print("BALANCE failures=",failures)
	Score.shutdown(1 if failures else 0)
