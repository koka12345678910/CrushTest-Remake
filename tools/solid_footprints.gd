extends SceneTree
## solid_footprints.gd — стены, дома и башни reference_map твёрдые целиком.
##
## Старая коллизия — узкая полоса у основания: герой с севера заходил в
## картинку стены или дома на полторы сотни px и пропадал за ней, а в боковые
## стены (wall_run) влезал до половины толщины. Здесь для каждой постройки по
## прозрачности картинки считается, где она стоит на земле, и твёрдым
## становится всё от основания почти до верха картинки: герой упирается в
## гребень стены или конёк крыши, за ними скрыты только ноги.
##
## Чтобы ничего не замуровать:
##   * арки ворот и свесы крыш (столбцы, не доходящие до земли) не трогаются;
##   * если за постройкой был проход, от него остаётся не меньше LANE;
##   * у врагов, добычи, костров и маркеров остаётся свободное место;
##   * потом заливка от старта героя сравнивается с прежней: там, где новая
##     коллизия отрезала кусок карты с чем-то нужным или большой двор, соседние
##     постройки ужимаются и проверка повторяется.
## Край карты закрыт по рамке камеры: за кадр герой не выйдет.
##
## Всё лежит одним телом SolidFootprints (Levels/static_shapes.gd) у корня.
##   godot --headless --path . -s res://tools/solid_footprints.gd [-- apply]
## Можно повторять (прежнее тело убирается). Запускать после правки домов и
## стен, потом — tools/bake_navmesh.gd.

const SCENE := "res://reference_map_level/reference_map.tscn"
const BODY := "SolidFootprints"
const CELL := 4.0
const AREA := Rect2(-3600, -900, 9700, 5400)
## Атласы построек: чьи картинки — целиком твёрдые
const SHEETS := ["town_walls_hd.png", "river_gate_hd.png", "town_houses6_hd.png", "town_houses_hd.png", "outpost_hd.png",
	"medieval_houses.png", "fort_port_art.png"]
## Из сборных атласов — по именам узлов
const NAMES := ["RBar_bar", "RGap_ac_burnt", "RGap_ac_crates", "RGap_ac_leanto", "RGap_ac_woodshed",
	"BO_ArenaWall", "BO_TempleGate", "BO_BaldrStatue", "Outpost_pal_", "Yard_b_coop", "Yard_b_leanto",
	"Yard_b_smokehouse", "Yard_storehouse"]
## Сколько верха картинки остаётся «воздухом»: ноги скрыты, тело видно
const HIDE_WALL := 14.0
const HIDE_HOUSE := 30.0
## Выше этого башня или крыша — просто высокая, за ней можно стоять
const MAX_DEPTH := 215.0
const DEBUG := []
const MIN_SIZE := Vector2(40, 56)
const LANE := 62.0
## Вокруг врагов, добычи и прочего свободно
const KEEP := 30.0
## Отрезанный кусок больше этого (px²) считается потерей; щель уже POCKET_WIDE
## целиком закрыта стеной перед ней — её не жалко
const POCKET := 26000.0
const POCKET_WIDE := 132
## Тело героя (Player.tscn): полуширина и рост
const HERO := Vector2(5, 22)

var _w := int(AREA.size.x / CELL)
var _h := int(AREA.size.y / CELL)
var _occ := PackedByteArray()
var _images := {}
var _report: Array[String] = []
var _failed := false


