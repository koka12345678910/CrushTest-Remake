extends Node
## Тени построек, стен, деревьев и предметов от солнца и луны.
##
## Силуэт картинки кладётся на землю от линии основания
## (tools/base_profiles.gd): точка на высоте h над основанием уезжает на
## h * Weather.shadow_vec. Все силуэты рисуются в отдельную маску уменьшенного
## размера (тени не складываются дважды и сами выходят мягкими), а маска одним
## проходом ложится на землю под предметами. Когда солнце движется, меняются
## только трансформации — перерисовки нет. Заводит immersion.gd.

const PROFILES := "res://reference_map_level/textures/base_profiles.res"
const GROUND_MATERIAL := "res://reference_map_level/textures/terrain/ground_material.tres"
const CASTER := preload("res://reference_map_level/shaders/sun_caster.gdshader")
const COMPOSITE := preload("res://reference_map_level/shaders/sun_shadow.gdshader")
const SKIP := ["Fallen", "ApprFallen", "BFBit", "Boat", "Ship", "Deck", "Bridge"]
## Ниже этого (мировые px) предмет тени не даёт
const MIN_HEIGHT := 28.0
## Высота боковой стены (wall_run): она нарисована сверху, её картинка — длина
## стены на земле, а не высота. Как у обычной стены в городе
const RUN_HEIGHT := 120.0
## Тень только у предметов не дальше этого за краем кадра (самая длинная тень)
const REACH := 800.0
## Бит земли (scripts/light_shadows.gd)
const GROUND_BIT := 64
## Сила солнца на земле: на рассвете и закате и днём
const SUN_GOLD := 0.5
const SUN_DAY := 0.1

var stats := {"casters": 0, "nodes": 0}

var _map: Node
var _view: SubViewport
var _quad: Node2D
var _mat: ShaderMaterial
var _ground: ShaderMaterial
var _res := 0.5
var _casters: Array = []      # [rect, [[node, a, m, lift], ...], applied_vec, sprite]
var _vec := Vector2.ZERO
var _t := 0.0
var _runs: Array = []         # [rect на земле, node, applied_vec, sprite]
var _sun: PointLight2D


## Квадрат во весь кадр
class _Screen:
	extends Node2D

	func _process(_d: float) -> void:
		queue_redraw()

	func _draw() -> void:
		var inv := get_viewport().get_canvas_transform().affine_inverse()
		var r: Rect2 = inv * get_viewport().get_visible_rect()
		draw_rect(r.grow(16.0), Color.WHITE)


func setup(map: Node) -> void:
	var res: Resource = load(PROFILES) if ResourceLoader.exists(PROFILES) else null
	var objects := map.get_node_or_null("Objects")
	if res == null or objects == null:
		return
	_map = map
	process_priority = 1002   # после камеры
	var gq := get_node_or_null("/root/GraphicsQuality")
	if gq:
		_res = float(gq.call("value", "sun_shadow_res"))
		gq.connect("quality_changed", func(_l): _res = float(gq.call("value", "sun_shadow_res")))

	_view = SubViewport.new()
	_view.name = "ShadowMask"
	_view.transparent_bg = true
	_view.disable_3d = true
	_view.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_LINEAR
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_view)
	var caster := ShaderMaterial.new()
	caster.shader = CASTER
	var profiles: Dictionary = res.get_meta("profiles")
	_walk(objects, profiles, int(res.get_meta("step")), caster)

	_mat = ShaderMaterial.new()
	_mat.shader = COMPOSITE
	_mat.set_shader_parameter("mask", _view.get_texture())
	_quad = _Screen.new()
	_quad.name = "SunShadows"
	_quad.material = _mat
	_quad.light_mask = 0
	map.add_child(_quad)
	map.move_child(_quad, objects.get_index())
	# Клочки земли в стыках лежат поверх тени — они берут ту же маску
	_ground = load(GROUND_MATERIAL)
	_ground.set_shader_parameter("sun_mask", _view.get_texture())
	_build_sun_light(objects)
	_process(1.0)


