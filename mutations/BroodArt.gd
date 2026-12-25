extends RefCounted
## The combat mask never changes. Only the picture shared by both siblings
## drops the twin flag. A pure twin has its own single hatchling cutout.
const LARVA := preload("res://art/units/zergs/grublet.png")
const EGG := preload("res://art/hatchlings/shell.png")
const PAIR := preload("res://art/hatchlings/twins.png")
const PILOT := [1,2,4,8,16,32,64,3]
static var cache := {}
static var pairs := {}

static func key(mask: int) -> int:
	return 32 if mask==32 else mask & 95

static func unit(mask: int) -> Texture2D:
	var id := key(mask)
	if not id: return LARVA
	if not cache.has(id):
		cache[id] = load("res://mutations/forms/%03d.png" % id)
	return cache[id]

static func _read(tex: Texture2D) -> Image:
	var img := tex.get_image().duplicate() as Image
	if img.is_compressed(): img.decompress()
	if img.has_mipmaps(): img.clear_mipmaps()
	img.convert(Image.FORMAT_RGBA8)
	return img

static func portrait(mask: int) -> Texture2D:
	if mask==32: return PAIR
	if not (mask & 32): return unit(mask)
	if not pairs.has(mask):
		var board := Image.create(500,500,false,Image.FORMAT_RGBA8)
		var baby := _read(unit(mask))
		baby.resize(283,283,Image.INTERPOLATE_LANCZOS)
		board.blend_rect(baby,Rect2i(0,0,283,283),Vector2i(215,65))
		baby.flip_x()
		board.blend_rect(baby,Rect2i(0,0,283,283),Vector2i(2,140))
		board.fix_alpha_edges()
		board.generate_mipmaps()
		pairs[mask] = ImageTexture.create_from_image(board)
	return pairs[mask]

static func shell(mask: int) -> Image:
	var board := _read(EGG)
	board.resize(500,500,Image.INTERPOLATE_LANCZOS)
	var baby := _read(portrait(mask))
	var side := 386 if mask in [16,32] else 338
	baby.resize(side,side,Image.INTERPOLATE_LANCZOS)
	var pos := Vector2i(250,262)-Vector2i(side,side)/2
	board.blend_rect(baby,Rect2i(Vector2i.ZERO,baby.get_size()),pos)
	board.fix_alpha_edges()
	return board
