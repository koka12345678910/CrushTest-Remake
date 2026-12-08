extends SceneTree
## Новая земля и обрывы reference_map из присланных наборов.
##
## Исходники — чёткие картинки в reference_map_level/textures/src/hd/ (там .gdignore):
##   ground_*.png — текстуры земли (островок на прозрачном фоне, берётся
##   середина), cliff_ledge.png / cliff_chasm.png — полосы стены плато и кромки
##   пропасти, stairs.png — лестница. Старые листы в textures/source/ больше
##   не используются (кроме пиксельного варианта PIXEL_FACES).
## Всё готовое пишется в reference_map_level/textures/terrain/ как .res
## (импорт не нужен, как у relief_shade.res).
##
## Шаги (по умолчанию все по порядку):
##   tiles  — 9 квадратов земли: выравнивание света, бесшовность, резкость,
##            один Texture2DArray (ground_layers.res);
##   masks  — маски атласов земли: где в старом рисунке «листва/грязь»,
##            которую шейдер заменяет новой землёй (камень, ямы, кровь,
##            вода остаются как были);
##   wear   — карта вытоптанности мира: у дорог, домов и лагеря меньше травы;
##   cliffs — стены плато заново из скальных кусков набора + лестницы;
##   stairs — только лестницы в проходах стены (src/hd/stairs_v2_*), см. STAIRS_V2;
##   apply  — вешает материал на слои земли, прячет старый слой Cliffs,
##            добавляет CliffFace и лестницы. Сцена правится на месте.
##
## Запуск:
##   godot --headless --path . -s res://tools/build_terrain.gd -- [шаги...]
## После правки коллизии навмеш пересобирать не нужно: коллизия не меняется.

const SRC := "res://reference_map_level/textures/source/"
const OUT := "res://reference_map_level/textures/terrain/"
const SCENE := "res://reference_map_level/reference_map.tscn"
const SHADER := "res://reference_map_level/shaders/terrain_ground.gdshader"

## Мир карты (как camera_limits): x, y, w, h
## Ширина 9408: карта раздвинута tools/widen_map.gd (2026-11-18)
const WORLD := Rect2i(-3520, -704, 9408, 5120)

var lvl: Node
var report: Array[String] = []


func _initialize() -> void:
	var steps := Array(OS.get_cmdline_user_args())
	if steps.is_empty():
		steps = ["tiles", "masks", "wear", "zones", "cliffs", "canyon", "apply"]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var need_scene := false
	for s in steps:
		if s in ["wear", "cliffs", "canyon", "apply", "stairs"]:
			need_scene = true
	if need_scene:
		lvl = (load(SCENE) as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_MAIN)
	for s in steps:
		var t := Time.get_ticks_msec()
		call("_step_" + s)
		report.append("  (%s: %.1f c)" % [s, (Time.get_ticks_msec() - t) / 1000.0])
	for r in report:
		print(r)
	quit()


func _src_image(name: String) -> Image:
	var img := Image.load_from_file(ProjectSettings.globalize_path(SRC + name))
	img.convert(Image.FORMAT_RGBA8)
	return img


## bptc — большие картинки-рисунки (стены обрыва и каньона): сжатие BPTC,
## в 4 раза меньше видеопамяти (несжатые были 85 МБ, а у встроенной
## видеокарты ноутбука это общая оперативка). Маски (wear, zones, маски
## атласов) не сжимаются: шейдер читает в них точные значения
func _save_tex(img: Image, name: String, bptc := false) -> Error:
	if bptc and not img.is_compressed() and img.get_width() % 4 == 0 and img.get_height() % 4 == 0:
		img = img.duplicate() as Image
		img.convert(Image.FORMAT_RGBA8)
		img.compress(Image.COMPRESS_BPTC, Image.COMPRESS_SOURCE_GENERIC)
	var tex := ImageTexture.create_from_image(img)
	return ResourceSaver.save(tex, OUT + name, ResourceSaver.FLAG_COMPRESS)


static func _lum(c: Color) -> float:
	return c.r * 0.3 + c.g * 0.59 + c.b * 0.11


static func _smooth(a: float, b: float, x: float) -> float:
	var t := clampf((x - a) / (b - a), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)


# ───────────────────────── плитки земли ─────────────────────────
# Квадраты на листе 1536x1024: центры и порядок слоёв в массиве.
# Слои: 0 грязь, 1 грязь с галькой, 2 грязь с камнями, 3 крупные камни,
#       4 редкая трава, 5 трава пятнами, 6 трава, 7 и 8 густая трава.
## Полная детализация: плитка 256 текселей на tile_world (112) мировых px —
## при обычном зуме ~1 тексель на пиксель экрана, без растяжения.
## PIXEL_GROUND = true — вариант пиксель-арт (112 текселей, палитра
## GROUND_COLORS); тогда в шейдере pixel_size = 1.
const PIXEL_GROUND := false
const TILE := 112 if PIXEL_GROUND else 256
const CROP := 256
## Цветов в общей палитре земли (только для пиксель-арт)
const GROUND_COLORS := 40
const SQ_CENTERS := [
	Vector2i(152, 160), Vector2i(419, 160), Vector2i(686, 160),
	Vector2i(152, 430), Vector2i(419, 430), Vector2i(686, 430),
	Vector2i(152, 700), Vector2i(419, 700), Vector2i(686, 700)]
const LAYER_FROM_SQ := [0, 1, 6, 2, 3, 7, 4, 5, 8]


## Чёткие текстуры (src/hd, по одной на картинку 1254x1254, круглый
## «островок» на прозрачном фоне): [файл, сторона квадрата из середины,
## сдвиг квадрата, отразить]. Квадрат уменьшается до TILE — рисунок
## в ~2.8 раза мельче исходника, след ботинка ~14 px мира.
## Слои: 0 грязь, 1 грязь с галькой, 2 грязь с камнями, 3 крупные камни,
##       4 редкая трава (лесная подстилка), 5 трава пятнами (сырая почва
##       с мхом), 6 трава, 7/8 густая; 9 болотная грязь, 10 багровый мох.
const HD_DIR := "res://reference_map_level/textures/src/hd/"
const GROUND_HD := [
	# Партия 8 (ART_PROMPTS_GROUND.md): текстуры на весь кадр, площадка ~5×5 м,
	# без следов (прежние ground_dirt_tracks / ground_cracked — с великанскими
	# отпечатками современной подошвы)
	["ground_trodden_v2", 1254, Vector2i.ZERO, false],
	["ground_pebbles_v2", 1254, Vector2i.ZERO, false],
	["ground_stony_round", 720, Vector2i.ZERO, false],
	["ground_stony", 720, Vector2i.ZERO, false],
	["ground_forest_floor", 720, Vector2i.ZERO, false],
	["ground_wet_soil", 720, Vector2i.ZERO, false],
	["ground_grass_flowers", 560, Vector2i.ZERO, false],
	["ground_grass_flowers", 560, Vector2i.ZERO, true],
	["ground_grass_flowers", 500, Vector2i(30, 30), false],
	["ground_swamp", 720, Vector2i.ZERO, false],
	["ground_crimson_moss", 720, Vector2i.ZERO, false],
]


func _hd_image(name: String) -> Image:
	var img := Image.load_from_file(ProjectSettings.globalize_path(HD_DIR + name + ".png"))
	img.convert(Image.FORMAT_RGBA8)
	return img


