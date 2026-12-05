extends Node2D
## enemy_vfx.gd — собственные эффекты врагов Ордена (вместо вшитых в листы).
##
## Вшитые в анимации шлейфы и магия вырезаны (tools/build_enemy_anims.gd
## --nofx): они были плоскими пятнами одного цвета, без света и глубины.
## Здесь эффекты рисуются поверх кадров:
##   * ближний бой — след взмаха по НАСТОЯЩЕМУ кончику оружия в кадрах
##     (enemy_feet.json: кончик посчитан для каждого кадра), сглаженный
##     сплайном между кадрами; искры и пыль в момент удара. Копейщик —
##     линии укола, ассасин — теневой отпечаток фигуры в выпаде;
##   * стрелки — вспышка у дула, дым, искры (снаряд рисует enemy_projectile);
##   * маги — заряд на руке/посохе со стягивающимися искрами, печать Тёмного
##     Солнца на земле, выброс при выстреле, взрыв по области; у элементаля —
##     треск разрядов вокруг тела; слабое постоянное свечение в стойке.
## Яркость сдержанная: эффект читается в ночи, но не слепит и не перекрывает
## движение врага (по нему парируют).
##
## Всё привязано к кадру анимации (анимация + номер ячейки листа), а не к
## логике ИИ: у копий врагов в коопе кадры приходят снимками — эффекты
## совпадают у всех игроков.
##
## Подключается сам: human_enemy.gd::_ready -> attach(). Каких врагов
## касается — TYPES (по имени сцены). Босс — без этого модуля (у него свои).

const FEET_JSON := "res://enemy/enemy_feet.json"

## Палитры. Сталь — холодная, в цвет лунной ночи; магия Ордена — тёмный
## пурпур с багровым краем (Тёмное Солнце), у элементаля — фиолетовая
const PAL := {
	"steel": [Color(0.86, 0.9, 1.0), Color(0.42, 0.5, 0.68)],
	"spear": [Color(0.95, 0.88, 0.7), Color(0.55, 0.46, 0.3)],
	"shadow": [Color(0.82, 0.74, 1.0), Color(0.32, 0.18, 0.52)],
	"sun": [Color(1.0, 0.82, 0.92), Color(0.82, 0.24, 0.62), Color(0.5, 0.05, 0.22)],
	"arcane": [Color(0.96, 0.86, 1.0), Color(0.72, 0.32, 1.0), Color(0.32, 0.1, 0.72)],
	"bolt": [Color(0.95, 0.85, 1.0), Color(0.6, 0.32, 0.95), Color(0.25, 0.12, 0.5)],
	"powder": [Color(1.0, 0.86, 0.55), Color(0.95, 0.45, 0.15), Color(0.4, 0.38, 0.36)],
}

## Враги: какой ближний бой, какой выстрел/каст, какой взрыв
const TYPES := {
	"footsoldier": {"melee": "steel", "sparks": true},
	"spearman": {"melee": "spear", "thrust": true, "sparks": true},
	"assassin": {"melee": "shadow", "afterimage": true},
	"shooter": {"muzzle": "bolt", "melee": "steel"},
	"sniper": {"muzzle": "powder", "melee": "steel"},
	"commander": {"cast": "sun", "flame": true, "melee": "dust", "idle_glow": true},
	"caster": {"cast": "sun", "sigil": true, "melee": "sun", "idle_glow": true},
	"arcane": {"cast": "arcane", "arcs": true, "melee": "arcane", "idle_glow": true},
}

const DIRS := {
	"right": 0.0, "down_right": PI * 0.25, "down": PI * 0.5, "down_left": PI * 0.75,
	"left": PI, "up_left": -PI * 0.75, "up": -PI * 0.5, "up_right": -PI * 0.25,
}

static var _feet_db := {}
static var _glow_tex: GradientTexture2D
static var _feet_loaded := false

var enemy: Node2D
var sprite: AnimatedSprite2D
var cfg: Dictionary = {}
var kind := ""

var _top: _Layer           # над врагом, аддитивно (следы, вспышки, искры)
var _ground: _Layer        # на земле, аддитивно (печать, круги)
var _soft: _Layer          # обычное смешивание (дым, пыль, тень-отпечаток)

