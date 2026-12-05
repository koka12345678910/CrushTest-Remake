extends Node2D
## enemy_projectile.gd — снаряд стрелка (пуля, магический сгусток).
##
## Летит по прямой, рисуется сам (светящийся след с аддитивным смешиванием),
## на стене или герое — короткая вспышка искр и исчезает.
##
## Попадание в героя идёт через hero.receive_attack(), как удар врага в
## ближнем бою — значит, работают блок щитом, идеальное парирование,
## уворот перекатом и неуязвимость. Источник удара — сам снаряд, а не стрелок:
##   * блок и отбрасывание считаются от направления, откуда прилетела пуля;
##   * парирование не бьёт по концентрации стрелка на другом конце арены
##     (on_perfect_parry зовёт take_posture_damage у источника — у снаряда
##     такого метода нет).
## Уворот (receive_attack вернул false) — снаряд пролетает дальше насквозь.

var shooter: Node = null
## Точка в теле стрелка (ranged_enemy.gd::_fire). На первом шаге путь от неё
## до точки вылета проверяется на стены: дуло, просунутое сквозь тонкую
## преграду (пелена у ворот босса), не даёт снаряду пройти насквозь
var origin := Vector2.INF
var velocity := Vector2.ZERO
var damage := 10
var max_range := 400.0
var hit_radius := 9.0
var length := 18.0
var width := 2.0
var core_color := Color(1, 1, 1)
var glow_color := Color(1, 0.5, 0.2)
var sound_flesh: AudioStream
var sound_block: AudioStream
var sound_wall: AudioStream
## Вид снаряда (ranged_enemy.gd projectile_style): "bolt" — арбалетный болт,
## "bullet" — пуля-трассер, "orb" — сгусток Тёмного Солнца, "shard" —
## кристалл элементаля; "" — прежняя светящаяся черта
var style := ""

var _travelled := 0.0
var _passed := []          # герои, увернувшиеся от этого снаряда
var _dying := 0.0          # >0 — играет вспышка попадания
var _burst_color := Color.WHITE
## Режим "кольцо взрыва" (магический взрыв по области, ranged_enemy.gd
## bursts): не летит, сразу рисует расходящееся кольцо радиуса ring_radius
var ring_radius := 0.0
var _burst_time := BURST_TIME
var _motes: Array = []    # шлейф: [мировая точка, возраст, размер]
var _mote_t := 0.0
var _t := 0.0
static var _glow: GradientTexture2D

const BURST_TIME := 0.18
const RING_TIME := 0.35


## Взрыв по области: только картинка, урон считает стрелок
func start_ring(radius: float, color: Color) -> void:
	ring_radius = radius
	_burst_color = color
	velocity = Vector2.ZERO
	_burst_time = RING_TIME
	_dying = RING_TIME
	queue_redraw()
const FLESH := [
	preload("res://Sound/sigrid_sfx/arrow_hit_flesh_1.ogg"),
	preload("res://Sound/sigrid_sfx/arrow_hit_flesh_2.ogg"),
]
const SHIELD := [
	preload("res://Sound/sigrid_sfx/arrow_hit_shield_1.ogg"),
	preload("res://Sound/sigrid_sfx/arrow_hit_shield_2.ogg"),
]
const STONE := preload("res://Sound/sigrid_sfx/arrow_hit_stone_1.ogg")


func _ready() -> void:
	z_index = 10
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = mat
	rotation = velocity.angle()
	if _glow == null:
		_glow = GradientTexture2D.new()
		_glow.width = 32
		_glow.height = 32
		_glow.fill = GradientTexture2D.FILL_RADIAL
		_glow.fill_from = Vector2(0.5, 0.5)
		_glow.fill_to = Vector2(0.5, 0.0)
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.3, 1.0])
		g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.4), Color(1, 1, 1, 0)])
		_glow.gradient = g


