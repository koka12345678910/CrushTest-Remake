# Хольмвик — партия 7: скалы, пропасть, мост, лестницы и массивные стены

2026-12-06. Восток за городом (скалы плато, кромка пропасти, мост к кладбищу,
лестницы) и, на потом, новые стены Хольмвика. Снимки «как сейчас» лежат
в общей папке заметок `graveyard_shots/east/`.

## Вердикт: что не подходит и почему

| Что | Как сейчас | Почему выбивается | Что просим |
|---|---|---|---|
| **Скалы плато** (`cliff_ledge.png`) | светло-серый сланец с ровным узором «пластин», ярко-зелёный гребень | Светлее земли и холоднее города. Один и тот же мелкий узор по всей длине выглядит как обои, а не как скала. Гребень травы ярче всего, что вокруг, поэтому стена читается как бордюр клумбы | тёмный мокрый гранит в серо-буром тоне, крупные массы, глубокие трещины почти до чёрного, низ в тени; гребень из тёмно-оливкового дёрна с корнями, в тон земли |
| **Кромка пропасти** (`cliff_chasm.png`) | местами тонкая полоска камня, местами одна трава до самого края | Пропасть выглядит дырой в траве, а не обрывом: почти не видно стен, уходящих вниз. Ступенчатые края — это код (маска пропасти); новый арт сам по себе их не уберёт | короткая, но тяжёлая скальная стена вниз, которая к низу уходит в черноту. Края маски сглажу в коде |
| **Бездна** | светло-серый дым с завитками | Похожа на реку дыма, а не на бездонную тьму | это код: потемнить заливку к центру, дым оставить у кромки. Генерировать не надо |
| **Мост через пропасть** (`bridges/stone_viaduct.png`) | чистый симметричный виадук, балясины с шарами, арки обрываются ровной линией | Шары и балясины — итальянское Возрождение, а не север XI–XII века. Мост новенький, хотя вокруг город после штурма. Опоры кончаются в воздухе, хотя под мостом бездна | грубый древний северный мост из тёсаного гранита: опоры уходят вниз во тьму, парапет из плит с провалами, резные столбы, цепи, следы боя |
| **Лестницы** (`stairs_v2_*`) | светло-бежевые круглые «пряничные» камни, жёлтый мох | Самый мультяшный элемент на карте: цвет песчаника, ровные булыжники, игрушечные пропорции. Лестница не вырублена из скалы, а приставлена к ней | ступени, вырубленные в той же тёмной скале: стёртые середины, сколы, грязь, щёки из природного камня |
| **Стены Хольмвика** (`props_v4/wall_*`) | высота ≈ 2,4 героя, ниже двухэтажных домов, одинаковые пролёты деревянной галереи | Стена ниже домов не держит город: читается как забор вокруг двора. Повтор одного пролёта бьёт в глаза. Сверху виден только козырёк галереи, а толщины стены нет | крепостная стена в ≈ 5 героев высотой: скошенный цоколь из огромных блоков, машикули, зубцы, видимый сверху боевой ход, контрфорсы; башни и ворота в 1,5–2 раза выше стены |

Главное правило всей партии: **тон тёмный, тёплый серо-бурый, как у города**.
Самый светлый камень — средне-серый, ничего близкого к белому. Трава
приглушённая, оливково-бурая, осенняя — не зелёная.

## Как генерировать

- **Один раздел — один новый чат и одна картинка.** Предмет занимает почти
  всю картинку, поэтому всё разрешение уходит в детали.
- Отправить: **общий блок** (А для природы и моста, Б для стен) + **блок
  раздела**, подряд, одним сообщением.
- Референсы лежат в `reference_map_level/textures/src/hd/refs/`; в каждом
  разделе написано, какие приложить. Новые с этой партией:
  - `ground_tone_ref.png` — земля и трава с карты (под неё подгоняется гребень);
  - `chasm_bridge_ref.png` — пропасть и нынешний мост (ракурс и пролёт);
  - `wall_scale_ref.png` — нынешняя стена рядом с домами (новая должна быть
    вдвое выше).
