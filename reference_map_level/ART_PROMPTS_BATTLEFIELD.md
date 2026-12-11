# Хольмвик — партия 10: остатки поля боя перед Нижними воротами

2026-12-08. Дорога от опушки к аванпосту Ордена и луг перед ним должны
показывать, что здесь шла **настоящая война**, а не стычка. Орден штурмовал
город с этой стороны. Стража Бальдра и горожане погибли у ворот и на дороге.

**Аудит (снимки в общей папке заметок, `outpost_assets/audit_*.png`).**

Что уже есть и выглядит хорошо, повторять не нужно:
- тела горожан и стражи (пиксельные, `town_fallen`), лужи крови;
- перевёрнутая телега, колесо, узел беженцев;
- втоптанное знамя Бальдра, его щит и копьё (`tr_*`);
- колья со шлемами у ворот аванпоста, рогатки по краю коридора;
- проломы с приставленными лестницами в самой городской стене (арт стены);
- в атласах есть мелочь: воронки `crater_a/b`, стрелы, кровь, шлем, щиты,
  меч, лук; обгоревшие завалы `br_burnt_*`, `bar2_*`, сгоревший шатёр.

Чего не хватает:
- **Луг нетронутый.** Он ровно-зелёный, как будто войны не было. Нет ни
  выжженной травы, ни изрытой копытами и колёсами грязи. Это главный провал.
- **Нет ни одного крупного предмета войны.** Мелочь вдоль дороги теряется на
  лугу. Нужны вещи, которые видно издалека: разбитая осадная машина, павшие
  кони, брошенные штурмовые лестницы.
- **Нет следов того, что было после боя.** Орден сжёг убитых горожан и
  похоронил своих. Погребальный костёр и ряд могил Ордена рассказывают это без
  слов. Заодно видно, что Ордену штурм тоже дался дорого.
- **Нет места последнего боя стражи.** Сейчас стража — это одиночные тела.
  Нужно место, где стража держала строй: знамя Бальдра ещё стоит, вокруг
  упавшая стена щитов.
- **Мелочь слишком редкая и слишком мелкая.** Стрелы — пучок в ладонь, щиты —
  по одному. Нужны крупные россыпи: поле стрел после залпа, кучи обломков.

Ещё два замечания, их я исправлю сам, генерировать ничего не надо:
- рогатки (`cheval`) светлые и чистые и торчат на лугу: затемню их;
- воронки `crater_a/b` светловаты: поставлю их затемнёнными у стены и у
  частокола.

## Что нужно и зачем

| № | Ключ | Что | Зачем | Где встанет |
|---|---|---|---|---|
| 1 | `bf_burnt` | Выжженная земля с пеплом (плоская) | Ломает чистый луг, следы пожара | Пятнами по лугу вдоль дороги и у частокола |
| 2 | `bf_churned` | Изрытая грязь: копыта, колёса, кровь (плоская) | Видно, что здесь шли бой и обоз | Вдоль дороги и перед воротами аванпоста |
| 3 | `bf_trebuchet` | Разбитый, обгоревший требушет Ордена | Главная «большая вещь»: город брали осадой | На лугу справа от дороги, видно с неё |
| 4 | `bf_ladders` | Штурмовые лестницы, брошенные на землю | Связывает луг с лестницами у стены | У частокола снаружи и на лугу у стены |
| 5 | `bf_horse_guard` | Павший конь стражи Бальдра | Конница стражи пыталась прорваться | У дороги, ближе к опушке |
| 6 | `bf_horse_order` | Павший конь Ордена | Ордену бой тоже дался дорого | На лугу, на другой стороне дороги |
| 7 | `bf_arrows` | Земля, утыканная стрелами после залпа | Залпы со стены по штурмующим | Перед частоколом и у дороги |
| 8 | `bf_debris_baldr` | Россыпь: разбитые щиты и оружие стражи | Здесь полегла стража | У дороги, у мест с телами |
| 9 | `bf_debris_order` | Россыпь: разбитые щиты и оружие Ордена | Потери Ордена | На лугу у требушета и лестниц |
| 10 | `bf_last_stand` | Последний рубеж: знамя Бальдра и стена щитов | Место последнего боя стражи | Слева от дороги на полпути, видно с неё |
| 11 | `bf_pyre` | Догоревший погребальный костёр | Орден сжёг убитых горожан | На лугу слева от аванпоста |
| 12 | `bf_graves_order` | Ряд свежих могил Ордена | Орден похоронил своих | Справа от аванпоста, у частокола |

Все предметы стоят вне прохода героя, коллизия нужна только у требушета и у
костра. Пиксельные тела я добавлю сам рядом с этими предметами.

## Масштаб (для меня, генератору это не нужно)

Герой ≈ 38 px мира ≈ 1,8 м, значит 1 м ≈ 21 px. В промптах масштаб дан в
«ростах героя» (unit = рост героя).

| Ключ | Размер в ростах | ≈ px мира |
|---|---|---|
| `bf_burnt`, `bf_churned` | 8 × 5 по земле | 300 × 190 |
| `bf_trebuchet` | 5 высота, 6 длина | 230 × 190 |
| `bf_ladders` | 4,5 длина | 170 × 100 |
| `bf_horse_*` | 1,5 длина | 60 × 40 |
| `bf_arrows` | 4 × 2,5 | 150 × 95 |
| `bf_debris_*` | 3 × 2 | 115 × 75 |
| `bf_last_stand` | 2,5 высота знамени, 3,5 ширина | 135 × 110 |
| `bf_pyre` | 4 × 3, высота 1,2 | 150 × 115 |
| `bf_graves_order` | 6 длина | 230 × 110 |

