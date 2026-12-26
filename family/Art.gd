class_name RoyalArt
extends RefCounted
# Cut-outs in the two original print sheets. The gutters vary by illustration.
const R = preload("res://family/relics.png")
const S = preload("res://family/silk.png")
const BOXES = [
[26,27,188,195],[216,30,214,181],[440,32,186,192],[645,31,188,194],[840,42,201,179],[1048,24,186,203],
[18,244,196,196],[227,238,189,204],[419,249,223,190],[644,247,180,186],[845,238,190,205],[1052,229,177,216],
[5,455,208,187],[215,465,221,165],[445,445,189,205],[641,445,179,201],[830,453,222,183],[1067,447,162,201],
[12,652,201,193],[220,656,190,187],[417,658,226,183],[650,654,174,192],[843,655,193,185],[1041,653,207,188],
[8,857,202,182],[210,850,196,187],[393,864,258,151],[621,855,228,185],[852,853,181,184],[1069,847,163,191],
[11,1044,196,186],[218,1052,200,180],[429,1053,204,181],[636,1058,197,169],[852,1041,168,202],[1031,1054,214,165],
[13,62,201,122],[216,33,203,177],[421,30,209,179],[629,65,203,117],[834,75,201,104],[1038,58,208,138],
[11,291,203,88],[218,247,205,179],[426,269,192,118],[622,260,206,146],[829,223,201,200],[1058,234,174,193],
[13,444,196,172],[215,450,195,167],[420,435,206,191],[637,452,180,170],[833,452,200,171],[1040,462,199,151],
[7,657,211,158],[229,638,189,189],[422,650,205,159],[637,643,177,188],[846,640,171,193],[1053,642,177,190],
[9,866,207,145],[234,894,169,103],[413,848,215,173],[631,849,192,175],[838,854,192,161],[1052,849,184,178],
[7,1071,206,139],[216,1034,197,199],[415,1042,211,190],[631,1045,201,183],[850,1054,171,168],[1046,1046,199,174]]
static var cache := {}
static func get_pic(id:int) -> Texture2D:
	if id<0: return preload("res://art/shop/glint.svg")
	if cache.has(id): return cache[id]
	if id>=72:
		return [preload("res://family/helix.svg"),preload("res://family/bud.svg"),preload("res://family/feelers.svg"),preload("res://family/skitter.svg"),preload("res://family/snout.svg")][id-72]
	var rect:Array=BOXES[id]
	var a:=AtlasTexture.new()
	a.atlas=R if id<36 else S
	a.region=Rect2(rect[0],rect[1],rect[2],rect[3])
	a.filter_clip=true
	cache[id]=a
	return a

static func piece(parent:Node, id:int, pos:Vector2, width:float) -> Sprite2D:
	var s:=Sprite2D.new()
	s.texture=get_pic(id)
	s.position=pos
	s.scale=Vector2.ONE*width/s.texture.get_width()
	parent.add_child(s)
	return s
