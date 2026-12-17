extends Node
## Стык построек с землёй. Низ картинки дома или стены срезан по линейке и
## «лежит наклейкой» на траве. Здесь по линии основания (tools/base_profiles.gd)
## кладётся мягкая тень и рваные клочки земли поверх нижнего края.
##
## Клочки рисуются тем же материалом, что и сама земля (ground_material.tres,
## terrain_ground.gdshader: текстура-заготовка размера ATLAS — знак «рисуй
## землю»), поэтому на траве это трава, на тропе грязь, на мостовой камни, в
## тех же пикселях, что под ними. Заводит immersion.gd.

const PROFILES := "res://reference_map_level/textures/base_profiles.res"
const GROUND_MATERIAL := "res://reference_map_level/textures/terrain/ground_material.tres"
const TERRAIN_DIR := "res://reference_map_level/textures/terrain/"
const WORLD := Rect2(-3520, -704, 9408, 5120)
## Размер заготовки: по нему шейдер земли узнаёт клочки — не менять отдельно
const CELL := 48
const ATLAS := Vector2i(CELL * 10, CELL * 2)
## Имена, у которых стыка с землёй нет или он не нужен
const SKIP := ["Fallen", "ApprFallen", "BFBit", "Boat", "Ship", "Deck", "Bridge", "Fort"]
## Под этими слоями вода и провалы
const NO_GROUND := ["Water", "Canyon", "Chasm", "Bridges"]

var stats := {"sprites": 0, "patches": 0}

## Настройки под другую карту (пригород задаёт свои до setup; город — по умолчанию)
var ground_material: ShaderMaterial
var world := WORLD
## Где земля твёрдая (на клочках там нет травинок): маска и порог по каналу R
var hard_masks: Array = []
## Маска воды: канал B выше 0.4 — стыка нет
var water_mask: Image
## Стыка нет у картинок из этих папок (скалы и горы пригорода)
var skip_textures: Array = []
## Высота клочков: меньше 1 — фундамент виден лучше
var patch_scale := 1.0
## Если не пусто — стык только у спрайтов, чьё имя так начинается (на карте
## пригорода тысячи деревьев и камней: клочки под всеми стоят 10 мс кадра)
var only_names: Array = []

var _atlas: ImageTexture
var _material: ShaderMaterial
var _profiles := {}
var _step := 8
var _no_ground: Array[TileMapLayer] = []
var _floors: Array[Rect2] = []
## Стык мелких предметов — на низком качестве графики прячется
var _small: Array[Node2D] = []
var _shadows: Array[Rect2] = []


func setup(map: Node) -> void:
	var res: Resource = load(PROFILES) if ResourceLoader.exists(PROFILES) else null
	var objects := map.get_node_or_null("Objects")
	if res == null or objects == null:
		return
	_profiles = res.get_meta("profiles")
	_step = res.get_meta("step")
	_material = ground_material if ground_material else load(GROUND_MATERIAL)
	_atlas = ImageTexture.create_from_image(_make_atlas())
	if ground_material == null:
		hard_masks = [[_mask(TERRAIN_DIR + "cobble_map.res"), 0.35], [_mask(TERRAIN_DIR + "paths.res"), 0.45]]
	for n in NO_GROUND:
		var l := map.get_node_or_null(n) as TileMapLayer
		if l:
			_no_ground.append(l)
	# Свои полы поверх земли — клочки травы там были бы чужими
	for n in ["FortFloor", "FarmGround"]:
		var s := map.get_node_or_null(n) as Sprite2D
		if s:
			_floors.append(s.get_global_transform() * s.get_rect())
	_walk(objects)
	_build_shadows(map)


## Все тени в стыках — одним слоем под предметами и простым шейдером: один
## вызов отрисовки, а чёрному цвету дорогой шейдер земли не нужен
func _build_shadows(map: Node) -> void:
	if _shadows.is_empty():
		return
	var n := Node2D.new()
	n.name = "GroundBlendShadows"
	n.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	n.draw.connect(func():
		for r in _shadows:
			n.draw_texture_rect_region(_atlas, r, Rect2(CELL * 0.25, CELL, CELL * 0.5, CELL), Color(0, 0, 0, 0.62)))
	map.add_child(n)
	map.move_child(n, map.get_node("Objects").get_index())


## Мелкие предметы: стык по качеству графики (у домов и стен он есть всегда)
func set_small_shown(on: bool) -> void:
	for n in _small:
		if is_instance_valid(n):
			n.visible = on


func _walk(node: Node) -> void:
	for c in node.get_children():
		# Кладбище рисует землю своим шейдером
		if c.name == "Graveyard":
			continue
		if c is Sprite2D:
			if not _stacked(c as Sprite2D, node):
				_blend(c as Sprite2D)
		elif c.get_script() == null:
			_walk(c)


