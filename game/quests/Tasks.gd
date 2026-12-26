extends RefCounted
enum {NECTAR, DUCK, CATCH, BROTHER, RAM, THIEF, COIL, LOOP, BUBBLE, GARDEN, FISH}
const B = preload("res://game/scripts/Balance.gd")
const MARKS := [40,41,42,43,44,45,46,47,48,49,50]
const FIRST := [0,3,5,1,4,5,10,9,4,4,4]
const LAST := [0,3,16,1,10,12,32,24,10,10,11]

static func goal(id: int, wave: int, mode: int) -> int:
	if id==NECTAR: return B.goal(wave,mode)
	var n := lerpf(FIRST[id],LAST[id],(wave-1)/15.)
	if id not in [DUCK,BROTHER]: n*=1.+.035*(mode-1)
	return roundi(n) if id in [DUCK,BROTHER,COIL] else maxi(1,roundi(n*.73))

static func progress(id: int, n: int, target: int) -> String:
	if id==NECTAR:
		return "%d%%"%clampi(floori(100.*n/maxi(target,1)),0,100)
	if n>=target: return LocaleManager.text("DONE")
	return "%d / %d" % [n,target]
