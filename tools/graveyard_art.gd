extends SceneTree
## graveyard_art.gd — кладбище в стиле Хольмвика (ART_PROMPTS_GRAVEYARD.md).
##
## Шаги:
##   atlas — листы из textures/src/hd/graveyard/ режутся на предметы (связные
##           области альфы, ряды сверху вниз, в ряду слева направо), каждый
##           печётся в свой размер в мире при TS текселях на px мира →
##           textures/graveyard_hd.png + .json (прямоугольник, подножие).
##           У листа ограды (cemetery_fence) фон не прозрачный — тёмный с
##           синим пятном: он вырезается заливкой от края.
##   apply — меняет локацию Levels/graveyard/graveyard_location.tscn
##           (см. tools/graveyard_art_apply.gd). Всегда начинает с копии
##           локации до первого apply (src/graveyard_location_before_art.tscn.txt),
##           так что перезапуск безопасен.
##
##   godot --headless --path . -s res://tools/graveyard_art.gd -- atlas
##   godot --headless --path . --import
##   godot --headless --path . -s res://tools/graveyard_art.gd -- apply
##   godot --headless --path . -s res://tools/normal_bake.gd -- graveyard_hd
##   godot --headless --path . -s res://tools/bake_navmesh.gd -- res://reference_map_level/reference_map.tscn res://reference_map_level/navmesh.res

const AU := preload("res://tools/art_util.gd")
const TEX := "res://reference_map_level/textures/"
const SRC := TEX + "src/hd/graveyard/"
const ATLAS := TEX + "graveyard_hd.png"
const META := TEX + "graveyard_hd.json"
const TONE_REF := TEX + "town_yards_hd.png"
const TS := 2.5
const ATLAS_W := 4096
const SHARPEN := 0.25
const TONE_MIX := 0.1
const FOOT_SOLID := 0.45

## Лист: список предметов по порядку на листе. Предмет: [имя, режим, число]:
## "w"/"h" — ширина/высота в px мира; "s" — масштаб листа (px мира на px
## картинки). Имя "" — предмет на листе есть, но не нужен (пропускается).
## Рост героя ≈ 45 px мира
const SHEETS := {
	"grave_markers": [["m_small", "s", 0.16], ["m_bauta", "s", 0.16], ["m_sun", "s", 0.16],
		["m_rune", "s", 0.16], ["m_post", "s", 0.16], ["m_cairn", "s", 0.16],
		["m_statue", "s", 0.165], ["m_idol", "s", 0.16],
		["m_cist", "s", 0.17], ["m_child", "s", 0.16], ["m_broken", "s", 0.16], ["m_toppled", "s", 0.16]],
	"graves_risen": [["g_pit", "w", 58.0], ["g_pit_hand", "w", 58.0], ["g_mound", "w", 46.0],
		["g_sunken", "w", 50.0], ["g_pit_spade", "w", 62.0], ["g_sarcophagus", "w", 84.0],
		["g_coffin", "h", 62.0], ["g_ship", "w", 72.0], ["g_bones", "w", 46.0], ["g_offering", "w", 34.0]],
	"graveyard_camp": [["c_tent", "w", 88.0], ["c_leanto", "w", 92.0], ["c_fire", "w", 46.0], ["c_fire2", "w", 54.0],
		["c_tripod", "h", 56.0], ["c_tools", "w", 68.0], ["c_coffins", "w", 76.0], ["c_dryrack", "w", 86.0],
		["c_order_tent", "w", 92.0], ["c_banner", "h", 104.0], ["c_weapons", "w", 66.0], ["c_barricade", "w", 112.0]],
	"cemetery_fence": [["w_front", "s", 0.36], ["w_broken", "s", 0.36], ["", "s", 0.36], ["", "s", 0.36],
		["w_gate", "s", 0.36], ["w_sidegate", "s", 0.36], ["w_pillar_l", "s", 0.36], ["w_pillar_r", "s", 0.36],
		["w_end", "s", 0.36], ["w_picket", "s", 0.36]],
	"cemetery_fence_side": [["w_side", "w", 26.0], ["w_corner", "w", 124.0]],
	"barrow_gate": [["barrow", "w", 310.0]],
	"barrow_gate_open": [["barrow_open", "w", 310.0]],
	"merchant_wagon": [["wagon", "w", 172.0]],
}
## Листы с непрозрачным тёмным фоном
const DARK_BG := ["cemetery_fence"]
## Стереть до нарезки (обрывки фона у края листа)
const BLANK := {"cemetery_fence": Rect2i(0, 0, 4096, 16)}
## Вертикальная полоса стены: срезать закруглённые концы (доля высоты)
const STRIP_CUT := {"w_side": 0.035}

