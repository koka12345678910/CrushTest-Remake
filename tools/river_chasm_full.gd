extends SceneTree
## river_chasm_full.gd — река и пропасть reference_map во всю длину карты,
## водяные арки в стенах и большие ворота.
##
## Раньше река и пропасть начинались у y −136 и обрывались у y ≈ 2090/2160:
## их можно было обойти. Теперь обе идут от верхнего края земли (−704) до
## нижнего (4416), перейти можно только по мостам. Река на юге проходит под
## внутренней и Нижней стенами через арки и дальше рвом вдоль восточной стены.
##
## Шаги:
##   art   — textures/river_gate_hd.png/.json: gate_wide (ворота с широким
##           проходом) и wall_river (пролёт стены с аркой для реки);
##           textures/river_ext.png/.json: плитки продолжений (вода с берегом,
##           чернота пропасти с кромкой — та же полоса, что у старых краёв);
##           textures/chasm_ext_face.png: скальная грань под верхней кромкой.
##   apply — плитки в слои Water и Chasm, коллизия, уборка деревьев и
##           предметов из русла, арки, ворота, скалы по краям.
##
## Новый арт (ART_PROMPTS_RIVER_GATES.md): положить props_v8/gate_wide.png и
## props_v8/wall_river.png — art возьмёт их вместо собранных из старых картинок.
##
##   godot --headless --path . -s res://tools/river_chasm_full.gd -- art
##   godot --headless --path . --import
##   godot --headless --path . -s res://tools/normal_bake.gd -- river_gate_hd
##   godot --headless --path . --import
##   godot --headless --path . -s res://tools/river_chasm_full.gd -- apply
## Потом: solid_footprints apply → bake_navmesh → cull_hidden_ground →
## base_profiles → holmvik_map (карта на M).
## Повторять можно: свои узлы помечены метой, прежние клетки слоёв хранятся
## в мете слоя и возвращаются перед новой раскладкой. Повторный запуск
## battlefield_hd / holmvik_approach вернёт в русло свои предметы — после них
## запускать apply ещё раз.

const AU := preload("res://tools/art_util.gd")
const SCENE := "res://reference_map_level/reference_map.tscn"
const TEX := "res://reference_map_level/textures/"
const SRC7 := TEX + "src/hd/props_v7/"
const SRC8 := TEX + "src/hd/props_v8/"
const WALLS := TEX + "town_walls_hd"
const GATES := TEX + "river_gate_hd"
const EXT := TEX + "river_ext"
const FACE := TEX + "chasm_ext_face.png"
const STRIP := TEX + "src/hd/cliff_chasm_v2.png"
const META := "river_full"
const PREV := "river_full_prev"
const CELL := 16
const TOP := -720.0
const BOTTOM := 4432.0
## Колонок в атласе плиток
const COLS := 48

## Осевые: [середина x, y, полуширина]. Первая точка — внутри старого русла.
## Первые UNDER точек RIVER_S лишь заливают водой берег под верхней аркой
## (сквозь неё было видно траву): там старая река, её лодки и пристань не трогать
const UNDER := 2
const RIVER_S := [[1835, 1790, 66], [1835, 1880, 66], [1826, 2030, 58], [1845, 2120, 68], [1852, 2300, 66], [1846, 2425, 60], [1800, 2540, 56],
	[1795, 2640, 58], [1812, 2780, 76], [1822, 2980, 84], [1806, 3200, 70], [1824, 3420, 80], [1836, 3660, 72],
	[1818, 3880, 78], [1752, 4070, 92], [1772, 4250, 98], [1748, 4440, 96]]
const RIVER_N := [[2098, -60, 62], [2100, -150, 86], [2116, -340, 80], [2098, -520, 88], [2110, -730, 84]]
const CHASM_S := [[3790, 2050, 282], [3835, 2170, 262], [3995, 2400, 156], [4085, 2700, 122], [4054, 2990, 108],
	[4080, 3260, 130], [4130, 3480, 128], [4060, 3780, 112], [4090, 4040, 128], [4030, 4240, 118], [4060, 4440, 126]]
const CHASM_N := [[2726, -60, 66], [2727, -165, 99], [2772, -340, 84], [2742, -520, 104], [2700, -730, 92]]

## Водяные арки: [середина, основание y, какой пролёт стены заменить]
const ARCHES := [[Vector2(1835, 1881), false], [Vector2(1795, 2601), true]]
const ARCH_HALF := 64.0

const GATE_NODES := ["Objects/BO_InnerGate", "Objects/BO_OuterGate", "Objects/ED_gate_main_2470_2604"]
const GATE_WALLS := [["BO_InnerGate_L", "BO_InnerGate_R"], ["BO_OuterGate_L", "BO_OuterGate_R"], ["ED_Gate_L", "ED_Gate_R"]]
## Во сколько раз ворота крупнее прежних и насколько шире середина с аркой
const GATE_K := 1.35
const GATE_STRETCH := 1.18
## Ширина распахнутой створки (px прежней картинки; была 74)
const LEAF := 30.0

## Требушет стоял в русле
const MOVE := {"Objects/BF_bf_trebuchet_1820_3400": Vector2(1350, 3600)}
const LANTERN := ["Objects/TownLantern27", "Night/LanternTown27"]
const LANTERN_SHIFT := Vector2(-66, 0)

## Скалы по краям пропасти (атлас chasm_rocks_hd): [ключ, край (0 — левый), y, масштаб, отражение]
const ROCKS := [["s1_a", 0, 2200, 0.85, false], ["b9", 0, 2300, 0.9, false], ["b3", 1, 2330, 0.85, false],
	["s1_a", 1, 2560, 0.9, true], ["b6", 1, 2790, 0.9, false], ["b1", 0, 2990, 0.9, true], ["s2_d", 1, 3190, 0.8, false],
	["b3", 1, 3560, 0.9, true], ["b9", 0, 3720, 0.9, false], ["s1_a", 1, 3980, 0.85, false], ["b1", 0, 4180, 0.9, false],
	["b6", 0, -210, 0.8, false], ["b1", 1, -300, 0.85, true], ["b9", 0, -500, 0.8, true]]
