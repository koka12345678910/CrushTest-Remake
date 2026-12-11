extends "res://reference_map_level/scripts/hero_light.gd"
## enemy_light.gd — враги в свете карты, как герой (Immersion/EnemyLight).
##
## Раньше враги были плоскими: общий материал sprite_detail без реакции на
## огонь и луну и никакой тени (листы врагов — "Shadowless"), поэтому рядом
## с героем они читались вырезками, висящими над землёй. Теперь:
##   1. Свет на фигуре — тот же shaders/hero_lit.gdshader, что у героя
##      (объём от силуэта, огонь спереди освещает, огонь за спиной даёт
##      контур). Копия материала — одна на исходный материал (на тип врага),
##      кладбище и другие карты не трогаются.
##   2. Тени: мягкое контактное пятно под ногами, тень от самого сильного
##      огня рядом и короткая тень от луны — текущий кадр врага, положенный
##      на землю (shaders/hero_shadow.gdshader).
##   3. Сглаживание: спрайт врага уменьшен (scale 0.8 при зуме камеры ~1),
##      а при "ближайшем пикселе" часть строк и столбцов листа выпадает —
##      клинок и древко в замахе рвутся на куски и мерцают. Шейдер берёт
##      4 выборки внутри экранного пикселя (aa_supersample): фигура цельная
##      в любом кадре и не мылится, как при линейной фильтрации.
##
## Где у врага ноги в каждом кадре — заранее (tools/enemy_feet.gd ->
## res://enemy/enemy_feet.json): распаковывать сжатые листы в бою дорого.

const FEET_JSON := "res://enemy/enemy_feet.json"
## Враги дальше этого от центра камеры не обрабатываются (тени спрятаны)
const ACTIVE_RADIUS := 1500.0

## Чёткое сглаживание спрайта врага (против выпадающих пикселей)
@export var smooth_filter := true
## Тени врагов от огня и луны (контактное пятно — всегда)
@export var cast_shadows := true

## Палитра врага под светом: чуть темнее полутона и плотнее проработка, чем
## у общего материала (там полутона подняты — в темноте без света враг
## иначе пропадал; теперь его вытягивает свет)
const LIT_PARAMS := {
	"value_gamma": 1.0,
	"contrast": 1.08,
	"relief": 3.6,
	"crevice": 0.26,
	"detail": 0.5,
	"detail_wide": 0.22,
	"brightness": 1.08,
	# Против искр на броне и рваного клинка в ударах (sprite_detail.gdshaderinc)
	"despeckle": 0.85,
	"highlight_knee": 0.6,
}

var _feet_db := {}               # путь листа -> PackedInt32Array
var _lit := {}                   # исходный материал -> копия с hero_lit
var _bodies := {}                # instance_id врага -> _Body
var _near: Array[PointLight2D] = []


class _Body:
	var enemy: Node2D
	var sprite: AnimatedSprite2D
	var contact: ShadowBlob
	var fire: ShadowDrawer
	var moon: ShadowDrawer
	var fire_a := 0.0
	var moon_a := 0.0
	var fire_light: PointLight2D


func setup(map: Node) -> void:
	_map = map
	process_priority = 1001
	_holder = Node2D.new()
	_holder.name = "EnemyShadows"
	_holder.z_as_relative = false
	_holder.z_index = SHADOW_Z
	add_child(_holder)
	if FileAccess.file_exists(FEET_JSON):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(FEET_JSON))
		if parsed is Dictionary:
			for k in parsed:
				_feet_db[k] = PackedInt32Array(parsed[k])
	stats["feet_sheets"] = _feet_db.size()
	_scan()


## Источники света карты без луны и без огней, которые несут сами враги
## и герой (свечение посоха, глаза босса и т.п.)
func _scan() -> void:
	_lights.clear()
	var moon := _map.get_node_or_null("Moonlight")
	for l in _map.find_children("*", "PointLight2D", true, false):
		var pl := l as PointLight2D
		if pl.texture == null or (pl.range_item_cull_mask & 1) == 0:
			continue
		if moon and moon.is_ancestor_of(pl):
			continue
		if pl.name == "PlayerGlow" or _carried(pl):
			continue
		_lights.append(pl)
	stats["lights"] = _lights.size()


func _carried(n: Node) -> bool:
	var p := n.get_parent()
	while p and p != _map:
		if p is CharacterBody2D:
			return true
		p = p.get_parent()
	return false


# ------------------------------------------------------------------ враги