func _initialize() -> void:
	var apply := "apply" in OS.get_cmdline_user_args()
	var lvl: Node = (load(SCENE) as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_MAIN)
	var old := lvl.get_node_or_null(BODY)
	if old:
		lvl.remove_child(old)
		old.free()
	var inv := load("res://reference_map_level/scripts/invisible_collision.gd")
	# Невидимые упоры игра убирает сама — для счёта их тоже нет; в сцену это
	# не попадёт: считаем на второй копии
	var probe: Node = (load(SCENE) as PackedScene).instantiate()
	old = probe.get_node_or_null(BODY)
	if old:
		probe.remove_child(old)
		old.free()
	inv.apply(probe)
	_occ.resize(_w * _h)
	_raster_level(probe)
	var border := _border(lvl)
	for r in border:
		_fill_rect(_occ, r)
	var start := (_spawn(probe) + Vector2(0, HERO.y * 0.5))
	var before := _flood(_occ, start)
	var keep := _keep_points(probe)

	var items: Array = []
	for s in lvl.get_node("Objects").get_children():
		if s is Sprite2D:
			var it := _item(s as Sprite2D, before, keep)
			if not it.is_empty():
				items.append(it)
	_report.append("построек %d, точек, которые надо сохранить, %d" % [items.size(), keep.size()])

	for round in 7:
		var occ := _occ.duplicate()
		for it in items:
			_fill_item(occ, it)
		var after := _flood(occ, start)
		var lost := _lost(before, after, occ, keep)
		var shrunk := 0
		for l in lost:
			_report.append("  %s — %d px², %s" % [l["rect"], l["area"], l["names"]])
			var near: Rect2 = (l["rect"] as Rect2).grow(40.0)
			for it in items:
				if it["k"] > 0.0 and near.intersects(it["rect"]):
					it["k"] = it["k"] - 0.34 if it["k"] > 0.4 else 0.0
					shrunk += 1
		_report.append("проход %d: отрезано кусков %d, ужато построек %d" % [round, lost.size(), shrunk])
		if shrunk == 0:
			break

	var body := StaticBody2D.new()
	body.name = BODY
	body.set_script(load("res://Levels/static_shapes.gd"))
	var shapes: Array[Shape2D] = []
	var trs: Array[Transform2D] = []
	for it in items:
		for q in _quads(it):
			var sh := ConvexPolygonShape2D.new()
			var c: Vector2 = (q[0] + q[1] + q[2] + q[3]) * 0.25
			sh.points = PackedVector2Array([q[0] - c, q[1] - c, q[2] - c, q[3] - c])
			shapes.append(sh)
			trs.append(Transform2D(0.0, c))
	for r in border:
		var sh := RectangleShape2D.new()
		sh.size = r.size
		shapes.append(sh)
		trs.append(Transform2D(0.0, r.get_center()))
	body.set("shapes", shapes)
	body.set("shape_transforms", trs)
	lvl.add_child(body)
	lvl.move_child(body, lvl.get_node("RouteWalls").get_index() + 1)
	body.owner = lvl
	var low := items.filter(func(i): return i["k"] < 1.0)
	_report.append("фигур %d; ужаты: %s" % [shapes.size(), ", ".join(low.map(func(i): return "%s %.2f" % [i["name"], i["k"]]))])
	if apply:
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
		_report.append("сохранено: %s; дальше — tools/bake_navmesh.gd" % error_string(err))
		_failed = err != OK
	else:
		_report.append("проверка (сохранить: -- apply)")
	for r in _report:
		print("[solid_footprints] ", r)
	probe.free()
	lvl.free()
	quit(1 if _failed else 0)


func _spawn(lvl: Node) -> Vector2:
	var p := lvl.find_child("PlayerSpawn", true, false) as Node2D
	return _at(p, lvl)


func _at(n: Node, lvl: Node) -> Vector2:
	return _xf(n, lvl).origin


func _xf(n: Node, lvl: Node) -> Transform2D:
	var t := Transform2D.IDENTITY
	while n and n != lvl:
		if n is Node2D:
			t = (n as Node2D).transform * t
		n = n.get_parent()
	return t


## Рамка камеры героя — край мира
func _border(lvl: Node) -> Array[Rect2]:
	var r := Rect2(lvl.find_child("PlayerSpawn", true, false).get("camera_limits"))
	var t := 60.0
	var inside := Rect2(r.position + Vector2(6, 34), r.size - Vector2(12, 38))
	var o := inside.grow(t)
	return [
		Rect2(o.position, Vector2(o.size.x, t)), Rect2(o.position.x, inside.end.y, o.size.x, t),
		Rect2(o.position.x, inside.position.y, t, inside.size.y), Rect2(inside.end.x, inside.position.y, t, inside.size.y),
	]