const CORNER := Vector2(1966, 1908)
const CORNER_K := 0.85
const ROCK_TINT := Color(0.74, 0.66, 0.58)

var _noise := FastNoiseLite.new()


var _failed := false


func _initialize() -> void:
	_noise.seed = 23
	_noise.frequency = 1.0 / 70.0
	var args := OS.get_cmdline_user_args()
	if "art" in args:
		_art_gates()
		_art_ext()
	if "apply" in args:
		_apply()
	quit(1 if _failed else 0)


# ------------------------------------------------------------------ русла

## Затенение рельефа (ReliefShade) помнит старые концы пропасти: тёмная кромка
## ложилась прямой полосой поперёк нового русла. Чистим и рабочий слой, и
## исходник relief_soften.gd, иначе он вернёт полосу.
func _trim_old_shade(lvl: Node) -> void:
	var sp := lvl.get_node("ReliefShade") as Sprite2D
	var polys := [_polygon(CHASM_S, 0.0), _polygon(CHASM_N, 0.0)]
	var path := sp.texture.resource_path
	for p: String in [path, path.replace(".res", "_orig.res")]:
		if not ResourceLoader.exists(p):
			continue
		var img := _img(ResourceLoader.load(p, "", ResourceLoader.CACHE_MODE_IGNORE) as Texture2D)
		var n := 0
		for y in img.get_height():
			var wy := sp.position.y + (y + 0.5) * sp.scale.y
			if wy > -100.0 and wy < 2080.0:
				continue
			for x in img.get_width():
				var c := img.get_pixel(x, y)
				if c.a > 0.0 and _inside(Vector2(sp.position.x + (x + 0.5) * sp.scale.x, wy), polys):
					img.set_pixel(x, y, Color(c.r, c.g, c.b, 0.0))
					n += 1
		if n == 0:
			print("[river_full] %s: чисто" % p.get_file())
			continue
		var err := ResourceSaver.save(ImageTexture.create_from_image(img), p, ResourceSaver.FLAG_COMPRESS)
		print("[river_full] %s: убрано %d px старой кромки (%s)" % [p.get_file(), n, error_string(err)])


static func _at(axis: Array, y: float) -> Vector2:
	var up: bool = axis[0][1] < axis[-1][1]
	var pts := axis if up else axis.duplicate()
	if not up:
		pts.reverse()
	y = clampf(y, pts[0][1], pts[-1][1])
	var i := 0
	while i < pts.size() - 2 and y > pts[i + 1][1]:
		i += 1
	var t: float = smoothstep(pts[i][1], pts[i + 1][1], y) * 0.5 + 0.5 * (y - pts[i][1]) / (pts[i + 1][1] - pts[i][1])
	return Vector2(lerpf(pts[i][0], pts[i + 1][0], t), lerpf(pts[i][2], pts[i + 1][2], t))


## Левый и правый край на высоте y, с мелкой неровностью
func _edges(axis: Array, y: float) -> Vector2:
	var c := _at(axis, y)
	return Vector2(c.x - c.y + _noise.get_noise_2d(y, 11.0) * 9.0, c.x + c.y + _noise.get_noise_2d(y, 900.0) * 9.0)


static func _span(axis: Array) -> Vector2:
	var a: float = axis[0][1]
	var b: float = axis[-1][1]
	return Vector2(maxf(minf(a, b), TOP), minf(maxf(a, b), BOTTOM))


func _polygon(axis: Array, grow: float, step := 20.0) -> PackedVector2Array:
	var s := _span(axis)
	var l := PackedVector2Array()
	var r := PackedVector2Array()
	var y := s.x
	while true:
		var e := _edges(axis, y)
		l.append(Vector2(e.x - grow, y))
		r.append(Vector2(e.y + grow, y))
		if y >= s.y:
			break
		y = minf(y + step, s.y)
	r.reverse()
	l.append_array(r)
	return l


# ------------------------------------------------------------------ плитки

static func _img(t: Texture2D) -> Image:
	var i := t.get_image()
	if i.is_compressed():
		i.decompress()
	i.convert(Image.FORMAT_RGBA8)
	return i


## Слои как картинка (2 текселя на px мира)
func _compose(layers: Array, r: Rect2i, cache: Dictionary) -> Image:
	var out := Image.create(r.size.x * 2, r.size.y * 2, false, Image.FORMAT_RGBA8)
	for l: TileMapLayer in layers:
		for c in l.get_used_cells():
			var px := (c * CELL - r.position) * 2
			if px.x <= -32 or px.y <= -32 or px.x >= out.get_width() or px.y >= out.get_height():
				continue
			var s := l.tile_set.get_source(l.get_cell_source_id(c)) as TileSetAtlasSource
			if not cache.has(s.texture):
				cache[s.texture] = _img(s.texture)
			out.blend_rect(cache[s.texture], s.get_tile_texture_region(l.get_cell_atlas_coords(c)), px)
	return out


## Полоса старого левого края: строка — вдоль берега, столбец — поперёк.
## Столбец zero — линия края. edge(c) — «здесь уже вода/провал»
static func _edge_strip(img: Image, y0: int, n: int, zero: int, w: int, edge: Callable) -> Image:
	var xs := PackedInt32Array()
	for i in n:
		var x := 0
		while x < img.get_width() - 1 and not edge.call(img.get_pixel(x, y0 + i)):
			x += 1
		xs.append(x)
	var out := Image.create(w, n, false, Image.FORMAT_RGBA8)
	for i in n:
		# Линия края сглажена: рваность остаётся в рисунке
		var m := 0.0
		for k in range(-10, 11):
			m += xs[clampi(i + k, 0, n - 1)]
		var x0 := roundi(m / 21.0) - zero
		for x in w:
			if x0 + x >= 0 and x0 + x < img.get_width():
				out.set_pixel(x, i, img.get_pixel(x0 + x, y0 + i))
	return out


