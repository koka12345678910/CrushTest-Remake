extends Node
## hero_silhouette.gd — герой виден сквозь дома, стены и кроны силуэтом,
## а не дырой прозрачности (Immersion/HeroSilhouette).
##
## Маска: невидимый SubViewport с тем же миром (world_2d), что и игра, но
## рисует только тело героя — у его спрайтов и всех их родителей включён
## слой видимости MASK_LAYER, а у вьюпорта canvas_cull_mask = только он.
## Своя камера вьюпорта ходит за героем; кадр — текстура hero_mask в мировом
## прямоугольнике hero_mask_rect.
##
## Шейдеры предметов (shaders/fade_lit.gdshader — дома, стены, пропсы;
## shaders/wind_fade.gdshader — кроны, кусты, ткань) через
## shaders/hero_silhouette.gdshaderinc рисуют на себе контур и лёгкую
## заливку там, где предмет стоит перед героем. Окно прозрачности гасится
## (occlusion_min_alpha = 1). Цвет — лунный холодный, у огня тёплый
## (FireFX.warmth_at).

const FADE_LIT := preload("res://reference_map_level/shaders/fade_lit.gdshader")
const WIND_FADE := preload("res://reference_map_level/shaders/wind_fade.gdshader")
const FADE_PLAIN := preload("res://Shaders/occlusion_fade_plain.gdshader")
const FADE_SIL := preload("res://reference_map_level/shaders/fade_sil.gdshader")
## Слой видимости 20 — только для маски
const MASK_LAYER := 1 << 19
## Размер маски (мировые px) и центр относительно ног героя: с запасом под
## замах оружия и перекат
const MASK_SIZE := Vector2i(192, 208)
const MASK_CENTER := Vector2(0, -44)
const MOON := Color(0.42, 0.54, 0.82)
const WARM := Color(0.88, 0.5, 0.22)

## ── Враги сквозь дома ──
## Так же, как героя, но красноватым контуром и по маске на весь кадр: её
## рисует невидимый узел-кисть (_EnemyMask) — кадры всех врагов в кадре,
## в альфе — где у врага ноги (shaders/enemy_mask.gdshader). Кисть живёт в
## мире на своём слое видимости ENEMY_LAYER; основной экран этот слой не
## рисует, маску рисует свой вьюпорт.
const ENEMY_LAYER := 1 << 20
const ENEMY_MASK_SHADER := preload("res://reference_map_level/shaders/enemy_mask.gdshader")
const ENEMY := Color(0.78, 0.26, 0.2)
## Запас маски вокруг видимой части мира (враг краем за экраном)
const ENEMY_MARGIN := 48.0
## Маска не крупнее этого (слабый ноутбук): при большем обзоре — грубее
const ENEMY_MASK_MAX := Vector2i(1280, 800)

var stats := {}
var enemies_on := true

var _evp: SubViewport
var _ecam: Camera2D
var _brush: Node2D
var _e_on := 0.0
var _prev_cull := 0
var _mask_max := ENEMY_MASK_MAX

var _map: Node
var _mats: Array[ShaderMaterial] = []
var _vp: SubViewport
var _cam: Camera2D
var _hero: Node2D
var _on := 0.0
var _warm := 0.0


func setup(map: Node) -> void:
	_map = map
	_upgrade_plain_fade(map)
	_split_props(map)
	_walk(map)
	_vp = SubViewport.new()
	_vp.name = "HeroMask"
	_vp.size = MASK_SIZE
	_vp.transparent_bg = true
	_vp.disable_3d = true
	_vp.world_2d = get_viewport().world_2d
	_vp.canvas_cull_mask = MASK_LAYER
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_vp)
	_cam = Camera2D.new()
	_cam.position_smoothing_enabled = false
	_vp.add_child(_cam)
	_cam.make_current()
	var tex := _vp.get_texture()
	for m in _mats:
		m.set_shader_parameter("hero_mask", tex)
		m.set_shader_parameter("occlusion_min_alpha", 1.0)
	_setup_enemies()
	stats["materials"] = _mats.size()
	stats["enemies"] = enemies_on


