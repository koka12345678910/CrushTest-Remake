# UI — промпты для GPT (инвентарь, окно старта, HUD)

Новый вид интерфейса в духе Dark Souls / Elden Ring: **тонкие линии, приглушённое
золото и кость на почти чёрном**, мелкие ромбы и засечки вместо толстых рамок,
никакой мультяшности. Главное меню не трогаем — оно остаётся как есть; новый UI
должен с ним дружить (та же антиква, то же золото).

Сейчас всё рисуется кодом (`UI/clean_hud.gd`, `Inventory/ui/proc_skin.gd`):
плоские плашки и линии без текстур. Арт из этого файла ляжет поверх тех же
раскладок — размеры ниже взяты из кода, в макете 1920×1080.

---

## Как генерировать

1. **Один лист — один запрос.** Текст запроса = **общий блок** + **блок листа**
   (оба на английском: так генератор лучше держит прозрачный фон и тонкие линии).
2. Формат: квадрат 1024×1024 или горизонтальный 1536×1024 — указан у листа.
3. **Рисуем в 2× от игрового размера.** Линия, которая в игре 1 px, на листе — 2 px.
   Уменьшаю я сам при нарезке; так тонкие линии не рассыпаются.
4. **Текст не генерируем.** Надписи, цифры, клавиши — шрифтом в движке. Если GPT
   нарисовал буквы — попроси: `Same sheet, but remove all letters, numbers and text.`
5. Если вместо прозрачности нарисована «шахматка» или серый фон — попроси:
   `Same sheet, but on a truly transparent background (PNG alpha), no checkerboard,
   no background colour.`
6. Если вышло толсто/мультяшно — в том же чате:
   `Make every line twice as thin and more restrained: hairline engraved gold,
   less ornament, flatter, no bevel, no glow, no glossy highlights.`
7. Все листы одного раздела делай **в одном чате** подряд — так GPT держит один
   орнамент и одну толщину линий. Первым всегда идёт лист «Общие детали» (раздел 0):
   его результат прикладывай картинкой к запросам остальных разделов со словами
   `Match the line weight, gold tone and ornament of the attached sheet exactly.`
8. Готовые PNG клади в папки ниже с именем из заголовка листа
   (например, `UI/art_v2/common/frames.png`). Нарезку, 9-slice и встраивание
   делаю я.

### Папки для результатов

| Раздел | Папка |
|---|---|
| 0. Общие детали (рамки, разделители, кнопки, ромбы) | `UI/art_v2/common/` |
| 1. Инвентарь | `UI/art_v2/inventory/` |
| 2. Окно старта (выбор героя, диалоги, лобби, загрузка) | `UI/art_v2/start/` |
| 3. HUD | `UI/art_v2/hud/` |

### Что такое 9-slice и «толщина угла»

Рамка режется на 9 кусков: 4 угла остаются как есть, края тянутся, середина
заливается. «Угол 24 px» = орнамент угла умещается в квадрат 24×24 px **в игре**
(на листе 2× — 48×48). Поэтому:
- орнамент — **только в углах** (и, если сказано, по центру сторон);
- между углами — **ровная однородная линия** без узоров (её будут растягивать);
- середина рамки — **пустая и прозрачная** (заливку даёт код).

---

## Общий блок (вставлять в каждый запрос)

```
Game UI asset sheet for a dark-fantasy souls-like action RPG set in medieval
Scandinavia (Norse, 11th century). Visual reference: the restrained, elegant UI
of Dark Souls 3 and Elden Ring - minimalist, quiet, expensive-looking.
Style rules:
- hairline engraved lines in muted antique gold (#DBAD61) and aged bone
  (#E0DBD1), on a transparent background; the panel interiors are near-black
  (#050505) only where explicitly asked;
- ornaments are small and sparse: tiny lozenges/diamonds, thin double lines,
  short serifs and tapered line ends, subtle Norse knotwork or runic notches
  only at corners; lines fade out softly toward their ends;
- flat, matte, slightly worn metal leaf look; at most a very faint warm
  inner glow on selected/hover states;
- perfectly symmetric, pixel-aligned, straight horizontal and vertical lines,
  crisp edges, consistent line weight across the whole sheet (2 px lines at
  this resolution).
Strictly NO: cartoon or mobile-game look, chunky bevels, thick 3D frames,
glossy plastic, gems and jewels, bright saturated colours, neon glow, lens
flares, drop shadows on the background, gradients to white, fantasy
clip-art, skulls, cute shapes, text, letters, numbers, watermark.
Layout: every element separate and isolated, arranged on an invisible grid
with generous empty space between elements so they can be cut apart; nothing
overlaps; no labels or captions. Background: fully transparent (PNG alpha).
```

---

## Сводная палитра

