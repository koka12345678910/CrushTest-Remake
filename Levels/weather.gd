extends Node
## weather.gd — автозагрузка "Weather": время суток и погода уровня.
##
## Сутки идут по кругу: рассвет → утро → день → закат → сумерки → ночь →
## рассвет. Вид каждого часа задан опорными точками (KEYS) — цвет мира
## (CanvasModulate "NightModulate"), свет сквозь облака (узел Moonlight: ночью
## это луна, днём солнце), рассеянный свет неба (DirectionalLight2D), косые
## лучи (группа moon_rays) и цветокор (AtmosphereGrade). Между точками всё
## перетекает плавно (smoothstep), без скачков.
##
## Погода: ясно, пасмурно, туман, дождь, гроза — БЕЗ снега. Каждая держится
## несколько минут, потом медленно перетекает в соседнюю (из ясного неба сразу
## в ливень не бывает: ясно → пасмурно → дождь → гроза и обратно). Погода —
## это несколько чисел 0..1 (облачность, дождь, сила дождя, туман, гроза,
## ветер), и уже по ним работают существующие системы:
##   - Levels/rain_system.gd       — дождь (amount — доля, intensity — сила);
##   - Levels/level_music_manager.gd — звук дождя (rain_db());
##   - Levels/directional_light_2d.gd — молнии и гром только в грозу (storm);
##   - Levels/rain_splash_spawner.gd — старые всплески-спрайты;
##   - Levels/props/fire_flicker.gd — костры ярче ночью, слабее днём (fire_scale);
##   - Levels/loot/loot_item.gd, VFX/VFX_scene/gold_wisp.gd — компенсация
##     цвета мира (ambient_comp()), теперь живая: цвет мира меняется весь день.
## Туман — свой слой (Shaders/weather_fog.gdshader), создаётся здесь.
##
## Работает только на уровнях, где у корня есть CanvasModulate "NightModulate"
## (кладбище; в меню ничего не делает). На паузе (инвентарь, панель находки)
## время и погода стоят — у автозагрузки обычный режим обработки.

enum Kind { CLEAR, CLOUDY, FOG, RAIN, STORM }

# ── Время суток ──────────────────────────────────────────────────────
## Сколько РЕАЛЬНЫХ минут идут одни игровые сутки целиком. 18 минут — час
## игры за 45 секунд: свет заметно меняется, но без суеты
@export var day_length_minutes := 18.0
## С какого часа (0..24) начинается игра: 20 — закат, следом наступит ночь
@export_range(0.0, 24.0) var start_hour := 20.0
## Остановить время (для отладки и скриншотов): свет застынет на текущем часе
@export var time_frozen := false

# ── Погода ───────────────────────────────────────────────────────────
## С какой погоды начинается игра
@export var start_weather: Kind = Kind.RAIN
## Сколько реальных минут держится одна погода (случайно между min и max)
@export var weather_hold_min_minutes := 3.0
@export var weather_hold_max_minutes := 6.0
## За сколько реальных секунд одна погода перетекает в другую: дождь
## нарастает, облака сгущаются, туман наползает — всё за это время
@export var weather_transition_seconds := 60.0
## Насколько слабее костры и факелы днём (1 — как ночью, 0 — гаснут совсем)
@export_range(0.0, 1.0) var fire_day_scale := 0.35

## Отладка: ускорить и сутки, и погоду (1 — обычная скорость)
@export var debug_speed := 1.0