func _setup_enemies() -> void:
	# На низком пресете графики маска вдвое грубее (контур чуть толще, зато
	# вьюпорт в 4 раза меньше)
	var gq := get_node_or_null("/root/GraphicsQuality")
	if gq and int(gq.call("level")) <= 0:
		_mask_max = ENEMY_MASK_MAX / 2
	_evp = SubViewport.new()
	_evp.name = "EnemyMask"
	_evp.size = Vector2i(64, 64)
	_evp.transparent_bg = true
	_evp.disable_3d = true
	_evp.world_2d = get_viewport().world_2d
	_evp.canvas_cull_mask = ENEMY_LAYER
	_evp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_evp)
	_ecam = Camera2D.new()
	_ecam.position_smoothing_enabled = false
	_evp.add_child(_ecam)
	_ecam.make_current()
	# Кисть — в мире (вьюпорт рисует только её слой). Родители до корня карты
	# тоже должны нести слой — иначе вьюпорт её не нарисует
	_brush = _EnemyMask.new()
	_brush.name = "EnemyMaskBrush"
	_brush.visibility_layer = ENEMY_LAYER
	var sm := ShaderMaterial.new()
	sm.shader = ENEMY_MASK_SHADER
	_brush.material = sm
	_brush.z_index = 4096
	_brush.z_as_relative = false
	_map.add_child(_brush)
	var p: Node = _map
	while p and p != _map.get_parent():
		if p is CanvasItem:
			(p as CanvasItem).visibility_layer |= ENEMY_LAYER
		p = p.get_parent()
	# Основной экран слой кисти не рисует
	_prev_cull = get_viewport().canvas_cull_mask
	get_viewport().canvas_cull_mask = _prev_cull & ~ENEMY_LAYER
	var tex := _evp.get_texture()
	for m in _mats:
		m.set_shader_parameter("enemy_mask", tex)


func _exit_tree() -> void:
	if _prev_cull != 0 and get_viewport():
		get_viewport().canvas_cull_mask = _prev_cull


const HouseInterior := preload("res://Levels/house_interior.gd")

## Кисть маски врагов: кадры врагов в кадре, сплошные, альфа — ноги
class _EnemyMask extends Node2D:
	var rect := Rect2()
	var count := 0

	func _draw() -> void:
		count = 0
		var list := []
		var hero := get_tree().get_first_node_in_group("player") as Node2D
		for e in get_tree().get_nodes_in_group("enemy"):
			if not (e is Node2D) or not (e as Node2D).is_visible_in_tree():
				continue
			if e.get("is_dead") == true:
				continue
			var p := (e as Node2D).global_position
			if not rect.grow(80.0).has_point(p):
				continue
			# Враг в доме, герой снаружи (или наоборот): контур выдал бы засаду
			if hero and HouseInterior.separated(get_tree(), p, hero.global_position):
				continue
			list.append(e)
		list.sort_custom(func(a, b): return a.global_position.y < b.global_position.y)
		for e: Node2D in list:
			var enc := clampf(0.1 + 0.9 * (e.global_position.y - rect.position.y) / maxf(rect.size.y, 1.0), 0.1, 1.0)
			for s in e.find_children("*", "AnimatedSprite2D", true, false):
				var a := s as AnimatedSprite2D
				if a.sprite_frames == null or not a.is_visible_in_tree() or String(a.name).to_lower().contains("shadow"):
					continue
				if not a.sprite_frames.has_animation(a.animation):
					continue
				var tex := a.sprite_frames.get_frame_texture(a.animation, a.frame)
				if tex == null:
					continue
				var sz := tex.get_size()
				var off := a.offset
				if a.centered:
					off -= sz * 0.5
				# Отражение — как у самого спрайта: тот же прямоугольник,
				# картинка перевёрнута внутри (отрицательная ширина)
				draw_set_transform_matrix(global_transform.affine_inverse() * a.global_transform)
				var dst := Rect2(off, sz)
				if a.flip_h:
					dst.size.x = -dst.size.x
				if a.flip_v:
					dst.size.y = -dst.size.y
				draw_texture_rect(tex, dst, false, Color(1, 1, 1, enc))
				count += 1
		draw_set_transform_matrix(Transform2D.IDENTITY)


## Ниже ВЫСОКОГО пресета normal_maps.gd не ставит общему материалу
## OcclusionFade свой fade_lit — материал остаётся occlusion_fade_plain, и
## дома, стены и пропсы были без силуэтов (только кроны). Ставим ему тот же
## шейдер с силуэтами, но без света по нормалям; параметры переносятся
func _upgrade_plain_fade(map: Node) -> void:
	var of := map.get_node_or_null("OcclusionFade")
	var fade: ShaderMaterial = of.get("_material") if of else null
	if fade == null or fade.shader != FADE_PLAIN:
		return
	var keep := {}
	for u in fade.shader.get_shader_uniform_list(true):
		var nm := str(u["name"])
		keep[nm] = fade.get_shader_parameter(nm)
	fade.shader = FADE_SIL
	for nm in keep:
		if keep[nm] != null:
			fade.set_shader_parameter(nm, keep[nm])


