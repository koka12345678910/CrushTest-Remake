extends SceneTree
## tools/holmvik_west_exit.gd — выход из Хольмвика от фермы в пригород
## (outskirts_level): дорога от проёма в заборе на запад до края, зона выхода
## ExitWest и точка возвращения Markers/EntryWest.
## godot --headless --path . -s res://tools/holmvik_west_exit.gd -- apply
## Повторный запуск безопасен. Запускать заново после holmvik_approach.gd:
## тот перерисовывает маску троп с исходной и стирает этот кусок дороги.

const SCENE := "res://reference_map_level/reference_map.tscn"
const PATHS := "res://reference_map_level/textures/terrain/paths.res"
const WORLD := Rect2(-3520, -704, 9408, 5120)
## Ось дороги: от проёма в заборе фермы на запад, за край камеры
const ROAD_A := Vector2(-2900, 1072)
const ROAD_B := Vector2(-3100, 1072)
const ROAD_HALF := 36.0
## Проём в западной стене границы карты (узел Collision) под дорогу, по y
const GAP := Vector2(1012, 1132)
## Западная стена в списке фигур: центр x, верх и низ
const WALL_X := -2984.0
const WALL_TOP := -144.0
const WALL_BOTTOM := 3904.0
const WALL_ID := "RectangleShape2D_ijyj8"


func _initialize() -> void:
	var apply := "apply" in OS.get_cmdline_user_args()
	_road(apply)
	_nodes(apply)
	_wall(apply)
	quit()


func _road(apply: bool) -> void:
	var img := (load(PATHS) as Texture2D).get_image()
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	var k := img.get_width() / WORLD.size.x
	var bb := Rect2(ROAD_A, Vector2.ZERO).expand(ROAD_B).grow(ROAD_HALF + 12.0)
	var painted := 0
	for ty in range(maxi(int((bb.position.y - WORLD.position.y) * k), 0), mini(int((bb.end.y - WORLD.position.y) * k), img.get_height() - 1) + 1):
		for tx in range(maxi(int((bb.position.x - WORLD.position.x) * k), 0), mini(int((bb.end.x - WORLD.position.x) * k), img.get_width() - 1) + 1):
			var p := WORLD.position + Vector2(tx + 0.5, ty + 0.5) / k
			var d := Geometry2D.get_closest_point_to_segment(p, ROAD_A, ROAD_B).distance_to(p)
			var h := fposmod(sin(tx * 12.9898 + ty * 78.233) * 43758.5453, 1.0)
			var edge := ROAD_HALF * (0.85 + 0.3 * h)
			var v := 1.0 - smoothstep(edge - 12.0, edge, d)
			var c := img.get_pixel(tx, ty)
			if v > c.r:
				c.r = v
				img.set_pixel(tx, ty, c)
				painted += 1
	var err := OK
	if apply and painted > 0:
		err = ResourceSaver.save(ImageTexture.create_from_image(img), PATHS)
	print("[west_exit] дорога: %d текселей (%s)" % [painted, error_string(err)])


func _nodes(apply: bool) -> void:
	var text := FileAccess.get_file_as_string(SCENE)
	if text.contains("[node name=\"ExitWest\""):
		print("[west_exit] узлы уже есть")
		return
	var res := "[ext_resource type=\"Script\" path=\"res://outskirts_level/scripts/exit_zone.gd\" id=\"west_exit_zone\"]\n"
	var at := text.find("[sub_resource")
	text = text.substr(0, at).strip_edges(false, true) + "\n" + res + "\n" + text.substr(at)
	text = text.strip_edges(false, true) + "\n\n" + "\n".join([
		"[node name=\"ExitWest\" type=\"Area2D\" parent=\".\"]",
		"position = Vector2(-2990, 1072)",
		"script = ExtResource(\"west_exit_zone\")",
		"target_scene = \"res://outskirts_level/outskirts.tscn\"",
		"target_entry = \"PlayerSpawn\"",
		"size = Vector2(40, 220)",
		"",
		"[node name=\"EntryWest\" type=\"Marker2D\" parent=\"Markers\"]",
		"position = Vector2(-2885, 1072)",
		""])
	if apply:
		var f := FileAccess.open(SCENE, FileAccess.WRITE)
		if f == null:
			print("[west_exit] не могу записать сцену (занята редактором?)")
			return
		f.store_string(text)
		f.close()
	print("[west_exit] узлы ExitWest и EntryWest ", "записаны" if apply else "(отчёт)")


## Стена на западе — одна фигура на всю высоту карты: режем на две, между
## ними проём. Правка текстом, как у tools/place_order.gd
func _wall(apply: bool) -> void:
	var text := FileAccess.get_file_as_string(SCENE)
	if text.contains("id=\"west_wall_south\""):
		print("[west_exit] проём уже вырезан")
		return
	var north := GAP.x - WALL_TOP
	var south := WALL_BOTTOM - GAP.y
	var old_shape := "id=\"%s\"]\nsize = Vector2(48, 4048)\n" % WALL_ID
	var old_tf := "shape_transforms = Array[Transform2D]([Transform2D(1, 0, 0, 1, -2984, 1880), "
	if not text.contains(old_shape) or not text.contains(old_tf):
		print("[west_exit] стена изменилась — проём не вырезан")
		return
	text = text.replace(old_shape, "id=\"%s\"]\nsize = Vector2(48, %d)\n\n[sub_resource type=\"RectangleShape2D\" id=\"west_wall_south\"]\nsize = Vector2(48, %d)\n" % [WALL_ID, north, south])
	text = text.replace(old_tf, "shape_transforms = Array[Transform2D]([Transform2D(1, 0, 0, 1, %d, %d), " % [WALL_X, WALL_TOP + north / 2.0])
	# Южную половину — в конец обоих списков того же узла
	var a := text.find("shapes = Array[Shape2D]([SubResource(\"%s\")" % WALL_ID)
	var e := text.find("])\n", a)
	text = text.insert(e, ", SubResource(\"west_wall_south\")")
	var t := text.find("shape_transforms = Array[Transform2D]([", e)
	var te := text.find("])\n", t)
	text = text.insert(te, ", Transform2D(1, 0, 0, 1, %d, %d)" % [WALL_X, GAP.y + south / 2.0])
	if apply:
		var f := FileAccess.open(SCENE, FileAccess.WRITE)
		if f == null:
			print("[west_exit] не могу записать сцену (занята редактором?)")
			return
		f.store_string(text)
		f.close()
	print("[west_exit] проём в западной стене: ", "вырезан" if apply else "(отчёт)")
