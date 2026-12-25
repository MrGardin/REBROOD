extends RefCounted
## IDs also index the art cells. The first six are the original approved sheet.
enum { SCOUT, FIN, HORN, HARE, SHELL, BELL, WING, RAY, PAIR, PULL, HUSH, CURL,
	DART, PINCH, POD, STAG, BEE, SPIDER, TIDE }
# Cell span in world units, HP, contact before armor, speed, XP, action interval.
const DATA := [
	[72, 80, 34, 91, 1, 0.0],
	[78, 75, 30, 128, 1, 3.1],
	[92, 135, 43, 80, 2, 4.1],
	[72, 75, 31, 120, 1, 2.8],
	[96, 170, 38, 73, 2, 5.6],
	[82, 90, 26, 86, 2, 3.8],
	[79, 85, 26, 105, 2, 4.8],
	[90, 105, 33, 115, 2, 4.3],
	[90, 112, 36, 92, 2, 0.0],
	[89, 143, 35, 88, 2, 5.2],
	[82, 105, 29, 85, 2, 6.2],
	[90, 126, 30, 76, 2, 4.4],
	[86, 116, 32, 109, 2, 5.4],
	[84, 110, 32, 143, 2, 4.6],
	[98, 163, 28, 71, 3, 6.4],
	[187, 880, 56, 97, 9, 3.6],
	[204, 2200, 64, 115, 13, 3.3],
	[220, 4300, 75, 96, 18, 3.0],
	[350, 8200, 87, 110, 30, 2.9],
]
# Each slot is a sustained population target. Support units are deliberately scarce.
const WAVES := [
	[SCOUT, SCOUT, SCOUT, SCOUT, SCOUT],
	[SCOUT, FIN, SCOUT, FIN, SCOUT],
	[SCOUT, HORN, FIN, SCOUT, HARE, SCOUT],
	[SCOUT, FIN, SCOUT, HARE, SCOUT],
	[FIN, BELL, SCOUT, HARE, HORN, SCOUT, BELL, FIN],
	[SCOUT, SHELL, HARE, BELL, FIN, SHELL, SCOUT, HORN, FIN],
	[FIN, PAIR, HORN, WING, BELL, SCOUT, HARE, PAIR, SHELL, SCOUT],
	[BELL, FIN, SHELL, SCOUT, HARE, FIN, HORN],
	[FIN, RAY, SCOUT, PULL, HARE, BELL, PAIR, FIN, HORN, WING, SHELL, SCOUT],
	[HORN, CURL, HARE, SHELL, FIN, BELL, SCOUT, PINCH, PAIR, FIN, HARE, BELL, SCOUT],
	[HARE, BELL, HUSH, HORN, SCOUT, PAIR, FIN, CURL, WING, SHELL, FIN, RAY, PINCH, SCOUT],
	[HARE, SHELL, SCOUT, FIN, BELL, PAIR, PULL, HORN, FIN, SCOUT],
	[SCOUT, DART, FIN, RAY, HORN, PAIR, BELL, SHELL, FIN, PULL, CURL, PINCH, HARE, WING, SCOUT, HORN],
	[FIN, POD, HARE, BELL, HORN, SCOUT, RAY, PAIR, DART, HUSH, SHELL, FIN, PINCH, CURL, HARE, FIN, SCOUT],
	[HARE, HORN, PULL, SCOUT, DART, FIN, RAY, WING, PAIR, SHELL, HUSH, BELL, POD, PINCH, CURL, FIN, HARE, SCOUT],
	[SCOUT, HARE, FIN, SHELL, HORN, BELL, FIN, PAIR, HARE, SCOUT]
]
const LEADERS := {4:STAG,8:BEE,12:SPIDER,16:TIDE}

static func hp(kind: int, wave: int) -> float:
	var level := maxf(0,wave-2)
	return roundf(DATA[kind][1]*(1.0 if kind>=STAG else 1.0+.05*level+.011*level*level))