Всё подгоню сам при сборке атласа, поэтому главное — пропорции и детали.
Конь в 1,5 роста — это правда (конь ≈ 2,5 м), генераторы обычно рисуют его
мельче: это поправлю.

## Как генерировать

- **Один раздел — один новый чат и одна картинка.** Предмет занимает почти всю
  картинку.
- Отправить **общий блок** и **блок раздела** подряд, одним сообщением.
- Приложить **три** референса из `reference_map_level/textures/src/hd/refs/`:
  - `outpost_grime_ref.png` — ворота Хольмвика: **по ним уровень грязи,
    износа, тон и детализация**. Главный референс по «мрачности»;
  - `outpost_scale_ref.png` — двор аванпоста с героем: ракурс и масштаб;
  - `battlefield_scene_ref.png` — новый, снимок дороги к аванпосту: **цвет и
    тон луга**, к которому должны подходить края плоских пятен (разделы 1, 2,
    7), и то, как выглядят предметы на лугу.
- Если вышло чисто или ярко — в тот же чат **промпт доработки** (в конце
  файла). Можно дважды.
- Фон прозрачный. Если вышел белый или серый — не страшно, уберу. Главное:
  - вокруг предмета не должно быть земли и травы;
  - у плоских пятен (1, 2, 7) края должны рваться и таять, без прямоугольника.
- Класть в `reference_map_level/textures/src/hd/battlefield/` под именем из
  раздела.

---

## Общий блок

```
Single game asset for a grim dark-fantasy action RPG (Scandinavia, 11th-12th
century), seen from a high top-down 3/4 camera, orthographic (no perspective
distortion), looking down at about 45-50 degrees: vertical parts are seen
from the front, the ground footprint is clearly visible from above.

REFERENCES. Image "grime" (dark stone gatehouse): copy its level of dirt,
weathering, darkness and detail density — this is the most important
reference. Image "scale" (gameplay screenshot of a camp yard): ONLY camera
angle and scale, the small armoured character is 1 unit tall. Image "scene"
(gameplay screenshot of a dirt road across a dull green meadow): the colour
and value of the meadow the object will lie on.

SETTING: the field in front of the gate of a Norse town, a few days after a
brutal assault. The Order of the Dark Sun — a fanatical military order —
besieged and stormed the town. The town guard of the sun god Baldr (white
and gold tabards, round wooden shields painted with a golden sun) and the
townsfolk died here. The Order's emblem is the Dark Sun: a black disc inside
a ring of long jagged rust-red rays, always hand-painted, faded, chipped and
smeared. Baldr's emblem is a simple golden sun disc with straight rays, now
dirty, scratched and splattered.

MOOD: grim, oppressive, cold and wet, the aftermath of real war, not a
skirmish. Everything is broken, burnt, trampled into mud, rained on for
days. Heavy, sad, silent — NOT heroic, NOT epic, NOT cinematic.

WEAR AND DIRT, everywhere and unevenly: thick wet mud caked on everything
that touched the ground, soot and charring, ash, rust, splinters and
fractures, torn and frayed cloth, dried dark blood stains (dark brown, never
bright red), puddle-dark wet patches, trampled straw and grass pressed into
mud, small debris around the base.

IRREGULAR, HAND-MADE: no symmetry, no straight clean lines, no identical
repeated parts, no uniform colour areas — every plank, shaft, shield and rope
is different, bent, cracked or uneven.

COLOUR AND VALUE: low-key and desaturated. About 70% of the image is in dark
values. Near-black wet timber, charcoal, dark mud brown, dull rust, dirty
brass and dirty old gold; the brightest highlight is only a dull grey. No
pure white, no bright colours, no saturated red.

Light: cold overcast, dim, from the top-left; heavy ambient occlusion, deep
shadows inside openings, under objects and where they meet the ground.

Art direction: realistic, heavy, gritty dark-fantasy concept art with the
density of a hand-painted matte painting. NOT cartoon, NOT stylized, NOT
toy-like, NOT a clean 3D render, NOT a mobile-game look, no outlines, no
plastic or smooth surfaces.

Very high detail and crisp: every splinter, fibre, rivet and stain sharply
defined, no blur, no soft smudging, no depth of field. ONE object or one
compact group only, centred, filling about 90% of the image width.
Transparent background (PNG with alpha). No grass carpet around the object,
no cast shadow beyond its own base, no smoke, no fire glow, no living people,
no human bodies, no text, no letters. Not gory: no exposed flesh, no gore.
```

---

## 1. `bf_burnt` — выжженная земля

Файл: `battlefield/bf_burnt.png`. Формат: 1536×1024.

Плоское пятно, лежит на лугу. Таких я поставлю несколько, повёрнутыми и
разного размера, поэтому в нём не должно быть крупных узнаваемых предметов.