func _step_tiles() -> void:
	var images: Array[Image] = []
	for spec in GROUND_HD:
		var src := _hd_image(spec[0])
		var crop: int = spec[1]
		var c: Vector2i = src.get_size() / 2 + spec[2]
		var img := src.get_region(Rect2i(c - Vector2i(crop / 2, crop / 2), Vector2i(crop, crop)))
		if spec[3]:
			img.flip_x()
		# Квадрат должен быть целиком непрозрачным
		var holes := 0
		for y in range(0, crop, 4):
			for x in range(0, crop, 4):
				if img.get_pixel(x, y).a < 0.9:
					holes += 1
		if holes > 0:
			report.append("tiles: %s — %d прозрачных точек в квадрате, уменьши сторону" % [spec[0], holes])
		img.resize(TILE, TILE, Image.INTERPOLATE_LANCZOS)
		img = _flatten_light(img)
		img = _tileable(img, true)
		img = _tileable(img, false)
		img = _unsharp(img, 0.3)
		if PIXEL_GROUND:
			img = _wrap_resize(img, TILE)
			img = _unsharp(img, 0.45)
		images.append(img)
	if PIXEL_GROUND:
		# Общая палитра на все плитки — переходы между ними без чужих оттенков
		var pal := _palette(images, GROUND_COLORS)
		for li in images.size():
			images[li] = _quantize(images[li], pal)
	# Texture2DArray не сохраняется в .res с картинками, поэтому слои
	# пишутся полосой PNG и импортируются Godot как 2D-массив (9 срезов).
	# После шага нужен импорт: godot --headless --path . --import
	var strip := Image.create(TILE * images.size(), TILE, false, Image.FORMAT_RGBA8)
	for li in images.size():
		strip.blit_rect(images[li], Rect2i(0, 0, TILE, TILE), Vector2i(li * TILE, 0))
	var png := ProjectSettings.globalize_path(OUT + "ground_layers.png")
	var err := strip.save_png(png)
	var f := FileAccess.open(png + ".import", FileAccess.WRITE)
	f.store_string("[remap]\n\nimporter=\"2d_array_texture\"\ntype=\"CompressedTexture2DArray\"\n\n"
		+ "[params]\n\ncompress/mode=0\nmipmaps/generate=true\nmipmaps/limit=-1\n"
		+ "slices/horizontal=%d\nslices/vertical=1\n" % images.size())
	f.close()
	# Превью: каждый слой 2x2 повтором — видно, есть ли швы
	var prev_dir := OS.get_environment("TERRAIN_PREVIEW")
	if prev_dir != "":
		var sheet_out := Image.create(TILE * 2 * 3, TILE * 2 * 4, false, Image.FORMAT_RGBA8)
		for li in images.size():
			var im := images[li]
			for k in 4:
				sheet_out.blit_rect(im, Rect2i(0, 0, TILE, TILE),
					Vector2i((li % 3) * TILE * 2 + (k % 2) * TILE, (li / 3) * TILE * 2 + (k / 2) * TILE))
		sheet_out.save_png(prev_dir + "/tiles_preview.png")
	report.append("tiles: %d слоёв %dx%d (%s)" % [images.size(), TILE, TILE, error_string(err)])


## Убирает крупные перепады света внутри квадрата (виньетка, пятна):
## иначе при повторе плитка читается клеткой.
func _flatten_light(img: Image) -> Image:
	var n := img.get_width()
	var low := img.duplicate() as Image
	low.resize(6, 6, Image.INTERPOLATE_LANCZOS)
	low.resize(n, n, Image.INTERPOLATE_CUBIC)
	var mean := Color(0, 0, 0)
	for y in n:
		for x in n:
			mean += img.get_pixel(x, y)
	mean = mean / float(n * n)
	var out := Image.create(n, n, false, Image.FORMAT_RGBA8)
	for y in n:
		for x in n:
			var c := img.get_pixel(x, y)
			var l := low.get_pixel(x, y)
			var k := 0.85
			out.set_pixel(x, y, Color(
				clampf(c.r + (mean.r - l.r) * k, 0.0, 1.0),
				clampf(c.g + (mean.g - l.g) * k, 0.0, 1.0),
				clampf(c.b + (mean.b - l.b) * k, 0.0, 1.0), 1.0))
	return out


## Бесшовность по одной оси: смесь с копией, сдвинутой на половину.
## У краёв берётся сдвинутая копия (её середина непрерывна через край),
## в середине — исходник (там шов сдвинутой копии). Переход идёт по
## «высоте» (яркости): травинки и камни перекрывают друг друга, а не
## просвечивают двоением.
func _tileable(img: Image, horizontal: bool) -> Image:
	var n := img.get_width()
	var out := Image.create(n, n, false, Image.FORMAT_RGBA8)
	var half := n / 2
	for y in n:
		for x in n:
			var a := img.get_pixel(x, y)
			var b: Color
			var d: float
			if horizontal:
				b = img.get_pixel((x + half) % n, y)
				d = minf(x, n - 1 - x) / float(half)
			else:
				b = img.get_pixel(x, (y + half) % n)
				d = minf(y, n - 1 - y) / float(half)
			var base := _smooth(0.12, 0.8, d)
			var mid := 1.0 - absf(base * 2.0 - 1.0)
			var t := clampf(base + (_lum(a) - _lum(b)) * 3.0 * mid, 0.0, 1.0)
			# Почти резкий выбор: полупрозрачная смесь двух копий — это двоение
			# и мыло, а травинка поверх травинки читается чётко
			t = _smooth(0.38, 0.62, t)
			out.set_pixel(x, y, b.lerp(a, t))
	return out


## Нерезкая маска с малым радиусом (~1 px): возвращает мелкую резкость,
## не трогая крупный свет. Альфа не меняется.
static func _unsharp(img: Image, amount: float) -> Image:
	var w := img.get_width()
	var h := img.get_height()
	var blur := img.duplicate() as Image
	blur.resize(maxi(w / 2, 1), maxi(h / 2, 1), Image.INTERPOLATE_BILINEAR)
	blur.resize(w, h, Image.INTERPOLATE_BILINEAR)
	var a := img.get_data()
	var b := blur.get_data()
	for i in range(0, a.size(), 4):
		for ch in 3:
			a[i + ch] = clampi(int(a[i + ch] + (a[i + ch] - b[i + ch]) * amount), 0, 255)
	return Image.create_from_data(w, h, false, Image.FORMAT_RGBA8, a)


## Уменьшение бесшовной плитки без шва на краях: уменьшается 3x3 повтор,
## берётся середина
static func _wrap_resize(img: Image, size: int) -> Image:
	var n := img.get_width()
	var big := Image.create(n * 3, n * 3, false, Image.FORMAT_RGBA8)
	for k in 9:
		big.blit_rect(img, Rect2i(0, 0, n, n), Vector2i((k % 3) * n, (k / 3) * n))
	big.resize(size * 3, size * 3, Image.INTERPOLATE_LANCZOS)
	return big.get_region(Rect2i(size, size, size, size))


## Палитра k-means по непрозрачным пикселям картинок
static func _palette(images: Array, k: int) -> PackedColorArray:
	var px := PackedFloat32Array()
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	for img: Image in images:
		var d := img.get_data()
		var n := d.size() / 4
		var step := maxi(1, n / 6000)
		for i in range(rng.randi() % step, n, step):
			if d[i * 4 + 3] > 127:
				px.append_array(PackedFloat32Array([d[i * 4] / 255.0, d[i * 4 + 1] / 255.0, d[i * 4 + 2] / 255.0]))
	var cnt := px.size() / 3
	var cen := PackedFloat32Array()
	for j in k:
		var i := rng.randi() % cnt
		cen.append_array(PackedFloat32Array([px[i * 3], px[i * 3 + 1], px[i * 3 + 2]]))
	for it in 14:
		var sum := PackedFloat32Array()
		sum.resize(k * 4)
		for i in cnt:
			var best := 0
			var bd := INF
			for j in k:
				var d := _cdist(px[i * 3], px[i * 3 + 1], px[i * 3 + 2], cen[j * 3], cen[j * 3 + 1], cen[j * 3 + 2])
				if d < bd:
					bd = d
					best = j
			sum[best * 4] += px[i * 3]
			sum[best * 4 + 1] += px[i * 3 + 1]
			sum[best * 4 + 2] += px[i * 3 + 2]
			sum[best * 4 + 3] += 1.0
		for j in k:
			if sum[j * 4 + 3] > 0.0:
				for ch in 3:
					cen[j * 3 + ch] = sum[j * 4 + ch] / sum[j * 4 + 3]
			else:
				var i := rng.randi() % cnt
				for ch in 3:
					cen[j * 3 + ch] = px[i * 3 + ch]
	var out := PackedColorArray()
	for j in k:
		out.append(Color(cen[j * 3], cen[j * 3 + 1], cen[j * 3 + 2]))
	return out


