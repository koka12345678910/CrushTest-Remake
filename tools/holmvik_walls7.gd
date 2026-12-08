extends SceneTree
## Массивные стены Хольмвика, партия 7 (ART_PROMPTS_HOLMVIK_7.md, раздел 5).
## Новые картинки — textures/src/hd/props_v7/ (ворота — gate_main.webp,
## раздел 5.5; без неё берутся прежние props_v4/gate_main, увеличенные).
##
## Шаги:
##   atlas  — textures/town_walls_hd.png (+ .json) заново: те же ключи, что у
##            holmvik_walls4.gd (wall_tile, wall_breach, wall_run, buttress,
##            gate_main, tower_corner, tower_round) + wall_tile_b — второй
##            вариант пролёта против повтора. Потом: godot --headless --path . --import
##   relay  — стены на карте перекладываются НА МЕСТЕ, без holmvik_blockout.gd
##            apply (он вернул бы завалы и снял открытую дорогу на кладбище):
##            ряды W4_Wall* → отрезки x0..x1 по основанию, заново секциями
##            новой ширины a/b попеременно, проломы там, где были, контрфорсы
##            на стыках и у концов; боковые W4_Run* → заново по той же длине;
##            башни и ворота — новая картинка на прежнем месте. Коллизия не
##            меняется (тела башен, проёмы ворот, линии стен блокаута).
## Порядок: atlas → --import → relay → temple_court.gd -- apply (боковые стены
## двора храма из этого же атласа) → normal_bake.gd -- town_walls_hd →
## --import. Навмеш пересобирать не нужно (коллизия прежняя), но можно.

const AU := preload("res://tools/art_util.gd")
const SCENE := "res://reference_map_level/reference_map.tscn"
const TEX := "res://reference_map_level/textures/"
const SRC7 := TEX + "src/hd/props_v7/"
const SRC4 := TEX + "src/hd/props_v4/"
const ATLAS := TEX + "town_walls_hd.png"
const META := TEX + "town_walls_hd.json"
const TONE_REF := TEX + "town_art3_hd.png"
const TS := 2.5
const ATLAS_W := 4096
const SHARPEN := 0.3
const TONE_MIX := 0.2
const SOLID := 0.85
const META_TAG := "art3"

## Пролёт: ширина в мире (высота — по картинке, ≈ 200 = 4.4 героя; прежняя
## стена была 106)
const WALL_W := 260.0
## Ворота партии 7 (props_v7/gate_main) подгоняются по высоте обрезков стены
## по краям (_stub_h) и лишь слегка тонируются в тон пролёта
const GATE_TONE_V7 := 0.3
## Запасные ворота партии 4 (если props_v7/gate_main нет): увеличены так, что
## борта ≈ высоте новой стены, и сильно тонированы
const GATE_SCALE := 1.35
const GATE_OLD_W := 360.0
const GATE_TONE := 0.75
## Боковая стена: толщина в мире и какая доля длинной полосы идёт в кусок
const RUN_W := 96.0
const RUN_PART := 0.58
## Контрфорс — только сам столб с картинки (вокруг него на картинке кусок
## стены другой разметки): контур столба в px исходника
const PIER_POLY := [Vector2(270, 645), Vector2(449, 645), Vector2(454, 1100), Vector2(476, 1195),
	Vector2(484, 1478), Vector2(506, 1525), Vector2(522, 1840), Vector2(594, 2150),
	Vector2(138, 2150), Vector2(198, 1840), Vector2(214, 1525), Vector2(236, 1478),
	Vector2(243, 1195), Vector2(264, 1100)]
## Столб доходит до низа консолей машикулей (≈ половина высоты стены)
const PIER_H := 104.0
const TOWER_CORNER_W := 190.0
const TOWER_ROUND_W := 220.0

## Раскладка стены (как в walls4)
const OVERLAP := 0.04
const SEAM_EVERY := 3
const RUN_STEP := 0.92

var report: Array[String] = []
var _meta: Dictionary
var _tex: Texture2D


func _initialize() -> void:
	var steps := Array(OS.get_cmdline_user_args())
	if steps.is_empty():
		steps = ["atlas"]
	for s in steps:
		call("_step_" + s)
	for r in report:
		print("[holmvik_walls7] ", r)
	quit()


# ───────────────────────── atlas ─────────────────────────

func _prep(img: Image) -> Image:
	img = AU.keep_main(img)
	img = AU.clean_edges(img)
	return img.get_region(_alpha_rect(img, 0.5))


