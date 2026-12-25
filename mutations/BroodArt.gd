extends RefCounted
## One shared 500px board. Rear membranes, the common skin and foreground
## organs are blended once per supported mask. Combat and UI share the result.
const LARVA := preload("res://art/units/zergs/grublet.png")
const EGG := preload("res://art/brood/egg.svg")
const REAR := {
	1:preload("res://art/brood/swift_rear.svg"),
	2:preload("res://art/brood/venom_rear.svg"),
	8:preload("res://art/brood/echo_rear.svg")
}
const FRONT := {
	1:preload("res://art/brood/swift.svg"),
	2:preload("res://art/brood/venom.svg"),
	4:preload("res://art/brood/mortar.svg"),
	8:preload("res://art/brood/echo.svg"),
	16:preload("res://art/brood/broodmine.svg"),
	32:preload("res://art/brood/bond.svg"),
	64:preload("res://art/brood/maelstrom.svg")
}
# From the far side towards the viewer. The jet belongs in front of wings.
const ORDER := [2,1,4,8,16,32,64]
const PILOT := [1,2,4,8,16,32,64,3]
static var cache := {}
static var pair: Texture2D

static func _read(tex: Texture2D) -> Image:
	var img := tex.get_image().duplicate() as Image
	if img.is_compressed(): img.decompress()
	if img.has_mipmaps(): img.clear_mipmaps()
	img.convert(Image.FORMAT_RGBA8)
	return img

static func _place(board: Image, part: Image, pos := Vector2i.ZERO) -> void:
	board.blend_rect(part,Rect2i(Vector2i.ZERO,part.get_size()),pos)

static func _finish(board: Image) -> Texture2D:
	board.fix_alpha_edges()
	board.generate_mipmaps()
	return ImageTexture.create_from_image(board)

static func unit(mask: int) -> Texture2D:
	if mask==0: return LARVA
	if cache.has(mask): return cache[mask]
	var board := Image.create(500,500,false,Image.FORMAT_RGBA8)
	for bit in ORDER:
		if mask & bit and REAR.has(bit): _place(board,_read(REAR[bit]))
	_place(board,_read(LARVA))
	for bit in ORDER:
		if mask & bit: _place(board,_read(FRONT[bit]))
	# Silhouette and grounding are independent of the attack hitbox.
	if mask & 1 or mask in [8,16,64]:
		var box := Rect2i(0,29,500,431)
		if mask==8: box = Rect2i(27,-13,445,514)
		if mask==16: box = Rect2i(-2,45,504,442)
		if mask==64: box = Rect2i(35,1,430,492)
		board.resize(box.size.x,box.size.y,Image.INTERPOLATE_LANCZOS)
		var fitted := Image.create(500,500,false,Image.FORMAT_RGBA8)
		fitted.blit_rect(board,Rect2i(Vector2i.ZERO,box.size),box.position)
		board = fitted
	cache[mask] = _finish(board)
	return cache[mask]

static func portrait(mask: int) -> Texture2D:
	# The UI shows both hatchlings. Combat uses a single skin per summon.
	if mask!=32: return unit(mask)
	if pair==null:
		var board := Image.create(500,500,false,Image.FORMAT_RGBA8)
		var baby := _read(unit(32))
		baby.resize(288,288,Image.INTERPOLATE_LANCZOS)
		_place(board,baby,Vector2i(207,29))
		baby.flip_x()
		_place(board,baby,Vector2i(4,175))
		pair = _finish(board)
	return pair

static func shell(mask: int) -> Image:
	var board := _read(EGG)
	var baby := _read(portrait(mask))
	baby.resize(316,316,Image.INTERPOLATE_LANCZOS)
	_place(board,baby,Vector2i(92,94))
	return board
