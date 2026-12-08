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

> Устарело: дома теперь одноэтажные — бери запрос Д1 из «Партии 2» ниже.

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

> Устарело: бери запрос Д2 из «Партии 2» ниже.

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

## Сделано (2026-12-05): земля

- Трава, тропы и площадки кладбища — земля Хольмвика: шейдер
  `shaders/graveyard_ground.gdshader` берёт те же плитки `ground_layers`, в
  мировых координатах (на краю локации шва с травой карты нет), пятна травы —
  по шумам карты, края троп волнистые. Рельеф и ветер в траве — как в городе.
- Старые пятна-тайлы `GroundDetail` и пиксельные камешки убраны, коса у
  тачки — инструменты фермы. Делает шаг `_ground()` в
  `tools/graveyard_art_apply.gd` (перезапуск `-- apply` даёт тот же
  результат). Коллизия не менялась, навмеш пересобирать не нужно.

## Сделано (2026-12-05): дома партии 2

- Все 6 картинок партии 2 лежат в `textures/src/hd/graveyard/` (`.webp`, на
  белом фоне — его вырезает `art_util.key_white`).
- Дом смотрителя и дом могильщиков — картинки атласа `graveyard_hd`
  (`h_keeper`, `h_lodge`) на месте старых `RuinHouse` / `Barn`; у них окно
  прозрачности и нормали карты, как у остального арта.
- Интерьеры одноэтажные: второй этаж, лестница и `CollidersUpper` убраны.
  Комнаты собирает `tools/graveyard_houses.gd` из пола, кусков стен и мебели
  (`textures/graveyard_rooms_keeper.png`, `graveyard_rooms_lodge.png`,
  раскладка и коллизия — `graveyard_rooms.json`). Дом смотрителя: спальня,
  кладовая и зал с очагом, дверь в зал; дом могильщиков — одна мастерская,
  справа навес с досками для гробов.
- Планировка новая (комнаты подогнаны под картинки: дома ниже прежних),
  проёмы между комнатами 46 px — навмеш перепечён, враги проходят во все
  комнаты.
- Правка раскладки: `HOUSES` в `tools/graveyard_houses.gd`, затем
  `--import` и `graveyard_art.gd -- apply`, навмеш.
- Вокруг домов трава гуще: под локацией у карты голая земля, шейдер земли
  получает участки `GRASS_RECTS` (`graveyard_art_apply.gd`) с мягким рваным
  краем; тропа к двери остаётся.

## Партия 2 (2026-12-05): одноэтажные дома и интерьеры

Трава и тропы кладбища уже переведены на землю Хольмвика: новый арт для них не
нужен. Старыми остались **два дома и их интерьеры**. В дом можно зайти:
снаружи он растворяется, и видны комнаты.

Оба дома теперь **одноэтажные**, интерьер — только на одном этаже: второй этаж
и лестница дома смотрителя убираются. Планировка комнат (стены, двери —
коллизия) остаётся прежней. Нового арта 6 запросов:

| № | Файл | Что | Вид |
|---|---|---|---|
| Д1 | `keeper_house.png` | дом смотрителя | спереди |
| Д2 | `gravedigger_lodge.png` | дом могильщиков | спереди |
| И1 | `interior_floor.png` | бесшовный дощатый пол (1 плитка) | сверху |
| И2 | `interior_walls.png` | лист: 6 кусков стен изнутри | лист |
| И3 | `interior_props_home.png` | лист: 8 вещей жилого дома | лист |
| И4 | `interior_props_work.png` | лист: 8 вещей мастерской могильщиков | лист |

### Как генерировать (важно для качества)

- **Один запрос — один новый чат.** Приложи **три** картинки (все в
  `reference_map_level/textures/src/hd/`):
  - `refs/holmvik_angle_ref.png` — лист домов города: **ракурс**;
  - `houses_v6/longhouse.png` — готовый дом города: **ракурс и стиль**
    (главный образец, ему GPT следует лучше всего);
  - `refs/holmvik_buildings_style_ref.webp` — стиль материалов.
