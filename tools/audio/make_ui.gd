extends SceneTree
## Звуки меню в духе souls-like: глухой низкий удар, холодный металлический
## отзвук и длинный каменный зал. Синтезированы с нуля, чужих записей нет.
##   godot --headless --path . -s res://tools/audio/make_ui.gd
## Пишет Sound/UI_button/souls/*.wav (их берёт UI/ui_sounds.gd).

const D := preload("res://tools/audio/dsp.gd")
const OUT := "res://Sound/UI_button/souls/"


func _initialize() -> void:
	_save("move", _move(), -13.0)
	_save("select", _select(), -3.0)
	_save("back", _back(), -6.0)
	_save("toggle", _toggle(), -9.0)
	_save("error", _error(), -5.0)
	_save("open", _open(), -5.0)
	_save("close", _close(), -6.0)
	_save("pickup", _pickup(), -5.0)
	quit()


func _save(name_: String, x: PackedFloat32Array, peak_db: float) -> void:
	x = D.fade(D.trim(D.normalize(D.highpass(x, 38.0), peak_db), -56.0), 0.001, 0.12)
	D.save_wav(ProjectSettings.globalize_path(OUT + name_ + ".wav"), x)
	print("%-7s %.2f c, пик %.1f дБ" % [name_, float(x.size()) / D.RATE, linear_to_db(D.peak(x))])


## Низкий глухой удар: тон проваливается вниз плюс мягкий щелчок
func _thud(f: float, t60: float, seed_: int) -> PackedFloat32Array:
	var body := D.tone(f * 1.9, t60, f, 0.03, 0.002)
	var tap := D.decay(D.lowpass(D.noise(0.06, seed_), 900.0), 0.05, 0.001)
	return D.mix(body, tap, -5.0)


## Наведение: тихий сухой «тик» по пергаменту и камню с коротким хвостом
func _move() -> PackedFloat32Array:
	var tick := D.decay(D.bandpass(D.noise(0.09, 11), 1700.0, 1.4), 0.07, 0.003)
	var x := D.mix(tick, D.tone(210.0, 0.09, 150.0, 0.03, 0.003), -9.0)
	x = D.mix(x, D.modes([[1240.0, 1.0, 0.18], [1865.0, 0.5, 0.12]], 3), -26.0)
	return D.reverb(x, 0.72, 0.55, 0.22, 0.35)


## Выбор: тяжёлый удар и долгий холодный звон
func _select() -> PackedFloat32Array:
	var x := _thud(78.0, 0.5, 21)
	var bell := D.modes([[392.0, 0.8, 1.5, 0.9], [587.3, 0.55, 1.3, 1.4], [932.0, 0.34, 1.0, 2.1],
			[1397.0, 0.2, 0.8, 2.7], [2217.0, 0.1, 0.5], [3120.0, 0.05, 0.35]], 5, 0.004)
	x = D.mix(x, D.lowpass(bell, 3600.0), -12.0, 0.008)
	var air := D.decay(D.bandpass(D.noise(0.5, 22), 2600.0, 0.8), 0.35, 0.04)
	x = D.mix(x, air, -24.0)
	return D.reverb(D.saturate(x, 1.2), 0.86, 0.3, 0.34, 1.7)


## Назад: то же, но ниже, короче и без звона сверху
func _back() -> PackedFloat32Array:
	var x := _thud(62.0, 0.34, 31)
	var bell := D.modes([[261.6, 0.7, 0.8, 0.8], [392.0, 0.4, 0.6, 1.1], [622.0, 0.18, 0.4]], 7, 0.008)
	x = D.mix(x, D.lowpass(bell, 1800.0), -13.0, 0.01)
	return D.reverb(x, 0.8, 0.5, 0.26, 0.9)


## Переключатель и ползунок: короткий металл о камень
func _toggle() -> PackedFloat32Array:
	var click := D.decay(D.bandpass(D.noise(0.04, 41), 2400.0, 2.0), 0.03, 0.0008)
	var x := D.mix(click, D.tone(330.0, 0.08, 240.0, 0.02), -10.0)
	x = D.mix(x, D.modes([[1568.0, 1.0, 0.2, 3.0], [2349.0, 0.5, 0.14]], 9), -18.0)
	return D.reverb(x, 0.7, 0.5, 0.18, 0.3)


## Отказ: два глухих низких удара с диссонансом
func _error() -> PackedFloat32Array:
	var one := D.mix(_thud(58.0, 0.26, 51), D.modes([[146.8, 1.0, 0.35], [155.6, 0.9, 0.35], [207.7, 0.4, 0.25]], 13, 0.006), -9.0)
	var x := D.mix(one, one, -3.0, 0.13)
	return D.reverb(D.lowpass(x, 1500.0), 0.76, 0.55, 0.22, 0.6)


## Открытие окна: набегающий вздох и низкий гонг
func _open() -> PackedFloat32Array:
	var breath := D.bandpass(D.noise(0.42, 61), 620.0, 0.7)
	for i in breath.size():
		var t := float(i) / breath.size()
		breath[i] *= pow(sin(PI * minf(t * 0.85, 1.0)), 2.0) * t
	var gong := D.modes([[98.0, 1.0, 1.8, 0.6], [147.0, 0.6, 1.4, 0.9], [233.0, 0.35, 1.1, 1.3], [392.0, 0.14, 0.8]], 15, 0.03)
	var x := D.mix(D.gain(breath, -6.0), D.lowpass(gong, 1400.0), -8.0, 0.2)
	x = D.mix(x, _thud(70.0, 0.4, 62), -6.0, 0.24)
	return D.reverb(x, 0.87, 0.35, 0.34, 1.6)


func _close() -> PackedFloat32Array:
	var air := D.decay(D.bandpass(D.noise(0.3, 71), 520.0, 0.7), 0.22, 0.02)
	var x := D.mix(D.gain(air, -8.0), _thud(60.0, 0.38, 72), -2.0, 0.07)
	x = D.mix(x, D.modes([[185.0, 1.0, 0.6, 0.7], [277.0, 0.4, 0.4]], 17, 0.01), -17.0, 0.07)
	return D.reverb(D.lowpass(x, 2200.0), 0.8, 0.45, 0.26, 0.9)


## Подобран предмет: мерцающий восходящий отзвук
func _pickup() -> PackedFloat32Array:
	var x := _thud(92.0, 0.22, 81)
	var notes := [587.3, 880.0, 1174.7, 1760.0]
	for i in notes.size():
		var f: float = notes[i]
		var n := D.modes([[f, 1.0, 1.1, 2.0 + i], [f * 2.76, 0.18, 0.5]], 19 + i, 0.012)
		x = D.mix(x, n, -15.0 - i * 2.0, 0.02 + i * 0.055)
	var shimmer := D.decay(D.highpass(D.noise(0.7, 82), 5200.0), 0.6, 0.12)
	x = D.mix(x, shimmer, -27.0)
	return D.reverb(x, 0.88, 0.2, 0.36, 1.5)
