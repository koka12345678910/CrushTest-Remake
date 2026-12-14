shader_type canvas_item;
// Мягкий неровный край плоской картинки на земле (посадки с листа фермы):
// к краю участка альфа уходит в ноль по рваной кромке, без прямого шва.
// region — участок листа в UV текстуры (x, y, w, h), fade — ширина перехода
// (доля участка), wobble — сила рваности края.

uniform vec4 region = vec4(0.0, 0.0, 1.0, 1.0);
uniform float fade = 0.12;
uniform float wobble = 0.06;

vec2 hash22(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.xx + p3.yz) * p3.zy);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash22(i).x, hash22(i + vec2(1.0, 0.0)).x, u.x),
			mix(hash22(i + vec2(0.0, 1.0)).x, hash22(i + vec2(1.0, 1.0)).x, u.x), u.y);
}

void fragment() {
	// COLOR здесь уже содержит цвет текстуры — меняем только прозрачность
	vec2 l = (UV - region.xy) / region.zw;
	float e = min(min(l.x, 1.0 - l.x), min(l.y, 1.0 - l.y));
	float n = vnoise(l * 18.0) * 0.6 + vnoise(l * 47.0 + 3.0) * 0.4;
	COLOR.a *= smoothstep(0.0, fade, e - (n - 0.5) * wobble * 2.0 - wobble * 0.3);
}
