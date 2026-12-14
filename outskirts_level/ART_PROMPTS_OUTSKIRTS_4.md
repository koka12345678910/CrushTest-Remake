# Пригород Хольмвика — промпты, партия 4: большие горы на северном краю

## Зачем

Скалы из партии 3 мелкие (1,5–5 ростов героя). Из них получается россыпь, а не
горы: верхний край карты выглядит как грядка камней и обрывается в пустоту.
Нужны крупные массивы, которые встанут стеной по верху карты. Это декор: ходить
по ним нельзя.

## Как генерировать

- **Все скалы — в одном чате**, по порядку: тогда камень будет одинаковый.
- **Приложить к первому запросу две картинки:**
  - `outskirts_level/textures/src/refs/rock_style_ref.png` — камень и стиль;
  - `outskirts_level/textures/src/refs/scale_ref.png` — ракурс и масштаб.
- **Одна картинка — одна скала.** Не проси лист из нескольких: каждая выйдет
  мелкой и мыльной.
- **Скачивай оригинал файлом**, не скриншот.
- Клади в `outskirts_level/textures/src/outskirts_v4/`, имена из таблицы.
- «Влево/вправо» не проси, отзеркалю в движке.

| Файл | Что это | Ширина × высота (ростов героя) | Размер картинки |
|---|---|---|---|
| `massif_wall_a.png` | главный кусок горной стены | 14 × 8 | 1536×1024 |
| `massif_wall_b.png` | то же, с глубокой расщелиной | 14 × 8 | 1536×1024 |
| `massif_peak.png` | высокая вершина-ориентир | 9 × 12 | 1024×1536 |
| `massif_shoulder.png` | конец гряды, спускается вправо | 12 × 7 | 1536×1024 |
| `massif_far.png` | дальний гребень, ставится позади | 14 × 6 | 1536×1024 |
| `talus_foot.png` | завал глыб у подножия, прячет стык с землёй | 9 × 2,5 | 1536×1024 |

---

## 1. massif_wall_a — главный кусок (первый запрос, копировать целиком)

```
Game asset for a grim dark-fantasy action RPG. MATCH THE ATTACHED ROCK STYLE
SHEET in rock type, colours and rendering: it must look like the same stone,
only MUCH BIGGER. Use the attached game screenshot only for the camera angle
and scale.

Camera: high top-down 3/4 view, orthographic (no perspective distortion),
looking down at about 45-50 degrees: the rock faces look at the viewer and the
tops of the ledges are clearly visible from above. The base sits on a straight
horizontal line.

SUBJECT: one huge granite mountain massif, a piece of the mountain wall that
closes the north edge of the map. About 14 hero heights wide and 8 tall. It
must feel heavy, ancient and unclimbable. Built from a few VERY LARGE forms:
three or four giant buttresses of rock standing forward, deep shadowed clefts
between them, two or three broad ledges at different heights, a jagged uneven
skyline against the transparent background. At the foot, big fallen blocks
lean against the face (part of the piece).

READABILITY: large clear planes first, fine detail second. Strong contrast
between the pale lit top surfaces and the dark vertical faces and clefts.
Every block has a crisp, hard edge. Silhouette readable even at thumbnail
size.

SHARPNESS: tack-sharp focus everywhere, highly detailed, clean crisp edges.
NO blur, NO depth of field, NO haze, NO mist, NO soft painterly smudging, NO
atmospheric fading.

Material: grey granite and dark gneiss, frost-broken, flat fracture faces,
vertical joints and deep cracks, pale lichen spots, a little wiry grass and
crowberry on the ledges, a few small crooked pines in cracks for scale (tiny
compared to the rock). Moss only in deep shaded cracks.

Palette: cold and desaturated, ash-grey and dark blue-grey stone, olive-brown
grass, dark green conifers. NO warm golden light, NO orange, NO bright green.
Light: overcast, from the top-left; shadows only on the rock itself.

Both sides of the massif end as broken steep rock shoulders, not a straight
cut, so that copies of it can overlap side by side into one long range.

Output: PNG with transparent background, 1536x1024, the whole massif in frame
with a small margin, no sky, no ground plane, no grass around the base, no
cast shadow on the ground, no water, no buildings, no people, no animals, no
text.
```

