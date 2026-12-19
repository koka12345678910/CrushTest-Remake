extends SceneTree
## holmvik_map.gd — картинка для карты Хольмвика (клавиша M,
## reference_map_level/scripts/world_map.gd).
##
## Карта — это сама карта уровня, снятая сверху днём (без ночи), склеенная
## из 9 кадров внахлёст и приглушённая под тёмный UI: меньше насыщенности,
## тёплый тон. Крупно — потому что карту можно приблизить. Перерисовывать после
## больших правок карты:
##
## 1. Снять 9 кадров (не headless — нужен рендер), зум 0.6:
##    godot --path . --resolution 1920x1080 res://tools/map_shot.tscn --
##        --out=<папка>/t --zoom=0.6 --bright --map --quality=3 --hero=5800,4300
##        --at="-1408,210;1496,210;4400,210;-1408,1863;1496,1863;4400,1863;-1408,3516;1496,3516;4400,3516"
##    (--quality=3 обязательно: на слабой видеокарте авто-качество уменьшает
##    кадр, и части не сходятся)
## 2. godot --headless --path . -s res://tools/holmvik_map.gd -- <папка>
## 3. godot --headless --path . --import
##
## WORLD здесь и в world_map.gd должен совпадать с camera_limits у
## Objects/PlayerSpawn (holmvik_approach.gd расширил его до края карты).

const WORLD := Rect2(-3008, -690, 9008, 5106)
## Зум съёмки = px картинки на px мира
const SHOT_ZOOM := 0.6
const SHOT_SIZE := Vector2i(1920, 1080)
const XS: Array[float] = [-1408.0, 1496.0, 4400.0]
const YS: Array[float] = [210.0, 1863.0, 3516.0]
## Кратно 4 — иначе сжатие видеокарты дорисует край
const OUT_SIZE := Vector2i(5404, 3064)
const OUT := "res://reference_map_level/textures/holmvik_map.webp"


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		push_error("Нужна папка с кадрами t_0..t_8.png")
		quit(1)
		return
	var rows: Array[Image] = []
	for yi in YS.size():
		var row: Array[Image] = []
		for xi in XS.size():
			var f := "%s/t_%d.png" % [args[0], yi * XS.size() + xi]
			var shot := Image.load_from_file(f)
			if shot == null or shot.get_size() != SHOT_SIZE:
				push_error("кадр %s: нет или не %s — снимать с --quality=3" % [f, SHOT_SIZE])
				quit(1)
				return
			shot.convert(Image.FORMAT_RGBA8)
			row.append(shot)
		rows.append(_join(row, XS, WORLD.position.x, OUT_SIZE.x, true))
	var canvas := _join(rows, YS, WORLD.position.y, OUT_SIZE.y, false)
	canvas = _grade(canvas)
	var err := canvas.save_webp(ProjectSettings.globalize_path(OUT), true, 0.9)
	print("[holmvik_map] %dx%d -> %s (%s)" % [canvas.get_width(), canvas.get_height(), OUT, error_string(err)])
	quit(0 if err == OK else 1)


## Склеить кадры в полосу: в нахлёсте один плавно переходит в другой — дым и
## огни в соседних кадрах разные, и резкий стык был бы виден
func _join(parts: Array[Image], centers: Array[float], from: float, length: int, across: bool) -> Image:
	var side := parts[0].get_height() if across else parts[0].get_width()
	var size := Vector2i(length, side) if across else Vector2i(side, length)
	var out := Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)
	var prev_end := 0
	for i in parts.size():
		var img := parts[i]
		var ext := img.get_width() if across else img.get_height()
		var at := roundi((centers[i] - from) * SHOT_ZOOM - ext * 0.5)
		if i > 0:
			var lap := prev_end - at
			for k in lap:
				var a := smoothstep(0.0, 1.0, (k + 0.5) / lap)
				for j in side:
					var p := Vector2i(k, j) if across else Vector2i(j, k)
					var c := img.get_pixelv(p)
					c.a = a
					img.set_pixelv(p, c)
		out.blend_rect(img, Rect2i(Vector2i.ZERO, img.get_size()), Vector2i(at, 0) if across else Vector2i(0, at))
		prev_end = at + ext
	return out


## Приглушить: насыщенность ×0.62, тёплый тон, тени чуть подняты, чтобы вблизи
## читались дома; края в лёгкую тень
func _grade(img: Image) -> Image:
	var w := img.get_width()
	var h := img.get_height()
	img.convert(Image.FORMAT_RGB8)
	var d := img.get_data()
	var curve := PackedFloat32Array()
	curve.resize(256)
	for i in 256:
		curve[i] = pow(i / 255.0, 0.86) * 255.0
	var i := 0
	for y in h:
		var v := (float(y) / h - 0.5) * 2.0
		for x in w:
			var u := (float(x) / w - 0.5) * 2.0
			var k := 0.95 * (1.0 - 0.3 * smoothstep(0.7, 1.25, sqrt(u * u * 0.8 + v * v)))
			var r := curve[d[i]]
			var g := curve[d[i + 1]]
			var b := curve[d[i + 2]]
			var l := r * 0.299 + g * 0.587 + b * 0.114
			d[i] = int(lerpf(l, r, 0.62) * k)
			d[i + 1] = int(lerpf(l, g, 0.62) * k * 0.91)
			d[i + 2] = int(lerpf(l, b, 0.62) * k * 0.77)
			i += 3
	return Image.create_from_data(w, h, false, Image.FORMAT_RGB8, d)
