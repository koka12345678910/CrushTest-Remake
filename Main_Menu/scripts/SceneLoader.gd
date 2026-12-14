extends CanvasLayer
## SceneLoader.gd (автозагрузка)
## Плавный переход между сценами через экран загрузки.
##
## Раньше меню звало change_scene_to_file() — это синхронная загрузка:
## уровень со всеми текстурами грузится прямо в главном потоке, картинка
## замирает на секунду-другую, а потом игра резко "выпрыгивает". Теперь:
##   1. текущая сцена уходит в чёрное, звук сцены плавно гаснет;
##   2. на чёрном проявляется экран загрузки, уровень грузится в фоновом
##      потоке (load_threaded_request) — экран всё это время живой;
##   3. экран гаснет, сцена меняется ПОД чёрным, пара кадров на то, чтобы
##      отработали _ready() и скомпилировались шейдеры (самый заметный
##      рывок первого кадра) — игрок этого не видит;
##   4. новая сцена медленно проявляется из чёрного.
##
## Использование: SceneLoader.change_scene("res://Levels/level_01.tscn")

signal scene_changed

const Style := preload("res://Main_Menu/scripts/MenuStyle.gd")

## Арты экрана загрузки: каждый — слои сзади вперёд (одного размера, как
## слои фона меню). Один слой — просто картинка. Берётся случайный; новый арт —
## добавить сюда ещё один массив
const ARTS := [
	[preload("res://Main_Menu/art/loading/oath_stone.webp")],
	[preload("res://Main_Menu/art/loading/temple.webp")],
	[preload("res://Main_Menu/art/loading/campfire.webp")],
]
## Резкость, объём и глубина арта (картинка растягивается и без него мылится).
## Арт стоит неподвижно: медленный наезд масштабировал его на доли пикселя,
## и картинка дрожала
const ART_SHADER := preload("res://Main_Menu/assets/shaders/loading_art.gdshader")
## Высота полосы прогресса и её отступ от нижнего края, px
const BAR_H := 3.0
const BAR_BOTTOM := 46.0
## Затемнение по краям кадра и сверху (0..1)
const EDGE_DARK := 0.5
const TOP_DARK := 0.55

# Тайминги перехода (секунды)
const FADE_OUT_TIME := 1.1       # уходящая сцена гаснет в чёрное
const CONTENT_IN_TIME := 0.9     # экран загрузки проявляется из чёрного
const CONTENT_OUT_TIME := 0.9    # и уходит в чёрное
const BLACK_HOLD := 0.25         # короткая пауза на чёрном между ними
const REVEAL_TIME := 1.8         # новая сцена проявляется из чёрного
# Даже если уровень уже в кэше и грузится мгновенно, экран не должен
# мелькнуть на долю секунды — это выглядит как глюк, а не как загрузка
const MIN_SHOW_TIME := 2.4
# Новая сцена создаётся ПОД экраном загрузки и «продышивается» до ровных
# кадров: _ready() уровня, сборка эффектов (Immersion), компиляция шейдеров —
# всё это рывки первых кадров. Раньше было 4 кадра под чёрным, и рывки
# попадали прямо на проявление. Ждём, пока кадры не дольше STABLE_MS идут
# подряд STABLE_TIME секунд (по времени, не по числу кадров: при 140 fps
# дюжина кадров — 0.08 с, и отложенная инициализация уровня дёргала уже
# на проявлении), но не дольше SETTLE_MAX секунд
const SETTLE_MIN_FRAMES := 6
const STABLE_TIME := 0.6
const STABLE_MS := 45.0
const SETTLE_MAX := 3.5
# Весь звук игры глохнет вместе с картинкой и плавно возвращается с новой
# сценой (усилитель на шине Master, громкость в настройках не трогается)
const MUTE_DB := -60.0
# Полоса догоняет реальный прогресс плавно, не скачками (доля в секунду)
const BAR_SPEED := 0.9

const BG_COLOR := Color(0.008, 0.008, 0.008)
const GOLD := Style.GOLD
const GOLD_BRIGHT := Style.GOLD_HI
const TEXT_COLOR := Style.TEXT
const TEXT_DIM_COLOR := Style.TEXT_DIM