- Вставь подряд в одном сообщении: **общий блок** (выше, «Общий блок»), потом
  **блок чистоты**, потом **блок ракурса** (оба ниже), потом **блок
  запроса**.
- Формат: квадрат или широкий кадр, самое большое разрешение. Фон — настоящая
  прозрачность (PNG).
- Файлы клади в `reference_map_level/textures/src/hd/graveyard/` под именами
  из таблицы.
- Листы мебели нарочно по 8 вещей, а не по 12: чем меньше предметов на листе,
  тем крупнее и детальнее каждый.

**Проверь картинку, прежде чем сохранять:**
1. Фон прозрачный, а не нарисованная серо-белая «шахматка». Если шахматка —
   допиши фразу Ф1 ниже.
2. Вокруг предмета нет белой или цветной каймы и нет пятна земли или тени
   под ним.
3. Ничего не обрезано краем картинки, предметы не касаются друг друга.
4. Нет надписей, букв, водяных знаков, рамки.
5. Дом стоит фасадом прямо к нам: боковой стены не видно, конёк крыши
   горизонтальный. Дверь — где сказано в запросе.
5а. **Ракурс как у города.** Крыша (вид сверху) занимает верхние ~2/3
   высоты картинки, стена — нижнюю ~1/3; у труб видно открытое квадратное
   жерло сверху. Если стена занимает половину картинки и дом выглядит «как
   фасад спереди» — допиши фразу Ф7.
6. Пол и стены бесшовные: у плитки левый край продолжается правым, верхний —
   нижним.

Не вышло — допиши в том же чате одну из фраз:
- Ф1 (шахматка/белый фон): `The background must be real transparency (alpha
  channel), not a drawn checkerboard and not white. Same image again on a
  truly transparent background.`
- Ф2 (кайма, земля, тень): `Remove the ground patch, the cast shadow and the
  light outline around the object. Clean hard edge straight into
  transparency.`
- Ф3 (обрезано, слиплось): `Keep everything fully inside the image with a
  wide empty margin. Separate every item with wide empty space, no overlaps.`
- Ф4 (дом повёрнут углом): `The front wall must face the viewer squarely,
  parallel to the bottom edge of the image. No side wall visible, the roof
  ridge perfectly horizontal.`
- Ф5 (видны швы у плитки): `It must tile seamlessly: the left edge continues
  exactly into the right edge and the top edge into the bottom edge. No
  border, no vignette, even lighting across the whole tile.`
- Ф6 (слишком чисто/мультяшно): та же фраза, что в первой партии («Too clean,
  too warm and toy-like…»).
- Ф7 (камера низко, «фасад спереди»): `The camera is too low - this looks
  like a front elevation. Redraw the SAME house from much higher above,
  exactly like the attached longhouse: we look down onto the roof, the roof
  fills the upper two thirds of the picture, the front wall is only a short,
  foreshortened strip in the lower third, the chimney tops are seen from
  above as open squares. Keep everything else the same.`

### Блок ракурса (вставлять после блока чистоты в каждом запросе партии 2)

```
CAMERA - the most important requirement. Copy the camera of the attached
longhouse picture and of the attached sheet of houses EXACTLY. This is a
building sprite for a top-down action RPG seen from high above, like in
Diablo or Pillars of Eternity - NOT a front elevation, NOT an eye-level
view, NOT a low 3/4 view.
- The camera looks DOWN from high above, about 55-60 degrees below the
  horizon (this replaces any other angle mentioned above), orthographic, no perspective: vertical lines stay vertical and
  parallel, nothing gets smaller with distance.
- The front wall faces the viewer squarely, parallel to the bottom edge of
  the image; the side walls are not visible.
- We look down ONTO the roof: the roof seen from above fills the UPPER
  60-70 PERCENT of the picture height, its ridge runs along the top. The
  front wall is foreshortened into a short, wide strip in the LOWER 30-40
  PERCENT of the picture.
- Chimneys are seen from above: their open square tops are visible. The
  porch roof is also seen from above.
- Do NOT draw the house as seen standing in front of it: if the front wall
  takes half of the picture or more, the camera is wrong.
For pieces seen from inside a room: the same camera - floors and the tops
of furniture are clearly seen from above, upright faces (the inner face of
the back wall, the fronts of furniture) are short and foreshortened.
```

