# Пригород Хольмвика — промпты, партия 1: свой арт пригорода

## Зачем эта партия

Блокаут пригорода одобрен. Пока он собран из арта Хольмвика, и по кадрам
видно, чего не хватает:

1. **Горы и ущелье** сложены из одного и того же мшистого валуна. Камни
   повторяются, а мох на голых горных скалах неуместен.
2. **Лес** везде из одних елей. В горах, на болоте и на опушках нет ни сосен,
   ни можжевельника.
3. **Мельница** — это дом ремесленника на берегу, колеса нет. Мельничный ручей
   есть, а мельницы на нём нет.
4. **Каменоломня** обставлена портовым краном и осадными камнями из города.
5. **Гать** на болоте — просто полоса грязи, брёвен нет.
6. **Топь** — одна мокрая грязь, нет ни мха, ни кочек.

Дома, заборы, телеги, лагерь Ордена, пост, святилища остаются из Хольмвика:
это тот же мир, их стиль принят.

## Как генерировать

- **Один предмет или один лист — один новый чат.**
- К каждому чату приложи две картинки:
  - **образец стиля**:
    - для мельницы и подъёмника —
      `reference_map_level/textures/src/hd/refs/holmvik_buildings_style_ref.webp`
      (постройки партии 5 Хольмвика);
    - для листов (камни, деревья, каменоломня, гать) —
      `outskirts_level/textures/src/refs/outskirts_nature_style_ref.png`
      (уже принятые ели, сухое дерево, валуны, бревно, пень, телега, навес).
      Этот лист — только стиль, масштаб предметов на нём не важен;
  - **ракурс и масштаб** — `outskirts_level/textures/src/refs/outskirts_scale_ref.png`
    (кадр из пригорода: герой, дом, мост через ручей).
- Для земли (последний пункт) образец другой — указан в его блоке.
- Запрос = **общий блок** (ниже, по-английски) + **блок предмета**.
- **Скачивай оригинал файлом** (кнопка скачивания), а не скриншот из чата:
  картинки в чате сжаты и мылятся в игре.
- Имена и папка: `outskirts_level/textures/src/outskirts_v1/<имя>.png`, имена — из
  таблицы ниже.
- Повороты в этой партии не нужны: всё рисуется одним видом.

### Фразы-исправления (дописать в том же чате)

- Вышло чисто, тепло, «игрушечно»:
  `Too clean, too warm and toy-like. Match the attached style sheet exactly:
  darker, colder, dirtier, heavier weathering, rougher irregular shapes, muted
  grey-brown palette, no orange or reddish wood.`
- Появилась земля, трава или тень под предметом:
  `Same objects on a fully transparent background, no ground, no grass patch,
  no shadow on the ground.`
- В листе предметы касаются друг друга:
  `Redraw the same objects in the same order, but with a wide empty gap around
  every object: no object may touch or overlap another.`
- В листе не то число предметов или другой порядок:
  `I need exactly N separate objects, in this order, left to right, top to
  bottom: ...` (N и список — из блока листа).
- На мельнице или подъёмнике появились бочки, мешки, ящики вокруг:
  `Remove every loose object around it: no barrels, crates, sacks or
  firewood. Only the structure itself.`
- Камни снова во мху:
  `Too much moss. These are bare high-mountain rocks: grey granite with pale
  lichen spots, dark moss only deep in shaded cracks.`
- Сосны рыжие:
  `The pine bark must be grey-brown and flaky, only slightly warmer near the
  top. No orange bark.`

## Общий блок (вставлять в каждый запрос, кроме земли)

