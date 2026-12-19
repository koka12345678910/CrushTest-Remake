extends Node
## SaveManager.gd — слоты сохранения (автозагрузка).
##
## Формат тот же, что у настроек (ConfigFile, см. GameSettings.gd) — текстовый,
## читаемый глазами, легко чинится руками при отладке. Каждый слот — отдельный
## файл user://saves/slot_N.cfg, чтобы повреждение одного не уносило остальные.
##
## ПЕРСОНАЖ ВЫБИРАЕТСЯ ОДИН РАЗ. character_id пишется при создании слота и
## дальше только читается — во всём проекте нет кода, который меняет его у
## существующего сейва. Захотел другого героя — заводи новый слот.

signal slot_changed

const SLOT_COUNT := 3
const SAVE_DIR := "user://saves"
const SAVE_VERSION := 1

## Какой слот сейчас в игре. -1 = ни один (уровень запустили напрямую из
## редактора, минуя меню) — тогда играем за Characters.FALLBACK и ничего не пишем
var current_slot := -1

var character_id := ""
var gold := 0
## Души — валюта мага (character_base.gd::souls), тот же контракт, что у gold
var souls := 0
var skill_points := 0
var skill_progress := 0
## id открытых узлов дерева навыков (см. Save/skill_trees.gd,
## Player_scene/player.gd::unlocked_skills) — те же id, что использует
## персонаж, копия хранится тут для сейва, тот же контракт, что у gold
var unlocked_skills: Array = []
var playtime := 0.0
var created_at := 0
## Милли, а не целые секунды: по этой метке кнопка "ПРОДОЛЖИТЬ" выбирает
## последний сейв, и с точностью до секунды два сохранения подряд оказывались
## бы неразличимы. Именно int, а не float: ConfigFile пишет дробные числа с
## урезанной точностью и из 1787913753.0 на диске получалось 1787910000.0 —
## то есть промах почти на час
var last_played_ms := 0
## Подобранный лут (Levels/loot/loot_item.gd): id находок, которые больше не
## появляются. id = путь сцены уровня + путь узла находки в ней
var taken_loot: Array = []
## Костры (Levels/bonfire/bonfire.gd): зажжённые и последний, у которого
## отдыхали — там герой появляется при загрузке
var lit_bonfires: Array = []
var last_bonfire := ""
## Дома, куда можно войти и которые герой нашёл сам (Levels/house_interior.gd):
## только они отмечены на карте (reference_map_level/scripts/world_map.gd)
var found_houses: Array = []
## Содержимое сумки: имя способности (Ability.ability_name) -> сколько штук.
## has_inventory = false — сумку ещё ни разу не сохраняли (новый слот): тогда
## у героя остаются стартовые предметы, а не пустая сумка
var inventory: Dictionary = {}
var has_inventory := false
## Предметы, которых эта версия игры не знает: сумку ими не наполнить, но и
## терять нельзя — лежат отдельно и пишутся обратно
var unknown_items: Dictionary = {}
## Три быстрых слота по порядку — ключи предметов (Items.key_of).
## has_quick_slots = false — сейв старый: остаются стартовые слоты героя
var quick_slots: Array = []
var has_quick_slots := false
## Остаток долгих перезарядок (дольше LONG_COOLDOWN): ключ -> секунды. Иначе
## перезаход в игру их обнулял бы
var cooldowns: Dictionary = {}
const LONG_COOLDOWN := 30.0
## Кто уже бросал кубик на предмет (Levels/loot/loot_drops.gd) — один раз за
## сохранение: после отдыха враг даёт только золото
var drop_rolled: Array = []
## Выпавшее и не подобранное: [{id, level, item, count, pos}]
var ground_loot: Array = []
const Items := preload("res://Inventory/items/items.gd")
## Книга заклинаний рыцаря (Player_scene/magic/knight_magic.gd) — имена
## выученных благословений
var spells: Array = []
## Своё у каждого героя (get_hero_progress/set_hero_progress на персонаже):
## у рыцаря — счётчики трофеев, у мага — ранги заклинаний и сосуд душ
var hero_progress: Dictionary = {}


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(SAVE_DIR)


