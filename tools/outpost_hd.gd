extends SceneTree
## outpost_hd.gd — атлас аванпоста Ордена (партия 9, ART_PROMPTS_OUTPOST.md).
##
## Исходники: textures/src/hd/outpost/<ключ>.png (от генератора, уже с
## прозрачным фоном; под нулевой альфой у части из них лежит тёмная виньетка —
## clean_edges перекрашивает её, чтобы не было ореола при фильтрации).
##
## Шаг atlas (единственный): textures/outpost_hd.png + .json
## (ключ → [x, y, w, h], "_ts" — текселей атласа на px мира), рядом .import.
## Потом: godot --headless --path . --import, затем tools/holmvik_approach.gd.
##   godot --headless --path . -s res://tools/outpost_hd.gd [-- atlas]

const AU := preload("res://tools/art_util.gd")
const SRC := "res://reference_map_level/textures/src/hd/outpost/"
const TEX := "res://reference_map_level/textures/"
const ATLAS := TEX + "outpost_hd.png"
const META := TEX + "outpost_hd.json"
## Текселей атласа на px мира
const TS := 2.0
## Ширина предмета на карте, px мира (герой ≈ 38 px). По промптам:
## шатёр воинов 3,5 роста в длину, круглый 2,5 в поперечнике, шатёр командира
## 5, ряд павез 3,5 (павеза ≈ 0,8 роста), повозка 3, ворота 6,5 с кусками
## частокола (колья — в рост частокола pal_front)
const WIDTH := {
	"tent_a": 170.0,
	"tent_b": 132.0,
	"command_tent": 236.0,
	"pavise_row": 112.0,
	"supply_wagon": 150.0,
	"gatehouse_open": 252.0,
}


func _initialize() -> void:
	_atlas()
	quit()


func _atlas() -> void:
	var pieces := {}
	for key in WIDTH:
		var img := AU.load_hd(SRC, key)
		img = AU.keep_main(img, 0.02)
		img = AU.clean_edges(img)
		var tw := int(round(float(WIDTH[key]) * TS))
		var th := int(round(img.get_height() * float(tw) / img.get_width()))
		var small := AU.resize_clean(img, tw, th)
		small = AU.unsharp(small, 0.35)
		pieces[key] = small
		print("%s: %s → %dx%d тексел (%.0fx%.0f px мира)" % [key, img.get_size(), tw, th, tw / TS, th / TS])
	# Полки: в ряд слева направо, перенос по ширине 1024
	var W := 1024
	var x := 0
	var y := 0
	var row_h := 0
	var rects := {}
	for key in pieces:
		var im: Image = pieces[key]
		if x + im.get_width() > W:
			x = 0
			y += row_h + 4
			row_h = 0
		rects[key] = [x, y, im.get_width(), im.get_height()]
		x += im.get_width() + 4
		row_h = maxi(row_h, im.get_height())
	var H := y + row_h
	var atlas := Image.create_empty(W, H, false, Image.FORMAT_RGBA8)
	for key in pieces:
		var r: Array = rects[key]
		atlas.blit_rect(pieces[key], Rect2i(Vector2i.ZERO, pieces[key].get_size()), Vector2i(r[0], r[1]))
	var err := atlas.save_png(ProjectSettings.globalize_path(ATLAS))
	var meta := {"_ts": TS}
	meta.merge(rects)
	var f := FileAccess.open(META, FileAccess.WRITE)
	f.store_string(JSON.stringify(meta, "\t"))
	f.close()
	AU.write_import(ATLAS, false)
	print("атлас %s %dx%d (%s), %s" % [ATLAS, W, H, error_string(err), META])
