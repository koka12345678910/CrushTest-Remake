extends CanvasLayer
## death_screen.gd — экран смерти в одиночной игре: «КЛЯТВА НАРУШЕНА».
##
## Зовёт Net (_death_tick), когда свой герой пал, и передаёт, что сделать под
## чёрным экраном (поднять героя у последнего камня клятвы). Ход:
##   1. время замедляется, мир выцветает и темнеет, по краям — кровавая
##      виньетка, звук глохнет (фильтр на шине Master) — death_fx.gdshader;
##   2. проявляется руна клятвы (Отал) — и трескается пополам, глухой удар;
##   3. медленно проявляется надпись, по сторонам расходятся тонкие линии;
##   4. через несколько секунд (или по нажатию, когда надпись уже видна)
##      экран уходит в чёрное, герой встаёт у камня, мир проявляется.
## Кнопок нет: после смерти — сразу к последнему активированному камню.

const FX_SHADER := preload("res://Levels/death/death_fx.gdshader")
const Style := preload("res://Main_Menu/scripts/MenuStyle.gd")
const BOOM := preload("res://Sound/pulse.mp3")

## Тайминги, с (реальное время — от замедления не зависят)
const SLOW_SCALE := 0.3
const DRAIN_TIME := 2.2
const RUNE_AT := 0.9
const CRACK_AT := 1.7
const TITLE_AT := 1.9
const SKIP_AFTER := 3.6
const HOLD_UNTIL := 6.2
const BLACK_TIME := 1.1
const REVEAL_TIME := 1.3
const TITLE_RED := Color(0.62, 0.1, 0.07)

var _busy := false
var _can_skip := false
var _skipped := false
var _on_done: Callable
var _fx: ColorRect
var _fx_mat: ShaderMaterial
var _rune: _Rune
var _title: Label
var _glow: TextureRect
var _lines: Array[TextureRect] = []
var _black: ColorRect
var _audio: AudioStreamPlayer
var _lowpass: AudioEffectLowPassFilter
var _tweens: Array[Tween] = []


static func of(tree: SceneTree) -> CanvasLayer:
	var ds := tree.root.get_node_or_null("DeathScreen") as CanvasLayer
	if ds == null:
		ds = load("res://Levels/death/death_screen.gd").new()
		ds.name = "DeathScreen"
		tree.root.add_child(ds)
	return ds


func is_busy() -> bool:
	return _busy


func _ready() -> void:
	# Над HUD и панелями, под экраном загрузки (SceneLoader, 128)
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()
	visible = false


## Показать смерть. on_done зовётся под полностью чёрным экраном
func play(on_done: Callable) -> void:
	if _busy:
		return
	_busy = true
	_can_skip = false
	_skipped = false
	_on_done = on_done
	visible = true
	_fx_mat.set_shader_parameter("amount", 0.0)
	_fx_mat.set_shader_parameter("band", 0.0)
	_fx_mat.set_shader_parameter("aspect", _aspect())
	_rune.modulate.a = 0.0
	_rune.crack = 0.0
	_title.modulate.a = 0.0
	_title.scale = Vector2(1.08, 1.08)
	_glow.modulate.a = 0.0
	for l in _lines:
		l.modulate.a = 0.0
		l.scale.x = 0.0
	_black.modulate.a = 0.0

	# Время замедляется, мир выцветает, звук глохнет
	_tw().tween_method(func(v: float): Engine.time_scale = v, 1.0, SLOW_SCALE, 0.7) \
		.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
	_tw().tween_method(func(v: float): _fx_mat.set_shader_parameter("amount", v), 0.0, 1.0, DRAIN_TIME) \
		.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
	_muffle(true)

	# Руна клятвы проявляется и трескается
	var t := _tw()
	t.tween_interval(RUNE_AT)
	t.tween_property(_rune, "modulate:a", 1.0, 0.7)
	t.tween_interval(CRACK_AT - RUNE_AT - 0.7)
	t.tween_callback(_crack)
	t.tween_property(_rune, "crack", 1.0, 0.18).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)

	# Надпись, свечение и линии
	var tt := _tw()
	tt.tween_interval(TITLE_AT)
	tt.tween_property(_title, "modulate:a", 1.0, 1.4).set_ease(Tween.EASE_OUT)
	tt.parallel().tween_property(_title, "scale", Vector2.ONE, 2.2).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
	tt.parallel().tween_property(_glow, "modulate:a", 1.0, 1.8)
	tt.parallel().tween_method(func(v: float): _fx_mat.set_shader_parameter("band", v), 0.0, 1.0, 1.6)
	for l in _lines:
		tt.parallel().tween_property(l, "modulate:a", 1.0, 1.2)
		tt.parallel().tween_property(l, "scale:x", 1.0, 1.8).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)

	await _wait(SKIP_AFTER)
	_can_skip = true
	var left := HOLD_UNTIL - SKIP_AFTER
	while left > 0.0 and not _skipped:
		await get_tree().process_frame
		left -= _real_delta()
	_can_skip = false
	await _finish()


