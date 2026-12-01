class_name UiArt
extends RefCounted
## ui_art.gd — нарисованный UI (UI/art_v2, листы из GPT по
## Main_Menu/ART_PROMPTS_UI.md, нарезка — tools/slice_ui_v2.gd).
##
## Детали уже уменьшены до игрового размера (макет 1920×1080), поэтому почти
## всё рисуется 1:1. Здесь — загрузка и общие приёмы рисования:
##   nine()   — рамка 9-slice: углы как есть, стороны и середина тянутся;
##   h3()     — полоска с торцами: канал детали (track) ложится ровно на
##              заданный прямоугольник, торцы торчат наружу;
##   h5()     — то же, но с неизменной серединой (ромб полоски концентрации);
##   fill()   — заливка полоски: серая фактура, окрашенная в цвет ресурса.
## Поля и каналы — в пикселях уменьшенных деталей (замерены по профилю
## яркости, см. опцию "measure" нарезки).

const DIR := "res://UI/art_v2/"

## Канал полосок: [левый торец, правый торец, верх канала, высота канала]
const TRACK := {
	"hud/bar_frame": [28, 28, 3, 16],
	"hud/bar_frame_thin": [27, 27, 3, 12],
	"hud/skill_bar": [24, 0, 10, 10],
	"hud/boss_frame": [48, 48, 14, 15],
}
## Полоска концентрации: торцы, ромб посередине (x0..x1) и канал
const POSTURE := {"l": 27, "r": 25, "c0": 290, "c1": 308, "ty": 14, "th": 9}

## Кольцо портрета (hud/ring): центр и диаметр окна под портрет
const RING_HOLE_CENTER := Vector2(72.0, 74.5)
const RING_HOLE_D := 112.0

## Фактура заливки серая (средняя яркость ~0.41) — цвет ресурса умножается
## на это, чтобы заливка вышла того же тона, что задан цветом
const FILL_GAIN := 2.3

## Поля 9-slice рамок и клеток (одинаковые со всех сторон)
const MARGIN := {
	"common/frame_a": 18, "common/frame_b": 12, "common/frame_c": 24,
	"common/frame_knot": 34,
	"common/btn_normal": 16, "common/btn_hover": 18, "common/btn_pressed": 16,
	"common/danger_normal": 16, "common/danger_hover": 18, "common/danger_pressed": 16,
	"common/keycap": 14, "common/keycap_wide": 14,
	"inventory/cell_empty": 14, "inventory/cell_filled": 14, "inventory/cell_hover": 16,
	"inventory/cell_selected": 18, "inventory/cell_locked": 14, "inventory/cell_quick": 14,
	"inventory/cell_preview": 22,
	"hud/slot": 26, "hud/slot_ready": 26, "hud/slot_cooldown": 26, "hud/slot_magic": 34,
	"hud/toast": 30,
}

static var _cache := {}


static func tex(name: String) -> Texture2D:
	if not _cache.has(name):
		var path := DIR + name + ".png"
		_cache[name] = load(path) if ResourceLoader.exists(path) else null
	return _cache[name]


static func margin(name: String) -> int:
	return MARGIN.get(name, 12)


## Рамка 9-slice на прямоугольник r. m — поле детали (px), s — масштаб углов
static func nine(ci: CanvasItem, name: String, r: Rect2, mod := Color.WHITE, s := 1.0,
		m := -1, draw_center := true) -> void:
	var t := tex(name)
	if t == null:
		return
	if m < 0:
		m = margin(name)
	var ts := t.get_size()
	var mf := float(m)
	var d := mf * s
	# Прямоугольник меньше двух углов — углы ужимаются
	d = minf(d, minf(r.size.x, r.size.y) * 0.5)
	var xs := [r.position.x, r.position.x + d, r.end.x - d, r.end.x]
	var ys := [r.position.y, r.position.y + d, r.end.y - d, r.end.y]
	var us := [0.0, mf, ts.x - mf, ts.x]
	var vs := [0.0, mf, ts.y - mf, ts.y]
	for j in 3:
		for i in 3:
			if i == 1 and j == 1 and not draw_center:
				continue
			var dst := Rect2(xs[i], ys[j], xs[i + 1] - xs[i], ys[j + 1] - ys[j])
			if dst.size.x <= 0.0 or dst.size.y <= 0.0:
				continue
			ci.draw_texture_rect_region(t, dst, Rect2(us[i], vs[j], us[i + 1] - us[i], vs[j + 1] - vs[j]), mod)


## Полоска с торцами: канал детали ложится на track (по высоте — масштаб),
## торцы — снаружи track
static func h3(ci: CanvasItem, name: String, track: Rect2, mod := Color.WHITE) -> void:
	var t := tex(name)
	if t == null or not TRACK.has(name):
		return
	var g: Array = TRACK[name]
	var ts := t.get_size()
	var s := track.size.y / float(g[3])
	var l := float(g[0])
	var rr := float(g[1])
	var top := track.position.y - float(g[2]) * s
	var h := ts.y * s
	var x0 := track.position.x - l * s
	var x3 := track.end.x + rr * s
	# Левый торец, середина (тянется), правый торец
	ci.draw_texture_rect_region(t, Rect2(x0, top, l * s, h), Rect2(0, 0, l, ts.y), mod)
	ci.draw_texture_rect_region(t, Rect2(track.position.x, top, track.size.x, h),
		Rect2(l, 0, ts.x - l - rr, ts.y), mod)
	if rr > 0.0:
		ci.draw_texture_rect_region(t, Rect2(track.end.x, top, rr * s, h), Rect2(ts.x - rr, 0, rr, ts.y), mod)