## Шлейф стиля: частицы остаются в мире там, где пролетел снаряд, и тают
func _trail_step(delta: float) -> void:
	_t += delta
	for m in _motes:
		m[1] += delta
	while not _motes.is_empty() and float(_motes[0][1]) > 0.35:
		_motes.pop_front()
	if style == "" or _dying > 0.0 or ring_radius > 0.0:
		return
	_mote_t -= delta
	if _mote_t <= 0.0:
		_mote_t = 0.018 if style == "bullet" else 0.03
		var side := Vector2(0, randf_range(-1.0, 1.0) * (2.0 if style == "orb" else 0.8)).rotated(rotation)
		_motes.append([global_position + side, 0.0, randf_range(0.7, 1.3)])


func _physics_process(delta: float) -> void:
	_trail_step(delta)
	if _dying > 0.0:
		_dying -= delta
		queue_redraw()
		if _dying <= 0.0:
			queue_free()
		return
	var space := get_world_2d().direct_space_state
	if origin.is_finite():
		var q0 := PhysicsRayQueryParameters2D.create(origin, global_position, 1)
		q0.hit_from_inside = true
		var w0 := space.intersect_ray(q0)
		origin = Vector2.INF
		if not w0.is_empty():
			global_position = w0["position"]
			_burst(glow_color, STONE if sound_wall == null else sound_wall, -6.0)
			return
	var from := global_position
	var to := from + velocity * delta
	# Стена (слой "world") между прошлой и новой точкой. Начало внутри стены
	# тоже попадание — иначе тонкую преграду можно «проскочить» изнутри
	var q := PhysicsRayQueryParameters2D.create(from, to, 1)
	q.hit_from_inside = true
	var wall := space.intersect_ray(q)
	var wall_t := 2.0
	if not wall.is_empty():
		wall_t = from.distance_to(wall["position"]) / maxf(from.distance_to(to), 0.001)
	# Герои: расстояние от героя до отрезка полёта
	for hero in get_tree().get_nodes_in_group("player"):
		if not (hero is Node2D) or hero in _passed or not is_instance_valid(hero):
			continue
		if hero.has_method("is_dead") and hero.is_dead():
			continue
		var t := _segment_t(from, to, (hero as Node2D).global_position)
		if t > wall_t:
			continue
		var p := from.lerp(to, t)
		if p.distance_to((hero as Node2D).global_position) > hit_radius:
			continue
		global_position = p
		_hit_hero(hero)
		return
	if wall_t <= 1.0:
		global_position = wall["position"]
		_burst(glow_color, STONE if sound_wall == null else sound_wall, -6.0)
		return
	global_position = to
	_travelled += from.distance_to(to)
	if _travelled >= max_range:
		# Предел дальности — гаснет без вспышки
		queue_free()
		return
	queue_redraw()


func _segment_t(a: Vector2, b: Vector2, p: Vector2) -> float:
	var ab := b - a
	var l2 := ab.length_squared()
	if l2 < 0.0001:
		return 0.0
	return clampf((p - a).dot(ab) / l2, 0.0, 1.0)


func _hit_hero(hero: Node) -> void:
	var blocking: bool = hero.get("is_blocking") == true or hero.get("is_parrying") == true
	var landed := true
	if hero.has_method("receive_attack"):
		landed = hero.receive_attack({"damage": damage, "source": self})
	elif hero.has_method("take_damage"):
		hero.take_damage(damage, self)
	if not landed:
		# Увернулся — летим дальше, этого героя больше не проверяем
		_passed.append(hero)
		return
	if blocking:
		_burst(Color(1, 0.9, 0.6), SHIELD.pick_random() if sound_block == null else sound_block, -4.0)
	else:
		_burst(glow_color, FLESH.pick_random() if sound_flesh == null else sound_flesh, -4.0)


func _burst(color: Color, sound: AudioStream, db: float) -> void:
	_dying = BURST_TIME
	_burst_color = color
	velocity = Vector2.ZERO
	if sound:
		var a := AudioStreamPlayer2D.new()
		a.stream = sound
		a.volume_db = db
		a.pitch_scale = randf_range(0.92, 1.08)
		a.max_distance = 700.0
		if AudioServer.get_bus_index(&"Combat") >= 0:
			a.bus = &"Combat"
		add_child(a)
		a.play()
	queue_redraw()