- Фон прозрачный. Если вышел белый или серый — не страшно, уберу. Главное,
  чтобы вокруг предмета не было земли и травы.
- Файлы класть туда, куда указано в разделе. Старые не удалять: новые имена
  с `_v2`/`_v3`.

---

## Общий блок А — скалы, пропасть, мост, лестницы

```
Game asset for a grim dark-fantasy action RPG, seen from a high top-down 3/4
camera, orthographic (no perspective distortion), looking down at about 45-50
degrees: vertical faces are seen from the front, horizontal surfaces (grass,
deck, steps) are clearly visible from above. Use the attached screenshots ONLY
for camera angle, scale and the colour of the ground — not for style.
Art direction: realistic, heavy, grim Scandinavian landscape painted like
high-end dark-fantasy concept art. NOT cartoon, NOT stylized, NOT toy-like,
NOT a mobile-game look, no clean outlines, no rounded "cookie" stones.
Rock: dark weathered granite and gneiss of a northern fjord coast — big
irregular masses, deep vertical joints and cracks falling into near-black
shadow, sharp broken edges, wet dark rain streaks, grey-green lichen, dark
olive moss only in cracks and on ledges. Colour: dark warm grey-brown, low
saturation; the brightest lit stone is only mid-grey, nothing pale or
whitish. Grass and turf: dark olive-brown dying autumn grass and black soil,
matching the attached ground screenshot exactly — NOT bright green, NOT yellow.
Light: overcast, dim, from the top-left; strong ambient occlusion, the lower
parts and the undersides sink into deep shadow.
Very high detail and crisp: sharp stone edges, no blur, no soft painterly
smudging, no depth of field. Transparent background (PNG with alpha) outside
the object. No people, no animals, no text, no fog, no glow, nothing modern.
Hero scale: the character in the reference screenshot is 1 unit tall.
```

## Общий блок Б — стены Хольмвика (для раздела 5)

```
Single game asset for a grim dark-fantasy action RPG, high top-down 3/4
camera, orthographic (no perspective distortion), looking down at about 45-50
degrees, exactly like the attached screenshots (use them ONLY for camera angle
and scale). Match the attached Holmvik style image in colour and weathering.
Subject: the fortress of Holmvik, a Norse regional stronghold (11th-12th
century) built to resist kings, stormed a few days ago by a fanatical order.
The fortifications must feel MASSIVE, ancient and oppressive: huge rough-hewn
granite blocks (each bigger than a man), a thick sloped (battered) plinth at
the base, deep-set narrow arrow loops, heavy stone corbels, tall merlons, real
mass and thickness. Asymmetric and irregular, repaired over centuries: patches
of different masonry, timber repairs, iron cramps. Siege damage: impact
craters from catapult stones, arrow shafts stuck in the mortar, soot streaks
running up from the loops, black tar drips, a few fallen merlons.
Palette: dark warm grey-brown stone, almost black weathered timber, soot,
moss only in joints, small accents of rust and dried-blood red. Overcast dim
light from the top-left, deep shadows under corbels and in the crenels.
Art direction: realistic heavy dark-fantasy concept art — NOT cartoon, NOT
toy-like, NOT clean, NOT a mobile-game look.
Very high detail and crisp: every block and plank sharply defined, no blur,
no painterly smudging, no depth of field. ONE object only, centred, filling
about 90% of the image width. Transparent background (PNG with alpha). No
ground, no grass, no shadow on the ground, no smoke, no fire, no people, no
text.
```

---

## 1. `cliff_ledge_v2` — стена плато (бесшовная полоса)

Приложить: `ground_tone_ref.png`, `stairs_gap_ref.png`.
Формат: широкий 1536×1024 (полосу я вырежу). Положить: `textures/src/hd/cliff_ledge_v2.png`.