## Полоска концентрации: торцы и ромб посередине не тянутся
static func h5(ci: CanvasItem, track: Rect2, mod := Color.WHITE) -> void:
	var t := tex("hud/bar_posture")
	if t == null:
		return
	var ts := t.get_size()
	var p := POSTURE
	var s := track.size.y / float(p.th)
	var top := track.position.y - float(p.ty) * s
	var h := ts.y * s
	var l := float(p.l)
	var rr := float(p.r)
	var c0 := float(p.c0)
	var c1 := float(p.c1)
	var cw := (c1 - c0) * s
	var cx := track.get_center().x
	var a := [track.position.x - l * s, track.position.x, cx - cw * 0.5, cx + cw * 0.5, track.end.x, track.end.x + rr * s]
	var u := [0.0, l, c0, c1, ts.x - rr, ts.x]
	for i in 5:
		ci.draw_texture_rect_region(t, Rect2(a[i], top, a[i + 1] - a[i], h), Rect2(u[i], 0, u[i + 1] - u[i], ts.y), mod)


## Заливка полоски от x0 до x1 внутри канала track, окрашенная в col.
## Фактура не тянется по длине, а берётся кусок той же ширины — при убыли
## полоска «сходит», а не сжимается
static func fill(ci: CanvasItem, track: Rect2, x0: float, x1: float, col: Color,
		name := "hud/bar_fill", gain := FILL_GAIN) -> void:
	if x1 - x0 < 0.5:
		return
	var t := tex(name)
	if t == null:
		ci.draw_rect(Rect2(x0, track.position.y, x1 - x0, track.size.y), col)
		return
	var ts := t.get_size()
	var k := ts.y / track.size.y
	var u0 := (x0 - track.position.x) * k
	var uw := (x1 - x0) * k
	# Канал шире фактуры — повтор по кругу (фактура почти однородная)
	u0 = fmod(u0, maxf(ts.x - uw, 1.0)) if u0 + uw > ts.x else u0
	uw = minf(uw, ts.x)
	var c := Color(col.r * gain, col.g * gain, col.b * gain, col.a)
	ci.draw_texture_rect_region(t, Rect2(x0, track.position.y, x1 - x0, track.size.y), Rect2(u0, 0, uw, ts.y), c)


## Деталь целиком с центром в at; s — масштаб
static func centered(ci: CanvasItem, name: String, at: Vector2, s := 1.0, mod := Color.WHITE) -> void:
	var t := tex(name)
	if t == null:
		return
	var sz := t.get_size() * s
	ci.draw_texture_rect(t, Rect2(at - sz * 0.5, sz), false, mod)


## Деталь, вписанная в прямоугольник r с сохранением пропорций (по центру)
static func fit(ci: CanvasItem, name: String, r: Rect2, mod := Color.WHITE) -> void:
	var t := tex(name)
	if t == null:
		return
	var ts := t.get_size()
	var s := minf(r.size.x / ts.x, r.size.y / ts.y)
	var sz := ts * s
	ci.draw_texture_rect(t, Rect2(r.get_center() - sz * 0.5, sz), false, mod)


## StyleBoxTexture из детали (поля — MARGIN), для Button/Panel
static func stylebox(name: String, m := -1, mod := Color.WHITE) -> StyleBox:
	var t := tex(name)
	if t == null:
		return null
	if m < 0:
		m = margin(name)
	var sb := StyleBoxTexture.new()
	sb.texture = t
	sb.set_texture_margin_all(m)
	sb.modulate_color = mod
	sb.content_margin_left = 18
	sb.content_margin_right = 18
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	return sb


## Кнопка в нарисованных состояниях: обычная — кайма кости, наведение —
## золото с ромбами, нажата — яркое золото. danger — красная (необратимое).
## Нет картинок — кнопку не трогаем (false)
static func style_button(b: Button, danger := false) -> bool:
	var pre := "common/danger_" if danger else "common/btn_"
	var normal := stylebox(pre + "normal")
	if normal == null:
		return false
	var hover := stylebox(pre + "hover")
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("focus", stylebox(pre + "hover", -1, Color(1, 1, 1, 0.0)))
	b.add_theme_stylebox_override("pressed", stylebox(pre + "pressed"))
	b.add_theme_stylebox_override("hover_pressed", stylebox(pre + "pressed"))
	b.add_theme_stylebox_override("disabled", stylebox(pre + "normal", -1, Color(1, 1, 1, 0.45)))
	return true


## Узел-рамка: 9-slice детали на весь свой размер (для сцен, собранных кодом)
class Nine extends Control:
	var piece := "common/frame_a"
	var tint := Color.WHITE
	var corner_scale := 1.0
	var center := true

	func _init(p := "common/frame_a") -> void:
		piece = p
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		UiArt.nine(self, piece, Rect2(Vector2.ZERO, size), tint, corner_scale, -1, center)


## Узел-картинка: деталь, вписанная в свой размер
class Pic extends Control:
	var piece := ""
	var tint := Color.WHITE:
		set(v):
			tint = v
			queue_redraw()

	func _init(p := "") -> void:
		piece = p
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		# Гербы и значки рисуются мельче картинки — с мип-картами не рябят
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

	func set_piece(p: String) -> void:
		if p != piece:
			piece = p
			queue_redraw()

	func _draw() -> void:
		if piece != "":
			UiArt.fit(self, piece, Rect2(Vector2.ZERO, size), tint)
