extends SceneTree
## widen_streets.gd — горизонтальные улицы Хольмвика в полтора раза шире
## (2026-11-27). Город НЕ пересобирается: ряд домов по одной стороне улицы
## сдвигается от неё вместе со всем, что к дому привязано, — дворы, заглушки
## щелей и мостовая потом строятся заново своими инструментами.
##
## Какой ряд двигается: у верхней, высокой и нижней улиц — южный ряд (дома
## задом к улице, их крыши нависали над улицей и прятали врагов) — на юг, в
## дворы; у южной улицы южный ряд упёрся в стену — там северный ряд (фасады)
## уходит на север.
##
## С домом едут: коллизия подножия (прямоугольник Collision под домом), его
## контактная тень (ContactShadows), огни пожара внутри (campfire.tscn),
## вещи у стен (town_prop, hd_prop, art3 и прочие узлы Objects в полосе
## подножия), фонари ряда и их свет (Night/LanternTown*). НЕ едут: враги,
## павшие стражи (лежат на улице), камни клятвы, частокол/стены (blockout,
## temple_court), заглушки щелей и баррикады (route_v1 — holmvik_route.gd
## apply), дворы (yard_v1 — holmvik_yards.gd apply).
##
## Шаги:
##   dry   — только отчёт: что и куда поедет;
##   apply — сдвиг, сцена сохраняется;
##   masks — земля улиц (маска троп R, утоптанная земля по краям мостовой)
##           шире: в paths_pre_yards.res (дворы рисуют поверх неё).
## Полный порядок:
##   widen_streets apply masks → holmvik_route.gd apply → cobble_road.gd
##   streets → street_trees.gd apply → holmvik_yards.gd apply ground →
##   bake_navmesh.gd (во временный файл, потом поверх navmesh.res).
## Ширины и середины улиц для инструментов — в holmvik_town.gd STREETS и
## FREE_RECTS (уже новые), проход баррикады южной улицы — в BARRIERS.

const SCENE := "res://reference_map_level/reference_map.tscn"
const TEX := "res://reference_map_level/textures/"
const PATHS_PRE := TEX + "terrain/paths_pre_yards.res"
const WORLD := Rect2(-3520, -704, 9408, 5120)
const HT := preload("res://tools/holmvik_town.gd")

## Ряды: [имя, основание y от, до, сдвиг по y]. Ширина улицы ×1.5 от
## прежней свободной полосы (FREE_RECTS): 110→165, 110→165, 150→225, 120→180
const ROWS := [
	["верхняя улица, южный ряд", -200.0, -170.0, 55.0],
	["высокая улица, южный ряд", 285.0, 310.0, 55.0],
	["южная улица, северный ряд", 1440.0, 1472.0, -75.0],
	["нижняя улица, южный ряд", 2400.0, 2425.0, 60.0],
]
## Метки узлов, которые остаются на месте
const STAY_META := ["order_enemy", "town_fallen", "route_v1", "yard_v1", "blockout", "temple_court"]
## Улицы в маске троп для шага masks: [старая середина y, новая середина y,
## новая ширина] — как в holmvik_town.gd STREETS
const DIRT := [
	[-320.0, -292.5, 165.0, -2250.0, 1900.0],
	[150.0, 177.5, 165.0, -2250.0, 1650.0],
	[1538.0, 1500.5, 203.0, -2250.0, 1610.0],
	[2240.0, 2270.0, 180.0, -2900.0, 1900.0],
]

var report: Array[String] = []


func _initialize() -> void:
	var steps := Array(OS.get_cmdline_user_args())
	if steps.is_empty():
		steps = ["dry"]
	for s in steps:
		match s:
			"dry":
				_shift(false)
			"apply":
				_shift(true)
			"masks":
				_masks()
	for r in report:
		print("[widen_streets] ", r)
	quit()


func _stays(n: Node) -> bool:
	for m in STAY_META:
		if n.has_meta(m):
			return true
	if n.get_script() and String(n.get_script().resource_path).ends_with("bonfire.gd"):
		return true
	if n.is_in_group("enemy") or String(n.scene_file_path).contains("enemy"):
		return true
	return false