func _keep_points(lvl: Node) -> Array:
	var out: Array = []
	for n in lvl.find_children("*", "Node2D", true, false):
		var file := String(n.scene_file_path)
		var script: Script = n.get_script()
		var sp := script.resource_path if script else ""
		var need := n is Marker2D or n is CharacterBody2D or n is Area2D or sp.contains("loot") or sp.contains("bonfire") \
				or file.contains("loot") or file.contains("bonfire") or file.contains("chest")
		# Метки Exit_* не используются ни одним скриптом
		if not need or _in_character(n) or String(n.name).begins_with("Exit_"):
			continue
		out.append([_at(n, lvl), String(n.name)])
	return out


## Хитбоксы и точки внутри самих врагов
func _in_character(n: Node) -> bool:
	var p := n.get_parent()
	while p:
		if p is CharacterBody2D:
			return true
		p = p.get_parent()
	return false


# ------------------------------------------------------------ постройки

func _item(s: Sprite2D, before: PackedByteArray, keep: Array) -> Dictionary:
	if not s.visible or s.z_index != 0 or s.rotation != 0.0 or s.flip_v or s.texture == null:
		return {}
	# В дом можно войти: свои стены ставит tools/house_interiors.gd
	if s.has_meta("enterable"):
		return {}
	var nm := String(s.name)
	var file := s.texture.resource_path.get_file()
	if not file in SHEETS and not NAMES.any(func(p): return nm.begins_with(p)):
		return {}
	if nm.begins_with("Fort") and nm in ["Fort3"]:
		return {}   # пирс
	var rect: Rect2 = s.transform * s.get_rect()
	if rect.size.x < MIN_SIZE.x or rect.size.y < MIN_SIZE.y:
		return {}
	var img := _image(s.texture)
	var r := Rect2i(s.region_rect) if s.region_enabled else Rect2i(Vector2i.ZERO, Vector2i(s.texture.get_size()))
	var sc := s.scale.abs()
	var side := nm.contains("wall_run") or nm.contains("_Run")
	var wall := side or file in ["town_walls_hd.png", "river_gate_hd.png"] or nm.begins_with("BO_") or nm.begins_with("Outpost_pal")
	# Столбцы по 8 px мира: верх и низ непрозрачного
	var cols: Array = []
	var lowest := -INF
	var x := 2.0
	while x < rect.size.x:
		var tx := int(x / sc.x)
		if s.flip_h:
			tx = r.size.x - 1 - tx
		tx = r.position.x + clampi(tx, 0, r.size.x - 1)
		var top := -1
		var bottom := -1
		for ty in range(0, r.size.y, 2):
			if img.get_pixel(tx, r.position.y + ty).a > 0.5:
				if top < 0:
					top = ty
				bottom = ty
		cols.append([rect.position.x + x, rect.position.y + top * sc.y if top >= 0 else INF,
				rect.position.y + (bottom + 1) * sc.y if bottom >= 0 else -INF])
		if bottom >= 0:
			lowest = maxf(lowest, rect.position.y + bottom * sc.y)
		x += 8.0
	var tol := clampf(rect.size.y * 0.14, 8.0, 30.0)
	var runs: Array = []
	var run: Array = []
	for c in cols:
		if c[2] >= lowest - tol:
			run.append(c)
		else:
			if run.size() >= 3:
				runs.append(run)
			run = []
	if run.size() >= 3:
		runs.append(run)
	if runs.is_empty():
		return {}
	# Верх твёрдого: сглаженный верх картинки + воздух, с запасом на проход
	var hide := 0.0 if side else (HIDE_WALL if wall else HIDE_HOUSE)
	for rn in runs:
		var tops: Array = []
		for i in rn.size():
			var t := -INF
			for j in range(maxi(i - 1, 0), mini(i + 2, rn.size())):
				t = maxf(t, rn[j][1])
			tops.append(t)
		for i in rn.size():
			var base: float = rn[i][2]
			tops[i] = maxf(float(tops[i]) + hide, base - (INF if side else MAX_DEPTH))
		if not side:
			# Проход бережём у домов; у стен за спиной его может и не быть —
			# отрезанное всё равно найдёт сверка заливок
			var lim: Array = []
			for i in rn.size():
				lim.append(tops[i] if wall else _lane_limit(rn[i][0], rn[i][2], tops[i], before))
			for i in rn.size():
				# Узкая бочка у стены не выгрызает в доме щель
				var win := lim.slice(maxi(i - 3, 0), i + 4)
				win.sort()
				tops[i] = _keep_limit(rn[i][0], rn[i][2], win[win.size() / 2], keep)
		for i in rn.size():
			rn[i] = [rn[i][0], minf(tops[i], rn[i][2] - 4.0), rn[i][2] - 2.0]
		if nm in DEBUG:
			print(nm, " ", rn)
	return {"name": nm, "rect": rect, "runs": runs, "k": 1.0, "side": side}


