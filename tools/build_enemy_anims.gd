extends SceneTree
## tools/build_enemy_anims.gd — собирает анимации новых врагов из листов enemys/.
##
## Для каждого врага из TYPES пишет в его папку (out):
##   <id>_frames.tres — SpriteFrames для AnimatedSprite2D
##   <id>_anims.tres  — AnimationLibrary для EnemyAnim
## Запуск (из корня проекта, редактор лучше закрыть):
##   Godot --headless --path . --script res://tools/build_enemy_anims.gd
## Только один враг:  ... --script res://tools/build_enemy_anims.gd -- footsoldier
## Без вшитых эффектов (шлейфы, магия) — копии листов в <out>/sheets_nofx/
## (подробно — у _nofx), потом --import, сборка и tools/enemy_feet.gd:
##   ... --script res://tools/build_enemy_anims.gd -- caster --nofx
##
## Листы: 15 кадров x 8 строк по 128 px. Строки — направления по кругу
## (Right, Down_Right, Down, Down_Left, Left, Up_Left, Up, Up_Right) —
## проверено по кадрам ходьбы Footsoldier. Имена клипов — те, что ждёт
## enemy.gd: <действие>_<направление>.
##
## Обрезанное оружие. Если в листе клинок упирается в край ячейки 128 px
## (рисунок обрезан ещё в исходнике), у врага ставится "feather": N. Тогда
## сначала запускается очистка:
##   Godot --headless --path . --script res://tools/build_enemy_anims.gd -- crusader --clean
## она пишет исправленные копии листов в <out>/sheets/: в кадрах, где что-то
## касается края, всё, что СОЕДИНЕНО с краем (клинок, след удара), плавно
## растворяется на последних N пикселях — вместо обрубка сужающийся кончик.
## Тело и плащ, которые края не касаются, не меняются. Исходники в enemys/
## не трогаются. Потом импорт (открыть редактор или --import) и обычная сборка —
## она берёт листы из <out>/sheets/, если они там есть.
##
## ВАЖНО (против "замёрзших" врагов): enemy.gd зовёт anim.play() напрямую для
## block / parry / pummel / stagger* / take_damage / die. Клипа нет — спрайт
## застывает на последнем кадре. Поэтому REQUIRED обязателен для каждого врага:
## инструмент не сохранит ресурсы, если чего-то не хватает.

const DIRS := ["right", "down_right", "down", "down_left", "left", "up_left", "up", "up_right"]
const CELL := 128

## Клипы, которые enemy.gd может запросить у любого врага
const REQUIRED := [
	"idle2", "walk", "run", "attack", "attack2", "attack3",
	"take_damage", "stagger", "stagger2", "stagger3",
	"block", "parry", "pummel", "die",
]