func _shift(write: bool) -> void:
	var lvl := (load(SCENE) as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_MAIN)
	if lvl.get_node("Ground").get("material") == null:
		report.append("ОШИБКА: материал земли не загрузился — сначала --import")
		lvl.free()
		return
	var objects := lvl.get_node("Objects")
	var night := lvl.get_node("Night")
	var col := lvl.get_node("Collision")
	var shapes: Array = col.get("shapes")
	var xf: Array = col.get("shape_transforms")
	var shadows := lvl.get_node("ContactShadows")
	var sd: PackedFloat32Array = shadows.get("data")

	var moved_nodes := {}
	var moved_shapes := {}
	var moved_shadows := {}
	var new_feet: Array[Rect2] = []
	for row in ROWS:
		var dy: float = row[3]
		var houses := []
		for c in objects.get_children():
			if not (c is Sprite2D) or not c.has_meta("town_v2"):
				continue
			var p := (c as Node2D).position
			if p.y >= float(row[1]) and p.y <= float(row[2]):
				houses.append(c)
		var n_h := 0
		var n_o := 0
		var n_s := 0
		var n_sh := 0
		var n_l := 0
		for h: Sprite2D in houses:
			var base := h.position
			var r := h.get_rect()
			var w := absf(r.size.x * h.scale.x)
			var img_h := absf(r.size.y * h.scale.y)
			var lantern := String(h.name).begins_with("TownLantern")
			# Подножие: коллизия под домом (её глубина) или доля картинки
			var depth := img_h * 0.36
			for i in shapes.size():
				var rs := shapes[i] as RectangleShape2D
				if rs == null or moved_shapes.has(i):
					continue
				var o: Vector2 = (xf[i] as Transform2D).origin
				if rs.size.x > w + 40.0 or rs.size.x < 8.0:
					continue
				if Rect2(o - rs.size * 0.5, rs.size).grow(4.0).has_point(base + Vector2(0, -6)):
					depth = maxf(depth, rs.size.y)
			var foot := Rect2(base.x - w * 0.5 - 6.0, base.y - depth - 10.0, w + 12.0, depth + 34.0)
			if lantern:
				foot = Rect2(base.x - 24.0, base.y - 30.0, 48.0, 50.0)
			h.position.y += dy
			moved_nodes[h] = true
			n_h += 1
			if not lantern:
				new_feet.append(Rect2(foot.position + Vector2(0, dy), foot.size))
			# Вещи в полосе подножия
			for c in objects.get_children():
				if moved_nodes.has(c) or not (c is Node2D) or _stays(c) or c.has_meta("town_v2"):
					continue
				if foot.has_point((c as Node2D).position):
					(c as Node2D).position.y += dy
					moved_nodes[c] = true
					n_o += 1
			# Свет фонаря
			if lantern:
				for l in night.get_children():
					if l is Node2D and not moved_nodes.has(l) and (l as Node2D).global_position.distance_to(base) < 90.0:
						(l as Node2D).position.y += dy
						moved_nodes[l] = true
						n_l += 1
			# Коллизия подножия
			for i in shapes.size():
				var rs := shapes[i] as RectangleShape2D
				if rs == null or moved_shapes.has(i):
					continue
				if rs.size.x > w + 40.0:
					continue
				var o: Vector2 = (xf[i] as Transform2D).origin
				if foot.grow(4.0).has_point(o):
					var t := xf[i] as Transform2D
					t.origin.y += dy
					xf[i] = t
					moved_shapes[i] = true
					n_s += 1
			# Тени
			for i in range(0, sd.size(), 5):
				if moved_shadows.has(i):
					continue
				if foot.has_point(Vector2(sd[i], sd[i + 1])):
					sd[i + 1] += dy
					moved_shadows[i] = true
					n_sh += 1
		report.append("%s: сдвиг %+.0f — домов и фонарей %d, вещей %d, коллизий %d, теней %d, огней %d"
			% [row[0], dy, n_h, n_o, n_s, n_sh, n_l])

	# Кто окажется внутри сдвинутых домов (враги, камни, павшие)
	var hits := 0
	for c in objects.get_children():
		if not (c is Node2D) or moved_nodes.has(c):
			continue
		if not (c.has_meta("order_enemy") or c.has_meta("town_fallen") or (c.get_script() and String(c.get_script().resource_path).ends_with("bonfire.gd"))):
			continue
		var p := (c as Node2D).position
		for f in new_feet:
			if f.grow(-8.0).has_point(p):
				report.append("  ! %s %s теперь под домом" % [c.name, p.round()])
				hits += 1
				break
	report.append("под сдвинутыми домами: %d" % hits)

	if not write:
		lvl.free()
		return
	col.set("shapes", shapes)
	col.set("shape_transforms", xf)
	shadows.set("data", sd)
	var ps := PackedScene.new()
	var err := ps.pack(lvl)
	if err == OK:
		err = ResourceSaver.save(ps, SCENE)
	report.append("сцена сохранена (%s)" % error_string(err))
	lvl.free()


## Утоптанная земля улиц шире — в маске троп до дворов. Кисть как в
## holmvik_town.gd _paint_streets, только поверх (ничего не стирает)
func _masks() -> void:
	var src := PATHS_PRE if ResourceLoader.exists(PATHS_PRE) else TEX + "terrain/paths.res"
	var img := (load(src) as Texture2D).get_image()
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	var k := img.get_width() / WORLD.size.x
	var painted := 0
	for d in DIRT:
		var y: float = d[1]
		var half: float = float(d[2]) * 0.5
		var a := Vector2(float(d[3]), y)
		var b := Vector2(float(d[4]), y)
		var tx0 := int((a.x - half - WORLD.position.x) * k)
		var tx1 := int((b.x + half - WORLD.position.x) * k)
		var ty0 := int((y - half - 16.0 - WORLD.position.y) * k)
		var ty1 := int((y + half + 16.0 - WORLD.position.y) * k)
		for ty in range(maxi(ty0, 0), mini(ty1, img.get_height() - 1) + 1):
			for tx in range(maxi(tx0, 0), mini(tx1, img.get_width() - 1) + 1):
				var p := WORLD.position + Vector2(tx + 0.5, ty + 0.5) / k
				var t := clampf((p.x - a.x) / maxf(b.x - a.x, 1.0), 0.0, 1.0)
				var dist := p.distance_to(a.lerp(b, t))
				var edge := half * (0.85 + 0.3 * _hash(tx, ty))
				var v := 1.0 - smoothstep(edge - 14.0, edge, dist)
				if v <= 0.0:
					continue
				var c := img.get_pixel(tx, ty)
				if v > c.r:
					c.r = v
					img.set_pixel(tx, ty, c)
					painted += 1
	var err := ResourceSaver.save(ImageTexture.create_from_image(img), PATHS_PRE, ResourceSaver.FLAG_COMPRESS)
	report.append("masks: земля улиц шире, текселей %d → %s (%s)" % [painted, PATHS_PRE.get_file(), error_string(err)])


func _hash(x: int, y: int) -> float:
	return fposmod(sin(float(x) * 12.9898 + float(y) * 78.233) * 43758.5453, 1.0)