func slot_path(slot: int) -> String:
	return "%s/slot_%d.cfg" % [SAVE_DIR, slot]


func slot_exists(slot: int) -> bool:
	return FileAccess.file_exists(slot_path(slot))


func is_loaded() -> bool:
	return current_slot >= 0


func has_any_slot() -> bool:
	for i in SLOT_COUNT:
		if slot_exists(i):
			return true
	return false


## Первый свободный слот или -1, если все заняты
func first_free_slot() -> int:
	for i in SLOT_COUNT:
		if not slot_exists(i):
			return i
	return -1


## Слот, в который играли последним — для кнопки "ПРОДОЛЖИТЬ". -1, если сейвов нет
func last_recent_slot() -> int:
	var best := -1
	var best_time := -1
	for i in SLOT_COUNT:
		var info := peek_slot(i)
		if info.is_empty():
			continue
		var t: int = info.get("last_played_ms", 0)
		if t > best_time:
			best_time = t
			best = i
	return best


## Прочитать слот, НЕ делая его текущим — для списка сохранений в меню.
## Пустой словарь = слота нет
func peek_slot(slot: int) -> Dictionary:
	var cfg := ConfigFile.new()
	if cfg.load(slot_path(slot)) != OK:
		return {}
	return {
		"character_id": cfg.get_value("save", "character_id", Characters.FALLBACK),
		"gold": cfg.get_value("progress", "gold", 0),
		"souls": cfg.get_value("progress", "souls", 0),
		"skill_points": cfg.get_value("progress", "skill_points", 0),
		"skill_progress": cfg.get_value("progress", "skill_progress", 0),
		"unlocked_skills": cfg.get_value("progress", "unlocked_skills", []),
		"playtime": cfg.get_value("progress", "playtime", 0.0),
		"created_at": cfg.get_value("save", "created_at", 0),
		"last_played_ms": cfg.get_value("save", "last_played_ms", 0),
		"taken_loot": cfg.get_value("world", "taken_loot", []),
		"lit_bonfires": cfg.get_value("world", "lit_bonfires", []),
		"last_bonfire": cfg.get_value("world", "last_bonfire", ""),
		"found_houses": cfg.get_value("world", "found_houses", []),
		"inventory": cfg.get_value("progress", "inventory", {}),
		"has_inventory": cfg.has_section_key("progress", "inventory"),
		"spells": cfg.get_value("progress", "spells", []),
		"hero_progress": cfg.get_value("progress", "hero_progress", {}),
		"unknown_items": cfg.get_value("progress", "unknown_items", {}),
		"quick_slots": cfg.get_value("progress", "quick_slots", []),
		"has_quick_slots": cfg.has_section_key("progress", "quick_slots"),
		"cooldowns": cfg.get_value("progress", "cooldowns", {}),
		"drop_rolled": cfg.get_value("world", "drop_rolled", []),
		"ground_loot": cfg.get_value("world", "ground_loot", []),
	}


# ----------------------------------------------------------
# СОЗДАНИЕ / ЗАГРУЗКА / УДАЛЕНИЕ
# ----------------------------------------------------------

## Новое прохождение. Единственное место, где вообще задаётся character_id
func create_slot(slot: int, new_character_id: String) -> bool:
	if slot < 0 or slot >= SLOT_COUNT:
		push_error("[SaveManager] Слот вне диапазона: %d" % slot)
		return false
	if not Characters.exists(new_character_id):
		push_error("[SaveManager] Неизвестный персонаж: %s" % new_character_id)
		return false

	current_slot = slot
	character_id = new_character_id
	gold = 0
	souls = 0
	skill_points = 0
	skill_progress = 0
	unlocked_skills = []
	playtime = 0.0
	created_at = int(Time.get_unix_time_from_system())
	last_played_ms = int(Time.get_unix_time_from_system() * 1000.0)
	taken_loot = []
	lit_bonfires = []
	last_bonfire = ""
	found_houses = []
	inventory = {}
	has_inventory = false
	spells = []
	hero_progress = {}
	_clear_items()
	save()
	slot_changed.emit()
	return true


