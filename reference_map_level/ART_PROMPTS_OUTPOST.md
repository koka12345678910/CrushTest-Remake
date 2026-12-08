# Хольмвик — партия 9: аванпост Ордена перед Нижними воротами

2026-12-08. Перед Нижними воротами теперь стоит аванпост Ордена Тёмного Солнца.
Орден поставил его, когда брал Хольмвик, чтобы держать ворота, если придёт
подмога. Аванпост **целый и обжитой**, не разорённый.

Что уже собрано из готовых картинок:
- частокол с воротами-башней и угловыми башнями;
- штандарты и жаровни Ордена, алтарь Тёмного Солнца;
- стойки с оружием, стол командира, барабан;
- осадный таран.

Двор пока пустоват: в нём нет ни одного жилого шатра. Снимки «как сейчас» лежат
в общей папке заметок, в `outpost_shots/`.

**v2 (тот же день):** генератор рисует слишком аккуратно. Поэтому:
- общий блок переписан: мрачно, грязно, неровно, тёмный тон;
- в каждом разделе есть строка про износ;
- в конце — промпт доработки: его можно отправить в тот же чат, если вышло
  чисто.

## Что нужно и зачем

| № | Что | Зачем | Где встанет |
|---|---|---|---|
| 1 | Шатёр воинов (двускатный) | Здесь живёт гарнизон. Без шатров двор выглядит пустым плацем | Западная половина двора |
| 2 | Шатёр воинов (круглый, второй вид) | Чтобы два шатра рядом не были одинаковыми | Там же |
| 3 | Шатёр командира | Главная постройка аванпоста, рядом алтарь и стол | Восточная половина двора, у городской стены |
| 4 | Ряд щитов-павез | За ними стоят стрелки по краям аванпоста | Вдоль западного и восточного частокола |
| 5 | Повозка снабжения Ордена | Снабжение гарнизона | Юго-восточный угол двора |
| 6 | Ворота аванпоста: простые полевые, открытые | Нынешние ворота-башня с крышей и драконами слишком богатые для лагеря, поставленного наспех, а их закрытые створки герой проходит насквозь | Вместо нынешних ворот-башни |

Главное правило: **целое, но мрачное**. Мрачность — это грязь, копоть, сырость,
заплаты, гниль, кривизна, следы долгого похода и войны, а не поломки.
- Тон тёмный: большая часть картинки в тёмных значениях.
- Самое светлое — тускло-серое.
- Ткань почти чёрная и тёмно-бордовая, дерево почти чёрное, мокрое.

## Масштаб (для меня, генератору это не нужно)

Герой ≈ 38 px мира ≈ 1,8 м, значит 1 м ≈ 21 px. В промптах масштаб дан в
«ростах героя»: в `outpost_scale_ref.png` герой стоит во дворе. Все размеры я
подгоню сам при сборке атласа, поэтому главное — пропорции и детали.

## Как генерировать

- **Один раздел — один новый чат и одна картинка.** Предмет занимает почти всю
  картинку.
- Отправить **общий блок** и **блок раздела** подряд, одним сообщением.
- Приложить **три** референса из `textures/src/hd/refs/`:
  - `outpost_grime_ref.png` — ворота Хольмвика: **по ним уровень грязи,
    износа, тон и детализация**. Это главный референс по «мрачности»;
  - `outpost_style_ref.png` — частокол, ворота, башни и знамёна Ордена: по ним
    **только конструкция, материалы и знак Ордена**. Они сами чистоватые,
    чистоту с них не брать;
  - `outpost_scale_ref.png` — двор аванпоста с героем, для ракурса и масштаба.
- Если всё равно вышло чисто — в тот же чат **промпт доработки** (в конце
  файла). Можно дважды.
- Фон прозрачный. Если вышел белый или серый — не страшно, уберу. Главное,
  чтобы вокруг предмета не было земли и травы.
- Класть в `reference_map_level/textures/src/hd/outpost/` под именем из раздела.

---

## Общий блок

