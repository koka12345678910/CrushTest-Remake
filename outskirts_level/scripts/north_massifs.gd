extends Node
## Большие горы по северному краю пригорода — декор, ходить по ним нельзя.
## Картинки: tools/outskirts_massifs.gd. Расставляются при входе на уровень:
## линия подножия на каждом участке — чуть севернее ближайшей тропы и построек,
## так что гору видно с тропы, а тропу она не перекрывает. Деревья и камни,
## целиком оказавшиеся за горой, убираются (их всё равно не видно).

const ATLAS := preload("res://outskirts_level/textures/outskirts_massifs.png")
const LAYOUT := preload("res://outskirts_level/textures/outskirts_massifs_layout.res")
const NAVMESH := "res://outskirts_level/navmesh.res"

## Мировых px на px картинки
const SCALE_FRONT := 0.52
const SCALE_FAR := 0.55
const SCALE_TALUS := 0.25
const TINT := Color(0.86, 0.89, 0.94)
const FAR_TINT := Color(0.7, 0.75, 0.84)

const EDGE := Vector2(-3750.0, 7250.0)   # где начинается и кончается гряда
const GAP := Vector2(6030.0, 6200.0)     # ручей к водопаду — проход в горах
const DEEPEST := -3520.0                 # южнее этого горы не спускаются
const HIGHEST := -4330.0
const PATH_MARGIN := 50.0
## Лес между тропой и горой прореживается: камера видит вверх всего 200 px, и
## без этого горы с тропы не видно. Остаётся каждое KEEP_TREE-е дерево
const TALL := ["fir", "birch", "oak", "dead"]
const VIEW_REACH := 500.0
const KEEP_TREE := 7
const COLUMN := 40.0
const PATTERN := ["massif_wall_a", "massif_wall_b", "massif_peak", "massif_wall_a!",
		"massif_wall_b!"]   # "!" — отзеркалить
## Постройки и вода, на которые гора не должна наезжать
const KEEP := ["fort_", "tent_", "tower", "cliff_", "fall", "ds_"]
const NATURE := ["fir", "birch", "oak", "dead", "bush", "b0", "b1", "b2", "b3", "b4",
		"b5", "b6", "b7", "b8", "b9", "crag", "ledge", "s1", "s2", "s3", "pl0", "pl1",
		"pl2", "pl3", "pl4", "pl5", "pl6", "pl7", "sc0", "sc5", "slab", "tuft", "fern"]

var stats := {"front": 0, "far": 0, "talus": 0, "removed": 0, "thinned": 0}
var _objects: Node2D
var _pieces: Dictionary
var _top := {}             # столбец → самый северный y, где можно ходить
var _keep: Array[Rect2] = []
var _front: Array = []     # {rect, base, mask, flip}


func setup(map: Node) -> void:
	_objects = map.get_node_or_null("Objects") as Node2D
	if _objects == null:
		return
	_pieces = LAYOUT.get_meta("pieces")
	_read_walkable()
	for s in _objects.find_children("*", "Sprite2D", true, false):
		var nm := String(s.name)
		if s.position.y < -3000.0 and KEEP.any(func(p): return nm.begins_with(p)):
			_keep.append((s as Sprite2D).transform * (s as Sprite2D).get_rect())
	_place_front()
	_place_far()
	_place_talus()
	_remove_hidden()
	_open_view()


func _read_walkable() -> void:
	var np := load(NAVMESH) as NavigationPolygon
	if np == null:
		return
	var v := np.get_vertices()
	for i in np.get_polygon_count():
		var poly := np.get_polygon(i)
		for k in poly.size():
			var a: Vector2 = v[poly[k]]
			var b: Vector2 = v[poly[(k + 1) % poly.size()]]
			var steps := int(a.distance_to(b) / (COLUMN * 0.5)) + 1
			for s in steps + 1:
				var p := a.lerp(b, float(s) / steps)
				var col := int(floorf(p.x / COLUMN))
				_top[col] = minf(_top.get(col, INF), p.y)


## y подножия горы, занимающей по ширине x0..x1
func _base_for(x0: float, x1: float) -> float:
	var trim := (x1 - x0) * 0.1
	var base := DEEPEST
	for col in range(int(floorf((x0 + trim) / COLUMN)), int(floorf((x1 - trim) / COLUMN)) + 1):
		base = minf(base, _top.get(col, INF) - PATH_MARGIN)
	for r in _keep:
		if r.position.x < x1 - trim and r.end.x > x0 + trim:
			base = minf(base, r.position.y - 20.0)
	return maxf(base, HIGHEST)


func _size(id: String, scale: float) -> Vector2:
	return (_pieces[id.trim_suffix("!")]["region"] as Rect2).size * scale


## Ставит кусок левым краем в x, низом на base
func _add(id: String, x: float, base: float, scale: float, tint: Color) -> Rect2:
	var key := id.trim_suffix("!")
	var region: Rect2 = _pieces[key]["region"]
	var s := Sprite2D.new()
	# "massif_" — по этому имени подножие тонет в земле (ground_blend.gd);
	# дальний гребень спрятан за стеной, ему это не нужно
	s.name = "%s_%d_%d" % ["ridge" if key == "massif_far" else "massif", int(x), int(base)]
	var tex := AtlasTexture.new()
	tex.atlas = ATLAS
	tex.region = region
	s.texture = tex
	s.centered = false
	s.offset = Vector2(-region.size.x * 0.5, -region.size.y)
	s.scale = Vector2(scale, scale)
	s.flip_h = id.ends_with("!")
	var size := region.size * scale
	s.position = Vector2(x + size.x * 0.5, base)
	s.modulate = tint
	_objects.add_child(s)
	return Rect2(x, base - size.y, size.x, size.y)