var _last_key := ""
var _clip := ""
var _clip_start := 0.0
var _trail: Array = []     # [время, кончик, грудь]
var _parts: Array = []     # частицы: {p, v, life, age, size, col, kind, layer}
var _rings: Array = []     # {c, r0, r1, age, life, col, w, layer}
var _ghosts: Array = []    # {tex, xf, rect, age, life}
var _streaks: Array = []   # {a, b, age, life, col}
var _charge := 0.0         # 0..1 — заряд на кончике (маги)
var _charge_pos := Vector2.ZERO
var _sigil := 0.0          # 0..1 — печать на земле
var _sigil_pos := Vector2.ZERO
var _sigil_rot := 0.0
var _arc_t := 0.0
var _arcs: Array = []      # ломаные разрядов
var _idle_t := 0.0
var _time := 0.0
var _released := false     # в этой атаке уже выстрелил (заряд гаснет)


class _Layer:
	extends Node2D
	var fx: Node
	var id := 0
	func _draw() -> void:
		fx.call("_draw_layer", self, id)


## Подключить к врагу (если его тип есть в TYPES)
static func attach(e: Node2D) -> void:
	var id := String(e.scene_file_path).get_file().get_basename()
	if not TYPES.has(id) or e.get_node_or_null("EnemyVFX"):
		return
	var fx: Node2D = load("res://enemy/fx/enemy_vfx.gd").new()
	fx.name = "EnemyVFX"
	fx.kind = id
	fx.cfg = TYPES[id]
	e.add_child(fx)


func _ready() -> void:
	enemy = get_parent() as Node2D
	sprite = enemy.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
	_load_db()
	_top = _make_layer(0, true, false)
	_soft = _make_layer(2, false, false)
	_ground = _make_layer(1, true, true)


func _make_layer(id: int, additive: bool, ground: bool) -> _Layer:
	var l := _Layer.new()
	l.fx = self
	l.id = id
	l.top_level = true
	if additive:
		var m := CanvasItemMaterial.new()
		m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		l.material = m
	if ground:
		# На земле: над кровью и тенями, под персонажами и предметами
		l.z_as_relative = false
		l.z_index = -12
	add_child(l)
	return l


static func _load_db() -> void:
	if _feet_loaded:
		return
	_feet_loaded = true
	if FileAccess.file_exists(FEET_JSON):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(FEET_JSON))
		if parsed is Dictionary:
			for k in parsed:
				_feet_db[k] = PackedInt32Array(parsed[k])
	_glow_tex = GradientTexture2D.new()
	_glow_tex.width = 64
	_glow_tex.height = 64
	_glow_tex.fill = GradientTexture2D.FILL_RADIAL
	_glow_tex.fill_from = Vector2(0.5, 0.5)
	_glow_tex.fill_to = Vector2(0.5, 0.0)
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.25, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.45), Color(1, 1, 1, 0)])
	_glow_tex.gradient = g


# ------------------------------------------------------------------ кадр

func _process(delta: float) -> void:
	_time += delta
	if sprite == null or not is_instance_valid(sprite):
		return
	var dead: bool = enemy.get("is_dead") == true
	var visible_now := sprite.is_visible_in_tree() and not dead
	if visible_now:
		var key := "%s:%d" % [sprite.animation, sprite.frame]
		if key != _last_key:
			_last_key = key
			_on_frame()
		_continuous(delta)
	else:
		_charge = move_toward(_charge, 0.0, delta * 4.0)
		_sigil = move_toward(_sigil, 0.0, delta * 2.0)
	_age(delta)
	var busy := not (_parts.is_empty() and _rings.is_empty() and _ghosts.is_empty() \
			and _streaks.is_empty() and _trail.is_empty()) or _charge > 0.0 or _sigil > 0.0 or not _arcs.is_empty()
	if busy or _was_busy:
		_top.queue_redraw()
		_ground.queue_redraw()
		_soft.queue_redraw()
	_was_busy = busy

var _was_busy := false