```
Game asset for a grim dark-fantasy action RPG. MATCH THE ATTACHED STYLE
SHEET EXACTLY in rendering style, materials, level of detail, colour palette
and lighting: it must look like part of the same set. Use the attached game
screenshot only for the camera angle and scale.
Camera: high top-down 3/4 view, orthographic (no perspective distortion),
looking down at about 45-50 degrees, like the attached screenshot: the front
faces the viewer and the tops are clearly visible from above. Anything
standing on the ground has its base on a straight horizontal line.
Style: grim, realistic dark-fantasy concept art, painterly but NOT cartoon,
NOT stylized, NOT toy-like, NOT a mobile-game look. Rough, irregular,
hand-made shapes, heavy weathering: rain streaks, mud splashed low, soot,
lichen; moss only in shaded joints and cracks. Realistic proportions.
Palette: cold and desaturated - near-black and grey-brown weathered timber,
ash-grey and dark blue-grey stone, dark green conifers, olive-brown grass.
Small accents only: pale split wood or freshly cut stone where something was
broken or worked, dull rusted iron. NO orange or reddish wood, NO warm golden
light.
Light: overcast, dim, from the top-left; soft shadows only on the object
itself.
Setting: the countryside around a Norse trading town, 11th-12th century:
farms, a mill stream, a mountain quarry, a bog, spruce and pine forest,
granite mountains.
Story: a fanatical order sacked the town and the countryside a few days ago;
the people fled or were killed. Things are solid but freshly abandoned or
damaged - not old ruins.
Output: transparent background (PNG with alpha), everything fully in frame
with a margin, no ground plane, no grass patch or soil around the base, no
cast shadow on the ground, no people, no animals, no corpses, no text, no
glow or magic effects.
Scale: the hero in the screenshot is 1 unit tall; doors are about 1.3 units
tall.
```

## Блок листа (добавлять к листам, после общего блока)

```
This is a SHEET of N separate objects for a game atlas. Arrange them in R
rows, exactly in the order listed, left to right, top to bottom. Leave a wide
empty gap around every object (at least a tenth of the image width): no
object may touch or overlap another. All objects in the same camera view, the
same light and the same scale relative to each other, as given in hero
heights.
```
(N и R — из заголовка листа.)

---

## Что генерируем

Размеры — в ростах героя (герой ≈ 45 px в игре).

| Имя файла | Что это | Размер | Вид | Где и сколько на карте |
|---|---|---|---|---|
| `kvernhus.png` | мельница-кверн над ручьём | ширина 3, карниз 2 | спереди | 1, на ручье у брода, рядом с домом мельника |
| `quarry_derrick.png` | подъёмник каменоломни | ширина 4, высота 5 | спереди | 1, над выработкой вместо портового крана |
| `quarry_props.png` | лист: 8 вещей каменоломни | 1–2,5 | спереди | каменоломня, по 1–3 каждой |
| `mountain_rocks.png` | лист: 9 горных камней | 1–3 | спереди | горы и ущелье, сотни (вместо одного валуна) |
| `northern_trees.png` | лист: 6 сосен и можжевельник | 1,5–7 | спереди | горы, болото, опушки, вперемешку с елями |
| `gati.png` | лист: 6 кусков бревенчатой гати | 3–4 в длину | сверху 3/4, лёжа | вся гать болота, десятки кусков |
| `ground_bog_moss.png` | земля: моховая топь | плитка | строго сверху | вся открытая топь |

### kvernhus — мельница-кверн над ручьём

Так мололи зерно на каждом норвежском хуторе: маленький сруб на сваях прямо
над ручьём, под ним горизонтальное колесо, вода подаётся жёлобом. Колесо
лежит под домиком, поэтому его видно сверху при нашем ракурсе (обычное
вертикальное колесо на боковой стене при нашем ракурсе видно только ребром).
Дом ремесленника рядом остаётся домом мельника.

```
A small Norse horizontal-wheel water mill (a kvernhus, as on every Norwegian
farm stream): a tiny log hut standing on six stout wooden posts set on flat
stones, directly OVER a narrow stream. The stream runs from the top of the
image to the bottom, under the hut - draw the posts and the dark gap under
the hut, but NOT the water itself. A long open wooden chute (a hollowed log
on two trestles) comes from behind the hut, from the top of the image
(upstream), and slopes down under the hut's floor, where a small horizontal
paddle wheel on a vertical shaft is visible between the posts. A steep roof
of turf over birch bark, a low plank door in the front wall, a single wide
plank from the door down to the bank. The chute is empty and dry: the miller
closed the sluice before fleeing.
Damage: the door torn open and hanging on one hinge, one chute trestle
knocked sideways so the chute sags, a few turf blocks torn off the roof.
Width about 3 hero heights (the posts span about 2.5); the eaves about
2 hero heights above the base of the posts. Front view only.
```

