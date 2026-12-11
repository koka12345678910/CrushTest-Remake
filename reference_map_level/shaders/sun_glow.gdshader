shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
// Рассвет и закат: тёплое сияние со стороны солнца, прохладная синева с
// другой и мягкие косые лучи. Один проход без копии экрана — работает и на
// низких настройках. Силу и цвет ведёт scripts/sun_glow.gd.

uniform vec4 warm : source_color = vec4(1.0, 0.55, 0.28, 1.0);
uniform vec4 cool : source_color = vec4(0.16, 0.08, 0.34, 1.0);
// -1 — солнце слева, +1 — справа
uniform float side = 1.0;
uniform float strength : hint_range(0.0, 1.0) = 0.0;
uniform float aspect = 1.78;
// Сдвиг камеры по x: лучи не приклеены к экрану
uniform float cam_x = 0.0;

void fragment() {
	vec2 uv = SCREEN_UV;
	float x = side > 0.0 ? uv.x : 1.0 - uv.x;
	// Источник — за верхним углом кадра со стороны солнца
	vec2 d = vec2((1.12 - x) * aspect, uv.y + 0.18);
	float dist = length(d);
	float glow = exp(-dist * 1.35);
	float wide = exp(-dist * 0.6);
	// Лучи расходятся от источника
	float ang = atan(d.y, d.x) + cam_x * 0.00006 * side;
	float rays = sin(ang * 19.0 + TIME * 0.07) * 0.5 + sin(ang * 33.0 - TIME * 0.05 + 1.7) * 0.3
		+ sin(ang * 8.0 + TIME * 0.03 + 4.0) * 0.4;
	rays = smoothstep(0.25, 1.0, rays) * smoothstep(0.15, 0.55, dist) * exp(-dist * 0.75);
	// Только у самого источника: ровная засветка поверх домов их обесцвечивает
	vec3 add = warm.rgb * (glow * glow * 0.3 + rays * 0.09) * strength;
	float shade = smoothstep(0.25, 1.25, 1.0 - x + uv.y * 0.25) * 0.2 * strength;
	COLOR = vec4(add + cool.rgb * shade, shade);
}