## Новый кадр анимации: где мы в клипе, что должно случиться
func _on_frame() -> void:
	var anim := String(sprite.animation)
	var clip := anim.get_slice("_", 0)
	if clip != _clip or sprite.frame == 0:
		_clip = clip
		_clip_start = _time
		_released = false
		_trail.clear()
		if not _is_attack(clip):
			_charge = 0.0
	if not _is_attack(clip):
		return
	var n := sprite.sprite_frames.get_frame_count(sprite.animation)
	var f := sprite.frame
	var pts := _points()
	if pts.is_empty():
		return
	var tip: Vector2 = pts[1]
	var chest: Vector2 = pts[0]
	var feet: Vector2 = pts[2]
	var face := _facing(anim)
	var shot_frames := _frames_of(enemy.get("shots"), clip, n)
	var burst_frames := _frames_of(enemy.get("bursts"), clip, n)
	var impact := _impact_frame(clip, n)

	# Магия: выстрел / взрыв
	if not shot_frames.is_empty() or not burst_frames.is_empty():
		var first: int = (shot_frames + burst_frames).min()
		if f < first:
			_charging(tip, chest, feet, f, first)
		if f in shot_frames:
			_release(tip, chest, face)
		if f in burst_frames:
			var spec: Array = (enemy.get("bursts") as Dictionary)[clip][0]
			_burst(enemy.global_position + face * float(spec[2]), float(spec[1]))
		return
	# Ближний бой: след в окне вокруг удара
	var style := String(cfg.get("melee", ""))
	if style == "":
		return
	if f >= impact - 3 and f <= impact + 1 and style != "dust":
		# Кончик прыгнул (другая часть оружия стала дальней) — след с начала,
		# а не веер через полфигуры
		if not _trail.is_empty() and (_trail[-1][1] as Vector2).distance_to(tip) > 55.0:
			_trail.clear()
		_trail.append([_time, tip, chest])
	if f == impact:
		_impact(style, tip, chest, feet, face)
		if cfg.get("afterimage", false):
			_ghost()
	elif f == impact - 1 and cfg.get("afterimage", false):
		_ghost()


func _is_attack(clip: String) -> bool:
	return clip.begins_with("attack") or clip == "pummel"


## Кадры клипа, на которые приходятся выстрелы/взрывы (доли клипа -> номер)
func _frames_of(dict: Variant, clip: String, n: int) -> Array:
	var out := []
	if dict is Dictionary and (dict as Dictionary).has(clip):
		for spec in (dict as Dictionary)[clip]:
			out.append(clampi(int(floor(float(spec[0]) * n + 0.01)), 0, n - 1))
	return out


func _impact_frame(clip: String, n: int) -> int:
	var fr: Variant = enemy.get("impact_fractions")
	var k := float(enemy.get("attack_impact_fraction")) if enemy.get("attack_impact_fraction") != null else 0.55
	if fr is Dictionary and (fr as Dictionary).has(clip):
		k = float((fr as Dictionary)[clip])
	return clampi(int(floor(k * n + 0.01)), 0, n - 1)


func _facing(anim: String) -> Vector2:
	var i := anim.find("_")
	var dir := anim.substr(i + 1) if i >= 0 else "down"
	return Vector2.from_angle(float(DIRS.get(dir, PI * 0.5)))


## Точки текущего кадра в мире: [грудь, кончик, ноги]
func _points() -> Array:
	var tex := sprite.sprite_frames.get_frame_texture(sprite.animation, sprite.frame)
	var at := tex as AtlasTexture
	if at == null or at.atlas == null:
		return []
	var arr: Variant = _feet_db.get(at.atlas.resource_path)
	if arr == null:
		return []
	var a: PackedInt32Array = arr
	var cols := int(at.atlas.get_width()) / 128
	var idx := (int(at.region.position.y) / 128 * cols + int(at.region.position.x) / 128) * 5
	if idx + 4 >= a.size() or a[idx + 1] < 0:
		return []
	var fx := float(a[idx])
	var fy := float(a[idx + 1])
	var top := float(a[idx + 2])
	var chest := Vector2(fx, fy - (fy - top) * 0.55)
	return [_to_world(tex, chest), _to_world(tex, Vector2(a[idx + 3], a[idx + 4])), _to_world(tex, Vector2(fx, fy))]


func _to_world(tex: Texture2D, texel: Vector2) -> Vector2:
	var size := tex.get_size()
	var pos := -size * 0.5 + sprite.offset if sprite.centered else sprite.offset
	var p := pos + texel
	if sprite.flip_h:
		p.x = pos.x + size.x - texel.x
	return sprite.global_transform * p


# ------------------------------------------------------------------ события

