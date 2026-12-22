class_name HUDFactory
extends RefCounted
## Фабрика ресурсов HUD: шрифты, стили, метки, частицы, процедурные иконки.
## Всё, что «создаёт объекты», живёт здесь — чтобы билдеры панелей были чистыми.

static var _font: FontFile = null
static var _font_loaded: bool = false


# ------------------------------------------------------------
#  ШРИФТ
# ------------------------------------------------------------

static func get_font() -> FontFile:
	if not _font_loaded:
		_font_loaded = true
		if ResourceLoader.exists(HUDTheme.FONT_PATH):
			_font = load(HUDTheme.FONT_PATH) as FontFile
	return _font


static func style_label(lbl: Control, size_px: int, color: Color, outline: int = 5) -> void:
	var f := get_font()
	if f != null:
		lbl.add_theme_font_override("font", f)
	lbl.add_theme_font_size_override("font_size", size_px)
	lbl.add_theme_color_override("font_color", color)
	lbl.add_theme_color_override("font_outline_color", HUDTheme.COL_OUTLINE)
	lbl.add_theme_constant_override("outline_size", outline)
	lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.55))
	lbl.add_theme_constant_override("shadow_offset_x", 2)
	lbl.add_theme_constant_override("shadow_offset_y", 2)


static func make_label(text: String, size_px: int, color: Color, outline: int = 5) -> Label:
	var lbl := Label.new()
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.text = text
	style_label(lbl, size_px, color, outline)
	return lbl


# ------------------------------------------------------------
#  СТИЛИ
# ------------------------------------------------------------

## Тёмный фон трека БЕЗ рамки — на нём обрезается заливка.
static func make_track_style(track_color: Color, h: float) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = track_color
	s.set_corner_radius_all(int(h * 0.5))
	s.shadow_color = Color(0, 0, 0, 0.45)
	s.shadow_size = 3
	return s


## Чёрная рамка (прозрачный фон) — рисуется ПОВЕРХ заливки.
static func make_border_style(h: float, border: int = 4) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0, 0, 0, 0)
	s.border_color = HUDTheme.COL_BORDER
	s.set_border_width_all(border)
	s.set_corner_radius_all(int(h * 0.5))
	s.shadow_color = Color(0, 0, 0, 0.05)
	s.shadow_size = 6
	s.shadow_offset = Vector2(0, 3)
	return s


## Пустой стиль-обёртка панели (только отступы, без фона/рамки).
static func make_transparent_style() -> StyleBoxEmpty:
	var s := StyleBoxEmpty.new()
	s.content_margin_left = 6
	s.content_margin_right = 6
	s.content_margin_top = 4
	s.content_margin_bottom = 4
	return s


# ------------------------------------------------------------
#  МАТЕРИАЛ ЗАЛИВКИ
# ------------------------------------------------------------

static func make_fill_mat(a: Color, b: Color, aspect: float) -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = HUDTheme.FILL_SHADER
	var mat := ShaderMaterial.new()
	mat.shader = sh
	mat.set_shader_parameter("col_a", a)
	mat.set_shader_parameter("col_b", b)
	mat.set_shader_parameter("fill", 1.0)
	mat.set_shader_parameter("shine_pos", -0.4)
	mat.set_shader_parameter("flash", 0.0)
	mat.set_shader_parameter("aspect", aspect)
	return mat


# ------------------------------------------------------------
#  ЧАСТИЦЫ
# ------------------------------------------------------------

static func make_dot_texture(size: int) -> ImageTexture:
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var cen := (size - 1) * 0.5
	for y in size:
		for x in size:
			var d := Vector2(x - cen, y - cen).length() / (size * 0.5)
			var a: float = clampf(1.0 - d, 0.0, 1.0)
			img.set_pixel(x, y, Color(1, 1, 1, a * a))
	return ImageTexture.create_from_image(img)