## Основание вертикальной стены, закрытое такой же секцией ниже: клочки там
## проступали бы полоской поперёк стены
func _stacked(s: Sprite2D, parent: Node) -> bool:
	if not (String(s.name).contains("wall_run") or String(s.name).contains("_Run")):
		return false
	var tall := s.region_rect.size.y * absf(s.scale.y)
	for o in parent.get_children():
		if o != s and o is Sprite2D and (o as Sprite2D).region_rect == s.region_rect:
			var d: Vector2 = (o as Sprite2D).position - s.position
			if absf(d.x) < 8.0 and d.y > 0.0 and d.y < tall:
				return true
	return false


func _blend(s: Sprite2D) -> void:
	if not s.visible or s.z_index != 0 or s.rotation != 0.0 or s.flip_v or s.hframes > 1 or s.vframes > 1 or s.modulate.a < 0.9:
		return
	var nm := String(s.name)
	if not only_names.is_empty() and not only_names.any(func(p): return nm.begins_with(p)):
		return
	for skip in SKIP:
		if nm.begins_with(skip):
			return
	var t := s.texture
	if t is CanvasTexture:
		t = (t as CanvasTexture).diffuse_texture
	var r := Rect2()
	if t is AtlasTexture:
		r = (t as AtlasTexture).region
		t = (t as AtlasTexture).atlas
	if t == null:
		return
	for folder in skip_textures:
		if t.resource_path.begins_with(folder):
			return
	if s.region_enabled:
		r = Rect2(r.position + s.region_rect.position, s.region_rect.size)
	elif not r.has_area():
		r = Rect2(Vector2.ZERO, t.get_size())
	var ri := Rect2i(r)
	var key := "%s|%d|%d|%d|%d" % [t.resource_path, ri.position.x, ri.position.y, ri.size.x, ri.size.y]
	if not _profiles.has(key):
		return
	var prof: PackedInt32Array = _profiles[key]
	var scale := s.scale.abs()
	var width := ri.size.x * scale.x
	if width < 22.0 or ri.size.y * scale.y < 18.0:
		return

	# Точки основания в координатах родителя. Берутся только столбцы у самого
	# низа: свесы крыш и торчащие балки земли не касаются
	var lowest := -1
	for v in prof:
		lowest = maxi(lowest, v)
	# Высоким постройкам — крупные клочки, низким предметам (стол, плетень) —
	# мелкие, иначе их засыпает
	var tall := ri.size.y * scale.y
	var size_k := clampf(tall / 120.0, 0.26, 1.0)
	var tol := clampf(tall * 0.14, 6.0, 26.0) / scale.y
	var tl := s.offset - (Vector2(ri.size) * 0.5 if s.centered else Vector2.ZERO)
	var pts: Array[Vector2] = []
	for i in prof.size():
		if prof[i] < 0 or prof[i] < lowest - tol:
			continue
		var x := _step * 0.5 + i * _step
		if s.flip_h:
			x = ri.size.x - x
		pts.append(s.transform * (tl + Vector2(x, prof[i] + 1)))
	if pts.size() < 2:
		return
	pts.sort_custom(func(a, b): return a.x < b.x)
	# Низ картинки заметно выше точки сортировки — предмет висит на стене
	var low := s.position.y + (tl.y + lowest) * scale.y - pts[0].y
	for p in pts:
		low = maxf(low, p.y)
	if s.position.y - low > 18.0:
		return

	var to_world := (s.get_parent() as Node2D).get_global_transform()
	var mid := to_world * Vector2(pts[pts.size() / 2])
	if water_mask and _pixel(water_mask, mid).b > 0.4:
		return
	if _floors.any(func(f): return f.has_point(mid)):
		return
	for l in _no_ground:
		if l.get_cell_source_id(l.local_to_map(l.to_local(mid))) != -1:
			return

	var rng := RandomNumberGenerator.new()
	rng.seed = hash(Vector2i(mid))
	var big := width >= 64.0
	var patches: Array = []
	var px := ri.size.x * scale.x / maxf(prof.size(), 1.0)
	var origin := Vector2(s.position.x, s.position.y + 0.5)
	# Тень в стыке — только у крупных построек
	if big:
		var i := 0
		while i < pts.size():
			var j := mini(i + maxi(1, int(20.0 / px)), pts.size() - 1)
			var a := pts[i]
			var b := pts[j]
			if b.x - a.x > 2.0 and b.x - a.x < 60.0:
				var y := (a.y + b.y) * 0.5
				_shadows.append(to_world * Rect2(a.x, y - 20.0 * size_k, b.x - a.x, 40.0 * size_k))
			if j == i:
				break
			i = j
	# Клочки: вдоль основания внахлёст
	var next := pts[0].x - 6.0
	for p in pts:
		if p.x < next:
			continue
		var w := rng.randf_range(30.0, 52.0) * maxf(size_k, 0.5)
		var h := rng.randf_range(32.0, 48.0) * size_k * patch_scale
		var wp := to_world * p
		# На камне и тропе — без травинок. Мостовая смотрится и чуть ниже: у
		# самой стены её край размыт, а клочок стоит уже на камне
		var hard := hard_masks.any(func(m): return _value(m[0], wp) > m[1])
		if not hard_masks.is_empty() and ground_material == null:
			var cob: Array = hard_masks[0]
			if [8.0, 20.0, 32.0].any(func(d): return _value(cob[0], wp + Vector2(0, d)) > cob[1]):
				# Стена встречает плиты ровной линией — там только тень в стыке.
				# Бугры земли на камне в тени здания чернели частоколом
				next = p.x + w * 0.5
				continue
		var v := rng.randi_range(5, 9) if hard else rng.randi_range(0, 4)
		var dst := Rect2(p.x - w * 0.5 + rng.randf_range(-4.0, 4.0), p.y - h + rng.randf_range(4.0, 7.0) * size_k, w, h)
		patches.append([dst, Rect2(v * CELL, 0, CELL, CELL)])
		next = p.x + w * rng.randf_range(0.34, 0.62)
	if patches.is_empty():
		return

	var n := Node2D.new()
	n.name = "GB_" + nm
	n.position = origin
	n.material = _material
	n.light_mask = 1 | 64   # солнце на земле (sun_shadows.gd)
	n.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	n.draw.connect(func():
		for q in patches:
			n.draw_texture_rect_region(_atlas, Rect2(q[0].position - origin, q[0].size), q[1], Color(0.84, 0.82, 0.8, 1.0)))
	s.get_parent().add_child(n)
	if not big or tall < 60.0:
		_small.append(n)
	stats.sprites += 1
	stats.patches += patches.size()