Цвета взяты из кода (`UI/clean_hud.gd`, `hero_inventory_skin.gd`,
`health_stamina_bar.gd`, `boss_arena.gd`), плюс два акцента мира.

| Роль | Hex | Где |
|---|---|---|
| Фон панели | `#030303` (95 % непрозрачности) | все панели, окна |
| Затемнение экрана под окном | `#000000` 78 % | инвентарь, выбор героя |
| Кайма панели | белый 7 % (≈ `#121212` на чёрном) | спокойные рамки |
| Золото (акцент) | `#DBAD61` | рамки, выбранное, значки |
| Золото светлое (наведение) | `#FFD480` | hover, имя выбранного, «есть очки» |
| Кость — основной текст | `#E0DBD1` | тексты, цифры |
| Кость тусклая | `#8F8C87` | подписи, подсказки, неактивное |
| Здоровье | `#570D0F` → на низком HP `#7A0F12` | полоска HP |
| Выносливость | `#214524` | полоска стамины |
| Одр (Хальвард) | `#1A3D61` | полоска магии рыцаря |
| Концентрация | золото `#C79E5C` → охра `#C77842` → кирпич `#B83829` | полоска внизу |
| След урона | кость `#CCC7BD` 35 % | отстающая часть полосок |
| Полоса босса | `#9E1412`, канал `#1F0D0D` | босс |
| Души (Эйрик) | `#99B8E0` | значок и счётчик душ |
| Опасное действие | `#C74D40`, наведение `#FF7866` | «стереть прохождение» |
| Свет Бальдра | белый камень `#E8E2D4` + золото | святое, подсказки пути, костёр |
| Тёмное Солнце | чёрный диск `#0A0807`, тусклая багровая корона `#6B1A14`, ржавчина `#5A3A22` | всё вражеское: полоса босса, смерть |

Правило: **золото — только на выбранном/активном**, всё остальное — кость и серый.

---

## Шрифты (в движке, не генерировать)

Сейчас стоит системная антиква `Palatino Linotype / Book Antiqua / Cambria / Georgia`.
Её можно оставить, но лучше вшить свой шрифт (у игроков на других системах
Palatino может не быть). Все варианты ниже — бесплатные (OFL) и с кириллицей.

| Роль | Шрифт | Размер в 1080p |
|---|---|---|
| Крупные титры («КОСТЁР ЗАЖЖЁН», «КЛЯТВА НАРУШЕНА», названия мест) | **Cormorant SC** / Cormorant Garamond SemiBold капителью, разрядка +10–15 % | 56–72 |
| Заголовки окон и колонок, имя героя | Cormorant Garamond SemiBold, капитель | 30–40 |
| Пункты меню, кнопки, вкладки | Cormorant Garamond Medium | 24–29 |
| Основной текст, предания, описания | **EB Garamond** Regular (курсив — для цитат героев) | 18–22 |
| Цифры HUD (золото, души, заряды, очки) | EB Garamond Medium, цифры «lining» | 20–26 |
| Подсказки клавиш, мелкие подписи | EB Garamond Regular, кость тусклая | 15–17 |

Текст светлый (кость), без обводки; для читаемости поверх мира — мягкая тень
2 px, 60 % чёрного.

---

## 0. Общие детали — `UI/art_v2/common/`

Их используют все три раздела. Делать первыми.

### frames.png — рамки панелей (9-slice) · 1536×1024
Четыре рамки, каждая — **пустой прямоугольник** около 600×400 на листе.

| Рамка | Где | Угол в игре |
|---|---|---|
| A — основная панель | панели инвентаря, выбор героя, костёр | 24 px |
| B — малая плашка | карточки, тосты лута, подсказки | 12 px |
| C — окно-диалог | «Начать заново?», лобби коопа | 32 px |
| D — заголовочная табличка | шапки колонок («БЫСТРЫЙ СЛОТ», «САГА ГЕРОЯ») | 16 px, высота таблички 40 px |

```
Sheet of 4 empty rectangular UI frames for 9-slice scaling, arranged 2x2,
each about 600x400 px, with large empty transparent space between them.
Every frame is only an outline: the interior is EMPTY and TRANSPARENT.
Between the corners each side is a perfectly straight, uniform thin gold
line with no pattern (it will be stretched); ornament ONLY in the corners.
Frame A (main panel): a single 2 px antique gold hairline; each corner has a
small inward-stepped notch and a tiny lozenge, the whole corner ornament
fits inside a 48x48 px square.
Frame B (small plate): an even simpler 2 px line in dim bone colour, corners
are just small 45-degree cuts, corner ornament fits in 24x24 px.
Frame C (dialog window): a thin double line (outer gold 2 px, inner dim bone
1 px, 6 px apart); corners carry a compact Norse knot motif with a lozenge,
fitting inside 64x64 px; a tiny lozenge in the middle of the top and bottom
edges (these middle accents must be exactly centered).
Frame D (header plaque): a long low horizontal plaque about 600x80 px, thin
gold outline, both short ends pointed like an elongated hexagon, a small
lozenge at each pointed tip; the inside of this one IS filled with
near-black #050505.
```