const TIPS := [
	"Четвёртый удар серии — с разворота: он задевает всех врагов вокруг.",
	"Вовремя парированный удар открывает врага для ответа.",
	"Перекат проносит сквозь врагов — но не сквозь стены.",
	"Отдай кровь Руне Жертвы — и боги забудут, что твои силы на перезарядке.",
	"Благословение Бальдра может однажды спасти от смертельного удара.",
	"Под взором Одина время замедляется — и отмеченные уже не встают.",
	"Кровь Фенрира делает тебя несокрушимым и злее с каждой секундой.",
	"Выносливость — это жизнь. Выдохшийся воин — мёртвый воин.",
	"Заметивший тебя враг не забудет. Бей первым.",
	"У камня клятвы можно отдохнуть: здоровье вернётся, но враги воскреснут.",
]

var _busy := false
var _black: ColorRect
var _content: Control
var _art: Control
var _art_layers: Array[TextureRect] = []
var _bar: Control
var _bar_fill: ColorRect
var _bar_tip: TextureRect
var _loading_label: Label
var _tip_label: Label
var _time := 0.0
var _shown_progress := 0.0
var _target_progress := 0.0


func _ready() -> void:
	# Поверх всего: HUD, меню, панели настроек
	layer = 128
	# Экран должен жить и тогда, когда дерево на паузе (например, выход
	# в меню из паузы)
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()
	visible = false
	_prewarm.call_deferred()


## Первый показ экрана загрузки компилировал его шейдеры прямо на
## проявлении — рывок. При старте игры он один раз рисуется невидимым
## (почти нулевая прозрачность), пока никакого перехода нет
func _prewarm() -> void:
	if _busy:
		return
	_pick_art()
	_black.modulate.a = 0.0
	_content.modulate.a = 0.004
	visible = true
	for i in 3:
		await get_tree().process_frame
	if not _busy:
		visible = false
		_content.modulate.a = 0.0


func is_busy() -> bool:
	return _busy


## Куда поставить героя на новой сцене (имя узла), когда переход — это выход
## с карты на карту; забирает Levels/player_spawner.gd
var entry := ""


func change_scene(path: String, to_entry := "") -> void:
	if _busy:
		return
	_busy = true
	entry = to_entry
	var tree := get_tree()
	# Пока идёт переход, клики и клавиши не должны доходить до меню —
	# иначе можно успеть нажать вторую кнопку под затемнением
	tree.root.gui_disable_input = true

	visible = true
	_black.modulate.a = 0.0
	_content.modulate.a = 0.0
	_audio_fade(MUTE_DB, FADE_OUT_TIME)
	await _fade(_black, 1.0, FADE_OUT_TIME, Tween.EASE_IN_OUT)

	# Экран загрузки проявляется после короткой паузы на чёрном (без неё смена
	# картинок читалась как рывок). Загрузка стартует, когда он уже проявился:
	# часть работы загрузчик делает в главном потоке, и его рывки попадали
	# прямо на проявление — на неподвижной картинке их не видно
	_tip_label.text = TIPS[randi() % TIPS.size()]
	_pick_art()
	_shown_progress = 0.0
	_target_progress = 0.0
	_update_bar()
	var started := Time.get_ticks_msec()
	await _wait(BLACK_HOLD)
	await _fade(_content, 1.0, CONTENT_IN_TIME, Tween.EASE_OUT)

	var err := ResourceLoader.load_threaded_request(path)
	if err != OK:
		push_error("SceneLoader: не удалось начать загрузку %s (%s)" % [path, error_string(err)])
		tree.change_scene_to_file(path)
		await _finish(tree)
		return

	# Ждём фоновый поток. Реальный прогресс Godot отдаёт рывками, поэтому
	# полоса только "целится" в него, а сама едет плавно в _process()
	var progress := []
	while true:
		var status := ResourceLoader.load_threaded_get_status(path, progress)
		if status == ResourceLoader.THREAD_LOAD_LOADED:
			break
		if status != ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			push_error("SceneLoader: загрузка %s провалилась" % path)
			break
		if not progress.is_empty():
			_target_progress = maxf(_target_progress, float(progress[0]))
		await tree.process_frame

	_target_progress = 1.0
	while _shown_progress < 1.0 or Time.get_ticks_msec() - started < MIN_SHOW_TIME * 1000.0:
		await tree.process_frame

	var packed := ResourceLoader.load_threaded_get(path) as PackedScene
	# Сцена меняется под экраном загрузки (он неподвижен — мгновенный рывок
	# создания уровня на нём не заметен)
	if packed:
		tree.change_scene_to_packed(packed)
	else:
		tree.change_scene_to_file(path)
	await _finish(tree)


