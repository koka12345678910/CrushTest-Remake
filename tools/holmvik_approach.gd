extends SceneTree
## holmvik_approach.gd — начало игры: дорога от опушки к аванпосту Ордена
## перед Нижними воротами.
##
## Хальвард выходит из леса к югу от Хольмвика: короткая дорога через луг,
## следы бегства и боя вдоль пути. Перед городскими воротами — аванпост
## Ордена Тёмного Солнца, поставленный при захвате, чтобы держать ворота
## против подмоги: целый частокол с воротами-башней и угловыми башнями,
## штандарты, жаровни, алтарь, стойки с оружием. Гарнизон (три мечника
## у входа, стрелки по краям) ставит tools/place_order.gd, отряд Outpost.
## За городскими воротами — костёр «Нижние ворота».
##
## Картинки аванпоста (шатры, шатёр командира, щиты-павезы стрелков,
## повозка снабжения, открытые полевые ворота) — атлас outpost_hd
## (tools/outpost_hd.gd, промпты ART_PROMPTS_OUTPOST.md); места — OUTPOST_SLOTS.
##
## Что делает шаг apply (всё своё помечено метой approach, повторный запуск
## сначала удаляет прежнее):
##   • ворота: убирает завал BO_GateRubble, режет коллизию стены OuterS на две
##     части с проходом в воротах;
##   • дорога: в маске троп (paths.res) стирает старые тропы и каменные
##     дорожки к югу от стены (R и B — квадратные пятна), рисует новую;
##     исходная маска один раз копируется в paths_pre_approach.res, дальше всё
##     считается от копии;
##   • слой South (старые тёмные клетки тропок и болота) к югу от стены стёрт;
##     деревья и кусты на полосе дороги и их стволы в Collision — тоже;
##   • коридор: невидимые стены вдоль дороги (Blockout/Walls, Appr_*), там,
##     где вокруг открытый луг, по краю стоят рогатки и колья Ордена — граница
##     видна;
##   • вдоль дороги: тела беженцев и стражей Бальдра (с кровью — FallenBlood),
##     перевёрнутая телега, щиты, копья, втоптанное знамя Бальдра; у тел вороны
##     (мета crow_spot — их ставит immersion.gd);
##   • аванпост: частокол с коллизией, двор (маска троп — утоптан), предметы
##     Ордена, места под новые картинки;
##   • старт: PlayerSpawn и Markers/PlayerStart на опушку, нижняя
##     граница камеры — край карты.
##
## Потом: tools/bake_navmesh.gd (сцена и navmesh.res аргументами),
## tools/cull_hidden_ground.gd, tools/place_order.gd (SPAWN там тот же).
##   godot --headless --path . -s res://tools/holmvik_approach.gd [-- apply]

const SCENE := "res://reference_map_level/reference_map.tscn"
const TEX := "res://reference_map_level/textures/"
const PATHS := TEX + "terrain/paths.res"
const PATHS_ORIG := TEX + "terrain/paths_pre_approach.res"
const WORLD := Rect2(-3520, -704, 9408, 5120)
const META := "approach"

## Дорога: от опушки к воротам аванпоста, через его двор к городским
## воротам (мировые px). Последняя точка — уже за воротами, на нижней улице
const ROAD: Array[Vector2] = [
	Vector2(1700, 3700), Vector2(1560, 3480), Vector2(1380, 3300),
	Vector2(1215, 3205), Vector2(1180, 3120), Vector2(1165, 2900),
	Vector2(1150, 2700), Vector2(1150, 2560), Vector2(1150, 2470),
]
## Полуширина коридора у каждой точки дороги (коридор кончается у частокола)
const CORRIDOR: Array[float] = [150.0, 210.0, 240.0, 260.0, 260.0, 260.0, 260.0, 260.0, 260.0]
## Полуширина самой дороги (маска троп)
const ROAD_HALF := 30.0
## Старт — на опушке, чуть выше начала дороги, лицом к городу
const SPAWN := Vector2(1695, 3665)

