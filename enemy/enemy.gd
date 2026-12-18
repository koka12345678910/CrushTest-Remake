extends CharacterBody2D

# ============== ПАРАМЕТРЫ ==============
# Движение
@export var walk_speed := 40.0
@export var run_speed := 80.0
@export var friction := 500.0
@export var direction_smoothness := 8.0

# Хитбокс атаки — как у игрока: одна форма, которая двигается по направлению
# взгляда (вместо 8 отдельных хитбоксов под каждое направление)
@onready var attack_shape: CollisionShape2D = $Hitbox/Atack_hitbox/CollisionShape2D
@export var attack_hitbox_offset := 24.0

# Здоровье
# Было 3 (ровно комбо рыцаря из 3 ударов) — поднято, чтобы лук с уроном 1 за
# стрелу (меньше уже некуда, int) не убивал так же быстро, как раньше
@export var max_health := 5
@export var damage_flash_time := 0.3
# Боевые параметры
@export var attack_range := 45
@export var attack_cooldown := 1.5
@export var attack_damage_min := 15
@export var attack_damage_max := 15
@export var attack_duration := 0.5
# Насколько замедлить проигрывание анимации замаха (1.0 = как нарисовано,
# меньше — медленнее). Читается через custom_speed у AnimationPlayer.play(),
# а не через persistent speed_scale — так замедление не "утекает" в другие
# анимации (idle/walk и т.п.) после атаки, откатывать вручную не нужно
@export_range(0.3, 1.0) var attack_speed_scale := 0.85
# На каком проценте замаха ЗАСЧИТЫВАЕТСЯ удар (0.55 = чуть за серединой).
# Раньше удар засчитывался только когда анимация ПОЛНОСТЬЮ доигрывала —
# смотрелось неестественно (клинок явно долетел до цели давно, а урон
# всё ещё не шёл). Оставшаяся часть клипа после этой точки — визуальный
# доигрыш/возврат в стойку, уже не связанный с уроном
@export_range(0.3, 0.9) var attack_impact_fraction := 0.55
@onready var attack_hitbox: Area2D = $Hitbox/Atack_hitbox
var current_attack_anim := "attack"
# Реальная (с учётом attack_speed_scale) длительность текущего замаха и
# момент внутри неё, когда засчитывается удар — считаются один раз при
# входе в ATTACK (см. _change_state) и читаются в _state_attack
var _attack_windup_time := 0.0
var _attack_impact_time := 0.0

func get_attack_damage() -> int:
	return randi_range(attack_damage_min, attack_damage_max)

# Визуальные эффекты
@export var damage_flash_color := Color(2.0, 0.2, 0.2, 1.0)
@export var berserk_highlight_color := Color(5.0, 4.5, 2.5, 1.0)
var _rest_modulate := Color.WHITE
# Исходный масштаб спрайта — считываем реальный (0.64/0.77, не 1.0) в _ready,
# чтобы пульсация замаха возвращалась ровно к нему, а не схлопывала спрайт к
# неверному размеру
var _rest_scale := Vector2.ONE
# Зацикленный tween пульсации замаха — храним ссылку, чтобы гарантированно
# остановить его при прерывании атаки (стан, смерть, новый замах и т.п.).
# Обычные одноразовые tween-ы в этом файле никто не хранит и не убивает —
# им не нужно, они сами доигрывают и пропадают. Зацикленный — другое дело:
# если не убить его явно, он будет вечно дёргать scale/modulate даже после
# того, как враг давно вышел из атаки
var _telegraph_tween: Tween

# AI поведение
@export var preferred_distance := 35.0
@export var vision_range := 150.0
@export var chase_range := 120.0
@export var think_rate := 0.25
@export var wander_speed_multiplier := 0.6
@export var target_refresh_interval := 0.15
@export var prediction_strength := 0.2
## С какой долей walk_speed враг пятится назад лицом к игроку (см. _state_chase)
@export var backpedal_speed_multiplier := 0.7
# Смерть
@export var death_fade_time := 0.8
# Концентрация (Posture)
@export var max_posture := 100.0
@export var posture_regen_rate := 15.0
@export var posture_regen_delay := 2.0
@export var block_posture_damage := 25.0
@export var block_chance := 0.4
# Реакция на дальний удар (стрела лучника): обычный vision_range/attack_range
# рассчитан на ближний бой с рыцарем, а лучник бьёт с гораздо большей
# дистанции — без этого враг просто не замечает, что в него стреляют издалека
@export var ranged_alert_range := 700.0
@export var ranged_block_chance := 0.5
# Зона (овал), в которой подстреленный враг поднимает соседей: x — радиус
# в стороны, y — вверх/вниз. Небольшая нарочно: за лучницей бегут только
# те, кто стоит рядом, а одиночка идёт один
@export var pack_alert_radius := Vector2(150.0, 100.0)
@export var coin_drop_min := 1
@export var coin_drop_max := 3
## Очки навыков — мгновенно убийце, без физического подбора (в отличие от
## монет). Убийца — это player: он переприсваивается на КАЖДЫЙ удар, дошедший
## до take_damage (см. там же), так что к моменту State.DEAD это гарантированно
## тот, кто нанёс добивающий удар, даже если он сменился на середине драки
@export var skill_points_reward := 1
## Старая спрайтовая кровь (VFX/VFX_scene/blood_vfx.tscn) — больше не
## используется, кровь теперь процедурная (play_blood_vfx -> BloodFx)
@export var blood_vfx_scene: PackedScene
@export var parry_vfx_scene: PackedScene

enum State {
	IDLE,
	WANDER,
	CHASE,
	ATTACK,
	HIT_STUN,
	DEAD,
	BLOCK,
	PARRY,    # ← добавь
	COUNTER,
	STAGGER,  # ← добавь
	GUARD,    # осторожная стойка в стае (см. _state_guard)
	EVADE     # перекат/отскок — своё поведение у подвидов (_state_evade)
}

# ============== СТАЙНОЕ ПОВЕДЕНИЕ ==============
# Когда рядом несколько врагов, они ведут себя по-разному в зависимости от
# фокуса игрока (focused_enemy, Player_scene/focus_system.gd):
# - игрок взял в фокус соседа по стае — остальные, кого он НЕ держит в фокусе,
#   бегом догоняют его (RUSH), пока не настигнут;
# - игрок никого не держит в фокусе — стая осторожничает (CAUTIOUS): держит
#   дистанцию в стойке блока и лишь изредка выходит на удар.
# Одиночка (никого из своих в pack_radius) дерётся как раньше (SOLO)
enum PackRole { SOLO, RUSH, CAUTIOUS }
## Радиус, в котором враги считаются одной стаей
@export var pack_radius := 200.0
## Докуда бегущий в рывке враг продолжает видеть игрока (обычный vision_range
## мал — сосед, поднятый чужим фокусом, мог и не видеть игрока сам)
@export var pack_rush_range := 600.0
## Тот, кого игрок держит в фокусе, тоже осторожничает (дуэль в блоке), пока
## остальные заходят с боков. false — дерётся как одиночка
@export var focused_enemy_cautious := true
## На какой дистанции от игрока осторожный враг стоит в блоке
@export var guard_distance := 58.0
## Шанс поднять блок, если игрок атакует, пока осторожный враг идёт на удар
@export var guard_block_chance := 0.9
## Пауза в стойке перед тем, как осторожный враг сам выйдет на удар
@export var guard_strike_min := 1.6
@export var guard_strike_max := 3.2
var pack_role := PackRole.SOLO
var _guard_strike_timer := 0.0
var _guard_pressing := false
var _guard_saw_attack := false

# ============== ПЕРЕМЕННЫЕ ==============

var health := 0
var is_dead := false

## Кооп (Net/net.gd): копия врага у клиента. ИИ не думает — тело и вид идут
## по снимкам хоста (net_push), звуки и вспышки — по его событиям (net_event),
## а всё, что делает с копией свой герой (урон, стойкость, отброс, корни,
## замедление), уходит настоящему врагу у хоста (Net.enemy_act). Ставится до
## добавления в дерево
var net_replica := false
var _net_snaps: RefCounted
var _net_inited := false
var _net_last_hp := -1

var _direction_change_cooldown := 0.0  # добавь к переменным вверху

var current_state := State.IDLE
var state_time := 0.0

var player: Node2D = null
var see_player := false
# true пока враг "помнит" дальний выстрел — на это время игнорируем обычный
# vision_range, иначе _decide_state()/_state_chase() тут же вернут в WANDER,
# ведь стрелявший физически всё ещё далеко за пределами обычной видимости
var is_ranged_alert := false
var _pending_ranged_block := false

var direction := Vector2.DOWN
var move_velocity := Vector2.ZERO

var target_position: Vector2
var target_refresh_timer := 0.0
var attack_started := false


var hit_targets := []

var attack_cooldown_timer := 0.0

var hit_stun_timer := 0.0
var think_timer := 0.0
var can_attack := true
var attack_active := false
var attack_hit_window := false

var wander_direction := Vector2.DOWN
# роум-блуждание: каждый отрезок пути — случайный шаг от ТЕКУЩЕЙ позиции
# (а не орбита вокруг одной точки), поэтому враг реально обходит area, а не
# топчется на пятачке. Мягкий поводок (patrol_leash_radius) вокруг точки
# спавна не даёт разбрестись по всей карте.
@export var wander_step_min := 70.0
@export var wander_step_max := 220.0
@export var patrol_leash_radius := 360.0
@export var wander_pause_min := 0.8
@export var wander_pause_max := 2.5
## Плавность бродилки: скорость поворота (доля угла в секунду), время
## разгона/торможения и доля шагов "примерно туда же, куда шёл"
@export var wander_turn_rate := 3.0
@export var wander_ease_time := 0.45
@export_range(0.0, 1.0) var wander_keep_heading := 0.7
var home_position := Vector2.ZERO
var _home_set := false
var wander_target := Vector2.ZERO
var wander_pause_timer := 0.0
var _wander_speed := 0.0
var _wander_look_dir := Vector2.DOWN
var _stuck_time := 0.0
var _stuck_from := Vector2.ZERO

# ============== ОТРЯД (enemy/enemy_squads.gd) ==============
# Враг в отряде не бродит: вне боя стоит на своём посту лицом туда, откуда
# могут прийти (страж прохода, часовой-стрелок), или идёт в строю за
# движущимся постом (патруль). Заметил героя один — тревога поднимает весь
# отряд, и все держат цель на squad_chase_range, а не на коротком vision_range.
# Без отряда (squad == null, например скелеты на кладбище) всё как раньше
## Отряд, к которому приписан враг (ставит enemy_squads.gd)
var squad: Node = null
## Есть пост — вместо бродилки стоять на нём / идти за ним
var on_post := false
var post_position := Vector2.ZERO
var post_facing := Vector2.DOWN
## Пост сейчас движется (патруль идёт) — держаться за ним шагом
var post_moving := false
## Насколько часовой поводит головой по сторонам, рад
var post_look := 0.9
var _post_look_timer := 0.0
var _post_look_dir := Vector2.DOWN
var _post_nav_target := Vector2.INF
var _squad_calm := 0.0
## Отряд поднят по тревоге
var squad_alert := false
## Докуда поднятый по тревоге враг преследует героя
@export var squad_chase_range := 520.0
## Дальше этого от своего поста погоня бросается — враг возвращается
@export var squad_leash := 900.0

var last_anim_direction := "down"
var posture := 0.0
var posture_regen_timer := 0.0
var is_blocking := false
var is_posture_broken := false

var _nan_reported := false
var block_hit_count := 0          # сколько ударов заблокировал подряд (для анимации/статистики)
# Парирование решается рандомно на каждый заблокированный удар — не по
# фиксированному счётчику, чтобы не было предсказуемого паттерна
# "блок-блок-всегда парирует"
# Временно отключено (0.0) — для начальных врагов контра после парирования
# била слишком больно. Блок (block_chance выше) не трогал, работает как
# раньше. Единственная точка входа во всю цепочку parry/COUNTER — верни
# ненулевое значение, чтобы включить обратно, остальной код трогать не надо
@export var parry_chance := 0.0
# Блок держится, пока игрок атакует; после того как перестал — ещё столько секунд,
# затем враг выходит из блока (иначе застревал в блоке и таскался за игроком)
@export var block_hold_time := 0.45
var block_hold_timer := 0.0
var is_parrying := false          # окно парирования
var parry_timer := 0.0
var parry_window := 0.3         # длительность окна парирования
var counter_timer := 0.0
var is_countering := false
var is_player_berserk := false
@export var counter_duration := 0.75
@export var pummel_posture_damage := 20.0  # урон по концентрации игрока
@onready var anim: AnimationPlayer = $EnemyAnim
@onready var nav_agent: NavigationAgent2D = $NavigationAgent2D
@onready var vision_area: Area2D = $VisionArea
@onready var hitbox: Area2D = $Hitbox
@onready var hp_bar: ProgressBar = $EnemyUI/HPBar
@onready var posture_bar: ProgressBar = $EnemyUI/PostureBar
@onready var block_vfx: GPUParticles2D = $BlockVFX
@onready var state_label: Label = $StateLabel
@onready var attack_audio: AudioStreamPlayer2D = $AttackAudio
@onready var impact_audio: AudioStreamPlayer2D = $ImpactAudio
@onready var voice_audio: AudioStreamPlayer2D = $VoiceAudio
@onready var death_audio: AudioStreamPlayer2D = $DeathAudio

