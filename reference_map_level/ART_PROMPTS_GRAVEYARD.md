# Кладбище Хольмвика — промпты для ассетов

## Почему кладбище нужно перерисовать

Кладбище собрано из другого набора, и рядом с городом это сразу видно:

1. **Другой стиль.** Город — мрачный, «живописный реализм», холодный и
   грязный (партии 5–6). Кладбище — пиксельные тайлы: яркие, чистые,
   с жёстким контуром. Дома кладбища тёплые, рыже-коричневые.
2. **Другая культура.** Город — норвежский торговый городок XI–XII века
   с храмом Бальдра. На кладбище стоят кресты, плиты с «RIP», готические
   статуи и саркофаги, будто это английский погост.
3. **Сюжет не читается.** На кладбище поднялись мертвецы (скелеты), но
   могилы целые и аккуратные: не видно, откуда они вылезли.

## Что делаем

Кладбище — старое родовое место погребения Хольмвика за пропастью, на
холме. Там стоят:
- двор смотрителя;
- курган вождей;
- ряды могил за невысокой каменной оградой.

После налёта ордена мёртвые поднялись: могилы разворочены изнутри, плиты
повалены, земля вывернута. Лагерь могильщиков брошен, у дороги стоит
застава ордена.

Вместо крестов и плит — норвежские знаки:
- рунные камни с узором-змеем;
- стоячие камни (баутастейны);
- резные деревянные столбы;
- каменные ящики, курганы, каменные «корабли».

Вход в курган — будущий вход в подземелье, где будет босс.

### Что НЕ генерируем — берём готовое из города

| Что на кладбище | Чем заменяю (уже в стиле города) |
|---|---|
| деревья, кусты, трава | лес карты (`forest_trees`) и земля карты — как ты и сказал |
| низкие каменные стены участков | сухая кладка дворов: `f_stone`, `f_stone_broken`, `f_stone_corner`, `f_stone_side` |
| частокол вдоль дороги | частокол города: `pal_front`, `pal_side`, `pal_damaged` |
| скамьи-брёвна, поленницы, тачка, вёдра, бочки, мешки, горшки | двор: `l_bench`, `l_woodstack`, `r_woodpile`, `l_handcart`, `l_pots`, `r_sacks`, `yard_rainbarrel`; лагерь: `log_a`, `log_b`, `cauldron`, `table` |
| костры сохранения (Западный тракт, Восточная ограда) | камни клятвы, как у всех костров карты (только переключить в сцене) |
| огонь в кострах лагеря | живое пламя `fire_fx`, как у факелов и горящих домов города (рисовать не надо) |

### Что генерируем (8 запросов)

| № | Файл | Что | Вид | Важность |
|---|---|---|---|---|
| 1 | `keeper_house.png` | дом смотрителя (вместо большого дома слева) | спереди | высокая |
| 2 | `gravedigger_lodge.png` | дом могильщиков (вместо сарая справа) | спереди | высокая |
| 3 | `barrow_gate.png`, `barrow_gate_open.png` | курган со входом (вместо склепа) — вход в подземелье | спереди | высокая |
| 4 | `grave_markers.png` | лист: 12 надгробий | лист | высокая |
| 5 | `graves_risen.png` | лист: 10 разрытых могил и мелочей | лист | высокая |
| 6а | `cemetery_fence.png` | лист: 7 фронтальных кусков ограды и ворота | лист | средняя |
| 6б | `cemetery_fence_side.png` | боковой (вертикальный) кусок ограды и угол | лист | средняя |
| 7 | `graveyard_camp.png` | лист: 12 вещей лагеря и заставы | лист | средняя |

Торговцу (чёрная телега) — отдельный запрос 8 в конце, по желанию.

## Как генерировать

- Один запрос — один **новый** чат в GPT. Приложи две картинки из
  `reference_map_level/textures/src/hd/refs/`:
  - `holmvik_buildings_style_ref.webp` — **образец стиля** (материалы,
    цвет, грязь, свет);
  - `holmvik_style_v6_ref.png` — кадр из игры: ракурс и масштаб рядом с
    героем.
