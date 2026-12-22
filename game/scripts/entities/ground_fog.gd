extends Node2D
class_name GroundFog

## Атмосферный туман: объёмный шейдер (domain-warp FBM).
## Только шейдерный слой с живым движением (ветром). Частицы убраны.
## Ставится ПОСЛЕ земли и ПЕРЕД юнитами.

# --- Общая область ---
@export var fog_size: Vector2 = Vector2(4000, 4000)

# --- Базовый шейдерный слой ---
@export var fog_color: Color = Color(0.82, 0.85, 0.90, 1.0)   # белёсый
@export var fog_color_shadow: Color = Color(0.45, 0.48, 0.58, 1.0) # тени клубов
@export_range(0.0, 1.0) var density: float = 0.55
@export var drift_speed: float = 0.018        # скорость движения тумана (ветер)
@export var noise_scale: float = 2.2
@export_range(0.0, 1.0) var edge_low: float = 0.30
@export_range(0.0, 1.0) var edge_high: float = 0.80

# --- Плавное появление/исчезновение всего тумана ---
@export_group("Fade")
## Автоматически плавно проявлять туман при старте сцены.
@export var fade_in_on_start: bool = true
## Длительность появления тумана (сек).
@export var fade_in_duration: float = 3.0
## Длительность исчезновения тумана (сек).
@export var fade_out_duration: float = 3.0

@export var debug_solid: bool = false

var _sprite: Sprite2D = null
var _mat: ShaderMaterial = null
var _fade_tween: Tween = null


func _ready() -> void:
	z_index = -3998
	z_as_relative = false

	_build_base_layer()

	# Плавное проявление при старте.
	if fade_in_on_start and not debug_solid:
		modulate.a = 0.0            # начинаем полностью прозрачными
		fade_in(fade_in_duration)
	else:
		modulate.a = 1.0

	print("[GroundFog] ready. pos=", global_position,
		" z=", z_index, " fade_in=", fade_in_on_start)


# ============================================================
#  Объёмный шейдерный туман (единственный слой)
# ============================================================
func _build_base_layer() -> void:
	_sprite = Sprite2D.new()
	_sprite.name = "FogBase"
	var img: Image = Image.create(1, 1, false, Image.FORMAT_RGBA8)
	img.fill(Color.WHITE)
	_sprite.texture = ImageTexture.create_from_image(img)
	_sprite.centered = true
	_sprite.scale = fog_size
	_sprite.position = Vector2.ZERO

	if debug_solid:
		_sprite.modulate = Color(1, 0, 0, 0.5)
	else:
		_mat = _make_base_material()
		_sprite.material = _mat

	add_child(_sprite)