## [клип, лист, кадров/с, зациклен, кадры, сдвиг строки]
## кадры: [первый, последний] — диапазон; или явный список через "seq"
## (["seq", 13, 14, 13]). Лист — имя файла без "_Shadowless.png".
const TYPES := {
	# Пехотинец: меч и щит. Attack2 НЕ используется — у него клинок в 3 кадрах
	# выходит за ячейку 128 px и обрезан (видимый срез меча)
	"footsoldier": {
		"src": "res://enemys/3Footsoldier/",
		"out": "res://enemy/humans/footsoldier/",
		"nofx": {"white": "thick"},
		"clips": [
			["idle2", "Idle", 10.0, true, [0, 14], 0],
			["walk", "Walk", 15.0, true, [0, 14], 0],
			["run", "Run", 20.0, true, [0, 14], 0],
			["attack", "Attack1", 20.0, false, [0, 14], 0],      # выпад, удар ~43%
			["attack2", "Attack3", 20.0, false, [0, 14], 0],     # прыжок и рубящий, ~50%
			["attack3", "Attack4", 20.0, false, [0, 14], 0],     # щит, затем рубящий, ~62%
			["take_damage", "TakeDamage", 20.0, false, [0, 14], 0],
			["stagger", "TakeDamage", 18.0, false, [0, 14], 0],
			["stagger2", "TakeDamage", 15.0, false, [0, 14], 0],
			["stagger3", "TakeDamage", 16.0, false, [2, 14], 0],
			# Idle2 — подъём щита: к 12-14 кадру щит закрывает корпус.
			# Блок — удержание этой позы, парирование — быстрый подъём щита
			["block", "Idle2", 6.0, true, ["seq", 12, 13, 14, 13], 0],
			["parry", "Idle2", 24.0, false, [8, 14], 0],
			# Контратака после парирования — удар щитом (начало Attack4)
			["pummel", "Attack4", 20.0, false, [0, 8], 0],
			["die", "Die", 15.0, false, [0, 14], 0],
			["taunt", "Taunt", 12.0, false, [0, 14], 0],
		],
	},
	# Крестоносец: двуручник и плащ, медленный и тяжёлый. Длинный клинок в
	# Attack1/2/3/4 и Die местами срезан краем ячейки — отсюда feather.
	# Attack3 не используется (обрезан в 4 направлениях, а замен хватает)
	"crusader": {
		"src": "res://enemys/6Crusader/",
		"out": "res://enemy/humans/crusader/",
		"feather": 8,
		"clips": [
			["idle2", "Idle", 10.0, true, [0, 14], 0],
			["walk", "Walk", 13.0, true, [0, 14], 0],
			["run", "Run", 18.0, true, [0, 14], 0],
			["attack", "Attack2", 20.0, false, [0, 14], 0],      # горизонтальный размах, ~50%
			["attack2", "Attack1", 18.0, false, [0, 14], 0],     # удар сверху / выпад (по направлению), ~62% (кадр 9)
			["attack3", "Attack4", 20.0, false, [0, 14], 0],     # широкий замах из-за спины, ~63%
			["take_damage", "TakeDamage", 20.0, false, [0, 14], 0],
			["stagger", "TakeDamage", 18.0, false, [0, 14], 0],
			["stagger2", "TakeDamage", 15.0, false, [0, 14], 0],
			["stagger3", "TakeDamage", 16.0, false, [2, 14], 0],
			# Щита нет: блок — клинок поперёк корпуса (кадр 7 Idle2, где он
			# крутит меч), парирование — быстрый вынос клинка навстречу (4-7)
			["block", "Idle2", 4.0, true, ["seq", 7, 7], 0],
			["parry", "Idle2", 24.0, false, [4, 7], 0],
			# Контратака — короткий размах из середины Attack2
			["pummel", "Attack2", 22.0, false, [4, 10], 0],
			["die", "Die", 15.0, false, [0, 14], 0],
			["taunt", "Taunt", 12.0, false, [0, 14], 0],
		],
	},
	# Ассасин: одноручный клинок, плащ с капюшоном. Быстрый и хрупкий.
	# Касания края мелкие (1-3 px следа удара) — feather на всякий случай.
	# Attack4 (прыжок с вращением) не используется: след до 12 px упирается в край
	"assassin": {
		"src": "res://enemys/4Assassin/",
		"out": "res://enemy/humans/assassin/",
		"nofx": {"white": "any"},
		"feather": 8,
		"clips": [
			["idle2", "Idle", 10.0, true, [0, 14], 0],
			["walk", "Walk", 16.0, true, [0, 14], 0],
			["run", "Run", 22.0, true, [0, 14], 0],
			["attack", "Attack2", 22.0, false, [0, 14], 0],      # выпад, клинок вперёд — кадр 7
			["attack2", "Attack3", 22.0, false, [0, 14], 0],     # разворот, рубящий перед собой — кадр 6
			["attack3", "Attack1", 22.0, false, [0, 14], 0],     # связка, завершающий полосующий — кадр 10
			["take_damage", "TakeDamage", 20.0, false, [0, 14], 0],
			["stagger", "TakeDamage", 18.0, false, [0, 14], 0],
			["stagger2", "TakeDamage", 15.0, false, [0, 14], 0],
			["stagger3", "TakeDamage", 16.0, false, [2, 14], 0],
			# Idle2 — низкая стойка с клинком вперёд: это и есть его защита
			["block", "Idle2", 10.0, true, [0, 14], 0],
			# Парирование — клинок вскинут вверх (начало Attack3)
			["parry", "Attack3", 24.0, false, [2, 5], 0],
			# Контратака — короткий выпад из Attack2
			["pummel", "Attack2", 24.0, false, [5, 9], 0],
			["die", "Die", 15.0, false, [0, 14], 0],
			["taunt", "Taunt", 12.0, false, [0, 14], 0],
		],
	},
	# Копейщик: длинное копьё, держит дистанцию. Атаки почти чистые (1-2 px),
	# но у лежащего тела в конце Die копьё упирается в край — отсюда feather
	"spearman": {
		"src": "res://enemys/12Guard/",
		"out": "res://enemy/humans/spearman/",
		"nofx": {"white": "any"},
		"feather": 8,
		"clips": [
			["idle2", "Idle", 10.0, true, [0, 14], 0],
			["walk", "Walk", 15.0, true, [0, 14], 0],
			["run", "Run", 20.0, true, [0, 14], 0],
			["attack", "Attack1", 20.0, false, [0, 14], 0],      # укол с подкруткой — кадр 7
			["attack2", "Attack2", 20.0, false, [0, 14], 0],     # вращение и выпад — кадр 8
			["attack3", "Attack3", 20.0, false, [0, 14], 0],     # двойной укол, урон на втором — кадр 9
			["take_damage", "TakeDamage", 20.0, false, [0, 14], 0],
			["stagger", "TakeDamage", 18.0, false, [0, 14], 0],
			["stagger2", "TakeDamage", 15.0, false, [0, 14], 0],
			["stagger3", "TakeDamage", 16.0, false, [2, 14], 0],
			# Блок — упор, копьё опущено остриём на противника (кадр 3 Attack2;
			# кадр 3 Attack3 не годится — там копьё отведено назад для замаха),
			# парирование — быстрое опускание копья навстречу (Attack2, 0-3)
			["block", "Attack2", 4.0, true, ["seq", 3, 3], 0],
			["parry", "Attack2", 22.0, false, [0, 3], 0],
			# Контратака — подсечка древком с пинком (Attack4)
			["pummel", "Attack4", 22.0, false, [1, 8], 0],
			["die", "Die", 15.0, false, [0, 14], 0],
			["taunt", "Taunt", 12.0, false, [0, 14], 0],
		],
	},
	# Молотобоец: двуручный боевой молот. Головка молота срезана краем кадра
	# ещё при рендере пака (и в отдельных кадрах в Downloads тоже), поэтому
	# листы сначала чинит tools/repair_clipped.gd (см. команду там) — ячейка
	# 160 px, недостающая часть головки перенесена из целых кадров того же
	# направления. Attack2 и Taunt не используются: Attack2 обрезан сильнее
	# всех (слабые совпадения), Taunt не нужен enemy.gd
	"hammer": {
		"src": "res://enemys/1Hammer/",
		"out": "res://enemy/humans/hammer/",
		"cell": 160,
		"clips": [
			["idle2", "Idle", 10.0, true, [0, 14], 0],
			["walk", "Walk", 13.0, true, [0, 14], 0],
			["run", "Run", 17.0, true, [0, 14], 0],
			["attack", "Attack1", 19.0, false, [0, 14], 0],      # удар сверху наискось — кадр 9
			["attack2", "Attack3", 18.0, false, [0, 14], 0],     # молот над головой и в землю — кадр 9
			["attack3", "Attack4", 19.0, false, [0, 14], 0],     # размашистый с разворота — кадр 9
			["take_damage", "TakeDamage", 20.0, false, [0, 14], 0],
			["stagger", "TakeDamage", 18.0, false, [0, 14], 0],
			["stagger2", "TakeDamage", 15.0, false, [0, 14], 0],
			["stagger3", "TakeDamage", 16.0, false, [2, 14], 0],
			# Блок — древко поперёк корпуса (кадр 5 Idle2, где он крутит молот),
			# парирование — быстрый вынос древка навстречу (3-5)
			["block", "Idle2", 4.0, true, ["seq", 5, 5], 0],
			["parry", "Idle2", 22.0, false, [3, 5], 0],
			# Контратака — короткий тычок головкой молота вперёд (начало Attack4)
			["pummel", "Attack4", 22.0, false, [0, 4], 0],
			["die", "Die", 15.0, false, [0, 14], 0],
		],
	},
	# Громила в огненных рукавицах. Листы нарисованы в ячейке 192 px (фигура
	# крупнее), всё чистое — ничего не касается края. Attack3 (двойка) не
	# используется: три удара ниже разнообразнее
	"bruiser": {
		"src": "res://enemys/5Bruiser/",
		"out": "res://enemy/humans/bruiser/",
		"src_cell": 192,
		"clips": [
			["idle2", "Idle", 10.0, true, [0, 14], 0],
			["walk", "Walk", 14.0, true, [0, 14], 0],
			["run", "Run", 18.0, true, [0, 14], 0],
			["attack", "Attack2", 20.0, false, [0, 14], 0],      # джеб — кадр 7
			["attack2", "Attack1", 20.0, false, [0, 14], 0],     # огненный удар — кадр 8
			["attack3", "Attack4", 18.0, false, [0, 14], 0],     # двумя кулаками в землю — кадр 6
			["take_damage", "TakeDamage", 20.0, false, [0, 14], 0],
			["stagger", "TakeDamage", 18.0, false, [0, 14], 0],
			["stagger2", "TakeDamage", 15.0, false, [0, 14], 0],
			["stagger3", "TakeDamage", 16.0, false, [2, 14], 0],
			# Idle2 — боксёрская стойка, кулаки перед лицом: это и есть блок
			["block", "Idle2", 8.0, true, [0, 14], 0],
			# Парирование — быстрый подъём кулаков (начало Attack2)
			["parry", "Attack2", 24.0, false, [1, 4], 0],
			# Контратака — джеб
			["pummel", "Attack2", 22.0, false, [4, 9], 0],
			["die", "Die", 15.0, false, [0, 14], 0],
			["taunt", "Taunt", 12.0, false, [0, 14], 0],
		],
	},
	# Драчун с кастетами: легче и быстрее громилы. Ячейка 192 px, всё чистое.
	# Attack3 (двойка) не используется — повторяет джеб
	"brawler": {
		"src": "res://enemys/8Brawler/",
		"out": "res://enemy/humans/brawler/",
		"src_cell": 192,
		"clips": [
			["idle2", "Idle", 10.0, true, [0, 14], 0],
			["walk", "Walk", 15.0, true, [0, 14], 0],
			["run", "Run", 20.0, true, [0, 14], 0],
			["attack", "Attack2", 22.0, false, [0, 14], 0],      # джеб — кадр 6
			["attack2", "Attack1", 20.0, false, [0, 14], 0],     # размашистый хук — кадр 8
			["attack3", "Attack4", 20.0, false, [0, 14], 0],     # нырок и встречный — кадр 7
			["take_damage", "TakeDamage", 20.0, false, [0, 14], 0],
			["stagger", "TakeDamage", 18.0, false, [0, 14], 0],
			["stagger2", "TakeDamage", 15.0, false, [0, 14], 0],
			["stagger3", "TakeDamage", 16.0, false, [2, 14], 0],
			# Idle2 — руки скрещены перед грудью: защита
			["block", "Idle2", 8.0, true, [0, 14], 0],
			# Парирование — нырок под удар (Attack4, 3-5)
			["parry", "Attack4", 22.0, false, [3, 5], 0],
			# Контратака — джеб
			["pummel", "Attack2", 24.0, false, [4, 8], 0],
			["die", "Die", 15.0, false, [0, 14], 0],
			["taunt", "Taunt", 12.0, false, [0, 14], 0],
		],
	},
	# Стрелок с магическим ружьём (бак за спиной). Снаряды выпускает
	# ranged_enemy.gd в кадры вспышек: Attack1 — кадр 10, Attack4 — 7 и 12,
	# Attack3 — веер по кругу, кадры 6-13. Края задевают только вспышки у дула
	# и падающее ружьё в середине Die (кадры 9-11) — feather.
	# Блока у стрелков нет (шансы 0): block/parry/pummel — запасные клипы,
	# чтобы спрайт не замёрз, если код всё же их запросит
	"shooter": {
		"src": "res://enemys/2Shooter/",
		"out": "res://enemy/humans/shooter/",
		"nofx": {"magic": "strip", "red": true, "hue_min": 212.0, "sat_min": 0.72, "val_min": 0.68},
		"feather": 8,
		"clips": [
			["idle2", "Idle", 10.0, true, [0, 14], 0],
			["walk", "Walk", 15.0, true, [0, 14], 0],
			["run", "Run", 20.0, true, [0, 14], 0],
			["attack", "Attack1", 20.0, false, [0, 14], 0],
			["attack2", "Attack4", 20.0, false, [0, 14], 0],
			["attack3", "Attack3", 20.0, false, [0, 14], 0],
			["take_damage", "TakeDamage", 20.0, false, [0, 14], 0],
			["stagger", "TakeDamage", 18.0, false, [0, 14], 0],
			["stagger2", "TakeDamage", 15.0, false, [0, 14], 0],
			["stagger3", "TakeDamage", 16.0, false, [2, 14], 0],
			["block", "Idle2", 8.0, true, [0, 14], 0],
			["parry", "Idle2", 22.0, false, [0, 4], 0],
			["pummel", "Attack2", 22.0, false, [11, 14], 0],
			["die", "Die", 15.0, false, [0, 14], 0],
			["taunt", "Taunt", 12.0, false, [0, 14], 0],
		],
	},
	# Снайпер: та же раскадровка, что у стрелка, другая винтовка (красная вспышка)
	"sniper": {
		"src": "res://enemys/7Sniper/",
		"out": "res://enemy/humans/sniper/",
		"nofx": {"red": true},
		"feather": 8,
		"clips": [
			["idle2", "Idle", 10.0, true, [0, 14], 0],
			["walk", "Walk", 15.0, true, [0, 14], 0],
			["run", "Run", 20.0, true, [0, 14], 0],
			["attack", "Attack1", 18.0, false, [0, 14], 0],
			["attack2", "Attack2", 18.0, false, [0, 14], 0],
			["attack3", "Attack4", 18.0, false, [0, 14], 0],
			["take_damage", "TakeDamage", 20.0, false, [0, 14], 0],
			["stagger", "TakeDamage", 18.0, false, [0, 14], 0],
			["stagger2", "TakeDamage", 15.0, false, [0, 14], 0],
			["stagger3", "TakeDamage", 16.0, false, [2, 14], 0],
			["block", "Idle2", 8.0, true, [0, 14], 0],
			["parry", "Idle2", 22.0, false, [0, 4], 0],
			["pummel", "Attack2", 22.0, false, [11, 14], 0],
			["die", "Die", 15.0, false, [0, 14], 0],
			["taunt", "Taunt", 12.0, false, [0, 14], 0],
		],
	},
	# Маги (ranged_enemy.gd). attack4 — четвёртая атака сверх обязательных
	# трёх: enemy.gd играет любой клип по имени, attack4 берётся только вблизи
	# (close_only в сцене). Блока у магов нет — block/parry/pummel запасные
	"commander": {
		"src": "res://enemys/9Commander/",
		"out": "res://enemy/humans/commander/",
		"nofx": {"magic": "recolor", "all_clips": true},
		"clips": [
			["idle2", "Idle", 10.0, true, [0, 14], 0],
			["walk", "Walk", 15.0, true, [0, 14], 0],
			["run", "Run", 20.0, true, [0, 14], 0],
			["attack", "Attack1", 20.0, false, [0, 14], 0],      # толчок обеими руками — поток сгустков, кадры 6/8/10
			["attack2", "Attack2", 20.0, false, [0, 14], 0],     # вихрь и бросок — кадр 9
			["attack3", "Attack3", 20.0, false, [0, 14], 0],     # собранный сгусток вперёд — кадр 8
			["attack4", "Attack4", 22.0, false, [0, 14], 0],     # удар ногой (вблизи) — кадр 7
			["take_damage", "TakeDamage", 20.0, false, [0, 14], 0],
			["stagger", "TakeDamage", 18.0, false, [0, 14], 0],
			["stagger2", "TakeDamage", 15.0, false, [0, 14], 0],
			["stagger3", "TakeDamage", 16.0, false, [2, 14], 0],
			["block", "Idle2", 8.0, true, [0, 14], 0],
			["parry", "Idle2", 22.0, false, [0, 4], 0],
			["pummel", "Attack4", 24.0, false, [4, 8], 0],
			["die", "Die", 15.0, false, [0, 14], 0],
			["taunt", "Taunt", 12.0, false, [0, 14], 0],
		],
	},
	"caster": {
		"src": "res://enemys/10Caster/",
		"out": "res://enemy/humans/caster/",
		"nofx": {"magic": "recolor", "all_clips": true},
		"feather": 8,
		"clips": [
			["idle2", "Idle", 10.0, true, [0, 14], 0],
			["walk", "Walk", 14.0, true, [0, 14], 0],
			["run", "Run", 18.0, true, [0, 14], 0],
			["attack", "Attack1", 18.0, false, [0, 14], 0],      # сгусток с руки — кадр 10
			["attack2", "Attack2", 18.0, false, [0, 14], 0],     # с навершия посоха — кадр 7
			["attack3", "Attack3", 18.0, false, [0, 14], 0],     # удар посохом (вблизи) — кадр 9
			["attack4", "Attack4", 18.0, false, [0, 14], 0],     # взрыв вокруг себя (вблизи) — кадр 6
			["take_damage", "TakeDamage", 20.0, false, [0, 14], 0],
			["stagger", "TakeDamage", 18.0, false, [0, 14], 0],
			["stagger2", "TakeDamage", 15.0, false, [0, 14], 0],
			["stagger3", "TakeDamage", 16.0, false, [2, 14], 0],
			["block", "Idle2", 8.0, true, [0, 14], 0],
			["parry", "Idle2", 22.0, false, [0, 4], 0],
			["pummel", "Attack3", 22.0, false, [7, 10], 0],
			["die", "Die", 15.0, false, [0, 14], 0],
			["taunt", "Taunt", 12.0, false, [0, 14], 0],
		],
	},
	# Тайный элементаль. Сфера в Attack4 на кадрах 10-12 упирается в край
	# ячейки (одинаково во всех направлениях — это эффект поверх фигуры) —
	# эти кадры выкинуты: сфера дорастает (8-9) и сразу оседающие искры (13-14),
	# переход прикрывает кольцо взрыва из ranged_enemy.gd
	"arcane": {
		"src": "res://enemys/11Arcane elemental/",
		"out": "res://enemy/humans/arcane/",
		"nofx": {"magic": "outer", "swap": 0.3},
		"feather": 8,
		"clips": [
			["idle2", "Idle", 10.0, true, [0, 14], 0],
			["walk", "Walk", 15.0, true, [0, 14], 0],
			["run", "Run", 20.0, true, [0, 14], 0],
			["attack", "Attack1", 20.0, false, [0, 14], 0],      # веер из трёх искр — кадр 6
			["attack2", "Attack2", 20.0, false, [0, 14], 0],     # одиночная искра — кадр 9
			["attack3", "Attack3", 20.0, false, [0, 14], 0],     # пара искр — кадры 6 и 8
			["attack4", "Attack4", 18.0, false, ["seq", 0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 13, 14], 0],  # сфера (вблизи)
			["take_damage", "TakeDamage", 20.0, false, [0, 14], 0],
			["stagger", "TakeDamage", 18.0, false, [0, 14], 0],
			["stagger2", "TakeDamage", 15.0, false, [0, 14], 0],
			["stagger3", "TakeDamage", 16.0, false, [2, 14], 0],
			["block", "Idle2", 8.0, true, [0, 14], 0],
			["parry", "Idle2", 22.0, false, [0, 4], 0],
			["pummel", "Attack1", 24.0, false, [4, 7], 0],
			["die", "Die", 15.0, false, [0, 14], 0],
			["taunt", "Taunt", 12.0, false, [0, 14], 0],
		],
	},
	# Боевой пёс (овчарка). Листы чистые. Attack4 (кувырок с трёпкой) не
	# используется — момент укуса в нём не читается. Howl — вой (taunt).
	# Блока у пса нет: block/parry/pummel — запасные клипы
	"dog": {
		"src": "res://enemys/13Shepard/",
		"out": "res://enemy/beasts/dog/",
		"clips": [
			["idle2", "Idle", 10.0, true, [0, 14], 0],
			["walk", "Walk", 16.0, true, [0, 14], 0],
			["run", "Run", 22.0, true, [0, 14], 0],
			["attack", "Attack1", 22.0, false, [0, 14], 0],      # бросок с укусом — кадр 6
			["attack2", "Attack2", 20.0, false, [0, 14], 0],     # прыжок на цель — кадр 8
			["attack3", "Attack3", 22.0, false, [0, 14], 0],     # щелчок зубами низко — кадр 4
			["take_damage", "TakeDamage", 20.0, false, [0, 14], 0],
			["stagger", "TakeDamage", 18.0, false, [0, 14], 0],
			["stagger2", "TakeDamage", 15.0, false, [0, 14], 0],
			["stagger3", "TakeDamage", 16.0, false, [2, 14], 0],
			["block", "Idle2", 8.0, true, [0, 14], 0],
			["parry", "Attack3", 22.0, false, [0, 2], 0],
			["pummel", "Attack1", 24.0, false, [4, 7], 0],
			["die", "Die", 15.0, false, [0, 14], 0],
			["taunt", "Howl", 12.0, false, [0, 14], 0],
		],
	},
}


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var clean := "--clean" in args
	var nofx := "--nofx" in args
	var only: Array[String] = []
	for a in args:
		if not a.begins_with("--"):
			only.append(a)
	for id in TYPES:
		if only.is_empty() or id in only:
			if nofx:
				_nofx(id, TYPES[id])
			elif clean:
				_clean(id, TYPES[id])
			else:
				_build(id, TYPES[id])
	quit()


