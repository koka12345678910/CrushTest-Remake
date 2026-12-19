extends Node2D
## Интерьер дома, в который можно просто зайти — без кнопки взаимодействия.
##
## Снаружи виден цельный спрайт дома (exterior), интерьер спрятан. Как только
## игрок оказывается в одной из комнат (rooms), всё плавно меняется местами:
## дом снаружи растворяется, проступает интерьер со своим тёплым светом, а
## улица уходит в темноту (Shade — полигон с Shaders/indoor_shade.gdshader,
## "дыра" в нём точно по комнатам). Заодно в доме не бывает неба: лунные
## лучи и капли дождя гаснут, а шум дождя становится глуше — как за стенами.
##
## Этажи — дочерние узлы Floor0, Floor1… (в каждом Visuals, Lights и оклюдеры
## стен). Стены первого этажа — обычные StaticBody2D (слой 1, работают
## всегда, и снаружи тоже — комнаты совпадают с корпусом дома). Стены верхнего
## этажа — на своём слое upper_layer: с ними сталкивается только игрок наверху.
##
## Лестница (stairs_rect) общая для обоих этажей. Пока игрок поднимается по
## ней, первый этаж так же плавно растворяется, а второй проступает поверх —
## без затемнения и переноса. С середины пролёта игрок уже "наверху": он
## сталкивается со стенами второго этажа (перила первого больше не мешают
## сойти с лестницы влево, на второй этаж) и сам на слое upper_body_layer,
## которого не видит никто — враги снизу теряют его из виду и не бьют сквозь
## пол. Спустился ниже середины — всё обратно.
##
## Узел собирает tools/graveyard_generator.gd (house_interior()).

## Спрайт дома снаружи
@export var exterior_path: NodePath
## Комнаты в координатах этого узла: внутри них игрок считается "в доме"
@export var rooms: Array[Rect2] = []
@export var fade_time := 0.45
## Насколько темнеет улица, пока игрок внутри (альфа затемнения)
@export var outside_darkness := 0.62
## Громкость дождя, слышного из-под крыши (см. level_music_manager.gd)
@export var rain_volume_inside := -26.0
## Размер героя внутри (картинка и коллизия), 1 — как на улице
@export var inside_scale := 0.8
## Находки внутри (Levels/loot/loot_item.gd): с улицы не светятся сквозь дом и
## не поднимаются через стену
@export var contents: Array[NodePath] = []
## Что ещё закрывает комнаты с улицы (предметы за домом) — гаснет вместе с ним
@export var covers: Array[NodePath] = []
## Яркость комнат без огня, одинаковая днём и ночью: под крышей время суток не
## видно. 0 — комнаты красит общий свет мира (дома кладбища)
@export_range(0.0, 1.0) var ambient := 0.0

@export_group("Лестница")
## Ступени между перилами (низ — первый этаж, верх — второй)
@export var stairs_rect := Rect2()
## На какой доле пролёта (0 — низ, 1 — верх) второй этаж начинает
## проступать и где уже виден целиком
@export var blend_from := 0.3
@export var blend_to := 0.8
## Слой стен верхнего этажа и слой самого игрока, пока он наверху
@export_flags_2d_physics var upper_layer := 512
@export_flags_2d_physics var upper_body_layer := 1024

const BODY_LIGHT_BIT := 8
## Ближе этого к открытой двери (снаружи) герой замечает, что сюда можно войти,
## и дом попадает на карту (reference_map_level/scripts/world_map.gd)
const NOTICE_RADIUS := 110.0
const LootUI := preload("res://Levels/loot/loot_ui.gd")
const HOUSE_ICON := preload("res://reference_map_level/textures/map_house.svg")

@onready var _shade: CanvasItem = $Shade

var _exterior: CanvasItem
var _covers: Array[CanvasItem] = []
var _floors: Array[Node2D] = []
## Этаж, к которому игрок сейчас относится (стены, видимость для врагов)
var _floor := 0
## Сколько видно второго этажа: 0 — только первый, 1 — только второй
var _blend := 0.0
var _inside := false
var _t := 0.0
var _tween: Tween
var _base_energy := {}
var _light_floor := {}
var _clock := 0.0
var _saved_player := {}
var _door_light: PointLight2D
var _door_energy := 0.0
## id находок этого дома (loot_item.gd, loot_id). Пусто — искать тут нечего,
## на карту дом не попадает
var _loot_ids: Array[String] = []
var _found := false


