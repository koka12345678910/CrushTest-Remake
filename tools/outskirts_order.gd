extends SceneTree
## outskirts_order.gd — отряды Ордена Тёмного Солнца в пригороде Хольмвика
## (res://outskirts_level/outskirts.tscn). Копия tools/place_order.gd с
## отрядами пригорода; поведение и проверки те же.
##
##   godot --headless --path . -s res://tools/outskirts_order.gd           — проверить и записать
##   godot --headless --path . -s res://tools/outskirts_order.gd -- dry    — только проверить
##
## Запускать после tools/outskirts_blockout.gd apply и bake_navmesh.gd: apply
## собирает сцену заново и врагов в ней не оставляет.
##
## Враги стоят отрядами (поведение — enemy/enemy_squads.gd, узел OrderSquads
## у корня карты): стражи (hold) держат проход лицом к герою, часовые-стрелки
## (sentry) стоят на посту и видят дальше, патрули (patrol) ходят строем по
## маршруту. Заметил один — поднимается весь отряд.
##
## Проверка каждой точки на загруженной карте: стоит на навмеше, круг 14 px
## свободен от коллизии мира, есть путь от спавна, не ближе 450 px к камню
## клятвы (иначе у камня нельзя отдохнуть). Точку, которая чуть задевает
## стену, инструмент сдвигает к ближайшему свободному месту (до 96 px) и пишет
## об этом; близко к камню — ошибка, ничего не записывается.
##
## Правит .tscn как текст: ссылки на сцены (ext_resource "order_*"), узлы
## Objects/Order_* и узел OrderSquads. Сохранение через PackedScene.pack()
## здесь не годится — оно переписывает инстансы чужих сцен целиком.
## Только Орден: без кулачных, рядовых крестоносцев и молотобойцев, без скелетов.

const SCENE := "res://outskirts_level/outskirts.tscn"
const SQUAD_SCRIPT := "res://enemy/enemy_squads.gd"
const SPAWN := Vector2(6950, 2480)
const BONFIRE_KEEP := 450.0
const BODY_RADIUS := 14.0
const NUDGE_MAX := 96.0
## Часовые видят дальше обычного стрелка своего вида
const SENTRY_VISION_BONUS := 60.0