# Враг переиспользует боевые сэмплы игрока, но звучит ниже: Death Knight —
# крупнее и тяжелее, и по одному тону слышно, чей это удар. Позиционный
# AudioStreamPlayer2D + attenuation в сцене довершают: дальний враг тише
const BloodFx := preload("res://VFX/VFX_scene/blood_fx.gd")
const KnightFx := preload("res://VFX/VFX_scene/knight_fx.gd")
const GoldWisp := preload("res://VFX/VFX_scene/gold_wisp.gd")
const CharSize := preload("res://Player_scene/char_size.gd")
const SoundBank := preload("res://Levels/sound_bank.gd")
const ENEMY_SWING_SOUND := preload("res://Sound/melee_sound/swing.mp3")
const ENEMY_HIT_SOUND := preload("res://Sound/melee_sound/hit.mp3")
const ENEMY_DEATH_SOUND := preload("res://Sound/death_sound/death.mp3")
# Реакция на боль при получении урона — те же 4 файла, что и у игрока (уже
# заведён принцип "враг переиспользует боевые сэмплы игрока, но звучит ниже"
# через enemy_pitch_down в _play_enemy_sound). Раньше здесь заглушкой играл
# ENEMY_GRUNT_SOUNDS — тот же пул, что и на замахе атаки, теперь он остаётся
# только под атаку, а боль звучит отдельно
const ENEMY_HURT_SOUNDS := [
	preload("res://Sound/take_damage_sound/take_damage_sound_1.mp3"),
	preload("res://Sound/take_damage_sound/take_damage_sound_2.mp3"),
	preload("res://Sound/take_damage_sound/take_damage_sound_3.mp3"),
	preload("res://Sound/take_damage_sound/take_damage_sound_4.mp3"),
]
const ENEMY_GRUNT_SOUNDS := [
	preload("res://Sound/groaning_sound/attack1.mp3"),
	preload("res://Sound/groaning_sound/attack2.mp3"),
	preload("res://Sound/groaning_sound/attack3.mp3"),
]
@export var enemy_pitch_down := 0.78   # общий сдвиг тона вниз — "крупнее" игрока
@export var enemy_pitch_variation := 0.1
# Вскрик не на каждой атаке — иначе враг тараторит без остановки
@export var enemy_grunt_chance := 0.5

# ============== READY ==============

func _ready() -> void:
	randomize()
	# Общий размер врага (Player_scene/char_size.gd) — до _rest_scale ниже
	CharSize.apply(self, CharSize.ENEMY)

	health = max_health
	hp_bar.max_value = max_health
	hp_bar.value = health
	posture_bar.max_value = max_posture
	posture_bar.value = 0.0
	hp_bar.visible = false
	posture_bar.visible = false
	if state_label:
		state_label.visible = false  # отладочный флаг состояния над головой — скрыт
	attack_hitbox.body_entered.connect(_on_attack_body_entered)

	$Hurtbox.add_to_group("enemy_hurtbox")
	
	if vision_area:
		vision_area.body_entered.connect(_on_vision_body_entered)
		vision_area.body_exited.connect(_on_vision_body_exited)

	if hitbox:
		hitbox.area_entered.connect(_on_hitbox_area_entered)
		hitbox.body_entered.connect(_on_hitbox_hit)

	# Дистанции малы (preferred_distance/attack_range — десятки пикселей),
	# дефолтный target_desired_distance=10 у NavigationAgent2D для такого
	# масштаба слишком грубый — враг может считать путь пройденным, ещё не
	# дойдя вплотную
	nav_agent.path_desired_distance = 6.0
	nav_agent.target_desired_distance = 6.0
	nav_agent.avoidance_enabled = false

	_rest_scale = $AnimatedSprite2D.scale

	_change_state(State.IDLE)
	anim.animation_finished.connect(_on_animation_finished)


func _on_hitbox_area_entered(area: Area2D) -> void:
	if is_dead:
		return
	if _is_player_attack(area):
		var dmg = _get_damage_from(area)
		var source = area.get_parent()
		dmg = _hero_melee_damage(source, dmg)
		take_damage(dmg, source)


# ===================== НАВЫКИ ГЕРОЯ (Save/skill_trees.gd) =====================
# Герой сам считает свои бонусы — враг только спрашивает его в нужный момент и
# отдаёт своё состояние (не видит героя, удар в спину, блок, кровотечение).
# Нет у героя метода — всё как было

## Удар ближнего боя (меч рыцаря, кинжал Сигрид): итоговый урон по этому врагу.
## Зовётся ДО take_damage — пока враг ещё «не знает» о герое
func _hero_melee_damage(source, dmg: int) -> int:
	if is_instance_valid(source) and source.has_method("melee_damage_to"):
		return int(source.melee_damage_to(self, dmg))
	return dmg


## Множитель урона по стойкости от героя (удар в щит, парирование)
func _hero_posture_mult(source) -> float:
	if is_instance_valid(source) and source.has_method("posture_mult_vs"):
		return float(source.posture_mult_vs(self))
	return 1.0


## Враг ещё не заметил героя — для навыков скрытности (Нож в тени)
func is_unaware_of(hero: Node) -> bool:
	return not see_player or player != hero


## Герой бьёт со спины: он позади направления взгляда врага
func is_behind(hero: Node2D) -> bool:
	var to_hero := hero.global_position - global_position
	if to_hero == Vector2.ZERO or direction == Vector2.ZERO:
		return false
	return direction.normalized().dot(to_hero.normalized()) < -0.35


## Замедление (ловушка Сигрид, корни мага): не складывается — действует
## самое сильное, длительность берётся большая
var _slow_left := 0.0
var _slow_percent := 0.0

func apply_slow(percent: float, seconds: float) -> void:
	if is_dead:
		return
	if net_replica:
		Net.enemy_act(self, "slow", [percent, seconds])
		return
	if _slow_left <= 0.0 or percent >= _slow_percent:
		_slow_percent = percent
	_slow_left = maxf(_slow_left, seconds)


func _slow_mult() -> float:
	return 1.0 - clampf(_slow_percent, 0.0, 90.0) / 100.0 if _slow_left > 0.0 else 1.0


## Связан корнями (Оковы корней, Хлёст лозы Сольвейг — Player_scene/druid.gd):
## seconds секунд стоит на месте — ни шага, ни рывка, ни отлёта. Бить при
## этом может: корни держат ноги, а не руки
var _root_left := 0.0

func apply_root(seconds: float) -> void:
	if is_dead:
		return
	if net_replica:
		Net.enemy_act(self, "root", [seconds])
		return
	_root_left = maxf(_root_left, seconds)


func is_rooted() -> bool:
	return _root_left > 0.0 and not is_dead


## Радиус обнаружения героя с его навыками (Тихий шаг). Зона зрения
## масштабируется прямо — Area2D сама пересчитает, кто в ней
var _detect_mult := 1.0

func _update_detection_scale() -> void:
	# Ближайший герой, а не первый в группе: в коопе скрытность Сигрид не
	# должна прятать её товарища (у куклы союзника метода нет — множитель 1)
	var hero: Node2D = null
	var best := INF
	for h in get_tree().get_nodes_in_group("player"):
		if h is Node2D:
			var d := global_position.distance_squared_to((h as Node2D).global_position)
			if d < best:
				best = d
				hero = h
	var m := 1.0
	if hero and hero.has_method("detection_mult"):
		m = clampf(float(hero.detection_mult()), 0.2, 2.0)
	if not is_equal_approx(m, _detect_mult):
		_detect_mult = m
		if vision_area:
			vision_area.scale = Vector2.ONE * m

# И в атаке врага по игроку — используй receive_attack:
func _deal_damage_to_player() -> void:
	if player and player.has_method("receive_attack"):
		var attack_data = {
			"damage": get_attack_damage(),
			"source": self
		}
		player.receive_attack(attack_data)

# ============== PHYSICS ==============
func _physics_process(delta: float) -> void:
	if net_replica:
		_net_replica_step()
		return
	if is_dead:
		return
	# Санитизация от NaN: если позиция/скорость/направление стали нефинитными,
	# сбрасываем в безопасное состояние. Иначе NaN самораспространяется и
	# move_and_slide каждый кадр спамит "cannot be normalized", игра встаёт колом.
	if not (global_position.is_finite() and velocity.is_finite() and move_velocity.is_finite() and direction.is_finite()):
		if not _nan_reported:
			_nan_reported = true
			var _ppos: Vector2 = player.global_position if (player and is_instance_valid(player)) else Vector2(INF, INF)
			var _pvel: Vector2 = player.velocity if (player and is_instance_valid(player)) else Vector2(INF, INF)
			push_warning("[enemy NaN] state=%s pos=%s vel=%s mv=%s dir=%s home=%s wander=%s target=%s ppos=%s pvel=%s" % [State.keys()[current_state], global_position, velocity, move_velocity, direction, home_position, wander_target, target_position, _ppos, _pvel])
		if not home_position.is_finite():
			home_position = Vector2.ZERO
		if not global_position.is_finite():
			global_position = home_position
		if not wander_target.is_finite():
			wander_target = global_position
		velocity = Vector2.ZERO
		move_velocity = Vector2.ZERO
		direction = Vector2.DOWN
	if not _spawn_checked:
		_spawn_checked = true
		_free_from_obstacles()
		# Ещё раз чуть позже: коллизии тайлов и пропов могли появиться в
		# мире позже первого кадра врага
		get_tree().create_timer(0.5).timeout.connect(_free_from_obstacles)
	state_time += delta
	think_timer += delta
	_direction_change_cooldown = max(0.0, _direction_change_cooldown - delta)
	attack_cooldown_timer = max(0.0, attack_cooldown_timer - delta)
	if attack_cooldown_timer <= 0.0:
		can_attack = true
	# реген концентрации. В осторожной стойке блок держится постоянно — иначе
	# концентрация не восстанавливалась бы никогда; удар в щит всё равно
	# сбрасывает posture_regen_timer (take_damage)
	if (not is_blocking or current_state == State.GUARD) and posture > 0.0:
		posture_regen_timer += delta
		if posture_regen_timer >= posture_regen_delay:
			posture = max(0.0, posture - posture_regen_rate * delta)
	else:
		posture_regen_timer = 0.0
	if current_state not in [
		State.ATTACK,
		State.BLOCK,
		State.HIT_STUN,
		State.DEAD,
		State.PARRY,
		State.COUNTER,
		State.STAGGER,  # ← добавь
		State.EVADE
	]:
		if think_timer >= think_rate:
			think_timer = 0.0
			_decide_state()
	_update_state(delta)
	move_velocity = move_velocity.move_toward(
		Vector2.ZERO,
		friction * delta
	)
	if knockback_velocity != Vector2.ZERO:
		knockback_velocity = knockback_velocity.move_toward(Vector2.ZERO, friction * 2 * delta)
		velocity = knockback_velocity
	else:
		velocity = move_velocity * _slow_mult()
	if _slow_left > 0.0:
		_slow_left = maxf(_slow_left - delta, 0.0)
	_separate_from_player(delta)
	_separate_from_enemies(delta)
	if _root_left > 0.0:
		_root_left = maxf(_root_left - delta, 0.0)
		velocity = Vector2.ZERO
		knockback_velocity = Vector2.ZERO
		move_velocity = Vector2.ZERO
	if not velocity.is_finite():
		velocity = Vector2.ZERO
	move_and_slide()
	# Упёрлись в препятствие на бродилке — новая точка блуждания. Только если
	# реально встали: касание угла по пути навигации (враг скользит дальше)
	# раньше тоже сбивало маршрут каждые 0.8 с
	if current_state == State.WANDER and get_slide_collision_count() > 0 \
			and get_real_velocity().length() < _wander_speed * 0.3:
		if _direction_change_cooldown <= 0.0:
			_pick_new_wander_direction()
			_direction_change_cooldown = 0.8
	# таймеры парирования и контратаки

	if is_countering:
		counter_timer -= delta
		if counter_timer <= 0.0:
			is_countering = false
			_change_state(State.CHASE)
	
	state_label.text = State.keys()[current_state]