var report: Array[String] = []


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if "atlas" in args:
		_atlas()
	elif "apply" in args or "dry" in args:
		var ap = load("res://tools/graveyard_art_apply.gd").new()
		ap.run("apply" in args)
	else:
		print("[graveyard_art] шаг: atlas | apply | dry")
	quit()


func _atlas() -> void:
	var ref := (load(TONE_REF) as Texture2D).get_image()
	ref.decompress()
	ref.convert(Image.FORMAT_RGBA8)
	var target := AU.mean_color(ref)
	var items := []
	var ok := true
	for sheet in SHEETS:
		var img := AU.load_hd(SRC, sheet)
		if img == null:
			report.append("ОТКАЗ: нет листа %s" % sheet)
			ok = false
			continue
		if sheet in DARK_BG:
			img = _key_dark(img)
		if BLANK.has(sheet):
			img.fill_rect((BLANK[sheet] as Rect2i).intersection(Rect2i(Vector2i.ZERO, img.get_size())), Color(0, 0, 0, 0))
		img = AU.clean_edges(img)
		var names: Array = SHEETS[sheet]
		var boxes := _components(img)
		if boxes.size() != names.size():
			report.append("ОТКАЗ %s: найдено %d предметов, ждали %d:" % [sheet, boxes.size(), names.size()])
			for b in boxes:
				report.append("    %s" % b)
			ok = false
			continue
		for i in names.size():
			var spec: Array = names[i]
			if spec[0] == "":
				continue
			var part := AU.keep_main(img.get_region(boxes[i]), 0.02)
			part = part.get_region(part.get_used_rect())
			if STRIP_CUT.has(spec[0]):
				var cut := int(part.get_height() * float(STRIP_CUT[spec[0]]))
				part = part.get_region(Rect2i(0, cut, part.get_width(), part.get_height() - cut * 2))
			var k := 0.0
			match spec[1]:
				"w": k = float(spec[2]) * TS / part.get_width()
				"h": k = float(spec[2]) * TS / part.get_height()
				_: k = float(spec[2]) * TS
			items.append({"name": spec[0], "img": _bake(part, k, target)})
		report.append("%s: %d" % [sheet, names.size()])
	if not ok:
		report.append("атлас не записан")
		_print()
		return
	items.sort_custom(func(a, b): return a.img.get_height() > b.img.get_height())
	var x := 0
	var y := 0
	var shelf := 0
	var placed := {}
	for it in items:
		var im: Image = it.img
		if x + im.get_width() > ATLAS_W:
			x = 0
			y += shelf + 4
			shelf = 0
		placed[it.name] = Rect2i(x, y, im.get_width(), im.get_height())
		x += im.get_width() + 4
		shelf = maxi(shelf, im.get_height())
	var ah := 1
	while ah < y + shelf:
		ah *= 2
	var atlas := Image.create(ATLAS_W, ah, false, Image.FORMAT_RGBA8)
	var meta := {"_ts": TS}
	for it in items:
		var r: Rect2i = placed[it.name]
		atlas.blit_rect(it.img, Rect2i(Vector2i.ZERO, r.size), r.position)
		var foot := _foot(it.img)
		meta[it.name] = [r.position.x, r.position.y, r.size.x, r.size.y, foot.x, foot.y]
		report.append("  %s: %.0fx%.0f px мира" % [it.name, r.size.x / TS, r.size.y / TS])
	var err := atlas.save_png(ProjectSettings.globalize_path(ATLAS))
	AU.write_import(ATLAS, true)
	var f := FileAccess.open(META, FileAccess.WRITE)
	f.store_string(JSON.stringify(meta, "\t"))
	f.close()
	report.append("атлас: %d предметов, %dx%d (%s); дальше --import" % [placed.size(), ATLAS_W, ah, error_string(err)])
	_print()


func _print() -> void:
	for r in report:
		print("[graveyard_art] ", r)


