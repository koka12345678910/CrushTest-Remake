extends SceneTree
## holmvik_map.gd — картинка для карты Хольмвика (клавиша M,
## reference_map_level/scripts/world_map.gd).
##
## Карта — это сама карта уровня, снятая сверху днём (без ночи), склеенная
## из 4 кадров и приглушённая под тёмный UI: меньше насыщенности, тёплый
## тон, края в тень. Перерисовывать после больших правок карты:
##
## 1. Снять 4 кадра (не headless — нужен рендер). Центры — четверти
##    прямоугольника камеры WORLD, зум 0.42:
##    godot --path . --resolution 1920x1080 res://tools/map_shot.tscn --
##        --out=<папка>/t --at="-756,587;3748,587;-756,3139;3748,3139"
##        --zoom=0.42 --bright --hero=5800,4300
## 2. godot --headless --path . -s res://tools/holmvik_map.gd -- <папка>
## 3. godot --headless --path . --import
##
## WORLD здесь и в world_map.gd должен совпадать с camera_limits у
## Objects/PlayerSpawn (holmvik_approach.gd расширил его до края карты).

const WORLD := Rect2(-3008, -690, 9008, 5106)
const SHOT_ZOOM := 0.42
const SHOT_SIZE := Vector2(1920, 1080)
const CENTERS: Array[Vector2] = [Vector2(-756, 587), Vector2(3748, 587), Vector2(-756, 3139), Vector2(3748, 3139)]
## Итоговый масштаб: px картинки на px мира
const OUT_K := 0.32
const OUT := "res://reference_map_level/textures/holmvik_map.webp"


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		push_error("Нужна папка с кадрами t_0..t_3.png")
		quit(1)
		return
	var dir := args[0]
	var w := int(WORLD.size.x * SHOT_ZOOM)
	var h := int(WORLD.size.y * SHOT_ZOOM)
	var canvas := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	canvas.fill(Color(0.05, 0.05, 0.045))
	for i in CENTERS.size():
		var shot := Image.load_from_file("%s/t_%d.png" % [dir, i])
		if shot == null:
			push_error("нет кадра %s/t_%d.png" % [dir, i])
			quit(1)
			return
		shot.convert(Image.FORMAT_RGBA8)
		var tl := CENTERS[i] - SHOT_SIZE * 0.5 / SHOT_ZOOM
		var at := Vector2i(((tl - WORLD.position) * SHOT_ZOOM).round())
		canvas.blend_rect(shot, Rect2i(Vector2i.ZERO, shot.get_size()), at)
	canvas.resize(int(WORLD.size.x * OUT_K), int(WORLD.size.y * OUT_K), Image.INTERPOLATE_LANCZOS)
	_grade(canvas)
	var err := canvas.save_webp(ProjectSettings.globalize_path(OUT), true, 0.88)
	print("[holmvik_map] %dx%d -> %s (%s)" % [canvas.get_width(), canvas.get_height(), OUT, error_string(err)])
	quit(0 if err == OK else 1)


## Приглушить: насыщенность ×0.55, тёплый тон, чуть темнее, края в тень
func _grade(img: Image) -> void:
	var w := img.get_width()
	var h := img.get_height()
	var warm := Color(1.0, 0.9, 0.74)
	for y in h:
		for x in w:
			var c := img.get_pixel(x, y)
			var l := c.r * 0.299 + c.g * 0.587 + c.b * 0.114
			var g := Color(lerpf(l, c.r, 0.55), lerpf(l, c.g, 0.55), lerpf(l, c.b, 0.55))
			g = Color(g.r * warm.r, g.g * warm.g, g.b * warm.b) * 0.92
			var u := (float(x) / w - 0.5) * 2.0
			var v := (float(y) / h - 0.5) * 2.0
			var vig := 1.0 - 0.45 * smoothstep(0.55, 1.15, sqrt(u * u * 0.8 + v * v))
			img.set_pixel(x, y, Color(g.r * vig, g.g * vig, g.b * vig, 1.0))