### dividers.png — разделители · 1536×1024
```
Sheet of 6 horizontal ornamental divider lines, each on its own row, with
large empty space between rows, all perfectly horizontal and symmetric:
1) a long hairline 1200 px wide that fades out to nothing at both ends,
   with a tiny lozenge in the exact center;
2) the same but with a small three-lozenge cluster in the center;
3) a short divider 500 px wide: thin line, center lozenge, two tiny dots
   on either side;
4) a title underline 900 px wide: two thin parallel lines that diverge
   slightly from the center and fade at the ends, a small Norse knot in the
   center (for big titles like place names);
5) a vertical hairline 600 px tall fading at both ends with a center
   lozenge (rotated version of 1);
6) a thin line ending at both sides in small pointed serifs, 600 px wide.
Antique gold #DBAD61, 2 px line weight, transparent background.
```

### buttons.png — кнопки в состояниях · 1536×1024
Кнопка 9-slice, угол 12 px, высота кнопки в игре 52 px (на листе 104).
Три строки = три вида кнопок, три столбца = состояния.

```
Sheet of UI buttons for 9-slice scaling, a 3x3 grid, each button about
420x104 px, large empty space between them, NO text on the buttons.
Rows (button types):
1) main button: near-black #050505 fill, thin outline;
2) quiet text button: no fill, only a thin line under it with a lozenge in
   the middle (like a menu entry);
3) danger button: same as row 1 but the accents are muted brick red #C74D40
   instead of gold.
Columns (states):
- normal: outline in dim bone #8F8C87, very restrained;
- hover: outline in antique gold #DBAD61, small lozenges appear at the
  left and right ends, a very faint warm inner glow along the edge;
- pressed: outline in bright gold #FFD480, the fill slightly darker,
  the shape 2 px smaller (pressed in), no glow.
Corners: small 45-degree cuts, corner ornament fits inside 24x24 px;
between corners the lines are perfectly straight and uniform.
```

### markers.png — ромбы, курсоры, мелочь · 1024×1024
```
Sheet of small UI markers, each isolated with large spacing, all in antique
gold #DBAD61 unless noted:
1) a small solid lozenge 24 px; 2) the same, outline only;
3) a lozenge with a tiny dot in the center 32 px;
4) a selection cursor: a slim pointed chevron pointing right, 40 px;
5) the same chevron pointing left;
6) a "new item" marker: a tiny lozenge with a soft warm glow, 20 px;
7) a slider track end-cap and a slider knob (a lozenge knob 32 px);
8) a checkbox: empty square with cut corners 36 px, and the same square
   checked with a small lozenge inside;
9) a key-cap frame for keyboard hints: an empty rounded-square outline 56 px
   (the key letter is added in-engine), in dim bone colour;
10) a wide key-cap frame 120x56 px for words like "Tab" / "Ctrl".
Transparent background, 2 px lines, no text.
```

---

## 1. Инвентарь — `UI/art_v2/inventory/`

**Что есть в игре** (`Inventory/ui/hero_inventory_skin.gd`, `inventory_ui.gd`):
окно на весь экран поверх затемнённого мира.
- Сверху — полоса вкладок: ширина 1180, высота 58, отступ сверху 28.
  Вкладки: **Сумка, Навыки, Талисманы, Настройки**; у Хальварда ещё **Магия**,
  у Эйрика — **Гримуар**.
- Три панели высотой 890 (от y=118, слева отступ 46):
  **сетка** 820 px (6×5 клеток ≈ 120 px, зазор 12) | **карточка предмета** 560 px |
  **правая колонка** 420 px.
- Над сеткой — фильтры значками: Всё, Зелья, Навыки (свитки/руны), Талисманы, Ключи.
- Карточка: большая иконка в клетке, название, тип, предание, две колонки
  характеристик, «Эффект», кнопка «Надеть / Использовать».
- Правая колонка: табличка «БЫСТРЫЙ СЛОТ», три клетки в ряд, «Быстрый доступ N/3»,
  ниже живая панель героя: «Сага героя» (статы); у Хальварда — алтарь Одра и кнопка
  «Стена трофеев»; у Сигрид — колчан; у Эйрика — Сосуд душ и кнопка «Гримуар».
- Внутри тех же панелей открываются дерево навыков, талисманы, настройки, стена
  трофеев, гримуар — им хватает общих деталей из раздела 0 + этого раздела.

Иконки самих предметов уже есть (256 px) — их не перерисовываем.