```
Single game asset for a grim dark-fantasy action RPG (Scandinavia, 11th-12th
century), seen from a high top-down 3/4 camera, orthographic (no perspective
distortion), looking down at about 45-50 degrees: vertical faces are seen from
the front, roofs and the ground footprint are clearly visible from above.

REFERENCES. Image "grime" (dark stone gatehouse): copy its level of dirt,
weathering, darkness and detail density — this is the most important
reference. Image "style" (wooden palisade with banners): copy only the
construction, the materials and the emblem — NOT its cleanliness, it is too
clean. Image "scale" (gameplay screenshot): ONLY camera angle and scale, the
small armoured character is 1 unit tall.

Subject owner: the Order of the Dark Sun, a fanatical military order that
stormed a Norse town a few days ago and holds its gate from a fortified
outpost. Emblem: the Dark Sun — a black disc inside a ring of long jagged
rust-red rays, always hand-painted, faded, chipped and smeared, never crisp.

MOOD: grim, oppressive, filthy, cold and wet. The camp is intact and in use,
but after weeks of campaigning in rain and mud everything is worn out,
patched, sagging and stained. NOT ruined or burnt — but absolutely NOT new,
NOT neat, NOT tidy.

WEAR AND DIRT, everywhere and unevenly: cloth sagging between poles, frayed
and torn hems, mismatched patches of different cloth sewn with coarse
stitches, dark water stains and mildew blooms, soot and smoke streaks,
mud splashed and caked up to knee height, dried dark blood smears, rust
running from iron nails and rings, rotten and split timber, cracked and
crooked poles, knotted and repaired ropes, wet dark patches, dirty straw,
small debris lying around the base.

IRREGULAR, HAND-MADE: no symmetry, no straight clean lines, no identical
repeated parts, no uniform colour areas — every plank, pole, panel and rope
is slightly different, bent or uneven.

COLOUR AND VALUE: low-key and desaturated. About 70% of the image is in dark
values. Near-black charcoal cloth and almost black wet timber, dark oxblood
red, dull rust, dirty brass; the brightest highlight is only a dull grey. No
pure white, no bright colours, no saturated red.

Light: cold overcast, dim, from the top-left; heavy ambient occlusion, deep
black shadows under eaves, inside openings and at the base.

Art direction: realistic, heavy, gritty dark-fantasy concept art with the
density of a hand-painted matte painting. NOT cartoon, NOT stylized, NOT
toy-like, NOT a clean 3D render, NOT a mobile-game look, no outlines, no
plastic or smooth surfaces.

Very high detail and crisp: every fibre, splinter, stitch and stain sharply
defined, no blur, no soft smudging, no depth of field. ONE object only,
centred, filling about 90% of the image width. Transparent background (PNG
with alpha). No ground plane, no grass, no cast shadow on the ground, no
smoke, no fire glow, no people, no animals, no text, no letters.
```

---

## 1. `tent_a` — шатёр воинов, двускатный

Файл: `outpost/tent_a.png`. Формат: 1536×1024.

```
A large rectangular ridge tent of the Order's soldiers, sleeping place for
about six men. About 2 units tall at the ridge and 3.5 units long, seen from
the front-side at the 3/4 angle so both the long side and the front gable are
visible. Heavy near-black waxed canvas over a crooked timber ridge pole and
two leaning upright poles; the canvas sags between the poles, one side is
patched with a dark brown hide and a grey wool square, the lower edge is
caked with mud and torn in two places. Guy ropes, knotted and mended, run to
split wooden stakes driven at different angles. The front flap is tied back
with a dirty rope and shows a pitch-dark interior with a filthy straw
bedroll, a dented helmet and a pile of soaked cloaks. A long narrow
oxblood-red pennant with a faded hand-painted Dark Sun hangs limp and wet
from the front pole, its tail torn. A row of round wooden shields with
chipped, smeared Dark Sun paint leans against the long side, one with an
axe gash; a spear and a rusty axe beside them, a bucket of black water.
```

## 2. `tent_b` — шатёр воинов, круглый

Файл: `outpost/tent_b.png`. Формат: 1024×1024.

```
A round conical bell tent of the Order's soldiers, about 2.2 units tall and 2.5
units wide, on a single central pole that rises above the top with a small
rusted iron Dark Sun finial, slightly bent. Heavy near-black canvas walls in
uneven panels, several panels replaced with darker or browner cloth, smoke
stains spreading from the top vent, the lower band of the wall in dirty
oxblood red with the Dark Sun painted once by hand, half washed away by rain.
The cone is not perfectly round: it slumps on one side where a stake pulled
loose. Guy ropes fan out to stakes all around, one rope slack. The entrance
flap is half open, pitch dark inside. A crude weapon rest with two notched
spears and a crested helmet on a post next to the entrance, a closed iron-
bound chest with rust streaks, a puddle-dark trodden patch at the door.
```

## 3. `command_tent` — шатёр командира

Файл: `outpost/command_tent.png`. Формат: 1536×1024.

```
The commander's pavilion of the Order's outpost: a large, tall rectangular
marquee about 3 units tall and 5 units long, clearly the most important
structure in the camp — imposing and sinister, not luxurious. Double-pitched
roof of near-black canvas, heavy and damp, with a dark oxblood-red valance
along the eaves, its scalloped edge frayed and stained, tarnished brass rings
streaked with green and rust. Two tall carved timber poles at the front,
blackened with soot, carry long Dark Sun banners (black field, faded
rust-red jagged rays, ragged lower edge). The front is opened like a canopy
on two spears, showing a shadowed interior with a map table, a guttered
candle and a chair with a matted wolf fur. In front of the entrance: a small
raised platform of three warped planks with muddy boot marks, an iron
brazier stand full of cold black ash, a rack with a notched sword and a
spiked mace, a row of three human skulls on short stakes as a warning.
Guy ropes and stakes all around; mud and dark stains climb the lower canvas.
```

## 4. `pavise_row` — ряд щитов-павез стрелков

Файл: `outpost/pavise_row.png`. Формат: 1536×1024.