- Скопируй **общий блок + блок запроса** (подряд в одном сообщении).
- Результаты клади в `reference_map_level/textures/src/hd/graveyard/`,
  имя файла — из таблицы.
- В листах порядок важен: я режу слева направо, сверху вниз. Не вышел
  какой-то предмет — перегенерируй лист целиком, не дорисовывай отдельно.
- Если вышло «чисто и мультяшно», допиши в том же чате:
  `Too clean, too warm and toy-like. Match the attached outbuildings exactly:
  darker, colder, dirtier, heavier weathering, rougher irregular shapes,
  muted grey-brown palette, no orange or reddish wood.`
- Если предметы слиплись:
  `Separate every item with wide empty transparent space, no overlaps.`
- Если появились надписи, буквы, «RIP», кресты:
  `No letters, no readable runes, no inscriptions, no crosses anywhere.
  Carvings are only interlace knots, serpents, sun discs and ravens.`
- Если появилась земля или трава под предметом:
  `Same on a fully transparent background, no ground, no grass, no shadow
  on the ground.`

## Общий блок (вставлять перед каждым запросом)

```
Game assets for a grim dark-fantasy action RPG.
MATCH THE ATTACHED OUTBUILDINGS SHEET EXACTLY in rendering style, materials,
level of detail, colour palette and lighting: everything must look like part
of the same set. Use the attached game screenshot only for the camera angle
and scale.
Camera: high top-down 3/4 view, orthographic (no perspective distortion),
looking down at about 45-50 degrees, like the attached screenshot: fronts
face the viewer and tops are clearly visible from above.
Style: grim, realistic dark-fantasy concept art, painterly but NOT cartoon,
NOT stylized, NOT toy-like, NOT a mobile-game look, NOT pixel art. Realistic
proportions, irregular and asymmetric shapes, heavy weathering: rain streaks,
lichen and moss on old stone, mud, soot, rot in old wood.
Palette: cold and desaturated - dark blue-grey fieldstone, near-black and
grey-brown weathered timber, olive-brown turf, grey lichen. LIGHT accents
that keep silhouettes readable at night: pale bone, bleached cloth, pale
freshly split wood, grey ash, freshly turned pale earth. Small accents of
rust and dried-blood red. NO orange or reddish wood, NO warm golden light.
Light: overcast, dim, from the top-left; soft shadows.
Setting: the old burial ground of Holmvik, a Norse trading town of the
11th-12th century, on a hill beyond a chasm. Pagan Norse burial customs:
rune stones with serpent bands, standing stones, carved wooden grave posts,
stone cists, burial mounds, ship-shaped stone settings. NO Christian
symbols: no crosses, no gothic angels, no "RIP" slabs. Carvings are only
interlace knots, serpents, sun discs (the god Baldr) and ravens.
Story: a fanatical order (black eclipse sun with a blood-red corona on its
banners) sacked the town a few days ago, and since then the dead have risen
from this graveyard as skeletons. Graves are broken open FROM INSIDE: earth
thrown up, slabs pushed aside, coffin lids split.
Output: transparent background (PNG with alpha), no ground plane, no grass
around the objects, no cast shadow on the ground, no people, no animals, no
corpses with flesh (dry old bones are fine where the text asks for them),
no text, no letters, no readable runes, nothing modern.
Scale: the hero in the screenshot is 1 unit tall; doors are about 1.3 units
tall.
```

---

## 1. keeper_house — дом смотрителя кладбища

Встаёт вместо большого двухэтажного дома слева вверху. У дома есть
интерьер (холл с лестницей, кладовая, спальни, второй этаж), поэтому
размер фиксированный. Вход — посередине передней стены, справа от центра
(туда ведёт тропа).