```
A large flat patch of burnt meadow ground, seen from above at the 3/4 angle,
lying flat on the ground — a ground decal, about 8 units wide and 5 units
deep. Charred black and dark grey grass stubble, grey-white ash drifts, black
soot, scorched dark brown earth showing through, a few half-burnt sticks and
charred splinters, small cinders and a couple of blackened stones; at the
outer rim the grass is only singed brown and yellow-grey. Irregular, ragged,
blotchy outline with several lobes and holes — NOT round, NOT oval, NOT a
rectangle. The edge must dissolve gradually into full transparency so the
patch blends into a dull green meadow (see the "scene" image). Nothing
sticks up higher than a hand. No fire, no smoke, no embers glowing.
```

## 2. `bf_churned` — изрытая грязь

Файл: `battlefield/bf_churned.png`. Формат: 1536×1024.

Плоское пятно: здесь прошли конница и обоз, потом шёл бой. Тоже ставится
несколько раз.

```
A large flat patch of churned, trampled battlefield mud, seen from above at
the 3/4 angle, lying flat on the ground — a ground decal, about 8 units wide
and 4 units deep. Deep wet dark mud torn up by hundreds of boots and horse
hooves, overlapping hoof prints and two deep wheel ruts filled with black
water, grass crushed and pressed into the mud, a few dark brown dried blood
stains soaking into it, scattered small debris: a snapped arrow shaft, a
torn strip of dirty cloth, a lost leather glove, wood splinters. Irregular,
ragged outline, longer than it is wide, NOT a rectangle. The edge dissolves
gradually into full transparency so it blends into a dull green meadow (see
the "scene" image). Everything is flat, nothing sticks up.
```

## 3. `bf_trebuchet` — разбитый требушет Ордена

Файл: `battlefield/bf_trebuchet.png`. Формат: 1536×1024.

Главная крупная вещь поля. Стража сделала вылазку и подожгла машину, или её
разбил камень со стены. Видно, что машина была огромной.

```
A wrecked siege trebuchet of the Order of the Dark Sun, abandoned on the
battlefield, seen from the side-front at the 3/4 angle. Massive timber A-frame
about 5 units tall and a base frame about 6 units long. The throwing arm is
snapped in two: the long half has crashed down at an angle and its tip rests
in the mud, the sling hangs torn. The counterweight box has burst open,
spilling stones. One side of the frame is badly burnt — charred black, deep
cracks, burnt-through beams sagging — the other side is just wet, near-black,
mud-caked timber with rusted iron bands, bolts and chains. A tattered
oxblood cloth with a faded hand-painted Dark Sun hangs from the frame. Around
the base: a pile of rough round throwing stones, a broken windlass, coiled
burnt rope, scattered planks, a few spent arrows stuck in the beams, a broken
Baldr shield (golden sun, filthy) lying against a wheel. It reads clearly as
a huge war machine that was destroyed in the fight.
```

## 4. `bf_ladders` — брошенные штурмовые лестницы

Файл: `battlefield/bf_ladders.png`. Формат: 1536×1024.

Лестницы, с которыми шли на стену. В арте самой стены лестницы уже стоят,
здесь — те, что сбросили и бросили.

```
A group of three long wooden siege ladders lying abandoned on the ground,
seen from above at the 3/4 angle, about 4.5 units long. Crude ladders made
from two rough poles with lashed and nailed rungs: one lies whole but with
several rungs missing; one is snapped in the middle, its two halves crossed;
one has a burnt, charred end. They overlap at different angles, half sunk in
mud, ropes trailing, a grappling hook with a frayed rope, a few arrows stuck
in the poles, a dented helmet of the Order and a broken spear between them.
Low and flat, nothing stands up higher than half a unit.
```

## 5. `bf_horse_guard` — павший конь стражи Бальдра

Файл: `battlefield/bf_horse_guard.png`. Формат: 1024×1024.

Конница стражи пыталась прорваться к опушке. Тела всадников я ставлю
пиксельные, на картинке только конь.

```
A dead war horse of the Baldr town guard lying on its side on the ground,
seen from above at the 3/4 angle, about 1.5 units long (a real horse next to
a 1-unit-tall man). Heavy dark bay horse, legs folded stiffly, head stretched
out low on the ground, eyes closed. A torn white-and-gold caparison (horse
cloth) with a faded golden sun emblem, filthy with mud and dark dried stains,
a cracked saddle with a broken stirrup, a snapped lance lying across. Two
dark arrow shafts with black fletching stuck in its flank and neck. The
ground under it is wet trampled mud. Sad and heavy, NOT gory: no wounds
visible apart from the arrows, no blood pool, no exposed flesh.
```

## 6. `bf_horse_order` — павший конь Ордена

Файл: `battlefield/bf_horse_order.png`. Формат: 1024×1024.

```
A dead war horse of the Order of the Dark Sun lying on the ground, seen from
above at the 3/4 angle, about 1.5 units long (a real horse next to a
1-unit-tall man). Big near-black horse lying half on its belly, half on its
side, legs bent, head turned down into the mud. Tattered near-black barding
cloth with an oxblood-red border and a faded, smeared hand-painted Dark Sun,
a dark iron chanfron (face plate) gone rusty, a black saddle with a torn
girth. A broken Baldr spear with a white-and-gold pennant stuck into the mud
beside it. Mud caked over its legs and belly. Sad and heavy, NOT gory: no
wounds, no blood pool, no exposed flesh.
```

## 7. `bf_arrows` — земля, утыканная стрелами

