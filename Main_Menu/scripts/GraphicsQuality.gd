extends Node
## GraphicsQuality.gd — качество графики (автозагрузка).
##
## Четыре уровня: 0 НИЗКОЕ, 1 СРЕДНЕЕ, 2 ВЫСОКОЕ, 3 МАКСИМУМ (как задумано).
## Режим «АВТО» (по умолчанию) подбирает уровень сам:
##   1. при первом запуске на устройстве — по видеокарте и памяти;
##   2. в игре — по реальной частоте кадров: если на уровне карты долго
##      не держится плавность, качество снижается на ступень (и сразу
##      применяется); если запас большой — изредка поднимается обратно, но не
##      выше ступени, с которой уже приходилось снижать.
## Всё хранится в user://settings.cfg ОТДЕЛЬНО ДЛЯ КАЖДОГО УСТРОЙСТВА
## (раздел graphics_<id>, id — видеокарта + процессор): на ноутбуке и на
## мощном ПК у одной и той же копии игры свои настройки.
##
## Эффекты спрашивают нужное через has_fx() / value() и слушают
## quality_changed — часть меняется на лету, часть (то, что строится при
## входе на карту) — при следующем входе на уровень.

signal quality_changed(level: int)

const CONFIG_PATH := "user://settings.cfg"
const NAMES := ["НИЗКОЕ", "СРЕДНЕЕ", "ВЫСОКОЕ", "МАКСИМУМ"]
const LOW := 0
const MEDIUM := 1
const HIGH := 2
const ULTRA := 3

## Что включено на каком уровне (минимальный уровень эффекта). Ключи —
## имена эффектов, которые спрашивают сцены (has_fx)
const FX_MIN := {
	# Immersion (reference_map_level/scripts/immersion.gd)
	"fire": LOW,            # живой огонь: пламя есть всегда, детали — value()
	"fire_haze": HIGH,      # марево над огнём (копия экрана)
	"grade": MEDIUM,        # общий цветокор карты: приглушённые цвета, виньетка (~3 мс)
	"hero_light": LOW,      # светотень героя от огня (дёшево, рисованные тени)
	"enemy_light": LOW,     # враги в свете карты: светотень, тени, сглаживание
	"shadows": LOW,         # узел теней строится всегда; сколько огней — shadow_lights
	"normals": HIGH,        # рельеф HD-арта под светом
	"silhouette": LOW,      # силуэт героя за домами (геймплей — всегда)
	"moon": LOW,
	"moon_rays": MEDIUM,
	"foreground": HIGH,     # свесы крыш и кроны на переднем плане (+140 вызовов отрисовки)
	"canopy": MEDIUM,       # тень и пятна света под кронами
	"clouds": LOW,          # тени облаков + ночной цветокор (без них ночь не та)
	"wind": LOW,
	"mist": MEDIUM,
	"fog_lit": MEDIUM,      # приземный туман светится от ламп (на НИЗКОМ — без света, это ~2 мс)
	"smoke": LOW,
	"ground_blend_small": MEDIUM, # стык мелких предметов с землёй (дома и стены — всегда)
	"sun_shadows": LOW,     # тени домов и деревьев от солнца (разрешение — sun_shadow_res)
	"sun_glow": LOW,        # сияние рассвета и заката (один проход без копии экрана)
	"depth": MEDIUM,
	"critters": MEDIUM,
	"response": LOW,
	"weather": LOW,
}
## Числовые параметры по уровням [НИЗКОЕ, СРЕДНЕЕ, ВЫСОКОЕ, МАКСИМУМ]
const VALUES := {
	# Сколько ближайших огней отбрасывают тень от стен на землю
	"shadow_lights": [0, 2, 3, 5],
	# Разрешение маски солнечных теней относительно кадра
	"sun_shadow_res": [0.35, 0.5, 0.5, 0.65],
	# Доля частиц огня (искры, угли, пепел, дым)
	"particles": [0.35, 0.6, 0.85, 1.0],
	# Сколько ближайших горящих домов дают тень на героя (у всех 45 сразу
	# было ~18 мс кадра на слабом ноутбуке)
	"house_fire_shadows": [0, 1, 2, 3],
	# Сколько ближайших к центру кадра ламп светят одновременно (light_budget.gd):
	# на встроенной видеокарте каждая лишняя лампа в кадре — ~0.6 мс. На НИЗКОМ
	# при «авариях» (LOW_EXTRA_LIGHTS) ещё меньше
	"max_lights": [6, 9, 14, 64],
}

