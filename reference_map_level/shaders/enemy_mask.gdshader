shader_type canvas_item;
render_mode unshaded, blend_disabled;

// Маска врагов для силуэтов сквозь дома (scripts/hero_silhouette.gd).
// Кадр врага рисуется сплошной формой, а в альфу пишется, где у него ноги
// (её передаёт скрипт в альфе цвета вершины): ночь и свет на альфу не
// влияют. blend_disabled — ближний враг (рисуется позже) перезаписывает
// дальнего, без смешения глубин.

varying float depth;

void vertex() {
	depth = COLOR.a;
}

void fragment() {
	// Пустое место кадра не пишем вовсе — иначе прямоугольник ближнего врага
	// стёр бы дальнего за ним
	if (texture(TEXTURE, UV).a < 0.5) {
		discard;
	}
	COLOR = vec4(1.0, 1.0, 1.0, depth);
}
