extends Node
## demo_shots.gd — набор скриншотов для демонстрации (сцена tools/demo_shots.tscn).
## Один запуск = один герой: мир при разном времени суток и погоде, крупный план,
## боевая поза, все вкладки инвентаря (сумка заполнена товарами магазина) и сам
## магазин. Запуск НЕ headless — нужен рендер:
##   godot --path . --resolution 1920x1080 res://tools/demo_shots.tscn --
##       --hero=knight|archer|mage|druid --out=<папка> [--parts=world,close,combat,inv,shop,extras]
##       [--matrix] [--lang=ru|en] [--wait=14] [--spot=x,y]
## --matrix — полная сетка «время суток × погода» (иначе короткий набор).
## В сейв ничего не пишется (слот не загружается), настройки игрока не трогаются:
## качество графики и язык выставляются только в памяти.

const HOURS := [
	["1_dawn", 6.3], ["2_morning", 9.0], ["3_noon", 12.0], ["4_golden", 17.4],
	["5_sunset", 18.8], ["6_dusk", 19.9], ["7_night", 23.0],
]
const WEATHERS := [
	["clear", 0], ["cloudy", 1], ["fog", 2], ["rain", 3], ["storm", 4],
]
## Короткий набор (для остальных героев): [час, погода]
const QUICK := [
	["1_dawn", "clear"], ["3_noon", "clear"], ["5_sunset", "clear"], ["7_night", "clear"],
	["3_noon", "fog"], ["4_golden", "cloudy"], ["7_night", "rain"], ["7_night", "storm"],
]

var _args := {}
var _out := ""
var _hero_id := "knight"
var _hero: Node2D
var _cam: Camera2D
var _w: Node
var _count := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		_args[kv[0]] = kv[1] if kv.size() > 1 else ""
	_out = String(_args.get("out", "user://demo"))
	_hero_id = String(_args.get("hero", "knight"))
	var parts := String(_args.get("parts", "world,close,combat,inv,shop,extras")).split(",", false)

	# Качество — максимум, язык — как задан; только в память
	var gq := get_node("/root/GraphicsQuality")
	gq.set("auto", false)
	gq.set("manual_level", 3)
	var lang := String(_args.get("lang", "ru"))
	var gs := get_node("/root/GameSettings")
	gs.set("language", lang)
	TranslationServer.set_locale(lang)
	if lang == "ru":
		# для ru перевода нет — без этого Godot подставляет английский fallback
		var en := TranslationServer.get_translation_object("en")
		if en:
			TranslationServer.remove_translation(en)
	print("[demo] locale=", TranslationServer.get_locale(), " hero=", _hero_id)

	var sm := get_node("/root/SaveManager")
	if not sm.call("is_loaded"):
		sm.set("character_id", _hero_id)
	var target: Node = load("res://reference_map_level/reference_map.tscn").instantiate()
	get_tree().root.add_child.call_deferred(target)
	get_tree().set_deferred("current_scene", target)
	await get_tree().create_timer(float(_args.get("wait", "14"))).timeout

	_w = get_node("/root/Weather")
	_w.set("time_frozen", true)
	_hero = _find_hero()
	if _hero == null:
		push_error("[demo] герой не найден")
		get_tree().quit(1)
		return
	_cam = _hero.get_node_or_null("Camera2D") as Camera2D
	_prepare()
	await _sleep(1.0)

	for p in parts:
		match p:
			"world":
				await _world()
			"close":
				await _close_up()
			"combat":
				await _combat()
			"inv":
				await _inventory()
			"shop":
				await _shop()
			"town":
				await _town()
			"extras":
				await _extras()
	print("[demo] готово, снимков: ", _count)
	get_tree().quit()


## Крупный план: зумом камеры героя заведует автозагрузка Juice (база
## _cam_base_zoom × зоны × толчки) — меняем её базу, как режим трейлера
var _saved_base := Vector2.ZERO


func _cam_on(zoom: float) -> void:
	var j := get_node("/root/Juice")
	if _saved_base == Vector2.ZERO:
		_saved_base = j.get("_cam_base_zoom")
	j.set("_cam_base_zoom", _saved_base * zoom)
	j.set("_cam_dirty", true)


func _cam_off() -> void:
	if _saved_base == Vector2.ZERO:
		return
	var j := get_node("/root/Juice")
	j.set("_cam_base_zoom", _saved_base)
	j.set("_cam_dirty", true)
	_saved_base = Vector2.ZERO


