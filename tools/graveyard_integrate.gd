extends SceneTree
## Кладбище — на главную карту (reference_map), на место выжженой земли
## в правом верхнем углу (за пропастью, слой PurpleGround «проклятый лес»).
##
## Что делает:
##   1. Собирает локацию Levels/graveyard/graveyard_location.tscn из отдельного
##      уровня Levels/level_graveyard.tscn: всё кладбище как есть (могилы, дома
##      с интерьерами, лагерь, торговец, костры, лут, все скелеты и их спавнер),
##      без того, что у карты своё: ночь, музыка, дождь, свет луны, цветокоррекция,
##      спавн героя, навмеш. Сам level_graveyard.tscn не трогается.
##   2. Прорубает в южной кромке леса кладбища проход (деревья, коллизия,
##      невидимая граница) и рисует туда тропу на маске земли — копия маски
##      лежит рядом с локацией, общая не меняется.
##   3. Убирает то, что кладбище накрывает у пропасти (деревья, коллизия, декор
##      над её клетками), — пропасть карты остаётся как была.
##   4. На карте: выжженая земля (PurpleGround) убрана целиком, проклятый оттенок
##      в маске зон обнулён; под прямоугольником кладбища — земля, деревья, руины,
##      заслоны старого маршрута, коллизия, контактные тени и свечение «босса»
##      карты убраны (кроме клеток у пропасти); тропа от прохода к лестнице у
##      старой дороги расчищена; локация вставлена в Objects (y-sort с героем).
##
## Запуск (сначала без записи — только отчёт):
##   godot --headless --path . -s res://tools/graveyard_integrate.gd -- dry
##   godot --headless --path . -s res://tools/graveyard_integrate.gd -- apply
## Потом (карта поменялась):
##   godot --headless --path . -s res://tools/cull_hidden_ground.gd
##   godot --headless --path . -s res://tools/bake_navmesh.gd -- res://reference_map_level/reference_map.tscn res://reference_map_level/navmesh.res
## Повторный apply не нужен и не задуман: локация уже стоит на карте.

const MAP := "res://reference_map_level/reference_map.tscn"
const SRC := "res://Levels/level_graveyard.tscn"
const CHUNK := "res://Levels/graveyard/graveyard_location.tscn"
const CHUNK_SCRIPT := "res://Levels/graveyard/graveyard_location.gd"
const MASK_SRC := "res://TileMap/ground/generated/ground_mask.res"
const MASK_OUT := "res://Levels/graveyard/ground_mask_location.res"
const ZONES := "res://reference_map_level/textures/terrain/zones.res"

## Где на карте левый верхний угол кладбища и его размер (мировые px)
const ORIGIN := Vector2(2900, -650)
const SIZE := Vector2(3072, 1536)

## Узлы уровня, которые у карты свои
const REMOVE := ["NightModulate", "MusicManager", "RainSplashSpawner", "RainSystem",
	"DirectionalLight2D", "AtmosphereGrade", "PlayerSpawn", "NavigationRegion2D", "Moonlight"]
## Клеток в тайловых слоях кладбища (W x H по 16 px)
const GRID := Vector2i(192, 96)
const TILE_OBJ := ["Objects1", "Objects2", "Objects3", "Objects4", "Objects5", "Objects6"]
const BATCHES := ["PropBatch", "GroundDecor", "CampfireRings"]

## Проход в южной кромке леса (координаты кладбища): от земляной площадки
## у телеги вниз, к краю локации
const GATE := Rect2(1280, 1330, 180, 240)
## Южная невидимая граница кладбища (Colliders/Shape109): режется под проход
const SOUTH_WALL := "Shape109"
const GATE_X := Vector2(1280, 1460)
## Тропа на маске земли: ось (x, y) сверху вниз и полуширина
const PATH_POINTS := [Vector2(1392, 1300), Vector2(1380, 1420), Vector2(1372, 1540), Vector2(1368, 1610)]
const PATH_HALF := 52.0

## Тропа на карте: от прохода до верха лестницы у старой дороги (~4240, 1280)
const ROAD := Rect2(4150, 870, 250, 420)
## Клетки земли и коллизию в этом радиусе от пропасти не трогаем
const CHASM_MARGIN := 40.0
## Где лежала выжженая земля — пепел в воздухе (Atmosphere/Ash*) там больше не нужен
const BURNT := Rect2(2880, -200, 1920, 1550)