## Лист, из которого брать кадры: без вшитых эффектов (--nofx), иначе
## очищенная от обрезанных краёв копия, иначе исходник
func _sheet_path(t: Dictionary, sheet: String) -> String:
	var nofx: String = t["out"] + "sheets_nofx/" + sheet + "_Shadowless.png"
	if ResourceLoader.exists(nofx) or FileAccess.file_exists(nofx):
		return nofx
	return _base_sheet(t, sheet)


func _base_sheet(t: Dictionary, sheet: String) -> String:
	var fixed: String = t["out"] + "sheets/" + sheet + "_Shadowless.png"
	if ResourceLoader.exists(fixed):
		return fixed
	return t["src"] + sheet + "_Shadowless.png"


# ───────────── вшитые эффекты (--nofx) ─────────────
#
# В листах врагов нарисованы эффекты: белые шлейфы взмахов (копейщик,
# ассасин, пехотинец), пурпурная магия (маги, командир, стрелок, элементаль),
# огонь выстрела (снайпер). Теперь их рисует игра сама
# (enemy/fx/enemy_vfx.gd) — детальнее и в одной палитре, а вшитые убираются:
#   --nofx  пишет копии листов атак в <out>/sheets_nofx/, сборка берёт их.
# Правила (ключ "nofx" у врага):
#   "white"  — бледные почти белые пятна-шлейфы. Отличаются от клинка и
#              бликов формой: шлейф — толстое пятно (или облако точек),
#              клинок — тонкая линия (по разбросу пикселей поперёк главной оси);
#   "magic"  — насыщенный пурпур/фиолет + белые сердцевины внутри него;
#   "red"    — яркий оранжево-красный огонь выстрела;
#   "keep_inner" — эффект внутри тела оставить (у элементаля прожилки
#              магии — часть тела и есть в каждом кадре), убрать только снаружи;
#   "magic": "recolor" — тело в свете магии перекрасить в палитру стойки
#              (маг и командир светятся пурпуром целиком), искры — убрать;
#   "magic": "strip" — убрать (вспышки у дула); "outer" — только крупное
#   "all_clips" — все клипы, а не только атаки (у магов магия светится
#              и в стойке: убрать везде, постоянное свечение рисует игра);
#   "swap"   — если эффект закрывал больше этой доли фигуры (под ним тела
#              нет), кадр подменяется ближайшим чистым кадром той же строки.
# Что эффект закрывал внутри фигуры, заливается цветом соседей по телу;
# что торчало наружу — становится прозрачным.

