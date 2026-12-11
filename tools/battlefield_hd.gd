extends SceneTree
## battlefield_hd.gd — атлас остатков поля боя перед Нижними воротами
## (партия 10, reference_map_level/ART_PROMPTS_BATTLEFIELD.md).
##
## Исходники: textures/src/hd/battlefield/<ключ>.png (от генератора, фон уже
## прозрачный). Пишет textures/battlefield_hd.png + .json (ключ → [x, y, w, h],
## "_ts" — текселей атласа на px мира) и .import рядом.
##
## Край. Все картинки лежат на грязевом пятне с резким рваным краем — на
## зелёном лугу он читался бы наклейкой:
##   • плоские пятна (FLAT) — альфа гаснет к краю целиком (размытая альфа
##     как расстояние до края);
##   • предметы — так же, но мягче и только в нижней части картинки (там
##     грязевое пятно; шесты, знамёна и рама наверху не трогаются).
## Потом: godot --headless --path . --import; normal_bake -- battlefield_hd;
## tools/holmvik_approach.gd ставит предметы (BATTLEFIELD).
##   godot --headless --path . -s res://tools/battlefield_hd.gd

const AU := preload("res://tools/art_util.gd")
const SRC := "res://reference_map_level/textures/src/hd/battlefield/"
const TEX := "res://reference_map_level/textures/"
const ATLAS := TEX + "battlefield_hd.png"
const META := TEX + "battlefield_hd.json"
## Текселей атласа на px мира (как town_route_hd)
const TS := 2.5
## Ширина на карте, px мира (герой ≈ 38 px ≈ 1,8 м)
const WIDTH := {
	"bf_burnt": 300.0,          # изрытая грязь с колеями и следами копыт
	"bf_churned": 300.0,        # грязь с обломками щитов и знамён
	"bf_arrows": 160.0,         # стрелы ≈ 0,5 роста
	"bf_trebuchet": 300.0,      # рама ≈ 3,5 роста
	"bf_ladders": 175.0,        # лестница ≈ 6 м
	"bf_horse_guard": 80.0,     # конь ≈ 1,5 человека в длину
	"bf_horse_order": 80.0,
	"bf_debris_baldr": 105.0,   # щит ≈ 0,9 м
	"bf_debris_order": 105.0,
	"bf_last_stand": 125.0,     # знамя ≈ 1,9 роста
	"bf_pyre": 175.0,
	"bf_graves_order": 235.0,   # холмик ≈ 1 м поперёк
}
## Плоские пятна: край гаснет целиком
const FLAT := ["bf_burnt", "bf_churned", "bf_arrows"]


func _initialize() -> void:
	var pieces := {}
	# Вторые варианты (партия 10б): <ключ>_2.png рядом с исходником — та же
	# ширина и тот же край, что у основного ключа
	var all_keys: Array = []
	for key in WIDTH:
		all_keys.append(key)
		if FileAccess.file_exists(ProjectSettings.globalize_path(SRC + key + "_2.png")):
			all_keys.append(key + "_2")
	for key in all_keys:
		var base: String = key.trim_suffix("_2")
		var img := AU.load_hd(SRC, key)
		img = AU.keep_main(img, 0.02)
		img = AU.clean_edges(img)
		img = _feather(img, base in FLAT)
		var tw := int(round(float(WIDTH[base]) * TS))
		var th := int(round(img.get_height() * float(tw) / img.get_width()))
		var small := AU.resize_clean(img, tw, th)
		small = AU.unsharp(small, 0.3)
		pieces[key] = small
		print("%s: %s → %dx%d тексел (%.0fx%.0f px мира)" % [key, img.get_size(), tw, th, tw / TS, th / TS])
	# Полки: по высоте сверху вниз, в ряд слева направо, перенос по ширине W
	var keys := pieces.keys()
	keys.sort_custom(func(a, b): return pieces[a].get_height() > pieces[b].get_height())
	var W := 2048
	var x := 0
	var y := 0
	var row_h := 0
	var rects := {}
	for key in keys:
		var im: Image = pieces[key]
		if x + im.get_width() > W:
			x = 0
			y += row_h + 4
			row_h = 0
		rects[key] = [x, y, im.get_width(), im.get_height()]
		x += im.get_width() + 4
		row_h = maxi(row_h, im.get_height())
	var H := (y + row_h + 3) / 4 * 4
	var atlas := Image.create_empty(W, H, false, Image.FORMAT_RGBA8)
	for key in keys:
		var r: Array = rects[key]
		atlas.blit_rect(pieces[key], Rect2i(Vector2i.ZERO, pieces[key].get_size()), Vector2i(r[0], r[1]))
	var err := atlas.save_png(ProjectSettings.globalize_path(ATLAS))
	var meta := {"_ts": TS}
	for key in all_keys:
		meta[key] = rects[key]
	var f := FileAccess.open(META, FileAccess.WRITE)
	f.store_string(JSON.stringify(meta, "\t"))
	f.close()
	AU.write_import(ATLAS, false)
	print("атлас %s %dx%d (%s)" % [ATLAS, W, H, error_string(err)])
	quit()


## Альфа гаснет к краю силуэта. Расстояние до края — размытая альфа (размытие
## уменьшением и обратным увеличением). flat: радиус ≈ 8% ширины, гаснет
## всё; иначе ≈ 1,5% и только в нижних 45% картинки (плавно)
func _feather(img: Image, flat: bool) -> Image:
	var w := img.get_width()
	var h := img.get_height()
	var k := 0.08 if flat else 0.015
	var a := Image.create_empty(w, h, false, Image.FORMAT_L8)
	var d := img.get_data()
	var ad := PackedByteArray()
	ad.resize(w * h)
	for i in w * h:
		ad[i] = d[i * 4 + 3]
	a.set_data(w, h, false, Image.FORMAT_L8, ad)
	var sw := maxi(2, int(w / (w * k)))
	var sh := maxi(2, int(h / (w * k)))
	a.resize(sw, sh, Image.INTERPOLATE_BILINEAR)
	a.resize(w, h, Image.INTERPOLATE_CUBIC)
	var bd := a.get_data()
	var lo := 0.6 if flat else 0.2
	var hi := 1.0 if flat else 0.55
	for py in h:
		var low := 1.0 if flat else smoothstep(0.5, 0.65, float(py) / h)
		for px in w:
			var i := py * w + px
			if d[i * 4 + 3] == 0:
				continue
			var t := smoothstep(lo, hi, bd[i] / 255.0)
			var m := lerpf(1.0, t, low)
			d[i * 4 + 3] = int(d[i * 4 + 3] * m)
	return Image.create_from_data(w, h, false, Image.FORMAT_RGBA8, d)