```
A single isolated building, the front wall facing the viewer:
the house of the graveyard keeper, the largest building on the hill. A long
two-storey Norse house: dark log ground floor on a heavy fieldstone footing,
a vertical-plank upper floor with an open wooden gallery on posts along the
front, a steep wooden-shingle roof with moss and lichen in the joints, two
short fieldstone chimneys. Small shuttered windows, no glass. The main plank
door with iron hinges sits a little right of the centre of the front wall,
under a small porch roof; above the door hangs a carved wooden raven.
A narrow outside stair climbs to the gallery at the left end.
Damage: the door forced open and hanging on one hinge, shutters torn off two
windows, a patch of shingles missing near the ridge with bare rafters
showing, soot above one window, part of the gallery railing broken.
Abandoned for a few days, not a ruin.
NO loose objects around the house: no barrels, crates, sacks, carts or
firewood - only the building itself.
Width about 11 hero heights; the house is about 6 hero heights deep; the
eaves at the front about 3.2 hero heights above the ground.
```

## 2. gravedigger_lodge — дом могильщиков

Встаёт вместо сарая справа вверху. Внутри тоже есть комната, поэтому
размер фиксированный. Вход — посередине передней стены.

```
A single isolated building, the front wall facing the viewer:
the lodge of the gravediggers - a long, low one-storey Norse house with a
loft: thick logs on a fieldstone footing, a heavy turf roof reaching low
over the walls with a smoke hole on the ridge, a wide double plank door in
the middle of the front wall, one small shuttered window on each side.
On the gable end, a lean-to workshop roof under which stand coffin planks
leaning against the wall (part of the building).
Damage: one door wing torn off, a caved-in scorched patch in the turf roof,
the window shutters smashed.
NO loose objects around the house: no barrels, crates, sacks, carts or
firewood - only the building itself.
Width about 10 hero heights; about 5.5 hero heights deep; the eaves at the
front about 1.8 hero heights above the ground.
```

## 3. barrow_gate — курган вождей со входом (будущий вход в подземелье)

Встаёт вместо склепа у южной дороги. Сейчас вход запечатан, после
подземелья откроется. Два вида в **одном** чате: сначала закрытый, потом
открытый.

Закрытый → `barrow_gate.png`
```
A single isolated object: a large ancient burial mound of the old chieftains.
A low, wide grass-and-turf mound seen from the high 3/4 camera, ringed at
its foot by a circle of grey standing stones. In the front of the mound, a
stone passage entrance: two massive upright stones and a huge lintel stone
carved with serpent bands and a sun disc, a short stone-lined passage going
into the dark under the mound. The entrance is SEALED: a great flat stone
slab stands in it, wrapped with old iron chains, a rune-carved stone on each
side. Pale bones and offerings (a broken sword, a horn) lie at the threshold.
The turf on top of the mound is torn in a few places, pale earth showing, as
if something underneath pushed upward.
Width about 12 hero heights; the mound top about 3 hero heights high; the
entrance opening about 1.8 hero heights tall.
```

Открытый (в том же чате) → `barrow_gate_open.png`
```
Now draw the SAME burial mound - same shape, stones, carvings, colours and
camera - but the entrance is now OPEN: the sealing slab has fallen forward and
lies cracked in front of the entrance, the chains are broken and scattered,
the dark stone passage goes down into blackness with a faint cold blue-grey
mist creeping out. Transparent background, no ground.
```

## 4. grave_markers — надгробия (лист из 12)

Это самые частые предметы кладбища, стоят рядами. Каждый — отдельно, лицом к
зрителю, основание — ровная линия (камень входит в землю).

