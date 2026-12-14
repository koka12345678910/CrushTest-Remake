extends Node
## motion_feel.gd — «вес» в движении героя без новых анимаций: лёгкий наклон
## корпуса в сторону бега, сжатие/растяжение на старте, остановке и
## развороте, пыль из-под ног на рывке с места и на резкой остановке.
## Вешается ребёнком на любого героя (player.gd, character_base.gd).
##
## Масштаб картинки каждый кадр выставляет DepthComponent (этажность), поэтому
## сжатие идёт через его fx_scale, а не прямо в sprite.scale. Наклон — через
## rotation самой картинки (её больше никто не крутит).

const SkidDust := preload("res://VFX/VFX_scene/skid_dust.gd")
const FootProbe := preload("res://Player_scene/foot_probe.gd")
const StepDust := preload("res://VFX/VFX_scene/step_dust.gd")
const SoundBank := preload("res://Levels/sound_bank.gd")

## Наклон корпуса на полном беге, градусы (по горизонтальной составляющей)
@export var max_lean_deg := 4.0
@export var lean_smoothing := 10.0
## Сила сжатия/растяжения (0.07 = на 7%) и как быстро возвращается
@export var squash_amount := 0.07
@export var squash_return := 9.0
## Пыль: старт с места быстрее этого / остановка с этой скорости
## Пыль на рывке с места. У рыцаря своя (player.gd::handle_movement_vfx) —
## ему выключено, чтобы не двоилась
@export var start_dust := true
@export var dust_start_speed := 140.0
@export var dust_stop_speed := 150.0

var _body: CharacterBody2D
var _sprite: Node2D
var _depth: Node
var _squash := 0.0
var _lean := 0.0
var _prev_speed := 0.0
var _prev_dir := Vector2.ZERO
var _dust_cd := 0.0
var _step_anim := &""
var _step_frame := -1
## Подъём кадров ходьбы и бега над линией стойки (пиксели листа): сколько их
## надо опустить, чтобы герой не «всплывал», тронувшись с места
var _base_offset_y := 0.0
var _shift := 0.0
var _prewarm: Array = []      # кадры, ноги на которых ещё не посчитаны
static var _shifts := {}      # "кадры:клип:стойка" -> сдвиг
## Недавний пик скорости: торможение длится несколько кадров, и «резкая
## остановка» — это пик выше dust_stop_speed и затем скорость почти ноль
var _recent_peak := 0.0


func _ready() -> void:
	_body = get_parent() as CharacterBody2D
	if _body == null:
		return
	for c in _body.get_children():
		if c is AnimatedSprite2D:
			_sprite = c
			break
	_depth = _body.get_node_or_null("DepthComponent")
	var a := _sprite as AnimatedSprite2D
	if a and a.sprite_frames:
		_base_offset_y = a.offset.y
		# Ноги на кадрах ходьбы и бега считаются заранее, по кадру за тик —
		# чтобы не было рывка при первом шаге в новую сторону
		for n in a.sprite_frames.get_animation_names():
			if FootProbe.is_loco(n):
				for i in a.sprite_frames.get_frame_count(n):
					_prewarm.append([n, i])


func _physics_process(delta: float) -> void:
	if _body == null or not is_instance_valid(_sprite):
		return
	_dust_cd = maxf(_dust_cd - delta, 0.0)
	var v := _body.velocity
	var speed := v.length()
	var busy: bool = _flag("is_attacking") or _flag("is_rolling") or _flag("is_stunned") \
			or _flag("is_in_shop") or (_body.has_method("is_dead") and _body.is_dead())
	var run_speed: float = _body.get("run_speed") if "run_speed" in _body else 200.0

	if not busy:
		var dir := v / speed if speed > 1.0 else Vector2.ZERO
		# Рывок с места — тянется вверх (растяжение), пыль назад из-под ног
		if _prev_speed < 25.0 and speed > 60.0:
			_squash = -1.0
			if start_dust and (speed > dust_start_speed or _flag("is_running")):
				_dust(-dir, SkidDust.Kind.START, 0.8)
		# Резкая остановка с бега — оседает (сжатие), пыль вперёд по инерции
		elif _prev_speed >= 40.0 and speed < 40.0 and _recent_peak > dust_stop_speed:
			_squash = 1.0
			_dust(_prev_dir, SkidDust.Kind.STOP, _recent_peak / run_speed)
		# Разворот на ходу — короткое сжатие
		elif speed > 80.0 and _prev_speed > 80.0 and dir.dot(_prev_dir) < -0.3:
			_squash = 0.8
		if speed > 1.0:
			_prev_dir = dir

	_prev_speed = speed
	_recent_peak = maxf(speed, _recent_peak - 500.0 * delta)
	if speed < 40.0 and _prev_speed < 40.0:
		_recent_peak = minf(_recent_peak, speed)
	_squash = move_toward(_squash, 0.0, squash_return * delta * maxf(absf(_squash), 0.15))
	var s := _squash * squash_amount
	var fx := Vector2(1.0 + s, 1.0 - s)

	# Наклон — только на беге и в свободном движении
	var target_lean := 0.0
	if not busy and speed > run_speed * 0.55:
		target_lean = clampf(v.x / run_speed, -1.0, 1.0) * deg_to_rad(max_lean_deg)
	_lean = lerpf(_lean, target_lean, minf(lean_smoothing * delta, 1.0))
	_plant_on_ground(delta)
	_handle_steps(speed, busy)

	_sprite.rotation = _lean

	if _depth and "fx_scale" in _depth:
		_depth.fx_scale = fx


