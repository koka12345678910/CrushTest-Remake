extends SceneTree
## Жилой квартал Хольмвика за восточной стеной (tools/holmvik_east_wall.gd):
## x 1960..3780, y 2600..3900. Стены с воротами на севере (туда приходит
## дорога от лестниц), кривые улицы и переулки, дома вразнобой, площадка с
## камнем клятвы, тропки, дворы, деревья, фонари. Расстановка случайная, но с
## постоянными зёрнами — повторный прогон даёт то же самое.
##
## Дома, фонари и предметы — копии тех, что уже стоят в городе (картинка,
## мета и коллизия). Своё помечено метой east_district; повторный запуск
## сначала удаляет прежнее и всё остальное внутри квартала (там раньше было
## поле боя — holmvik_approach.gd apply вернул бы его обратно, после него
## запустить этот шаг снова).
##   godot --headless --path . -s res://tools/holmvik_east_district.gd [-- apply]
## Потом tools/bake_navmesh.gd.

const SCENE := "res://reference_map_level/reference_map.tscn"
const TEX := "res://reference_map_level/textures/"
const WALL_META := TEX + "town_walls_hd.json"
const HOUSE_META := TEX + "town_houses6_hd.json"
const PATHS := TEX + "terrain/paths.res"
## Маска троп до поля боя — из неё берётся чистая земля квартала
const PATHS_CLEAN := TEX + "terrain/paths_pre_approach.res"
const COBBLE := TEX + "terrain/cobble_map.res"
const COBBLE_ORIG := TEX + "terrain/cobble_map_pre_district.res"
const WORLD := Rect2(-3520, -704, 9408, 5120)
const META := "east_district"
const TS := 2.5

const WEST := 1960.0
const EAST := 3780.0
const NORTH := 2600.0
const SOUTH := 3900.0
const GATE_X := 2470.0
## Всё внутри расчищается
const AREA := Rect2(1975, 2560, 1830, 1360)

## Виды домов (ключи атласа партии 6): фасадом к зрителю, задом, боком.
## Берутся те, образец которых уже стоит в городе
const FRONT := ["craft_house", "gallery_house", "stone_house", "longhouse", "cottage", "burnt_gallery", "burnt_gallery_b", "storehouse", "burnt_cottage", "merchant_gable"]
const BACK := ["cottage_back", "craft_house_back", "gallery_house_back", "longhouse_back", "storehouse_back", "merchant_gable_back", "burnt_cottage_back", "burnt_gallery_back"]
const SIDE := ["longhouse_side", "storehouse_side", "burnt_cottage_side", "burnt_gallery_side"]
const HOUSE_COUNT := 30
## Кривые улицы: [ломаная, ширина, доля брусчатки (0 — грунт)]. Косые отрезки
## держатся около 30° — под этот угол нарисованы будущие повёрнутые дома
const STREETS := [
	[[Vector2(2470, 2440), Vector2(2470, 2690), Vector2(2640, 2800), Vector2(2920, 2960), Vector2(3160, 2960), Vector2(3380, 3085), Vector2(3600, 3000), Vector2(3740, 3000)], 112.0, 0.65],
	[[Vector2(2420, 2760), Vector2(2240, 2870), Vector2(2030, 2850)], 86.0, 0.0],
	[[Vector2(2240, 2870), Vector2(2200, 3080), Vector2(2400, 3195), Vector2(2640, 3195), Vector2(2900, 3345), Vector2(3120, 3340), Vector2(3330, 3460), Vector2(3560, 3460), Vector2(3720, 3370)], 90.0, 0.45],
	[[Vector2(2920, 2960), Vector2(2840, 3140), Vector2(2640, 3195)], 66.0, 0.0],
	[[Vector2(2400, 3195), Vector2(2340, 3400), Vector2(2120, 3515)], 62.0, 0.0],
	[[Vector2(2340, 3400), Vector2(2600, 3550), Vector2(2830, 3545), Vector2(3040, 3620), Vector2(3380, 3610), Vector2(3560, 3460)], 70.0, 0.0],
	[[Vector2(3160, 2960), Vector2(3240, 2840), Vector2(3430, 2720), Vector2(3710, 2705)], 62.0, 0.0],
]
## Площадка у камня клятвы: без домов
const SQUARE := Vector2(2540, 2750)
const SQUARE_R := 155.0
const BONFIRE := Vector2(2590, 2735)
const LANTERN_STEP := 290.0
## Мелочь по дворам (имена предметов города): кучками у домов
const PROPS := ["yard_chopblock", "yard_rainbarrel", "cart_broken", "barrel", "barrels2", "crates_stack", "yard_well", "yard_laundry", "sacks", "yard_fishrack", "haystack", "bale_a", "wheelbarrow", "yard_pen", "yard_garden", "wagon", "bucket"]
const PROP_COUNT := 70
const TREE_COUNT := 17
## Виды растительности по началу имени: деревья и пни — со стволом (коллизия),
## кусты и трава — без. Крупные (oak_big, fir_tall) закрыли бы дома
const TREES := ["birch", "dead_broken", "dead_big", "fir_0", "fir_1", "stump", "log"]
const GREENERY := ["bush_dead", "bush_green", "bush_berry", "tuft", "fern"]
const GREENERY_COUNT := 60

