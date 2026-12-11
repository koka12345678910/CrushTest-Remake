# Хольмвик — партия 9: дома под углом (диагональные улицы)

Город перестраиваем: улицы идут не только прямо, но и по диагонали (±30°),
дома стоят вдоль них повёрнутыми. Схема восточного квартала —
`textures/src/hd/refs/diag/layout_east.png` (это набросок расстановки, не арт).

Генерируется только ОДНО направление поворота: второе я получу зеркалом.
Нынешние прямые дома остаются — их часть будет стоять на прямых участках.

## Как генерировать

- Один дом одного вида — один **новый** чат, одна картинка, формат 3:2.
- К каждому запросу приложи **две** картинки:
  1. болванку из `textures/src/hd/refs/diag/` — задаёт угол и пропорции;
  2. нынешний дом из `textures/src/hd/houses_v6/` — задаёт сам дом и стиль.
- Текст запроса: сначала **общий блок**, ниже сразу блок дома.
- Клади в `textures/src/hd/houses_diag/` под именем из таблицы.
- **Сначала только два первых (cottage спереди и сзади)** и покажи мне:
  проверим угол, пока не потрачено время на остальные.

| № | Сохранить как | Болванка | Нынешний дом |
|---|---|---|---|
| 1 | `cottage.png` | `angle_cottage_front.png` | `cottage.png` |
| 2 | `cottage_back.png` | `angle_cottage_back.png` | `cottage_back.png` |
| 3 | `gallery_house.png` | `angle_gallery_house_front.png` | `gallery_house.png` |
| 4 | `gallery_house_back.png` | `angle_gallery_house_back.png` | `gallery_house_back.png` |
| 5 | `longhouse.png` | `angle_longhouse_front.png` | `longhouse.png` |
| 6 | `longhouse_back.png` | `angle_longhouse_back.png` | `longhouse_back.png` |
| 7 | `craft_house.png` | `angle_craft_house_front.png` | `craft_house.png` |
| 8 | `craft_house_back.png` | `angle_craft_house_back.png` | `craft_house_back.png` |

## Общий блок (в начале каждого запроса)

```
Two images are attached.
IMAGE 1 is a plain grey massing block. It defines the CAMERA ANGLE, the
ROTATION of the building and its PROPORTIONS. Follow it exactly: trace the
same silhouette, the same bottom edges, the same roof ridge direction. Do not
copy its flat grey look.
IMAGE 2 is a house from the same game. It defines the DESIGN, materials,
level of detail, colour palette and lighting. Draw THIS SAME house, only
turned on the ground to match IMAGE 1.

Camera: high top-down 3/4 view, orthographic / isometric-like, NO perspective
distortion: parallel edges stay parallel and do not converge. Vertical edges
stay perfectly vertical. The building is turned at an angle, so TWO walls are
visible:
- the long wall, facing down and to the right; its bottom edge is a straight
  line rising to the right at about 30 degrees from horizontal;
- the short gable end wall, facing down and to the left; its bottom edge is a
  straight line falling to the right at about 44 degrees.
The two walls meet in one vertical corner at the very bottom of the image.
The roof ridge is parallel to the bottom edge of the long wall. The roof is
clearly visible from above.

Style: grim, realistic dark-fantasy concept art, painterly but NOT cartoon,
NOT toy-like, NOT a mobile-game look. Cold desaturated grey-brown weathered
timber, dark fieldstone footing, rain streaks, mud on the lower logs, soot,
moss in old joints. NO orange or reddish wood, NO warm light.
Light: overcast, dim, from the top-left, so the gable wall and the long wall
differ slightly in brightness and both stay readable. Matte surfaces: no bright
highlights, no glare, no rim light, no glow on roof edges or beams.

Output: one single building, transparent background (PNG with alpha), the
whole building in frame with a small margin. No ground plane, no grass, no
cast shadow on the ground, no loose objects around the house (no barrels,
crates, sacks, carts, firewood, fences), no people, no text.
```

## Блоки домов

### 1. cottage — спереди
```
The house: the one-storey log cottage with a turf roof from IMAGE 2. Its front
with the door is on the LONG wall (down-right side). Keep the kicked-in door,
the torn turf and the soot. The gable end wall has one small shuttered window
and the notched log corners.
```

### 2. cottage_back — сзади
```
The house: the same one-storey cottage seen from BEHIND, as in IMAGE 2. The
LONG wall facing down-right is the back wall: no main door, only one small
shuttered window. The gable end wall is plain logs.
```

### 3. gallery_house — спереди
```
The house: the two-storey townhouse from IMAGE 2. The open wooden gallery,
the outside stair, the door and the windows are on the LONG wall (down-right
side); the stair climbs along that wall. The gable end wall has logs below,
vertical planks above and one small window.
```

### 4. gallery_house_back — сзади
```
The house: the same two-storey townhouse seen from BEHIND, as in IMAGE 2. The
LONG wall facing down-right is the back wall: no gallery, no stair, no main
door, a few small shuttered windows.
```

### 5. longhouse — спереди
```
The house: the long one-storey house with a turf roof from IMAGE 2. Its door
and porch are on the LONG wall (down-right side), which is clearly much
longer than the gable end.
```

### 6. longhouse_back — сзади
```
The house: the same long house seen from BEHIND, as in IMAGE 2. The LONG wall
facing down-right is the back wall with no main door, only small shuttered
windows.
```

### 7. craft_house — спереди
```
The house: the craftsman's house with an open work lean-to from IMAGE 2. The
door and the lean-to are on the LONG wall (down-right side). The lean-to is
empty: no tools, no loose objects.
```

### 8. craft_house_back — сзади
```
The house: the same craftsman's house seen from BEHIND, as in IMAGE 2. The
LONG wall facing down-right is the back wall: no main door.
```

## По желанию: плетень для дворов

Приложить `angle_cottage_front.png` и `holmvik_buildings_style_ref.webp` из
`textures/src/hd/refs/`. Сохранить как `houses_diag/fence.png`. Общий блок
выше не нужен.

```
Single game asset for a grim dark-fantasy action RPG: one straight section of
an old Norse wattle fence (woven branches between dark posts), waist high,
broken in one place. High top-down 3/4 orthographic view, no perspective.
The fence runs diagonally: its base is a straight line rising to the right at
exactly 30 degrees from horizontal, like the bottom edge of the long wall in
the attached grey block. Cut flat at both ends so copies can be joined into a
longer fence. Match the colours and weathering of the attached buildings.
Transparent background, no ground, no grass, no shadow, no other objects.
```

## Если вышло не так

- Дом нарисован прямо, без поворота:
  `The building is not rotated. Redraw it so its outline matches the grey
  block in IMAGE 1 exactly: two visible walls meeting in a corner at the
  bottom.`
- Появилась перспектива (стены сходятся):
  `Remove all perspective. Opposite edges must be strictly parallel, like in
  an isometric game.`
- Нарисована земля или вещи у стен:
  `Only the building itself on a fully transparent background.`