func _impact(style: String, tip: Vector2, chest: Vector2, feet: Vector2, face: Vector2) -> void:
	var out := (tip - chest).normalized() if tip.distance_to(chest) > 2.0 else face
	if style != "dust" and cfg.get("sparks", false):
		var warm := Color(1.0, 0.8, 0.5)
		for i in 6:
			var v := out.rotated(randf_range(-1.1, 1.1)) * randf_range(55.0, 130.0)
			_parts.append({"p": tip, "v": v, "life": randf_range(0.18, 0.32), "age": 0.0,
					"size": 1.0, "col": warm, "kind": "spark", "layer": 0, "drag": 5.0, "g": 160.0})
	if cfg.get("thrust", false):
		var perp := out.orthogonal()
		for i in 3:
			var o := perp * (float(i) - 1.0) * 3.5
			var len := randf_range(16.0, 26.0)
			_streaks.append({"a": tip + o - out * (len + 4.0), "b": tip + o - out * 3.0,
					"age": 0.0, "life": 0.16, "col": PAL["spear"][0]})
		_rings.append({"c": tip, "r0": 1.5, "r1": 8.0, "age": 0.0, "life": 0.18,
				"col": PAL["spear"][0], "w": 1.0, "layer": 0})
	if style in ["sun", "arcane"]:
		# Удар посохом/рукой мага — вспышка магии на кончике
		_rings.append({"c": tip, "r0": 2.0, "r1": 12.0, "age": 0.0, "life": 0.25,
				"col": PAL[style][1], "w": 1.4, "layer": 0})
		_motes(tip, out, PAL[style], 8, 70.0)
	# Пыль из-под ног — у всех: удар с шагом, вес врага
	for i in 4:
		var v := Vector2(randf_range(-1.0, 1.0), randf_range(-0.4, 0.1)).normalized() * randf_range(10.0, 26.0)
		_parts.append({"p": feet + Vector2(randf_range(-6.0, 6.0), randf_range(-1.0, 2.0)), "v": v,
				"life": randf_range(0.45, 0.7), "age": 0.0, "size": randf_range(3.0, 5.0),
				"col": Color(0.42, 0.38, 0.34, 0.32), "kind": "puff", "layer": 2, "drag": 3.0, "g": -6.0})


## Теневой отпечаток фигуры (ассасин): кадр врага тёмно-фиолетовым, тает
func _ghost() -> void:
	var tex := sprite.sprite_frames.get_frame_texture(sprite.animation, sprite.frame)
	if tex == null:
		return
	var size := tex.get_size()
	var rect := Rect2(-size * 0.5 + sprite.offset, size)
	if sprite.flip_h:
		rect = Rect2(rect.position, Vector2(-size.x, size.y))
	_ghosts.append({"tex": tex, "xf": sprite.global_transform, "rect": rect, "age": 0.0, "life": 0.28})


## Заряд перед выстрелом/взрывом: свет на кончике растёт, искры стягиваются
func _charging(tip: Vector2, chest: Vector2, feet: Vector2, f: int, first: int) -> void:
	var cast := String(cfg.get("cast", ""))
	if cast == "":
		return
	_charge = clampf(float(f + 1) / float(maxi(first, 1)), 0.15, 1.0)
	_charge_pos = tip
	if cfg.get("sigil", false):
		_sigil_pos = feet
	var pal: Array = PAL[cast]
	for i in 2:
		var a := randf() * TAU
		var r := randf_range(12.0, 20.0)
		var from := tip + Vector2.from_angle(a) * r
		_parts.append({"p": from, "v": (tip - from) * 4.0, "life": 0.22, "age": 0.0, "size": 1.0,
				"col": pal[1], "kind": "mote", "layer": 0, "drag": 0.0, "g": 0.0})
	if cfg.get("flame", false):
		# Командир: языки пламени над рукой
		for i in 2:
			_parts.append({"p": tip + Vector2(randf_range(-2.0, 2.0), 0), "v": Vector2(randf_range(-6.0, 6.0), randf_range(-38.0, -22.0)),
					"life": randf_range(0.25, 0.4), "age": 0.0, "size": randf_range(1.5, 2.6),
					"col": pal[1], "kind": "flame", "layer": 0, "drag": 1.0, "g": -20.0})


