extends SceneTree
## map_fix.gd — разовые правки reference_map после обхода карты
## (tools/walk_audit.gd): камера не показывает пустоту справа, враги не стоят в
## стенах. Список правок растёт по секциям ниже; всё можно повторять.
##   godot --headless --path . -s res://tools/map_fix.gd [-- apply]
## Порядок: temple_court → map_fix → solid_footprints → bake_navmesh.

const SCENE := "res://reference_map_level/reference_map.tscn"
## Земля кончается на x = 5888 — рамка камеры не шире
const CAMERA := Rect2i(-3008, -690, 8880, 5090)
## Враги, которых накрыла новая коллизия: узел → место
const MOVE := {
	"Objects/Order_TempleGate_Arcane1": Vector2(1432, 1330),
}

## Срезанные концы городских стен закрывают башни: [основание, масштаб, отражение].
## Основание — на 20 px ниже верха боковой стены, как у прочих углов
const TOWERS := [
	[Vector2(1990, -468), 1.0, false],
	[Vector2(1986, -56), 0.62, false],
	[Vector2(1966, 1908), 0.85, true],   # угол у водяной арки, см. river_chasm_full.gd
]
## Бледная полоса скальных плиток за южным краем пропасти
const PALE_STRIP := Rect2(3500, 2146, 600, 72)
const META := "map_fix"
## Юго-западная улица: прямоугольники старого леса лежали поперёк мостовой.
## Теперь они начинаются за крышами южного ряда домов, а до x = STREET_W — лес
const STREET_S := 2300.0
const STREET_W := -2890.0
## Заглушка в левой арке форта: там нарисован открытый проход
const ARCH_PLUG := "RouteWalls/Gap2160_944"
const TRUNK := Vector2(16, 12)
## Упавшая статуя на арене: твёрдой была только её середина
const STATUE := Rect2(846, 975, 108, 45)
## Старая коллизия шире того, что нарисовано: [прямоугольник, что вместо него].
## Пустой второй прямоугольник — убрать совсем
const OVERSIZED := [
	[Rect2(-896, 176, 112, 48), Rect2(-854, 172, 28, 16)],     # сухое дерево
	[Rect2(-2768, 352, 112, 48), Rect2(-2726, 364, 28, 16)],
	[Rect2(1744, 352, 112, 48), Rect2(1766, 364, 68, 16)],     # бревно
	[Rect2(-2432, 592, 112, 32), Rect2(-2390, 588, 28, 16)],
	[Rect2(3696, 1456, 112, 48), Rect2(3738, 1468, 28, 16)],
	[Rect2(3184, 1584, 144, 48), Rect2(3222, 1596, 68, 16)],
	[Rect2(2368, 1616, 112, 48), Rect2(2410, 1612, 28, 16)],
	[Rect2(2656, 1616, 160, 48), Rect2(2694, 1612, 68, 16)],
	[Rect2(4160, 1664, 112, 48), Rect2(4202, 1676, 28, 16)],
	[Rect2(4288, 1696, 112, 48), Rect2(4330, 1692, 28, 16)],
	[Rect2(3040, 1904, 112, 48), Rect2(3082, 1916, 28, 16)],
	[Rect2(4192, 1904, 144, 32), Rect2(4230, 1900, 68, 16)],
	[Rect2(2176, 1936, 128, 32), Rect2(2234, 1932, 28, 16)],
	[Rect2(-1536, 2912, 128, 32), Rect2(-1498, 2908, 36, 16)], # пень
	[Rect2(-1616, 3152, 128, 32), Rect2(-1578, 3164, 68, 16)],
	[Rect2(3968, 1440, 112, 32), Rect2()],                     # куст
	[Rect2(2256, 1696, 160, 48), Rect2()],
	[Rect2(2320, 1904, 80, 32), Rect2()],
	[Rect2(3136, 1952, 64, 32), Rect2()],
]

var _lvl: Node


func _initialize() -> void:
	_lvl = (load(SCENE) as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_MAIN)
	_lvl.find_child("PlayerSpawn", true, false).set("camera_limits", CAMERA)
	for p in MOVE:
		var n := _lvl.get_node_or_null(p) as Node2D
		if n:
			n.position = MOVE[p]
		else:
			print("[map_fix] нет узла ", p)
	_towers()
	_strip()
	_specks()
	_chasm_material()
	_passages()
	_oversized()
	_trunks()
	if "apply" in OS.get_cmdline_user_args():
		var ps := PackedScene.new()
		var err := ps.pack(_lvl)
		if err == OK:
			err = ResourceSaver.save(ps, SCENE)
		print("[map_fix] сохранено: ", error_string(err))
	_lvl.free()
	quit()