var _lvl: Node
var _objects: Node
var _walls: Node
var _meta: Dictionary
var _wall_tex: Texture2D
var _shapes: Array
var _xf: Array
var _shadows: PackedFloat32Array
var _feet: Array[Rect2] = []
var _n := 0
## Занятые фонарями и мелочью места
var _blocked: Array[Rect2] = []


func _initialize() -> void:
	var apply := OS.get_cmdline_user_args().has("apply")
	_meta = JSON.parse_string(FileAccess.get_file_as_string(WALL_META))
	_lvl = (load(SCENE) as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_MAIN)
	_objects = _lvl.get_node("Objects")
	_walls = _lvl.get_node("Blockout/Walls")
	var col := _lvl.get_node("Collision")
	_shapes = col.get("shapes")
	_xf = col.get("shape_transforms")
	var shadows := _lvl.get_node("ContactShadows")
	_shadows = shadows.get("data")
	for c in _objects.get_children():
		if c is Sprite2D and (c as Sprite2D).texture and (c as Sprite2D).texture.resource_path.ends_with("town_walls_hd.png"):
			_wall_tex = (c as Sprite2D).texture
			break

	# Образцы берутся до расчистки: все они стоят в старом городе
	var houses := _house_templates()
	var lantern := _lantern_template()
	var light := _lvl.get_node_or_null("Night/Lantern28") as PointLight2D
	var props := _prop_templates()
	var trees := _tree_templates()

	_clear()
	_build_walls()
	_build_houses(houses)
	_build_bonfire()
	_build_lanterns(lantern, light)
	_build_props(props)
	_build_trees(trees)

	var col2 := _lvl.get_node("Collision")
	col2.set("shapes", _shapes)
	col2.set("shape_transforms", _xf)
	shadows.set("data", _shadows)
	print("[district] узлов добавлено %d, домов %d" % [_n, _feet.size()])
	if apply:
		var ps := PackedScene.new()
		var err := ps.pack(_lvl)
		if err == OK:
			err = ResourceSaver.save(ps, SCENE)
		print("[district] сцена (%s)" % error_string(err))
		if err == OK:
			_paint()
	else:
		print("[district] пробный прогон, для записи: -- apply")
	_lvl.free()
	quit()


func _clear() -> void:
	var gone := 0
	for path in ["Objects", "Blockout/Walls", "Night"]:
		for c in _lvl.get_node(path).get_children():
			if c.has_meta(META):
				c.get_parent().remove_child(c)
				c.free()
	# Поле боя внутри квартала
	for path in ["Objects", "BattleGround", "RouteDecals"]:
		var parent := _lvl.get_node_or_null(path)
		if parent == null:
			continue
		for c in parent.get_children():
			if c is Sprite2D and not c.has_meta("east_wall") and AREA.has_point((c as Node2D).position):
				parent.remove_child(c)
				c.free()
				gone += 1
	for path in ["Objects/Decor", "Objects/Wilds", "Objects/Ruins", "Objects/PurpleForest", "Grime", "SouthMarks"]:
		var tl := _lvl.get_node_or_null(path) as TileMapLayer
		if tl == null:
			continue
		for c in tl.get_used_cells():
			var p := tl.transform * tl.map_to_local(c)
			if path.begins_with("Objects/"):
				p = (tl.get_parent() as Node2D).transform * p
			if AREA.has_point(p):
				tl.erase_cell(c)
				gone += 1
	var ks: Array[Shape2D] = []
	var kx: Array[Transform2D] = []
	var cut := 0
	for i in _shapes.size():
		var s := _shapes[i] as RectangleShape2D
		if s and s.size.x < 600.0 and AREA.has_point((_xf[i] as Transform2D).origin):
			cut += 1
			continue
		ks.append(_shapes[i])
		kx.append(_xf[i])
	_shapes = ks
	_xf = kx
	var keep := PackedFloat32Array()
	for i in range(0, _shadows.size(), 5):
		if not AREA.has_point(Vector2(_shadows[i], _shadows[i + 1])):
			keep.append_array(_shadows.slice(i, i + 5))
	_shadows = keep
	print("[district] расчищено: спрайтов и тайлов %d, коллизий %d" % [gone, cut])