func _bind_enemy(e: Node2D) -> _Body:
	var sp := e.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
	if sp == null:
		return null
	var b := _Body.new()
	b.enemy = e
	b.sprite = sp
	var base := sp.material as ShaderMaterial
	if base and base.shader and String(base.shader.resource_path).ends_with("sprite_detail.gdshader"):
		sp.material = _lit_material(base)
	if smooth_filter:
		# Суперсэмплинг в шейдере работает поверх "ближайшего пикселя"
		sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	b.contact = ShadowBlob.new()
	b.contact.tex = _blob_texture()
	b.contact.top_level = true
	_holder.add_child(b.contact)
	if cast_shadows:
		b.fire = _drawer()
		b.moon = _drawer()
	_bodies[e.get_instance_id()] = b
	return b


func _lit_material(base: ShaderMaterial) -> ShaderMaterial:
	if _lit.has(base):
		return _lit[base]
	var m := base.duplicate() as ShaderMaterial
	m.shader = HERO_LIT
	# Нарисованная светотень с одной стороны — её теперь даёт свет
	m.set_shader_parameter("light_strength", float(_param(base, "light_strength")) * 0.3)
	m.set_shader_parameter("shadow_strength", float(_param(base, "shadow_strength")) * 0.35)
	for k in LIT_PARAMS:
		m.set_shader_parameter(k, LIT_PARAMS[k])
	# Врагу хватает одного источника сбоку: огонь не выжигает фигуру добела
	m.set_shader_parameter("max_k", 1.7)
	m.set_shader_parameter("blocked_n", 0)
	if smooth_filter:
		m.set_shader_parameter("aa_supersample", 1.0)
	_lit[base] = m
	stats["materials"] = _lit.size()
	return m


var _blob: GradientTexture2D

func _blob_texture() -> GradientTexture2D:
	if _blob:
		return _blob
	_blob = GradientTexture2D.new()
	_blob.width = 64
	_blob.height = 64
	_blob.fill = GradientTexture2D.FILL_RADIAL
	_blob.fill_from = Vector2(0.5, 0.5)
	_blob.fill_to = Vector2(0.5, 0.0)
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	g.colors = PackedColorArray([Color(0, 0, 0.02, 0.85), Color(0, 0, 0.02, 0.45), Color(0, 0, 0.02, 0.0)])
	_blob.gradient = g
	return _blob


func _drawer() -> ShadowDrawer:
	var d := ShadowDrawer.new()
	d.top_level = true
	var m := ShaderMaterial.new()
	m.shader = SHADOW_SHADER
	d.material = m
	_holder.add_child(d)
	return d


func _unbind(id: int) -> void:
	var b: _Body = _bodies[id]
	for n in [b.contact, b.fire, b.moon]:
		if n and is_instance_valid(n):
			n.queue_free()
	_bodies.erase(id)


# ------------------------------------------------------------------ кадр

func _process(delta: float) -> void:
	_scan_t -= delta
	if _scan_t <= 0.0:
		_scan_t = 0.75
		_scan()
	var cam := get_viewport().get_camera_2d()
	var center := cam.get_screen_center_position() if cam else Vector2.ZERO
	# Огни, которые вообще могут достать до врагов в кадре (на карте их
	# ~130, перебирать все на каждого врага незачем)
	_near.clear()
	for l in _lights:
		if is_instance_valid(l) and l.global_position.distance_to(center) < ACTIVE_RADIUS + 700.0:
			_near.append(l)
	var seen := {}
	for n in get_tree().get_nodes_in_group("enemy"):
		var e := n as Node2D
		if e == null or not _map.is_ancestor_of(e):
			continue
		if e.global_position.distance_to(center) > ACTIVE_RADIUS:
			continue
		var id := e.get_instance_id()
		var b: _Body = _bodies.get(id)
		if b == null:
			b = _bind_enemy(e)
			if b == null:
				continue
		seen[id] = true
		_update(b, delta)
	for id in _bodies.keys():
		if not seen.has(id):
			var b: _Body = _bodies[id]
			if not is_instance_valid(b.enemy):
				_unbind(id)
			else:
				_hide(b)
	stats["active"] = seen.size()


func _hide(b: _Body) -> void:
	for d in [b.contact, b.fire, b.moon]:
		if d and d.alpha > 0.0:
			d.alpha = 0.0
			d.queue_redraw()
	b.fire_a = 0.0
	b.moon_a = 0.0