## Тёплый свет солнца только на землю (слои с битом GROUND_BIT из
## light_shadows.gd). Дома и деревья он не трогает: они остаются в
## приглушённых тонах, а освещённая земля и тени дают контраст заката.
## Это большой PointLight2D на весь кадр: DirectionalLight2D маску
## объектов не соблюдает и красил бы и дома. Альфа 0.5 при удвоенной
## яркости — пометка «светить с одной стороны» для карт нормалей
func _build_sun_light(objects: Node) -> void:
	var img := Image.create(4, 4, false, Image.FORMAT_RGBA8)
	img.fill(Color.WHITE)
	_sun = PointLight2D.new()
	_sun.name = "SunGround"
	_sun.texture = ImageTexture.create_from_image(img)
	_sun.range_item_cull_mask = GROUND_BIT
	_sun.energy = 0.0
	_sun.visible = false
	add_child(_sun)
	# Земля кладбища лежит внутри Objects — отмечаем отдельно
	var grave := objects.get_node_or_null("Graveyard")
	if grave:
		for c in grave.get_children():
			if c is CanvasItem and (c as CanvasItem).z_index < 0:
				(c as CanvasItem).light_mask |= GROUND_BIT


func _exit_tree() -> void:
	if _ground:
		_ground.set_shader_parameter("sun_color", Color(0, 0, 0, 0))
		_ground.set_shader_parameter("sun_mask", null)


func _walk(node: Node, profiles: Dictionary, step: int, mat: Material) -> void:
	for c in node.get_children():
		if c is Sprite2D:
			_add(c as Sprite2D, profiles, step, mat)
		if c.get_child_count() > 0:
			_walk(c, profiles, step, mat)


func _add(s: Sprite2D, profiles: Dictionary, step: int, mat: Material) -> void:
	if not s.visible or s.z_index != 0 or s.rotation != 0.0 or s.flip_v or s.hframes > 1 or s.vframes > 1 or s.modulate.a < 0.9:
		return
	var nm := String(s.name)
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
	if s.region_enabled:
		r = Rect2(r.position + s.region_rect.position, s.region_rect.size)
	elif not r.has_area():
		r = Rect2(Vector2.ZERO, t.get_size())
	var ri := Rect2i(r)
	var key := "%s|%d|%d|%d|%d" % [t.resource_path, ri.position.x, ri.position.y, ri.size.x, ri.size.y]
	if not profiles.has(key):
		return
	if nm.contains("wall_run") or nm.contains("_Run"):
		_add_run(s, ri, mat)
		return
	var prof: PackedInt32Array = profiles[key]
	var xf := s.get_global_transform()
	var scale := xf.get_scale().abs()
	var size := Vector2(ri.size) * scale
	if size.y < MIN_HEIGHT or prof.is_empty():
		return
	var lowest := -1
	for v in prof:
		lowest = maxi(lowest, v)
	if lowest < 0:
		return
	# Столбцы, не доходящие до земли (свесы крыш, кроны), берут основание
	# соседних
	var tol := clampf(size.y * 0.14, 6.0, 26.0) / scale.y
	var known: Array[Vector2] = []   # (x, y) в пикселях картинки
	for i in prof.size():
		if prof[i] >= 0 and prof[i] >= lowest - tol:
			var x := step * 0.5 + i * step
			if s.flip_h:
				x = ri.size.x - x
			known.append(Vector2(x, prof[i] + 1))
	if known.is_empty():
		return
	known.sort_custom(func(a, b): return a.x < b.x)
	var knots: Array[Vector2] = [Vector2(0.0, known[0].y)]
	_simplify(known, 0, known.size() - 1, 5.0 / scale.y, knots)
	knots.append(Vector2(ri.size.x, known[-1].y))

	var top_left := s.offset - (Vector2(ri.size) * 0.5 if s.centered else Vector2.ZERO)
	var origin: Vector2 = xf * top_left
	var parts: Array = []
	# Толщина постройки: второй силуэт чуть дальше от зрителя, чтобы тень
	# шла и от боковой стены, а не только от фасада
	var lifts := [0.0]
	if size.x >= 64.0 and size.y >= 70.0:
		lifts.append(minf(size.y * 0.2, 44.0))
	for lift in lifts:
		for k in knots.size() - 1:
			var a := knots[k]
			var b := knots[k + 1]
			if b.x - a.x < 1.0:
				continue
			var base_a := origin.y + a.y * scale.y
			var base_b := origin.y + b.y * scale.y
			var x0 := origin.x + a.x * scale.x
			var x1 := origin.x + b.x * scale.x
			var slope := (base_b - base_a) / (x1 - x0)
			var h := maxf(a.y, b.y)
			var dst := Rect2(x0, origin.y, x1 - x0, h * scale.y)
			var src := Rect2(ri.position.x + a.x, ri.position.y, b.x - a.x, h)
			if s.flip_h:
				src.position.x = ri.position.x + ri.size.x - b.x
				dst.size.x = -dst.size.x
			var n := Node2D.new()
			n.material = mat
			var tex := t
			var up: float = lift
			n.draw.connect(func():
				# Верх силуэта бледнее и мягче основания
				var uv0 := src.position / tex.get_size()
				var uv1 := src.end / tex.get_size()
				var w := absf(dst.size.x)
				var l := dst.position.x
				var u_l := uv1.x if dst.size.x < 0.0 else uv0.x
				var u_r := uv0.x if dst.size.x < 0.0 else uv1.x
				var top := Color(1.0, 1.0, 1.0, 0.68)
				var bottom := Color(0.0, 1.0, 1.0, 1.0)
				n.draw_polygon(PackedVector2Array([
						Vector2(l, dst.position.y), Vector2(l + w, dst.position.y),
						Vector2(l + w, dst.end.y), Vector2(l, dst.end.y)]),
					PackedColorArray([top, top, bottom, bottom]),
					PackedVector2Array([
						Vector2(u_l, uv0.y), Vector2(u_r, uv0.y),
						Vector2(u_r, uv1.y), Vector2(u_l, uv1.y)]), tex))
			n.visible = false
			_view.add_child(n)
			# base(x) = base0 + slope * x
			parts.append([n, base_a - slope * x0, slope, up])
			stats.nodes += 1
	_casters.append([Rect2(origin, size), parts, Vector2.INF, s])
	stats.casters += 1


