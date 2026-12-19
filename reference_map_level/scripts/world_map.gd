extends Node
## world_map.gd — карта Хольмвика по клавише M (действие "map"); узел
## WorldMap создаёт RouteGuide.
##
## Картинка — сама карта уровня сверху, приглушённая (tools/holmvik_map.gd).
## На ней: где герой (золотая метка по направлению взгляда), зажжённые костры
## с названиями, цель — Храм Света Бальдра, названия районов и дома, которые
## можно обыскать. Дом появляется, только когда герой сам его нашёл
## (Levels/house_interior.gd, is_found): подсвечен — внутри ещё что-то есть,
## тусклый с галочкой — обыскан.
##
## Колесо приближает к курсору, левая (или средняя) кнопка тащит карту, WASD и
## стрелки двигают, пробел возвращает к герою. Игру не останавливает (кооп), но
## герой стоит: иначе щелчки по карте были бы ударами. Получил урон — карта
## закрывается сама. M или Esc — закрыть.

const Style := preload("res://Main_Menu/scripts/MenuStyle.gd")
const KeyGlyph := preload("res://Main_Menu/scripts/KeyGlyph.gd")
const RouteGuide := preload("res://reference_map_level/scripts/route_guide.gd")

const MAP_TEX := "res://reference_map_level/textures/holmvik_map.webp"
const HOUSE_ICON := preload("res://reference_map_level/textures/map_house.svg")
## Какой прямоугольник мира на картинке — как в tools/holmvik_map.gd
const WORLD := Rect2(-3008, -690, 9008, 5106)
## Цель пути (как goal у RouteGuide)
const GOAL := Vector2(1090, 1050)
const GOAL_NAME := "Храм Света Бальдра"
## Подписи мест снаружи стен
const EXTRA_LABELS := [["Дорога на Хольмвик", Vector2(1080, 3480)]]

## 1 — вся карта, ZOOM_MAX — самый близкий вид; шаг одного щелчка колеса
const ZOOM_MAX := 5.0
const ZOOM_STEP := 1.25
## Как быстро масштаб догоняет колесо (1/с) и скорость WASD, px экрана/с
const ZOOM_SPEED := 14.0
const PAN_SPEED := 900.0
## Наведение на метку дома, px экрана
const HOVER_RADIUS := 22.0

var _layer: CanvasLayer
## Затемнение, шапка и подвал; внутри — _map (обрезает по рамке) и _top (рамка)
var _view: Control
var _map: Control
var _top: Control
var _tex: Texture2D
var _glow: GradientTexture2D
var _font: Font
var _caps: Font
var _italic: Font
var _open := false
var _t := 0.0
var _audio: AudioStreamPlayer

var _zoom := 1.0
var _zoom_to := 1.0
var _center := WORLD.get_center()
## Точка мира под курсором в момент прокрутки и где она на экране
var _anchor := Vector2.ZERO
var _anchor_at := Vector2.ZERO
## Плавный возврат к герою (пробел)
var _to_hero := false
var _drag := false
var _mouse := Vector2(-1, -1)
var _locked: Node2D
var _health := 0.0


func _ready() -> void:
	_tex = load(MAP_TEX) as Texture2D
	_font = Style.font()
	_caps = Style.caps_font()
	_italic = Style.italic_font()
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.45), Color(1, 1, 1, 0)])
	_glow = GradientTexture2D.new()
	_glow.gradient = g
	_glow.fill = GradientTexture2D.FILL_RADIAL
	_glow.fill_from = Vector2(0.5, 0.5)
	_glow.fill_to = Vector2(1.0, 0.5)
	_layer = CanvasLayer.new()
	_layer.layer = 20
	_layer.visible = false
	add_child(_layer)
	_view = Control.new()
	_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_view.mouse_filter = Control.MOUSE_FILTER_STOP
	_view.draw.connect(_draw_page)
	_layer.add_child(_view)
	_map = Control.new()
	_map.clip_contents = true
	_map.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_map.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_map.draw.connect(_draw_map)
	_view.add_child(_map)
	_top = Control.new()
	_top.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top.draw.connect(_draw_top)
	_view.add_child(_top)
	_audio = Style.ui_player(self)


