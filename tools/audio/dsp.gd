extends RefCounted
## Обработка и синтез звука для tools/audio/*.gd: чтение WAV/OGG/MP3,
## фильтры, реверберация, сведение, запись WAV 44,1 кГц 16 бит моно.
## Всё — PackedFloat32Array в диапазоне -1..1.

const RATE := 44100


# ===================== ФАЙЛЫ =====================

## Любой файл → моно 44,1 кГц
static func load_audio(path: String) -> PackedFloat32Array:
	var ext := path.get_extension().to_lower()
	if ext == "wav":
		return _load_wav(path)
	var st: AudioStream = null
	if ext == "mp3":
		st = AudioStreamMP3.load_from_file(path)
	elif ext == "ogg":
		st = AudioStreamOggVorbis.load_from_file(path)
	if st == null:
		push_error("не читается: " + path)
		return PackedFloat32Array()
	var pb := st.instantiate_playback()
	pb.start(0.0)
	var mix_rate := AudioServer.get_mix_rate()
	var total := int(st.get_length() * mix_rate)
	var out := PackedFloat32Array()
	out.resize(total)
	var at := 0
	while at < total:
		var frames: PackedVector2Array = pb.mix_audio(1.0, mini(8192, total - at))
		if frames.is_empty():
			break
		for f in frames:
			if at >= total:
				break
			out[at] = (f.x + f.y) * 0.5
			at += 1
	return resample(out, mix_rate, RATE)


static func _load_wav(path: String) -> PackedFloat32Array:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		push_error("нет файла: " + path)
		return PackedFloat32Array()
	var out := PackedFloat32Array()
	f.seek(12)
	var format := 1
	var channels := 1
	var rate := RATE
	var bits := 16
	while f.get_position() + 8 <= f.get_length():
		var id := f.get_buffer(4).get_string_from_ascii()
		var size := f.get_32()
		var next := f.get_position() + size + (size & 1)
		if id == "fmt ":
			format = f.get_16()
			channels = f.get_16()
			rate = f.get_32()
			f.get_32()
			f.get_16()
			bits = f.get_16()
			if format == 0xFFFE:
				f.get_16()
				f.get_16()
				f.get_32()
				format = f.get_16()
		elif id == "data":
			var data := f.get_buffer(size)
			var step := bits / 8
			var n := data.size() / (step * channels)
			out.resize(n)
			var floats := data.to_float32_array() if format == 3 else PackedFloat32Array()
			for i in n:
				var sum := 0.0
				for c in channels:
					var p := (i * channels + c) * step
					if format == 3:
						sum += floats[i * channels + c]
					elif bits == 16:
						sum += data.decode_s16(p) / 32768.0
					elif bits == 24:
						var v := data[p] | (data[p + 1] << 8) | (data[p + 2] << 16)
						if v >= 0x800000:
							v -= 0x1000000
						sum += v / 8388608.0
					elif bits == 32:
						sum += data.decode_s32(p) / 2147483648.0
					else:
						sum += (data[p] - 128) / 128.0
				out[i] = sum / channels
			break
		f.seek(next)
	return resample(out, rate, RATE)


static func save_wav(path: String, x: PackedFloat32Array) -> void:
	var data := PackedByteArray()
	data.resize(x.size() * 2)
	for i in x.size():
		data.encode_s16(i * 2, int(clampf(x[i], -1.0, 1.0) * 32767.0))
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_buffer("RIFF".to_ascii_buffer())
	f.store_32(36 + data.size())
	f.store_buffer("WAVEfmt ".to_ascii_buffer())
	f.store_32(16)
	f.store_16(1)
	f.store_16(1)
	f.store_32(RATE)
	f.store_32(RATE * 2)
	f.store_16(2)
	f.store_16(16)
	f.store_buffer("data".to_ascii_buffer())
	f.store_32(data.size())
	f.store_buffer(data)


