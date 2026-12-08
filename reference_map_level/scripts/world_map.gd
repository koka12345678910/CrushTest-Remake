extends Node
## world_map.gd — карта Хольмвика по клавише M (действие "map"); узел
## WorldMap создаёт RouteGuide.
##
## Картинка — сама карта уровня сверху, приглушённая (tools/holmvik_map.gd).
## На ней: где герой (золотая метка по направлению взгляда), зажжённые костры
## с названиями, цель — Храм Света Бальдра, названия районов.
## Игру не останавливает (кооп): открыл, глянул, закрыл — M или Esc.

const Style := preload("res://Main_Menu/scripts/MenuStyle.gd")
const KeyGlyph := preload("res://Main_Menu/scripts/KeyGlyph.gd")
const RouteGuide := preload("res://reference_map_level/scripts/route_guide.gd")

const MAP_TEX := "res://reference_map_level/textures/holmvik_map.webp"
## Какой прямоугольник мира на картинке — как в tools/holmvik_map.gd
const WORLD := Rect2(-3008, -690, 9008, 5106)
## Цель пути (как goal у RouteGuide)
const GOAL := Vector2(1090, 1050)
const GOAL_NAME := "Храм Света Бальдра"
## Подписи мест снаружи стен
const EXTRA_LABELS := [["Дорога на Хольмвик", Vector2(1640, 3480)]]

var _layer: CanvasLayer
var _view: Control
var _tex: Texture2D
var _font: Font
var _caps: Font
var _italic: Font
var _open := false
var _t := 0.0
var _audio: AudioStreamPlayer


func _ready() -> void:
	_tex = load(MAP_TEX) as Texture2D
	_font = Style.font()
	_caps = Style.caps_font()
	_italic = Style.italic_font()
	_layer = CanvasLayer.new()
	_layer.layer = 20
	_layer.visible = false
	add_child(_layer)
	_view = Control.new()
	_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_view.mouse_filter = Control.MOUSE_FILTER_STOP
	_view.draw.connect(_draw_map)
	_layer.add_child(_view)
	_audio = Style.ui_player(self)


func _input(event: InputEvent) -> void:
	if _tex == null or event.is_echo():
		return
	if event.is_action_pressed("map"):
		_set_open(not _open)
		get_viewport().set_input_as_handled()
	elif _open and event.is_action_pressed("ui_cancel"):
		_set_open(false)
		get_viewport().set_input_as_handled()


func _set_open(v: bool) -> void:
	_open = v
	_layer.visible = v
	if v:
		Style.play_open(_audio)
		_view.modulate.a = 0.0
		create_tween().tween_property(_view, "modulate:a", 1.0, 0.18)
	else:
		Style.play_back(_audio)


func _process(delta: float) -> void:
	if _open:
		_t += delta
		_view.queue_redraw()


func _hero() -> Node2D:
	return get_tree().get_first_node_in_group("player") as Node2D


## Прямоугольник картинки на экране: по центру, с полями под шапку и подвал
func _map_rect() -> Rect2:
	var vp := _view.get_viewport_rect().size
	var avail := vp - Vector2(160, 230)
	var k := minf(avail.x / WORLD.size.x, avail.y / WORLD.size.y)
	var sz := WORLD.size * k
	return Rect2(Vector2((vp.x - sz.x) * 0.5, 120 + (avail.y - sz.y) * 0.5), sz)


func _to_screen(r: Rect2, p: Vector2) -> Vector2:
	return r.position + (p - WORLD.position) / WORLD.size * r.size