## Аванпост: частокол от X0 до X1, южная стена по OUT_S, с севера — городская
## стена. Ворота в GATE_X: полевые открытые gatehouse_open из outpost_hd (без
## атласа — прежние pal_gatehouse). Проход GATE_PASS — просвет между
## распахнутыми створками (створки стоят между столбами, сквозь них не ходят)
const OUT_X0 := 685.0
const OUT_X1 := 1675.0
const OUT_S := 3120.0
const OUT_N := 2640.0
const OUT_GATE_X := 1180.0
const OUT_GATE_PASS := 62.0
## Картинки атласа outpost_hd.json: ключ, основание, масштаб. Рядом с
## шатрами и повозкой — коллизия по подножию (FOOT)
const OUTPOST_SLOTS := [
	["tent_a", Vector2(905, 2850), 1.0], ["tent_b", Vector2(960, 2985), 1.0],
	["command_tent", Vector2(1500, 2770), 1.0],
	# Угловые башни (x 648..783 и 1577..1712) и южный частокол закрывают всё,
	# что стоит за ними: павезы и повозка — внутри двора, мимо башен.
	# Павезы — чуть ниже стрелков (840,2935)/(1520,2935, place_order): закрывают им ноги
	["pavise_row", Vector2(840, 2975), 1.0], ["pavise_row", Vector2(1520, 2975), 1.0],
	["supply_wagon", Vector2(1575, 2875), 1.0],
]
## Подножие картинки для коллизии: доля ширины, глубина (px мира) и отступ
## от точки основания вверх
const FOOT := {
	"tent_a": [0.76, 48.0, 6.0],
	"tent_b": [0.72, 44.0, 6.0],
	"command_tent": [0.8, 58.0, 8.0],
	"pavise_row": [0.88, 14.0, 4.0],
	"supply_wagon": [0.8, 34.0, 6.0],
}
## Остатки поля боя (партия 10, атлас battlefield_hd — tools/battlefield_hd.gd,
## промпты ART_PROMPTS_BATTLEFIELD.md). Орден брал город с этой стороны:
## у восточного пролома стены — брошенные лестницы и поле стрел, на лугу —
## разбитый требушет и могилы Ордена, вдоль дороги — кони, россыпи оружия,
## последний рубеж стражи Бальдра, у частокола — костёр, где сожгли горожан.
## [ключ, точка, масштаб, flip, поворот°, слой]
##   ground — плоское, слой BattleGround под кровью павших (FallenBlood):
##            точка — центр картинки;
##   obj    — стоит (Objects, сортировка по y), точка — основание, коллизия
##            по подножию BF_FOOT.
const BATTLEFIELD := [
	# Пятна земли: изрытая грязь с колеями (bf_burnt), грязь с обломками (bf_churned)
	# Изрытая земля — под группами предметов, не на дороге (дорога — подсказка пути)
	["bf_burnt", Vector2(1790, 3425), 1.0, false, 0.0, "ground"],
	["bf_burnt_2", Vector2(1830, 2840), 0.85, true, 6.0, "ground"],
	["bf_churned", Vector2(1225, 3412), 0.85, false, -4.0, "ground"],
	["bf_churned_2", Vector2(1470, 3600), 0.8, true, 8.0, "ground"],
	["crater_b", Vector2(1765, 3570), 0.9, false, 0.0, "ground"],
	["crater_a", Vector2(1935, 2985), 1.0, true, 0.0, "ground"],
	# Залпы со стены: поле стрел у пролома, перед частоколом, на лугу
	["bf_arrows", Vector2(1855, 2735), 1.0, false, 0.0, "ground"],
	["bf_arrows", Vector2(1060, 3190), 0.9, true, 0.0, "ground"],
	["bf_arrows", Vector2(1560, 3330), 0.85, false, -6.0, "ground"],
	# Лестницы: у восточного пролома и брошенные перед аванпостом
	["bf_ladders", Vector2(1800, 2690), 1.0, true, 0.0, "ground"],
	["bf_ladders_2", Vector2(1495, 3255), 0.85, false, -8.0, "ground"],
	# Кони и россыпи вдоль дороги
	["bf_horse_guard_2", Vector2(1655, 3505), 1.0, false, 0.0, "ground"],
	["bf_horse_order", Vector2(1610, 3420), 1.0, true, 0.0, "ground"],
	["bf_debris_baldr", Vector2(1425, 3475), 1.0, false, 0.0, "ground"],
	["bf_debris_baldr_2", Vector2(1285, 3445), 0.9, true, 0.0, "ground"],
	["bf_debris_order", Vector2(1720, 3445), 1.0, false, 0.0, "ground"],
	["bf_debris_order_2", Vector2(1790, 2915), 0.9, true, 0.0, "ground"],
	# Стоящее
	["bf_trebuchet", Vector2(1820, 3400), 1.0, false, 0.0, "obj"],
	["bf_last_stand", Vector2(1200, 3392), 1.4, false, 0.0, "obj"],
	["bf_pyre", Vector2(950, 3335), 1.0, false, 0.0, "obj"],
	# Пепел под костром (вариант bf_burnt_2 — выжженная трава и зола)
	["bf_burnt_2", Vector2(950, 3318), 0.72, false, 0.0, "ground"],
	["bf_graves_order", Vector2(1760, 3182), 1.0, false, 0.0, "obj"],
]
## Подножие стоящего: доля ширины, глубина и отступ вверх от основания (px мира)
const BF_FOOT := {
	"bf_trebuchet": [0.6, 40.0, 10.0],
	"bf_last_stand": [0.45, 16.0, 6.0],
	"bf_pyre": [0.72, 40.0, 8.0],
	"bf_graves_order": [0.84, 26.0, 8.0],
	# Вторые варианты (партия 10б)
	"bf_trebuchet_2": [0.6, 40.0, 10.0],
	"bf_last_stand_2": [0.45, 16.0, 6.0],
	"bf_graves_order_2": [0.84, 24.0, 8.0],
}
## Стражи Бальдра, павшие у последнего рубежа и у коня: точка, flip, вороны
const BF_GUARDS := [
	[Vector2(1165, 3418), false, true], [Vector2(1250, 3424), true, false],
	[Vector2(1210, 3446), false, false], [Vector2(1632, 3540), true, true],
]
## Поле боя вширь: вся полоса луга от опушки до городской стены, по обе
## стороны аванпоста (запад до мёртвого леса, восток до открытого луга за
## углом стены). Расстановка по сетке с шагом BF_STEP, сдвиг и выбор — по
## хешу (повторный запуск даёт то же), см. _bf_layout. Ручной BATTLEFIELD
## остаётся как есть, сетка обходит его. Дорога и проход в воротах
## аванпоста свободны: плоское не заходит на дорогу, стоящее — только за
## краем коридора, павшие и мелочь — не ближе BF_ROAD_GAP к оси дороги
const BF_FIELD := Rect2(-1250, 2650, 5050, 1000)
const BF_STEP := 140.0
const BF_ROAD_GAP := 70.0
## Стоящее в поле (за коридором): ключ, вес. bf_* — с коллизией BF_FOOT
const BF_STAND := [
	["bf_trebuchet", 0.35], ["bf_trebuchet_2", 0.35], ["bf_pyre", 1.0],
	["bf_last_stand", 0.6], ["bf_last_stand_2", 0.6], ["bf_graves_order", 0.7], ["bf_graves_order_2", 0.7],
	["tent_burnt", 1.0], ["tent_collapsed", 1.0], ["standard", 0.7],
	["pal_broken_l", 0.6], ["pal_broken_r", 0.6], ["cheval", 1.0], ["pikes", 0.6],
]
## Плоское: ключ, вес, масштаб от/до, разброс поворота°
const BF_FLAT := [
	["bf_burnt", 1.4, 0.65, 1.05, 25.0], ["bf_burnt_2", 1.0, 0.6, 1.0, 25.0],
	["bf_churned", 1.2, 0.65, 1.05, 25.0], ["bf_churned_2", 1.2, 0.65, 1.05, 25.0],
	["crater_a", 1.2, 0.8, 1.3, 40.0], ["crater_b", 1.2, 0.7, 1.2, 40.0],
	["bf_arrows", 1.2, 0.7, 1.0, 15.0], ["bf_debris_baldr", 0.5, 0.8, 1.05, 12.0], ["bf_debris_baldr_2", 0.5, 0.8, 1.05, 12.0],
	["bf_debris_order", 0.5, 0.8, 1.05, 12.0], ["bf_debris_order_2", 0.5, 0.8, 1.05, 12.0],
	["bf_horse_guard", 0.25, 0.9, 1.05, 10.0], ["bf_horse_guard_2", 0.25, 0.9, 1.05, 10.0],
	["bf_horse_order", 0.25, 0.9, 1.05, 10.0], ["bf_horse_order_2", 0.25, 0.9, 1.05, 10.0],
	["bf_ladders", 0.3, 0.75, 1.0, 14.0], ["bf_ladders_2", 0.3, 0.75, 1.0, 14.0],
]
## Мелочь у павших (атлас camp_hd, Objects)
const BF_BITS := ["shield", "shield_split", "shields", "helmet", "sword", "spear", "arrows", "bow", "banner_ground"]
## Стена: линия коллизии OuterS и проход в воротах
const WALL_Y := 2600.0
const GATE_X0 := 1095.0
const GATE_X1 := 1205.0
## Всё к югу от стены, что чистится от старых тропок и клеток South
const SOUTH_CLEAR := Rect2(-1700, 2606, 5200, 1810)
## Полуширина прохода дороги в длинных упорах южного леса (шире коридора)
const GAP_HALF := 280.0
## Осадный таран (holmvik_art3) — во дворе аванпоста у стены, не в проходе
const RAM_AT := Vector2(860, 2705)
## Нижний край камеры — край карты
const CAM_BOTTOM := 4416

var report: Array[String] = []
var _lvl: Node
var _fallen_tex: Texture2D
var _folk: Array = []
var _guards: Array = []
var _route_tex: Texture2D
var _route: Dictionary
var _props_tex: Texture2D
var _props: Dictionary
var _yards_tex: Texture2D
var _yards: Dictionary
var _camp_tex: Texture2D
var _camp: Dictionary
var _bf_tex: Texture2D
var _bf: Dictionary
## Пятна утоптанной земли под предметами поля боя (маска троп): [центр, радиусы, сила]
var _mud_spots: Array = []
## Сетка поля боя (_bf_layout): записи как в BATTLEFIELD + множитель тона;
## павшие [точка, rect, flip, вороны]; мелочь [атлас, ключ, точка, масштаб, flip];
## лишняя утоптанная земля [центр, полуоси, сила]
var _bf_extra: Array = []
var _bf_bodies: Array = []
var _bf_bits: Array = []
var _bf_mud: Array = []


func _initialize() -> void:
	_apply()
	for r in report:
		print("[approach] ", r)
	quit()


func _apply() -> void:
	_lvl = (load(SCENE) as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_MAIN)
	_load_atlases()
	_remove_old()
	_open_gate()
	var foliage := _foliage_bases()
	_bf_layout(foliage)
	_clear_ground()
	_clear_road()
	_corridor(foliage)
	_outpost()
	_battlefield()
	_story()
	_move_spawn()
	_paint_paths()
	var ps := PackedScene.new()
	var err := ps.pack(_lvl)
	if err == OK:
		err = ResourceSaver.save(ps, SCENE)
	report.append("записано: %s (%s)" % [SCENE, error_string(err)])
	_lvl.free()


# ───────────────────────── атласы ─────────────────────────

func _json(path: String) -> Variant:
	return JSON.parse_string(FileAccess.get_file_as_string(path))