```
A long horizontal strip of a natural rock cliff — the edge of a raised plateau
seen from the front at the high 3/4 angle: on top a thin overhanging lip of
turf (dark olive-brown dead grass, black soil, hanging roots and a few dry
grass blades falling over the edge), below it the cliff face of dark granite,
about 2 hero heights tall, with big blocky masses, deep vertical fissures,
small ledges with dark moss, wet streaks running down, and a few fallen stones
and dark scree at the foot. The upper part catches the top-left light; the
lower third is in deep shadow, the foot is almost black where it meets the
ground.
IMPORTANT: this strip is tiled side by side many times, so the LEFT and RIGHT
edges must continue seamlessly into each other: same height of the turf line
and of the foot at both edges, no rock ends, no tapering, no corner. The turf
line and the foot are nearly straight horizontal lines with only small natural
irregularity. Above the turf: fully transparent. No single big unique feature
(no cave, no huge crack, no tree) that would show the repetition — detail
spread evenly.
Wide format: the strip spans the full image width and is about 3 times wider
than tall, centred vertically, transparent above and below.
```

## 2. `cliff_chasm_v2` — кромка бездонной пропасти (бесшовная полоса)

Приложить: `ground_tone_ref.png`, `chasm_bridge_ref.png`.
Формат: 1536×1024. Положить: `textures/src/hd/cliff_chasm_v2.png`.

```
A long horizontal strip: the edge of a bottomless chasm seen from the front at
the high 3/4 angle — we look across the chasm at its far wall. On top the same
thin turf lip (dark olive-brown dead grass, black soil, hanging roots), right
below it a sheer wall of dark wet granite with deep vertical fissures and
sharp broken ledges, plunging straight down. The rock gets darker quickly
with depth: the top third is lit stone, the middle is in deep shadow, the
bottom third fades smoothly into PURE BLACK — the abyss swallows it, no bottom
is visible.
The forms must stay readable when the strip is shrunk to about 60 px tall: a
few large chunky masses and fissures, not fine noise.
IMPORTANT: the LEFT and RIGHT edges must tile seamlessly (same turf line,
same darkness gradient at both edges, no corners). Turf line nearly straight.
Above the turf: fully transparent. Wide format, about 3 times wider than tall.
```

## 3. `chasm_bridge` — мост к кладбищу через бездну

Приложить: `chasm_bridge_ref.png` (это нынешний мост: **заменить его, тот же
пролёт и ракурс**), `holmvik_style_v6_ref.png`.
Формат: 1536×1024, мост на всю ширину. Положить: `textures/src/hd/bridges/chasm_bridge.png`.

```
An ancient Norse stone bridge spanning a bottomless chasm from left to right,
replacing the bridge in the attached screenshot: same span, same camera.
From above we clearly see the walkable deck: worn uneven granite flagstones,
mud and old blood in the joints, wide enough for three men abreast. Below the
deck we see the near side of the bridge: two heavy round arches on massive
rough-hewn granite piers. The piers go straight DOWN into the abyss and get
darker and darker until they are near-black at the bottom edge of the image —
the bridge has no visible bottom. Between and under the arches: transparent.
Parapets on both sides of the deck: low walls of rough stone slabs, uneven,
one section broken and fallen, gaps; at the four ends thick timber posts with
carved Norse knotwork and weathered dragon heads, a heavy iron chain sagging
between two of them. At one end a toppled iron brazier. Siege traces: soot,
scorch marks, a few arrows stuck between the stones, a torn dark banner caught
on a post.
Both ends of the bridge end in rough rock abutments with ragged edges so they
blend into the chasm rim. NOT symmetrical, NOT clean.
Forbidden: balusters, ball finials, columns, Roman or Renaissance ornament,
polished stone, perfect arches.
```

## 4. Лестницы в проходах стены плато

Приложить: `stairs_gap_ref.png`, `ground_tone_ref.png`.
Положить: `textures/src/hd/stairs_v3_long.png` и `textures/src/hd/stairs_v3_short.png`.

### 4.1 `stairs_v3_long` — длинный подъём (формат 1024×1536)