func _front_piece(id: String, x: float) -> void:
	var w := _size(id, SCALE_FRONT).x
	var base := _base_for(x, x + w)
	var rect := _add(id, x, base, SCALE_FRONT, TINT)
	_front.append({"rect": rect, "base": base, "flip": id.ends_with("!"),
			"mask": _pieces[id.trim_suffix("!")]["mask"]})
	stats["front"] += 1


func _place_front() -> void:
	# западнее ручья; перед ним гряда спускается уступами к воде
	var shoulder_w := _size("massif_shoulder", SCALE_FRONT).x
	var i := 0
	var x := EDGE.x
	while x + _size(PATTERN[i % PATTERN.size()], SCALE_FRONT).x * 0.5 < GAP.x - shoulder_w:
		var id: String = PATTERN[i % PATTERN.size()]
		_front_piece(id, x)
		x += _size(id, SCALE_FRONT).x * 0.78
		i += 1
	# стык перед уступом: кусок вплотную, чтобы не осталось дыры
	var fill: String = "massif_wall_b"
	var fill_w := _size(fill, SCALE_FRONT).x
	var fill_x := GAP.x - shoulder_w * 0.8 - fill_w * 0.75
	if fill_x > x - fill_w * 0.6:
		_front_piece(fill, fill_x)
	_front_piece("massif_shoulder", GAP.x - shoulder_w)
	# восточнее ручья — тот же уступ зеркально, дальше стена до края
	_front_piece("massif_shoulder!", GAP.y)
	x = GAP.y + shoulder_w * 0.55
	while x < EDGE.y - 200.0:
		_front_piece("massif_wall_a", x)
		x += _size("massif_wall_a", SCALE_FRONT).x * 0.78


## Дальний гребень: выше и позади передней стены, закрывает пустоту над ней
func _place_far() -> void:
	var w := _size("massif_far", SCALE_FAR).x
	var x := EDGE.x + w * 0.4
	var n := 0
	while x < EDGE.y - w * 0.5:
		if x + w < GAP.x - 60.0 or x > GAP.y + 60.0:
			var base := 0.0
			for f in _front:
				var r: Rect2 = f["rect"]
				if r.position.x < x + w and r.end.x > x:
					base = minf(base, f["base"])
			_add("massif_far" + ("!" if n % 2 else ""), x, base - 250.0, SCALE_FAR, FAR_TINT)
			stats["far"] += 1
		x += w * 0.8
		n += 1


## Завалы глыб у подножия — прячут ровный низ горы
func _place_talus() -> void:
	for i in _front.size():
		var f: Dictionary = _front[i]
		var r: Rect2 = f["rect"]
		var id: String = ["talus_foot_wide", "talus_foot", "talus_foot_wide!", "talus_foot!"][i % 4]
		var size := _size(id, SCALE_TALUS)
		var x: float = r.position.x + r.size.x * (0.12 if i % 2 else 0.4)
		if x < GAP.y and x + size.x > GAP.x:
			continue
		_add(id, x, f["base"] + 24.0, SCALE_TALUS, TINT)
		stats["talus"] += 1


func _covered(p: Vector2, tree_y: float) -> bool:
	var n: int = LAYOUT.get_meta("mask_n")
	for f in _front:
		var r: Rect2 = f["rect"]
		if f["base"] <= tree_y or not r.has_point(p):
			continue
		var uv := (p - r.position) / r.size
		if f["flip"]:
			uv.x = 0.999 - uv.x
		var mask: PackedByteArray = f["mask"]
		if mask[int(uv.y * n) * n + int(uv.x * n)] == 1:
			return true
	return false


func _remove_hidden() -> void:
	for s in _objects.find_children("*", "Sprite2D", true, false):
		if s.position.y > DEEPEST:
			continue
		var nm := String(s.name)
		if not NATURE.any(func(p): return nm.begins_with(p)):
			continue
		if _covered(s.position + Vector2(0, -12), s.position.y) \
				and _covered(s.position + Vector2(0, -80), s.position.y):
			s.queue_free()
			stats["removed"] += 1


func _open_view() -> void:
	var seen := 0
	for s in _objects.find_children("*", "Sprite2D", true, false):
		if s.is_queued_for_deletion():
			continue
		var nm := String(s.name)
		if not TALL.any(func(p): return nm.begins_with(p)):
			continue
		var p: Vector2 = s.position
		var path: float = _top.get(int(floorf(p.x / COLUMN)), INF)
		if p.y >= path:
			continue   # южнее тропы
		for f in _front:
			var r: Rect2 = f["rect"]
			if p.x > r.position.x - 40.0 and p.x < r.end.x + 40.0 \
					and p.y > f["base"] - 20.0 and path - f["base"] < VIEW_REACH:
				seen += 1
				if seen % KEEP_TREE:
					s.queue_free()
					stats["thinned"] += 1
				break