## Край локации: земля кладбища растворяется в землю карты (маска краёв).
## Непрозрачность растёт от EDGE_FADE.x до EDGE_FADE.y px вглубь, край рвёт
## шум ±EDGE_NOISE; земля карты убирается только глубже KEEP_BAND px от края
## и дальше KEEP_CHASM от пропасти — под полупрозрачной кромкой она есть
const EDGE_FADE := Vector2(10, 90)
const EDGE_NOISE := 28.0
const KEEP_BAND := 128.0
const KEEP_CHASM := 72.0
const EDGE_TEXEL := 8
const EDGE_OUT := "res://Levels/graveyard/ground_edge_location.res"
## Земля кладбища — над землёй карты (та на z -20 раньше по дереву), под
## плоским декором кладбища (-19 и выше)
const SURFACE_Z := -20

const GROUND_LAYERS := ["FrameGround", "Ground", "GroundDetail", "Grime", "PurpleGround"]
const OBJECT_LAYERS := ["Objects/Decor", "Objects/PurpleForest", "Objects/Ruins", "Objects/Wilds"]

var apply := false
var rect := Rect2(ORIGIN, SIZE)
var _chasm := {}
const CG := 16.0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	apply = "apply" in args or "chunk" in args or "ground" in args
	var map: Node = (load(MAP) as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_MAIN)
	_build_chasm(map)
	# Перезапускаемые шаги поверх уже вставленной локации
	if "chunk" in args or "ground" in args:
		if "chunk" in args and _make_chunk() == null:
			quit(1)
			return
		if "ground" in args:
			_fix_ground(map)
		quit()
		return
	var chunk := _make_chunk()
	if chunk == null:
		quit(1)
		return
	_edit_map(map)
	if apply:
		_save_zones()
	print("[graveyard] %s" % ("ЗАПИСАНО" if apply else "сухой прогон — ничего не записано"))
	quit()


# ───────────────────────── пропасть ─────────────────────────

func _build_chasm(map: Node) -> void:
	for lname in ["Canyon", "Chasm"]:
		var l := map.get_node(lname) as TileMapLayer
		var half := Vector2(l.tile_set.tile_size) * l.scale * 0.5
		for c in l.get_used_cells():
			var p := l.transform * l.map_to_local(c)
			var a := ((p - half - Vector2.ONE * CHASM_MARGIN) / CG).floor()
			var b := ((p + half + Vector2.ONE * CHASM_MARGIN) / CG).floor()
			for y in range(int(a.y), int(b.y) + 1):
				for x in range(int(a.x), int(b.x) + 1):
					_chasm[Vector2i(x, y)] = true
	print("[graveyard] пропасть: %d ячеек по %d px (с отступом %d)" % [_chasm.size(), CG, CHASM_MARGIN])


func near_chasm(world: Vector2) -> bool:
	return _chasm.has(Vector2i((world / CG).floor()))


## То же с дополнительным запасом r px
func near_chasm_r(world: Vector2, r: float) -> bool:
	var k := int(ceil(r / CG))
	var c := Vector2i((world / CG).floor())
	for y in range(-k, k + 1):
		for x in range(-k, k + 1):
			if _chasm.has(c + Vector2i(x, y)):
				return true
	return false


## Насколько точка внутри прямоугольника кладбища (px до ближайшего края; <0 — снаружи)
func depth_in(world: Vector2) -> float:
	var p := world - rect.position
	return minf(minf(p.x, p.y), minf(rect.size.x - p.x, rect.size.y - p.y))


func _edge_mask() -> ImageTexture:
	var noise := FastNoiseLite.new()
	noise.seed = 71
	noise.frequency = 1.0 / 70.0
	var r0 := Vector2(-64, -64)
	var sz := (SIZE + Vector2(128, 128)) / EDGE_TEXEL
	var w := int(sz.x)
	var h := int(sz.y)
	var chasm := PackedFloat32Array()
	chasm.resize(w * h)
	for y in h:
		for x in w:
			var wp := ORIGIN + r0 + (Vector2(x, y) + Vector2(0.5, 0.5)) * EDGE_TEXEL
			chasm[y * w + x] = 1.0 if near_chasm(wp) else 0.0
	chasm = _blur(chasm, w, h, 3)
	var img := Image.create(w, h, false, Image.FORMAT_L8)
	for y in h:
		for x in w:
			var wp := ORIGIN + r0 + (Vector2(x, y) + Vector2(0.5, 0.5)) * EDGE_TEXEL
			var d := depth_in(wp) + noise.get_noise_2d(wp.x, wp.y) * EDGE_NOISE
			var a := smoothstep(EDGE_FADE.x, EDGE_FADE.y, d)
			a *= 1.0 - clampf(chasm[y * w + x] * 1.5, 0.0, 1.0)
			img.set_pixel(x, y, Color(a, a, a))
	return ImageTexture.create_from_image(img)


