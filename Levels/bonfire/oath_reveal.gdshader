shader_type canvas_item;

// Камень клятвы с горящими рунами (art/oath_stone_lit.png) поверх тёмного.
// reveal 0..1 — картинка проступает снизу вверх тем же фронтом, что и
// свечение (oath_glow.gdshader): руны загораются от хвоста змея к голове.
// Освещение уровня действует как обычно (камень в ночи).

uniform float reveal = 1.0;

void fragment() {
	float up = 1.0 - UV.y;
	float shown = 1.0 - smoothstep(reveal * 1.1 - 0.08, reveal * 1.1, up);
	COLOR.a *= shown;
}