# move_and_slide() не расталкивает уже перекрывшиеся тела с нулевой скоростью —
# без этого враг может "прилипнуть" к игроку и отлепится только от столкновения со стеной.
# ВАЖНО: коррекция ограничена по скорости (separation_push_speed), а не мгновенная.
# Раньше global_position восстанавливалась на полную величину КАЖДЫЙ кадр — если
# игрок непрерывно шёл на врага, коррекция идеально компенсировала его движение,
# и враг просто ехал вместе с игроком 1-в-1 (особенно заметно в BLOCK/PARRY/COUNTER,
# где у врага move_velocity = 0 и больше ничего его не двигает). Ограничение скорости
# ломает это "идеальное слежение": если игрок давит быстрее, чем едет коррекция,
# дистанция реально уменьшается до настоящего физического столкновения капсул.
#
# НО: додж/перекат (dodge_speed=300, roll_speed=225) временно отключают коллизию
# с врагами и МОГУТ прогнать игрока глубоко "сквозь" врага за один рывок — а пока
# is_dodging/is_rolling мы коррекцию вообще не запускаем. Если после такого рывка
# просто ползти с ограниченной скоростью, глубокий нахлёст будет расползаться
# заметно долго ("прилипает, потом сам отлипает"). Поэтому: маленькие постоянные
# нахлёсты (игрок давит вплотную) — ползут с кэпом, а большие одноразовые
# нахлёсты (после доджа/переката) — снапаются мгновенно, как раньше.
@export var separation_push_speed := 140.0
@export var separation_snap_distance := 18.0

# .normalized() на векторе с NaN/Inf-компонентами — это и есть источник
# "Vector2 cannot be normalized" (не просто нулевая длина, её Godot нормализует
# молча в (0,0)). Если позиции двух тел совпали точно (после доджа/переката,
# скопления врагов), безопаснее взять запасное направление, чем звать
# normalized() на потенциально проблемном векторе.
func _safe_direction(vec: Vector2, fallback: Vector2 = Vector2.DOWN) -> Vector2:
	if vec.length() > 0.001 and vec.is_finite():
		return vec.normalized()
	return fallback

var _spawn_checked := false

## Враг появился внутри надгробия, ящика или стены (спавн пачкой с разбросом,
## ручная расстановка) — move_and_slide из такого не выталкивает, и враг
## навсегда застревал. Переносим в ближайшее свободное место: сперва на
## навмеш, иначе — поиском по расширяющимся кольцам
func _free_from_obstacles() -> void:
	if is_dead or not is_inside_tree() or not _overlaps_world(global_position):
		return
	var nav_map := nav_agent.get_navigation_map()
	if NavigationServer2D.map_get_iteration_id(nav_map) > 0:
		var p := NavigationServer2D.map_get_closest_point(nav_map, global_position)
		if p.is_finite() and p != Vector2.ZERO and p.distance_to(global_position) < 200.0 \
				and not _overlaps_world(p):
			_move_spawn_to(p)
			return
	for r in range(8, 161, 8):
		for i in 12:
			var p := global_position + Vector2.RIGHT.rotated(TAU * i / 12.0 + r * 0.37) * float(r)
			if not _overlaps_world(p):
				_move_spawn_to(p)
				return


func _move_spawn_to(p: Vector2) -> void:
	global_position = p
	# Дом бродилки — уже на свободном месте, а не внутри предмета
	if _home_set:
		home_position = p
		_pick_new_wander_direction()


## Пересекается ли тело врага, поставленное в точку at, со стенами и пропами
## (физический слой 1 — мир)
func _overlaps_world(at: Vector2) -> bool:
	var cs: CollisionShape2D = $CollisionShape2D
	if cs.shape == null:
		return false
	var q := PhysicsShapeQueryParameters2D.new()
	q.shape = cs.shape
	var t := cs.global_transform
	t.origin += at - global_position
	q.transform = t
	q.collision_mask = 1
	q.exclude = [get_rid()]
	return not get_world_2d().direct_space_state.intersect_shape(q, 1).is_empty()


# Сдвиг делаем через move_and_collide, а не прямой записью global_position:
# прямая запись игнорировала стены, и расталкивание вдавливало врага в них
func _separate_from_player(delta: float) -> void:
	if not player or not is_instance_valid(player):
		return
	# Пока игрок реально прокатывается/уворачивается на заметной скорости — не
	# расталкиваем, чтобы он проходил сквозь врагов. НО is_dodging/is_rolling
	# держатся до конца АНИМАЦИИ, а сама скорость рывка (dodge_velocity) гасится
	# заметно быстрее — если ориентироваться только на флаг, враг застревает на
	# слишком близкой (физически столкнулся) дистанции на весь хвост анимации,
	# и это выглядит как "прилип прямо во время доджа/переката".
	if (player.is_dodging or player.is_rolling) and player.dodge_velocity.length() > 20.0:
		return
	# во время своей атаки/контратаки враг подходит ближе, чтобы хитбокс доставал,
	# но всё равно не даём телам полностью наложиться
	var min_separation := 34.0
	if current_state in [State.ATTACK, State.COUNTER]:
		min_separation = 22.0
	var offset := global_position - player.global_position
	var dist := offset.length()
	if dist < min_separation:
		var dir := _safe_direction(offset)
		var needed := min_separation - dist
		if needed > separation_snap_distance:
			move_and_collide(dir * needed)
		else:
			move_and_collide(dir * min(needed, separation_push_speed * delta))

# Раздвигаем врагов друг от друга — без этого два врага могут оказаться
# почти в одной точке (пачка спавна, нокбэк и т.п.), и тогда move_and_slide
# сам пытается их разъединить и падает на normalize(0,0) ("Vector2 cannot
# be normalized"), потому что дистанция между центрами равна нулю
func _separate_from_enemies(delta: float) -> void:
	# Копим коррекцию от ВСЕХ близких врагов сразу и применяем один раз в
	# конце — а не сразу по каждому соседу по очереди. При скоплении 3+ врагов
	# последовательные коррекции могут частично гасить друг друга (оттолкнулись
	# от одного — придвинулись к другому), оставляя остаточное перекрытие,
	# на котором Godot спотыкается в своей собственной физике.
	var min_separation := 26.0
	var push := Vector2.ZERO
	var deepest_needed := 0.0
	for e in get_tree().get_nodes_in_group("enemy"):
		if e == self or not is_instance_valid(e) or e.is_dead:
			continue
		var offset: Vector2 = global_position - e.global_position
		var dist: float = offset.length()
		if dist < min_separation:
			# ровно наложенные тела — расталкиваем в случайную сторону,
			# а не normalized(), которое на нулевом/NaN векторе даёт (0,0)/NaN
			var dir: Vector2 = _safe_direction(offset, Vector2.RIGHT.rotated(randf() * TAU))
			var needed: float = (min_separation - dist) * 0.5
			push += dir * needed
			deepest_needed = max(deepest_needed, needed)

	if push == Vector2.ZERO:
		return
	if deepest_needed > separation_snap_distance:
		move_and_collide(push)
	else:
		var push_len := push.length()
		var capped_len: float = min(push_len, separation_push_speed * delta)
		move_and_collide(push * (capped_len / push_len))

# ============== AI ==============

func _effective_vision_range() -> float:
	var r := vision_range * _detect_mult
	if is_ranged_alert:
		r = max(r, ranged_alert_range)
	if pack_role == PackRole.RUSH:
		r = max(r, pack_rush_range)
	if squad_alert:
		r = max(r, squad_chase_range)
	return r

const HouseInterior := preload("res://Levels/house_interior.gd")

## Героя и врага разделяют стены дома, а враг ещё не в бою: он его не замечает
## (засада в доме ждёт, пока войдут; с улицы не видно того, кто внутри).
## Поднятый — стрелой, отрядом, уже в погоне — идёт следом и через дверь
func _behind_house_wall() -> bool:
	if is_ranged_alert or squad_alert or not current_state in [State.WANDER, State.IDLE]:
		return false
	return HouseInterior.separated(get_tree(), global_position, player.global_position)


# Пересчитывает роль в стае (см. PackRole). Зовётся из _decide_state, т.е.
# раз в think_rate — дёшево даже при толпе
func _update_pack_role() -> void:
	pack_role = PackRole.SOLO
	var hero: Node2D = player if (player and is_instance_valid(player)) else get_tree().get_first_node_in_group("player")
	if hero == null or not ("focused_enemy" in hero):
		return
	var focus: Node2D = hero.focused_enemy
	if not is_instance_valid(focus) or not focus.is_in_group("enemy") or focus.is_dead:
		focus = null

	var has_mates := false
	var focus_is_mate := false
	for e in get_tree().get_nodes_in_group("enemy"):
		if e == self or not is_instance_valid(e) or e.is_dead:
			continue
		if global_position.distance_to(e.global_position) > pack_radius:
			continue
		has_mates = true
		if e == focus:
			focus_is_mate = true
	if not has_mates:
		return

	var knows_player: bool = player == hero and see_player
	if focus == self:
		if focused_enemy_cautious and knows_player:
			pack_role = PackRole.CAUTIOUS
	elif focus_is_mate:
		# Игрок занят соседом — бежим на него, даже если сами его ещё не видели
		pack_role = PackRole.RUSH
		player = hero
		see_player = true
	elif focus == null and knows_player:
		pack_role = PackRole.CAUTIOUS
	# Фокус на ком-то вне нашей стаи — деремся как одиночка

# Лучника враг замечает так же, как рыцаря — только через обычную VisionArea.
# Издалека он себя выдаёт лишь попавшей стрелой (см. take_damage): тогда
# подстреленный и соседи в pack_alert_radius разом кидаются на него

# Поднимает тревогу соседним врагам — иначе на лучника реагирует только тот,
# кого он реально подстрелил, и толпа сходится по одному вместо разом
func _alert_nearby_allies(source: Node2D) -> void:
	for e in get_tree().get_nodes_in_group("enemy"):
		if e == self or not is_instance_valid(e) or e.is_dead or e.is_ranged_alert:
			continue
		if e.current_state in [
			State.DEAD, State.HIT_STUN, State.ATTACK,
			State.PARRY, State.COUNTER, State.BLOCK, State.EVADE
		]:
			continue
		var off: Vector2 = (e.global_position - global_position) / pack_alert_radius
		if off.length_squared() > 1.0:
			continue
		e.player = source
		e.see_player = true
		e.is_ranged_alert = true
		e._change_state(State.CHASE)

func _decide_state() -> void:
	if current_state in [
		State.DEAD,
		State.HIT_STUN,
		State.ATTACK,
		State.PARRY,    # ← добавь
		State.COUNTER,  # ← добавь
		State.EVADE
	]:
		return

	if current_state == State.BLOCK:
		return

	_update_detection_scale()
	_update_pack_role()
	_update_squad()

	# пробуем заблокировать если игрок атакует рядом. В осторожной стойке
	# блок решает сама _state_guard
	if player and is_instance_valid(player) and current_state != State.GUARD:
		if _is_player_in_range(attack_range * 1.5):
			if player.is_attacking and not is_blocking and not is_posture_broken and not is_player_berserk:
				_try_block()
				return
	
	if player and is_instance_valid(player) and not _behind_house_wall():

		if _is_player_in_range(_effective_vision_range()):

			var dist = global_position.distance_to(
				player.global_position
			)

			# Осторожная стая: вблизи — стойка блока, удар сама выбирает
			# _state_guard. За лучником издалека так не подкрадёшься —
			# там обычная погоня
			if pack_role == PackRole.CAUTIOUS and dist <= chase_range and not is_ranged_alert:
				_change_state(State.GUARD)
				return

			if dist <= attack_range and can_attack:
				_change_state(State.ATTACK)

			elif dist <= chase_range or is_ranged_alert or squad_alert or pack_role == PackRole.RUSH:
				_change_state(State.CHASE)

			else:
				_change_state(State.WANDER)

		else:
			is_ranged_alert = false
			squad_alert = false
			_change_state(State.WANDER)

	else:
		_change_state(State.WANDER)
		
	# контратака если игрок атакует во время нашего парирования
	if is_parrying and player and player.is_attacking and not is_player_berserk:
		is_parrying = false
		_change_state(State.COUNTER)
		return

## Парирование: звезда, кольца и искры там, где встречаются клинки — со
## стороны игрока, а не в центре врага (VFX/VFX_scene/knight_fx.gd).
## parry_vfx_scene (старая спрайтовая вспышка) больше не используется
func play_parry_vfx() -> void:
	var dir := _dir_to(player)
	KnightFx.parry(get_tree(), global_position + Vector2(0, -8) + dir * 22.0, dir)
	_net_ev("parry")