func _update(b: _Body, delta: float) -> void:
	var sp := b.sprite
	if not is_instance_valid(sp) or not sp.is_visible_in_tree() or sp.sprite_frames == null:
		_hide(b)
		return
	var tex := sp.sprite_frames.get_frame_texture(sp.animation, sp.frame)
	if tex == null:
		_hide(b)
		return
	var info := _frame_feet(tex)
	if info.y < 0.0:
		_hide(b)
		return
	# Враг тает (смерть, исчезновение) — тени тают вместе с ним
	var fade := b.enemy.modulate.a * sp.modulate.a
	var frame_size := tex.get_size()
	var rect := Rect2(-frame_size * 0.5 + sp.offset, frame_size)
	if not sp.centered:
		rect.position = sp.offset
	var pf := rect.position + Vector2(info.x, info.y)
	var flip := -1.0 if sp.flip_h else 1.0
	if sp.flip_h:
		pf.x = rect.position.x + frame_size.x - info.x
	var g := sp.global_transform
	var feet: Vector2 = g * pf
	var sx := g.x.length()
	var sy := g.y.length()
	var fh := maxf(info.y - info.z, 8.0)

	b.contact.global_position = feet + Vector2(0, -1)
	b.contact.size = Vector2(maxf(fh * sx * 0.55, 14.0), maxf(fh * sx * 0.2, 6.0))
	b.contact.alpha = 0.5 * fade
	b.contact.queue_redraw()
	if b.fire == null:
		return

	# Самый сильный огонь рядом (без проверки стен — она дорогая на всех)
	var best: PointLight2D = null
	var best_i := 0.0
	var best_d := 0.0
	var total := 0.12
	for l in _near:
		if not is_instance_valid(l) or not l.is_visible_in_tree() or l.energy <= 0.01:
			continue
		var r := l.texture.get_width() * l.texture_scale * 0.5 * absf(l.global_scale.x)
		var dist := l.global_position.distance_to(feet)
		if dist >= r:
			continue
		var inten := l.energy * pow(1.0 - dist / r, 1.4) * _lum(l.color)
		if inten < 0.02:
			continue
		total += inten
		if inten > best_i:
			best_i = inten
			best = l
			best_d = dist
	var moon_i := _moon_light()
	total += moon_i
	var want := 0.0
	if best:
		var dir := feet - best.global_position
		dir = dir.normalized() if dir.length() > 0.5 else Vector2.DOWN
		var length := clampf(best_d / LIGHT_HEIGHT, 0.3, 2.2)
		want = clampf(best_i / total * 1.4, 0.0, 0.7) * shadow_strength
		# Сменился огонь — тень не прыгает, а гаснет и загорается заново
		if best != b.fire_light and b.fire_a > 0.05:
			want = 0.0
		else:
			b.fire_light = best
			_place(b.fire, tex, rect, pf, feet, dir, length, sx, sy, flip, frame_size, info)
	b.fire_a = move_toward(b.fire_a, want, delta * 3.0)
	if b.fire_a <= 0.05 and best:
		b.fire_light = best
	b.fire.alpha = b.fire_a * fade
	b.fire.queue_redraw()

	var mwant := clampf(moon_i / total * 1.2, 0.0, 0.5) * shadow_strength
	var sky := _sky_shadow(mwant)
	mwant = float(sky[2]) * shadow_strength
	_place(b.moon, tex, rect, pf, feet, sky[0], sky[1], sx, sy, flip, frame_size, info)
	b.moon_a = move_toward(b.moon_a, mwant, delta * 2.0)
	b.moon.alpha = b.moon_a * fade
	b.moon.queue_redraw()


## Ноги и макушка кадра (тексели кадра) из enemy_feet.json; y < 0 — пусто.
## Если листа там нет (новый враг, json не пересобран) — по пропорциям ячейки
func _frame_feet(tex: Texture2D) -> Vector3:
	var at := tex as AtlasTexture
	if at and at.atlas:
		var arr: Variant = _feet_db.get(at.atlas.resource_path)
		if arr != null:
			var cols := int(at.atlas.get_width()) / 128
			# По 5 чисел на ячейку: ноги x, y, макушка, кончик оружия x, y
			var idx := (int(at.region.position.y) / 128 * cols + int(at.region.position.x) / 128) * 5
			var a: PackedInt32Array = arr
			if idx + 2 < a.size():
				if a[idx + 1] < 0:
					return Vector3(0, -1, 0)
				return Vector3(a[idx], a[idx + 1], a[idx + 2])
	var s := tex.get_size()
	return Vector3(s.x * 0.5, s.y * 0.8, s.y * 0.38)