## Расстояние цветов с упором на яркость (глаз к ней чувствительнее)
static func _cdist(r1: float, g1: float, b1: float, r2: float, g2: float, b2: float) -> float:
	var dr := r1 - r2
	var dg := g1 - g2
	var db := b1 - b2
	return dr * dr * 2.0 + dg * dg * 4.0 + db * db * 3.0


## Каждый пиксель — ближайший цвет палитры; альфа жёсткая (пиксель-арт)
static func _quantize(img: Image, pal: PackedColorArray) -> Image:
	var d := img.get_data()
	var cache := {}
	for i in range(0, d.size(), 4):
		if d[i + 3] < 128:
			d[i] = 0
			d[i + 1] = 0
			d[i + 2] = 0
			d[i + 3] = 0
			continue
		var key := ((d[i] >> 2) << 12) | ((d[i + 1] >> 2) << 6) | (d[i + 2] >> 2)
		var idx: int = cache.get(key, -1)
		if idx < 0:
			var r := d[i] / 255.0
			var g := d[i + 1] / 255.0
			var b := d[i + 2] / 255.0
			var bd := INF
			for j in pal.size():
				var dd := _cdist(r, g, b, pal[j].r, pal[j].g, pal[j].b)
				if dd < bd:
					bd = dd
					idx = j
			cache[key] = idx
		d[i] = int(pal[idx].r * 255.0 + 0.5)
		d[i + 1] = int(pal[idx].g * 255.0 + 0.5)
		d[i + 2] = int(pal[idx].b * 255.0 + 0.5)
		d[i + 3] = 255
	return Image.create_from_data(img.get_width(), img.get_height(), false, Image.FORMAT_RGBA8, d)


## Кусок листа вдвое крупнее (Lanczos) и с резкостью: стены и лестницы
## на экране увеличены ~в 1.8 раза, билинейное растяжение исходника мылит
static func _hi_res(img: Image, rect: Rect2i) -> Image:
	var r := img.get_region(rect)
	r.resize(rect.size.x * 2, rect.size.y * 2, Image.INTERPOLATE_LANCZOS)
	return _unsharp(r, 0.9)


# ───────────────────────── маски атласов ─────────────────────────
# Шейдер узнаёт атлас по размеру текстуры и берёт его маску.
# Маска вдвое меньше атласа (клетка 32 px → 16 текселей).
const ATLASES := {
	"medieval_ground.png": "mask_medieval.res",
	"reskin_tiles.png": "mask_reskin.res",
	"canyon.png": "mask_canyon.res",
}


func _step_masks() -> void:
	for atlas in ATLASES:
		var img := Image.load_from_file(ProjectSettings.globalize_path(
			"res://reference_map_level/textures/" + atlas))
		img.convert(Image.FORMAT_RGBA8)
		var w := img.get_width() / 2
		var h := img.get_height() / 2
		var src := img.get_data()
		var sw := img.get_width()
		var raw := PackedFloat32Array()
		raw.resize(w * h)
		var cnt := 0
		for y in h:
			for x in w:
				var r := 0.0
				var g := 0.0
				var b := 0.0
				var a := 0.0
				for k in 4:
					var i := ((y * 2 + k / 2) * sw + x * 2 + k % 2) * 4
					r += src[i]
					g += src[i + 1]
					b += src[i + 2]
					a += src[i + 3]
				var v := _ground_key(r / 1020.0, g / 1020.0, b / 1020.0) if a > 500.0 else 0.0
				raw[y * w + x] = v
		# Сглаживание 3x3 и контраст: края мягкие, но без серой каши
		var out := PackedByteArray()
		out.resize(w * h)
		for y in h:
			for x in w:
				var s := 0.0
				var n := 0
				for dy in range(-1, 2):
					var yy := y + dy
					if yy < 0 or yy >= h:
						continue
					for dx in range(-1, 2):
						var xx := x + dx
						if xx < 0 or xx >= w:
							continue
						s += raw[yy * w + xx]
						n += 1
				var v := _smooth(0.25, 0.75, s / n)
				if atlas == "medieval_ground.png" and y < 512:
					v = 1.0            # верхний квадрат 1024x1024 — сама «листва»
				# Лесная подстилка: тёмные кляксы, трещины и камушки в ней
				# смотрелись ямами на новой земле — заменяется вся. reskin —
				# ряды 0..39, medieval — 64..95 (на карте других рядов в земле нет)
				if atlas == "reskin_tiles.png" and y < 40 * 16:
					v = 1.0
				if atlas == "medieval_ground.png" and y >= 64 * 16 and y < 96 * 16:
					v = 1.0
				out[y * w + x] = int(v * 255.0)
				if v > 0.5:
					cnt += 1
		var mimg := Image.create_from_data(w, h, false, Image.FORMAT_L8, out)
		var err := _save_tex(mimg, ATLASES[atlas])
		var prev_dir := OS.get_environment("TERRAIN_PREVIEW")
		if prev_dir != "":
			mimg.save_png(prev_dir + "/" + ATLASES[atlas].get_basename() + ".png")
		report.append("mask %s: %dx%d, земля %.0f%% (%s)" % [
			atlas, w, h, 100.0 * cnt / (w * h), error_string(err)])


## «Это старая земля?» по цвету тексела: тёплая бурая листва и грязь,
## тёмный зелёный мох. Серый камень, чёрные ямы, кровь, бирюзовая вода — нет.
static func _ground_key(r: float, g: float, b: float) -> float:
	var mx := maxf(r, maxf(g, b))
	var mn := minf(r, minf(g, b))
	var sat := mx - mn
	var lum := r * 0.3 + g * 0.59 + b * 0.11
	if lum < 0.03:
		return 0.0
	if r > g * 2.6 + 0.06:
		return 0.0                     # кровь
	var warm := _smooth(0.03, 0.08, r - b) * _smooth(0.02, 0.05, g - b * 0.9)
	var moss := _smooth(0.0, 0.035, g - b) * _smooth(-0.04, 0.0, g - r) * _smooth(0.9, 0.7, b / maxf(g, 0.001))
	var v := maxf(warm, moss)
	v *= _smooth(0.025, 0.06, sat)    # серое — камень
	v *= _smooth(0.62, 0.45, lum)     # яркое — доски, кость, металл
	return v


# ───────────────────────── вытоптанность ─────────────────────────
## Тексель — 8 мировых px. R — насколько земля вытоптана (0 — трава).
const WEAR_PX := 8


func _step_wear() -> void:
	var w := WORLD.size.x / WEAR_PX
	var h := WORLD.size.y / WEAR_PX
	var f := PackedFloat32Array()
	f.resize(w * h)
	# Мощёные дороги и площади, городские тайлы
	for ln in ["Stone", "Town"]:
		var l := lvl.get_node(ln) as TileMapLayer
		var cell := int(l.tile_set.tile_size.x * l.scale.x)
		for c in l.get_used_cells():
			_wear_rect(f, w, h, Rect2(Vector2(c * cell), Vector2(cell, cell)), 1.0)
	# Дома (вокруг них натоптано), лагерь целиком
	var houses := 0
	for n in lvl.get_node("Objects").get_children():
		if n is Sprite2D and String(n.name).begins_with("House"):
			var r := (n as Sprite2D).get_rect()
			var xf := (n as Sprite2D).global_transform
			var rr := Rect2(xf * r.position, (xf * r.end) - (xf * r.position)).abs()
			_wear_rect(f, w, h, rr.grow(10), 1.0)
			houses += 1
	var camp := lvl.get_node_or_null("Objects/RuinedCamp")
	if camp:
		var cg := camp.get_node_or_null("Ground") as TileMapLayer
		if cg:
			var cell := cg.tile_set.tile_size.x * cg.scale.x
			var ur := cg.get_used_rect()
			var p := (camp as Node2D).position + Vector2(ur.position) * cell
			_wear_rect(f, w, h, Rect2(p, Vector2(ur.size) * cell), 1.0)
	# Размытие: трава редеет к дороге плавно (~60 px)
	for i in 4:
		f = _box_blur(f, w, h, 3)
	# Шумы для шейдера запекаются сюда же (дешевле одной выборкой, чем
	# считать на каждый пиксель): G — крупные пятна травы, B — смена
	# вариантов земли, A — неровность света и каменистые места.
	var noises: Array[FastNoiseLite] = []
	for spec in [[560.0, 11], [210.0, 23], [360.0, 37]]:
		var nz := FastNoiseLite.new()
		nz.noise_type = FastNoiseLite.TYPE_VALUE_CUBIC
		nz.seed = spec[1]
		nz.frequency = 1.0 / spec[0]
		nz.fractal_type = FastNoiseLite.FRACTAL_FBM
		nz.fractal_octaves = 3
		noises.append(nz)
	var out := PackedByteArray()
	out.resize(w * h * 4)
	for y in h:
		for x in w:
			var i := y * w + x
			var wx := WORLD.position.x + (x + 0.5) * WEAR_PX
			var wy := WORLD.position.y + (y + 0.5) * WEAR_PX
			out[i * 4] = int(clampf(f[i] * 1.5, 0.0, 1.0) * 255.0)
			for k in 3:
				var v := clampf(noises[k].get_noise_2d(wx, wy) * 0.85 + 0.5, 0.0, 1.0)
				out[i * 4 + 1 + k] = int(v * 255.0)
	var img := Image.create_from_data(w, h, false, Image.FORMAT_RGBA8, out)
	var err := _save_tex(img, "wear.res")
	var prev_dir := OS.get_environment("TERRAIN_PREVIEW")
	if prev_dir != "":
		img.save_png(prev_dir + "/wear.png")
	report.append("wear: %dx%d, домов %d (%s)" % [w, h, houses, error_string(err)])