## Клинок попал по телу: черта-разрез и искры. Стрелы и магия — свои
## эффекты, здесь только ближний бой (рыцарь, лучница с мечом)
func _play_blade_impact(source: Node2D) -> void:
	if not is_instance_valid(source) or not source.is_in_group("player") \
			or source.is_in_group("ranged_player") or source.is_in_group("caster_player"):
		return
	var dir := -_dir_to(source)
	KnightFx.impact(get_tree(), global_position + Vector2(0, -8) - dir * 6.0, dir)


## Доворачивает врага к игроку, пока тот его бьёт (оглушение, стаггер, блок,
## парирование, контратака), и возвращает имя клипа base_<направление>. Если
## направление сменилось посреди клипа — переключаемся на тот же клип в новую
## сторону С ТОГО ЖЕ МЕСТА, а не с начала: иначе каждый поворот заново
## запускал бы реакцию на удар (и для parry_/stagger — её конец, на котором
## висят переходы в _on_animation_finished)
func _face_player_anim(delta: float, base: String) -> String:
	if player and is_instance_valid(player):
		_turn_toward(_dir_to(player), direction_smoothness * delta)
	var anim_name := base + "_" + _get_direction_name(direction)
	var cur := String(anim.current_animation)
	if cur != anim_name and cur.begins_with(base + "_") and anim.is_playing():
		var pos := anim.current_animation_position
		anim.play(anim_name)
		anim.seek(pos, true)
	return anim_name


## Плавный поворот взгляда по углу. Не lerp+normalized: при взгляде ровно в
## противоположную сторону тот на каждом кадре нормализуется обратно в
## исходный вектор, и враг так и стоит спиной
func _turn_toward(target_dir: Vector2, weight: float) -> void:
	if target_dir.length() < 0.001 or not target_dir.is_finite():
		return
	direction = direction.rotated(direction.angle_to(target_dir) * clampf(weight, 0.0, 1.0)).normalized()


## Направление от врага к цели (нет цели — куда смотрит враг)
func _dir_to(target: Node2D) -> Vector2:
	if is_instance_valid(target):
		var d := target.global_position - global_position
		if d.length() > 0.001:
			return d.normalized()
	return direction


## Щит и клинок закрывают только фронт: удар засчитывается в блок/парирование,
## только если бьющий спереди — в пределах block_front_dot от взгляда врага.
## Источник неизвестен — считаем, что спереди
@export_range(-1.0, 1.0) var block_front_dot := 0.0

func _is_guarding_against(source: Node2D) -> bool:
	if not is_instance_valid(source):
		return true
	var d := source.global_position - global_position
	if d.length() < 0.001:
		return true
	return direction.dot(d.normalized()) > block_front_dot


## Удары лучницы (стрелы, меч, выпад) врага не отбрасывают — только ранят и
## оглушают. Остальные (рыцарь, маг) толкают как раньше
func _pushes(source: Node) -> bool:
	return is_instance_valid(source) and not source.is_in_group("archer_player")

## Кровь от попадания: брызги летят от того, кто ударил, и сильнее, чем больше
## урон (зовётся уже после вычета здоровья — добивающий удар брызжет сильнее
## всех). kind — вид брызг (BloodFx.Kind), по умолчанию — по тому, кто ударил
func play_blood_vfx(source: Node2D = null, amount := 1.0, kind := -1) -> void:
	var from: Node2D = source if is_instance_valid(source) else (player as Node2D)
	if not bleeds:
		_play_bloodless_hit(from, amount)
		return
	BloodFx.hit(self, from, BloodFx.power_for(amount, max_health, health <= 0), kind)

## Крови нет (скелеты) — вместо брызг и лужи свой эффект попадания у подвида
@export var bleeds := true

func _play_bloodless_hit(_source: Node2D, _amount: float) -> void:
	pass

func _update_state(delta: float) -> void:
	match current_state:

		State.IDLE:
			_state_idle(delta)

		State.WANDER:
			_state_wander(delta)

		State.CHASE:
			_state_chase(delta)

		State.ATTACK:
			_state_attack(delta)

		State.HIT_STUN:
			_state_hit_stun(delta)

		State.BLOCK:
			_state_block(delta)

		State.DEAD:
			pass

		State.PARRY:
			_state_parry(delta)

		State.COUNTER:
			_state_counter(delta)
		State.STAGGER:
			_state_stagger(delta)
		State.GUARD:
			_state_guard(delta)
		State.EVADE:
			_state_evade(delta)

## Уклонение есть только у подвидов (ловкий скелет) — у базового врага сюда
## не попадают, но на всякий случай сразу возвращаемся в погоню
func _state_evade(_delta: float) -> void:
	_change_state(State.CHASE)

## Какую атаку играть на входе в ATTACK. Подвиды переопределяют — и тут же
## могут подстроить урон/скорость/момент удара под выбранный замах
func _pick_attack_anim() -> String:
	return ["attack", "attack2"].pick_random()

# ============== STATE MACHINE ==============

func _change_state(new_state: State) -> void:
	if current_state == new_state:
		return

	# Ловим ЛЮБОЙ уход из ATTACK, а не только через _exit_attack() — врага
	# могли застаннить/убить/парировать прямо посреди замаха (HIT_STUN,
	# STAGGER, DEAD и т.п. переключают состояние напрямую, не заходя в
	# _exit_attack), и без этой подстраховки зацикленный tween пульсации
	# телеграфа так и продолжил бы дёргать scale/modulate до бесконечности
	if current_state == State.ATTACK and _telegraph_tween:
		_stop_attack_telegraph()
	# Щит стойки опускается при любом выходе из неё (BLOCK ниже поднимет свой)
	if current_state == State.GUARD:
		is_blocking = false

	current_state = new_state
	state_time = 0.0

	# Под ударами враг всегда лицом к игроку: оглушение, стаггер, блок и
	# парирование начинаются сразу в его сторону, а не туда, куда враг
	# смотрел до этого (например, пятясь). Удар в спину по-прежнему проходит
	# мимо щита — проверка _is_guarding_against в take_damage идёт ДО смены
	# состояния
	if new_state in [State.HIT_STUN, State.STAGGER, State.BLOCK, State.PARRY, State.COUNTER] \
			and player and is_instance_valid(player):
		direction = _dir_to(player)

	match new_state:

		State.COUNTER:
			move_velocity = Vector2.ZERO
			is_countering = true
			counter_timer = counter_duration
			attack_active = true
			hit_targets.clear()
			_update_attack_shape()
			# стан игрока — только если он в досягаемости (не издалека)
			if player and player.has_method("receive_parry") and _is_player_in_range(attack_range * 1.4):
				player.receive_parry(pummel_posture_damage)

		State.IDLE:
			move_velocity = Vector2.ZERO

		State.WANDER:
			# Разгон бродилки — с текущей скорости, а не с прошлого раза
			_wander_speed = move_velocity.length()
			_stuck_time = 0.0
			_stuck_from = global_position
			# Цель навигации осталась от погони — путь к посту строим заново
			_post_nav_target = Vector2.INF

		State.CHASE:
			pass

		State.ATTACK:
			move_velocity = Vector2.ZERO
			attack_started = false
			if player:
				var to_player := player.global_position - global_position
				# на случай точного совпадения позиций (после доджа/переката,
				# скопления врагов и т.п.) — не даём normalized() получить (0,0)
				if to_player.length() > 0.001:
					direction = to_player.normalized()
			can_attack = false
			hit_targets.clear()
			_update_attack_shape()
			# рандомно выбираем атаку
			current_attack_anim = _pick_attack_anim()
			attack_direction_name = _get_direction_name(direction)
			# Замах показывает НАСТОЯЩИЙ свинг оружия, а не заглушку с цветом —
			# парирование завязано на чтение движения врага, а не на вспышку
			# (см. _state_attack). Проигрываем чуть медленнее (attack_speed_scale)
			# — так замах читается яснее и оставляет больше времени на реакцию.
			# current_animation_length — "сырая" длина клипа БЕЗ учёта скорости
			# воспроизведения, поэтому реальную длительность считаем сами
			_play_animation(current_attack_anim, attack_speed_scale)
			_play_attack_sound()
			_net_ev("attack_sound")
			_attack_windup_time = anim.current_animation_length / attack_speed_scale
			# Удар засчитывается не в конце анимации, а в её середине —
			# клинок долетает до цели раньше, чем доигрывает весь замах и
			# возврат в стойку. Остаток клипа после этой точки — чистый
			# доигрыш, уже не завязанный на попадание
			_attack_impact_time = _attack_windup_time * attack_impact_fraction
			_trigger_attack_telegraph(_attack_impact_time)

		State.HIT_STUN:
			move_velocity = Vector2.ZERO
			knockback_velocity = Vector2.ZERO
			hit_stun_timer = 1.0
			print("hit_stun_timer установлен: ", hit_stun_timer)

		State.BLOCK:
			move_velocity = Vector2.ZERO
			is_blocking = true
			block_hold_timer = block_hold_time

		State.DEAD:
			_on_dead()
			
		State.PARRY:
			move_velocity = Vector2.ZERO
			is_parrying = true
			parry_timer = parry_window
			var anim_name = "parry_" + _get_direction_name(direction)
			anim.play(anim_name)
		
		State.STAGGER:
			move_velocity = Vector2.ZERO
			attack_active = false

		State.GUARD:
			_guard_pressing = false
			_guard_saw_attack = false
			_guard_strike_timer = randf_range(guard_strike_min, guard_strike_max)


# ============== СОСТОЯНИЯ ==============
# IDLE

func _state_idle(_delta: float) -> void:

	# Полная остановка
	move_velocity = Vector2.ZERO

	# Idle анимация
	_play_animation("idle")

# ===================== WANDER =====================

## Отряд (зовётся из _decide_state): увидел героя сам — поднять всех;
## убежал за героем слишком далеко от поста — бросить погоню и вернуться
func _update_squad() -> void:
	if squad == null or not is_instance_valid(squad):
		return
	_squad_calm = maxf(_squad_calm - think_rate, 0.0)
	if squad_alert and on_post and global_position.distance_to(post_position) > squad_leash:
		squad_alert = false
		is_ranged_alert = false
		_squad_calm = 4.0
		return
	if not squad_alert and _squad_calm <= 0.0 and see_player and player and is_instance_valid(player) \
			and _is_player_in_range(_effective_vision_range()):
		squad.call("raise_alarm", self, player, true)


## Пост вне боя: дойти до своей точки (или держаться за движущейся точкой
## патруля) и стоять лицом к post_facing, изредка поводя головой
func _state_post(delta: float) -> void:
	var cruise := walk_speed * wander_speed_multiplier
	var to_post := post_position - global_position
	var dist := to_post.length()
	if dist > (5.0 if post_moving else 12.0):
		# Путь пересчитываем, только когда точка заметно сдвинулась —
		# у патруля она движется каждый кадр
		if _post_nav_target.distance_to(post_position) > 16.0:
			_post_nav_target = post_position
			nav_agent.target_position = post_position
		var want_dir := _nav_direction_to(to_post / dist)
		_turn_toward(want_dir, wander_turn_rate * delta)
		# Издалека (после боя) — обычным шагом; в строю — подстраиваемся
		# под ход точки, чтобы не дёргаться "иду-стою"
		var want := walk_speed if dist > 90.0 else cruise * clampf(dist / 22.0, 0.4, 1.35)
		want *= lerpf(0.5, 1.0, clampf(direction.dot(want_dir), 0.0, 1.0))
		_wander_speed = move_toward(_wander_speed, want, walk_speed / wander_ease_time * delta)
		move_velocity = direction * _wander_speed
		_play_animation("walk", _wander_anim_speed())
		return
	_wander_speed = move_toward(_wander_speed, 0.0, cruise / wander_ease_time * delta)
	if _wander_speed > 1.0:
		move_velocity = direction * _wander_speed
		_play_animation("walk", _wander_anim_speed())
	else:
		move_velocity = Vector2.ZERO
		_play_animation("idle")
	_post_look_timer -= delta
	if _post_look_timer <= 0.0:
		_post_look_timer = randf_range(2.0, 4.5)
		_post_look_dir = post_facing
		if not post_moving and randf() < 0.6:
			_post_look_dir = post_facing.rotated(randf_range(-post_look, post_look))
	_turn_toward(_post_look_dir, wander_turn_rate * (1.0 if post_moving else 0.35) * delta)


