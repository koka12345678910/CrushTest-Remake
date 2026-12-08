extends SceneTree
## relief_soften.gd — приглушить светлую кромку по верху скал в слое
## затенения рельефа (textures/relief_shade.res, его печёт
## polish_reference_map.gd, шаг relief).
##
## Под прежним светлым сланцем кромка (тёплый белый, альфа 0.34) читалась как
## блик на ребре; на тёмном граните партии 7 (ART_PROMPTS_HOLMVIK_7.md) она
## превратилась в меловую линию по всей длине обрыва. Пересобирать слой
## шагом relief нельзя: тот же шаг заново ставит процедурные ступени и
## работает по координатам до расширения карты.
##
## Исходный слой один раз копируется в relief_shade_orig.res, дальше всё
## считается от копии — запускать можно сколько угодно раз:
##   godot --headless --path . -s res://tools/relief_soften.gd [-- 0.3]
## Число — множитель альфы светлых текселей (1 — как было).

const TEX := "res://reference_map_level/textures/relief_shade.res"
const ORIG := "res://reference_map_level/textures/relief_shade_orig.res"
const LIP_K := 0.3


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var k := float(args[0]) if args.size() > 0 else LIP_K
	if not FileAccess.file_exists(ORIG):
		var e := DirAccess.copy_absolute(ProjectSettings.globalize_path(TEX), ProjectSettings.globalize_path(ORIG))
		print("[relief_soften] копия исходного слоя: %s" % error_string(e))
	var src := ResourceLoader.load(ORIG, "", ResourceLoader.CACHE_MODE_IGNORE) as Texture2D
	var img := src.get_image()
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	var d := img.get_data()
	var n := 0
	for i in range(0, d.size(), 4):
		if d[i + 3] == 0:
			continue
		# Светлая кромка: тёплый белый (тень — почти чёрная)
		if d[i] > 150 and d[i + 1] > 130:
			d[i + 3] = int(d[i + 3] * k)
			n += 1
	img = Image.create_from_data(img.get_width(), img.get_height(), false, Image.FORMAT_RGBA8, d)
	var tex := ImageTexture.create_from_image(img)
	var err := ResourceSaver.save(tex, TEX, ResourceSaver.FLAG_COMPRESS)
	print("[relief_soften] светлых текселей %d, альфа x%.2f -> %s (%s)" % [n, k, TEX, error_string(err)])
	quit()