const NOFX_CLIPS := ["attack", "attack2", "attack3", "attack4", "pummel", "taunt"]


func _nofx(id: String, t: Dictionary) -> void:
	var cfg: Dictionary = t.get("nofx", {})
	if cfg.is_empty():
		print("%s: nofx не задан — пропуск" % id)
		return
	var dir: String = t["out"] + "sheets_nofx/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	var done := {}
	var pal := []
	for c in t["clips"]:
		if not cfg.get("all_clips", false) and not String(c[0]) in NOFX_CLIPS:
			continue
		var sheet: String = c[1]
		if done.has(sheet):
			continue
		done[sheet] = true
		var src := _base_sheet(t, sheet)
		var img := Image.load_from_file(ProjectSettings.globalize_path(src))
		img.convert(Image.FORMAT_RGBA8)
		var w := img.get_width()
		var data := img.get_data()
		var cols := w / CELL
		var rows := img.get_height() / CELL
		var ratio := {}
		if pal.is_empty() and cfg.get("magic", "") == "recolor":
			pal = _palette(t, cfg)
		var cells := 0
		for r in rows:
			for col in cols:
				var k := _nofx_cell(data, w, col * CELL, r * CELL, cfg, pal)
				ratio[Vector2i(col, r)] = k
				if k > 0.0:
					cells += 1
		# Кадры, где эффект закрыл фигуру, — ближайшим чистым кадром строки
		var swapped := 0
		var swap: float = cfg.get("swap", 0.0)
		if swap > 0.0:
			var orig := data.duplicate()
			for r in rows:
				for col in cols:
					if float(ratio[Vector2i(col, r)]) <= swap:
						continue
					var best := -1
					for dlt in range(1, cols):
						for cand in [col - dlt, col + dlt]:
							if best < 0 and cand >= 0 and cand < cols and float(ratio[Vector2i(cand, r)]) <= 0.15:
								best = cand
						if best >= 0:
							break
					if best >= 0:
						_copy_cell(orig, data, w, best * CELL, r * CELL, col * CELL, r * CELL)
						swapped += 1
		var out_img := Image.create_from_data(w, img.get_height(), false, Image.FORMAT_RGBA8, data)
		var dst := dir + sheet + "_Shadowless.png"
		out_img.save_png(ProjectSettings.globalize_path(dst))
		print("%s: %s — кадров с эффектом %d, подменено %d -> %s" % [id, sheet, cells, swapped, dst])
	print("%s: nofx готово. Импорт (редактор или --import), затем сборка" % id)


