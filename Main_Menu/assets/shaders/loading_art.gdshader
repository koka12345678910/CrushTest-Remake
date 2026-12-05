shader_type canvas_item;

// Арт экрана загрузки (SceneLoader.gd). Картинка ~1670 px растягивается на
// экран и выглядела мыльной и плоской:
//   - sharpen: нерезкая маска на 1 пиксель — возвращает мелкую детализацию;
//   - clarity: контраст на радиусе в несколько пикселей — объём у камня,
//     скал, домов, облаков;
//   - тональная кривая: глубже тени, чуть плотнее середина — картинка
//     перестаёт быть «серой»;
//   - глубина: ближний план (низ кадра) — полная резкость и контраст, дальний
//     (верх) — мягче и чуть в холодной дымке; яркие огни (костёр, пожар,
//     луна) мягко светятся.

uniform float sharpen : hint_range(0.0, 3.0) = 0.9;
uniform float clarity : hint_range(0.0, 1.5) = 0.45;
uniform float clarity_px = 5.0;
// S-кривая: 0 — как есть
uniform float contrast : hint_range(0.0, 1.0) = 0.22;
// Насыщенность: 1 — как есть
uniform float saturation : hint_range(0.0, 2.0) = 1.08;
// Холодная дымка на дальнем плане
uniform vec3 haze_color : source_color = vec3(0.2, 0.24, 0.3);
uniform float haze : hint_range(0.0, 1.0) = 0.12;
// Свечение ярких мест
uniform float glow : hint_range(0.0, 2.0) = 0.5;
uniform float glow_px = 14.0;
uniform float glow_threshold : hint_range(0.0, 1.0) = 0.55;

vec3 blur8(sampler2D tex, vec2 uv, vec2 r) {
	vec3 s = texture(tex, uv + vec2(r.x, 0.0)).rgb;
	s += texture(tex, uv - vec2(r.x, 0.0)).rgb;
	s += texture(tex, uv + vec2(0.0, r.y)).rgb;
	s += texture(tex, uv - vec2(0.0, r.y)).rgb;
	s += texture(tex, uv + r * 0.7).rgb;
	s += texture(tex, uv - r * 0.7).rgb;
	s += texture(tex, uv + vec2(r.x, -r.y) * 0.7).rgb;
	s += texture(tex, uv + vec2(-r.x, r.y) * 0.7).rgb;
	return s * 0.125;
}

vec3 bright(vec3 c) {
	float l = max(max(c.r, c.g), c.b);
	return c * smoothstep(glow_threshold, 1.0, l);
}

void fragment() {
	vec2 px = TEXTURE_PIXEL_SIZE;
	vec3 c = texture(TEXTURE, UV).rgb;

	// Ближний план — внизу кадра: там резкость и объём сильнее
	float near = smoothstep(0.25, 0.85, UV.y);
	float depth_k = mix(0.55, 1.0, near);

	vec3 n = texture(TEXTURE, UV + vec2(px.x, 0.0)).rgb + texture(TEXTURE, UV - vec2(px.x, 0.0)).rgb
		+ texture(TEXTURE, UV + vec2(0.0, px.y)).rgb + texture(TEXTURE, UV - vec2(0.0, px.y)).rgb;
	vec3 col = c + (c - n * 0.25) * sharpen * depth_k;
	col += (c - blur8(TEXTURE, UV, px * clarity_px)) * clarity * depth_k;

	// Тональная кривая (S) и насыщенность
	col = clamp(col, 0.0, 1.0);
	col = mix(col, col * col * (3.0 - 2.0 * col), contrast);
	float l = dot(col, vec3(0.299, 0.587, 0.114));
	col = mix(vec3(l), col, saturation);

	// Дальний план — в лёгкой холодной дымке
	col = mix(col, haze_color, (1.0 - near) * haze * (1.0 - smoothstep(0.35, 0.8, l)));

	// Свечение огней и луны (два радиуса — мягкий ореол)
	vec3 g = bright(blur8(TEXTURE, UV, px * glow_px)) * 0.6 + bright(blur8(TEXTURE, UV, px * glow_px * 2.2)) * 0.4;
	col += g * glow;

	COLOR = vec4(clamp(col, 0.0, 1.0), 1.0);
}