func _state_wander(delta: float) -> void:
	if on_post:
		_state_post(delta)
		return
	# «Дом» фиксируем на первой точке блуждания (для заспавненных врагов
	# позиция выставляется уже после _ready, поэтому берём её здесь)
	if not _home_set:
		home_position = global_position
		_home_set = true
		_pick_new_wander_direction()

	var cruise := walk_speed * wander_speed_multiplier

	# Пауза на месте — враг стоит и осматривается. Сначала плавно тормозит
	# (не встаёт как вкопанный), потом медленно поворачивает голову
	if wander_pause_timer > 0.0:
		wander_pause_timer -= delta
		_wander_speed = move_toward(_wander_speed, 0.0, cruise / wander_ease_time * delta)
		if _wander_speed > 1.0:
			move_velocity = direction * _wander_speed
			_play_animation("walk", _wander_anim_speed())
		else:
			move_velocity = Vector2.ZERO
			_turn_toward(_wander_look_dir, wander_turn_rate * 0.35 * delta)
			_play_animation("idle")
		_stuck_time = 0.0
		_stuck_from = global_position
		return

	var to_target := wander_target - global_position
	var dist := to_target.length()

	# Дошли до точки — пауза, затем новая точка
	if dist < 12.0:
		wander_pause_timer = randf_range(wander_pause_min, wander_pause_max)
		_wander_look_dir = direction.rotated(randf_range(-1.2, 1.2))
		_pick_new_wander_direction()
		return

	# Застряли (стена/дерево) — новая точка. Считаем по окну в полсекунды,
	# а не по кадру: раньше "застрял" = сдвиг < 0.5 px за кадр, а медленный
	# враг (~25 px/с = 0.4 px за кадр) считался застрявшим ВСЕГДА и каждые
	# полсекунды хватал новую случайную точку — отсюда дёрганая бродилка
	_stuck_time += delta
	if _stuck_time >= 0.6:
		if global_position.distance_to(_stuck_from) < _wander_speed * _stuck_time * 0.25:
			_pick_new_wander_direction()
		_stuck_time = 0.0
		_stuck_from = global_position

	# Идём по пути навигации, а не по прямой: иначе враг упирается в стену
	# или дерево между собой и точкой блуждания. Цель агента могла остаться
	# от погони — возвращаем её на точку блуждания
	if nav_agent.target_position != wander_target:
		nav_agent.target_position = wander_target
	var target_dir := _nav_direction_to(to_target / dist)
	# Плавный поворот по дуге и плавный разгон — шаг, а не рывок
	_turn_toward(target_dir, wander_turn_rate * delta)
	# На крутом повороте сбавляем ход — не скользим боком
	var align := clampf(direction.dot(target_dir), 0.0, 1.0)
	var want := cruise * lerpf(0.45, 1.0, align)
	_wander_speed = move_toward(_wander_speed, want, cruise / wander_ease_time * delta)
	move_velocity = direction * _wander_speed
	_play_animation("walk", _wander_anim_speed())


## Шаги в такт скорости: медленный враг и переставляет ноги медленнее,
## иначе ноги "буксуют" по земле
func _wander_anim_speed() -> float:
	return clampf(_wander_speed / maxf(walk_speed, 1.0), 0.6, 1.0)

func _pick_new_wander_direction() -> void:
	# Случайный шаг от ТЕКУЩЕЙ позиции на случайную длину — так враг реально
	# обходит территорию, а не орбитирует вокруг одной точки. Направление
	# чаще всего — примерно "куда шёл" (плавная петляющая прогулка), и лишь
	# иногда совсем новое: полностью случайный угол каждый раз выглядел как
	# метания туда-сюда
	var angle := randf() * TAU
	if randf() < wander_keep_heading:
		angle = direction.angle() + randf_range(-1.1, 1.1)
	var step := randf_range(wander_step_min, wander_step_max)
	var candidate := global_position + Vector2(cos(angle), sin(angle)) * step

	# Мягкий поводок: если предложенный шаг уводит слишком далеко от точки
	# спавна — вместо жёсткого ограничения направляем шаг обратно к дому,
	# так враг сам "спохватывается" и возвращается в свою зону патрулирования
	if candidate.distance_to(home_position) > patrol_leash_radius:
		var back_dir := (home_position - global_position).normalized()
		if back_dir == Vector2.ZERO:
			back_dir = -Vector2(cos(angle), sin(angle))
		candidate = global_position + back_dir * step

	# Точка внутри стены/дерева недостижима — притягиваем её к ближайшему
	# месту на навмеше (пока навмеш не запечён, карта пустая — оставляем как есть)
	var nav_map := nav_agent.get_navigation_map()
	if NavigationServer2D.map_get_iteration_id(nav_map) > 0:
		var snapped := NavigationServer2D.map_get_closest_point(nav_map, candidate)
		if snapped.is_finite() and snapped != Vector2.ZERO:
			candidate = snapped

	wander_target = candidate
	nav_agent.target_position = wander_target

## Направление к следующей точке пути навигации. Нет пути (навмеш ещё
## печётся или цель вне его) — запасное направление по прямой
func _nav_direction_to(fallback: Vector2) -> Vector2:
	var next: Vector2 = nav_agent.get_next_path_position()
	return _safe_direction(next - global_position, fallback)

# ===================== CHASE =====================
func _state_chase(delta: float) -> void:
	if not player or not is_instance_valid(player):
		_change_state(State.WANDER)
		return

	if not _is_player_in_range(_effective_vision_range()):
		is_ranged_alert = false
		squad_alert = false
		_change_state(State.WANDER)
		return

	target_refresh_timer -= delta
	if target_refresh_timer <= 0.0:
		target_position = player.global_position + player.velocity * prediction_strength
		target_refresh_timer = target_refresh_interval
		nav_agent.target_position = target_position

	var to_player := target_position - global_position
	var dist := to_player.length()

	if dist == 0:
		move_velocity = Vector2.ZERO
		return

	var dir := to_player / dist
	var error := dist - preferred_distance

	# если слишком близко — останавливаемся полностью (но смотрим на игрока)
	if dist < preferred_distance * 0.5:
		move_velocity = Vector2.ZERO
		_turn_toward(dir, direction_smoothness * delta)
		_play_animation("idle")
		return

	if abs(error) > 5.0 and error < 0.0:
		# Слишком близко — пятимся назад ЛИЦОМ к игроку, а не разворачиваемся
		# к нему спиной: раньше взгляд шёл за направлением отступления, и под
		# градом ударов (игрок давит вплотную) враг постоянно отворачивался.
		# Отступление — прямой линией: это всегда дистанция внутри
		# preferred_distance, там стен между врагом и целью не бывает
		_turn_toward(dir, direction_smoothness * delta)
		move_velocity = -dir * walk_speed * backpedal_speed_multiplier
		_play_animation("walk")
	elif abs(error) > 5.0:
		# Идём К цели — по пути навигации (NavigationAgent2D), а не
		# напролом по прямой: иначе враг застревает, упираясь в стену
		# между собой и игроком/лучником
		var move_dir := _nav_direction_to(dir)
		direction = direction.lerp(move_dir, direction_smoothness * delta).normalized()

		if is_ranged_alert or pack_role == PackRole.RUSH:
			# Рывок стаи (игрок занят соседом) — бежим, пока не настигнем.
			# Погоня за лучником — тут важна скорость закрытия дистанции, а
			# не "убегает ли он". Если решать по флаг-скорости игрока, как
			# ниже, враг трусцой идёт на стоящего лучника, и тот безнаказанно
			# отстреливается на месте
			move_velocity = direction * run_speed
			_play_animation("run")
		else:
			# Смотрим как быстро игрок убегает ОТ нас
			# dot > 0 означает что игрок движется в сторону от врага
			var player_flee_speed :float = player.velocity.dot(dir)

			if player_flee_speed > walk_speed * 0.4:
				# Игрок убегает достаточно быстро — бежим
				move_velocity = direction * run_speed
				_play_animation("run")
			else:
				# Игрок стоит или идёт — просто идём
				move_velocity = direction * walk_speed
				_play_animation("walk")
	else:
		move_velocity = Vector2.ZERO
		# На удобной дистанции стоим лицом к игроку
		_turn_toward(dir, direction_smoothness * delta)
		_play_animation("idle")

# ===================== GUARD =====================
# Осторожная стойка в стае: подходим на guard_distance и стоим лицом к игроку
# с поднятым щитом. Раз в guard_strike_min..max секунд опускаем щит и идём на
# удар — это и есть окно, в которое игрок может наказать. Если игрок в этот
# момент сам замахнулся, враг скорее всего (guard_block_chance) передумает и
# снова закроется. Уходом из стойки (роль сменилась, игрок отбежал) управляет
# _decide_state
func _state_guard(delta: float) -> void:
	if not player or not is_instance_valid(player):
		_change_state(State.WANDER)
		return

	var to_player := player.global_position - global_position
	var dist := to_player.length()
	var dir := _safe_direction(to_player, direction)
	direction = direction.lerp(dir, direction_smoothness * delta).normalized()

	# Реагируем на НАЧАЛО замаха игрока, а не на каждый его кадр — иначе шанс
	# блока перебрасывался бы 60 раз в секунду и стал бы фактически 100%
	var attacking: bool = player.is_attacking
	if attacking and not _guard_saw_attack and _guard_pressing and dist <= attack_range * 1.5:
		if randf() < guard_block_chance:
			_guard_pressing = false
			_guard_strike_timer = randf_range(guard_strike_min, guard_strike_max) * 0.5
	_guard_saw_attack = attacking

	if not _guard_pressing:
		_guard_strike_timer -= delta
		if _guard_strike_timer <= 0.0 and can_attack:
			_guard_pressing = true

	if _guard_pressing:
		is_blocking = false
		if dist <= attack_range:
			_change_state(State.ATTACK)
			return
		_guard_move_toward(to_player, dist, walk_speed, delta)
		return

	if dist > guard_distance + 24.0:
		# Далеко от стойки — подходим, щит опущен (блок на ходу смотрелся бы
		# как скольжение статичной позы)
		is_blocking = false
		_guard_move_toward(to_player, dist, walk_speed * 0.8, delta)
		return

	is_blocking = true
	move_velocity = Vector2.ZERO
	var anim_name := "block_" + _get_direction_name(direction)
	if anim.current_animation != anim_name:
		anim.play(anim_name)


func _guard_move_toward(to_player: Vector2, dist: float, speed: float, delta: float) -> void:
	target_refresh_timer -= delta
	if target_refresh_timer <= 0.0:
		target_refresh_timer = target_refresh_interval
		nav_agent.target_position = player.global_position
	var move_dir := _nav_direction_to(to_player / max(dist, 0.001))
	direction = direction.lerp(move_dir, direction_smoothness * delta).normalized()
	move_velocity = direction * speed
	_play_animation("walk")

# Публичный признак "вот-вот ударю" — читает его блок игрока (player.gd,
# _find_incoming_attacker), чтобы понять, когда переключаться на анимацию
# парирования вместо обычного блока. Не заглядывает в приватные таймеры
# врага напрямую — отдаёт готовый bool через один явный вызов.
# Истинно от (impact - lead_time) и ДО КОНЦА замаха включительно, а не
# гаснет ровно в момент удара: порядок обработки _physics_process у разных
# нод не гарантирован, и если закрыть окно точно на _attack_impact_time,
# на кадре самого попадания оно могло бы уже читаться как false в
# зависимости от того, кто раньше отработал в этом кадре — игрок или враг
func is_about_to_strike(lead_time: float) -> bool:
	if current_state != State.ATTACK or is_dead:
		return false
	# Окно держится от (impact - lead_time) до КОРОТКОГО фиксированного
	# запаса ПОСЛЕ удара (не до конца замаха!). Раньше верхней границы не
	# было вообще — окно оставалось открытым всю добивочную часть анимации
	# после попадания, из-за чего ЛЮБОЙ блокированный удар засчитывался как
	# идеальное парирование. 0.08с — это только страховка на случай, если
	# player.gd успел обновить is_parrying на кадр позже, чем враг долетел
	# ударом в этот же кадр, а не намеренное окно для парирования
	var since_impact := state_time - _attack_impact_time
	return since_impact >= -lead_time and since_impact <= 0.08