### inv_cells.png — клетки сетки в состояниях · 1024×1024
Клетка в игре 120×120 → на листе 240×240. 9-slice, угол 10 px.
```
Sheet of inventory slot cells, each 240x240 px, arranged in a grid with
large spacing:
1) empty cell: near-black #050505 square, a very thin dim border (#1A1A1A),
   tiny 45-degree corner cuts;
2) filled cell (same, item will be drawn on top by the engine) with a barely
   visible inner vignette;
3) hover: the same cell with an antique gold hairline border and small
   lozenges at the four corners;
4) selected: bright gold #FFD480 border, slightly thicker corner accents,
   a faint warm glow fading inward;
5) locked/unavailable: the empty cell with a faint thin diagonal cross-hatch;
6) quick-slot cell variant: the empty cell with a tiny lozenge notch in the
   middle of the bottom edge (marks quick-access slots);
7) a large item-preview cell for the item card, 360x360 px, with a thin
   double border and Norse knot corners.
Cells are square and perfectly aligned; no items, no text.
```

### inv_tabs.png — вкладки и фильтры · 1536×1024
```
Sheet for a top tab bar of an inventory screen:
1) a long empty tab bar strip 2360x116 px: a near-black band with a thin
   gold hairline along its bottom edge, the line fading at both ends, a
   small lozenge at the exact center (9-slice: ornament only at the ends);
2) a single tab in 3 states, each 260x116 px, no text: normal (nothing but
   empty space), hover (a short gold underline with a lozenge), active
   (brighter gold underline, a slim lozenge above it, very faint warm glow
   rising from the line);
3) a filter-chip underline in 2 states (normal dim / active gold), 160 px.
Transparent background, no text.
```

### inv_icons.png — значки вкладок и категорий · 1024×1024
Замена листа `UI/icons_inventory/icons_inventory.png`. Значок в игре 30–40 px,
на листе — 160×160 каждый, сетка 4×4.
```
Sheet of 14 minimalist line icons in a 4x4 grid (two cells empty), each
icon centered in its own 160x160 cell with plenty of padding. Monochrome
antique gold #DBAD61 line art, 4 px strokes at this size, engraved look,
no fill, no shading, all icons with the same visual weight:
1) a leather satchel (Bag tab); 2) two crossed swords (Skills tab);
3) a Norse arm-ring (Talismans tab); 4) a cogwheel made of simple notched
iron (Settings tab); 5) a radiant sun disc with short rays (Magic of Odr /
Baldr); 6) a closed old book with a rune on the cover (Grimoire tab);
7) an open chest (All items filter); 8) a corked flask (Potions);
9) a rolled scroll with a rune (Skills/Runes); 10) a pendant amulet
(Talismans filter); 11) an old iron key (Keys); 12) a stack of coins
(Gold); 13) a small wisp of flame (Souls); 14) a quiver with arrows.
Transparent background, no text.
```

### inv_side.png — детали правой колонки · 1536×1024
```
Sheet of decorative elements for the side column of an inventory screen,
each isolated with large spacing:
1) a "hero saga" stat row background: a thin horizontal line 760 px with a
   small lozenge on the left end (stat name goes left, value right);
2) a segmented stat bar frame 440x24 px with 10 evenly spaced tiny notches,
   empty inside;
3) an altar of Odr emblem 300x300 px: a small carved stone altar seen from
   the front, flat line-art in gold with a dim bone sun disc above it;
4) a soul vessel emblem 300x300 px: a slender glass-and-iron lantern, line
   art, a faint cold blue #99B8E0 wisp inside;
5) a quiver emblem 300x300 px: a leather quiver with fletchings, line art;
6) a trophy-wall emblem 300x300 px: a round Norse shield with two crossed
   axes behind it, line art.
All in the same thin gold line style, transparent background, no text.
```

### inv_skilltree.png — дерево навыков · 1024×1024
```
Sheet of skill-tree pieces, isolated with spacing:
1) a skill node frame 200x200 px in 4 states: locked (dim bone thin circle
   with a small notch), available (gold circle, lozenge on top),
   learned (gold double circle, filled near-black, faint warm glow),
   selected (bright gold, four small lozenges around it);
2) connecting lines: a straight thin link 400 px in dim and gold versions;
3) a small "point cost" badge: a lozenge 64 px, empty inside.
Transparent background, no text, no icons inside the nodes.
```

---

## 2. Окно старта — `UI/art_v2/start/`

**Что есть в игре** (`Main_Menu/scripts/`):
- **Выбор героя** (`CharacterSelectPanel.gd`) — после «Новая игра». Три панели на
  затемнённом фоне меню: слева список героев (строка: значок 40 px, имя, класс),
  в центре — сам пиксельный спрайт героя (стойка, увеличение ×4.5, линия пола и
  тень), под ним цитата курсивом; справа — имя, описание, 6 характеристик
  полосками по 10 делений (Здоровье, Выносливость, Сила, Ловкость, Интеллект, Вера)
  со значками 20 px и кнопка «Выбрать».