func _towers() -> void:
	var objects := _lvl.get_node("Objects")
	for c in objects.get_children():
		if c.has_meta(META):
			objects.remove_child(c)
			c.free()
	var js: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://reference_map_level/textures/town_walls_hd.json"))
	var r: Array = js["tower_corner"]
	for t in TOWERS:
		var s := Sprite2D.new()
		var at: Vector2 = t[0]
		s.name = "MF_Tower_%d_%d" % [int(at.x), int(at.y)]
		s.texture = load("res://reference_map_level/textures/town_walls_hd.png")
		s.region_enabled = true
		s.region_rect = Rect2(r[0], r[1], r[2], r[3])
		s.centered = false
		s.scale = Vector2.ONE * float(t[1]) / 2.5
		s.offset = Vector2(-float(r[2]) * 0.5, -float(r[3]) + 4.0)
		s.flip_h = t[2]
		s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		s.position = at
		s.set_meta("art3", "tower_corner")
		s.set_meta(META, true)
		objects.add_child(s)
		s.owner = _lvl


func _strip() -> void:
	var l := _lvl.get_node("Canyon") as TileMapLayer
	var n := 0
	for c in l.get_used_cells():
		if PALE_STRIP.has_point(l.transform * l.map_to_local(c)):
			l.erase_cell(c)
			n += 1
	print("[map_fix] бледная полоса: убрано плиток ", n)


## Плитки старой мостовой посреди травы (ряды 40–47 перерисованного атласа):
## их рисунок дырявый, и сквозь него видно чёрное. Вместо них — трава в том же
## шаге узора, что вокруг
func _specks() -> void:
	var l := _lvl.get_node("Ground") as TileMapLayer
	var bad: Array[Vector2i] = []
	for c in l.get_used_cells():
		var src := l.tile_set.get_source(l.get_cell_source_id(c)) as TileSetAtlasSource
		var row := l.get_cell_atlas_coords(c).y
		if row >= 40 and row < 48 and src.texture.resource_path.ends_with("reskin_tiles.png"):
			bad.append(c)
	var n := 0
	for c in bad:
		for d in range(1, 40):
			var found := false
			for o in [Vector2i(d, 0), Vector2i(-d, 0), Vector2i(0, d), Vector2i(0, -d)]:
				var id := l.get_cell_source_id(c + o)
				if id < 0:
					continue
				var src := l.tile_set.get_source(id) as TileSetAtlasSource
				var a := l.get_cell_atlas_coords(c + o)
				if a.y >= 32 or not src.texture.resource_path.ends_with("medieval_ground.png"):
					continue
				var t := Vector2i(posmod(a.x - o.x, 32), posmod(a.y - o.y, 32))
				if src.has_tile(t):
					l.set_cell(c, id, t)
					n += 1
					found = true
					break
			if found:
				break
	print("[map_fix] плиток с дырами: %d, заменено %d" % [bad.size(), n])


## Материал пропасти — копия материала земли с rock_to_void. Он отстал: без
## текстур мостовой (cobble_*) шейдер брал вместо них белое, и по краю
## пропасти лежали бледные крошки
func _chasm_material() -> void:
	var dir := "res://reference_map_level/textures/terrain/"
	var src := load(dir + "ground_material.tres") as ShaderMaterial
	var dst := load(dir + "ground_material_chasm.tres") as ShaderMaterial
	var added := []
	for u in src.shader.get_shader_uniform_list():
		var p := String(u["name"])
		var v: Variant = src.get_shader_parameter(p)
		if p != "rock_to_void" and dst.get_shader_parameter(p) != v:
			dst.set_shader_parameter(p, v)
			added.append(p)
	if "apply" in OS.get_cmdline_user_args():
		ResourceSaver.save(dst, dst.resource_path)
	print("[map_fix] материал пропасти дополнен: ", ", ".join(added))


