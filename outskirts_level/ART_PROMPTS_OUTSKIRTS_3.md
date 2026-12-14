# Пригород Хольмвика — промпты, партия 3: горы и скалы

## Зачем эта партия

Сейчас горы собраны из двух картинок: `rock_a` и `rock_b`. Это круглые
валуны во мху. Ими засыпан весь массив, поэтому гора выглядит как куча
картошки, а не как гора. Кадры «как сейчас»:
`outskirts_level/textures/src/refs/mountains_now_tarn.png` и
`mountains_now_ravine.png`.

Как устроены настоящие горы, если смотреть сверху и сбоку:
- **Основа — коренная скала, а не валуны.** Склон идёт ярусами: низкая
  скальная стенка, над ней полка, на полке осыпь, мох и ели, выше следующая
  стенка.
- **Валуны угловатые, не круглые.** Это гранит, расколотый морозом: плоские
  сколы, острые рёбра, трещины. Они лежат кучами у подножия стенок (там, куда
  падают), а не ровным слоем.
- **У подножия каждой стенки — осыпь**: веер щебня и мелких камней.
- **Растут в трещинах и ложбинах**: можжевельник, кривые берёзки, низкие
  сосенки. Между ними голый камень с лишайником.
- **Отдельные останцы** — высокие скалы-«пальцы» и глыбы. Они служат
  ориентирами.

Что нужно:
1. **Скальные выходы** (один чат): длинные и короткие ярусы-стенки, концы
   которых сходят на нет в склон. Сюда же останцы и «бараньи лбы».
2. **Лист угловатых валунов** разного размера.
3. **Лист осыпей** — плоские пятна щебня, лежат на земле.
4. **Лист горной растительности.**
5. **Две плитки земли**: щебень и тонкий горный дёрн с камнями.

Тени на землю рисовать не нужно, их даёт движок: свет сверху слева, рельеф
склонов и тени предметов я уже сделал.

---

## Как генерировать

- **Один набор или один лист — один новый чат.** Куски набора «Скальные
  выходы» — в одном чате, по порядку: так камень и цвет будут одинаковыми.
- **Первый запрос в чате** — это готовый текст целиком (в нём уже есть общий
  блок, а у листов ещё и блок листа). Копируй блок кода как есть.
- **Следующие запросы в том же чате** — короткие, общий блок повторять не
  нужно.
- К каждому чату приложи две картинки (таблица ниже): **образец стиля** и
  **ракурс и масштаб**.
- **Скачивай оригинал файлом** (кнопка скачивания), а не скриншот из чата:
  картинки в чате сжаты и мылятся в игре.
- Клади в `outskirts_level/textures/src/outskirts_v3/`, имена — из таблицы
  «Что генерируем».
- Поворотов не нужно: «вправо» сделаю зеркалом в движке.

| Чат | Образец стиля | Ракурс и масштаб |
|---|---|---|
| скальные выходы, валуны, осыпи | `outskirts_level/textures/src/outskirts_v2/cliffs/cliff_low.png` и `cliff_high.png` (принятый камень нагорья) | `outskirts_level/textures/src/refs/outskirts_scale_ref.png` |
| растительность | `outskirts_level/textures/src/refs/outskirts_nature_style_ref.png` | `outskirts_level/textures/src/refs/outskirts_scale_ref.png` |
| земля | `outskirts_level/textures/src/outskirts_v2/ground/ground_rock_slab.png` и `ground_heath.png` | не нужен |

Кадры «как сейчас» в GPT **не прикладывай**, они только для тебя: GPT начнёт
копировать именно то, от чего уходим.

### Общий блок

Он уже вставлен в каждый первый запрос ниже. Здесь — для справки и для
повторной генерации, если чат пришлось начать заново.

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

### Блок листа

Тоже уже вставлен в запросы листов (N и R там подставлены).

```
This is a SHEET of N separate objects for a game atlas. Arrange them in R
rows, exactly in the order listed, left to right, top to bottom. Leave a wide
empty gap around every object (at least a tenth of the image width): no
object may touch or overlap another. All objects in the same camera view, the
same light and the same scale relative to each other, as given in hero
heights.
```

### Фразы-исправления (дописать в том же чате)

- Вышло чисто, тепло, «игрушечно»:
  `Too clean, too warm and toy-like. Match the attached style sheet exactly:
  darker, colder, dirtier, heavier weathering, rougher irregular shapes, muted
  grey-brown palette, no orange or reddish wood.`
- Валуны снова круглые и мягкие:
  `Too round and soft, like potatoes. These are granite blocks broken by
  frost: angular, with flat fracture faces, sharp edges and deep cracks.`