func _blur(f: PackedFloat32Array, w: int, h: int, r: int) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(w * h)
	for y in h:
		for x in w:
			var s := 0.0
			var n := 0
			for dy in range(-r, r + 1):
				for dx in range(-r, r + 1):
					var xx := clampi(x + dx, 0, w - 1)
					var yy := clampi(y + dy, 0, h - 1)
					s += f[yy * w + xx]
					n += 1
			out[y * w + x] = s / n
	return out


# ───────────────────────── локация ─────────────────────────

func _make_chunk() -> Node2D:
	var g := (load(SRC) as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_MAIN) as Node2D
	for n in REMOVE:
		var x := g.get_node_or_null(n)
		if x:
			g.remove_child(x)
			x.free()
		else:
			print("  ! нет узла ", n)
	g.name = "GraveyardLocation"
	g.set_script(load(CHUNK_SCRIPT))

	# Тайлы: деревья и могилы — штампы из нескольких клеток с одним основанием
	var cut_gate := 0
	var cut_chasm := 0
	var cut_edge := 0
	for lname in TILE_OBJ:
		var l := g.get_node(lname) as TileMapLayer
		var seen := {}
		for c in l.get_used_cells():
			if seen.has(c):
				continue
			var comp := _component(l, c, seen)
			var base := _base(l, c)
			var w := ORIGIN + base
			var in_gate := GATE.has_point(base)
			var in_chasm := near_chasm(w)
			# Штамп, срезанный краем карты кладбища (крона упёрлась в край) —
			# в большой карте это ровная «стрижка» леса по линейке
			var clipped := false
			for k in comp:
				if k.x <= 0 or k.y <= 0 or k.x >= GRID.x - 1 or k.y >= GRID.y - 1:
					clipped = true
					break
			if clipped:
				for k in comp:
					l.erase_cell(k)
				cut_edge += comp.size()
				continue
			if in_gate or in_chasm:
				for k in comp:
					l.erase_cell(k)
				if in_gate:
					cut_gate += comp.size()
				else:
					cut_chasm += comp.size()
	print("[graveyard] клеток объектов вырублено: проход %d, у пропасти %d, срезанных краем %d" % [cut_gate, cut_chasm, cut_edge])

	# Коллизия: проход и пропасть; южная граница — две части по краям прохода
	var col := g.get_node("Colliders")
	var removed := 0
	for ch in col.get_children():
		var cs := ch as CollisionShape2D
		if cs == null:
			continue
		if cs.name == SOUTH_WALL:
			var r := (cs.shape as RectangleShape2D)
			var y := cs.position.y
			var x0 := cs.position.x - r.size.x * 0.5
			var x1 := cs.position.x + r.size.x * 0.5
			_wall_part(col, g, "SouthWallW", x0, GATE_X.x, y, r.size.y)
			_wall_part(col, g, "SouthWallE", GATE_X.y, x1, y, r.size.y)
			col.remove_child(cs)
			cs.free()
			print("[graveyard] южная граница разрезана под проход x %d..%d" % [GATE_X.x, GATE_X.y])
			continue
		if GATE.has_point(cs.position) or near_chasm(ORIGIN + cs.position):
			col.remove_child(cs)
			cs.free()
			removed += 1
	print("[graveyard] фигур коллизии убрано: %d" % removed)

	# Пачки спрайтов (пропсы, плоский декор, кольца костров)
	for bname in BATCHES:
		var b := g.get_node_or_null(bname)
		if b == null:
			continue
		var items: PackedFloat32Array = b.items
		var keep := PackedFloat32Array()
		var drop := 0
		for i in range(0, items.size(), 11):
			var p := Vector2(items[i], items[i + 1]) + (b as Node2D).position
			if GATE.has_point(p) or near_chasm(ORIGIN + p):
				drop += 1
				continue
			keep.append_array(items.slice(i, i + 11))
		b.items = keep
		print("[graveyard] %s: убрано %d из %d" % [bname, drop, items.size() / 11])

	# Отдельные узлы (пропсы, костры, лут, враги): что попало в проход или пропасть
	for ch in g.get_children():
		if not (ch is Node2D) or ch is TileMapLayer or ch.name in BATCHES or ch.name == "Colliders":
			continue
		var p := (ch as Node2D).position
		if p == Vector2.ZERO:
			continue
		if GATE.has_point(p) or near_chasm(ORIGIN + p):
			var kind := "враг/лут/костёр" if (ch.scene_file_path != "" or ch.get_script() != null) else "пропс"
			print("  ! в проходе/у пропасти: %s (%s) @%s" % [ch.name, kind, p])
			if ch is StaticBody2D and ch.get_script() == null:
				g.remove_child(ch)
				ch.free()

	# Тропа на маске земли (своя копия маски)
	var surf := g.get_node("GroundSurface") as Polygon2D
	var mat := (surf.material as ShaderMaterial).duplicate() as ShaderMaterial
	var mask_tex := load(MASK_SRC) as Texture2D
	var img := mask_tex.get_image()
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	var map_px: Vector2 = mat.get_shader_parameter("map_px")
	var tx := map_px / Vector2(img.get_size())
	var painted := 0
	for y in img.get_height():
		for x in img.get_width():
			var p := (Vector2(x, y) + Vector2(0.5, 0.5)) * tx
			var d := _dist_to_path(p)
			var v := 1.0 - smoothstep(PATH_HALF - 18.0, PATH_HALF + 6.0, d)
			if v <= 0.0:
				continue
			var c := img.get_pixel(x, y)
			if v > c.r:
				c.r = v
				img.set_pixel(x, y, c)
				painted += 1
	print("[graveyard] маска земли %s, тексель %s px, тропа: %d текселей" % [img.get_size(), tx, painted])
	if apply:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(MASK_OUT.get_base_dir()))
		var err := ResourceSaver.save(ImageTexture.create_from_image(img), MASK_OUT, ResourceSaver.FLAG_COMPRESS)
		print("[graveyard] маска: ", error_string(err))
		mat.set_shader_parameter("mask_tex", load(MASK_OUT))
		var err2 := ResourceSaver.save(_edge_mask(), EDGE_OUT, ResourceSaver.FLAG_COMPRESS)
		print("[graveyard] маска краёв: ", error_string(err2))
		mat.set_shader_parameter("edge_mask", load(EDGE_OUT))
	mat.set_shader_parameter("use_edge_mask", true)
	mat.set_shader_parameter("edge_mask_rect", Vector4(-64, -64, SIZE.x + 128, SIZE.y + 128))
	surf.material = mat
	surf.z_index = SURFACE_Z

	if apply:
		var ps := PackedScene.new()
		var err := ps.pack(g)
		if err == OK:
			err = ResourceSaver.save(ps, CHUNK)
		print("[graveyard] локация %s: %s" % [CHUNK, error_string(err)])
		if err != OK:
			return null
	return g


