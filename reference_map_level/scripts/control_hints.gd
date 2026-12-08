extends Node
## control_hints.gd — подсказки управления по ходу игры (узел ControlHints,
## его создаёт RouteGuide).
##
## Без обучающего уровня и без остановки игры: когда кнопка впервые нужна,
## внизу экрана тихо проявляется плашка «клавиша — действие» и гаснет, как
## только игрок это сделал (или через несколько секунд). Каждая подсказка —
## один раз: показанные запоминаются в user://control_hints.cfg, второй
## прогон демо их не повторяет (удалить файл — покажутся снова).
##
## Когда что:
##   move      — старт, после названия дороги, если герой ещё стоит;
##   run       — прошёл пешком ~300 px;
##   combat    — первый живой враг ближе COMBAT_RADIUS (удар, перекат, а у
##               рыцаря ещё блок и парирование);
##   lock      — рядом двое и больше врагов;
##   heal      — здоровье ниже половины;
##   inventory — первый убитый враг;
##   map       — вошёл в город (после названия «Хольмвик» и цели).
## Клавиши — те же значки, что в памятке «Управление» (KeyGlyph.gd), и те же
## строки (переводы уже есть в Localization/strings_en.gd).

const Style := preload("res://Main_Menu/scripts/MenuStyle.gd")
const KeyGlyph := preload("res://Main_Menu/scripts/KeyGlyph.gd")

const SAVE := "user://control_hints.cfg"
## Строка: [[клавиши], действие, пояснение]
const HINTS := {
	"move": [[["W", "A", "S", "D"], "Идти", "или стрелки"]],
	"run": [[["Shift"], "Бег", "держать при движении"]],
	"combat": [[["LMB"], "Удар", "серия из 4 — последний с разворота"],
		[["Пробел"], "Перекат", "сквозь врагов"]],
	"combat_knight": [[["RMB"], "Блок", "держать"],
		[["RMB"], "Парирование", "нажать перед самым ударом"]],
	"lock": [[["MMB"], "Захват цели", "ближайший враг"]],
	"heal": [[["R"], "Использовать", "предмет из быстрого слота"]],
	"inventory": [[["Esc"], "Инвентарь", "предметы, навыки, настройки"]],
	"map": [[["M"], "Карта", ""]],
}
## Сколько держать подсказку, если игрок не сделал то, о чём она (с)
const HOLD := {"move": 9.0, "run": 9.0, "combat": 8.0, "lock": 6.0, "heal": 7.0, "inventory": 7.0, "map": 6.0}
## Пауза после старта уровня (название дороги сверху успевает уйти)
const START_DELAY := 7.5
## Враг уже на экране (при зуме 2.7 видно ~355×200 px мира от героя)
const COMBAT_RADIUS := 330.0
const LOCK_RADIUS := 520.0
## Линия стены Хольмвика: севернее — уже в городе (как в route_guide.gd)
const TOWN_Y := 2590.0

var _layer: CanvasLayer
var _card: Control
var _font: Font
var _italic: Font
var _rows: Array = []
var _cur := ""
var _cur_t := 0.0
var _alpha := 0.0
var _shown := {}
var _queue: Array[String] = []
var _t := 0.0
var _start_pos := Vector2.INF
var _walked := 0.0
var _last_pos := Vector2.INF
var _ran_t := 0.0
var _town_t := -1.0
var _alive := {}
var _scan_t := 0.0
## Отложенные: id -> когда показать (время _t)
var _later := {}


func _ready() -> void:
	_load()
	_font = Style.font()
	_italic = Style.italic_font()
	_layer = CanvasLayer.new()
	_layer.layer = 2
	add_child(_layer)
	_card = Control.new()
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_card.draw.connect(_draw_card)
	_layer.add_child(_card)
	var sl := get_node_or_null("/root/SceneLoader")
	if sl and sl.call("is_busy"):
		await sl.scene_changed
	_t = 0.0


func _hero() -> Node2D:
	return get_tree().get_first_node_in_group("player") as Node2D


func _process(delta: float) -> void:
	_t += delta
	var hero := _hero()
	if hero == null:
		return
	var pos := hero.global_position
	if _start_pos == Vector2.INF:
		_start_pos = pos
		_last_pos = pos
	var step := pos.distance_to(_last_pos)
	if step < 40.0:       # телепорт (костёр, воскрешение) — не ходьба
		_walked += step
	_last_pos = pos
	var running := Input.is_action_pressed("run") and step > 0.0
	_ran_t += delta if running else 0.0

	_triggers(hero, delta)
	_update_card(hero, delta)


func _triggers(hero: Node2D, delta: float) -> void:
	var pos := hero.global_position
	if _t > START_DELAY and pos.distance_to(_start_pos) < 60.0:
		_want("move")
	if _walked > 300.0 and _ran_t < 0.5:
		_want("run")
	# Враги — раз в 0.25 с
	_scan_t -= delta
	if _scan_t <= 0.0:
		_scan_t = 0.25
		var near := 0
		var close := 0
		for hb in get_tree().get_nodes_in_group("enemy_hurtbox"):
			var e := (hb as Node).get_parent() as Node2D
			if e == null:
				continue
			var dead := bool(e.get("is_dead"))
			var id := e.get_instance_id()
			if _alive.get(id, false) and dead:
				# Только что убит — и это видел герой
				if e.global_position.distance_to(pos) < 900.0:
					_queue_later("inventory", 1.6)
			_alive[id] = not dead
			if dead:
				continue
			var d := e.global_position.distance_to(pos)
			if d < COMBAT_RADIUS:
				close += 1
			if d < LOCK_RADIUS:
				near += 1
		if close > 0:
			_want("combat")
		if near >= 2 and _shown.has("combat"):
			_want("lock")
	var hp = hero.get("health")
	var mx = hero.get("max_health")
	if hp != null and mx != null and float(mx) > 0.0 and float(hp) > 0.0 and float(hp) < float(mx) * 0.5:
		_want("heal")
	if pos.y < TOWN_Y and _town_t < 0.0 and _t > 1.0:
		_town_t = _t
	if _town_t >= 0.0 and _t - _town_t > 6.5:
		_want("map")