Файл: `battlefield/bf_arrows.png`. Формат: 1536×1024.

Здесь Орден шёл к стене под залпами. Плоское пятно с торчащими стрелами.

```
A patch of muddy ground after several volleys of arrows, seen from above at
the 3/4 angle, about 4 units wide and 2.5 units deep. Dozens of arrows stuck
into the ground at slightly different angles, all leaning the same general
way (they came from one direction), denser in the middle and thinning out to
single arrows at the edges; dark grey-brown goose fletching, some fletchings
torn, several snapped shafts, a few lying flat. Among them: a dropped Order
shield studded with arrows like a pincushion, a fallen helmet, trampled
mud, dark wet patches. The arrows are thin and many — it must read as a
killing field, not as a few sticks. The ground patch has a ragged outline
that dissolves into full transparency so it blends into a dull green meadow
(see the "scene" image).
```

## 8. `bf_debris_baldr` — россыпь стражи Бальдра

Файл: `battlefield/bf_debris_baldr.png`. Формат: 1536×1024.

Кучки обломков у мест, где лежат тела стражи. Ставится несколько раз.

```
A compact, low scatter of broken arms and armour of the Baldr town guard
lying on the trampled ground, seen from above at the 3/4 angle, about 3 units
wide and 2 deep. Two or three round wooden shields painted with a golden sun
— one split in half, one with an axe bite, all filthy and chipped; snapped
spear shafts with leaf-shaped heads; a dented open-face helmet with a gilded
brow band gone dull; a broken sword; a torn white-and-gold tabard lying in
the mud; scattered mail rings; a horn; a few spent black-fletched arrows of
the Order stuck in the shields. All lying flat, nothing higher than half a
unit. Outline irregular, the group thins out to single small pieces at the
edges.
```

## 9. `bf_debris_order` — россыпь Ордена

Файл: `battlefield/bf_debris_order.png`. Формат: 1536×1024.

```
A compact, low scatter of broken arms and armour of the Order of the Dark Sun
lying on the trampled ground, seen from above at the 3/4 angle, about 3 units
wide and 2 deep. Two kite-shaped or large round shields painted near-black
with a faded, chipped rust-red Dark Sun — one smashed, one with three arrows
in it; a broken halberd and snapped pike shafts; a blackened iron helm with
a narrow eye slit, dented; a torn near-black surcoat with an oxblood border;
a broken crossbow; a spilled quiver of bolts; a few white-fletched arrows of
the town guard stuck in the ground. All lying flat, nothing higher than half
a unit. Outline irregular, the group thins out to single small pieces at the
edges.
```

## 10. `bf_last_stand` — последний рубеж стражи

Файл: `battlefield/bf_last_stand.png`. Формат: 1536×1024.

Здесь стража держала строй до конца. Знамя Бальдра ещё стоит, его не успели
сорвать. Тела стражников вокруг я поставлю сам.

```
The place of the town guard's last stand, seen from the front at the 3/4
angle, about 3.5 units wide. In the centre a tall Baldr standard still stands,
leaning badly, its pole driven into the mud and braced by a broken spear:
about 2.5 units tall, a long white-and-gold banner with a golden sun disc,
torn to ribbons at the bottom, scorched at one corner, splashed with mud and
dark stains, hanging heavy and wet. Around its base a broken shield wall:
six round sun shields of the guard lying in a rough half circle as they fell
— overlapped, toppled, some split, studded with black-fletched arrows —
broken spears, a dropped sword, a cracked helmet, trampled mud. A few black
Order arrows stuck in the banner pole. It must read as the last place where
men held the line and died, quiet and tragic.
```

## 11. `bf_pyre` — догоревший погребальный костёр

Файл: `battlefield/bf_pyre.png`. Формат: 1536×1024.

Орден свёз убитых горожан и сжёг. Костёр уже догорел. Важно: ни тел, ни
костей — только то, что показывает, что тут сжигали многих.

```
A large burnt-out funeral pyre on the field outside the town, seen from the
front-side at the 3/4 angle, about 4 units long, 3 deep and about 1.2 units
high. A collapsed stack of heavy logs and beams torn from houses, burnt to
black charcoal, cracked and glowing nowhere, deep grey ash spilled around in
a wide ring, charred house doors and furniture legs among the logs. No
bodies or bones are visible — only ash and charred wood, and a few small
personal things fallen at the edge of the ash: a child's wooden toy horse, a
dented copper pot, a burnt shoe, a string of wooden beads, a half-burnt
Baldr sun pendant on a cord. On one side an empty two-wheeled handcart tipped
over, its bed dark-stained. A crooked stake with a ragged Dark Sun cloth
planted next to the pyre. No fire, no flames, no smoke, no glow — cold,
rained-on, days old.
```

## 12. `bf_graves_order` — ряд могил Ордена

Файл: `battlefield/bf_graves_order.png`. Формат: 1536×1024.

Своих Орден похоронил: ряд свежих холмиков. По их числу видно, что штурм
дорого стоил и ему.