### Блок чистоты (вставлять после общего блока в каждом запросе партии 2)

```
QUALITY AND CLEANLINESS - this is a production game asset:
- a real transparent background (alpha channel), NOT a drawn checkerboard,
  NOT white, NOT grey;
- crisp clean edges going straight into transparency: no white or coloured
  halo, no glow, no outline, no soft fringe;
- no cast shadow on the ground, no ground patch, no grass, no dirt under the
  objects;
- everything fully inside the image with a wide empty margin, nothing cut
  off by the border;
- separate objects never touch or overlap;
- no duplicated, melted, merged or floating parts, no extra limbs on
  furniture, symmetric things are properly symmetric, straight beams are
  straight, every plank and stone is clearly shaped;
- no text, no letters, no runes that could be read, no watermark, no
  signature, no frame, no border, no labels, no numbers;
- everything on one image is drawn at the same scale, from the same camera
  and with the same light from the top-left;
- sharp and highly detailed, but still readable when shown small in the game.
```

### Д1. keeper_house — дом смотрителя (одноэтажный)

Встаёт на место большого дома слева вверху. Внутри три комнаты в ряд: две
малые слева и большая справа. Дверь в большую комнату — **правее середины**
(60 % ширины от левого края). Картинка вытянута в ширину, примерно **2 : 1**,
как `longhouse.png`.

```
A single isolated building seen from high above exactly like the attached
longhouse: its front wall facing the viewer squarely, parallel to the bottom
edge of the image, no corner view, no side wall visible, the roof ridge
perfectly horizontal, the roof seen from above filling the upper two thirds
of the picture.
The house of the graveyard keeper: a long, ONE-STOREY Norse house - there is
NO upper floor, NO gallery, NO second row of windows. Dark weathered log
walls on a low heavy fieldstone footing, a steep wooden-shingle roof with
moss and grey lichen in the joints and a fieldstone chimney at the left end,
a second smaller chimney near the right end. Inside there are three rooms in
a row, so the front wall shows: one small shuttered window for each of the
two smaller rooms on the left half, and on the right half a larger shuttered
window next to the main door.
The main plank door with iron hinges stands RIGHT OF THE CENTRE of the front
wall, about 60 percent of the width from the left edge, under a small porch
roof on two carved posts; a carved wooden raven above the door; two flat
stone steps in front of it.
Damage: the door forced open and hanging on one hinge, shutters torn off one
window, a patch of missing shingles with a few bare rafters, soot above one
window. Abandoned for a few days, not a ruin.
Only the building itself: no fence, no barrels, crates, sacks, carts,
firewood or tools around it, and it stands on nothing.
The whole picture is about 2:1 (width to height including the roof), like
the attached longhouse. Width about 11 hero heights, the house is about 6
hero heights deep, the eaves at the front about 2 hero heights above the
ground, the door about 1.3 hero heights tall.
```

### Д2. gravedigger_lodge — дом могильщиков (одноэтажный)

Встаёт на место сарая справа вверху. Внутри одна большая комната. Дверь —
**левее середины** (40 % ширины от левого края), пристройка-мастерская — у
**правого** торца. Картинка примерно **2 : 1**, как `longhouse.png`.

```
A single isolated building seen from high above exactly like the attached
longhouse: its front wall facing the viewer squarely, parallel to the bottom
edge of the image, no corner view, the roof ridge perfectly horizontal, the
turf roof seen from above filling the upper two thirds of the picture.
The lodge of the gravediggers: a long, low, ONE-STOREY Norse house with ONE
big room inside, NO upper floor. Thick dark logs on a fieldstone footing, a
heavy turf roof reaching low over the walls, with a smoke hole on the ridge.
A wide double plank door LEFT OF THE CENTRE of the front wall, about 40
percent of the width from the left edge; one small shuttered window on each
side of the door. On the RIGHT gable end, an open lean-to workshop roof on
two posts, under which stand pale coffin planks leaning against the wall
(part of the building, not loose).
Damage: one door wing torn off and lying flat against the wall, a caved-in
scorched patch in the turf roof, the window shutters smashed.
Only the building itself: no fence, no barrels, crates, sacks, carts,
firewood or tools around it, and it stands on nothing.
The whole picture is about 2:1 (width to height including the roof), like
the attached longhouse. Width about 10 hero heights including the lean-to, the house about 5.5 hero
heights deep, the eaves at the front about 1.8 hero heights above the
ground, the door about 1.3 hero heights tall.
```

