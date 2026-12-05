extends SceneTree
## soften_creak.gd — мягкий скрип виселицы из ambience/rope_creak_*.wav.
##
## Исходный скрип верёвки — резкий, с писком на высоких частотах, и давил на
## уши. Здесь из него печётся ambience/gallows_creak_*.wav:
##   - низкие частоты оставлены, всё выше ~1.1 кГц срезано (два прохода
##     однополюсного фильтра — мягкий спад без звона);
##   - громкость ниже на 4 дБ, мягкое начало и долгое затухание хвоста.
## Файлы — WAV 16 бит, как исходники.
##
##   godot --headless --path . -s res://tools/soften_creak.gd

const SRC := "res://Sound/ambience/rope_creak_%d.wav"
const DST := "res://Sound/ambience/gallows_creak_%d.wav"
const CUTOFF_HZ := 1100.0
const GAIN_DB := -4.0
const FADE_IN_S := 0.04
const FADE_OUT_S := 0.35


func _initialize() -> void:
	for i in [1, 2]:
		var src := SRC % i
		var b := FileAccess.get_file_as_bytes(src)
		if b.size() <= 44:
			print("нет файла: ", src)
			continue
		var channels := b.decode_u16(22)
		var rate := b.decode_u32(24)
		var bits := b.decode_u16(34)
		if bits != 16:
			print("не 16 бит: ", src)
			continue
		var data_at := _find_data(b)
		var n := (b.size() - data_at) / 2 / channels
		# Моно: каналы складываются
		var s := PackedFloat32Array()
		s.resize(n)
		for k in n:
			var acc := 0.0
			for c in channels:
				acc += b.decode_s16(data_at + (k * channels + c) * 2) / 32768.0
			s[k] = acc / channels
		var a := 1.0 - exp(-TAU * CUTOFF_HZ / rate)
		for _pass in 2:
			var y := 0.0
			for k in n:
				y += a * (s[k] - y)
				s[k] = y
		var g := db_to_linear(GAIN_DB)
		var fi := int(FADE_IN_S * rate)
		var fo := int(FADE_OUT_S * rate)
		var out := PackedByteArray()
		out.resize(44 + n * 2)
		for k in n:
			var v := s[k] * g
			if k < fi:
				v *= float(k) / fi
			if k > n - fo:
				v *= pow(float(n - k) / fo, 1.6)
			out.encode_s16(44 + k * 2, int(clampf(v, -1.0, 1.0) * 32767.0))
		_header(out, rate, n)
		var dst := DST % i
		var f := FileAccess.open(dst, FileAccess.WRITE)
		f.store_buffer(out)
		f.close()
		print("записан ", dst, " (", n, " отсчётов, ", rate, " Гц)")
	quit()


func _find_data(b: PackedByteArray) -> int:
	var p := 12
	while p + 8 <= b.size():
		var id := b.slice(p, p + 4).get_string_from_ascii()
		var sz := b.decode_u32(p + 4)
		if id == "data":
			return p + 8
		p += 8 + sz + (sz & 1)
	return 44


func _header(out: PackedByteArray, rate: int, n: int) -> void:
	out.encode_u32(0, 0x46464952)  # RIFF
	out.encode_u32(4, 36 + n * 2)
	out.encode_u32(8, 0x45564157)  # WAVE
	out.encode_u32(12, 0x20746d66)  # fmt
	out.encode_u32(16, 16)
	out.encode_u16(20, 1)
	out.encode_u16(22, 1)
	out.encode_u32(24, rate)
	out.encode_u32(28, rate * 2)
	out.encode_u16(32, 2)
	out.encode_u16(34, 16)
	out.encode_u32(36, 0x61746164)  # data
	out.encode_u32(40, n * 2)
