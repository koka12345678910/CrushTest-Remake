extends "res://tools/graveyard_houses.gd"
## house_interiors.gd — дома Хольмвика и восточного квартала, в которые можно
## войти и обыскать. Устроены так же, как дома кладбища (Levels/house_interior.gd):
## вошёл в дверь — фасад растворяется, видна комната, улица уходит в темноту.
## Комнаты собираются из тех же листов interior_* (tools/graveyard_houses.gd).
##
##   godot --headless --path . -s res://tools/house_interiors.gd -- bake
##   godot --headless --path . --import
##   godot --headless --path . -s res://tools/house_interiors.gd -- apply
##   затем solid_footprints apply → bake_navmesh (у домов с метой enterable
##   стены свои, solid_footprints их пропускает)
## Можно повторять: прежние узлы House_* / HouseLoot_* / тело HouseInteriors
## убираются.
##
## Знак «сюда можно»: дверь распахнута, из неё падает тёплый свет. У остальных
## домов дверь тёмная и приоткрыта только на картинке.
##
## Раскладка — в px мира от левого нижнего угла сруба: x вправо, y вверх
## отрицательный. Дом с flip_h зеркалится сам.

const SCENE := "res://reference_map_level/reference_map.tscn"
const HOUSES_JSON := TEX + "house_rooms.json"
const BODY := "HouseInteriors"
const LOOT_SCENE := "res://Levels/loot/loot_item.tscn"
const SHADE := "res://Shaders/indoor_shade.gdshader"
const DEPTH := 165.0
const DOOR_W := 46.0
## Над полом города, но под кровью и тенями героев (immersion.gd, GROUND_Z)
const Z := -17
const MOON := Color(0.62, 0.72, 0.95)
const FIRE := Color(1.0, 0.62, 0.3)

## Фасады листа town_houses6_hd, тексели куска: сруб по x, низ, проём двери
## [x0, y0, x1, y1], арка ли он
const FRONTS := {
	"stone": {"region": "stone_house", "x": [42, 508], "base": 405, "hole": [243, 283, 316, 404], "arch": true},
	"cottage": {"region": "cottage", "x": [22, 428], "base": 438, "hole": [225, 278, 310, 436], "arch": false},
	"gallery": {"region": "gallery_house", "x": [32, 515], "base": 396, "hole": [214, 276, 271, 392], "arch": false},
	"craft": {"region": "craft_house", "x": [18, 578], "base": 382, "hole": [76, 249, 128, 382], "arch": false},
	"longhouse": {"region": "longhouse", "x": [32, 782], "base": 392, "hole": [352, 258, 428, 391], "arch": false},
}