## Выстрел: у стрелков — дуло, у магов — выброс заряда
func _release(tip: Vector2, chest: Vector2, face: Vector2) -> void:
	var out := (tip - chest).normalized() if tip.distance_to(chest) > 4.0 else face
	var muzzle := String(cfg.get("muzzle", ""))
	if muzzle == "powder":
		_flash(tip, out, PAL["powder"], 15.0)
		for i in 4:
			_parts.append({"p": tip, "v": out.rotated(randf_range(-0.5, 0.5)) * randf_range(90.0, 170.0),
					"life": randf_range(0.15, 0.28), "age": 0.0, "size": 1.0, "col": PAL["powder"][0],
					"kind": "spark", "layer": 0, "drag": 6.0, "g": 120.0})
		_smoke(tip, out, 4, PAL["powder"][2])
	elif muzzle == "bolt":
		_flash(tip, out, PAL["bolt"], 9.0)
		_motes(tip, out, PAL["bolt"], 5, 45.0)
		_smoke(tip, out, 2, Color(0.4, 0.34, 0.48))
	var cast := String(cfg.get("cast", ""))
	if cast != "":
		var pal: Array = PAL[cast]
		_rings.append({"c": tip, "r0": 2.0, "r1": 11.0, "age": 0.0, "life": 0.22, "col": pal[1], "w": 1.2, "layer": 0})
		_motes(tip, out, pal, 7, 60.0)
		_charge = 0.35
		_released = true
		if cfg.get("sigil", false):
			_sigil = maxf(_sigil, 1.0)


## Взрыв по области (маг, элементаль)
func _burst(center: Vector2, radius: float) -> void:
	var pal: Array = PAL[String(cfg.get("cast", "sun"))]
	_rings.append({"c": center, "r0": radius * 0.2, "r1": radius, "age": 0.0, "life": 0.42, "col": pal[1], "w": 2.0, "layer": 1})
	_rings.append({"c": center, "r0": radius * 0.1, "r1": radius * 0.75, "age": 0.0, "life": 0.3, "col": pal[0], "w": 1.0, "layer": 1})
	for i in 14:
		var a := TAU * i / 14.0 + randf_range(-0.1, 0.1)
		var d := Vector2.from_angle(a)
		_streaks.append({"a": center + d * radius * 0.25, "b": center + d * radius * randf_range(0.7, 0.95),
				"age": 0.0, "life": randf_range(0.22, 0.32), "col": pal[1]})
	_motes(center, Vector2.ZERO, pal, 16, radius * 2.2)
	_charge = 0.0
	_released = true
	if cfg.get("sigil", false):
		_sigil = 1.0


func _flash(p: Vector2, dir: Vector2, pal: Array, size: float) -> void:
	_parts.append({"p": p + dir * size * 0.35, "v": Vector2.ZERO, "life": 0.09, "age": 0.0, "size": size,
			"col": pal[1], "kind": "flash", "layer": 0, "drag": 0.0, "g": 0.0, "dir": dir})


func _motes(p: Vector2, dir: Vector2, pal: Array, n: int, speed: float) -> void:
	for i in n:
		var d := dir.rotated(randf_range(-0.9, 0.9)) if dir != Vector2.ZERO else Vector2.from_angle(randf() * TAU)
		_parts.append({"p": p, "v": d * randf_range(speed * 0.4, speed), "life": randf_range(0.25, 0.45), "age": 0.0,
				"size": randf_range(0.8, 1.4), "col": pal[1] if randf() < 0.7 else pal[0], "kind": "mote",
				"layer": 0, "drag": 3.5, "g": -10.0})


func _smoke(p: Vector2, dir: Vector2, n: int, col: Color) -> void:
	for i in n:
		_parts.append({"p": p + dir * randf_range(2.0, 6.0), "v": dir * randf_range(8.0, 20.0) + Vector2(0, -randf_range(6.0, 14.0)),
				"life": randf_range(0.7, 1.1), "age": 0.0, "size": randf_range(2.5, 4.0),
				"col": Color(col.r, col.g, col.b, 0.28), "kind": "puff", "layer": 2, "drag": 1.5, "g": -8.0})


# ------------------------------------------------------------------ постоянное