## Не выше, чем позволяет проход за постройкой
func _lane_limit(x: float, base: float, top: float, before: PackedByteArray) -> float:
	var y := base - 4.0
	# Своя старая коллизия у основания
	var gap := 0
	var solid := base
	while y > base - 70.0:
		if _solid(_occ, x, y):
			solid = y
			gap = 0
		else:
			gap += 1
			if gap > 4:
				break
		y -= CELL
	var out := top
	var walk := false
	y = solid - CELL
	while y > top - LANE:
		if _solid(_occ, x, y):
			if walk:
				out = maxf(out, y + LANE)
			break
		walk = walk or _solid(before, x, y)
		y -= CELL
	return minf(out, solid)


## Враг, добыча или костёр за постройкой остаются на свободном месте
func _keep_limit(x: float, base: float, top: float, keep: Array) -> float:
	for k in keep:
		var p: Vector2 = k[0]
		if absf(p.x - x) < KEEP and p.y < base - 6.0 and p.y > top - KEEP:
			top = maxf(top, p.y + KEEP)
	return top


## Четырёхугольники по ломаной верха (допуск 6 px)
func _quads(it: Dictionary) -> Array:
	var out: Array = []
	var k: float = it["k"]
	for rn in it["runs"]:
		var pts: Array[Vector2] = []
		var lows: Array[float] = []
		for c in rn:
			var depth: float = (c[2] - c[1]) * (1.0 if it["side"] else k)
			pts.append(Vector2(c[0], c[2] - depth))
			lows.append(c[2])
		pts[0].x -= 2.0
		pts[-1].x += 2.0
		var i := 0
		while i < pts.size() - 1:
			var j := i + 1
			while j + 1 < pts.size() and _flat(pts, lows, i, j + 1):
				j += 1
			var a := pts[i]
			var b := pts[j]
			if lows[i] - a.y > 5.0 or lows[j] - b.y > 5.0:
				out.append([a, b, Vector2(b.x, maxf(lows[j], b.y + 2.0)), Vector2(a.x, maxf(lows[i], a.y + 2.0))])
			i = j
	return out


func _flat(p: Array[Vector2], low: Array[float], i: int, j: int) -> bool:
	for m in range(i + 1, j):
		var t := (p[m].x - p[i].x) / (p[j].x - p[i].x)
		if absf(lerpf(p[i].y, p[j].y, t) - p[m].y) > 6.0 or absf(lerpf(low[i], low[j], t) - low[m]) > 4.0:
			return false
	return true


# ------------------------------------------------------------ сетка

func _idx(x: float, y: float) -> int:
	var cx := int((x - AREA.position.x) / CELL)
	var cy := int((y - AREA.position.y) / CELL)
	return -1 if cx < 0 or cy < 0 or cx >= _w or cy >= _h else cy * _w + cx