# ───────────────────────── зоны ─────────────────────────
## Болото на юге (как MIRE в replace_trees.gd, с тем же «вождением» границы
## шумом): R = 1 — болото. Тексель 16 мировых px.
const ZONE_PX := 16
## 2026-11-18: болото убрано с карты по плану Хольмвика (holmvik_blockout.gd
## clean обнулил R в zones.res) — пустой прямоугольник, чтобы перезапуск
## шага zones его не вернул. Было Rect2(-1800, 2200, 3900, 1750)
const MIRE := Rect2()


func _step_zones() -> void:
	var w := WORLD.size.x / ZONE_PX
	var h := WORLD.size.y / ZONE_PX
	var warp := FastNoiseLite.new()
	warp.seed = 3
	warp.frequency = 1.0 / 900.0
	var f := PackedFloat32Array()
	f.resize(w * h)
	for y in h:
		for x in w:
			var wp := Vector2(WORLD.position.x + (x + 0.5) * ZONE_PX, WORLD.position.y + (y + 0.5) * ZONE_PX)
			var p := wp + Vector2(warp.get_noise_2d(wp.x, wp.y), warp.get_noise_2d(wp.y + 777.0, wp.x - 333.0)) * 260.0
			f[y * w + x] = 1.0 if MIRE.has_point(p) else 0.0
	for i in 3:
		f = _box_blur(f, w, h, 4)
	# G — проклятый лес: где лежат клетки PurpleGround (край размыт ~100 px,
	# дальше его рвёт шум в шейдере)
	var pg := PackedFloat32Array()
	pg.resize(w * h)
	var pl := lvl.get_node("PurpleGround") as TileMapLayer
	var pcell := pl.tile_set.tile_size.x * pl.scale.x
	for c in pl.get_used_cells():
		var wx := int((c.x * pcell + pcell * 0.5 - WORLD.position.x) / ZONE_PX)
		var wy := int((c.y * pcell + pcell * 0.5 - WORLD.position.y) / ZONE_PX)
		if wx >= 0 and wy >= 0 and wx < w and wy < h:
			pg[wy * w + wx] = 1.0
	for i in 3:
		pg = _box_blur(pg, w, h, 3)
	var d := PackedByteArray()
	d.resize(w * h * 4)
	for i in w * h:
		d[i * 4] = int(clampf(f[i], 0.0, 1.0) * 255.0)
		d[i * 4 + 1] = int(clampf(pg[i] * 1.6, 0.0, 1.0) * 255.0)
		d[i * 4 + 3] = 255
	var img := Image.create_from_data(w, h, false, Image.FORMAT_RGBA8, d)
	report.append("zones: %dx%d (%s)" % [w, h, error_string(_save_tex(img, "zones.res"))])


func _wear_rect(f: PackedFloat32Array, w: int, h: int, r: Rect2, v: float) -> void:
	var x0 := clampi(int((r.position.x - WORLD.position.x) / WEAR_PX), 0, w - 1)
	var y0 := clampi(int((r.position.y - WORLD.position.y) / WEAR_PX), 0, h - 1)
	var x1 := clampi(int(ceil((r.end.x - WORLD.position.x) / WEAR_PX)), 0, w)
	var y1 := clampi(int(ceil((r.end.y - WORLD.position.y) / WEAR_PX)), 0, h)
	for y in range(y0, y1):
		for x in range(x0, x1):
			f[y * w + x] = maxf(f[y * w + x], v)


func _box_blur(f: PackedFloat32Array, w: int, h: int, r: int) -> PackedFloat32Array:
	var tmp := PackedFloat32Array()
	tmp.resize(w * h)
	for y in h:
		var s := 0.0
		for x in range(-r, r + 1):
			s += f[y * w + clampi(x, 0, w - 1)]
		for x in w:
			tmp[y * w + x] = s / (2 * r + 1)
			s += f[y * w + clampi(x + r + 1, 0, w - 1)] - f[y * w + clampi(x - r, 0, w - 1)]
	var out := PackedFloat32Array()
	out.resize(w * h)
	for x in w:
		var s := 0.0
		for y in range(-r, r + 1):
			s += tmp[clampi(y, 0, h - 1) * w + x]
		for y in h:
			out[y * w + x] = s / (2 * r + 1)
			s += tmp[clampi(y + r + 1, 0, h - 1) * w + x] - tmp[clampi(y - r, 0, h - 1) * w + x]
	return out


# ───────────────────────── обрывы ─────────────────────────
# Стены плато (слой Cliffs) запекаются заново: по каждому столбцу стены
# (верх y0 — низ y1, как в relief_shade) кладётся столбец скалы из прямых
# кусков набора с травой поверху. Верх скального фаса куска совпадает с
# верхом стены, низ — с подножием, лёгкая бахрома травы свисает над кромкой.
# Куски сшиваются по тёмным расщелинам между колоннами — шов не виден.
# Затенение (ReliefShade) остаётся поверх, коллизия не меняется.

const CLIFF_TEX := "cliff_face.res"
## Текселей запечённой стены на мировой px
## Пиксель-арт для стен, кромки провала и лестниц (1 тексель = 1 px мира,
## палитра, жёсткая альфа). false — детальный вид: 2 текселя на px мира,
## все цвета, мягкий край, сглаживание при выводе.
const PIXEL_FACES := false
const CF := 1 if PIXEL_FACES else 2
const FACE_FILTER := CanvasItem.TEXTURE_FILTER_NEAREST if PIXEL_FACES else CanvasItem.TEXTURE_FILTER_LINEAR
## Прямые куски с травой на rock_set.png (без торцов)
const CLIFF_PIECES := [Rect2i(26, 23, 181, 182), Rect2i(246, 22, 186, 181)]
## Лестница на rock_set.png
const STAIRS_RECT := Rect2i(11, 905, 168, 158)

var _rock: Image
## Те же куски вдвое крупнее и резче — из них берётся цвет стены
var _rock_hi: Image
var _rock_pal := PackedColorArray()
## Цветов в палитре скал
const ROCK_COLORS := 28
## Порог упорядоченного дизеринга 4x4 (0..1)
const BAYER4 := [0.03, 0.53, 0.16, 0.66, 0.78, 0.28, 0.91, 0.41, 0.22, 0.72, 0.09, 0.59, 0.97, 0.47, 0.84, 0.34]


## Масштаб куска к миру (src px на мировой px), считается по стенам плато
var _face_k := 0.0


