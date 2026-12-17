extends Node
## weather_link.gd — погружение reference_map слушает время суток и погоду
## (автозагрузка Weather, Levels/weather.gd; на карте она включена узлом
## NightModulate).
##
## Всё погружение настраивалось под вечную ночь. Здесь те же эффекты
## подстраиваются под час и небо, плавно (Weather сам всё меняет плавно):
##   облака    — днём чёткие тени и тёплое солнце в просветах; в сплошных
##               тучах отдельных теней нет (небо и так серое); ночью — как было;
##   ветер     — кроны, трава, ткань и передний план качаются по силе ветра
##               погоды (туман — почти штиль, гроза — сильно);
##   передний план — днём не такой чёрный;
##   пропасть  — днём на дно попадает больше света;
##   река      — отражает дневное небо, в тучах бликов меньше.
## Без погоды (Weather не активна) всё остаётся ночным, как было.

const CLOUD_SHADER := preload("res://reference_map_level/shaders/cloud_shadows.gdshader")
const FG_SHADER := preload("res://reference_map_level/shaders/foreground.gdshader")
const ABYSS_SHADER := preload("res://reference_map_level/shaders/abyss.gdshader")
const SHEEN_SHADER := preload("res://reference_map_level/shaders/water_sheen.gdshader")
const WIND_SHADER := preload("res://reference_map_level/shaders/wind_fade.gdshader")
const TERRAIN_SHADER := preload("res://reference_map_level/shaders/terrain_ground.gdshader")
const GRADE_SHADER := preload("res://reference_map_level/shaders/grade.gdshader")
const GRAVE_GROUND_SHADER := preload("res://reference_map_level/shaders/graveyard_ground.gdshader")

## Ночные значения — как настроено в immersion.gd; дневные — здесь
const NIGHT_MOON := Color(0.55, 0.63, 0.82)
const DAY_SUN := Color(1.0, 0.93, 0.8)
const NIGHT_SKY := Color(0.6, 0.7, 0.9)
const DAY_SKY := Color(0.82, 0.88, 0.95)

var _clouds: Array[ShaderMaterial] = []
var _fg: Array[ShaderMaterial] = []
var _fg_nodes: Array[Node] = []
var _abyss: Array[ShaderMaterial] = []
var _sheen: Array[ShaderMaterial] = []
var _wind: Array[ShaderMaterial] = []
## Общий цветокор карты (узел Grade, со среднего качества)
var _grades: Array[ShaderMaterial] = []
## Исходные значения материалов (ночь) — материал -> {параметр: значение}
var _base := {}
var _wind_base := 1.0
var _t := 0.0
var stats := {}


## Слой воды: цвет подобран под ночь — днём он ядовито-бирюзовый, гасим
var _water: CanvasItem
var _water_night := Color.WHITE
## Во сколько раз темнее и серее вода в полдень
const WATER_DAY := Color(0.74, 0.74, 0.7)


## Старт карты: час и погода при ПЕРВОМ заходе на карту за сессию (после
## смерти и перезахода время идёт дальше). <0 — не трогать (как задано в
## Weather). Погода — Weather.Kind: 0 ясно, 1 пасмурно, 2 туман, 3 дождь, 4 гроза
var start_hour := -1.0
var start_weather := -1

## Глубокая ночь (Immersion.night_lock): пока игрок на карте, часы Weather
## стоят на night_hour, а дождь и гроза сразу уходят обратно в пасмурно —
## луна и её свет должны быть видны. С карты ушли — время снова идёт
var night_lock := false
var night_hour := 1.0
## Светлая вода под лунным светом (Immersion moon_enabled) горит белым —
## во сколько раз темнее её ночной цвет
var water_moon_k := 1.0
var _was_frozen := false
var _locked := false
const NO_RAIN := {3: 1, 4: 1}   # Weather.Kind: RAIN, STORM -> CLOUDY


