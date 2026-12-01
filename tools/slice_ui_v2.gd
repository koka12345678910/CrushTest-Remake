extends SceneTree
## slice_ui_v2.gd — режет листы нового UI (сгенерированы в GPT по
## Main_Menu/ART_PROMPTS_UI.md) на отдельные детали:
##   UI/art_v2/src/*.png   — исходные листы (.gdignore: движок их не импортирует)
##   UI/art_v2/<раздел>/   — готовые детали, уже уменьшенные до игрового размера
##
##   godot --headless --path . -s res://tools/slice_ui_v2.gd
##
## Деталь — [путь, лист, прямоугольник на листе, масштаб, опции]. Прямоугольник
## подрезается по непрозрачному (trim), уменьшение — Lanczos: тонкие линии
## листов (2–4 px) остаются чёткими, а не рассыпаются, как при уменьшении в
## движке. Поля 9-slice каждой детали — в UI/art_v2/ui_art.gd, в пикселях
## уже уменьшенной детали.
##
## Опции:
##   "circle"  — портрет: квадрат по кругу картинки, 256 px, мягкая круглая
##               маска (у Хальварда вместо прозрачности нарисована «шахматка» —
##               круг ищется по тёмному);
##   "notrim"  — не подрезать (важны отступы, например у полосок);
##   "measure" — напечатать профиль яркости по центральному столбцу и строке
##               (по нему подобраны поля и масштабы полосок)

const SRC := "res://UI/art_v2/src/"
const OUT := "res://UI/art_v2/"