func _fit(img: Image, w: int, h: int, target: Color) -> Image:
	img = AU.resize_clean(img, w, h)
	img = AU.unsharp(img, SHARPEN)
	var m := AU.mean_color(img)
	return AU.match_tone(img, m.lerp(target, TONE_MIX))


func _by_w(img: Image, world_w: float) -> Vector2i:
	var k := world_w * TS / img.get_width()
	return Vector2i(maxi(int(round(img.get_width() * k)), 4), maxi(int(round(img.get_height() * k)), 4))


func _step_atlas() -> void:
	var ref := (load(TONE_REF) as Texture2D).get_image()
	ref.decompress()
	ref.convert(Image.FORMAT_RGBA8)
	var target := AU.mean_color(ref)
	var items := {}
	# Пролёты: a задаёт размер, b и пролом — ровно в него (иначе ступенька)
	var a := _trim(_prep(AU.load_hd(SRC7, "wall_tile_a")), true)
	var sz := _by_w(a, WALL_W)
	items["wall_tile"] = _fit(a, sz.x, sz.y, target)
	items["wall_tile_b"] = _fit(_trim(_prep(AU.load_hd(SRC7, "wall_tile_b")), true), sz.x, sz.y, target)
	items["wall_breach"] = _fit(_trim(_prep(AU.load_hd(SRC7, "wall_tile_breach")), true), sz.x, sz.y, target)
	# Боковая: верхняя часть длинной полосы (полоса ≈ 1:4, кусок короче —
	# длину бокового отрезка можно подогнать точнее)
	var run := _trim(_prep(AU.load_hd(SRC7, "wall_run")), false)
	run = run.get_region(Rect2i(0, 0, run.get_width(), int(run.get_height() * RUN_PART)))
	var rs := _by_w(run, RUN_W)
	items["wall_run"] = _fit(run, rs.x, rs.y, target)
	# Контрфорс: столб, вырезанный по контуру
	var pier := _pier(AU.load_hd(SRC7, "wall_buttress"))
	var pk := PIER_H * TS / pier.get_height()
	items["buttress"] = _fit(pier, int(round(pier.get_width() * pk)), int(round(pier.get_height() * pk)), target)
	var wall_mean := AU.mean_color(items["wall_tile"])
	var gate_src := AU.load_hd(SRC7, "gate_main")
	if gate_src != null:
		# Ворота партии 7: по бокам — обрезки той же стены; масштаб такой,
		# чтобы их высота (от зубцов до низа) совпала с высотой пролёта
		var gate := _prep(gate_src)
		var k := float(sz.y) / _stub_h(gate)
		var gimg := _fit(gate, int(round(gate.get_width() * k)), int(round(gate.get_height() * k)), target)
		items["gate_main"] = AU.match_tone(gimg, AU.mean_color(gimg).lerp(wall_mean, GATE_TONE_V7))
	else:
		# Запасной вариант: ворота партии 4, крупнее; они светлее и
		# холоднее нового камня — в тон пролёта
		var gate := _prep(AU.load_hd(SRC4, "gate_main"))
		var gs := _by_w(gate, GATE_OLD_W * GATE_SCALE)
		var gimg := _fit(gate, gs.x, gs.y, target)
		items["gate_main"] = AU.match_tone(gimg, AU.mean_color(gimg).lerp(wall_mean, GATE_TONE))
	var tc := _prep(AU.load_hd(SRC7, "tower_corner"))
	var ts := _by_w(tc, TOWER_CORNER_W)
	items["tower_corner"] = _fit(tc, ts.x, ts.y, target)
	var tr := _prep(AU.load_hd(SRC7, "tower_round"))
	var trs := _by_w(tr, TOWER_ROUND_W)
	items["tower_round"] = _fit(tr, trs.x, trs.y, target)
	var gate_pass := _arch_width(items["gate_main"]) / TS
	for k in items:
		var im: Image = items[k]
		report.append("%s: %dx%d текселей = %.0fx%.0f px мира" % [k, im.get_width(), im.get_height(), im.get_width() / TS, im.get_height() / TS])
	# Полки атласа
	var names := items.keys()
	names.sort_custom(func(p, q): return (items[p] as Image).get_height() > (items[q] as Image).get_height())
	var x := 0
	var y := 0
	var shelf := 0
	var placed := {}
	for nm in names:
		var im: Image = items[nm]
		if x + im.get_width() > ATLAS_W:
			x = 0
			y += shelf + 4
			shelf = 0
		placed[nm] = Rect2i(x, y, im.get_width(), im.get_height())
		x += im.get_width() + 4
		shelf = maxi(shelf, im.get_height())
	var ah := 1
	while ah < y + shelf:
		ah *= 2
	var atlas := Image.create(ATLAS_W, ah, false, Image.FORMAT_RGBA8)
	for nm in names:
		var r: Rect2i = placed[nm]
		atlas.blit_rect(items[nm], Rect2i(Vector2i.ZERO, r.size), r.position)
	var err := atlas.save_png(ProjectSettings.globalize_path(ATLAS))
	AU.write_import(ATLAS, false)
	var meta := {"_ts": TS, "gate_pass": gate_pass, "_batch": 7}
	for nm in placed:
		var r: Rect2i = placed[nm]
		meta[nm] = [r.position.x, r.position.y, r.size.x, r.size.y]
	var f := FileAccess.open(META, FileAccess.WRITE)
	f.store_string(JSON.stringify(meta, "\t"))
	f.close()
	report.append("atlas: %d предметов, %dx%d (%s); просвет арки ворот %.0f px мира; дальше --import" % [
		placed.size(), ATLAS_W, ah, error_string(err), gate_pass])