## Разрешение, в котором рисуется кадр уровня (доля от окна). Картинка
## растягивается на всё окно, координаты, мышь и интерфейс не меняются — свет и
## тени те же, только чуть мягче. На встроенной видеокарте это главный рычаг:
## стоимость кадра почти пропорциональна числу пикселей (1080p → ~1190×670 даёт
## 28 → ~12 мс на площади Хольмвика). Меню и экраны вне уровня — всегда 1.0
const RENDER_SCALE := [0.62, 0.8, 1.0, 1.0]
## «Аварийные» ступени НИЗКОГО, если и на нём не держится плавность (авто):
## ещё мельче кадр, меньше ламп и упрощённая земля
const LOW_EXTRA_SCALE := [1.0, 0.87, 0.75]
const LOW_EXTRA_LIGHTS := [6, 5, 4]

## Режим: true — авто, false — выбранный руками уровень
var auto := true
## Уровень, выбранный руками
var manual_level := ULTRA
## Уровень, подобранный автоматически для этого устройства
var auto_level := -1
## Выше этой ступени авто не поднимается (с неё уже приходилось снижать)
var auto_ceiling := ULTRA
## Аварийная ступень внутри НИЗКОГО: 0..2 (см. LOW_EXTRA_*)
var auto_extra := 0
## Чёткость, выбранная ползунком в настройках: доля разрешения окна, в которой
## рисуется уровень. < 0 — не трогали, берётся из уровня качества
const SHARPNESS_MIN := 0.5
var sharpness := -1.0
## Что сейчас стоит у корневого окна (чтобы не дёргать рендер зря)
var _applied_scale := 1.0
var _applied_win := Vector2i.ZERO
var _scale_check := 0.0
var device_id := ""
var device_name := ""

# ── автоподбор по частоте кадров ──
## Окно замера, с
const WINDOW_S := 4.0
## После смены сцены / уровня замеры не считаются (загрузка, прогрев шейдеров)
const SETTLE_S := 6.0
var _settle := SETTLE_S
var _acc_t := 0.0
var _acc_frames := 0
var _acc_gpu := 0.0
var _slow_windows := 0
var _fast_windows := 0
var _scene: Node = null
var last_fps := 0.0
var last_gpu_ms := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	device_name = "%s / %s" % [RenderingServer.get_video_adapter_name(), OS.get_processor_name()]
	device_id = device_name.md5_text().substr(0, 12)
	_load()
	if auto_level < 0:
		auto_level = guess_level()
		_save()
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	# Окно поменяло размер (полный экран, перетаскивание) — Godot сбросил размер
	# кадра, ставим наш снова
	get_window().size_changed.connect(_on_window_resized)


## Текущий уровень 0..3
func level() -> int:
	return auto_level if auto else manual_level


## Аварийная ступень НИЗКОГО (только в авто на самом низком уровне)
func extra() -> int:
	# Игрок выбрал чёткость сам — ради FPS его картинку не трогаем
	return clampi(auto_extra, 0, LOW_EXTRA_SCALE.size() - 1) if auto and level() == LOW and sharpness < 0.0 else 0


## Принудительные значения эффектов (для замеров и отладки): имя -> bool
var fx_override := {}

func has_fx(fx: String) -> bool:
	if fx_override.has(fx):
		return bool(fx_override[fx])
	# Полное смешение плиток земли: упрощается только на аварийных ступенях
	if fx == "full_ground":
		return extra() == 0
	return level() >= int(FX_MIN.get(fx, LOW))


func value(key: String) -> float:
	if key == "max_lights" and level() == LOW:
		return float(LOW_EXTRA_LIGHTS[extra()])
	var arr: Array = VALUES[key]
	return float(arr[clampi(level(), 0, arr.size() - 1)])


## Доля разрешения окна, в которой рисуется кадр уровня
func render_scale() -> float:
	if sharpness >= 0.0:
		return sharpness
	var s: float = RENDER_SCALE[clampi(level(), LOW, ULTRA)]
	if level() == LOW:
		s *= float(LOW_EXTRA_SCALE[extra()])
	return s


## Ставит размер кадра корневого окна: в окне экрана остаётся то же изображение,
## только растянутое (билинейно). Логические координаты (камера, мышь, интерфейс,
## размеры Control) не меняются: подменяются лишь размер буфера и общий
## множитель холста на стороне RenderingServer
func apply_render_scale(force := false) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var tree := get_tree()
	var sc := tree.current_scene if tree else null
	var want := render_scale() if (sc != null and _is_level(sc)) else 1.0
	var win := get_window().size
	if not force and is_equal_approx(want, _applied_scale) and win == _applied_win:
		return
	var vp := get_window()
	var rid := vp.get_viewport_rid()
	if want >= 0.999:
		if _applied_scale < 0.999 or force:
			RenderingServer.viewport_set_size(rid, win.x, win.y)
			RenderingServer.viewport_set_global_canvas_transform(rid, vp.get_final_transform())
	else:
		RenderingServer.viewport_set_size(rid, maxi(int(round(win.x * want)), 64), maxi(int(round(win.y * want)), 64))
		RenderingServer.viewport_set_global_canvas_transform(rid, Transform2D.IDENTITY.scaled(Vector2(want, want)) * vp.get_final_transform())
	_applied_scale = want
	_applied_win = win