## Опорные точки суток. h — час; ambient — цвет мира (CanvasModulate);
## sun/sun_e — свет сквозь облака (ночью луна) и его сила; sky/sky_e —
## рассеянный свет неба; rays/rays_k — цвет и доля косых лучей; night —
## насколько сейчас ночь (костры, ореол героя); gold — сияние рассвета и
## заката (reference_map scripts/sun_glow.gd); mist — утренняя дымка;
## остальное — цветокор. Ночь (21.2..4.5) — прежние значения уровня
const KEYS := [
	{h = 0.0, ambient = Color(0.325, 0.365, 0.39), sun = Color(0.6, 0.72, 0.95), sun_e = 0.3,
		sky = Color(0.55, 0.65, 0.8), sky_e = 0.08, rays = Color(0.66, 0.78, 0.95), rays_k = 1.0, night = 1.0,
		desat = 0.3, contrast = 1.1, tint = Color(0.82, 0.9, 0.95), vignette = 0.55, gold = 0.0, mist = 0.0},
	{h = 4.5, ambient = Color(0.325, 0.365, 0.39), sun = Color(0.6, 0.72, 0.95), sun_e = 0.3,
		sky = Color(0.55, 0.65, 0.8), sky_e = 0.08, rays = Color(0.66, 0.78, 0.95), rays_k = 1.0, night = 1.0,
		desat = 0.3, contrast = 1.1, tint = Color(0.82, 0.9, 0.95), vignette = 0.55, gold = 0.0, mist = 0.15},
	# Синий час перед рассветом
	{h = 5.3, ambient = Color(0.42, 0.42, 0.6), sun = Color(0.66, 0.6, 0.95), sun_e = 0.26,
		sky = Color(0.55, 0.55, 0.9), sky_e = 0.08, rays = Color(0.72, 0.66, 0.95), rays_k = 0.7, night = 0.75,
		desat = 0.16, contrast = 1.1, tint = Color(0.86, 0.85, 1.0), vignette = 0.48, gold = 0.3, mist = 0.4},
	# Рассвет: розово-золотой, солнце у самой земли
	{h = 6.3, ambient = Color(0.74, 0.62, 0.68), sun = Color(1.0, 0.6, 0.44), sun_e = 0.2,
		sky = Color(1.0, 0.66, 0.62), sky_e = 0.07, rays = Color(1.0, 0.7, 0.52), rays_k = 1.5, night = 0.1,
		desat = 0.14, contrast = 1.03, tint = Color(0.95, 0.86, 0.96), vignette = 0.38, gold = 1.0, mist = 0.4},
	# Золотое утро
	{h = 7.4, ambient = Color(0.76, 0.67, 0.62), sun = Color(1.0, 0.8, 0.54), sun_e = 0.2,
		sky = Color(1.0, 0.84, 0.66), sky_e = 0.08, rays = Color(1.0, 0.82, 0.56), rays_k = 1.2, night = 0.1,
		desat = 0.13, contrast = 1.08, tint = Color(0.97, 0.93, 0.93), vignette = 0.35, gold = 0.65, mist = 0.18},
	{h = 9.0, ambient = Color(0.82, 0.78, 0.73), sun = Color(1.0, 0.92, 0.78), sun_e = 0.24,
		sky = Color(1.0, 0.94, 0.84), sky_e = 0.11, rays = Color(1.0, 0.92, 0.78), rays_k = 0.5, night = 0.0,
		desat = 0.12, contrast = 1.05, tint = Color(0.96, 0.96, 0.98), vignette = 0.31, gold = 0.1, mist = 0.0},
	# День: самый светлый и нейтральный
	{h = 12.0, ambient = Color(0.86, 0.85, 0.81), sun = Color(1.0, 0.96, 0.86), sun_e = 0.22,
		sky = Color(1.0, 0.97, 0.9), sky_e = 0.12, rays = Color(1.0, 0.97, 0.88), rays_k = 0.3, night = 0.0,
		desat = 0.12, contrast = 1.04, tint = Color(0.97, 0.97, 1.0), vignette = 0.28, gold = 0.0, mist = 0.0},
	{h = 15.5, ambient = Color(0.82, 0.76, 0.68), sun = Color(1.0, 0.9, 0.72), sun_e = 0.24,
		sky = Color(1.0, 0.93, 0.82), sky_e = 0.12, rays = Color(1.0, 0.9, 0.74), rays_k = 0.45, night = 0.0,
		desat = 0.12, contrast = 1.05, tint = Color(0.97, 0.95, 0.95), vignette = 0.3, gold = 0.12, mist = 0.0},
	# Золотой час
	{h = 17.4, ambient = Color(0.78, 0.67, 0.57), sun = Color(1.0, 0.72, 0.38), sun_e = 0.22,
		sky = Color(1.0, 0.76, 0.5), sky_e = 0.08, rays = Color(1.0, 0.74, 0.42), rays_k = 1.3, night = 0.0,
		desat = 0.12, contrast = 1.03, tint = Color(0.97, 0.91, 0.89), vignette = 0.36, gold = 0.75, mist = 0.0},
	# Закат: густой красно-оранжевый
	{h = 18.8, ambient = Color(0.74, 0.57, 0.55), sun = Color(1.0, 0.46, 0.26), sun_e = 0.2,
		sky = Color(1.0, 0.52, 0.32), sky_e = 0.07, rays = Color(1.0, 0.52, 0.32), rays_k = 1.6, night = 0.08,
		desat = 0.13, contrast = 1.04, tint = Color(0.95, 0.83, 0.92), vignette = 0.4, gold = 1.0, mist = 0.0},
	# Вечерняя заря: сиреневое небо, мир гаснет
	{h = 19.9, ambient = Color(0.48, 0.41, 0.6), sun = Color(0.86, 0.54, 0.8), sun_e = 0.28,
		sky = Color(0.7, 0.5, 0.85), sky_e = 0.08, rays = Color(0.86, 0.56, 0.8), rays_k = 0.9, night = 0.7,
		desat = 0.12, contrast = 1.1, tint = Color(0.87, 0.84, 0.99), vignette = 0.5, gold = 0.55, mist = 0.15},
	{h = 21.2, ambient = Color(0.325, 0.365, 0.39), sun = Color(0.6, 0.72, 0.95), sun_e = 0.3,
		sky = Color(0.55, 0.65, 0.8), sky_e = 0.08, rays = Color(0.66, 0.78, 0.95), rays_k = 1.0, night = 1.0,
		desat = 0.3, contrast = 1.1, tint = Color(0.82, 0.9, 0.95), vignette = 0.55, gold = 0.0, mist = 0.0},
	{h = 24.0, ambient = Color(0.325, 0.365, 0.39), sun = Color(0.6, 0.72, 0.95), sun_e = 0.3,
		sky = Color(0.55, 0.65, 0.8), sky_e = 0.08, rays = Color(0.66, 0.78, 0.95), rays_k = 1.0, night = 1.0,
		desat = 0.3, contrast = 1.1, tint = Color(0.82, 0.9, 0.95), vignette = 0.55, gold = 0.0, mist = 0.0},
]