func _solid(a: PackedByteArray, x: float, y: float) -> bool:
	var i := _idx(x, y)
	return i >= 0 and a[i] != 0


func _fill_rect(a: PackedByteArray, r: Rect2) -> void:
	var x0 := clampi(int(round((r.position.x - AREA.position.x) / CELL)), 0, _w)
	var x1 := clampi(int(round((r.end.x - AREA.position.x) / CELL)), 0, _w)
	var y0 := clampi(int(round((r.position.y - AREA.position.y) / CELL)), 0, _h)
	var y1 := clampi(int(round((r.end.y - AREA.position.y) / CELL)), 0, _h)
	for y in range(y0, y1):
		for x in range(x0, x1):
			a[y * _w + x] = 1


func _fill_poly(a: PackedByteArray, pts: PackedVector2Array) -> void:
	var bb := Rect2(pts[0], Vector2.ZERO)
	for p in pts:
		bb = bb.expand(p)
	var y := floorf((bb.position.y - AREA.position.y) / CELL) * CELL + AREA.position.y + CELL * 0.5
	while y <= bb.end.y:
		# Пересечения строки с рёбрами
		var xs: Array[float] = []
		for i in pts.size():
			var p := pts[i]
			var q := pts[(i + 1) % pts.size()]
			if (p.y <= y) != (q.y <= y):
				xs.append(p.x + (y - p.y) / (q.y - p.y) * (q.x - p.x))
		xs.sort()
		for i in range(0, xs.size() - 1, 2):
			var x := floorf((xs[i] - AREA.position.x) / CELL) * CELL + AREA.position.x + CELL * 0.5
			while x <= xs[i + 1]:
				if x >= xs[i]:
					var k := _idx(x, y)
					if k >= 0:
						a[k] = 1
				x += CELL
		y += CELL


func _fill_item(a: PackedByteArray, it: Dictionary) -> void:
	for q in _quads(it):
		_fill_poly(a, PackedVector2Array(q))


func _outline(s: Shape2D) -> PackedVector2Array:
	if s is RectangleShape2D:
		var h := (s as RectangleShape2D).size * 0.5
		return PackedVector2Array([-h, Vector2(h.x, -h.y), h, Vector2(-h.x, h.y)])
	if s is ConvexPolygonShape2D:
		return (s as ConvexPolygonShape2D).points
	var rx := 0.0
	var ry := 0.0
	if s is CircleShape2D:
		rx = (s as CircleShape2D).radius
		ry = rx
	elif s is CapsuleShape2D:
		rx = (s as CapsuleShape2D).radius
		ry = (s as CapsuleShape2D).height * 0.5
	var out := PackedVector2Array()
	for i in 12:
		out.append(Vector2(cos(TAU * i / 12.0) * rx, sin(TAU * i / 12.0) * ry))
	return out


func _raster_level(lvl: Node) -> void:
	var n := 0
	for b in lvl.find_children("*", "StaticBody2D", true, false):
		var body := b as StaticBody2D
		if body.collision_layer & 1 == 0:
			continue
		var t := _xf(body, lvl)
		if "shapes" in body:
			for i in body.shapes.size():
				_fill_poly(_occ, (t * (body.shape_transforms[i] as Transform2D)) * _outline(body.shapes[i]))
				n += 1
		for c in body.get_children():
			if c is CollisionShape2D and not c.disabled and c.shape:
				_fill_poly(_occ, (t * c.transform) * _outline(c.shape))
				n += 1
			elif c is CollisionPolygon2D and not c.disabled:
				_fill_poly(_occ, (t * c.transform) * c.polygon)
				n += 1
	# Тайлы с коллизией
	for l in lvl.find_children("*", "TileMapLayer", true, false):
		var layer := l as TileMapLayer
		if not layer.collision_enabled or layer.tile_set == null or layer.tile_set.get_physics_layers_count() == 0:
			continue
		var t := _xf(layer, lvl)
		for c in layer.get_used_cells():
			var d := layer.get_cell_tile_data(c)
			if d == null:
				continue
			for i in d.get_collision_polygons_count(0):
				var pts := d.get_collision_polygon_points(0, i)
				_fill_poly(_occ, t.translated_local(layer.map_to_local(c)) * pts)
				n += 1
	_report.append("старых фигур %d" % n)


