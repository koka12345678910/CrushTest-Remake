extends RefCounted
## items.gd — единый каталог расходников и всего, что может лежать в сумке.
##
## От магазина не зависит: сумку из сейва, выпавшую добычу и находки на карте
## собирает он (make), а лавка (Shop/shop_menu.gd) берёт отсюда же товары и
## цены (shop_items). Новый предмет — одна запись в DATA, отдельный класс не
## нужен: всё исполняет Inventory/items/consumable_item.gd по полям записи.
##
## Ключ предмета в сейве — постоянный id ("black_bread"). У старых предметов
## (зелья, навыки, талисманы) id нет, их ключ — название, как и было.
##
## Поля записи:
##   name, kind (KINDS), rarity (RARITIES), heroes ([] — все), gold/souls
##   (0 — в лавке нет), max, cooldown;
##   use_time — сколько секунд стоять неподвижно (прервали — не потрачено);
##   heal — здоровье сразу; stamina — доля выносливости сразу;
##   resource — {герой: доля главного ресурса}, odr — столько Одра рыцарю;
##   effects — временные эффекты (Player_scene/hero_effects.gd);
##   throw — бросок (Levels/items/thrown_item.gd);
##   alt — что выпадет вместо него герою, которому он не годится.

const Consumable := preload("res://Inventory/items/consumable_item.gd")

const KINDS := {
	"food": "Еда", "drink": "Напиток", "herb": "Трава",
	"weapon_coating": "Смазка оружия", "throwable": "Метательное", "utility": "Припас",
}
const RARITIES := {"common": "обычное", "uncommon": "необычное", "rare": "редкое"}

## Порядок в лавке
const ORDER := ["black_bread", "dried_cod", "pine_brew", "angelica_root", "boar_fat", "pine_resin",
	"bone_grit", "fishing_sinker", "memorial_bread", "bear_bile", "oath_wax", "black_communion"]