## Восход и заход солнца: между ними тени от солнца, вне — от луны
const SUN_RISE := 5.2
const SUN_SET := 20.1

## Погода как набор чисел. cloud — облачность, rain — есть ли дождь,
## heavy — его сила, fog — туман, storm — гроза (молнии), wind — ветер
const PRESETS := {
	Kind.CLEAR: {cloud = 0.0, rain = 0.0, heavy = 0.45, fog = 0.0, storm = 0.0, wind = 1.0},
	Kind.CLOUDY: {cloud = 0.7, rain = 0.0, heavy = 0.45, fog = 0.0, storm = 0.0, wind = 1.4},
	Kind.FOG: {cloud = 0.45, rain = 0.0, heavy = 0.45, fog = 1.0, storm = 0.0, wind = 0.4},
	Kind.RAIN: {cloud = 0.85, rain = 1.0, heavy = 0.55, fog = 0.15, storm = 0.0, wind = 1.5},
	Kind.STORM: {cloud = 1.0, rain = 1.0, heavy = 0.9, fog = 0.1, storm = 1.0, wind = 2.2},
}

## Куда может перейти погода (вес — насколько вероятно). Резких скачков нет:
## гроза только из дождя, дождь только из пасмурного неба
const NEXT := {
	Kind.CLEAR: {Kind.CLOUDY: 3.0, Kind.FOG: 1.0},
	Kind.CLOUDY: {Kind.CLEAR: 2.0, Kind.RAIN: 3.0, Kind.FOG: 1.0},
	Kind.FOG: {Kind.CLEAR: 2.0, Kind.CLOUDY: 2.0},
	Kind.RAIN: {Kind.CLOUDY: 3.0, Kind.STORM: 2.0},
	Kind.STORM: {Kind.RAIN: 1.0},
}
const PARAMS := ["cloud", "rain", "heavy", "fog", "storm", "wind"]