func _load_atlases() -> void:
	_fallen_tex = load(TEX + "town_fallen.png")
	for m in _json(TEX + "town_fallen.json"):
		(_guards if m.kind == "guard" else _folk).append(m.rect)
	_route_tex = load(TEX + "town_route_hd.png")
	_route = _json(TEX + "town_route_hd.json")
	_props_tex = load(TEX + "town_props_hd.png")
	_props = _json(TEX + "town_props_hd.json")
	_yards_tex = load(TEX + "town_yards_hd.png")
	_yards = _json(TEX + "town_yards_hd.json")
	_camp_tex = load(TEX + "camp_hd.png")
	_camp = _json(TEX + "camp_hd.json")
	if FileAccess.file_exists(TEX + "battlefield_hd.json") and ResourceLoader.exists(TEX + "battlefield_hd.png"):
		_bf_tex = load(TEX + "battlefield_hd.png")
		_bf = _json(TEX + "battlefield_hd.json")


# ───────────────────────── повторный запуск ─────────────────────────

func _remove_old() -> void:
	var n := 0
	var bg := _lvl.get_node_or_null("BattleGround")
	if bg:
		n += bg.get_child_count() + 1
		_lvl.remove_child(bg)
		bg.free()
	for parent in [_lvl.get_node("Objects"), _lvl.get_node("Blockout/Walls"), _lvl.get_node("RouteDecals")]:
		for c in parent.get_children():
			if c.has_meta(META):
				parent.remove_child(c)
				c.free()
				n += 1
	if n > 0:
		report.append("прежнее убрано: %d узлов" % n)


# ───────────────────────── ворота ─────────────────────────

func _open_gate() -> void:
	var rub := _lvl.get_node_or_null("Objects/BO_GateRubble")
	if rub:
		rub.get_parent().remove_child(rub)
		rub.free()
		report.append("ворота: завал убран")
	var walls := _lvl.get_node("Blockout/Walls")
	var outer := walls.get_node_or_null("OuterS") as CollisionShape2D
	if outer == null:
		report.append("ворота: OuterS уже разрезана")
		return
	var sz := (outer.shape as RectangleShape2D).size
	var x0 := outer.position.x - sz.x * 0.5
	var x1 := outer.position.x + sz.x * 0.5
	var y := outer.position.y
	walls.remove_child(outer)
	outer.free()
	_wall_rect(walls, "OuterS_W", Rect2(x0, y - sz.y * 0.5, GATE_X0 - x0, sz.y), false)
	_wall_rect(walls, "OuterS_E", Rect2(GATE_X1, y - sz.y * 0.5, x1 - GATE_X1, sz.y), false)
	report.append("ворота: стена OuterS разрезана, проход x %d..%d" % [GATE_X0, GATE_X1])


func _wall_rect(walls: Node, node_name: String, r: Rect2, mark: bool) -> void:
	var cs := CollisionShape2D.new()
	cs.name = node_name
	var sh := RectangleShape2D.new()
	sh.size = r.size
	cs.shape = sh
	cs.position = r.get_center()
	if mark:
		cs.set_meta(META, true)
	walls.add_child(cs)
	cs.owner = _lvl


# ───────────────────────── земля и деревья ─────────────────────────

func _foliage_src(src: TileSetAtlasSource) -> bool:
	if src.has_meta("forest_variant"):
		return true
	if src.has_meta("hd_prop"):
		var k := str(src.get_meta("hd_prop")).get_slice("@", 0)
		for p in ["bush", "tuft", "fern", "stump", "reeds"]:
			if k.begins_with(p):
				return true
	return false


## Основания деревьев и кустов к югу от стены — до вырубки дороги: по ним
## видно, где край коридора и так закрыт лесом
func _foliage_bases() -> Array[Vector2]:
	var out: Array[Vector2] = []
	for l in _lvl.get_node("Objects").get_children():
		if not (l is TileMapLayer):
			continue
		var layer := l as TileMapLayer
		for cell in layer.get_used_cells():
			var src := layer.tile_set.get_source(layer.get_cell_source_id(cell)) as TileSetAtlasSource
			if src == null or not src.has_meta("forest_variant"):
				continue
			var base := _tile_base(layer, cell, src)
			if SOUTH_CLEAR.has_point(base):
				out.append(base)
	return out


func _tile_base(layer: TileMapLayer, cell: Vector2i, src: TileSetAtlasSource) -> Vector2:
	var base := layer.transform * layer.map_to_local(cell)
	var td := src.get_tile_data(layer.get_cell_atlas_coords(cell), layer.get_cell_alternative_tile(cell) & 0xFFF)
	if td:
		base.y += td.y_sort_origin * absf(layer.scale.y)
	return base


## Старые тёмные клетки тропок, болота и болотные декали к югу от стены
func _clear_ground() -> void:
	var n := 0
	for lname in ["South", "SouthMarks"]:
		var layer := _lvl.get_node(lname) as TileMapLayer
		for cell in layer.get_used_cells():
			if SOUTH_CLEAR.has_point(layer.transform * layer.map_to_local(cell)):
				layer.erase_cell(cell)
				n += 1
	report.append("земля: клеток South/SouthMarks стёрто %d" % n)


## x дороги там, где она проходит через прямоугольник (NAN — не проходит)
func _road_x(r: Rect2) -> float:
	var y := r.get_center().y
	for i in range(1, ROAD.size()):
		var a := ROAD[i - 1]
		var b := ROAD[i]
		if (a.y - y) * (b.y - y) <= 0.0 and a.y != b.y:
			var x := lerpf(a.x, b.x, (y - a.y) / (b.y - a.y))
			if x > r.position.x and x < r.end.x:
				return x
	return NAN


func _road_dist(p: Vector2) -> float:
	var d := INF
	for i in range(1, ROAD.size()):
		d = minf(d, Geometry2D.get_closest_point_to_segment(p, ROAD[i - 1], ROAD[i]).distance_to(p))
	return d


## Двор аванпоста с запасом: внутри всё вырублено (Орден расчистил место)
func _yard() -> Rect2:
	return Rect2(OUT_X0 - 40.0, WALL_Y, OUT_X1 - OUT_X0 + 80.0, OUT_S - WALL_Y + 60.0)


## Деревья, кусты и пни на полосе дороги и во дворе аванпоста; их стволы в Collision
func _clear_road() -> void:
	var n := 0
	for l in _lvl.get_node("Objects").get_children():
		if not (l is TileMapLayer):
			continue
		var layer := l as TileMapLayer
		for cell in layer.get_used_cells():
			var src := layer.tile_set.get_source(layer.get_cell_source_id(cell)) as TileSetAtlasSource
			if src == null or not _foliage_src(src):
				continue
			var base := _tile_base(layer, cell, src)
			if base.y > WALL_Y and (_road_dist(base) < ROAD_HALF + 46.0 or _yard().has_point(base)):
				layer.erase_cell(cell)
				n += 1
	var col := _lvl.get_node("Collision")
	var shapes: Array = col.get("shapes")
	var xfs: Array = col.get("shape_transforms")
	var ns: Array[Shape2D] = []
	var nx: Array[Transform2D] = []
	var trunks := 0
	var cut := 0
	for i in shapes.size():
		var s := shapes[i] as RectangleShape2D
		var t: Transform2D = xfs[i]
		# Длинные упоры южного леса (сплошная полоса по всей карте, край
		# опушки) — разрезаны там, где их пересекает дорога
		if s and s.size.x > 400.0 and absf(t.get_rotation()) < 0.01:
			var r := Rect2(t.origin - s.size * 0.5, s.size)
			var cx := _road_x(r)
			if r.position.y > WALL_Y + 50.0 and not is_nan(cx):
				for part in [Rect2(r.position.x, r.position.y, cx - GAP_HALF - r.position.x, r.size.y),
						Rect2(cx + GAP_HALF, r.position.y, r.end.x - cx - GAP_HALF, r.size.y)]:
					if part.size.x < 8.0:
						continue
					var ps := RectangleShape2D.new()
					ps.size = part.size
					ns.append(ps)
					nx.append(Transform2D(0.0, part.get_center()))
				cut += 1
				continue
		if s and maxf(s.size.x, s.size.y) <= 48.0 and t.origin.y > WALL_Y \
				and (_road_dist(t.origin) < ROAD_HALF + 50.0 or _yard().has_point(t.origin)):
			trunks += 1
			continue
		ns.append(shapes[i])
		nx.append(t)
	col.set("shapes", ns)
	col.set("shape_transforms", nx)
	report.append("дорога: растительности стёрто %d, стволов %d, упор леса разрезан: %d" % [n, trunks, cut])