func _bake(img: Image, k: float, target: Color) -> Image:
	var w := maxi(int(round(img.get_width() * k)), 4)
	var h := maxi(int(round(img.get_height() * k)), 4)
	var out := AU.resize_clean(img, w, h)
	out = AU.unsharp(out, SHARPEN)
	var m := AU.mean_color(out)
	return AU.match_tone(out, m.lerp(target, TONE_MIX))


## Тёмный фон листа (почти чёрный и тёмно-синее пятно) — в прозрачность.
## Заливка от края по пикселям фона: тёмным и серым без цвета или синеватым
## тёмным. Камень ограды нейтрально-серый и светлее, дёрн — оливковый, так
## что заливка на нём останавливается. Пиксели фона у самого предмета
## становятся полупрозрачными (мягкий край)
func _key_dark(img: Image) -> Image:
	var w := img.get_width()
	var h := img.get_height()
	var d := img.get_data()
	var bg := PackedByteArray()
	bg.resize(w * h)
	var cand := PackedByteArray()
	cand.resize(w * h)
	# Светлый камень и его окрестность (6 px): там тёмное — шов кладки, не фон
	var bright := PackedByteArray()
	bright.resize(w * h)
	for i in w * h:
		bright[i] = 1 if (d[i * 4] + d[i * 4 + 1] + d[i * 4 + 2]) / 3 >= 58 else 0
	var near := _morph(bright, w, h, 6, false)
	for i in w * h:
		var r := d[i * 4]
		var g := d[i * 4 + 1]
		var b := d[i * 4 + 2]
		var lum := (r + g + b) / 3
		var spread := maxi(r, maxi(g, b)) - mini(r, mini(g, b))
		if (lum < 27 and spread < 12) or (b - r > 12 and b >= g and lum < 85):
			cand[i] = 1
		# серый «дым» под воротами и полоса сверху листа — тусклое без цвета
		# вдали от камня
		elif lum < 48 and spread < 16 and near[i] == 0:
			cand[i] = 1
	var st := []
	for x in w:
		st.append(x)
		st.append((h - 1) * w + x)
	for y in h:
		st.append(y * w)
		st.append(y * w + w - 1)
	while not st.is_empty():
		var i: int = st.pop_back()
		if bg[i] == 1 or cand[i] == 0:
			continue
		bg[i] = 1
		var x := i % w
		var y := i / w
		if x > 0: st.append(i - 1)
		if x < w - 1: st.append(i + 1)
		if y > 0: st.append(i - w)
		if y < h - 1: st.append(i + w)
	for i in w * h:
		if bg[i] == 1:
			d[i * 4 + 3] = 0
			continue
		# край: сосед — фон
		var x := i % w
		var y := i / w
		var edge := (x > 0 and bg[i - 1] == 1) or (x < w - 1 and bg[i + 1] == 1) \
				or (y > 0 and bg[i - w] == 1) or (y < h - 1 and bg[i + w] == 1)
		if edge:
			var lum := (d[i * 4] + d[i * 4 + 1] + d[i * 4 + 2]) / 3
			d[i * 4 + 3] = 140 if lum < 50 else 220
	# Тонкие линии (край синего пятна, швы фона) — размыкание маски: сжать
	# на R px и снова расширить; всё тоньше 2R+1 px исчезает
	var R := 1
	var on := PackedByteArray()
	on.resize(w * h)
	for i in w * h:
		on[i] = 1 if d[i * 4 + 3] > 0 else 0
	var er := _morph(on, w, h, R, true)
	var op := _morph(er, w, h, R, false)
	for i in w * h:
		if op[i] == 0:
			d[i * 4 + 3] = 0
	return Image.create_from_data(w, h, false, Image.FORMAT_RGBA8, d)


## Сжатие (erode) или расширение маски квадратом (2r+1): по строкам, потом
## по столбцам
func _morph(m: PackedByteArray, w: int, h: int, r: int, erode: bool) -> PackedByteArray:
	var tmp := PackedByteArray()
	tmp.resize(w * h)
	var want := 1 if erode else 0
	for y in h:
		for x in w:
			var v := want
			for k in range(-r, r + 1):
				var xx := clampi(x + k, 0, w - 1)
				if m[y * w + xx] != want:
					v = 1 - want
					break
			tmp[y * w + x] = v
	var out := PackedByteArray()
	out.resize(w * h)
	for y in h:
		for x in w:
			var v := want
			for k in range(-r, r + 1):
				var yy := clampi(y + k, 0, h - 1)
				if tmp[yy * w + x] != want:
					v = 1 - want
					break
			out[y * w + x] = v
	return out


