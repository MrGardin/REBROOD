extends RefCounted
## Shared tuning for the difficulty board, combat, shop and receipts.
const HP := [100,110,122,136,152,170]
const HIT := [100,107,115,124,134,145]
const SPEED := [100,102,104,106,108,110]
const NECTAR_LIMIT := 4
const MAX_BANK := 99
const START := 4
const ORB := [2,3,5,7]

static func goal(wave: int, level: int) -> int:
	return 60 + roundi(16.0*(wave-1)/15.) + 2*(level-1)

static func cost(record: Dictionary) -> int:
	return ORB[record.tier] if record.kind=="gain" else [2,4,5,7,3,0][record.tier]

static func unlock(count: int) -> int:
	return count+1

static func income(wave: int, bank: int, kills: int, fraction: float, quest: bool) -> Dictionary:
	var step := 1+floori((wave-1)/4.)
	var hp := clampi(floori(fraction*100.0+.00001),0,100)
	var hunt := mini(5,floori(kills/float(step)))
	var guard := floori(hp/25.0)
	var interest := mini(3,floori(bank/10.))
	var task := 2 if quest else 0
	var gross := 3+hunt+guard+interest+task
	return {"wave":wave,"kills":kills,"hp":hp,"hunt":hunt,"guard":guard,"interest":interest,
		"task":task,"bank":bank,"gross":gross,"net":mini(MAX_BANK-bank,gross)}