```
A sprite sheet of 12 separate grave markers of a Norse burial ground, each
standing on its own, front facing the viewer, the bottom of each one a
straight horizontal line where it enters the ground:
1. a small upright grave stone, rough grey slab with a carved interlace
   border, about 0.8 hero heights tall;
2. a tall narrow standing stone (bauta stone), plain and weathered, covered
   in grey and yellow lichen, about 1.6 hero heights tall;
3. a rounded-top grave stone with a carved sun disc, about 0.9 tall;
4. a rune stone: a tall flat stone with a carved serpent band running around
   its edge, rune-like marks inside the band (no readable letters), faded
   traces of old red paint, about 1.4 tall;
5. a carved wooden grave post with a small pointed roof cap and a raven
   carved at the top, dark rotting wood, about 1.3 tall;
6. a small cairn of piled grey stones, about 0.5 tall, 0.8 wide;
7. a stone cist: a low rectangular box of four flat stones with a flat lid
   stone, about 0.5 tall, 1.6 wide;
8. a child's grave: a tiny upright stone with a small carved bird, about 0.5
   tall;
9. a broken grave stone: the top half snapped off and lying beside the
   stump;
10. a toppled grave stone lying flat on its back, pale fresh earth showing
   where it was torn out;
11. a stone statue of a cloaked warrior leaning on a sword, a guardian of the
   graves, weathered and lichen-covered, about 1.8 tall;
12. a wooden idol post carved with the stern face of a god, ravens on its
   shoulders, about 1.8 tall.
```

## 5. graves_risen — разрытые могилы и мелочи (лист из 10)

Это то, по чему видно, что мёртвые встали. Большая часть — плоские пятна на
земле. Их рисуем видом сверху под тем же углом, без высоты.

```
A sprite sheet of 10 separate items, each on its own:
1. a grave broken open from inside: a ragged pit in the ground with pale
   earth thrown up around it on all sides, a split coffin board sticking out,
   flat on the ground (seen from above at the 3/4 angle), about 1 hero height
   wide, 2 long;
2. the same kind of broken grave, a different shape, with a skeletal hand
   bone at the rim;
3. a fresh low grave mound of turned pale earth, flat on the ground, about 1
   wide, 2 long;
4. an old sunken grave: a slight hollow in the ground outlined by small
   stones, flat;
5. an open grave pit with a dirt pile and a wooden spade stuck in the pile;
6. a heavy stone sarcophagus of a chieftain with a carved serpent lid; the
   lid is pushed half aside and cracked, darkness inside, about 0.9 tall,
   2.2 long;
7. a wooden coffin stood upright on its end, the lid split open from inside,
   about 1.5 tall;
8. a small group of four grey stones of a ship-shaped stone setting, the
   stones about 0.7 tall (pieces of a stone ship outline);
9. scattered old bones and a skull, flat on the ground, about 1 wide;
10. offerings at a grave: a small stone with a horn cup, a rusted knife, and
   a few amber beads on it, about 0.5 tall.
```

## 6. cemetery_fence — ограда кладбища и ворота

Внутренние стенки участков я беру из города (сухая кладка). Здесь своя
ограда всего кладбища: каменная, с дёрном поверху, и главные ворота под
крышей. Прямые куски должны **стыковаться** в длинную линию.

**Почему два запроса.** Камера игры никогда не поворачивается: она всегда
смотрит «на север» сверху под 45–50°. Стена, уходящая от зрителя, в кадре —
**прямая вертикальная полоса**: видно почти только её верх (дёрн), края
параллельны и не сходятся. Так сделан городской `f_stone_side`. Если просить
боковой кусок на одном листе с фронтальными, GPT рисует его по диагонали, в
перспективе и с длинной боковой гранью, и угол тоже косой. Поэтому сначала
лист только фронтальных кусков (6а), потом в **новом** чате боковой кусок и
угол (6б) по образцу формы.

### 6а. cemetery_fence — фронтальные куски и ворота (лист из 7)

```
A sprite sheet of 7 separate pieces of the wall around a Norse burial ground.
EVERY piece faces the viewer squarely: it runs left-right, parallel to the
bottom edge of the image, its front face toward us and its top seen from
above. Nothing is turned at an angle, no diagonal walls, no walls going into
the distance. Every straight segment has clean vertical cut ends so segments
can be placed end to end into a long seamless wall.
1. wall segment: dark fieldstones laid without mortar, a thick cap of
   olive-brown turf on top, about 1 hero height tall, 0.7 hero heights thick,
   3 hero heights long;
2. the same wall, damaged: the middle collapsed outward, stones spilled in
   front, turf torn;
3. the main gate of the graveyard: a roofed wooden gateway (like a small
   lych-gate) between two stone wall ends, a steep shingle roof with carved
   serpent bargeboards, double plank gate wings hanging open, a hanging iron
   lantern (unlit), about 2.6 hero heights tall, 3 wide;
4. a narrow side gate: two tall carved wooden posts with raven heads, a
   plank gate between them torn half off;
5. a pair of stone gate pillars with a stone sun disc on top of each, no gate
   between them;
6. a short wall end piece: the wall stopping in a neat stone pillar;
7. a wooden picket fence segment of grave planks around a family plot, low,
   about 0.7 tall, 3 long, two planks missing.
```