## 2. massif_wall_b (в том же чате)

```
Same stone, same colours, same camera, same sharpness, same size and output
rules. A DIFFERENT piece of the same mountain wall, 14 hero heights wide and 8
tall: one deep narrow ravine splits it from top to foot, a heap of broken
blocks pours out of the ravine, the left half is higher than the right, one
big overhanging ledge. It must not look like a copy of the first piece. Both
sides end as broken shoulders. Transparent background.
```

## 3. massif_peak — вершина (в том же чате)

```
Same stone, same colours, same camera, same sharpness and output rules, but a
PORTRAIT image 1024x1536. A towering summit of the same range, 9 hero heights
wide and 12 tall: two or three sharp jagged granite horns of different height,
steep fluted faces with long vertical cracks, thin patches of old grey snow
only in the deepest gullies near the top, a wide broken base with fallen
blocks. A clear, strong silhouette. Transparent background, no sky.
```

## 4. massif_shoulder — конец гряды (в том же чате)

```
Same stone, same colours, same camera, same sharpness, 1536x1024. The END of
the mountain range, 12 hero heights wide: tall on the left (7 hero heights),
stepping down to the right in big broken terraces until it sinks into
scattered boulders at ground level. The left side is a broken shoulder that
can overlap the next piece. Transparent background.
```

## 5. massif_far — дальний гребень (в том же чате)

```
Same stone and camera, 1536x1024. A DISTANT ridge that stands behind the main
wall: 14 hero heights wide, about 6 tall, a row of pointed rocky peaks of
different height. Darker, colder and simpler than the main pieces, with fewer
small details, but the silhouette and the edges stay crisp and sharp - no
haze, no blur, no fading. The bottom is a straight flat line (it will be
hidden behind the front wall). Transparent background, no sky.
```

## 6. talus_foot — завал у подножия (в том же чате)

```
Same stone, same colours, same camera, same sharpness, 1536x1024. A long low
heap of huge fallen granite blocks lying at the foot of a cliff: 9 hero
heights wide, 2.5 tall in the middle, the largest block about 2 hero heights,
smaller stones scattering towards both ends and the front. Sharp angular
blocks with flat fracture faces, deep dark gaps between them. Only stones, no
ground, no shadow on the ground, transparent background.
```

---

## Если вышло не то (дописать в том же чате)

- Мыльно, мягко:
  `Too soft and blurry. Redraw with tack-sharp focus, hard crisp edges on every
  block, clear fine cracks, no painterly smudging, no haze.`
- Выглядит маленьким, как кучка камней:
  `It reads as a small pile of rocks. Make it a huge mountain face: fewer but
  much larger forms, tall continuous buttresses, the pines and grass tiny
  compared to the rock.`
- Плоско, всё одного тона:
  `Too flat and even. Push the contrast: pale lit tops, dark vertical faces,
  near-black deep clefts.`
- Камень другой, тёплый или яркий:
  `Match the attached rock style sheet: colder, darker grey granite, no warm or
  yellow tones, no bright green.`
- Появилось небо, земля или тень:
  `Same massif on a fully transparent background: no sky, no ground, no grass
  around the base, no shadow on the ground.`
- Вид сбоку, верхушки уступов не видны:
  `Wrong camera. Look down at 45-50 degrees: the top surfaces of the ledges
  must be clearly visible from above.`

---

## Когда картинки готовы

Напиши мне. Я вырежу фон, соберу атлас, поставлю массивы в два ряда по
северному краю (дальний гребень, потом стена с вершинами, у подножия завалы) и
сниму, как это выглядит в игре.