## Стены и кромка пропасти — из чётких полос (src/hd): скала с травяным
## гребнем сверху, по горизонтали бесшовная
const CLIFF_STRIP := "cliff_ledge_v2"
const CANYON_STRIP := "cliff_chasm_v2"
## Кромка (где кончается дёрн и начинается камень), px исходника. У полос
## партии 7 трава тёмно-оливковая и «зелёный» признак её не находит
## (ART_PROMPTS_HOLMVIK_7.md); прежние полосы (_v1 нет в словаре) — авто
const STRIP_LIP := {"cliff_ledge_v2": 190.0, "cliff_chasm_v2": 160.0}
## Лестница — отдельная картинка (src/hd/stairs.png)
const STAIRS_HD := "stairs"
## Сколько мировых px занимает вся высота полосы пропасти (трава, скала,
## уход в темноту): видимая глубина кромки ограничена 46 px (_smooth_runs)
const CANYON_FACE_PX := 58.0
## Ступенька стены плато: крутизна кромки (px по y на px по x), с которой
## скала берётся плоско, без сдвига столбцов (см. _bake_faces)
const STEEP_FROM := 0.5
const STEEP_TO := 1.2
## ...и во сколько раз столбец выше обычной стены (растяжение полосы)
const TALL_FROM := 1.3
const TALL_TO := 1.6
## Сколько px полосы под кромкой (трава, корни) не идёт в плоскую скалу
const STEEP_SKIP := 40.0


func _step_cliffs() -> void:
	report.append(_bake_faces(["Cliffs"], false, 14, true, CLIFF_TEX, "terrain_cliff_origin", CLIFF_STRIP))
	var st := _hd_image(STAIRS_HD)
	st = st.get_region(st.get_used_rect())
	# В .res хватит 512 px: на карте лестница ~100x90 px мира (x CF)
	var s := 512.0 / maxf(st.get_width(), st.get_height())
	st.premultiply_alpha()
	st.resize(roundi(st.get_width() * s), roundi(st.get_height() * s), Image.INTERPOLATE_LANCZOS)
	st = _unpremultiply(st)
	report.append("лестница: %s" % error_string(_save_tex(st, "stairs.res")))


# Кромка пропасти (слои Canyon и Chasm): серые скальные полосы старого
# рисунка — тоже стены, только низ уходит в темноту провала. Полоса
# кладётся без растяжения, к низу уходит во тьму (так нарисована).
func _step_canyon() -> void:
	report.append(_bake_faces(["Canyon", "Chasm"], true, 5, false, "canyon_face.res", "terrain_canyon_origin", CANYON_STRIP))


static func _unpremultiply(img: Image) -> Image:
	var d := img.get_data()
	for i in range(0, d.size(), 4):
		var a := d[i + 3]
		if a < 8:
			d[i] = 0
			d[i + 1] = 0
			d[i + 2] = 0
			d[i + 3] = 0
			continue
		for ch in 3:
			d[i + ch] = clampi(int(d[i + ch] * 255.0 / a + 0.5), 0, 255)
	return Image.create_from_data(img.get_width(), img.get_height(), false, Image.FORMAT_RGBA8, d)


## Темнота провала: вместе с камнем кромки — одна область, стена кромки
## рисуется только от её верха (иначе каждый камень внутри провала
## получал свою «кромку с травой»)
static func _void_key(c: Color) -> bool:
	return c.a > 0.5 and _lum(c) < 0.07


## Серый камень старого рисунка (кромка провала), не земля и не чернота
static func _rock_key(c: Color) -> bool:
	var mx := maxf(c.r, maxf(c.g, c.b))
	var mn := minf(c.r, minf(c.g, c.b))
	var l := _lum(c)
	return c.a > 0.5 and mx - mn < 0.075 and l > 0.13 and l < 0.62


## Полосы партии 7 по краям рваные (несколько px полупрозрачной кромки):
## на стыке кусков они просвечивали землёй — тонкие вертикальные швы.
## Края срезаются до столбцов, где камень от кромки до низа сплошной
## (у пропасти низ уходит в прозрачность — смотрится верхняя половина)
static func _crop_strip_ends(img: Image, lip: int) -> Image:
	var w := img.get_width()
	var y1 := mini(img.get_height(), lip + 260)
	var cov := PackedFloat32Array()
	cov.resize(w)
	var best := 0.0
	for x in w:
		var n := 0
		var c := 0
		for y in range(lip, y1, 2):
			n += 1
			if img.get_pixel(x, y).a > 0.95:
				c += 1
		cov[x] = float(c) / maxf(n, 1)
		best = maxf(best, cov[x])
	var a := 0
	while a < w / 4 and cov[a] < best * 0.98:
		a += 1
	var b := w - 1
	while b > w * 3 / 4 and cov[b] < best * 0.98:
		b -= 1
	# Ещё пара px внутрь: полупрозрачная кайма бывает шире порога
	a += 2
	b -= 2
	print("[build_terrain] полоса: края срезаны %d..%d из %d" % [a, b, w])
	return img.get_region(Rect2i(a, 0, b - a + 1, img.get_height()))