- **Герои**: ХАЛЬВАРД — воин; СИГРИД — следопыт (лук); ЭЙРИК — маг рун;
  СОЛЬВЕЙГ — друидесса (корни, кора, посох).
- **Диалог «да/нет»** (`ConfirmDialog.gd`): «Начать заново?» — прошлое прохождение
  стирается, кнопка «да» красная.
- **Лобби коопа** (`CoopPanel.gd`): места игроков с пингом, «Пригласить друга»,
  «Начать».
- **Экран загрузки** (`SceneLoader.gd`): арты уже есть (`Main_Menu/art/loading/`),
  нужна только полоса прогресса.

Рамки, кнопки, разделители — из раздела 0. Здесь — то, что своё.

### start_emblems.png — гербы классов · 1024×1024
Значок в списке 40 px и крупно над именем 120 px → на листе 300×300.
```
Sheet of 4 class emblems in a 2x2 grid, each centered in a 300x300 cell
with plenty of padding. Each emblem sits inside the same thin gold lozenge-
shaped (diamond) outline, line art only, antique gold #DBAD61, engraved
look, identical line weight:
1) Paladin of Baldr: a single upright knightly longsword with a Norse
   knotwork crossguard, in front of a heater (knight's) shield bearing a
   small sun disc;
2) Ranger: a longbow with one arrow nocked, pointing up;
3) Rune mage: a single carved rune stone with a glowing rune line (the rune
   line in dim warm gold), small sparks;
4) Druidess: a gnarled staff wrapped by a root that sprouts three small
   leaves.
Transparent background, no text, no colours besides gold and dim bone.
```

### start_stats.png — значки характеристик · 1024×1024
Значок 20 px в игре → на листе 160×160, сетка 3×2.
```
Sheet of 6 tiny stat icons in a 3x2 grid, each centered in a 160x160 cell,
simple bold line art readable at 20 px, antique gold, same weight:
1) Health: a stylised heart made of two curved lines with a tiny rune notch;
2) Stamina: a running wind spiral / three swift curved lines;
3) Strength: a clenched fist on a hammer handle;
4) Dexterity: a small throwing knife at an angle;
5) Intelligence: a single eye inside a lozenge (Mimir's eye);
6) Faith: a small sun disc with short rays (Baldr).
Transparent background, no text.
```

### start_pedestal.png — подиум под героем · 1536×1024
Сам спрайт героя — пиксель-арт, его не трогаем. Под ним — живописный круг на земле
вместо голой линии пола (тень героя кладу кодом поверх).
```
A single painterly game prop on a transparent background, seen from a high
top-down 3/4 view (about 45 degrees), orthographic: a low round platform of
worn grey fieldstone about 700 px wide and 230 px tall on the image (an
ellipse), with a ring of faint carved Norse runes around its rim and a
small sun-disc carving of Baldr in the center, half covered by snow-dust
and ash. Lit softly from above by warm firelight on the front edge and cold
moonlight on the back edge; the rest falls into near-black. Painterly
realism matching hand-painted HD environment art, muted desaturated colours.
No character, no ground beyond the platform, no text, transparent background.
```

### start_quote.png — оформление цитаты и описания · 1024×1024
```
Sheet of 3 isolated decorative elements, thin gold line art:
1) a pair of elegant opening and closing quotation ornaments in a Norse
   manner (small curled tendrils ending in lozenges), each 120x120 px;
2) a short centered divider 400 px for under the hero name: two thin lines
   meeting at a small lozenge;
3) a "selected hero" row highlight for a list: a horizontal strip 760x120 px,
   transparent in the middle, a gold hairline on the left side only with a
   lozenge, fading out toward the right.
Transparent background, no text.
```

### start_lobby.png — лобби коопа и загрузка · 1536×1024
```
Sheet of UI pieces, each isolated with large spacing, thin gold line art:
1) an empty player seat frame 900x140 px for a co-op lobby (9-slice,
   ornament only in the corners, fits in 32x32 px corners), plus the same
   frame in a "waiting" variant with dashed dim bone lines;
2) a ping signal glyph in 3 states, 80x80 px each: three short vertical
   bars rising, filled 3/3 in dim green #214524 outlined in bone, 2/3 in
   ochre #C77842, 1/3 in brick #B83829;
3) a crown-less host marker: a small lozenge with a tiny sun inside, 60 px;
4) a loading progress bar frame 1400x28 px: a thin hairline track with
   tapered ends and a lozenge at each end, empty inside (fill is added in
   engine), plus a short glowing tip 40x28 px in warm gold for the moving
   end of the fill;
5) a small loading emblem 160x160 px: a rune stone with a slowly forming
   gold rune line (just the static drawing).
Transparent background, no text.
```