var attack_direction_name := ""  # добавь в переменные
func _state_attack(_delta: float) -> void:
	move_velocity = Vector2.ZERO

	# Игрок исчез — прерываем атаку. Проверяем на ЛЮБОЙ фазе (замах или уже
	# бьёт), а не только после активации хитбокса — иначе враг доигрывал бы
	# замах против пустоты
	if not player or not is_instance_valid(player):
		_exit_attack()
		_change_state(State.WANDER)
		return

	if not attack_started:
		# Хитбокс активируется в _attack_impact_time — момент ВНУТРИ реальной
		# анимации замаха (см. _change_state), а не когда она полностью
		# доиграет. Раньше ждали конец всего клипа — смотрелось неестественно:
		# клинок уже давно долетел до цели по картинке, а урон всё ещё не
		# шёл. Оставшиеся кадры после этой точки — чистый доигрыш/возврат в
		# стойку, уже никак не завязанный на попадание. Парировать/уворачиваться
		# нужно по движению оружия, а не по цветной вспышке — та осталась лишь
		# фоновой подсказкой (см. _trigger_attack_telegraph)
		if state_time < _attack_impact_time:
			return
		# Направление НЕ переприцеливаем здесь специально: свинг уже играет
		# в направлении, зафиксированном в момент входа в замах (иначе хитбокс
		# бил бы не туда же, куда визуально размахивается оружие). Раньше
		# переприцел был нужен, пока замах был невидимой паузой без всякого
		# движения — теперь то, что видит игрок, и есть честная цель удара
		attack_started = true
		attack_active = true
		attack_hit_window = true
		hit_targets.clear()
		_update_attack_shape()
		_stop_attack_telegraph()

	# Прямой опрос перекрытия каждый кадр, пока хитбокс активен — подстраховка
	# к сигналу body_entered. На самом первом кадре активации форма ещё
	# физически выключена (disabled=false применится позже, на следующий кадр,
	# через call_deferred в _update_attack_shape), так что опрос ничего не
	# найдёт — но со следующего кадра он надёжно поймает игрока, даже если тот
	# уже стоял в зоне, а не только что в неё зашёл
	if attack_active:
		for body in attack_hitbox.get_overlapping_bodies():
			_try_hit_body(body)


func _exit_attack() -> void:
	attack_active = false
	attack_hit_window = false
	attack_started = false
	attack_shape.call_deferred("set", "disabled", true)
	attack_cooldown_timer = attack_cooldown
	# Атака могла прерваться прямо посреди замаха (игрок исчез, врага
	# застаннило и т.п.) — гасим пульсацию телеграфа и здесь тоже, иначе
	# зацикленный tween так и продолжит дёргать scale/modulate до бесконечности
	_stop_attack_telegraph()
# =========================================================
# HIT STUN
# =========================================================
func _state_hit_stun(delta: float) -> void:
	# НЕ обнуляем move_velocity сразу — даём нокбэку сработать
	hit_stun_timer -= delta
	
	var anim_name := _face_player_anim(delta, "take_damage")
	if anim.current_animation != anim_name or not anim.is_playing():
		anim.play(anim_name)
	
	if hit_stun_timer <= 0.0:
		move_velocity = Vector2.ZERO
		_change_state(State.CHASE)

# ===================== ANIMATION =====================
func _play_animation(state: String, speed := 1.0) -> void:
	var dir_name = _get_direction_name(direction)

	# маппинг правильных имён анимаций
	var anim_map = {
		"idle": "idle2",
		"walk": "walk",
		"run": "run",
		"attack": "attack",
		"attack2": "attack2",
		"attack3": "attack3",
		"stagger": "stagger",   # ← сюда
		"stagger2": "stagger2",
		"stagger3": "stagger3",
		"take_damage": "take_damage",
		"block": "block",
		"parry": "parry",
		"pummel": "pummel",
		"die": "die"
	}

	# Ходьба/бег/стойка: сторона из 8 меняется с запасом — враг, идущий почти
	# по границе двух сторон, не мигает между ними каждый кадр
	if state in LOCO_ANIMS:
		dir_name = _sticky_direction_name()

	var mapped = anim_map.get(state, state)
	var anim_name = mapped + "_" + dir_name
	if anim.current_animation == anim_name and anim.is_playing():
		# Тот же клип, другая скорость (разгон бродилки) — меняем темп с того
		# же места, не перезапуская шаг
		if absf(anim.get_playing_speed() - speed) > 0.05:
			var pos := anim.current_animation_position
			anim.play(anim_name, -1, speed)
			anim.seek(pos, true)
		return
	# custom_speed, а не persistent anim.speed_scale — замедление действует
	# только на ЭТОТ конкретный проигрыш, не остаётся висеть на следующих
	# анимациях (idle/walk и т.п.), сбрасывать вручную не нужно
	anim.play(anim_name, -1, speed)


const LOCO_ANIMS := ["idle", "walk", "run", "backwards", "strafe_cw", "strafe_ccw"]
const DIR_ANGLES := {
	"right": 0.0, "down_right": PI * 0.25, "down": PI * 0.5, "down_left": PI * 0.75,
	"left": PI, "up_left": -PI * 0.75, "up": -PI * 0.5, "up_right": -PI * 0.25,
}

## Сторона для ходьбы с гистерезисом: держим прежнюю, пока взгляд не ушёл
## за её сектор (±22.5°) с запасом
func _sticky_direction_name() -> String:
	var cur: float = DIR_ANGLES.get(last_anim_direction, PI * 0.5)
	if direction.length() > 0.1 and absf(wrapf(direction.angle() - cur, -PI, PI)) < PI / 8.0 + 0.14:
		return last_anim_direction
	last_anim_direction = _get_direction_name(direction)
	return last_anim_direction


func _get_direction_name(dir: Vector2) -> String:
	if dir.length() < 0.1:
		dir = Vector2.DOWN

	var angle = dir.angle()
	var pi_8 = PI / 8.0

	if angle >= -pi_8 and angle < pi_8:
		return "right"
	elif angle >= pi_8 and angle < 3 * pi_8:
		return "down_right"
	elif angle >= 3 * pi_8 and angle < 5 * pi_8:
		return "down"
	elif angle >= 5 * pi_8 and angle < 7 * pi_8:
		return "down_left"
	elif angle >= 7 * pi_8 or angle < -7 * pi_8:
		return "left"
	elif angle >= -7 * pi_8 and angle < -5 * pi_8:
		return "up_left"
	elif angle >= -5 * pi_8 and angle < -3 * pi_8:
		return "up"
	else:
		return "up_right"
	
	

# ===================== ATTACK DAMAGE FIX =====================

func _on_attack_body_entered(body: Node2D) -> void:
	_try_hit_body(body)


# Основная логика попадания — вынесена из сигнала body_entered в отдельную
# функцию, потому что теперь вызывается из ДВУХ мест: из самого сигнала (для
# игрока, который заходит в зону хитбокса ПОСЛЕ его активации) и из прямого
# опроса get_overlapping_bodies() в _state_attack (для игрока, который уже
# стоял в зоне ДО активации — body_entered ловит только момент входа, а форма
# включается с задержкой в кадр через call_deferred, из-за чего этот случай
# мог остаться незамеченным движком)
func _try_hit_body(body: Node2D) -> void:
	if is_dead:
		return

	# атака не активна → урона нет
	if not attack_active:
		return

	# уже бил этого юнита в этой атаке
	if body in hit_targets:
		return

	if body.is_in_group("player"):
		# Хитбокс замаха не видит стен: враг, вставший вплотную к тонкой
		# преграде (пелена в воротах босса), рубил героя сквозь неё
		if not _melee_reach_clear(body):
			return
		if body.has_method("receive_attack"):
			var attack_data = {
				"damage": get_attack_damage(),
				"source": self
			}
			body.receive_attack(attack_data)
			hit_targets.append(body)  # ← добавь
			_play_impact_sound()
			_net_ev("impact")


## Нет ли стены (слой 1) между врагом и тем, кого задел его замах
func _melee_reach_clear(body: Node2D) -> bool:
	var q := PhysicsRayQueryParameters2D.create(global_position, body.global_position, 1)
	q.exclude = [get_rid()]
	return get_world_2d().direct_space_state.intersect_ray(q).is_empty()


# ===================== HIT DAMAGE =====================

## Отброс. У копии (кооп) — не двигает её саму, а уходит настоящему врагу
var knockback_velocity := Vector2.ZERO:
	set(v):
		if net_replica:
			if v != Vector2.ZERO and not is_dead:
				Net.enemy_act(self, "push", [v])
			return
		knockback_velocity = v

## unblockable — удар, который нельзя ни парировать, ни заблокировать
## (столп огня мага, mage_pillar.gd): проходит мимо обеих проверок ниже
func take_damage(amount: int, source: Node2D = null, unblockable := false) -> void:
	if is_dead:
		return
	if net_replica:
		_net_forward_damage(amount, source, unblockable)
		return

	# Любой попавший удар выдаёт позицию атакующего — даже если это стрела
	# лучника, прилетевшая издалека, задолго до того, как враг физически
	# зашёл бы в VisionArea. Обычный ближний vision_range на это не рассчитан
	if source and is_instance_valid(source) and source.is_in_group("player"):
		player = source
		see_player = true
		# Ранили — поднимаем свой отряд, даже если героя никто не видел
		if squad and is_instance_valid(squad):
			squad.call("raise_alarm", self, source, false)
		# Выстрел лучника поднимает стаю всегда, даже в упор — иначе стрела
		# с близкой дистанции будила бы только того, в кого попала
		var is_ranged_shot: bool = source.is_in_group("ranged_player")
		if not is_ranged_alert and (is_ranged_shot or global_position.distance_to(source.global_position) > attack_range * 2.0):
			is_ranged_alert = true
			_alert_nearby_allies(source)

	# Концентрация пробита — следующий удар героя не ранит, а добивает
	# (VFX/juice.gd::execution): кровь, ударная волна, замедление, наезд камеры
	if is_posture_broken and is_instance_valid(source) and source.is_in_group("player"):
		_execute_by(source)
		return

	# Безумие Берсерка — ломает защиту врага с первого удара: без блока, парирования и контратаки
	if is_player_berserk:
		is_parrying = false
		is_blocking = false
		health -= amount
		hp_bar.visible = true
		hp_bar.value = health
		_trigger_damage_flash()
		play_blood_vfx(source, amount)
		_play_blade_impact(source)
		_play_hurt_sound()
		_net_ev("hurt")

		if health <= 0:
			health = 0
			is_dead = true
			_change_state(State.DEAD)
		else:
			_trigger_stagger()
		Juice.hit(self, source, amount, is_dead)
		_notify_weapon_hit(source, false)

		if _pushes(source) and not is_dead:
			var knockback_dir := _safe_direction(global_position - source.global_position)
			knockback_velocity = knockback_dir * 150.0
		return

	# Щит и клинок закрывают только фронт. В стойке блока враг доворачивается
	# за игроком плавно (_face_player_anim), не мгновенно — и тот, кто успел
	# зайти за спину (перекатом), бьёт мимо щита — урон
	# проходит, а стойка ломается (как у самого рыцаря, player.gd::receive_attack)
	var guarded := _is_guarding_against(source)
	if not guarded and (is_blocking or is_parrying) and not unblockable:
		is_blocking = false
		is_parrying = false
		block_hit_count = 0

	# Парирование — если игрок ударил во время окна парирования
	if is_parrying and not unblockable:
		is_parrying = false
		if source and source.has_method("receive_parry"):
			source.receive_parry(pummel_posture_damage)
		play_parry_vfx()
		_change_state(State.COUNTER)
		return
	
	# Проверяем блок
	if is_blocking and not is_posture_broken and not unblockable:
		posture += block_posture_damage * _hero_posture_mult(source)
		posture_bar.visible = true
		posture_bar.value = posture
		posture_regen_timer = 0.0
		block_hit_count += 1

		if source:
			if _pushes(source):
				knockback_velocity = _safe_direction(global_position - source.global_position) * 80.0
			if source.has_method("play_block_hit_sound"):
				source.play_block_hit_sound()

		if posture >= max_posture:
			posture = max_posture
			_trigger_block_effect(source)
			_posture_break()
			return

		# Удар пришёлся в щит — лёгкий звонкий отклик (толчок камеры)
		Juice.hit(self, source, 0, false, true)

		# рандомный шанс парировать именно этот удар — не зависит от того,
		# сколько ударов уже заблокировано, поэтому нет предсказуемого паттерна.
		# У парирования свой VFX (не искры блока), чтобы игрок видел разницу
		if randf() < parry_chance:
			play_parry_vfx()
			_start_parry()
			return

		_trigger_block_effect(source)
		_notify_weapon_hit(source, true)
		return

	health -= amount
	hp_bar.visible = true
	hp_bar.value = health
	_trigger_damage_flash()
	play_blood_vfx(source, amount)
	_play_blade_impact(source)
	_play_hurt_sound()
	_net_ev("hurt")

	if health <= 0:
		health = 0
		is_dead = true
		_change_state(State.DEAD)
	else:
		# Стрела прилетела издалека — вместо того чтобы дальше стоять истуканом,
		# враг либо после стагера кидается на лучника (обычный переход
		# stagger → CHASE), либо, по шансу, вместо этого поднимает блок
		if is_ranged_alert:
			_pending_ranged_block = randf() < ranged_block_chance
		if current_state == State.HIT_STUN:
			# Уже оглушён (2-й, 3-й удар комбо) — вход в состояние не
			# повторится, и раньше враг доигрывал старую реакцию как ни в чём
			# не бывало. Каждый удар — реакция заново
			var hit_anim := "take_damage_" + _get_direction_name(direction)
			if anim.has_animation(hit_anim):
				anim.play(hit_anim)
				anim.seek(0.0, true)
		else:
			_change_state(State.HIT_STUN)

	# Отклик удара — по весу: лёгкий, тяжёлый, убийство, последнее в группе
	# (VFX/juice.gd)
	Juice.hit(self, source, amount, is_dead)
	_notify_weapon_hit(source, false)

	if _pushes(source) and not is_dead:
		var knockback_dir := _safe_direction(global_position - source.global_position)
		knockback_velocity = knockback_dir * 150.0