## ── Силуэт только за постройками ──
## Общий материал OcclusionFade стоит на всём в Objects — и на домах, и на
## бочках, телегах, корзинах. Силуэт на мелком пропсе выглядит как ошибка
## (герой «под» бочкой в обводке), поэтому пропсам — копия материала, которую
## скрипт не трогает: без силуэта и без окна прозрачности, обычная сортировка.
## Постройки — дома, стены, башни, ворота, баррикады и завалы проулков. Кроны
## деревьев (тайлы лесов и их материалы ветра) — тоже без силуэта
const BUILDING_ROUTE := ["bar2_", "ac_"]
const BUILDING_NAMES := ["W4_", "TC_Side", "BO_InnerGate", "BO_OuterGate", "BO_TempleGate",
	"BO_ArenaWall", "BO_BaldrStatue"]
const YARD_SMALL := ["b_kennel", "b_beehives", "b_cellar"]

var _prop_mat: ShaderMaterial


func _split_props(map: Node) -> void:
	var of := map.get_node_or_null("OcclusionFade")
	var fade: ShaderMaterial = of.get("_material") if of else null
	var objects := map.get_node_or_null("Objects")
	if fade == null or objects == null:
		return
	_prop_mat = fade.duplicate() as ShaderMaterial
	_prop_mat.set_meta("no_silhouette", true)
	_prop_mat.set_shader_parameter("occlusion_min_alpha", 1.0)
	var n := _split_walk(objects, fade)
	stats["prop_materials"] = n


func _split_walk(root: Node, fade: ShaderMaterial) -> int:
	var n := 0
	for c in root.get_children():
		if c is TileMapLayer and (c as TileMapLayer).material == fade:
			# Слой целиком (деревья, пропсы) — без силуэта, кроме башен
			(c as TileMapLayer).material = _prop_mat
			n += 1
			if (c as TileMapLayer).tile_set:
				n += _keep_towers((c as TileMapLayer).tile_set, fade)
		elif c is CanvasItem and (c as CanvasItem).material == fade and not _is_building(c):
			(c as CanvasItem).material = _prop_mat
			n += 1
		n += _split_walk(c, fade)
	return n


## Башни (hd_prop tower*) в тайловых слоях Objects — постройки: им на тайл
## общий материал с силуэтом, остальной слой рисуется без него
func _keep_towers(ts: TileSet, fade: ShaderMaterial) -> int:
	var n := 0
	for si in ts.get_source_count():
		var src := ts.get_source(ts.get_source_id(si)) as TileSetAtlasSource
		if src == null or not str(src.get_meta("hd_prop", "")).begins_with("tower"):
			continue
		for ti in src.get_tiles_count():
			var coords := src.get_tile_id(ti)
			for ai in src.get_alternative_tiles_count(coords):
				var td := src.get_tile_data(coords, src.get_alternative_tile_id(coords, ai))
				if td and td.material == null:
					td.material = fade
					n += 1
	return n


func _is_building(n: Node) -> bool:
	for k in ["house", "village_v2", "art3"]:
		if n.has_meta(k):
			return true
	if n.has_meta("town_v2"):
		return str(n.get_meta("town_v2")) != "lantern"
	if str(n.get_meta("temple_court", "")) == "wall_run":
		return true
	# Дворовые постройки — кроме тех, что ниже героя (будка, ульи, погреб)
	var yard := str(n.get_meta("yard_v1", ""))
	if (yard.begins_with("b_") and not yard in YARD_SMALL) or yard.begins_with("storehouse"):
		return true
	var route := str(n.get_meta("route_v1", ""))
	for p in BUILDING_ROUTE:
		if route.begins_with(p):
			return true
	if str(n.get_meta("hd_prop", "")).begins_with("tower"):
		return true
	var nm := String(n.name)
	for p in BUILDING_NAMES:
		if nm.begins_with(p):
			return true
	return false


func _walk(n: Node) -> void:
	for c in n.get_children():
		if c is CanvasItem:
			_take((c as CanvasItem).material)
		if c is TileMapLayer and (c as TileMapLayer).tile_set:
			var ts := (c as TileMapLayer).tile_set
			for si in ts.get_source_count():
				var src := ts.get_source(ts.get_source_id(si)) as TileSetAtlasSource
				if src == null:
					continue
				for ti in src.get_tiles_count():
					var coords := src.get_tile_id(ti)
					for ai in src.get_alternative_tiles_count(coords):
						var td := src.get_tile_data(coords, src.get_alternative_tile_id(coords, ai))
						if td:
							_take(td.material)
		_walk(c)


