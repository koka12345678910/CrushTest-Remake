# Хольмвик — река под стеной и большие ворота (партия 10)

Сейчас в игре стоят картинки, собранные из старого арта: ворота увеличены и
расширены, арка для реки врезана в обычный пролёт стены. Всё работает, но
нарисованные отдельно будут лучше. Коллизия и места на карте уже готовы —
нужно только положить файлы и пересобрать.

| Файл (положить в `textures/src/hd/props_v8/`) | Что это | Где на карте |
|---|---|---|
| `wall_river.png` | пролёт стены с аркой, под которой течёт река | 2 места: внутренняя и Нижняя стена |
| `gate_wide.png` | широкие массивные ворота | 3 места: внутренние, внешние, восточный квартал |

**Готовый архив для GPT:** `reference_map_level/CrushTest_Gates_River_For_GPT.zip` — задание и все
образцы вместе.

**Как генерировать вручную:** на каждую картинку — новый чат, приложить образцы, вставить
промпт целиком. Одна картинка за раз. Фон прозрачный; если вышел белый или серый —
присылай так, вырежу.

---

## 1. `wall_river` — стена с аркой для реки

Формат: 1536×1024. Приложить (из `reference_map_level/textures/src/hd/`):
- `props_v7/wall_tile_a.png` — обычный пролёт: **главный образец**, должно совпасть с ним;
- `refs/river/wall_river_now.png` — как арка стоит сейчас (только ширина и высота проёма);
- `refs/river/ingame_arch.png` — как это место выглядит в игре, угол камеры.

```
Single game asset for a grim dark-fantasy action RPG, high top-down 3/4 camera,
orthographic (no perspective distortion), looking down at about 45-50 degrees.
Subject: ONE straight section of the curtain wall of a Norse fortress (11th-12th
century) with a WATER GATE: a wide, low, heavy stone arch at the base of the wall
through which a river flows out from under the fortress.

It must be a copy of the attached wall section: same dark granite blocks, same
height, same horizontal bands at exactly the same heights, from top to bottom:
crenellated parapet with tall merlons and the wall-walk visible behind them; dark
timber hoarding with square loopholes; row of stepped stone corbels; coursed wall
face; battered plinth of huge blocks. Both outer ends are cut in a perfectly
straight vertical line through the full wall height, so ordinary sections join it
on the left and right with no visible seam.

The arch: centred, a round (slightly flattened) arch, opening width EXACTLY HALF
of the section width, opening height about 55-60% of the wall height, going down to
the very bottom edge of the section. It is framed by a thick double ring of massive
wedge-shaped voussoirs with a big cracked keystone carved with a worn Norse
serpent. On both sides the arch rests on heavy stone piers with pointed
cutwaters, built of the largest blocks in the wall, protruding a little towards
the viewer. Inside the arch we see the real thickness of the wall: the curved
underside of the vault and the inner side faces of the piers, falling into deep
shadow. A rusted iron grate (portcullis) is half raised: its lower spikes hang in
the upper third of the opening, one bar is broken, strands of river weed and a
rope are caught on it.

Water marks: a dark wet band, slime and dark green algae on the lowest blocks of
the piers, a pale mineral tide line above it, damp streaks running down from the
corbels, moss only in the joints. Siege damage: soot, a few arrows in the mortar,
one chipped merlon.

IMPORTANT: everything below the grate inside the arch must be EMPTY — fully
transparent, so the game river is visible through it. Do NOT paint water, waves,
river bed, boats, ground or reflections.

Palette: dark warm grey-brown stone, almost black weathered timber, rust; low
saturation, nothing pale or whitish. Overcast dim light from the top-left, strong
ambient occlusion. Realistic heavy dark-fantasy concept art — NOT cartoon, NOT
toy-like, NOT clean, NOT a mobile-game look. Very high detail, crisp sharp edges,
no blur. The section itself is about 1340 px wide and 1000 px tall (proportion
1.34 : 1, same as the attached wall section), centred, the margins are empty. The
bottom edge of the piers is one straight horizontal line. Transparent background (PNG with alpha). No
towers, no buttresses, no people, no text, no fog, no glow.
```

**Проверить перед отправкой мне:** края слева и справа срезаны ровно; полоса
дерева и консоли на той же высоте, что у образца; проём — половина ширины.

---

## 2. `gate_wide` — широкие массивные ворота

