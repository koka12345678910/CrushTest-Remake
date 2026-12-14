# Пригород Хольмвика — промпты, партия 2: нагорье

## Зачем эта партия

Над пригородом появляется нагорье. Туда ведёт выход из ущелья. Всё нагорье
стоит на террасах: на нём крепость, занятая Орденом, озеро в скалах с
причалами, круг стоячих камней и водопад, из которого начинается мельничный
ручей.

Для этого нужны:
1. **Набор обрывов.** Сейчас у меня одна полоса обрыва, а террасы собираются
   из кусков: прямой участок, углы, окончания.
2. **Крепость** — стены, башни, ворота, главный зал.
3. **Озеро** — причалы и лодочный сарай. Лодки уже есть из Хольмвика.
4. **Водопад** — струя, пена, пороги. Движение воды сделаю шейдером, а
   картинка даёт рисунок воды.
5. **Круг камней.**
6. **Земля нагорья** — три плитки.

Кости гиганта в партию не вошли: жду твоего решения, оставляем их или нет.

**Допущение по крепости (поправь, если не так).** Это старая королевская
каменная крепость. Она давно наполовину заброшена: часть внешней стены
рухнула ещё годы назад. Орден её занял и залатал деревом, на стенах его
знамёна. Поэтому здесь, в отличие от города, старость допустима: мох в швах
и трава на гребнях стен. Свежие следы оставил только Орден.

## Как генерировать

Всё как в партии 1 (`ART_PROMPTS_OUTSKIRTS_1.md`):
- запрос = **общий блок** из партии 1 + блок предмета, у листов ещё
  **блок листа**;
- скачивай оригиналы файлами, клади в `outskirts_level/textures/src/outskirts_v2/`;
- фразы-исправления — тоже из партии 1.

**Главное отличие: наборы делаются в одном чате.** Обрывы, стены крепости,
башни и водопад — это детали, которые должны стыковаться. Поэтому каждый набор
делай в **одном чате**, кусок за куском, по порядку, как в нём написано. Тогда
камень, кладка и цвет останутся одинаковыми во всех кусках.

Референсы к каждому чату:

| Набор | Образец стиля | Ракурс и масштаб |
|---|---|---|
| обрывы | `reference_map_level/textures/src/hd/cliff_ledge.png` | `outskirts_level/textures/src/refs/outskirts_scale_ref.png` |
| крепость, лодочный сарай | `reference_map_level/textures/src/hd/refs/holmvik_buildings_style_ref.webp` | `reference_map_level/textures/src/hd/refs/holmvik_style_v6_ref.png` (каменные стены и дома города рядом с героем) |
| причалы, водопад, круг камней | `outskirts_level/textures/src/refs/outskirts_nature_style_ref.png` | `outskirts_level/textures/src/refs/outskirts_scale_ref.png` |
| земля | `reference_map_level/textures/src/hd/ground_stony.png` и `ground_forest_floor.png` | не нужен |

Дополнительные фразы-исправления:
- Кусок не стыкуется с предыдущим:
  `It must join the previous piece seamlessly: same rock (or masonry), same
  height of the face, same top edge line, same colours. The cut edges are
  straight vertical cuts.`
- Нарисовал воду там, где её не просили:
  `Do not draw any water here, only the rock (or wood). The water is added
  separately in the game.`

---

## Что генерируем

Размеры — в ростах героя (герой ≈ 45 px в игре).