func setup(map: Node, wind_strength: float) -> void:
	_wind_base = wind_strength
	_start_once()
	_lock_night()
	_water = map.get_node_or_null("Water") as CanvasItem
	if _water:
		_water_night = _water.modulate * Color(water_moon_k, water_moon_k, water_moon_k)
	_walk(map)
	stats = {"clouds": _clouds.size(), "foreground": _fg.size(), "abyss": _abyss.size(),
		"river": _sheen.size(), "wind": _wind.size()}


func _start_once() -> void:
	var w := get_node_or_null("/root/Weather")
	if w == null or w.has_meta("reference_map_started"):
		return
	# В коопе час и погоду решает хост, клиенту их пришлёт Net
	var net := get_node_or_null("/root/Net")
	if net and net.call("is_client"):
		return
	w.set_meta("reference_map_started", true)
	if start_hour >= 0.0:
		w.call("set_hour", start_hour)
	if start_weather >= 0:
		w.call("set_weather", start_weather, true)


func _lock_night() -> void:
	var w := get_node_or_null("/root/Weather")
	if w == null or not night_lock:
		return
	_locked = true
	_was_frozen = bool(w.get("time_frozen"))
	w.set("time_frozen", true)
	w.call("set_hour", night_hour)
	_keep_dry(w)


## Дождь и гроза -> пасмурно. Погоду решает хост: на клиенте не трогаем
func _keep_dry(w: Node) -> void:
	var net := get_node_or_null("/root/Net")
	if net and net.call("is_client"):
		return
	var k := int(w.get("weather"))
	if NO_RAIN.has(k):
		w.call("set_weather", NO_RAIN[k])


func _exit_tree() -> void:
	if not _locked:
		return
	var w := get_node_or_null("/root/Weather")
	if w:
		w.set("time_frozen", _was_frozen)


func _walk(n: Node) -> void:
	for c in n.get_children():
		if c is CanvasItem:
			var m := (c as CanvasItem).material as ShaderMaterial
			if m and not _base.has(m):
				_sort(m)
			if "wind_strength" in c and c.get_script() != null and m and m.shader == FG_SHADER:
				_fg_nodes.append(c)
		if c is TileMapLayer and (c as TileMapLayer).tile_set:
			_tiles((c as TileMapLayer).tile_set)
		_walk(c)


func _tiles(ts: TileSet) -> void:
	for si in ts.get_source_count():
		var src := ts.get_source(ts.get_source_id(si)) as TileSetAtlasSource
		if src == null:
			continue
		for ti in src.get_tiles_count():
			var coords := src.get_tile_id(ti)
			for ai in src.get_alternative_tiles_count(coords):
				var td := src.get_tile_data(coords, src.get_alternative_tile_id(coords, ai))
				var m := td.material as ShaderMaterial if td else null
				if m and not _base.has(m):
					_sort(m)


func _sort(m: ShaderMaterial) -> void:
	var keys: Array = []
	match m.shader:
		CLOUD_SHADER:
			_clouds.append(m)
			keys = ["strength", "moon_strength", "light_keep", "grade_amount"]
		FG_SHADER:
			_fg.append(m)
			keys = ["darkness", "opacity"]
		ABYSS_SHADER:
			_abyss.append(m)
			keys = ["floor_light"]
		SHEEN_SHADER:
			_sheen.append(m)
			keys = ["sheen", "glint"]
		TERRAIN_SHADER, GRAVE_GROUND_SHADER:
			_wind.append(m)
		GRADE_SHADER:
			_grades.append(m)
			keys = ["desaturate", "tint", "vignette"]
		WIND_SHADER:
			_wind.append(m)
		_:
			return
	var b := {}
	for k in keys:
		var v: Variant = m.get_shader_parameter(k)
		if v == null:
			# Не задан в материале — значение по умолчанию из шейдера
			v = RenderingServer.shader_get_parameter_default(m.shader.get_rid(), k)
		b[k] = v
	_base[m] = b