func _copy_cell(src: PackedByteArray, dst: PackedByteArray, w: int, sx: int, sy: int, dx: int, dy: int) -> void:
	for y in CELL:
		var a := ((sy + y) * w + sx) * 4
		var b := ((dy + y) * w + dx) * 4
		for i in CELL * 4:
			dst[b + i] = src[a + i]


## Тон одежды врага — из листа стойки: средний цвет тёмных и средних
## пикселей тела (мантия, кафтан), без магии, кожи и седых волос. Им
## перекрашивается тело, залитое пурпурным светом магии
func _palette(t: Dictionary, cfg: Dictionary) -> Array:
	var img := Image.load_from_file(ProjectSettings.globalize_path(_base_sheet(t, "Idle")))
	img.convert(Image.FORMAT_RGBA8)
	var d := img.get_data()
	var sum := Vector4.ZERO
	for i in range(0, d.size(), 4):
		if d[i + 3] < 128:
			continue
		var r := d[i] / 255.0
		var g := d[i + 1] / 255.0
		var b := d[i + 2] / 255.0
		if _px_kind(r, g, b, cfg) != 1:
			continue
		var l := r * 0.299 + g * 0.587 + b * 0.114
		if l < 0.05 or l > 0.32:
			continue
		sum += Vector4(r, g, b, 1.0)
	if sum.w < 1.0:
		return [Color(0.1, 0.1, 0.13)]
	return [Color(sum.x / sum.w, sum.y / sum.w, sum.z / sum.w)]