func _wall_part(col: Node, owner_root: Node, nm: String, x0: float, x1: float, y: float, h: float) -> void:
	var s := RectangleShape2D.new()
	s.size = Vector2(x1 - x0, h)
	var cs := CollisionShape2D.new()
	cs.name = nm
	cs.shape = s
	cs.position = Vector2((x0 + x1) * 0.5, y)
	col.add_child(cs)
	cs.owner = owner_root


func _base(l: TileMapLayer, c: Vector2i) -> Vector2:
	var td := l.get_cell_tile_data(c)
	var oy := td.y_sort_origin if td else 0
	return l.transform * (l.map_to_local(c) + Vector2(0, oy))


## Клетки одного штампа: соседние по стороне, с тем же основанием
func _component(l: TileMapLayer, start: Vector2i, seen: Dictionary) -> Array[Vector2i]:
	var by := _base(l, start).y
	var out: Array[Vector2i] = []
	var stack: Array[Vector2i] = [start]
	seen[start] = true
	while not stack.is_empty():
		var c: Vector2i = stack.pop_back()
		out.append(c)
		for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var n: Vector2i = c + d
			if seen.has(n) or l.get_cell_source_id(n) == -1:
				continue
			if absf(_base(l, n).y - by) > 0.5:
				continue
			seen[n] = true
			stack.append(n)
	return out