func _ready() -> void:
	add_to_group("house_interior")
	_exterior = get_node_or_null(exterior_path) as CanvasItem
	for ch in get_children():
		if ch.name.begins_with("Floor"):
			_floors.append(ch)
			for l in ch.get_node("Lights").get_children():
				_base_energy[l] = (l as Light2D).energy
				_light_floor[l] = _floors.size() - 1
	var mat := _shade.material as ShaderMaterial
	mat.set_shader_parameter("rect_count", mini(rooms.size(), 4))
	for i in mini(rooms.size(), 4):
		var r := Rect2(to_global(rooms[i].position), rooms[i].size * global_scale)
		mat.set_shader_parameter("rect%d" % i, Vector4(r.position.x, r.position.y, r.size.x, r.size.y))
	for p in covers:
		var c := get_node_or_null(p) as CanvasItem
		if c:
			_covers.append(c)
	_door_light = get_node_or_null("DoorLight") as PointLight2D
	if _door_light:
		_door_energy = _door_light.energy
	_apply(0.0)
	# После _ready всего уровня: находки могут стоять в дереве и после дома
	_collect_loot.call_deferred()


func _process(delta: float) -> void:
	_clock += delta
	var player := get_tree().get_first_node_in_group("player") as Node2D
	var inside := player != null and contains_point(player.global_position)
	if inside != _inside:
		_set_inside(inside)
	if not _found and player and not _loot_ids.is_empty() and (inside or _at_door(player.global_position)):
		_notice(player)
	if player and _floors.size() > 1:
		_update_stairs(player, delta)
	if _t > 0.0:
		_update_lights()
	if _door_light:
		# Днём отсвет из двери слабее, ночью виден с другой стороны улицы
		var night := clampf((_world_comp() - 1.0) / 1.5, 0.0, 1.0)
		_door_light.energy = _door_energy * (1.0 - _t) * lerpf(0.45, 1.0, night) * _flicker()


## Что в доме лежит: contents и всё, что стоит в его комнатах
func _collect_loot() -> void:
	var opened := false
	for l in get_tree().get_nodes_in_group("loot"):
		var loot := l as Node2D
		if String(loot.get("ground_id")) != "":
			continue   # выпало из врага, а не спрятано в доме
		if not contains_point(loot.global_position) and not contents.has(get_path_to(loot)):
			continue
		# Положено в комнату, но не вписано в contents: тоже прячем от улицы
		if not contents.has(get_path_to(loot)):
			contents.append(get_path_to(loot))
			loot.call("set_revealed", _t)
		var id: String = loot.call("loot_id")
		_loot_ids.append(id)
		opened = opened or SaveManager.is_loot_taken(id)
	# Сохранение старше карты домов: из дома уже что-то взяли — значит, нашли
	_found = opened or SaveManager.is_house_found(house_id())


## Постоянный id дома в сохранении — как у находок (loot_item.gd)
func house_id() -> String:
	var level := owner if owner else get_tree().current_scene
	if level == null:
		return String(get_path())
	return "%s#%s" % [level.scene_file_path, level.get_path_to(self)]


## Отмечать ли дом на карте
func is_found() -> bool:
	return _found


## Всё ли отсюда забрали
func is_searched() -> bool:
	for id in _loot_ids:
		if not SaveManager.is_loot_taken(id):
			return false
	return true


## Дом снаружи в мировых координатах — место метки на карте
func map_rect() -> Rect2:
	var s := _exterior as Sprite2D
	if s:
		return s.global_transform * s.get_rect()
	var r := Rect2()
	for i in rooms.size():
		var g := Rect2(to_global(rooms[i].position), rooms[i].size * global_scale)
		r = g if i == 0 else r.merge(g)
	return r


func _at_door(p: Vector2) -> bool:
	return _door_light != null and p.y > _door_light.global_position.y \
			and p.distance_to(_door_light.global_position) < NOTICE_RADIUS


func _notice(player: Node2D) -> void:
	_found = true
	SaveManager.mark_house_found(house_id(), player)
	LootUI.of(get_tree()).show_pickup(HOUSE_ICON, tr("Дом отмечен на карте"), tr("Сюда можно войти"))


func _update_stairs(player: Node2D, delta: float) -> void:
	var lp := to_local(player.global_position)
	var target := float(_floor)
	if stairs_rect.has_point(lp):
		var p := clampf((stairs_rect.end.y - lp.y) / stairs_rect.size.y, 0.0, 1.0)
		target = smoothstep(blend_from, blend_to, p)
		_set_floor(player, 1 if p > 0.5 else 0)
		# На ступенях смена идёт ровно за шагами игрока
		_blend = target
	else:
		# Сошёл с лестницы, не дойдя до конца перехода, — доводим плавно
		_blend = move_toward(_blend, target, delta / fade_time)
	_apply_floors()