static func _is_water(c: Color) -> bool:
	return c.a > 0.5 and c.g > c.r + 0.15


func _art_ext() -> void:
	var lvl: Node = (load(SCENE) as PackedScene).instantiate()
	for n in ["Water", "Chasm", "Canyon"]:
		_restore(lvl.get_node(n))
	var cache := {}
	var water := lvl.get_node("Water") as TileMapLayer
	var chasm := [lvl.get_node("Canyon"), lvl.get_node("Chasm")]
	var wn := _compose([water], Rect2i(1940, -160, 340, 220), cache)
	# Узор воды повторяется через 64 × 96 px мира
	var pat := wn.get_region(Rect2i(140, 100, 128, 192))
	var pat_at := Vector2i(1940 * 2 + 140, -160 * 2 + 100)
	var bank := _edge_strip(wn, 70, 330, 44, 64, _is_water)
	var cn := _compose(chasm, Rect2i(2560, -160, 380, 240), cache)
	var rim := _edge_strip(cn, 10, 380, 14, 74, func(c: Color) -> bool: return c.a > 0.5)

	var atlas: Array[Image] = []
	var seen := {}
	var js := {"Water": [], "Chasm": []}
	for part in [[RIVER_S, true], [RIVER_N, true], [CHASM_S, false], [CHASM_N, false]]:
		var axis: Array = part[0]
		var river: bool = part[1]
		var s := _span(axis)
		var x0 := INF
		var x1 := -INF
		for p in axis:
			x0 = minf(x0, p[0] - p[2] - 44)
			x1 = maxf(x1, p[0] + p[2] + 44)
		var r := Rect2i(int(floor(x0 / CELL)) * CELL, int(floor(s.x / CELL)) * CELL, 0, 0)
		r.end = Vector2i(int(ceil(x1 / CELL)) * CELL, int(ceil(s.y / CELL)) * CELL)
		var old := _compose([water] if river else chasm, r, cache)
		var out := old.duplicate() as Image
		for py in out.get_height():
			var wy := r.position.y + (py + 0.5) * 0.5
			if wy < s.x or wy > s.y:
				continue
			var e := _edges(axis, wy)
			var e2 := _edges(axis, wy + 6.0)
			var kl := 1.0 / sqrt(1.0 + pow((e2.x - e.x) / 6.0, 2.0))
			var kr := 1.0 / sqrt(1.0 + pow((e2.y - e.y) / 6.0, 2.0))
			for px in out.get_width():
				var wx := r.position.x + (px + 0.5) * 0.5
				# Тексели от края внутрь русла (перпендикуляр)
				var dl := (wx - e.x) * kl * 2.0
				var dr := (e.y - wx) * kr * 2.0
				var d := minf(dl, dr)
				var along := py + (0 if dl < dr else 157)
				var o := old.get_pixel(px, py)
				var c := Color(0, 0, 0, 0)
				if river:
					if d >= 5.0:
						c = pat.get_pixel(posmod(r.position.x * 2 + px - pat_at.x, 128), posmod(r.position.y * 2 + py - pat_at.y, 192))
					elif d > -44.0:
						c = bank.get_pixel(int(d + 44.0), along % bank.get_height())
					# Старая вода под новым берегом остаётся водой
					if c.a < 0.05 or (_is_water(o) and d < 5.0):
						continue
				else:
					if d >= 59.0:
						c = Color8(1, 1, 5)
					elif d > -14.0:
						c = rim.get_pixel(int(d + 14.0), along % rim.get_height())
					if c.a < 0.05 or (d < 59.0 and o.a > 0.5 and maxf(o.r, maxf(o.g, o.b)) < 0.06):
						continue
				out.set_pixel(px, py, c)
		var list: Array = js["Water" if river else "Chasm"]
		for cy in r.size.y / CELL:
			for cx in r.size.x / CELL:
				var tr := Rect2i(cx * 32, cy * 32, 32, 32)
				var t := out.get_region(tr)
				if t.is_invisible():
					continue
				var data := t.get_data()
				if data == old.get_region(tr).get_data():
					continue
				var h := hash(data)
				if not seen.has(h):
					seen[h] = atlas.size()
					atlas.append(t)
				var k: int = seen[h]
				list.append([r.position.x / CELL + cx, r.position.y / CELL + cy, k % COLS, k / COLS])
	var big := Image.create(COLS * 32, int(ceil(atlas.size() / float(COLS))) * 32, false, Image.FORMAT_RGBA8)
	for i in atlas.size():
		big.blit_rect(atlas[i], Rect2i(0, 0, 32, 32), Vector2i(i % COLS, i / COLS) * 32)
	var err := big.save_png(ProjectSettings.globalize_path(EXT + ".png"))
	AU.write_import(EXT + ".png", false)
	FileAccess.open(EXT + ".json", FileAccess.WRITE).store_string(JSON.stringify(js))
	print("[river_full] плиток %d, клеток воды %d, пропасти %d, атлас %s (%s)" % [
		atlas.size(), js["Water"].size(), js["Chasm"].size(), big.get_size(), error_string(err)])
	_art_face()
	_trim_old_face(lvl)
	_trim_old_shade(lvl)
	lvl.free()


## Скальная грань под верхней кромкой (где край идёт полого, а не вдоль взгляда)
func _face_rect() -> Rect2i:
	return Rect2i(3500, 2040, 840, 2400)