const PIECES := [
	# ── общие: рамки, кнопки, разделители, ромбы ──
	["common/frame_a", "frames", Rect2i(60, 96, 604, 384), 0.5, ""],
	["common/frame_b", "frames", Rect2i(776, 104, 612, 372), 0.5, ""],
	["common/frame_c", "frames", Rect2i(52, 600, 620, 384), 0.5, ""],
	["common/plaque", "frames", Rect2i(760, 764, 652, 64), 0.5, ""],
	["common/frame_knot", "hud_prompts", Rect2i(56, 260, 1424, 564), 0.5, ""],
	["common/btn_normal", "buttons", Rect2i(64, 80, 604, 128), 0.5, ""],
	["common/btn_hover", "buttons", Rect2i(784, 80, 604, 132), 0.5, ""],
	["common/btn_pressed", "buttons", Rect2i(1512, 84, 588, 120), 0.5, ""],
	["common/line_normal", "buttons", Rect2i(68, 356, 600, 32), 0.5, ""],
	["common/line_hover", "buttons", Rect2i(784, 356, 604, 32), 0.5, ""],
	["common/line_pressed", "buttons", Rect2i(1512, 356, 592, 32), 0.5, ""],
	["common/danger_normal", "buttons", Rect2i(64, 512, 604, 132), 0.5, ""],
	["common/danger_hover", "buttons", Rect2i(784, 512, 604, 132), 0.5, ""],
	["common/danger_pressed", "buttons", Rect2i(1512, 516, 588, 120), 0.5, ""],
	["common/div_long", "dividers", Rect2i(96, 68, 1344, 28), 0.5, ""],
	["common/div_three", "dividers", Rect2i(96, 172, 1348, 32), 0.5, ""],
	["common/div_short", "dividers", Rect2i(440, 288, 656, 32), 0.5, ""],
	["common/div_title", "dividers", Rect2i(156, 396, 1232, 44), 0.5, ""],
	["common/div_vert", "dividers", Rect2i(756, 508, 24, 360), 0.5, ""],
	["common/div_serif", "dividers", Rect2i(408, 936, 720, 12), 0.5, ""],
	["common/mk_solid", "markers", Rect2i(224, 168, 56, 56), 0.5, ""],
	["common/mk_outline", "markers", Rect2i(544, 164, 68, 64), 0.5, ""],
	["common/mk_dot", "markers", Rect2i(860, 144, 96, 96), 0.5, ""],
	["common/mk_chevron_r", "markers", Rect2i(1216, 144, 52, 100), 0.5, ""],
	["common/mk_chevron_l", "markers", Rect2i(1516, 144, 56, 100), 0.5, ""],
	["common/mk_new", "markers", Rect2i(1856, 152, 80, 80), 0.5, ""],
	["common/slider_track", "markers", Rect2i(140, 480, 164, 32), 0.5, ""],
	["common/slider_knob", "markers", Rect2i(412, 464, 276, 64), 0.5, ""],
	["common/check_off", "markers", Rect2i(844, 448, 96, 96), 0.5, ""],
	["common/check_on", "markers", Rect2i(1116, 448, 96, 96), 0.5, ""],
	["common/keycap", "markers", Rect2i(1404, 428, 136, 136), 0.5, ""],
	["common/keycap_wide", "markers", Rect2i(1720, 428, 324, 136), 0.5, ""],

	# ── инвентарь ──
	["inventory/cell_empty", "inv_cells", Rect2i(72, 72, 296, 296), 0.5, ""],
	["inventory/cell_filled", "inv_cells", Rect2i(440, 72, 296, 296), 0.5, ""],
	["inventory/cell_hover", "inv_cells", Rect2i(800, 72, 300, 296), 0.5, ""],
	["inventory/cell_selected", "inv_cells", Rect2i(1168, 72, 296, 296), 0.5, ""],
	["inventory/cell_locked", "inv_cells", Rect2i(96, 500, 280, 284), 0.5, ""],
	["inventory/cell_quick", "inv_cells", Rect2i(452, 500, 284, 296), 0.5, ""],
	["inventory/cell_preview", "inv_cells", Rect2i(876, 424, 500, 500), 0.5, ""],
	["inventory/tabbar", "inv_tabs", Rect2i(24, 144, 1488, 132), 0.5, ""],
	["inventory/tab_normal", "inv_tabs", Rect2i(68, 424, 432, 124), 0.5, ""],
	["inventory/tab_hover", "inv_tabs", Rect2i(560, 424, 416, 124), 0.5, ""],
	["inventory/tab_active", "inv_tabs", Rect2i(1036, 424, 432, 124), 0.5, ""],
	["inventory/chip_dim", "inv_tabs", Rect2i(368, 720, 300, 24), 0.5, ""],
	["inventory/chip_active", "inv_tabs", Rect2i(868, 720, 300, 24), 0.5, ""],
	["inventory/ic_bag", "inv_icons", Rect2i(88, 80, 180, 200), 0.35, ""],
	["inventory/ic_swords", "inv_icons", Rect2i(384, 80, 184, 188), 0.35, ""],
	["inventory/ic_ring", "inv_icons", Rect2i(680, 96, 200, 176), 0.35, ""],
	["inventory/ic_gear", "inv_icons", Rect2i(988, 92, 184, 184), 0.35, ""],
	["inventory/ic_sun", "inv_icons", Rect2i(60, 352, 232, 240), 0.35, ""],
	["inventory/ic_book", "inv_icons", Rect2i(392, 372, 172, 208), 0.35, ""],
	["inventory/ic_chest", "inv_icons", Rect2i(684, 392, 192, 180), 0.35, ""],
	["inventory/ic_potion", "inv_icons", Rect2i(1012, 368, 144, 204), 0.35, ""],
	["inventory/ic_scroll", "inv_icons", Rect2i(84, 664, 192, 212), 0.35, ""],
	["inventory/ic_amulet", "inv_icons", Rect2i(392, 660, 172, 216), 0.35, ""],
	["inventory/ic_key", "inv_icons", Rect2i(708, 672, 168, 192), 0.35, ""],
	["inventory/ic_coins", "inv_icons", Rect2i(992, 704, 196, 136), 0.35, ""],
	["inventory/ic_flame", "inv_icons", Rect2i(116, 968, 112, 212), 0.35, ""],
	["inventory/ic_quiver", "inv_icons", Rect2i(388, 956, 168, 220), 0.35, ""],
	["inventory/side_row", "inv_side", Rect2i(204, 128, 1128, 36), 0.5, ""],
	["inventory/side_statbar", "inv_side", Rect2i(432, 236, 672, 48), 0.5, ""],
	["inventory/emb_altar", "inv_side", Rect2i(100, 404, 284, 324), 0.5, ""],
	["inventory/emb_vessel", "inv_side", Rect2i(528, 404, 144, 336), 0.5, ""],
	["inventory/emb_quiver", "inv_side", Rect2i(840, 416, 212, 316), 0.5, ""],
	["inventory/emb_trophy", "inv_side", Rect2i(1136, 432, 316, 296), 0.5, ""],
	["inventory/node_locked", "inv_skilltree", Rect2i(128, 160, 232, 256), 0.5, ""],
	["inventory/node_available", "inv_skilltree", Rect2i(464, 140, 240, 264), 0.5, ""],
	["inventory/node_learned", "inv_skilltree", Rect2i(788, 136, 284, 284), 0.5, ""],
	["inventory/node_selected", "inv_skilltree", Rect2i(1136, 120, 308, 316), 0.5, ""],
	["inventory/link_dim", "inv_skilltree", Rect2i(180, 536, 1176, 40), 0.5, ""],
	["inventory/link_gold", "inv_skilltree", Rect2i(180, 672, 1176, 40), 0.5, ""],
	["inventory/cost_badge", "inv_skilltree", Rect2i(708, 804, 124, 96), 0.5, ""],

	# ── окно старта ──
	["start/emb_knight", "start_emblems", Rect2i(48, 36, 536, 536), 0.3, ""],
	["start/emb_archer", "start_emblems", Rect2i(668, 36, 536, 536), 0.3, ""],
	["start/emb_mage", "start_emblems", Rect2i(48, 648, 536, 540), 0.3, ""],
	["start/emb_druid", "start_emblems", Rect2i(668, 648, 532, 536), 0.3, ""],
	["start/stat_health", "start_stats", Rect2i(124, 136, 344, 324), 0.15, ""],
	["start/stat_stamina", "start_stats", Rect2i(584, 132, 372, 304), 0.15, ""],
	["start/stat_strength", "start_stats", Rect2i(1120, 92, 240, 392), 0.15, ""],
	["start/stat_dexterity", "start_stats", Rect2i(184, 580, 252, 328), 0.15, ""],
	["start/stat_intelligence", "start_stats", Rect2i(612, 572, 324, 324), 0.15, ""],
	["start/stat_faith", "start_stats", Rect2i(1060, 552, 360, 356), 0.15, ""],
	["start/pedestal", "start_pedestal", Rect2i(0, 0, 1536, 1024), 0.36, ""],

	# ── HUD ──
	["hud/ring", "hud_portrait", Rect2i(56, 52, 816, 776), 0.19, "measure"],
	["hud/ring_low", "hud_portrait", Rect2i(916, 52, 816, 776), 0.19, ""],
	["hud/portrait_knight", "portrait_halvard", Rect2i(0, 0, 1254, 1254), 1.0, "circle"],
	["hud/portrait_mage", "portrait_eirik", Rect2i(0, 0, 1254, 1254), 1.0, "circle"],
	["hud/portrait_archer", "portrait_sigrid", Rect2i(0, 0, 1254, 1254), 1.0, "circle"],
	["hud/portrait_druid", "portrait_solveig", Rect2i(0, 0, 1254, 1254), 1.0, "circle"],
	["hud/bar_frame", "hud_bars", Rect2i(48, 140, 1440, 88), 0.25, "measure"],
	["hud/bar_frame_thin", "hud_bars", Rect2i(56, 308, 1424, 56), 0.36, "measure"],
	["hud/bar_fill", "hud_bars", Rect2i(76, 440, 1384, 64), 0.25, "measure"],
	["hud/bar_trail", "hud_bars", Rect2i(64, 568, 1412, 60), 0.25, ""],
	["hud/bar_posture", "hud_bars", Rect2i(56, 672, 1424, 72), 0.42, "measure"],
	["hud/bar_tip", "hud_bars", Rect2i(740, 788, 60, 164), 0.25, ""],
	["hud/slot", "hud_slots", Rect2i(60, 52, 316, 320), 0.4, ""],
	["hud/slot_ready", "hud_slots", Rect2i(428, 52, 316, 320), 0.4, ""],
	["hud/slot_cooldown", "hud_slots", Rect2i(796, 52, 320, 320), 0.4, ""],
	["hud/slot_magic", "hud_slots", Rect2i(1164, 52, 320, 320), 0.4, ""],
	["hud/slot_caption", "hud_slots", Rect2i(468, 416, 600, 96), 0.4, ""],
	["hud/rune_dim", "hud_slots", Rect2i(92, 572, 324, 328), 0.25, ""],
	["hud/rune_ready", "hud_slots", Rect2i(488, 572, 336, 328), 0.25, ""],
	["hud/rune_cast", "hud_slots", Rect2i(884, 568, 348, 332), 0.25, ""],
	["hud/rune_charge", "hud_slots", Rect2i(572, 956, 396, 24), 0.25, ""],
	["hud/coin", "hud_counters", Rect2i(200, 176, 296, 300), 0.15, ""],
	["hud/soul", "hud_counters", Rect2i(660, 84, 200, 420), 0.15, ""],
	["hud/sparkle", "hud_counters", Rect2i(612, 672, 308, 304), 0.3, ""],
	["hud/skill_bar", "hud_counters", Rect2i(72, 540, 958, 130), 0.25, "measure"],
	["hud/skill_badge", "hud_counters", Rect2i(1018, 360, 460, 476), 0.18, ""],
	["hud/clock_face", "hud_clock", Rect2i(128, 56, 572, 576), 0.18, ""],
	["hud/clock_hand", "hud_clock", Rect2i(1336, 116, 60, 380), 0.18, ""],
	["hud/clock_sun", "hud_clock", Rect2i(748, 196, 284, 292), 0.18, ""],
	["hud/clock_moon", "hud_clock", Rect2i(1080, 260, 148, 172), 0.18, ""],
	["hud/w_clear", "hud_clock", Rect2i(120, 708, 200, 204), 0.16, ""],
	["hud/w_cloudy", "hud_clock", Rect2i(364, 752, 252, 116), 0.16, ""],
	["hud/w_fog", "hud_clock", Rect2i(676, 764, 204, 120), 0.16, ""],
	["hud/w_rain", "hud_clock", Rect2i(948, 712, 208, 208), 0.16, ""],
	["hud/w_storm", "hud_clock", Rect2i(1232, 712, 212, 216), 0.16, ""],
	["hud/boss_frame", "hud_boss", Rect2i(0, 492, 2172, 184), 0.23, "measure"],
	["hud/boss_emblem", "hud_boss", Rect2i(880, 8, 420, 345), 0.3, ""],
	["hud/boss_divider", "hud_boss", Rect2i(400, 390, 1380, 52), 0.5, ""],
	["hud/prompt_plate", "hud_prompts", Rect2i(72, 96, 588, 68), 0.6, ""],
	["hud/toast", "hud_prompts", Rect2i(724, 40, 716, 184), 0.5, ""],
	["hud/title_line", "hud_prompts", Rect2i(104, 876, 1324, 96), 0.6, ""],
	["hud/oath_rune", "hud_oath", Rect2i(136, 56, 544, 512), 0.5, ""],
	["hud/oath_rune_broken", "hud_oath", Rect2i(816, 72, 580, 492), 0.5, ""],
	["hud/oath_lit", "hud_oath", Rect2i(60, 576, 1416, 204), 0.6, ""],
	["hud/oath_broken", "hud_oath", Rect2i(60, 804, 1416, 168), 0.6, ""],
]

