extends RefCounted
## KeyGlyph.gd — клавиша или кнопка мыши одним значком: тёмная плашка
## с каймой (клавиатура) или мышь с подсвеченной кнопкой/колесом.
## Общая для памятки по управлению (ControlsPanel.gd) и подсказок по ходу
## игры (reference_map_level/scripts/control_hints.gd) — чтобы кнопки
## выглядели одинаково везде.
##
## Клавиша — подпись как в раскладке ("W", "Shift", "Пробел" — переводится
## через tr()); мышь — "LMB", "RMB", "MMB", "WHEEL"; "+" и "/" — просто знак.

const Style := preload("res://Main_Menu/scripts/MenuStyle.gd")

const KEY_EDGE := Color(1, 1, 1, 0.24)
const KEY_FILL := Color(0.0, 0.0, 0.0, 0.6)
const MOUSE := ["LMB", "RMB", "MMB", "WHEEL"]


## Ширина значка без рисования (для раскладки строки)
static func width(font: Font, k: String, fs := 16) -> float:
	if k == "+" or k == "/":
		return 12.0
	if k in MOUSE:
		return 28.0 + (14.0 if k == "WHEEL" else 0.0)
	var tw := font.get_string_size(TranslationServer.translate(k), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	return maxf(36.0, tw + 20.0)


## Рисует значок левым краем в left_mid.x, центром по вертикали left_mid.y.
## Возвращает его ширину
static func draw(ci: CanvasItem, font: Font, k: String, left_mid: Vector2, fs := 16, alpha := 1.0) -> float:
	if k == "+" or k == "/":
		ci.draw_string(font, left_mid + Vector2(0, 7), k, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(Style.TEXT_DIM, Style.TEXT_DIM.a * alpha))
		return 12.0
	if k in MOUSE:
		return _mouse(ci, k, left_mid, alpha)
	var label := TranslationServer.translate(k)
	var kw := width(font, k, fs)
	var r := Rect2(left_mid + Vector2(0, -17), Vector2(kw, 34))
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(KEY_FILL, KEY_FILL.a * alpha)
	sb.border_color = Color(KEY_EDGE, KEY_EDGE.a * alpha)
	sb.set_border_width_all(1)
	sb.border_width_bottom = 2
	sb.set_corner_radius_all(3)
	ci.draw_style_box(sb, r)
	UiArt.nine(ci, "common/keycap", r, Color(1, 1, 1, alpha), 0.5)
	ci.draw_string(font, Vector2(r.position.x, r.get_center().y + 5), label, HORIZONTAL_ALIGNMENT_CENTER, kw, fs, Color(Style.TEXT, Style.TEXT.a * alpha))
	return kw


## Мышь: корпус, линия между кнопками, нужная кнопка/колесо — золотом
static func _mouse(ci: CanvasItem, k: String, left_mid: Vector2, alpha: float) -> float:
	var w := 28.0
	var h := 40.0
	var edge := Color(KEY_EDGE, KEY_EDGE.a * alpha)
	var hi := Color(Style.GOLD_HI, 0.9 * alpha)
	var r := Rect2(left_mid + Vector2(0, -h * 0.5), Vector2(w, h))
	var c := r.get_center()
	var body := PackedVector2Array()
	for i in 25:
		var a := PI + i * PI / 24.0
		body.append(Vector2(c.x + cos(a) * w * 0.5, r.position.y + 13 + sin(a) * 13))
	body.append(Vector2(r.end.x, r.end.y - 11))
	for i in 25:
		var a := i * PI / 24.0
		body.append(Vector2(c.x + cos(a) * w * 0.5, r.end.y - 11 + sin(a) * 11))
	ci.draw_colored_polygon(body, Color(KEY_FILL, KEY_FILL.a * alpha))
	var split_y := r.position.y + 15
	if k == "LMB" or k == "RMB":
		ci.draw_colored_polygon(_button_shape(r, split_y, k == "LMB"), hi)
	var loop := body.duplicate()
	loop.append(body[0])
	ci.draw_polyline(loop, edge, 1.3, true)
	ci.draw_line(Vector2(r.position.x + 1, split_y), Vector2(r.end.x - 1, split_y), edge, 1.0)
	ci.draw_line(Vector2(c.x, r.position.y + 1), Vector2(c.x, split_y), edge, 1.0)
	# Колесо
	var wheel := Rect2(c.x - 3, r.position.y + 5, 6, 9)
	ci.draw_rect(wheel, hi if (k == "MMB" or k == "WHEEL") else Color(1, 1, 1, 0.15 * alpha))
	if k == "WHEEL":
		for s: float in [-1.0, 1.0]:
			var tip := Vector2(r.end.x + 8, c.y + s * 9)
			ci.draw_polyline(PackedVector2Array([tip + Vector2(-4, -s * 4), tip, tip + Vector2(4, -s * 4)]), Color(Style.GOLD, alpha), 1.5, true)
		return w + 14.0
	return w


## Левая/правая кнопка мыши: четверть скруглённого верха корпуса
static func _button_shape(r: Rect2, split_y: float, left: bool) -> PackedVector2Array:
	var cx := r.get_center().x
	var arc_c := Vector2(cx, r.position.y + 13)
	var out := PackedVector2Array()
	var a0 := PI if left else PI * 1.5
	for i in 13:
		var a := a0 + i * (PI * 0.5) / 12.0
		out.append(arc_c + Vector2(cos(a) * r.size.x * 0.5, sin(a) * 13.0))
	if left:
		out.append(Vector2(cx, split_y))
		out.append(Vector2(r.position.x, split_y))
	else:
		out.append(Vector2(r.end.x, split_y))
		out.append(Vector2(cx, split_y))
	return out