## Высота обрезков стены по краям ворот (px картинки): медиана столбцов у
## обоих краёв, от верха зубцов до низа
func _stub_h(img: Image) -> float:
	var hs: Array[float] = []
	var w := img.get_width()
	for f in [0.02, 0.04, 0.06, 0.08, 0.92, 0.94, 0.96, 0.98]:
		var x := int(w * f)
		var top := -1
		var bot := -1
		for y in img.get_height():
			if img.get_pixel(x, y).a > 0.5:
				if top < 0:
					top = y
				bot = y
		if top >= 0:
			hs.append(float(bot - top + 1))
	hs.sort()
	var h: float = hs[hs.size() / 2] if not hs.is_empty() else float(img.get_height())
	report.append("ворота: обрезки стены по краям %.0f px картинки" % h)
	return h


## Столб контрфорса по контуру PIER_POLY, обрезанный по нему
func _pier(src: Image) -> Image:
	var poly := PackedVector2Array(PIER_POLY)
	var bb := Rect2(poly[0], Vector2.ZERO)
	for p in poly:
		bb = bb.expand(p)
	var r := Rect2i(bb).intersection(Rect2i(Vector2i.ZERO, src.get_size()))
	var out := Image.create(r.size.x, r.size.y, false, Image.FORMAT_RGBA8)
	for y in r.size.y:
		for x in r.size.x:
			var sp := Vector2(r.position.x + x + 0.5, r.position.y + y + 0.5)
			if Geometry2D.is_point_in_polygon(sp, poly):
				out.set_pixel(x, y, src.get_pixelv(Vector2i(sp)))
	return AU.clean_edges(out)


func _alpha_rect(img: Image, thr: float) -> Rect2i:
	var x0 := img.get_width()
	var y0 := img.get_height()
	var x1 := -1
	var y1 := -1
	for y in img.get_height():
		for x in img.get_width():
			if img.get_pixel(x, y).a > thr:
				x0 = mini(x0, x)
				y0 = mini(y0, y)
				x1 = maxi(x1, x)
				y1 = maxi(y1, y)
	return Rect2i(x0, y0, x1 - x0 + 1, y1 - y0 + 1)


func _trim(img: Image, horizontal: bool) -> Image:
	var n := img.get_width() if horizontal else img.get_height()
	var m := img.get_height() if horizontal else img.get_width()
	var cnt := PackedInt32Array()
	cnt.resize(n)
	var best := 0
	for i in n:
		var c := 0
		for j in range(0, m, 2):
			var px := img.get_pixel(i, j) if horizontal else img.get_pixel(j, i)
			if px.a > 0.5:
				c += 1
		cnt[i] = c
		best = maxi(best, c)
	var a := 0
	while a < n - 1 and cnt[a] < best * SOLID:
		a += 1
	var b := n - 1
	while b > a and cnt[b] < best * SOLID:
		b -= 1
	if horizontal:
		return img.get_region(Rect2i(a, 0, b - a + 1, m))
	return img.get_region(Rect2i(0, a, m, b - a + 1))