- Снова во мху:
  `Too much moss. Bare grey granite with pale lichen spots; dark moss only
  deep in shaded cracks and on the north side at the very bottom.`
- У яруса ровно обрезаны концы:
  `The ends must NOT be straight cuts. Each end breaks up into smaller
  blocks and stones and sinks into the slope, so the ledge fades out
  naturally.`
- Появилась земля, трава или тень под предметом:
  `Same objects on a fully transparent background, no ground, no grass patch,
  no soil around the base, no shadow on the ground.`
- Осыпь стоит, а не лежит:
  `It lies FLAT on the ground, seen from our high 3/4 camera: a thin layer
  of stones, almost no height. Soft transparent ragged edges.`
- В листе предметы касаются друг друга:
  `Redraw the same objects in the same order, but with a wide empty gap around
  every object: no object may touch or overlap another.`
- В листе не то число предметов или другой порядок:
  `I need exactly N separate objects, in this order, left to right, top to
  bottom: ...` (N и список — из запроса листа).
- Кусок набора не похож на предыдущие:
  `Same rock as the previous pieces: same granite, same colours, same rim of
  heath on top, same rendering.`

---

## Что генерируем

Размеры — в ростах героя (герой ≈ 45 px в игре).

| Файл | Что это | Ширина × высота | Чат | Сколько на карте |
|---|---|---|---|---|
| `ledge_long.png` | длинный ярус-стенка, концы сходят в склон | 9 × 1,5 | выходы, 1 | сотни, вдоль горизонталей склона |
| `ledge_short.png` | короткий ярус | 5 × 1,2 | выходы, 2 | сотни |
| `ledge_high.png` | высокий ярус с полкой посередине | 8 × 2,5 | выходы, 3 | десятки |
| `crag_tall.png` | останец-«палец» | 2,5 × 5 | выходы, 4 | 6–10, ориентиры |
| `crag_wide.png` | широкая скальная глыба | 5 × 3 | выходы, 5 | 10–20 |
| `slab_outcrop.png` | «бараний лоб»: пологий горб коренной скалы | 6 × 0,8 | выходы, 6 | десятки, у троп |
| `boulders.png` | лист: 10 угловатых валунов | 0,5–3 | свой чат | основа россыпей |
| `scree.png` | лист: 6 осыпей (лежат плоско) | 2–8 | свой чат | у подножия стенок |
| `mountain_plants.png` | лист: 8 растений скал | 0,3–3 | свой чат | в трещинах и ложбинах |
| `ground_scree.png` | плитка: щебень | плитка | свой чат | склоны и полки |
| `ground_mountain_turf.png` | плитка: тонкий дёрн с камнями | плитка | свой чат | полки и ложбины |

---

## Чат 1. Скальные выходы — 6 запросов по порядку

Как это стоит в игре: ярусы идут по склону горизонтальными полосами, один над
другим. Лицевая стенка смотрит на зрителя, верх яруса (полка) — за ней.
Камень тот же, что у обрывов нагорья, но ярусы ниже и рваные, без ровных
обрезов: это часть склона, а не край террасы.

Приложить: `cliff_low.png` и `cliff_high.png` (стиль) +
`outskirts_scale_ref.png` (ракурс).

### 1. ledge_long — длинный ярус (первый запрос, целиком)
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

