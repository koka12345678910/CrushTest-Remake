extends SceneTree
## Боевые звуки ТОЛЬКО из настоящих записей (CC0, Sound/CREDITS_sound_pass.txt):
## синтезированный звон и шум звучали электронно и дёшево, их здесь нет.
## Обработка — нарезка, высота, срез низа, компрессия хвоста и немного зала.
##   godot --headless --path . -s res://tools/audio/make_combat.gd -- <blades> <combat150> <impact> <rpg>
## <blades> — Still North «weapon on weapon», <combat150> — «150 Combat Sound
## Effects», <impact> — qubodup «Impact», <rpg> — artisticdude «RPG Sound Pack».

const D := preload("res://tools/audio/dsp.gd")
const OUT := "res://Sound/combat/"
## Мечи из набора (без топоров, булав и копий в паре с ними)
const SWORDS := ["sword", "katana", "sabre"]

var _rng := RandomNumberGenerator.new()
## Отдельные удары: {x, file, ring — секунд звона, bright — доля верха}
var _takes: Array = []
var _melee := ""
var _meat := ""
var _rpg := ""
var _cache := {}


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	_collect(args[0])
	_melee = args[1].path_join("01_combat_melee")
	_meat = args[2].path_join("qubodupImpact")
	_rpg = args[3].path_join("RPG Sound Pack/battle")
	print("ударов в записях: ", _takes.size())
	# отбив: мечи, самые долгие и яркие
	var parry := _pick(func(t): return _is_sword(t.file) and t.file.contains("blade on blade"),
			func(t): return t.ring + t.bright * 0.6, 8)
	# блок: те же мечи, следующие по звону после отбивных, ниже тоном
	var block := _pick(func(t): return _is_sword(t.file) and t.file.contains("blade") and not parry.has(t),
			func(t): return t.ring, 6)
	for i in 6:
		_rng.seed = 1000 + i
		_save("parry_%d" % (i + 1), _parry(parry[i], parry[(i + 3) % parry.size()]), -0.5)
		_save("block_%d" % (i + 1), _block(block[i]), -2.0)
	for i in 2:
		_save("posture_break_%d" % (i + 1), _posture_break(parry[6 + i], block[i]), -0.5)
	_flesh(parry)
	for i in parry.size():
		print("  отбив %d: %s (звон %.2f c)" % [i + 1, parry[i].file, parry[i].ring])
	quit()


func _save(name_: String, x: PackedFloat32Array, peak_db: float) -> void:
	x = D.limit(D.highpass(x, 90.0), -10.0) if name_.begins_with("parry") or name_.begins_with("block") or name_.begins_with("posture") else D.highpass(x, 40.0)
	x = D.fade(D.trim(D.normalize(x, peak_db), -48.0), 0.0003, 0.15)
	D.save_wav(ProjectSettings.globalize_path(OUT + name_ + ".wav"), x)
	print("%-17s %.2f c  rms %.1f" % [name_, float(x.size()) / D.RATE, linear_to_db(D.rms(x))])


func _is_sword(file: String) -> bool:
	return SWORDS.any(func(s): return file.contains(s)) \
			and not (file.begins_with("axe") or file.begins_with("mace") or file.contains("spear"))


func _collect(dir: String) -> void:
	for f in DirAccess.get_files_at(dir):
		if not f.to_lower().ends_with(".wav"):
			continue
		var x := D.load_audio(dir.path_join(f))
		var on := D.onsets(x, 0.45, -18.0)
		for k in on.size():
			var next: float = on[k + 1] if k + 1 < on.size() else float(x.size()) / D.RATE
			var hit := D.cut(x, on[k], minf(next - on[k] - 0.02, 1.4))
			if hit.size() < int(0.3 * D.RATE) or D.peak(hit) < 0.05:
				continue
			hit = D.fade(D.normalize(hit, -1.0), 0.0003, 0.1)
			# звон: сколько держится выше −30 дБ от первых 50 мс
			var head := D.rms(D.cut(hit, 0.0, 0.05))
			var ring := 0.05
			while ring < 1.4 and D.rms(D.cut(hit, ring, 0.05)) > head * 0.032:
				ring += 0.05
			var bright := D.rms(D.highpass(hit, 3000.0)) / maxf(D.rms(hit), 0.00001)
			_takes.append({"x": hit, "file": f.to_lower().get_basename(), "ring": ring, "bright": bright})


## n лучших по score из подходящих; из одной записи — не больше двух
func _pick(filter: Callable, score: Callable, n: int) -> Array:
	var all := _takes.filter(filter)
	all.sort_custom(func(a, b): return score.call(a) > score.call(b))
	var used := {}
	var out: Array = []
	for t in all:
		if int(used.get(t.file, 0)) >= 2:
			continue
		used[t.file] = int(used.get(t.file, 0)) + 1
		out.append(t)
		if out.size() == n:
			break
	return out