func _finish() -> void:
	var b := _tw()
	b.tween_property(_black, "modulate:a", 1.0, BLACK_TIME).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_SINE)
	await b.finished
	for x in _tweens:
		if x.is_valid():
			x.kill()
	_tweens.clear()
	Engine.time_scale = 1.0
	_muffle(false)
	if _on_done.is_valid():
		_on_done.call()
	_fx_mat.set_shader_parameter("amount", 0.0)
	_fx_mat.set_shader_parameter("band", 0.0)
	_rune.modulate.a = 0.0
	_title.modulate.a = 0.0
	_glow.modulate.a = 0.0
	for l in _lines:
		l.modulate.a = 0.0
	# Пара кадров под чёрным: герой встал, камера доехала
	for i in 3:
		await get_tree().process_frame
	var r := _tw()
	r.tween_property(_black, "modulate:a", 0.0, REVEAL_TIME).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
	await r.finished
	_tweens.clear()
	visible = false
	_busy = false


func _input(event: InputEvent) -> void:
	if not _can_skip:
		return
	var pressed: bool = (event is InputEventKey and event.pressed and not event.echo) \
		or (event is InputEventMouseButton and event.pressed) \
		or (event is InputEventJoypadButton and event.pressed)
	if pressed:
		_skipped = true
		get_viewport().set_input_as_handled()


func _crack() -> void:
	_audio.stream = BOOM
	_audio.pitch_scale = 0.42
	_audio.volume_db = -3.0
	_audio.play()
	Juice.shake(4.0)


## Твин в реальном времени (замедление мира его не касается)
func _tw() -> Tween:
	var t := create_tween()
	t.set_ignore_time_scale(true)
	_tweens.append(t)
	return t


func _wait(sec: float) -> void:
	var t := _tw()
	t.tween_interval(sec)
	await t.finished


func _real_delta() -> float:
	return get_process_delta_time() / maxf(Engine.time_scale, 0.001)


func _aspect() -> float:
	var s := get_viewport().get_visible_rect().size
	return s.x / maxf(s.y, 1.0)


## Звук мира глохнет: фильтр низких частот на Master, срез уезжает вниз
func _muffle(on: bool) -> void:
	var bus := AudioServer.get_bus_index(&"Master")
	if on:
		if _lowpass == null:
			_lowpass = AudioEffectLowPassFilter.new()
		_lowpass.cutoff_hz = 20000.0
		if _effect_index(bus) < 0:
			AudioServer.add_bus_effect(bus, _lowpass)
		_tw().tween_property(_lowpass, "cutoff_hz", 650.0, 1.8).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_EXPO)
	else:
		var i := _effect_index(bus)
		if i >= 0:
			AudioServer.remove_bus_effect(bus, i)


func _effect_index(bus: int) -> int:
	if _lowpass == null:
		return -1
	for i in AudioServer.get_bus_effect_count(bus):
		if AudioServer.get_bus_effect(bus, i) == _lowpass:
			return i
	return -1


func _exit_tree() -> void:
	if _busy:
		Engine.time_scale = 1.0
		_muffle(false)


# ── Вёрстка ───────────────────────────────────────────────────────────────────