func _dist_to_path(p: Vector2) -> float:
	var best := INF
	for i in PATH_POINTS.size() - 1:
		var a: Vector2 = PATH_POINTS[i]
		var b: Vector2 = PATH_POINTS[i + 1]
		var t := clampf((p - a).dot(b - a) / (b - a).length_squared(), 0.0, 1.0)
		best = minf(best, p.distance_to(a + (b - a) * t))
	# Неровный край, как у троп кладбища
	return best + sin(p.y * 0.045) * 6.0 + sin(p.y * 0.13 + 1.7) * 3.0


# ───────────────────────── карта ─────────────────────────

func _in_zone(w: Vector2) -> bool:
	return rect.has_point(w) or ROAD.has_point(w)


func _edit_map(map: Node) -> void:
	# Есть ли обычная земля там, где лежит выжженая (иначе после неё — дыра)
	var ground := map.get_node("Ground") as TileMapLayer
	var purple := map.get_node("PurpleGround") as TileMapLayer
	var holes := 0
	for c in purple.get_used_cells():
		var w := purple.transform * purple.map_to_local(c)
		if rect.has_point(w):
			continue
		if ground.get_cell_source_id(ground.local_to_map(ground.transform.affine_inverse() * w)) == -1:
			holes += 1
	print("[map] выжженая земля вне кладбища без обычной земли под ней: %d клеток" % holes)
	# Земля под кладбищем; выжженая — целиком
	for lname in GROUND_LAYERS:
		var l := map.get_node(lname) as TileMapLayer
		var n := 0
		for c in l.get_used_cells():
			var w := l.transform * l.map_to_local(c)
			if lname == "PurpleGround" or (depth_in(w) > KEEP_BAND and not near_chasm_r(w, KEEP_CHASM)):
				l.erase_cell(c)
				n += 1
		print("[map] %s: убрано клеток %d" % [lname, n])

	# Деревья, руины и пр. под кладбищем и на тропе
	for lname in OBJECT_LAYERS:
		var l := map.get_node(lname) as TileMapLayer
		var n := 0
		for c in l.get_used_cells():
			var w := l.transform * l.map_to_local(c)
			# Проклятый лес — часть выжженой земли: убирается весь
			if _in_zone(w) or lname == "Objects/PurpleForest":
				l.erase_cell(c)
				n += 1
		print("[map] %s: убрано %d" % [lname, n])

	# Коллизия одним телом (static_shapes.gd)
	var col := map.get_node("Collision")
	var shapes: Array = col.get("shapes")
	var trs: Array = col.get("shape_transforms")
	var ks: Array[Shape2D] = []
	var kt: Array[Transform2D] = []
	var dropped := 0
	for i in shapes.size():
		var t: Transform2D = trs[i]
		var w := (col as Node2D).transform * t.origin
		var s := shapes[i] as Shape2D
		var big := s is RectangleShape2D and ((s as RectangleShape2D).size.x > 200 or (s as RectangleShape2D).size.y > 200)
		if _in_zone(w) and not near_chasm(w):
			if big:
				print("  ! большая фигура в зоне — оставлена: %s %s" % [w, (s as RectangleShape2D).size])
			else:
				dropped += 1
				continue
		elif big and _rect_hits(w, (s as RectangleShape2D).size):
			# Глухой блок леса (восток карты), уходящий под кладбище: оставляем
			# только часть ниже южного края локации
			var sz := (s as RectangleShape2D).size
			var top := w.y - sz.y * 0.5
			var bottom := w.y + sz.y * 0.5
			var new_top := rect.end.y + 16.0
			if top < new_top and bottom > new_top + 32.0:
				var ns := RectangleShape2D.new()
				ns.size = Vector2(sz.x, bottom - new_top)
				s = ns
				t = Transform2D(0.0, (col as Node2D).transform.affine_inverse() * Vector2(w.x, (new_top + bottom) * 0.5))
				print("  ~ большая фигура %s %s обрезана: верх %d -> %d" % [w, sz, top, new_top])
			else:
				print("  ? большая фигура задевает кладбище: %s %s" % [w, sz])
		ks.append(s)
		kt.append(t)
	col.set("shapes", ks)
	col.set("shape_transforms", kt)
	print("[map] Collision: убрано фигур %d из %d" % [dropped, shapes.size()])
	for ch in col.get_children():
		if ch is CollisionPolygon2D:
			var pts: PackedVector2Array = ch.polygon
			var inside := 0
			for p in pts:
				if rect.has_point(p):
					inside += 1
			if inside > 0:
				print("  ? полигон %s: %d точек в кладбище из %d" % [ch.name, inside, pts.size()])

	# Стены блокаута и заслоны маршрута
	for bpath in ["Blockout/Walls", "RouteWalls"]:
		var body := map.get_node_or_null(bpath)
		if body == null:
			continue
		for ch in body.get_children():
			if not (ch is CollisionShape2D):
				continue
			var cs := ch as CollisionShape2D
			var w := (body as Node2D).global_transform * cs.position if body.is_inside_tree() else (body as Node2D).transform * cs.position
			var sz := (cs.shape as RectangleShape2D).size if cs.shape is RectangleShape2D else Vector2.ZERO
			if _in_zone(w) and bpath == "RouteWalls":
				print("  - заслон %s @%s" % [cs.name, w])
				body.remove_child(cs)
				cs.free()
			elif _rect_hits(w, sz):
				print("  ? %s/%s задевает кладбище: %s %s" % [bpath, cs.name, w, sz])

	# Отдельные объекты в Objects (заслоны с ящиками, камни и т.п.)
	var objs := map.get_node("Objects")
	for ch in objs.get_children():
		if ch is TileMapLayer or not (ch is Node2D):
			continue
		var w := (ch as Node2D).position
		if _in_zone(w):
			print("  - объект %s @%s" % [ch.name, w])
			objs.remove_child(ch)
			ch.free()

	# Свет и частицы выжженой земли
	for lpath in ["Night", "Atmosphere"]:
		var par := map.get_node(lpath)
		for ch in par.get_children():
			if not (ch is Node2D):
				continue
			var w := (ch as Node2D).position
			var burnt_fx: bool = lpath == "Atmosphere" and str(ch.name).begins_with("Ash") and BURNT.has_point(w)
			# Только под самим кладбищем: факелы у лестницы на тропе остаются
			if rect.has_point(w) or burnt_fx:
				print("  - %s/%s @%s" % [lpath, ch.name, w])
				par.remove_child(ch)
				ch.free()

	# Контактные тени
	var cshad := map.get_node("ContactShadows")
	var data: PackedFloat32Array = cshad.get("data")
	var kd := PackedFloat32Array()
	var sd := 0
	for i in range(0, data.size(), 5):
		if _in_zone(Vector2(data[i], data[i + 1])):
			sd += 1
			continue
		kd.append_array(data.slice(i, i + 5))
	cshad.set("data", kd)
	print("[map] контактных теней убрано: %d" % sd)

	# Большие спрайты корня карты поверх земли кладбища
	for ch in map.get_children():
		if ch is Sprite2D and (ch as Sprite2D).texture:
			var s := ch as Sprite2D
			var r := Rect2(s.position, s.texture.get_size() * s.scale)
			if s.centered:
				r.position -= r.size * 0.5
			if r.intersects(rect):
				print("  ? спрайт %s %s пересекает кладбище" % [s.name, r])

	# Локация
	var loc := (load(CHUNK) as PackedScene) if apply else null
	if loc:
		var old := objs.get_node_or_null("Graveyard")
		if old:
			print("  ! Objects/Graveyard уже есть — карта не тронута")
			return
		var inst := loc.instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE) as Node2D
		inst.name = "Graveyard"
		inst.position = ORIGIN
		objs.add_child(inst)
		inst.owner = map
		var ps := PackedScene.new()
		var err := ps.pack(map)
		if err == OK:
			err = ResourceSaver.save(ps, MAP)
		print("[map] сохранено: ", error_string(err))