const DATA := {
	"black_bread": {
		"name": "Чёрный хлеб", "kind": "food", "rarity": "common", "heroes": [],
		"gold": 20, "souls": 12, "max": 5, "cooldown": 10.0,
		"use_time": 3.0, "heal": 25.0,
		"desc": "Восстанавливает 25 единиц здоровья. Чтобы поесть, необходимо оставаться неподвижным в течение 3 секунд.",
		"lore": "Тяжёлый ржаной хлеб, испечённый накануне штурма. На корке остался отпечаток маленькой ладони.",
	},
	"dried_cod": {
		"name": "Вяленая треска", "kind": "food", "rarity": "common", "heroes": [],
		"gold": 35, "souls": 21, "max": 4, "cooldown": 60.0,
		"effects": [{"time": 90.0, "mods": {"max_stamina": 1.25}}],
		"desc": "Увеличивает максимальный запас выносливости на 25% в течение 90 секунд.",
		"lore": "Рыба, высушенная на холодном северном ветру. Её брали в долгую дорогу те, кто не знал, когда вновь увидит дым родного очага.",
	},
	"pine_brew": {
		"name": "Хвойный отвар", "kind": "drink", "rarity": "common", "heroes": [],
		"gold": 40, "souls": 24, "max": 4, "cooldown": 18.0,
		"stamina": 0.45,
		"effects": [{"time": 2.0, "mods": {"stamina_regen": 0.75}}],
		"desc": "Мгновенно восстанавливает 45% выносливости. На следующие 2 секунды её восстановление замедляется на 25%.",
		"lore": "Горький отвар из молодых побегов сосны. Городская стража пила его перед последней сменой, когда ночь казалась особенно долгой.",
	},
	"angelica_root": {
		"name": "Корень дягиля", "kind": "herb", "rarity": "uncommon", "heroes": [],
		"gold": 55, "souls": 33, "max": 3, "cooldown": 25.0,
		"resource": {"knight": 0.2, "archer": 0.35, "mage": 0.4, "druid": 0.35},
		"desc": "Жевание горького корня помогает собрать силы. Восстанавливает часть основного ресурса героя.",
		"desc_hero": {
			"knight": "Жевание горького корня помогает собрать силы. Восстанавливает 20% Одра.",
			"archer": "Жевание горького корня помогает собрать силы. Восстанавливает 35% выносливости.",
			"mage": "Жевание горького корня помогает собрать силы. Восстанавливает 40% Сейда.",
			"druid": "Жевание горького корня помогает собрать силы. Восстанавливает 35% Роста.",
		},
		"lore": "Корень, собранный у подножия гор. Старики Скальдхейма верили, что растения, пережившие северную зиму, хранят в себе частицу её стойкости.",
	},
	"boar_fat": {
		"name": "Кабаний жир", "kind": "weapon_coating", "rarity": "common", "heroes": ["knight", "archer"],
		"gold": 35, "souls": 0, "max": 5, "cooldown": 30.0, "alt": "dried_cod",
		"effects": [{"time": 30.0, "group": "coating", "mods": {"attack_stamina": 0.7},
			"color": Color(0.98, 0.95, 0.82)}],
		"desc": "На 30 секунд уменьшает расход выносливости при обычных атаках на 30%.",
		"lore": "Топлёный жир в небольшой деревянной плошке. Им смазывали всё, чему полагалось служить дольше своего хозяина.",
	},
	"pine_resin": {
		"name": "Сосновая смола", "kind": "weapon_coating", "rarity": "common", "heroes": ["knight", "archer", "druid"],
		"gold": 45, "souls": 0, "max": 4, "cooldown": 30.0, "alt": "pine_brew",
		"effects": [{"time": 40.0, "charges": 5, "group": "coating", "on": "hit",
			"slow": [25.0, 3.0], "color": Color(0.85, 0.5, 0.16)}],
		"desc": "Следующие пять попаданий замедляют передвижение врагов на 25% на 3 секунды. Не действует на Крестоносца.",
		"lore": "Густая смола, собранная с надрезанных сосен. На дне сосуда остались щепки от недостроенной лодки.",
	},
	"bone_grit": {
		"name": "Костяная крошка", "kind": "weapon_coating", "rarity": "uncommon", "heroes": ["knight", "archer", "druid"],
		"gold": 50, "souls": 0, "max": 4, "cooldown": 30.0, "alt": "angelica_root",
		"effects": [{"time": 35.0, "charges": 5, "group": "coating", "on": "posture",
			"posture": 1.6, "color": Color(0.74, 0.73, 0.7)}],
		"desc": "Увеличивает урон концентрации на 60% для пяти подходящих ударов. Особенно действенна против защищающихся врагов.",
		"lore": "Мелкая кость, растёртая с животным жиром. Среди белой крошки попадаются осколки зубов, слишком малых для зверя.",
	},
	"fishing_sinker": {
		"name": "Рыбацкое грузило", "kind": "throwable", "rarity": "common", "heroes": [],
		"gold": 15, "souls": 9, "max": 8, "cooldown": 4.0,
		"throw": {"range": 160.0, "speed": 360.0, "damage": 1, "posture": 0.2,
			"sprite": "res://Levels/items/art/fishing_sinker_fly.png"},
		"desc": "Тяжёлое грузило, способное прервать подготовку выстрела или заклинания. Наносит небольшой физический урон.",
		"lore": "Грузило на обрывке просоленной бечевы. Чья-то рука наспех затянула последний узел.",
	},
	"memorial_bread": {
		"name": "Хлеб поминовения", "kind": "food", "rarity": "rare", "heroes": [],
		"gold": 95, "souls": 57, "max": 2, "cooldown": 60.0,
		"effects": [{"time": 45.0, "charges": 3, "on": "execution", "heal": 12.0}],
		"desc": "В течение 45 секунд каждая казнь восстанавливает 12 единиц здоровья. Срабатывает до трёх раз.",
		"lore": "Такой хлеб оставляли на могилах павших, чтобы те не знали голода в последнем пути. На некоторых могилах поутру находили лишь крошки.",
	},
	"bear_bile": {
		"name": "Желчь медведя", "kind": "drink", "rarity": "rare", "heroes": [],
		"gold": 80, "souls": 48, "max": 2, "cooldown": 60.0,
		"effects": [{"time": 15.0, "charges": 3, "on": "roll"}],
		"desc": "Позволяет выполнить три переката без затрат выносливости в течение 15 секунд.",
		"lore": "Почерневшая желчь в сосуде из полого рога. Охотники берегли её на тот случай, когда зверь ещё стоял на ногах, а человек уже не мог.",
	},
	"oath_wax": {
		"name": "Воск клятвы", "kind": "utility", "rarity": "rare", "heroes": [],
		"gold": 0, "souls": 0, "max": 2, "cooldown": 90.0,
		"effects": [{"time": 45.0, "charges": 1, "on": "posture_break", "posture_left": 0.6}],
		"desc": "Единожды предотвращает срыв концентрации в течение 45 секунд. Не спасает от истощения выносливости.",
		"lore": "Воск со свечей, горевших у Камня клятвы. В нём застыл отпечаток большого пальца воина, давно покинувшего этот мир.",
	},
	"black_communion": {
		"name": "Чёрное причастие", "kind": "drink", "rarity": "rare", "heroes": [],
		"gold": 0, "souls": 0, "max": 2, "cooldown": 90.0,
		"odr": 50.0, "resource": {"archer": 1.0, "mage": 0.7, "druid": 0.7},
		"effects": [{"time": 60.0, "mods": {"max_hp": 0.75}},
			{"id": "communion_breath", "time": 20.0, "mods": {"stamina_regen": 1.5}, "heroes": ["archer"]}],
		"desc": "Наполняет тело силой, уменьшая максимальное здоровье на четверть в течение 60 секунд.",
		"desc_hero": {
			"knight": "Наполняет тело силой: +50 Одра. Максимальное здоровье уменьшается на четверть на 60 секунд.",
			"archer": "Наполняет тело силой: выносливость полна и 20 секунд восстанавливается на 50% быстрее. Максимальное здоровье уменьшается на четверть на 60 секунд.",
			"mage": "Наполняет тело силой: +70% Сейда. Максимальное здоровье уменьшается на четверть на 60 секунд.",
			"druid": "Наполняет тело силой: +70% Роста. Максимальное здоровье уменьшается на четверть на 60 секунд.",
		},
		"lore": "Густая жидкость, которую воины Ордена принимают перед боем. На внутренней стороне медной крышки выцарапано солнце с лучами. Кто-то пытался соскоблить их ножом.",
	},
}