## Компрессор: вытягивает тихий звон, как в записях для игр
func _sustain(x: PackedFloat32Array, threshold_db: float, ratio: float, release: float) -> PackedFloat32Array:
	var th := db_to_linear(threshold_db)
	var att := 0.0
	var rel := exp(-1.0 / (release * D.RATE))
	var env := 0.0
	var out := x.duplicate()
	var power := 1.0 / ratio - 1.0
	for i in out.size():
		var a := absf(x[i])
		env = a + (env - a) * (att if a > env else rel)
		if env > th:
			out[i] *= pow(env / th, power)
	return D.normalize(out, -1.0)


func _parry(main: Dictionary, second: Dictionary) -> PackedFloat32Array:
	var x := D.pitch(main.x, _rng.randf_range(1.0, 1.06))
	# вторая настоящая запись тише и чуть выше — удар «жирнее»
	x = D.mix(x, D.highpass(D.pitch(second.x, _rng.randf_range(1.1, 1.2)), 1500.0), -7.0, 0.004)
	x = D.bell(D.bell(x, 450.0, 5.0, 0.7), 1100.0, 3.0, 1.0)
	x = _sustain(D.limit(x, -15.0), -30.0, 4.0, 0.22)
	return D.fade(D.cut(D.reverb(x, 0.8, 0.2, 0.16, 0.8), 0.0, 1.05), 0.0, 0.75)


func _block(take: Dictionary) -> PackedFloat32Array:
	var x := D.cut(D.pitch(take.x, _rng.randf_range(0.74, 0.84)), 0.0, 0.6)
	x = D.bell(D.bell(x, 220.0, 5.0, 0.9), 900.0, 3.0, 0.8)
	x = _sustain(D.limit(D.fade(x, 0.0, 0.3), -13.0), -22.0, 3.0, 0.12)
	return D.reverb(x, 0.66, 0.5, 0.08, 0.3)


func _posture_break(ring: Dictionary, heavy: Dictionary) -> PackedFloat32Array:
	var x := D.pitch(ring.x, 0.86)
	x = D.mix(x, D.pitch(heavy.x, 0.62), -2.0)
	x = D.mix(x, D.pitch(ring.x, 0.55), -8.0, 0.03)
	x = _sustain(D.limit(x, -15.0), -28.0, 4.0, 0.3)
	return D.reverb(x, 0.82, 0.3, 0.16, 1.0)


# ===================== УДАРЫ И ВЗМАХИ =====================

func _src(path: String) -> PackedFloat32Array:
	if not _cache.has(path):
		_cache[path] = D.normalize(D.trim(D.load_audio(path), -40.0), 0.0)
	return _cache[path]


## Файл набора по началу имени (у них длинные хвосты с параметрами)
func _find(dir: String, prefix: String) -> PackedFloat32Array:
	for f in DirAccess.get_files_at(dir):
		if f.begins_with(prefix) and f.get_extension().to_lower() in ["wav", "ogg"]:
			return _src(dir.path_join(f))
	push_error("нет файла " + prefix + " в " + dir)
	return D.silence(0.05)


func _var(x: PackedFloat32Array, from: float, to: float) -> PackedFloat32Array:
	return D.pitch(x, _rng.randf_range(from, to))


## Клинок в тело: впереди сухой удар (близкое «мясо» чавкало) — жёсткий щелчок
## контакта, быстрый разрез, глухой толчок и звон стали, а мясо — далеко на
## фоне. heavy 0..1 — тяжелее.
## Баланс слоёв, дБ: [контакт, разрез, толчок, звон, длина звона, с]
const HIT_STYLES := {
	"A_suhoy": [-5.0, 0.0, -6.0, -17.0, 0.16],
	"B_tyazhelyy": [-7.0, -10.0, 1.0, -19.0, 0.18],
	"C_zvonkiy": [-1.0, -4.0, -2.0, -7.0, 0.36],
	# выбор пользователя: толчок из B, звон из C
	"BC_vybor": [-1.0, -6.0, 1.0, -6.0, 0.36],
}
## Какой вариант идёт в игру
const HIT_STYLE := "BC_vybor"