func _queue_later(id: String, after: float) -> void:
	if not _shown.has(id) and not _later.has(id):
		_later[id] = _t + after


## Подсказка нужна: показать сейчас или после текущей
func _want(id: String) -> void:
	if _shown.has(id) or _cur == id or id in _queue:
		return
	# Бой важнее всего: текущая подсказка сразу гаснет
	if id == "combat" and _cur != "" and _cur != "combat":
		_cur_t = minf(_cur_t, 0.0)
	_queue.append(id)


func _update_card(hero: Node2D, delta: float) -> void:
	for id in _later.keys():
		if _t >= float(_later[id]):
			_later.erase(id)
			_want(id)
	if _cur != "":
		_cur_t -= delta
		if _done(_cur):
			_cur_t = minf(_cur_t, 0.8)
		if _cur_t <= 0.0:
			_alpha = move_toward(_alpha, 0.0, delta / 0.6)
			if _alpha <= 0.0:
				_cur = ""
		else:
			_alpha = move_toward(_alpha, 1.0, delta / 0.45)
	elif not _queue.is_empty():
		_cur = _queue.pop_front()
		if _shown.has(_cur):
			_cur = ""
		else:
			_shown[_cur] = true
			_save()
			_cur_t = HOLD.get(_cur, 7.0)
			_rows = (HINTS[_cur] as Array).duplicate()
			if _cur == "combat" and _is_knight(hero):
				_rows.append_array(HINTS["combat_knight"])
				_cur_t += 2.0
	_card.modulate.a = _alpha
	_card.queue_redraw()


## Игрок уже сделал то, о чём подсказка — гасим раньше
func _done(id: String) -> bool:
	match id:
		"move":
			return _walked > 140.0
		"run":
			return _ran_t > 1.0
		"map":
			return Input.is_action_pressed("map") if InputMap.has_action("map") else false
		"inventory":
			return Input.is_action_pressed("ui_cancel")
		"lock":
			return Input.is_action_pressed("focus_target")
		"heal":
			return Input.is_action_pressed("ability_use")
	return false


func _is_knight(hero: Node) -> bool:
	var s: Script = hero.get_script()
	return s != null and s.resource_path.ends_with("Player_scene/player.gd")


# ── Плашка ───────────────────────────────────────────────────────────────────

const ROW_H := 50.0
## Колонка клавиш не уже этого (иначе — по самой длинной строке клавиш)
const KEYS_MIN := 120.0
const PAD := Vector2(30, 18)


func _draw_card() -> void:
	if _cur == "" or _rows.is_empty():
		return
	var vp := _card.get_viewport_rect().size
	# Ширина: самая длинная строка
	var text_w := 0.0
	for row in _rows:
		var a := _font.get_string_size(tr(String(row[1])), HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
		var b := _italic.get_string_size(tr(String(row[2])), HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x if row[2] != "" else 0.0
		text_w = maxf(text_w, maxf(a, b))
	var keys_w := KEYS_MIN
	for row in _rows:
		var kw := 0.0
		for k in row[0]:
			kw += KeyGlyph.width(_font, String(k)) + 6.0
		keys_w = maxf(keys_w, kw + 18.0)
	var w := PAD.x * 2.0 + keys_w + text_w
	var h := PAD.y * 2.0 + ROW_H * _rows.size()
	var r := Rect2(Vector2((vp.x - w) * 0.5, vp.y - 160.0 - h), Vector2(w, h))
	# Тёмная полоса, гаснущая к краям, и тонкая золотая черта сверху
	var n := 32
	var sw := (w + 160.0) / n
	for i in n:
		var t := (i + 0.5) / n
		var a := smoothstep(0.0, 0.35, 1.0 - absf(t - 0.5) * 2.0)
		_card.draw_rect(Rect2(r.position.x - 80.0 + i * sw, r.position.y, sw + 0.5, h), Color(0, 0, 0, 0.62 * a))
		_card.draw_rect(Rect2(r.position.x - 80.0 + i * sw, r.position.y, sw + 0.5, 1), Color(Style.GOLD, 0.45 * a))
	var y := r.position.y + PAD.y + ROW_H * 0.5
	for row in _rows:
		var kx := r.position.x + PAD.x
		for k in row[0]:
			kx += KeyGlyph.draw(_card, _font, String(k), Vector2(kx, y)) + 6.0
		var tx := r.position.x + PAD.x + keys_w
		var note: String = tr(String(row[2])) if row[2] != "" else ""
		var ty := y + (0.0 if note == "" else -6.0)
		_card.draw_string(_font, Vector2(tx, ty + 7), tr(String(row[1])), HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Style.TEXT)
		if note != "":
			_card.draw_string(_italic, Vector2(tx, ty + 27), note, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Style.TEXT_DIM)
		y += ROW_H


# ── Что уже показано ─────────────────────────────────────────────────────────

func _load() -> void:
	var cf := ConfigFile.new()
	if cf.load(SAVE) == OK:
		for id in cf.get_section_keys("shown") if cf.has_section("shown") else PackedStringArray():
			_shown[id] = true


func _save() -> void:
	var cf := ConfigFile.new()
	for id in _shown:
		cf.set_value("shown", id, true)
	cf.save(SAVE)