func _exit_tree() -> void:
	_unlock()


func _input(event: InputEvent) -> void:
	if _tex == null:
		return
	if _open and event is InputEventMouse:
		_mouse_input(event)
		get_viewport().set_input_as_handled()
		return
	if event.is_echo():
		return
	if event.is_action_pressed("map"):
		if _open or _can_open():
			_set_open(not _open)
		get_viewport().set_input_as_handled()
	elif _open and event.is_action_pressed("ui_cancel"):
		_set_open(false)
		get_viewport().set_input_as_handled()
	elif _open and event.is_action_pressed("ui_accept"):
		_to_hero = _hero() != null
		get_viewport().set_input_as_handled()


func _mouse_input(event: InputEventMouse) -> void:
	_mouse = event.position
	if event is InputEventMouseMotion:
		if _drag:
			_move_by(-(event as InputEventMouseMotion).relative)
		return
	var b := event as InputEventMouseButton
	match b.button_index:
		MOUSE_BUTTON_LEFT, MOUSE_BUTTON_MIDDLE:
			_drag = b.pressed and _frame().has_point(b.position)
		MOUSE_BUTTON_WHEEL_UP:
			if b.pressed:
				_zoom_at(b.position, ZOOM_STEP)
		MOUSE_BUTTON_WHEEL_DOWN:
			if b.pressed:
				_zoom_at(b.position, 1.0 / ZOOM_STEP)


## Не поверх магазина, костра и инвентаря и не в коопе, пока лежишь
func _can_open() -> bool:
	var hero := _hero()
	if hero == null or get_tree().paused:
		return false
	var inv = hero.get("inventory_ui")
	return hero.get("is_in_shop") != true and hero.get("_net_down") != true \
			and not (inv != null and inv.visible)


func _set_open(v: bool) -> void:
	if v == _open:
		return
	_open = v
	_layer.visible = v
	_drag = false
	if v:
		Style.play_open(_audio)
		_view.modulate.a = 0.0
		create_tween().tween_property(_view, "modulate:a", 1.0, 0.18)
		# Масштаб остаётся с прошлого раза, а место — всегда вокруг героя
		_zoom_to = _zoom
		_to_hero = false
		_mouse = _view.get_viewport().get_mouse_position()
		_lock()
		if is_instance_valid(_locked):
			_center = _locked.global_position
		_layout()
	else:
		Style.play_back(_audio)
		_unlock()


## Пока карта открыта, герой стоит и не читает ввод — как у костра
func _lock() -> void:
	_locked = _hero()
	if _locked and "is_in_shop" in _locked:
		_locked.set("is_in_shop", true)
	_health = _hero_health()


func _unlock() -> void:
	if is_instance_valid(_locked) and "is_in_shop" in _locked:
		_locked.set("is_in_shop", false)
	_locked = null


func _hero_health() -> float:
	var h = _locked.get("health") if is_instance_valid(_locked) else null
	return float(h) if h != null else 0.0


func _process(delta: float) -> void:
	if not _open:
		return
	var h := _hero_health()
	if not is_instance_valid(_locked) or h < _health - 0.01 or _locked.get("_net_down") == true:
		_set_open(false)
		return
	_health = h
	_t += delta
	_move(delta)
	_layout()
	for c: Control in [_view, _map, _top]:
		c.queue_redraw()


func _hero() -> Node2D:
	return get_tree().get_first_node_in_group("player") as Node2D


# ───────────────────────── вид: масштаб и место ─────────────────────────