## Сцена уже сменена: ждём ровных кадров, экран загрузки уходит в чёрное,
## новая сцена проявляется вместе со звуком
func _finish(tree: SceneTree) -> void:
	await _settle(tree)
	if _content.modulate.a > 0.0:
		await _fade(_content, 0.0, CONTENT_OUT_TIME, Tween.EASE_IN_OUT)
	await _wait(BLACK_HOLD)
	tree.root.gui_disable_input = false
	scene_changed.emit()
	_audio_fade(0.0, REVEAL_TIME * 1.3)
	await _fade(_black, 0.0, REVEAL_TIME, Tween.EASE_IN_OUT)
	visible = false
	_busy = false


## Ждём, пока новая сцена «продышится»: STABLE_TIME секунд ровных кадров
## подряд (реальное время между кадрами, не delta — та при рывке урезается)
func _settle(tree: SceneTree) -> void:
	# Новая сцена встаёт в дерево в конце кадра смены — этот кадр (создание
	# уровня, его _ready, сборка эффектов) самый долгий, на слабом ноутбуке —
	# секунды. Отсчёт SETTLE_MAX — после него, иначе он съедал весь лимит
	await tree.process_frame
	var start := Time.get_ticks_msec()
	var last := Time.get_ticks_usec()
	var frames := 0
	var stable_ms := 0.0
	while true:
		await tree.process_frame
		var now := Time.get_ticks_usec()
		var ms := (now - last) / 1000.0
		last = now
		frames += 1
		stable_ms = stable_ms + ms if ms <= STABLE_MS else 0.0
		if frames >= SETTLE_MIN_FRAMES and stable_ms >= STABLE_TIME * 1000.0:
			break
		if Time.get_ticks_msec() - start > SETTLE_MAX * 1000.0:
			break


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec, true, false, true).timeout


func _fade(node: CanvasItem, to: float, duration: float, ease_type: Tween.EaseType) -> void:
	var t := create_tween()
	t.tween_property(node, "modulate:a", to, duration)\
		.set_ease(ease_type).set_trans(Tween.TRANS_SINE)
	await t.finished


## Весь звук: усилитель на шине Master (громкость из настроек не трогаем).
## Глушим вместе с картинкой, возвращаем вместе с новой сценой — музыка меню
## не обрывается, а музыка и шум уровня не включаются сразу на полную
var _amp: AudioEffectAmplify
var _amp_tween: Tween

func _audio_fade(to_db: float, duration: float) -> void:
	var bus := AudioServer.get_bus_index(&"Master")
	if _amp == null:
		_amp = AudioEffectAmplify.new()
		_amp.volume_db = 0.0
	var idx := _amp_index(bus)
	if idx < 0:
		AudioServer.add_bus_effect(bus, _amp)
	if _amp_tween and _amp_tween.is_valid():
		_amp_tween.kill()
	_amp_tween = create_tween()
	# Громкость в дБ: плавнее на слух, если ехать по линейной громкости
	var from_lin := db_to_linear(_amp.volume_db)
	var to_lin := db_to_linear(to_db)
	_amp_tween.tween_method(func(v: float): _amp.volume_db = linear_to_db(maxf(v, 0.0001)), from_lin, to_lin, duration)\
		.set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
	if to_db >= 0.0:
		# Вернули — усилитель с шины убираем, чтобы ничего не висело зря
		_amp_tween.tween_callback(func():
			var i := _amp_index(AudioServer.get_bus_index(&"Master"))
			if i >= 0:
				AudioServer.remove_bus_effect(AudioServer.get_bus_index(&"Master"), i))


func _amp_index(bus: int) -> int:
	for i in AudioServer.get_bus_effect_count(bus):
		if AudioServer.get_bus_effect(bus, i) == _amp:
			return i
	return -1


func _process(delta: float) -> void:
	if not visible:
		return
	_time += delta
	_shown_progress = move_toward(_shown_progress, _target_progress, BAR_SPEED * delta)
	_update_bar()
	_loading_label.modulate.a = 0.45 + 0.35 * (0.5 + 0.5 * sin(_time * 2.4))
	# Огонёк на конце полосы мерцает, как уголёк
	_bar_tip.modulate.a = 0.75 + 0.25 * sin(_time * 7.0)


func _update_bar() -> void:
	var w: float = _bar.size.x
	_bar_fill.size = Vector2(w * _shown_progress, BAR_H)
	_bar_tip.position = Vector2(w * _shown_progress - _bar_tip.size.x * 0.5, BAR_H * 0.5 - _bar_tip.size.y * 0.5)
	# В самом начале и в конце огонька не видно — он у края экрана
	_bar_tip.visible = _shown_progress > 0.002