## Удар героя дошёл (по телу или в щит) — у рыцаря с благословением на мече
## (Player_scene/magic/knight_magic.gd) к нему добавляется стихия
func _notify_weapon_hit(source: Node2D, blocked: bool) -> void:
	if is_instance_valid(source) and source.has_method("on_weapon_hit"):
		source.on_weapon_hit(self, blocked)


## Урон от кровотечения (Кровавое Перо лучницы, Player_scene/archer_fx.gd).
## Чистая потеря здоровья: мимо блока/парирования, без стана и нокбэка —
## иначе каждый тик раз в секунду сбивал бы врага в HIT_STUN
func take_bleed_damage(amount: int, source: Node2D = null) -> void:
	if is_dead:
		return
	if net_replica:
		Net.enemy_act(self, "bleed", [amount])
		return
	if source and is_instance_valid(source) and source.is_in_group("player"):
		player = source
	health -= amount
	hp_bar.visible = true
	hp_bar.value = health
	_trigger_damage_flash()
	play_blood_vfx(source, amount, BloodFx.Kind.DRIP)
	if health <= 0:
		health = 0
		is_dead = true
		_change_state(State.DEAD)

func _try_block() -> void:
	if is_posture_broken or is_player_berserk:
		return
	if randf() < block_chance:
		is_blocking = true
		_change_state(State.BLOCK)

func _start_parry() -> void:
	if is_player_berserk:
		return
	is_blocking = false
	block_hit_count = 0
	_change_state(State.PARRY)
	# ждём удара игрока во время окна

func _state_block(delta: float) -> void:
	move_velocity = Vector2.ZERO
	var anim_name := _face_player_anim(delta, "block")
	if anim.current_animation != anim_name:
		anim.play(anim_name)

	# игрок ушёл из зоны — сразу выходим из блока. Для лучника зона — как у
	# погони (ranged_alert_range), иначе блок ломался тут же: враг вставал
	# в стойку блока, но лучник почти всегда дальше attack_range*2 (90px),
	# и следующим же кадром блок сбрасывался обратно в CHASE, так и не
	# успев ни разу заблокировать долетевшую стрелу
	var block_range := ranged_alert_range if is_ranged_alert else attack_range * 2.0
	if not player or not _is_player_in_range(block_range):
		_exit_block()
		return

	# держим блок, пока игрок реально атакует; как только перестал —
	# короткая задержка и выходим, чтобы враг не залипал в блоке
	if player.is_attacking:
		block_hold_timer = block_hold_time
	else:
		block_hold_timer -= delta
		if block_hold_timer <= 0.0:
			_exit_block()

func _exit_block() -> void:
	is_blocking = false
	block_hit_count = 0
	block_hold_timer = 0.0
	_change_state(State.CHASE)

## Окно добивания после пробитой концентрации (с): пока над врагом горит руна,
## следующий удар героя — добивание
@export var execution_window := 3.0
var _break_marker: Node2D

func _posture_break() -> void:
	if net_replica:
		Net.enemy_act(self, "break", [])
		return
	_net_ev("guard_break")
	is_posture_broken = true
	is_blocking = false
	hit_stun_timer = 2.0
	_change_state(State.HIT_STUN)
	# Щит раскололся: звонкий отклик и руна над головой — "его можно добить"
	_break_marker = Juice.guard_break(self)
	# Навык героя (Брешь в обороне) — окно добивания длиннее
	var window := execution_window
	# Спрашиваем того, с кем враг бьётся, а не первого в группе: в коопе
	# там может оказаться другой игрок
	var hero: Node = player if is_instance_valid(player) else get_tree().get_first_node_in_group("player")
	if hero and hero.has_method("execution_window_mult"):
		window *= float(hero.execution_window_mult())
	await get_tree().create_timer(window).timeout
	if is_instance_valid(_break_marker):
		_break_marker.queue_free()
	if is_dead:
		return
	posture = 0.0
	posture_bar.value = 0.0
	posture_bar.visible = false
	is_posture_broken = false


## Добивание: руна гаснет, Juice разыгрывает самый тяжёлый удар в игре,
## враг умирает сразу, мимо блока и здоровья
func _execute_by(source: Node2D) -> void:
	if is_instance_valid(_break_marker):
		_break_marker.queue_free()
	player = source
	Juice.execution(self, source)
	# Добивание — то, за что боги дают больше всего Одра (магия рыцаря)
	var magic = source.get("magic") if is_instance_valid(source) else null
	if magic:
		magic.on_execution()
	# Навыки героя на добивание (Второе пламя рыцаря)
	if is_instance_valid(source) and source.has_method("on_execution_of"):
		source.on_execution_of(self)
	execute_kill()


## Молния ударила рядом (Levels/directional_light_2d.gd): отбрасывает от
## точки удара и оглушает — без урона
func lightning_stun(from: Vector2) -> void:
	if is_dead:
		return
	if net_replica:
		Net.enemy_act(self, "stun", [from])
		return
	is_blocking = false
	is_parrying = false
	_trigger_damage_flash()
	# Сначала состояние: вход в HIT_STUN обнуляет отброс
	_change_state(State.HIT_STUN)
	hit_stun_timer = 1.3
	knockback_velocity = _safe_direction(global_position - from) * 230.0

func take_posture_damage(amount: float) -> void:
	if net_replica:
		if not is_dead:
			Net.enemy_act(self, "posture", [amount])
		return
	posture += amount
	posture_bar.visible = true
	posture_bar.value = posture
	posture_regen_timer = 0.0
	_trigger_block_effect()  # VFX искр
	_trigger_stagger()       # ← добавь
	
	if posture >= max_posture:
		posture = max_posture
		_posture_break()

func _trigger_stagger() -> void:
	var stagger_name: String
	match current_attack_anim:
		"attack":  stagger_name = "stagger"
		"attack2": stagger_name = "stagger2"
		"attack3": stagger_name = "stagger3"
		_:         stagger_name = "stagger"
	
	_change_state(State.STAGGER)
	
	_stagger_anim = stagger_name
	var anim_name = stagger_name + "_" + _get_direction_name(direction)
	anim.play(anim_name)
	
	if _pushes(player):
		var knockback_dir := _safe_direction(global_position - player.global_position)
		knockback_velocity = knockback_dir * 200.0

var _stagger_anim := "stagger"

func _state_stagger(delta: float) -> void:
	move_velocity = Vector2.ZERO
	_face_player_anim(delta, _stagger_anim)

func _state_parry(delta: float) -> void:
	move_velocity = Vector2.ZERO
	var anim_name := _face_player_anim(delta, "parry")
	if anim.current_animation != anim_name:
		anim.play(anim_name)

func _state_counter(delta: float) -> void:
	move_velocity = Vector2.ZERO
	var anim_name := _face_player_anim(delta, "pummel")
	if anim.current_animation != anim_name:
		anim.play(anim_name)
	# наносим урон по концентрации игрока — только если он реально в досягаемости
	# (иначе отброшенный/отбежавший враг стунил бы издалека)
	if attack_active and player and is_instance_valid(player) and _is_player_in_range(attack_range * 1.4):
		if player not in hit_targets:
			if player.has_method("receive_parry"):
				player.receive_parry(pummel_posture_damage)
				hit_targets.append(player)
				attack_active = false

# Телеграф атаки — раньше был ОСНОВНЫМ сигналом для тайминга (держался на
# пике весь замах), из-за чего парирование сводилось к "жди, пока цвет
# погаснет" — не имело значения, куда враг реально бьёт. Теперь тайминг
# читается по настоящей анимации замаха (она играет с самого входа в ATTACK,
# см. _change_state), а вспышка — лишь короткая приглушённая подсветка в
# начале, чтобы боковым зрением зацепить "враг начал действие". Она гаснет
# быстро и заведомо ДО того, как замах реально закончится — весь смысл в
# том, чтобы дальше игрок читал движение оружия, а не ждал цвет
@export var telegraph_color := Color(1.35, 1.1, 0.85, 1.0)
@export var telegraph_flash_time := 0.18

func _trigger_attack_telegraph(_windup_duration: float) -> void:
	if _telegraph_tween:
		_telegraph_tween.kill()
	var sp = $AnimatedSprite2D
	sp.modulate = telegraph_color
	sp.scale = _rest_scale
	_telegraph_tween = create_tween()
	_telegraph_tween.tween_property(sp, "modulate", _rest_modulate, telegraph_flash_time)


# Подчищает вспышку — вызывается либо когда хитбокс реально активировался
# (удар пошёл, см. _state_attack), либо когда атака прервалась раньше срока
# (см. _exit_attack). К этому моменту вспышка обычно уже сама погасла
# (telegraph_flash_time короче всего замаха), это просто гарантия, что
# ничего не зависло на середине
func _stop_attack_telegraph() -> void:
	if _telegraph_tween:
		_telegraph_tween.kill()
		_telegraph_tween = null
	var sp = $AnimatedSprite2D
	sp.scale = _rest_scale
	var tween = create_tween()
	tween.tween_property(sp, "modulate", _rest_modulate, 0.05)

## Удар пришёлся в щит: искры о щит со стороны удара (knight_fx.gd) и короткая
## тёплая вспышка самого врага. source — кто ударил (нет — игрок)
func _trigger_block_effect(source: Node2D = null) -> void:
	var dir := _dir_to(source if is_instance_valid(source) else player)
	_net_ev("block", dir)
	KnightFx.shield_hit(get_tree(), global_position + Vector2(0, -8) + dir * 16.0, dir)
	var sp = $AnimatedSprite2D
	sp.modulate = Color(1.7, 1.55, 1.2, 1.0)
	var tween = create_tween()
	tween.tween_property(sp, "modulate", _rest_modulate, 0.15)

func _trigger_damage_flash() -> void:
	var sp = $AnimatedSprite2D
	# Свой материал (детализация текстуры у скелетов, sprite_detail) не
	# подменяем — шейдер сам умножает на modulate, вспышка видна и так
	if not sp.material is ShaderMaterial:
		sp.material = CanvasItemMaterial.new()
	sp.modulate = Color(10.0, 10.0, 10.0, 1.0)  # экстремально яркий белый
	var tween = create_tween()
	tween.tween_property(sp, "modulate", _rest_modulate, 0.4)

func set_berserk_vulnerable(enabled: bool) -> void:
	is_player_berserk = enabled
	if enabled:
		is_blocking = false
		is_parrying = false
		is_countering = false

func set_berserk_highlight(enabled: bool) -> void:
	_rest_modulate = berserk_highlight_color if enabled else Color.WHITE
	var sp = $AnimatedSprite2D
	var tween = create_tween()
	tween.tween_property(sp, "modulate", _rest_modulate, 0.25)

# ===================== DEATH =====================
var death_handled := false

# Мгновенная казнь (Глаз Одина) — убивает независимо от блока/парирования
func execute_kill() -> void:
	if is_dead:
		return
	if net_replica:
		Net.enemy_act(self, "kill", [])
		return
	health = 0
	hp_bar.visible = true
	hp_bar.value = 0
	is_blocking = false
	is_parrying = false
	play_blood_vfx(player, max_health)
	is_dead = true
	_change_state(State.DEAD)

func _on_dead() -> void:
	if death_handled:
		return
	death_handled = true

	move_velocity = Vector2.ZERO
	anim.play("die_" + _get_direction_name(direction))
	_play_death_sound()

	if hitbox:
		hitbox.set_deferred("monitoring", false)
	if vision_area:
		vision_area.set_deferred("monitoring", false)

	_drop_coins()  # ← добавь
	LootDrops.on_enemy_dead(self)
	_award_skill_points()
	# Лужа крови растекается под павшим и остаётся, когда тело исчезнет
	if bleeds:
		BloodFx.death_pool(self)

	await get_tree().create_timer(death_fade_time).timeout

	var tween = create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.5)
	await tween.finished

	queue_free()