```
A narrow flight of steps cut directly into a dark granite cliff, rising away
from the viewer up the screen from the lower ground to the top of the plateau
(like the gap in the cliff in the attached screenshot), about 2 hero heights
wide, 9-10 steps. The treads are rough hewn slabs of the SAME dark grey-brown
granite as the cliff: irregular, cracked, chipped corners, each tread worn
hollow in the middle by centuries of feet, mud and wet dead leaves washed down
into the corners, dark moss in the joints. The sides of the stairway are the
raw cliff rock itself — rough broken walls, not built blocks. The lowest step
half sinks into mud; the top step merges into the turf of the plateau.
Colour: dark, low saturation, the same tone as the cliff. NOT beige, NOT
sandstone, NOT rounded cobbles, NOT yellow moss, NOT neat.
Tall format, the stairs centred and filling most of the image.
```

### 4.2 `stairs_v3_short` — короткий подъём (формат 1536×1024)

```
The same stairs, same stone and style, but a short wide flight of 4-5 steps
cut into a low part of the dark granite cliff, about 2.5 hero heights wide.
Rough hewn slabs worn hollow in the middle, chipped corners, mud and wet dead
leaves, dark moss in the joints, the sides are raw cliff rock. The lowest step
sinks into mud, the top merges into the turf.
NOT beige, NOT rounded cobbles, NOT neat. Wide format, centred.
```

---

## 5. Массивные стены Хольмвика (на потом)

Пропорции: герой = 1. **Лицевая стена — 5 героев высотой**; нынешняя ≈ 2,4,
то есть вдвое ниже. Башни и ворота — в 1,5–2 раза выше стены.

Для каждого чата:
- приложить `wall_scale_ref.png`, `holmvik_angle_ref.png`, `holmvik_style_v6_ref.png`;
- отправить блок Б + блок предмета;
- положить в `textures/src/hd/props_v7/` под именем из заголовка.

Генерировать по порядку: **5.1 первым**. Когда он понравится, в следующие чаты
прикладывать ещё и его как образец камня (`Match the attached wall section
exactly in stone, colour and detail`). Тогда весь набор выйдет одним камнем.

### 5.1 `wall_tile_a` — пролёт стены, бесшовный по бокам (1536×1024)

```
A straight section of the fortress curtain wall facing the viewer, about
5 hero heights tall and about 6 hero heights wide — it must look twice as tall
as the wall in the attached scale screenshot and tower over the two-storey
houses there.
From bottom to top: a sloped (battered) plinth of huge rough granite blocks
about 1.5 hero heights tall; the main wall of big coursed dark fieldstone with
two deep-set narrow arrow loops; a row of heavy stone corbels carrying a
projecting machicolation gallery with drop-holes; on top a thick parapet with
tall merlons and crenels. Because the camera looks down, we also see BEHIND
the merlons the top of the wall: a stone wall-walk about 1 hero height deep
with a low inner parapet, a few scattered stones, an abandoned spear and a
fallen shield on it.
IMPORTANT: this section is repeated side by side many times, so the LEFT and
RIGHT edges must be perfectly straight vertical cuts through solid masonry
from the bottom of the plinth to the top of the merlons, and every horizontal
line (plinth top, corbels, merlon tops, wall-walk) is at exactly the same
height at both edges so the right edge continues seamlessly into the left.
No unique big feature that would repeat visibly (no banner, no big crack):
damage small and spread evenly. The bottom edge is a straight line.
Wide format: the section fills the image width and is about 1.3 times wider
than tall.
```

### 5.1b `wall_tile_b` — второй вариант пролёта (против повтора)

```
The SAME wall section as the attached one: same height, same plinth, corbels,
merlons and wall-walk at exactly the same heights, same seamless straight
left and right edges — but different individual stones and different small
damage: one merlon broken off, a patch of newer, lighter repair masonry, a
catapult-stone crater with radiating cracks, a timber beam sticking out of a
putlog hole. It must tile seamlessly next to the first section on both sides.
```

### 5.2 `wall_tile_breach` — пролёт с проломом (1536×1024)

```
The SAME wall section, same height, same straight seamless left and right
edges (full-height solid masonry at both ends, all horizontal lines at the
same heights), but in the MIDDLE the wall is breached by siege: a huge
V-shaped collapse down to about the top of the plinth, the broken thickness of
the wall visible in the cut (rubble core between two faces of big blocks),
fallen blocks and broken corbels spilling down in front, charred beams of the
machicolation hanging into the gap, a smashed siege ladder leaning on the
rubble. Both ends must still match the undamaged section exactly.
```