const _ABILITIES := "res://Inventory/systems/ability/abilities/"
## Прежние предметы: название → скрипт. Товары лавки, сумка из сейва, лут
const CLASSES := {
	"Мёд Поэзии": _ABILITIES + "honey_mead_ability.gd",
	"Песнь Валькирии": _ABILITIES + "valkyrie_song_ability.gd",
	"Эликсир Вальгаллы": _ABILITIES + "valhalla_elixir_ability.gd",
	"Руна Жертвы": _ABILITIES + "sacrifice_rune_ability.gd",
	"Безумие Берсерка": _ABILITIES + "berserk_ability.gd",
	"Благословение Бальдра": _ABILITIES + "baldur_blessing_ability.gd",
	"Глаз Одина": _ABILITIES + "odin_eye_ability.gd",
	"Кровь Фенрира": _ABILITIES + "fenrir_blood_ability.gd",
	# Лучница
	"Выстрел Валькирии": _ABILITIES + "archer/valkyrie_shot_ability.gd",
	"Коготь Фенрира": _ABILITIES + "archer/fenrir_claw_ability.gd",
	"Шёпот Одина": _ABILITIES + "archer/odin_whisper_ability.gd",
	"Танец Валькирии": _ABILITIES + "archer/valkyrie_dance_ability.gd",
	"Кровавое Перо": _ABILITIES + "archer/bloody_feather_ability.gd",
	"Последний взор": _ABILITIES + "archer/last_look_ability.gd",
	"Путь охотницы": _ABILITIES + "archer/huntress_path_ability.gd",
	"Перо Хугина": _ABILITIES + "archer/huginn_feather_ability.gd",
	"Игла Норн": _ABILITIES + "archer/norn_needle_ability.gd",
	# Маг — талисманы (эффекты в Player_scene/mage.gd)
	"Глаз Мимира": _ABILITIES + "mage/mimir_eye_talisman.gd",
	"Кольцо Драупнир": _ABILITIES + "mage/draupnir_ring_talisman.gd",
	"Гандр вёльвы": _ABILITIES + "mage/volva_staff_talisman.gd",
}

## Прежние зелья — их тоже можно пить прямо из сумки
const POTIONS := ["Мёд Поэзии", "Песнь Валькирии", "Эликсир Вальгаллы"]

const ICON_DIR := "res://UI/icons_loot/"

static var _icons := {}


# ─────────────────────────── создание ───────────────────────────

## Предмет по ключу сейва: id расходника или название прежнего предмета.
## null — такого нет
static func make(key: String) -> Ability:
	if DATA.has(key):
		var c: Ability = Consumable.new()
		c.setup(key, DATA[key], icon(key))
		return c
	var id := id_of_name(key)
	if id != "":
		return make(id)
	if CLASSES.has(key):
		return (load(CLASSES[key]) as GDScript).new()
	return null


## Знает ли эта версия игры такой ключ
static func knows(key: String) -> bool:
	return DATA.has(key) or CLASSES.has(key) or id_of_name(key) != ""


## Ключ предмета в сейве
static func key_of(ab: Ability) -> String:
	return ab.item_id if ab.item_id != "" else ab.ability_name