func _bake_faces(layer_names: Array, rock_only: bool, min_run: int, stretch: bool,
		tex_name: String, meta: String, strip: String) -> String:
	var rock := _hd_image(strip)
	if STRIP_LIP.has(strip):
		rock = _crop_strip_ends(rock, int(STRIP_LIP[strip]))
	var cell := 16
	var rect := Rect2i()
	var first := true
	for ln in layer_names:
		for c in (lvl.get_node(ln) as TileMapLayer).get_used_cells():
			var r := Rect2i(c * cell, Vector2i(cell, cell))
			rect = r if first else rect.merge(r)
			first = false
	rect = rect.grow(16)
	var ww := rect.size.x
	var wh := rect.size.y
	# Контур скал по тайлам, 1 тексель = 1 мировой px
	var solid := PackedByteArray()
	solid.resize(ww * wh)
	var imgs := {}
	for ln in layer_names:
		var layer := lvl.get_node(ln) as TileMapLayer
		for c in layer.get_used_cells():
			var src := layer.tile_set.get_source(layer.get_cell_source_id(c)) as TileSetAtlasSource
			if src == null:
				continue
			if not imgs.has(src.texture.resource_path):
				var im := src.texture.get_image()
				if im.is_compressed():
					im.decompress()
				imgs[src.texture.resource_path] = im
			var img: Image = imgs[src.texture.resource_path]
			var region := src.get_tile_texture_region(layer.get_cell_atlas_coords(c))
			var alt := layer.get_cell_alternative_tile(c)
			var fh := (alt & TileSetAtlasSource.TRANSFORM_FLIP_H) != 0
			var fv := (alt & TileSetAtlasSource.TRANSFORM_FLIP_V) != 0
			var step: int = region.size.x / cell
			var bx: int = c.x * cell - rect.position.x
			var by: int = c.y * cell - rect.position.y
			for ty in cell:
				for tx in cell:
					var sx: int = (cell - 1 - tx) if fh else tx
					var sy: int = (cell - 1 - ty) if fv else ty
					var px := img.get_pixel(region.position.x + sx * step + step / 2,
							region.position.y + sy * step + step / 2)
					if ((_rock_key(px) or _void_key(px)) if rock_only else px.a > 0.5):
						solid[(by + ty) * ww + bx + tx] = 1
	# Столбцы стены
	var runs := []          # [x, y0, y1]
	var hs: Array[int] = []
	for x in ww:
		var y := 0
		while y < wh:
			if solid[y * ww + x] == 0:
				y += 1
				continue
			var y0 := y
			var y1 := y
			var gap := 0
			var yy := y + 1
			while yy < wh and gap <= 8:
				if solid[yy * ww + x] == 1:
					y1 = yy
					gap = 0
				else:
					gap += 1
				yy += 1
			y = y1 + 1
			if y1 - y0 + 1 >= min_run:
				runs.append([x, y0, y1])
				hs.append(y1 - y0 + 1)
	# Верх и низ стены — по соседним столбцам: у тайлов они ступеньками
	runs = _smooth_runs(runs, ww, 46, 12) if not stretch else _smooth_runs(runs, ww, 100000, 12)
	hs.sort()
	var hp_med: int = hs[hs.size() / 2] if hs.size() > 0 else 80

	# Куски: кромка травы и подножие по каждому столбцу, расщелины
	var pieces := []
	var face_hs: Array[float] = []
	var grass_hs: Array[float] = []
	for pr: Rect2i in [rock.get_used_rect()]:
		var lip := PackedFloat32Array()
		var foot := PackedFloat32Array()
		var lum := PackedFloat32Array()
		for cx in range(pr.position.x, pr.end.x):
			var top := -1
			var bot := -1
			for cy in range(pr.position.y, pr.end.y):
				if rock.get_pixel(cx, cy).a > 0.6:
					if top < 0:
						top = cy
					bot = cy
			var lp := top
			var run := 0
			for cy in range(top, bot):
				var p := rock.get_pixel(cx, cy)
				if p.g - (p.r + p.b) * 0.5 < 0.03:
					run += 1
					if run >= 3:
						lp = cy - 2
						break
				else:
					run = 0
			lip.append(lp)
			grass_hs.append(lp - top)
			foot.append(bot)
			face_hs.append(bot - lp)
			var s := 0.0
			for cy in range(lp, bot):
				s += _lum(rock.get_pixel(cx, cy))
			lum.append(s / maxf(bot - lp, 1))
		# Расщелины — локальные минимумы яркости столбца
		var crev: Array[int] = []
		for i in range(3, lum.size() - 3):
			var v := lum[i]
			if v <= lum[i - 1] and v <= lum[i + 1] and v <= lum[i - 2] and v <= lum[i + 2] \
					and v < (lum[i - 3] + lum[i + 3]) * 0.5 - 0.01:
				crev.append(i)
		# Гребень травы на полосе волнистый: если каждый столбец тянуть от
		# своей кромки, скала рвётся на вертикальные полосы. Кромка и низ —
		# общие для всей полосы, волны травы остаются в самой картинке
		var ls := Array(lip)
		ls.sort()
		var fs := Array(foot)
		fs.sort()
		var lp_all: float = ls[int(ls.size() * 0.35)]
		var ft_all: float = fs[fs.size() / 2]
		if STRIP_LIP.has(strip):
			lp_all = STRIP_LIP[strip]
			for i in face_hs.size():
				face_hs[i] = ft_all - lp_all
			grass_hs.clear()
			grass_hs.append(lp_all - pr.position.y)
		for i in lip.size():
			lip[i] = lp_all
			foot[i] = ft_all
		pieces.append({"x": pr.position.x, "lip": lip, "foot": foot, "crev": crev, "w": pr.size.x})
	face_hs.sort()
	var face_med: float = face_hs[face_hs.size() / 2]
	# Масштаб: высота фаса куска ~ типичная высота стены
	var k: float = face_med / (float(hp_med) if stretch else CANYON_FACE_PX)
	_face_k = k
	# Исходник уменьшается так, чтобы на тексель стены приходился ~1 его
	# пиксель: выборка без растяжения и без усреднения — резко
	var hik := clampf(CF / k, 0.05, 1.0)
	var hi := rock.duplicate() as Image
	hi.premultiply_alpha()
	hi.resize(maxi(roundi(rock.get_width() * hik), 2), maxi(roundi(rock.get_height() * hik), 2), Image.INTERPOLATE_LANCZOS)
	hi = _unpremultiply(hi)
	hi = _unsharp(hi, 0.3)
	grass_hs.sort()
	var grass_med: float = grass_hs[grass_hs.size() / 2]

	# Раскладка кусков вдоль x (одна на всю карту стен — соседние столбцы
	# любой стены непрерывны)
	var bw := ww * CF
	var bh := wh * CF
	var col_piece := PackedInt32Array()
	var col_src := PackedFloat32Array()
	col_piece.resize(bw)
	col_src.resize(bw)
	# Стык кусков — плавный: несколько px мира после стыка видна ещё и
	# продолжающаяся старая часть полосы (col_prev), её вес col_w гаснет
	var col_prev := PackedFloat32Array()
	var col_w := PackedFloat32Array()
	col_prev.resize(bw)
	col_w.resize(bw)
	var blend_n := 10 * CF
	var old_sc := 0.0
	var since := blend_n
	var rng := RandomNumberGenerator.new()
	rng.seed = 7041
	var pi := 0
	var sc: float = pieces[0]["crev"][0]
	var stop := _next_stop(pieces[0], sc, rng, k)
	for bx in bw:
		col_piece[bx] = pi
		col_src[bx] = sc
		col_prev[bx] = old_sc
		col_w[bx] = 0.0 if since >= blend_n else 1.0 - _smooth(0.0, 1.0, float(since) / blend_n)
		sc += k / CF
		old_sc += k / CF
		since += 1
		if sc >= stop:
			old_sc = sc
			since = 0
			pi = rng.randi() % pieces.size()
			var cr: Array[int] = pieces[pi]["crev"]
			sc = cr[rng.randi() % maxi(cr.size() - 2, 1)]
			stop = _next_stop(pieces[pi], sc, rng, k)

	# Запекание
	var out := Image.create(bw, bh, false, Image.FORMAT_RGBA8)
	out.fill(Color(0, 0, 0, 0))
	# Трава над кромкой: столько, сколько её нарисовано над скалой
	var fringe := clampf(grass_med / k, 6.0, 13.0)
	var steeps := _steep_runs(runs, ww, hp_med) if stretch else PackedFloat32Array()
	if not stretch:
		steeps.resize(runs.size())
	for ri in runs.size():
		var r: Array = runs[ri]
		var x: int = r[0]
		var y0: int = r[1]
		var y1: int = r[2]
		var hp := float(y1 - y0 + 1)
		# Крутой боковой край провала с камеры почти не виден: стена кромки
		# там гаснет (иначе трава каждого столбца — косые полосы)
		var side := 1.0
		if not stretch and r.size() > 3:
			side = 1.0 - _smooth(0.9, 2.6, r[3])
			if side <= 0.0:
				continue
		var fr := fringe * side
		# Ступенька кромки (стена плато спускается на уровень ниже): столбцы
		# там сдвинуты друг относительно друга на 3–5 px, и если каждый
		# столбец тянуть от своего верха, скала срезается в косые полосы
		# («размазано»). На крутом участке скала берётся плоско, по мировому
		# y (зеркальный повтор скальной части полосы), сдвига нет.
		var steep: float = steeps[ri]
		for sub in CF:
			var bx: int = x * CF + sub
			var p: Dictionary = pieces[col_piece[bx]]
			var ci := clampi(int(col_src[bx]), 0, p["w"] - 1)
			var sx: float = p["x"] + col_src[bx]
			var lp: float = p["lip"][ci]
			var ft: float = p["foot"][ci]
			for byy in range(int((y0 - fr) * CF), (y1 + 1) * CF):
				if byy < 0 or byy >= bh:
					continue
				var wy := float(byy) / CF
				var sy: float
				var fade := 1.0
				if wy < y0:
					sy = lp - (y0 - wy) * k
					fade = 1.0 - _smooth(0.65, 1.0, (y0 - wy) / maxf(fr, 0.5))
				elif stretch:
					sy = lp + (wy - y0) / hp * (ft - lp + 1.0)
				else:
					# Без растяжения: верх куска у кромки, к низу гаснет в провал
					sy = lp + fmod((wy - y0) * k, maxf(ft - lp - 6.0, 8.0))
					fade = _smooth(0.0, 1.0, (y1 + 1 - wy) / 16.0)
				var c := _bilinear(hi, (sx + 0.5) * hik - 0.5, (sy + 0.5) * hik - 0.5)
				if col_w[bx] > 0.0:
					var sx2: float = p["x"] + minf(col_prev[bx], p["w"] - 1.0)
					c = c.lerp(_bilinear(hi, (sx2 + 0.5) * hik - 0.5, (sy + 0.5) * hik - 0.5), col_w[bx])
				if steep > 0.0 and stretch and wy >= y0:
					# Под самой кромкой остаётся обычный верх (корни, край)
					var w_pl := steep * _smooth(0.0, 6.0, wy - y0)
					if w_pl > 0.0:
						var cp := _rock_tile(hi, hik, p, col_src[bx], wy, k, lp, ft)
						if col_w[bx] > 0.0:
							cp = cp.lerp(_rock_tile(hi, hik, p, col_prev[bx], wy, k, lp, ft), col_w[bx])
						cp.a = 1.0
						c = c.lerp(cp, w_pl)
						# Низ ступеньки — ровный мягкий край
						fade = lerpf(fade, _smooth(0.0, 3.0, y1 + 1 - wy), w_pl)
				var a := _smooth(0.2, 0.85, c.a) * fade * side
				if PIXEL_FACES:
					# Пиксель-арт: альфа жёсткая, затухание — упорядоченным дизерингом
					if a <= BAYER4[(byy % 4) * 4 + bx % 4]:
						continue
					a = 1.0
				elif a <= 0.0 or out.get_pixel(bx, byy).a > a:
					continue
				out.set_pixel(bx, byy, Color(c.r, c.g, c.b, a))
	if PIXEL_FACES:
		if _rock_pal.is_empty():
			_rock_pal = _palette([hi], ROCK_COLORS)
		out = _quantize(out, _rock_pal)
	var err := _save_tex(out, tex_name, true)
	lvl.set_meta(meta, rect.position)
	var prev_dir := OS.get_environment("TERRAIN_PREVIEW")
	if prev_dir != "":
		out.save_png(prev_dir + "/" + tex_name.get_basename() + ".png")
	return "%s: %d столбцов, стена ~%d px, фас куска ~%.0f px, масштаб %.2f, %dx%d (%s)" % [
		tex_name, runs.size(), hp_med, face_med, k, bw, bh, error_string(err)]