func _draw() -> void:
	if ring_radius > 0.0:
		# Кольцо взрыва: растёт до радиуса поражения и гаснет. Под ним —
		# слабая заливка, чтобы читалась именно область, а не только край
		var kr := 1.0 - _dying / _burst_time
		var r := ring_radius * (0.35 + 0.65 * ease(kr, 0.4))
		var c := _burst_color
		c.a = 0.85 * (1.0 - kr)
		draw_arc(Vector2.ZERO, r, 0.0, TAU, 48, c, 2.0)
		c.a = 0.18 * (1.0 - kr)
		draw_circle(Vector2.ZERO, r, c)
		return
	_draw_motes()
	if _dying > 0.0 and style != "":
		_draw_styled_burst()
		return
	if style != "":
		_draw_styled()
		return
	if _dying > 0.0:
		# Вспышка: расходящееся кольцо и короткие искры
		var k := 1.0 - _dying / BURST_TIME
		var c := _burst_color
		c.a = 1.0 - k
		draw_arc(Vector2.ZERO, 2.0 + 7.0 * k, 0.0, TAU, 16, c, 1.5)
		for i in 6:
			var ang := TAU * i / 6.0 + 0.4
			var d := Vector2.from_angle(ang)
			draw_line(d * (2.0 + 4.0 * k), d * (4.0 + 9.0 * k), c, 1.0)
		var core := core_color
		core.a = (1.0 - k) * 0.9
		draw_circle(Vector2.ZERO, 2.5 * (1.0 - k) + 0.5, core)
		return
	# След растёт от дула до полной длины — не торчит назад из ружья
	var l := minf(length, _travelled + 4.0)
	var g := glow_color
	g.a = 0.28
	draw_line(Vector2(-l, 0), Vector2.ZERO, g, width * 3.0)
	g.a = 0.75
	draw_line(Vector2(-l * 0.7, 0), Vector2.ZERO, g, width * 1.6)
	draw_line(Vector2(-l * 0.45, 0), Vector2.ZERO, core_color, width * 0.7)
	draw_circle(Vector2.ZERO, width * 1.1, core_color)


# ───────────── стили снарядов ─────────────

func _draw_motes() -> void:
	if _motes.is_empty():
		return
	for m in _motes:
		var k := 1.0 - float(m[1]) / 0.35
		var p := to_local(m[0])
		var s := float(m[2]) * (1.4 if style == "orb" else 0.8) * (0.6 + 0.4 * k)
		var c := glow_color if style != "bullet" else Color(0.55, 0.5, 0.46)
		c.a = (0.45 if style != "bullet" else 0.18) * k
		draw_texture_rect(_glow, Rect2(p - Vector2(s, s) * 2.0, Vector2(s, s) * 4.0), false, c)