## Порог прозрачности при подрезке
const ALPHA_CUT := 0.03
const PORTRAIT := 256


func _init() -> void:
	var sheets := {}
	var only := OS.get_environment("ONLY")
	for p in PIECES:
		var out: String = p[0]
		if only != "" and not out.contains(only):
			continue
		var sheet: String = p[1]
		if not sheets.has(sheet):
			var img := Image.load_from_file(ProjectSettings.globalize_path(SRC + sheet + ".png"))
			img.convert(Image.FORMAT_RGBA8)
			sheets[sheet] = img
		var src: Image = sheets[sheet]
		var rect: Rect2i = p[2]
		var opts: String = p[4]
		var part: Image
		if opts.contains("circle"):
			part = _portrait(src)
		else:
			part = src.get_region(rect)
			if not opts.contains("notrim"):
				var used := part.get_used_rect()
				if used.size.x > 0:
					part = part.get_region(used)
			_premul_fix(part)
			var sc: float = p[3]
			if sc != 1.0:
				part.resize(maxi(1, roundi(part.get_width() * sc)), maxi(1, roundi(part.get_height() * sc)),
					Image.INTERPOLATE_LANCZOS)
			_clamp_alpha(part)
		var path := OUT + out + ".png"
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path.get_base_dir()))
		part.save_png(ProjectSettings.globalize_path(path))
		print("%-28s %dx%d" % [out, part.get_width(), part.get_height()])
		if opts.contains("measure"):
			_measure(part)
	quit()


