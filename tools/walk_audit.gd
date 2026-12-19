extends Node
## walk_audit.gd — обход карты «ногами» без ручной игры (tools/walk_audit.tscn).
## Запускает уровень, расставляет по сетке настоящую фигуру героя и заливкой от
## точки старта находит, куда он может дойти; поверх снимков рисует:
##   красное  — твёрдо (фигура тела), зелёное — герой туда доходит,
##   синее    — свободно, но дойти нельзя (замурованный карман).
## Где зелёное лежит НА картинке стены или дома — герой в неё «входит»; где
## красное лежит на пустой земле — невидимый упор.
##   godot --path . --resolution 1600x900 res://tools/walk_audit.tscn --
##       --out=C:/tmp/w [--scene=...] [--at=x,y;x,y] [--grid=x,y,w,h]
##       [--zoom=0.8] [--from=x,y] [--clean] [--wait=6] [--hour=12]
## --grid — снять прямоугольник мира внахлёст; --clean — ещё и без разметки.
## Запускать НЕ headless.

const STEP := 8.0
const FINE := 4.0
const HERO_R := 5.0
const HERO_H := 22.0

var _args := {}
var _mask := 1


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		_args[kv[0]] = kv[1] if kv.size() > 1 else ""
	var gq := get_node("/root/GraphicsQuality")
	gq.set("auto", false)
	gq.set("manual_level", int(_args.get("quality", "1")))
	var target: Node = load(_args.get("scene", "res://reference_map_level/reference_map.tscn")).instantiate()
	get_tree().root.add_child.call_deferred(target)
	get_tree().set_deferred("current_scene", target)
	await get_tree().create_timer(float(_args.get("wait", "6"))).timeout
	var zoom := float(_args.get("zoom", "0.8"))
	var w := get_node_or_null("/root/Weather")
	if w:
		w.set("time_frozen", true)
		w.call("set_weather", 0, true)
		w.call("set_hour", float(_args.get("hour", "12")))
	var start := Vector2.ZERO
	for n in get_tree().get_nodes_in_group("player"):
		start = (n as Node2D).global_position
		_mask = (n as CollisionObject2D).collision_mask & ~(2 | 4)
		(n as Node2D).visible = false
		n.process_mode = Node.PROCESS_MODE_DISABLED
	print("[walk_audit] старт ", start, " маска ", _mask)
	if _args.has("from"):
		start = _v(_args["from"])
	for n in target.find_children("*", "CanvasLayer", true, false):
		(n as CanvasLayer).visible = false
	for n in target.find_children("*", "CanvasModulate", true, false):
		(n as CanvasModulate).color = Color.WHITE
	for nm in ["CloudShadows", "Foreground", "Fog", "Grade"]:
		var n := target.find_child(nm, true, false)
		if n is CanvasItem:
			(n as CanvasItem).visible = false

	# --hide=Узел,Путь/Узел — спрятать слои (искать, кто рисует мусор)
	for nm in String(_args.get("hide", "")).split(",", false):
		var hn := target.get_node_or_null(nm)
		if hn is CanvasItem:
			(hn as CanvasItem).visible = false
		else:
			print("[walk_audit] нет узла ", nm)
	var pts: Array[Vector2] = []
	if _args.has("grid"):
		var g := String(_args["grid"]).split(",")
		var r := Rect2(float(g[0]), float(g[1]), float(g[2]), float(g[3]))
		var view := get_viewport().get_visible_rect().size / zoom
		var nx := int(ceil(r.size.x / view.x))
		var ny := int(ceil(r.size.y / view.y))
		for y in ny:
			for x in nx:
				pts.append(r.position + Vector2((x + 0.5) * r.size.x / nx, (y + 0.5) * r.size.y / ny))
	else:
		for s in String(_args.get("at", "0,0")).split(";", false):
			pts.append(_v(s))

	# --block=x,y,w,h;... — перекрыть прямоугольники (проверка: без мостов на тот
	# берег не попасть)
	for b in String(_args.get("block", "")).split(";", false):
		var g := b.split(",")
		var body := StaticBody2D.new()
		var cs := CollisionShape2D.new()
		var sh := RectangleShape2D.new()
		sh.size = Vector2(float(g[2]), float(g[3]))
		cs.shape = sh
		body.position = Vector2(float(g[0]), float(g[1])) + sh.size * 0.5
		body.add_child(cs)
		target.add_child(body)
		await get_tree().physics_frame
		await get_tree().physics_frame
	var overlay := Sprite2D.new()
	var t0 := Time.get_ticks_msec()
	var area := Rect2(-3600, -900, 9700, 5400)
	if _args.has("area"):
		var g := String(_args["area"]).split(",")
		area = Rect2(float(g[0]), float(g[1]), float(g[2]), float(g[3]))
	overlay.texture = ImageTexture.create_from_image(_walk(target, start, area))
	print("[walk_audit] сетка %d мс" % (Time.get_ticks_msec() - t0))
	overlay.centered = false
	overlay.position = area.position
	overlay.scale = Vector2.ONE * FINE
	overlay.z_index = 4000
	overlay.z_as_relative = false
	overlay.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var m := CanvasItemMaterial.new()
	m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	overlay.material = m
	overlay.modulate.a = float(_args.get("alpha", "0.45"))
	target.add_child(overlay)

	var cam := Camera2D.new()
	cam.top_level = true
	cam.zoom = Vector2(zoom, zoom)
	target.add_child(cam)
	for i in pts.size():
		cam.global_position = pts[i]
		cam.make_current()
		for mode in (["clean", "walk"] if _args.has("clean") else ["walk"]):
			overlay.visible = mode == "walk"
			await get_tree().create_timer(1.0).timeout
			await RenderingServer.frame_post_draw
			var f := "%s_%02d_%s.png" % [_args.get("out", "user://walk"), i, mode]
			var img := get_viewport().get_texture().get_image()
			img.save_png(f)
			print("[walk_audit] ", f, " центр ", pts[i], " мир ", get_viewport().get_visible_rect().size / zoom)
	get_tree().quit()


