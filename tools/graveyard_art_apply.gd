extends RefCounted
## Шаг apply из tools/graveyard_art.gd: кладбище Levels/graveyard/graveyard_location.tscn
## переодевается в арт Хольмвика.
##
## Всегда начинает с копии локации до первого apply
## (textures/src/graveyard_location_before_art.tscn.txt): копия
## записывается при первом запуске, потом из неё восстанавливается сцена —
## перезапуск даёт тот же результат.
##
## Что меняется (координаты — локации):
##   - штампы-надгробия (тайлы листа TX Props) → надгробия graveyard_hd
##     (m_*), статуи, саркофаги, гробы; у части могил перед камнем —
##     разрытая/свежая могила (g_*), кости, подношения;
##   - деревья, пни, кусты (тайлы, пачка спрайтов), ростки → лес карты:
##     слой Forest с источниками forest_trees (meta forest_variant — ветер,
##     нормали и густота леса от карты); деревья прорежены (кроны крупнее);
##   - ограды (кладка stone_*, частокол pal_*) → каменная ограда с дёрном
##     (w_front/w_broken/w_side), у проходов — столбы, главные ворота,
##     калитка; коллизия оград прежняя (Colliders);
##   - склеп у дороги убран, курган вождей (barrow) — в лунном саду;
##   - лагерь могильщиков и застава ордена (c_*), палатки, костровища;
##   - разбиваемые предметы — картинки из атласов города;
##   - фургон торговца, костры сохранения → камни клятвы.
##   - дома смотрителя и могильщиков (RuinHouse, Barn) — одноэтажные, снаружи
##     h_keeper / h_lodge атласа, внутри комнаты из кита (tools/graveyard_houses.gd);
##     второй этаж и лестница убраны;
## Новое лежит в узлах с meta map_art (GraveArt, Forest): их подхватывают
## системы карты (затухание у героя, силуэт, нормали, ветер), хотя локация —
## чужая сцена. Коллизия нового — ArtCollision (static_shapes.gd).

const GY := preload("res://tools/graveyard_stamps.gd")
const CHUNK := "res://Levels/graveyard/graveyard_location.tscn"
const PRISTINE := "res://reference_map_level/textures/src/graveyard_location_before_art.tscn.txt"
const TEX := "res://reference_map_level/textures/"
const ATLAS := TEX + "graveyard_hd.png"
const META := TEX + "graveyard_hd.json"
const FOREST_TEX := TEX + "forest_trees.png"
const FOREST_META := TEX + "forest_trees.json"
const YARDS := TEX + "town_yards_hd"
const HDP := TEX + "hd_props"
const MASK := "res://Levels/graveyard/ground_mask_location.res"
const STATIC_SHAPES := "res://Levels/static_shapes.gd"
const TS := 2.5
const T := 16.0

## Лунный сад (внутри ограды): сюда встаёт курган, остальное оттуда убирается
const GARDEN := Rect2(2434, 690, 316, 336)
const BARROW_FOOT := Vector2(2588, 1004)
## Склеп у дороги (тайлы кладки) — убирается
## Ворота южной ограды: центр прохода -> что ставить
const SOUTH_GATES := {1968: "w_gate", 1616: "w_sidegate"}
## Минимум между стволами после замены (кроны леса карты крупнее пиксельных)
const TREE_MIN_D := 30.0

## Надгробие вместо штампа: [основной вид, запасные]
const MARK := {
	"slab": ["m_small", ["m_sun", "m_rune", "m_cairn"]],
	"slab_tall": ["m_bauta", ["m_rune", "m_post"]],
	"grave_round": ["m_sun", ["m_small", "m_cairn"]],
	"grave_rip": ["m_rune", ["m_small", "m_bauta"]],
	"grave_cross": ["m_post", ["m_bauta", "m_rune"]],
	"grave_small": ["m_child", ["m_cairn", "m_small"]],
	"grave_block": ["m_cist", ["m_cairn"]],
	"broken_slab": ["m_broken", ["m_toppled"]],
	"broken_slab2": ["m_toppled", ["m_broken"]],
	"coffin_up": ["g_coffin", []],
	"statue": ["m_statue", []],
	"sarcophagus": ["g_sarcophagus", []],
	"pillar": ["m_idol", []],
	"pillar_broken": ["m_broken", []],
	"runestone": ["m_rune", []],
}
## Глубина коллизии у основания (px мира); ширина — по подножию картинки
const SOLID := {
	"m_small": 8, "m_bauta": 8, "m_sun": 8, "m_rune": 9, "m_post": 7, "m_cairn": 10, "m_cist": 14,
	"m_child": 6, "m_broken": 8, "m_toppled": 10, "m_statue": 12, "m_idol": 10,
	"g_sarcophagus": 22, "g_coffin": 8,
	"c_tent": 30, "c_leanto": 24, "c_tripod": 8, "c_tools": 10, "c_coffins": 22, "c_dryrack": 6,
	"c_order_tent": 34, "c_banner": 6, "c_weapons": 10, "c_barricade": 14,
	"w_pillar_l": 14, "w_pillar_r": 14, "w_sidegate": 0, "w_gate": 0, "wagon": 0, "g_ship": 0,
}

## Лес карты: варианты по виду старого дерева, с весами
const DARK := {"fir_0": 3, "fir_1": 3, "fir_tall_0": 2, "fir_tall_1": 2, "dead_big_0": 2, "dead_big_1": 1,
	"dead_broken_0": 2, "dead_broken_1": 1, "birch_weeping_0": 2, "birch_weeping_1": 2, "oak_0": 1}
const AUTUMN := {"maple_red_0": 3, "maple_red_1": 3, "birch_autumn_0": 2, "birch_autumn_1": 2}
const LONE := {"birch_weeping_0": 3, "birch_weeping_1": 3, "dead_big_0": 2, "dead_broken_0": 2,
	"dead_broken_1": 1, "oak_0": 1, "maple_red_0": 1}
const BUSH := {"bush_green_0": 3, "bush_green_1": 3, "bush_dead_0": 3, "bush_red_0": 1, "fern_0": 2, "bush_berry_0": 1}
const TUFT := {"tuft_0": 4, "tuft_1": 4, "fern_0": 1}

var write := false
var loc: Node2D
var meta := {}
var fmeta := {}
var tex: Texture2D
var _at := {}
var art: Node2D
var ground: Node2D
var forest: TileMapLayer
var fts: TileSet
var _fsrc := {}
var shapes: Array[Shape2D] = []
var xforms: Array[Transform2D] = []
## Занятые прямоугольники (для подбора мест): коллизия, основания предметов
var busy: Array[Rect2] = []
var feet: Array[Vector2] = []
var mask: Image
var stats := {}
var _n := 0