```
A row of fresh graves of the Order's fallen soldiers, seen from the front at
the 3/4 angle, about 6 units long, slightly curved and uneven. Seven low
mounds of dark wet freshly dug earth, each a bit different in size, rain
already washing them down. At the head of each mound a crude marker: a
rough stake or two lashed sticks with a scrap of near-black cloth bearing a
smeared hand-painted Dark Sun; on some a dented black helm hung on the stake
or a broken blade driven into the earth. A spade left stuck in the last,
half-finished mound, a pile of loose earth beside it. Mud trodden around,
a few puddles. Austere and grim, no flowers, no stones.
```

---

## Промпт доработки (в тот же чат, если вышло слишком чисто)

```
Good composition — keep the object, its shape, size, camera angle and
transparent background exactly the same. But it is far too clean, too bright
and too neat. Make it much grimmer and more detailed:
- darker overall: push most of the image into deep values, desaturate, no
  bright or clean areas left, gold and white become dirty and dull;
- add heavy weathering everywhere: wet mud caked on the lower half, soot and
  charring, ash, rust, dark dried stains, splinters, cracks, torn cloth;
- break the regularity: nothing straight or symmetrical, every repeated part
  (shield, arrow, plank, mound) different, bent or broken;
- the emblems must look hand-painted, faded, chipped and smeared;
- more fine detail: splinters, fibres, rivets, mail rings, small debris;
- flat ground patches: the outline must be ragged and fade into transparency.
It must look like a battlefield left in cold rain for several days.
```

---

## Что я сделаю, когда картинки будут

1. Соберу атлас `textures/battlefield_hd.png` и `.json`, вырежу фон, подгоню
   размеры к росту героя по таблице выше.
2. Плоские пятна (1, 2, 7) положу в `RouteDecals` под предметы. Каждое пятно
   поставлю по нескольку раз, повёрнутым и разного размера.
3. Крупные вещи расставлю в `tools/holmvik_approach.gd` (мета `approach`) вне
   прохода. Коллизию дам требушету и костру по подножию.
4. Рядом добавлю пиксельные тела (`_body`) и ворон. Затемню рогатки и
   поставлю тёмные воронки `crater_a/b` у стены.
5. Перепеку навмеш, проверю путь от старта и гарнизон, сниму снимки, обновлю
   картинку карты.

---
---

# Партия 11: поле боя во весь луг

2026-12-08. Поле боя было маленьким пятном у дороги. Теперь
`tools/holmvik_approach.gd` (`_bf_layout`) расставляет его по сетке на всю
полосу луга: от мёртвого леса на западе, вдоль городской стены по обе стороны
аванпоста, до открытого луга за углом стены на востоке. Это полоса
x −1250…3800, y 2650…3650.

Что расставлено из того, что уже есть:
- **плоское:** изрытая грязь, грязь с обломками, воронки, поля стрел,
  россыпи, кони и лестницы, повёрнутые и разного размера;
- **груды павших** по 2–5 тел с кровью и брошенным оружием, иногда с воронами;
- **стоящее за коридором:** требушеты, костры, рубежи, могилы, сгоревшие
  шатры, сломанный частокол, рогатки, колья;
- **изрытая земля** между всем этим.

Дорога и проход в воротах свободны.

**Чего не хватает, чтобы читалась бойня, а не просто грязь с мусором:**
- **Горы трупов.** Сейчас павшие — это мелкие пиксельные тела по 2–5 штук.
  Издалека они читаются россыпью, а не горой. Нужны крупные HD-груды, где
  тела лежат друг на друге.
- **Павшие Ордена.** Среди тел есть только стража и горожане, а значит, на
  поле погибла только одна сторона. Нужны одиночные тела в чёрной броне
  Ордена и одиночное тело стражи в том же HD-стиле.
- **Ямы.** Есть только мелкие воронки. Нужны воронка от камня требушета с
  самим камнем, россыпь ям с водой, ров с кольями и братская могила.
- **Вторая большая машина.** Требушет на весь луг один и тот же, повторы
  видны. Нужны сгоревшая осадная башня и опрокинутая метательная машина.
- **Что было после боя.** Орден собирал трофеи, вешал пленных и жёг
  мёртвых. Нужны куча собранного оружия, виселица, большое кострище и
  телега с телами.
- **Земля.** `bf_burnt` пришёл изрытой грязью, а не пеплом. Нужна настоящая
  выжженная земля с пеплом и отдельно грязь, вспаханная копытами, с лужами.

Вороньё рисовать не надо: `immersion.gd` уже сажает живых ворон у тел (мета
`crow_spot`).

## Что нужно (партия 11)

