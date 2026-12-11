shader_type canvas_item;
// То же приглушение для картинок без своего материала (настилы порта,
// мелочь на дорогах и дворах). Ставит scripts/immersion.gd
#include "res://reference_map_level/shaders/calm.gdshaderinc"

void fragment() {
	COLOR.rgb = calm(COLOR.rgb);
}