## Клипы ходьбы и бега в листах нарисованы выше клипов стойки (до 9 px листа):
## тронувшись, герой приподнимался над землёй вместе с нарисованной тенью.
## Картинка опускается так, чтобы опорная нога вставала на линию стойки того же
## направления
func _plant_on_ground(delta: float) -> void:
	var sprite := _sprite as AnimatedSprite2D
	if sprite == null or sprite.sprite_frames == null:
		return
	var frames := sprite.sprite_frames
	if not _prewarm.is_empty():
		var next: Array = _prewarm.pop_back()
		var t := frames.get_frame_texture(next[0], next[1])
		if t:
			FootProbe.feet(t)
	var target := _ground_shift(frames, String(sprite.animation))
	_shift = lerpf(_shift, target, minf(18.0 * delta, 1.0))
	sprite.offset.y = _base_offset_y + _shift


func _ground_shift(frames: SpriteFrames, anim: String) -> float:
	var sword := "Sword_" if anim.begins_with("Sword_") else ""
	var clip := anim.trim_prefix("Sword_")
	if clip.begins_with("Idle") or not (clip.begins_with("Run_") or clip.begins_with("Walk_")
			or clip.begins_with("Backward") or clip.begins_with("Strafe")):
		return 0.0
	var parts := clip.split("_")
	var dir := "_".join(parts.slice(1))
	if "last_direction" in _body:
		dir = String(_body.get("last_direction"))
	# Удар на бегу стоит на той же высоте, что сам бег: клинок ниже ног сбил бы замер
	if clip.contains("Attack"):
		anim = sword + "Run_" + dir
	var ref := sword + "Idle_" + dir
	if not frames.has_animation(ref) or not frames.has_animation(anim):
		return 0.0
	var key := "%s:%s:%s" % [frames.get_rid().get_id(), anim, ref]
	if not _shifts.has(key):
		var low := -INF
		for i in frames.get_frame_count(anim):
			low = maxf(low, _foot_y(frames.get_frame_texture(anim, i)))
		_shifts[key] = clampf(_foot_y(frames.get_frame_texture(ref, 0)) - low, -3.0, 10.0)
	return _shifts[key]


## Низ фигуры относительно центра кадра, пиксели листа
static func _foot_y(tex: Texture2D) -> float:
	return FootProbe.feet(tex).y - tex.get_height() * 0.5


## Касание земли по кадрам анимации: звук шага и пыль из-под стопы точно в тот
## момент, когда нога на земле — по этому глаз и ухо «приземляют» героя
func _handle_steps(speed: float, busy: bool) -> void:
	var sprite := _sprite as AnimatedSprite2D
	if sprite == null or sprite.sprite_frames == null:
		return
	var anim := sprite.animation
	var frame := sprite.frame
	var prev := _step_frame
	var same := anim == _step_anim
	_step_anim = anim
	_step_frame = frame
	if busy or speed < 30.0 or not same or frame == prev or not sprite.is_visible_in_tree() \
			or not FootProbe.is_loco(anim) or String(anim).contains("Idle"):
		return
	var info := FootProbe.read(sprite)
	if info.is_empty() or (info["strikes"] as Array).is_empty():
		return
	# Кадр касания — между прошлым и нынешним (при низком FPS кадры пропускаются)
	var n := sprite.sprite_frames.get_frame_count(anim)
	var hit := false
	for s in info["strikes"]:
		var d := posmod(int(s) - prev, n)
		if d > 0 and d <= posmod(frame - prev, n):
			hit = true
	if not hit:
		return
	if _body.has_method("play_footstep"):
		_body.call("play_footstep")
	# Пыль — только на бегу: шагом нога ставится мягко
	if speed < 120.0:
		return
	var tex: Texture2D = info["tex"]
	var size := tex.get_size()
	var foot: Vector2 = info["foot"]
	if sprite.flip_h:
		foot.x = size.x - foot.x
	var local := foot + sprite.offset - (size * 0.5 if sprite.centered else Vector2.ZERO)
	var at := sprite.global_transform * local
	StepDust.spawn(_body.get_parent(), at, _body.velocity, SoundBank.surface_at(_body.get_tree(), at))


func _flag(name: String) -> bool:
	return name in _body and bool(_body.get(name))


## Пыль из-под ног (VFX/VFX_scene/skid_dust.gd) — та же, что на развороте.
## dir — куда летит пыль, power — во сколько раз скорость выше бега
func _dust(dir: Vector2, kind: int, power: float) -> void:
	if _dust_cd > 0.0 or dir == Vector2.ZERO:
		return
	_dust_cd = 0.25
	SkidDust.skid(_body.get_tree(), _body.global_position + Vector2(0, 14) + dir * 4.0, dir, kind, power)