static func name_of(key: String) -> String:
	return String(DATA[key]["name"]) if DATA.has(key) else key


static func id_of_name(item_name: String) -> String:
	for id in DATA:
		if DATA[id]["name"] == item_name:
			return id
	return ""


static func hero_id(hero: Node) -> String:
	var c = hero.get("character_id") if hero else null
	return String(c) if c != null and String(c) != "" else "knight"


static func allowed(id: String, hero: String) -> bool:
	var h: Array = DATA[id]["heroes"]
	return h.is_empty() or hero in h


## Что достанется этому герою вместо предмета, который ему не годится
static func for_hero(id: String, hero: String) -> String:
	for i in 4:
		if allowed(id, hero):
			return id
		id = DATA[id].get("alt", "black_bread")
	return "black_bread"


static func describe(id: String, hero: String) -> String:
	var d: Dictionary = DATA[id]
	return d.get("desc_hero", {}).get(hero, d["desc"])


static func is_rare(id: String) -> bool:
	return DATA.has(id) and DATA[id]["rarity"] == "rare"


## Подпись под названием: «Еда  •  обычное»
static func subtitle(id: String) -> String:
	var d: Dictionary = DATA[id]
	return "%s  •  %s" % [_tr(KINDS[d["kind"]]), _tr(RARITIES[d["rarity"]])]


static func _tr(s: String) -> String:
	return String(TranslationServer.translate(s))


## Можно ли применить прямо из сумки (метательное — только из быстрого слота)
static func usable_from_bag(ab: Ability) -> bool:
	if ab == null or ab.is_passive:
		return false
	if ab.item_id != "":
		return not DATA[ab.item_id].has("throw")
	return ab.ability_name in POTIONS


## Товары лавки для героя — в том же виде, что у прежних товаров
static func shop_items(hero: String, souls: bool) -> Array:
	var out := []
	for id in ORDER:
		var price: int = DATA[id]["souls"] if souls else DATA[id]["gold"]
		if price > 0 and allowed(id, hero):
			out.append(shop_entry(id, hero, price))
	return out


static func shop_entry(id: String, hero: String, price: int) -> Dictionary:
	var d: Dictionary = DATA[id]
	return {"name": d["name"], "item_id": id, "subtitle": subtitle(id), "price": price, "max": d["max"],
		"icon": ICON_DIR + id + ".png", "description": describe(id, hero), "lore": d["lore"],
		"col": tint(id), "texture": icon(id)}


# ─────────────────────────── иконки ───────────────────────────

## Готовая картинка UI/icons_loot/<id>.png, а пока её нет — заглушка
static func icon(id: String) -> Texture2D:
	var path := ICON_DIR + id + ".png"
	if ResourceLoader.exists(path):
		return Ability.load_icon(path)
	if not _icons.has(id):
		_icons[id] = _placeholder(id)
	return _icons[id]


static func tint(id: String) -> Color:
	return (PLACEHOLDERS[id][0] as Array)[0]