func _hit(i: int, heavy: float, steel: Array, style := HIT_STYLE) -> PackedFloat32Array:
	var k: Array = HIT_STYLES[style]
	var blade: PackedFloat32Array = steel[i % steel.size()].x
	# контакт — первые миллисекунды настоящего удара клинка
	var x := D.gain(D.fade(D.cut(D.highpass(blade, 1400.0), 0.0, 0.04), 0.0, 0.025), k[0])
	var slice := _find(_melee, "knife_slice_" if i % 2 == 0 else "knife_slice2_")
	slice = D.highpass(_var(slice, 1.12 - heavy * 0.22, 1.28 - heavy * 0.22), 1500.0)
	x = D.mix(x, D.fade(D.cut(slice, 0.0, 0.17), 0.0, 0.1), k[1], 0.004)
	# толчок: то, что «чувствуется» — низ удара по телу, коротко и без хвоста
	var punch := _find(_melee, ("impact_punch_heavy_00%d" if heavy > 0.5 else "impact_punch_medium_00%d") % (i % 3))
	punch = D.bell(D.cut(_var(punch, 0.88 - heavy * 0.08, 0.98 - heavy * 0.08), 0.0, 0.26), 110.0, 5.0, 0.9)
	x = D.mix(x, D.fade(punch, 0.0, 0.12), float(k[2]) + heavy * 3.0, 0.006)
	var ring := D.highpass(D.pitch(blade, _rng.randf_range(1.08, 1.2)), 2200.0)
	var tail: float = float(k[4]) + heavy * 0.1
	x = D.mix(x, D.fade(D.cut(ring, 0.0, tail), 0.0, tail * 0.75), k[3], 0.008)
	return D.mix(D.limit(x, -9.0), _far_meat(i), MEAT_DB + heavy * 2.0, 0.03)


func _body(i: int) -> PackedFloat32Array:
	var x := _var(_find(_melee, "impact_punch_heavy_00%d" % (i % 5)), 0.78, 0.9)
	return D.limit(D.fade(D.cut(x, 0.0, 0.3), 0.0, 0.16), -9.0)


## Три варианта удара для прослушки: два обычных, тяжёлый и удар с бега
func _variants(steel: Array) -> void:
	for style in HIT_STYLES:
		_rng.seed = 6100
		var x := D.silence(0.2)
		var at := 0.2
		for p in [[0, 0.0, 0.7], [1, 0.0, 0.7], [2, 1.0, 1.1], [3, 0.0, 0.7], [4, 0.0, 0.7], [5, 1.0, 1.0]]:
			x = D.mix(x, _swing(p[0], 0.0), -9.0, at)
			x = D.mix(x, D.normalize(_hit(p[0], p[1], steel, style), -2.0), -5.0, at + 0.14)
			at += p[2]
		D.save_wav(ProjectSettings.globalize_path("res://sound_preview/udar_%s.wav" % style), x)


## Взмах: настоящий свист клинка и гул тяжёлого оружия под ним
func _swing(i: int, low: float) -> PackedFloat32Array:
	var x := _var(_src(_rpg.path_join(["swing.wav", "swing2.wav", "swing3.wav"][i % 3])), 0.78 - low * 0.14, 0.98 - low * 0.14)
	var deep := _peaked(_src(ProjectSettings.globalize_path("res://Sound/knight/swing_%d.wav" % (i % 5 + 1))), 0.07, 0.26 + low * 0.16)
	return D.mix(x, _var(deep, 0.95, 1.15), -9.0 + low * 4.0)


func _flesh(steel: Array) -> void:
	_variants(steel)
	for i in 6:
		_rng.seed = 6000 + i
		_save("hit_light_%d" % (i + 1), _hit(i, 0.0, steel), -2.0)
		_save("hit_heavy_%d" % (i + 1), _hit(i + 1, 1.0, steel), -1.0)
		_save("body_%d" % (i + 1), _body(i), -3.0)
		_save("swing_%d" % (i + 1), _swing(i, 0.0), -3.0)
	for i in 4:
		_rng.seed = 7000 + i
		_save("hit_run_%d" % (i + 1), _hit(i + 3, 0.7, steel), -1.0)
	for i in 3:
		_rng.seed = 8000 + i
		_save("run_swing_%d" % (i + 1), _swing(i + 1, 1.0), -2.0)


## Кусок вокруг самого громкого места: before секунд до него и after после —
## чтобы слои взмаха совпали и свист не звучал дважды
func _peaked(x: PackedFloat32Array, before: float, after: float) -> PackedFloat32Array:
	var block := int(0.02 * D.RATE)
	var best := 0.0
	var at := 0
	for i in range(0, x.size() - block, block):
		var v := D.rms(x.slice(i, i + block))
		if v > best:
			best = v
			at = i
	var from := maxf(float(at) / D.RATE - before, 0.0)
	return D.fade(D.cut(x, from, before + after), 0.015, after * 0.6)


## Мясо на фоне: приглушённое, чуть позже удара и с отзвуком — слышно, что клинок
## вошёл в тело, но вперёд не лезет. Тон не понижаем: пониженное звучало склизко
const MEAT_DB := -13.0

func _far_meat(i: int) -> PackedFloat32Array:
	var m := _var(_src(_meat.path_join("qubodupImpactMeat0%d.ogg" % (i % 2 + 1))), 1.0, 1.12)
	m = D.highpass(D.lowpass(D.cut(m, 0.0, 0.32), 2200.0), 140.0)
	m = D.reverb(D.fade(m, 0.006, 0.2), 0.72, 0.55, 0.45, 0.25, 0.02)
	return D.normalize(m, 0.0)