## Отряды стоят на входах на поляны и у кромки леса (засада), псы — на
## открытом, стрелки — на возвышениях. Маршрут: опушка у фермы → поля и хутор
## → брод → развилка (каменоломня) → равнина с виселицей (петля через болото)
## → опушка у кузни → хутор с кузней → ущелье → подъём → лагерь на перевале.
## Член отряда: [вид, точка, роль, куда смотрит, место в строю (патруль)]
const SQUADS := [
	{"id": "RefugeeRoad", "name": "Дорога беженцев — копейщик с псами гонит отставших",
		"route": [Vector2(6560, 2410), Vector2(6190, 2510)],
		"members": [
			["spearman", Vector2(6380, 2470), "patrol", Vector2(1, 0), Vector2(0, 0)],
			["dog", Vector2(6410, 2444), "patrol", Vector2(1, 0), Vector2(30, -26)],
			["dog", Vector2(6410, 2496), "patrol", Vector2(1, 0), Vector2(30, 26)],
		]},
	{"id": "FarmYard", "name": "Двор хутора — грабят дом у тракта",
		"members": [
			["footsoldier", Vector2(5880, 2440), "hold", Vector2(1, 0)],
			["shooter", Vector2(5700, 2400), "sentry", Vector2(1, 0.1)],
		]},
	{"id": "FordPost", "name": "Пост у брода — держат мост с западного берега",
		"members": [
			["footsoldier", Vector2(4780, 2470), "hold", Vector2(1, 0)],
			["shooter", Vector2(4760, 2390), "sentry", Vector2(1, 0.1)],
		]},
	{"id": "Gallows", "name": "Виселица — палачи Ордена на равнине",
		"members": [
			["caster", Vector2(3640, 2240), "sentry", Vector2(1, 0.3)],
			["footsoldier", Vector2(3760, 2390), "hold", Vector2(1, 0)],
			["footsoldier", Vector2(3730, 2450), "hold", Vector2(1, 0)],
		]},
	{"id": "Plains", "name": "Равнина — патруль на западном краю",
		"route": [Vector2(3250, 2380), Vector2(2900, 2490)],
		"members": [
			["footsoldier", Vector2(3100, 2420), "patrol", Vector2(-1, 0), Vector2(0, 0)],
			["assassin", Vector2(3136, 2442), "patrol", Vector2(-1, 0), Vector2(36, 22)],
		]},
	{"id": "Forge", "name": "Кузня — маг у горна, двое на входе",
		"members": [
			["caster", Vector2(1640, 2720), "sentry", Vector2(1, -0.2)],
			["footsoldier", Vector2(1920, 2560), "hold", Vector2(1, 0)],
			["spearman", Vector2(1760, 2440), "hold", Vector2(1, 0.3)],
		]},
	{"id": "Hamlet", "name": "Сожжённая деревня — мародёры на улочке, маг у алтаря Ордена",
		"members": [
			["footsoldier", Vector2(5600, 3460), "hold", Vector2(-1, -0.3)],
			["spearman", Vector2(5880, 3500), "hold", Vector2(-1, 0)],
			["caster", Vector2(6250, 3540), "sentry", Vector2(-1, 0)],
			["shooter", Vector2(6360, 3430), "sentry", Vector2(-1, 0.1)],
		]},
	{"id": "SiegeTrain", "name": "Осадный обоз — часовые у тарана и баллисты",
		"members": [
			["footsoldier", Vector2(3330, 2030), "hold", Vector2(0, 1)],
			["shooter", Vector2(3700, 2010), "sentry", Vector2(0, 1)],
		]},
	{"id": "Ravine", "name": "Ущелье — заслон у подножия, снайпер в проёме",
		"members": [
			["spearman", Vector2(1470, 2040), "hold", Vector2(0, 1)],
			["footsoldier", Vector2(1560, 2000), "hold", Vector2(0, 1)],
			["sniper", Vector2(1530, 1800), "sentry", Vector2(0, 1)],
		]},
	{"id": "Quarry", "name": "Каменоломня — стрелки у дальней стены, пехотинец на входе",
		"members": [
			["sniper", Vector2(3980, 1060), "sentry", Vector2(0.3, 1)],
			["shooter", Vector2(4330, 1080), "sentry", Vector2(-0.3, 1)],
			["footsoldier", Vector2(4150, 1330), "hold", Vector2(0, 1)],
		]},
	{"id": "SwampGati", "name": "Гать — убийца с псами",
		"route": [Vector2(2980, 3950), Vector2(2470, 3930)],
		"members": [
			["assassin", Vector2(2720, 3890), "patrol", Vector2(-1, 0), Vector2(0, 0)],
			["dog", Vector2(2750, 3866), "patrol", Vector2(-1, 0), Vector2(-30, -26)],
			["dog", Vector2(2750, 3914), "patrol", Vector2(-1, 0), Vector2(-30, 26)],
		]},
	{"id": "SwampIsland", "name": "Остров дозора — осквернители у святилища Бальдра",
		"members": [
			["arcane", Vector2(3180, 3930), "sentry", Vector2(0, -1)],
			["footsoldier", Vector2(3330, 3720), "hold", Vector2(0, -1)],
		]},
	# Открытая топь: у каждого места свой противник
	{"id": "MireHounds", "name": "Гнилая топь — стая псов рыщет вокруг утонувшего обоза",
		"route": [Vector2(2490, 3660), Vector2(2650, 3630)],
		"members": [
			["dog", Vector2(2580, 3640), "patrol", Vector2(1, 0), Vector2(0, 0)],
			["dog", Vector2(2550, 3615), "patrol", Vector2(1, 0), Vector2(-32, -24)],
			["dog", Vector2(2550, 3665), "patrol", Vector2(1, 0), Vector2(-32, 24)],
		]},
	{"id": "Fishers", "name": "Рыбацкая заводь — стрелок у амбара на сваях, пехотинец на тропе",
		"members": [
			["shooter", Vector2(4150, 3755), "sentry", Vector2(-1, 0.2)],
			["footsoldier", Vector2(3960, 3830), "hold", Vector2(-1, 0)],
		]},
	{"id": "Deadwood", "name": "Сухостой — убийца у последнего рубежа стражи, маг поодаль",
		"members": [
			["assassin", Vector2(1510, 3960), "hold", Vector2(1, -0.5)],
			["caster", Vector2(1330, 4010), "sentry", Vector2(1, -0.3)],
		]},
	{"id": "Camp", "name": "Лагерь на перевале — командир у костра",
		"members": [
			["commander", Vector2(2450, 780), "sentry", Vector2(0, 1)],
			["spearman", Vector2(2400, 1060), "hold", Vector2(0, 1)],
			["footsoldier", Vector2(2500, 1060), "hold", Vector2(0, 1)],
			["caster", Vector2(2250, 900), "sentry", Vector2(0.5, 1)],
			["sniper", Vector2(2850, 700), "sentry", Vector2(-0.6, 1)],
			["shooter", Vector2(2700, 900), "sentry", Vector2(-0.4, 1)],
		]},
	# Ущелье-лабиринт за северными воротами лагеря: по одному-двум на
	# поворотах — узкие коридоры, засады из-за угла
	{"id": "GorgeEntry", "name": "Ущелье — страж у входа в лабиринт",
		"members": [
			["footsoldier", Vector2(2950, 205), "hold", Vector2(-1, 0)],
		]},
	{"id": "GorgeTurn", "name": "Ущелье — стрелок простреливает коридор на север",
		"members": [
			["shooter", Vector2(3185, 720), "sentry", Vector2(0, -1)],
		]},
	{"id": "GorgeAmbush", "name": "Ущелье — убийца за поворотом",
		"members": [
			["assassin", Vector2(3480, 770), "hold", Vector2(-1, 0)],
		]},
	{"id": "GorgeKennel", "name": "Ущелье — псы в тупике",
		"members": [
			["dog", Vector2(3550, 1100), "hold", Vector2(-1, -0.5)],
			["dog", Vector2(3520, 1240), "hold", Vector2(0, -1)],
		]},
	{"id": "GorgeLoop", "name": "Ущелье — маг у склада в тупике",
		"members": [
			["caster", Vector2(3420, 232), "sentry", Vector2(-1, 0)],
		]},
	{"id": "GorgeExit", "name": "Ущелье — заслон у выхода на нагорье",
		"members": [
			["spearman", Vector2(3565, 460), "hold", Vector2(0, 1)],
			["footsoldier", Vector2(3695, 200), "hold", Vector2(0, 1)],
		]},
	# Нагорье (заглушка блокаута): нижний ярус — озеро и болото, средний —
	# перекрёсток, круг камней, мёртвое дерево; наверху — крепость Ордена
	{"id": "HighlandGate", "name": "Нагорье — дозор на тропе от ущелья",
		"members": [
			["footsoldier", Vector2(3420, -700), "hold", Vector2(0, 1)],
			["spearman", Vector2(3300, -880), "sentry", Vector2(0, 1)],
		]},
	{"id": "LakeRoad", "name": "Нагорье — заслон на берегу озера",
		"members": [
			["shooter", Vector2(2300, -480), "sentry", Vector2(1, 0)],
			["footsoldier", Vector2(2000, -440), "hold", Vector2(1, 0)],
		]},
	{"id": "Island", "name": "Нагорье — маг в хижине на островке",
		"members": [
			["caster", Vector2(230, -620), "sentry", Vector2(1, 0)],
		]},
	{"id": "LakeNorth", "name": "Нагорье — убийца с псами по северной тропе",
		"route": [Vector2(-200, -1110), Vector2(-800, -1040)],
		"members": [
			["assassin", Vector2(-500, -1080), "patrol", Vector2(-1, 0), Vector2(0, 0)],
			["dog", Vector2(-470, -1104), "patrol", Vector2(-1, 0), Vector2(30, -24)],
			["dog", Vector2(-470, -1056), "patrol", Vector2(-1, 0), Vector2(30, 24)],
		]},
	{"id": "Watchtower", "name": "Нагорье — сторожевая вышка над болотом",
		"members": [
			["shooter", Vector2(-1500, -900), "sentry", Vector2(1, 0.3)],
			["sniper", Vector2(-1650, -840), "sentry", Vector2(1, 0.2)],
			["footsoldier", Vector2(-1350, -880), "hold", Vector2(1, 0)],
		]},
	{"id": "Crossroads", "name": "Нагорье — пост на перекрёстке троп",
		"members": [
			["spearman", Vector2(2950, -1420), "hold", Vector2(0, 1)],
			["footsoldier", Vector2(3050, -1380), "hold", Vector2(0, 1)],
		]},
	{"id": "DeadTree", "name": "Нагорье — колдун у мёртвого дерева",
		"members": [
			["arcane", Vector2(2150, -2330), "sentry", Vector2(0, 1)],
			["dog", Vector2(2250, -2250), "hold", Vector2(0, 1)],
			["dog", Vector2(2050, -2250), "hold", Vector2(0, 1)],
		]},
	{"id": "Overlook", "name": "Нагорье — стрелок над водопадом",
		"members": [
			["sniper", Vector2(4900, -1250), "sentry", Vector2(-1, 0.3)],
		]},
	{"id": "FortApproach", "name": "Крепость — заслон на подступе",
		"members": [
			["spearman", Vector2(3850, -2500), "hold", Vector2(-1, 0.3)],
			["spearman", Vector2(3980, -2560), "hold", Vector2(-1, 0.3)],
			["shooter", Vector2(3900, -2650), "sentry", Vector2(-1, 0.5)],
		]},
	{"id": "FortGate", "name": "Крепость — стража ворот",
		"members": [
			["footsoldier", Vector2(4040, -3130), "hold", Vector2(0, 1)],
			["footsoldier", Vector2(4160, -3130), "hold", Vector2(0, 1)],
		]},
	{"id": "FortYard", "name": "Крепость — командир во дворе (заглушка босса)",
		"members": [
			["commander", Vector2(4100, -3350), "sentry", Vector2(0, 1)],
			["caster", Vector2(3880, -3320), "sentry", Vector2(0, 1)],
			["caster", Vector2(4320, -3320), "sentry", Vector2(0, 1)],
			["shooter", Vector2(3780, -3560), "sentry", Vector2(0.3, 1)],
			["sniper", Vector2(4420, -3560), "sentry", Vector2(-0.3, 1)],
		]},
	# верховья ручья (северо-восток нагорья)
	{"id": "UplandBridge", "name": "Верховья — заслон за мостом",
		"members": [
			["footsoldier", Vector2(5470, -1365), "hold", Vector2(-1, 0.2)],
			["spearman", Vector2(5530, -1410), "hold", Vector2(-1, 0.3)],
		]},
	{"id": "UplandSeter", "name": "Верховья — мародёры на разорённом сетере",
		"members": [
			["footsoldier", Vector2(5900, -1560), "hold", Vector2(-1, 0.3)],
			["footsoldier", Vector2(6080, -1590), "hold", Vector2(-1, 0.2)],
			["shooter", Vector2(6160, -1500), "sentry", Vector2(-1, 0)],
			["dog", Vector2(5960, -1480), "hold", Vector2(-1, 0)],
		]},
	{"id": "UplandRavine", "name": "Верховья — убийца в распадке",
		"members": [
			["assassin", Vector2(6235, -2380), "sentry", Vector2(0, 1)],
			["footsoldier", Vector2(6190, -2300), "hold", Vector2(0, 1)],
		]},
	{"id": "UplandTarn", "name": "Верховья — маг у горного озерца",
		"members": [
			["caster", Vector2(6330, -3055), "sentry", Vector2(-1, 0.3)],
			["footsoldier", Vector2(6250, -3000), "hold", Vector2(-1, 0.3)],
			["shooter", Vector2(6390, -2990), "sentry", Vector2(-1, 0.2)],
		]},
	# северо-запад: осквернители на поле каменных кораблей и в их стане;
	# у рубежа стражи Бальдра — отряд, проломивший баррикаду; в горном
	# укрытии — убийца с псами; на спуске к вышке — заслон
	{"id": "ShipsField", "name": "Каменные корабли — осквернители могил",
		"members": [
			["caster", Vector2(1600, -3720), "sentry", Vector2(1, 0.3)],
			["footsoldier", Vector2(1300, -3800), "hold", Vector2(1, 0.2)],
			["footsoldier", Vector2(1850, -3850), "hold", Vector2(1, 0.3)],
			["shooter", Vector2(1700, -4080), "sentry", Vector2(1, 0.4)],
			["dog", Vector2(1400, -3830), "hold", Vector2(1, 0)],
		]},
	{"id": "ShipsCamp", "name": "Каменные корабли — стан осквернителей",
		"members": [
			["arcane", Vector2(2800, -3820), "sentry", Vector2(-1, 0.3)],
			["spearman", Vector2(2690, -3800), "hold", Vector2(-1, 0.2)],
			["footsoldier", Vector2(2900, -3770), "hold", Vector2(-1, 0.3)],
		]},
	{"id": "PassLine", "name": "Рубеж стражи Бальдра — пролом в баррикаде",
		"members": [
			["spearman", Vector2(-1100, -3270), "hold", Vector2(1, -0.4)],
			["footsoldier", Vector2(-950, -3250), "hold", Vector2(1, -0.4)],
			["footsoldier", Vector2(-1250, -3240), "hold", Vector2(1, -0.3)],
			["shooter", Vector2(-1000, -3020), "sentry", Vector2(1, -0.5)],
			["sniper", Vector2(-1350, -3020), "sentry", Vector2(1, -0.5)],
		]},
	{"id": "Refuge", "name": "Горное укрытие — убийца с псами",
		"members": [
			["assassin", Vector2(-2560, -3060), "sentry", Vector2(1, 0)],
			["dog", Vector2(-2450, -3080), "hold", Vector2(1, 0)],
			["dog", Vector2(-2700, -3050), "hold", Vector2(1, 0.2)],
			["dog", Vector2(-2380, -3170), "hold", Vector2(1, 0)],
		]},
	{"id": "Descent", "name": "Спуск к вышке — заслон",
		"members": [
			["footsoldier", Vector2(-2600, -2150), "hold", Vector2(0, -1)],
			["spearman", Vector2(-2420, -1880), "hold", Vector2(-0.3, -1)],
		]},
	# ── юго-запад: западный тракт и лесная петля
	{"id": "WestCheckpoint", "name": "Засека на западном тракте — часовые у вышки",
		"members": [
			["spearman", Vector2(760, 2400), "hold", Vector2(1, 0)],
			["footsoldier", Vector2(900, 2330), "sentry", Vector2(1, 0)],
			["footsoldier", Vector2(820, 2470), "sentry", Vector2(1, 0.2)],
			["shooter", Vector2(700, 2280), "sentry", Vector2(1, 0.3)],
		]},
	{"id": "WestOutpost", "name": "Застава Ордена — гарнизон с заклинателем",
		"members": [
			["caster", Vector2(-1080, 2400), "sentry", Vector2(1, 0)],
			["footsoldier", Vector2(-850, 2450), "hold", Vector2(1, 0)],
			["footsoldier", Vector2(-880, 2570), "hold", Vector2(1, 0)],
			["spearman", Vector2(-1000, 2640), "hold", Vector2(0, 1)],
			["shooter", Vector2(-1260, 2380), "sentry", Vector2(1, 0.2)],
			["shooter", Vector2(-1250, 2620), "sentry", Vector2(1, -0.2)],
			["dog", Vector2(-760, 2510), "hold", Vector2(1, 0)],
		]},
	{"id": "WestTrail", "name": "Тропа к заимке — псы Ордена идут по следу беженцев",
		"members": [
			["dog", Vector2(-1150, 2900), "hold", Vector2(0, 1)],
			["dog", Vector2(-1060, 2840), "hold", Vector2(0, 1)],
			["dog", Vector2(-1190, 2820), "hold", Vector2(0.3, 1)],
			["footsoldier", Vector2(-1100, 2750), "sentry", Vector2(0, 1)],
		]},
	{"id": "WestTar", "name": "Смолокурня — надсмотрщики Ордена",
		"members": [
			["footsoldier", Vector2(-760, 3620), "hold", Vector2(-1, 0)],
			["footsoldier", Vector2(-560, 3700), "hold", Vector2(-1, 0)],
			["assassin", Vector2(-420, 3580), "sentry", Vector2(-1, 0)],
			["shooter", Vector2(-700, 3790), "sentry", Vector2(-1, -0.3)],
		]},
	{"id": "WestBlockade", "name": "Завал на тракте — засада у последней повозки",
		"members": [
			["sniper", Vector2(-2300, 2420), "sentry", Vector2(1, 0)],
			["shooter", Vector2(-2200, 2600), "sentry", Vector2(1, -0.2)],
			["footsoldier", Vector2(-2120, 2470), "hold", Vector2(1, 0)],
			["footsoldier", Vector2(-2150, 2560), "hold", Vector2(1, 0)],
		]},
	# ── река из Чёрного озера и лесное озеро нагорья
	{"id": "RiverSource", "name": "Исток — Орден перекрыл тропу вниз по реке",
		"members": [
			["spearman", Vector2(-150, -200), "hold", Vector2(0, 1)],
			["footsoldier", Vector2(-300, -180), "hold", Vector2(-0.3, 1)],
			["footsoldier", Vector2(-100, -300), "sentry", Vector2(1, 0.2)],
			["shooter", Vector2(-60, -150), "sentry", Vector2(-0.2, 1)],
		]},
	{"id": "RiverRavine", "name": "Нижняя теснина — псы идут по следу",
		"members": [
			["dog", Vector2(-1230, 1980), "hold", Vector2(-0.6, 1)],
			["dog", Vector2(-1300, 2050), "hold", Vector2(-0.6, 1)],
			["footsoldier", Vector2(-1180, 1900), "sentry", Vector2(-0.6, 1)],
		]},
	{"id": "LakeLanding", "name": "Пристань беглецов — Орден жжёт лодки",
		"members": [
			["spearman", Vector2(980, -1950), "hold", Vector2(1, 0.3)],
			["footsoldier", Vector2(780, -1990), "hold", Vector2(1, 0)],
			["footsoldier", Vector2(1080, -2080), "sentry", Vector2(-0.5, 1)],
			["shooter", Vector2(1150, -1900), "sentry", Vector2(1, 0.2)],
		]},
	{"id": "LakeTrail", "name": "Западный берег — псы у тропы к топи",
		"members": [
			["dog", Vector2(-1450, -1980), "hold", Vector2(1, 0)],
			["dog", Vector2(-1550, -1930), "hold", Vector2(1, 0)],
			["footsoldier", Vector2(-1500, -2050), "sentry", Vector2(1, 0.1)],
		]},
]