func _rect_hits(center: Vector2, size: Vector2) -> bool:
	return Rect2(center - size * 0.5, size).intersects(rect)


func _save_zones() -> void:
	var tex := load(ZONES) as Texture2D
	var img := tex.get_image()
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	var n := 0
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			if c.g > 0.0:
				c.g = 0.0
				img.set_pixel(x, y, c)
				n += 1
	var err := ResourceSaver.save(ImageTexture.create_from_image(img), ZONES)
	print("[map] zones.res: проклятый оттенок снят с %d текселей (%s)" % [n, error_string(err)])


# ───────────────────────── земля вокруг (шаг ground) ─────────────────────────
## Под фиолетовым слоем у карты лежали старые «пепельные» тайлы Ground —
## без оттенка они так и читаются как выжженая земля. Они заменяются травой
## с уступа у пропасти (повтором блока), сажа (Grime) убирается. Старая тропа
## от лестницы к маркеру «босса» (теперь упирается в лес кладбища) стирается
## с маски троп, новая ведёт от прохода кладбища к лестнице.
## Где была выжженая земля — по маске зон ДО интеграции: перед запуском
##   git show HEAD:reference_map_level/textures/terrain/zones.res > tools/_tmp_zones_head.res

const HEAD_ZONES := "res://tools/_tmp_zones_head.res"
const WORLD := Rect2(-3520, -704, 9408, 5120)
const PATHS_TEX := "res://reference_map_level/textures/terrain/paths.res"
const WEAR_TEX := "res://reference_map_level/textures/terrain/wear.res"
const HEAD_WEAR := "res://tools/_tmp_wear_head.res"
## Образец травы — уступ между пропастью и бывшей выжженой землёй
const GRASS_REF := Rect2(3120, 895, 520, 130)
## Новая тропа: от прохода кладбища к верху лестницы у старой дороги
const NEW_PATH := [Vector2(4300, 860), Vector2(4284, 990), Vector2(4258, 1140), Vector2(4240, 1296)]
const NEW_PATH_HW := 22.0
const NEW_PATH_EDGE := 28.0
## Гребень скального уступа над дорогой: старую тропу стираем только выше него
const RIDGE_A := Vector2(3396, 1030)
const RIDGE_B := Vector2(4158, 1263)
const STAIRS_TOP := Vector2(4240, 1290)


