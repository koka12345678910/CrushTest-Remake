extends SceneTree
## import_kenney_steps.gd — шаги бега из Kenney «RPG Audio» (CC0).
##
## OGG раскодируются самим Godot: каждый файл проигрывается в беззвучную шину
## с AudioEffectCapture, захваченные отсчёты обрабатываются и пишутся WAV 44.1 кГц
## 16 бит моно — как остальные звуки проекта (Sound/CREDITS_sound_pass.txt):
##   - тишина в начале обрезается (шаг звучит ровно в такт), хвост — до -50 дБ;
##   - срез ниже 70 Гц (гул) и выше ~6 кГц (резкие щелчки и шипение — то, что
##     «бесит» на долгом беге);
##   - все варианты выровнены по пиковой громкости — ни один не выскакивает.
##
##   godot --path . -s res://tools/import_kenney_steps.gd -- <папка с OGG> <анализ|запись>
## «анализ» только печатает длительность, пик, RMS и яркость каждого файла.

const OUT_DIR := "res://Sound/footsteps/"
## Что берём и под каким именем. footstep05 и 07 звонкие, щёлкающие (яркость
## 1.5–1.9 кГц против 0.4–0.7 у остальных) — на долгом беге раздражают;
## cloth4 и clothBelt — звон пряжки
const PICK := {
	"footstep00": "run_01", "footstep01": "run_02", "footstep02": "run_03", "footstep03": "run_04",
	"footstep04": "run_05", "footstep06": "run_06", "footstep08": "run_07", "footstep09": "run_08",
	"cloth1": "cloth_1", "cloth2": "cloth_2", "cloth3": "cloth_3",
}
const LOWCUT_HZ := 70.0
const HIGHCUT_HZ := 6000.0
const TARGET_PEAK_DB := -3.0
const TAIL_DB := -50.0

var _src := ""
var _write := false
var _files: PackedStringArray = []
var _i := 0
var _bus := -1
var _cap: AudioEffectCapture
var _player: AudioStreamPlayer
var _buf := PackedFloat32Array()
var _rate := 44100
var _idle := 0
var _started := false


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	_src = a[0]
	_write = a.size() > 1 and a[1] == "write"
	var d := DirAccess.open(_src)
	for f in d.get_files():
		if f.ends_with(".ogg"):
			_files.append(f)
	_files.sort()
	_rate = int(AudioServer.get_mix_rate())
	AudioServer.add_bus()
	_bus = AudioServer.bus_count - 1
	AudioServer.set_bus_name(_bus, "KenneyCapture")
	_cap = AudioEffectCapture.new()
	_cap.buffer_length = 4.0
	AudioServer.add_bus_effect(_bus, _cap)
	# Шину слышно не должно быть: громкость в ноль ПОСЛЕ эффектов
	AudioServer.set_bus_volume_db(_bus, -80.0)
	_player = AudioStreamPlayer.new()
	_player.bus = "KenneyCapture"
	root.add_child(_player)
	print("mix rate ", _rate, ", files ", _files.size())


func _process(_d: float) -> bool:
	if _i >= _files.size():
		return true
	if not _started:
		var st := AudioStreamOggVorbis.load_from_file(_src + "/" + _files[_i])
		_cap.clear_buffer()
		_buf = PackedFloat32Array()
		_player.stream = st
		_player.play()
		_started = true
		_idle = 0
		return false
	var n := _cap.get_frames_available()
	if n > 0:
		for v in _cap.get_buffer(n):
			_buf.append((v.x + v.y) * 0.5)
	if not _player.playing:
		_idle += 1
		if _idle > 10:
			_finish_one()
			_i += 1
			_started = false
	return false


func _finish_one() -> void:
	var s := _buf
	var name := _files[_i].get_basename()
	# Начало — с первого отсчёта громче -40 дБ
	var on := db_to_linear(-40.0)
	var first := 0
	while first < s.size() and absf(s[first]) < on:
		first += 1
	var tail := db_to_linear(TAIL_DB)
	var last := s.size() - 1
	while last > first and absf(s[last]) < tail:
		last -= 1
	s = s.slice(maxi(first - int(0.004 * _rate), 0), last + 1)
	var peak := 0.0
	var sq := 0.0
	var zc := 0
	for k in s.size():
		peak = maxf(peak, absf(s[k]))
		sq += s[k] * s[k]
		if k > 0 and (s[k] >= 0.0) != (s[k - 1] >= 0.0):
			zc += 1
	var dur := float(s.size()) / _rate
	var rms := sqrt(sq / maxf(s.size(), 1))
	# Яркость: частота пересечений нуля (выше — звонче, щёлкающе)
	var zcr := zc / maxf(dur, 0.001) / 2.0
	print("%-12s %.3f s  peak %6.1f dB  rms %6.1f dB  ~%5.0f Hz" % [name, dur, linear_to_db(peak), linear_to_db(maxf(rms, 1e-6)), zcr])
	if not _write or peak <= 0.0 or not PICK.has(name):
		return
	s = _filter(s)
	peak = 0.0
	for v in s:
		peak = maxf(peak, absf(v))
	var g := db_to_linear(TARGET_PEAK_DB) / maxf(peak, 1e-6)
	var fo := int(0.03 * _rate)
	var out := PackedByteArray()
	out.resize(44 + s.size() * 2)
	for k in s.size():
		var v := s[k] * g
		if k > s.size() - fo:
			v *= float(s.size() - k) / fo
		out.encode_s16(44 + k * 2, int(clampf(v, -1.0, 1.0) * 32767.0))
	_header(out, _rate, s.size())
	var path := OUT_DIR + str(PICK[name]) + ".wav"
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_buffer(out)
	f.close()
	print("  -> ", path)


## Полоса 70 Гц … 6 кГц: однополюсные фильтры, по два прохода
func _filter(s: PackedFloat32Array) -> PackedFloat32Array:
	var a_lp := 1.0 - exp(-TAU * HIGHCUT_HZ / _rate)
	var a_hp := exp(-TAU * LOWCUT_HZ / _rate)
	for _p in 2:
		var y := 0.0
		for k in s.size():
			y += a_lp * (s[k] - y)
			s[k] = y
		var px := 0.0
		var py := 0.0
		for k in s.size():
			var x := s[k]
			py = a_hp * (py + x - px)
			px = x
			s[k] = py
	return s


func _header(out: PackedByteArray, rate: int, n: int) -> void:
	out.encode_u32(0, 0x46464952)
	out.encode_u32(4, 36 + n * 2)
	out.encode_u32(8, 0x45564157)
	out.encode_u32(12, 0x20746d66)
	out.encode_u32(16, 16)
	out.encode_u16(20, 1)
	out.encode_u16(22, 1)
	out.encode_u32(24, rate)
	out.encode_u32(28, rate * 2)
	out.encode_u16(32, 2)
	out.encode_u16(34, 16)
	out.encode_u32(36, 0x61746164)
	out.encode_u32(40, n * 2)