static func resample(x: PackedFloat32Array, from_rate: float, to_rate: float) -> PackedFloat32Array:
	if is_equal_approx(from_rate, to_rate) or x.is_empty():
		return x
	# при понижении частоты сначала срезаем всё выше половины новой
	if to_rate < from_rate:
		x = lowpass(x, to_rate * 0.45, 0.7, from_rate)
	var n := int(x.size() * to_rate / from_rate)
	var out := PackedFloat32Array()
	out.resize(n)
	var step := from_rate / to_rate
	var last := x.size() - 1
	for i in n:
		var p := i * step
		var k := int(p)
		var t := p - k
		out[i] = lerpf(x[mini(k, last)], x[mini(k + 1, last)], t)
	return out


# ===================== КУСКИ =====================

static func silence(sec: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(int(sec * RATE))
	return out


static func cut(x: PackedFloat32Array, from_sec: float, len_sec: float) -> PackedFloat32Array:
	var a := clampi(int(from_sec * RATE), 0, x.size())
	return x.slice(a, mini(a + int(len_sec * RATE), x.size()))


static func peak(x: PackedFloat32Array) -> float:
	var p := 0.0
	for v in x:
		p = maxf(p, absf(v))
	return p


static func rms(x: PackedFloat32Array) -> float:
	var s := 0.0
	for v in x:
		s += v * v
	return sqrt(s / maxf(x.size(), 1.0))


static func normalize(x: PackedFloat32Array, to_db := -1.0) -> PackedFloat32Array:
	var p := peak(x)
	if p <= 0.0:
		return x
	return gain(x, to_db - linear_to_db(p))


static func gain(x: PackedFloat32Array, db: float) -> PackedFloat32Array:
	var k := db_to_linear(db)
	var out := x.duplicate()
	for i in out.size():
		out[i] *= k
	return out


## Плавные края: вход fin с, выход fout с
static func fade(x: PackedFloat32Array, fin: float, fout: float) -> PackedFloat32Array:
	var out := x.duplicate()
	var a := mini(int(fin * RATE), out.size())
	for i in a:
		out[i] *= float(i) / a
	var b := mini(int(fout * RATE), out.size())
	for i in b:
		var k := float(i) / b
		out[out.size() - 1 - i] *= k * k
	return out


## Добавляет y в x начиная с at_sec (x растёт, если нужно)
static func mix(x: PackedFloat32Array, y: PackedFloat32Array, db := 0.0, at_sec := 0.0) -> PackedFloat32Array:
	var k := db_to_linear(db)
	var at := int(at_sec * RATE)
	var out := x.duplicate()
	if out.size() < at + y.size():
		out.resize(at + y.size())
	for i in y.size():
		out[at + i] += y[i] * k
	return out


## Обрезает тишину по краям (порог в дБ от пика)
static func trim(x: PackedFloat32Array, db := -48.0) -> PackedFloat32Array:
	var th := peak(x) * db_to_linear(db)
	var a := 0
	while a < x.size() and absf(x[a]) < th:
		a += 1
	var b := x.size() - 1
	while b > a and absf(x[b]) < th:
		b -= 1
	return x.slice(maxi(a - 30, 0), b + 1)


## Начала отдельных ударов в длинной записи: где громкость взлетает после тиши
static func onsets(x: PackedFloat32Array, min_gap := 0.3, rise_db := -24.0) -> Array[float]:
	var out: Array[float] = []
	var block := int(0.005 * RATE)
	var p := peak(x)
	var th := p * db_to_linear(rise_db)
	var quiet := p * db_to_linear(rise_db - 16.0)
	var armed := true
	var last := -10.0
	var i := 0
	while i + block <= x.size():
		var m := 0.0
		for k in block:
			m = maxf(m, absf(x[i + k]))
		var t := float(i) / RATE
		if armed and m > th and t - last > min_gap:
			out.append(maxf(t - 0.005, 0.0))
			last = t
			armed = false
		elif not armed and m < quiet:
			armed = true
		i += block
	return out


## Высота и скорость вместе (как у магнитофона)
static func pitch(x: PackedFloat32Array, k: float) -> PackedFloat32Array:
	return resample(x, RATE * k, RATE)


static func reverse(x: PackedFloat32Array) -> PackedFloat32Array:
	var out := x.duplicate()
	out.reverse()
	return out


## Мягкое насыщение: плотнее и громче без треска
static func saturate(x: PackedFloat32Array, drive := 1.5) -> PackedFloat32Array:
	var out := x.duplicate()
	var k := tanh(drive)
	for i in out.size():
		out[i] = tanh(out[i] * drive) / k
	return out


# ===================== ФИЛЬТРЫ (biquad, RBJ) =====================

static func _biquad(x: PackedFloat32Array, b0: float, b1: float, b2: float, a0: float, a1: float, a2: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(x.size())
	var x1 := 0.0
	var x2 := 0.0
	var y1 := 0.0
	var y2 := 0.0
	for i in x.size():
		var v := x[i]
		var y := (b0 * v + b1 * x1 + b2 * x2 - a1 * y1 - a2 * y2) / a0
		x2 = x1
		x1 = v
		y2 = y1
		y1 = y
		out[i] = y
	return out


static func lowpass(x: PackedFloat32Array, f: float, q := 0.707, rate := float(RATE)) -> PackedFloat32Array:
	var w := TAU * f / rate
	var al := sin(w) / (2.0 * q)
	var c := cos(w)
	return _biquad(x, (1.0 - c) / 2.0, 1.0 - c, (1.0 - c) / 2.0, 1.0 + al, -2.0 * c, 1.0 - al)


static func highpass(x: PackedFloat32Array, f: float, q := 0.707) -> PackedFloat32Array:
	var w := TAU * f / RATE
	var al := sin(w) / (2.0 * q)
	var c := cos(w)
	return _biquad(x, (1.0 + c) / 2.0, -(1.0 + c), (1.0 + c) / 2.0, 1.0 + al, -2.0 * c, 1.0 - al)


static func bandpass(x: PackedFloat32Array, f: float, q := 1.0) -> PackedFloat32Array:
	var w := TAU * f / RATE
	var al := sin(w) / (2.0 * q)
	var c := cos(w)
	return _biquad(x, al, 0.0, -al, 1.0 + al, -2.0 * c, 1.0 - al)


static func bell(x: PackedFloat32Array, f: float, db: float, q := 1.0) -> PackedFloat32Array:
	var a := pow(10.0, db / 40.0)
	var w := TAU * f / RATE
	var al := sin(w) / (2.0 * q)
	var c := cos(w)
	return _biquad(x, 1.0 + al * a, -2.0 * c, 1.0 - al * a, 1.0 + al / a, -2.0 * c, 1.0 - al / a)


static func high_shelf(x: PackedFloat32Array, f: float, db: float) -> PackedFloat32Array:
	var a := pow(10.0, db / 40.0)
	var w := TAU * f / RATE
	var c := cos(w)
	var al := sin(w) / 2.0 * sqrt(2.0)
	var s := 2.0 * sqrt(a) * al
	return _biquad(x,
			a * ((a + 1.0) + (a - 1.0) * c + s), -2.0 * a * ((a - 1.0) + (a + 1.0) * c), a * ((a + 1.0) + (a - 1.0) * c - s),
			(a + 1.0) - (a - 1.0) * c + s, 2.0 * ((a - 1.0) - (a + 1.0) * c), (a + 1.0) - (a - 1.0) * c - s)


# ===================== СИНТЕЗ =====================

static func noise(sec: float, seed_: int) -> PackedFloat32Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var out := silence(sec)
	for i in out.size():
		out[i] = rng.randf_range(-1.0, 1.0)
	return out


## Экспоненциальное затухание: за t60 с тише на 60 дБ; attack — нарастание
static func decay(x: PackedFloat32Array, t60: float, attack := 0.0005) -> PackedFloat32Array:
	var out := x.duplicate()
	var k := pow(0.001, 1.0 / (t60 * RATE))
	var env := 1.0
	var a := int(attack * RATE)
	for i in out.size():
		if i < a:
			out[i] *= float(i) / a
		else:
			out[i] *= env
			env *= k
	return out


## Тон с частотой, скользящей f0 → f1 за glide с, и затуханием t60
static func tone(f0: float, t60: float, f1 := 0.0, glide := 0.06, attack := 0.001) -> PackedFloat32Array:
	var out := silence(t60)
	var ph := 0.0
	var g := maxf(glide * RATE, 1.0)
	for i in out.size():
		var f := f0 if f1 <= 0.0 else lerpf(f0, f1, minf(i / g, 1.0))
		ph += TAU * f / RATE
		out[i] = sin(ph)
	return decay(out, t60, attack)


## Звенящее тело: набор неровных обертонов [[частота, громкость, t60, биения Гц]]
static func modes(parts: Array, seed_: int, attack := 0.0004) -> PackedFloat32Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var out := PackedFloat32Array()
	for p in parts:
		var f: float = p[0]
		var y := tone(f, p[2], 0.0, 0.0, attack)
		var beat: float = p[3] if p.size() > 3 else 0.0
		if beat > 0.0:
			y = mix(y, tone(f + beat, p[2] * 0.85, 0.0, 0.0, attack), -2.0)
		out = mix(out, y, linear_to_db(p[1]), rng.randf_range(0.0, 0.0006))
	return out


## Зал: 8 гребёнчатых и 4 всепропускающих фильтра (схема Freeverb)
static func reverb(x: PackedFloat32Array, room := 0.8, damp := 0.35, wet := 0.25, tail := 1.2, predelay := 0.012) -> PackedFloat32Array:
	var src := x.duplicate()
	src.resize(x.size() + int(tail * RATE))
	var acc := PackedFloat32Array()
	acc.resize(src.size())
	var pre := int(predelay * RATE)
	for len_ in [1116, 1188, 1277, 1356, 1422, 1491, 1557, 1617]:
		var buf := PackedFloat32Array()
		buf.resize(len_)
		var store := 0.0
		var idx := 0
		for i in src.size():
			var inp := src[i - pre] if i >= pre else 0.0
			var y := buf[idx]
			store = y * (1.0 - damp) + store * damp
			buf[idx] = inp * 0.06 + store * room
			idx = (idx + 1) % len_
			acc[i] += y
	for len_ in [556, 441, 341, 225]:
		var buf := PackedFloat32Array()
		buf.resize(len_)
		var idx := 0
		for i in acc.size():
			var b := buf[idx]
			var v := acc[i]
			buf[idx] = v + b * 0.5
			acc[i] = b - v
			idx = (idx + 1) % len_
	for i in src.size():
		src[i] = src[i] + acc[i] * wet
	return src


## Бесшовная петля: конец перетекает в начало на xf секунд
static func loopify(x: PackedFloat32Array, xf := 1.0) -> PackedFloat32Array:
	var n := int(xf * RATE)
	var out := x.slice(0, x.size() - n)
	for i in n:
		var t := float(i) / n
		out[i] = out[i] * sqrt(t) + x[x.size() - n + i] * sqrt(1.0 - t)
	return out


## Лимитер с опережением: прижимает одиночные щелчки, чтобы остальное было
## слышно (threshold_db — относительно пика). Возвращает пик -1 дБ
static func limit(x: PackedFloat32Array, threshold_db: float, release := 0.03) -> PackedFloat32Array:
	x = normalize(x, 0.0)
	var th := db_to_linear(threshold_db)
	var ahead := int(0.002 * RATE)
	var rel := exp(-1.0 / (release * RATE))
	var need := PackedFloat32Array()
	need.resize(x.size())
	need.fill(1.0)
	for i in x.size():
		var a := absf(x[i])
		if a > th:
			for k in range(maxi(i - ahead, 0), i + 1):
				need[k] = minf(need[k], th / a)
	var g := 1.0
	for i in x.size():
		g = minf(need[i], 1.0 - (1.0 - g) * rel)
		x[i] *= g
	return normalize(x, -1.0)