### 5.3 `wall_run` — стена, уходящая вглубь экрана (1024×1536)

```
The SAME fortress wall, but running AWAY from the viewer, straight up the
screen, seen from the high camera: a vertical strip showing the TOP of the
wall — the stone wall-walk with a crenellated parapet (merlons and crenels) on
BOTH sides of it, a few stones, a dropped helmet — and, on the RIGHT side of
the strip, the visible sloped stone face of the wall going down to its
battered plinth (the side face takes about one third of the strip width).
The wall looks very thick: the wall-walk alone is about 1.5 hero heights wide.
IMPORTANT: the TOP and BOTTOM edges must be straight horizontal cuts through
the whole wall, identical in width and structure, so the strip tiles
seamlessly vertically. No towers, no corners, no ends.
Tall format: the strip is about 3 times taller than wide, centred, transparent
on both sides.
```

### 5.4 `wall_buttress` — контрфорс (1024×1536)

```
A massive stepped stone buttress that stands against the front of the curtain
wall and hides the joint between two wall sections: as tall as the wall up to
the corbels (about 4 hero heights), about 1.3 hero heights wide, three stepped
set-offs with sloped slate-stone caps, a wide battered base of huge granite
blocks, soot and rain streaks, dark moss at the foot, one corner chipped by a
catapult stone. Seen from the front, its top surfaces visible from above.
Narrow format, about 1 to 3 (width to height).
```

### 5.5 `gate_main` — надвратная башня (1536×1024)

Уточнено 2026-12-06, когда стены уже стояли. Приложить:
- `textures/src/hd/props_v7/wall_tile_a.png` — образец пролёта: камень, высота, полосы;
- `textures/src/hd/props_v7/tower_round.png` — образец башни;
- `wall_scale_ref.png`;
- `holmvik_angle_ref.png`.

Блок Б + этот блок. Положить: `textures/src/hd/props_v7/gate_main.png`.

```
The main gatehouse of this fortress, facing the viewer. Match the attached
wall section and round tower EXACTLY in stone, colours, timber, damage and
level of detail — it must look like the same fortress.
Layout from left to right: a short stub of the curtain wall, a massive
D-shaped gate tower, the gate passage, a second D-shaped tower, another short
stub of the curtain wall.
The two wall stubs are copies of the attached wall section: same height and
the same horizontal bands at the same heights (battered plinth of huge
blocks at the bottom, coursed wall with an arrow loop, row of stepped stone
corbels carrying the dark timber hoarding with square loopholes, crenellated
parapet with tall merlons and the wall-walk visible behind them). Each stub
ends at the outer image edge in a perfectly straight vertical cut through
the full wall height, so the wall sections join it seamlessly.
The towers rise about 1.5 times higher than the wall, on wide battered
plinths, with arrow loops on two levels, a ring of heavy corbels and
machicolations near the top and a crenellated top with a burnt, partly
collapsed timber roof frame.
Between the towers: a deep round-arched gate passage, about one quarter of
the total width, going all the way down to the ground and clearly OPEN and
walkable — the heavy iron portcullis raised high inside the arch, the
iron-banded oak doors smashed and hanging open against the passage walls,
dark passage floor visible. Above the arch a projecting machicolation with
murder holes, and above it a big carved stone sun-disc, the old emblem of
Baldr, defaced with black tar in the shape of a dark sun and chipped by
hammers; a fighting platform with merlons between the towers.
Siege damage: soot above the loops, scorch marks around the gate, arrows in
the mortar, a catapult crater on one tower, one broken merlon.
Wide format: about 1.6 times wider than tall, the whole gatehouse filling the
image width, the bottom edge one straight ground line.
```

Если вышло не так (в том же чате):
- стены по бокам ниже или не те:
  `The wall stubs must match the attached wall section exactly: same height, same bands at the same heights, straight vertical cut at the outer edges.`