### quarry_derrick — подъёмник каменоломни

```
A timber shear-legs hoist of a medieval mountain quarry: two tall rough logs
lashed together at the top into an A-frame about 5 hero heights tall,
leaning slightly forward over the pit; a third log braces it from behind,
its foot held down by a heap of heavy stones; at the foot of the frame a big
wooden hand windlass - a horizontal log drum with four spoke handles between
two posts; a thick hemp rope from the drum over the top and down to an iron
hook with a chain sling.
Damage: the rope cut, its end hanging loose and coiled at the foot, one
windlass handle snapped off, fresh pale splinters on the break.
Width about 4 hero heights at the base; the top about 5 hero heights above
the ground. Front view only.
```

### quarry_props — лист каменоломни (N = 8, R = 2)

В горах Норвегии в XI–XII веке ломали жерновой камень и мыльный камень —
отсюда жернова.

```
Objects, in this order:
Row 1:
1. An unfinished millstone still attached to the rock: a round disc half
   carved out of a low grey mica-schist boulder, deep chisel grooves around
   it. About 1.5 hero heights wide.
2. Three finished millstones (round stone discs with a square hole in the
   centre) leaning against each other on a timber skid. About 1.5 wide.
3. A heavy wooden sledge on two runners, loaded with one rough rectangular
   stone block, a drag rope lying in front. About 2 wide.
4. A stack of six rough-dressed stone blocks in two layers. About 2 wide,
   1 tall.
Row 2:
5. A big rough boulder with a straight row of iron wedges driven into a
   fresh split line, pale fresh stone showing in the crack. About 1.8 wide.
6. A simple wooden tool rack - two posts and a crossbar - with quarry tools
   hanging: two picks, a sledgehammer, a bundle of iron wedges; a crowbar
   leaning against it. About 1.5 wide, 1.3 tall.
7. A low heap of pale grey stone chips and gravel with a broken wicker
   basket half buried in it. About 1.8 wide, 0.4 tall.
8. Two long debarked logs lying parallel as a slide for blocks, darkened
   with grease, with three short wooden rollers across them. About 2.5 long.
```

### mountain_rocks — лист горных камней (N = 9, R = 3)

```
Bare high-mountain rocks: grey granite and dark gneiss, sharp frost-broken
edges, pale grey-green lichen spots, dark moss ONLY deep in shaded cracks -
clearly less moss than the mossy boulders on the attached sheet. A few thin
grass blades touching the base are allowed, but no ground patch.
Objects, in this order:
Row 1:
1. A big rounded granite boulder. About 2.5 hero heights wide, 1.8 tall.
2. An angular, blocky boulder with sharp edges. About 2.2 wide, 1.5 tall.
3. A long low slab of rock, half sunk. About 3 wide, 0.8 tall.
Row 2:
4. A boulder split in two by frost, a narrow gap between the halves.
   About 2.5 wide, 1.5 tall.
5. A tall narrow standing crag. About 1.3 wide, 3 tall.
6. Two medium rocks leaning against each other. About 2 wide, 1.2 tall.
Row 3:
7. A fan of loose sharp scree, stones from fist to head size. About 3 wide,
   low.
8. A smaller scree patch with two bigger stones in it. About 2 wide, low.
9. A cluster of six small stones. About 1.2 wide, low.
```

### northern_trees — лист: сосны и можжевельник (N = 6, R = 2)