func _continuous(delta: float) -> void:
	var attacking := _is_attack(_clip)
	# Заряд гаснет вне атаки и после выстрела; печать держится, пока маг
	# заряжает, потом тает
	if not attacking or _released:
		_charge = move_toward(_charge, 0.0, delta * 2.5)
	if attacking and not _released and cfg.get("sigil", false) and _charge > 0.0:
		_sigil = move_toward(_sigil, 1.0, delta * 3.0)
	else:
		_sigil = move_toward(_sigil, 0.0, delta * 1.2)
	_sigil_rot += delta * 0.6
	# Разряды вокруг элементаля, пока он заряжает удар
	if cfg.get("arcs", false):
		_arc_t -= delta
		if _arc_t <= 0.0:
			_arc_t = 0.06
			_arcs.clear()
			if _charge > 0.1:
				for i in 2:
					var a := _charge_pos
					var b := a + Vector2.from_angle(randf() * TAU) * randf_range(8.0, 16.0)
					_arcs.append(_jag(a, b))
	# Слабое свечение в стойке: редкие искры у руки/посоха
	if cfg.get("idle_glow", false) and not attacking:
		_idle_t -= delta
		if _idle_t <= 0.0:
			_idle_t = randf_range(0.35, 0.6)
			var pts := _points()
			if not pts.is_empty():
				var pal: Array = PAL[String(cfg.get("cast", "sun"))]
				_parts.append({"p": (pts[1] as Vector2) + Vector2(randf_range(-2, 2), randf_range(-2, 2)),
						"v": Vector2(randf_range(-4.0, 4.0), randf_range(-14.0, -8.0)), "life": randf_range(0.6, 0.9),
						"age": 0.0, "size": 0.9, "col": pal[1], "kind": "mote", "layer": 0, "drag": 0.5, "g": -4.0})


func _jag(a: Vector2, b: Vector2) -> PackedVector2Array:
	var pts := PackedVector2Array([a])
	var n := 4
	var perp := (b - a).orthogonal().normalized()
	for i in range(1, n):
		pts.append(a.lerp(b, float(i) / n) + perp * randf_range(-3.0, 3.0))
	pts.append(b)
	return pts


func _age(delta: float) -> void:
	var keep := []
	for p in _parts:
		p["age"] += delta
		if p["age"] >= p["life"]:
			continue
		var v: Vector2 = p["v"]
		v *= maxf(0.0, 1.0 - float(p["drag"]) * delta)
		v.y += float(p["g"]) * delta
		p["v"] = v
		p["p"] = (p["p"] as Vector2) + v * delta
		keep.append(p)
	_parts = keep
	_rings = _aged(_rings, delta)
	_ghosts = _aged(_ghosts, delta)
	_streaks = _aged(_streaks, delta)
	# След живёт TRAIL_LIFE после последнего кадра
	var tr := []
	for t in _trail:
		if _time - float(t[0]) < TRAIL_LIFE:
			tr.append(t)
	_trail = tr
	if _parts.size() > 160:
		_parts = _parts.slice(_parts.size() - 160)

const TRAIL_LIFE := 0.2


func _aged(list: Array, delta: float) -> Array:
	var out := []
	for e in list:
		e["age"] += delta
		if e["age"] < e["life"]:
			out.append(e)
	return out


# ------------------------------------------------------------------ рисование

func _draw_layer(l: CanvasItem, id: int) -> void:
	match id:
		0:
			_draw_trail(l)
			_draw_charge(l)
			for s in _streaks:
				var k := 1.0 - float(s["age"]) / float(s["life"])
				var c: Color = s["col"]
				l.draw_line(s["a"], s["b"], Color(c, 0.38 * k), 1.0)
			for a in _arcs:
				var pal: Array = PAL[String(cfg.get("cast", "arcane"))]
				l.draw_polyline(a, Color(pal[1], 0.5), 1.6)
				l.draw_polyline(a, Color(pal[0], 0.7), 0.7)
			_draw_rings(l, 0)
			_draw_parts(l, 0)
		1:
			_draw_sigil(l)
			_draw_rings(l, 1)
		2:
			for g in _ghosts:
				var k := 1.0 - float(g["age"]) / float(g["life"])
				l.draw_set_transform_matrix(g["xf"])
				l.draw_texture_rect(g["tex"], g["rect"], false, Color(0.18, 0.08, 0.3, 0.42 * k))
			l.draw_set_transform_matrix(Transform2D.IDENTITY)
			_draw_parts(l, 2)