---

## 3. HUD — `UI/art_v2/hud/`

**Что есть в игре** (всё в макете 1920×1080):

| Элемент | Где и размер | Код |
|---|---|---|
| Портрет-медальон | левый верх, (32, 28), круг Ø108 | `UI/health_stamina_bar.gd` |
| Здоровье | вправо от портрета, 354×16 | там же |
| Магия: Одр (Хальвард) / Сейд (Эйрик) / Рост (Сольвейг) | 324×12, между HP и стаминой | там же, `enable_odr` |
| Выносливость | 304×12, зазор 2 px | там же |
| Концентрация (posture) | низ по центру, 560×11, 96 px от низа | там же |
| Золото (или души у Эйрика) | под портретом, (32, 150): значок 30 px + число | `Inventory/ui/hud.gd`, `mage_hud.gd` |
| Очки навыков | правый верх: полоска 350×11, плашка-число 60 px, подписи «НАВЫКИ», «N / M» | `UI/skill_points_bar.gd` |
| Часы суток + погода | под очками навыков, циферблат Ø92; слева словами фаза («ВЕЧЕР») и погода | там же; погода: Ясно, Пасмурно, Туман, Дождь, Гроза |
| Быстрый слот | правый низ, клетка 124 + подпись 32 («N / M»), клавиша в углу, заряды, откат сверху вниз | `Inventory/ui/quick_slot_ui.gd` |
| Слот магии Хальварда | левый низ, такая же клетка, цена в Одре | там же, `magic_mode` |
| Руны Эйрика и Сольвейг | правый низ, 2 ряда по 4 камня по 80 px, зазор 14 | `Player_scene/mage_hud.gd` |
| Полоса босса | низ по центру, 860×12, 158 px от низа, имя над ней (24) | `reference_map_level/scripts/boss_arena.gd` |
| Лут | «E Подобрать» внизу по центру; справа выезжают плашки (иконка 56 px); карточка находки 1100×620 | `Levels/loot/loot_ui.gd` |
| Название места | крупно сверху, тонкая черта под ним | `reference_map_level/scripts/route_guide.gd` |
| Камень клятвы (костёр) | панель слева: заголовок 38, пункты; титр «КОСТЁР ЗАЖЖЁН» 64 | `Levels/bonfire/bonfire_ui.gd` |
| Смерть | «КЛЯТВА НАРУШЕНА», руна Отал трескается пополам | `Levels/death/death_screen.gd` |

### hud_portrait.png — медальон портрета · 1024×1024
Кольцо в игре Ø124 (портрет Ø108 внутри) → на листе 496×496.
```
Sheet of 2 circular portrait frames, each 496x496 px, isolated:
1) a thin round medallion ring: outer antique gold hairline, inner dim bone
   hairline 8 px inside it, the ring between them near-black #050505; four
   tiny lozenges at the top, bottom, left and right; a short tapered line
   leaving the ring on the right side at mid-height (the health bars start
   there). The CENTER is fully transparent (a portrait goes inside, its
   diameter 87% of the ring);
2) the same ring in a "low health" variant: the accents tinted dull crimson
   #7A0F12, a thin crack in the ring at the lower left.
Transparent background, no portrait, no text.
```