func _on_window_resized() -> void:
	# Окно уже пересчитало свой кадр — перекрываем после него
	call_deferred("_reapply_scale")

func _reapply_scale() -> void:
	_applied_win = Vector2i.ZERO
	apply_render_scale(true)


## Выбор в настройках: -1 — авто, 0..3 — уровень
func set_mode(mode: int) -> void:
	var before := level()
	var before_extra := extra()
	if mode < 0:
		if not auto:
			# Снова авто: подбор начинается с догадки по железу заново
			auto_ceiling = ULTRA
			auto_extra = 0
			auto_level = guess_level()
		auto = true
	else:
		auto = false
		manual_level = clampi(mode, LOW, ULTRA)
	_save()
	_reset_window()
	apply_render_scale()
	if level() != before or extra() != before_extra:
		quality_changed.emit(level())


## Ползунок «Чёткость»; отрицательное значение — вернуть «по уровню качества»
func set_sharpness(v: float) -> void:
	var before_extra := extra()
	sharpness = -1.0 if v < 0.0 else clampf(v, SHARPNESS_MIN, 1.0)
	_save()
	_reset_window()
	apply_render_scale()
	if extra() != before_extra:
		quality_changed.emit(level())


func mode() -> int:
	return -1 if auto else manual_level


## Первая догадка по железу. Встроенная видеокарта Intel UHD/HD — НИЗКОЕ,
## Iris Xe и встроенные AMD — СРЕДНЕЕ, дискретная — МАКСИМУМ; мало памяти
## (видеопамять у встроенной общая с системой) — не выше СРЕДНЕГО
func guess_level() -> int:
	var name := RenderingServer.get_video_adapter_name().to_lower()
	var t := RenderingServer.get_video_adapter_type()
	var lv := HIGH
	if t == RenderingDevice.DEVICE_TYPE_DISCRETE_GPU:
		lv = ULTRA
	elif t == RenderingDevice.DEVICE_TYPE_INTEGRATED_GPU:
		lv = MEDIUM
	if name.contains("uhd") or name.contains("hd graphics") or name.contains("intel(r) graphics"):
		lv = LOW
	elif name.contains("iris") or name.contains("radeon(tm) graphics") or name.contains("vega"):
		lv = mini(lv, MEDIUM)
	if t == RenderingDevice.DEVICE_TYPE_CPU or t == RenderingDevice.DEVICE_TYPE_VIRTUAL_GPU:
		lv = LOW
	var mem: Dictionary = OS.get_memory_info()
	var phys := float(mem.get("physical", 0))
	if phys > 0.0 and phys < 9.0e9:
		lv = mini(lv, MEDIUM)
	return lv


# ── хранение (свой раздел на каждое устройство) ──

func _section() -> String:
	return "graphics_" + device_id


func _load() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(CONFIG_PATH) != OK:
		return
	var s := _section()
	auto = cfg.get_value(s, "auto", auto)
	manual_level = clampi(cfg.get_value(s, "manual_level", manual_level), LOW, ULTRA)
	auto_level = cfg.get_value(s, "auto_level", auto_level)
	auto_ceiling = clampi(cfg.get_value(s, "auto_ceiling", auto_ceiling), LOW, ULTRA)
	auto_extra = clampi(int(cfg.get_value(s, "auto_extra", auto_extra)), 0, LOW_EXTRA_SCALE.size() - 1)
	sharpness = float(cfg.get_value(s, "sharpness", sharpness))
	if sharpness >= 0.0:
		sharpness = clampf(sharpness, SHARPNESS_MIN, 1.0)


## Пишет только свой раздел: остальное (звук, другие устройства) не трогает
func _save() -> void:
	# Консольные запуски (инструменты, проверки) — не устройство игрока
	if DisplayServer.get_name() == "headless":
		return
	var cfg := ConfigFile.new()
	cfg.load(CONFIG_PATH)
	var s := _section()
	cfg.set_value(s, "device", device_name)
	cfg.set_value(s, "auto", auto)
	cfg.set_value(s, "manual_level", manual_level)
	cfg.set_value(s, "auto_level", auto_level)
	cfg.set_value(s, "auto_ceiling", auto_ceiling)
	cfg.set_value(s, "auto_extra", auto_extra)
	cfg.set_value(s, "sharpness", sharpness)
	cfg.save(CONFIG_PATH)