func _art_face() -> void:
	var src := Image.load_from_file(ProjectSettings.globalize_path(STRIP))
	src.convert(Image.FORMAT_RGBA8)
	var lip := 160.0
	var foot := src.get_used_rect().end.y - 8.0
	var h := 62.0
	# px исходника на тексель; 2 текселя на px мира
	var k := (foot - lip) / h / 2.0
	var sw := int(src.get_width() / k)
	src.resize(sw, int(src.get_height() / k), Image.INTERPOLATE_LANCZOS)
	lip /= k
	var a := int(sw * 0.04)
	var b := int(sw * 0.96)
	var r := _face_rect()
	var out := Image.create(r.size.x * 2, r.size.y * 2, false, Image.FORMAT_RGBA8)
	for side in 2:
		var dir := 1.0 if side == 1 else -1.0
		# Верх грани в каждом столбце: где край впервые дошёл до него. Отступил
		# край назад — счёт заново
		var far := -INF
		var ty := 2100.0
		while ty < r.end.y:
			var x := _edges(CHASM_S, ty)[side] * dir
			if far == -INF or x < far - 40.0:
				far = x
			if x > far:
				var a0 := _at(CHASM_S, ty - 14.0)
				var a1 := _at(CHASM_S, ty + 14.0)
				var run := ((a1.x + a1.y * dir) - (a0.x + a0.y * dir)) / 28.0 * dir
				var vis := smoothstep(0.35, 1.0, run)
				for q in range(int((far * dir - r.position.x) * 2.0), int((x * dir - r.position.x) * 2.0), int(dir)):
					_face_column(out, src, q, int((ty - r.position.y) * 2.0), vis, int(lip), a, b, int(h * 2.0))
				far = x
			ty += 0.5
	var err := out.save_png(ProjectSettings.globalize_path(FACE))
	AU.write_import(FACE, false)
	print("[river_full] грань %s (%s)" % [out.get_size(), error_string(err)])


## Старая грань (canyon_face.res) внутри новых участков: обрывки у прежних концов
func _trim_old_face(lvl: Node) -> void:
	var cf := lvl.get_node("CanyonFace") as Sprite2D
	var path := cf.texture.resource_path
	var img := _img(cf.texture)
	var polys := [_polygon(CHASM_S, 4.0), _polygon(CHASM_N, 4.0)]
	var n := 0
	for y in img.get_height():
		var wy := cf.position.y + y * cf.scale.y
		if wy > -100.0 and wy < 2080.0:
			continue
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			if c.a > 0.0 and _inside(Vector2(cf.position.x + x * cf.scale.x, wy), polys):
				img.set_pixel(x, y, Color(c.r, c.g, c.b, 0.0))
				n += 1
	if n == 0:
		print("[river_full] старая грань: обрывков нет")
		return
	img.compress(Image.COMPRESS_BPTC, Image.COMPRESS_SOURCE_GENERIC)
	var err := ResourceSaver.save(ImageTexture.create_from_image(img), path, ResourceSaver.FLAG_COMPRESS)
	print("[river_full] старая грань: убрано %d px обрывков (%s)" % [n, error_string(err)])


func _face_column(out: Image, src: Image, q: int, y0: int, vis: float, lip: int, a: int, b: int, h: int) -> void:
	if vis <= 0.0 or q < 0 or q >= out.get_width():
		return
	# Полоса туда-обратно: без шва на повторе
	var u := posmod(q, 2 * (b - a))
	var sx := a + (u if u < b - a else 2 * (b - a) - 1 - u)
	for i in range(-14, h):
		if lip + i < 0 or lip + i >= src.get_height() or y0 + i < 0 or y0 + i >= out.get_height():
			continue
		var c := src.get_pixel(sx, lip + i)
		var t := maxf(i, 0.0) / h
		c = Color(c.r * (1.0 - t * 0.5), c.g * (1.0 - t * 0.5), c.b * (1.0 - t * 0.5), c.a * vis * (1.0 - smoothstep(0.45, 1.0, t)))
		if c.a > out.get_pixel(q, y0 + i).a:
			out.set_pixel(q, y0 + i, c)


# ------------------------------------------------------------------ ворота и арка

static func _region(meta: Dictionary, key: String) -> Rect2i:
	var r: Array = meta[key]
	return Rect2i(r[0], r[1], r[2], r[3])


static func _poly_x(pts: Array, y: float) -> float:
	if y <= pts[0].y:
		return pts[0].x
	for i in pts.size() - 1:
		if y <= pts[i + 1].y:
			return lerpf(pts[i].x, pts[i + 1].x, (y - pts[i].y) / (pts[i + 1].y - pts[i].y))
	return pts[-1].x


static func _sample(img: Image, x: float, y: float) -> Color:
	var x0 := clampi(int(floor(x)), 0, img.get_width() - 1)
	var y0 := clampi(int(floor(y)), 0, img.get_height() - 1)
	var x1 := mini(x0 + 1, img.get_width() - 1)
	var y1 := mini(y0 + 1, img.get_height() - 1)
	var fx := clampf(x - x0, 0.0, 1.0)
	var fy := clampf(y - y0, 0.0, 1.0)
	var out := Color(0, 0, 0, 0)
	var a := 0.0
	for q in [[x0, y0, (1 - fx) * (1 - fy)], [x1, y0, fx * (1 - fy)], [x0, y1, (1 - fx) * fy], [x1, y1, fx * fy]]:
		var c := img.get_pixel(q[0], q[1])
		var w: float = q[2] * c.a
		out += Color(c.r * w, c.g * w, c.b * w, 0.0)
		a += w
	if a < 0.004:
		return Color(0, 0, 0, 0)
	return Color(out.r / a, out.g / a, out.b / a, a)