func _draw_styled() -> void:
	var l := minf(length, _travelled + 4.0)
	match style:
		"bolt":
			# Болт: тонкое древко с тусклым свечением, наконечник светлее
			var g := glow_color
			g.a = 0.22
			draw_line(Vector2(-l, 0), Vector2.ZERO, g, width * 2.6)
			g.a = 0.6
			draw_line(Vector2(-l * 0.8, 0), Vector2(-1.0, 0), g, width * 0.9)
			draw_colored_polygon(PackedVector2Array([Vector2(3.0, 0), Vector2(-2.0, -1.6), Vector2(-2.0, 1.6)]), core_color)
			var fl := glow_color
			fl.a = 0.5
			draw_line(Vector2(-l, -1.6), Vector2(-l + 3.0, 0), fl, 1.0)
			draw_line(Vector2(-l, 1.6), Vector2(-l + 3.0, 0), fl, 1.0)
		"bullet":
			# Пуля: длинный тонкий трассер, у головы — горячая точка
			var g := glow_color
			g.a = 0.18
			draw_line(Vector2(-l, 0), Vector2.ZERO, g, width * 3.0)
			draw_polyline_colors(PackedVector2Array([Vector2(-l, 0), Vector2(-l * 0.4, 0), Vector2.ZERO]),
					PackedColorArray([Color(glow_color, 0.0), Color(glow_color, 0.6), core_color]), width)
			draw_texture_rect(_glow, Rect2(Vector2(-3, -3), Vector2(6, 6)), false, Color(core_color, 0.8))
		"orb":
			# Сгусток Тёмного Солнца: тёмный ореол, багровая корона, светлое
			# ядро и два огонька на орбите
			var r := width * 1.6
			var pulse := 0.85 + 0.15 * sin(_t * 26.0)
			draw_texture_rect(_glow, Rect2(-Vector2(r, r) * 3.0, Vector2(r, r) * 6.0), false, Color(glow_color, 0.35 * pulse))
			draw_texture_rect(_glow, Rect2(-Vector2(r, r) * 1.5, Vector2(r, r) * 3.0), false, Color(glow_color, 0.75))
			draw_arc(Vector2.ZERO, r * 1.1, 0.0, TAU, 16, Color(glow_color.lightened(0.2), 0.55), 1.0)
			draw_circle(Vector2.ZERO, r * 0.45, Color(core_color, 0.9))
			for i in 2:
				var a := _t * 11.0 + PI * i
				draw_circle(Vector2(cos(a), sin(a) * 0.6) * r * 1.7, 0.7, Color(core_color, 0.8))
		"shard":
			# Кристалл элементаля: вытянутый ромб, мерцает
			var fl := 0.75 + 0.25 * sin(_t * 40.0)
			var s := width * 2.2
			draw_texture_rect(_glow, Rect2(Vector2(-s * 2.5, -s * 1.2), Vector2(s * 4.0, s * 2.4)), false, Color(glow_color, 0.35 * fl))
			draw_colored_polygon(PackedVector2Array([Vector2(s * 1.6, 0), Vector2(0, -s * 0.5), Vector2(-s * 1.4, 0), Vector2(0, s * 0.5)]), Color(glow_color, 0.8 * fl))
			draw_colored_polygon(PackedVector2Array([Vector2(s * 1.1, 0), Vector2(0, -s * 0.22), Vector2(-s * 0.6, 0), Vector2(0, s * 0.22)]), Color(core_color, 0.9))
		_:
			pass


func _draw_styled_burst() -> void:
	var k := 1.0 - _dying / _burst_time
	var a := 1.0 - k
	var c := _burst_color
	match style:
		"orb", "shard":
			draw_texture_rect(_glow, Rect2(-Vector2(8, 8) * (1.0 + k), Vector2(16, 16) * (1.0 + k)), false, Color(c, 0.5 * a))
			draw_arc(Vector2.ZERO, 3.0 + 11.0 * ease(k, 0.4), 0.0, TAU, 24, Color(c, 0.75 * a), 1.3)
			for i in 8:
				var d := Vector2.from_angle(TAU * i / 8.0 + 0.3)
				draw_circle(d * (3.0 + 13.0 * k), 0.9 * a + 0.2, Color(core_color, 0.8 * a))
		"bullet":
			for i in 7:
				var d := Vector2.from_angle(PI + randf_range(-1.2, 1.2))
				draw_line(d * 2.0, d * (4.0 + 10.0 * k), Color(1.0, 0.78, 0.45, a), 1.0)
			draw_texture_rect(_glow, Rect2(-Vector2(4, 4), Vector2(8, 8)), false, Color(1.0, 0.85, 0.6, 0.6 * a))
		_:
			draw_arc(Vector2.ZERO, 2.0 + 7.0 * k, 0.0, TAU, 16, Color(c, a), 1.2)
			for i in 6:
				var d := Vector2.from_angle(TAU * i / 6.0 + 0.4)
				draw_line(d * (2.0 + 4.0 * k), d * (4.0 + 9.0 * k), Color(c, a), 1.0)
			draw_circle(Vector2.ZERO, 2.0 * a + 0.4, Color(core_color, 0.9 * a))