# ───────────────────────── коридор ─────────────────────────

## Края коридора: смещённые ломаные слева и справа от дороги, от старта до
## южного частокола аванпоста (наверху края упираются в частокол)
func _edges() -> Array:
	var pts: Array[Vector2] = []
	var ws: Array[float] = []
	for i in ROAD.size():
		if ROAD[i].y > OUT_S:
			pts.append(ROAD[i])
			ws.append(CORRIDOR[i])
	# Точка дороги ровно на линии частокола
	var last := pts.size() - 1
	var nxt: Vector2 = ROAD[last + 1]
	var t := (OUT_S - pts[last].y) / (nxt.y - pts[last].y)
	pts.append(pts[last].lerp(nxt, t))
	ws.append(CORRIDOR[last + 1])
	var left: Array[Vector2] = []
	var right: Array[Vector2] = []
	for i in pts.size():
		var d := (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized()
		var nrm := Vector2(-d.y, d.x)
		left.append(pts[i] + nrm * ws[i])
		right.append(pts[i] - nrm * ws[i])
	# Наверху край — на частоколе (заходит в его коллизию)
	left[left.size() - 1].y = OUT_S - 6.0
	right[right.size() - 1].y = OUT_S - 6.0
	return [left, right]


func _corridor(foliage: Array[Vector2]) -> void:
	var walls := _lvl.get_node("Blockout/Walls")
	var e := _edges()
	var segs := 0
	var props := 0
	for side in 2:
		var line: Array[Vector2] = e[side]
		for i in range(1, line.size()):
			var a := line[i - 1]
			var b := line[i]
			_seg_wall(walls, "Appr_%s%d" % ["L" if side == 0 else "R", i], a, b)
			segs += 1
			props += _edge_props(a, b, foliage, side)
	# Заглушка за спиной у старта
	var l0: Vector2 = e[0][0]
	var r0: Vector2 = e[1][0]
	var back := (ROAD[0] - ROAD[1]).normalized() * 30.0
	_seg_wall(walls, "Appr_Back", l0 + back, r0 + back)
	report.append("коридор: стен %d, рогаток/кольев на открытых местах %d" % [segs + 1, props])


func _seg_wall(walls: Node, node_name: String, a: Vector2, b: Vector2) -> void:
	var cs := CollisionShape2D.new()
	cs.name = node_name
	var sh := RectangleShape2D.new()
	sh.size = Vector2(a.distance_to(b) + 24.0, 18.0)
	cs.shape = sh
	cs.position = (a + b) * 0.5
	cs.rotation = (b - a).angle()
	cs.set_meta(META, true)
	walls.add_child(cs)
	cs.owner = _lvl


## Рогатки и колья по краю там, где рядом нет леса — граница видна
func _edge_props(a: Vector2, b: Vector2, foliage: Array[Vector2], side: int) -> int:
	var len := a.distance_to(b)
	var d := (b - a) / maxf(len, 1.0)
	var n := 0
	var nrm := Vector2(-d.y, d.x) * (1.0 if side == 0 else -1.0)
	var s := 50.0
	while s < len:
		var h0 := _hash(int(a.x + s), int(a.y) + 17)
		# Неровно: шаг 95..165, кое-где разрыв, сдвиг поперёк края
		var p := a + d * s + nrm * (h0 - 0.5) * 44.0
		s += 95.0 + 70.0 * _hash(int(s), side + 3)
		if p.y < OUT_S + 40.0 or h0 < 0.18:
			continue
		var near := 0
		for f in foliage:
			if f.distance_squared_to(p) < 90.0 * 90.0:
				near += 1
				if near >= 2:
					break
		if near >= 2 or _near_bf_obj(p):
			continue
		var h := _hash(int(p.x), int(p.y))
		var key := "cheval"
		if absf(d.x) <= 0.55 or h < 0.22:
			key = "pikes" if h < 0.5 else ("log_a" if h < 0.75 else "log_b")
		var sp := _atlas_sprite(_lvl.get_node("Objects"), _camp_tex, _camp, key, p + Vector2(0, 6), 1.0 / 2.0, 0.85 + 0.25 * h, "ApprEdge")
		sp.flip_h = (side == 1) != (h < 0.5)
		# Свежее светлое дерево рогаток торчало на лугу — потемнее, как всё вокруг
		sp.modulate = Color(0.66, 0.62, 0.58)
		n += 1
	return n


# ───────────────────────── следы вдоль дороги ─────────────────────────

## Точка на дороге: t от 0 (старт) до 1 (последняя точка), side — сдвиг вбок
## (плюс — вправо по ходу к воротам)
func _at(t: float, side: float) -> Vector2:
	var total := 0.0
	for i in range(1, ROAD.size()):
		total += ROAD[i - 1].distance_to(ROAD[i])
	var want := t * total
	for i in range(1, ROAD.size()):
		var l := ROAD[i - 1].distance_to(ROAD[i])
		if want <= l:
			var d := (ROAD[i] - ROAD[i - 1]) / l
			return ROAD[i - 1] + d * want + Vector2(-d.y, d.x) * -side
		want -= l
	return ROAD[ROAD.size() - 1]


func _story() -> void:
	var objects := _lvl.get_node("Objects")
	var decals := _lvl.get_node("RouteDecals")
	# Опушка: брошенный узел беженцев, первое тело у обочины
	_atlas_sprite(objects, _yards_tex, _yards, "r_sacks", _at(0.05, 44), 1.0 / 2.5, 0.9, "ApprStory")
	_body(objects, _at(0.08, -36), _folk[3], true, false)
	# Луг: перевёрнутая телега беженцев, колесо, двое
	_atlas_sprite(objects, _yards_tex, _yards, "r_cart_hay", _at(0.19, 70), 1.0 / 2.5, 1.0, "ApprStory").flip_h = true
	_atlas_sprite(objects, _yards_tex, _yards, "r_wheel", _at(0.18, -38), 1.0 / 2.5, 0.8, "ApprStory")
	_body(objects, _at(0.21, 22), _folk[10], false, true)
	_body(objects, _at(0.225, 58), _folk[17], true, false)
	# Стражник Бальдра пал, прикрывая отход — щит, копьё, стрелы Ордена
	_body(objects, _at(0.33, -30), _guards[0], false, true)
	_atlas_sprite(decals, _route_tex, _route, "tr_shield", _at(0.32, -64), 1.0 / 2.5, 0.8, "ApprStory")
	_atlas_sprite(decals, _route_tex, _route, "tr_spear", _at(0.345, 10), 1.0 / 2.5, 0.85, "ApprStory")
	_atlas_sprite(objects, _camp_tex, _camp, "arrows", _at(0.31, -16), 1.0 / 2.0, 0.8, "ApprStory")
	# Знамя Бальдра втоптано в грязь перед аванпостом, рядом ещё один страж
	_atlas_sprite(decals, _route_tex, _route, "tr_banner", _at(0.42, -12), 1.0 / 2.5, 0.85, "ApprStory")
	_body(objects, _at(0.44, 50), _guards[mini(1, _guards.size() - 1)], true, true)
	_atlas_sprite(decals, _route_tex, _route, "tr_blood", _at(0.5, 6), 1.0 / 2.5, 0.9, "ApprStory")
	var n := objects.get_children().filter(func(c): return c.has_meta(META)).size()
	report.append("следы вдоль дороги: %d (с рогатками)" % n)


# ───────────────────────── поле боя ─────────────────────────

## Половина большего размера картинки в мире, px
func _bf_half(key: String, sc: float) -> float:
	if _bf.has(key):
		return maxf(float(_bf[key][2]), float(_bf[key][3])) / float(_bf.get("_ts", 2.5)) * sc * 0.5
	if _camp.has(key):
		return maxf(float(_camp[key][2]), float(_camp[key][3])) * 0.5 * sc * 0.5
	return 40.0


## Взвешенный выбор: записи [ключ, вес, ...], h в 0..1
func _pick(list: Array, h: float) -> Array:
	var total := 0.0
	for it in list:
		total += float(it[1])
	var v := h * total
	for it in list:
		v -= float(it[1])
		if v <= 0.0:
			return it
	return list[list.size() - 1]


## Точка в полосе поля боя, не во дворе и не перед воротами аванпоста и не
## ближе r к занятому
func _bf_free(p: Vector2, r: float, occ: Array) -> bool:
	if not BF_FIELD.has_point(p):
		return false
	if Rect2(OUT_X0 - 80.0, WALL_Y, OUT_X1 - OUT_X0 + 160.0, OUT_S - WALL_Y + 80.0).grow(r * 0.5).has_point(p):
		return false
	if p.distance_to(Vector2(OUT_GATE_X, OUT_S + 50.0)) < 190.0 + r * 0.5:
		return false
	for o in occ:
		if p.distance_to(o[0]) < r + float(o[1]):
			return false
	return true


func _tree_near(p: Vector2, r: float, trees: Array[Vector2]) -> bool:
	for f in trees:
		if f.distance_squared_to(p) < r * r:
			return true
	return false


## Поле боя вширь: сетка BF_STEP по BF_FIELD. В каждой клетке — одно из:
## стоящее (только за коридором и не в деревьях), груда павших с оружием,
## плоское пятно или россыпь мелочи; почти везде под ним — изрытая земля
## (маска троп). Результат — _bf_extra, _bf_bodies, _bf_bits, _bf_mud
func _bf_layout(foliage: Array[Vector2]) -> void:
	if _bf.is_empty():
		return
	var trees: Array[Vector2] = []
	for f in foliage:
		if BF_FIELD.grow(150.0).has_point(f):
			trees.append(f)
	var occ: Array = []
	for it in BATTLEFIELD:
		occ.append([it[1], _bf_half(it[0], it[2]) * 0.7])
	for b in BF_GUARDS:
		occ.append([b[0], 30.0])
	# Чужие предметы на лугу (руины, часовня, вехи) — обходить
	for c in _lvl.get_node("Objects").get_children():
		if c is TileMapLayer:
			var layer := c as TileMapLayer
			for cell in layer.get_used_cells():
				var src := layer.tile_set.get_source(layer.get_cell_source_id(cell)) as TileSetAtlasSource
				if src == null or src.has_meta("forest_variant") or _foliage_src(src):
					continue
				var base := _tile_base(layer, cell, src)
				if BF_FIELD.grow(100.0).has_point(base):
					occ.append([base, 60.0])
		elif c is Node2D and not c.has_meta(META) and BF_FIELD.grow(100.0).has_point((c as Node2D).position):
			occ.append([(c as Node2D).position, 70.0])
	var cnt := {"стоящих": 0, "плоских": 0, "груд": 0, "павших": 0, "мелочи": 0, "пятен земли": 0}
	var trebs := 0
	var crows := 0
	var nx := int(ceil(BF_FIELD.size.x / BF_STEP))
	var ny := int(ceil(BF_FIELD.size.y / BF_STEP))
	for iy in ny:
		for ix in nx:
			var hj := Vector2(_hash(ix * 7 + 1, iy * 13 + 5), _hash(ix * 11 + 3, iy * 7 + 9)) - Vector2(0.5, 0.5)
			var p := BF_FIELD.position + (Vector2(ix, iy) + Vector2(0.5, 0.5) + hj * 0.85) * BF_STEP
			var h := _hash(ix * 31 + 17, iy * 57 + 29)
			var h2 := _hash(ix * 43 + 5, iy * 19 + 71)
			var h3 := _hash(ix * 23 + 61, iy * 37 + 11)
			# К дальним краям полосы — реже
			var fade := clampf(minf(p.x - BF_FIELD.position.x, BF_FIELD.end.x - p.x) / 900.0, 0.0, 1.0)
			if _hash(ix + 211, iy + 97) > 0.2 + 0.8 * fade * fade:
				continue
			var rd := _road_dist(p)
			# Изрытая копытами и ногами земля — почти везде, кроме самой дороги
			var rr := Vector2(80.0 + 90.0 * h3, 55.0 + 55.0 * h2)
			var mp := p + hj * 70.0
			if h2 < 0.7 and _road_dist(mp) > ROAD_HALF + 24.0 + rr.x * 0.75:
				_bf_mud.append([mp, rr, 0.3 + 0.3 * h])
				cnt["пятен земли"] += 1
			if h < 0.27 and rd > 320.0:
				var st := _pick(BF_STAND, h2)
				var key: String = st[0]
				if key.begins_with("bf_trebuchet") and trebs >= 3:
					key = "bf_pyre"
				var sc := 0.85 + 0.25 * h3
				var r := _bf_half(key, sc)
				if rd > 290.0 + r * 0.8 and _bf_free(p, r * 0.8, occ) and not _tree_near(p, 30.0 + r * 0.5, trees):
					_bf_extra.append([key, p, sc, h3 < 0.5, 0.0, "obj", 1.0])
					# Под кострищем и сгоревшим шатром — выжженная трава и зола
					if key == "bf_pyre" or key == "tent_burnt":
						_bf_extra.append(["bf_burnt_2", p - Vector2(0, r * 0.25), sc * 0.7, h2 < 0.5, (h - 0.5) * 30.0, "ground", 0.9])
					occ.append([p, r * 0.8])
					trebs += int(key.begins_with("bf_trebuchet"))
					cnt["стоящих"] += 1
					continue
			if h < 0.5:
				# Груда павших: 2–5 тел вповалку, кровь, брошенное оружие
				if rd > ROAD_HALF + BF_ROAD_GAP and _bf_free(p, 45.0, occ) and not _tree_near(p, 24.0, trees):
					var n := 2 + int(h2 * 4.0)
					for k in n:
						var a := TAU * _hash(ix * 5 + k, iy * 3 + k * 7)
						var q := p + Vector2(cos(a), sin(a) * 0.55) * (6.0 + 20.0 * _hash(k + ix, iy + 40 + k))
						var src: Array = _guards if _hash(ix + k * 13, iy + 101) < 0.45 else _folk
						var crow := k == 0 and crows < 12 and h3 < 0.3
						crows += int(crow)
						_bf_bodies.append([q, src[(ix * 7 + iy * 3 + k * 5) % src.size()], _hash(ix + k, iy * 9) < 0.5, crow])
					cnt["павших"] += n
					for k in 1 + int(h3 * 2.5):
						var a := TAU * _hash(ix * 9 + k, iy * 5 + 2)
						var q := p + Vector2(cos(a), sin(a) * 0.6) * (38.0 + 18.0 * h3)
						if _road_dist(q) > ROAD_HALF + 36.0:
							_bf_bits.append(["camp", BF_BITS[(ix + iy * 5 + k * 3) % BF_BITS.size()], q, 0.8 + 0.25 * h2, _hash(k, ix + iy) < 0.5])
							cnt["мелочи"] += 1
					if h2 < 0.55:
						_bf_bits.append(["route", "tr_blood", p + Vector2(4, 8), 0.5 + 0.25 * h3, h3 < 0.5])
					_bf_mud.append([p, Vector2(64.0, 42.0), 0.5])
					occ.append([p, 50.0])
					cnt["груд"] += 1
					continue
			# Плоское: изрытая грязь, воронки, стрелы, россыпи, кони, лестницы
			var fl := _pick(BF_FLAT, h2)
			var fkey: String = fl[0]
			var fsc: float = lerpf(float(fl[2]), float(fl[3]), h3)
			var fr := _bf_half(fkey, fsc)
			if rd > ROAD_HALF + fr * 0.85 and _bf_free(p, fr * 0.5, occ):
				_bf_extra.append([fkey, p, fsc, h < 0.6, (h3 - 0.5) * 2.0 * float(fl[4]), "ground", 0.82 + 0.2 * h])
				occ.append([p, fr * 0.5])
				cnt["плоских"] += 1
				continue
			# Крупное не влезло (у дороги) — щепоть мелочи
			if rd > ROAD_HALF + 40.0 and _bf_free(p, 30.0, occ):
				for k in 2 + int(h3 * 2.0):
					var a := TAU * _hash(ix * 3 + k, iy * 11 + 7)
					var q := p + Vector2(cos(a), sin(a) * 0.6) * 26.0 * k
					if _road_dist(q) > ROAD_HALF + 30.0:
						var bk: String = BF_BITS[(ix * 3 + iy + k * 2) % BF_BITS.size()]
						if bk == "shields" or bk == "banner_ground":
							_bf_bits.append(["route", "tr_shield" if bk == "shields" else "tr_spear", q, 0.75, h < 0.5])
						else:
							_bf_bits.append(["camp", bk, q, 0.8 + 0.2 * h2, _hash(k, ix) < 0.5])
						cnt["мелочи"] += 1
				occ.append([p, 35.0])
	report.append("поле боя вширь: %s" % str(cnt))


## Рядом ли стоящий предмет поля боя (там не ставятся рогатки края)
func _near_bf_obj(p: Vector2) -> bool:
	for it in BATTLEFIELD + _bf_extra:
		if it[5] != "obj":
			continue
		var c: Vector2 = it[1] - Vector2(0, 30)
		var r: float = float(_bf[it[0]][2]) / float(_bf.get("_ts", 2.5)) * float(it[2]) * 0.5 + 45.0 if _bf.has(it[0]) else 120.0
		if c.distance_to(p) < r:
			return true
	return false


## Остатки поля боя: плоское — в BattleGround (под кровью павших), стоящее —
## в Objects с коллизией; павшие стражи у рубежа; под всем — утоптанная земля
## в маске троп (_mud_spots), чтобы грязевые пятна картинок не лежали на
## траве наклейками
func _battlefield() -> void:
	if _bf.is_empty():
		report.append("поле боя: атласа battlefield_hd нет — пропущено")
		return
	var objects := _lvl.get_node("Objects")
	var walls := _lvl.get_node("Blockout/Walls")
	var ground := Node2D.new()
	ground.name = "BattleGround"
	ground.set_meta(META, true)
	_lvl.add_child(ground)
	_lvl.move_child(ground, _lvl.get_node("FallenBlood").get_index())
	ground.owner = _lvl
	var bf_ts: float = float(_bf.get("_ts", 2.5))
	var cnt := {"ground": 0, "obj": 0}
	for it in BATTLEFIELD + _bf_extra:
		var key: String = it[0]
		var p: Vector2 = it[1]
		var sc: float = it[2]
		var from_camp := not _bf.has(key)
		var meta: Dictionary = _camp if from_camp else _bf
		if not meta.has(key):
			continue
		var tex: Texture2D = _camp_tex if from_camp else _bf_tex
		var inv_ts: float = 0.5 if from_camp else 1.0 / bf_ts
		var r: Array = meta[key]
		var wh := Vector2(float(r[2]), float(r[3])) * inv_ts * sc
		if it[5] == "ground":
			var s := Sprite2D.new()
			s.name = "BF_%s_%d_%d" % [key, int(p.x), int(p.y)]
			s.texture = tex
			s.region_enabled = true
			s.region_rect = Rect2(r[0], r[1], r[2], r[3])
			s.centered = true
			s.scale = Vector2.ONE * sc * inv_ts
			s.rotation_degrees = it[4]
			s.flip_h = it[3]
			s.position = p
			s.set_meta(META, key)
			# Воронки camp_hd светлее нового арта — темнее
			if from_camp:
				s.modulate = Color(0.55, 0.52, 0.5)
			# Изрытая грязь вышла холодной и почти чёрной — дырой на лугу;
			# теплее и светлее, к тону утоптанной дороги
			elif key == "bf_burnt":
				s.modulate = Color(1.18, 1.08, 0.94)
			# Сетка поля боя: тон чуть гуляет, чтобы повторы не читались
			if it.size() > 6:
				s.modulate *= Color(it[6], it[6] * 0.98, it[6] * 0.96)
			ground.add_child(s)
			s.owner = _lvl
			_mud_spots.append([p, wh * Vector2(0.56, 0.5), 0.6])
		else:
			var s := _atlas_sprite(objects, tex, meta, key, p, inv_ts, sc, "BF")
			# Шатры, рогатки и колья camp_hd светлые, будто свежие — темнее, как рогатки края
			if from_camp:
				s.modulate = Color(0.62, 0.58, 0.54)
			s.flip_h = it[3]
			if BF_FOOT.has(key):
				var f: Array = BF_FOOT[key]
				var fw: float = wh.x * float(f[0])
				_wall_rect(walls, "BF_Foot_%s_%d" % [key, int(p.x)],
						Rect2(p.x - fw * 0.5, p.y - float(f[2]) - float(f[1]), fw, float(f[1])), true)
			_mud_spots.append([p - Vector2(0, wh.y * 0.15), wh * Vector2(0.56, 0.3), 0.55])
		cnt[it[5]] += 1
	# Стражи Бальдра у последнего рубежа и у коня (с первого не занятого)
	var g := 2
	for b in BF_GUARDS:
		_body(objects, b[0], _guards[g % _guards.size()], b[1], b[2])
		g += 1
	# Сетка: груды павших, мелочь у них, изрытая земля между предметами
	for b in _bf_bodies:
		_body(objects, b[0], b[1], b[2], b[3])
	var decals := _lvl.get_node("RouteDecals")
	for bt in _bf_bits:
		var s: Sprite2D
		if bt[0] == "route":
			s = _atlas_sprite(decals, _route_tex, _route, bt[1], bt[2], 1.0 / 2.5, bt[3], "BFBit")
		else:
			s = _atlas_sprite(objects, _camp_tex, _camp, bt[1], bt[2], 0.5, bt[3], "BFBit")
			s.modulate = Color(0.8, 0.77, 0.74)
		s.flip_h = bt[4]
	_mud_spots.append_array(_bf_mud)
	report.append("поле боя: на земле %d, стоящих %d (с коллизией), павших стражей %d" % [cnt["ground"], cnt["obj"], BF_GUARDS.size()])


# ───────────────────────── аванпост Ордена ─────────────────────────

## Частокол (южная стена с воротами-башней, угловые башни, боковые стены до
## городской стены), коллизия частокола, обстановка двора из готовых
## предметов Ордена; места под новые картинки — OUTPOST_SLOTS
func _outpost() -> void:
	var objects := _lvl.get_node("Objects")
	var walls := _lvl.get_node("Blockout/Walls")
	var out_meta: Dictionary = {}
	var out_tex: Texture2D = null
	if FileAccess.file_exists(TEX + "outpost_hd.json") and ResourceLoader.exists(TEX + "outpost_hd.png"):
		out_meta = _json(TEX + "outpost_hd.json")
		out_tex = load(TEX + "outpost_hd.png")
	var out_ts: float = float(out_meta.get("_ts", 2.0))
	var new_gate := out_meta.has("gatehouse_open")
	var gw: float = float(out_meta["gatehouse_open"][2]) / out_ts if new_gate else float(_props["pal_gatehouse"][2]) / 2.0
	var g0 := OUT_GATE_X - gw * 0.5
	var g1 := OUT_GATE_X + gw * 0.5
	var n := 0
	# Южная стена: секции pal_front по обе стороны ворот
	var fw: float = float(_props["pal_front"][2]) / 2.0
	for part in [[OUT_X0, g0], [g1, OUT_X1]]:
		var a: float = part[0]
		var b: float = part[1]
		var cnt := maxi(1, roundi((b - a) / fw))
		var k := (b - a) / (cnt * fw)
		for i in cnt:
			var s := _atlas_sprite(objects, _props_tex, _props, "pal_front", Vector2(a + (i + 0.5) * fw * k, OUT_S), 0.5, 1.0, "Outpost")
			s.scale.x *= k
			s.flip_h = _hash(int(a) + i, 31) > 0.5
			n += 1
	if new_gate:
		_atlas_sprite(objects, out_tex, out_meta, "gatehouse_open", Vector2(OUT_GATE_X, OUT_S + 10.0), 1.0 / out_ts, 1.0, "Outpost")
	else:
		_atlas_sprite(objects, _props_tex, _props, "pal_gatehouse", Vector2(OUT_GATE_X, OUT_S + 10.0), 0.5, 1.0, "Outpost")
	# Угловые башни
	for tx in [OUT_X0 + 30.0, OUT_X1 - 30.0]:
		_atlas_sprite(objects, _props_tex, _props, "pal_tower", Vector2(tx, OUT_S + 14.0), 0.5, 1.0, "Outpost")
		_wall_rect(walls, "Outpost_Tower%d" % int(tx), Rect2(tx - 30.0, OUT_S - 30.0, 60.0, 44.0), true)
	# Боковые стены вдоль взгляда: от угловой башни к городской стене
	var sh: float = float(_props["pal_side"][3]) / 2.0
	for x in [OUT_X0, OUT_X1]:
		var y := OUT_N + sh * 0.62
		while y < OUT_S - 40.0:
			var s := _atlas_sprite(objects, _props_tex, _props, "pal_side", Vector2(x, y + 8.0), 0.5, 1.0, "Outpost")
			s.flip_h = _hash(int(x), int(y)) > 0.5
			n += 1
			y += sh * 0.62
	# Коллизия частокола
	_wall_rect(walls, "Outpost_S_W", Rect2(OUT_X0, OUT_S - 16.0, g0 - OUT_X0, 20.0), true)
	_wall_rect(walls, "Outpost_S_E", Rect2(g1, OUT_S - 16.0, OUT_X1 - g1, 20.0), true)
	var side := (gw - OUT_GATE_PASS) * 0.5
	_wall_rect(walls, "Outpost_Gate_L", Rect2(g0, OUT_S - 46.0, side, 52.0), true)
	_wall_rect(walls, "Outpost_Gate_R", Rect2(OUT_GATE_X + OUT_GATE_PASS * 0.5, OUT_S - 46.0, side, 52.0), true)
	_wall_rect(walls, "Outpost_W", Rect2(OUT_X0 - 10.0, WALL_Y - 10.0, 20.0, OUT_S - WALL_Y + 10.0), true)
	_wall_rect(walls, "Outpost_E", Rect2(OUT_X1 - 10.0, WALL_Y - 10.0, 20.0, OUT_S - WALL_Y + 10.0), true)

	# Двор: штандарты у захваченных городских ворот и у ворот аванпоста,
	# жаровни, алтарь Тёмного Солнца, стойки, стол командира, припасы
	var P := [
		[_props_tex, _props, 0.5, "ds_standard", Vector2(1060, 2690), 0.95],
		[_props_tex, _props, 0.5, "ds_standard", Vector2(1240, 2690), 0.95],
		[_props_tex, _props, 0.5, "ds_brazier", Vector2(1100, 2730), 1.0],
		[_props_tex, _props, 0.5, "ds_brazier", Vector2(1205, 2730), 1.0],
		[_props_tex, _props, 0.5, "ds_brazier", Vector2(1110, 3070), 1.0],
		[_props_tex, _props, 0.5, "ds_brazier", Vector2(1250, 3070), 1.0],
		[_props_tex, _props, 0.5, "ds_altar", Vector2(1330, 2760), 1.0],
		# ds_banner (1395,2720) убран: на его месте шатёр командира со своими знамёнами
		[_props_tex, _props, 0.5, "ds_shield_post", Vector2(1060, 2990), 1.0],
		[_props_tex, _props, 0.5, "ds_shield_post", Vector2(1330, 2950), 1.0],
		[_props_tex, _props, 0.5, "ds_spear", Vector2(1275, 2865), 1.0],
		[_props_tex, _props, 0.5, "ds_spear", Vector2(790, 2790), 1.0],
		[_camp_tex, _camp, 0.5, "rack", Vector2(800, 2880), 1.0],
		[_camp_tex, _camp, 0.5, "rack", Vector2(1440, 2900), 1.0],
		[_camp_tex, _camp, 0.5, "table", Vector2(1390, 2955), 1.0],
		[_camp_tex, _camp, 0.5, "drum", Vector2(1440, 2970), 0.9],
		[_camp_tex, _camp, 0.5, "supply", Vector2(800, 3050), 1.0],
		[_camp_tex, _camp, 0.5, "cauldron", Vector2(1480, 3040), 0.9],
		[_camp_tex, _camp, 0.5, "bonfire", Vector2(1420, 3050), 0.8],
		[_camp_tex, _camp, 0.5, "shields", Vector2(1000, 3060), 0.9],
		[_camp_tex, _camp, 0.5, "torch", Vector2(1120, 2905), 1.0],
		[_camp_tex, _camp, 0.5, "torch", Vector2(1215, 2905), 1.0],
		# Колья с черепами снаружи у входа — Орден встречает подмогу
		[_camp_tex, _camp, 0.5, "pikes", Vector2(OUT_GATE_X - 165.0, OUT_S + 46.0), 1.0],
		[_camp_tex, _camp, 0.5, "pikes", Vector2(OUT_GATE_X + 165.0, OUT_S + 46.0), 1.0],
	]
	for it in P:
		if not (it[1] as Dictionary).has(it[3]):
			continue
		var s := _atlas_sprite(objects, it[0], it[1], it[3], it[4], it[2], it[5], "Outpost")
		s.flip_h = _hash(int(it[4].x), int(it[4].y)) > 0.5
		n += 1
	# Картинки атласа outpost_hd и их коллизия по подножию
	var slots := 0
	for sl in OUTPOST_SLOTS:
		var key: String = sl[0]
		if not out_meta.has(key):
			continue
		var base: Vector2 = sl[1]
		var s := _atlas_sprite(objects, out_tex, out_meta, key, base, 1.0 / out_ts, sl[2], "Outpost")
		s.flip_h = key == "pavise_row" and base.x > OUT_GATE_X
		slots += 1
		if FOOT.has(key):
			var f: Array = FOOT[key]
			var foot_w: float = float(out_meta[key][2]) / out_ts * float(sl[2]) * float(f[0])
			_wall_rect(walls, "Outpost_Foot_%s_%d" % [key, int(base.x)],
					Rect2(base.x - foot_w * 0.5, base.y - float(f[2]) - float(f[1]), foot_w, float(f[1])), true)
	report.append("аванпост: частокол и двор — %d предметов, ворота %s, картинок outpost_hd %d из %d мест" % [n,
			"gatehouse_open" if new_gate else "pal_gatehouse", slots, OUTPOST_SLOTS.size()])


func _body(objects: Node, p: Vector2, r: Array, flip: bool, crows: bool) -> void:
	const FALLEN_SCALE := 0.78
	var s := Sprite2D.new()
	s.name = "ApprFallen_%d_%d" % [int(p.x), int(p.y)]
	s.texture = _fallen_tex
	s.region_enabled = true
	s.region_rect = Rect2(r[0], r[1], r[2], r[3])
	s.centered = true
	s.scale = Vector2.ONE * FALLEN_SCALE
	s.flip_h = flip
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	s.offset = Vector2(0, r[3] * 0.5 - 4.0)
	s.position = p - Vector2(0, r[3] * 0.5 * FALLEN_SCALE)
	s.set_meta("town_fallen", true)
	s.set_meta("blood_at", p)
	s.set_meta(META, true)
	if crows:
		s.set_meta("crow_spot", true)
	objects.add_child(s)
	s.owner = _lvl


## Предмет атласа: узел в точке основания, ts — текселей атласа на px мира
func _atlas_sprite(parent: Node, tex: Texture2D, meta: Dictionary, key: String, base: Vector2, inv_ts: float, sc: float, prefix: String) -> Sprite2D:
	var r: Array = meta[key]
	var s := Sprite2D.new()
	s.name = "%s_%s_%d_%d" % [prefix, key, int(base.x), int(base.y)]
	s.texture = tex
	s.region_enabled = true
	s.region_rect = Rect2(r[0], r[1], r[2], r[3])
	s.centered = false
	s.scale = Vector2.ONE * sc * inv_ts
	s.offset = Vector2(-float(r[2]) * 0.5, -float(r[3]) + 4.0)
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	s.position = base
	s.set_meta(META, key)
	parent.add_child(s)
	s.owner = _lvl
	return s


# ───────────────────────── старт и камера ─────────────────────────

func _move_spawn() -> void:
	# Осадный таран Ордена стоял прямо в проходе ворот — откачен во двор аванпоста
	var ram := _lvl.get_node_or_null("Objects/A3_Siege0_siege_ram") as Node2D
	if ram:
		ram.position = RAM_AT

	var spawn := _lvl.get_node("Objects/PlayerSpawn") as Node2D
	spawn.position = SPAWN
	var start := _lvl.get_node_or_null("Markers/PlayerStart") as Node2D
	if start:
		start.position = SPAWN
	var lim: Rect2i = spawn.get("camera_limits")
	lim.size.y = CAM_BOTTOM - lim.position.y
	spawn.set("camera_limits", lim)
	report.append("старт: %s, камера %s" % [SPAWN, lim])


# ───────────────────────── маска троп ─────────────────────────

func _paint_paths() -> void:
	if not FileAccess.file_exists(PATHS_ORIG):
		var e := DirAccess.copy_absolute(ProjectSettings.globalize_path(PATHS), ProjectSettings.globalize_path(PATHS_ORIG))
		report.append("маска троп: копия исходной (%s)" % error_string(e))
	var img := (ResourceLoader.load(PATHS_ORIG, "", ResourceLoader.CACHE_MODE_IGNORE) as Texture2D).get_image()
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	var k := img.get_width() / WORLD.size.x
	var x0 := int((SOUTH_CLEAR.position.x - WORLD.position.x) * k)
	var x1 := int((SOUTH_CLEAR.end.x - WORLD.position.x) * k)
	var y0 := int((SOUTH_CLEAR.position.y - WORLD.position.y) * k) + 1
	var y1 := mini(int((SOUTH_CLEAR.end.y - WORLD.position.y) * k), img.get_height() - 1)
	for ty in range(y0, y1 + 1):
		for tx in range(maxi(x0, 0), mini(x1, img.get_width() - 1) + 1):
			var c := img.get_pixel(tx, ty)
			c.r = 0.0
			c.b = 0.0
			img.set_pixel(tx, ty, c)
	var painted := 0
	for i in range(1, ROAD.size()):
		var a := ROAD[i - 1]
		var b := ROAD[i]
		var bb := Rect2(a, Vector2.ZERO).expand(b).grow(ROAD_HALF + 12.0)
		for ty in range(maxi(int((bb.position.y - WORLD.position.y) * k), 0), mini(int((bb.end.y - WORLD.position.y) * k), img.get_height() - 1) + 1):
			for tx in range(maxi(int((bb.position.x - WORLD.position.x) * k), 0), mini(int((bb.end.x - WORLD.position.x) * k), img.get_width() - 1) + 1):
				var p := WORLD.position + Vector2(tx + 0.5, ty + 0.5) / k
				var d := Geometry2D.get_closest_point_to_segment(p, a, b).distance_to(p)
				var edge := ROAD_HALF * (0.85 + 0.3 * _hash(tx, ty))
				var v := 1.0 - smoothstep(edge - 12.0, edge, d)
				if v <= 0.0:
					continue
				var c := img.get_pixel(tx, ty)
				if v > c.r:
					c.r = v
					img.set_pixel(tx, ty, c)
					painted += 1
	# Двор аванпоста — утоптан целиком, край неровный, к частоколу слабее
	var yard := Rect2(OUT_X0 + 20.0, WALL_Y + 10.0, OUT_X1 - OUT_X0 - 40.0, OUT_S - WALL_Y - 30.0)
	for ty in range(int((yard.position.y - WORLD.position.y) * k), int((yard.end.y - WORLD.position.y) * k) + 1):
		for tx in range(int((yard.position.x - WORLD.position.x) * k), int((yard.end.x - WORLD.position.x) * k) + 1):
			var p := WORLD.position + Vector2(tx + 0.5, ty + 0.5) / k
			var dx := minf(p.x - yard.position.x, yard.end.x - p.x)
			var dy := minf(p.y - yard.position.y, yard.end.y - p.y)
			var v := smoothstep(0.0, 60.0 + 40.0 * _hash(tx, ty), minf(dx, dy)) * (0.7 + 0.2 * _hash(tx + 7, ty))
			var c := img.get_pixel(tx, ty)
			if v > c.r:
				c.r = v
				img.set_pixel(tx, ty, c)
				painted += 1
	# Под предметами поля боя — утоптанная земля, край неровный
	for spot in _mud_spots:
		var c0: Vector2 = spot[0]
		var rr: Vector2 = spot[1]
		var bb := Rect2(c0 - rr * 1.3, rr * 2.6)
		for ty in range(maxi(int((bb.position.y - WORLD.position.y) * k), 0), mini(int((bb.end.y - WORLD.position.y) * k), img.get_height() - 1) + 1):
			for tx in range(maxi(int((bb.position.x - WORLD.position.x) * k), 0), mini(int((bb.end.x - WORLD.position.x) * k), img.get_width() - 1) + 1):
				var p := WORLD.position + Vector2(tx + 0.5, ty + 0.5) / k
				var e := ((p - c0) / rr).length() + (_hash(tx, ty) - 0.5) * 0.35
				var v: float = float(spot[2]) * (1.0 - smoothstep(0.55, 1.25, e))
				if v <= 0.0:
					continue
				var c := img.get_pixel(tx, ty)
				if v > c.r:
					c.r = v
					img.set_pixel(tx, ty, c)
					painted += 1
	var err := ResourceSaver.save(ImageTexture.create_from_image(img), PATHS)
	report.append("маска троп: юг очищен, дорога и двор %d текселей (%s)" % [painted, error_string(err)])


static func _hash(x: int, y: int) -> float:
	var h := (x * 374761393 + y * 668265263) & 0x7fffffff
	h = ((h ^ (h >> 13)) * 1274126177) & 0x7fffffff
	return float(h % 10000) / 10000.0