## Случайный арт: слои в TextureRect'ах, лишние прячутся
func _pick_art() -> void:
	var art: Array = ARTS[randi() % ARTS.size()]
	for i in _art_layers.size():
		var r := _art_layers[i]
		r.visible = i < art.size()
		if r.visible:
			r.texture = art[i]


# ── Вёрстка ───────────────────────────────────────────────────────────────────
# Всё кодом, как панели меню (CharacterSelectPanel.gd) — отдельного .tscn нет

func _build() -> void:
	_black = ColorRect.new()
	_black.color = BG_COLOR
	_black.set_anchors_preset(Control.PRESET_FULL_RECT)
	_black.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_black)

	_content = Control.new()
	_content.set_anchors_preset(Control.PRESET_FULL_RECT)
	_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_content)

	# Арт во весь экран (с обрезкой краёв, как cover), слои — для параллакса
	_art = Control.new()
	_art.set_anchors_preset(Control.PRESET_FULL_RECT)
	_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_art.clip_contents = true
	_content.add_child(_art)
	var most := 1
	for a in ARTS:
		most = maxi(most, (a as Array).size())
	for i in most:
		var r := TextureRect.new()
		r.set_anchors_preset(Control.PRESET_FULL_RECT)
		r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		r.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		# Обработка — только у нижнего (непрозрачного) слоя: у верхних слоёв
		# с прозрачностью шейдер затёр бы альфу
		if i == 0:
			var m := ShaderMaterial.new()
			m.shader = ART_SHADER
			r.material = m
		_art.add_child(r)
		_art_layers.append(r)

	# Мягкое затемнение по краям кадра (центр не трогает) и тьма снизу —
	# под совет и полосу
	var vig := TextureRect.new()
	vig.set_anchors_preset(Control.PRESET_FULL_RECT)
	vig.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	vig.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var vg := Gradient.new()
	vg.offsets = PackedFloat32Array([0.0, 0.62, 0.85, 1.0])
	vg.colors = PackedColorArray([Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color(0, 0, 0, EDGE_DARK * 0.55), Color(0, 0, 0, EDGE_DARK)])
	var vt := GradientTexture2D.new()
	vt.gradient = vg
	vt.fill = GradientTexture2D.FILL_RADIAL
	vt.fill_from = Vector2(0.5, 0.5)
	vt.fill_to = Vector2(1.12, 1.12)
	vt.width = 256
	vt.height = 256
	vig.texture = vt
	_content.add_child(vig)
	var bottom := TextureRect.new()
	bottom.set_anchors_preset(Control.PRESET_FULL_RECT)
	bottom.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bg := Gradient.new()
	bg.offsets = PackedFloat32Array([0.0, 0.62, 0.86, 1.0])
	bg.colors = PackedColorArray([Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color(0, 0, 0, 0.6), Color(0, 0, 0, 0.92)])
	var bgt := GradientTexture2D.new()
	bgt.gradient = bg
	bgt.fill_from = Vector2(0.5, 0.0)
	bgt.fill_to = Vector2(0.5, 1.0)
	bgt.width = 4
	bgt.height = 256
	bottom.texture = bgt
	_content.add_child(bottom)
	# Затенение сверху: небо уходит в темноту, взгляд — к центру кадра
	var top := TextureRect.new()
	top.set_anchors_preset(Control.PRESET_FULL_RECT)
	top.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tg2 := Gradient.new()
	tg2.offsets = PackedFloat32Array([0.0, 0.12, 0.34, 1.0])
	tg2.colors = PackedColorArray([Color(0, 0, 0, TOP_DARK), Color(0, 0, 0, TOP_DARK * 0.6), Color(0, 0, 0, 0), Color(0, 0, 0, 0)])
	var tgt2 := GradientTexture2D.new()
	tgt2.gradient = tg2
	tgt2.fill_from = Vector2(0.5, 0.0)
	tgt2.fill_to = Vector2(0.5, 1.0)
	tgt2.width = 4
	tgt2.height = 256
	top.texture = tgt2
	_content.add_child(top)

	var embers := Embers.new()
	embers.set_anchors_preset(Control.PRESET_FULL_RECT)
	embers.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_content.add_child(embers)

	# Полоса прогресса на всю ширину, чуть выше нижнего края: тусклая дорожка,
	# золотая заливка и тёплый огонёк на её конце
	_bar = Control.new()
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_bar.offset_top = -BAR_BOTTOM - BAR_H
	_bar.offset_bottom = -BAR_BOTTOM
	_content.add_child(_bar)

	var track := ColorRect.new()
	track.color = Color(1, 1, 1, 0.07)
	track.set_anchors_preset(Control.PRESET_FULL_RECT)
	track.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar.add_child(track)

	_bar_fill = ColorRect.new()
	_bar_fill.color = GOLD
	_bar_fill.size = Vector2(0.0, BAR_H)
	_bar_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar.add_child(_bar_fill)

	_bar_tip = TextureRect.new()
	var tg := Gradient.new()
	tg.offsets = PackedFloat32Array([0.0, 0.25, 1.0])
	tg.colors = PackedColorArray([Color(1.0, 0.92, 0.7, 1.0), Color(1.0, 0.62, 0.22, 0.45), Color(1.0, 0.45, 0.1, 0.0)])
	var tgt := GradientTexture2D.new()
	tgt.gradient = tg
	tgt.fill = GradientTexture2D.FILL_RADIAL
	tgt.fill_from = Vector2(0.5, 0.5)
	tgt.fill_to = Vector2(1.0, 0.5)
	tgt.width = 64
	tgt.height = 64
	_bar_tip.texture = tgt
	_bar_tip.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bar_tip.size = Vector2(54.0, 18.0)
	_bar_tip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_bar_tip.material = add
	_bar.add_child(_bar_tip)

	# Совет — слева над полосой, «ЗАГРУЗКА» — справа
	_tip_label = _make_label("", 22, TEXT_COLOR)
	_tip_label.add_theme_font_override("font", Style.italic_font())
	_tip_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_tip_label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_tip_label.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_tip_label.offset_left = 64.0
	_tip_label.offset_right = -360.0
	_tip_label.offset_top = -BAR_BOTTOM - 96.0
	_tip_label.offset_bottom = -BAR_BOTTOM - 18.0
	_tip_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tip_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	_tip_label.add_theme_constant_override("shadow_offset_y", 2)
	_content.add_child(_tip_label)

	_loading_label = _make_label("ЗАГРУЗКА", 18, TEXT_DIM_COLOR)
	_loading_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_loading_label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_loading_label.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_loading_label.offset_left = -320.0
	_loading_label.offset_right = -64.0
	_loading_label.offset_top = -BAR_BOTTOM - 62.0
	_loading_label.offset_bottom = -BAR_BOTTOM - 18.0
	_content.add_child(_loading_label)


