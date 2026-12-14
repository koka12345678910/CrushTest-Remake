extends Node
## light_budget.gd — бюджет света для слабых видеокарт.
##
## Каждая точечная лампа, задевающая кадр, заставляет считать свет у всех
## крупных предметов под ней (земля, туман, стены): на встроенной видеокарте
## 13 ламп на площади стоили ~8 мс из 28. Здесь в каждый момент светят только
## N ближайших к центру кадра ламп (N — от качества графики, "max_lights"),
## остальные плавно гаснут (0.4 с) и совсем отключаются. Герой рядом с огнём
## освещён как обычно — гаснут дальние, на краю кадра.
##
## Работает ПОСЛЕ огня и ночного мерцания (они каждый кадр сами пишут energy)
## и ДО света героя и врагов (hero_light/enemy_light, приоритет 1001): те
## читают уже урезанную яркость. Ламп-«тел» (BodyLight, маска 8) ведёт их
## парная лампа Light.

const FADE_S := 0.4
const RESCAN_S := 6.0
## Лампа в бюджете, пока её место не хуже N + HYST: дрожание расстояний на
## границе не включает и гасит лампы туда-сюда
const HYST := 1
## Лампы тоньше этого (px света) в бюджет не входят: искорки, светляки
const MIN_RADIUS := 40.0

class Lamp:
	var node: PointLight2D
	var follower: PointLight2D
	var base := 0.0
	var written := -1.0
	var f_base := 0.0
	var f_written := -1.0
	var k := 1.0
	var on := true

var _lamps: Array[Lamp] = []
var _scan_t := 0.0
var _map: Node
var _max := 64
var _q_t := 0.0


func setup(map: Node) -> void:
	_map = map
	process_priority = 1000
	_scan()


func _scan() -> void:
	var known := {}
	for l: Lamp in _lamps:
		known[l.node] = l
	var out: Array[Lamp] = []
	for n in _map.find_children("*", "PointLight2D", true, false):
		var pl := n as PointLight2D
		if pl.texture == null or (pl.range_item_cull_mask & 1) == 0:
			continue
		# Тела (маска 8, без бита 1) сюда не попадают; лунный свет — отдельно
		var path := String(_map.get_path_to(pl))
		if path.begins_with("Moonlight") or path.begins_with("Objects/Player") or path.contains("/Lights/"):
			continue
		var r := pl.texture.get_width() * pl.texture_scale * 0.5 * absf(pl.global_scale.x)
		if r < MIN_RADIUS:
			continue
		if known.has(pl):
			out.append(known[pl])
			continue
		var lamp := Lamp.new()
		lamp.node = pl
		lamp.follower = pl.get_parent().get_node_or_null("BodyLight") as PointLight2D
		out.append(lamp)
	# Погасшие лампы, которые больше не ведём, возвращаем в строй
	for l: Lamp in _lamps:
		if not out.has(l):
			_release(l)
	_lamps = out


func _release(l: Lamp) -> void:
	if is_instance_valid(l.node):
		l.node.enabled = true
		if l.written >= 0.0 and absf(l.node.energy - l.written) < 0.00001:
			l.node.energy = l.base
	if is_instance_valid(l.follower):
		l.follower.enabled = true
		if l.f_written >= 0.0 and absf(l.follower.energy - l.f_written) < 0.00001:
			l.follower.energy = l.f_base


func _exit_tree() -> void:
	for l: Lamp in _lamps:
		_release(l)


func _process(delta: float) -> void:
	_q_t -= delta
	if _q_t <= 0.0:
		_q_t = 0.3
		var gq := get_node_or_null("/root/GraphicsQuality")
		_max = int(gq.call("value", "max_lights")) if gq else 64
	_scan_t += delta
	if _scan_t >= RESCAN_S:
		_scan_t = 0.0
		_scan()
	var vp := get_viewport()
	if vp == null:
		return
	var inv := vp.get_canvas_transform().affine_inverse()
	var size := vp.get_visible_rect().size
	var view := Rect2(inv * Vector2.ZERO, Vector2.ZERO).expand(inv * size)
	var center := view.get_center()
	# Кого считаем: лампы, чей свет задевает кадр
	var cand: Array = []
	for l: Lamp in _lamps:
		if not is_instance_valid(l.node):
			continue
		var r := l.node.texture.get_width() * l.node.texture_scale * 0.5 * absf(l.node.global_scale.x)
		var p := l.node.global_position
		var inside := Rect2(p - Vector2(r, r), Vector2(r, r) * 2.0).intersects(view)
		if inside:
			cand.append([l, p.distance_to(center) - r * 0.35])
	cand.sort_custom(func(a, b): return a[1] < b[1])
	for i in cand.size():
		var l: Lamp = cand[i][0]
		var want := i < _max or (l.on and i < _max + HYST)
		l.on = want
	# Лампы вне кадра: пусть остаются как есть (на экране их нет), но яркость
	# их плавно возвращается к 1, если они были притушены
	for l: Lamp in _lamps:
		if not is_instance_valid(l.node):
			continue
		var target := 1.0 if l.on else 0.0
		if not _in(cand, l):
			target = 1.0
			l.on = true
		l.k = move_toward(l.k, target, delta / FADE_S)
		_apply(l)


func _in(cand: Array, l: Lamp) -> bool:
	for c in cand:
		if c[0] == l:
			return true
	return false


func _apply(l: Lamp) -> void:
	if l.written < 0.0 or absf(l.node.energy - l.written) > 0.00001:
		l.base = l.node.energy
	l.node.energy = l.base * l.k
	l.written = l.node.energy
	l.node.enabled = l.k > 0.001
	var fo := l.follower
	if fo and is_instance_valid(fo):
		if l.f_written < 0.0 or absf(fo.energy - l.f_written) > 0.00001:
			l.f_base = fo.energy
		fo.energy = l.f_base * l.k
		l.f_written = fo.energy
		fo.enabled = l.k > 0.001
