extends SceneTree
## chasm_fix.gd — мост у кладбища и края пропасти (reference_map).
##
##   bake  — canyon_face.res: убрать узкие обрезки скальной грани (висели в
##           пустоте столбиками); chasm_rocks_hd.png — скалы, которыми закрыты
##           срезанные концы обрыва (из атласа гор пригорода); paths.res —
##           тропа к мосту и от него идёт по оси настила.
##   apply — скалы на краю, камень клятвы у тропы, а не на мосту; проход по
##           настилу во всю его ширину, парапеты и береговые устои твёрдые;
##           то же у моста через реку и у причала.
##
##   godot --headless --path . -s res://tools/open_graveyard_route.gd -- bake
##   godot --headless --path . -s res://tools/chasm_fix.gd -- bake
##   godot --headless --path . --import
##   godot --headless --path . -s res://tools/normal_bake.gd -- chasm_bridge_hd canyon_face
##   godot --headless --path . -s res://tools/open_graveyard_route.gd
##   godot --headless --path . -s res://tools/chasm_fix.gd -- apply
## Потом solid_footprints и bake_navmesh.

const AU := preload("res://tools/art_util.gd")
const SCENE := "res://reference_map_level/reference_map.tscn"
const TEX := "res://reference_map_level/textures/"
const FACE := TEX + "terrain/canyon_face.res"
const PATHS := TEX + "terrain/paths.res"
const ROCKS := "chasm_rocks_hd"
const SRC_ATLAS := "res://outskirts_level/textures/outskirts_mountains"
const META := "chasm_fix"
const WORLD := Rect2(-3520, -704, 9408, 5120)
## Обрезок грани у́же этого (текселей) — мусор
const MIN_PIECE := 34
## Ось настила (DECK_WORLD.y в open_graveyard_route.gd)
const DECK_Y := 1284.0

## Куски атласа гор и где они стоят: [ключ, основание, масштаб, отражение, коллизия]
const PIECES := ["s2_d", "s1_a", "b1", "b3", "b6", "b9"]
const PLACE := [
	["s2_d", Vector2(3392, 1146), 0.92, false, Vector2(150, 34)],
	["b1", Vector2(3306, 1116), 0.8, false, Vector2(80, 22)],
	["b3", Vector2(3482, 1152), 0.8, true, Vector2(50, 14)],
	# Верх среза грани и её дальний конец под мостом
	["b1", Vector2(3404, 1096), 1.0, true, Vector2(96, 22)],
	["b6", Vector2(3330, 1402), 0.8, false, Vector2(60, 14)],
	# Южный край пропасти — не по линейке
	["s1_a", Vector2(3640, 2176), 1.0, false, Vector2(170, 26)],
	["b9", Vector2(3766, 2168), 0.9, false, Vector2(56, 12)],
	["s1_a", Vector2(3930, 2180), 0.9, true, Vector2(150, 26)],
	["b3", Vector2(4040, 2158), 0.85, false, Vector2(54, 14)],
	# Верховья: пропасть и река начинались по линейке
	["s2_d", Vector2(2728, -122), 1.0, true, Vector2(180, 30)],
	["b6", Vector2(2640, -116), 0.8, false, Vector2(60, 14)],
	["s1_a", Vector2(2116, -134), 0.85, false, Vector2(140, 24)],
]
## Горы пригорода серее и светлее местной скалы
const TINT := Color(0.74, 0.66, 0.58)
const BONFIRE := Vector2(3796, 1394)

## Вырезы из полигонов воды и пропасти: тело героя над ступнями — 22 px,
## поэтому северный край выше края настила на столько же
const LANES := [
	Rect2(3180, 1248, 580, 52),
	Rect2(1690, 1058, 200, 58),
	Rect2(1752, 1266, 150, 66),
	Rect2(1752, 1445, 262, 51),
]
## Парапеты и устои
const RAILS := [
	Rect2(3216, 1216, 456, 32), Rect2(3216, 1300, 376, 28), Rect2(3590, 1300, 96, 78),
]


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if "bake" in args:
		_bake_face()
		_bake_rocks()
		_bake_path()
	if "apply" in args:
		_apply()
	quit()


func _image(path: String) -> Image:
	var img := (load(path) as Texture2D).get_image()
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	return img