const FOG_SHADER := preload("res://Shaders/weather_fog.gdshader")
## Туман: ветер (px/с при wind = 1), размер клубов и период шума в клетках
## (тот же PERIOD в шейдере) — сдвиг заворачивается на период без рывка
const FOG_WIND := Vector2(9.0, 2.5)
const FOG_SCALE := 420.0
const FOG_PERIOD := 32.0

## Текущий час 0..24 и погода, к которой сейчас идёт небо
var hour := 0.0
var weather: Kind = Kind.RAIN
## Текущие (плавно меняющиеся) числа погоды — читают другие системы
var cloud := 0.0
var rain := 0.0
var heavy := 0.45
var fog := 0.0
var storm := 0.0
var wind := 1.0
## Насколько сейчас ночь (0 — день, 1 — ночь), с поправкой на тучи
var night := 1.0
## Множитель яркости костров и факелов (fire_flicker.gd)
var fire_scale := 1.0
## Солнце и луна для теней (reference_map scripts/sun_shadows.gd, hero_light.gd):
## shadow_vec — куда на земле уезжает точка на высоте 1 px; sun_shadow — доля
## именно солнечной тени (0 — светит луна); golden — сила рассвета/заката;
## sun_side — с какой стороны солнце (1 — справа, утро); sun_tint — его цвет
var shadow_vec := Vector2(0.5, 0.45)
var shadow_alpha := 0.0
var shadow_color := Color(0.0, 0.01, 0.05)
var sun_shadow := 0.0
var golden := 0.0
var sun_side := 1.0
var sun_tint := Color(1.0, 0.6, 0.35)
## Утренняя дымка у земли (видна как лёгкий туман)
var mist := 0.0

var _active := false
var _scene: Node
var _ambient: CanvasModulate
var _sky_light: DirectionalLight2D
var _moon: Node
var _grade: Node
var _rain_sys: Node
var _fog: Sprite2D
var _fog_mat: ShaderMaterial
var _fog_drift_a := Vector2.ZERO
var _fog_drift_b := Vector2.ZERO
var _from := {}
var _to := {}
var _blend := 1.0
var _hold := 0.0
var _prev_weather: Kind = Kind.RAIN


func _ready() -> void:
	hour = start_hour
	weather = start_weather
	_prev_weather = start_weather
	var p: Dictionary = PRESETS[weather]
	for k in PARAMS:
		set(k, p[k])
	_to = p.duplicate()
	_hold = _hold_time()


func _process(delta: float) -> void:
	var scene := get_tree().current_scene
	if scene != _scene:
		_bind(scene)
	if not _active:
		return
	var dt := delta * debug_speed
	if not time_frozen:
		hour = fposmod(hour + dt * 24.0 / (day_length_minutes * 60.0), 24.0)
	_update_weather(dt)
	# Клубы тумана плывут по ветру; второй слой мельче и медленнее
	var per_a := FOG_PERIOD * FOG_SCALE
	var per_b := per_a * 0.45
	var w := FOG_WIND * wind * delta
	_fog_drift_a = Vector2(fposmod(_fog_drift_a.x + w.x, per_a), fposmod(_fog_drift_a.y + w.y, per_a))
	_fog_drift_b = Vector2(fposmod(_fog_drift_b.x + w.x * 0.55, per_b), fposmod(_fog_drift_b.y + w.y * 0.55, per_b))
	_apply()


## Перейти к погоде kind: плавно (как обычно) или сразу (instant)
func set_weather(kind: Kind, instant := false) -> void:
	_from = {}
	for k in PARAMS:
		_from[k] = get(k)
	_to = PRESETS[kind]
	_prev_weather = weather
	weather = kind
	_blend = 0.0
	_hold = _hold_time()
	if instant:
		_blend = 1.0
		for k in PARAMS:
			set(k, _to[k])
	# Кооп: погоду решает хост — клиентам сразу (Net/net.gd)
	Net.weather_changed(int(kind))


var _net_synced := false