Формат: 1536×1024. Приложить:
- `props_v7/gate_main.webp` — прежние ворота: стиль, диск солнца, знамёна;
- `refs/river/gate_wide_now.png` — нынешняя увеличенная версия (пропорции прохода);
- `props_v7/wall_tile_a.png` — камень стены, к которой ворота примыкают;
- `refs/river/ingame_gate.png` — ворота в игре, у дороги стоит герой (масштаб).

```
Single game asset for a grim dark-fantasy action RPG, high top-down 3/4 camera,
orthographic (no perspective distortion), looking down at about 45-50 degrees.
Subject: the MAIN GATEHOUSE of Holmvik, a Norse regional stronghold (11th-12th
century) built to stop an army. It must feel ENORMOUS, wide and crushing: an
entrance for wagons and a full warband, not a door. Match the attached gatehouse
and wall section in stone, timber, colours, damage and level of detail.

Layout from left to right: a huge D-shaped gate tower, a very wide central block
with the gate passage, a second D-shaped tower. NO stubs of curtain wall at the
sides: the towers are the outermost parts of the image.

Towers: squat and extremely thick rather than tall and slim, about 1.2 times
taller than they are wide, on wide flaring battered plinths of granite boulders
bigger than a man, with deep-set arrow loops on two levels, a ring of heavy
corbels and machicolations, tall merlons and a burnt, partly collapsed timber
roof. Each tower has a thick stone buttress facing the viewer.

Central block: a wide round arch, the OPEN passage between the doors takes about
24-28% of the gatehouse width and goes all the way down to the ground. The arch is
framed by a double ring of massive voussoirs on heavy stone jambs, and shows the
real depth of the passage: vault and side walls sinking into shadow. Iron
portcullis raised high, only its spikes visible under the arch. Two enormous
iron-banded oak doors are swung fully open, seen almost edge-on against the
passage walls, splintered by a ram. Above the arch: a projecting machicolation
with murder holes, above it a big carved stone sun-disc, the old emblem of
Baldr, defaced with black tar in the shape of a dark sun; a fighting platform
with merlons between the towers. Torn dark-red banners with the black sun hang
from the towers, heavy rusted chains run from the wall to the passage.

Siege damage: soot and scorch marks around the gate, arrows in the mortar, one
deep catapult crater, broken merlons, old repairs with different stone.

IMPORTANT: the passage between the open doors below the portcullis must be EMPTY
— fully transparent, the game ground and the hero are visible through it. Do NOT
paint floor, road, courtyard or black fill there.

Palette: dark warm grey-brown stone, almost black timber, rust, dried-blood red
accents; low saturation, nothing pale or whitish. Overcast dim light from the
top-left, deep shadows under the corbels. Realistic heavy dark-fantasy concept
art — NOT cartoon, NOT toy-like, NOT clean, NOT a mobile-game look. Very high
detail, crisp sharp edges, no blur. The gatehouse is about 1300 px wide and 1000
px tall (proportion 1.3 : 1), centred, the margins are empty; the bottom edge is one straight ground line. Transparent background (PNG with
alpha). No ground, no grass, no people, no text, no smoke, no fire, no fog.
```

---

## Если вышло не так (дописать в том же чате)

- Проём закрашен водой или чёрным:
  `Remove everything inside the arch below the grate. That area must be fully transparent.`
- Проём узкий:
  `The opening is too narrow. Make it much wider: exactly half of the section width (for the gate: 24-28%), keep everything else.`
- Стена другой высоты или полосы не совпадают:
  `The horizontal bands must be at exactly the same heights as in the attached wall section: timber hoarding, corbels, plinth. Keep the same wall height.`
- Светло или мультяшно:
  `Too bright and too cartoon-like. Darker, heavier, realistic: dark warm grey-brown stone, near-black shadows in the joints, no pale stone.`

## Как поставить в игру

Просто скажи «положил ворота и арку» — или сам, по порядку:

1. `river_chasm_full.gd -- art` (сам найдёт новые файлы в `props_v8/`) → `--import`
2. `normal_bake.gd -- river_gate_hd` → `--import`
3. `river_chasm_full.gd -- apply` → `solid_footprints.gd -- apply` → `bake_navmesh.gd`
4. `cull_hidden_ground.gd` → `base_profiles.gd` → `holmvik_map.gd` (карта на M) → `--import`