func _bake_face() -> void:
	var img := _image(FACE)
	var w := img.get_width()
	var h := img.get_height()
	var d := img.get_data()
	var seen := PackedByteArray()
	seen.resize(w * h)
	var removed := 0
	for i in w * h:
		if seen[i] or d[i * 4 + 3] < 8:
			continue
		var stack := PackedInt32Array([i])
		var piece := PackedInt32Array()
		seen[i] = 1
		var x0 := w
		var x1 := 0
		while not stack.is_empty():
			var k := stack[-1]
			stack.remove_at(stack.size() - 1)
			piece.append(k)
			x0 = mini(x0, k % w)
			x1 = maxi(x1, k % w)
			for n in [k - 1, k + 1, k - w, k + w]:
				if n < 0 or n >= w * h or absi(n % w - k % w) > 1 or seen[n] or d[n * 4 + 3] < 8:
					continue
				seen[n] = 1
				stack.append(n)
		if x1 - x0 + 1 < MIN_PIECE:
			removed += 1
			for k in piece:
				d[k * 4 + 3] = 0
	var out := Image.create_from_data(w, h, false, Image.FORMAT_RGBA8, d)
	out.compress(Image.COMPRESS_BPTC, Image.COMPRESS_SOURCE_GENERIC)
	var err := ResourceSaver.save(ImageTexture.create_from_image(out), FACE, ResourceSaver.FLAG_COMPRESS)
	print("[chasm_fix] грань пропасти: убрано обрезков %d (%s)" % [removed, error_string(err)])


func _bake_rocks() -> void:
	var src := _image(SRC_ATLAS + ".res")
	var meta: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SRC_ATLAS + ".json"))
	var w := 1024
	var pos := Vector2i.ZERO
	var row := 0
	var out := Image.create(w, 1024, false, Image.FORMAT_RGBA8)
	var js := {"_ts": 2.5}
	for k in PIECES:
		var r := Rect2i(meta[k][0], meta[k][1], meta[k][2], meta[k][3])
		if pos.x + r.size.x > w:
			pos = Vector2i(0, pos.y + row + 4)
			row = 0
		out.blit_rect(src, r, pos)
		js[k] = [pos.x, pos.y, r.size.x, r.size.y]
		pos.x += r.size.x + 4
		row = maxi(row, r.size.y)
	out.crop(w, pos.y + row)
	var path := TEX + ROCKS + ".png"
	var err := out.save_png(ProjectSettings.globalize_path(path))
	AU.write_import(path, false)
	var f := FileAccess.open(TEX + ROCKS + ".json", FileAccess.WRITE)
	f.store_string(JSON.stringify(js, "\t"))
	print("[chasm_fix] скалы %s (%s)" % [out.get_size(), error_string(err)])


## Ось тропы: к мосту, по настилу и плавно вниз к старой тропе на востоке
func _path_y(x: float) -> float:
	if x < 3300.0:
		return lerpf(1281.0, DECK_Y, smoothstep(3200.0, 3300.0, x))
	return lerpf(DECK_Y + 1.0, 1354.0, smoothstep(3730.0, 3935.0, x))


func _bake_path() -> void:
	var img := _image(PATHS)
	var noise := FastNoiseLite.new()
	noise.seed = 9
	noise.frequency = 1.0 / 90.0
	var px := WORLD.size.x / img.get_width()
	var x0 := int((3232.0 - WORLD.position.x) / px)
	var x1 := int((3932.0 - WORLD.position.x) / px)
	var y0 := int((1200.0 - WORLD.position.y) / px)
	var y1 := int((1440.0 - WORLD.position.y) / px)
	for x in range(x0, x1):
		var wx := WORLD.position.x + (x + 0.5) * px
		var c := _path_y(wx) + noise.get_noise_2d(wx, 0.0) * 5.0
		var slope := (_path_y(wx + 4.0) - _path_y(wx - 4.0)) / 8.0
		var k := 1.0 / sqrt(1.0 + slope * slope)
		var hw := 14.0 + noise.get_noise_2d(wx, 300.0) * 4.0
		for y in range(y0, y1):
			var d := absf(WORLD.position.y + (y + 0.5) * px - c) * k
			var col := img.get_pixel(x, y)
			col.r = clampf(1.0 - (d - hw) / 28.0, 0.0, 1.0)
			img.set_pixel(x, y, col)
	var err := ResourceSaver.save(ImageTexture.create_from_image(img), PATHS, ResourceSaver.FLAG_COMPRESS)
	print("[chasm_fix] тропа у моста (%s)" % error_string(err))