## След взмаха: лента между кончиком оружия и точкой ближе к руке, по
## сплайну через кончики последних кадров; к хвосту тает, кромка — тонкая
## светлая линия
func _draw_trail(l: CanvasItem) -> void:
	if _trail.size() < 2:
		return
	var pal: Array = PAL.get(String(cfg.get("melee", "steel")), PAL["steel"])
	var tips := PackedVector2Array()
	var inner := PackedVector2Array()
	var ages := PackedFloat32Array()
	var n := _trail.size()
	for i in n - 1:
		var p0: Array = _trail[maxi(i - 1, 0)]
		var p1: Array = _trail[i]
		var p2: Array = _trail[i + 1]
		var p3: Array = _trail[mini(i + 2, n - 1)]
		var steps := 6
		for s in steps:
			var t := float(s) / steps
			tips.append(_cr(p0[1], p1[1], p2[1], p3[1], t))
			var ch: Vector2 = (p1[2] as Vector2).lerp(p2[2], t)
			inner.append(ch)
			ages.append(_time - lerpf(float(p1[0]), float(p2[0]), t))
	var last: Array = _trail[n - 1]
	tips.append(last[1])
	inner.append(last[2])
	ages.append(_time - float(last[0]))
	var m := tips.size()
	var edge := PackedVector2Array()
	var edge_col := PackedColorArray()
	for i in m - 1:
		var k0 := _trail_k(ages[i], i, m)
		var k1 := _trail_k(ages[i + 1], i + 1, m)
		var t0 := tips[i]
		var t1 := tips[i + 1]
		# Внутренний край ленты: 62% пути от груди к кончику — серп у кончика
		var i0 := inner[i].lerp(t0, 0.62)
		var i1 := inner[i + 1].lerp(t1, 0.62)
		var c_out0 := Color(pal[1], 0.5 * k0)
		var c_out1 := Color(pal[1], 0.5 * k1)
		var c_in := Color(pal[1], 0.0)
		# Примитив, а не полигон: соседние кадры с одним кончиком дают
		# вырожденный четырёхугольник, который полигон не триангулирует
		l.draw_primitive(PackedVector2Array([i0, t0, t1, i1]), PackedColorArray([c_in, c_out0, c_out1, c_in]), PackedVector2Array())
		edge.append(t0)
		edge_col.append(Color(pal[0], 0.75 * k0))
	edge.append(tips[m - 1])
	edge_col.append(Color(pal[0], 0.75 * _trail_k(ages[m - 1], m - 1, m)))
	l.draw_polyline_colors(edge, edge_col, 1.0)


func _trail_k(age: float, i: int, m: int) -> float:
	var along := float(i) / maxf(m - 1, 1)     # 0 хвост .. 1 голова
	return clampf(1.0 - age / TRAIL_LIFE, 0.0, 1.0) * (0.25 + 0.75 * along)


func _cr(p0: Vector2, p1: Vector2, p2: Vector2, p3: Vector2, t: float) -> Vector2:
	var t2 := t * t
	var t3 := t2 * t
	return 0.5 * ((2.0 * p1) + (-p0 + p2) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2 + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3)


## Заряд на кончике: мягкий ореол, ядро и два вращающихся огонька
func _draw_charge(l: CanvasItem) -> void:
	if _charge <= 0.01 or String(cfg.get("cast", "")) == "":
		return
	var pal: Array = PAL[String(cfg.get("cast"))]
	var r := 3.0 + 6.0 * _charge
	var flick := 0.85 + 0.15 * sin(_time * 31.0)
	l.draw_texture_rect(_glow_tex, Rect2(_charge_pos - Vector2(r, r) * 2.0, Vector2(r, r) * 4.0), false, Color(pal[2], 0.55 * _charge * flick))
	l.draw_texture_rect(_glow_tex, Rect2(_charge_pos - Vector2(r, r), Vector2(r, r) * 2.0), false, Color(pal[1], 0.7 * _charge))
	l.draw_circle(_charge_pos, 0.8 + 1.2 * _charge, Color(pal[0], 0.8 * _charge))
	for i in 2:
		var a := _time * 7.0 + PI * i
		var p := _charge_pos + Vector2(cos(a) * r * 0.9, sin(a) * r * 0.45)
		l.draw_circle(p, 0.7, Color(pal[0], 0.7 * _charge))