## Разметка прежних ворот (gate_main, 1312 × 828)
const G_SIZE := Vector2(1312, 828)
const G_LEFT := [Vector2(120, 0), Vector2(150, 330), Vector2(198, 346), Vector2(200, 560), Vector2(192, 640), Vector2(184, 706), Vector2(163, 762), Vector2(152, 828)]
const G_RIGHT := [Vector2(1180, 0), Vector2(1150, 330), Vector2(1115, 346), Vector2(1114, 560), Vector2(1120, 640), Vector2(1128, 706), Vector2(1148, 762), Vector2(1160, 828)]
const G_MID := Vector2(478, 846)
const G_ARCH := Vector2(658, 657)
const G_JAMB := Vector2(524, 791)
const G_DOOR_L := Vector2(524, 599)
const G_DOOR_R := Vector2(715, 791)
const G_DISC := Vector2(658, 380)


## Точка внутри просвета арки (ниже решётки)
static func _in_arch(p: Vector2) -> bool:
	if p.x < G_JAMB.x or p.x > G_JAMB.y:
		return false
	return p.y > G_ARCH.y or (p - G_ARCH).length() < (G_JAMB.y - G_JAMB.x) * 0.5


func _art_gates() -> void:
	var meta: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(WALLS + ".json"))
	var walls := _img(load(WALLS + ".png"))
	var ref := walls.get_region(_region(meta, "gate_main"))
	var src := AU.load_hd(SRC7, "gate_main")
	src = AU.clean_edges(AU.keep_main(src))
	src = src.get_region(_solid_rect(src))
	src = AU.match_tone(src, AU.mean_color(ref))
	var f := src.get_width() / G_SIZE.x
	var items := {}
	var pass_px := 0.0

	# Ворота
	var ts := 2.5 * f / GATE_K
	var custom := AU.load_hd(SRC8, "gate_wide") if _has(SRC8, "gate_wide") else null
	if custom:
		custom = AU.clean_edges(AU.keep_main(custom))
		custom = custom.get_region(_solid_rect(custom))
		# Ширина в мире — как у собранных
		var ww := ((G_RIGHT[-1].x - G_LEFT[-1].x) + (G_MID.y - G_MID.x) * (GATE_STRETCH - 1.0)) / 2.5 * GATE_K
		var w := int(ww * ts)
		items["gate_wide"] = AU.resize_clean(custom, w, int(custom.get_height() * float(w) / custom.get_width()))
	else:
		items["gate_wide"] = _wide_gate(src, f)
	pass_px = _opening(items["gate_wide"]) / ts

	# Пролёт с водяной аркой — в размер обычного пролёта
	var tile := walls.get_region(_region(meta, "wall_tile"))
	var arch := AU.load_hd(SRC8, "wall_river") if _has(SRC8, "wall_river") else null
	if arch:
		arch = AU.clean_edges(AU.keep_main(arch))
		arch = arch.get_region(_solid_rect(arch))
		arch = AU.match_tone(AU.resize_clean(arch, tile.get_width(), tile.get_height()), AU.mean_color(tile))
		items["wall_river"] = arch
	else:
		items["wall_river"] = _arch_tile(tile, src, f)

	var w := 0
	var h := 0
	var js := {"gate_ts": ts, "wall_ts": 2.5, "gate_pass": pass_px}
	for k in items:
		var im: Image = items[k]
		js[k] = [w, 0, im.get_width(), im.get_height()]
		w += im.get_width() + 4
		h = maxi(h, im.get_height())
	var out := Image.create(w + (4 - w % 4) % 4, h + (4 - h % 4) % 4, false, Image.FORMAT_RGBA8)
	for k in items:
		out.blit_rect(items[k], Rect2i(Vector2i.ZERO, items[k].get_size()), Vector2i(js[k][0], 0))
	var err := out.save_png(ProjectSettings.globalize_path(GATES + ".png"))
	AU.write_import(GATES + ".png", false)
	FileAccess.open(GATES + ".json", FileAccess.WRITE).store_string(JSON.stringify(js, "\t"))
	print("[river_full] ворота %.0f × %.0f px мира, проход %.0f px; атлас %s (%s)" % [
		js["gate_wide"][2] / ts, js["gate_wide"][3] / ts, pass_px, out.get_size(), error_string(err)])


## Рамка плотных пикселей: полупрозрачный мусор вокруг сдвигал бы разметку
static func _solid_rect(img: Image) -> Rect2i:
	var d := img.get_data()
	var w := img.get_width()
	var a := Vector2i(w, img.get_height())
	var b := Vector2i.ZERO
	for i in range(3, d.size(), 4):
		if d[i] > 127:
			var x := (i >> 2) % w
			var y := (i >> 2) / w
			a = Vector2i(mini(a.x, x), mini(a.y, y))
			b = Vector2i(maxi(b.x, x + 1), maxi(b.y, y + 1))
	return Rect2i(a, b - a)


static func _has(dir: String, name: String) -> bool:
	for e in [".png", ".webp"]:
		if FileAccess.file_exists(dir + name + e):
			return true
	return false


## Ширина прохода у земли (тексели)
static func _opening(img: Image) -> float:
	# Самое узкое место по высоте коллизии: у земли проём бывает шире
	var best := INF
	for up in range(12, 130, 6):
		var y := img.get_height() - up
		var l := img.get_width() / 2
		var r := l
		while l > 0 and img.get_pixel(l - 1, y).a < 0.5:
			l -= 1
		while r < img.get_width() - 1 and img.get_pixel(r + 1, y).a < 0.5:
			r += 1
		best = minf(best, r - l + 1)
	return best


