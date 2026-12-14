extends SceneTree
## Линии основания спрайтов карты — для scripts/ground_blend.gd.
##
## Для каждой картинки (текстура + прямоугольник) в Objects: через каждые STEP
## px текстуры — нижняя непрозрачная строка столбца (-1 — столбец пуст).
## Запускать после появления нового арта домов, стен и предметов:
##   godot --headless --path . -s res://tools/base_profiles.gd

const SCENES := ["res://reference_map_level/reference_map.tscn", "res://outskirts_level/outskirts.tscn"]
const OUT := "res://reference_map_level/textures/base_profiles.res"
const STEP := 8
## Большие горы пригорода расставляются на лету (north_massifs.gd) — их куски
## берутся прямо из атласа
const MASSIF_ATLAS := "res://outskirts_level/textures/outskirts_massifs.png"
const MASSIF_LAYOUT := "res://outskirts_level/textures/outskirts_massifs_layout.res"

var _images := {}


func _initialize() -> void:
	var levels: Array = []
	var sprites: Array = []
	for path in SCENES:
		var lvl: Node = (load(path) as PackedScene).instantiate()
		levels.append(lvl)
		sprites.append_array(lvl.get_node("Objects").find_children("*", "Sprite2D", true, false))
	for piece in (load(MASSIF_LAYOUT) as Resource).get_meta("pieces").values():
		var extra := Sprite2D.new()
		var at := AtlasTexture.new()
		at.atlas = load(MASSIF_ATLAS)
		at.region = piece["region"]
		extra.texture = at
		levels.append(extra)
		sprites.append(extra)
	var out := {}
	for s in sprites:
		var src := _source(s as Sprite2D)
		if src.is_empty() or out.has(src[0]):
			continue
		var img := _image(src[1])
		if img == null:
			continue
		var r: Rect2i = src[2]
		var prof := PackedInt32Array()
		var x := STEP / 2
		while x < r.size.x:
			var bottom := -1
			for y in range(r.size.y - 1, -1, -1):
				if img.get_pixel(r.position.x + x, r.position.y + y).a > 0.5:
					bottom = y
					break
			prof.append(bottom)
			x += STEP
		out[src[0]] = prof
	var res := Resource.new()
	res.set_meta("step", STEP)
	res.set_meta("profiles", out)
	print("[base_profiles] картинок: %d (%s)" % [out.size(), error_string(ResourceSaver.save(res, OUT))])
	for lvl in levels:
		lvl.free()
	quit()


## [ключ, путь к png, прямоугольник] — так же, как в ground_blend.gd
func _source(s: Sprite2D) -> Array:
	var t := s.texture
	if t is CanvasTexture:
		t = (t as CanvasTexture).diffuse_texture
	var r := Rect2()
	if t is AtlasTexture:
		r = (t as AtlasTexture).region
		t = (t as AtlasTexture).atlas
	if t == null or t.resource_path.is_empty() or t.resource_path.contains("::"):
		return []
	if s.region_enabled:
		r = Rect2(r.position + s.region_rect.position, s.region_rect.size)
	elif not r.has_area():
		r = Rect2(Vector2.ZERO, t.get_size())
	var ri := Rect2i(r)
	return ["%s|%d|%d|%d|%d" % [t.resource_path, ri.position.x, ri.position.y, ri.size.x, ri.size.y], t.resource_path, ri]


func _image(path: String) -> Image:
	if not _images.has(path):
		var img: Image = (load(path) as Texture2D).get_image()
		if img and img.is_compressed():
			img.decompress()
		_images[path] = img
	return _images[path]