func _path(id: String) -> String:
	if id == "dog":
		return "res://enemy/beasts/dog/dog.tscn"
	return "res://enemy/humans/%s/%s.tscn" % [id, id]


func _initialize() -> void:
	_run.call_deferred()


func _wait(n: int) -> void:
	for i in n:
		await physics_frame


func _fail(msg: String) -> void:
	push_error("outskirts_order: " + msg)
	quit(1)


func _run() -> void:
	var dry := OS.get_cmdline_user_args().has("dry")
	# 1. Загрузить карту без прежних врагов Ордена и проверить точки
	var packed := load(SCENE) as PackedScene
	var map := packed.instantiate()
	var objects := map.get_node("Objects")
	for c in objects.get_children():
		if String(c.name).begins_with("Order_"):
			objects.remove_child(c)
			c.free()
	root.add_child(map)
	await _wait(30)
	var level := map as Node2D
	var nav: RID = level.get_world_2d().navigation_map
	var space := level.get_world_2d().direct_space_state
	var bonfires: Array[Vector2] = []
	for b in map.find_children("Bonfire*", "Node2D", true, false):
		bonfires.append((b as Node2D).global_position)
	var errors := 0
	var placed := []   # [squad, member, final point]
	for sq in SQUADS:
		for m in sq["members"]:
			var p: Vector2 = m[1]
			var q := _fit(p, nav, space)
			if not q.is_finite():
				print("  ОШИБКА %s %s %s: нет свободного места рядом" % [sq["id"], m[0], p])
				errors += 1
				continue
			if q.distance_to(p) > 0.5:
				print("  сдвиг %s %s: %s -> %s (%.0f px)" % [sq["id"], m[0], p, q.round(), q.distance_to(p)])
			for b in bonfires:
				if q.distance_to(b) < BONFIRE_KEEP:
					print("  ОШИБКА %s %s %s: %.0f px до камня %s" % [sq["id"], m[0], q.round(), q.distance_to(b), b])
					errors += 1
			var path := NavigationServer2D.map_get_path(nav, SPAWN, q, true)
			if path.is_empty() or path[path.size() - 1].distance_to(q) > 8.0:
				print("  ОШИБКА %s %s %s: нет пути от спавна" % [sq["id"], m[0], q.round()])
				errors += 1
			placed.append([sq, m, q.round()])
		for p in sq.get("route", []):
			var rq := NavigationServer2D.map_get_closest_point(nav, p)
			if rq.distance_to(p) > 6.0:
				print("  ОШИБКА %s: точка маршрута %s вне навмеша" % [sq["id"], p])
				errors += 1
			for b in bonfires:
				if (p as Vector2).distance_to(b) < BONFIRE_KEEP:
					print("  ОШИБКА %s: точка маршрута %s в %.0f px от камня" % [sq["id"], p, (p as Vector2).distance_to(b)])
					errors += 1
	map.queue_free()
	await _wait(2)
	print("outskirts_order: отрядов %d, врагов %d, ошибок %d" % [SQUADS.size(), placed.size(), errors])
	if errors > 0:
		_fail("есть ошибки — сцена не тронута")
		return
	if dry:
		quit(0)
		return
	_write(placed)