## Кооп, клиент: погода и час от хоста (Net._weather_sync). Первый раз — сразу,
## дальше погода перетекает как обычно, а час подтягивается, если ушёл
func net_sync(h: float, kind: int) -> void:
	if not _net_synced:
		_net_synced = true
		hour = h
		set_weather(kind as Kind, true)
		return
	if kind != int(weather):
		set_weather(kind as Kind)
	if absf(angle_difference(hour / 24.0 * TAU, h / 24.0 * TAU)) > 0.02:
		hour = h


## Идёт ли смена суток и погоды на текущей сцене
func is_active() -> bool:
	return _active


## Поставить час (0..24) — для отладки и будущего сна у костра
func set_hour(h: float) -> void:
	hour = fposmod(h, 24.0)


## "утро", "день", "вечер" или "ночь" — для подсказок и интерфейса
func phase_name() -> String:
	if hour >= 5.0 and hour < 9.0:
		return "утро"
	if hour >= 9.0 and hour < 17.0:
		return "день"
	if hour >= 17.0 and hour < 21.0:
		return "вечер"
	return "ночь"


## Погода словом — для часов в HUD (UI/skill_points_bar.gd). Пока идёт
## переход, до середины показывается прежняя погода, потом новая
func weather_name() -> String:
	var kind := weather if _blend >= 0.5 else _prev_weather
	return ["Ясно", "Пасмурно", "Туман", "Дождь", "Гроза"][kind]


## Обратный множитель цвета мира: светящееся (души, находки) не должно тонуть
## в ночном тоне или съезжать в цвет заката. Без уровня — белый
func ambient_comp() -> Color:
	var c := Color.WHITE
	if _active and is_instance_valid(_ambient):
		c = _ambient.color
	elif is_instance_valid(get_tree().current_scene):
		for ch in get_tree().current_scene.get_children():
			if ch is CanvasModulate and ch.visible:
				c = ch.color
				break
	return Color(1.0 / maxf(c.r, 0.05), 1.0 / maxf(c.g, 0.05), 1.0 / maxf(c.b, 0.05), 1.0)


## Громкость дождя от погоды, дБ (прибавка к громкости из music manager)
func rain_db() -> float:
	if not _active:
		return 0.0
	return linear_to_db(maxf(rain * lerpf(0.55, 1.0, heavy), 0.0001))


func _bind(scene: Node) -> void:
	_scene = scene
	_active = false
	_net_synced = false
	_ambient = null
	_sky_light = null
	_moon = null
	_grade = null
	_rain_sys = null
	_fog = null
	if scene == null:
		return
	_ambient = scene.get_node_or_null("NightModulate") as CanvasModulate
	if _ambient == null:
		return
	_active = true
	for ch in scene.get_children():
		if ch is DirectionalLight2D and _sky_light == null:
			_sky_light = ch
	_moon = scene.get_node_or_null("Moonlight")
	_grade = scene.get_node_or_null("AtmosphereGrade")
	_rain_sys = scene.get_node_or_null("RainSystem")
	for ray in get_tree().get_nodes_in_group("moon_rays"):
		var mat := (ray as CanvasItem).material as ShaderMaterial
		if mat and not ray.has_meta("base_intensity"):
			ray.set_meta("base_intensity", mat.get_shader_parameter("intensity"))
	_make_fog(scene)


func _make_fog(scene: Node) -> void:
	var img := Image.create(1, 1, false, Image.FORMAT_RGBA8)
	img.fill(Color.WHITE)
	_fog = Sprite2D.new()
	_fog.name = "WeatherFog"
	_fog.texture = ImageTexture.create_from_image(img)
	_fog.z_as_relative = false
	_fog.z_index = 83
	_fog_mat = ShaderMaterial.new()
	_fog_mat.shader = FOG_SHADER
	_fog.material = _fog_mat
	# Лампы на туман не светят: иначе на нём проступают прямоугольные тени
	# окклюдеров от неба (DirectionalLight2D). Цвет мира (CanvasModulate) он
	# всё равно получает — ночью тёмный, днём белёсый
	_fog.light_mask = 0
	# Под крышей туман гаснет вместе с дождём (house_interior.gd, группа rain_fx)
	_fog.add_to_group("rain_fx")
	_fog.visible = false
	scene.add_child(_fog)


func _hold_time() -> float:
	return randf_range(weather_hold_min_minutes, weather_hold_max_minutes) * 60.0