| Файл | Что это | Размер | Чат |
|---|---|---|---|
| `cliff_low.png` | прямой обрыв, низкий | 8 × 2 | обрывы, 1 |
| `cliff_high.png` | прямой обрыв, высокий | 8 × 4 | обрывы, 2 |
| `cliff_side.png` | боковая стенка террасы | глубина 6, высота 4 | обрывы, 3 |
| `cliff_corner_out.png` | внешний угол | 5 × 4 | обрывы, 4 |
| `cliff_corner_in.png` | внутренний угол | 5 × 4 | обрывы, 5 |
| `cliff_end.png` | окончание, обрыв сходит в землю | 6 × 0–4 | обрывы, 6 |
| `cliff_water.png` | обрыв к воде | 8 × 3 | обрывы, 7 |
| `cliff_fall.png` | высокий обрыв с промоиной под водопад | 8 × 6 | обрывы, 8 |
| `fort_wall.png` + `_side` | стена крепости, прямая | 6 × 3 | крепость, 1–2 |
| `fort_wall_corner.png` | угол стены | 3 × 3 | крепость, 3 |
| `fort_wall_breach.png` | пролом в стене с завалом | 6 × 3 | крепость, 4 |
| `fort_tower.png` | башня целая | 3,5 × 7 | крепость, 5 |
| `fort_tower_ruined.png` | башня полуразрушенная | 3,5 × 4–5 | крепость, 6 |
| `fort_gate.png` | надвратная башня с лестницей | 7 × 6 | крепость, 7 |
| `fort_hall.png` + `_side` | главный зал | 12 × 4 | свой чат |
| `naust.png` | лодочный сарай | 4 × 2 | свой чат |
| `piers.png` | лист: 6 кусков причала | 1–5 | свой чат |
| `waterfall_stream.png` | струя водопада | 2,5 × 6 | водопад, 1 |
| `waterfall_foam.png` | пенная чаша у подножия | 5 × 2,5 | водопад, 2 |
| `rapids.png` | пороги на ручье | 5 × 2 | водопад, 3 |
| `stone_circle.png` | лист: 8 стоячих камней и плита | 1–2,5 | свой чат |
| `ground_heath.png` | горная пустошь | плитка | свой чат |
| `ground_rock_slab.png` | гранитные плиты | плитка | свой чат |
| `ground_old_paving.png` | старые плиты двора крепости | плитка | свой чат |

---

## Обрывы — один чат, 8 запросов по порядку

Как это устроено в игре: верх террасы — дальше от зрителя (выше на
картинке), низ — ближе. Камера смотрит сверху под 45–50°, поэтому лицевую
стену обрыва, обращённую к зрителю, видно хорошо. Боковую стенку видно
сильно сжатой, а заднюю почти не видно — от неё на картинке остаётся только
кромка.

### 1. cliff_low — прямой низкий обрыв
Общий блок, затем:
```
A straight piece of a rock terrace edge for a tileable cliff kit. Match the
attached cliff exactly in rock type and rendering: grey granite, blocky
frost-cracked ledges, a ragged rim of heath and wiry grass with hanging
roots along the top edge, pale lichen; moss only in shaded cracks. The cliff
face looks straight at the viewer; the upper terrace is behind it (above in
the image), the lower ground in front. Draw ONLY the rock face and its top
rim: no ground in front of it, no terrace surface behind the rim.
The left and right ends are clean straight vertical cuts so that copies
placed side by side join seamlessly. A few fallen stones lie at the foot
against the face (part of the piece).
Length about 8 hero heights, height of the face about 2 hero heights.
```

### 2. cliff_high — прямой высокий обрыв
```
Same cliff kit, same rock, same rim, same colours. A straight piece that is
twice as high: the face about 4 hero heights high, length about 8 hero
heights; one or two narrow ledges with tufts of grass across the face. Ends
are clean straight vertical cuts. Only the face and the rim, no ground.
```

### 3. cliff_side — боковая стенка
```
Same cliff kit. Now the side wall of a terrace: the cliff runs AWAY from the
viewer, from the bottom of the image towards the top, and its face looks to
the RIGHT. With our high top-down camera the face is seen at a steep angle,
strongly foreshortened: a narrow band of rock running up the image, with
the top rim on its left edge. Its height drops visually as it goes back.
Depth about 6 hero heights (along the image), face height about 4 hero
heights. The bottom end is a clean cut that joins the front cliff pieces.
Only the rock face and its rim, no ground. (The left-facing version will be
a mirror in the game.)
```

### 4. cliff_corner_out — внешний угол
```
Same cliff kit. An OUTER corner of a terrace: the front face (looking at the
viewer, height about 4 hero heights) turns at a rounded, broken rock
corner into the side wall that runs back, away from the viewer, on the RIGHT.
The left end of the front face is a clean vertical cut that joins the
straight pieces; the side wall ends with a clean cut at the back. Front
width about 5 hero heights. Only the rock and its rim, no ground.
```