func _draw_map() -> void:
	var vp := _view.get_viewport_rect().size
	_view.draw_rect(Rect2(Vector2.ZERO, vp), Color(0, 0, 0, 0.82))
	var r := _map_rect()
	_view.draw_texture_rect(_tex, r, false)
	UiArt.nine(_view, "common/frame_c", r.grow(10))

	# Шапка
	_view.draw_string(_caps, Vector2(0, 70), tr("Хольмвик"), HORIZONTAL_ALIGNMENT_CENTER, vp.x, 34, Style.GOLD)
	_view.draw_string(_italic, Vector2(0, 100), tr("Дойди до Храма Света Бальдра"), HORIZONTAL_ALIGNMENT_CENTER, vp.x, 17, Style.TEXT_DIM)

	# Районы
	for z in RouteGuide.ZONES:
		if String(z[0]) == GOAL_NAME:
			continue
		var zr: Rect2 = z[1]
		_label(_to_screen(r, zr.get_center()), tr(String(z[0])), 15, Color(Style.TEXT, 0.62), _caps)
	for e in EXTRA_LABELS:
		_label(_to_screen(r, e[1]), tr(String(e[0])), 15, Color(Style.TEXT, 0.62), _caps)

	# Цель — солнце Бальдра
	var g := _to_screen(r, GOAL)
	var pulse := 0.5 + 0.5 * sin(_t * 2.2)
	_view.draw_circle(g, 16.0 + 4.0 * pulse, Color(Style.GOLD_HI, 0.18))
	for i in 12:
		var a := TAU * i / 12.0
		_view.draw_line(g + Vector2.from_angle(a) * 8.0, g + Vector2.from_angle(a) * 14.0, Style.GOLD_HI, 2.0, true)
	_view.draw_circle(g, 6.0, Style.GOLD_HI)
	_label(g + Vector2(0, -26), tr(GOAL_NAME), 17, Style.GOLD_HI, _font)

	# Зажжённые костры
	for b in get_tree().get_nodes_in_group("bonfire"):
		if not (b is Node2D) or not bool(b.get("lit")):
			continue
		var p := _to_screen(r, (b as Node2D).global_position)
		_view.draw_circle(p, 9.0, Color(1.0, 0.55, 0.2, 0.25))
		_view.draw_circle(p, 4.5, Color(1.0, 0.62, 0.28))
		_label(p + Vector2(0, 22), tr(String(b.get("bonfire_name"))), 14, Color(1.0, 0.8, 0.6, 0.9), _font)

	# Герой
	var hero := _hero()
	if hero:
		var hp := _to_screen(r, hero.global_position)
		var dir := Vector2.UP
		var ld = hero.get("last_direction")
		if ld is String and hero.has_method("direction_to_vector"):
			dir = (hero.call("direction_to_vector", ld) as Vector2).normalized()
		_view.draw_circle(hp, 13.0 + 3.0 * pulse, Color(Style.GOLD, 0.22))
		var side := dir.orthogonal()
		var tri := PackedVector2Array([hp + dir * 11.0, hp - dir * 6.0 + side * 7.0, hp - dir * 2.0, hp - dir * 6.0 - side * 7.0])
		_view.draw_colored_polygon(tri, Style.GOLD_HI)
		_view.draw_polyline(tri + PackedVector2Array([tri[0]]), Color(0, 0, 0, 0.8), 1.5, true)

	# Подвал: как закрыть
	var y := r.end.y + 52.0
	var label := tr("Закрыть")
	var kw := KeyGlyph.width(_font, "M") + 12.0 + KeyGlyph.width(_font, "Esc") + 12.0
	var tw := _font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
	var x := (vp.x - kw - tw) * 0.5
	x += KeyGlyph.draw(_view, _font, "M", Vector2(x, y)) + 6.0
	_view.draw_string(_font, Vector2(x, y + 7), "/", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Style.TEXT_DIM)
	x += 12.0
	x += KeyGlyph.draw(_view, _font, "Esc", Vector2(x, y)) + 12.0
	_view.draw_string(_font, Vector2(x, y + 7), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Style.TEXT)


## Подпись по центру точки, с тёмной обводкой — читается на любом фоне
func _label(at: Vector2, text: String, fs: int, col: Color, font: Font) -> void:
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var p := Vector2(at.x - w * 0.5, at.y + fs * 0.35)
	_view.draw_string_outline(font, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 5, Color(0, 0, 0, 0.75 * col.a))
	_view.draw_string(font, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