func _make_base_material() -> ShaderMaterial:
	var shader: Shader = Shader.new()
	shader.code = """
shader_type canvas_item;
render_mode blend_mix;

uniform vec4 fog_color : source_color = vec4(0.82, 0.85, 0.90, 1.0);
uniform vec4 fog_shadow : source_color = vec4(0.45, 0.48, 0.58, 1.0);
uniform float density : hint_range(0.0, 1.0) = 0.55;
uniform float speed = 0.018;
uniform float scale = 2.2;
uniform float edge_low = 0.30;
uniform float edge_high = 0.80;

vec2 hash(vec2 p) {
	p = vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)));
	return -1.0 + 2.0 * fract(sin(p) * 43758.5453123);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(dot(hash(i + vec2(0.0, 0.0)), f - vec2(0.0, 0.0)),
	               dot(hash(i + vec2(1.0, 0.0)), f - vec2(1.0, 0.0)), u.x),
	           mix(dot(hash(i + vec2(0.0, 1.0)), f - vec2(0.0, 1.0)),
	               dot(hash(i + vec2(1.0, 1.0)), f - vec2(1.0, 1.0)), u.x), u.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 6; i++) {
		v += a * noise(p);
		p = p * 2.02 + vec2(11.7, 3.1);
		a *= 0.5;
	}
	return v;
}

void fragment() {
	vec2 uv = UV * scale;
	float t = TIME * speed;

	// --- Domain warping: искажаем координаты вторым шумом ---
	// Именно это даёт живое движение тумана (ветер).
	vec2 q = vec2(fbm(uv + vec2(0.0, t)),
	              fbm(uv + vec2(5.2, 1.3 - t)));
	vec2 r = vec2(fbm(uv + 4.0 * q + vec2(1.7 - t * 0.5, 9.2)),
	              fbm(uv + 4.0 * q + vec2(8.3, 2.8 + t * 0.5)));
	float n = fbm(uv + 4.0 * r);
	n = clamp(n * 0.5 + 0.5, 0.0, 1.0);

	float d = smoothstep(edge_low, edge_high, n) * density;

	float shade = clamp((r.x + r.y) * 0.5 + 0.5, 0.0, 1.0);
	vec3 col = mix(fog_shadow.rgb, fog_color.rgb, smoothstep(0.3, 0.9, shade));
	col += fog_color.rgb * pow(n, 3.0) * 0.25;

	// COLOR.a домножается на modulate узла (общий фейд) движком автоматически.
	COLOR = vec4(col, d);
}
"""
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = shader
	mat.set_shader_parameter("fog_color", fog_color)
	mat.set_shader_parameter("fog_shadow", fog_color_shadow)
	mat.set_shader_parameter("density", density)
	mat.set_shader_parameter("speed", drift_speed)
	mat.set_shader_parameter("scale", noise_scale)
	mat.set_shader_parameter("edge_low", edge_low)
	mat.set_shader_parameter("edge_high", edge_high)
	return mat


# ============================================================
#  ПЛАВНОЕ ПОЯВЛЕНИЕ / ИСЧЕЗНОВЕНИЕ (весь туман целиком)
# ============================================================

## Плавно проявить туман до полной видимости.
func fade_in(duration: float = -1.0) -> void:
	var d: float = duration if duration >= 0.0 else fade_in_duration
	_start_fade(1.0, d)

## Плавно растворить туман до полной прозрачности.
func fade_out(duration: float = -1.0) -> void:
	var d: float = duration if duration >= 0.0 else fade_out_duration
	_start_fade(0.0, d)

## Плавно перейти к произвольной прозрачности (0..1).
func fade_to(target_alpha: float, duration: float = 1.5) -> void:
	_start_fade(clamp(target_alpha, 0.0, 1.0), duration)


func _start_fade(target_a: float, duration: float, on_done: Callable = Callable()) -> void:
	# Гасим прошлый твин, чтобы фейды не конфликтовали.
	if _fade_tween != null and _fade_tween.is_valid():
		_fade_tween.kill()

	if duration <= 0.0:
		modulate.a = target_a
		if on_done.is_valid():
			on_done.call()
		return

	_fade_tween = create_tween()
	_fade_tween.set_trans(Tween.TRANS_SINE)     # мягкое ускорение/замедление
	_fade_tween.set_ease(Tween.EASE_IN_OUT)
	_fade_tween.tween_property(self, "modulate:a", target_a, duration)
	if on_done.is_valid():
		_fade_tween.finished.connect(on_done, CONNECT_ONE_SHOT)


# ============================================================
#  Публичные сеттеры (рантайм)
# ============================================================
func set_density(v: float) -> void:
	density = v
	if _mat != null:
		_mat.set_shader_parameter("density", v)

func set_fog_color(c: Color) -> void:
	fog_color = c
	if _mat != null:
		_mat.set_shader_parameter("fog_color", c)

func set_wind(speed: float) -> void:
	## Живой ветер: меняет скорость движения шейдерного тумана.
	drift_speed = speed * 0.001
	if _mat != null:
		_mat.set_shader_parameter("speed", drift_speed)