## 0 пусто, 1 тело, 2 магия/огонь, 3 белое. Пороги магии — у врага свои
## (у стрелка трассеры синие, а кафтан тоже синий, но тусклый)
func _px_kind(r: float, g: float, b: float, cfg: Dictionary) -> int:
	var mx := maxf(r, maxf(g, b))
	var mn := minf(r, minf(g, b))
	var s := (mx - mn) / maxf(mx, 1e-4)
	var h := _hue(r, g, b, mx, mn)
	if cfg.get("magic", "") != "" and h >= float(cfg.get("hue_min", 262.0)) and h <= 338.0 \
			and s >= float(cfg.get("sat_min", 0.35)) and mx >= float(cfg.get("val_min", 0.3)):
		return 2
	if cfg.get("red", false) and (h <= 48.0 or h >= 345.0) and s >= 0.55 and mx >= 0.62:
		return 2
	if mx >= 0.7 and s <= 0.26:
		return 3
	return 1


## Убирает эффект в одной ячейке. Вернёт долю фигуры, которая исчезла
## (эффект снаружи тела), — по ней решается подмена кадра
func _nofx_cell(d: PackedByteArray, w: int, ox: int, oy: int, cfg: Dictionary, pal: Array) -> float:
	var n := CELL * CELL
	var kind := PackedByteArray()
	kind.resize(n)
	var opaque := 0
	var any_fx := false
	for y in CELL:
		for x in CELL:
			var i := ((oy + y) * w + ox + x) * 4
			if d[i + 3] < 128:
				continue
			opaque += 1
			var k := _px_kind(d[i] / 255.0, d[i + 1] / 255.0, d[i + 2] / 255.0, cfg)
			kind[y * CELL + x] = k
			if k > 1:
				any_fx = true
	if not any_fx or opaque == 0:
		return 0.0
	var magic: String = cfg.get("magic", "")
	var white: String = cfg.get("white", "")
	# fx: 1 — убрать (снаружи — в прозрачность, внутри — залить соседями),
	#     4 — перекрасить в палитру тела, 5 — оставить как есть
	var fx := PackedByteArray()
	fx.resize(n)
	var seen := PackedByteArray()
	seen.resize(n)
	# Магия/огонь — группами (соседи 8): размер и насколько группа "в теле"
	for start in n:
		if kind[start] != 2 or seen[start] == 1:
			continue
		var comp := _group(kind, seen, start, 2, 1)
		var body_n := 0
		var empty_n := 0
		for p in comp:
			var px := p % CELL
			var py := p / CELL
			for dy in range(-1, 2):
				for dx in range(-1, 2):
					var qx := px + dx
					var qy := py + dy
					if qx < 0 or qy < 0 or qx >= CELL or qy >= CELL:
						empty_n += 1
						continue
					var q := qy * CELL + qx
					if kind[q] == 0:
						empty_n += 1
					elif kind[q] == 1:
						body_n += 1
		var inside := float(body_n) / maxf(body_n + empty_n, 1)
		var mark := 1
		if magic == "recolor":
			# Мелкие искры в воздухе — убрать, остальное — тело в свете магии
			mark = 1 if (comp.size() < 10 and inside < 0.5) else 4
		elif magic == "outer":
			# Прожилки на теле элементаля — оставить, сферы и всполохи — убрать
			# Элементаль сам из магии: убрать только крупное заклинание (сферу,
			# большой всполох), торчащее из фигуры
			mark = 1 if (inside < 0.25 or (comp.size() >= 150 and inside < 0.55)) else 5
		for p in comp:
			fx[p] = mark
	# Белое: группы (точки ближе 2 px — одна группа)
	seen.fill(0)
	for start in n:
		if kind[start] != 3 or seen[start] == 1:
			continue
		var comp := _group(kind, seen, start, 3, 2)
		# Белая сердцевина магии — туда же, куда магия рядом
		var near_mark := 0
		for p in comp:
			var px := p % CELL
			var py := p / CELL
			for dy in range(-1, 2):
				for dx in range(-1, 2):
					var qx := px + dx
					var qy := py + dy
					if qx >= 0 and qy >= 0 and qx < CELL and qy < CELL and kind[qy * CELL + qx] == 2:
						near_mark = fx[qy * CELL + qx]
		var mark := 0
		if magic != "" and near_mark > 0:
			mark = near_mark
		elif white == "any" and comp.size() >= 5:
			mark = 1
		elif white == "thick" and comp.size() >= 12 and _minor_std(comp) >= 2.0:
			mark = 1
		if mark > 0:
			for p in comp:
				fx[p] = mark
	# Перекраска: яркость пикселя -> ступень палитры тела (светотень остаётся,
	# пурпурный свет уходит)
	for i in n:
		if fx[i] != 4:
			continue
		var j := ((oy + i / CELL) * w + ox + i % CELL) * 4
		var v := maxf(d[j], maxf(d[j + 1], d[j + 2])) / 255.0
		var c: Color = (pal[0] as Color) * (0.55 + 0.85 * v)
		d[j] = clampi(int(c.r * 255.0), 0, 255)
		d[j + 1] = clampi(int(c.g * 255.0), 0, 255)
		d[j + 2] = clampi(int(c.b * 255.0), 0, 255)
		fx[i] = 0
	# Убрать: внутри фигуры — залить цветом соседей (кольцами внутрь), что
	# осталось — снаружи, в прозрачность
	for it in 48:
		var fill: Array = []
		for y in CELL:
			for x in CELL:
				var i := y * CELL + x
				if fx[i] != 1:
					continue
				var cnt := 0
				var sr := 0
				var sg := 0
				var sb := 0
				for dy in range(-1, 2):
					for dx in range(-1, 2):
						if dx == 0 and dy == 0:
							continue
						var qx := x + dx
						var qy := y + dy
						if qx < 0 or qy < 0 or qx >= CELL or qy >= CELL:
							continue
						var q := qy * CELL + qx
						var j := ((oy + qy) * w + ox + qx) * 4
						if fx[q] != 1 and d[j + 3] >= 128:
							cnt += 1
							sr += d[j]
							sg += d[j + 1]
							sb += d[j + 2]
				if cnt >= 5:
					fill.append([i, x, y, sr / cnt, sg / cnt, sb / cnt])
		for f in fill:
			var j := ((oy + int(f[2])) * w + ox + int(f[1])) * 4
			d[j] = int(f[3])
			d[j + 1] = int(f[4])
			d[j + 2] = int(f[5])
			fx[int(f[0])] = 0
		if fill.is_empty():
			break
	var removed := 0
	for y in CELL:
		for x in CELL:
			if fx[y * CELL + x] == 1:
				d[((oy + y) * w + ox + x) * 4 + 3] = 0
				removed += 1
	return float(removed) / float(opaque)