## Прежние ворота без обрезков стены по бокам, середина шире, створки распахнуты
func _wide_gate(src: Image, f: float) -> Image:
	var add := (G_MID.y - G_MID.x) * (GATE_STRETCH - 1.0)
	var x0: float = G_LEFT[-1].x
	var gw: float = G_RIGHT[-1].x - x0 + add
	var out := Image.create(int(gw * f), src.get_height(), false, Image.FORMAT_RGBA8)
	var mid_w := (G_MID.y - G_MID.x) * GATE_STRETCH
	var leaf := LEAF / GATE_STRETCH
	for py in out.get_height():
		var y := (py + 0.5) / f
		for px in out.get_width():
			var x := x0 + (px + 0.5) / f
			if x > G_MID.x + mid_w:
				x -= add
			elif x > G_MID.x:
				x = G_MID.x + (x - G_MID.x) / GATE_STRETCH
				# Диск солнца остаётся круглым
				var ux := (x - G_DISC.x) * GATE_STRETCH
				if Vector2(ux, y - G_DISC.y).length() < 80.0:
					x = G_DISC.x + ux
			var p := Vector2(x, y)
			var c := _sample(src, x * f - 0.5, y * f - 0.5)
			var feather := clampf((x - _poly_x(G_LEFT, y)) / 1.5, 0.0, 1.0) * clampf((_poly_x(G_RIGHT, y) - x) / 1.5, 0.0, 1.0)
			c.a *= feather
			if _in_arch(p) and y > 588.0:
				var dl := x - G_JAMB.x
				var dr := G_JAMB.y - x
				var d := minf(dl, dr)
				var grate := c if y < 602.0 else Color(0, 0, 0, 0)
				if d < leaf:
					# Створка развёрнута почти ребром: вся её картинка на узкой полосе
					var q := d / leaf
					var sx := lerpf(G_DOOR_L.x, G_DOOR_L.y, q) if dl < dr else lerpf(G_DOOR_R.y, G_DOOR_R.x, q)
					var dc := _sample(src, sx * f - 0.5, y * f - 0.5)
					c = Color(dc.r * 0.8, dc.g * 0.8, dc.b * 0.8, dc.a)
				else:
					c = grate if grate.a > 0.5 and x > G_DOOR_L.y and x < G_DOOR_R.x else Color(0, 0, 0, 0)
				if c.a < 0.5:
					# Глубина прохода: тень под сводом и у створок
					var sh := maxf(0.5 * (1.0 - smoothstep(588.0, 700.0, y)), 0.45 * (1.0 - smoothstep(leaf, leaf + 22.0, d)))
					c = Color(0.02, 0.018, 0.016, maxf(sh, 0.0))
			out.set_pixel(px, py, c)
	return out


## Обычный пролёт, в который врезано каменное кольцо арки с решёткой
func _arch_tile(tile: Image, src: Image, f: float) -> Image:
	var out := tile.duplicate() as Image
	var w := out.get_width()
	var h := out.get_height()
	var k := ARCH_HALF * 2.5 / ((G_JAMB.y - G_JAMB.x) * 0.5)
	var ky := 0.88
	var ring := 172.0
	for py in h:
		var y := G_SIZE.y - (h - py - 0.5) / ky
		for px in w:
			var x := G_ARCH.x + (px + 0.5 - w * 0.5) / k
			var p := Vector2(x, y)
			var inside := absf(x - G_ARCH.x) < ring and (y > G_ARCH.y or (p - G_ARCH).length() < ring)
			if not inside:
				continue
			if not _in_arch(p):
				var c := _sample(src, x * f - 0.5, y * f - 0.5)
				if c.a > 0.5:
					out.set_pixel(px, py, Color(c.r, c.g, c.b, out.get_pixel(px, py).a))
				continue
			var g := _sample(src, x * f - 0.5, y * f - 0.5)
			if y < 598.0 and g.a > 0.5:
				out.set_pixel(px, py, g)
				continue
			var d := minf(x - G_JAMB.x, G_JAMB.y - x)
			var sh := lerpf(0.86, 0.3, smoothstep(598.0, 810.0, y))
			sh = maxf(sh, 0.8 * (1.0 - smoothstep(0.0, 30.0, d)))
			out.set_pixel(px, py, Color(0.01, 0.015, 0.018, sh))
	return out


# ------------------------------------------------------------------ сцена

## Клетки слоя, заменённые прошлым запуском, — как были
static func _restore(l: TileMapLayer) -> void:
	if not l.has_meta(PREV):
		return
	for e in l.get_meta(PREV):
		var c := Vector2i(e[0], e[1])
		if e[2] < 0:
			l.erase_cell(c)
		else:
			l.set_cell(c, e[2], Vector2i(e[3], e[4]), e[5])
	l.remove_meta(PREV)


func _apply() -> void:
	var lvl: Node = (load(SCENE) as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_MAIN)
	for n in lvl.find_children("*", "", true, false):
		if is_instance_valid(n) and n.has_meta(META) and n.get_meta(META) is bool:
			n.get_parent().remove_child(n)
			n.free()
	_cells(lvl)
	_clear(lvl)
	_collision(lvl)
	_gates(lvl)
	_rocks(lvl)
	var ps := PackedScene.new()
	var err := ps.pack(lvl)
	if err == OK:
		err = ResourceSaver.save(ps, SCENE)
		# Открытый редактор иногда держит файл секунду-другую
		for i in 5:
			if err == OK:
				break
			OS.delay_msec(1500)
			err = ResourceSaver.save(ps, SCENE)
	_failed = err != OK
	print("[river_full] сцена: %s" % error_string(err))
	lvl.free()


