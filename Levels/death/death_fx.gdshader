shader_type canvas_item;
// Экран смерти (death_screen.gd): мир под ним теряет цвет и темнеет, по
// краям наползает тёмно-красная виньетка, под надписью — тёмная полоса.
// Рисуется на прямоугольнике во весь экран поверх игры и HUD.

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
// 0..1 — насколько смерть «наступила»
uniform float amount : hint_range(0.0, 1.0) = 0.0;
// 0..1 — тёмная полоса под надписью
uniform float band : hint_range(0.0, 1.0) = 0.0;
uniform float aspect = 1.7778;
// Высота центра надписи (доля экрана)
uniform float band_y = 0.47;

void fragment() {
	vec3 c = texture(screen_tex, SCREEN_UV).rgb;
	float g = dot(c, vec3(0.299, 0.587, 0.114));
	// Не чисто серое — чуть тёплое, как выцветшая кровь на пепле
	vec3 grey = vec3(g) * vec3(1.0, 0.9, 0.87);
	vec3 col = mix(c, grey, amount * 0.92);
	col *= mix(1.0, 0.48, amount);
	vec2 d = (UV - 0.5) * vec2(aspect, 1.0);
	float v = smoothstep(0.22, 1.05, length(d));
	col = mix(col, vec3(0.15, 0.012, 0.008), v * amount * 0.88);
	float b = exp(-pow((UV.y - band_y) / 0.12, 2.0));
	col *= 1.0 - b * band * 0.72;
	COLOR = vec4(col, 1.0);
}