func load_slot(slot: int) -> bool:
	var info := peek_slot(slot)
	if info.is_empty():
		return false
	current_slot = slot
	character_id = info["character_id"]
	gold = info["gold"]
	souls = info["souls"]
	skill_points = info["skill_points"]
	skill_progress = info["skill_progress"]
	unlocked_skills = info["unlocked_skills"]
	playtime = info["playtime"]
	created_at = info["created_at"]
	last_played_ms = info["last_played_ms"]
	taken_loot = info["taken_loot"]
	lit_bonfires = info["lit_bonfires"]
	last_bonfire = info["last_bonfire"]
	found_houses = info["found_houses"]
	inventory = info["inventory"]
	has_inventory = info["has_inventory"]
	spells = info["spells"]
	hero_progress = info["hero_progress"]
	quick_slots = info["quick_slots"]
	has_quick_slots = info["has_quick_slots"]
	cooldowns = info["cooldowns"]
	drop_rolled = info["drop_rolled"]
	ground_loot = info["ground_loot"]
	# Незнакомое — в сторону, а ставшее знакомым (вернули предмет) — в сумку
	unknown_items = {}
	var bag: Dictionary = info["unknown_items"].duplicate()
	for key in inventory:
		bag[key] = int(inventory[key]) + int(bag.get(key, 0))
	inventory = {}
	for key in bag:
		if Items.knows(key):
			inventory[key] = bag[key]
		else:
			push_warning("[SaveManager] Неизвестный предмет в сейве, сохранён как есть: %s" % key)
			unknown_items[key] = bag[key]
	slot_changed.emit()
	return true


func save() -> void:
	if not is_loaded():
		return  # играем без слота (запуск уровня из редактора) — писать некуда
	last_played_ms = int(Time.get_unix_time_from_system() * 1000.0)
	var cfg := ConfigFile.new()
	cfg.set_value("save", "version", SAVE_VERSION)
	cfg.set_value("save", "character_id", character_id)
	cfg.set_value("save", "created_at", created_at)
	cfg.set_value("save", "last_played_ms", last_played_ms)
	cfg.set_value("progress", "gold", gold)
	cfg.set_value("progress", "souls", souls)
	cfg.set_value("progress", "skill_points", skill_points)
	cfg.set_value("progress", "skill_progress", skill_progress)
	cfg.set_value("progress", "unlocked_skills", unlocked_skills)
	cfg.set_value("progress", "playtime", playtime)
	if has_inventory:
		cfg.set_value("progress", "inventory", inventory)
	if not unknown_items.is_empty():
		cfg.set_value("progress", "unknown_items", unknown_items)
	if has_quick_slots:
		cfg.set_value("progress", "quick_slots", quick_slots)
	cfg.set_value("progress", "cooldowns", cooldowns)
	cfg.set_value("world", "drop_rolled", drop_rolled)
	cfg.set_value("world", "ground_loot", ground_loot)
	cfg.set_value("world", "taken_loot", taken_loot)
	cfg.set_value("world", "lit_bonfires", lit_bonfires)
	cfg.set_value("world", "last_bonfire", last_bonfire)
	cfg.set_value("world", "found_houses", found_houses)
	cfg.set_value("progress", "spells", spells)
	cfg.set_value("progress", "hero_progress", hero_progress)
	cfg.save(slot_path(current_slot))


func delete_slot(slot: int) -> void:
	if not slot_exists(slot):
		return
	# Путь user:// отдаём как есть: globalize_path в экспортированной сборке
	# указывает не туда, куда в редакторе, а DirAccess понимает user:// сам
	DirAccess.remove_absolute(slot_path(slot))
	if current_slot == slot:
		unload()
	slot_changed.emit()