### 5. cliff_corner_in — внутренний угол
```
Same cliff kit. An INNER corner: the front face (looking at the viewer,
about 4 hero heights high) meets a side wall that comes TOWARDS the viewer
from the right, so the terrace edge makes a notch into the high ground. The
left end of the front face and the front end of the side wall are clean
cuts. Width about 5 hero heights. Only the rock and its rim, no ground.
```

### 6. cliff_end — окончание обрыва
```
Same cliff kit. The END of a cliff, where a path climbs up beside it: the
face starts at the left at full height (about 4 hero heights, a clean
vertical cut there) and goes down to the right in broken steps and boulders
until it merges into the ground at zero height. Length about 6 hero heights.
Only the rock and its rim, no ground.
```

### 7. cliff_water — обрыв к воде
```
Same cliff kit. A straight cliff standing in water: the face about 3 hero
heights high, length about 8. The lowest part of the face is dark and wet,
with a slimy dark-green line where the water level is, and rounded
water-worn rock at the foot. Do NOT draw the water - the face simply ends at
its bottom edge. Ends are clean vertical cuts. Only the rock and its rim.
```

### 8. cliff_fall — обрыв под водопад
```
Same cliff kit. A high cliff, about 6 hero heights, length about 8, with a
deep notch worn into the top rim in the middle, where a stream pours over:
the rock inside the notch and below it is dark, wet, smooth and polished by
water, with wet moss on both sides. Do NOT draw the water - it is added
separately in the game. Ends are clean vertical cuts. Only the rock and its
rim.
```

---

## Крепость — один чат, 7 запросов по порядку

### 1. fort_wall — прямая стена
Общий блок, затем:
```
A straight segment of the outer wall of an old Norse royal stone fortress
of the 12th century, standing on a mountain crag: thick wall of rough,
roughly coursed grey fieldstone with lime mortar, a wall-walk on top behind
a low parapet with simple square merlons, a timber hoarding (a roofed wooden
gallery) running along part of the top. The fortress is old and was half
abandoned for years: grass and small ferns on the wall top, moss in the
joints, a few stones fallen from the parapet. A fanatical order has now
taken it: a fresh patch of new pale timber boards nailed over one gap, a
torn black-and-dark-red banner hanging from the hoarding.
The wall faces the viewer; the left and right ends are clean straight
vertical cuts so segments join seamlessly. Length about 6 hero heights, the
wall-walk about 3 hero heights above the ground.
```

### 2. fort_wall_side — та же стена, вдоль взгляда
```
Now the SAME wall segment - same masonry, colours and damage - rotated 90
degrees: the wall runs away from the viewer, from the bottom of the image to
the top, and we see its outer face on the LEFT at a steep angle and the
wall-walk from above. Same camera, same scale. Ends are clean cuts.
Transparent background, no ground.
```

### 3. fort_wall_corner — угол стены
```
Same fortress, same masonry. A corner of the outer wall: a front segment
facing the viewer turns at a right angle into a segment running away from the
viewer on the RIGHT, with a slightly thicker corner and a small corner
platform. The free ends are clean cuts. About 3 hero heights wide, wall-walk
3 hero heights high.
```

### 4. fort_wall_breach — пролом
```
Same fortress, same masonry. A wall segment with a wide breach in the middle
that collapsed years ago: the wall is broken down almost to the ground, a
sloping heap of fallen stones and old earth with grass on it fills the gap
(a person could climb over it). The order has started to close it with a
fresh barricade of sharpened stakes and pale new logs on the heap. Length
about 6 hero heights, the intact wall 3 hero heights high; ends are clean
cuts.
```

### 5. fort_tower — башня
```
Same fortress, same masonry. A square stone tower: three storeys, about
7 hero heights tall and 3.5 wide, narrow arrow slits, a timber hoarding
around the top under a steep shingle roof, a black-and-dark-red banner with
an eclipse sign (black disc, dark red corona) hanging from the hoarding. Old
stone with moss in the joints, the hoarding repaired with fresh pale boards.
```