func _set_floor(player: Node2D, f: int) -> void:
	if f == _floor:
		return
	_floor = f
	_set_player_upstairs(player, f > 0)


## Точка (в мировых координатах) внутри какой-либо комнаты этого дома
func contains_point(p: Vector2) -> bool:
	var lp := to_local(p)
	for r in rooms:
		if r.has_point(lp):
			return true
	return false


## Стоят ли точки a и b по разные стороны стен какого-нибудь дома: враг в доме
## не замечает героя на улице, и наоборот (enemy/enemy.gd)
static func separated(tree: SceneTree, a: Vector2, b: Vector2) -> bool:
	for h in tree.get_nodes_in_group("house_interior"):
		if h.contains_point(a) != h.contains_point(b):
			return true
	return false


## Есть ли над точкой крыша прямо сейчас (интерьер показан) — например, чтобы
## не рисовать всплески дождя на полу дома
func is_roofed(p: Vector2) -> bool:
	return _t > 0.5 and contains_point(p)


func _set_inside(value: bool) -> void:
	_inside = value
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if player:
		_set_player_small(player, value)
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_method(_apply, _t, 1.0 if value else 0.0, fade_time)
	var music := get_tree().get_first_node_in_group("level_music")
	if music and music.has_method("set_indoors"):
		music.set_indoors(value, fade_time * 2.0, rain_volume_inside)


## В доме герой чуть меньше — комнаты кажутся просторнее. Картинку плавно
## уменьшает DepthComponent (scale_mul), коллизию и оклюдер тени у ног
## масштабируем сразу. Исходные значения хранятся в meta узлов, поэтому
## повторный вход не накапливает уменьшение
func _set_player_small(player: Node2D, small: bool) -> void:
	var k := inside_scale if small else 1.0
	var depth = player.get_node_or_null("DepthComponent")
	if depth:
		depth.scale_mul = k
	for ch in player.get_children():
		if ch is CollisionShape2D or ch is LightOccluder2D:
			var n := ch as Node2D
			if not n.has_meta("base_scale"):
				n.set_meta("base_scale", n.scale)
				n.set_meta("base_pos", n.position)
			n.scale = (n.get_meta("base_scale") as Vector2) * k
			n.position = (n.get_meta("base_pos") as Vector2) * k


## Наверху игрок сталкивается только со стенами верхнего этажа, а сам — на
## слое, которого не видит никто (зрение и удары врагов, их снаряды). Его
## собственные области (удары, подбор) тоже выключаются, чтобы не бить
## врагов внизу сквозь пол. Внизу всё возвращается как было
func _set_player_upstairs(player: Node2D, up: bool) -> void:
	var body := player as CollisionObject2D
	if body == null:
		return
	if up:
		_saved_player = {"layer": body.collision_layer, "mask": body.collision_mask, "areas": {}}
		body.collision_layer = upper_body_layer
		body.collision_mask = upper_layer
		for a in player.find_children("*", "Area2D", true, false):
			var area := a as Area2D
			_saved_player.areas[area] = [area.collision_layer, area.collision_mask]
			area.collision_layer = 0
			area.collision_mask = 0
	elif not _saved_player.is_empty():
		body.collision_layer = _saved_player.layer
		body.collision_mask = _saved_player.mask
		for area in _saved_player.areas:
			if is_instance_valid(area):
				area.collision_layer = _saved_player.areas[area][0]
				area.collision_mask = _saved_player.areas[area][1]
		_saved_player = {}


