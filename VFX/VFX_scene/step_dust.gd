extends Node2D
## step_dust.gd — след шага: маленький клуб пыли из-под стопы и отпечаток на
## мягкой земле (на воде — брызги). Один узел рисует всё сам в _draw и исчезает:
## без частиц и новых материалов, шаги идут по три в секунду.
##   StepDust.spawn(parent, стопа_в_мире, направление_бега, поверхность)

const SkidDust := preload("res://VFX/VFX_scene/skid_dust.gd")

## Под персонажами и предметами, над землёй и тенями
const Z := -12
const PUFF_LIFE := 0.5
const PRINT_LIFE := 1.8
const GROUND_SQUASH := 0.58

var _t := 0.0
var _life := PUFF_LIFE
var _color := Color(0.66, 0.57, 0.45, 0.55)
var _print := false
var _water := false
var _dir := Vector2.RIGHT
## [смещение, скорость, размер, вариант клуба]
var _puffs: Array = []


static func spawn(parent: Node, at: Vector2, dir: Vector2, surface: String) -> void:
	if parent == null:
		return
	var n := (load("res://VFX/VFX_scene/step_dust.gd") as GDScript).new() as Node2D
	n._setup(dir, surface)
	parent.add_child(n)
	n.global_position = at


func _setup(dir: Vector2, surface: String) -> void:
	z_as_relative = false
	z_index = Z
	_dir = dir.normalized() if dir.length() > 0.1 else Vector2.RIGHT
	match surface:
		"stone":
			_color = Color(0.62, 0.6, 0.57, 0.45)
		"wood":
			_color = Color(0.55, 0.47, 0.37, 0.32)
		"water":
			_color = Color(0.62, 0.72, 0.8, 0.6)
			_water = true
		_:
			_print = true
	_life = PRINT_LIFE if _print else PUFF_LIFE
	for i in 3:
		var back := -_dir.rotated(randf_range(-0.9, 0.9)) * randf_range(16.0, 34.0)
		back.y = back.y * GROUND_SQUASH - randf_range(5.0, 12.0)
		_puffs.append([Vector2(randf_range(-4.0, 4.0), randf_range(-1.0, 2.0)), back,
				randf_range(15.0, 22.0), randi() % SkidDust.PUFF_VARIANTS])


func _process(delta: float) -> void:
	_t += delta
	if _t >= _life:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	if _print:
		var a := 0.5 * (1.0 - smoothstep(0.35, 1.0, _t / PRINT_LIFE))
		draw_set_transform(Vector2.ZERO, _dir.angle(), Vector2(1.0, 0.55))
		draw_circle(Vector2.ZERO, 5.0, Color(0.03, 0.022, 0.016, a))
		draw_set_transform(Vector2.ZERO)
	var k := _t / PUFF_LIFE
	if k >= 1.0:
		return
	var tex := SkidDust.puff()
	var fade := 1.0 - smoothstep(0.25, 1.0, k)
	for p in _puffs:
		var vel: Vector2 = p[1]
		var pos: Vector2 = p[0] + vel * (_t - 0.6 * _t * _t / PUFF_LIFE)
		if _water:
			draw_circle(pos + Vector2(0, -30.0 * _t + 90.0 * _t * _t), 1.4, Color(_color, _color.a * fade))
		var s: float = p[2] * (0.6 + 1.1 * k)
		draw_texture_rect_region(tex, Rect2(pos - Vector2(s, s * 0.75) * 0.5, Vector2(s, s * 0.75)),
				Rect2(p[3] * SkidDust.PUFF_SIZE, 0, SkidDust.PUFF_SIZE, SkidDust.PUFF_SIZE),
				Color(_color, _color.a * fade))
