extends SceneTree
## Восточная стена Хольмвика на юг: продолжение боковой стены города
## (x = 1960) от Нижней стены через поле боя до опушки. За ней (восточнее) —
## будущий новый район.
##
## Арт — тот же атлас town_walls_hd (партия 7). Своё помечено метой
## east_wall: повторный запуск сначала удаляет прежнее.
##   godot --headless --path . -s res://tools/holmvik_east_wall.gd [-- apply]
## Потом tools/bake_navmesh.gd.

const SCENE := "res://reference_map_level/reference_map.tscn"
const ATLAS := "res://reference_map_level/textures/town_walls_hd.png"
const META_FILE := "res://reference_map_level/textures/town_walls_hd.json"
const META := "east_wall"
const TS := 2.5

const X := 1960.0
const TOP := 2600.0
const BOTTOM := 3900.0
## Башни: [ключ атласа, y основания]
const TOWERS := [["tower_corner", 2622.0], ["tower_round", 3270.0], ["tower_corner", 3905.0]]
const BUTTRESSES := [2940.0, 3590.0]
const RUN_STEP := 0.92
const WALL_THICK := 24.0
const TOWER_FOOT := Vector2(150, 56)

var _meta: Dictionary
var _tex: Texture2D
var _lvl: Node
var _count := 0


func _initialize() -> void:
	var apply := OS.get_cmdline_user_args().has("apply")
	_meta = JSON.parse_string(FileAccess.get_file_as_string(META_FILE))
	_tex = load(ATLAS) as Texture2D
	_lvl = (load(SCENE) as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_MAIN)
	var objects := _lvl.get_node("Objects")
	var walls := _lvl.get_node("Blockout/Walls")
	for parent in [objects, walls]:
		for c in parent.get_children():
			if c.has_meta(META):
				parent.remove_child(c)
				c.free()

	# Боковая стена: куски снизу вверх, каменная грань — на запад, к игроку
	var run_h: float = _rect_of("wall_run").size.y / TS
	var y := BOTTOM
	while y - run_h > TOP:
		_sprite(objects, "wall_run", Vector2(X, y), true)
		y -= run_h * RUN_STEP
	_sprite(objects, "wall_run", Vector2(X, TOP + run_h), true)
	for by in BUTTRESSES:
		_sprite(objects, "buttress", Vector2(X - 6.0, by), false)

	_wall_rect(walls, "EW_Wall", Rect2(X - WALL_THICK * 0.5, TOP, WALL_THICK, BOTTOM - TOP))
	var i := 0
	for t in TOWERS:
		var base := Vector2(X, t[1])
		var s := _sprite(objects, t[0], base, true)
		if t[0] == "tower_round":
			s.offset.y += 2.0
		_wall_rect(walls, "EW_Tower%d" % i, Rect2(base - Vector2(TOWER_FOOT.x * 0.5, TOWER_FOOT.y), TOWER_FOOT))
		i += 1

	print("[east_wall] спрайтов %d, x=%d, y %d..%d" % [_count, X, TOP, BOTTOM])
	if apply:
		var ps := PackedScene.new()
		var err := ps.pack(_lvl)
		if err == OK:
			err = ResourceSaver.save(ps, SCENE)
		print("[east_wall] сцена сохранена (%s)" % error_string(err))
	else:
		print("[east_wall] пробный прогон, для записи: -- apply")
	_lvl.free()
	quit()


func _rect_of(key: String) -> Rect2:
	var r: Array = _meta[key]
	return Rect2(r[0], r[1], r[2], r[3])


func _sprite(objects: Node, key: String, base: Vector2, flip: bool) -> Sprite2D:
	var r := _rect_of(key)
	var s := Sprite2D.new()
	s.name = "EW_%s_%d" % [key, int(base.y)]
	s.texture = _tex
	s.region_enabled = true
	s.region_rect = r
	s.centered = false
	s.offset = Vector2(-r.size.x * 0.5, -r.size.y + 4.0)
	s.scale = Vector2.ONE / TS
	s.flip_h = flip
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	s.position = base
	s.set_meta(META, key)
	objects.add_child(s)
	s.owner = _lvl
	_count += 1
	return s


func _wall_rect(walls: Node, node_name: String, r: Rect2) -> void:
	var cs := CollisionShape2D.new()
	cs.name = node_name
	var sh := RectangleShape2D.new()
	sh.size = r.size
	cs.shape = sh
	cs.position = r.get_center()
	cs.set_meta(META, true)
	walls.add_child(cs)
	cs.owner = _lvl