A long low natural rock ledge on a mountain slope: an outcrop of grey
bedrock granite breaking through the slope. Match the attached cliff exactly
in rock type, colours and rendering: grey granite, blocky frost-cracked
faces, pale lichen spots, a ragged rim of heath, wiry grass and crowberry
along the top edge, moss only in deep shaded cracks.
The rock face looks straight at the viewer; the slope continues behind and
above it. Draw ONLY the rock face and its top rim: no ground in front, no
slope surface behind the rim.
The face is NOT even: its height varies along the length, some blocks stick
out, one or two vertical cracks. Both ends are NOT straight cuts: each end
breaks up into smaller blocks and stones that sink into the slope, so the
ledge fades out naturally. A few angular fallen stones lie against the foot
(part of the piece).
Length about 9 hero heights, the face about 1.5 hero heights high in the
middle, dropping to zero at the ends.
```

### 2. ledge_short — короткий ярус (в том же чате)
```
Same rock, same rim, same colours, same rendering, same camera. A SHORT
ledge of the same kind: length about 5 hero heights, face about 1.2 hero
heights high in the middle, both ends breaking up into blocks and sinking
into the slope. A different shape from the long one: one end higher than the
other, a split block in front. Only the rock and its rim, no ground,
transparent background.
```

### 3. ledge_high — высокий ярус (в том же чате)
```
Same rock, same rim, same colours, same rendering, same camera. A HIGHER
ledge: the face about 2.5 hero heights high, length about 8. Halfway up a
narrow shelf runs across the face with a few tufts of grass and a small heap
of fallen stones on it. Both ends break up into blocks and sink into the
slope (no straight cuts). Only the rock and its rim, no ground, transparent
background.
```

### 4. crag_tall — останец (в том же чате)
```
Same rock, same colours, same rendering, same camera. A free-standing rock
pillar (a crag) rising from a mountain slope: a tall block of grey granite
split by frost into vertical columns, about 5 hero heights tall and 2.5 wide
at the base, narrower and jagged at the top, a crooked little pine growing
from a crack halfway up, a heap of angular fallen blocks at its foot (part
of the piece). Seen from our high 3/4 camera: the front face and the top are
both visible. Only the rock, no ground, transparent background.
```

### 5. crag_wide — широкая глыба (в том же чате)
```
Same rock, same colours, same rendering, same camera. A large free-standing
granite outcrop: a wide, low mass of bedrock split into two or three big
blocks by deep cracks, flat-topped with heath and a little grass on the top,
about 5 hero heights wide and 3 high, a few angular stones at its foot. Seen
from our high 3/4 camera, the front face and the top are both visible. Only
the rock, no ground, transparent background.
```

### 6. slab_outcrop — «бараний лоб» (в том же чате)
```
Same rock, same colours, same rendering, same camera. A low rounded hump of
bare bedrock, smoothed by old glaciers, barely rising above the ground:
about 6 hero heights long and only 0.8 high, pale grey granite with lichen
rosettes and thin lines of grass in its cracks, its edges sinking into the
ground on all sides (no vertical cut). Seen from our high 3/4 camera it is
mostly its smooth top that we see. Only the rock, no ground around it,
transparent background.
```

---

## Чат 2. boulders — лист угловатых валунов (N = 10, R = 3)

Приложить: `cliff_low.png` (стиль) + `outskirts_scale_ref.png` (ракурс).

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

This is a SHEET of 10 separate objects for a game atlas. Arrange them in 3
rows, exactly in the order listed, left to right, top to bottom. Leave a wide
empty gap around every object (at least a tenth of the image width): no
object may touch or overlap another. All objects in the same camera view, the
same light and the same scale relative to each other, as given in hero
heights.

Angular granite boulders broken off a mountain by frost, the same rock as
the attached cliff: grey granite, flat fracture faces, sharp edges, deep
cracks, pale lichen spots; moss only in a shaded crack or at the very bottom.
NOT round, NOT soft, NOT covered in moss. Each one seen from our high 3/4
camera: front face and top visible, base on a straight horizontal line.
Objects, in this order:
Row 1:
1. A large blocky boulder, about 3 hero heights wide and 2.5 high.
2. A large boulder split in two by a vertical crack, the halves slightly
   apart, about 3 wide and 2 high.
3. A tall wedge-shaped boulder leaning a little, about 2 wide and 2.5 high.
Row 2:
4. A medium flat-topped block, about 1.8 wide and 1.2 high.
5. A medium boulder with a sharp ridge on top, about 1.5 wide and 1.3 high.
6. A medium boulder with a small juniper growing from its crack, about 1.6
   wide and 1.2 high.
7. Two medium blocks leaning against each other, about 2 wide and 1.2 high.
Row 3:
8. A small angular stone, about 0.8 wide and 0.5 high.
9. A small flat slab lying on its side, about 1 wide and 0.4 high.
10. A cluster of three small stones, about 1.2 wide and 0.5 high.
```

---

## Чат 3. scree — лист осыпей (N = 6, R = 2)

Осыпи **лежат на земле** (как лужи и пятна пепла у Хольмвика). Они плоские
и кладутся под всё остальное.

Приложить: `cliff_low.png` (стиль) + `outskirts_scale_ref.png` (ракурс).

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

This is a SHEET of 6 separate objects for a game atlas. Arrange them in 2
rows, exactly in the order listed, left to right, top to bottom. Leave a wide
empty gap around every object (at least a tenth of the image width): no
object may touch or overlap another. All objects in the same camera view, the
same light and the same scale relative to each other, as given in hero
heights.

Scree and talus lying FLAT on the ground, seen from our high 3/4 camera:
thin layers of broken grey granite stones and grit, almost no height, soft
ragged transparent edges that fade into nothing (they will be laid on top of
the ground texture). Larger stones at the bottom edge of each patch, finer
grit higher up, as it lies at the foot of a rock face. Same rock colour as
the attached cliff, pale lichen on a few stones. No grass patch, no soil, no
rock face. Objects, in this order:
Row 1:
1. A fan of talus, wide at the bottom, narrow at the top, about 6 hero
   heights wide and 3 deep.