func _update_weather(dt: float) -> void:
	if _blend < 1.0:
		_blend = minf(_blend + dt / maxf(weather_transition_seconds, 1.0), 1.0)
		var k := smoothstep(0.0, 1.0, _blend)
		for p in PARAMS:
			set(p, lerpf(_from[p], _to[p], k))
	_hold -= dt
	# В коопе следующую погоду выбирает только хост (у клиентов — net_sync)
	if _hold <= 0.0 and _blend >= 1.0 and not Net.is_client():
		set_weather(_pick_next())


func _pick_next() -> Kind:
	var options: Dictionary = NEXT[weather].duplicate()
	# Туман чаще под утро и ночью
	if options.has(Kind.FOG) and (hour < 9.0 or hour > 20.0):
		options[Kind.FOG] *= 2.0
	var total := 0.0
	for w in options.values():
		total += w
	var r := randf() * total
	for kind in options:
		r -= options[kind]
		if r <= 0.0:
			return kind
	return options.keys()[0]


## Вид текущего часа: опорные точки KEYS, между ними — плавно
func _sample() -> Dictionary:
	var i := 0
	while i < KEYS.size() - 2 and hour >= KEYS[i + 1].h:
		i += 1
	var a: Dictionary = KEYS[i]
	var b: Dictionary = KEYS[i + 1]
	var t := smoothstep(0.0, 1.0, (hour - a.h) / (b.h - a.h))
	var out := {}
	for key in a:
		if a[key] is Color:
			out[key] = (a[key] as Color).lerp(b[key], t)
		else:
			out[key] = lerpf(a[key], b[key], t)
	return out


## Где солнце и какие от него тени. Встаёт справа (тени тянутся влево),
## садится слева; у горизонта тени длинные и сиреневые, в полдень короткие.
## Ночью — слабые лунные тени вниз-вправо; тучи и туман их гасят
func _update_sun(s: Dictionary) -> void:
	golden = float(s.gold) * (1.0 - cloud * 0.75) * (1.0 - fog * 0.4)
	sun_side = 1.0 if hour < 12.0 else -1.0
	sun_tint = s.sun
	if hour > SUN_RISE and hour < SUN_SET:
		var t := (hour - SUN_RISE) / (SUN_SET - SUN_RISE)
		var elev := sin(t * PI)
		var length := clampf(0.55 / maxf(elev, 0.27), 0.55, 1.8)
		var up := smoothstep(SUN_RISE, SUN_RISE + 0.9, hour) * (1.0 - smoothstep(SUN_SET - 0.9, SUN_SET, hour))
		shadow_vec = Vector2(-cos(t * PI) * length + 0.3 * elev, lerpf(0.34, 0.36, elev))
		sun_shadow = up * (1.0 - cloud * 0.8) * (1.0 - fog * 0.6)
		shadow_alpha = lerpf(0.72, 0.6, elev) * sun_shadow
		shadow_color = Color(0.04, 0.015, 0.1).lerp(Color(0.015, 0.025, 0.07), smoothstep(0.2, 0.8, elev))
	else:
		var up := 0.0
		if hour >= SUN_SET:
			up = smoothstep(SUN_SET, SUN_SET + 1.0, hour)
		else:
			up = 1.0 - smoothstep(SUN_RISE - 1.0, SUN_RISE, hour)
		shadow_vec = Vector2(0.5, 0.45)
		sun_shadow = 0.0
		shadow_alpha = 0.3 * up * (1.0 - cloud * 0.75) * (1.0 - fog * 0.6)
		shadow_color = Color(0.0, 0.01, 0.05)