### И1. interior_floor — пол (одна бесшовная плитка)

Отдельным запросом: так плитка выходит ровнее и без швов. Из неё собираю пол
всех комнат.

```
ONE square seamless texture tile, filling the whole image edge to edge (this
one is NOT on a transparent background): the wooden plank floor inside an
old Norse house, seen from straight above. Wide hand-hewn planks running
left-right, dark grey-brown weathered wood, worn paths, a few scuffs, old
stains and a little straw and dirt in the joints, two or three plank ends
with iron nails. Even, flat, soft light over the whole tile - no vignette,
no strong shadows, no objects on it, no rugs, no border.
It MUST tile seamlessly in both directions: the left edge continues exactly
into the right edge, the top edge into the bottom edge.
The tile shows a patch of floor about 4 hero heights wide.
```

### И2. interior_walls — стены изнутри (лист из 6)

Крыши у дома изнутри нет — мы смотрим в комнаты сверху, как в разрезе. Дальнюю
(северную) стену видно изнутри; боковые и ближнюю стены видно только сверху, по
срезу брёвен.

```
A sprite sheet of 6 separate pieces of the walls of a Norse log house, seen
from INSIDE the rooms from the same high top-down 3/4 camera, the roof
removed (a cutaway view into the rooms). Same dark weathered logs on a
fieldstone footing as the attached sheet.
1. the inner face of the far (back) wall: a straight horizontal strip, dark
   logs above a fieldstone footing, a heavy beam along the top, it must tile
   seamlessly left-right, about 1.4 hero heights tall and 4 wide;
2. the same back wall strip with a small shuttered window in the middle;
3. the same back wall strip with a cold stone hearth built into it: a
   fieldstone fireplace, grey ash, an iron pot hanging on a chain;
4. the top of a side wall seen from above: a narrow VERTICAL strip showing
   only the cut tops of the logs, straight parallel edges, the same width at
   the top and at the bottom, it must tile seamlessly up-down, about 0.4
   hero heights wide and 4 long;
5. the top of the near (front) wall seen from above: a narrow HORIZONTAL
   strip, only the cut tops of the logs, about 0.4 hero heights tall and
   4 wide, it must tile seamlessly left-right;
6. a door frame in the near wall seen from above: the same strip as piece 5
   with an opening about 1 hero height wide in the middle, a worn threshold
   beam and the plank door standing open inward.
```

### И3. interior_props_home — вещи жилого дома (лист из 8)

```
A sprite sheet of 8 separate pieces of furniture inside the house of an
old graveyard keeper in a Norse village, seen from the same high top-down
3/4 camera, abandoned in a hurry a few days ago. Arranged in a neat grid of
4 columns and 2 rows with wide empty space between items.
1. a box bed against a wall with grey furs and a rumpled wool blanket, about
   1 hero height wide, 2 long;
2. a heavy trestle table with a bench on each side, a few wooden bowls, a
   horn cup and a candle stub on it, about 2.5 hero heights long;
3. a wall shelf with clay pots, jars, bundles of dried herbs and a small
   carved raven;
4. a sea chest with iron bands, lid ajar, old cloth hanging out;
5. a simple carved wooden chair with a sheepskin on it;
6. a loom standing against a wall with an unfinished grey cloth;
7. a large bear fur rug lying flat on the floor, seen from above;
8. a water barrel with a ladle and a wooden bucket beside it.
```

### И4. interior_props_work — мастерская могильщиков (лист из 8)

