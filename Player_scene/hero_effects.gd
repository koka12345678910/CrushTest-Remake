extends Node
## hero_effects.gd — временные эффекты расходников, общие для четырёх героев
## (узел HeroEffects, герой держит его в поле effects).
##
## Эффект — {время, заряды, множители}. Повтор того же предмета обновляет
## время и заряды, а не складывается. Группа "coating" (смазка оружия) — одна
## за раз: новая вытесняет прежнюю. Отдых, смерть и смена уровня снимают всё.
##
## Герой спрашивает отсюда одной строкой в нужном месте:
##   mult("max_hp" | "max_stamina" | "stamina_regen" | "attack_stamina")
##   take_free_roll()      — перекат без цены (Желчь медведя)
##   weapon_hit(...)       — удар оружием дошёл (Сосновая смола)
##   posture_mult(...)     — удар по концентрации врага (Костяная крошка)
##   save_posture()        — концентрация героя срывается (Воск клятвы)
##   on_execution()        — казнь (Хлеб поминовения)
## и ест неподвижно через begin_channel (Чёрный хлеб).

signal changed

const EAT := preload("res://Sound/UI_button/medieval/pickup_pouch.wav")
const WAX := preload("res://Sound/melee_sound/block.wav")
## Сдвинулся дальше — трапеза прервана
const EAT_SLACK := 4.0

var hero: Node2D
## id -> {left, time, charges, max_charges, spec, icon, name}
var active := {}
## Еда: {ability, left, time, done, hp, at}; пусто — герой не ест
var channel := {}

## Удар, на который уже потрачен заряд: один взмах по троим тратит один, а
## действует на всех. событие -> [номер взмаха, spec]
var _swing_used := {}
## Номер последнего удара оружием (new_swing) и когда он был
var serial := 0
var _serial_ms := -100000
## Кооп: сколько мс после удара ответ хоста «удар дошёл» ещё относится к нему
const NET_SWING_MS := 700


func _ready() -> void:
	hero = get_parent()


func hero_id() -> String:
	var c = hero.get("character_id")
	return String(c) if c != null and String(c) != "" else "knight"


func _process(delta: float) -> void:
	if active.is_empty() and channel.is_empty():
		return
	if _dead():
		clear()
		return
	for id in active.keys():
		active[id]["left"] -= delta
		if active[id]["left"] <= 0.0:
			remove(id)
	if not channel.is_empty():
		_channel_step(delta)


# ───────────────────────── эффекты ─────────────────────────

func add(id: String, spec: Dictionary, icon: Texture2D = null, title := "") -> void:
	var group: String = spec.get("group", "")
	if group != "":
		for other in active.keys():
			if other != id and active[other]["spec"].get("group", "") == group:
				remove(other)
	var n: int = spec.get("charges", 0)
	active[id] = {"left": spec["time"], "time": spec["time"], "charges": n, "max_charges": n,
		"spec": spec, "icon": icon, "name": title}
	_mods_changed(spec)


func remove(id: String) -> void:
	if not active.has(id):
		return
	var spec: Dictionary = active[id]["spec"]
	active.erase(id)
	_mods_changed(spec)


func has(id: String) -> bool:
	return active.has(id)


func clear() -> void:
	cancel_channel()
	for id in active.keys():
		remove(id)
	_swing_used.clear()


func mult(key: String) -> float:
	var m := 1.0
	for e in active.values():
		m *= float(e["spec"].get("mods", {}).get(key, 1.0))
	return m


func _mods_changed(spec: Dictionary) -> void:
	var mods: Dictionary = spec.get("mods", {})
	if (mods.has("max_hp") or mods.has("max_stamina")) and hero.has_method("recompute_skill_modifiers"):
		hero.recompute_skill_modifiers()
	var bar = hero.get("health_bar")
	if is_instance_valid(bar):
		bar.regen_mult = mult("stamina_regen")
	changed.emit()


## Активный эффект, ждущий события on ("" — нет)
func _waiting(on: String) -> String:
	for id in active:
		if active[id]["spec"].get("on", "") == on:
			return id
	return ""