## Доля «плоской» скалы у каждого столбца стены (0 — обычная полоса от
## кромки до подножия, 1 — скала по мировому y): крутая кромка, изгиб
## подножия или сильное растяжение. Сглажена по соседним столбцам той же
## стены, чтобы переход не давал вертикального шва.
func _steep_runs(runs: Array, ww: int, hp_med: int) -> PackedFloat32Array:
	var raw := PackedFloat32Array()
	raw.resize(runs.size())
	var by_x := []
	by_x.resize(ww)
	for i in ww:
		by_x[i] = []
	for i in runs.size():
		var r: Array = runs[i]
		by_x[r[0]].append(i)
		if r.size() > 4:
			var hp := float(r[2] - r[1] + 1)
			raw[i] = maxf(_smooth(STEEP_FROM, STEEP_TO, maxf(r[3], r[4])),
					_smooth(TALL_FROM, TALL_TO, hp / hp_med))
	var out := PackedFloat32Array()
	out.resize(runs.size())
	var rad := 8
	for i in runs.size():
		var r: Array = runs[i]
		var s := 0.0
		var n := 0.0
		for dx in range(-rad, rad + 1):
			var xx: int = r[0] + dx
			if xx < 0 or xx >= ww:
				continue
			for j: int in by_x[xx]:
				var q: Array = runs[j]
				if q[2] >= r[1] and q[1] <= r[2]:
					var wgt := 1.0 - absf(dx) / (rad + 1.0)
					s += raw[j] * wgt
					n += wgt
		# Сглаживание не гасит сам крутой участок
		out[i] = maxf(s / maxf(n, 0.001), raw[i] * 0.85)
	return out


## Скала без растяжения: скальная часть полосы (ниже травы и корней)
## повторяется по мировому y. Каждый повтор сдвинут по x (по хешу номера),
## стык — короткий переход в следующий повтор: ни зеркальных «бантиков»,
## ни видимой линии.
func _rock_tile(hi: Image, hik: float, p: Dictionary, u: float, wy: float,
		k: float, lp: float, ft: float) -> Color:
	var band := maxf(ft - lp - STEEP_SKIP - 8.0, 32.0)
	var t := wy * k
	var idx := floorf(t / band)
	var f := t - idx * band
	var c := _rock_at(hi, hik, p, u, idx, f, lp)
	var blend := 24.0
	if f > band - blend:
		c = c.lerp(_rock_at(hi, hik, p, u, idx + 1.0, f - band, lp), _smooth(band - blend, band, f))
	return c


func _rock_at(hi: Image, hik: float, p: Dictionary, u: float, idx: float, f: float, lp: float) -> Color:
	var w: float = p["w"]
	var h := fposmod(sin(idx * 12.9898 + 4.1) * 43758.5453, 1.0)
	var sx: float = p["x"] + fposmod(u + h * w, w)
	return _bilinear(hi, (sx + 0.5) * hik - 0.5, (lp + STEEP_SKIP + f + 0.5) * hik - 0.5)


## Кромка провала нарисована ступеньками пикселей: верх и низ каждого
## столбца усредняются с соседними столбцами (той же кромки), глубина
## скалы ограничена — ниже она уходит в темноту, а не висит полосами.
func _smooth_runs(runs: Array, ww: int, max_depth: int, rad: int) -> Array:
	var by_x := []
	by_x.resize(ww)
	for i in ww:
		by_x[i] = []
	for r in runs:
		by_x[r[0]].append(r)
	var out := []
	for r in runs:
		var x: int = r[0]
		var s0 := 0.0
		var s1 := 0.0
		var n := 0.0
		for dx in range(-rad, rad + 1):
			var xx := x + dx
			if xx < 0 or xx >= ww:
				continue
			for q in by_x[xx]:
				if q[2] >= r[1] - 12 and q[1] <= r[2] + 12:
					var wgt := 1.0 - absf(dx) / (rad + 1.0)
					s0 += q[1] * wgt
					s1 += mini(q[2], q[1] + max_depth) * wgt
					n += wgt
		# Одиночные столбики (серые крапинки в провале) — не стена
		if n < 4.5:
			continue
		var y0 := int(round(s0 / n))
		var y1 := int(round(s1 / n))
		if y1 - y0 >= 4:
			out.append([x, y0, y1])
	# Крутизна кромки (px по y на px по x): у соседей через 4 столбца — та же
	# кромка (ближайший верх)
	var ox := []
	ox.resize(ww)
	for i in ww:
		ox[i] = []
	for r in out:
		ox[r[0]].append(r)
	# r[4] — то же для подножия (у того же соседа)
	for r in out:
		var sl := 0.0
		var sf := 0.0
		for dx in [-4, 4]:
			var xx: int = r[0] + dx
			var best := 1e9
			var bf := 1e9
			if xx >= 0 and xx < ww:
				for q in ox[xx]:
					if absf(q[1] - r[1]) < best:
						best = absf(q[1] - r[1])
						bf = absf(q[2] - r[2])
			sl = maxf(sl, minf(best, 60.0) / 4.0)
			sf = maxf(sf, minf(bf, 60.0) / 4.0)
		r.append(sl)
		r.append(sf)
	return out


func _next_stop(p: Dictionary, from: float, rng: RandomNumberGenerator, k: float) -> float:
	var crev: Array[int] = p["crev"]
	# Кусок полосы между стыками — 50..140 px мира
	var min_len := (50.0 + rng.randf() * 90.0) * k
	for c in crev:
		if c >= from + min_len:
			return c
	return crev[crev.size() - 1] if crev[crev.size() - 1] > from + 4 else from + 8


static func _bilinear(img: Image, x: float, y: float) -> Color:
	var x0 := clampi(int(floor(x)), 0, img.get_width() - 2)
	var y0 := clampi(int(floor(y)), 0, img.get_height() - 2)
	var fx := clampf(x - x0, 0.0, 1.0)
	var fy := clampf(y - y0, 0.0, 1.0)
	var a := img.get_pixel(x0, y0).lerp(img.get_pixel(x0 + 1, y0), fx)
	var b := img.get_pixel(x0, y0 + 1).lerp(img.get_pixel(x0 + 1, y0 + 1), fx)
	return a.lerp(b, fy)


# ───────────────────────── сцена ─────────────────────────
## Слои, у которых в атласах есть старая земля
const GROUND_LAYERS := ["FrameGround", "Ground", "GroundDetail", "PurpleGround", "Stone",
	"South", "Canyon", "Chasm", "Water"]
const MATERIAL := OUT + "ground_material.tres"