## Раскладки: faces — задние стены комнат [кусок, ширина], parts — перегородки,
## items — [мебель, x, y низа, доля высоты под коллизию], fires — тёплый свет
## [x, y, сила, радиус], moon — холодный, bodies — павшие [номер, x, y]
const PLANS := {
	"stone_a": {"faces": [[["window", 80.0], ["hearth", 0.0]]],
		"items": [["rug", 118, -32, 0.0], ["bed", 36, -52, 0.7], ["barrel", 34, -14, 0.5],
			["chair", 206, -62, 0.4], ["chest", 206, -14, 0.6]],
		"fires": []},
	"stone_b": {"faces": [[["hearth", 126.0], ["window", 0.0]]],
		"items": [["shelf", 182, -86, 0.4], ["bench", 190, -14, 0.5], ["barrels", 36, -14, 0.55], ["chair", 26, -62, 0.4]],
		"fires": []},
	"cottage_a": {"faces": [[["window", 0.0]]],
		"items": [["rug", 118, -36, 0.0], ["bed", 36, -50, 0.7], ["barrel", 180, -14, 0.5], ["chest", 172, -72, 0.55]],
		"fires": [[104, -84, 1.9, 115]]},
	"cottage_b": {"faces": [[["hearth", 0.0]]],
		"items": [["firewood", 168, -78, 0.6], ["table_s", 34, -14, 0.5], ["barrels", 176, -14, 0.55], ["chair", 28, -62, 0.4]],
		"fires": []},
	"gallery_a": {"faces": [[["plain", 110.0], ["window", 0.0]]],
		"items": [["rug", 110, -34, 0.0], ["loom", 40, -70, 0.45], ["bed", 206, -50, 0.7], ["barrel", 34, -14, 0.5], ["chest", 160, -78, 0.5]],
		"fires": [[100, -84, 1.9, 120]]},
	"gallery_b": {"faces": [[["hearth", 130.0], ["plain", 0.0]]],
		"items": [["shelf", 188, -86, 0.4], ["table", 186, -14, 0.5], ["firewood", 34, -14, 0.6]],
		"fires": []},
	"craft_a": {"faces": [[["hearth", 0.0]], [["plain", 0.0]]], "parts": [172.0], "gap": [-90.0, -40.0],
		"items": [["chair", 118, -74, 0.4], ["barrel", 148, -14, 0.5], ["rack", 226, -82, 0.35], ["firewood", 246, -14, 0.6]],
		"moon": [[226, -48, 0.4, 46]]},
	"craft_b": {"faces": [[["window", 80.0], ["plain", 0.0]], [["plain", 0.0]]], "parts": [172.0], "gap": [-90.0, -40.0],
		"items": [["bench", 130, -80, 0.5], ["table_s", 146, -14, 0.5], ["planks", 232, -82, 0.5], ["barrels", 244, -14, 0.55]],
		"fires": [[70, -84, 1.9, 120]], "moon": [[226, -48, 0.4, 46]]},
	"long_a": {"faces": [[["window", 0.0]], [["hearth", 0.0]], [["plain", 0.0]]], "parts": [112.0, 254.0], "gap": [-90.0, -40.0],
		"items": [["bed", 36, -52, 0.7], ["chest", 90, -14, 0.6], ["rug", 184, -34, 0.0],
			["shelf", 318, -86, 0.4], ["table", 316, -14, 0.5]],
		"moon": [[318, -56, 0.36, 46]]},
	# левая половина завалена баррикадой: начинается с x = 119 сруба
	"long_cut": {"faces": [[["hearth", 0.0]], [["plain", 0.0]]], "parts": [140.0], "gap": [-90.0, -40.0],
		"items": [["barrel", 120, -14, 0.5], ["cot", 200, -78, 0.5], ["barrels", 222, -14, 0.55]],
		"moon": [[196, -52, 0.36, 46]]},
}

const FOOT := "res://enemy/humans/footsoldier/footsoldier.tscn"
const DOG := "res://enemy/beasts/dog/dog.tscn"
const SPEAR := "res://enemy/humans/spearman/spearman.tscn"
const ASSASSIN := "res://enemy/humans/assassin/assassin.tscn"

## Дома по пути героя. loot: {at, kind: gold|ability|random, gold, guards:
## [[сцена, dx, dy]]}. Награда растёт с риском: у первых дверей мелочь и
## никого, дальше — способность, но в комнате ждут
const LIST := [
	# за внешними воротами: первый дом никого не прячет — учит, что сюда входят
	{"node": "Town90", "front": "gallery", "plan": "gallery_a", "body": [2, 62, -40],
		"loot": [{"at": [78, -36], "kind": "gold", "gold": [30, 50]}]},
	{"node": "Town87", "front": "stone", "plan": "stone_a", "body": [5, 176, -38],
		"loot": [{"at": [186, -42], "kind": "random", "gold": [40, 70]}]},
	{"node": "Town85", "front": "cottage", "plan": "cottage_a", "body": [8, 40, -22],
		"loot": [{"at": [56, -30], "kind": "ability", "guards": [[DOG, 88, -16]]}]},
	# в стороне от дороги, на юго-западной улице: награда любопытным
	{"node": "Town81", "front": "craft", "plan": "craft_a", "body": [],
		"loot": [{"at": [222, -42], "kind": "ability"}, {"at": [110, -44], "kind": "gold", "gold": [35, 60]}]},
	{"node": "Town62", "front": "gallery", "plan": "gallery_b", "body": [11, 206, -56],
		"loot": [{"at": [204, -60], "kind": "random", "gold": [60, 90], "guards": [[FOOT, -56, 4]]}]},
	{"node": "Town56", "front": "craft", "plan": "craft_b", "body": [4, 226, -40],
		"loot": [{"at": [222, -46], "kind": "ability", "guards": [[ASSASSIN, -120, 2]]}]},
	{"node": "Town57", "front": "longhouse", "plan": "long_cut", "cut": 119.0, "body": [14, 196, -44],
		"loot": [{"at": [204, -48], "kind": "ability", "guards": [[FOOT, -96, 2]]}]},
	{"node": "Town58", "front": "cottage", "plan": "cottage_b", "body": [17, 60, -38],
		"loot": [{"at": [66, -44], "kind": "random", "gold": [50, 80]}]},
	# дальний конец той же улицы, за площадью: без засады, запас перед храмом
	{"node": "Town59", "front": "gallery", "plan": "gallery_a", "body": [40, 190, -38],
		"loot": [{"at": [180, -44], "kind": "ability"}]},
	# восточный квартал
	{"node": "ED_House13", "front": "stone", "plan": "stone_b", "body": [21, 176, -46],
		"loot": [{"at": [186, -52], "kind": "random", "gold": [60, 100]}]},
	{"node": "ED_House7", "front": "longhouse", "plan": "long_a", "body": [42, 300, -54],
		"loot": [{"at": [316, -60], "kind": "ability", "guards": [[SPEAR, -8, 14], [DOG, -108, 12]]},
			{"at": [76, -42], "kind": "gold", "gold": [70, 110]}]},
	{"node": "ED_House18", "front": "cottage", "plan": "cottage_a", "body": [26, 52, -26],
		"loot": [{"at": [62, -32], "kind": "random", "gold": [60, 90]}]},
]

