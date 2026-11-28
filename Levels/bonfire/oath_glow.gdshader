shader_type canvas_item;
render_mode blend_add, unshaded;

// Свечение рун камня клятвы. Текстура — маска (art/oath_stone_glow.png):
// светящиеся руны на чёрном. Рисуется сложением, без влияния ночного
// освещения уровня — руны видно издалека.
//   - сама маска (чёткие руны) + мягкий ореол из уменьшенных копий
//     (мип-уровни текстуры — MenuBackdrop-подобный «блюр» без лишних
//     проходов; мип-карты строит bonfire.gd);
//   - reveal 0..1 — руны «загораются» по змею снизу вверх (клятва);
//   - intensity — общая яркость (дыхание, вспышка, тление).

uniform float intensity = 1.0;
uniform float halo = 0.9;
uniform float reveal = 1.0;
uniform vec3 tint : source_color = vec3(1.0);

void fragment() {
	vec3 sharp = texture(TEXTURE, UV).rgb;
	vec3 h1 = textureLod(TEXTURE, UV, 2.5).rgb;
	vec3 h2 = textureLod(TEXTURE, UV, 4.5).rgb;
	vec3 c = sharp + (h1 * 0.9 + h2 * 1.6) * halo;
	// Проявление снизу вверх с мягким фронтом
	float up = 1.0 - UV.y;
	float shown = 1.0 - smoothstep(reveal * 1.1 - 0.08, reveal * 1.1, up);
	COLOR = vec4(c * tint * intensity * shown, 1.0);
}