### 6б. cemetery_fence_side — боковой кусок и угол (лист из 2)

**Новый чат.** Кроме двух обычных картинок приложи ещё две:
- `refs/side_wall_ref.png` — городской `f_stone_side`, образец **формы и
  ракурса** (не стиля и не камней);
- готовый `cemetery_fence.png` из 6а — чтобы камни, дёрн и толщина совпали.

Общий блок вставлять как обычно, затем:

```
Two more pieces of the SAME graveyard wall as on the attached wall sheet
(cemetery_fence.png): same fieldstones, same thick olive-brown turf cap, same
colours, same thickness. The attached narrow strip (side_wall_ref.png) is a
wall of another set: copy ONLY its shape and angle, not its stones.

How the game camera works: it NEVER rotates. It always looks straight north,
tilted down 45-50 degrees, orthographic. So a wall that runs north, away
from the viewer, appears in the image as a STRAIGHT VERTICAL STRIP going
straight up the image. It does NOT go diagonally, does NOT lean, does NOT
turn toward the viewer, has NO vanishing point and does NOT get narrower or
smaller with distance: its left and right edges are two straight, parallel,
vertical lines, and the strip is exactly as wide at the top as at the
bottom. We look down on the TOP of this wall, almost like on a map.

1. SIDE segment: a narrow vertical strip, about 4.5 times taller than wide
   (width = the wall's thickness, about 0.7 hero heights; length 3 hero
   heights along the ground). Almost all of it is the top of the wall seen
   from above: the turf cap running straight up the strip, with fieldstones
   peeking out along both edges. At most a very thin sliver of the wall's
   stone side face shows along the right edge - NOT a wide side face. The
   near end face of the wall is NOT shown. The TOP and BOTTOM edges are
   straight horizontal cuts through the whole wall, so copies placed one
   above another join into one seamless long wall.
2. corner piece, an L: from the corner the wall runs to the RIGHT exactly
   like segment 1 of the attached sheet (front face toward the viewer, 1.5
   hero heights long, horizontal), and from the same corner the wall runs
   straight UP the image exactly like piece 1 here (a vertical strip of turf
   seen from above, 1.5 hero heights long). In the image the two arms meet at
   a perfect right angle: one arm perfectly horizontal, the other perfectly
   vertical. The right end of the horizontal arm is a clean vertical cut, the
   top end of the vertical arm a clean horizontal cut.
```

Если стена всё равно вышла косой, допиши в том же чате:
```
The side wall is still drawn at an angle. Redraw it as a perfectly vertical
strip: the left and right edges are straight vertical lines, it is exactly as
wide at the top as at the bottom, it does not lean, turn or shrink. We see
the turf on top of the wall from above, like on a map, and almost none of its
side.
```

Правый передний угол — зеркальное отражение этого. Задние углы отдельно не
нужны: там фронтальная стена просто перекрывает верхний конец боковой полосы.

## 7. graveyard_camp — лагерь могильщиков и застава ордена (лист из 12)

Лагерь могильщиков (слева вверху, три костра) брошен в спешке. Застава
ордена (справа внизу, у дороги) тоже пуста — её смели мертвецы. Огонь в
кострах **не рисовать**: игра ставит своё живое пламя.