2. A long strip of scree along the foot of a ledge, about 8 wide and 1.5
   deep.
3. A loose patch of angular stones, about 3 wide and 2 deep.
Row 2:
4. Another loose patch, different shape, about 3 wide and 1.5 deep.
5. A spill of fine grit and gravel with a few stones, about 4 wide and 2
   deep.
6. A heap of rubble and broken slabs at the foot of a crag, about 3 wide
   and 1.5 deep.
```

---

## Чат 4. mountain_plants — лист растений скал (N = 8, R = 2)

Образец стиля — лист природы пригорода, не камень.

Приложить: `outskirts_nature_style_ref.png` (стиль) +
`outskirts_scale_ref.png` (ракурс).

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

This is a SHEET of 8 separate objects for a game atlas. Arrange them in 2
rows, exactly in the order listed, left to right, top to bottom. Leave a wide
empty gap around every object (at least a tenth of the image width): no
object may touch or overlap another. All objects in the same camera view, the
same light and the same scale relative to each other, as given in hero
heights.

Plants of a northern granite mountain slope, the same rendering as the
attached nature style sheet: dark, cold, desaturated greens and grey-browns,
NO bright green, NO autumn colours. Each one seen from our high 3/4 camera,
base on a straight horizontal line, no ground or soil around the base.
Objects, in this order:
Row 1:
1. A dense dark juniper bush, about 1.5 hero heights wide and 1 high.
2. A crooked mountain birch bent by wind, white-grey bark, sparse dark
   leaves, about 3 hero heights tall.
3. A low wind-shaped dwarf pine, wider than tall, about 2 wide and 1.2 high.
4. A small young spruce growing from a crack, its roots gripping over bare
   rock (the roots and a bit of the rock edge are part of the piece), about
   2 hero heights tall.
Row 2:
5. A clump of heather and crowberry, about 1 wide and 0.4 high.
6. A dead grey juniper, twisted bare branches, about 1.2 wide and 0.8 high.
7. A tuft of ferns, about 0.8 wide and 0.6 high.
8. A tuft of wiry pale mountain grass, about 0.6 wide and 0.4 high.
```

---

## Чаты 5 и 6. Земля — две плитки, каждая в своём чате

Общий блок **не нужен**: плитка рисуется строго сверху, а не в ракурсе 3/4.
Запрос — целиком текст ниже. Приложить два образца земли:
`ground_rock_slab.png` и `ground_heath.png`.

### ground_scree — щебень
```
Seamless tileable ground texture, square, viewed straight from above (NOT a
3/4 view). Match the attached ground textures in rendering style and level
of detail. Mountain scree: a dense layer of broken angular grey granite
stones of mixed sizes, from fist-sized to grit, a few larger flat stones,
pale lichen spots, dark gaps between the stones, almost no plants. Cold
desaturated palette, overcast light, no strong shadows, even density over
the whole tile, edges wrap seamlessly. Fill the whole square, no transparent
areas.
```

### ground_mountain_turf — тонкий горный дёрн
```
Seamless tileable ground texture, square, viewed straight from above (NOT a
3/4 view). Match the attached ground textures in rendering style and level
of detail. Thin mountain soil on rock: patches of short wiry grass, moss and
crowberry, with grey stones and bits of bare granite showing through
everywhere, dark peaty earth in the hollows. Cold desaturated palette,
overcast light, no strong shadows, even density over the whole tile, edges
wrap seamlessly. Fill the whole square, no transparent areas.
```

---

## Что я сделаю, когда пришлёшь

1. Атлас: нарежу листы, у ярусов и осыпей сделаю мягкий край снизу, чтобы
   они не стояли на земле «наклейкой».
2. **Ярусы.** Инструмент уже умеет находить горизонтали склона и ставить по
   ним стенки (сейчас выключен, ждёт арта). Длинные и короткие ярусы
   чередуются, концы уходят в склон. Ставятся только там, где склон смотрит на
   зрителя. Низ стенки — ровная горизонталь.
3. **Осыпи** — под каждым ярусом и у подножия масс вдоль троп. Мелкие
   валуны — кучками на осыпях.
4. **Валуны** — скоплениями: крупный и рядом мелкие. Ровного слоя больше не
   будет: между скоплениями голый камень, щебень и дёрн.
5. **Растения** — в ложбинах между ярусами и в трещинах. Ели — только
   купами в ложбинах.
6. **Останцы** — по одному-два на массив, там, где их видно с тропы.
7. Земля гор: щебень на склонах под ярусами, дёрн на полках. Уже работающий
   свет рельефа (склон к свету светлее, тень на подножие) останется.
8. Атлас, навмеш, прогон героя, кадры до/после, проверка отдельным агентом —
   как всегда.