func _step_apply() -> void:
	# Материал — отдельным файлом: параметры земли правятся в одном месте
	var mat := ShaderMaterial.new()
	mat.shader = load(SHADER)
	mat.set_shader_parameter("ground_layers", load(OUT + "ground_layers.png"))
	mat.set_shader_parameter("mask_medieval", load(OUT + "mask_medieval.res"))
	mat.set_shader_parameter("mask_reskin", load(OUT + "mask_reskin.res"))
	mat.set_shader_parameter("mask_canyon", load(OUT + "mask_canyon.res"))
	mat.set_shader_parameter("wear_map", load(OUT + "wear.res"))
	mat.set_shader_parameter("wear_rect", Vector4(WORLD.position.x, WORLD.position.y, WORLD.size.x, WORLD.size.y))
	mat.set_shader_parameter("zone_map", load(OUT + "zones.res"))
	mat.set_shader_parameter("zone_rect", Vector4(WORLD.position.x, WORLD.position.y, WORLD.size.x, WORLD.size.y))
	if ResourceLoader.exists(MATERIAL):
		# Подобранные вручную параметры не затираются
		var old := load(MATERIAL) as ShaderMaterial
		# path_* — tools/forest_paths.gd, cobble_* — tools/cobble_road.gd
		for p in ["brightness", "tint", "grass_bias", "path_map", "path_rect",
				"cobble_layers", "cobble_map", "cobble_rect"]:
			var v = old.get_shader_parameter(p)
			if v != null:
				mat.set_shader_parameter(p, v)
	var err := ResourceSaver.save(mat, MATERIAL)
	mat = ResourceLoader.load(MATERIAL, "", ResourceLoader.CACHE_MODE_REPLACE)
	for ln in GROUND_LAYERS:
		(lvl.get_node(ln) as CanvasItem).material = mat
	# Слои провала — тот же материал, но старый серый камень кромки уходит
	# в темноту (стену кромки рисует CanyonFace)
	var void_mat := mat.duplicate() as ShaderMaterial
	void_mat.set_shader_parameter("rock_to_void", 1.0)
	ResourceSaver.save(void_mat, OUT + "ground_material_chasm.tres")
	void_mat = ResourceLoader.load(OUT + "ground_material_chasm.tres", "", ResourceLoader.CACHE_MODE_REPLACE)
	for ln in ["Canyon", "Chasm"]:
		(lvl.get_node(ln) as CanvasItem).material = void_mat
	# Проклятый лес: багровый мох по зоне (G в zones.res); фиолетовый тон
	# со слоя земли снят — он обрывал новую землю прямой линией по клеткам
	(lvl.get_node("PurpleGround") as CanvasItem).modulate = Color.WHITE

	# Стены: старый слой прячется (он только картинка, коллизия отдельно)
	var cliffs := lvl.get_node("Cliffs") as TileMapLayer
	cliffs.visible = false
	for n in ["CliffFace", "CanyonFace", "CliffStairs0", "CliffStairs1"]:
		var old := lvl.get_node_or_null(n)
		if old:
			lvl.remove_child(old)
			old.free()
	var face := Sprite2D.new()
	face.name = "CliffFace"
	face.texture = ResourceLoader.load(OUT + CLIFF_TEX, "", ResourceLoader.CACHE_MODE_REPLACE)
	face.centered = false
	var origin: Vector2i = lvl.get_meta("terrain_cliff_origin", Vector2i.ZERO)
	face.position = Vector2(origin)
	face.scale = Vector2(1.0 / CF, 1.0 / CF)
	face.texture_filter = FACE_FILTER
	lvl.add_child(face)
	face.owner = lvl
	lvl.move_child(face, cliffs.get_index() + 1)
	# Кромка пропасти — сразу над слоем провала (под водой и стенами плато)
	if lvl.has_meta("terrain_canyon_origin"):
		var cf := Sprite2D.new()
		cf.name = "CanyonFace"
		cf.texture = ResourceLoader.load(OUT + "canyon_face.res", "", ResourceLoader.CACHE_MODE_REPLACE)
		cf.centered = false
		cf.position = Vector2(lvl.get_meta("terrain_canyon_origin") as Vector2i)
		cf.scale = Vector2(1.0 / CF, 1.0 / CF)
		cf.texture_filter = FACE_FILTER
		lvl.add_child(cf)
		cf.owner = lvl
		lvl.move_child(cf, lvl.get_node("Chasm").get_index() + 1)

	var i := _place_stairs()
	lvl.set_meta("terrain_v1", true)

	var ps := PackedScene.new()
	var err2 := ps.pack(lvl)
	if err2 == OK:
		err2 = ResourceSaver.save(ps, SCENE)
	report.append("apply: материал на %d слоёв (%s), стены и %d лестницы, сцена (%s)" % [
		GROUND_LAYERS.size(), error_string(err), i, error_string(err2)])


# ───────────────────────── лестницы ─────────────────────────
# Свои картинки на каждый проход (src/hd, порядок — как relief_stairs):
# длинная для высокого прохода у форта, короткая и широкая для восточного.
# Вписываются БЕЗ растяжения: масштаб — наибольший из «по ширине прохода» и
# «по высоте стены», картинка по центру прохода, верх на кромке. Прежняя
# версия растягивала одну картинку под каждый проход, лестница стояла косо.
const STAIRS_V2 := ["stairs_v3_long", "stairs_v3_short"]
const ArtUtil := preload("res://tools/art_util.gd")


## Отдельный шаг: только лестницы, остальное в сцене не трогается
func _step_stairs() -> void:
	var n := _place_stairs()
	var ps := PackedScene.new()
	var err := ps.pack(lvl)
	if err == OK:
		err = ResourceSaver.save(ps, SCENE)
	report.append("stairs: %d лестницы, сцена (%s)" % [n, error_string(err)])


func _place_stairs() -> int:
	var shade := lvl.get_node("ReliefShade")
	# Тон — как у камня стены рядом: картинки GPT заметно светлее карты
	var rock := Color(0.29, 0.26, 0.21)
	var face := lvl.get_node_or_null("CliffFace") as Sprite2D
	if face and face.texture:
		var fi := face.texture.get_image()
		if fi.is_compressed():
			fi.decompress()
		fi.convert(Image.FORMAT_RGBA8)
		rock = ArtUtil.mean_color(fi)
	var i := 0
	for r: Rect2 in lvl.get_meta("relief_stairs", []):
		var src := ArtUtil.load_hd(HD_DIR, STAIRS_V2[mini(i, STAIRS_V2.size() - 1)])
		src = ArtUtil.clean_edges(src.get_region(src.get_used_rect()))
		# Ступени в тон стены (чуть светлее: по ним ходят, их должно быть видно)
		src = ArtUtil.match_tone(src, rock.lightened(0.03), 1.1)
		var k := maxf(r.size.x * 1.25 / src.get_width(), (r.size.y + 14.0) / src.get_height())
		var w := int(round(src.get_width() * k))
		var h := int(round(src.get_height() * k))
		# Своя картинка ровно под размер на карте (CF текселей на px мира)
		var im := ArtUtil.resize_clean(src, w * CF, h * CF)
		im = ArtUtil.unsharp(im, 0.35)
		_save_tex(im, "stairs_%d.res" % i)
		var s := lvl.get_node_or_null("CliffStairs%d" % i) as Sprite2D
		if s == null:
			s = Sprite2D.new()
			s.name = "CliffStairs%d" % i
			lvl.add_child(s)
			s.owner = lvl
			lvl.move_child(s, shade.get_index() + 1 + i)
		s.texture = ResourceLoader.load(OUT + "stairs_%d.res" % i, "", ResourceLoader.CACHE_MODE_REPLACE)
		s.centered = false
		s.scale = Vector2(1.0 / CF, 1.0 / CF)
		s.texture_filter = FACE_FILTER
		# Бортики заходят на торцы стены, низ — на нижнюю землю
		s.position = Vector2(round(r.position.x + r.size.x * 0.5 - w * 0.5), r.position.y - 8.0)
		report.append("  лестница %d: %s, %dx%d px мира" % [i, STAIRS_V2[mini(i, STAIRS_V2.size() - 1)], w, h])
		i += 1
	return i