func _build() -> void:
	_fx = ColorRect.new()
	_fx.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fx_mat = ShaderMaterial.new()
	_fx_mat.shader = FX_SHADER
	_fx.material = _fx_mat
	add_child(_fx)

	var center := Control.new()
	center.set_anchors_preset(Control.PRESET_CENTER)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)

	# Тёмно-красное свечение за надписью
	_glow = TextureRect.new()
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.4, 1.0])
	g.colors = PackedColorArray([Color(0.5, 0.05, 0.03, 0.32), Color(0.4, 0.03, 0.02, 0.12), Color(0.3, 0.0, 0.0, 0.0)])
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	gt.width = 128
	gt.height = 128
	_glow.texture = gt
	_glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_glow.size = Vector2(1100, 260)
	_glow.position = Vector2(-550, -120)
	_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glow.material = add
	center.add_child(_glow)

	_rune = _Rune.new()
	_rune.size = Vector2(64, 92)
	_rune.position = Vector2(-32, -170)
	_rune.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if UiArt.tex("hud/oath_rune") != null:
		_rune.size = Vector2(170, 160)
		_rune.position = Vector2(-85, -236)
	center.add_child(_rune)

	var font := FontVariation.new()
	font.base_font = Style.font()
	font.spacing_glyph = 12
	_title = Label.new()
	_title.text = "КЛЯТВА НАРУШЕНА"
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_title.add_theme_font_override("font", font)
	_title.add_theme_font_size_override("font_size", 78)
	_title.add_theme_color_override("font_color", TITLE_RED)
	_title.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	_title.add_theme_constant_override("shadow_offset_x", 0)
	_title.add_theme_constant_override("shadow_offset_y", 3)
	_title.add_theme_constant_override("shadow_outline_size", 10)
	_title.size = Vector2(1400, 120)
	_title.position = Vector2(-700, -60)
	_title.pivot_offset = _title.size * 0.5
	_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(_title)
	# Под надписью — серо-костяной орнамент с треснувшим узлом
	# (UI/art_v2 hud/oath_broken); проявляется вместе с надписью
	var orn_tex := UiArt.tex("hud/oath_broken")
	if orn_tex != null:
		var orn := TextureRect.new()
		orn.texture = orn_tex
		orn.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		orn.stretch_mode = TextureRect.STRETCH_SCALE
		orn.mouse_filter = Control.MOUSE_FILTER_IGNORE
		orn.size = orn_tex.get_size() * 0.8
		orn.position = Vector2(700.0 - orn.size.x * 0.5, 96.0)
		_title.add_child(orn)

	# Тонкие линии расходятся от центра под надписью
	for side in [-1.0, 1.0]:
		var l := TextureRect.new()
		var lg := Gradient.new()
		lg.offsets = PackedFloat32Array([0.0, 1.0])
		lg.colors = PackedColorArray([Color(0.55, 0.12, 0.08, 0.85), Color(0.55, 0.12, 0.08, 0.0)])
		var lt := GradientTexture2D.new()
		lt.gradient = lg
		lt.width = 256
		lt.height = 1
		lt.fill_from = Vector2(0.0, 0.5) if side > 0.0 else Vector2(1.0, 0.5)
		lt.fill_to = Vector2(1.0, 0.5) if side > 0.0 else Vector2(0.0, 0.5)
		l.texture = lt
		l.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		l.size = Vector2(420, 1)
		l.position = Vector2(24.0 if side > 0.0 else -444.0, 58)
		l.pivot_offset = Vector2(0.0 if side > 0.0 else 420.0, 0.5)
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		center.add_child(l)
		# С нарисованным орнаментом линии не нужны
		l.visible = UiArt.tex("hud/oath_broken") == null
		_lines.append(l)

	_black = ColorRect.new()
	_black.color = Color(0.0, 0.0, 0.0)
	_black.set_anchors_preset(Control.PRESET_FULL_RECT)
	_black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_black)

	_audio = AudioStreamPlayer.new()
	_audio.bus = Style.UiSounds.bus()
	add_child(_audio)


## Руна Отал (ᛟ — наследие, клятва рода): ромб, нижние стороны которого
## перекрещиваются в ноги. crack 0..1 — руна раскалывается по вертикали:
## половины расходятся, в трещине вспыхивает и гаснет красный
class _Rune extends Control:
	const COL := Color(0.72, 0.56, 0.36)
	const SEGS := [
		[Vector2(0.5, 0.0), Vector2(0.92, 0.32)],
		[Vector2(0.5, 0.0), Vector2(0.08, 0.32)],
		[Vector2(0.92, 0.32), Vector2(0.12, 0.98)],
		[Vector2(0.08, 0.32), Vector2(0.88, 0.98)],
	]
	var crack := 0.0:
		set(v):
			crack = v
			queue_redraw()

	func _draw() -> void:
		# Нарисованный камень клятвы (UI/art_v2): целый, с тлеющей золотом
		# руной, перетекает в расколотый надвое — руна гаснет до багровых углей
		var whole := UiArt.tex("hud/oath_rune")
		var broken := UiArt.tex("hud/oath_rune_broken")
		if whole != null and broken != null:
			var r := Rect2(Vector2.ZERO, size)
			if crack < 1.0:
				UiArt.fit(self, "hud/oath_rune", r, Color(1, 1, 1, 1.0 - crack))
			if crack > 0.0:
				var shake := Vector2(sin(crack * 40.0) * 3.0 * (1.0 - crack), 0.0)
				UiArt.fit(self, "hud/oath_rune_broken", Rect2(shake, size), Color(1, 1, 1, crack))
			return
		var s := size
		var w := 4.0
		var cx := 0.5 * s.x
		var shift := 5.0 * crack
		for seg in SEGS:
			var a: Vector2 = seg[0] * s
			var b: Vector2 = seg[1] * s
			# Режем отрезок по линии трещины x = cx
			var parts := []
			if (a.x - cx) * (b.x - cx) < 0.0:
				var m := a.lerp(b, (cx - a.x) / (b.x - a.x))
				parts = [[a, m], [m, b]]
			else:
				parts = [[a, b]]
			for p in parts:
				var mid: Vector2 = (p[0] + p[1]) * 0.5
				var off := Vector2(-shift, shift * 0.4) if mid.x < cx else Vector2(shift, -shift * 0.25)
				draw_line(p[0] + off, p[1] + off, Color(0, 0, 0, 0.7), w + 4.0, true)
				draw_line(p[0] + off, p[1] + off, COL, w, true)
		if crack > 0.0:
			# Зигзаг трещины: ярко в миг раскола, потом тлеет
			var pts := PackedVector2Array()
			var n := 7
			for i in n + 1:
				var y := float(i) / n * s.y
				pts.append(Vector2(cx + (4.0 if i % 2 == 0 else -4.0) * crack, y))
			var glow := Color(0.9, 0.18, 0.08, 0.9 * (1.0 - crack * 0.55))
			draw_polyline(pts, glow, 2.0, true)