func _arch_width(img: Image) -> float:
	var w := img.get_width()
	var h := img.get_height()
	var best := 0.0
	for y in range(int(h * 0.88), h - 2, 3):
		var cx := w / 2
		if img.get_pixel(cx, y).a > 0.5:
			continue
		var l := cx
		while l > 0 and img.get_pixel(l - 1, y).a <= 0.5:
			l -= 1
		var r := cx
		while r < w - 1 and img.get_pixel(r + 1, y).a <= 0.5:
			r += 1
		best = maxf(best, float(r - l + 1))
	return best


# ───────────────────────── relay ─────────────────────────

func _step_relay() -> void:
	_meta = JSON.parse_string(FileAccess.get_file_as_string(META))
	if int(_meta.get("_batch", 0)) != 7:
		report.append("ОШИБКА: %s не партии 7 — сначала atlas" % META)
		return
	_tex = load(ATLAS) as Texture2D
	var lvl := (load(SCENE) as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_MAIN)
	var objects := lvl.get_node("Objects")
	# Старые размеры кусков — из самих спрайтов (регион × масштаб)
	var segs: Array = []      # [y, x0, x1, breach]
	var sides := {}           # x -> [top, bottom]
	var kill: Array = []
	var st := {"sections": 0, "breach": 0, "buttress": 0, "run": 0, "tower": 0, "round": 0, "gate": 0}
	for c in objects.get_children():
		if not (c is Sprite2D) or not c.has_meta(META_TAG):
			continue
		var s := c as Sprite2D
		if s.texture == null or not s.texture.resource_path.ends_with("town_walls_hd.png"):
			continue
		var key := str(s.get_meta(META_TAG))
		var nm := String(s.name)
		var ww := s.region_rect.size.x * absf(s.scale.x)
		var wh := s.region_rect.size.y * absf(s.scale.y)
		if nm.begins_with("W4_Wall"):
			segs.append([s.position.y, s.position.x - ww * 0.5, s.position.x + ww * 0.5, key == "wall_breach"])
			kill.append(s)
		elif nm.begins_with("W4_Buttress"):
			kill.append(s)
		elif nm.begins_with("W4_Run"):
			var x := s.position.x
			if not sides.has(x):
				sides[x] = [INF, -INF, s.flip_h]
			# Кусок: низ = основание (+8 от шага walls4), верх = низ - высота
			sides[x][0] = minf(sides[x][0], s.position.y - wh)
			sides[x][1] = maxf(sides[x][1], s.position.y)
			kill.append(s)
		elif key == "tower_corner":
			_set_sprite(s, "tower_corner")
			st.tower += 1
		elif key == "tower_round":
			_set_sprite(s, "tower_round")
			var r := _rect_of("tower_round")
			s.offset = Vector2(-r.size.x * 0.5, -r.size.y + 6.0)
			st.round += 1
		elif key == "gate_main":
			_set_sprite(s, "gate_main")
			st.gate += 1
	for s in kill:
		s.get_parent().remove_child(s)
		s.free()
	# Ряды: основания y и y+1 (walls4 сдвигал каждую вторую секцию) — один ряд
	segs.sort_custom(func(p, q): return p[0] < q[0] if absf(p[0] - q[0]) > 1.5 else p[1] < q[1])
	var rows: Array = []      # [y, [[x0, x1, breach], ...]]
	for e in segs:
		if rows.is_empty() or absf(float(e[0]) - float(rows[-1][0])) > 1.5:
			rows.append([floorf(float(e[0])), []])
		rows[-1][1].append([e[1], e[2], e[3]])
	var n_runs := 0
	for row in rows:
		var parts: Array = row[1]
		parts.sort_custom(func(p, q): return p[0] < q[0])
		var cur: Array = []
		var x0 := 0.0
		var x1 := 0.0
		for p in parts:
			if cur.is_empty():
				x0 = p[0]
				x1 = p[1]
				cur = [p]
				continue
			if p[0] > x1 + 8.0:
				_lay_row(objects, lvl, x0, x1, row[0], _damaged(cur), st)
				n_runs += 1
				x0 = p[0]
				cur = []
			cur.append(p)
			x1 = maxf(x1, p[1])
		if not cur.is_empty():
			_lay_row(objects, lvl, x0, x1, row[0], _damaged(cur), st)
			n_runs += 1
	# Боковые стены: та же длина, куски новой высоты снизу вверх
	var run_h: float = _rect_of("wall_run").size.y / TS
	# Каменная грань боковой стены (справа на картинке) — к середине города:
	# середина = средний x всех рядов стены
	var mid := 0.0
	for e in segs:
		mid += (float(e[1]) + float(e[2])) * 0.5
	mid /= maxf(segs.size(), 1)
	for x in sides:
		var top: float = sides[x][0]
		var bottom: float = sides[x][1]
		var step := run_h * RUN_STEP
		var bases: Array[float] = []
		var y := bottom
		while y - run_h > top + 2.0:
			bases.append(y)
			y -= step
		bases.append(maxf(top + run_h, minf(y, bottom)))
		var i := 0
		for b in bases:
			var s := _new_sprite(objects, lvl, "wall_run", Vector2(x, b), "W4_Run%d_%d" % [int(x), i])
			s.flip_h = float(x) > mid
			st.run += 1
			i += 1
	report.append("relay: рядов %d, отрезков %d; секций %d (проломов %d), контрфорсов %d, боковых %d, башен %d + круглых %d, ворот %d" % [
		rows.size(), n_runs, st.sections, st.breach, st.buttress, st.run, st.tower, st.round, st.gate])
	var ps := PackedScene.new()
	var err := ps.pack(lvl)
	if err == OK:
		err = ResourceSaver.save(ps, SCENE)
	lvl.free()
	report.append("сцена сохранена (%s)" % error_string(err))