func _mask(path: String) -> Image:
	var img := (load(path) as Texture2D).get_image()
	if img.is_compressed():
		img.decompress()
	return img


func _value(img: Image, p: Vector2) -> float:
	var uv := (p - world.position) / world.size
	if uv.x < 0.0 or uv.y < 0.0 or uv.x >= 1.0 or uv.y >= 1.0:
		return 0.0
	return img.get_pixel(int(uv.x * img.get_width()), int(uv.y * img.get_height())).r


func _pixel(img: Image, p: Vector2) -> Color:
	var uv := ((p - world.position) / world.size).clamp(Vector2.ZERO, Vector2(0.999, 0.999))
	return img.get_pixel(int(uv.x * img.get_width()), int(uv.y * img.get_height()))


## Верхний ряд: клочки (0–4 с травинками, 5–9 только бугры), низ клочка тает.
## Нижний ряд, первая ячейка: полоса тени — прозрачная по краям, плотная в середине
func _make_atlas() -> Image:
	var img := Image.create_empty(ATLAS.x, ATLAS.y, false, Image.FORMAT_RGBA8)
	img.fill(Color(1, 1, 1, 0))
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var noise := FastNoiseLite.new()
	noise.seed = 5
	noise.frequency = 0.16
	for v in 10:
		var a := PackedFloat32Array()
		a.resize(CELL * CELL)
		for x in CELL:
			var env := pow(maxf(sin(PI * (x + 0.5) / CELL), 0.0), 0.7)
			var h := env * (25.0 + 22.0 * noise.get_noise_2d(x + v * 91.0, v * 13.0))
			for y in CELL:
				var up := CELL - 1 - y
				var d := h - up + noise.get_noise_2d(x * 3.0 + v * 57.0, y * 3.0) * 7.0
				a[y * CELL + x] = clampf(d * 0.5, 0.0, 1.0)
		if v < 5:
			for blade in 11:
				var x0 := rng.randf_range(5.0, CELL - 6.0)
				var length := rng.randf_range(16.0, 38.0)
				var lean := rng.randf_range(-0.45, 0.45)
				for k in int(length):
					var x := int(x0 + lean * k * (k / length))
					var y := CELL - 5 - k
					if x < 0 or x >= CELL - 1 or y < 0:
						continue
					a[y * CELL + x] = 1.0
					if k < length * 0.6:
						a[y * CELL + x + 1] = 1.0
		for y in CELL:
			var fade := smoothstep(0.0, 8.0, float(CELL - 1 - y))
			for x in CELL:
				img.set_pixel(v * CELL + x, y, Color(1, 1, 1, a[y * CELL + x] * fade))
	for y in CELL:
		var t := (y + 0.5) / CELL
		var al := smoothstep(0.0, 0.5, t) * (1.0 - smoothstep(0.5, 1.0, t))
		for x in CELL:
			img.set_pixel(x, CELL + y, Color(1, 1, 1, al))
	return img