## Рамка карты на экране: по центру, с полями под шапку и подвал
func _frame() -> Rect2:
	var vp := _view.get_viewport_rect().size
	var avail := vp - Vector2(120, 224)
	var k := minf(avail.x / WORLD.size.x, avail.y / WORLD.size.y)
	var sz := (WORLD.size * k).round()
	return Rect2(Vector2((vp.x - sz.x) * 0.5, 116 + (avail.y - sz.y) * 0.5).round(), sz)


## px экрана на px мира
func _scale() -> float:
	return _frame().size.x / WORLD.size.x * _zoom


func _to_screen(p: Vector2) -> Vector2:
	return _frame().get_center() + (p - _center) * _scale()


func _to_world(p: Vector2) -> Vector2:
	return _center + (p - _frame().get_center()) / _scale()


func _zoom_at(at: Vector2, k: float) -> void:
	var f := _frame()
	if not f.has_point(at):
		at = f.get_center()
	_to_hero = false
	_anchor = _to_world(at)
	_anchor_at = at
	_zoom_to = clampf(_zoom_to * k, 1.0, ZOOM_MAX)


## Сдвиг на px экрана
func _move_by(px: Vector2) -> void:
	_to_hero = false
	_center += px / _scale()
	_clamp_center()
	# Тащат, пока масштаб ещё догоняет, — держимся того же места под рукой
	_anchor = _to_world(_mouse)
	_anchor_at = _mouse


func _move(delta: float) -> void:
	var v := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if v != Vector2.ZERO:
		_move_by(v * PAN_SPEED * delta)
	if not is_equal_approx(_zoom, _zoom_to):
		_zoom = lerpf(_zoom, _zoom_to, 1.0 - exp(-ZOOM_SPEED * delta))
		if absf(_zoom - _zoom_to) < 0.002:
			_zoom = _zoom_to
		if not _to_hero:
			# Точка под курсором остаётся под курсором
			_center = _anchor - (_anchor_at - _frame().get_center()) / _scale()
	if _to_hero:
		var hero := _hero()
		if hero:
			_center = _center.lerp(hero.global_position, 1.0 - exp(-10.0 * delta))
	_clamp_center()


## За край карты не уехать
func _clamp_center() -> void:
	var half := _frame().size * 0.5 / _scale()
	var lo := WORLD.position + half
	var hi := WORLD.end - half
	_center = Vector2(clampf(_center.x, lo.x, maxf(lo.x, hi.x)), clampf(_center.y, lo.y, maxf(lo.y, hi.y)))


func _layout() -> void:
	_clamp_center()
	var f := _frame()
	_map.position = f.position
	_map.size = f.size


# ───────────────────────── рисование ─────────────────────────

func _houses() -> Array:
	return get_tree().get_nodes_in_group("house_interior").filter(
			func(h): return h.has_method("is_found") and h.is_found())


## Метки растут медленнее карты: на общем виде не слипаются, вблизи заметны
func _mark_scale() -> float:
	return 1.0 + 0.16 * (_zoom - 1.0)


## Затемнение, шапка и подвал
func _draw_page() -> void:
	var vp := _view.get_viewport_rect().size
	_view.draw_rect(Rect2(Vector2.ZERO, vp), Color(0, 0, 0, 0.82))
	_view.draw_string(_caps, Vector2(0, 62), tr("Хольмвик"), HORIZONTAL_ALIGNMENT_CENTER, vp.x, 34, Style.GOLD)
	_view.draw_string(_italic, Vector2(0, 92), tr("Дойди до Храма Света Бальдра"), HORIZONTAL_ALIGNMENT_CENTER, vp.x, 17, Style.TEXT_DIM)
	_draw_footer(vp, _frame().end.y + 52.0)