```
A short defensive line for crossbowmen and archers: five tall standing pavises
(large rectangular wooden shields 0.8 of a unit tall, curved, with a ridge
down the middle) set in an uneven, slightly crooked row on their wooden props,
about 3.5 units long in total, seen from the front at the 3/4 angle. Each
pavise is different: near-black paint worn through to dark wood at the edges,
the rust-red Dark Sun painted by hand and chipped, one pavise repaired with a
nailed plank, one leaning back further than the others, several arrow and
bolt shafts stuck in them, dried mud splashed on the lower half. Behind the
line: a bundle of bolts in a stained leather quiver leaning on a pavise, a
small barrel of arrows, a spare crossbow lying on a wet crate. The row must
read clearly as a firing position, not as a fence.
```

## 5. `supply_wagon` — повозка снабжения

Файл: `outpost/supply_wagon.png`. Формат: 1536×1024.

```
A heavy four-wheeled supply wagon of the Order, about 1.6 units tall and 3
units long, seen from the side-front at the 3/4 angle, parked with no animals
(the shafts lowered into the mud). Old dark tarred planks, one replaced with a
lighter rough board, iron-rimmed spoked wheels caked with thick mud and
straw, one wheel with a cracked spoke bound with rope. A near-black canvas
cover sagging between the hoops, patched and stained, tied down with knotted
ropes; the rear flap rolled up showing stacked crates with rust-streaked
iron bands, wet sacks of grain, bundles of spears. A small torn oxblood-red
Dark Sun pennant on a crooked pole at the front corner. A few crates and a
barrel with a stove-in lid unloaded beside the rear wheel.
```

## 6. `gatehouse_open` — ворота аванпоста, простые полевые, открытые

Файл: `outpost/gatehouse_open.png`. Формат: 1536×1024.
Приложить: `outpost_grime_ref.png`, `outpost_style_ref.png` (по нему только
брёвна частокола, чтобы ворота с ним стыковались), `outpost_scale_ref.png`.

Нынешние ворота-башня с тесовой крышей и резными драконами — слишком
богатые: Орден ставил аванпост наспех, сразу после штурма. Нужны простые
полевые ворота из того же леса, что и частокол. Створки распахнуты, проход
свободен: герой проходит через них.

```
Crude field gate of a hastily built war-camp palisade, put up in a few days
right after the assault on the town, by soldiers, from freshly felled trees
and whatever timber they could tear from the town. NOT a gatehouse, NOT a
tower, NO roof, NO shingles, NO carvings, NO dragon heads, NO decoration —
purely functional and ugly.
Construction: two thick rough tree-trunk posts, about 4 units tall, bark
still on in patches, axe-hewn, slightly leaning, driven into the mud and
braced with diagonal logs; a heavy crooked log lintel across the top, lashed
to the posts with thick rope and fixed with iron spikes. Short sections of
the sharpened-log palisade on both sides, the same logs as in the attached
palisade image, so the gate joins it — total width about 6.5 units.
The two gate leaves are made of split logs and mismatched planks nailed to
crude Z-braces, one of them clearly made from a door ripped out of a house.
BOTH leaves are swung wide open inwards; one hangs crooked on a rope hinge and
its lower corner sinks into the mud. The passage between the posts is
completely free, about 2.5 units wide, and the dark trampled mud of the camp
yard is visible through it.
On the lintel: one ragged oxblood-red cloth with the Dark Sun crudely painted
by hand, nailed on, torn and rain-soaked; two human skulls on spikes on top of
the posts as a warning. A few arrows stuck in the posts, a torch bracket of
bent iron, soot above it.
Grim and dirty: wet blackened timber, raw pale axe cuts already dirty, mud
caked up to knee height, rust runs from the spikes, dark stains.
Transparent background.
```

---

## Промпт доработки (в тот же чат, если вышло слишком чисто)

```
Good composition — keep the object, its shape, size, camera angle and
transparent background exactly the same. But it is far too clean, new and
neat. Make it much grimmer and more detailed:
- darker overall: push most of the image into deep values, desaturate, no
  bright or clean areas left;
- add heavy weathering everywhere: mud caked on the lower third, water and
  mildew stains, soot streaks, rust runs, dried dark blood smears, frayed and
  torn cloth edges, coarse mismatched patches, rot and splits in the wood;
- break the regularity: make poles crooked, cloth sag, ropes knotted and
  uneven, every repeated part slightly different, nothing symmetrical;
- the emblem must look hand-painted, faded and chipped, not printed;
- more fine detail: splinters, stitches, fibres, nail heads, small debris.
It must look like it has stood for weeks in cold rain in a war camp.
```

---

## Что я сделаю, когда картинки будут

1. Соберу атлас `textures/outpost_hd.png` и `.json` с теми же ключами, вырежу фон
   и подгоню размер к росту героя.
2. Перезапущу `tools/holmvik_approach.gd`: он сам поставит картинки на их места
   (`OUTPOST_SLOTS`) и добавит коллизию шатров и повозки.
3. Новыми воротами заменю нынешние ворота-башню и подгоню под них коллизию прохода.
4. Перепеку навмеш, проверю путь от старта и расстановку гарнизона.
5. Сделаю снимки двора днём и ночью, обновлю картинку карты.