# ───────────────────────── стены ─────────────────────────

func _rect_of(key: String) -> Rect2:
	var r: Array = _meta[key]
	return Rect2(r[0], r[1], r[2], r[3])


func _wall_sprite(key: String, base: Vector2, flip := false) -> Sprite2D:
	var r := _rect_of(key)
	var s := Sprite2D.new()
	s.name = "ED_%s_%d_%d" % [key, int(base.x), int(base.y)]
	s.texture = _wall_tex
	s.region_enabled = true
	s.region_rect = r
	s.centered = false
	s.offset = Vector2(-r.size.x * 0.5, -r.size.y + 4.0)
	s.scale = Vector2.ONE / TS
	s.flip_h = flip
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	s.position = base
	_add(s)
	return s


func _add(s: Node) -> void:
	s.set_meta(META, true)
	_objects.add_child(s)
	s.owner = _lvl
	for d in s.find_children("*", "", true, false):
		d.owner = _lvl
	_n += 1


func _wall_rect(node_name: String, r: Rect2) -> void:
	var cs := CollisionShape2D.new()
	cs.name = node_name
	var sh := RectangleShape2D.new()
	sh.size = r.size
	cs.shape = sh
	cs.position = r.get_center()
	cs.set_meta(META, true)
	_walls.add_child(cs)
	cs.owner = _lvl


## Пролёты x0..x1 по основанию y, секции a/b внахлёст, контрфорсы на стыках
func _wall_row(x0: float, x1: float, y: float) -> void:
	var w := _rect_of("wall_tile").size.x / TS
	var stride := w * 0.96
	var n := maxi(1, roundi((x1 - x0 - w * 0.04) / stride))
	var k := (x1 - x0) / (n * stride + w * 0.04)
	var cx := x0
	for i in n:
		var key := "wall_tile" if (i + int(x0 / 97.0)) % 2 == 0 else "wall_tile_b"
		var s := _wall_sprite(key, Vector2(cx + w * k * 0.5, y + (i % 2)))
		s.scale.x *= k
		cx += stride * k
		if i < n - 1 and (i + 1) % 3 == 0:
			_wall_sprite("buttress", Vector2(cx, y + 6.0))
	_wall_rect("ED_Row_%d_%d" % [int(x0), int(y)], Rect2(x0, y - 14.0, x1 - x0, 14.0))


func _build_walls() -> void:
	var gate_w := _rect_of("gate_main").size.x / TS
	var pass_w: float = _meta.gate_pass
	var g0 := GATE_X - gate_w * 0.5
	var g1 := GATE_X + gate_w * 0.5
	_wall_row(WEST, g0 + 12.0, NORTH)
	_wall_row(g1 - 12.0, EAST, NORTH)
	_wall_sprite("gate_main", Vector2(GATE_X, NORTH + 4.0))
	_wall_rect("ED_Gate_L", Rect2(g0, NORTH - 46.0, GATE_X - pass_w * 0.5 - g0, 52.0))
	_wall_rect("ED_Gate_R", Rect2(GATE_X + pass_w * 0.5, NORTH - 46.0, g1 - GATE_X - pass_w * 0.5, 52.0))
	_wall_row(WEST, EAST, SOUTH)
	# Восточная боковая, грань внутрь квартала
	var run_h := _rect_of("wall_run").size.y / TS
	var y := SOUTH
	while y - run_h > NORTH:
		_wall_sprite("wall_run", Vector2(EAST, y), true)
		y -= run_h * 0.92
	_wall_sprite("wall_run", Vector2(EAST, NORTH + run_h), true)
	_wall_rect("ED_East", Rect2(EAST - 12.0, NORTH, 24.0, SOUTH - NORTH))
	var i := 0
	for t in [["tower_corner", Vector2(EAST, 2622)], ["tower_round", Vector2(EAST, 3270)], ["tower_corner", Vector2(EAST, 3905)]]:
		var base: Vector2 = t[1]
		_wall_sprite(t[0], base)
		_wall_rect("ED_Tower%d" % i, Rect2(base.x - 75.0, base.y - 56.0, 150.0, 56.0))
		i += 1


