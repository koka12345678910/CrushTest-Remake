shader_type canvas_item;
// Shaders/occlusion_fade_plain.gdshader + силуэты героя и врагов сквозь
// предмет — без света по нормалям. Нужен на пресетах графики ниже ВЫСОКОГО:
// там scripts/normal_maps.gd не ставит общему материалу OcclusionFade свой
// fade_lit.gdshader, и дома с стенами оставались без силуэтов. Ставит его
// scripts/hero_silhouette.gd.

#include "res://Shaders/occlusion_fade.gdshaderinc"
#include "res://reference_map_level/shaders/calm.gdshaderinc"
#include "res://reference_map_level/shaders/hero_silhouette.gdshaderinc"

void vertex() {
	occlusion_world_pos = occlusion_world(VERTEX, MODEL_MATRIX);
	occlusion_origin = occlusion_world(vec2(0.0), MODEL_MATRIX);
}

void fragment() {
	COLOR.rgb = calm(COLOR.rgb) * object_brightness;
	vec3 sil;
	COLOR = hero_silhouette(COLOR, occlusion_world_pos, occlusion_origin, sil);
	hero_sil_add = sil;
	COLOR.a *= occlusion_alpha_depth(occlusion_world_pos, occlusion_origin);
}