func _apply() -> void:
	var s := _sample()
	_update_sun(s)
	mist = float(s.mist) * 0.38 * (1.0 - cloud * 0.5)
	# Тучи днём заметно гасят мир, ночью — чуть-чуть (там и так темно)
	night = s.night
	var day := 1.0 - night
	var dim := 1.0 - cloud * lerpf(0.08, 0.24, day) - storm * 0.08
	var base_amb: Color = s.ambient
	# Карта может задать свою ночь (мета "night_ambient" у корня сцены):
	# reference_map — глубокая синяя ночь вместо серой кладбищенской
	if is_instance_valid(_scene) and _scene.has_meta("night_ambient"):
		base_amb = base_amb.lerp(_scene.get_meta("night_ambient"), night)
	var ambient: Color = base_amb * dim
	# В тумане цвета серее
	var grey := ambient.get_luminance()
	ambient = ambient.lerp(Color(grey, grey, grey), fog * 0.3)
	ambient.a = 1.0
	_ambient.color = ambient

	var dark := night + day * cloud * 0.35
	fire_scale = lerpf(fire_day_scale, 1.0, clampf(dark, 0.0, 1.0))

	if is_instance_valid(_sky_light):
		_sky_light.color = s.sky
		# directional_light_2d.gd: базовая яркость, к ней прибавляются вспышки
		_sky_light.set("night_energy", s.sky_e * (1.0 - cloud * 0.3))

	# Узел луны карта может создать уже после привязки (reference_map строит
	# его в Immersion кадром позже)
	if not is_instance_valid(_moon) and is_instance_valid(_scene):
		_moon = _scene.get_node_or_null("Moonlight")
	if is_instance_valid(_moon):
		_moon.set("color", s.sun)
		# В тучах прогалин нет — свет сквозь облака почти пропадает
		_moon.set("energy", s.sun_e * (1.0 - cloud * 0.75))
		_moon.set("wind_scale", wind)

	for ray in get_tree().get_nodes_in_group("moon_rays"):
		var mat := (ray as CanvasItem).material as ShaderMaterial
		if mat and ray.has_meta("base_intensity"):
			mat.set_shader_parameter("intensity", float(ray.get_meta("base_intensity")) * s.rays_k * (1.0 - cloud * 0.85))
			mat.set_shader_parameter("ray_color", s.rays)
		# Лучи наклоняются вслед за солнцем
		if ray.has_meta("foot"):
			var t := clampf((hour - SUN_RISE) / (SUN_SET - SUN_RISE), 0.0, 1.0)
			var ang := deg_to_rad(lerpf(-22.0, lerpf(34.0, -34.0, t), sun_shadow))
			var up := Vector2(sin(ang), -cos(ang))
			(ray as Node2D).rotation = ang
			(ray as Node2D).position = (ray.get_meta("foot") as Vector2) + up * float(ray.get_meta("half"))

	if is_instance_valid(_grade):
		_grade.set("desaturation", s.desat + cloud * 0.1 + fog * 0.1)
		_grade.set("contrast", s.contrast - fog * 0.06 - cloud * 0.02)
		_grade.set("shadow_tint", s.tint)
		_grade.set("vignette_strength", s.vignette + storm * 0.08)

	if is_instance_valid(_rain_sys):
		_rain_sys.set("amount", rain)
		_rain_sys.set("intensity", heavy)

	var hero := get_tree().get_first_node_in_group("player")
	if hero:
		# Холодный ореол героя (player_spawner.gd) — ночной, днём не нужен
		var glow := hero.get_node_or_null("PlayerGlow") as PointLight2D
		if glow:
			if not glow.has_meta("base_energy"):
				glow.set_meta("base_energy", glow.energy)
			glow.energy = float(glow.get_meta("base_energy")) * clampf(dark, 0.0, 1.0)
		_update_fog(hero)


func _update_fog(hero: Node) -> void:
	if not is_instance_valid(_fog):
		return
	var haze := maxf(fog, mist)
	_fog.visible = haze > 0.01
	if not _fog.visible:
		return
	var cam := hero.get_node_or_null("Camera2D") as Camera2D
	if cam == null:
		return
	var view := get_viewport().get_visible_rect().size / cam.zoom
	_fog.global_position = cam.get_screen_center_position()
	_fog.scale = view * 1.3
	_fog_mat.set_shader_parameter("density", haze)
	_fog_mat.set_shader_parameter("scale", FOG_SCALE)
	_fog_mat.set_shader_parameter("drift_a", _fog_drift_a)
	_fog_mat.set_shader_parameter("drift_b", _fog_drift_b)
	_fog_mat.set_shader_parameter("cam_pos", _fog.global_position)
	_fog_mat.set_shader_parameter("view_half", view * 0.5)
