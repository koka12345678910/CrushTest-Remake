extends CanvasLayer
## intro_cinematic.gd — вступительный ролик: неподвижные кадры с медленным
## наездом под голос рассказчика. Запускает MainMenu при новой игре, по
## окончании (или пропуске) экран остаётся чёрным и уходит сигнал finished —
## дальше переход делает SceneLoader.
##
## Готовы акты 1 и 2 (кадры 01–06). Новый акт — ещё один элемент в ACTS: своя
## дорожка и свои кадры. Времена кадров — по паузам в самой записи.

signal finished

const Style := preload("res://Main_Menu/scripts/MenuStyle.gd")
const FRAMES := "res://Cinematics/intro/frames/"

## voice — дорожка акта; shots — [кадр, секунда дорожки, на которой он
## появляется, наезд от → до, куда смещается центр кадра за время показа]
const ACTS := [
	{
		"voice": preload("res://Cinematics/intro/voice/act1_ru.ogg"),
		"shots": [
			["01_baldur_blessing.png", 0.0, 1.12, 1.02, Vector2(0.015, -0.02)],
			["02_first_oath.png", 12.6, 1.03, 1.12, Vector2(-0.02, 0.0)],
			["03_blessed_lands.png", 24.8, 1.12, 1.02, Vector2(0.025, 0.01)],
		],
	},
	{	# «Рождение Тёмного Солнца»
		"voice": preload("res://Cinematics/intro/voice/act2_ru.ogg"),
		"shots": [
			["04_black_sun.png", 0.0, 1.02, 1.12, Vector2(0.0, -0.025)],
			["05_dark_sun_order.png", 12.4, 1.12, 1.03, Vector2(0.0, -0.02)],
			["06_war_of_faiths.png", 24.6, 1.03, 1.13, Vector2(0.02, 0.0)],
		],
	},
]

const LEAD_IN := 1.0        # чёрный экран перед голосом
const FADE_IN := 2.0        # первый кадр проступает из темноты
const CROSS := 1.6          # смена кадров
const TAIL := 0.6           # кадр ещё держится после голоса
const FADE_OUT := 1.6
const SKIP_WINDOW := 3.0    # сколько ждём второе нажатие
const INPUT_GRACE := 0.6    # клавиша, которой нажали «Начать путь», не в счёт

## Наезд делается в шейдере по UV: масштабирование самого узла округляется до
## пикселя и картинка мелко дрожит
const SHADER := """
shader_type canvas_item;
uniform float zoom = 1.0;
uniform vec2 shift = vec2(0.0);
void fragment() {
	vec2 uv = (UV - 0.5) / zoom + 0.5 + shift * (1.0 - 1.0 / zoom) * 4.0;
	COLOR = vec4(texture(TEXTURE, clamp(uv, vec2(0.0), vec2(1.0))).rgb, COLOR.a);
}
"""

var _root: Control
var _shots_box: Control
var _black: ColorRect
var _hint: Label
var _voice: AudioStreamPlayer
var _age := 0.0
var _skip_armed := 0.0
var _ending := false
var _mouse_before := Input.MOUSE_MODE_VISIBLE


func _ready() -> void:
	layer = 100          # над меню, под экраном загрузки (128)
	process_mode = Node.PROCESS_MODE_ALWAYS
	_mouse_before = Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN

	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)

	var bg := ColorRect.new()
	bg.color = Color.BLACK
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.modulate.a = 0.0
	_root.add_child(bg)
	create_tween().tween_property(bg, "modulate:a", 1.0, LEAD_IN * 0.7)

	_shots_box = Control.new()
	_shots_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.add_child(_shots_box)

	_black = ColorRect.new()
	_black.color = Color.BLACK
	_black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_black.modulate.a = 0.0
	_root.add_child(_black)

	_hint = Style.label("Нажмите ещё раз, чтобы пропустить", 19, Color(0.86, 0.83, 0.78), true)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_hint.offset_top = -74.0
	_hint.offset_bottom = -34.0
	_hint.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	_hint.add_theme_constant_override("shadow_outline_size", 10)
	_hint.modulate.a = 0.0
	_root.add_child(_hint)

	_voice = AudioStreamPlayer.new()
	add_child(_voice)
	_play.call_deferred()