static func make_spark_particles(color: Color, amount: int) -> GPUParticles2D:
	var p := GPUParticles2D.new()
	p.amount = amount
	p.lifetime = 0.5
	p.one_shot = true
	p.emitting = false
	p.explosiveness = 0.9
	p.local_coords = true

	var mat := ParticleProcessMaterial.new()
	mat.direction = Vector3(0, -1, 0)
	mat.spread = 55.0
	mat.gravity = Vector3(0, 320, 0)
	mat.initial_velocity_min = 60.0
	mat.initial_velocity_max = 180.0
	mat.scale_min = 1.5
	mat.scale_max = 3.0
	var ramp := Gradient.new()
	ramp.set_color(0, Color(color.r, color.g, color.b, 1.0))
	ramp.set_color(1, Color(color.r, color.g, color.b, 0.0))
	var gt := GradientTexture1D.new()
	gt.gradient = ramp
	mat.color_ramp = gt
	p.process_material = mat
	p.texture = make_dot_texture(6)
	return p


static func make_burst_particles(color: Color, amount: int) -> GPUParticles2D:
	var p := GPUParticles2D.new()
	p.amount = amount
	p.lifetime = 0.9
	p.one_shot = true
	p.emitting = false
	p.explosiveness = 1.0
	p.local_coords = false

	var mat := ParticleProcessMaterial.new()
	mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	mat.emission_sphere_radius = 8.0
	mat.spread = 180.0
	mat.gravity = Vector3(0, 130, 0)
	mat.initial_velocity_min = 120.0
	mat.initial_velocity_max = 300.0
	mat.scale_min = 2.0
	mat.scale_max = 4.5
	var ramp := Gradient.new()
	ramp.set_color(0, Color(color.r, color.g, color.b, 1.0))
	ramp.add_point(0.4, Color(1.0, 0.95, 0.7, 1.0))
	ramp.set_color(1, Color(color.r, color.g, color.b, 0.0))
	var gt := GradientTexture1D.new()
	gt.gradient = ramp
	mat.color_ramp = gt
	p.process_material = mat
	p.texture = make_dot_texture(8)
	return p


# ------------------------------------------------------------
#  ИКОНКИ: загрузка из путей или процедурный fallback
# ------------------------------------------------------------

static func load_icon(paths: Array[String]) -> Texture2D:
	for p in paths:
		if ResourceLoader.exists(p):
			var tex := load(p) as Texture2D
			if tex != null:
				return tex
	return null


static func make_fallback_gem(size: int) -> ImageTexture:
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var cen := (size - 1) * 0.5
	var r := size * 0.42
	for y in size:
		for x in size:
			var px := (x - cen)
			var py := (y - cen)
			var ax: float = absf(px)
			var ay: float = absf(py)
			var hex: float = maxf(ax * 0.866 + ay * 0.5, ay)
			if hex <= r:
				var t: float = clampf(1.0 - (py + r) / (2.0 * r), 0.0, 1.0)
				var c := HUDTheme.COL_COINS.lerp(Color(0.28, 0.55, 0.26, 1.0), t)
				if px - py > r * 0.2 and px - py < r * 0.7:
					c = c.lerp(Color(1, 1, 1, 1), 0.35)
				if hex > r - 3.0:
					c = c.lerp(HUDTheme.COL_COINS.lightened(0.3), 0.6)
				img.set_pixel(x, y, c)
			else:
				img.set_pixel(x, y, Color(0, 0, 0, 0))
	return ImageTexture.create_from_image(img)


static func make_fallback_bug(size: int) -> ImageTexture:
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var cen := (size - 1) * 0.5
	var r := size * 0.40
	for y in size:
		for x in size:
			var px := (x - cen)
			var py := (y - cen)
			var d := Vector2(px, py).length()
			if d <= r:
				var t: float = clampf((py + r) / (2.0 * r), 0.0, 1.0)
				var c := HUDTheme.COL_POP.lerp(Color(0.30, 0.42, 0.62, 1.0), t)
				if px - py > -r * 0.5 and px - py < 0.0:
					c = c.lerp(Color(1, 1, 1, 1), 0.30)
				if d > r - 3.0:
					c = c.lerp(HUDTheme.COL_POP.darkened(0.35), 0.7)
				img.set_pixel(x, y, c)
			else:
				img.set_pixel(x, y, Color(0, 0, 0, 0))
	return ImageTexture.create_from_image(img)