## Ближайшая к p точка на навмеше, где тело врага не задевает мир
func _fit(p: Vector2, nav: RID, space: PhysicsDirectSpaceState2D) -> Vector2:
	if _free(p, nav, space):
		return p
	var r := 8.0
	while r <= NUDGE_MAX:
		var best := Vector2.INF
		for i in 24:
			var c := p + Vector2.from_angle(TAU * i / 24.0) * r
			if _free(c, nav, space) and (not best.is_finite() or c.distance_to(p) < best.distance_to(p)):
				best = c
		if best.is_finite():
			return best
		r += 8.0
	return Vector2.INF


func _free(p: Vector2, nav: RID, space: PhysicsDirectSpaceState2D) -> bool:
	if NavigationServer2D.map_get_closest_point(nav, p).distance_to(p) > 4.0:
		return false
	var sh := CircleShape2D.new()
	sh.radius = BODY_RADIUS
	var q := PhysicsShapeQueryParameters2D.new()
	q.shape = sh
	q.transform = Transform2D(0.0, p)
	q.collision_mask = 1
	q.collide_with_areas = false
	return space.intersect_shape(q, 1).is_empty()


func _write(placed: Array) -> void:
	var f := FileAccess.open(SCENE, FileAccess.READ)
	if f == null:
		_fail("can't read scene")
		return
	var lines := f.get_as_text().split("\n")
	f.close()
	# Убрать прежнее: ext_resource order_*, узлы Objects/Order_* и OrderSquads
	var out: PackedStringArray = []
	var skip := false
	var removed := 0
	for l in lines:
		if l.begins_with("[ext_resource") and l.contains('id="order_'):
			continue
		if l.begins_with("["):
			skip = (l.begins_with('[node name="Order_') and l.contains('parent="Objects"')) \
				or (l.begins_with('[node name="OrderSquads"') and l.contains('parent="."'))
			if skip:
				removed += 1
		if not skip:
			out.append(l)
	# Ссылки на сцены и скрипт отрядов — после последнего ext_resource
	var kinds := {}
	for pm in placed:
		kinds[pm[1][0]] = true
	var ext: PackedStringArray = []
	for id in kinds:
		if not ResourceLoader.exists(_path(id)):
			_fail("no scene " + _path(id))
			return
		ext.append('[ext_resource type="PackedScene" path="%s" id="order_%s"]' % [_path(id), id])
	ext.append('[ext_resource type="Script" path="%s" id="order_squads_script"]' % SQUAD_SCRIPT)
	var last_ext := -1
	for i in out.size():
		if out[i].begins_with("[ext_resource"):
			last_ext = i
	if last_ext < 0:
		_fail("no ext_resource block")
		return
	var res: PackedStringArray = []
	res.append_array(out.slice(0, last_ext + 1))
	res.append_array(ext)
	res.append_array(out.slice(last_ext + 1))
	while res.size() > 0 and res[res.size() - 1].strip_edges() == "":
		res.remove_at(res.size() - 1)
	# Узлы врагов — в конец файла (родитель Objects описан раньше)
	var count := {}
	for pm in placed:
		var sq: Dictionary = pm[0]
		var m: Array = pm[1]
		var p: Vector2 = pm[2]
		var kind: String = m[0]
		var key: String = sq["id"] + kind
		count[key] = int(count.get(key, 0)) + 1
		var role: String = m[2]
		var facing: Vector2 = (m[3] as Vector2).normalized()
		res.append("")
		res.append('[node name="Order_%s_%s%d" parent="Objects" instance=ExtResource("order_%s")]' % [
			sq["id"], kind.capitalize(), count[key], kind])
		# Пиксельные персонажи — как герои (PlayerAnim: Nearest)
		res.append("texture_filter = 1")
		res.append("position = Vector2(%s, %s)" % [p.x, p.y])
		if role == "sentry":
			var base_vision := float((load(_path(kind)) as PackedScene).instantiate().get("vision_range"))
			res.append("vision_range = %s" % (base_vision + SENTRY_VISION_BONUS))
		res.append('metadata/order_enemy = "%s"' % kind)
		res.append('metadata/squad = "%s"' % sq["id"])
		res.append('metadata/squad_role = "%s"' % role)
		res.append("metadata/facing = Vector2(%s, %s)" % [snappedf(facing.x, 0.001), snappedf(facing.y, 0.001)])
		if m.size() > 4:
			res.append("metadata/formation = Vector2(%s, %s)" % [m[4].x, m[4].y])
	# Узел отрядов: маршруты патрулей
	res.append("")
	res.append('[node name="OrderSquads" type="Node" parent="."]')
	res.append('script = ExtResource("order_squads_script")')
	var routes: PackedStringArray = []
	for sq in SQUADS:
		if sq.has("route"):
			var nums: PackedStringArray = []
			for p in sq["route"]:
				nums.append("%s, %s" % [p.x, p.y])
			routes.append('"%s": PackedVector2Array(%s)' % [sq["id"], ", ".join(nums)])
	res.append("metadata/routes = {\n%s\n}" % ",\n".join(routes))
	res.append("")
	var w := FileAccess.open(ProjectSettings.globalize_path(SCENE), FileAccess.WRITE)
	if w == null:
		_fail("can't write scene (%s) — editor lock? rerun" % error_string(FileAccess.get_open_error()))
		return
	w.store_string("\n".join(res))
	w.close()
	print("outskirts_order: удалено узлов %d, записано врагов %d" % [removed, placed.size()])
	quit(0)
