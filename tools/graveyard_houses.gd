extends SceneTree
## graveyard_houses.gd — одноэтажные дома кладбища (ART_PROMPTS_GRAVEYARD.md,
## партия 2): дом смотрителя (узлы RuinHouse / RuinHouseInterior) и дом
## могильщиков (Barn / BarnInterior).
##
## Снаружи — картинки keeper_house / gravedigger_lodge (их режет в атлас
## graveyard_hd tools/graveyard_art.gd -- atlas). Здесь собираются комнаты:
## пол плиткой interior_floor, задние стены — куски листа interior_walls
## (глухая, с окном, с очагом), боковые и ближняя стены — срезы брёвен сверху,
## мебель — листы interior_props_home / interior_props_work. Всё на белом
## фоне, вырезается AU.key_white.
##
## Пишет textures/graveyard_rooms_<дом>.png (TS текселей на px мира) и
## textures/graveyard_rooms.json — всё, что нужно шагу apply
## (graveyard_art_apply.gd, _houses): где стоит дом снаружи, комнаты, стены,
## коллизия мебели, свет.
##
##   godot --headless --path . -s res://tools/graveyard_houses.gd
##   godot --headless --path . --import
##   godot --headless --path . -s res://tools/graveyard_art.gd -- apply
##
## Координаты раскладки — px мира (локация кладбища, её начало в (0, 0)).
## Рост героя ≈ 45 px мира.

const AU := preload("res://tools/art_util.gd")
const TEX := "res://reference_map_level/textures/"
const SRC := TEX + "src/hd/graveyard/"
const OUT_JSON := TEX + "graveyard_rooms.json"
const TS := 2.5
## Толщина стены сверху (срез брёвен) и высота задней стены изнутри, px мира
const WT := 11.0
const FACE := 52.0
## Плитка пола — 4 роста героя
const FLOOR_TILE := 180.0

## Мебель: имя -> [лист, номер на листе, ширина в px мира]
const ITEMS := {
	"bed": ["interior_props_home", 0, 46.0], "table": ["interior_props_home", 1, 86.0],
	"shelf": ["interior_props_home", 2, 60.0], "chest": ["interior_props_home", 3, 38.0],
	"chair": ["interior_props_home", 4, 26.0], "loom": ["interior_props_home", 5, 52.0],
	"rug": ["interior_props_home", 6, 70.0], "barrel": ["interior_props_home", 7, 36.0],
	"coffin": ["interior_props_work", 0, 64.0], "bench": ["interior_props_work", 1, 64.0],
	"rack": ["interior_props_work", 2, 50.0], "planks": ["interior_props_work", 3, 48.0],
	"firewood": ["interior_props_work", 4, 42.0], "barrels": ["interior_props_work", 5, 46.0],
	"cot": ["interior_props_work", 6, 54.0], "table_s": ["interior_props_work", 7, 40.0],
}