## Придорожное святилище стояло в западных воротах, скрытое их картинкой: герой
## протискивался в 20 px, враги пройти не могли. Теперь — у дороги перед стеной
const SHRINE := "RTrail_tr_shrine_-1923_1691"
const SHRINE_AT := Vector2(-1972, 1938)

## Тюк сена стоял прямо перед дверью ED_House18 — к стене. Кроме
## своего Body у него есть фигура в общем Collision и пятно в ContactShadows
const BALE := "ED_Prop10"
const BALE_FROM := Vector2(3203.84, 2793.87)
const BALE_AT := Vector2(3290, 2776)

var lvl: Node
var fallen: Image
var fallen_meta: Array
var _radial: GradientTexture2D
var _images := {}


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if "bake" in args:
		_bake()
	elif "apply" in args or "dry" in args:
		_apply("apply" in args)
	else:
		report.append("шаги: bake, apply (dry — без записи)")
	for r in report:
		print("[house_interiors] ", r)
	quit()


# ───────────────────────── геометрия ─────────────────────────

func _region(front: Dictionary) -> Array:
	var j: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(TEX + "town_houses6_hd.json"))
	return j[front.region]


## Где дом стоит: сруб (outer), проём двери и всё, что в нём, — в px мира
func _plan(e: Dictionary) -> Dictionary:
	var s := lvl.get_node("Objects/" + str(e.node)) as Sprite2D
	var f: Dictionary = FRONTS[e.front]
	var plan: Dictionary = PLANS[e.plan]
	var reg := _region(f)
	if Vector2(reg[0], reg[1]) != s.region_rect.position:
		report.append("ОТКАЗ %s: другой фасад %s" % [e.node, s.region_rect])
		return {}
	var rect: Rect2 = s.transform * s.get_rect()
	var k := rect.size.x / float(reg[2])
	var w := float(f.x[1] - f.x[0]) * k
	var x0: float = rect.position.x + (reg[2] - f.x[1] if s.flip_h else f.x[0]) * k
	var base: float = rect.position.y + f.base * k
	# cut — сколько слева (от незеркального вида) отдано под завал
	var cut: float = e.get("cut", 0.0)
	var full := Rect2(x0, base - DEPTH, w, DEPTH)
	var ow := w - cut
	var ox := x0 if s.flip_h else x0 + cut
	var mx := func(x: float) -> float: return ox + (ow - x if s.flip_h else x)
	var c: float = ((f.hole[0] + f.hole[2]) * 0.5 - f.x[0]) * k - cut
	var door_x: float = mx.call(c)
	var parts: Array = []
	for p: float in plan.get("parts", []):
		parts.append(mx.call(p) - (WT if s.flip_h else 0.0))
	parts.sort()
	var faces: Array = (plan.faces as Array).duplicate(true)
	if s.flip_h:
		faces.reverse()
		for r: Array in faces:
			r.reverse()
	var items: Array = []
	for it: Array in plan.items:
		items.append([it[0], mx.call(float(it[1])), base + it[2], it[3], s.flip_h])
	var pts := func(list: Array) -> Array:
		return list.map(func(l): return [mx.call(float(l[0])), base + l[1], l[2], l[3]])
	var gap: Array = plan.get("gap", [0.0, 0.0])
	return {
		"node": "House_" + str(e.node), "exterior": e.node,
		"outer": Rect2(ox, base - DEPTH, ow, DEPTH), "full": full,
		"door": [door_x - DOOR_W * 0.5, door_x + DOOR_W * 0.5],
		"parts": parts, "gap_y": [base + gap[0], base + gap[1]],
		"faces": faces, "items": items,
		"lights": pts.call(plan.get("moon", [])), "fires": pts.call(plan.get("fires", [])),
		"candles": pts.call(plan.get("fires", [])),
		"fill": 0.3, "body": [], "seed": hash(e.node),
		"fallen": [e.body[0], mx.call(float(e.body[1])), base + e.body[2]] if e.body.size() else [],
		"mx": mx, "base": base, "door_x": door_x,
	}