func _draw_map() -> void:
	# Всё считается в координатах экрана, рисуется — от угла рамки
	var org := _map.position
	_map.draw_set_transform(-org)
	var tl := _to_screen(WORLD.position)
	_map.draw_texture_rect(_tex, Rect2(tl, WORLD.size * _scale()), false)
	var ms := _mark_scale()
	var pulse := 0.5 + 0.5 * sin(_t * 2.2)

	for h in _houses():
		_draw_house(h, ms, pulse)

	# Районы
	for z in RouteGuide.ZONES:
		if String(z[0]) == GOAL_NAME:
			continue
		var zr: Rect2 = z[1]
		_label(_map, _to_screen(zr.get_center()), tr(String(z[0])), roundi(15 * ms), Color(Style.TEXT, 0.85), _caps)
	for e in EXTRA_LABELS:
		_label(_map, _to_screen(e[1]), tr(String(e[0])), roundi(15 * ms), Color(Style.TEXT, 0.85), _caps)

	# Цель — солнце Бальдра
	var g := _to_screen(GOAL)
	_map.draw_circle(g, (16.0 + 4.0 * pulse) * ms, Color(Style.GOLD_HI, 0.18))
	for i in 12:
		var a := Vector2.from_angle(TAU * i / 12.0) * ms
		_map.draw_line(g + a * 8.0, g + a * 14.0, Style.GOLD_HI, 2.0 * ms, true)
	_map.draw_circle(g, 6.0 * ms, Style.GOLD_HI)
	_label(_map, g + Vector2(0, -26) * ms, tr(GOAL_NAME), roundi(17 * ms), Style.GOLD_HI, _font)

	# Зажжённые костры
	for b in get_tree().get_nodes_in_group("bonfire"):
		if not (b is Node2D) or not bool(b.get("lit")):
			continue
		var p := _to_screen((b as Node2D).global_position)
		_map.draw_circle(p, 9.0 * ms, Color(1.0, 0.55, 0.2, 0.25))
		_map.draw_circle(p, 4.5 * ms, Color(1.0, 0.62, 0.28))
		_label(_map, p + Vector2(0, 22) * ms, tr(String(b.get("bonfire_name"))), roundi(14 * ms), Color(1.0, 0.8, 0.6, 0.9), _font)

	# Герой
	var hero := _hero()
	if hero:
		var hp := _to_screen(hero.global_position)
		var dir := Vector2.UP
		var ld = hero.get("last_direction")
		if ld is String and hero.has_method("direction_to_vector"):
			dir = (hero.call("direction_to_vector", ld) as Vector2).normalized()
		_map.draw_circle(hp, (13.0 + 3.0 * pulse) * ms, Color(Style.GOLD, 0.22))
		var side := dir.orthogonal()
		var tri := PackedVector2Array([hp + dir * 11.0 * ms, hp + (-dir * 6.0 + side * 7.0) * ms,
				hp - dir * 2.0 * ms, hp + (-dir * 6.0 - side * 7.0) * ms])
		_map.draw_colored_polygon(tri, Style.GOLD_HI)
		_map.draw_polyline(tri + PackedVector2Array([tri[0]]), Color(0, 0, 0, 0.8), 1.5, true)


## Найденный дом: пока внутри что-то есть — тёплое сияние по всему дому и
## яркий значок, обыскан — тусклый значок с галочкой
func _draw_house(h: Node, ms: float, pulse: float) -> void:
	var wr: Rect2 = h.map_rect()
	var c := _to_screen(wr.get_center())
	if h.is_searched():
		_icon(_map, c, 22.0 * ms, true)
		return
	var halo := (wr.size * _scale() * 1.7).max(Vector2(84, 84) * ms)
	var far := 1.0 - (_zoom - 1.0) / (ZOOM_MAX - 1.0)   # издалека сияние ярче: дом там мелкий
	_map.draw_texture_rect(_glow, Rect2(c - halo * 0.5, halo), false,
			Color(1.0, 0.74, 0.32, 0.42 + 0.3 * far + 0.2 * pulse))
	_icon(_map, c, 30.0 * ms, false)