## Дома. ext: точка листа anchor_src (низ фундамента у левого края стены)
## встаёт в anchor мира; sx — масштаб из SHEETS атласа, sy — по вертикали
## (картинка чуть вытянута: крыша накрывает глубину комнат).
## outer — коробка дома в мире (стены по краю); parts — x левых краёв
## перегородок (проём в них — gap_y); door — проём входа в ближней стене.
## faces — задние стены комнат слева направо: [кусок, ширина] (0 — остаток).
## items: [имя, центр x, низ y, доля высоты под коллизию, зеркально]
## Навмеш печётся с радиусом агента 14 px: у проёмов (40–46 px) мебели
## ближе 16 px быть не должно — иначе враги в комнату не пройдут
## lights: [x, y, сила, радиус] — луна сквозь дыры в крыше и окна фасада
## (под окнами задних стен пятно ставится само)
const HOUSES := {
	"keeper": {
		"node": "RuinHouseInterior", "exterior": "RuinHouse", "item": "h_keeper",
		"sheet": "keeper_house", "sx": 0.28758, "sy": 0.322,
		"anchor_x": 85, "anchor": Vector2(878, 336),
		"outer": Rect2(878, 140, 463, 194),
		"parts": [1002.0, 1106.0], "gap_y": [226.0, 272.0],
		"door": [1144.0, 1188.0],
		"faces": [[["window", 0.0]], [["plain", 0.0]], [["hearth", 148.0], ["plain", 0.0]]],
		"items": [
			["rug", 1191, 262, 0.0], ["bed", 919, 252, 0.75], ["chest", 912, 318, 0.6],
			["shelf", 1060, 232, 0.4], ["barrel", 1035, 318, 0.5],
			["chair", 1238, 246, 0.4], ["loom", 1300, 236, 0.45], ["table", 1262, 309, 0.5],
		],
		"lights": [[990, 275, 0.38, 46], [1272, 300, 0.3, 40], [1060, 228, 0.3, 36]],
		"fill": 0.34,
		"body": [],
		"seed": 77,
	},
	"lodge": {
		"node": "BarnInterior", "exterior": "Barn", "item": "h_lodge",
		"sheet": "gravedigger_lodge", "sx": 0.25915, "sy": 0.2902,
		"anchor_x": 85, "anchor": Vector2(2470, 412),
		"outer": Rect2(2470, 236, 340, 176),
		"parts": [], "gap_y": [],
		"door": [2601.0, 2645.0],
		"faces": [[["plain", 106.0], ["window", 106.0], ["plain", 0.0]]],
		"items": [
			["rack", 2515, 316, 0.35], ["bench", 2645, 322, 0.5], ["planks", 2770, 333, 0.6],
			["table_s", 2560, 352, 0.5], ["coffin", 2700, 372, 0.45],
			["firewood", 2506, 399, 0.6], ["barrels", 2566, 399, 0.55], ["cot", 2768, 399, 0.6],
		],
		"lights": [[2740, 335, 0.4, 46]],
		"fill": 0.34,
		# навес-мастерская справа от дома: сплошной
		"body": [Rect2(2810, 236, 84, 172)],
		"seed": 91,
	},
}

var report: Array[String] = []
var walls := {}     # кусок стены -> Image (как на листе, без фона)
var sheets := {}    # лист мебели -> [Image, boxes]
var floor_tile: Image
## Имя картинки комнат: свои дома печёт и tools/house_interiors.gd
var out_prefix := "graveyard_rooms_"


func _initialize() -> void:
	if _load():
		var out := {}
		for key in HOUSES:
			out[key] = _house(key, HOUSES[key])
		var f := FileAccess.open(OUT_JSON, FileAccess.WRITE)
		f.store_string(JSON.stringify(out, "\t"))
		f.close()
		report.append("записано: %s; дальше --import и graveyard_art.gd -- apply" % OUT_JSON)
	for r in report:
		print("[graveyard_houses] ", r)
	quit()


# ───────────────────────── листы ─────────────────────────

func _load() -> bool:
	var fl := AU.load_hd(SRC, "interior_floor")
	var tw := roundi(FLOOR_TILE * TS)
	floor_tile = AU.resize_clean(fl, tw, tw)
	floor_tile = AU.unsharp(floor_tile, 0.2)

	var ws := AU.clean_edges(AU.key_white(AU.load_hd(SRC, "interior_walls")))
	var boxes := AU.components(ws)
	if boxes.size() != 6:
		report.append("ОТКАЗ interior_walls: кусков %d, ждали 6: %s" % [boxes.size(), boxes])
		return false
	var rest := []
	for b: Rect2i in boxes:
		var part := AU.keep_main(ws.get_region(b), 0.02)
		if part.get_height() > part.get_width() * 3:
			walls["vstrip"] = part
		elif part.get_width() > part.get_height() * 5:
			walls["hstrip"] = part
		else:
			rest.append([b, part])
	rest.sort_custom(func(a, b): return a[0].position.x * 4 + a[0].position.y < b[0].position.x * 4 + b[0].position.y)
	if rest.size() != 4 or not walls.has("vstrip") or not walls.has("hstrip"):
		report.append("ОТКАЗ interior_walls: не узнаны куски")
		return false
	walls["plain"] = rest[0][1]
	walls["window"] = rest[1][1]
	walls["hearth"] = rest[2][1]
	walls["door"] = rest[3][1]
	for k in walls:
		report.append("стена %s: %s" % [k, walls[k].get_size()])

	for sh in ["interior_props_home", "interior_props_work"]:
		var img := AU.clean_edges(AU.key_white(AU.load_hd(SRC, sh)))
		var bx := AU.components(img)
		if bx.size() != 8:
			report.append("ОТКАЗ %s: предметов %d, ждали 8: %s" % [sh, bx.size(), bx])
			return false
		sheets[sh] = [img, bx]
	return true