func _make_label(text: String, font_size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", Style.caps_font())
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	return l


## Угольки, медленно поднимающиеся со дна экрана. Рисуем руками, а не
## частицами: GPUParticles на CanvasLayer поверх смены сцены ведут себя
## капризно, а тут их всего несколько десятков
class Embers extends Control:
	const COUNT := 45
	var _parts := []

	func _ready() -> void:
		for i in COUNT:
			_parts.append(_spawn(true))

	func _spawn(anywhere: bool) -> Dictionary:
		var s := get_viewport_rect().size
		return {
			"pos": Vector2(randf() * s.x, (randf() if anywhere else 1.0) * s.y + 10.0),
			"speed": randf_range(18.0, 55.0),
			"drift": randf_range(0.4, 1.4),
			"phase": randf() * TAU,
			"radius": randf_range(1.0, 2.6),
			"life": randf_range(0.35, 1.0),
		}

	func _process(delta: float) -> void:
		if not is_visible_in_tree():
			return
		var s := get_viewport_rect().size
		for i in _parts.size():
			var p: Dictionary = _parts[i]
			p.phase += delta * p.drift
			p.pos += Vector2(sin(p.phase) * 12.0, -p.speed) * delta
			if p.pos.y < -10.0 or p.pos.x < -20.0 or p.pos.x > s.x + 20.0:
				_parts[i] = _spawn(false)
		queue_redraw()

	func _draw() -> void:
		var s := get_viewport_rect().size
		for p in _parts:
			# Ближе к верху уголёк остывает и тает
			var fade: float = clampf(p.pos.y / s.y, 0.0, 1.0)
			var flicker: float = 0.6 + 0.4 * sin(p.phase * 5.0)
			var a: float = fade * flicker * p.life
			draw_circle(p.pos, p.radius * 2.6, Color(1.0, 0.45, 0.1, a * 0.12))
			draw_circle(p.pos, p.radius, Color(1.0, 0.72, 0.3, a * 0.85))
