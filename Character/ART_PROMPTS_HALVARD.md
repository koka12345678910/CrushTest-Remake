# Хальвард — новый облик: паладин Света Бальдра

2026-12-08. Нынешний Хальвард в игре — белый рыцарь из готового пака
(`Character/CharacterAnimationAssets/Knight_Character/`). На портрет в HUD он не
похож. Новый облик делаем в том же генераторе, что Сигрид, Эйрика и Сольвейг:
те же листы 15 кадров × 8 направлений, клетка 128 px.

Старый экспорт `Character/Halvard/` (тёмные волосы, круглый щит, синий кушак)
не подходит: это викинг. Он остаётся как есть, новый кладём в
`Character/Halvard_Baldr/`.

Пак белого рыцаря не удалять: на нём же стоит стража Бальдра в Хольмвике
(`tools/holmvik_town.gd`).

## Кто он

Хальвард — паладин Света Бальдра. Он **рыцарь**: латы, закрытый шлем, сюрко,
длинный меч и щит-капля. Скандинавское в нём — только детали: плетёный
орнамент на шлеме и наплечниках, меховая накидка, верёвочный шнур, бронзовые
розетки-солнца. **Не викинг**: без рогов, без круглого щита, без открытого
лица, без бороды наружу, без топора.

Лица не видно совсем: закрытый шлем с узкой смотровой щелью.

Главный референс — `Halvard_Baldr/refs/halvard_portrait_ref.png` (исходник
портрета из HUD). С него берём всё: форму шлема, цвета, ткань, знак.

## Что должно читаться в игре

В игре Хальвард ростом около 35 px, поэтому мелкий орнамент пропадёт. Читаться
должны крупные пятна:

1. **Светлое сюрко** спереди и сзади, от груди до колен, с рваным подолом.
   Это самое светлое пятно на фигуре, по нему игрок узнаёт Хальварда.
2. **Золотое солнце** на груди сюрко (и на щите).
3. **Тёмная сталь** шлема, наплечников, рук и ног.
4. **Тёмный мех** на плечах — широкий, лохматый, чуть шире плеч.
5. **Шлем-ведро** с плоским верхом-куполом, без перьев и рогов.

## Как генерировать

- В генератор отправить **описание персонажа** (ниже). Если у генератора есть
  поле для картинки-образца — приложить `halvard_portrait_ref.png`.
- Если генератор принимает только короткий текст — взять **короткую версию**.
- **Негативный промпт** — в поле «чего не надо», если оно есть.
- Шаблон тела и оружия: **меч и щит** (тот же, что у старого
  `Character/Halvard/`: там 6 атак, удар с бегу, пинок, Special1, Taunt).
- Сначала один пробный экспорт (Idle), чтобы я проверил размер, цвета и
  читаемость в игре. Потом всё остальное.

## Описание персонажа

```
Halvard, a grim paladin knight of Baldr's Light, dark-fantasy medieval
Scandinavia. A tall, broad, heavily armoured man; no skin visible at all.

HELMET: a closed great helm of dark, worn, blackened steel with a rounded
dome top and a narrow horizontal eye slit, vertical breathing slots on the
right cheek; thin bands of engraved Norse knotwork run across the brow and
down the centre; a small round bronze sun rosette with eight rays is riveted
on each side of the helm. No horns, no crest, no plume, no visor raised.

ARMOUR: dark gunmetal plate pauldrons, couters and greaves with engraved
Norse interlace borders, dull dented steel, scratched and stained; a steel
gorget around the neck; dark riveted chainmail on the arms, under the
pauldrons and below the surcoat; dark leather gloves and boots.

FUR: a thick dark brown-black wolf fur mantle over both shoulders, shaggy and
wider than the shoulders, fastened with a twisted rope cord and two bronze
sun rosettes on the chest.

SURCOAT: a long off-white, bone-coloured linen surcoat over the armour, front
and back, from the chest down to the knees, dirty, stained and torn into
ragged strips at the hem; dark oxblood-red woven borders with knotwork run
down both edges; a large faded gold eight-rayed sun is painted on the chest.

WEAPONS: a plain straight longsword with a dark steel blade and a simple
cross guard in the right hand; a kite-shaped heater shield in the left hand,
dark wood with a steel rim, painted with the same faded gold sun on a
dirty bone-white field.

LOOK: realistic, heavy, grim, weathered and worn, low-key and desaturated
colours: dark steel and black fur dominate, the surcoat and the gold sun are
the only light accents. Holy knight, not a viking, not a barbarian.
```

### Короткая версия