### 6. fort_tower_ruined — разрушенная башня
```
Same fortress, same masonry. The same kind of square tower, but its upper
half collapsed long ago: the walls end in jagged broken tops at about 4 to 5
hero heights, one corner standing higher than the rest, no roof, a heap of
fallen stones with grass on it at the foot (part of the piece), a young
birch growing from a crack. About 3.5 hero heights wide.
```

### 7. fort_gate — ворота с лестницей
```
Same fortress, same masonry. The gatehouse: a wide stone tower about 7 hero
heights wide and 6 tall, with a round-arched gate passage in the middle,
heavy plank gates hacked open and hanging inward, a timber hoarding on top,
two Order banners (black disc with dark red corona). In front of the gate,
facing the viewer, a broad flight of worn stone stairs about 4 hero heights
wide comes down to the ground (part of the piece). Old stone with moss,
fresh pale timber repairs. No fire, no light - the game adds the braziers.
```

---

## fort_hall — главный зал (отдельный чат, вид спереди и сбоку)

Логово босса.

```
The great hall of the old Norse royal fortress: a long, massive building,
the lower storey of thick grey fieldstone with small deep window openings,
the upper part of dark heavy timber under a steep shingle roof, carved
bargeboards ending in two dragon heads (this is a royal hall), a wide arched
door in the middle of the long wall facing the viewer, three steps in front
of it. Old: moss on the shingles, a few shingles missing. Taken by the order:
the old carvings above the door hacked off, two black-and-dark-red banners
with the eclipse sign on both sides of the door.
Width about 12 hero heights; the eaves about 4 hero heights above the
ground.
```
Затем в том же чате — запрос «боком» из партии 6 Хольмвика
(`reference_map_level/ART_PROMPTS_HOLMVIK_6.md`, раздел «Повороты»).

---

## naust — лодочный сарай (отдельный чат)

```
A Norse boathouse (naust) on a lake shore: two low side walls of dry-laid
grey stone, a steep turf roof resting on them, the open gable end with a
wide opening facing the viewer (towards the water), a dark interior with the
keel of a boat barely visible inside, a simple plank gate half open. Damage:
the gate torn off one hinge, part of the turf slid off the roof. Do not draw
the water or the shore, only the building.
Width about 4 hero heights; the eaves about 2 hero heights above the
ground.
```

---

## piers — лист причалов (N = 6, R = 2)

Общий блок + блок листа, затем:
```
Wooden lake piers on posts, weathered dark grey planks, posts with dark wet
bottoms. Do not draw the water: posts simply end at the bottom. Objects, in
this order:
Row 1:
1. A straight pier section running LEFT-RIGHT, about 5 hero heights long,
   1.5 wide.
2. A straight pier section running AWAY from the viewer (from the bottom of
   the image to the top), about 5 hero heights long, 1.5 wide.
3. A pier end: a square platform with four tall mooring posts and a short
   ladder going down at the front. About 2.5 wide.
Row 2:
4. A broken pier section running left-right: planks missing in the middle,
   one post snapped and leaning. About 5 long.
5. Two lone mooring posts with an iron ring and a frayed rope. About 1 wide.
6. A small floating raft of logs tied with rope, a pole lying on it. About
   2.5 wide.
```

---

## Водопад — один чат, 3 запроса по порядку

Вода в игре будет двигаться. Для этого картинка струи должна **тайлиться по
вертикали**, а пороги — **по горизонтали**.

### 1. waterfall_stream — струя
Общий блок, затем:
```
The falling water of a mountain waterfall, for an animated game effect: a
vertical band of white and pale grey-green water falling straight down,
about 2.5 hero heights wide and 6 tall, streaks and torn ribbons of foam,
thin translucent edges with spray. Cold colours, no sunlight, no rainbow. The
TOP and BOTTOM edges must wrap seamlessly (it will scroll down in a loop).
Only the water, transparent background, no rock.
```

### 2. waterfall_foam — пенная чаша
```
Same waterfall. The foam at its foot, seen from our high 3/4 camera: an
oval of churning white foam and spray on dark water, about 5 hero heights
wide and 2.5 deep, thinning into dark water at the edges (soft transparent
edges). Only the foam and its water, no rocks, no shore.
```

