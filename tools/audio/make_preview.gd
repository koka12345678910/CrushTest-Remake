extends SceneTree
## Демо-нарезки, чтобы послушать звуки без запуска игры:
##   godot --headless --path . -s res://tools/audio/make_preview.gd
## Пишет sound_preview/*.wav (папка с .gdignore — в игру не попадает).
## Громкости слоёв примерно как в игре.

const D := preload("res://tools/audio/dsp.gd")
const OUT := "res://sound_preview/"


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	FileAccess.open(OUT + ".gdignore", FileAccess.WRITE).store_string("")
	_steps()
	_fight()
	_parry()
	quit()


func _wav(rel: String) -> PackedFloat32Array:
	return D.load_audio(ProjectSettings.globalize_path("res://Sound/" + rel + ".wav"))


func _save(name_: String, x: PackedFloat32Array) -> void:
	D.save_wav(ProjectSettings.globalize_path(OUT + name_ + ".wav"), x)
	print("%s %.1f c" % [name_, float(x.size()) / D.RATE])


## Бег латника: трава, тропа, камень, дерево, грязь, вода — по 6 шагов
func _steps() -> void:
	var x := D.silence(0.2)
	var at := 0.2
	var n := 0
	for s in ["grass", "dirt", "stone", "wood", "mud", "water"]:
		for i in 6:
			x = D.mix(x, _wav("footsteps/v2/%s_%d" % [s, i + 1]), -5.0, at)
			x = D.mix(x, _wav("knight/plate_%d" % (n % 8 + 1)), -2.5, at + 0.006)
			n += 1
			at += 0.34
		at += 0.8
	_save("1_shagi_i_laty", x)


func _play(name_: String, plan: Array) -> void:
	var x := D.silence(0.2)
	for p in plan:
		x = D.mix(x, _wav("combat/" + str(p[0])), float(p[2]) if p.size() > 2 else -5.0, 0.2 + float(p[1]))
	_save(name_, x)


## Взмах → попадание, серия из трёх, тяжёлый удар, удар с бега
func _fight() -> void:
	_play("2_udary", [
		["swing_1", 0.0], ["hit_light_1", 0.14], ["swing_2", 0.7], ["hit_light_2", 0.84],
		["swing_3", 1.4], ["hit_heavy_1", 1.55], ["body_1", 1.55, -8.0],
		["swing_4", 2.8], ["hit_light_3", 2.94], ["swing_5", 3.5], ["hit_light_4", 3.64],
		["swing_6", 4.2], ["hit_heavy_2", 4.35], ["body_2", 4.35, -8.0],
		["run_swing_1", 5.6], ["hit_run_1", 5.82]])


func _parry() -> void:
	_play("4_otbiv_i_blok", [
		["parry_1", 0.0], ["parry_2", 1.4], ["parry_3", 2.8], ["parry_4", 3.6], ["parry_5", 4.2], ["parry_6", 4.9],
		["block_1", 6.6], ["block_2", 7.5], ["block_3", 8.2], ["block_4", 8.8], ["posture_break_1", 10.2]])