| № | Ключ | Что | Где встанет |
|---|---|---|---|
| 13 | `bf_corpse_pile_s` | Груда 3–4 павших вперемешку | Везде по полю, у дороги |
| 14 | `bf_corpse_pile_l` | Гора трупов: 10+ тел, торчат копья, знамя | 3–4 на всё поле, у стены и на лугу |
| 15 | `bf_corpse_cart` | Телега, гружённая телами под рогожей | У костров и братской могилы |
| 16 | `bf_mass_grave` | Открытая братская могила с телами в саванах | На лугу у мёртвого леса |
| 17 | `bf_crater_big` | Большая воронка, в ней камень требушета | Под стеной и у требушетов |
| 18 | `bf_pits` | Россыпь из 3–5 ям с водой | Везде, вместо однообразных воронок |
| 19 | `bf_trench` | Отрезок осадного рва с кольями и водой | Вдоль стены и поперёк луга |
| 20 | `bf_mud_hooves` | Грязь, вспаханная копытами, с колеями и лужами (плоская) | Главное «дно» поля |
| 21 | `bf_ash` | Выжженная трава и пепел (плоская) | Под кострами и вокруг сгоревшего |
| 22 | `bf_siege_tower` | Рухнувшая сгоревшая осадная башня | 1–2 у стены восточнее аванпоста |
| 23 | `bf_mangonel` | Опрокинутая метательная машина, колёсами вверх | На лугу вместо повторов требушета |
| 24 | `bf_weapons_heap` | Куча собранного оружия и щитов стражи | У аванпоста, у дороги |
| 25 | `bf_pyre_big` | Огромное прогоревшее кострище | 1–2 на лугу |
| 26 | `bf_gibbet` | Виселица Ордена с пустыми петлями | У дороги перед аванпостом, видно с неё |
| 27 | `bf_fallen_order` | Одно тело воина Ордена в чёрной броне | Россыпью по полю, в груды |
| 28 | `bf_fallen_guard` | Одно тело стража Бальдра, тот же HD-стиль | Россыпью по полю, в груды |

## Масштаб (партия 11, для меня)

| Ключ | Размер в ростах | ≈ px мира |
|---|---|---|
| `bf_corpse_pile_s` | 2,5 × 1,5 | 95 × 60 |
| `bf_corpse_pile_l` | 5 × 3, высота 1,3 | 190 × 140 |
| `bf_corpse_cart` | 3 длина | 115 × 80 |
| `bf_mass_grave` | 7 × 4 | 265 × 150 |
| `bf_crater_big` | 4 × 3 | 150 × 115 |
| `bf_pits` | 6 × 4 | 230 × 150 |
| `bf_trench` | 9 × 2,5 | 340 × 95 |
| `bf_mud_hooves`, `bf_ash` | 9 × 5 | 340 × 190 |
| `bf_siege_tower` | 8 длина лёжа, 3 высота | 300 × 190 |
| `bf_mangonel` | 4,5 × 3 | 170 × 115 |
| `bf_weapons_heap` | 3 × 2, высота 1,2 | 115 × 90 |
| `bf_pyre_big` | 6 × 4 | 230 × 150 |
| `bf_gibbet` | 5 ширина, 3 высота | 190 × 130 |
| `bf_fallen_*` | 1 длина | 40 × 25 |

## Как генерировать (партия 11)

- Всё как в партии 10: **один раздел — один новый чат**, общий блок плюс блок
  раздела одним сообщением, те же **три** референса (`outpost_grime_ref`,
  `outpost_scale_ref`, `battlefield_scene_ref`).
- Плюс **четвёртый** референс: `battlefield_scene_ref.png` сейчас показывает
  старое маленькое поле. Его хватит, но лучше приложить
  `refs/battlefield_wide_ref.png` — новый снимок поля во весь луг, я его
  положил.
- Для разделов **с телами (13–16, 27, 28)** после общего блока добавить
  **поправку про тела** (ниже). Она отменяет строку общего блока «no human
  bodies» для этой картинки.
- Плоские (18, 20, 21): края рваные, тают в прозрачность, без
  прямоугольника.
- Класть в `reference_map_level/textures/src/hd/battlefield/` под именем
  ключа.

### Поправка про тела (для 13–16, 27, 28)

```
EXCEPTION for this image only: dead soldiers ARE allowed and are the subject.
They are fully clothed and armoured, lying still, faces hidden — under
helmets, hoods, face-down, or covered by cloaks and shields. NOT gory: no
wounds, no exposed flesh, no severed limbs, no blood pools; only a few dark
brown dried stains on cloth and mud. Sad and heavy, like a war memorial
painting, not horror. The Order of the Dark Sun soldiers wear blackened mail
and plate with oxblood surcoats bearing the faded Dark Sun; the Baldr guard
wear dirty white-and-gold tabards over mail, round shields with a golden
sun; townsfolk militia wear brown wool and leather.
```

---

## 13. `bf_corpse_pile_s` — груда павших

Файл: `battlefield/bf_corpse_pile_s.png`. Формат: 1024×1024. **+ поправка про тела.**

```
A small heap of three or four dead soldiers lying where they fell on top of
each other in the mud, seen from above at the 3/4 angle, about 2.5 units
wide. A Baldr guard in a filthy white-and-gold tabard lies across an Order
soldier in black mail; a third body lies face-down with a cloak over the
head; limbs tangled, a broken spear and a split round shield trapped under
them, a dented helmet rolled aside, arrows stuck in the mud around. Low and
flat, nothing rises higher than half a unit.
```

## 14. `bf_corpse_pile_l` — гора трупов

Файл: `battlefield/bf_corpse_pile_l.png`. Формат: 1536×1024. **+ поправка про тела.**

Главная картинка партии: место, где бой был самым страшным.

```
A large mound of the dead where the fighting was worst, seen from above at
the 3/4 angle, about 5 units wide and 1.3 units high at the top. More than
ten bodies of both sides piled on and against each other: Order soldiers in
blackened mail and oxblood surcoats, Baldr guards in dirty white-and-gold
tabards, a few townsfolk in brown wool. Cloaks and torn banners half cover
the pile. Broken spears and pikes stick out of it at different angles, one
leaning pole still carries a tattered, burnt Baldr banner. Shields of both
sides — round sun-painted ones and tall black Order ones — are wedged into
the heap and lie around its base with helmets, swords, axes and arrows,
all trampled into deep wet mud. It reads from far away as a hill of the
fallen.
```