## Боковая стена: прямоугольник основания, протянутый по направлению тени
func _add_run(s: Sprite2D, ri: Rect2i, mat: Material) -> void:
	var r: Rect2 = s.get_global_transform() * Rect2(s.offset - (Vector2(ri.size) * 0.5 if s.centered else Vector2.ZERO), Vector2(ri.size))
	# Выступы кладки по краям картинки в основание не входят
	var foot := Rect2(r.position.x + 8.0, r.position.y, r.size.x - 16.0, r.size.y - 4.0)
	var n := Node2D.new()
	n.material = mat
	n.visible = false
	var item := [foot, n, Vector2.INF, s]
	n.draw.connect(func(): _draw_run(n, foot))
	_view.add_child(n)
	_runs.append(item)
	stats.casters += 1
	stats.nodes += 1


func _draw_run(n: Node2D, foot: Rect2) -> void:
	var d := _vec * RUN_HEIGHT
	var base := PackedVector2Array([foot.position, Vector2(foot.end.x, foot.position.y), foot.end, Vector2(foot.position.x, foot.end.y)])
	var near := Color(0.0, 1.0, 1.0, 1.0)
	var far := Color(1.0, 1.0, 1.0, 0.68)
	# Грани призмы: основание, четыре боковые и верх
	for i in 4:
		var a := base[i]
		var b := base[(i + 1) % 4]
		if absf((b - a).cross(d)) > 1.0:
			n.draw_polygon(PackedVector2Array([a, b, b + d, a + d]), PackedColorArray([near, near, far, far]), PackedVector2Array(), null)
	n.draw_polygon(PackedVector2Array([base[0] + d, base[1] + d, base[2] + d, base[3] + d]), PackedColorArray([far, far, far, far]))
	n.draw_polygon(base, PackedColorArray([near, near, near, near]))


