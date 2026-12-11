shader_type canvas_item;
render_mode unshaded;
// Силуэт в маску солнечных теней (scripts/sun_shadows.gd).
// Красный канал — насколько далеко от основания (мягче край), альфа — тень.

varying vec4 v_col;

void vertex() {
	v_col = COLOR;
}

void fragment() {
	// Нарисованные художником полупрозрачные ореолы и тени тень не дают
	float a = smoothstep(0.35, 0.75, texture(TEXTURE, UV).a);
	COLOR = vec4(v_col.r, 0.0, 0.0, a * v_col.a);
}