## Куда доходят ноги героя от точки start
func _flood(occ: PackedByteArray, start: Vector2) -> PackedByteArray:
	# Тело — прямоугольник над ступнями: сначала сужаем по x, потом по y
	var rx := int(ceil((HERO.x - CELL * 0.5) / CELL))
	var ry := int(HERO.y / CELL)
	var wide := occ.duplicate()
	for y in _h:
		var o := y * _w
		var last := -100
		for x in _w:
			if occ[o + x]:
				last = x
			if x - last <= rx:
				wide[o + x] = 1
		last = _w + 100
		for x in range(_w - 1, -1, -1):
			if occ[o + x]:
				last = x
			if last - x <= rx:
				wide[o + x] = 1
	var bad := wide.duplicate()
	for x in _w:
		var last := -100
		for y in _h:
			if wide[y * _w + x]:
				last = y
			if y - last <= ry:
				bad[y * _w + x] = 1
	var out := PackedByteArray()
	out.resize(_w * _h)
	var stack := PackedInt32Array()
	var s := _idx(start.x, start.y)
	for dy in range(-4, 5):
		for dx in range(-4, 5):
			var k := s + dy * _w + dx
			if not bad[k]:
				out[k] = 1
				stack.append(k)
	while not stack.is_empty():
		var k := stack[-1]
		stack.remove_at(stack.size() - 1)
		for d in [-1, 1, -_w, _w]:
			var n: int = k + d
			if n < 0 or n >= out.size() or out[n] or bad[n]:
				continue
			out[n] = 1
			stack.append(n)
	return out


## Куски, куда раньше доходили, а теперь нет (и место не занято постройкой)
func _lost(before: PackedByteArray, after: PackedByteArray, occ: PackedByteArray, keep: Array) -> Array:
	var seen := PackedByteArray()
	seen.resize(before.size())
	var out: Array = []
	var cell_keep := {}
	for k in keep:
		var i := _idx(k[0].x, k[0].y)
		if i >= 0:
			cell_keep[Vector2i(i % _w, i / _w) / 5] = k[1]
	for i in before.size():
		if seen[i] or not before[i] or after[i] or occ[i]:
			continue
		var stack := PackedInt32Array([i])
		seen[i] = 1
		var area := 0
		var a := Vector2i(i % _w, i / _w)
		var b := a
		var names := {}
		while not stack.is_empty():
			var k := stack[-1]
			stack.remove_at(stack.size() - 1)
			area += 1
			var c := Vector2i(k % _w, k / _w)
			a = a.min(c)
			b = b.max(c)
			if cell_keep.has(c / 5):
				names[cell_keep[c / 5]] = true
			for d in [-1, 1, -_w, _w]:
				var n: int = k + d
				if n < 0 or n >= before.size() or seen[n] or not before[n] or after[n] or occ[n]:
					continue
				seen[n] = 1
				stack.append(n)
		var px := area * CELL * CELL
		var size := (b - a + Vector2i.ONE) * int(CELL)
		if (px > POCKET and mini(size.x, size.y) > POCKET_WIDE) or (not names.is_empty() and px > 400.0):
			out.append({"rect": Rect2(AREA.position + Vector2(a) * CELL, Vector2(b - a + Vector2i.ONE) * CELL),
				"area": px, "names": names.keys()})
	return out


func _image(t: Texture2D) -> Image:
	if not _images.has(t):
		var img := t.get_image()
		if img.is_compressed():
			img = img.duplicate()
			img.decompress()
		_images[t] = img
	return _images[t]
