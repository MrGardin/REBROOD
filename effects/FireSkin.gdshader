shader_type canvas_item;
render_mode unshaded;

uniform vec4 fire_tint : source_color = vec4(1.0, 0.34, 0.035, 0.96);
uniform float coverage : hint_range(0.05, 0.7) = 0.27;
uniform float effect_coverage : hint_range(0.10, 0.75) = 0.32;
uniform float flow_speed : hint_range(0.0, 4.0) = 0.30;
uniform float intensity : hint_range(0.2, 2.0) = 0.82;

varying vec4 vertex_tint;


float lobe(float x, float c, float r) {
	float q = (x - c) / r;
	return exp(-q * q);
}


void vertex() {
	vertex_tint = COLOR;
}


void fragment() {
	vec4 base = texture(TEXTURE, UV);
	vec2 p = UV;
	float t = TIME * flow_speed;

	// Геометрия шапки — та же, что в шейдере слизи.
	float x = p.x + 0.006 * sin(t + 4.0 * p.y);

	float edge = coverage
		+ 0.045 * cos(8.0 * x)
		+ 0.035 * sin(14.0 * x + 0.3 * sin(t));
	edge += 0.29 * lobe(x, 0.22, 0.060);
	edge += 0.12 * lobe(x, 0.53, 0.054);
	edge += 0.33 * lobe(x, 0.76, 0.087);

	float d = p.y - edge;
	float edge_aa = max(fwidth(d) * 0.57, 0.001);

	float coat = 1.0 - smoothstep(-edge_aa, edge_aa, d);
	float fill = 1.0 - smoothstep(
		-0.012 - edge_aa,
		-0.012 + edge_aa,
		d
	);

	// Процедурный рисунок лавы.
	vec2 lava_uv = UV * vec2(5.2, 5.2);

	float warp_x = sin(
		lava_uv.y * 0.72
		+ sin(lava_uv.x * 0.51 + t * 0.13) * 0.85
		+ t * 0.11
	);
	float warp_y = cos(
		lava_uv.x * 0.67
		+ sin(lava_uv.y * 0.48 - t * 0.10) * 0.80
		- t * 0.07
	);
	vec2 q = lava_uv + vec2(warp_x, warp_y) * 0.55;

	float wave_a = sin(
		q.x * 1.13
		+ sin(q.y * 0.92 + t * 0.12) * 0.72
	);
	float wave_b = cos(
		q.y * 1.28
		+ sin(q.x * 0.84 - t * 0.10) * 0.68
	);
	float wave_c = sin(
		(q.x + q.y) * 0.63
		+ cos((q.x - q.y) * 0.55 + t * 0.07) * 0.45
	);

	float field = 0.5
		+ wave_a * 0.22
		+ wave_b * 0.21
		+ wave_c * 0.08;

	float aa = max(fwidth(field) * 1.25, 0.002);

	float crust_ratio = clamp(
		(effect_coverage - 0.10) / 0.65,
		0.0,
		1.0
	);
	float crust_level = mix(0.42, 0.64, crust_ratio);

	float crust = smoothstep(
		crust_level - aa,
		crust_level + aa,
		field
	);
	float lava = 1.0 - crust;

	float molten_lip = smoothstep(
		crust_level - 0.090,
		crust_level - 0.055,
		field
	) * (1.0 - smoothstep(
		crust_level - 0.018,
		crust_level + 0.006,
		field
	));

	float crust_lip = smoothstep(
		crust_level + 0.004,
		crust_level + 0.022,
		field
	) * (1.0 - smoothstep(
		crust_level + 0.035,
		crust_level + 0.085,
		field
	));

	float pool = 0.5 + 0.25 * sin(
		q.x * 0.72
		+ sin(q.y * 0.66 + t * 0.06) * 0.75
		+ cos(q.y * 0.58 - q.x * 0.34)
	);
	float hot_pool = smoothstep(0.57, 0.82, pool) * lava;

	// Объёмный свет и тень на корке.
	vec2 gradient = vec2(dFdx(field), dFdy(field));
	vec2 edge_normal = normalize(gradient + vec2(0.00001));
	vec2 light_dir = normalize(vec2(-0.62, -0.78));
	float light_facing = max(dot(edge_normal, light_dir), 0.0);

	float rim_highlight = crust_lip * light_facing;
	float rim_shadow = crust_lip * (1.0 - light_facing);

	vec3 crust_color = vec3(0.075, 0.025, 0.026);
	crust_color = mix(
		crust_color,
		vec3(0.025, 0.010, 0.016),
		rim_shadow * 0.50
	);
	crust_color = mix(
		crust_color,
		vec3(0.30, 0.075, 0.025),
		rim_highlight * 0.72
	);

	vec3 lava_color = mix(
		vec3(0.68, 0.045, 0.012),
		vec3(1.0, 0.22, 0.018),
		smoothstep(0.25, 0.72, pool)
	);
	lava_color = mix(
		lava_color,
		vec3(1.0, 0.72, 0.22),
		hot_pool * 0.78
	);
	lava_color = mix(
		lava_color,
		vec3(1.0, 0.48, 0.075),
		molten_lip * 0.82
	);
	lava_color = mix(lava_color, fire_tint.rgb, 0.14);

	float pulse = 0.97 + 0.03 * sin(t * 1.6 + pool * 4.0);
	lava_color *= pulse;

	vec3 lava_surface = mix(crust_color, lava_color, lava);

	// Тонкий светящийся штрих вдоль мениска шапки.
	float meniscus_lip = (1.0 - smoothstep(
		0.003,
		0.015,
		abs(d + 0.044)
	)) * smoothstep(-0.3, 0.7, sin(18.0 * x));

	lava_surface = mix(
		lava_surface,
		vec3(1.0, 0.48, 0.075),
		meniscus_lip * 0.70
	);

	// Сохраняем тёмные черты и контуры исходного спрайта.
	float luminance = dot(base.rgb, vec3(0.299, 0.587, 0.114));
	float detail = smoothstep(0.035, 0.38, luminance);

	float effect_amount = fill
		* detail
		* intensity
		* fire_tint.a;

	vec3 body = mix(
		base.rgb,
		lava_surface,
		clamp(effect_amount, 0.0, 1.0)
	);

	// Используем ту же сглаженную границу маски, что и у шапки слизи.
	body = mix(base.rgb, body, coat);

	COLOR = vec4(body, base.a) * vertex_tint;
}