## Печать Тёмного Солнца под ногами мага: кольцо, внутреннее кольцо,
## 12 лучей и тёмный диск-затмение; медленно вращается
func _draw_sigil(l: CanvasItem) -> void:
	if _sigil <= 0.01:
		return
	var pal: Array = PAL["sun"]
	var c := _sigil_pos
	var k := _sigil
	var r := 20.0
	var sq := 0.5   # круг на земле — сплющен по вертикали
	var xf := Transform2D(Vector2(1, 0), Vector2(0, sq), c)
	l.draw_set_transform_matrix(xf)
	l.draw_arc(Vector2.ZERO, r, 0.0, TAU, 48, Color(pal[2], 0.55 * k), 1.6)
	l.draw_arc(Vector2.ZERO, r * 0.62, 0.0, TAU, 40, Color(pal[1], 0.35 * k), 1.0)
	for i in 12:
		var a := _sigil_rot + TAU * i / 12.0
		var d := Vector2.from_angle(a)
		var len := 0.18 if i % 2 == 0 else 0.1
		l.draw_line(d * r * 0.66, d * r * (0.66 + len), Color(pal[1], 0.45 * k), 1.0)
	for i in 3:
		var a := -_sigil_rot * 1.4 + TAU * i / 3.0
		l.draw_arc(Vector2.ZERO, r * 0.86, a, a + 0.9, 10, Color(pal[1], 0.4 * k), 1.0)
	l.draw_set_transform_matrix(Transform2D.IDENTITY)


func _draw_rings(l: CanvasItem, layer: int) -> void:
	for r in _rings:
		if int(r["layer"]) != layer:
			continue
		var k := float(r["age"]) / float(r["life"])
		var rad := lerpf(float(r["r0"]), float(r["r1"]), ease(k, 0.35))
		var c: Color = r["col"]
		if layer == 1:
			l.draw_set_transform_matrix(Transform2D(Vector2(1, 0), Vector2(0, 0.5), r["c"]))
			l.draw_arc(Vector2.ZERO, rad, 0.0, TAU, 56, Color(c, 0.6 * (1.0 - k)), float(r["w"]))
			l.draw_set_transform_matrix(Transform2D.IDENTITY)
		else:
			l.draw_arc(r["c"], rad, 0.0, TAU, 28, Color(c, 0.6 * (1.0 - k)), float(r["w"]))


func _draw_parts(l: CanvasItem, layer: int) -> void:
	for p in _parts:
		if int(p["layer"]) != layer:
			continue
		var k := float(p["age"]) / float(p["life"])
		var c: Color = p["col"]
		var pos: Vector2 = p["p"]
		match String(p["kind"]):
			"spark":
				var v: Vector2 = p["v"]
				l.draw_line(pos, pos - v * 0.035, Color(c, 0.85 * (1.0 - k)), 1.0)
			"mote":
				var s := float(p["size"])
				l.draw_texture_rect(_glow_tex, Rect2(pos - Vector2(s, s) * 2.5, Vector2(s, s) * 5.0), false, Color(c, 0.5 * (1.0 - k)))
				l.draw_circle(pos, s * 0.5, Color(c.lightened(0.4), 0.7 * (1.0 - k)))
			"flame":
				var s := float(p["size"]) * (1.0 - k * 0.6)
				l.draw_texture_rect(_glow_tex, Rect2(pos - Vector2(s, s * 1.6), Vector2(s * 2.0, s * 3.2)), false, Color(c, 0.6 * (1.0 - k)))
			"flash":
				var s := float(p["size"]) * (1.0 - k * 0.4)
				var d: Vector2 = p["dir"]
				var a := 1.0 - k
				l.draw_texture_rect(_glow_tex, Rect2(pos - Vector2(s, s) * 0.8, Vector2(s, s) * 1.6), false, Color(c, 0.5 * a))
				var perp := d.orthogonal()
				l.draw_colored_polygon(PackedVector2Array([pos - d * s * 0.3 + perp * s * 0.22, pos + d * s, pos - d * s * 0.3 - perp * s * 0.22]), Color(c, 0.55 * a))
				l.draw_circle(pos, s * 0.16, Color(1, 0.96, 0.9, 0.8 * a))
			"puff":
				var s := float(p["size"]) * (1.0 + k * 1.4)
				l.draw_texture_rect(_glow_tex, Rect2(pos - Vector2(s, s), Vector2(s, s) * 2.0), false, Color(c, c.a * (1.0 - k)))
