extends Area2D
## thrown_item.gd — брошенный предмет (запись throw в Inventory/items/items.gd).
## Летит по прямой, крутится, бьёт одного врага или стену. Собран кодом, как
## шип-семя Сольвейг (Player_scene/druid_seed.gd).
##
## Бросок — не удар оружием: смазки, благословения и казнь он не запускает.
## Поэтому здоровье снимается напрямую (take_bleed_damage), а подготовку
## выстрела или заклинания сбивает обычный стаггер от урона концентрации.

const HIT_SOUND := preload("res://Sound/melee_sound/block.wav")
const WOOD_SOUND := preload("res://Sound/props/wood_hit_1.wav")
const SoundBank := preload("res://Levels/sound_bank.gd")
## Конус наводки без захвата цели (половина угла)
const AIM_CONE := 50.0
const BODY := Vector2(0, -10)
## Захваченную цель чуть дальше дальности всё равно целим
const LOCK_SLACK := 1.25

var spec := {}
var _caster: Node2D
var _direction := Vector2.RIGHT
var _left := 0.0
var _done := false
var _sprite: Node2D


## Бросок героя: куда — захваченная цель, курсор (прицел мышью), ближайший
## враг в конусе взгляда, иначе прямо по взгляду
static func throw_from(hero: Node2D, item_id: String, d: Dictionary) -> Node2D:
	var dir := aim(hero, d["range"])
	if "facing_dir" in hero:
		hero.set("facing_dir", dir)
	if hero.has_method("get_direction") and "last_direction" in hero:
		hero.last_direction = hero.get_direction(dir)
	var t: Area2D = (load("res://Levels/items/thrown_item.gd") as GDScript).new()
	var tree := hero.get_tree()
	(tree.current_scene if tree.current_scene else hero.get_parent()).add_child(t)
	var from := hero.global_position + Vector2(0, -8) + dir * 10.0
	t.launch(from, dir, hero, item_id)
	# Кооп: у остальных летит такое же, без урона
	Net.echo(t, "launch", [from, dir, hero, item_id])
	SoundBank.play_at(tree, "knight_swing", hero.global_position, -10.0, 1.35)
	return t


static func aim(hero: Node2D, reach: float) -> Vector2:
	var origin := hero.global_position + Vector2(0, -8)
	var target = hero.get("focused_enemy")
	if is_instance_valid(target) and target.get("is_dead") != true:
		var to_target: Vector2 = target.global_position + BODY - origin
		if to_target.length() <= reach * LOCK_SLACK:
			return to_target.normalized()
	var look := Vector2.ZERO
	if hero.has_method("_aim_dir"):
		look = hero._aim_dir()
	# Стоит на месте — бросает туда, куда смотрит
	if look == Vector2.ZERO and hero.has_method("direction_to_vector"):
		look = hero.direction_to_vector(hero.last_direction)
	if look == Vector2.ZERO:
		look = Vector2.DOWN
	look = look.normalized()
	if GameSettings.mouse_aim:
		return look
	var best := look
	var best_d := reach
	for e in hero.get_tree().get_nodes_in_group("enemy"):
		if not is_instance_valid(e) or not (e is Node2D) or e.get("is_dead") == true:
			continue
		var to: Vector2 = (e as Node2D).global_position + BODY - origin
		if to.length() < best_d and to.normalized().dot(look) >= cos(deg_to_rad(AIM_CONE)):
			best_d = to.length()
			best = to.normalized()
	return best


func launch(from: Vector2, direction: Vector2, caster: Node2D, item_id: String) -> void:
	spec = (load("res://Inventory/items/items.gd") as GDScript).DATA[item_id]["throw"]
	global_position = from
	_direction = direction.normalized() if direction != Vector2.ZERO else Vector2.RIGHT
	_caster = caster
	_left = spec["range"]
	_build_sprite()