# ───────────────────────── bake ─────────────────────────

func _bake() -> void:
	if not _load():
		return
	out_prefix = "house_rooms_"
	fallen = (load(TEX + "town_fallen.png") as Texture2D).get_image()
	if fallen.is_compressed():
		fallen.decompress()
	fallen.convert(Image.FORMAT_RGBA8)
	fallen_meta = JSON.parse_string(FileAccess.get_file_as_string(TEX + "town_fallen.json"))
	lvl = (load(SCENE) as PackedScene).instantiate()
	var out := {}
	for e: Dictionary in LIST:
		var h := _plan(e)
		if h.is_empty():
			continue
		var key := str(e.node).to_lower()
		var r := _house(key, h)
		r["fires"] = h.fires
		r["candles"] = h.candles.map(func(c): return [c[0], c[1]])
		r["hearths"] = _hearths(h)
		for p in r.hearths:
			r.fires.append([p[0], p[1] + 14.0, 2.4, 135.0])
		r["outer"] = _r(h.outer)
		r["full"] = _r(h.full)
		r["door_x"] = h.door_x
		r["base"] = h.base
		out[e.node] = r
	lvl.free()
	var f := FileAccess.open(HOUSES_JSON, FileAccess.WRITE)
	f.store_string(JSON.stringify(out, "\t"))
	f.close()
	for k in FRONTS:
		_door_image(k)
	report.append("домов %d; дальше --import и -- apply" % out.size())


## Где в комнатах очаги: середина куска hearth, у самых углей
func _hearths(h: Dictionary) -> Array:
	var out: Array = []
	var outer: Rect2 = h.outer
	for ri in (h.faces as Array).size():
		var x: float = outer.position.x + WT if ri == 0 else float(h.parts[ri - 1]) + WT
		var x1: float = outer.end.x - WT if ri == h.faces.size() - 1 else float(h.parts[ri])
		var fixed := 0.0
		var free := 0
		for q: Array in h.faces[ri]:
			fixed += float(q[1])
			free += 1 if float(q[1]) <= 0.0 else 0
		for q: Array in h.faces[ri]:
			var w: float = float(q[1]) if float(q[1]) > 0.0 else (x1 - x - fixed) / maxi(free, 1)
			if q[0] == "hearth":
				out.append([x + w * 0.5, outer.position.y + WT + FACE - 7.0])
			x += w
	return out


## Павший на полу: пятно крови и тело со свечением находки рядом
func _extras(img: Image, h: Dictionary, org: Vector2) -> void:
	# свечи: огарок на полу там, где в плане стоит огонь
	for c: Array in h.candles:
		var cx := roundi((c[0] - org.x) * TS)
		var cy := roundi((c[1] - org.y) * TS)
		for y in range(-13, 5):
			for x in range(-9, 10):
				var col := Color(0, 0, 0, 0)
				if absi(x) <= 3 and y <= 0:
					var e := 1.0 - absf(x) / 5.0
					col = Color(0.62, 0.55, 0.42) * (0.55 + 0.45 * e)
				elif Vector2(x / 8.0, y / 3.5).length() < 1.0:
					col = Color(0.36, 0.31, 0.24)
				if col != Color(0, 0, 0, 0):
					col.a = 1.0
					img.set_pixel(cx + x, cy + y, col)
	var b: Array = h.get("fallen", [])
	if b.is_empty():
		return
	var r: Array = fallen_meta[b[0]].rect
	var p := fallen.get_region(Rect2i(r[0], r[1], r[2], r[3]))
	p.resize(roundi(p.get_width() * TS * 0.8), roundi(p.get_height() * TS * 0.8), Image.INTERPOLATE_NEAREST)
	var c := Vector2((b[1] - org.x) * TS, (b[2] - org.y) * TS)
	# лужа: неровный овал, к краю тает
	var rx := p.get_width() * 0.46
	var ry := p.get_height() * 0.34
	var noise := FastNoiseLite.new()
	noise.seed = h.seed
	noise.frequency = 0.03
	for y in range(int(c.y - ry * 1.5), int(c.y + ry * 1.5)):
		for x in range(int(c.x - rx * 1.5), int(c.x + rx * 1.5)):
			if x < 0 or y < 0 or x >= img.get_width() or y >= img.get_height():
				continue
			var d := Vector2((x - c.x) / rx, (y - c.y - ry * 0.3) / ry).length() + noise.get_noise_2d(x, y) * 0.45
			var a := (1.0 - smoothstep(0.75, 1.05, d)) * 0.72
			if a > 0.0:
				img.set_pixel(x, y, img.get_pixel(x, y).lerp(Color(0.13, 0.018, 0.015), a))
	for y in p.get_height():
		for x in p.get_width():
			var q := p.get_pixel(x, y)
			p.set_pixel(x, y, Color(q.r * 0.72, q.g * 0.72, q.b * 0.72, q.a))
	img.blend_rect(p, Rect2i(Vector2i.ZERO, p.get_size()), Vector2i(c) - p.get_size() / 2)