func _v(s: String) -> Vector2:
	var xy := s.split(",")
	return Vector2(float(xy[0]), float(xy[1]))


func _walk(target: Node, start: Vector2, area: Rect2) -> Image:
	var space := (target as Node2D).get_world_2d().direct_space_state if target is Node2D \
			else get_viewport().world_2d.direct_space_state
	var cap := CapsuleShape2D.new()
	cap.radius = HERO_R
	cap.height = HERO_H
	var q := PhysicsShapeQueryParameters2D.new()
	q.shape = cap
	q.collision_mask = _mask
	var pq := PhysicsPointQueryParameters2D.new()
	pq.collision_mask = _mask
	var w := int(area.size.x / STEP)
	var h := int(area.size.y / STEP)
	var free := PackedByteArray()
	free.resize(w * h)
	for y in h:
		for x in w:
			q.transform = Transform2D(0.0, area.position + Vector2(x + 0.5, y + 0.5) * STEP)
			if space.intersect_shape(q, 1).is_empty():
				free[y * w + x] = 1
	var s := Vector2i(((start - area.position) / STEP).floor())
	var stack: Array[int] = []
	for dy in range(-3, 4):
		for dx in range(-3, 4):
			var k := (s.y + dy) * w + s.x + dx
			if k >= 0 and k < free.size() and free[k] == 1:
				free[k] = 2
				stack.append(k)
	while not stack.is_empty():
		var k: int = stack.pop_back()
		var x := k % w
		for d in [-1, 1, -w, w]:
			var n: int = k + d
			if n < 0 or n >= free.size() or free[n] != 1:
				continue
			if absi(n % w - x) > 1:
				continue
			free[n] = 2
			stack.append(n)
	var r := int(STEP / FINE)
	var img := Image.create(w * r, h * r, false, Image.FORMAT_RGBA8)
	for y in h * r:
		for x in w * r:
			# Точка ног, а не середины тела: низ капсулы на HERO_H/2 ниже
			var p := area.position + Vector2(x + 0.5, y + 0.5) * FINE
			pq.position = p
			if not space.intersect_point(pq, 1).is_empty():
				img.set_pixel(x, y, Color(1, 0, 0))
				continue
			var cy := int((p.y - HERO_H * 0.5 - area.position.y) / STEP)
			if cy < 0:
				continue
			var v := free[cy * w + x / r]
			if v == 2:
				img.set_pixel(x, y, Color(0, 1, 0, 0.45))
			elif v == 1:
				img.set_pixel(x, y, Color(0.1, 0.3, 1))
	return img