func run(do_write: bool) -> void:
	write = do_write
	if not _restore():
		return
	meta = _json(META)
	fmeta = _json(FOREST_META)
	tex = load(ATLAS)
	mask = (load(MASK) as Texture2D).get_image()
	mask.decompress()
	loc = (ResourceLoader.load(CHUNK, "", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_MAIN)
	_make_nodes()
	_collect_busy()
	_houses()
	_stamps()
	_batch()
	_decor()
	_fill_edges()
	_garden()
	_camp()
	_breakables()
	_shop()
	_bonfires()
	_ground()
	for s in art.get_children():
		var g := str(s.get_meta("gy", ""))
		if g in ["wagon", "c_tent", "c_leanto", "c_order_tent", "c_dryrack", "c_coffins", "c_tools", "c_weapons",
				"c_banner", "c_barricade", "w_gate", "w_sidegate", "barrow"]:
			_clear_front((s as Node2D).position, wpx(g), 150.0 if g == "wagon" else 120.0)
	_write_forest()
	_contact_shadows()
	_finish()
	var keys := stats.keys()
	keys.sort()
	for k in keys:
		print("[graveyard_art] %-26s %s" % [k, stats[k]])
	if not write:
		print("[graveyard_art] сухой прогон — сцена не записана")
		loc.free()
		return
	var ps := PackedScene.new()
	var err := ps.pack(loc)
	if err == OK:
		err = ResourceSaver.save(ps, CHUNK)
	print("[graveyard_art] записано: %s (%s)" % [CHUNK, error_string(err)])
	loc.free()


# ───────────────────────── копия до арта ─────────────────────────

func _restore() -> bool:
	var chunk_abs := ProjectSettings.globalize_path(CHUNK)
	var pr_abs := ProjectSettings.globalize_path(PRISTINE)
	if not FileAccess.file_exists(pr_abs):
		var src := FileAccess.get_file_as_bytes(chunk_abs)
		if src.is_empty() or src.get_string_from_utf8().contains("GraveArt"):
			push_error("graveyard_art: нет чистой копии, а сцена уже с артом")
			return false
		var f := FileAccess.open(pr_abs, FileAccess.WRITE)
		f.store_buffer(src)
		f.close()
		print("[graveyard_art] копия до арта: ", PRISTINE)
	if write:
		var b := FileAccess.get_file_as_bytes(pr_abs)
		var f2 := FileAccess.open(chunk_abs, FileAccess.WRITE)
		if f2 == null:
			push_error("graveyard_art: не открыть %s (открыт в редакторе?)" % CHUNK)
			return false
		f2.store_buffer(b)
		f2.close()
		var back := FileAccess.get_file_as_bytes(chunk_abs)
		if back != b:
			push_error("graveyard_art: сцена не восстановилась из копии")
			return false
	return true


func _json(path: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(path))


# ───────────────────────── узлы ─────────────────────────

func _make_nodes() -> void:
	for nm in ["GraveArt", "GraveGround", "Forest", "ArtCollision", "ContactShadows"]:
		var old := loc.get_node_or_null(nm)
		if old:
			loc.remove_child(old)
			old.free()
	ground = Node2D.new()
	ground.name = "GraveGround"
	ground.z_index = -17
	ground.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_add(ground, loc)
	loc.move_child(ground, loc.get_node("GroundDecor").get_index() + 1)
	art = Node2D.new()
	art.name = "GraveArt"
	art.y_sort_enabled = true
	art.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	art.set_meta("map_art", true)
	_add(art, loc)
	forest = TileMapLayer.new()
	forest.name = "Forest"
	forest.y_sort_enabled = true
	forest.scale = Vector2(0.5, 0.5)
	forest.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	forest.rendering_quadrant_size = 4
	forest.set_meta("map_art", true)
	fts = TileSet.new()
	fts.tile_size = Vector2i(32, 32)
	forest.tile_set = fts
	_add(forest, loc)


func _add(n: Node, parent: Node) -> void:
	parent.add_child(n, true)
	n.owner = loc


## Текстура предмета атласа кладбища (общая на все спрайты)
func _tex(name: String, sheet := "") -> AtlasTexture:
	var key := sheet + ":" + name
	if _at.has(key):
		return _at[key]
	var r: Array
	var at := AtlasTexture.new()
	if sheet == "":
		r = meta[name]
		at.atlas = tex
	else:
		var m := _json(sheet + ".json")
		r = m[name]
		at.atlas = load(sheet + ".png")
	at.region = Rect2(r[0], r[1], r[2], r[3])
	_at[key] = at
	return at


func _ts_of(sheet: String) -> float:
	return TS if sheet == "" or sheet == YARDS else 2.0


## Спрайт, стоящий основанием (низ картинки, середина) в foot
func spr(name: String, foot: Vector2, flip := false, parent: Node = null, sx := 1.0) -> Sprite2D:
	var at := _tex(name)
	var s := Sprite2D.new()
	s.name = "Gy_%s_%d" % [name, _n]
	_n += 1
	s.texture = at
	s.centered = false
	s.offset = Vector2(-at.region.size.x * 0.5, -at.region.size.y)
	s.scale = Vector2(sx / TS, 1.0 / TS)
	s.flip_h = flip
	s.position = foot
	s.set_meta("gy", name)
	_add(s, parent if parent else art)
	stats[name] = stats.get(name, 0) + 1
	if SOLID.get(name, 0) > 0:
		solid(foot, name, SOLID[name], sx, flip)
	feet.append(foot)
	return s


## Ширина картинки в px мира
func wpx(name: String) -> float:
	return float(meta[name][2]) / TS


func hpx(name: String) -> float:
	return float(meta[name][3]) / TS


## Коллизия у основания: по подножию картинки, глубина depth
func solid(foot: Vector2, name: String, depth: float, sx := 1.0, flip := false) -> void:
	var w := wpx(name) * sx
	var fa: float = meta[name][4]
	var fb: float = meta[name][5]
	if flip:
		var t := fa
		fa = 1.0 - fb
		fb = 1.0 - t
	var x0 := foot.x - w * 0.5 + w * fa + 2.0
	var x1 := foot.x - w * 0.5 + w * fb - 2.0
	if x1 - x0 < 6.0:
		x0 = foot.x - 3.0
		x1 = foot.x + 3.0
	add_rect(Rect2(x0, foot.y - depth, x1 - x0, depth))


func add_rect(r: Rect2) -> void:
	var sh := RectangleShape2D.new()
	sh.size = r.size
	shapes.append(sh)
	xforms.append(Transform2D(0.0, r.get_center()))
	busy.append(r)


# ───────────────────────── занятое место ─────────────────────────

func _collect_busy() -> void:
	for body_name in ["Colliders", "CollidersUpper"]:
		var b := loc.get_node_or_null(body_name)
		if b == null:
			continue
		for cs in b.get_children():
			if cs is CollisionShape2D and cs.shape is RectangleShape2D:
				var sz: Vector2 = (cs.shape as RectangleShape2D).size * cs.scale.abs()
				busy.append(Rect2(cs.position - sz * 0.5, sz))
	for ch in loc.get_children():
		if ch is StaticBody2D and ch.name not in ["Colliders", "CollidersUpper"]:
			busy.append(Rect2(ch.position - Vector2(20, 14), Vector2(40, 18)))
		elif ch.name.begins_with("Campfire") and ch is Node2D and not ch.name.begins_with("CampfireRings"):
			busy.append(Rect2(ch.position - Vector2(30, 24), Vector2(60, 40)))
		elif ch.name.begins_with("Enemy") or ch.name.begins_with("Loot") or ch.name.begins_with("Bonfire"):
			busy.append(Rect2(ch.position - Vector2(26, 26), Vector2(52, 52)))
	var shop := loc.get_node("Shop") as Node2D
	busy.append(Rect2(shop.position + Vector2(1000, -150), Vector2(330, 170)))


## Тропа/площадка на маске земли (8 px мира на тексель)
func on_path(p: Vector2) -> bool:
	var x := int(p.x / 8.0)
	var y := int(p.y / 8.0)
	if x < 0 or y < 0 or x >= mask.get_width() or y >= mask.get_height():
		return true
	return mask.get_pixel(x, y).r > 0.25


func free_at(r: Rect2, paths := true) -> bool:
	for b in busy:
		if b.intersects(r):
			return false
	if paths:
		for p in [r.position, r.end, Vector2(r.position.x, r.end.y), Vector2(r.end.x, r.position.y), r.get_center()]:
			if on_path(p):
				return false
	return true


## Ставит предмет поближе к want, где под ним свободно (спираль до rad px)
func place_free(name: String, want: Vector2, rad := 120.0, flip := false, paths := true) -> Sprite2D:
	var w := wpx(name)
	var d := maxf(float(SOLID.get(name, 10)), 10.0)
	var step := 8.0
	var r := 0.0
	while r <= rad:
		var n := maxi(1, int(TAU * r / step))
		for i in n:
			var a := TAU * i / n
			var p := (want + Vector2(cos(a), sin(a)) * r).round()
			var rect := Rect2(p.x - w * 0.5 - 4, p.y - d - 4, w + 8, d + 8)
			if free_at(rect, paths):
				return spr(name, p, flip)
		r += step
	stats["не нашлось места"] = stats.get("не нашлось места", []) + [name]
	return null


func _h(v: Vector2, salt := 0) -> int:
	return absi(hash(Vector3i(int(v.x), int(v.y), salt)))


func _pick(pool: Dictionary, v: Vector2, salt := 0) -> String:
	var total := 0
	for k in pool:
		total += pool[k]
	var x := _h(v, salt) % total
	for k in pool:
		x -= pool[k]
		if x < 0:
			return k
	return pool.keys()[0]


# ───────────────────────── штампы тайлов ─────────────────────────

func _stamps() -> void:
	var stamps := GY.find_stamps(loc)
	var trees := []
	for s in stamps:
		var kind: String = s.kind
		var foot: Vector2 = s.foot
		var in_garden := GARDEN.grow(8).has_point(foot)
		if MARK.has(kind):
			_erase(s)
			if in_garden:
				stats["убрано из сада"] = stats.get("убрано из сада", 0) + 1
				continue
			_marker(kind, foot)
		elif kind == "wall":
			_erase(s)
			stats["склеп (клетки)"] = stats.get("склеп (клетки)", 0) + s.cells.size()
		elif kind.begins_with("tree:") or kind in GY.TREES:
			_erase(s)
			if not in_garden:
				trees.append([kind, foot])
		elif kind in GY.BUSHES:
			_erase(s)
			if not in_garden:
				_tree(_pick(BUSH, foot), foot, false)
		elif kind in ["stump", "stump2"]:
			_erase(s)
			if not in_garden:
				_tree("stump_0", foot, false)
		elif kind == "rock_big":
			_erase(s)
			_tree("rocks_%d" % (_h(foot) % 2), foot, false)
	# Деревья: по одному, пропуская те, что ближе TREE_MIN_D к уже поставленному
	trees = trees.filter(func(t): return t != null)
	trees.sort_custom(func(a, b): return _h(a[1], 3) < _h(b[1], 3))
	var kept: Array[Vector2] = []
	for t in trees:
		var foot: Vector2 = t[1]
		var near := false
		for k in kept:
			if k.distance_to(foot) < TREE_MIN_D:
				near = true
				break
		if near:
			stats["деревья прорежены"] = stats.get("деревья прорежены", 0) + 1
			continue
		kept.append(foot)
		var kind: String = t[0]
		var v: String
		if kind == "tree:tree_autumn" or kind in ["oak1", "oak2", "oak3", "round_tree"]:
			v = _pick(AUTUMN, foot)
		elif kind in ["dead_tree", "twisted_tree"]:
			v = "dead_big_%d" % (_h(foot) % 2)
		elif kind == "birch":
			v = "birch_weeping_%d" % (_h(foot) % 2)
		elif kind in ["pine", "big_pine"]:
			v = "fir_%d" % (_h(foot) % 2)
		else:
			v = _pick(DARK if _forest_edge(foot) else LONE, foot)
		_tree(v, foot, true)


## Дерево на краю локации (лес), а не одиночное внутри участков
func _forest_edge(p: Vector2) -> bool:
	return p.x < 520 or p.x > 2700 or p.y < 260 or p.y > 1180 or (p.x < 760 and p.y < 640)


func _erase(s: Dictionary) -> void:
	var l := loc.get_node(String(s.layer)) as TileMapLayer
	for c in s.cells:
		l.erase_cell(c)


func _marker(kind: String, foot: Vector2) -> void:
	var m: Array = MARK[kind]
	var name: String = m[0]
	var alts: Array = m[1]
	if not alts.is_empty() and _h(foot, 1) % 10 < 3:
		name = alts[_h(foot, 2) % alts.size()]
	var flip := _h(foot, 5) % 2 == 0 and name not in ["m_statue", "m_idol"]
	spr(name, foot, flip)
	if name.begins_with("m_") and name not in ["m_statue", "m_idol", "m_cist", "m_cairn"]:
		_risen(foot)


## Перед камнем — могила: часть разрыта изнутри, часть свежая, часть старая
func _risen(foot: Vector2) -> void:
	var h := _h(foot, 7) % 100
	if h >= 62:
		return
	var name := "g_pit"
	if h < 18:
		name = "g_pit"
	elif h < 28:
		name = "g_pit_hand"
	elif h < 42:
		name = "g_mound"
	elif h < 54:
		name = "g_sunken"
	else:
		name = "g_pit_spade"
	var w := wpx(name) * 0.8
	var hh := hpx(name) * 0.8
	var d_foot := foot + Vector2(0, hh - 4)
	var rect := Rect2(d_foot.x - w * 0.5, d_foot.y - hh, w, hh)
	# не наезжать на соседние камни и тропы
	for f in feet:
		if f != foot and rect.grow(-4).has_point(f):
			return
	if on_path(rect.get_center()) or on_path(d_foot):
		return
	for b in busy:
		if b.intersects(rect.grow(-6)):
			return
	var s := spr(name, d_foot, _h(foot, 8) % 2 == 0, ground)
	s.scale *= 0.8
	feet.pop_back()
	if _h(foot, 9) % 5 == 0 and name in ["g_pit", "g_pit_hand"]:
		var b := spr("g_bones", d_foot + Vector2(w * 0.55, -6), false, ground)
		b.scale *= 0.7
		feet.pop_back()


# ───────────────────────── лес карты ─────────────────────────

func _fsource(v: String) -> int:
	if _fsrc.has(v):
		return _fsrc[v]
	var m: Dictionary = fmeta[v]
	var s := TileSetAtlasSource.new()
	s.texture = load(FOREST_TEX)
	s.set_meta("forest_variant", v)
	var rect := Rect2i(m["rect"][0], m["rect"][1], m["rect"][2], m["rect"][3])
	s.margins = rect.position
	s.texture_region_size = rect.size
	s.use_texture_padding = false
	var sid := fts.add_source(s)
	s.create_tile(Vector2i.ZERO)
	var origin := Vector2i(0, rect.size.y / 2 - int(m["base"]))
	s.get_tile_data(Vector2i.ZERO, 0).texture_origin = origin
	var a := s.create_alternative_tile(Vector2i.ZERO, 1)
	var td := s.get_tile_data(Vector2i.ZERO, a)
	td.flip_h = true
	td.texture_origin = origin
	_fsrc[v] = sid
	return sid


## Дерево/куст/пень леса карты основанием в foot (клетка 16 px)
## Клетки пишутся в слой в _finish (до того их можно убрать: _clear_front)
var ftrees := {}   # клетка -> [вариант, есть ли ствол, flip]


func _tree(v: String, foot: Vector2, trunk: bool) -> void:
	var c := Vector2i(floori(foot.x / T), floori(foot.y / T))
	if ftrees.has(c):
		return
	var tall := trunk and not v.begins_with("bush") and not v.begins_with("fern")
	ftrees[c] = [v, tall, _h(foot, 11) % 2]
	var base := Vector2(c) * T + Vector2(8, 8)
	if tall:
		busy.append(Rect2(base.x - 6, base.y - 6, 12, 9))
	elif v.begins_with("rocks"):
		busy.append(Rect2(base.x - 14, base.y - 8, 28, 10))


## Высокие деревья, чьи кроны закрыли бы предмет: основание ниже (южнее)
## его основания на 0..reach px и в его ширине ± 30 px
func _clear_front(foot: Vector2, w: float, reach := 130.0) -> void:
	for c in ftrees.keys():
		if not ftrees[c][1]:
			continue
		var p := Vector2(c) * T + Vector2(8, 8)
		if absf(p.x - foot.x) < w * 0.5 + 30.0 and p.y > foot.y - 10.0 and p.y < foot.y + reach:
			ftrees.erase(c)
			stats["кроны перед предметами"] = stats.get("кроны перед предметами", 0) + 1


## Кромка леса: там, где после прореживания проплешины, — ещё деревья
func _fill_edges() -> void:
	# север и восток; юг — поляна торговца и дорога, там не надо
	var bands := [Rect2(160, 24, 2860, 130), Rect2(2930, 140, 120, 1000)]
	var trunks: Array[Vector2] = []
	for c in ftrees:
		if ftrees[c][1]:
			trunks.append(Vector2(c) * T + Vector2(8, 8))
	var added := 0
	for band: Rect2 in bands:
		var y := band.position.y
		while y < band.end.y:
			var x := band.position.x
			while x < band.end.x:
				var p := Vector2(x, y) + Vector2(_h(Vector2(x, y), 41) % 24 - 12, _h(Vector2(x, y), 42) % 20 - 10)
				x += 46.0
				var near := false
				for t in trunks:
					if t.distance_squared_to(p) < 40.0 * 40.0:
						near = true
						break
				if near or on_path(p) or not free_at(Rect2(p.x - 10, p.y - 10, 20, 14), false):
					continue
				_tree(_pick(DARK, p, 43), p, true)
				trunks.append(p)
				added += 1
			y += 42.0
	stats["кромка леса: добавлено"] = added


func _write_forest() -> void:
	for c in ftrees:
		var t: Array = ftrees[c]
		var v: String = t[0]
		forest.set_cell(c, _fsource(v), Vector2i.ZERO, t[2])
		var k := "лес: " + v.rstrip("_0123456789")
		stats[k] = stats.get(k, 0) + 1
		var base := Vector2(c) * T + Vector2(8, 8)
		if t[1]:
			add_rect(Rect2(base.x - 6, base.y - 6, 12, 9))
		elif v.begins_with("rocks"):
			add_rect(Rect2(base.x - 14, base.y - 8, 28, 10))


# ───────────────────────── пачка спрайтов: ограды, кусты ─────────────────────────

func _batch() -> void:
	var b := loc.get_node("PropBatch")
	var items: PackedFloat32Array = b.get("items")
	var keep := PackedFloat32Array()
	var hrun := {}     # base_y -> [[x0, x1, style]]
	var vcol := {}     # x -> [y низа среза]
	var tents := []
	for i in range(0, items.size(), 11):
		var px := items[i]
		var py := items[i + 1]
		var sx := items[i + 2]
		var ox := items[i + 4]
		var rw := items[i + 8]
		var nm := GY.gp_name(Rect2(items[i + 6], items[i + 7], rw, items[i + 9]))
		var foot := Vector2(px, py)
		if nm.begins_with("stone_v"):
			var k := int(round(px))
			if not vcol.has(k):
				vcol[k] = []
			vcol[k].append(py)
		elif nm.begins_with("stone_") or nm.begins_with("pal_"):
			var k2 := int(round(py))
			if not hrun.has(k2):
				hrun[k2] = []
			hrun[k2].append([px + ox * sx, px + (ox + rw) * sx, "pal" if nm.begins_with("pal_") else "stone"])
		elif nm.begins_with("bush_"):
			if not GARDEN.grow(8).has_point(foot):
				_tree(_pick(BUSH, foot), foot, false)
		elif nm.begins_with("rock_"):
			_tree("rocks_%d" % (_h(foot) % 2), foot, false)
		elif nm in ["tent_white", "tent_red", "bedroll_white", "bedroll_red", "well"]:
			tents.append([nm, foot])
		else:
			for j in 11:
				keep.append(items[i + j])
	b.set("items", keep)
	stats["пачка: осталось"] = keep.size() / 11
	_fences(hrun, vcol)
	for t in tents:
		match t[0]:
			"tent_white": spr("c_tent", t[1])
			"bedroll_white": place_free("c_leanto", t[1], 60.0)
			"tent_red": spr("c_order_tent", t[1])
			"bedroll_red": place_free("c_weapons", t[1], 60.0)
			"well": _foreign("yard_well", TEX + "town_props_hd", t[1], 2.5, 12)
	stats["палатки/колодец"] = tents.map(func(t): return "%s@%s" % [t[0], t[1]])


## Предмет из атласа города (sheet без расширения, ts — текселей на px мира)
func _foreign(name: String, sheet: String, foot: Vector2, ts: float, depth: float) -> Sprite2D:
	var m := _json(sheet + ".json")
	var r: Array = m[name]
	var at := AtlasTexture.new()
	at.atlas = load(sheet + ".png")
	at.region = Rect2(r[0], r[1], r[2], r[3])
	var s := Sprite2D.new()
	s.name = "Gy_%s_%d" % [name, _n]
	_n += 1
	s.texture = at
	s.centered = false
	s.offset = Vector2(-r[2] * 0.5, -r[3])
	s.scale = Vector2.ONE / ts
	s.position = foot
	_add(s, art)
	if depth > 0:
		var w: float = r[2] / ts * 0.7
		add_rect(Rect2(foot.x - w * 0.5, foot.y - depth, w, depth))
	return s


func _fences(hrun: Dictionary, vcol: Dictionary) -> void:
	# Горизонтальные участки: секции одной линии, соседние (зазор < 6 px) — один участок
	var rows := []
	for y in hrun:
		var segs: Array = hrun[y]
		segs.sort_custom(func(a, b): return a[0] < b[0])
		var runs := []
		for s in segs:
			if not runs.is_empty() and s[0] - runs[runs.size() - 1][1] < 6.0:
				runs[runs.size() - 1][1] = maxf(runs[runs.size() - 1][1], s[1])
			else:
				runs.append([s[0], s[1], s[2]])
		rows.append([float(y), runs])
	var n_h := 0
	for row in rows:
		var y: float = row[0]
		var runs: Array = row[1]
		for r in runs:
			_wall_h(r[0], r[1], y)
			n_h += 1
		# проходы между участками одной линии
		for i in runs.size() - 1:
			var a: float = runs[i][1]
			var b: float = runs[i + 1][0]
			var gap := b - a
			if gap > 260.0:
				continue
			var mid := (a + b) * 0.5
			var gate := ""
			var south: bool = runs[i][2] == "pal"
			for gx in (SOUTH_GATES if south else {}):
				if absf(mid - gx) < 24.0:
					gate = SOUTH_GATES[gx]
			if gate != "":
				spr(gate, Vector2(mid, y + 1.0))
			else:
				spr("w_pillar_l", Vector2(a + 2.0, y + 1.0))
				spr("w_pillar_r", Vector2(b - 2.0, y + 1.0))
	stats["ограда: участков по горизонтали"] = n_h
	# Вертикальные: срезы stone_v по 16 px подряд в одном столбце
	var vr := []
	for x in vcol:
		var ys: Array = vcol[x]
		ys.sort()
		var start: float = ys[0]
		var prev: float = ys[0]
		for i in range(1, ys.size() + 1):
			if i == ys.size() or ys[i] - prev > 17.0:
				vr.append([float(x), start - T, prev])
				if i < ys.size():
					start = ys[i]
			if i < ys.size():
				prev = ys[i]
	var hsegs := []
	for row in rows:
		for r in row[1]:
			hsegs.append([r[0], r[1], row[0]])
	var sides := {"r": 0, "l": 0}
	var ends := 0
	for v in vr:
		var side := _side_of(v, hsegs, vr)
		sides[side] += 1
		var end := _open_end(v, hsegs)
		ends += int(end)
		_wall_v(v[0], v[1], v[2], side, end)
	stats["ограда: участков по вертикали"] = vr.size()
	stats["ограда: грань справа/слева, торцов"] = [sides.r, sides.l, ends]


## Горизонтальная каменная ограда x0..x1 с основанием y: секции w_front,
## изредка w_broken, все чуть растянуты ровно под длину
func _wall_h(x0: float, x1: float, y: float) -> void:
	var length := x1 - x0
	var nat := wpx("w_front")
	var n := maxi(1, int(round(length / nat)))
	var w := length / n
	for i in n:
		var foot := Vector2(x0 + w * (i + 0.5), y)
		var broken := n > 1 and _h(foot, 21) % 100 < 14
		var nm := "w_broken" if broken else "w_front"
		spr(nm, foot, _h(foot, 22) % 2 == 0, null, w / wpx(nm))


## Какой стороной стена показывает каменную грань (партия 3): грань видна
## внутрь участка. Стена, от которой фронтальная ограда уходит вправо, —
## левая стена участка, грань справа ("r"); уходит влево — грань слева ("l").
## Без фронтальной у концов — по ближайшей соседней вертикальной стене.
const CORNER_TOL := 26.0
func _side_of(v: Array, hsegs: Array, vr: Array) -> String:
	var cx: float = v[0]
	for h in hsegs:
		var y: float = h[2]
		if absf(y - v[1] - T) > CORNER_TOL and absf(y - v[2]) > CORNER_TOL:
			continue
		if absf(h[0] - cx) < CORNER_TOL:
			return "r"
		if absf(h[1] - cx) < CORNER_TOL:
			return "l"
	var best := INF
	var side := "r"
	for o in vr:
		if o == v or o[2] < v[1] or o[1] > v[2]:
			continue
		var d := absf(o[0] - cx)
		if d < best:
			best = d
			side = "r" if o[0] > cx else "l"
	return side


## Нижний конец стены не упирается во фронтальную ограду — нужен торец
func _open_end(v: Array, hsegs: Array) -> bool:
	if v[2] - v[1] < 70.0:
		return false
	for h in hsegs:
		if absf(h[2] - v[2]) < CORNER_TOL and v[0] > h[0] - CORNER_TOL and v[0] < h[1] + CORNER_TOL:
			return false
	return true


## Вертикальная ограда в столбце cx от y0 (верх) до y1 (низ): полоса
## w_side_r / w_side_l срезами по SLICE px, каждый сортируется по своему низу;
## у открытого нижнего конца — торец w_side_end
const SLICE := 32.0
var vruns := []   # [cx, y0, y1] вертикальных участков — для теней
func _wall_v(cx: float, y0: float, y1: float, side := "r", end := false) -> void:
	var nm := "w_side_" + side
	var r: Array = meta[nm]
	var strip_h := float(r[3]) / TS
	if end:
		spr("w_side_end", Vector2(cx, y1), side == "l")
		# торец сам рисует последний кусок стены; срезы — до его верха
		y1 -= hpx("w_side_end") - 6.0
	var y := y0
	var k := 0
	while y < y1 - 0.5:
		var hgt := minf(SLICE, y1 - y)
		var off := fmod((y - y0) + float(_h(Vector2(cx, y0), 31) % 40), strip_h - SLICE)
		var s := Sprite2D.new()
		s.name = "Gy_%s_%d" % [nm, _n]
		_n += 1
		s.texture = tex
		s.region_enabled = true
		s.region_rect = Rect2(r[0], r[1] + off * TS, r[2], hgt * TS)
		s.centered = false
		s.offset = Vector2(-r[2] * 0.5, -hgt * TS)
		s.scale = Vector2.ONE / TS
		s.position = Vector2(cx, y + hgt)
		s.set_meta("gy", nm)
		_add(s, art)
		y += hgt
		k += 1
	stats["w_side срезы"] = stats.get("w_side срезы", 0) + k
	vruns.append([cx, y0, y1])


# ───────────────────────── ростки → травяные кочки ─────────────────────────

func _decor() -> void:
	var b := loc.get_node("GroundDecor")
	var items: PackedFloat32Array = b.get("items")
	var keep := PackedFloat32Array()
	for i in range(0, items.size(), 11):
		var nm := GY.gp_name(Rect2(items[i + 6], items[i + 7], items[i + 8], items[i + 9]))
		var foot := Vector2(items[i], items[i + 1])
		if nm.begins_with("sprout_"):
			if not GARDEN.has_point(foot):
				_tree(_pick(TUFT, foot), foot, false)
		elif nm.begins_with("pebble_"):
			# пиксельные камешки старого листа: камни теперь в самой земле
			stats["камешки убраны"] = stats.get("камешки убраны", 0) + 1
		else:
			for j in 11:
				keep.append(items[i + j])
	b.set("items", keep)
	# Старые кольца костров — новые костровища (без огня: огонь свой у костра)
	var rings := loc.get_node_or_null("CampfireRings")
	if rings:
		loc.remove_child(rings)
		rings.free()
	for ch in loc.get_children():
		if ch.name.begins_with("Campfire") and ch is Node2D:
			spr("c_fire2" if _h(ch.position) % 2 == 0 else "c_fire", (ch as Node2D).position + Vector2(0, 12), false, ground)
			feet.pop_back()


# ───────────────────────── лунный сад → курган ─────────────────────────

func _garden() -> void:
	# всё, что осталось в саду из леса (кочки и т.п.)
	for c in ftrees.keys():
		var p := Vector2(c) * T + Vector2(8, 8)
		if GARDEN.has_point(p):
			ftrees.erase(c)
	spr("barrow", BARROW_FOOT)
	var w := wpx("barrow")
	var h := hpx("barrow")
	add_rect(Rect2(BARROW_FOOT.x - w * 0.44, BARROW_FOOT.y - h * 0.5, w * 0.88, h * 0.46))
	# над курганом в саду — каменный корабль и два стоячих камня по углам
	spr("g_ship", Vector2(2592, 790))
	spr("m_bauta", Vector2(2462, 730))
	spr("m_bauta", Vector2(2722, 730), true)
	# враг, стоявший на месте кургана, — в северной части сада, за курганом
	# (туда ведёт проход в западной ограде сада)
	var e := loc.get_node_or_null("Enemy6") as Node2D
	if e and GARDEN.has_point(e.position):
		e.position = Vector2(2680, 780)
		stats["Enemy6"] = e.position


# ───────────────────────── лагерь и застава ─────────────────────────

func _camp() -> void:
	# Лагерь могильщиков: три костра на северо-западе
	place_free("c_tools", Vector2(420, 170), 90.0)
	place_free("c_coffins", Vector2(470, 260), 110.0)
	place_free("c_dryrack", Vector2(560, 300), 110.0)
	place_free("c_coffins", Vector2(200, 470), 110.0, true)
	for i in 3:
		place_free("g_offering", Vector2(560 + i * 340, 520 + (i % 2) * 120), 120.0)
	# Застава ордена у дороги на юго-востоке
	place_free("c_banner", Vector2(2660, 1240), 80.0)
	place_free("c_weapons", Vector2(2690, 1330), 90.0)
	place_free("c_barricade", Vector2(2480, 1250), 120.0)
	place_free("c_banner", Vector2(2800, 1350), 80.0)


# ───────────────────────── разбиваемое и прочее ─────────────────────────

## Разбиваемые предметы (StaticBody2D с дочерним Sprite): новая картинка
const BREAK_ART := {
	"LogBench": ["l_bench", YARDS], "Woodpile": ["l_woodstack", YARDS], "Firewood": ["r_woodpile", YARDS],
	"Bucket": ["l_pots", YARDS], "Handcart": ["l_handcart", YARDS], "SackCart": ["r_sacks", YARDS],
	"PotStand": ["c_tripod", ""], "BannerRed": ["c_banner", ""],
	"Barrel": ["barrel@52x77", HDP], "BarrelSmall": ["barrel@48x71", HDP],
	"CrateStack": ["crates_stack@102x138", HDP],
	"Scythe": ["tools", TEX + "farm_props"],
}


func _breakables() -> void:
	for ch in loc.get_children():
		if not (ch is StaticBody2D) or ch.get_node_or_null("Sprite") == null:
			continue
		var base := String(ch.name).rstrip("0123456789")
		if not BREAK_ART.has(base):
			continue
		var spec: Array = BREAK_ART[base]
		var s := ch.get_node("Sprite") as Sprite2D
		var at: AtlasTexture = _tex(spec[0], spec[1])
		var ts := _ts_of(spec[1])
		# основание прежней картинки — низ, по центру
		var sz := Vector2(s.texture.get_width(), s.texture.get_height())
		var old_foot := s.position + (s.offset + (Vector2(0, sz.y * 0.5) if s.centered else Vector2(sz.x * 0.5, sz.y))) * s.scale
		s.texture = at
		s.centered = false
		s.offset = Vector2(-at.region.size.x * 0.5, -at.region.size.y)
		s.scale = Vector2.ONE / ts
		s.position = old_foot
		stats["разбиваемые: " + base] = stats.get("разбиваемые: " + base, 0) + 1


func _shop() -> void:
	var shop := loc.get_node("Shop") as Node2D
	var s := shop.get_node("Shop") as Sprite2D
	var foot := shop.position + s.position + Vector2(0, s.texture.get_height() * 0.5 * s.scale.y)
	# Сам спрайт остаётся (у него дочерний триггер магазина), только пустой
	s.texture = null
	var w := spr("wagon", foot + Vector2(0, 2))
	stats["фургон"] = w.position


const OATH := {
	"art_unlit": "res://Levels/bonfire/art/oath_stone_dormant.png",
	"art_lit": "res://Levels/bonfire/art/oath_stone_lit.png",
	"art_glow": "res://Levels/bonfire/art/oath_stone_glow.png",
}


func _bonfires() -> void:
	for nm in ["BonfireWest", "BonfireEast"]:
		var b := loc.get_node(nm)
		for k in OATH:
			b.set(k, load(OATH[k]))
		b.set("art_offset", Vector2(-126, -390))
		b.set("art_scale", 0.17)
		b.set("art_body_radius", 12.0)
		stats["камень клятвы"] = stats.get("камень клятвы", []) + [nm]


# ───────────────────────── земля ─────────────────────────

## Земля Хольмвика: трава и тропы из тех же плиток ground_layers, что у карты
## (reference_map_level/shaders/graveyard_ground.gdshader). Материал — свой
## файл; старые тайлы-пятна GroundDetail убираются.
const GROUND_SHADER := "res://reference_map_level/shaders/graveyard_ground.gdshader"
const GROUND_MAT := "res://reference_map_level/textures/terrain/graveyard_ground_material.tres"
const GROUND_LAYERS := "res://reference_map_level/textures/terrain/ground_layers.png"
const WEAR := "res://reference_map_level/textures/terrain/wear.res"
## Где травы больше (вокруг и позади домов смотрителя и могильщиков)
const GRASS_RECTS := [Rect2(790, -64, 620, 470), Rect2(2150, -64, 640, 480)]


func _ground() -> void:
	var surf := loc.get_node("GroundSurface") as Polygon2D
	var old := surf.material as ShaderMaterial
	var m := ShaderMaterial.new()
	m.shader = load(GROUND_SHADER)
	m.set_shader_parameter("ground_layers", load(GROUND_LAYERS))
	m.set_shader_parameter("mask_tex", old.get_shader_parameter("mask_tex"))
	m.set_shader_parameter("map_px", old.get_shader_parameter("map_px"))
	m.set_shader_parameter("wear_map", load(WEAR))
	m.set_shader_parameter("use_edge_mask", old.get_shader_parameter("use_edge_mask"))
	m.set_shader_parameter("edge_mask", old.get_shader_parameter("edge_mask"))
	m.set_shader_parameter("edge_mask_rect", old.get_shader_parameter("edge_mask_rect"))
	# у домов под локацией у карты голая земля — там травы больше
	m.set_shader_parameter("grass_rect_count", GRASS_RECTS.size())
	var gr := PackedVector4Array()
	for r: Rect2 in GRASS_RECTS:
		gr.append(Vector4(r.position.x, r.position.y, r.size.x, r.size.y))
	m.set_shader_parameter("grass_rects", gr)
	if write:
		var err := ResourceSaver.save(m, GROUND_MAT)
		stats["земля: материал"] = error_string(err)
		m = load(GROUND_MAT)
	surf.material = m
	surf.color = Color.WHITE
	# нормали и ветер карты находят землю по группе
	surf.add_to_group("hd_ground", true)
	var gd := loc.get_node_or_null("GroundDetail")
	if gd:
		stats["земля: пятен GroundDetail убрано"] = (gd as TileMapLayer).get_used_cells().size()
		loc.remove_child(gd)
		gd.free()


# ───────────────────────── контактные тени ─────────────────────────
## Как в Хольмвике (contact_shadows.gd): мягкое тёмное пятно у основания
## каждого предмета, чтобы камни, ограды и дома стояли на траве, а не
## лежали поверх неё. Под интерьерами (z -15), над землёй и ямами (z -17)
const SHADOWS := "res://reference_map_level/scripts/contact_shadows.gd"
const NO_SHADOW := ["w_side", "w_side_r", "w_side_l", "c_fire", "c_fire2", "c_banner"]


func _contact_shadows() -> void:
	var d := PackedFloat32Array()
	var n := {}
	for c in art.get_children():
		if not (c is Sprite2D):
			continue
		var s := c as Sprite2D
		var g := str(s.get_meta("gy", ""))
		var at := s.texture as AtlasTexture
		if g in NO_SHADOW or at == null:
			continue
		var w := at.region.size.x * absf(s.scale.x)
		var fa := 0.2
		var fb := 0.8
		if meta.has(g):
			fa = meta[g][4]
			fb = meta[g][5]
		var mid := (fa + fb) * 0.5 - 0.5
		var cx := s.position.x + w * (-mid if s.flip_h else mid)
		var hw := maxf(maxf(w * (fb - fa) * 0.9, w * 0.5), 10.0)
		var hh := clampf(hw * 0.45, 7.0, 28.0)
		var a := 0.55
		if g.begins_with("w_"):
			hh = 13.0
			a = 0.5
		elif g == "barrow" or g == "wagon":
			a = 0.62
		d.append_array([cx, s.position.y + hh * 0.1, hw, hh, a])
		var key := g.get_slice("_", 0) if g != "" else "город"
		n[key] = n.get(key, 0) + 1
	# вертикальные ограды: участок частыми мягкими пятнами вдоль основания
	var sw: float = float(meta["w_side_r"][2]) / TS
	for r in vruns:
		var y: float = r[1] + 10.0
		while y < r[2]:
			d.append_array([r[0] + 1.0, y, sw * 0.9, 18.0, 0.3])
			y += 22.0
			n["w_side"] = n.get("w_side", 0) + 1
	# дома: вдоль фасада
	for nm in ["RuinHouse", "Barn"]:
		var h := loc.get_node_or_null(nm) as Sprite2D
		if h == null or h.texture == null:
			continue
		var x0 := h.position.x + h.offset.x * h.scale.x
		var hw2 := h.texture.get_size().x * h.scale.x * 0.5
		d.append_array([x0 + hw2, h.position.y - 8.0, hw2 * 0.95, 22.0, 0.6])
		n["дом"] = n.get("дом", 0) + 1
	# лес: деревья и кусты (без кочек травы)
	for c in ftrees:
		var t: Array = ftrees[c]
		var v: String = t[0]
		if v.begins_with("tuft") or v.begins_with("fern"):
			continue
		var base := Vector2(c) * T + Vector2(8, 6)
		if t[1]:
			d.append_array([base.x, base.y, 18.0, 7.0, 0.34])
		else:
			d.append_array([base.x, base.y, 12.0, 5.0, 0.26])
		n["лес"] = n.get("лес", 0) + 1
	var node := MultiMeshInstance2D.new()
	node.name = "ContactShadows"
	node.set_script(load(SHADOWS))
	node.set("data", d)
	node.z_index = -16
	_add(node, loc)
	loc.move_child(node, art.get_index())
	stats["тени"] = n


func _finish() -> void:
	var body := StaticBody2D.new()
	body.name = "ArtCollision"
	body.set_script(load(STATIC_SHAPES))
	body.set("shapes", shapes)
	body.set("shape_transforms", xforms)
	_add(body, loc)
	stats["коллизия нового"] = shapes.size()
	stats["узлов GraveArt"] = art.get_child_count()
	stats["узлов GraveGround"] = ground.get_child_count()
	stats["клеток Forest"] = forest.get_used_cells().size()


# ───────────────────────── дома ─────────────────────────
## Одноэтажные дома (ART_PROMPTS_GRAVEYARD.md, партия 2). Снаружи — картинки
## атласа h_keeper / h_lodge вместо старых RuinHouse / Barn; внутри — один
## этаж, собранный tools/graveyard_houses.gd (комнаты, стены, мебель, свет
## лежат в graveyard_rooms.json). Второй этаж и лестница дома смотрителя
## убраны вместе с CollidersUpper.
const ROOMS_JSON := TEX + "graveyard_rooms.json"
## Где стояли старые дома (комнаты и корпус): их коллизия уходит из Colliders.
## Ограда справа от дома смотрителя (x 1340..1352) — снаружи прямоугольника
const OLD_HOUSES := [Rect2(850, 60, 492, 285), Rect2(2440, 160, 470, 262)]
const MOON := Color(0.62, 0.72, 0.95)

var _radial: GradientTexture2D


func _houses() -> void:
	var data := _json(ROOMS_JSON)
	var col := loc.get_node("Colliders")
	var removed := 0
	for cs in col.get_children():
		if not (cs is CollisionShape2D):
			continue
		for r: Rect2 in OLD_HOUSES:
			if r.has_point((cs as CollisionShape2D).position):
				col.remove_child(cs)
				cs.free()
				removed += 1
				break
	stats["дома: старой коллизии убрано"] = removed
	var up := loc.get_node_or_null("CollidersUpper")
	if up:
		stats["дома: коллизии 2-го этажа убрано"] = up.get_child_count()
		loc.remove_child(up)
		up.free()
	for key in data:
		_house_ext(data[key])
		_house_int(data[key])


## Дом снаружи: точка листа (левый низ фундамента) — в anchor мира
func _house_ext(h: Dictionary) -> void:
	var s := loc.get_node(h.exterior) as Sprite2D
	var m: Array = meta[h.item]
	var k: float = m[8]
	var crop := Vector2(m[6], m[7])
	s.texture = _tex(h.item)
	s.region_enabled = false
	s.centered = false
	s.flip_h = false
	s.offset = -(Vector2(h.anchor_x, h.foot_src) - crop) * k
	s.scale = Vector2(1.0 / TS, float(h.sy) / float(h.sx) / TS)
	s.position = Vector2(h.anchor[0], h.anchor[1])
	# материал даст окно прозрачности карты, нормали — normal_maps (map_art)
	s.material = null
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	s.set_meta("map_art", true)
	stats["дома: " + str(h.exterior)] = "%s %.0fx%.0f" % [h.item, m[2] / TS, m[3] / TS * float(h.sy) / float(h.sx)]


func _r(a: Array) -> Rect2:
	return Rect2(a[0], a[1], a[2], a[3])


## Дом внутри: один этаж Floor0 (как у генератора: Visuals/Rooms, Lights,
## оклюдеры стен), комнаты для house_interior.gd, коллизия — в ArtCollision
func _house_int(h: Dictionary) -> void:
	var root := loc.get_node(h.node) as Node2D
	for ch in root.get_children():
		if str(ch.name).begins_with("Floor"):
			root.remove_child(ch)
			ch.free()
	var f0 := Node2D.new()
	f0.name = "Floor0"
	_add(f0, root)
	root.move_child(f0, 0)
	var vis := Node2D.new()
	vis.name = "Visuals"
	_add(vis, f0)
	var spr := Sprite2D.new()
	spr.name = "Rooms"
	spr.texture = load(h.rooms_tex)
	spr.centered = false
	spr.position = Vector2(h.origin[0], h.origin[1])
	spr.scale = Vector2.ONE / float(h.ts)
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	# свой бит света: луна и облака (бит 1) под крышу не попадают
	spr.light_mask = 2
	_add(spr, vis)

	var lights := Node2D.new()
	lights.name = "Lights"
	_add(lights, f0)
	var occ_bit := 32
	for l in h.lights:
		var pl := PointLight2D.new()
		pl.name = "Moon%d" % lights.get_child_count()
		pl.texture = _radial_tex()
		pl.texture_scale = float(l[3]) * 2.0 / 256.0
		pl.position = Vector2(l[0], l[1])
		pl.color = MOON
		pl.energy = l[2]
		pl.blend_mode = Light2D.BLEND_MODE_ADD
		# интерьер и герой/враги (бит 1); стены — оклюдеры, наружу не светит
		pl.range_item_cull_mask = 3
		pl.shadow_enabled = true
		pl.shadow_item_cull_mask = 16 | occ_bit
		pl.shadow_filter = Light2D.SHADOW_FILTER_PCF13
		pl.shadow_filter_smooth = 3.0
		pl.shadow_color = Color(0, 0, 0, 0.25)
		_add(pl, lights)
		# копия без тени — только тело героя (слой 8)
		var bl := PointLight2D.new()
		bl.name = "BodyLight%d" % lights.get_child_count()
		bl.texture = pl.texture
		bl.texture_scale = pl.texture_scale * 1.3
		bl.position = pl.position
		bl.color = MOON
		bl.energy = pl.energy * 0.8
		bl.blend_mode = Light2D.BLEND_MODE_ADD
		bl.range_item_cull_mask = 8
		_add(bl, lights)
	var rooms: Array[Rect2] = []
	for a in h.rooms:
		rooms.append(_r(a))
	# рассеянный свет — «коробка» по каждой комнате, холодный и тусклый
	for wr: Rect2 in rooms:
		var bw := 64
		var bh := maxi(8, roundi(bw * wr.size.y / wr.size.x))
		var box := Image.create(bw, bh, false, Image.FORMAT_RGBA8)
		for y in bh:
			for x in bw:
				var e := minf(minf(x, bw - 1 - x) / 6.0, minf(y, bh - 1 - y) / 6.0)
				var v := smoothstep(0.0, 1.0, clampf(e, 0.0, 1.0))
				box.set_pixel(x, y, Color(v, v, v, v))
		var fl := PointLight2D.new()
		fl.name = "Fill%d" % lights.get_child_count()
		fl.texture = ImageTexture.create_from_image(box)
		fl.texture_scale = wr.size.x / bw
		fl.position = wr.get_center()
		fl.color = Color(0.58, 0.64, 0.78)
		fl.energy = h.fill
		fl.blend_mode = Light2D.BLEND_MODE_ADD
		fl.range_item_cull_mask = 11
		_add(fl, lights)
	var i := 0
	for a in h.walls:
		var wr := _r(a)
		var occ := LightOccluder2D.new()
		occ.name = "WallOccluder%d" % (i + 1)
		var poly := OccluderPolygon2D.new()
		poly.polygon = PackedVector2Array([wr.position, Vector2(wr.end.x, wr.position.y), wr.end, Vector2(wr.position.x, wr.end.y)])
		occ.occluder = poly
		occ.occluder_light_mask = occ_bit
		_add(occ, f0)
		add_rect(wr)
		i += 1
	for a in h.solids:
		add_rect(_r(a))
	root.set("rooms", rooms)
	root.set("stairs_rect", Rect2())
	stats["дома: " + str(h.node)] = "комнат %d, стен %d, твёрдого %d, света %d" % [rooms.size(), h.walls.size(), h.solids.size(), lights.get_child_count()]


func _radial_tex() -> GradientTexture2D:
	if _radial:
		return _radial
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.45), Color(1, 1, 1, 0)])
	_radial = GradientTexture2D.new()
	_radial.gradient = g
	_radial.fill = GradientTexture2D.FILL_RADIAL
	_radial.fill_from = Vector2(0.5, 0.5)
	_radial.fill_to = Vector2(0.5, 0.0)
	_radial.width = 256
	_radial.height = 256
	return _radial