func _take(m: Material) -> void:
	var sm := m as ShaderMaterial
	if sm == null or not (sm.shader == FADE_LIT or sm.shader == WIND_FADE or sm.shader == FADE_SIL):
		return
	if sm.has_meta("no_silhouette"):
		# Пропс: без силуэта и без окна прозрачности
		sm.set_shader_parameter("occlusion_min_alpha", 1.0)
		return
	if not _mats.has(sm):
		_mats.append(sm)


## Тело героя — на слой маски (и все родители до карты: вьюпорт рисует
## предмет, только если слой есть у него и у каждого родителя)
func _bind(hero: Node2D) -> void:
	_hero = hero
	for s in hero.find_children("*", "Node2D", true, false):
		if not (s is Sprite2D or s is AnimatedSprite2D):
			continue
		if _under_layer(s, hero) or String(s.name).to_lower().contains("shadow"):
			continue
		var p: Node = s
		while p and p != _map.get_parent():
			if p is CanvasItem:
				(p as CanvasItem).visibility_layer |= MASK_LAYER
			p = p.get_parent()


func _under_layer(n: Node, top: Node) -> bool:
	var p := n.get_parent()
	while p and p != top:
		if p is CanvasLayer:
			return true
		p = p.get_parent()
	return false


func _process(delta: float) -> void:
	if not is_instance_valid(_hero):
		var h := get_tree().get_first_node_in_group("player") as Node2D
		if h and _map.is_ancestor_of(h):
			_bind(h)
	var want := 0.0
	if is_instance_valid(_hero) and _hero.is_visible_in_tree():
		want = 1.0
		var center := _hero.global_position + MASK_CENTER
		_cam.global_position = center
		var rect := Rect2(center - Vector2(MASK_SIZE) * 0.5, Vector2(MASK_SIZE))
		var fx := get_parent().get_node_or_null("FireFX")
		var w := 0.0
		if fx and fx.has_method("warmth_at"):
			w = float(fx.call("warmth_at", _hero.global_position))
		_warm = move_toward(_warm, w, delta * 1.5)
		for m in _mats:
			m.set_shader_parameter("hero_mask_rect", Vector4(rect.position.x, rect.position.y, rect.size.x, rect.size.y))
	_on = move_toward(_on, want, delta * 3.0)
	# Ночной CanvasModulate умножит цвет силуэта — заранее делим на него
	var comp := Vector3.ONE
	var nm := _map.get_node_or_null("NightModulate") as CanvasModulate
	if nm and nm.visible:
		comp = Vector3(1.0 / maxf(nm.color.r, 0.08), 1.0 / maxf(nm.color.g, 0.08), 1.0 / maxf(nm.color.b, 0.08))
	var col := MOON.lerp(WARM, _warm)
	for m in _mats:
		m.set_shader_parameter("hero_sil_on", _on)
		m.set_shader_parameter("hero_sil_comp", comp)
		m.set_shader_parameter("hero_sil_color", col)
	if enemies_on:
		_update_enemies(delta)


## Маска врагов идёт за камерой игрока: видимая часть мира + запас.
## Если в кадре нет ни одного врага — силуэты выключены (шейдеры не делают
## лишних выборок)
func _update_enemies(delta: float) -> void:
	var cam := get_viewport().get_camera_2d()
	if cam == null:
		return
	var view := get_viewport().get_visible_rect().size / cam.zoom
	var center := cam.get_screen_center_position()
	var rect := Rect2(center - view * 0.5, view).grow(ENEMY_MARGIN)
	# Тексель — мировой пиксель, но не больше ENEMY_MASK_MAX
	var k := minf(1.0, minf(_mask_max.x / rect.size.x, _mask_max.y / rect.size.y))
	var want_size := Vector2i(ceili(rect.size.x * k), ceili(rect.size.y * k))
	if _evp.size != want_size:
		_evp.size = want_size
	_ecam.zoom = Vector2(k, k)
	_ecam.global_position = rect.get_center()
	_brush.set("rect", rect)
	_brush.queue_redraw()
	var any: bool = int(_brush.get("count")) > 0
	_e_on = move_toward(_e_on, 1.0 if any else 0.0, delta * 3.0)
	for m in _mats:
		m.set_shader_parameter("enemy_mask_rect", Vector4(rect.position.x, rect.position.y, rect.size.x, rect.size.y))
		m.set_shader_parameter("enemy_sil_on", _e_on)
		m.set_shader_parameter("enemy_sil_color", ENEMY)