### 3. rapids — пороги
```
Same water. Rapids of a small mountain stream seen from above at our 3/4
angle: white foam and standing waves over a few dark wet stones, the flow
going LEFT-RIGHT, about 5 hero heights long and 2 wide, soft transparent
edges at the top and bottom. The LEFT and RIGHT edges wrap seamlessly.
```

---

## stone_circle — лист: круг камней (N = 9, R = 3)

Древние стоячие камни, старше Хольмвика. Камень клятвы у нас уже есть, его
поставлю в центр или рядом. Поэтому эти камни **не светятся**.

Общий блок + блок листа, затем:
```
Ancient Norse standing stones (bautasteiner) of a stone circle on a
mountain plateau, much older than the town: grey weathered granite, pale
lichen, moss at the base, very faint worn runes and interlace carved on some
of them. NO glow, NO light, NO magic effects. Objects, in this order:
Row 1:
1. A tall slender standing stone, about 2.5 hero heights tall.
2. A broad flat-faced standing stone with faint runes, about 2 tall.
3. A leaning standing stone, tilted to the right, about 2 tall.
Row 2:
4. A short thick stone, about 1.3 tall.
5. A broken stone: the stump standing, about 1 tall, its top half lying
   beside it.
6. A fallen stone lying on the ground, about 2.5 long.
Row 3:
7. A tall stone with a natural hole through it, about 2 tall.
8. A pair of small stones, about 0.8 tall.
9. A low flat altar slab with worn carved interlace on its top, about 2.5
   wide, 0.6 tall.
```

---

## Земля нагорья — три плитки, каждая в своём чате

Общий блок не нужен. Запрос — целиком текст ниже. Образец:
`reference_map_level/textures/src/hd/ground_stony.png` и `ground_forest_floor.png`.

### ground_heath — горная пустошь
```
Seamless tileable ground texture, square, viewed straight from above (NOT a
3/4 view). Match the attached ground textures in rendering style and level
of detail. Northern mountain heath: low heather in dull purple-brown and
olive, crowberry mats, wiry pale grass, a few small grey stones, bare dark
earth between the clumps. Cold desaturated palette, overcast light, no
strong shadows, nothing taller than a hand, even density over the whole
tile, edges wrap seamlessly. Fill the whole square, no transparent areas.
```

### ground_rock_slab — гранитные плиты
```
Seamless tileable ground texture, square, viewed straight from above (NOT a
3/4 view). Match the attached ground textures in rendering style and level
of detail. Bare grey granite bedrock worn smooth by ice: flat slabs and
cracks, pale grey-green lichen rosettes, thin lines of grass and moss in the
cracks, a little grit in the hollows. Cold desaturated palette, overcast
light, no strong shadows, even density, edges wrap seamlessly. Fill the
whole square, no transparent areas.
```

### ground_old_paving — плиты двора крепости
```
Seamless tileable ground texture, square, viewed straight from above (NOT a
3/4 view). Match the attached ground textures in rendering style and level
of detail. The old paving of a fortress courtyard: large irregular flat
fieldstones laid long ago, some sunk and tilted, wide joints with grass,
moss and dark mud, a few cracked slabs. Cold desaturated palette, overcast
light, no strong shadows, even density, edges wrap seamlessly. Fill the
whole square, no transparent areas.
```

---

## Что я сделаю, когда пришлёшь

1. Сначала — блокаут нагорья на заглушках, как было с пригородом: террасы,
   тропы, крепость, озеро, круг камней, водопад, враги, камни клятвы. Покажу
   кадры и жду твоего «ок».
2. Обрывы — инструмент соберёт из кусков края террас по маске высот: прямые
   участки чередуются, на поворотах встают углы, у подъёмов — окончания. Чтобы
   не было видно повторов, куски будут отражаться и немного менять высоту.
3. Крепость — стены и башни встанут по контуру скалы. Пролом и ворота станут
   проходами, главный зал — логовом босса.
4. Водопад — свой шейдер в папке пригорода: струя течёт вниз, пена дышит,
   пороги бегут по ручью. Над обрывом и над озером будет туман.
5. Земля нагорья — новые плитки в шейдер земли пригорода.
6. Атлас, навмеш, прогон героя, кадры, проверка отдельным агентом — как
   всегда.