## Предмет мебели в размер мира (TS текселей на px)
func _item(name: String) -> Image:
	var spec: Array = ITEMS[name]
	var sh: Array = sheets[spec[0]]
	var part := AU.keep_main((sh[0] as Image).get_region(sh[1][spec[1]]), 0.02)
	var w := roundi(float(spec[2]) * TS)
	var h := roundi(part.get_height() * float(w) / part.get_width())
	return AU.unsharp(AU.resize_clean(part, w, h), 0.25)


## Кусок, уменьшенный так, что его высота (или ширина) = px
func _scaled(img: Image, k: float) -> Image:
	return AU.resize_clean(img, maxi(roundi(img.get_width() * k), 1), maxi(roundi(img.get_height() * k), 1))


# ───────────────────────── дом ─────────────────────────

func _house(key: String, h: Dictionary) -> Dictionary:
	var outer: Rect2 = h.outer
	var org := outer.position
	var size := Vector2i(roundi(outer.size.x * TS), roundi(outer.size.y * TS))
	var img := Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
	var px := func(v: float) -> int: return roundi(v * TS)
	var ix := func(x: float) -> int: return roundi((x - org.x) * TS)
	var iy := func(y: float) -> int: return roundi((y - org.y) * TS)

	var top := outer.position.y
	var front := outer.end.y
	var face_y0 := top + WT
	var floor_y0 := face_y0 + FACE

	# ── стены в мире: [прямоугольник] — коллизия и оклюдеры
	var wall_rects: Array[Rect2] = []
	wall_rects.append(Rect2(outer.position.x, top, outer.size.x, WT))                       # задняя (срез)
	wall_rects.append(Rect2(outer.position.x, top, WT, outer.size.y))                       # левая
	wall_rects.append(Rect2(outer.end.x - WT, top, WT, outer.size.y))                       # правая
	var d0: float = h.door[0]
	var d1: float = h.door[1]
	wall_rects.append(Rect2(outer.position.x, front - WT, d0 - outer.position.x, WT))        # ближняя слева
	wall_rects.append(Rect2(d1, front - WT, outer.end.x - d1, WT))                          # ближняя справа
	var parts: Array = h.parts
	for p: float in parts:
		wall_rects.append(Rect2(p, top, WT, float(h.gap_y[0]) - top))
		wall_rects.append(Rect2(p, h.gap_y[1], WT, front - float(h.gap_y[1])))

	# ── комнаты: между стенами и перегородками
	var xs: Array[float] = [outer.position.x]
	for p: float in parts:
		xs.append(p + WT * 0.5)
	xs.append(outer.end.x)
	var rooms: Array[Rect2] = []
	var inner: Array = []      # [x0, x1] пола комнаты
	for i in xs.size() - 1:
		rooms.append(Rect2(xs[i], top, xs[i + 1] - xs[i], outer.size.y))
		var x0: float = outer.position.x + WT if i == 0 else float(parts[i - 1]) + WT
		var x1: float = outer.end.x - WT if i == xs.size() - 2 else float(parts[i])
		inner.append([x0, x1])

	# 1. пол плиткой по всей коробке
	var tw := floor_tile.get_width()
	var th := floor_tile.get_height()
	var y := 0
	while y < size.y:
		var x := -roundi(tw * 0.37)
		while x < size.x:
			img.blit_rect(floor_tile, Rect2i(0, 0, tw, th), Vector2i(x, y))
			x += tw
		y += th
	# пятна пыли и сырости: пол не ровный по тону
	var rnd := RandomNumberGenerator.new()
	rnd.seed = h.seed
	_floor_tone(img, rnd)

	# 2. задние стены изнутри: высота FACE, низ — на floor_y0
	var faces: Array = h.faces
	var windows: Array[Vector2] = []
	for ri in faces.size():
		var fx0: float = inner[ri][0]
		var fx1: float = inner[ri][1]
		var segs: Array = faces[ri]
		var fixed := 0.0
		var nfree := 0
		for s in segs:
			if float(s[1]) > 0.0:
				fixed += float(s[1])
			else:
				nfree += 1
		var free_w := (fx1 - fx0 - fixed) / maxf(nfree, 1)
		var x := fx0
		for s in segs:
			var w: float = float(s[1]) if float(s[1]) > 0.0 else free_w
			var piece := _face(s[0], px.call(w), px.call(FACE))
			var at := Vector2i(ix.call(x), iy.call(floor_y0) - piece.get_height())
			img.blend_rect(piece, Rect2i(Vector2i.ZERO, piece.get_size()), at)
			if s[0] == "window":
				windows.append(Vector2(x + w * 0.5, floor_y0))
			x += w

	# 3. тень у подножия стен на полу
	_wall_shade(img, org, floor_y0, inner, wall_rects)

	# 4. срезы стен сверху: задняя, боковые, перегородки
	_hstrip(img, Rect2i(ix.call(outer.position.x), iy.call(top), size.x, px.call(WT)))
	_vstrip(img, Rect2i(ix.call(outer.position.x), iy.call(top), px.call(WT), size.y))
	_vstrip(img, Rect2i(ix.call(outer.end.x - WT), iy.call(top), px.call(WT), size.y))
	for p: float in parts:
		_vstrip(img, Rect2i(ix.call(p), iy.call(top), px.call(WT), iy.call(h.gap_y[0]) - iy.call(top)))
		_vstrip(img, Rect2i(ix.call(p), iy.call(h.gap_y[1]), px.call(WT), iy.call(front) - iy.call(h.gap_y[1])))

	# 5. мебель — сначала плоское (ковры), потом по низу
	var items: Array = (h.items as Array).duplicate()
	var order := func(it: Array) -> float: return (0.0 if float(it[3]) <= 0.0 else 10000.0) + float(it[2])
	items.sort_custom(func(a, b): return order.call(a) < order.call(b))
	var solids: Array[Rect2] = []
	for it in items:
		var p := _item(it[0])
		if it.size() > 4 and it[4]:
			p.flip_x()
		var wpx := p.get_width() / TS
		var hpx := p.get_height() / TS
		var cx: float = it[1]
		var fy: float = it[2]
		var at := Vector2i(ix.call(cx - wpx * 0.5), iy.call(fy - hpx))
		_drop_shadow(img, p, at)
		img.blend_rect(p, Rect2i(Vector2i.ZERO, p.get_size()), at)
		var sf: float = it[3]
		if sf > 0.0:
			var sh := maxf(hpx * sf, 8.0)
			solids.append(Rect2(cx - wpx * 0.5 + 3.0, fy - sh, wpx - 6.0, sh - 1.0))
		report.append("%s: %s %.0fx%.0f у (%.0f, %.0f)" % [key, it[0], wpx, hpx, cx, fy])

	_extras(img, h, org)

	# 6. ближняя стена — поверх мебели (она ближе к камере); в проёме — порог
	_hstrip(img, Rect2i(0, iy.call(front - WT), ix.call(d0), px.call(WT)))
	_hstrip(img, Rect2i(ix.call(d1), iy.call(front - WT), size.x - ix.call(d1), px.call(WT)))
	_threshold(img, Rect2i(ix.call(d0), iy.call(front - WT), ix.call(d1) - ix.call(d0), px.call(WT)))
	# концы боковых стен у ближней — поверх неё
	_vstrip(img, Rect2i(0, iy.call(front - WT), px.call(WT), px.call(WT)), true)
	_vstrip(img, Rect2i(ix.call(outer.end.x - WT), iy.call(front - WT), px.call(WT), px.call(WT)), true)

	var png := TEX + out_prefix + "%s.png" % key
	var err := img.save_png(ProjectSettings.globalize_path(png))
	AU.write_import(png, true)
	report.append("%s: комнаты %dx%d -> %s (%s)" % [key, size.x, size.y, png, error_string(err)])

	# задняя стена непроходима до самого низа, кроме 6 px — герой встаёт вплотную
	var face_solids: Array[Rect2] = []
	for ri in inner.size():
		face_solids.append(Rect2(inner[ri][0], face_y0, inner[ri][1] - inner[ri][0], FACE - 6.0))
	var lights: Array = (h.lights as Array).duplicate()
	for wv in windows:
		lights.append([wv.x, wv.y + 22.0, 0.34, 40.0])
	return {
		"node": h.node, "exterior": h.exterior, "item": h.get("item", ""),
		"sx": h.get("sx", 1.0), "sy": h.get("sy", 1.0), "anchor_x": h.get("anchor_x", 0), "anchor": _v(h.get("anchor", Vector2.ZERO)),
		"foot_src": _foot_src(h.sheet, h.anchor_x) if h.has("sheet") else 0,
		"rooms_tex": png, "origin": _v(org), "ts": TS,
		"rooms": rooms.map(_r), "walls": wall_rects.map(_r),
		"solids": (face_solids + solids + Array(h.body, TYPE_RECT2, "", null)).map(_r),
		"lights": lights, "fill": h.fill,
	}