## Группа пикселей вида kind_id от start; reach — на сколько px соседи
func _group(kind: PackedByteArray, seen: PackedByteArray, start: int, kind_id: int, reach: int) -> Array[int]:
	var comp: Array[int] = [start]
	seen[start] = 1
	var head := 0
	while head < comp.size():
		var p: int = comp[head]
		head += 1
		var px := p % CELL
		var py := p / CELL
		for dy in range(-reach, reach + 1):
			for dx in range(-reach, reach + 1):
				var qx := px + dx
				var qy := py + dy
				if qx < 0 or qy < 0 or qx >= CELL or qy >= CELL:
					continue
				var q := qy * CELL + qx
				if kind[q] == kind_id and seen[q] == 0:
					seen[q] = 1
					comp.append(q)
	return comp


func _hue(r: float, g: float, b: float, mx: float, mn: float) -> float:
	var c := mx - mn
	if c < 1e-5:
		return 0.0
	var h: float
	if mx == r:
		h = fposmod((g - b) / c, 6.0)
	elif mx == g:
		h = (b - r) / c + 2.0
	else:
		h = (r - g) / c + 4.0
	return h * 60.0


## Разброс точек группы поперёк её главной оси (px): у тонкой линии клинка
## ~0.5, у шлейфа и облака точек — несколько пикселей
func _minor_std(comp: Array[int]) -> float:
	var mx := 0.0
	var my := 0.0
	for p in comp:
		mx += p % CELL
		my += p / CELL
	mx /= comp.size()
	my /= comp.size()
	var sxx := 0.0
	var syy := 0.0
	var sxy := 0.0
	for p in comp:
		var dx := (p % CELL) - mx
		var dy := (p / CELL) - my
		sxx += dx * dx
		syy += dy * dy
		sxy += dx * dy
	sxx /= comp.size()
	syy /= comp.size()
	sxy /= comp.size()
	var tr := sxx + syy
	var det := sxx * syy - sxy * sxy
	var lmin := tr * 0.5 - sqrt(maxf(tr * tr * 0.25 - det, 0.0))
	return sqrt(maxf(lmin, 0.0))


# ───────────── очистка обрезанных краёв ─────────────