## Заглушки: простые силуэты из овалов [цвет, центр x, y, полуоси x, y,
## поворот°] в долях клетки. Не финальная графика — только чтобы предметы
## различались, пока не нарисованы настоящие иконки
const PLACEHOLDERS := {
	"black_bread": [[Color(0.36, 0.24, 0.15), 0.5, 0.54, 0.33, 0.2, -8.0], [Color(0.5, 0.36, 0.23), 0.48, 0.49, 0.26, 0.11, -8.0]],
	"dried_cod": [[Color(0.56, 0.52, 0.44), 0.48, 0.42, 0.34, 0.09, -20.0], [Color(0.44, 0.4, 0.34), 0.52, 0.6, 0.34, 0.09, -20.0], [Color(0.72, 0.64, 0.46), 0.5, 0.51, 0.03, 0.17, 10.0]],
	"pine_brew": [[Color(0.32, 0.42, 0.29), 0.5, 0.62, 0.22, 0.22, 0.0], [Color(0.38, 0.48, 0.35), 0.5, 0.36, 0.08, 0.14, 0.0], [Color(0.5, 0.38, 0.24), 0.5, 0.21, 0.07, 0.06, 0.0], [Color(0.2, 0.33, 0.18), 0.66, 0.4, 0.15, 0.03, 35.0]],
	"angelica_root": [[Color(0.66, 0.54, 0.36), 0.5, 0.56, 0.11, 0.3, 18.0], [Color(0.6, 0.48, 0.32), 0.36, 0.68, 0.05, 0.2, 48.0], [Color(0.36, 0.44, 0.24), 0.62, 0.22, 0.14, 0.06, -35.0]],
	"boar_fat": [[Color(0.36, 0.25, 0.16), 0.5, 0.6, 0.35, 0.2, 0.0], [Color(0.86, 0.8, 0.62), 0.5, 0.52, 0.28, 0.12, 0.0]],
	"pine_resin": [[Color(0.27, 0.19, 0.13), 0.5, 0.52, 0.25, 0.33, 14.0], [Color(0.72, 0.4, 0.12), 0.5, 0.52, 0.12, 0.2, 14.0], [Color(0.9, 0.62, 0.25), 0.47, 0.44, 0.04, 0.07, 14.0]],
	"bone_grit": [[Color(0.42, 0.35, 0.26), 0.5, 0.6, 0.29, 0.25, 0.0], [Color(0.8, 0.77, 0.69), 0.5, 0.43, 0.2, 0.09, 0.0], [Color(0.9, 0.88, 0.8), 0.43, 0.39, 0.04, 0.05, 25.0]],
	"fishing_sinker": [[Color(0.34, 0.35, 0.37), 0.5, 0.6, 0.18, 0.24, 0.0], [Color(0.4, 0.41, 0.43), 0.5, 0.36, 0.09, 0.13, 0.0], [Color(0.1, 0.1, 0.1), 0.5, 0.33, 0.03, 0.035, 0.0], [Color(0.6, 0.52, 0.38), 0.6, 0.2, 0.03, 0.14, 35.0]],
	"memorial_bread": [[Color(0.62, 0.46, 0.28), 0.5, 0.52, 0.31, 0.29, 0.0], [Color(0.76, 0.6, 0.38), 0.5, 0.5, 0.22, 0.2, 0.0], [Color(0.5, 0.35, 0.2), 0.5, 0.5, 0.08, 0.075, 0.0], [Color(0.82, 0.79, 0.7), 0.5, 0.52, 0.02, 0.29, 50.0]],
	"bear_bile": [[Color(0.2, 0.17, 0.14), 0.46, 0.6, 0.2, 0.25, 30.0], [Color(0.28, 0.23, 0.18), 0.6, 0.36, 0.1, 0.18, 25.0], [Color(0.5, 0.38, 0.24), 0.68, 0.22, 0.08, 0.06, 25.0]],
	"oath_wax": [[Color(0.85, 0.75, 0.52), 0.5, 0.53, 0.3, 0.24, -10.0], [Color(0.7, 0.57, 0.34), 0.5, 0.52, 0.12, 0.1, -10.0], [Color(0.24, 0.2, 0.17), 0.7, 0.4, 0.05, 0.04, 0.0]],
	"black_communion": [[Color(0.15, 0.14, 0.15), 0.5, 0.6, 0.23, 0.25, 0.0], [Color(0.55, 0.32, 0.2), 0.5, 0.28, 0.13, 0.07, 0.0], [Color(0.42, 0.08, 0.07), 0.5, 0.6, 0.1, 0.1, 0.0], [Color(0.04, 0.03, 0.04), 0.5, 0.6, 0.07, 0.07, 0.0]],
}
const PLACEHOLDER_PX := 96


static func _placeholder(id: String) -> Texture2D:
	var n := PLACEHOLDER_PX
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for s: Array in PLACEHOLDERS[id]:
		var col: Color = s[0]
		var c := Vector2(s[1], s[2]) * n
		var r := Vector2(s[3], s[4]) * n
		var xf := Transform2D(deg_to_rad(s[5]), Vector2.ZERO).affine_inverse()
		var reach := maxf(r.x, r.y) + 2.0
		for y in range(maxi(0, int(c.y - reach)), mini(n, int(c.y + reach) + 1)):
			for x in range(maxi(0, int(c.x - reach)), mini(n, int(c.x + reach) + 1)):
				var p := xf * (Vector2(x + 0.5, y + 0.5) - c) / r
				var d := p.length()
				var a := clampf((1.0 - d) * minf(r.x, r.y), 0.0, 1.0)
				if a <= 0.0:
					continue
				# Свет сверху слева, тёмный край — как у остальных иконок
				var k := clampf(1.05 - 0.28 * (p.x + p.y) - 0.45 * smoothstep(0.7, 1.0, d), 0.3, 1.35)
				var under := img.get_pixel(x, y)
				var lit := Color(col.r * k, col.g * k, col.b * k, 1.0)
				var mixed := lit if under.a <= 0.0 else under.lerp(lit, a)
				mixed.a = maxf(under.a, a)
				img.set_pixel(x, y, mixed)
	return ImageTexture.create_from_image(img)
