extends RefCounted
const FLAGS = {&"fire":1,&"slime":2,&"curse":4,&"spark":8,&"nectar":16,&"web":32}
static var cache := {}
static func blend(items: Array) -> Material:
	var bits := 0
	for item in items: bits |= int(FLAGS.get(item.element_id,0))
	if bits == 0: return null
	if not cache.has(bits): cache[bits] = make(bits)
	return cache[bits]

static func make(bits: int) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://effects/Infusion.gdshader")
	mat.set_shader_parameter("traits",bits)
	return mat