```
A sprite sheet of 8 separate items inside the workshop of the gravediggers
in a Norse village, seen from the same high top-down 3/4 camera, abandoned in
a hurry a few days ago. Arranged in a neat grid of 4 columns and 2 rows with
wide empty space between items.
1. an unfinished pale wooden coffin resting on two trestles, its lid leaning
   against it, curled wood shavings on the floor under it;
2. a heavy carpenter's workbench with a plane, a mallet, chisels and a saw;
3. a rack of gravedigging tools against a wall: two spades, a pick and a
   mattock;
4. a stack of pale rough coffin planks lying flat;
5. a pile of firewood logs;
6. two barrels and a tied grain sack;
7. a low cot with a straw mattress and a grey blanket;
8. a small table with an iron lantern (unlit), a coil of rope and a whetstone.
```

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

## Партия 3 (2026-12-06): боковые секции ограды

Вердикт по стилю: фронтальные куски ограды (6а) подходят, а боковые (`w_side`)
нет. Прошлый промпт 6б просил «только верх стены, почти без боковой грани».
Так и вышло: ровный жгут дёрна без видимой высоты, который в игре читается как
полоса, лежащая на траве. У городской боковой стены (`refs/side_wall_ref.png`)
видна каменная боковая грань, поэтому она стоит, а не лежит. Перерисовываем
боковые куски с гранью и добавляем ближний торец стены.

| № | Файл | Что |
|---|---|---|
| О1 | `cemetery_fence_side2.png` | лист из 3: две боковые секции (грань справа и слева) и ближний торец |

### Как генерировать

- **Новый чат.** Приложи четыре картинки:
  - `src/hd/graveyard/cemetery_fence.webp` — готовый лист 6а: **камни, дёрн,
    цвет и толщина** (главный образец);
  - `src/hd/refs/side_wall_ref.png` — городская боковая стена: **форма и
    ракурс** (камни не копировать);
  - `src/hd/refs/holmvik_style_v6_ref.png` — кадр из игры: масштаб;
  - `src/hd/refs/holmvik_buildings_style_ref.webp` — стиль материалов.
- Вставь подряд: **общий блок**, **блок чистоты** (из партии 2), потом блок
  запроса ниже. Блок ракурса партии 2 **не** вставлять: он про дома.
- Формат: **вертикальный** кадр (например, 1024×1536), самое большое
  разрешение, прозрачный фон.
- Файл положи в `reference_map_level/textures/src/hd/graveyard/` как
  `cemetery_fence_side2.png` (или `.webp`). Старый `cemetery_fence_side` не
  трогай.

**Проверь, прежде чем сохранять:**
1. Обе секции — ровные вертикальные полосы: края не сходятся, низ такой же
   ширины, как верх, ничего не наклонено.
2. В каждой секции видны **две части**: сверху дёрн (как шапка у фронтальных
   кусков) и вдоль одного края — узкая каменная грань из тех же камней, что в
   6а. У секции 1 грань справа и в тени, у секции 2 — слева и светлее.
3. Верхний и нижний обрезы прямые и горизонтальные: копии, поставленные друг
   над другом, сходятся без шва.
4. Торец (3) по камням и дёрну такой же, как фронтальная стена 6а, только
   узкий, и сверху от него уходит вверх короткий кусок боковой секции.
5. Фон прозрачный, без шахматки, каймы, земли и тени под стеной.

### Блок запроса О1

