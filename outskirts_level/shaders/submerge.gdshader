shader_type canvas_item;
// Вещь, ушедшая в трясину: нижняя часть картинки (depth — доля высоты
// участка) уходит под воду — темнеет к цвету воды и почти исчезает; линия
// воды неровная, у кромки — слабый блик. region — участок листа в UV
// текстуры (x, y, w, h).

uniform vec4 region = vec4(0.0, 0.0, 1.0, 1.0);
uniform float depth = 0.35;
uniform vec4 water_col : source_color = vec4(0.04, 0.06, 0.08, 1.0);

float hash(float x) {
	return fract(sin(x * 127.1) * 43758.5453);
}

float vnoise(float x) {
	float i = floor(x);
	float f = fract(x);
	return mix(hash(i), hash(i + 1.0), f * f * (3.0 - 2.0 * f));
}

void fragment() {
	vec2 l = (UV - region.xy) / region.zw;
	float wl = 1.0 - depth + (vnoise(l.x * 9.0) - 0.5) * 0.06 + sin(l.x * 37.0) * 0.006;
	float under = smoothstep(wl - 0.01, wl + 0.05, l.y);
	vec3 c = mix(COLOR.rgb, water_col.rgb, under * 0.75);
	float edge = 1.0 - smoothstep(0.0, 0.012, abs(l.y - wl));
	c = mix(c, vec3(0.32, 0.38, 0.44), edge * 0.35);
	COLOR = vec4(c, COLOR.a * mix(1.0, 0.12, under));
}