func _apply() -> void:
	var lvl: Node = (load(SCENE) as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_MAIN)
	var objects := lvl.get_node("Objects")
	for n in lvl.find_children("*", "", true, false):
		if is_instance_valid(n) and n.has_meta(META):
			n.get_parent().remove_child(n)
			n.free()
	(lvl.get_node("Objects/BonfireChasm") as Node2D).position = BONFIRE
	# Скалы
	var tex := load(TEX + ROCKS + ".png") as Texture2D
	var js: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(TEX + ROCKS + ".json"))
	for p in PLACE:
		var r: Array = js[p[0]]
		var s := Sprite2D.new()
		s.name = "ChasmRock_%s_%d" % [p[0], int(p[1].x)]
		s.texture = tex
		s.region_enabled = true
		s.region_rect = Rect2(r[0], r[1], r[2], r[3])
		s.centered = false
		s.offset = Vector2(-float(r[2]) * 0.5, -float(r[3]) + 8.0)
		s.scale = Vector2.ONE * float(p[2]) / 2.5
		s.flip_h = p[3]
		s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		s.position = p[1]
		s.self_modulate = TINT
		s.set_meta(META, true)
		objects.add_child(s)
		s.owner = lvl
		var body := StaticBody2D.new()
		body.name = "Body"
		var cs := CollisionShape2D.new()
		var sh := RectangleShape2D.new()
		sh.size = (p[4] as Vector2) / s.scale
		cs.shape = sh
		cs.position = Vector2(0, -(p[4] as Vector2).y * 0.5) / s.scale
		s.add_child(body)
		body.owner = lvl
		body.add_child(cs)
		cs.owner = lvl
	# Проходы
	var col := lvl.get_node("Collision")
	var cut := 0
	for c in col.get_children():
		if not c is CollisionPolygon2D:
			continue
		var parts: Array = [(c as CollisionPolygon2D).polygon]
		var touched := false
		for lane in LANES:
			var l := PackedVector2Array([lane.position, Vector2(lane.end.x, lane.position.y), lane.end, Vector2(lane.position.x, lane.end.y)])
			var next: Array = []
			for pts in parts:
				if Geometry2D.intersect_polygons(pts, l).is_empty():
					next.append(pts)
					continue
				touched = true
				for q in Geometry2D.clip_polygons(pts, l):
					if Geometry2D.is_polygon_clockwise(q) and Geometry2D.clip_polygons(pts, l).size() > 1:
						print("[chasm_fix] ВНИМАНИЕ: дыра внутри ", c.name)
					next.append(q)
			parts = next
		if not touched:
			continue
		cut += 1
		for i in parts.size():
			if i == 0:
				(c as CollisionPolygon2D).polygon = parts[0]
			else:
				var n := CollisionPolygon2D.new()
				n.name = "%s_%d" % [c.name, i + 1]
				n.polygon = parts[i]
				col.add_child(n)
				n.owner = lvl
	var rails := StaticBody2D.new()
	rails.name = "BridgeRails"
	rails.set_meta(META, true)
	lvl.add_child(rails)
	lvl.move_child(rails, lvl.get_node("RouteWalls").get_index() + 1)
	rails.owner = lvl
	for i in RAILS.size():
		var cs := CollisionShape2D.new()
		cs.name = "Rail%d" % i
		var sh := RectangleShape2D.new()
		sh.size = RAILS[i].size
		cs.shape = sh
		cs.position = RAILS[i].get_center()
		rails.add_child(cs)
		cs.owner = lvl
	var ps := PackedScene.new()
	var err := ps.pack(lvl)
	if err == OK:
		err = ResourceSaver.save(ps, SCENE)
	print("[chasm_fix] скал %d, вырезов в полигонах %d, сохранено: %s" % [PLACE.size(), cut, error_string(err)])
	lvl.free()