## Что ещё лежит на полу (павшие в домах города) — для наследников
func _extras(_img: Image, _h: Dictionary, _org: Vector2) -> void:
	pass


func _v(v: Vector2) -> Array:
	return [snappedf(v.x, 0.01), snappedf(v.y, 0.01)]


func _r(r: Rect2) -> Array:
	return [snappedf(r.position.x, 0.01), snappedf(r.position.y, 0.01), snappedf(r.size.x, 0.01), snappedf(r.size.y, 0.01)]


## Низ фундамента на листе дома: самая нижняя непрозрачная строка у левой стены
func _foot_src(sheet: String, ax: int) -> int:
	var img := AU.key_white(AU.load_hd(SRC, sheet))
	var x := ax + 30
	for yy in range(img.get_height() - 1, 0, -1):
		if img.get_pixel(x, yy).a > 0.5:
			return yy
	return img.get_height() - 1


# ───────────────────────── куски ─────────────────────────

## Задняя стена шириной w и высотой hh (px картинки): по краям — столбы
## куска как есть, середина вырезается из середины куска (окно и очаг
## остаются по центру). Высота задаётся по глухому куску: у очага верх
## (дымоход) выше — он выступает над балкой
func _face(name: String, w: int, hh: int) -> Image:
	var src: Image = walls[name]
	var k := float(hh) / (walls["plain"] as Image).get_height()
	var p := _scaled(src, k)
	var pw := p.get_width()
	var ph := p.get_height()
	var out := Image.create(w, ph, false, Image.FORMAT_RGBA8)
	if w >= pw:
		# шире куска: растянуть по ширине (не больше чем на 15 %), иначе — как есть по центру
		var q := AU.resize_clean(p, w, ph) if w <= pw * 1.15 else p
		out.blit_rect(q, Rect2i(Vector2i.ZERO, q.get_size()), Vector2i((w - q.get_width()) / 2, 0))
		return out
	var post := roundi(pw * 0.085)
	var mid := w - post * 2
	out.blit_rect(p, Rect2i(0, 0, post, ph), Vector2i.ZERO)
	out.blit_rect(p, Rect2i(pw - post, 0, post, ph), Vector2i(w - post, 0))
	out.blit_rect(p, Rect2i((pw - mid) / 2, 0, mid, ph), Vector2i(post, 0))
	return out