## Цвет полностью прозрачных пикселей — от ближайших непрозрачных, иначе при
## уменьшении край темнеет/светлеет (Lanczos смешивает и цвет прозрачного)
func _premul_fix(img: Image) -> void:
	var w := img.get_width()
	var h := img.get_height()
	for y in h:
		var last := Color(0, 0, 0, 0)
		var have := false
		for x in w:
			var c := img.get_pixel(x, y)
			if c.a > 0.2:
				last = c
				have = true
			elif have and c.a < 0.02:
				img.set_pixel(x, y, Color(last.r, last.g, last.b, c.a))


## Lanczos даёт слабые «звоны» — альфа чуть ниже нуля / выше единицы и почти
## нулевой мусор вокруг деталей
func _clamp_alpha(img: Image) -> void:
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			if c.a < ALPHA_CUT:
				img.set_pixel(x, y, Color(c.r, c.g, c.b, 0.0))


## Портрет: круг картинки → квадрат PORTRAIT px с мягкой круглой маской.
## Круг — по непрозрачному, а у листа без прозрачности — по тёмному
## (снаружи круга там светлая нарисованная «шахматка»)
func _portrait(src: Image) -> Image:
	var w := src.get_width()
	var h := src.get_height()
	var has_alpha := src.get_pixel(4, 4).a < 0.5
	var inside := func(x: int, y: int) -> bool:
		var c := src.get_pixel(x, y)
		if has_alpha:
			return c.a > 0.5
		return c.get_luminance() < 0.55 or c.s > 0.2
	var cy := h / 2
	var cx := w / 2
	var x0 := 0
	while x0 < cx and not inside.call(x0, cy):
		x0 += 1
	var x1 := w - 1
	while x1 > cx and not inside.call(x1, cy):
		x1 -= 1
	var y0 := 0
	while y0 < cy and not inside.call(cx, y0):
		y0 += 1
	var y1 := h - 1
	while y1 > cy and not inside.call(cx, y1):
		y1 -= 1
	var center := Vector2((x0 + x1) * 0.5, (y0 + y1) * 0.5)
	var r := minf(x1 - x0, y1 - y0) * 0.5 - 6.0
	var sq := Rect2i(Vector2i(center - Vector2(r, r)), Vector2i(roundi(r * 2.0), roundi(r * 2.0)))
	var part := src.get_region(sq)
	part.resize(PORTRAIT, PORTRAIT, Image.INTERPOLATE_LANCZOS)
	var c0 := Vector2(PORTRAIT, PORTRAIT) * 0.5
	var rr := PORTRAIT * 0.5 - 1.0
	for y in PORTRAIT:
		for x in PORTRAIT:
			var d := Vector2(x + 0.5, y + 0.5).distance_to(c0)
			var a := clampf(rr - d, 0.0, 1.0)
			var c := part.get_pixel(x, y)
			part.set_pixel(x, y, Color(c.r, c.g, c.b, c.a * a))
	return part