func _spend(id: String) -> void:
	active[id]["charges"] -= 1
	if active[id]["charges"] <= 0:
		remove(id)
	else:
		changed.emit()


# ───────────────────────── события героя ─────────────────────────

## Новый взмах или стрела: один заряд смазки на всех, кого он заденет
func new_swing() -> int:
	serial += 1
	_serial_ms = Time.get_ticks_msec()
	return serial


func free_roll_ready() -> bool:
	return _waiting("roll") != ""


## Перекат начался: списать бесплатный, если он есть
func take_free_roll() -> bool:
	var id := _waiting("roll")
	if id == "":
		return false
	_spend(id)
	return true


## Удар оружием дошёл. swing — номер взмаха или стрелы (< 0 — не оружие:
## пинок, семя). Щит и того, кого нельзя замедлить, смола не цепляет
func weapon_hit(enemy: Node, blocked: bool, swing: int) -> void:
	if not is_instance_valid(enemy) or enemy.get("is_dead") == true:
		return
	# Копия врага у клиента отвечает с задержкой, когда сам взмах уже кончился
	if swing < 0 and enemy.get("net_replica") == true and Time.get_ticks_msec() - _serial_ms < NET_SWING_MS:
		swing = serial
	if swing < 0:
		return
	if blocked:
		# У хоста удар в щит уже посчитан (posture_mult), а копия врага у
		# клиента его не спрашивала — добавка уходит отдельно
		if enemy.get("net_replica") == true:
			var k := posture_mult(enemy, swing)
			if k > 1.0:
				Net.enemy_act(enemy, "add_posture", [float(enemy.block_posture_damage) * (k - 1.0)])
		return
	if _immune(enemy) or not enemy.has_method("apply_slow"):
		return
	var spec := _take_swing("hit", swing)
	if not spec.is_empty():
		enemy.apply_slow(spec["slow"][0], spec["slow"][1])


## Множитель удара по концентрации врага. Зовётся, только когда удар её
## действительно наносит, — тут же списывается заряд
func posture_mult(enemy: Node, swing: int) -> float:
	if swing < 0 or _immune(enemy):
		return 1.0
	return float(_take_swing("posture", swing).get("posture", 1.0))


## Спек эффекта для этого взмаха; заряд тратит только первый задетый
func _take_swing(on: String, swing: int) -> Dictionary:
	var used: Array = _swing_used.get(on, [])
	if not used.is_empty() and used[0] == swing:
		return used[1]
	var id := _waiting(on)
	if id == "":
		return {}
	var spec: Dictionary = active[id]["spec"]
	_swing_used[on] = [swing, spec]
	_spend(id)
	return spec


func _immune(enemy: Node) -> bool:
	return enemy.has_method("is_control_immune") and enemy.is_control_immune()


func on_execution() -> void:
	var id := _waiting("execution")
	if id == "" or _dead():
		return
	hero.heal(active[id]["spec"]["heal"])
	hero.flash_tint(Color(1.35, 1.2, 0.8))
	_spend(id)


## Концентрация героя вот-вот сорвётся. true — воск удержал: шкала падает до
## posture_left, стана не будет
func save_posture() -> bool:
	var id := _waiting("posture_break")
	if id == "" or _dead():
		return false
	hero.current_posture = float(hero.max_posture) * float(active[id]["spec"]["posture_left"])
	var bar = hero.get("health_bar")
	if is_instance_valid(bar):
		bar.set_posture(hero.current_posture)
	hero.flash_tint(Color(1.5, 1.35, 0.95), 0.05, 0.35)
	play(WAX, -8.0, 0.8)
	_spend(id)
	return true


## Цвет смазки на клинке (прозрачный — смазки нет)
func coating_color() -> Color:
	for e in active.values():
		if e["spec"].has("color"):
			return e["spec"]["color"]
	return Color(0, 0, 0, 0)


# ───────────────────────── еда: стоять неподвижно ─────────────────────────

func is_channeling() -> bool:
	return not channel.is_empty()