func _prepare() -> void:
	# Подсказки управления внизу экрана в кадр не нужны
	var hints := get_tree().current_scene.find_child("ControlHints", true, false)
	if hints:
		hints.queue_free()
	for n in get_tree().root.find_children("*", "CanvasLayer", true, false):
		for c in n.get_children():
			if c.get_script() and String(c.get_script().resource_path).ends_with("control_hints.gd"):
				c.queue_free()
	# Деньги: золото у всех, души у мага (его валюта) — для магазина
	if "gold" in _hero:
		_hero.gold = 1850
	if "souls" in _hero:
		_hero.souls = 1850
	if "skill_points" in _hero:
		_hero.skill_points = 6
	if _args.has("spot"):
		var xy := String(_args["spot"]).split(",")
		_hero.global_position = Vector2(float(xy[0]), float(xy[1]))


# ── снимки ────────────────────────────────────────────────────────────

func _sleep(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _shot(rel: String) -> void:
	await RenderingServer.frame_post_draw
	var path := "%s/%s.png" % [_out, rel]
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	get_viewport().get_texture().get_image().save_png(path)
	_count += 1
	print("[demo] ", path)


func _sky(hour: float, kind: int, settle := 2.6) -> void:
	_w.call("set_weather", kind, true)
	_w.call("set_hour", hour)
	await _sleep(settle)


## Мир: время суток и погода (героя видно в центре кадра)
func _world() -> void:
	if _args.has("matrix"):
		for h in HOURS:
			for wt in WEATHERS:
				await _sky(h[1], wt[1])
				await _shot("01_time_weather/%s_%s_%s" % [_hero_id, h[0], wt[0]])
	else:
		for q in QUICK:
			var hour := 12.0
			for h in HOURS:
				if h[0] == q[0]:
					hour = h[1]
			var kind := 0
			for wt in WEATHERS:
				if wt[0] == q[1]:
					kind = wt[1]
			await _sky(hour, kind)
			await _shot("02_heroes/%s/world_%s_%s" % [_hero_id, q[0], q[1]])


## Крупный план героя днём и ночью
func _close_up() -> void:
	_cam_on(2.2)
	await _sky(12.0, 0)
	await _sleep(1.0)
	await _shot("02_heroes/%s/closeup_day" % _hero_id)
	await _sky(17.4, 0, 1.5)
	await _shot("02_heroes/%s/closeup_golden" % _hero_id)
	await _sky(23.0, 3)
	await _shot("02_heroes/%s/closeup_night_rain" % _hero_id)
	_cam_off()
	await _sleep(0.8)


## Боевая поза: обычный удар и особое действие
func _combat() -> void:
	await _sky(17.4, 0)
	_cam_on(1.6)
	await _sleep(0.8)
	for act in ["attack", "special"]:
		if not InputMap.has_action(act):
			continue
		Input.action_press(act)
		await _sleep(0.22)
		await _shot("02_heroes/%s/combat_%s" % [_hero_id, act])
		Input.action_release(act)
		await _sleep(1.6)
	_cam_off()


## Город: рыночная площадь с обетным камнем и факелами (день, закат, ночь у огня)
const TOWN_SPOT := Vector2(-169, 1345)


func _town() -> void:
	var back := _hero.global_position
	_hero.global_position = TOWN_SPOT
	await _sleep(3.0)
	for q in [["noon_clear", 12.0, 0], ["sunset_clear", 18.8, 0], ["night_clear", 23.0, 0], ["night_rain", 23.0, 3]]:
		await _sky(q[1], q[2], 2.4)
		await _shot("02_heroes/%s/town_%s" % [_hero_id, q[0]])
	_hero.global_position = back
	await _sleep(1.5)


# ── инвентарь ─────────────────────────────────────────────────────────

func _shop_node() -> Node:
	return get_tree().get_first_node_in_group("shop_menu")


## Сумка «полностью»: все товары магазина этого класса (до лимита стака)
func _fill_bag() -> void:
	var shop := _shop_node()
	var ui = _hero.get("inventory_ui")
	if shop == null or ui == null:
		return
	shop.call("_build_items_for", _hero)
	var inv = _hero.get("inventory_system")
	for it in shop.get("items"):
		var nm: String = it["name"]
		var cap: int = int(it.get("max", 3))
		cap = mini(cap, 3)
		for i in cap:
			if inv != null and it.has("max") and inv.get_count(nm) >= int(it["max"]):
				break
			var ab = shop.call("make_ability", nm)
			if ab != null:
				ui.add_item(ab)
	# Метки «НОВОЕ» в кадре не нужны
	for k in ["_new_items", "_new_spells"]:
		var d = ui.get(k)
		if d is Dictionary:
			d.clear()


func _inventory() -> void:
	var ui = _hero.get("inventory_ui")
	if ui == null:
		return
	await _sky(12.0, 0, 1.2)
	_fill_bag()
	await _sleep(0.6)
	ui.open()
	await _sleep(1.0)
	var tab_names := {0: "inventory", 1: "skills", 2: "talismans", 3: "settings", 4: "magic", 5: "grimoire"}
	var ids: Array = ui.get("_tab_ids").duplicate()
	if _hero_id == "mage":
		ids.append(5)
	for id in ids:
		ui.call("_on_tab_pressed", id)
		await _sleep(1.0)
		var nm: String = tab_names.get(id, str(id))
		await _shot("03_inventory/%s/%d_%s" % [_hero_id, id, nm])
		if id == 0:
			# выбранные предметы: видна карточка с описанием
			for idx in [0, 4, 8]:
				ui.call("_select_slot", idx, false)
				await _sleep(0.7)
				await _shot("03_inventory/%s/%d_%s_item%d" % [_hero_id, id, nm, idx])
		elif id == 1:
			# открыть первое дерево навыков (Enter)
			var ev := InputEventKey.new()
			ev.keycode = KEY_ENTER
			ev.pressed = true
			ui.call("_unhandled_input", ev)
			await _sleep(1.0)
			await _shot("03_inventory/%s/%d_%s_tree" % [_hero_id, id, nm])
	# Стена трофеев рыцаря (T)
	if _hero_id == "knight":
		var kev := InputEventKey.new()
		kev.keycode = KEY_T
		kev.pressed = true
		ui.call("_on_tab_pressed", 0)
		await _sleep(0.6)
		ui.call("_unhandled_input", kev)
		await _sleep(1.0)
		await _shot("03_inventory/%s/6_trophies" % _hero_id)
	ui.close()
	await _sleep(1.0)


# ── магазин ───────────────────────────────────────────────────────────

func _shop() -> void:
	var shop := _shop_node()
	if shop == null:
		push_warning("[demo] магазин не найден")
		return
	await _sky(12.0, 0, 1.0)
	shop.call("open_shop", _hero)
	await _sleep(1.2)
	var n: int = shop.get("items").size()
	await _shot("04_shop/%s/1_open" % _hero_id)
	var picks := [mini(2, n - 1), n / 2, n - 1]
	var k := 2
	for idx in picks:
		shop.set("selected_index", idx)
		var item_h := 76.0
		var tgt := clampf(float(idx) * item_h - 250.0, 0.0, shop.call("_max_scroll"))
		shop.set("target_scroll", tgt)
		shop.set("scroll_offset", tgt)
		await _sleep(0.9)
		await _shot("04_shop/%s/%d_item%d" % [_hero_id, k, idx])
		k += 1
	# окно подтверждения покупки
	shop.set("selected_index", 0)
	shop.set("target_scroll", 0.0)
	shop.set("scroll_offset", 0.0)
	shop.call("_open_confirm", 0)
	await _sleep(0.9)
	await _shot("04_shop/%s/%d_confirm" % [_hero_id, k])
	shop.set("pending_buy_index", -1)
	shop.call("close_shop")
	await _sleep(1.0)


# ── прочее: экран смерти, находка ─────────────────────────────────────

func _extras() -> void:
	await _sky(19.9, 0, 1.2)
	var lu = load("res://Levels/loot/loot_ui.gd").of(get_tree())
	if lu:
		lu.show_prompt(true)
		await _sleep(1.4)
		await _shot("05_extras/%s/loot_prompt" % _hero_id)
		lu.show_prompt(false)
	var ds = load("res://Levels/death/death_screen.gd").of(get_tree())
	if ds:
		ds.play(func(): pass)
		await _sleep(5.5)
		await _shot("05_extras/%s/death_screen" % _hero_id)


func _find_hero() -> Node2D:
	for n in get_tree().get_nodes_in_group("player"):
		if n.is_multiplayer_authority():
			return n
	return null