func _ridge_y(x: float) -> float:
	if x >= RIDGE_B.x:
		return 1240.0
	return RIDGE_A.y + (x - RIDGE_A.x) * (RIDGE_B.y - RIDGE_A.y) / (RIDGE_B.x - RIDGE_A.x)


func _fix_ground(map: Node) -> void:
	var zt := load(HEAD_ZONES) as Texture2D
	if zt == null:
		push_error("нет %s (см. шапку шага)" % HEAD_ZONES)
		return
	var zimg := zt.get_image()
	if zimg.is_compressed():
		zimg.decompress()
	var zpx := WORLD.size.x / zimg.get_width()
	var was_purple := func(w: Vector2) -> bool:
		var t := ((w - WORLD.position) / zpx).floor()
		if t.x < 0 or t.y < 0 or t.x >= zimg.get_width() or t.y >= zimg.get_height():
			return false
		return zimg.get_pixel(int(t.x), int(t.y)).g > 0.25

	# Трава вместо пепла
	var ground := map.get_node("Ground") as TileMapLayer
	var ref := {}
	var rmin := Vector2i(1 << 20, 1 << 20)
	var rmax := Vector2i(-(1 << 20), -(1 << 20))
	for c in ground.get_used_cells():
		if GRASS_REF.has_point(ground.transform * ground.map_to_local(c)):
			ref[c] = [ground.get_cell_source_id(c), ground.get_cell_atlas_coords(c), ground.get_cell_alternative_tile(c)]
			rmin = rmin.min(c)
			rmax = rmax.max(c)
	var rs := rmax - rmin + Vector2i.ONE
	print("[ground] образец травы: %d клеток, блок %s" % [ref.size(), rs])
	var n := 0
	for c in ground.get_used_cells():
		var w := ground.transform * ground.map_to_local(c)
		if depth_in(w) > KEEP_BAND or not was_purple.call(w) or near_chasm_r(w, 24.0) or GRASS_REF.has_point(w):
			continue
		var rc := rmin + Vector2i(posmod(c.x - rmin.x, rs.x), posmod(c.y - rmin.y, rs.y))
		if ref.has(rc):
			var t: Array = ref[rc]
			ground.set_cell(c, t[0], t[1], t[2])
			n += 1
	print("[ground] пепел -> трава: %d клеток" % n)
	var grime := map.get_node("Grime") as TileMapLayer
	var g := 0
	for c in grime.get_used_cells():
		if was_purple.call(grime.transform * grime.map_to_local(c)):
			grime.erase_cell(c)
			g += 1
	print("[ground] сажа: убрано %d" % g)

	# Тропы
	var ptex := load(PATHS_TEX) as Texture2D
	var pimg := ptex.get_image()
	if pimg.is_compressed():
		pimg.decompress()
	pimg.convert(Image.FORMAT_RGBA8)
	var ppx := WORLD.size.x / pimg.get_width()
	var cleared := 0
	var x0 := int((2880.0 - WORLD.position.x) / ppx)
	var x1 := int((4900.0 - WORLD.position.x) / ppx)
	var y0 := int((rect.end.y - 40.0 - WORLD.position.y) / ppx)
	var y1 := int((1320.0 - WORLD.position.y) / ppx)
	for ty in range(y0, y1):
		for tx in range(x0, x1):
			var p := WORLD.position + (Vector2(tx, ty) + Vector2(0.5, 0.5)) * ppx
			if not was_purple.call(p) or p.y > _ridge_y(p.x) - 10.0 or p.distance_to(STAIRS_TOP) < 60.0:
				continue
			var c := pimg.get_pixel(tx, ty)
			if c.r > 0.0:
				c.r = 0.0
				pimg.set_pixel(tx, ty, c)
				cleared += 1
	var painted := 0
	for i in range(1, NEW_PATH.size()):
		var a: Vector2 = NEW_PATH[i - 1]
		var b: Vector2 = NEW_PATH[i]
		var reach := NEW_PATH_HW + NEW_PATH_EDGE
		for ty in range(int((minf(a.y, b.y) - reach - WORLD.position.y) / ppx), int((maxf(a.y, b.y) + reach - WORLD.position.y) / ppx) + 1):
			for tx in range(int((minf(a.x, b.x) - reach - WORLD.position.x) / ppx), int((maxf(a.x, b.x) + reach - WORLD.position.x) / ppx) + 1):
				var p := WORLD.position + (Vector2(tx, ty) + Vector2(0.5, 0.5)) * ppx
				var d := Geometry2D.get_closest_point_to_segment(p, a, b).distance_to(p)
				d += sin(p.y * 0.05) * 3.0
				var v := clampf(1.0 - (d - NEW_PATH_HW) / NEW_PATH_EDGE, 0.0, 1.0)
				var c := pimg.get_pixel(tx, ty)
				if v > c.r:
					c.r = v
					pimg.set_pixel(tx, ty, c)
					painted += 1
	var perr := ResourceSaver.save(ImageTexture.create_from_image(pimg), PATHS_TEX, ResourceSaver.FLAG_COMPRESS)
	print("[ground] тропы: стёрто %d, нарисовано %d текселей (%s)" % [cleared, painted, error_string(perr)])

	# Пятна травы: шейдер земли (terrain_ground: g = (n1 - 0.5) * 2.4 + 0.62 ...)
	# рвёт траву крупными плешами по шуму n1 = G wear.res. Под фиолетовым слоем
	# плеши не было видно, без него низкий шум читается как пепелище. Там, где
	# была выжженая земля, шум поднимается (пестрота остаётся), край — по
	# старой силе зоны, без ступеньки. Считаем от wear.res ДО интеграции:
	#   git show HEAD:reference_map_level/textures/terrain/wear.res > tools/_tmp_wear_head.res
	var wtex := load(HEAD_WEAR) as Texture2D
	if wtex == null:
		push_error("нет %s (см. выше)" % HEAD_WEAR)
		return
	var wimg := wtex.get_image()
	if wimg.is_compressed():
		wimg.decompress()
	wimg.convert(Image.FORMAT_RGBA8)
	var wpx := WORLD.size.x / wimg.get_width()
	var raised := 0
	for ty in wimg.get_height():
		for tx in wimg.get_width():
			var p := WORLD.position + (Vector2(tx, ty) + Vector2(0.5, 0.5)) * wpx
			if p.x < 2800.0 or p.x > 4900.0 or p.y < -300.0 or p.y > 1340.0:
				continue
			var zt2 := ((p - WORLD.position) / zpx).floor()
			var k := clampf(zimg.get_pixel(int(zt2.x), int(zt2.y)).g * 1.6, 0.0, 1.0)
			if k <= 0.0:
				continue
			var c := wimg.get_pixel(tx, ty)
			c.g = lerpf(c.g, 0.55 + c.g * 0.35, k)
			c.r = lerpf(c.r, 0.0, k)
			wimg.set_pixel(tx, ty, c)
			raised += 1
	var werr := ResourceSaver.save(ImageTexture.create_from_image(wimg), WEAR_TEX, ResourceSaver.FLAG_COMPRESS)
	print("[ground] шум травы поднят: %d текселей (%s)" % [raised, error_string(werr)])

	var ps := PackedScene.new()
	var err := ps.pack(map)
	if err == OK:
		err = ResourceSaver.save(ps, MAP)
	print("[ground] карта: ", error_string(err))