## 15. `bf_corpse_cart` — телега с телами

Файл: `battlefield/bf_corpse_cart.png`. Формат: 1536×1024. **+ поправка про тела.**

Орден свозит мёртвых к кострам.

```
A crude two-wheeled wooden cart, abandoned and tilted with one shaft resting
in the mud, seen from the side-front at the 3/4 angle, about 3 units long.
It is loaded with dead bodies under a heavy, filthy, mud-stained sackcloth
and a torn oxblood Order cloak; only shapes, a few boots and a mailed arm
show from under the cloth. A broken wheel spoke, ropes tied over the load,
a dropped shovel and a pitchfork leaning against the wheel, a lantern on a
pole, a black Dark Sun pennant hanging limp. No horse.
```

## 16. `bf_mass_grave` — братская могила

Файл: `battlefield/bf_mass_grave.png`. Формат: 1536×1024. **+ поправка про тела.**

```
An open mass grave on the edge of a battlefield, seen from above at the 3/4
angle, about 7 units long and 4 wide. A long rough pit dug in dark wet earth
with uneven crumbling edges and a big heap of excavated clay and mud along
one side. Inside, a row of bodies wrapped in grey and brown shrouds and old
cloaks, tied with rope, laid side by side, some still uncovered with only
boots visible; a puddle of rainwater at one end. Shovels and a pick stuck in
the heap, a pile of round Baldr shields thrown in at one end, a crude
wooden marker cross pole with a torn white-gold rag. Mostly flat, nothing
rises higher than 1 unit.
```

## 17. `bf_crater_big` — воронка от камня требушета

Файл: `battlefield/bf_crater_big.png`. Формат: 1536×1024.

```
A deep impact crater in a muddy field where a huge trebuchet stone landed,
seen from above at the 3/4 angle, about 4 units wide. Ragged torn edge of
grass sods and clay thrown outward in clumps, dark wet mud walls, muddy
rainwater pooled at the bottom, and the cracked round boulder half buried in
it. Splintered planks, a crushed shield and arrows around the rim. The
outer edge of the thrown-out earth breaks into irregular clumps and fades
into transparency, no rectangle.
```

## 18. `bf_pits` — ямы с водой

Файл: `battlefield/bf_pits.png`. Формат: 1536×1024. Плоская.

```
A patch of battlefield ground pitted with four or five small shell-like
pits of different sizes, seen from above at the 3/4 angle, about 6 by 4
units. Each pit has a raw clay rim and dark muddy rainwater inside, some
with a broken stake or a sunken helmet in them; the ground between is
churned mud with hoof prints and trampled grass. Flat. The outline is
ragged and fades into transparency, no rectangle.
```

## 19. `bf_trench` — осадный ров

Файл: `battlefield/bf_trench.png`. Формат: 1536×1024.

```
A straight-ish segment of a siege trench dug by the attackers, seen from
above at the 3/4 angle, about 9 units long and 2.5 wide, running
diagonally across the image. Muddy clay walls partly collapsed, brown
rainwater at the bottom, broken wicker revetment along one side. A row of
sharpened wooden stakes leans out of the far bank, several snapped. Spoil
heaps of clay along the edge, a dropped shovel, a broken wicker shield and
a few arrows. Both ends of the trench and the spoil heaps fade into
transparency, no rectangle.
```

## 20. `bf_mud_hooves` — грязь, вспаханная копытами

Файл: `battlefield/bf_mud_hooves.png`. Формат: 1536×1024. Плоская.

«Дно» поля: на нём лежит всё остальное. Должно повторяться незаметно.

```
A large flat patch of battlefield ground churned by cavalry, seen from above
at the 3/4 angle, about 9 by 5 units. Deep dark mud full of overlapping
hoof prints, two curving wheel ruts filled with brown rainwater, small
muddy puddles reflecting a grey sky, trampled flattened grass pressed into
the mud near the edges, a few scattered arrows and a lost horseshoe. No big
objects, nothing that catches the eye — even, repeatable texture. The
outline is very ragged: mud breaks into islands of trampled grass and fades
into transparency, no rectangle.
```

## 21. `bf_ash` — выжженная земля

Файл: `battlefield/bf_ash.png`. Формат: 1536×1024. Плоская.

Это повтор раздела 1: в партии 10 вместо пепла пришла грязь.

```
A large flat patch of burnt meadow, seen from above at the 3/4 angle, about
9 by 5 units. Grass burnt to short black stubble and grey-white ash, darker
charred streaks where the fire ran with the wind, a few half-burnt tussocks
of yellow-brown grass at the edges, scattered charred sticks and a
blackened shield boss. Dry, dusty and grey, NOT muddy and NOT wet — clearly
different from mud. The outline is very ragged: the burnt area ends in
irregular tongues of scorched yellow grass and fades into transparency, no
rectangle.
```

## 22. `bf_siege_tower` — рухнувшая осадная башня

Файл: `battlefield/bf_siege_tower.png`. Формат: 1536×1024.