## Срез стены сверху по горизонтали: полоса листа, повторяется по длине
func _hstrip(img: Image, r: Rect2i) -> void:
	if r.size.x <= 0:
		return
	var s := _scaled(walls["hstrip"], float(r.size.y) / (walls["hstrip"] as Image).get_height())
	var x := r.position.x
	var off := 0
	while x < r.end.x:
		var w := mini(s.get_width() - off, r.end.x - x)
		img.blend_rect(s, Rect2i(off, 0, w, mini(s.get_height(), r.size.y)), Vector2i(x, r.position.y))
		x += w
		off = 0


## Срез стены сверху по вертикали; cap — только верхний квадрат (столб)
func _vstrip(img: Image, r: Rect2i, cap := false) -> void:
	if r.size.y <= 0:
		return
	var s := _scaled(walls["vstrip"], float(r.size.x) / (walls["vstrip"] as Image).get_width())
	if cap:
		img.blend_rect(s, Rect2i(0, 0, mini(s.get_width(), r.size.x), mini(r.size.y, s.get_height())), r.position)
		return
	var y := r.position.y
	while y < r.end.y:
		var hh := mini(s.get_height(), r.end.y - y)
		img.blend_rect(s, Rect2i(0, 0, mini(s.get_width(), r.size.x), hh), Vector2i(r.position.x, y))
		y += hh