## Выгрузить текущий слот из памяти (выход в меню), файл при этом остаётся
func unload() -> void:
	current_slot = -1
	character_id = ""
	gold = 0
	souls = 0
	skill_points = 0
	skill_progress = 0
	unlocked_skills = []
	playtime = 0.0
	last_played_ms = 0
	taken_loot = []
	lit_bonfires = []
	last_bonfire = ""
	found_houses = []
	inventory = {}
	has_inventory = false
	spells = []
	hero_progress = {}
	_clear_items()


func _clear_items() -> void:
	unknown_items = {}
	quick_slots = []
	has_quick_slots = false
	cooldowns = {}
	drop_rolled = []
	ground_loot = []


# ----------------------------------------------------------
# СВЯЗЬ С ПЕРСОНАЖЕМ
# ----------------------------------------------------------

## Кем играть прямо сейчас. Слота может не быть (F6 по уровню в редакторе) —
## тогда отдаём персонажа по умолчанию, чтобы отладочный запуск работал
func get_character_id() -> String:
	if character_id != "" and Characters.exists(character_id):
		return character_id
	return Characters.FALLBACK


## Перелить сохранённый прогресс в только что заспавненного персонажа.
## has-проверки, а не прямое присваивание: у лучника и мага пока нет ни золота,
## ни остальных полей рыцаря, и обращение к ним уронило бы спавн
func apply_to(character: Node) -> void:
	if not is_loaded():
		return
	if "gold" in character:
		character.gold = gold
	if "souls" in character:
		character.souls = souls
	if "skill_points" in character:
		character.skill_points = skill_points
	if "skill_progress" in character:
		character.skill_progress = skill_progress
	if "unlocked_skills" in character:
		# unlocked_skills на персонаже — typed Array[String]; присваивание
		# обычного (нетипизированного) Array через динамическое свойство
		# (character типизирован как Node, а не как player.gd) НЕ делает
		# неявную конвертацию и падает с "Invalid assignment... type Array" —
		# assign() внутрь уже типизированного массива конвертирует по-честному
		var typed_ids: Array[String] = []
		typed_ids.assign(unlocked_skills)
		character.unlocked_skills = typed_ids
		# _ready() уже отработал к этому моменту (apply_to зовётся отложенно
		# из player_spawner.gd) и успел пересчитать бонусы на пустом
		# unlocked_skills — пересчитываем ещё раз, теперь по-настоящему
		if character.has_method("recompute_skill_modifiers"):
			character.recompute_skill_modifiers()
	_restore_inventory(character)
	if character.has_method("set_hero_progress"):
		character.set_hero_progress(hero_progress)
	var magic = character.get("magic")
	if magic:
		for spell_name in spells:
			magic.learn(spell_name)


## Сумка: стартовые предметы героя заменяем сохранённым содержимым. Раньше
## сумка не сохранялась вовсе — купленное и найденное пропадало при перезапуске
func _restore_inventory(character: Node) -> void:
	if not has_inventory:
		return
	var inv = character.get("inventory_system")
	if inv == null:
		return
	inv.clear()
	# Предметы собирает каталог (Inventory/items/items.gd) — лавка на уровне не нужна
	for key in inventory:
		var ab: Ability = Items.make(key)
		if ab != null and int(inventory[key]) > 0:
			inv.add_item(ab, int(inventory[key]))
	var slots = character.get("ability_system")
	if slots == null:
		return
	# Быстрые слоты заполнены стартовыми предметами: есть сохранённый набор —
	# ставим его, нет (старый сейв) — убираем те, которых в сумке больше нет
	for i in range(slots.abilities.size() - 1, -1, -1):
		if has_quick_slots or not inv.has_charges(slots.abilities[i].ability_name):
			slots.remove_ability(i)
	for key in cooldowns:
		slots.set_cooldown(Items.name_of(key), float(cooldowns[key]))
	if has_quick_slots:
		for key in quick_slots:
			var ab: Ability = Items.make(key)
			if ab != null and inv.has_charges(ab.ability_name):
				slots.add_ability(ab)