## Распахнутая дверь: тёмный проём, внизу — отсвет огня из глубины комнаты
func _door_image(key: String) -> void:
	var f: Dictionary = FRONTS[key]
	var w := int(f.hole[2] - f.hole[0])
	var h := int(f.hole[3] - f.hole[1])
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var rad := w * 0.5
	for y in h:
		for x in w:
			var a := 1.0
			if f.arch and y < rad:
				a = 1.0 - smoothstep(rad - 2.0, rad, Vector2(x + 0.5 - rad, y + 0.5 - rad).length())
			a *= smoothstep(0.0, 2.5, minf(x + 0.5, w - x - 0.5)) * smoothstep(0.0, 2.5, y + 0.5)
			var u := (x + 0.5) / w - 0.5
			var v := (y + 0.5) / h
			var g := exp(-pow(u * 2.3, 2.0)) * smoothstep(0.12, 0.95, v)
			# пол внутри: у порога светлее, доски сходятся в глубину
			if v > 0.78:
				g *= 0.82 + 0.18 * absf(sin((u / (0.35 + (v - 0.78) * 2.4)) * 14.0))
			var c := Color(0.035, 0.027, 0.025).lerp(Color(0.95, 0.5, 0.2), g * 0.62)
			img.set_pixel(x, y, Color(c.r, c.g, c.b, a))
	var png := TEX + "house_door_%s.png" % key
	img.save_png(ProjectSettings.globalize_path(png))
	AU.write_import(png, true)


# ───────────────────────── apply ─────────────────────────

func _own(n: Node, parent: Node) -> void:
	parent.add_child(n)
	n.owner = lvl


func _drop(n: Node) -> void:
	if n:
		n.get_parent().remove_child(n)
		n.free()


func _apply(save: bool) -> void:
	lvl = (load(SCENE) as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_MAIN)
	var objects := lvl.get_node("Objects")
	for c in lvl.get_children():
		if str(c.name).begins_with("House_"):
			_drop(c)
	_drop(lvl.get_node_or_null(BODY))
	for c in objects.get_children():
		if str(c.name).begins_with("HouseLoot_"):
			_drop(c)
		elif c.has_meta("enterable"):
			c.remove_meta("enterable")
			_drop(c.get_node_or_null("OpenDoor"))
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(HOUSES_JSON))
	var solid: Array[Rect2] = []
	for e: Dictionary in LIST:
		if data.has(e.node):
			_build(e, data[e.node], objects, solid)
	var body := StaticBody2D.new()
	body.name = BODY
	body.set_script(load("res://Levels/static_shapes.gd"))
	var shapes: Array[Shape2D] = []
	var trs: Array[Transform2D] = []
	for r in solid:
		var sh := RectangleShape2D.new()
		sh.size = r.size
		shapes.append(sh)
		trs.append(Transform2D(0.0, r.get_center()))
	body.set("shapes", shapes)
	body.set("shape_transforms", trs)
	_own(body, lvl)
	var shrine := objects.get_node_or_null(SHRINE) as Node2D
	if shrine:
		shrine.position = SHRINE_AT
	_move_bale(objects)
	report.append("твёрдых фигур %d, святилище %s" % [shapes.size(), "переставлено" if shrine else "НЕ НАЙДЕНО"])
	if save:
		var ps := PackedScene.new()
		var err := ps.pack(lvl)
		if err == OK:
			err = ResourceSaver.save(ps, SCENE)
		report.append("сохранено: %s; дальше solid_footprints и bake_navmesh" % error_string(err))
	lvl.free()