func _apply(t: float) -> void:
	_t = t
	_apply_floors()
	_shade.visible = t > 0.0
	(_shade.material as ShaderMaterial).set_shader_parameter("amount", t * outside_darkness)
	if _exterior:
		_exterior.modulate.a = 1.0 - t
		_exterior.visible = t < 1.0
		# Клочки земли у фундамента (ground_blend.gd заводит их после нас)
		var gb := _exterior.get_parent().get_node_or_null("GB_" + String(_exterior.name)) as CanvasItem
		if gb:
			gb.modulate.a = 1.0 - t
	# Клочки земли у тех же предметов — вместе с ними
	for c in _covers:
		if not is_instance_valid(c):
			continue
		c.modulate.a = 1.0 - t
		var tuft := c.get_parent().get_node_or_null("GB_" + String(c.name)) as CanvasItem
		if tuft:
			tuft.modulate.a = 1.0 - t
	for p in contents:
		var loot := get_node_or_null(p)
		if loot and loot.has_method("set_revealed"):
			loot.set_revealed(t)
	_update_lights()
	# Под крышей на героя не светят луна, облака и его холодный ореол — только
	# огонь, поэтому в доме он окрашивается тёплым светом камина и свечей.
	# Слой тела героя — 8 (см. player_spawner.gd, player_shadow)
	var roofed := t > 0.5
	for l in get_tree().get_nodes_in_group("outdoor_light"):
		var light := l as Light2D
		if roofed:
			light.range_item_cull_mask &= ~BODY_LIGHT_BIT
		elif (light.range_item_cull_mask & 1) != 0:
			light.range_item_cull_mask |= BODY_LIGHT_BIT
	# Под крышей неба нет: лучи луны и капли дождя гаснут вместе с улицей
	for ray in get_tree().get_nodes_in_group("moon_rays"):
		(ray as CanvasItem).modulate.a = 1.0 - t
	# Дождь уровня (Levels/rain_system.gd) — пелена, капли и круги на земле
	for rain in get_tree().get_nodes_in_group("rain_fx"):
		(rain as CanvasItem).modulate.a = 1.0 - t
	# Дымка улицы и дым пожарищ в комнату не заходят
	for haze in get_tree().get_nodes_in_group("outdoor_haze"):
		(haze as CanvasItem).self_modulate.a = 1.0 - t
		# Туман карты рисует свой шейдер, прозрачность узла он не видит
		var fog := (haze as CanvasItem).material as ShaderMaterial
		if fog and fog.get_shader_parameter("density") != null:
			if not haze.has_meta("density"):
				haze.set_meta("density", fog.get_shader_parameter("density"))
			fog.set_shader_parameter("density", float(haze.get_meta("density")) * (1.0 - t))
		for ch in haze.get_children():
			if ch is CanvasItem:
				(ch as CanvasItem).modulate.a = 1.0 - t
	var player := get_tree().get_first_node_in_group("player")
	var cam: Node = player.get_node_or_null("Camera2D") if player else null
	if cam:
		for ch in cam.get_children():
			if ch is GPUParticles2D and String(ch.name).begins_with("Rain"):
				(ch as CanvasItem).modulate.a = 1.0 - t


## Первый этаж лежит снизу непрозрачным, второй проступает поверх него с
## прозрачностью _blend — так между ними нет "просвета" на улицу
func _apply_floors() -> void:
	for i in _floors.size():
		var vis := _floors[i].get_node("Visuals") as CanvasItem
		var a := _t if i == 0 else _t * _blend
		vis.modulate.a = a
		vis.visible = a > 0.0 and not (i == 0 and _blend >= 1.0 and _floors.size() > 1)


func _floor_weight(i: int) -> float:
	if _floors.size() < 2:
		return 1.0
	return 1.0 - _blend if i == 0 else _blend


## Во сколько раз мир сейчас темнее дневного (CanvasModulate погоды)
func _world_comp() -> float:
	var c: Color = Weather.ambient_comp()
	return maxf((c.r + c.g + c.b) / 3.0, 0.01)


func _flicker() -> float:
	return 0.88 + 0.07 * sin(_clock * 7.3 + position.x) + 0.05 * sin(_clock * 12.9 + 1.7)


func _update_lights() -> void:
	var dim := 1.0
	if ambient > 0.0:
		# Картинка комнат приводится к ambient; свет множится на неё же, поэтому
		# её огни (только бит комнат) ослабляются в обратную сторону
		var c: Color = Weather.ambient_comp()
		dim = 1.0 / _world_comp()
		for f in _floors:
			var v := f.get_node("Visuals") as CanvasItem
			v.modulate = Color(c.r * ambient, c.g * ambient, c.b * ambient, v.modulate.a)
	for l: Light2D in _base_energy:
		var e: float = _base_energy[l] * _t * _floor_weight(_light_floor[l])
		if l.range_item_cull_mask == 2:
			e *= dim
		# Огонь в камине живой: энергия чуть "дышит" на нескольких частотах
		if l.get_meta("flicker", false):
			e *= 0.88 + 0.07 * sin(_clock * 7.3) + 0.05 * sin(_clock * 12.9 + 1.7)
		l.energy = e
		l.visible = e > 0.0