## Порог входа: стёртая балка в проёме (из середины среза брёвен, темнее),
## по краям — столбы косяка
func _threshold(img: Image, r: Rect2i) -> void:
	var s := _scaled(walls["hstrip"], float(r.size.y) / (walls["hstrip"] as Image).get_height())
	# стёртая балка: узкая, темнее стены, края в тень
	var bh := roundi(r.size.y * 0.3)
	var band := s.get_region(Rect2i(s.get_width() / 2 - r.size.x / 2, roundi(r.size.y * 0.35), r.size.x, bh))
	for yy in band.get_height():
		var e := 0.55 + 0.2 * sin(PI * (yy + 0.5) / bh)
		for xx in band.get_width():
			var c := band.get_pixel(xx, yy)
			band.set_pixel(xx, yy, Color(c.r * e, c.g * e * 0.97, c.b * e * 0.93, c.a))
	img.blend_rect(band, Rect2i(Vector2i.ZERO, band.get_size()), Vector2i(r.position.x, r.position.y + roundi(r.size.y * 0.45)))
	# столб косяка — квадратный торец бревна с начала полосы
	var post := s.get_region(Rect2i(0, 0, mini(roundi(r.size.y * 0.8), s.get_width()), s.get_height()))
	img.blend_rect(post, Rect2i(Vector2i.ZERO, post.get_size()), Vector2i(r.position.x - post.get_width() / 2, r.position.y))
	img.blend_rect(post, Rect2i(Vector2i.ZERO, post.get_size()), Vector2i(r.end.x - post.get_width() / 2, r.position.y))


## Пол неровный по тону: крупные тёмные пятна сырости и светлее у середины
func _floor_tone(img: Image, rnd: RandomNumberGenerator) -> void:
	var w := img.get_width()
	var h := img.get_height()
	var blobs := []
	for i in 7:
		blobs.append([Vector2(rnd.randf() * w, rnd.randf() * h), rnd.randf_range(60.0, 160.0), rnd.randf_range(0.08, 0.18)])
	for yy in h:
		for xx in w:
			var k := 1.0
			for b in blobs:
				var d := Vector2(xx, yy).distance_to(b[0]) / float(b[1])
				if d < 1.0:
					k -= float(b[2]) * (1.0 - d * d)
			var c := img.get_pixel(xx, yy)
			img.set_pixel(xx, yy, Color(c.r * k, c.g * k, c.b * k, 1.0))


## Тень на полу у подножия задней стены и вдоль боковых стен
func _wall_shade(img: Image, org: Vector2, floor_y0: float, inner: Array, wall_rects: Array[Rect2]) -> void:
	var w := img.get_width()
	var h := img.get_height()
	var y0 := roundi((floor_y0 - org.y) * TS)
	for yy in range(y0, h):
		var dy := (yy - y0) / TS
		for xx in w:
			var wx := org.x + xx / TS
			var dmin := dy * 1.4
			for r: Rect2 in wall_rects:
				if r.size.y < r.size.x:
					continue
				var wy := org.y + yy / TS
				if wy < r.position.y or wy > r.end.y:
					continue
				var dx := maxf(r.position.x - wx, wx - r.end.x)
				if dx >= 0.0:
					dmin = minf(dmin, dx * 1.6)
			if dmin < 14.0:
				var k := 0.55 + 0.45 * smoothstep(0.0, 14.0, dmin)
				var c := img.get_pixel(xx, yy)
				img.set_pixel(xx, yy, Color(c.r * k, c.g * k, c.b * k, c.a))


## Мягкая тень предмета на полу: его силуэт, сдвинутый вправо-вниз
func _drop_shadow(img: Image, p: Image, at: Vector2i) -> void:
	var sh := Image.create(p.get_width(), p.get_height(), false, Image.FORMAT_RGBA8)
	for yy in p.get_height():
		for xx in p.get_width():
			var a := p.get_pixel(xx, yy).a
			if a > 0.0:
				sh.set_pixel(xx, yy, Color(0, 0, 0, a * 0.38))
	var sm := sh.duplicate() as Image
	sm.resize(maxi(sh.get_width() / 6, 1), maxi(sh.get_height() / 6, 1), Image.INTERPOLATE_BILINEAR)
	sm.resize(sh.get_width(), sh.get_height(), Image.INTERPOLATE_BILINEAR)
	img.blend_rect(sm, Rect2i(Vector2i.ZERO, sm.get_size()), at + Vector2i(roundi(4 * TS), roundi(3 * TS)))