```
Grim paladin knight of Baldr, closed dark steel great helm with knotwork and
small bronze sun rosettes, no face visible; dark engraved plate armour over
chainmail; thick black-brown fur mantle on the shoulders; long ragged
bone-white surcoat to the knees with oxblood knotwork borders and a large
faded gold eight-rayed sun on the chest; straight longsword and a kite
shield with the same gold sun. Dark, worn, desaturated, realistic.
```

### Негативный промпт

```
viking, barbarian, horned helmet, winged helmet, open face, visible face,
beard, bare arms, round shield, axe, hammer, cape in bright red, bright
colours, clean shiny armour, gold armour, cartoon, chibi, anime, toy-like,
plastic, glowing eyes
```

## Формат экспорта

Тот же, что у старого `Character/Halvard/` и у Сольвейг: иначе съедут ноги и
размер.

- Лист 1920×1024: 15 кадров по горизонтали, 8 строк направлений, клетка
  128×128.
- Строки по порядку: вправо, вправо-вниз, вниз, влево-вниз, влево, влево-вверх,
  вверх, вправо-вверх.
- Та же камера, тот же масштаб и та же точка опоры (ноги в той же точке
  клетки), что в старом экспорте Хальварда.
- Прозрачный фон, тень под ногами — как у остальных героев.
- Имена файлов — как выдаёт генератор (`Idle.png`, `Attack1.png`…), в папку
  `Character/Halvard_Baldr/`.

## Какие анимации нужны

Левая колонка — клип в игре, правая — откуда он возьмётся. Окна удара (когда
бьёт хитбокс) я пересчитаю по самим кадрам: по следу меча, как уже сделано для
Сигрид (`tools/build_sigrid_swings.gd`). Длительность клипов в игре останется
прежней.

| Клип в игре | Что это | Лист генератора |
|---|---|---|
| Idle_ | стойка | `Idle` |
| Walk_ | шаг | `Walk` |
| Run_ | бег | `Run` |
| Backwards_, Dodge_ | шаг назад, отскок | `RunBackwards` |
| StrafeLeft_, StrafeRight_ | шаг вбок | `StrafeLeft`, `StrafeRight` |
| Rolling_ | перекат | `Rolling` |
| Take_Damage_, Stunned_ | удар по нему, оглушение | `TakeDamage` |
| Attack_ | 1-й удар серии | `Attack1` |
| Attack_2_ | 2-й удар серии | `Attack6` |
| Attack_3_ | 3-й, тяжёлый | `Attack4` |
| Attack_4_ | удар с вращением и огненным кольцом | `Attack2` |
| Run_Attack_ | удар с разбега | `AttackRun` |
| Kick_ | пинок | `Kick` |
| Block_ | поднятый щит | `Taunt` или блок, если есть |
| Parry_ | парирование | `Special1` или парирование, если есть |
| Turn_ | разворот на бегу на 180° | разворот, если есть |
| Started_ | достаёт меч в начале уровня | `Idle2` или «достать меч», если есть |
| (на будущее) | смерть | `Die` |

Если в генераторе есть анимации **блок щитом**, **парирование**, **разворот на
180°** или **достать меч** — экспортировать и их: они встанут точнее замен из
таблицы. Если разворота нет, клип разворота уберу, и Хальвард будет
поворачиваться сразу, как остальные герои.

Белые следы взмахов, вшитые в кадры атак генератора, можно оставить: игра
рисует свои поверх. Если генератор умеет экспорт без эффектов, лучше без них.
Тогда я найду взмах по движению меча.

## Что сделаю после экспорта

Инструмент сборки уже готов: `tools/build_halvard_frames.gd`. Его прогнал на
старом экспорте `Character/Halvard/`: все клипы, кроме разворота, нашли свои
листы, ошибок нет. У генератора фигура в клетке ниже, чем у пака рыцаря (рост
43 px против 57). Чтобы Хальвард в игре остался того же роста, масштаб спрайта
станет 1,036 вместо 0,64×0,78. Опора ног при этом совпадает (сдвиг меньше
1 px). Получится, что Хальвард примерно на 15% выше Сольвейг и Эйрика, как и
сейчас.

1. Соберу кадры в `Player_scene/player.tres` новым инструментом сборки. Клипы и
   их длительности в `player.tscn` останутся, поменяются только картинки.
2. Пересчитаю окна удара и вспышки ударов по кадрам каждого направления. Заново
   прогоню `tools/build_knight_run_swing.gd` для удара с разбега.
3. Проверю ноги: опора в каждом кадре должна совпадать со старой. Если
   генератор сместил фигуру, поправлю смещение спрайта, а не кадры.
4. Подстрою `knight_detail_material.tres`: он настроен на белые латы.
5. Заменю кадр Хальварда на экране выбора героя (`Save/characters.gd`).
6. Сниму в игре: стойку, бег, все удары, блок и перекат во всех направлениях.