func _cells(lvl: Node) -> void:
	var js: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(EXT + ".json"))
	var tex := load(EXT + ".png") as Texture2D
	var water := lvl.get_node("Water") as TileMapLayer
	var chasm := lvl.get_node("Chasm") as TileMapLayer
	var canyon := lvl.get_node("Canyon") as TileMapLayer
	for l in [water, chasm, canyon]:
		_restore(l)
	var ts := water.tile_set
	for i in range(ts.get_source_count() - 1, -1, -1):
		var id := ts.get_source_id(i)
		var a := ts.get_source(id) as TileSetAtlasSource
		if a and a.texture and a.texture.resource_path == EXT + ".png":
			ts.remove_source(id)
	var src := TileSetAtlasSource.new()
	src.texture = tex
	src.texture_region_size = Vector2i(32, 32)
	for nm in js:
		for e in js[nm]:
			var at := Vector2i(int(e[2]), int(e[3]))
			if not src.has_tile(at):
				src.create_tile(at)
	var id := ts.add_source(src)
	for nm in js:
		var l: TileMapLayer = water if nm == "Water" else chasm
		var prev: Array = []
		var prev2: Array = []
		for e in js[nm]:
			var c := Vector2i(int(e[0]), int(e[1]))
			var at := l.get_cell_atlas_coords(c)
			prev.append([c.x, c.y, l.get_cell_source_id(c), at.x, at.y, l.get_cell_alternative_tile(c)])
			l.set_cell(c, id, Vector2i(int(e[2]), int(e[3])))
			if l == chasm and canyon.get_cell_source_id(c) >= 0:
				at = canyon.get_cell_atlas_coords(c)
				prev2.append([c.x, c.y, canyon.get_cell_source_id(c), at.x, at.y, canyon.get_cell_alternative_tile(c)])
				canyon.erase_cell(c)
		l.set_meta(PREV, prev)
		if l == chasm:
			canyon.set_meta(PREV, prev2)
		print("[river_full] %s: клеток %d" % [nm, prev.size()])
	var face := Sprite2D.new()
	face.name = "ChasmFaceSouth"
	face.texture = load(FACE)
	face.centered = false
	face.position = Vector2(_face_rect().position)
	face.scale = Vector2(0.5, 0.5)
	face.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_add(lvl, lvl, face)
	lvl.move_child(face, lvl.get_node("CanyonFace").get_index() + 1)


func _add(lvl: Node, parent: Node, n: Node) -> void:
	n.set_meta(META, true)
	parent.add_child(n)
	n.owner = lvl


func _inside(p: Vector2, polys: Array) -> bool:
	return polys.any(func(q): return Geometry2D.is_point_in_polygon(p, q))


## Деревья, предметы и старая коллизия в русле
func _clear(lvl: Node) -> void:
	var tight: Array = []
	var wide: Array = []
	for a in [RIVER_S.slice(UNDER), RIVER_N, CHASM_S, CHASM_N]:
		tight.append(_polygon(a, 6.0))
		wide.append(_polygon(a, 26.0))
	var trees := 0
	for nm in ["Decor", "Wilds", "Ruins"]:
		var l := lvl.get_node("Objects/" + nm) as TileMapLayer
		for c in l.get_used_cells():
			if _inside(l.transform * l.map_to_local(c), wide):
				l.erase_cell(c)
				trees += 1
	for p in MOVE:
		var n := lvl.get_node_or_null(p) as Node2D
		if n:
			n.position = MOVE[p]
	var foot := lvl.get_node_or_null("Blockout/Walls/BF_Foot_bf_trebuchet_1820") as Node2D
	if foot:
		foot.position = MOVE["Objects/BF_bf_trebuchet_1820_3400"] + Vector2(0, -30)
	for p in LANTERN:
		var n := lvl.get_node_or_null(p) as Node2D
		if n and _inside(Vector2(n.position.x, 2186), wide):
			n.position += LANTERN_SHIFT
	var gone: Array[String] = []
	for parent in ["BattleGround", "RouteDecals", "YardGround", "Objects", "Blockout/Walls"]:
		for n in lvl.get_node(parent).get_children():
			if not n is Node2D or n is TileMapLayer or n.has_meta(META):
				continue
			var nm := String(n.name)
			if nm.begins_with("W4_") or nm.begins_with("EW_") or nm.begins_with("ChasmRock") or nm.begins_with("TownLantern"):
				continue
			# Стены стоят над рекой — их коллизия остаётся
			if parent == "Blockout/Walls" and not nm.begins_with("BF_Foot"):
				continue
			if _inside((n as Node2D).position, wide if parent != "Objects" else tight):
				gone.append(nm)
				n.get_parent().remove_child(n)
				n.free()
	var shapes_gone := 0
	for nm in ["Collision", "TreeTrunks"]:
		var b := lvl.get_node(nm)
		var sh: Array[Shape2D] = []
		var tr: Array[Transform2D] = []
		for i in b.shapes.size():
			if _inside((b.shape_transforms[i] as Transform2D).origin, wide) and b.shapes[i].get_rect().size.x < 200.0:
				shapes_gone += 1
				continue
			sh.append(b.shapes[i])
			tr.append(b.shape_transforms[i])
		b.shapes = sh
		b.shape_transforms = tr
	print("[river_full] убрано: деревьев %d, фигур %d, предметов %d: %s" % [trees, shapes_gone, gone.size(), ", ".join(gone)])


func _collision(lvl: Node) -> void:
	var col := lvl.get_node("Collision")
	var i := 0
	for a in [RIVER_S, RIVER_N, CHASM_S, CHASM_N]:
		var c := CollisionPolygon2D.new()
		c.name = ["RiverSouth", "RiverNorth", "ChasmSouth", "ChasmNorth"][i]
		c.polygon = _polygon(a, 0.0)
		_add(lvl, col, c)
		i += 1