func _icon(ci: Control, c: Vector2, size: float, searched: bool) -> void:
	var r := Rect2(c - Vector2(size, size) * 0.5, Vector2(size, size))
	ci.draw_texture_rect(HOUSE_ICON, r, false, Color(0.62, 0.58, 0.52, 0.85) if searched else Color(1.0, 0.86, 0.5))
	if searched:
		var k := size / 22.0
		var at := r.end - Vector2(5, 5) * k
		var tick := PackedVector2Array([at + Vector2(-5, -1) * k, at + Vector2(-1, 3) * k, at + Vector2(6, -6) * k])
		ci.draw_polyline(tick, Color(0, 0, 0, 0.85), 5.0 * k, true)
		ci.draw_polyline(tick, Color(0.72, 0.8, 0.55), 2.4 * k, true)


## Рамка и подсказка под курсором — поверх карты
func _draw_top() -> void:
	var f := _frame()
	UiArt.nine(_top, "common/frame_c", f.grow(10))
	if _drag or not f.has_point(_mouse):
		return
	var best: Node = null
	var dist := HOVER_RADIUS * _mark_scale()
	for h in _houses():
		var d := _to_screen((h.map_rect() as Rect2).get_center()).distance_to(_mouse)
		if d < dist:
			dist = d
			best = h
	if best == null:
		return
	var text := tr("Обыскан") if best.is_searched() else tr("Можно обыскать")
	var w := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x + 28.0
	var at := _mouse + Vector2(18, -44)
	at = at.clamp(f.position + Vector2(6, 6), f.end - Vector2(w + 6, 40))
	_top.draw_style_box(Style.panel_box(3), Rect2(at, Vector2(w, 34)))
	_top.draw_string(_font, at + Vector2(14, 23), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18,
			Style.TEXT_DIM if best.is_searched() else Style.GOLD_HI)


## Подвал: управление слева направо; условные знаки домов — когда есть что пояснять
func _draw_footer(vp: Vector2, y: float) -> void:
	var items := [[["WHEEL"], "Масштаб"], [["LMB"], "Двигать"], [["Пробел"], "К герою"], [["M", "/", "Esc"], "Закрыть"]]
	var gap := 40.0
	var legend: Array = []
	var houses := _houses()
	if houses.any(func(h): return not h.is_searched()):
		legend.append(false)
	if houses.any(func(h): return h.is_searched()):
		legend.append(true)
	var total := -gap
	for it in items:
		for k in it[0]:
			total += KeyGlyph.width(_font, k) + 8.0
		total += _text_w(it[1]) + 4.0 + gap
	for searched in legend:
		total += 34.0 + _text_w("Обыскан" if searched else "Можно обыскать") + gap
	var x := (vp.x - total) * 0.5
	for searched in legend:
		_icon(_view, Vector2(x + 13, y), 26.0, searched)
		x = _text(x + 34.0, y, "Обыскан" if searched else "Можно обыскать", Style.TEXT_DIM) + gap
	for it in items:
		for k in it[0]:
			x += KeyGlyph.draw(_view, _font, k, Vector2(x, y)) + 8.0
		x = _text(x + 4.0, y, it[1], Style.TEXT) + gap


func _text_w(key: String) -> float:
	return _font.get_string_size(tr(key), HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x


func _text(x: float, y: float, key: String, col: Color) -> float:
	_view.draw_string(_font, Vector2(x, y + 7), tr(key), HORIZONTAL_ALIGNMENT_LEFT, -1, 18, col)
	return x + _text_w(key)


## Подпись по центру точки, с тёмной обводкой — читается на любом фоне
func _label(ci: Control, at: Vector2, text: String, fs: int, col: Color, font: Font) -> void:
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var p := Vector2(at.x - w * 0.5, at.y + fs * 0.35)
	ci.draw_string_outline(font, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 7, Color(0, 0, 0, 0.85 * col.a))
	ci.draw_string(font, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