## Ломаная основания с допуском tol — меньше кусков
func _simplify(p: Array[Vector2], i: int, j: int, tol: float, out: Array[Vector2]) -> void:
	if j <= i:
		out.append(p[j])
		return
	var worst := 0.0
	var at := -1
	for k in range(i + 1, j):
		var y := lerpf(p[i].y, p[j].y, (p[k].x - p[i].x) / maxf(p[j].x - p[i].x, 0.001))
		var d := absf(p[k].y - y)
		if d > worst:
			worst = d
			at = k
	if worst > tol:
		_simplify(p, i, at, tol, out)
		_simplify(p, at, j, tol, out)
	else:
		if i == 0:
			out.append(p[0])
		out.append(p[j])


func _process(delta: float) -> void:
	if _view == null:
		return
	var w := get_node_or_null("/root/Weather")
	var vec := Vector2(0.5, 0.45)
	var color := Color(0.0, 0.01, 0.05, 0.25)
	if w and w.call("is_active"):
		vec = w.get("shadow_vec")
		color = w.get("shadow_color")
		color.a = w.get("shadow_alpha")
	if _sun and w and w.call("is_active"):
		var e := maxf(float(w.get("golden")) * SUN_GOLD, float(w.get("sun_shadow")) * SUN_DAY)
		_sun.visible = e > 0.01
		_sun.energy = e * 2.0
		# Накрывает кадр целиком и ходит за камерой
		var vp := get_viewport()
		var r: Rect2 = vp.get_canvas_transform().affine_inverse() * vp.get_visible_rect()
		_sun.global_position = r.get_center()
		_sun.scale = r.size * 1.4 / 4.0
		var tint: Color = w.get("sun_tint")
		_sun.color = Color(tint.r, tint.g, tint.b, 0.5)
	var on := color.a > 0.01
	_quad.visible = on
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED
	_mat.set_shader_parameter("shadow_color", color)
	_ground.set_shader_parameter("sun_color", color if on else Color(0, 0, 0, 0))
	if not on:
		return

	# Маска повторяет кадр в уменьшенном размере
	var main := get_viewport()
	var full := Vector2(main.get_texture().get_size())
	var size := Vector2i((full * _res).ceil())
	if _view.size != size:
		_view.size = size
	var k := Vector2(size) / full
	_view.canvas_transform = Transform2D().scaled(k) * main.get_final_transform() * main.canvas_transform

	_t -= delta
	var moved := vec.distance_to(_vec) > 0.004
	if moved:
		_vec = vec
	if _t > 0.0 and not moved:
		return
	_t = 0.2
	var view: Rect2 = main.get_canvas_transform().affine_inverse() * main.get_visible_rect()
	view = view.grow(REACH)
	for c in _runs:
		var seen: bool = view.intersects(c[0]) and is_instance_valid(c[3]) and (c[3] as Sprite2D).is_visible_in_tree()
		(c[1] as Node2D).visible = seen
		if seen and c[2] != _vec:
			c[2] = _vec
			(c[1] as Node2D).queue_redraw()
	for c in _casters:
		# Разбитая бочка тень не оставляет
		var seen: bool = view.intersects(c[0]) and is_instance_valid(c[3]) and (c[3] as Sprite2D).is_visible_in_tree()
		var parts: Array = c[1]
		if not seen:
			if parts[0][0].visible:
				for p in parts:
					p[0].visible = false
			continue
		if c[2] != _vec:
			c[2] = _vec
			for p in parts:
				var a: float = p[1]
				var m: float = p[2]
				# x' = x + (base - y) * kx, y' = base + (base - y) * ky
				(p[0] as Node2D).transform = Transform2D(
						Vector2(1.0 + m * _vec.x, m * (1.0 + _vec.y)),
						Vector2(-_vec.x, -_vec.y),
						Vector2(a * _vec.x, a * (1.0 + _vec.y) - float(p[3])))
		for p in parts:
			p[0].visible = true