## Профиль по центральному столбцу и строке: отрезки «альфа / яркость»
func _measure(img: Image) -> void:
	var w := img.get_width()
	var h := img.get_height()
	var col := ""
	for y in h:
		var c := img.get_pixel(w / 2, y)
		col += _cls(c)
	var row := ""
	for x in w:
		var c := img.get_pixel(x, h / 2)
		row += _cls(c)
	var col4 := ""
	for y in h:
		col4 += _cls(img.get_pixel(w / 4, y))
	print("   col: ", _runs(col))
	print("   col/4: ", _runs(col4))
	print("   row: ", _runs(row))
	var lum := 0.0
	var n := 0
	for y in h:
		for x in w:
			var c := img.get_pixel(x, y)
			if c.a > 0.9:
				lum += c.get_luminance()
				n += 1
	print("   mean lum (opaque): ", lum / maxf(n, 1))


## . — прозрачно, d — тёмное, m — среднее, G — светлое (золото/кость)
func _cls(c: Color) -> String:
	if c.a < 0.3:
		return "."
	var l := c.get_luminance()
	if l < 0.12:
		return "d"
	if l < 0.3:
		return "m"
	return "G"


func _runs(s: String) -> String:
	var out := ""
	var i := 0
	while i < s.length():
		var j := i
		while j < s.length() and s[j] == s[i]:
			j += 1
		out += "%s%d " % [s[i], j - i]
		i = j
	return out