# ───────────────────────── дома ─────────────────────────

## Индекс прямоугольника коллизии в подножии спрайта (или -1)
func _foot_index(base: Vector2) -> int:
	for i in _shapes.size():
		var s := _shapes[i] as RectangleShape2D
		if s == null:
			continue
		var o: Vector2 = (_xf[i] as Transform2D).origin
		if absf(o.x - base.x) < 12.0 and absf(o.y + s.size.y * 0.5 - base.y) < 14.0 and s.size.x > 60.0:
			return i
	return -1


## вид -> [спрайт-образец, коллизия относительно основания]
func _house_templates() -> Dictionary:
	var meta: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(HOUSE_META))
	var out := {}
	for kind in FRONT + BACK + SIDE:
		if not meta.has(kind):
			continue
		var m = meta[kind]
		var r: Array = m.rect if m is Dictionary else m
		var want := Rect2(r[0], r[1], r[2], r[3])
		for c in _objects.get_children():
			if not (c is Sprite2D and c.has_meta("house")) or c.has_meta(META):
				continue
			var s := c as Sprite2D
			if s.texture == null or not s.texture.resource_path.ends_with("town_houses6_hd.png") or s.region_rect != want:
				continue
			var i := _foot_index(s.position)
			var size := s.region_rect.size * s.scale.abs()
			var foot := Rect2(-size.x * 0.42, -size.y * 0.35, size.x * 0.84, size.y * 0.35)
			if i >= 0:
				var sz: Vector2 = (_shapes[i] as RectangleShape2D).size
				foot = Rect2((_xf[i] as Transform2D).origin - sz * 0.5 - s.position, sz)
				out[kind] = [s, foot]
				break
			out[kind] = [s, foot]
	print("[district] образцов домов: %d (%s)" % [out.size(), ", ".join(out.keys())])
	return out


## Прямоугольник картинки при основании в at
func _sprite_box(s: Sprite2D, at: Vector2) -> Rect2:
	var size := s.region_rect.size * s.scale.abs()
	return Rect2(at.x - size.x * 0.5, at.y - size.y, size.x, size.y)


## Расстояние от точки до прямоугольника
func _rect_dist(r: Rect2, p: Vector2) -> float:
	return p.distance_to(p.clamp(r.position, r.end))


## Отрезки улиц: [a, b, полуширина]
func _segments() -> Array:
	var out := []
	for st in STREETS:
		var pts: Array = st[0]
		for i in range(1, pts.size()):
			out.append([pts[i - 1], pts[i], float(st[1]) * 0.5])
	return out


## Точки по оси улиц с шагом 10 px: [точка, полуширина]
func _axis_points() -> Array:
	var out := []
	for s in _segments():
		var n := maxi(1, int((s[0] as Vector2).distance_to(s[1]) / 10.0))
		for i in n + 1:
			out.append([(s[0] as Vector2).lerp(s[1], float(i) / n), s[2]])
	return out


func _area_of(r: Rect2) -> float:
	return maxf(r.size.x, 0.0) * maxf(r.size.y, 0.0)


## Влезает ли дом: [] — нет, иначе [прямоугольник основания, картинки]
func _fits(t: Array, base: Vector2, axis: Array, placed: Array) -> Array:
	var foot: Rect2 = t[1]
	foot.position += base
	var box := _sprite_box(t[0], base)
	if foot.position.x < 2012.0 or foot.end.x > 3728.0 or foot.position.y < 2630.0 or base.y > 3745.0:
		return []
	if box.position.y < 2470.0 or box.position.x < 1985.0 or box.end.x > 3755.0:
		return []
	if _rect_dist(foot, SQUARE) < SQUARE_R or _rect_dist(box, BONFIRE) < 30.0:
		return []
	var visible := box.grow_individual(-14.0, -box.size.y * 0.42, -14.0, 0.0)
	for a in axis:
		var p: Vector2 = a[0]
		if _rect_dist(foot, p) < float(a[1]) + 5.0 or visible.has_point(p):
			return []
	for h in placed:
		var of: Rect2 = h[0]
		var ob: Rect2 = h[1]
		if foot.grow(13.0).intersects(of.grow(13.0)):
			return []
		if _area_of(box.intersection(ob)) > 0.3 * minf(_area_of(box), _area_of(ob)):
			return []
		# Дом спереди не должен закрывать фасад дома за ним
		var back_box := box if of.end.y > foot.end.y else ob
		var front_box := ob if of.end.y > foot.end.y else box
		var low := back_box.grow_individual(0.0, -back_box.size.y * 0.5, 0.0, 0.0)
		if _area_of(front_box.intersection(low)) > 0.22 * _area_of(low):
			return []
	return [foot, box]