func _move_bale(objects: Node) -> void:
	var bale := objects.get_node_or_null(BALE) as Node2D
	if bale == null:
		report.append("тюк у двери ED_House18 НЕ НАЙДЕН")
		return
	bale.position = BALE_AT
	var d := BALE_AT - BALE_FROM
	var walls := lvl.get_node("Collision")
	var at: Array = walls.get("shape_transforms").duplicate()
	var sh: Array = walls.get("shapes")
	for i in at.size():
		var r := sh[i] as RectangleShape2D
		if r and r.size.x < 60.0 and (at[i] as Transform2D).origin.distance_to(BALE_FROM) < 12.0:
			at[i] = (at[i] as Transform2D).translated(d)
	walls.set("shape_transforms", at)
	var spots := lvl.get_node("ContactShadows")
	var data: PackedFloat32Array = spots.get("data")
	for i in range(0, data.size() - 4, 5):
		if Vector2(data[i], data[i + 1]).distance_to(BALE_FROM) < 6.0:
			data[i] += d.x
			data[i + 1] += d.y
	spots.set("data", data)


func _build(e: Dictionary, h: Dictionary, objects: Node, solid: Array[Rect2]) -> void:
	var s := objects.get_node(str(e.node)) as Sprite2D
	var plan := _plan(e)
	var outer: Rect2 = plan.outer
	var full: Rect2 = plan.full
	s.set_meta("enterable", true)

	# старая коллизия под домом: узкая полоса у основания закрывала бы дверь
	var gone := _clear_shapes(full)

	# кусты слоя Decor, которых за домом не было видно
	var decor := objects.get_node_or_null("Decor") as TileMapLayer
	if decor:
		for cell in decor.get_used_cells():
			if full.has_point(decor.transform * decor.map_to_local(cell)):
				decor.erase_cell(cell)
				gone += 1

	# проём двери поверх картинки
	var f: Dictionary = FRONTS[e.front]
	var door := Sprite2D.new()
	door.name = "OpenDoor"
	door.texture = load(TEX + "house_door_%s.png" % e.front)
	door.centered = false
	door.flip_h = s.flip_h
	door.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var size := s.region_rect.size
	var left: float = size.x - f.hole[2] if s.flip_h else f.hole[0]
	door.position = s.offset - (size * 0.5 if s.centered else Vector2.ZERO) + Vector2(left, f.hole[1])
	_own(door, s)

	var root := Node2D.new()
	root.name = h.node
	root.z_index = Z
	root.set_script(load("res://Levels/house_interior.gd"))
	_own(root, lvl)
	root.set("exterior_path", root.get_path_to(s))
	var rooms: Array[Rect2] = []
	for a in h.rooms:
		rooms.append(_rect(a))
	root.set("rooms", rooms)

	# свет из двери на земле — знак, что дом открыт
	var glow := Sprite2D.new()
	glow.name = "DoorGlow"
	glow.texture = _radial_tex()
	glow.position = Vector2(plan.door_x, plan.base + 12.0)
	glow.scale = Vector2(92.0, 46.0) / 256.0
	glow.modulate = Color(1.0, 0.56, 0.24, 0.35)
	glow.light_mask = 0
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	glow.material = add
	_own(glow, root)
	var lamp := PointLight2D.new()
	lamp.name = "DoorLight"
	lamp.texture = _radial_tex()
	lamp.texture_scale = 170.0 / 256.0
	lamp.position = Vector2(plan.door_x, plan.base - 6.0)
	lamp.color = FIRE
	lamp.energy = 1.5
	lamp.range_item_cull_mask = 1 | 64
	_own(lamp, root)
	root.set("ambient", 0.5)

	var f0 := Node2D.new()
	f0.name = "Floor0"
	_own(f0, root)
	var vis := Node2D.new()
	vis.name = "Visuals"
	_own(vis, f0)
	var spr := Sprite2D.new()
	spr.name = "Rooms"
	spr.texture = load(h.rooms_tex)
	spr.centered = false
	spr.position = Vector2(h.origin[0], h.origin[1])
	spr.scale = Vector2.ONE / float(h.ts)
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	# свой бит света: луна и факелы улицы (бит 1) под крышу не попадают
	spr.light_mask = 2
	_own(spr, vis)
	_embers(h, vis)
	_lights(h, rooms, f0)

	var shade := Polygon2D.new()
	shade.name = "Shade"
	shade.z_index = 110
	shade.z_as_relative = false
	shade.visible = false
	var mat := ShaderMaterial.new()
	mat.shader = load(SHADE)
	shade.material = mat
	var big := outer.grow(2600.0)
	shade.polygon = PackedVector2Array([big.position, Vector2(big.end.x, big.position.y), big.end, Vector2(big.position.x, big.end.y)])
	_own(shade, root)

	# стены и мебель
	for a in h.walls + h.solids:
		solid.append(_rect(a))
	if full.size.x > outer.size.x + 1.0:
		var rest := Rect2(full.position, Vector2(full.size.x - outer.size.x, full.size.y))
		if outer.position.x <= full.position.x + 1.0:
			rest.position.x = outer.end.x
		solid.append(rest)

	# предметы за домом, которые видно сквозь растаявший фасад
	var covers: Array[NodePath] = []
	var names: Array = []
	for c in objects.get_children():
		if not (c is Sprite2D) or c == s or (c as Sprite2D).texture == null:
			continue
		var cr: Rect2 = (c as Sprite2D).transform * (c as Sprite2D).get_rect()
		var ov := cr.intersection(outer.grow(-4.0))
		if ov.size.x < 6.0 or ov.size.y < 6.0:
			continue
		if not _opaque(c as Sprite2D, ov):
			continue
		var what := "%s(%d..%d)" % [c.name, cr.position.y - plan.base, cr.end.y - plan.base]
		# баррикада — часть дороги, остаётся; остальное гаснет вместе с фасадом
		if str(c.name).begins_with("RBar_"):
			names.append("ОСТАЁТСЯ " + what)
		else:
			covers.append(root.get_path_to(c))
			names.append(what)
	root.set("covers", covers)

	# находки
	var contents: Array[NodePath] = []
	var i := 0
	for l: Dictionary in e.loot:
		var n: Node2D = (load(LOOT_SCENE) as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
		n.name = "HouseLoot_%s_%d" % [e.node, i]
		n.position = Vector2(plan.mx.call(float(l.at[0])), plan.base + l.at[1])
		n.set("reward", {"gold": 1, "ability": 2, "random": 0}[l.kind])
		n.set("snap_to_ground", false)
		if l.has("gold"):
			n.set("gold_min", l.gold[0])
			n.set("gold_max", l.gold[1])
		if l.has("guards"):
			var sc: Array[PackedScene] = []
			var pts := PackedVector2Array()
			for g: Array in l.guards:
				sc.append(load(g[0]))
				pts.append(Vector2(-g[1] if s.flip_h else g[1], g[2]))
			n.set("guards", sc)
			n.set("guard_points", pts)
			n.set("guard_leash", 46.0)
		_own(n, objects)
		contents.append(root.get_path_to(n))
		i += 1
	root.set("contents", contents)
	report.append("%s %s: %s дверь x %.0f, старых фигур убрано %d, рядом: %s" % [e.node, e.plan, Rect2i(outer), plan.door_x, gone, ", ".join(names)])


## Есть ли в прямоугольнике мира хоть сколько-то непрозрачного от картинки
func _opaque(s: Sprite2D, r: Rect2) -> bool:
	var t := s.texture
	var at := Vector2.ZERO
	if s.region_enabled:
		at = s.region_rect.position
	if t is AtlasTexture:
		at += (t as AtlasTexture).region.position
		t = (t as AtlasTexture).atlas
	if not _images.has(t):
		var img := t.get_image()
		if img.is_compressed():
			img.decompress()
		_images[t] = img
	var im: Image = _images[t]
	var inv := s.transform.affine_inverse()
	var box := s.get_rect()
	var hit := 0
	var y := r.position.y
	while y < r.end.y:
		var x := r.position.x
		while x < r.end.x:
			var l := inv * Vector2(x, y) - box.position
			if s.flip_h:
				l.x = box.size.x - l.x
			var p := Vector2i(at + l)
			if Rect2i(Vector2i.ZERO, im.get_size()).has_point(p) and im.get_pixelv(p).a > 0.4:
				hit += 1
			x += 4.0
		y += 4.0
	return hit > 6


## Жар в очаге: рыжее пятно углей, свой цвет сверх света
func _embers(h: Dictionary, vis: Node) -> void:
	var spots: Array = h.hearths.map(func(p): return [p, [[46.0, 24.0, Color(1.0, 0.42, 0.12, 0.9)], [22.0, 12.0, Color(1.0, 0.75, 0.35, 0.9)]]])
	spots += h.candles.map(func(p): return [[p[0], p[1] - 8.0], [[34.0, 34.0, Color(1.0, 0.45, 0.14, 0.45)], [5.0, 10.0, Color(1.0, 0.85, 0.5, 1.0)]]])
	for spot in spots:
		var p: Array = spot[0]
		for q in spot[1]:
			var em := Sprite2D.new()
			em.name = "Ember%d" % vis.get_child_count()
			em.texture = _radial_tex()
			em.position = Vector2(p[0], p[1])
			em.scale = Vector2(q[0], q[1]) / 256.0
			em.modulate = q[2]
			em.light_mask = 0
			var add := CanvasItemMaterial.new()
			add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
			em.material = add
			_own(em, vis)


func _rect(a: Array) -> Rect2:
	return Rect2(a[0], a[1], a[2], a[3])


## Прямоугольники старой коллизии, чья середина под домом
func _clear_shapes(full: Rect2) -> int:
	var n := 0
	var zone := full.grow(6.0)
	for path in ["Collision", "RouteWalls", "TreeTrunks"]:
		var body := lvl.get_node_or_null(path)
		if body == null or not "shapes" in body:
			continue
		var shapes: Array[Shape2D] = body.get("shapes").duplicate()
		var trs: Array[Transform2D] = body.get("shape_transforms").duplicate()
		for i in range(shapes.size() - 1, -1, -1):
			var r := shapes[i] as RectangleShape2D
			if r == null:
				continue
			var q := Rect2(trs[i].origin - r.size * 0.5, r.size)
			if not zone.encloses(q):
				if q.intersects(full.grow(-6.0)):
					report.append("  ! фигура %s заходит под дом %s" % [q, full])
				continue
			shapes.remove_at(i)
			trs.remove_at(i)
			n += 1
		body.set("shapes", shapes)
		body.set("shape_transforms", trs)
	for c in lvl.get_node("Collision").get_children() + lvl.get_node("RouteWalls").get_children():
		if c is CollisionShape2D and full.has_point((c as Node2D).position):
			_drop(c)
			n += 1
	return n


func _lights(h: Dictionary, rooms: Array[Rect2], f0: Node) -> void:
	var lights := Node2D.new()
	lights.name = "Lights"
	_own(lights, f0)
	var list: Array = []
	for l in h.lights:
		list.append([l, MOON, false])
	for l in h.fires:
		list.append([l, FIRE, true])
	for q in list:
		var l: Array = q[0]
		var pl := PointLight2D.new()
		pl.name = "%s%d" % ["Fire" if q[2] else "Moon", lights.get_child_count()]
		pl.texture = _radial_tex()
		pl.texture_scale = float(l[3]) * 2.0 / 256.0
		pl.position = Vector2(l[0], l[1])
		pl.color = q[1]
		pl.energy = l[2]
		# комната и тело героя/врагов; комната и так обрезана стенами
		pl.range_item_cull_mask = 2
		_own(pl, lights)
		# та же лампа для тела героя и врагов: её яркость от времени суток не зависит
		var bl := PointLight2D.new()
		bl.name = "Body%d" % lights.get_child_count()
		bl.texture = pl.texture
		bl.texture_scale = pl.texture_scale * 1.2
		bl.position = pl.position
		bl.color = pl.color
		bl.energy = pl.energy * 0.35
		bl.range_item_cull_mask = 8
		_own(bl, lights)
		if q[2]:
			pl.set_meta("flicker", true)
			bl.set_meta("flicker", true)
	for wr in rooms:
		var bw := 64
		var bh := maxi(8, roundi(bw * wr.size.y / wr.size.x))
		var box := Image.create(bw, bh, false, Image.FORMAT_RGBA8)
		for y in bh:
			for x in bw:
				var v := smoothstep(0.0, 1.0, clampf(minf(minf(x, bw - 1 - x), minf(y, bh - 1 - y)) / 6.0, 0.0, 1.0))
				box.set_pixel(x, y, Color(v, v, v, v))
		var fl := PointLight2D.new()
		fl.name = "Fill%d" % lights.get_child_count()
		fl.texture = ImageTexture.create_from_image(box)
		fl.texture_scale = wr.size.x / bw
		fl.position = wr.get_center()
		fl.color = Color(0.62, 0.62, 0.7)
		fl.energy = h.fill
		fl.range_item_cull_mask = 8
		_own(fl, lights)


func _radial_tex() -> GradientTexture2D:
	if _radial == null:
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
		g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.45), Color(1, 1, 1, 0)])
		_radial = GradientTexture2D.new()
		_radial.gradient = g
		_radial.fill = GradientTexture2D.FILL_RADIAL
		_radial.fill_from = Vector2(0.5, 0.5)
		_radial.fill_to = Vector2(0.5, 0.0)
		_radial.width = 256
		_radial.height = 256
	return _radial