## Расходники (Levels/loot/loot_drops.gd) — раз за сохранение с каждого врага
const LootDrops := preload("res://Levels/loot/loot_drops.gd")


func _drop_coins() -> void:
	# Герой без золота (маг копит души, а не монеты): вместо золотых душ из
	# врага вылетают его души — бледно-голубые, засчитываются в души
	# В коопе — свой герой (в группе "player" есть и куклы других игроков)
	var hero: Node = Net.local_character if Net.is_online() else get_tree().get_first_node_in_group("player")
	var souls: bool = hero != null and hero.get("collects_souls") == true
	if hero and "collects_gold" in hero and not hero.collects_gold and not souls:
		return
	# Золото — не монеты на земле, а золотые души: сами взлетают и летят к
	# игроку (VFX/VFX_scene/gold_wisp.gd). Номиналы как у прежних монет:
	# 30% — крупная, ярче и дороже
	# Навыки героя на добычу (Чужая добыча: добит кинжалом — золота больше)
	var gold_mult := 1.0
	if hero and hero.has_method("gold_mult_for") and not souls:
		gold_mult = float(hero.gold_mult_for(self))
	var count = randi_range(coin_drop_min, coin_drop_max)
	for i in count:
		var big := randf() < 0.3
		var value := randi_range(10, 15) if big else 5
		GoldWisp.spawn(get_tree(), global_position + Vector2(0, -10), maxi(1, roundi(value * gold_mult)), big, souls)


## Сколько золота враг даёт в среднем — база для кражи (Ловкие пальцы)
func base_gold_value() -> float:
	# 70% мелких по 5, 30% крупных по 10–15
	return (coin_drop_min + coin_drop_max) * 0.5 * (0.7 * 5.0 + 0.3 * 12.5)


func _award_skill_points() -> void:
	# Очки навыков. В коопе — каждому за каждое убийство, кто бы ни добил:
	# здесь (у хоста) — своему герою, у клиентов — их герою, когда копия падёт
	# (_net_die). Одному — тому, кто убил
	var earner: Node = Net.local_character if Net.is_online() else player
	if is_instance_valid(earner) and earner.has_method("add_skill_points"):
		earner.add_skill_points(skill_points_reward)
	# Подвиги для стены трофеев рыцаря (player.gd::on_enemy_killed) — убийце;
	# если это другой игрок, кукла передаст ему (Net.to_owner)
	if is_instance_valid(player) and player.has_method("on_enemy_killed"):
		player.on_enemy_killed(self)
	# Немного Одра за убийство (магия рыцаря)
	var magic = player.get("magic") if is_instance_valid(player) else null
	if magic:
		magic.on_kill(self)


# ============== СИГНАЛЫ ==============
func _on_animation_finished(anim_name: StringName) -> void:
	if anim_name.begins_with("parry_"):
		is_parrying = false
		_change_state(State.COUNTER)
	elif anim_name.begins_with("pummel_"):
		is_countering = false
		_change_state(State.CHASE)
	elif anim_name.begins_with("stagger"):
		if _pending_ranged_block and not is_posture_broken and not is_player_berserk:
			_pending_ranged_block = false
			is_blocking = true
			_change_state(State.BLOCK)
		else:
			_pending_ranged_block = false
			_change_state(State.CHASE)
	elif anim_name.begins_with("attack") or anim_name.begins_with("attack2") or anim_name.begins_with("attack3"):
		if current_state == State.ATTACK:
			_exit_attack()
			if _is_player_in_range(attack_range):
				_change_state(State.IDLE)
			else:
				_change_state(State.CHASE)

func _on_vision_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):

		player = body
		see_player = true

func _on_vision_body_exited(body: Node2D) -> void:
	if body.is_in_group("player"):
		# Поднятый стрелой враг держит цель по ranged_alert_range, а не по
		# VisionArea — иначе лучница отходила бы на шаг из зоны, и погоня
		# тут же обрывалась
		if is_ranged_alert or squad_alert or pack_role == PackRole.RUSH:
			return
		player = null
		see_player = false

func _on_hitbox_hit(body: Node2D) -> void:
	if is_dead:
		return
	if _is_player_attack(body):
		var dmg = _get_damage_from(body)
		dmg = _hero_melee_damage(body, dmg)
		take_damage(dmg, body)

# ============== УТИЛИТЫ ==============

func _is_player_in_range(range_dist: float) -> bool:
	if not player:
		return false

	if not is_instance_valid(player):
		return false

	if is_dead:
		return false

	return (
		global_position.distance_to(
			player.global_position
		) <= range_dist
	)

func _is_player_attack(body: Node2D) -> bool:
	if body.is_in_group("player_attack"):
		return true

	var parent = body.get_parent()

	if parent and parent.is_in_group("player_attack"):
		return true

	return false

func _get_damage_from(body: Node2D) -> int:

	if body.has_meta("damage"):
		return int(body.get_meta("damage"))

	var parent = body.get_parent()

	if parent:

		if parent.has_meta("damage"):
			return int(parent.get_meta("damage"))

		if parent.has_method("get_damage"):
			return int(parent.call("get_damage"))

	if body.has_method("get_damage"):
		return int(body.call("get_damage"))
	return get_attack_damage()

func _play_enemy_sound(player_node: AudioStreamPlayer2D, stream: AudioStream) -> void:
	if stream == null:
		return
	player_node.stream = stream
	player_node.pitch_scale = enemy_pitch_down * randf_range(
		1.0 - enemy_pitch_variation, 1.0 + enemy_pitch_variation
	)
	player_node.play()


func _play_attack_sound() -> void:
	_play_enemy_sound(attack_audio, SoundBank.pick_or("knight_swing", ENEMY_SWING_SOUND))
	if randf() < enemy_grunt_chance:
		_play_enemy_sound(voice_audio, ENEMY_GRUNT_SOUNDS.pick_random())


## Удар дошёл до героя, враг ранен, враг погиб. У скелетов свои звуки
## (skeleton_enemy.gd), у остальных — боевые сэмплы игрока ниже по тону
func _play_impact_sound() -> void:
	_play_enemy_sound(impact_audio, SoundBank.pick_or("knight_body", ENEMY_HIT_SOUND))


func _play_hurt_sound() -> void:
	_play_enemy_sound(voice_audio, ENEMY_HURT_SOUNDS.pick_random())


func _play_death_sound() -> void:
	_play_enemy_sound(death_audio, ENEMY_DEATH_SOUND)


func _get_attack_dir_name(dir: Vector2) -> String:
	if abs(dir.x) > abs(dir.y):
		return "right" if dir.x > 0 else "left"
	else:
		return "down" if dir.y > 0 else "up"

func _update_attack_shape() -> void:
	# Хитбокс — как у игрока: одна форма, вынесенная вперёд по направлению
	# взгляда (непрерывный вектор, а не 8 хвостатых хитбоксов под фиксированные углы)
	if current_state == State.ATTACK or current_state == State.COUNTER:
		var dir_vec := direction.normalized()
		if dir_vec == Vector2.ZERO:
			dir_vec = Vector2.DOWN
		attack_hitbox.position = dir_vec * attack_hitbox_offset
		attack_shape.call_deferred("set", "disabled", false)
	else:
		attack_shape.call_deferred("set", "disabled", true)


# ═════════════════ КООП (Net/net.gd) ═════════════════

const NetSnapBuffer := preload("res://Net/snap_buffer.gd")


## Хост: звук/вспышку/взмах этого врага повторить у копий клиентов
func _net_ev(kind: String, arg = null) -> void:
	if not net_replica and Net.is_host():
		Net.enemy_event(self, kind, arg)


## Хост: снимок для копий — [номер, позиция, анимация, кадр, отражение,
## масштаб спрайта, цвет спрайта, цвет врага, здоровье, максимум, стойкость,
## флаги (1 мёртв, 2 полоска здоровья видна, 4 полоска стойкости, 8 стойкость
## пробита)]
func net_snapshot(id: int) -> Array:
	var sp: AnimatedSprite2D = $AnimatedSprite2D
	var flags := 0
	if is_dead:
		flags |= 1
	if hp_bar.visible:
		flags |= 2
	if posture_bar.visible:
		flags |= 4
	if is_posture_broken:
		flags |= 8
	return [id, global_position, String(sp.animation), sp.frame, sp.flip_h, sp.scale,
			sp.modulate, modulate, health, max_health, posture, flags]


## Клиент: снимок от хоста
func net_push(t: float, s: Array) -> void:
	if _net_snaps == null:
		_net_snaps = NetSnapBuffer.new()
	if _net_snaps.push(t, s):
		global_position = s[1]
		_net_look(s)


## Клиент: копия своей головы не имеет — анимации, состояние и ИИ стоят;
## тело и вид — из снимков хоста
func _net_replica_step() -> void:
	if not _net_inited:
		_net_inited = true
		anim.stop()
		anim.active = false
		velocity = Vector2.ZERO
		if is_instance_valid(state_label):
			state_label.visible = false
	if _net_snaps == null:
		return
	var smp: Array = _net_snaps.sample(1)
	if smp.is_empty():
		return
	global_position = smp[0]
	_net_look(smp[1])
	_net_status(_net_snaps.latest())


func _net_look(s: Array) -> void:
	var sp: AnimatedSprite2D = $AnimatedSprite2D
	var a := StringName(s[2])
	if sp.animation != a and sp.sprite_frames != null and sp.sprite_frames.has_animation(a):
		sp.animation = a
	sp.frame = int(s[3])
	sp.flip_h = bool(s[4])
	sp.scale = s[5]
	sp.modulate = s[6]
	modulate = s[7]


func _net_status(s: Array) -> void:
	var hp := int(s[8])
	max_health = int(s[9])
	var flags := int(s[11])
	hp_bar.max_value = max_health
	if _net_last_hp >= 0 and hp < _net_last_hp:
		play_blood_vfx(null, _net_last_hp - hp)
	_net_last_hp = hp
	health = hp
	hp_bar.value = hp
	hp_bar.visible = (flags & 2) != 0
	posture = float(s[10])
	posture_bar.value = posture
	posture_bar.visible = (flags & 4) != 0
	is_posture_broken = (flags & 8) != 0
	if not is_posture_broken and is_instance_valid(_break_marker):
		_break_marker.queue_free()
	if (flags & 1) != 0 and not is_dead:
		_net_die()


## Клиент: враг пал у хоста. Добыча в коопе у каждого своя: золотые души
## (или души мага) вылетают и здесь — к своему герою, и очки навыков тоже ему
func _net_die() -> void:
	is_dead = true
	health = 0
	if is_instance_valid(_break_marker):
		_break_marker.queue_free()
	if hitbox:
		hitbox.set_deferred("monitoring", false)
	if vision_area:
		vision_area.set_deferred("monitoring", false)
	_play_death_sound()
	if bleeds:
		BloodFx.death_pool(self)
	_drop_coins()
	LootDrops.on_enemy_dead(self)
	var hero := Net.local_character
	if is_instance_valid(hero) and hero.has_method("add_skill_points"):
		hero.add_skill_points(skill_points_reward)


## Клиент: хост убрал врага (тело истлело, выход из уровня) — тает и пропадает
func net_despawn() -> void:
	remove_from_group("enemy")
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.4)
	tw.tween_callback(queue_free)


## Клиент: событие врага у хоста — звук, искры блока, парирование, пробитая
## стойка, взмах клинка (у скелетов — skeleton_enemy.gd::net_skel_fx)
func net_event(kind: String, arg) -> void:
	if not net_replica or is_dead:
		return
	match kind:
		"attack_sound":
			_play_attack_sound()
		"impact":
			_play_impact_sound()
		"hurt":
			_play_hurt_sound()
		"parry":
			play_parry_vfx()
		"block":
			var dir: Vector2 = arg if arg is Vector2 else Vector2.DOWN
			KnightFx.shield_hit(get_tree(), global_position + Vector2(0, -8) + dir * 16.0, dir)
		"guard_break":
			if not is_instance_valid(_break_marker):
				_break_marker = Juice.guard_break(self)
		_:
			if has_method("net_skel_fx"):
				call("net_skel_fx", kind, arg)


## Клиент: свой герой ударил копию — урон настоящему врагу у хоста. Отклик
## (искры клинка, толчок своей камеры) — сразу, не дожидаясь ответа; кровь и
## полоска здоровья — когда хост пришлёт новое здоровье
func _net_forward_damage(amount: int, source: Node2D, unblockable: bool) -> void:
	var element := ""
	if is_instance_valid(source):
		element = String(source.get_meta("hit_element", ""))
	Net.enemy_act(self, "dmg", [amount, unblockable, element])
	hp_bar.visible = true
	_play_blade_impact(source)
	if is_instance_valid(source) and source == Net.local_character:
		Juice.hit(self, source, amount, false)