func _foot(img: Image) -> Vector2:
	var w := img.get_width()
	var h := img.get_height()
	var cnt := PackedInt32Array()
	cnt.resize(w)
	var best := 1
	for x in w:
		var c := 0
		for y in range(0, h, 2):
			if img.get_pixel(x, y).a > 0.5:
				c = h - y
				break
		cnt[x] = c
		best = maxi(best, c)
	var a := 0
	while a < w - 1 and cnt[a] < best * FOOT_SOLID:
		a += 1
	var b := w - 1
	while b > a and cnt[b] < best * FOOT_SOLID:
		b -= 1
	return Vector2(snappedf(float(a) / w, 0.001), snappedf(float(b + 1) / w, 0.001))


## Прямоугольники предметов: связные области альфы на сетке 4 px; мелкие
## (< 4% крупнейшей) — к ближайшей крупной. Порядок — ряды сверху вниз, в ряду
## слева направо (как в holmvik_yards_art.gd)
func _components(img: Image) -> Array:
	var cell := 4
	var thr := 0.3
	var gw := img.get_width() / cell
	var gh := img.get_height() / cell
	var occ := PackedByteArray()
	occ.resize(gw * gh)
	for gy in gh:
		for gx in gw:
			var on := 0
			for dy in range(0, cell, 2):
				for dx in range(0, cell, 2):
					if img.get_pixel(gx * cell + dx, gy * cell + dy).a > thr:
						on = 1
			occ[gy * gw + gx] = on
	var label := PackedInt32Array()
	label.resize(gw * gh)
	label.fill(-1)
	var comps := []
	for i in gw * gh:
		if occ[i] == 0 or label[i] != -1:
			continue
		var id := comps.size()
		var stack := [i]
		label[i] = id
		var x0 := gw
		var y0 := gh
		var x1 := 0
		var y1 := 0
		var area := 0
		while not stack.is_empty():
			var j: int = stack.pop_back()
			var jx := j % gw
			var jy := j / gw
			area += 1
			x0 = mini(x0, jx)
			y0 = mini(y0, jy)
			x1 = maxi(x1, jx)
			y1 = maxi(y1, jy)
			for dd in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1)]:
				var nx: int = jx + dd.x
				var ny: int = jy + dd.y
				if nx < 0 or ny < 0 or nx >= gw or ny >= gh:
					continue
				var k := ny * gw + nx
				if occ[k] == 1 and label[k] == -1:
					label[k] = id
					stack.append(k)
		comps.append([Rect2i(x0, y0, x1 - x0 + 1, y1 - y0 + 1), area])
	var big := 0
	for c in comps:
		big = maxi(big, c[1])
	var mains := []
	var smalls := []
	for c in comps:
		(mains if c[1] >= big * 0.04 else smalls).append(c)
	for s in smalls:
		var best := 0
		var bd := INF
		for i in mains.size():
			var dist := Vector2(s[0].get_center()).distance_to(Vector2(mains[i][0].get_center()))
			if dist < bd:
				bd = dist
				best = i
		if not mains.is_empty():
			mains[best][0] = (mains[best][0] as Rect2i).merge(s[0])
	mains.sort_custom(func(a, b): return a[0].get_center().y < b[0].get_center().y)
	var rows := []
	for m in mains:
		if rows.is_empty():
			rows.append([m])
			continue
		var row: Array = rows[rows.size() - 1]
		var top := INF
		var hmax := 0
		for q in row:
			top = minf(top, q[0].position.y)
			hmax = maxi(hmax, q[0].size.y)
		if m[0].position.y > top + hmax * 0.55:
			rows.append([m])
		else:
			row.append(m)
	var out := []
	for row in rows:
		row.sort_custom(func(a, b): return a[0].position.x < b[0].position.x)
		for m in row:
			var b: Rect2i = m[0]
			out.append(Rect2i(b.position * cell, b.size * cell).grow(2).intersection(Rect2i(Vector2i.ZERO, img.get_size())))
	return out
