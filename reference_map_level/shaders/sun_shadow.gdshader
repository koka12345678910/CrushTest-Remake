shader_type canvas_item;
render_mode unshaded;
// Солнечные тени на земле: маска силуэтов (scripts/sun_shadows.gd) с мягким
// краем — у основания резче, дальше расплывается.

uniform sampler2D mask : filter_linear, repeat_disable;
uniform vec4 shadow_color = vec4(0.05, 0.05, 0.15, 0.45);

void fragment() {
	vec2 texel = 1.0 / vec2(textureSize(mask, 0));
	vec4 c = texture(mask, SCREEN_UV);
	vec2 px = texel * mix(0.8, 2.6, c.r);
	float a = c.a * 0.36;
	a += (texture(mask, SCREEN_UV + vec2(px.x, px.y) * 1.4).a + texture(mask, SCREEN_UV - vec2(px.x, px.y) * 1.4).a
		+ texture(mask, SCREEN_UV + vec2(px.x, -px.y) * 1.4).a + texture(mask, SCREEN_UV + vec2(-px.x, px.y) * 1.4).a) * 0.16;
	COLOR = vec4(shadow_color.rgb, a * shadow_color.a);
}