### hud_portraits.png — сами портреты (по желанию) · 1024×1024, по одному запросу на героя
Сейчас портреты есть у трёх героев (`UI/healthbar/portrait_*.png`), у Сольвейг нет.
Если хочешь единый стиль — сгенерируй все четыре, к запросу приложи кадр героя из
игры (спрайт крупно).
```
A painterly bust portrait of the attached game character for a round HUD
medallion: head and shoulders, three-quarter view facing right, framed so
the face is in the center of a circle. Dark, moody painterly realism like
hand-painted dark-fantasy concept art; low saturation; lit by warm firelight
from the lower left and cold moonlight from the upper right; background is
near-black fading to pure black at the edges. Keep the character's colours,
armour, hair and silhouette from the reference. Square 1024x1024, no frame,
no text.
Faces: plain, harsh and lived-in, like real medieval people in a grim
souls-like game - weathered skin, uneven features, old scars, tired eyes,
dirt and soot. NOT pretty, NOT glamorous, NOT a model or idol face, NO
make-up, NO glossy lips, NO perfect smooth skin, NO big anime eyes, NO
heroic poster pose. Expression closed and serious.
```
Подставь в начало (у Хальварда — длиннее: он не викинг, а паладин Света Бальдра,
броня рыцарская, но скандинавской работы):
```
Halvard, a grim paladin of the Order of Baldr's Light from medieval
Scandinavia - halfway between a Norse warrior and a knight. He wears
knightly armour, not Viking gear: a closed great-helm or a nasal helm with
a hinged visor and cheek plates, a plate gorget and pauldrons over a mail
hauberk, a white-grey surcoat / tabard with a tarnished gold sun disc of
Baldr on the chest. The Norse side shows only in the details: interlace
knotwork engraved along the plate edges, a fur-lined dark cloak, a rune-
etched rivet line, weathered dark steel. NOT a horned helm, NOT bare arms,
NOT furs and leather only, NOT a Christian cross - the holy symbol is
Baldr's sun disc. Battle-worn, soot and dents on the steel, the sun disc
scratched.
```
Сигрид и Эйрик — лицо наполовину скрыто капюшоном, видны только нижняя половина
лица и подбородок:
```
Sigrid, a Norse huntress and tracker, a longbow over her shoulder, a
quiver strap across the chest. She wears a deep hood of dark grey-green
wool with a fur trim; the hood is pulled low and casts a heavy shadow that
HIDES THE UPPER HALF OF HER FACE - eyes and brow are lost in darkness (at
most a faint glint of one eye), only the lower half of the face is visible:
a firm unsmiling mouth, a chin with a thin old scar, weather-chapped skin,
a strand of dark-blond hair falling out of the hood. A cloth scarf may cover
the neck. Lean, hard, practical - a hunter, not a beauty.
```
```
Eirik, a Norse rune-mage in a heavy hooded robe of dark undyed wool with
carved bone and iron rune toggles. The deep hood is pulled low and its
shadow HIDES THE UPPER HALF OF HIS FACE - eyes are lost in darkness, at most
a faint cold-blue rune glow reflecting in the shadow; only the lower half
of the face is visible: a gaunt jaw, thin pale lips, short rough stubble,
a faint rune tattoo on the chin or neck. A faint cold-blue glow from a rune
in his hand lights the jaw from below. Thin and severe, not a pretty youth.
```
```
Solveig, a Norse druidess and keeper of the roots, a gnarled staff, armour
of hardened bark and stone plates over a dark wool dress, braided ash-brown
hair with small bone beads and dry leaves. A mature, weathered face with
deep lines, a broken nose that healed crooked, a stern calm gaze - a
village healer who has buried many, not a forest nymph.
```
Файлы: `portrait_halvard.png`, `portrait_sigrid.png`, `portrait_eirik.png`, `portrait_solveig.png`.

### hud_bars.png — рамки полосок · 1536×1024
Рамка полоски 9-slice: **угол = торец**, 10 px по ширине в игре. Заливку красит код,
поэтому сама заливка — серая текстура (тонируется цветом из палитры).
```
Sheet of horizontal resource bar pieces, each isolated with large spacing:
1) a long empty bar frame 1200x44 px: a thin antique gold hairline
   outline, both ends tapered to a small point with a tiny lozenge, the
   track inside is near-black #050505 at 80%; ornament ONLY at the two ends
   (each end fits inside 20x44 px), the long middle is perfectly uniform;
2) the same frame, thinner: 1200x32 px (for stamina and magic bars);
3) a fill texture strip 1200x28 px in NEUTRAL light grey (it will be tinted
   in the engine): very subtle horizontal brushed-metal / old pigment
   texture, slightly darker at the bottom edge, seamlessly tileable left to
   right, no ornament;
4) a "damage trail" strip, same size, flat pale bone with soft edges;
5) a thin posture bar frame 1200x28 px whose CENTER has a small upward
   lozenge (posture grows from the center), ends tapered;
6) a tiny bright tip 24x44 px: a soft vertical line of light for the moving
   end of a draining bar.
Transparent background, no text.
```

### hud_boss.png — полоса босса · 1536×1024
Враг — Орден Тёмного Солнца. Полоса 860×12 в игре → рамка на листе 1760×64.
```
Sheet of pieces for a boss health bar of an enemy order of the "Dark Sun":
1) a long empty boss bar frame 1760x64 px: thin rust-dark iron hairline
   (#5A3A22) with a dim gold inner line, both ends finished with a small
   eclipsed black sun disc with a faint dull-crimson corona (#6B1A14),
   each end ornament fits inside 64x64 px; the long middle is a perfectly
   uniform straight line; inside empty near-black;
2) a centered emblem above the bar, 200x120 px: an eclipsed black sun with a
   thin dull-crimson corona and short rusty-iron rays, flat and restrained;
3) a thin divider 900 px under the boss name: rust-iron line fading at the
   ends with a tiny black disc in the middle.
Muted and grim, no bright red, no glow except the faint corona.
Transparent background, no text.
```