func _play() -> void:
	for act in ACTS:
		await _wait(LEAD_IN)
		if _ending:
			return
		_voice.stream = act["voice"]
		var length: float = _voice.stream.get_length()
		_voice.play()
		var shots: Array = act["shots"]
		var at := 0.0
		for i in shots.size():
			var start: float = shots[i][1]
			var end: float = shots[i + 1][1] if i + 1 < shots.size() else length + TAIL
			await _wait(start - at)
			if _ending:
				return
			at = start
			_show_shot(shots[i], end - start, FADE_IN if i == 0 else CROSS)
		await _wait(length + TAIL - at)
		if _ending:
			return
	_end()


## Новый кадр проявляется поверх прежнего; прежний убирается, когда закрыт
func _show_shot(shot: Array, duration: float, fade: float) -> void:
	var r := TextureRect.new()
	r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	r.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	r.texture = load(FRAMES + shot[0])
	var shader := Shader.new()
	shader.code = SHADER
	var mat := ShaderMaterial.new()
	mat.shader = shader
	r.material = mat
	r.modulate.a = 0.0
	var older := _shots_box.get_children()
	_shots_box.add_child(r)

	# С запасом на паузу между актами: иначе последний кадр акта замирает
	var move_time := duration + CROSS + LEAD_IN
	var zoom_from: float = shot[2]
	var zoom_to: float = shot[3]
	var drift: Vector2 = shot[4]
	var set_move := func(k: float):
		mat.set_shader_parameter("zoom", lerpf(zoom_from, zoom_to, k))
		mat.set_shader_parameter("shift", drift * (k - 0.5))
	set_move.call(0.0)
	r.create_tween().tween_method(set_move, 0.0, 1.0, move_time)

	var t := r.create_tween()
	t.tween_property(r, "modulate:a", 1.0, fade).set_trans(Tween.TRANS_SINE)
	t.tween_callback(func():
		for o in older:
			if is_instance_valid(o):
				o.queue_free())


func _end() -> void:
	if _ending:
		return
	_ending = true
	var t := create_tween().set_parallel(true)
	t.tween_property(_black, "modulate:a", 1.0, FADE_OUT).set_trans(Tween.TRANS_SINE)
	t.tween_property(_hint, "modulate:a", 0.0, 0.3)
	t.tween_property(_voice, "volume_db", -40.0, FADE_OUT)
	await t.finished
	_voice.stop()
	Input.mouse_mode = _mouse_before
	finished.emit()


func _wait(sec: float) -> void:
	if sec > 0.0:
		await get_tree().create_timer(sec, true, false, true).timeout


func _process(delta: float) -> void:
	_age += delta
	if _skip_armed > 0.0:
		_skip_armed -= delta
		if _skip_armed <= 0.0 and not _ending:
			create_tween().tween_property(_hint, "modulate:a", 0.0, 0.5)


## Ролик забирает весь ввод. Первое нажатие показывает подсказку, второе —
## пропускает: случайная клавиша историю не обрывает
func _input(event: InputEvent) -> void:
	get_viewport().set_input_as_handled()
	var pressed: bool = (event is InputEventKey and event.pressed and not event.echo) \
		or (event is InputEventMouseButton and event.pressed) \
		or (event is InputEventJoypadButton and event.pressed)
	if not pressed or _ending or _age < INPUT_GRACE:
		return
	if _skip_armed > 0.0:
		_end()
		return
	_skip_armed = SKIP_WINDOW
	create_tween().tween_property(_hint, "modulate:a", 0.8, 0.25)