```
A wooden siege tower of the Order that burned and collapsed sideways before
it reached the wall, seen from the side-front at the 3/4 angle, lying about
8 units long, its highest broken part about 3 units above the ground. The
heavy timber frame is charred black and broken into sections, floors caved
in, the hide-covered front panels burnt through in holes, one huge wheel
still on its axle, another lying flat. Ladders inside the frame snapped,
iron bands and nails twisted, a scorched Dark Sun banner caught in the
beams. Planks, ash and charred beams scattered around the base in the mud.
No smoke, no flames, cold and wet after rain.
```

## 23. `bf_mangonel` — опрокинутая метательная машина

Файл: `battlefield/bf_mangonel.png`. Формат: 1536×1024.

```
A smaller wheeled stone-throwing machine (a mangonel / torsion catapult) of
the Order, overturned on its side in the mud, seen from above at the 3/4
angle, about 4.5 units long. Two wheels in the air, one broken, the
throwing arm snapped, the twisted rope bundle torn and hanging, the bucket
spilled, a few round throwing stones rolled away. Dark wet timber with
rusted iron fittings, one corner charred. A dead-straight Order pavise
shield lies crushed under it. It must look clearly different from a
trebuchet: low, compact, on wheels.
```

## 24. `bf_weapons_heap` — куча собранного оружия

Файл: `battlefield/bf_weapons_heap.png`. Формат: 1024×1024.

Орден собрал трофеи и оружие стражи.

```
A heap of weapons and armour collected from the dead and thrown together by
the victors, seen from the side-front at the 3/4 angle, about 3 units wide
and 1.2 units high. Dozens of round wooden shields painted with a golden
Baldr sun — split, dirty, scratched — spears and broken pikes, swords and
axes, dented helmets, a mail shirt, torn white-and-gold tabards, all in a
messy pile on wet mud. A black Order spear with a Dark Sun pennant is
stuck upright into the top of the pile as a mark of victory.
```

## 25. `bf_pyre_big` — большое кострище

Файл: `battlefield/bf_pyre_big.png`. Формат: 1536×1024.

```
The burnt-out remains of a huge funeral pyre on a battlefield, seen from
above at the 3/4 angle, about 6 by 4 units. A wide low mound of grey-white
ash and black charcoal, half-burnt logs and charred beams sticking out at
angles, the stumps of four thick blackened corner stakes, blackened helmets
and shield bosses in the ash, no recognisable bodies. Rain has turned the
outer ash into grey sludge running into the surrounding scorched mud. Cold,
no embers, no smoke, no glow. The scorched ground at the outer edge fades
into transparency.
```

## 26. `bf_gibbet` — виселица Ордена

Файл: `battlefield/bf_gibbet.png`. Формат: 1536×1024.

Орден казнил пленных у дороги, чтобы видела подмога.

```
A crude long gallows built by the Order of the Dark Sun by the roadside,
seen from the side-front at the 3/4 angle, about 5 units wide and 3 units
tall. Two rough tree-trunk posts and a long crossbeam with braces, five
frayed empty nooses hanging from the beam at different lengths, one cut
rope lying on the ground. A ragged oxblood banner with a faded Dark Sun is
nailed to one post, a wooden plank with a crude painted Dark Sun is nailed
to the other. Under the beam: an overturned bench, a broken stool, an
abandoned helmet and a Baldr shield with the sun hacked away. Mud,
trampled grass, dark stains. No bodies on the ropes, no people.
```

## 27. `bf_fallen_order` — павший воин Ордена

Файл: `battlefield/bf_fallen_order.png`. Формат: 1024×1024. **+ поправка про тела.**

```
One dead soldier of the Order of the Dark Sun lying on his back in the mud,
seen from above at the 3/4 angle, about 1 unit long. Blackened mail and
dented plate, a torn oxblood surcoat with a faded Dark Sun, a closed black
helmet hiding the face, one arm thrown out, his sword dropped beside his
hand, a tall black shield half under him, two arrows stuck in the shield.
Flat on the ground, nothing rises above a third of a unit.
```

## 28. `bf_fallen_guard` — павший страж Бальдра

Файл: `battlefield/bf_fallen_guard.png`. Формат: 1024×1024. **+ поправка про тела.**

```
One dead guard of the Baldr town watch lying face-down in the mud, seen
from above at the 3/4 angle, about 1 unit long. Mail shirt under a filthy
white-and-gold tabard with a faded golden sun, a dented open helmet with
the face turned away into the mud, a brown cloak twisted around the legs,
a broken spear under the body, a round shield with a golden sun lying a
step away. Flat on the ground, nothing rises above a third of a unit.
```

---

## Что я сделаю с партией 11

1. Допишу ключи в `tools/battlefield_hd.gd`. Плоские (`bf_pits`,
   `bf_mud_hooves`, `bf_ash`) — в `FLAT`, у них растворяется весь край.
   Пересоберу атлас, нормали.
2. В `holmvik_approach.gd`:
   - `bf_mud_hooves` и `bf_ash` станут «дном» сетки вместо `bf_burnt`;
   - груды и одиночные HD-тела заменят мелкие пиксельные груды вдали от
     дороги;
   - большое — башня, метательная машина, гора трупов, братская могила,
     кострище, ров — пойдёт в BF_STAND, за коридор, с коллизией по подножию;
   - виселицу поставлю у дороги перед аванпостом, вне прохода.
3. Цепочка approach → navmesh → cull → place_order → картинка карты, снимки.