func _process(delta: float) -> void:
	_t -= delta
	if _t > 0.0:
		return
	_t = 0.2
	var w := get_node_or_null("/root/Weather")
	if w == null or not w.call("is_active"):
		return
	if _locked:
		_keep_dry(w)
		# Кооп-клиент получает час от хоста — у хоста он тоже стоит
		if absf(float(w.get("hour")) - night_hour) > 0.01:
			w.call("set_hour", night_hour)
	var day: float = 1.0 - float(w.get("night"))
	var cloud: float = w.get("cloud")
	var wind: float = w.get("wind")
	# Рассвет и закат красят свет в просветах и блики на воде
	var golden: float = w.get("golden")
	var sun_tint: Color = w.get("sun_tint")
	for m in _clouds:
		var b: Dictionary = _base[m]
		# Днём тени облаков чёткие; в сплошных тучах их не видно
		var s: float = lerpf(float(b["strength"]), 0.34, day) * (1.0 - cloud * 0.85)
		m.set_shader_parameter("strength", s)
		m.set_shader_parameter("moon_color", NIGHT_MOON.lerp(DAY_SUN, day).lerp(sun_tint, golden))
		m.set_shader_parameter("moon_strength", lerpf(float(b["moon_strength"]), 0.22, day) * (1.0 - cloud * 0.9) * (1.0 - golden * 0.8))
		# Ночью светлое — это огонь, его облако не гасит; днём светло всё
		var lk: Vector2 = b["light_keep"]
		m.set_shader_parameter("light_keep", lk.lerp(Vector2(0.95, 1.4), day))
		# Ночной цветокор — только ночью
		m.set_shader_parameter("grade_amount", float(b["grade_amount"]) * (1.0 - day) * (1.0 - golden * 0.4))
	for m in _fg:
		# Днём свесы и кроны перед камерой светлее и прозрачнее: на рассвете
		# чёрные силуэты читались как пятна-артефакты
		m.set_shader_parameter("darkness", lerpf(float(_base[m]["darkness"]), 1.4, day))
		m.set_shader_parameter("opacity", float(_base[m]["opacity"]) * lerpf(1.0, 0.5, day))
		# Кромка — только лунная: закатная ложилась на дома рыжими ломаными линиями
		m.set_shader_parameter("rim_color", Color(0.2, 0.24, 0.34) * (1.0 - day) * (1.0 - golden))
	# Общий цветокор на рассвете и закате отпускает: иначе вдобавок к
	# приглушённым домам он гасил их почти в черноту
	for m in _grades:
		var b: Dictionary = _base[m]
		m.set_shader_parameter("desaturate", float(b["desaturate"]) * (1.0 - golden * 0.55))
		m.set_shader_parameter("vignette", float(b["vignette"]) * (1.0 - golden * 0.4))
		m.set_shader_parameter("tint", (b["tint"] as Vector3).lerp(Vector3(1.08, 1.02, 0.96), golden))
	for m in _abyss:
		m.set_shader_parameter("floor_light", lerpf(float(_base[m]["floor_light"]), 0.4, day))
	for m in _sheen:
		var b: Dictionary = _base[m]
		m.set_shader_parameter("moon_color", NIGHT_SKY.lerp(DAY_SKY, day).lerp(sun_tint, golden * 0.8))
		m.set_shader_parameter("sheen", float(b["sheen"]) * lerpf(1.0, 0.3, day) * (1.0 - cloud * 0.5))
		m.set_shader_parameter("glint", float(b["glint"]) * (1.0 - cloud * 0.8))
	if is_instance_valid(_water):
		var wc := _water_night * Color.WHITE.lerp(WATER_DAY, day)
		wc.a = _water_night.a
		_water.modulate = wc
	# Ветер погоды: 1 — обычный (ясно), 0.4 туман … 2.2 гроза
	var ws := _wind_base * clampf(wind, 0.3, 2.4)
	for m in _wind:
		m.set_shader_parameter("wind_strength", ws)
	for n in _fg_nodes:
		if is_instance_valid(n):
			n.set("wind_strength", ws)