func _gates(lvl: Node) -> void:
	var js: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(GATES + ".json"))
	var tex := load(GATES + ".png") as Texture2D
	var objects := lvl.get_node("Objects")
	var walls := lvl.get_node("Blockout/Walls")
	var ts: float = js["gate_ts"]
	var g := Rect2(_region(js, "gate_wide"))
	var half := g.size.x / ts * 0.5
	var pass_w: float = js["gate_pass"]
	for i in GATE_NODES.size():
		var s := lvl.get_node(GATE_NODES[i]) as Sprite2D
		s.texture = tex
		s.region_rect = g
		s.scale = Vector2.ONE / ts
		s.offset = Vector2(-g.size.x * 0.5, -g.size.y + 4.0)
		for side in 2:
			var cs := walls.get_node(GATE_WALLS[i][side]) as CollisionShape2D
			var sh := RectangleShape2D.new()
			sh.size = Vector2(half - 8.0 - pass_w * 0.5, 56)
			cs.shape = sh
			cs.position = Vector2(s.position.x + (pass_w * 0.5 + sh.size.x * 0.5) * (-1.0 if side == 0 else 1.0), s.position.y - 34.0)
		# Башня стены, стоявшая вплотную к прежним воротам, теперь внутри новых
		for n in objects.get_children():
			if n is Sprite2D and String(n.name).begins_with("W4_Tower") and absf(n.position.x - s.position.x) < half + 60.0 \
					and absf(n.position.y - s.position.y) < 60.0:
				print("[river_full] убрана башня у ворот: ", n.name, " ", n.position)
				objects.remove_child(n)
				n.free()
	_corner(lvl, objects)
	var w := Rect2(_region(js, "wall_river"))
	for a in ARCHES:
		var at: Vector2 = a[0]
		for n in objects.get_children():
			var nm := String(n.name)
			if n is Sprite2D and (nm.begins_with("W4_Wall") or nm.begins_with("W4_Buttress")) and absf(n.position.y - at.y) < 14.0 \
					and absf(n.position.x - at.x) < (100.0 if nm.begins_with("W4_Wall") else ARCH_HALF + 34.0):
				print("[river_full] на месте арки: ", nm, " ", n.position)
				objects.remove_child(n)
				n.free()
		var s := Sprite2D.new()
		s.name = "RiverArch_%d" % int(at.y)
		s.texture = tex
		s.region_enabled = true
		s.region_rect = w
		s.centered = false
		s.scale = Vector2.ONE / float(js["wall_ts"])
		s.offset = Vector2(-w.size.x * 0.5, -w.size.y + 4.0)
		s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		s.position = at
		_add(lvl, objects, s)
		# Устои арки: между ними вода, по бокам — камень
		for side in [-1.0, 1.0]:
			var cs := CollisionShape2D.new()
			cs.name = "RiverArch_%d_%s" % [int(at.y), "L" if side < 0.0 else "R"]
			var sh := RectangleShape2D.new()
			sh.size = Vector2(w.size.x / 2.5 * 0.5 - ARCH_HALF, 40)
			cs.shape = sh
			cs.position = at + Vector2(side * (ARCH_HALF + sh.size.x * 0.5), -20)
			_add(lvl, walls, cs)


## Угол за верхней аркой: боковая стена доведена до внутренней, башня — на
## восточном берегу (раньше между ними была щель с водой)
func _corner(lvl: Node, objects: Node) -> void:
	for n in objects.get_children():
		if n is Sprite2D and n.has_meta("map_fix") and (n.position.distance_to(Vector2(1960, 1998)) < 4.0 or n.position.distance_to(CORNER) < 4.0):
			n.position = CORNER
			n.scale = Vector2.ONE * CORNER_K / 2.5
	var meta: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(WALLS + ".json"))
	var r := Rect2(_region(meta, "wall_run"))
	var s := Sprite2D.new()
	s.name = "RiverCorner_Run"
	s.texture = load(WALLS + ".png")
	s.region_enabled = true
	s.region_rect = r
	s.centered = false
	s.offset = Vector2(-r.size.x * 0.5, -r.size.y + 4.0)
	s.scale = Vector2.ONE / 2.5
	s.flip_h = true
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	s.position = Vector2(1960, 2044)
	_add(lvl, objects, s)


func _rocks(lvl: Node) -> void:
	var objects := lvl.get_node("Objects")
	for n in objects.get_children():
		if String(n.name).begins_with("ChasmRock") and not n.has_meta(META) and (n.position.y > 2100.0 or n.position.y < -100.0):
			objects.remove_child(n)
			n.free()
	var js: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(TEX + "chasm_rocks_hd.json"))
	var tex := load(TEX + "chasm_rocks_hd.png") as Texture2D
	for p in ROCKS:
		var r := Rect2(_region(js, p[0]))
		var s := Sprite2D.new()
		s.name = "RiverRock_%s_%d" % [p[0], p[2]]
		s.texture = tex
		s.region_enabled = true
		s.region_rect = r
		s.centered = false
		s.offset = Vector2(-r.size.x * 0.5, -r.size.y + 8.0)
		s.scale = Vector2.ONE * float(p[3]) / 2.5
		s.flip_h = p[4]
		s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		var e := _edges(CHASM_S if p[2] > 0 else CHASM_N, p[2])
		var out := r.size.x * s.scale.x * 0.22
		s.position = Vector2(e.x - out if p[1] == 0 else e.y + out, p[2])
		s.self_modulate = ROCK_TINT
		_add(lvl, objects, s)
		var body := StaticBody2D.new()
		body.name = "Body"
		s.add_child(body)
		body.owner = lvl
		var cs := CollisionShape2D.new()
		var sh := RectangleShape2D.new()
		sh.size = Vector2(r.size.x * 0.8, 22.0 / s.scale.y)
		cs.shape = sh
		cs.position = Vector2(0, -sh.size.y * 0.5)
		body.add_child(cs)
		cs.owner = lvl