```
Three more pieces of the SAME graveyard wall as on the attached wall sheet
(cemetery_fence.webp): the same dark dry-laid fieldstones, the same thick
olive-brown turf cap with grass hanging over the edges, the same colours,
the same height (about 1 hero height) and thickness (about 0.7 hero
heights). Match that sheet so closely that the pieces look cut from the same
wall. The attached narrow stone strip (side_wall_ref.png) is a wall of
another set: copy ONLY how it shows its height - a visible stone side face
along one edge - not its stones.

How the game camera works: it NEVER rotates. It always looks straight north,
tilted down 45-50 degrees, orthographic. A wall that runs north, away from
the viewer, appears as a STRAIGHT VERTICAL STRIP going straight up the
image: no diagonal, no lean, no vanishing point, exactly as wide at the top
as at the bottom, left and right edges are straight parallel vertical lines.

The previous attempt looked flat, like a rope of turf lying on the grass,
because it showed only the top. This time the wall must clearly STAND: it is
a solid stone wall about 1 hero height tall, and we see both its top and one
of its long stone sides.

1. SIDE segment, stone face on the RIGHT: a vertical strip about 4 times
   taller than wide, 3 hero heights long along the ground. The left two
   thirds of the strip width is the top of the wall seen from above: the
   olive-brown turf cap running straight up, stones peeking out at its
   edges, grass hanging a little over both edges. The right third is the
   wall's long stone side face, foreshortened: fieldstones in courses like
   on the front of the attached wall, in shadow (the light comes from the
   top-left), darker at the bottom where the wall meets the ground, a few
   tufts of moss in the joints. The boundary between turf and side face is
   a slightly irregular overhang of turf, not a ruler-straight line.
2. SIDE segment, stone face on the LEFT: the same wall, but the stone side
   face is the left third of the strip and it is LIT (the light comes from
   the top-left), the turf top is the right two thirds. Do not just mirror
   piece 1: the stones and turf are different, the lighting is correct.
For both segments: the TOP and BOTTOM edges are straight horizontal cuts
through the whole wall, so copies placed one above another join into one
seamless long wall. No end faces, no pillars, no gaps, no damage, no plants
growing out to the sides: evenly built along the whole length so any part
of it can be repeated.

3. NEAR END of a side wall: the south end of the same wall, where it stops
   facing the viewer. Bottom part: the end face of the wall turned squarely
   toward the viewer, built exactly like the front of the attached wall
   segment (stone courses, turf cap overhanging on top), but only as wide as
   the wall is thick (0.7 hero heights) and about 1 hero height tall. From
   its top a short piece of the side wall (1 hero height long) runs
   straight UP the image, exactly like piece 1 (turf top on the left, stone
   side face on the right). The top end of that piece is a clean horizontal
   cut so it joins piece 1 above it.

Arrange the three pieces left to right in one row with wide empty space
between them, all at the same scale.
```

Если вышло косо или полосы сужаются кверху, допиши в том же чате:
```
The side walls are drawn at an angle or in perspective. Redraw them as
perfectly vertical strips: straight vertical parallel edges, exactly as wide
at the top as at the bottom, no lean, no turn, no shrinking. Keep the turf
top and the stone side face.
```

Если боковой грани снова нет или она тоньше трети полосы:
```
The wall still looks flat. Make the stone side face clearly visible: it
takes one third of the strip width along the whole length, built of the
same fieldstones as the front of the attached wall, so the wall reads as
standing about 1 hero height tall.
```

**Что сделаю, когда пришлёшь:** порежу лист в атлас (`w_side_r`, `w_side_l`,
`w_side_end`). Секцию выберу по стороне ограды: у левой стены участка грань
справа (видна изнутри участка), у правой — слева. Торец поставлю на нижние
концы боковых стен, которые не упираются во фронтальную. Ширину полосы
подниму с 26 до ~36 px мира (добавилась грань), коллизия останется прежней.

## Сделано (2026-12-06): партия 3, боковые секции ограды

- Лист `cemetery_fence_side2.png` (фон уже прозрачный) нарезан в атлас:
  `w_side_r`, `w_side_l` (36×135 px мира), `w_side_end` (38×102). Скруглённые
  концы полос срезаны (`STRIP_CUT`: сверху 5,5 %, снизу 3 %; у торца только
  сверху).
- Сторона грани выбирается в `_side_of` (graveyard_art_apply.gd): грань
  смотрит внутрь участка: 9 стен с гранью справа, 6 — слева. Торец ставится
  на нижний конец стены, который не упирается во фронтальную ограду
  (`_open_end`), — 12 торцов (проходы между участками).
- Старый `w_side` остался в атласе, но не используется. Коллизия прежняя,
  навмеш не менялся.