```
A sprite sheet of 12 separate camp items, each on its own:
1. an intact A-frame tent of stitched grey-brown hides and wool on wooden
   poles, the front flap tied open, about 1.6 hero heights tall, 2 wide;
2. a lean-to shelter: a sloping roof of branches and hides on two forked
   posts, a fur bedroll under it, about 1.4 tall, 2 wide;
3. a campfire WITHOUT FLAME: a ring of blackened stones, half-burnt logs
   crossed in the middle, grey ash, a few dark coals, flat and low, about
   1 hero height wide;
4. a second campfire without flame, a different shape: a pit with a few
   charred logs and a pile of grey ash;
5. a cooking tripod of three branches with an iron cauldron hanging on a
   chain (no fire under it), about 1.3 tall;
6. a rack of gravedigging tools: spades, a pick and a mattock leaning on a
   crossbar, about 1.3 tall;
7. a stack of four unfinished coffins of pale rough planks, about 1 tall,
   2 long;
8. a drying rack of poles with grey cloths and a hanging lantern, about 1.5
   tall;
9. the tent of the order: a tall square tent of black cloth on a pole, a
   painted black eclipse sun with a blood-red corona on its front flap, the
   cloth slashed and one side collapsing, about 2 tall, 2 wide;
10. a war banner of the order on a tall pole stuck in the ground: black cloth
   with a black eclipse sun and blood-red corona, torn, about 2.5 tall;
11. a weapon rack of the order with two spears and a shield, knocked askew,
   about 1.3 tall;
12. a low barricade of sharpened stakes and a cart wheel across the road,
   about 0.9 tall, 2.5 long.
```

---

## 8. (по желанию) merchant_wagon — телега торговца

Торговец на кладбище — чёрная крытая телега с черепом. Стоит у дороги, это
магазин игры. Если хочешь и её в стиле города:

```
A single isolated object, side facing the viewer: a wandering merchant's
covered wagon, stopped by the road. A heavy four-wheeled Norse wagon of
dark weathered timber with a hooped canvas cover of dark grey waxed cloth,
patched; bundles of furs, rope coils, pots and lanterns tied to its sides; a
small carved bone talisman and a cluster of raven feathers hanging at the
front. No horse (unharnessed), the shafts resting on the ground. Clean, not
damaged - the merchant still lives here. About 2 hero heights tall, 4 long.
```

---

## Сделано (2026-12-03)

Пришли листы 3–8 и запросы 6а/6б (ограда — первый вариант листа, с тёмным
фоном: фон вырезан при нарезке). Дома (запросы 1–2) не генерировались —
на их местах прежние дома.

- `tools/graveyard_art.gd -- atlas` → `textures/graveyard_hd.png/.json`
  (47 предметов), `-- apply` переодевает `Levels/graveyard/graveyard_location.tscn`
  (всегда от копии `textures/src/graveyard_location_before_art.tscn.txt`),
  потом `normal_bake.gd -- graveyard_hd` и `bake_navmesh.gd`.
- Надгробия, статуи, саркофаги — новые; перед частью камней разрытые и
  свежие могилы, кости, подношения.
- Деревья, кусты, пни, камни, ростки — лес карты (слой `Forest` в локации),
  кромка леса добита, кроны перед палатками/фургоном/воротами убраны.
- Ограды — каменная с дёрном, у проходов столбы, на главной тропе ворота под
  крышей, у знамён ордена калитка.
- Склеп с дороги убран, курган — в лунном саду, над ним каменный корабль.
- Лагерь могильщиков и застава ордена — палатки, костровища, стойки,
  гробы, знамёна; разбиваемые бочки/скамьи/дрова — из атласов города.
- Фургон торговца, костры сохранения — камни клятвы.

## Что будет дальше (мне, когда пришлёшь картинки)

- Режу листы, кладу в атлас кладбища, заменяю старые штампы. Те же места
  на карте, та же коллизия под основаниями.
- Деревья, кусты и траву кладбища меняю на лес карты.
- Костры сохранения — на камни клятвы. Пламя костров лагеря — `fire_fx`.
- Дома: новые фасады на старые места. **Интерьеры** нарисованы из старого
  листа комнат, и после новых фасадов они будут выбиваться. Их — отдельной
  партией промптов, если скажешь.
- Курган: закрытый — сейчас; открытый и сам вход в подземелье — вместе с
  подземельем и боссом.
