extends SceneTree
## Шаги по поверхностям ТОЛЬКО из настоящих записей (CC0, см.
## Sound/CREDITS_sound_pass.txt): синтезированные щелчки, тоны и металл звучали
## электронно, их здесь нет.
##   godot --headless --path . -s res://tools/audio/make_steps.gd -- <steps> <knight> <apparel>
## <steps> — распакованный набор TinyWorlds «Different steps».
## <knight> — запись Vrymaa «Footsteps Knight team» (рыцарь в латах по залу).
## <apparel> — Jan Schupke «Weapons and apparel» (кожаные сапоги).
## Пишет Sound/footsteps/v2/ и Sound/knight/plate_*.

const D := preload("res://tools/audio/dsp.gd")

var _steps := ""
var _boots := ""
var _rng := RandomNumberGenerator.new()
var _cache := {}


func _initialize() -> void:
	_steps = OS.get_cmdline_user_args()[0]
	_boots = OS.get_cmdline_user_args()[2].path_join("sfx")
	_plates(OS.get_cmdline_user_args()[1])
	for i in 8:
		_rng.seed = 100 + i
		_save("stone_%d" % (i + 1), _stone(i), -5.0)
		_save("dirt_%d" % (i + 1), _dirt(i), -7.0)
		_save("grass_%d" % (i + 1), _grass(i), -8.0)
		_save("wood_%d" % (i + 1), _wood(i), -5.0)
	for i in 6:
		_rng.seed = 300 + i
		_save("mud_%d" % (i + 1), _mud(i), -7.0)
		_save("water_%d" % (i + 1), _water(i), -6.0)
	quit()


func _save(name_: String, x: PackedFloat32Array, peak_db: float) -> void:
	x = D.fade(D.trim(D.normalize(D.highpass(x, 45.0), peak_db), -46.0), 0.001, 0.05)
	D.save_wav(ProjectSettings.globalize_path("res://Sound/footsteps/v2/%s.wav" % name_), x)


func _load(path: String) -> PackedFloat32Array:
	if not _cache.has(path):
		_cache[path] = D.normalize(D.trim(D.load_audio(path), -40.0), 0.0)
	return _cache[path]


func _old(rel: String) -> PackedFloat32Array:
	return _load(ProjectSettings.globalize_path("res://Sound/" + rel))


func _src(name_: String) -> PackedFloat32Array:
	return _load(_steps.path_join(name_ + ".ogg"))


## Запись с чуть другой высотой — чтобы варианты не повторялись
func _var(x: PackedFloat32Array, from: float, to: float) -> PackedFloat32Array:
	return D.pitch(x, _rng.randf_range(from, to))


## Настоящий шаг кожаного сапога
func _boot(i: int) -> PackedFloat32Array:
	var x := _load(_boots.path_join("boots-leather-step-0%d.wav" % (i % 4 + 1)))
	return D.fade(D.cut(_var(x, 0.92, 1.1), 0.0, 0.3), 0.001, 0.12)


## Вес сапога — подъём низа самой записи
func _heavy(x: PackedFloat32Array, db: float) -> PackedFloat32Array:
	return D.bell(x, 130.0, db, 0.9)


func _stone(i: int) -> PackedFloat32Array:
	var x := _var(_old("footsteps/stone_%d.wav" % (i % 6 + 1)), 0.9, 1.04)
	x = D.mix(x, _var(_src("stone01"), 0.85, 1.15), -5.0)
	x = D.mix(x, _boot(i), -4.0)
	return D.reverb(_heavy(x, 6.0), 0.62, 0.55, 0.1, 0.18)


func _dirt(i: int) -> PackedFloat32Array:
	var x := D.lowpass(_var(_old("footsteps/soft_%d.wav" % (i % 6 + 1)), 0.85, 1.0), 5200.0)
	var g := D.cut(_src("gravel"), 0.0 if i % 2 == 0 else 0.5, 0.2)
	x = D.mix(x, D.fade(_var(g, 0.85, 1.1), 0.004, 0.08), -6.0, 0.008)
	x = D.mix(x, _boot(i + 1), -9.0)
	return _heavy(x, 6.0)


func _grass(i: int) -> PackedFloat32Array:
	var x := D.lowpass(_var(_old("footsteps/soft_%d.wav" % ((i + 3) % 6 + 1)), 0.9, 1.05), 6000.0)
	var leaf := _var(_src("leaves0%d" % (i % 2 + 1)), 0.85, 1.15)
	x = D.mix(x, D.highpass(leaf, 700.0), -5.0, _rng.randf_range(0.004, 0.03))
	return _heavy(x, 4.0)


func _wood(i: int) -> PackedFloat32Array:
	var x := _var(_src("wood0%d" % (i % 3 + 1)), 0.82, 1.06)
	x = D.mix(x, _boot(i + 2), -5.0)
	return D.reverb(_heavy(x, 4.0), 0.6, 0.6, 0.1, 0.14)


func _mud(i: int) -> PackedFloat32Array:
	var x := D.lowpass(_var(_src("mud02"), 0.7, 0.95), 4200.0)
	var slosh := D.lowpass(_var(_old("footsteps/water_%d.wav" % (i % 6 + 1)), 0.6, 0.75), 1400.0)
	x = D.mix(x, D.cut(slosh, 0.0, 0.22), -9.0, 0.02)
	return _heavy(x, 5.0)


func _water(i: int) -> PackedFloat32Array:
	return _heavy(_var(_old("footsteps/water_%d.wav" % (i + 1)), 0.88, 1.08), 3.0)


## Латы — отдельные шаги настоящего рыцаря из записи: берём часть с ходьбой
## (чёткие шаги), пол приглушаем срезом низа, чтобы лязг ложился на любую
## поверхность, и выбираем 8 шагов, где металл звучит ярче всего
func _plates(path: String) -> void:
	var x := D.load_audio(path)
	var walk := D.cut(x, 0.0, 28.0)
	var on := D.onsets(D.highpass(walk, 1500.0), 0.42, -16.0)
	var takes: Array = []
	for t in on:
		var seg := D.highpass(D.cut(walk, maxf(t - 0.012, 0.0), 0.34), 450.0)
		if seg.size() < int(0.3 * D.RATE):
			continue
		var head := D.rms(D.cut(D.highpass(seg, 2500.0), 0.0, 0.12))
		takes.append({"x": seg, "t": t, "score": head})
	takes.sort_custom(func(a, b): return a.score > b.score)
	print("шагов в латах найдено: ", takes.size())
	# два самых громких обычно случайные стуки — пропускаем
	var picked := takes.slice(2, 10)
	for i in picked.size():
		var y := D.high_shelf(picked[i].x, 5000.0, 2.0)
		y = D.fade(D.normalize(D.limit(y, -11.0), -3.0), 0.001, 0.14)
		D.save_wav(ProjectSettings.globalize_path("res://Sound/knight/plate_%d.wav" % (i + 1)), y)
		print("  plate_%d: %.2f c записи, rms %.1f" % [i + 1, picked[i].t, linear_to_db(D.rms(y))])