```
Northern trees to mix with the dark spruces on the attached sheet. Roots
visible at the base, no ground patch.
Objects, in this order:
Row 1:
1. A tall old Scots pine: a long straight trunk with grey-brown flaky bark
   (only slightly warmer near the top, NOT orange), bare of branches for the
   lower two thirds, a high, flat, irregular crown of dark blue-green needle
   clusters. About 7 hero heights tall.
2. A second tall Scots pine with a crooked trunk and one broken dead branch.
   About 6.5 tall.
3. A wind-bent mountain pine growing out of a rock crack: a twisted leaning
   trunk, a flag-shaped crown blown to one side. About 4 tall.
Row 2:
4. A stunted bog pine: thin, sparse, half of the lower branches dead and
   grey. About 2.5 tall.
5. A second stunted bog pine, crooked, almost bare. About 2 tall.
6. A dense dark juniper bush, irregular and upright. About 1.5 tall,
   1.2 wide.
```

### gati — лист бревенчатой гати (N = 6, R = 2)

Это настил, который лежит на земле: в игре куски кладутся вдоль тропы через
топь и поворачиваются по её изгибам.

```
Pieces of a corduroy causeway (a "gati") across a bog, lying flat on the
ground, seen from the same high 3/4 camera. The way runs LEFT-RIGHT in every
piece: short split logs are laid side by side ACROSS the way, two long thin
poles run along both edges and hold them down with wooden pegs. The wood is
dark, wet and muddy.
Objects, in this order:
Row 1:
1. A straight piece, about 4 hero heights long and 1.6 wide (across).
2. A straight piece, older: two logs missing, one log sunk, dark mud
   showing in the gaps. About 4 long.
3. A broken piece: logs snapped and tilted in the middle, a gap of dark mud
   across the way. About 4 long.
Row 2:
4. An end piece sinking into the bog: the last logs tilt down and disappear
   into dark mud. About 3 long.
5. Four loose logs scattered and half sunk, as if torn off the causeway.
   About 3 wide.
6. A short raised log bridge on stakes over a channel: two pairs of stakes,
   logs across the way, a pole rail on one side. About 3 long.
```

### ground_bog_moss — земля: моховая топь (плитка)

Образец стиля — земля Хольмвика: приложи
`reference_map_level/textures/src/hd/ground_swamp.png` и
`reference_map_level/textures/src/hd/ground_forest_floor.png`. Общий блок не
нужен — у земли другой ракурс, запрос целиком такой:

```
Seamless tileable ground texture, square, viewed straight from above (NOT a
3/4 view). Match the attached ground textures in rendering style and level
of detail. A northern bog surface: low sphagnum moss hummocks in muted olive,
dull ochre-green and rusty-brown, dark wet peat between them, a few
cotton-grass tufts and thin cranberry stems, tiny dark puddles. Cold,
desaturated palette, overcast light, no strong shadows, no objects bigger
than a fist, even density over the whole tile, the edges must wrap
seamlessly. Fill the whole square, no transparent areas, no frame.
```

---

## Что я сделаю, когда пришлёшь

1. Свой инструмент `tools/outskirts_art.gd`:
   - режет листы по прозрачности, по порядку из блоков; если число предметов
     не сойдётся, откажется, а не будет угадывать;
   - чистит кайму, печёт каждый предмет в мировой размер (2–2,5 текселя на px)
     и подводит тон под принятые атласы;
   - собирает атлас `outskirts_level/textures/outskirts_art1.res` с подножиями
     для коллизии.
2. Расстановка в `tools/outskirts_blockout.gd`:
   - мельница — на ручье выше моста, рядом с домом мельника, сваи на берегах;
   - подъёмник и вещи каменоломни — вместо портового крана и осадных камней;
   - горные камни — в скальный массив и ущелье вместо одного валуна, разной
     величины, с осыпями у подножий;
   - сосны — в горы и на болото, можжевельник — на опушки, вперемешку с елями;
   - гать — кусками вдоль всей тропы через топь, с провалами и концами в
     трясине;
   - моховая топь — в шейдер земли пригорода (своя копия), на открытую топь.
3. Перепеку навмеш, прогоню героя по маршруту, сниму кадры всей карты,
   проверю по правилам и дам проверить отдельному агенту, потом покажу.