- арка закрыта или узкая:
  `The gate passage must be wide open and walkable down to the ground: portcullis raised, doors hanging open, about one quarter of the total width.`

### 5.6 `tower_corner` — квадратная угловая башня (1024×1536)

```
A massive square corner tower of the fortress, about 1.6 times as tall as the
curtain wall and about 5 hero heights wide, seen at the 3/4 angle with its
front and one side visible: battered plinth of huge granite blocks, arrow
loops on several levels, heavy corbels carrying a crenellated top; on top the
burnt skeleton of a timber roof, charred beams partly collapsed into the
tower, a torn dark banner on a broken pole. Cracks running down from the
loops, a catapult crater near the top. Its two outer faces must end at the
bottom on one straight ground line.
```

### 5.7 `tower_round` — большая круглая башня (1024×1536)

```
A massive round tower of the fortress, about 2 times as tall as the curtain
wall and about 5.5 hero heights wide: a wide flaring battered base of huge
granite blocks, a thick round body of coursed dark stone, a ring of heavy
corbels with machicolations near the top, crenellated parapet, and a conical
roof of dark stone slates with a big hole torn by fire, charred rafters
showing. Long cracks running down from the arrow loops, soot, a few arrows in
the mortar.
```

---

## Если вышло не так (дописать в том же чате)

- Светло или мультяшно:
  `Too bright and too cartoon-like. Make it darker, heavier and realistic: dark warm grey-brown stone, deep near-black shadows in the cracks, no pale or whitish stone, no saturated green.`
- Трава яркая:
  `The grass is too green and bright. Make it dark olive-brown dying autumn grass exactly like the attached ground screenshot.`
- Шов не сходится:
  `The edges are not seamless. Cut both ends straight through the full height, every line at the same height on both edges, like a tileable texture strip.`
- Мост красивый и новый:
  `Too clean, too symmetrical and too classical. Remove every baluster and ornament; make it rough, ancient, Norse, battle-damaged, with the piers fading into black darkness below.`
- Лестница бежевая:
  `The stairs must be cut from the same dark granite as the cliff — no beige, no sandstone, no rounded cobbles.`
- Стена низкая или тонкая:
  `The wall is not massive enough. Make it much taller relative to its width, with a thicker battered plinth, bigger blocks and a clearly visible wall-walk on top.`
- Мыло:
  `Sharper, more fine detail, crisp edges, no blur, no painterly smudging.`

## Что я сделаю, когда картинки придут

1. **Скалы:** `cliff_ledge_v2.png`.
   - Вырезаю полосу, проверяю шов и подгоняю тон к земле: гребень не ярче
     травы, середина скалы темнее земли.
   - Подключаю в `build_terrain.gd` (`CLIFF_STRIP`), запускаю шаги `cliffs apply`.
   - Старая картинка остаётся как запасная.
2. **Кромка пропасти:** `cliff_chasm_v2.png` → `CANYON_STRIP`, шаг `canyon`.
   - Там же сглаживаю ступенчатые края маски пропасти.
   - Темню заливку бездны к центру.
3. **Мост:** `bridges/chasm_bridge.png`.
   - Делаю мягкий уход низа опор в прозрачность.
   - Ставлю вместо виадука в `open_graveyard_route.gd`: отдельная текстура вместо куска `hd_props`.
   - Проверяю, что настил совпадает с проходом навмеша. Коллизию не трогаю.
4. **Лестницы:** `stairs_v3_*` → `STAIRS_V2` в `build_terrain.gd`, шаг `stairs`.
   - Тон подгоняется к новой скале сам (`match_tone`).
5. **Стены:** `props_v7/*` → `holmvik_walls4.gd`.
   - Новые `ITEMS`: пролёт ≈ 260 px мира шириной и ≈ 225 высотой, `wall_run` ≈ 110 px толщиной.
   - Пролёты чередуются a/b, контрфорсы закрывают стыки.
   - Высокая южная стена заслонит улицы за собой. Проверю затухание
     заслоняющих объектов и камеру у ворот.
   - Цепочка: `walls4 walls` → `art3 siege` → навмеш. Линии коллизии стен остаются прежними.
