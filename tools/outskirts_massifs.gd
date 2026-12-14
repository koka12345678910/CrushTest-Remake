extends SceneTree
## Атлас больших гор пригорода (промпты ART_PROMPTS_OUTSKIRTS_4.md):
##   godot --headless --path . -s res://tools/outskirts_massifs.gd
## Берёт картинки из outskirts_level/textures/src/outskirts_v4/, убирает почти
## прозрачный мусор, обрезает поля и складывает в outskirts_massifs.png.
## Расстановка — outskirts_level/scripts/north_massifs.gd (на лету, при входе).

const SRC := "res://outskirts_level/textures/src/outskirts_v4/"
const OUT := "res://outskirts_level/textures/outskirts_massifs.png"
const LAYOUT := "res://outskirts_level/textures/outskirts_massifs_layout.res"
const NAMES := ["massif_wall_a", "massif_wall_b", "massif_peak", "massif_shoulder",
		"massif_far", "talus_foot_wide", "talus_foot"]
const ATLAS_W := 4096
const PAD := 8
## Клетки грубой маски непрозрачности — по ней расстановка узнаёт, какие
## деревья и камни целиком спрятаны за горой
const MASK_N := 32


func _initialize() -> void:
	var images := {}
	for n in NAMES:
		var img := Image.load_from_file(ProjectSettings.globalize_path(SRC + n + ".png"))
		img.convert(Image.FORMAT_RGBA8)
		var data := img.get_data()
		for i in range(3, data.size(), 4):
			if data[i] < 20:
				data[i] = 0
		img = Image.create_from_data(img.get_width(), img.get_height(), false, Image.FORMAT_RGBA8, data)
		images[n] = img.get_region(img.get_used_rect())

	# полки: по очереди слева направо, не влезло — новый ряд
	var at := {}
	var x := 0
	var y := 0
	var row_h := 0
	for n in NAMES:
		var img: Image = images[n]
		if x + img.get_width() > ATLAS_W:
			x = 0
			y += row_h + PAD
			row_h = 0
		at[n] = Vector2i(x, y)
		x += img.get_width() + PAD
		row_h = maxi(row_h, img.get_height())
	var height := (y + row_h + 3) / 4 * 4

	var atlas := Image.create(ATLAS_W, height, false, Image.FORMAT_RGBA8)
	var pieces := {}
	for n in NAMES:
		var img: Image = images[n]
		atlas.blit_rect(img, Rect2i(Vector2i.ZERO, img.get_size()), at[n])
		var mask := PackedByteArray()
		var small := img.duplicate() as Image
		small.resize(MASK_N, MASK_N, Image.INTERPOLATE_BILINEAR)
		for my in MASK_N:
			for mx in MASK_N:
				mask.append(1 if small.get_pixel(mx, my).a > 0.9 else 0)
		pieces[n] = {"region": Rect2(Vector2(at[n]), Vector2(img.get_size())), "mask": mask}
		print(n, " -> ", pieces[n]["region"])
	atlas.save_png(ProjectSettings.globalize_path(OUT))
	var res := Resource.new()
	res.set_meta("pieces", pieces)
	res.set_meta("mask_n", MASK_N)
	var err := ResourceSaver.save(res, LAYOUT)
	print("[outskirts_massifs] атлас ", atlas.get_size(), " (", error_string(err), ")")
	quit()