func _clean(id: String, t: Dictionary) -> void:
	var band: int = t.get("feather", 0)
	if band <= 0:
		print("%s: feather не задан — очищать нечего" % id)
		return
	var dir: String = t["out"] + "sheets/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	var done := {}
	for c in t["clips"]:
		var sheet: String = c[1]
		if done.has(sheet):
			continue
		done[sheet] = true
		var src: String = t["src"] + sheet + "_Shadowless.png"
		var img := (load(src) as Texture2D).get_image()
		if img.is_compressed():
			img.decompress()
		img.convert(Image.FORMAT_RGBA8)
		var fixed := 0
		for r in img.get_height() / CELL:
			for col in img.get_width() / CELL:
				if _feather_cell(img, col * CELL, r * CELL, band):
					fixed += 1
		var dst := dir + sheet + "_Shadowless.png"
		if fixed > 0:
			img.save_png(ProjectSettings.globalize_path(dst))
			print("%s: %s — исправлено кадров: %d -> %s" % [id, sheet, fixed, dst])
		elif FileAccess.file_exists(dst):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(dst))
	print("%s: очистка готова. Теперь импорт (редактор или --import), затем сборка без --clean" % id)


## Растворяет всё, что соединено с краем ячейки, в полосе band px от края.
## Вернёт true, если в ячейке что-то касалось края
func _feather_cell(img: Image, ox: int, oy: int, band: int) -> bool:
	var seen := {}
	var queue: Array[Vector2i] = []
	for i in CELL:
		for p in [Vector2i(i, 0), Vector2i(i, CELL - 1), Vector2i(0, i), Vector2i(CELL - 1, i)]:
			if not seen.has(p) and img.get_pixel(ox + p.x, oy + p.y).a > 0.02:
				seen[p] = true
				queue.append(p)
	if queue.is_empty():
		return false
	var head := 0
	while head < queue.size():
		var p: Vector2i = queue[head]
		head += 1
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1)]:
			var n: Vector2i = p + d
			if n.x < 0 or n.y < 0 or n.x >= CELL or n.y >= CELL or seen.has(n):
				continue
			if _edge_dist(n) >= band:
				continue
			if img.get_pixel(ox + n.x, oy + n.y).a > 0.02:
				seen[n] = true
				queue.append(n)
	for p in queue:
		var k := smoothstep(0.0, float(band), float(_edge_dist(p)) + 0.5)
		var col := img.get_pixel(ox + p.x, oy + p.y)
		col.a *= k
		img.set_pixel(ox + p.x, oy + p.y, col)
	return true


func _edge_dist(p: Vector2i) -> int:
	return mini(mini(p.x, p.y), mini(CELL - 1 - p.x, CELL - 1 - p.y))


func _frames(spec: Array) -> Array:
	if spec.size() > 0 and spec[0] is String and spec[0] == "seq":
		return spec.slice(1)
	return range(int(spec[0]), int(spec[1]) + 1)


func _build(id: String, t: Dictionary) -> void:
	var out: String = t["out"]
	var have := {}
	for c in t["clips"]:
		have[c[0]] = true
	var missing := REQUIRED.filter(func(r): return not have.has(r))
	if not missing.is_empty():
		push_error("%s: не хватает обязательных клипов %s — ничего не сохранено" % [id, missing])
		return

	var sf := SpriteFrames.new()
	sf.remove_animation(&"default")
	var lib := AnimationLibrary.new()
	var atlas_cache := {}
	var textures := {}
	for c in t["clips"]:
		var clip: String = c[0]
		var path: String = _sheet_path(t, String(c[1]))
		if not textures.has(path):
			if not ResourceLoader.exists(path):
				push_error("%s: нет листа %s — ничего не сохранено" % [id, path])
				return
			textures[path] = load(path)
		var tex: Texture2D = textures[path]
		# Увеличенная ячейка (repair_clipped.gd) — только из починенных листов
		# src_cell — родной размер ячейки листа (громилы нарисованы в 192 px)
		var cell: int = int(t.get("cell", t.get("src_cell", CELL)))
		if t.has("cell") and not path.begins_with(String(t["out"]) + "sheets/"):
			push_error("%s: лист %s не починен под ячейку %d — запустите tools/repair_clipped.gd" % [id, path, cell])
			return
		var fps: float = c[2]
		var loop: bool = c[3]
		var frames := _frames(c[4])
		var row_shift: int = c[5]
		for d in DIRS.size():
			var row := posmod(d + row_shift, DIRS.size())
			var name := StringName(clip + "_" + DIRS[d])
			sf.add_animation(name)
			sf.set_animation_speed(name, fps)
			sf.set_animation_loop(name, loop)
			for f in frames:
				var key := "%s/%d/%d" % [path, row, f]
				if not atlas_cache.has(key):
					var at := AtlasTexture.new()
					at.atlas = tex
					at.region = Rect2(int(f) * cell, row * cell, cell, cell)
					# Без фильтрации соседей по атласу: кадры не "подтекают" друг в друга
					at.filter_clip = true
					atlas_cache[key] = at
				sf.add_frame(name, atlas_cache[key])
			var n := frames.size()
			var a := Animation.new()
			a.length = n / fps
			a.loop_mode = Animation.LOOP_LINEAR if loop else Animation.LOOP_NONE
			var tr := a.add_track(Animation.TYPE_VALUE)
			a.track_set_path(tr, NodePath("AnimatedSprite2D:frame"))
			a.value_track_set_update_mode(tr, Animation.UPDATE_DISCRETE)
			for i in n:
				a.track_insert_key(tr, i / fps, i)
			var tr2 := a.add_track(Animation.TYPE_VALUE)
			a.track_set_path(tr2, NodePath("AnimatedSprite2D:animation"))
			a.value_track_set_update_mode(tr2, Animation.UPDATE_DISCRETE)
			a.track_insert_key(tr2, 0.0, name)
			lib.add_animation(name, a)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	var e1 := ResourceSaver.save(sf, out + id + "_frames.tres")
	var e2 := ResourceSaver.save(lib, out + id + "_anims.tres")
	print("%s: clips=%d atlases=%d save=%d,%d" % [id, sf.get_animation_names().size(), atlas_cache.size(), e1, e2])
