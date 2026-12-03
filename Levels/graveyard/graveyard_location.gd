extends Node2D
## graveyard_location.gd — корень локации «Кладбище» внутри большой карты.
##
## Сцена Levels/graveyard/graveyard_location.tscn — это кладбище (бывший
## отдельный уровень Levels/level_graveyard.tscn) без того, что есть у самой
## карты: своей ночи, музыки, дождя, луны, цветокоррекции, спавна героя и
## навмеша. Карта (reference_map) вставляет её в Objects со сдвигом; собрал
## tools/graveyard_integrate.gd. Дальше кладбище правится прямо в этой сцене
## (босс, вход в подземелье — сюда же).
##
## Слои могил и деревьев Objects1..6 считают «стоит ли тайл перед героем» по
## своей карте оснований (Shaders/occlusion_fade.gdshaderinc, режим 2) в
## координатах локации — здесь им сообщается, где локация стоит в мире.


func _ready() -> void:
	for ch in get_children():
		var ci := ch as CanvasItem
		if ci == null or not (ci.material is ShaderMaterial):
			continue
		var m := ci.material as ShaderMaterial
		var mode: Variant = m.get_shader_parameter("occlusion_depth_mode")
		if mode is int and mode == 2:
			m.set_shader_parameter("occlusion_map_origin", global_position)