func _ready() -> void:
	z_index = 10
	area_entered.connect(_on_area_entered)
	body_entered.connect(_on_body_entered)
	var shape := CircleShape2D.new()
	shape.radius = 5.0
	var col := CollisionShape2D.new()
	col.shape = shape
	add_child(col)


## Спрайт из каталога, а пока его нет — простая капля металла
func _build_sprite() -> void:
	var path: String = spec.get("sprite", "")
	if ResourceLoader.exists(path):
		var s := Sprite2D.new()
		s.texture = load(path)
		s.scale = Vector2.ONE * 14.0 / maxf(s.texture.get_width(), 1.0)
		_sprite = s
	else:
		_sprite = _Drop.new()
	add_child(_sprite)


func _physics_process(delta: float) -> void:
	if _done or spec.is_empty():
		return
	var step: float = minf(spec["speed"] * delta, _left)
	global_position += _direction * step
	_sprite.rotation += delta * 16.0
	_left -= step
	if _left <= 0.0:
		_finish(false)


func _on_area_entered(area: Area2D) -> void:
	if _done or not area.is_in_group("enemy_hurtbox"):
		return
	var n := area.get_parent()
	if not is_instance_valid(n) or not n.has_method("take_bleed_damage") or n.get("is_dead") == true:
		return
	_hit_enemy(n)


func _on_body_entered(body: Node) -> void:
	if _done or body == _caster or body.is_in_group("player"):
		return
	if body.is_in_group("breakable") and body.has_method("take_damage") and not Net.is_echo(_caster):
		body.take_damage(spec["damage"], _caster)
	_finish(true)


func _hit_enemy(e: Node2D) -> void:
	if not Net.is_echo(_caster):
		# Щит принимает грузило на себя: концентрации больно, телу нет
		var guarded: bool = (e.get("is_blocking") == true or e.get("is_parrying") == true) \
				and e.has_method("_is_guarding_against") and bool(e.call("_is_guarding_against", _caster))
		if is_instance_valid(_caster):
			e.player = _caster
			e.see_player = true
			if is_instance_valid(e.get("squad")):
				e.squad.raise_alarm(e, _caster, false)
		if not guarded:
			e.take_bleed_damage(spec["damage"], _caster)
		if not e.is_dead and not e.is_posture_broken:
			e.take_posture_damage(float(e.max_posture) * float(spec["posture"]))
	_finish(true, true)


func _finish(hit: bool, flesh := false) -> void:
	_done = true
	set_deferred("monitoring", false)
	if hit:
		var a := AudioStreamPlayer2D.new()
		a.stream = HIT_SOUND if flesh else WOOD_SOUND
		a.volume_db = -8.0
		a.pitch_scale = randf_range(1.15, 1.3)
		a.bus = &"Combat"
		add_child(a)
		a.play()
	# Отскок: чуть назад и вниз, гаснет
	var t := create_tween().set_parallel()
	t.tween_property(self, "global_position", global_position - _direction * (9.0 if hit else -6.0) + Vector2(0, 9), 0.22)
	t.tween_property(_sprite, "modulate:a", 0.0, 0.3).set_delay(0.12)
	t.chain().tween_interval(0.6)
	t.chain().tween_callback(queue_free)


## Капля металла с ушком
class _Drop extends Node2D:
	func _draw() -> void:
		var pts := PackedVector2Array([Vector2(0, -6), Vector2(2.6, -2), Vector2(4, 2), Vector2(2.6, 5),
				Vector2(0, 6), Vector2(-2.6, 5), Vector2(-4, 2), Vector2(-2.6, -2)])
		draw_colored_polygon(pts, Color(0.3, 0.31, 0.33))
		pts.append(pts[0])
		draw_polyline(pts, Color(0.12, 0.12, 0.13), 1.0, true)
		draw_line(Vector2(-1.4, -1), Vector2(-2, 3), Color(0.62, 0.63, 0.66), 1.2, true)
		draw_circle(Vector2(0, -3.4), 0.9, Color(0.08, 0.08, 0.08))