# ----------------------------------------------------------
# ЛУТ
# ----------------------------------------------------------

func is_loot_taken(id: String) -> bool:
	return id in taken_loot


## Находку подобрали — запоминаем и сразу пишем на диск вместе с тем, что из
## неё получено (золото, предмет в сумке), чтобы одно не разошлось с другим
func mark_loot_taken(id: String, character: Node) -> void:
	if not is_loaded():
		return
	if not id in taken_loot:
		taken_loot.append(id)
	capture_from(character)


## Дом найден — отмечен на карте; без слота помнится до конца запуска
func is_house_found(id: String) -> bool:
	return id in found_houses


func mark_house_found(id: String, character: Node) -> void:
	if not id in found_houses:
		found_houses.append(id)
	capture_from(character)


func is_drop_rolled(id: String) -> bool:
	return id in drop_rolled


func mark_drop_rolled(id: String) -> void:
	if not id in drop_rolled:
		drop_rolled.append(id)


## Предмет выпал на землю: запоминаем до подбора и сразу пишем на диск
func add_ground_loot(level: String, item: String, count: int, pos: Vector2, character: Node) -> Dictionary:
	var rec := {"id": "%d_%d" % [Time.get_ticks_usec(), randi()], "level": level, "item": item,
			"count": count, "pos": pos}
	ground_loot.append(rec)
	capture_from(character)
	return rec


## Подобрали — из сейва уходит вместе с появлением в сумке
func remove_ground_loot(id: String, character: Node) -> void:
	ground_loot = ground_loot.filter(func(r): return r.get("id", "") != id)
	capture_from(character)


# ----------------------------------------------------------
# КОСТРЫ (Levels/bonfire/bonfire.gd)
# ----------------------------------------------------------
# Без загруженного слота (уровень запущен из редактора) костры всё равно
# помнятся до конца запуска — на диск не пишется только сам сейв

func is_bonfire_lit(id: String) -> bool:
	return id in lit_bonfires


func mark_bonfire_lit(id: String, character: Node) -> void:
	if not id in lit_bonfires:
		lit_bonfires.append(id)
	capture_from(character)


## Отдых у костра: он — точка появления, и игра сохраняется целиком
func set_last_bonfire(id: String, character: Node) -> void:
	last_bonfire = id
	if not id in lit_bonfires:
		lit_bonfires.append(id)
	capture_from(character)


func _capture_slots(slots, inv) -> void:
	if slots == null:
		return
	quick_slots = []
	for ab in slots.abilities:
		quick_slots.append(Items.key_of(ab))
	has_quick_slots = true
	cooldowns = {}
	for it in inv.get_all():
		var ab := it as Ability
		if ab and ab.cooldown_duration > LONG_COOLDOWN:
			var left: float = slots.cooldown_left(ab.ability_name)
			if left > 0.0:
				cooldowns[Items.key_of(ab)] = snappedf(left, 0.1)


## Забрать прогресс из персонажа и записать на диск
func capture_from(character: Node) -> void:
	if not is_loaded() or not is_instance_valid(character):
		return
	if "gold" in character:
		gold = character.gold
	if "souls" in character:
		souls = character.souls
	if "skill_points" in character:
		skill_points = character.skill_points
	if "skill_progress" in character:
		skill_progress = character.skill_progress
	if "unlocked_skills" in character:
		unlocked_skills = character.unlocked_skills.duplicate()
	var inv = character.get("inventory_system")
	if inv != null:
		inventory = {}
		for it in inv.get_all():
			var ab := it as Ability
			if ab:
				inventory[Items.key_of(ab)] = inv.get_count(ab.ability_name)
		has_inventory = true
		_capture_slots(character.get("ability_system"), inv)
	var magic = character.get("magic")
	if magic:
		spells = magic.known_spell_names()
	if character.has_method("get_hero_progress"):
		hero_progress = character.get_hero_progress()
	save()