### hud_slots.png — быстрый слот, слот магии, руны · 1536×1024
Клетка 124 px в игре → 248 на листе; руна 80 → 160.
```
Sheet of HUD action slots, isolated with large spacing:
1) a quick-item slot 248x248 px: near-black square, thin antique gold
   hairline, small 45-degree corner cuts, a tiny empty key-cap notch in the
   upper-left corner (the key letter is added in-engine) and a small empty
   lozenge in the lower-right corner (charge count goes there);
2) the same slot in "ready flash" state: the gold line brighter, a soft warm
   glow along the inner edge;
3) a cooldown veil: the same square filled with flat 70% black, a thin
   bright line along its bottom edge;
4) a magic slot for the warrior: like 1) but the corner accents are small
   sun rays in dim cold blue #1A3D61;
5) a small caption plate under the slot 248x60 px: thin line with a center
   lozenge;
6) a rune-stone slot 160x160 px for the mage: a rough flat standing stone
   silhouette with a thin carved border, near-black, in 4 states: dim
   (not enough mana), ready (bone-coloured carved border), casting (gold
   border), and a thin "charge" line along its bottom edge as a separate
   piece 160x12 px.
Transparent background, no item icons, no text.
```

### hud_counters.png — золото, души, очки навыков · 1024×1024
```
Sheet of small HUD counter elements, isolated with spacing, thin line art:
1) a gold coin glyph 120x120 px: a single Norse silver-gold coin with a
   tiny rune, line art in antique gold;
2) a soul glyph 120x120 px: a slim wisp of flame, line art in cold pale blue
   #99B8E0;
3) a skill-points badge 240x240 px: an empty lozenge (diamond) frame with a
   double thin gold border, near-black inside, the number goes in the
   center (leave empty);
4) a thin progress bar frame 700x22 px with tapered ends that flows into
   the left corner of the badge;
5) a small "+1" pop glow 120x120 px: a soft warm gold four-pointed sparkle.
Transparent background, no text, no numbers.
```

### hud_clock.png — часы суток и погода · 1536×1024
Циферблат Ø92 в игре → 368 на листе.
```
Sheet of pieces for a day/night clock in a HUD, isolated with spacing:
1) a round clock face 368x368 px: a thin antique gold bezel, inside a
   near-black disc divided into a lighter upper half and darker lower half
   by a thin horizon line, with 4 tiny notches at the cardinal points; the
   upper half shows a faint painted dusk sky gradient (deep blue to black),
   nothing else;
2) a sun glyph 80x80 px: a small gold disc with short rays (Baldr's sun);
3) a moon glyph 80x80 px: a thin crescent in pale bone;
4) a slim clock hand 24x170 px: a tapered gold needle with a lozenge tip;
5) five tiny weather glyphs, each 96x96 px, line art in dim bone:
   clear (a small star), cloudy (one low cloud), fog (three horizontal
   wavy lines), rain (a cloud with slanted lines), storm (a cloud with a
   thin jagged bolt).
Transparent background, no text, no numbers.
```

### hud_prompts.png — лут, подсказки, тосты · 1536×1024
```
Sheet of HUD prompt pieces, isolated with spacing:
1) an interaction prompt plate 640x90 px for "E  Pick up": a transparent
   center, a thin hairline above and below that fade out at both ends, a
   small lozenge at each end;
2) a loot toast plate 760x150 px that slides in from the right edge:
   near-black at 90%, a thin gold line on its LEFT side only with a lozenge,
   fading toward the right, and an empty square icon cell 112x112 px on the
   left inside it;
3) a loot detail card frame 2200x1240 px (9-slice, corners 64x64 px):
   thin double gold line, Norse knot corners, transparent inside;
4) a big title underline 1400 px for place names ("HOLMVIK"): two thin
   lines that part from a central Norse knot and fade at the ends.
Transparent background, no text.
```

### hud_oath.png — камень клятвы и смерть · 1024×1024
```
Sheet of 4 isolated emblems:
1) an Othala rune (the Norse rune of inheritance / homeland) carved into a
   small flat stone, 420x420 px, the rune lines glowing faint warm gold,
   the stone near-black with painterly texture;
2) the SAME rune stone split cleanly in two halves along a jagged crack,
   the halves slightly apart, the glow dying to dull ember red;
3) a thin horizontal title ornament 900x80 px for "OATH SWORN" (bonfire
   lit): two hairlines spreading from a small flame-and-lozenge motif in the
   centre, warm gold;
4) the same ornament in cold grey-bone for "OATH BROKEN" (death), the
   central motif cracked.
Painterly for 1-2, line art for 3-4. Transparent background, no text.
```

---

## Порядок

1. Раздел 0 целиком (4 листа, один чат) — от него зависит всё остальное.
2. HUD: `hud_bars`, `hud_portrait`, `hud_slots` — это видно всё время, проверим в
   игре первыми.
3. Инвентарь.
4. Окно старта.
5. Остальное HUD и портреты — по желанию.

Если какой-то лист вышел хорошо, а один элемент на нём плохо — перегенерируй только
его в том же чате: `Redraw only element N, keep everything else identical.`
