extends Node
## map_shot.gd — снимки карты в нескольких точках без ручной игры (сцена
## tools/map_shot.tscn). Запуск НЕ headless — нужен рендер:
##   godot --path . --resolution 1920x1080 res://tools/map_shot.tscn --
##       --out=C:/tmp/shot --at=3500,0;4200,300 [--zoom=0.6] [--wait=7]
##       [--scene=...] [--hero=x,y] [--bright]
## --at — точки (мировые px) через «;», для каждой — <out>_<i>.png.
## Снимает своя камера (камера героя не трогается). Герой ставится в --hero.
## --bright — без ночи: CanvasModulate белые, ночная цветокоррекция скрыта
## (чтобы разглядеть арт; свет и тени при этом не те, что в игре).

var _args := {}


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		_args[kv[0]] = kv[1] if kv.size() > 1 else ""
	var path: String = _args.get("scene", "res://reference_map_level/reference_map.tscn")
	# Не change_scene: он освободил бы и этот узел (он и есть текущая сцена)
	var target: Node = load(path).instantiate()
	get_tree().root.add_child.call_deferred(target)
	get_tree().set_deferred("current_scene", target)
	await get_tree().create_timer(float(_args.get("wait", "7"))).timeout
	var pts: Array[Vector2] = []
	for s in String(_args.get("at", "0,0")).split(";", false):
		var xy := s.split(",")
		pts.append(Vector2(float(xy[0]), float(xy[1])))
	var hero := _hero()
	if hero and _args.has("hero"):
		var hx := String(_args["hero"]).split(",")
		hero.global_position = Vector2(float(hx[0]), float(hx[1]))
	if _args.has("bright"):
		_brighten(target)
	var cam := Camera2D.new()
	cam.top_level = true
	target.add_child(cam)
	var zoom := float(_args.get("zoom", "0.6"))
	cam.zoom = Vector2(zoom, zoom)
	var out := String(_args.get("out", "user://map_shot"))
	for i in pts.size():
		cam.global_position = pts[i]
		cam.make_current()
		await get_tree().create_timer(1.2).timeout
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		var f := "%s_%d.png" % [out, i]
		img.save_png(f)
		print("[map_shot] ", f)
	get_tree().quit()


func _brighten(root: Node) -> void:
	for n in root.find_children("*", "CanvasModulate", true, false):
		(n as CanvasModulate).color = Color.WHITE
		(n as CanvasModulate).set_process(false)
	var w := get_node_or_null("/root/Weather")
	if w:
		w.set_process(false)
	for nm in ["CloudShadows", "CloudCopy", "Foreground"]:
		var n := root.find_child(nm, true, false)
		if n is CanvasItem:
			(n as CanvasItem).visible = false
	for n in root.find_children("*", "CanvasLayer", true, false):
		if (n as CanvasLayer).layer >= 1:
			(n as CanvasLayer).visible = false


func _hero() -> Node2D:
	for n in get_tree().get_nodes_in_group("player"):
		if n.is_multiplayer_authority():
			return n
	return null