# ── автоподбор ──

func _reset_window() -> void:
	_acc_t = 0.0
	_acc_frames = 0
	_acc_gpu = 0.0


func _process(delta: float) -> void:
	var tree := get_tree()
	var sc := tree.current_scene
	# Разрешение кадра: сменилась сцена или раз в полсекунды (герой на уровне
	# появляется не сразу)
	_scale_check -= delta
	if sc != _scene or _scale_check <= 0.0:
		_scale_check = 0.5
		apply_render_scale()
	if not auto:
		return
	if sc != _scene:
		_scene = sc
		_settle = SETTLE_S
		_slow_windows = 0
		_fast_windows = 0
		_reset_window()
	# Меряем только на уровнях (там, где есть герой), не на паузе и не в
	# свёрнутом / неактивном окне (там Windows сам режет кадры)
	if sc == null or tree.paused or not _is_level(sc) or not get_window().has_focus():
		_reset_window()
		return
	if _settle > 0.0:
		_settle -= delta
		return
	# Рывок загрузки (> 0.25 с) не считается
	if delta > 0.25:
		return
	_acc_t += delta
	_acc_frames += 1
	_acc_gpu += RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid())
	if _acc_t < WINDOW_S:
		return
	last_fps = _acc_frames / _acc_t
	last_gpu_ms = _acc_gpu / maxf(_acc_frames, 1)
	_reset_window()
	_judge()


func _is_level(sc: Node) -> bool:
	return sc.get_node_or_null("Objects/PlayerSpawn") != null or sc.find_child("PlayerSpawn", false, false) != null \
		or not get_tree().get_nodes_in_group("player").is_empty()


## Цель — частота монитора, но не выше 60 (vsync держит 60, больше не нужно)
func _target_fps() -> float:
	var hz := DisplayServer.screen_get_refresh_rate()
	if hz <= 0.0:
		hz = 60.0
	return minf(hz, 60.0)


func _judge() -> void:
	var target := _target_fps()
	var budget_ms := 1000.0 / target
	var lv := auto_level
	if last_fps < target * 0.5:
		# Совсем плохо (< 30) — сразу ступень вниз
		_slow_windows = 2
	elif last_fps < target * 0.82:
		_slow_windows += 1
	else:
		_slow_windows = 0
	# Большой запас видеокарты и кадры ровные — можно попробовать выше.
	# Из аварийной ступени выходим уже при небольшом запасе: она мылит картинку
	var headroom := 0.75 if auto_extra > 0 else 0.4
	if last_fps >= target * 0.95 and last_gpu_ms > 0.0 and last_gpu_ms < budget_ms * headroom:
		_fast_windows += 1
	else:
		_fast_windows = 0
	var ex := auto_extra
	if _slow_windows >= 2 and lv > LOW:
		auto_level = lv - 1
		auto_ceiling = auto_level
		_slow_windows = 0
		_settle = 3.0
		print("[GraphicsQuality] %.0f FPS — качество снижено: %s" % [last_fps, NAMES[auto_level]])
	elif _slow_windows >= 2 and lv == LOW and sharpness < 0.0 and last_fps < target * 0.6 and auto_extra < LOW_EXTRA_SCALE.size() - 1:
		# Только когда совсем тяжело (< 36 FPS): 45–50 FPS чёткими лучше, чем 60 мыльными
		# Ниже НИЗКОГО нет — мельчим кадр, гасим лампы, упрощаем землю
		auto_extra += 1
		_slow_windows = 0
		_settle = 3.0
		print("[GraphicsQuality] %.0f FPS на НИЗКОМ — аварийная ступень %d (кадр %.0f%%)" % [last_fps, auto_extra, render_scale() * 100.0])
	elif _fast_windows >= 8 and lv == LOW and auto_extra > 0:
		auto_extra -= 1
		_fast_windows = 0
		_settle = 3.0
		print("[GraphicsQuality] запас (%.1f мс GPU) — аварийная ступень %d" % [last_gpu_ms, auto_extra])
	elif _fast_windows >= 8 and lv < auto_ceiling:
		auto_level = lv + 1
		_fast_windows = 0
		_settle = 3.0
		print("[GraphicsQuality] запас (%.1f мс GPU) — качество повышено: %s" % [last_gpu_ms, NAMES[auto_level]])
	if auto_level != lv or auto_extra != ex:
		_save()
		apply_render_scale()
		quality_changed.emit(auto_level)
