extends Control
## effect_icons.gd — действующие расходники над быстрым слотом (HUD): ряд
## маленьких клеток справа налево. Затемнение сходит сверху вниз по мере того,
## как время уходит, цифра — оставшиеся заряды; в последние секунды клетка
## мигает. Трапеза (хлеб) — та же клетка, но заполняется. Ничего не действует —
## ряда нет. Над рядом — короткий ответ, почему предмет сейчас не применить.

const Clean := preload("res://UI/clean_hud.gd")
const UiSounds := preload("res://UI/ui_sounds.gd")

const CELL := 40.0
const GAP := 6.0
## Правый край ряда и его низ — от нижнего правого угла экрана: ряд стоит над
## клеткой быстрого слота (Inventory/ui/quick_slot_ui.gd)
const RIGHT := 75.0
const BOTTOM := 204.0
const WARN_TIME := 4.0
const MESSAGE_TIME := 1.8

var _effects
var _message: Label
var _message_tween: Tween
var _audio: AudioStreamPlayer
static var _small := {}


func init(system) -> void:
	_effects = system.get_parent().get("effects")
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_message = Clean.label("", 19, Clean.TEXT)
	_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_message.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_message.offset_left = -RIGHT - 460.0
	_message.offset_right = -RIGHT
	_message.offset_top = -BOTTOM - CELL - 38.0
	_message.offset_bottom = -BOTTOM - CELL - 10.0
	_message.modulate.a = 0.0
	add_child(_message)
	_audio = AudioStreamPlayer.new()
	_audio.stream = UiSounds.ERROR
	_audio.volume_db = -6.0
	_audio.bus = UiSounds.bus()
	add_child(_audio)
	system.use_refused.connect(_on_refused)


func _on_refused(_ability, reason: String) -> void:
	_message.text = reason
	_audio.play()
	if _message_tween:
		_message_tween.kill()
	_message.modulate.a = 1.0
	_message_tween = create_tween()
	_message_tween.tween_interval(MESSAGE_TIME)
	_message_tween.tween_property(_message, "modulate:a", 0.0, 0.3)


var _was_empty := true

func _process(_delta: float) -> void:
	if _effects == null:
		return
	var empty: bool = _effects.active.is_empty() and _effects.channel.is_empty()
	if not (empty and _was_empty):
		queue_redraw()
	_was_empty = empty


func _draw() -> void:
	if _effects == null:
		return
	var x := size.x - RIGHT - CELL
	var y := size.y - BOTTOM - CELL
	if not _effects.channel.is_empty():
		var ch: Dictionary = _effects.channel
		_cell(Vector2(x, y), ch["ability"].icon, ch["left"] / ch["time"], 0, 1.0)
		x -= CELL + GAP
	for id in _effects.active:
		var e: Dictionary = _effects.active[id]
		# Короткое (две секунды штрафа от отвара) не мигает — не успеть прочесть
		var a := 1.0
		if e["left"] < WARN_TIME and e["time"] > WARN_TIME * 2.0:
			a = 0.65 + 0.35 * sin(e["left"] * 9.0)
		_cell(Vector2(x, y), e["icon"], 1.0 - e["left"] / e["time"], e["charges"], a)
		x -= CELL + GAP


## gone — какая доля клетки затемнена сверху
func _cell(at: Vector2, icon: Texture2D, gone: float, charges: int, alpha: float) -> void:
	var r := Rect2(at.round(), Vector2(CELL, CELL))
	draw_rect(r, Color(0.02, 0.02, 0.02, 0.72 * alpha))
	if icon:
		draw_texture_rect(_shrink(icon), r.grow(-3.0), false, Color(1, 1, 1, alpha))
	var h := roundf((CELL - 2.0) * clampf(gone, 0.0, 1.0))
	draw_rect(Rect2(r.position + Vector2.ONE, Vector2(CELL - 2.0, h)), Color(0, 0, 0, 0.6 * alpha))
	if h > 0.0:
		draw_line(r.position + Vector2(1, h + 1), r.position + Vector2(CELL - 1, h + 1), Color(Clean.TEXT, 0.35 * alpha), 1.0)
	draw_rect(r.grow(-0.5), Color(Clean.GOLD, 0.55 * alpha), false, 1.0)
	if charges > 0:
		var f := Clean.font()
		var s := str(charges)
		var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
		var p := r.end - Vector2(w + 4.0, 4.0)
		draw_string_outline(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, 5, Color(0, 0, 0, 0.9))
		draw_string(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(Clean.GOLD_HI, alpha))


## Иконки рассчитаны на крупные клетки, без мипмапов — в 34 px рябили бы
static func _shrink(tex: Texture2D) -> Texture2D:
	if _small.has(tex):
		return _small[tex]
	var img := tex.get_image()
	if img == null:
		return tex
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	img = img.get_region(_content(img))
	img.resize(68, 68, Image.INTERPOLATE_LANCZOS)
	_small[tex] = ImageTexture.create_from_image(img)
	return _small[tex]


## Квадрат вокруг самого рисунка: в клетке 40 px поля иконки съели бы половину
static func _content(img: Image) -> Rect2i:
	var lo := img.get_size()
	var hi := Vector2i.ZERO
	for y in range(0, img.get_height(), 2):
		for x in range(0, img.get_width(), 2):
			if img.get_pixel(x, y).a > 0.1:
				lo = Vector2i(mini(lo.x, x), mini(lo.y, y))
				hi = Vector2i(maxi(hi.x, x), maxi(hi.y, y))
	if hi.x <= lo.x or hi.y <= lo.y:
		return Rect2i(Vector2i.ZERO, img.get_size())
	var side := maxi(hi.x - lo.x, hi.y - lo.y) + 4
	return Rect2i((lo + hi) / 2 - Vector2i(side, side) / 2, Vector2i(side, side))