func begin_channel(ability: Ability, seconds: float, done: Callable) -> void:
	channel = {"ability": ability, "left": seconds, "time": seconds, "done": done,
		"hp": _hp(), "at": hero.global_position}
	play(EAT, -8.0)
	changed.emit()


func cancel_channel() -> void:
	if channel.is_empty():
		return
	channel = {}
	changed.emit()


func _channel_step(delta: float) -> void:
	if _hp() < channel["hp"] - 0.01 or hero.global_position.distance_to(channel["at"]) > EAT_SLACK \
			or _moving() or _acting():
		var ab: Ability = channel["ability"]
		cancel_channel()
		var slots = hero.get("ability_system")
		if slots:
			slots.use_refused.emit(ab, "Трапеза прервана")
		return
	# Полечили, пока ел: счёт — от нового здоровья
	channel["hp"] = _hp()
	channel["left"] -= delta
	if channel["left"] <= 0.0:
		var done: Callable = channel["done"]
		cancel_channel()
		done.call()


# ───────────────────────── состояние героя ─────────────────────────

func _dead() -> bool:
	return hero.has_method("is_dead") and hero.is_dead()


func _moving() -> bool:
	for a in ["move_left", "move_right", "move_up", "move_down"]:
		if Input.is_action_pressed(a):
			return true
	return false


## Бьёт, катится, закрывается, в стане, под ударом — руки заняты
func _acting() -> bool:
	for k in ["is_attacking", "is_run_attacking", "is_rolling", "is_dodging", "is_dashing", "is_stunned",
			"is_taking_damage", "is_blocking", "is_parrying", "is_in_shop", "_net_down"]:
		if hero.get(k) == true:
			return true
	var hurt = hero.get("_hurt_timer")
	if hurt != null and float(hurt) > 0.0:
		return true
	var magic = hero.get("magic")
	return magic != null and magic.get("is_praying") == true


func is_busy() -> bool:
	return _dead() or is_channeling() or _acting()


func _hp() -> float:
	var bar = hero.get("health_bar")
	return bar.current_hp if is_instance_valid(bar) else float(hero.health)


func health_frac() -> float:
	var bar = hero.get("health_bar")
	return _hp() / maxf(bar.max_hp if is_instance_valid(bar) else float(hero.max_health), 1.0)


func stamina_frac() -> float:
	var bar = hero.get("health_bar")
	return bar.current_stamina / maxf(bar.max_stamina, 1.0) if is_instance_valid(bar) else 1.0


## Главный ресурс героя: Одр, выносливость, Сейд или Рост
func resource_frac() -> float:
	match hero_id():
		"knight":
			return hero.magic.odr / hero.magic.max_odr if hero.get("magic") else 1.0
		"mage":
			return hero.seid / hero.max_seid
		"druid":
			return hero.growth / hero.max_growth
	return stamina_frac()


## Прибавить долю главного ресурса. Паузы и скорость естественного
## восстановления не трогаются
func add_resource(frac: float) -> void:
	match hero_id():
		"knight":
			if hero.get("magic"):
				add_odr(hero.magic.max_odr * frac)
		"mage":
			hero.seid = minf(hero.seid + hero.max_seid * frac, hero.max_seid)
		"druid":
			hero.growth = minf(hero.growth + hero.max_growth * frac, hero.max_growth)
		_:
			add_stamina(frac)


func add_odr(amount: float) -> void:
	var magic = hero.get("magic")
	if magic:
		magic.odr = minf(magic.odr + amount, magic.max_odr)


func add_stamina(frac: float) -> void:
	var bar = hero.get("health_bar")
	if is_instance_valid(bar):
		bar.current_stamina = minf(bar.current_stamina + bar.max_stamina * frac, bar.max_stamina)


func play(stream: AudioStream, db := 0.0, pitch := 1.0) -> void:
	var p := AudioStreamPlayer2D.new()
	p.stream = stream
	p.volume_db = db
	p.pitch_scale = pitch * randf_range(0.96, 1.04)
	p.bus = &"Combat"
	hero.add_child(p)
	p.finished.connect(p.queue_free)
	p.play()