func _build_houses(tpl: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 90210
	var axis := _axis_points()
	var segs := _segments()
	var total := 0.0
	for s in segs:
		total += (s[0] as Vector2).distance_to(s[1])
	var front := FRONT.filter(func(k): return tpl.has(k))
	var back := BACK.filter(func(k): return tpl.has(k))
	var side := SIDE.filter(func(k): return tpl.has(k))
	var placed: Array = []      # [основание, картинка, вид, позиция]
	var used := {}
	for attempt in 40000:
		if placed.size() >= HOUSE_COUNT:
			break
		# Случайное место на улицах (по длине), дом — в сторону от неё
		var at := rng.randf() * total
		var seg: Array = segs[0]
		for s in segs:
			var len := (s[0] as Vector2).distance_to(s[1])
			if at <= len:
				seg = s
				break
			at -= len
		var a: Vector2 = seg[0]
		var b: Vector2 = seg[1]
		var p := a.lerp(b, rng.randf())
		var n := (b - a).normalized().orthogonal() * (1.0 if rng.randf() < 0.5 else -1.0)
		var pool: Array = front if n.y < -0.4 else (back if n.y > 0.4 else (side if not side.is_empty() and rng.randf() < 0.6 else front))
		if not side.is_empty() and rng.randf() < 0.14:
			pool = side
		# После половины попыток — и в глубине дворов, любым фасадом
		var deep := attempt > 20000
		var kind: String = pool[rng.randi() % pool.size()]
		# Один и тот же дом не повторяется рядом и не чаще остальных
		if int(used.get(kind, 0)) >= (2 if kind == "storehouse" else 3 + int(attempt / 15000.0)):
			continue
		var t: Array = tpl[kind]
		var foot: Rect2 = t[1]
		var extent := absf(n.x) * foot.size.x * 0.5 + absf(n.y) * foot.size.y * 0.5
		var gap := rng.randf_range(6.0, 190.0 if deep else 55.0)
		var center := p + n * (float(seg[2]) + extent + gap)
		var base := center - foot.get_center() + Vector2(rng.randf_range(-18.0, 18.0), rng.randf_range(-12.0, 12.0))
		var near := false
		for h in placed:
			if h[2] == kind and (h[3] as Vector2).distance_to(base) < 300.0:
				near = true
		if near:
			continue
		var fit := _fits(t, base, axis, placed)
		if fit.is_empty():
			continue
		var flip := rng.randf() < 0.5
		if kind.ends_with("_side"):
			flip = n.x < 0.0
		_house(t, base, flip)
		placed.append([fit[0], fit[1], kind, base])
		used[kind] = int(used.get(kind, 0)) + 1
	print("[district] домов: %d %s" % [placed.size(), used])


func _house(t: Array, base: Vector2, flip: bool) -> void:
	var src: Sprite2D = t[0]
	var s := src.duplicate() as Sprite2D
	s.name = "ED_House%d" % _feet.size()
	s.position = base
	s.flip_h = flip
	_add(s)
	var foot: Rect2 = t[1]
	if flip:
		foot.position.x = -foot.end.x
	foot.position += base
	var rs := RectangleShape2D.new()
	rs.size = foot.size
	_shapes.append(rs)
	_xf.append(Transform2D(0.0, foot.get_center()))
	_shadows.append_array(PackedFloat32Array([base.x, base.y - foot.size.y * 0.35, foot.size.x * 0.62, foot.size.y * 0.75, 0.45]))
	_feet.append(foot)


# ───────────────────────── фонари ─────────────────────────

func _lantern_template() -> Sprite2D:
	for c in _objects.get_children():
		if String(c.name).begins_with("TownLantern"):
			return c as Sprite2D
	return null


## Вдоль двух главных улиц, то с одной стороны, то с другой
func _build_lanterns(tpl: Sprite2D, light: PointLight2D) -> void:
	if tpl == null:
		return
	var n := 0
	var side := 1.0
	for st in [STREETS[0], STREETS[2]]:
		var pts: Array = st[0]
		var left := 150.0
		for i in range(1, pts.size()):
			var a: Vector2 = pts[i - 1]
			var b: Vector2 = pts[i]
			var len := a.distance_to(b)
			while left <= len:
				var p := a.lerp(b, left / len) + (b - a).normalized().orthogonal() * side * (float(st[1]) * 0.5 + 8.0)
				left += LANTERN_STEP
				side = -side
				var free := p.y > 2660.0 and p.x < 3720.0 and p.distance_to(BONFIRE) > 110.0
				for f in _feet:
					if f.grow(14.0).has_point(p):
						free = false
				if not free:
					continue
				var s := tpl.duplicate() as Sprite2D
				s.name = "ED_Lantern%d" % n
				s.position = p
				_add(s)
				if light:
					var l := light.duplicate() as PointLight2D
					l.name = "ED_Light%d" % n
					l.position = p + Vector2(11, -54)
					l.set_meta(META, true)
					_lvl.get_node("Night").add_child(l)
					l.owner = _lvl
				_blocked.append(Rect2(p - Vector2(24, 70), Vector2(48, 78)))
				n += 1
			left -= len


# ───────────────────────── дворы ─────────────────────────

func _prop_templates() -> Array:
	var seen := {}
	for c in _objects.get_children():
		if c is Sprite2D and c.has_meta("town_prop") and not c.has_meta(META):
			var nm := str(c.get_meta("town_prop")).get_slice("@", 0)
			if PROPS.has(nm) and not seen.has(nm):
				seen[nm] = c
	return seen.values()


## Мелочь кучками по 1–4 у стен и углов домов, чуть вразнобой
func _build_props(tpl: Array) -> void:
	if tpl.is_empty() or _feet.is_empty():
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 517
	var axis := _axis_points()
	var placed := 0
	for cluster in 400:
		if placed >= PROP_COUNT:
			break
		var f: Rect2 = _feet[rng.randi() % _feet.size()]
		var spot := Vector2(
			f.position.x - rng.randf_range(4.0, 60.0) if rng.randf() < 0.5 else f.end.x + rng.randf_range(4.0, 60.0),
			rng.randf_range(f.position.y - 20.0, f.end.y + 30.0))
		for i in rng.randi_range(1, 4):
			var src: Sprite2D = tpl[rng.randi() % tpl.size()]
			var p := spot + Vector2(rng.randf_range(-46.0, 46.0), rng.randf_range(-26.0, 26.0))
			var box := _sprite_box(src, p)
			var low := box.grow_individual(-3.0, -box.size.y * 0.5, -3.0, 0.0)
			if p.x < 2030.0 or p.x > 3715.0 or p.y < 2660.0 or p.y > 3700.0 or p.distance_to(BONFIRE) < 100.0:
				continue
			if _feet.any(func(o): return o.intersects(low)) or _blocked.any(func(o): return o.intersects(low)):
				continue
			if axis.any(func(a): return low.grow(float(a[1]) - 8.0).has_point(a[0])):
				continue
			var s := src.duplicate() as Sprite2D
			s.name = "ED_Prop%d" % placed
			s.position = p
			s.flip_h = rng.randf() < 0.5
			_add(s)
			var rs := RectangleShape2D.new()
			rs.size = Vector2(box.size.x * 0.65, minf(box.size.y * 0.3, 20.0))
			_shapes.append(rs)
			_xf.append(Transform2D(0.0, Vector2(p.x, p.y - rs.size.y * 0.5)))
			_shadows.append_array(PackedFloat32Array([p.x, p.y - 3.0, box.size.x * 0.5, 10.0, 0.4]))
			_blocked.append(low)
			placed += 1
	print("[district] мелочи по дворам: %d" % placed)


# ───────────────────────── деревья ─────────────────────────

## Деревья карты — клетки тайловых слоёв с меткой forest_variant: образцы
## [слой, источник, клетка атласа, вариант тайла], по одному на вид
func _tree_templates() -> Dictionary:
	var seen := {}
	for path in ["Objects/Wilds", "Objects/Decor", "Objects/Ruins"]:
		var tl := _lvl.get_node_or_null(path) as TileMapLayer
		if tl == null or tl.tile_set == null:
			continue
		for c in tl.get_used_cells():
			var sid := tl.get_cell_source_id(c)
			var src := tl.tile_set.get_source(sid)
			if src == null or not src.has_meta("forest_variant"):
				continue
			var v := String(src.get_meta("forest_variant"))
			if not seen.has(v):
				seen[v] = [tl, sid, tl.get_cell_atlas_coords(c), tl.get_cell_alternative_tile(c)]
	print("[district] виды деревьев: %s" % ", ".join(seen.keys()))
	return seen


func _build_trees(tpl: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	var axis := _axis_points()
	var trunks: Array[Vector2] = []
	_scatter(tpl, TREES, TREE_COUNT, 110.0, true, rng, axis, trunks)
	var n := trunks.size()
	_scatter(tpl, GREENERY, GREENERY_COUNT, 34.0, false, rng, axis, trunks)
	print("[district] деревьев и пней: %d, кустов и травы: %d" % [n, trunks.size() - n])


## solid — со стволом: коллизия и тень, подальше от фасадов (крона закрыла бы)
func _scatter(tpl: Dictionary, names: Array, count: int, apart: float, solid: bool,
		rng: RandomNumberGenerator, axis: Array, taken: Array[Vector2]) -> void:
	var pool: Array = []
	for v in tpl:
		if names.any(func(p): return (v as String).begins_with(p)):
			pool.append(tpl[v])
	if pool.is_empty():
		return
	var done := 0
	for attempt in 12000:
		if done >= count:
			break
		var p := Vector2(rng.randf_range(2030.0, 3720.0), rng.randf_range(2650.0, 3700.0))
		var t: Array = pool[rng.randi() % pool.size()]
		var tl: TileMapLayer = t[0]
		var to_world := (tl.get_parent() as Node2D).transform * tl.transform
		var cell := tl.local_to_map(to_world.affine_inverse() * p)
		var base := to_world * tl.map_to_local(cell)
		if tl.get_cell_source_id(cell) != -1 or base.distance_to(SQUARE) < SQUARE_R + (40.0 if solid else -20.0):
			continue
		if axis.any(func(a): return base.distance_to(a[0]) < float(a[1]) + (28.0 if solid else 4.0)):
			continue
		var clear := func(f: Rect2) -> bool:
			var r := f.grow_individual(55.0, 24.0, 55.0, 150.0) if solid else f.grow_individual(2.0, 0.0, 2.0, 26.0)
			return r.has_point(base)
		if _feet.any(clear):
			continue
		if taken.any(func(q): return q.distance_to(base) < apart) or _blocked.any(func(o): return o.grow(6.0).has_point(base)):
			continue
		tl.set_cell(cell, t[1], t[2], t[3])
		if solid:
			var rs := RectangleShape2D.new()
			rs.size = Vector2(22, 14)
			_shapes.append(rs)
			_xf.append(Transform2D(0.0, base + Vector2(0, -6)))
			_shadows.append_array(PackedFloat32Array([base.x, base.y - 4.0, 34.0, 15.0, 0.4]))
		taken.append(base)
		done += 1


# ───────────────────────── камень клятвы ─────────────────────────

## Копия камня у Нижних ворот — на площадке за северными воротами квартала. Имя
## узла постоянное: по нему сохранение помнит, что клятва принесена
func _build_bonfire() -> void:
	var src := _objects.get_node_or_null("BonfireGate")
	if src == null:
		return
	var b := src.duplicate() as Node2D
	b.name = "BonfireEast"
	b.position = BONFIRE
	b.set("bonfire_name", "Восточный квартал")
	_add(b)


# ───────────────────────── улицы ─────────────────────────

func _image(path: String) -> Image:
	var img := (load(path) as Texture2D).get_image()
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	return img


func _noise(seed_: int, size: float) -> FastNoiseLite:
	var n := FastNoiseLite.new()
	n.seed = seed_
	n.frequency = 1.0 / size
	return n


func _paint() -> void:
	if not FileAccess.file_exists(COBBLE_ORIG):
		ResourceSaver.save(ImageTexture.create_from_image(_image(COBBLE)), COBBLE_ORIG, ResourceSaver.FLAG_COMPRESS)
	var paths := _image(PATHS)
	var clean := _image(PATHS_CLEAN)
	var k := paths.get_width() / WORLD.size.x
	var a := Rect2i((AREA.position - WORLD.position) * k, AREA.size * k)
	paths.blit_rect(clean, a, a.position)
	var cobble := _image(COBBLE_ORIG)
	var ck := cobble.get_width() / WORLD.size.x
	var rng := RandomNumberGenerator.new()
	rng.seed = 6060
	var holes := _noise(71, 55.0)
	# Улицы: ширина и край гуляют; брусчатка местами выбита до грязи
	for st in STREETS:
		var pts: Array = st[0]
		for i in range(1, pts.size()):
			_brush(paths, k, pts[i - 1], pts[i], float(st[1]) * 0.5, 1.0, null, false)
			if st[2] > 0.0:
				_brush(cobble, ck, pts[i - 1], pts[i], float(st[1]) * 0.5 * float(st[2]), 1.0, holes, true)
	# Площадка у камня
	_brush(paths, k, SQUARE + Vector2(-70, 10), SQUARE + Vector2(60, -5), SQUARE_R * 0.7, 1.0, null, false)
	_brush(cobble, ck, SQUARE + Vector2(-60, 0), SQUARE + Vector2(30, 10), SQUARE_R * 0.45, 1.0, holes, true)
	# Тропки от домов к ближайшей улице, с изломом
	var segs := _segments()
	for f in _feet:
		var door := Vector2(f.get_center().x + rng.randf_range(-30.0, 30.0), f.end.y + 6.0)
		var best := Vector2.INF
		for s in segs:
			var q := Geometry2D.get_closest_point_to_segment(door, s[0], s[1])
			if q.distance_to(door) < best.distance_to(door):
				best = q
		if best.distance_to(door) > 280.0:
			continue
		var mid := door.lerp(best, 0.5) + Vector2(rng.randf_range(-42.0, 42.0), rng.randf_range(-24.0, 24.0))
		_brush(paths, k, door, mid, 15.0, 0.85, null, false)
		_brush(paths, k, mid, best, 15.0, 0.85, null, false)
	# Тропки напрямик через дворы и пятна грязи
	for i in 9:
		var p: Vector2 = _feet[rng.randi() % _feet.size()].get_center() + Vector2(0, 60)
		var q: Vector2 = _feet[rng.randi() % _feet.size()].get_center() + Vector2(0, 60)
		if p.distance_to(q) < 150.0 or p.distance_to(q) > 520.0:
			continue
		var mid := p.lerp(q, 0.5) + Vector2(rng.randf_range(-80.0, 80.0), rng.randf_range(-60.0, 60.0))
		_brush(paths, k, p, mid, 11.0, 0.7, null, false)
		_brush(paths, k, mid, q, 11.0, 0.7, null, false)
	for i in 40:
		var p := Vector2(rng.randf_range(2040.0, 3700.0), rng.randf_range(2660.0, 3700.0))
		_brush(paths, k, p, p + Vector2(rng.randf_range(-70.0, 70.0), rng.randf_range(-30.0, 30.0)), rng.randf_range(18.0, 52.0), rng.randf_range(0.5, 0.9), null, false)
	var e1 := ResourceSaver.save(ImageTexture.create_from_image(paths), PATHS)
	var e2 := ResourceSaver.save(ImageTexture.create_from_image(cobble), COBBLE, ResourceSaver.FLAG_COMPRESS)
	print("[district] улицы: тропы (%s), брусчатка (%s)" % [error_string(e1), error_string(e2)])


## Мазок по маске: капсула a–b с рваным краем и гуляющей шириной; holes —
## шум, где он низкий, краска пропускается (выбитые камни)
func _brush(img: Image, k: float, a: Vector2, b: Vector2, half: float, strength: float, holes: FastNoiseLite, cobble: bool) -> void:
	var edge := _noise(33, 60.0)
	var width := _noise(12, 190.0)
	var bb := Rect2(a, Vector2.ZERO).expand(b).grow(half * 1.5 + 40.0)
	for ty in range(maxi(int((bb.position.y - WORLD.position.y) * k), 0), mini(int((bb.end.y - WORLD.position.y) * k), img.get_height() - 1) + 1):
		for tx in range(maxi(int((bb.position.x - WORLD.position.x) * k), 0), mini(int((bb.end.x - WORLD.position.x) * k), img.get_width() - 1) + 1):
			var p := WORLD.position + Vector2(tx + 0.5, ty + 0.5) / k
			var h := half * (1.0 + 0.45 * width.get_noise_2d(p.x, p.y))
			var d := Geometry2D.get_closest_point_to_segment(p, a, b).distance_to(p) - h + edge.get_noise_2d(p.x, p.y) * minf(half * 0.45, 24.0)
			var v := (1.0 - smoothstep(-14.0, 14.0, d)) * strength
			if holes:
				v *= smoothstep(-0.34, -0.12, holes.get_noise_2d(p.x, p.y))
			if v <= 0.0:
				continue
			var c := img.get_pixel(tx, ty)
			c.r = maxf(c.r, v)
			if cobble:
				c.b = maxf(c.b, 0.5)
			img.set_pixel(tx, ty, c)