## Невидимые стены там, где нарисован проход
func _passages() -> void:
	var col := _lvl.get_node("Collision")
	var shapes: Array[Shape2D] = []
	var at: Array[Transform2D] = []
	var n := 0
	for i in col.shapes.size():
		var r: Rect2 = col.shape_transforms[i] * col.shapes[i].get_rect()
		var parts: Array[Rect2] = [r]
		if r.size.y > 1700.0 and r.position.y > 2150.0 and r.position.y < 2190.0 \
				and r.position.x > -2970.0 and r.end.x < -1700.0:
			parts = []
			if r.position.x < STREET_W:
				parts.append(Rect2(r.position, Vector2(STREET_W - r.position.x, r.size.y)))
			var x := maxf(r.position.x, STREET_W)
			parts.append(Rect2(x, STREET_S, r.end.x - x, r.end.y - STREET_S))
			n += 1
		if parts.size() == 1 and parts[0] == r:
			shapes.append(col.shapes[i])
			at.append(col.shape_transforms[i])
			continue
		for p in parts:
			var s := RectangleShape2D.new()
			s.size = p.size
			shapes.append(s)
			at.append(Transform2D(0.0, p.get_center()))
	col.shapes = shapes
	col.shape_transforms = at
	# Поле боя перед заставой: коридор из невидимых стен. Причал: стены посреди
	# целых мостков
	var gone := 0
	for c in _lvl.get_node("Blockout/Walls").get_children():
		var nm := String(c.name)
		if nm.begins_with("Appr_") or nm.begins_with("JettyBlock"):
			c.get_parent().remove_child(c)
			c.free()
			gone += 1
	var plug := _lvl.get_node_or_null(ARCH_PLUG)
	if plug:
		plug.get_parent().remove_child(plug)
		plug.free()
		gone += 1
	for c in _lvl.get_node("Objects").get_children():
		if String(c.name).begins_with("BO_JettyJunk"):
			c.get_parent().remove_child(c)
			c.free()
	print("[map_fix] проходы: подрезано фигур %d, снято невидимых стен %d" % [n, gone])


## Стволы тех деревьев и камней, у которых столкновения не было вовсе
func _trunks() -> void:
	var old := _lvl.get_node_or_null("TreeTrunks")
	if old:
		_lvl.remove_child(old)
		old.free()
	var solid: Array[Rect2] = []
	for nm in ["Collision", "SolidFootprints"]:
		var b := _lvl.get_node_or_null(nm)
		if b:
			for i in b.shapes.size():
				solid.append(b.shape_transforms[i] * b.shapes[i].get_rect())
	var shapes: Array[Shape2D] = []
	var at: Array[Transform2D] = []
	var sh := RectangleShape2D.new()
	sh.size = TRUNK
	# Враги, добыча, точки появления: на них ствол не ставим
	var keep: Array[Vector2] = []
	for k in _lvl.find_children("*", "Node2D", true, false):
		if k is CharacterBody2D or k is Marker2D or k is Area2D:
			keep.append(_world(k).origin)
	var skipped := 0
	var seen := 0
	for l: TileMapLayer in _lvl.find_children("*", "TileMapLayer", true, false):
		if l.tile_set == null:
			continue
		for c in l.get_used_cells():
			var src := l.tile_set.get_source(l.get_cell_source_id(c))
			if src == null or not src.has_meta("forest_variant"):
				continue
			if String(src.get_meta("forest_variant")).begins_with("bush"):
				continue
			seen += 1
			var p: Vector2 = _world(l) * l.map_to_local(c)
			if solid.any(func(r: Rect2) -> bool: return r.grow(8.0).has_point(p)):
				continue
			if keep.any(func(k: Vector2) -> bool: return k.distance_to(p) < 22.0):
				skipped += 1
				continue
			shapes.append(sh)
			at.append(Transform2D(0.0, p + Vector2(0, -4)))
	var st := RectangleShape2D.new()
	st.size = STATUE.size
	shapes.append(st)
	at.append(Transform2D(0.0, STATUE.get_center()))
	var body := StaticBody2D.new()
	body.name = "TreeTrunks"
	body.set_script(load("res://Levels/static_shapes.gd"))
	body.visible = false
	body.shapes = shapes
	body.shape_transforms = at
	_lvl.add_child(body)
	body.owner = _lvl
	print("[map_fix] деревьев %d, стволов добавлено %d, занято врагом или предметом %d" % [seen, shapes.size() - 1, skipped])


func _world(n: Node2D) -> Transform2D:
	var t := n.transform
	var p := n.get_parent()
	while p is Node2D and p != _lvl:
		t = (p as Node2D).transform * t
		p = p.get_parent()
	return t


func _oversized() -> void:
	var col := _lvl.get_node("Collision")
	var shapes: Array[Shape2D] = []
	var at: Array[Transform2D] = []
	var n := 0
	for i in col.shapes.size():
		var r: Rect2 = col.shape_transforms[i] * col.shapes[i].get_rect()
		var to := r
		for o in OVERSIZED:
			if r.is_equal_approx(o[0]):
				to = o[1]
				n += 1
		if to == r:
			shapes.append(col.shapes[i])
			at.append(col.shape_transforms[i])
		elif to.has_area():
			var s := RectangleShape2D.new()
			s.size = to.size
			shapes.append(s)
			at.append(Transform2D(0.0, to.get_center()))
	col.shapes = shapes
	col.shape_transforms = at
	print("[map_fix] лишняя ширина коллизии: поправлено ", n)