func _damaged(parts: Array) -> Array:
	var out := []
	for p in parts:
		if p[2]:
			out.append((float(p[0]) + float(p[1])) * 0.5)
	return out


## Отрезок стены x0..x1 по основанию y: секции a/b внахлёст, проломы,
## контрфорсы на стыках и у концов
func _lay_row(objects: Node, lvl: Node, x0: float, x1: float, y: float, damaged: Array, st: Dictionary) -> void:
	var w: float = _rect_of("wall_tile").size.x / TS
	var stride := w * (1.0 - OVERLAP)
	var n := maxi(1, roundi((x1 - x0 - w * OVERLAP) / stride))
	var k := (x1 - x0) / (n * stride + w * OVERLAP)
	var cx := x0
	for i in n:
		var c := cx + w * k * 0.5
		var breach := false
		for d in damaged:
			if absf(float(d) - c) < stride * k * 0.5:
				breach = true
		var key := "wall_breach" if breach else ("wall_tile" if (i + int(x0 / 97.0)) % 2 == 0 else "wall_tile_b")
		var s := _new_sprite(objects, lvl, key, Vector2(c, y + (i % 2)), "W4_Wall%d_%d" % [int(y), i + int(x0)])
		s.scale.x *= k
		st.sections += 1
		if breach:
			st.breach += 1
		cx += stride * k
		if i < n - 1 and (i + 1) % SEAM_EVERY == 0:
			_buttress(objects, lvl, Vector2(cx + w * k * OVERLAP * 0.5, y + 6.0), st)
	_buttress(objects, lvl, Vector2(x0 + 8.0, y + 6.0), st)
	_buttress(objects, lvl, Vector2(x1 - 8.0, y + 6.0), st)


func _buttress(objects: Node, lvl: Node, at: Vector2, st: Dictionary) -> void:
	var b := _new_sprite(objects, lvl, "buttress", at, "W4_Buttress%d_%d" % [int(at.x), int(at.y)])
	b.flip_h = _hash(int(at.x), 7) > 0.5
	st.buttress += 1


func _rect_of(key: String) -> Rect2:
	var r: Array = _meta[key]
	return Rect2(r[0], r[1], r[2], r[3])


func _set_sprite(s: Sprite2D, key: String) -> void:
	var r := _rect_of(key)
	s.texture = _tex
	s.region_enabled = true
	s.region_rect = r
	s.centered = false
	s.scale = Vector2(signf(s.scale.x) if s.scale.x != 0.0 else 1.0, 1.0) / TS
	s.offset = Vector2(-r.size.x * 0.5, -r.size.y + 4.0)
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	s.set_meta(META_TAG, key)


func _new_sprite(objects: Node, lvl: Node, key: String, base: Vector2, node_name: String) -> Sprite2D:
	var s := Sprite2D.new()
	s.name = node_name
	_set_sprite(s, key)
	s.position = base
	s.set_meta("blockout", true)
	objects.add_child(s)
	s.owner = lvl
	return s


func _hash(a: int, b: int) -> float:
	var h := hash(Vector2i(a, b))
	return float(h % 10007) / 10007.0
