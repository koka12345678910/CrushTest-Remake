extends Node
## map_shot.gd — снимки карты в нескольких точках без ручной игры (сцена
## tools/map_shot.tscn). Запуск НЕ headless — нужен рендер:
##   godot --path . --resolution 1920x1080 res://tools/map_shot.tscn --
##       --out=C:/tmp/shot --at=3500,0;4200,300 [--zoom=0.6] [--wait=7]
##       [--scene=...] [--hero=x,y] [--bright] [--hours=6.3,12,18.8] [--weather=0] [--quality=0..3]
## --hours — снять каждую точку в эти часы: <out>_<i>_h<час>.png.
## --at — точки (мировые px) через «;», для каждой — <out>_<i>.png.
## Снимает своя камера (камера героя не трогается). Герой ставится в --hero.
## --bright — без ночи: CanvasModulate белые, ночная цветокоррекция скрыта
## (чтобы разглядеть арт; свет и тени при этом не те, что в игре).
## --map — кадр для карты на M: без героя, врагов, находок, тумана и распахнутых
## дверей (карта не должна выдавать то, что игрок ещё не нашёл).

var _args := {}


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		_args[kv[0]] = kv[1] if kv.size() > 1 else ""
	# Качество для снимка — только в память, настройки игрока не меняются
	if _args.has("quality"):
		var gq := get_node("/root/GraphicsQuality")
		gq.set("auto", false)
		gq.set("manual_level", int(_args["quality"]))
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
	if _args.has("map"):
		_clean_for_map(target)
	var cam := Camera2D.new()
	cam.top_level = true
	target.add_child(cam)
	var zoom := float(_args.get("zoom", "0.6"))
	cam.zoom = Vector2(zoom, zoom)
	var out := String(_args.get("out", "user://map_shot"))
	var hours := String(_args.get("hours", "")).split(",", false)
	var w := get_node_or_null("/root/Weather")
	if w and (not hours.is_empty() or _args.has("weather")):
		w.set("time_frozen", true)
		w.call("set_weather", int(_args.get("weather", "0")), true)
	if hours.is_empty():
		hours = PackedStringArray([""])
	for i in pts.size():
		cam.global_position = pts[i]
		cam.make_current()
		for h in hours:
			if h != "" and w:
				w.call("set_hour", float(h))
			await get_tree().create_timer(1.2).timeout
			await RenderingServer.frame_post_draw
			var img := get_viewport().get_texture().get_image()
			var f := "%s_%d%s.png" % [out, i, "_h" + h if h != "" else ""]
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


func _clean_for_map(root: Node) -> void:
	for g in ["player", "enemy", "boss", "loot"]:
		for n in get_tree().get_nodes_in_group(g):
			(n as CanvasItem).visible = false
	for n in get_tree().get_nodes_in_group("outdoor_haze"):
		if (n as CanvasItem).material is ShaderMaterial:
			(n as CanvasItem).visible = false
	# Дымка пропасти, оврага и болота (immersion.gd): сверху пропасть из-за неё
	# похожа на дорогу
	for n in root.find_children("*Mist", "", true, false):
		if n is CanvasItem:
			(n as CanvasItem).visible = false
	for h in get_tree().get_nodes_in_group("house_interior"):
		h.set_process(false)
		for nm in ["DoorLight", "DoorGlow"]:
			if h.has_node(nm):
				(h.get_node(nm) as CanvasItem).visible = false
		var ext: Node = h.get_node_or_null(h.exterior_path)
		if ext and ext.has_node("OpenDoor"):
			(ext.get_node("OpenDoor") as CanvasItem).visible = false


func _hero() -> Node2D:
	for n in get_tree().get_nodes_in_group("player"):
		if n.is_multiplayer_authority():
			return n
	return null
