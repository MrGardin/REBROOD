extends RefCounted

const Art = preload("res://mutations/BroodArt.gd")
const DASH = 1
const SPIT = 2
const ARC = 4
const WAVE = 8
const MINE = 16
const TWIN = 32
const WELL = 64
const IDS = [&"dragonfly_egg", &"spit", &"artillery", &"shockwave", &"mines", &"twins", &"vortex"]

static func mask(items: Array) -> int:
	var bits := 0
	for item in items:
		var i := IDS.find(item.element_id)
		if i >= 0: bits |= 1 << i
	return bits

static func form(bits: int, base: Texture2D) -> Texture2D:
	# TWIN changes the spawn count separately. Preserve existing multi-form art
	# until its layers have been validated. Never change the combat mask.
	if bits==TWIN: return Art.unit(TWIN)
	bits &= ~TWIN
	if bits in Art.PILOT: return Art.unit(bits)
	var path := "res://mutations/forms/%03d.png" % bits
	return load(path) if bits and ResourceLoader.exists(path) else base
