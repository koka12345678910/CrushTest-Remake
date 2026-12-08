# Хольмвик — партия 8: плиты площадей и земля

2026-12-08. Плиты на арене босса (двор храма Бальдра) и на площади перед
домом ярла слишком крупные. В земле `ground_cracked.png` отпечатаны
современные рифлёные ботинки. Снимки «как сейчас» лежат в общей папке
заметок, в `ground_shots/`.

## Вердикт: что не подходит и почему

| Что | Как сейчас | Почему выбивается | Что просим |
|---|---|---|---|
| **Плиты площадей** (`roads_v2/plaza_flagstones.png`, обе площади) | ≈ 3 плиты на ширину картинки. В игре одна плита около 68×31 px мира, а герой около 38 px: плита почти вдвое выше героя | Герой стоит на плите, как на столе, поэтому площадь кажется пустым полом великанов. Плита с рунами и узлом повторяется каждые ~200 px, и повтор бросается в глаза | 8–10 плит на ширину картинки, все разные, без рун и единственных в своём роде деталей. В игре плита станет 12–20 px, то есть треть-половина роста героя |
| **Земля с галькой** (`ground_cracked.png`, слой 1) | рыжая сухая глина, крупные камни; по диагонали цепочка из 7 следов рифлёной подошвы | Подошва с протектором — современный ботинок. След ~21 px мира, это половина героя. Рыжий цвет светлее и теплее остальной земли | тёмная влажная утоптанная земля с мелкой галькой, без следов совсем: следы героев игра рисует сама |
| **Утоптанная грязь** (`ground_dirt_tracks.png`, слой 0) | тёмная грязь, по центру бледные следы ног и колея по диагонали | Следы тех же великанских размеров. Колея — одна полоса через всю плитку, и при повторе она рисует заметную сетку | та же грязь без следов и колей, рисунок равномерный во все стороны |

Главное правило: **земля и камень тёмные, тёплые серо-бурые, как у города и
стен партии 7**. Рисунок равномерный, без одного крупного «героя» в кадре:
картинка повторяется по всей площади, и всё заметное повторяется вместе с
ней.

## Масштаб (для меня, генератору это не нужно)

Герой после уменьшения ≈ 38 px мира ≈ 1,8 м, значит 1 м ≈ 21 px.

- **Плиты.** Картинка = площадка ~4×4 м. В шейдере плитка станет
  ~84 px мира (`cobble_plaza_k` 0.7 → ~1.8). Если плит выйдет больше или
  меньше просимого, подгоню этим же числом. Главное, чтобы плиты были
  мелкие и разные.
- **Земля.** Картинка = площадка ~5×5 м, беру её целиком (кроп 1254 вместо
  700) на те же 112 px мира, что и сейчас. Самые крупные камни около
  15–20 см, это 3–4 px мира.

## Как генерировать

- **Один раздел — один новый чат и одна картинка.**
- Отправить **общий блок** и **блок раздела** подряд, одним сообщением.
- Квадрат 1:1, по всему кадру, **бесшовно** (края должны стыковаться).
  Никакого прозрачного фона и «островка»: нужна именно текстура на весь
  кадр.
- Вид строго сверху: никакой перспективы, горизонта или наклона.
- Референсы в `reference_map_level/textures/src/hd/refs/`:
  - `ground_tone_ref.png` — цвет земли и травы на карте (для всех разделов);
  - `plaza_scale_ref.png` — нынешние плиты с героем (только для раздела 1,
    чтобы было видно, насколько они велики);
  - `ground_bootprint_bad.png` — нынешний след подошвы (для раздела 2, как
    пример того, чего быть не должно).
- Файлы класть, куда указано в разделе. Старые не удалять.

---

## Общий блок

```
Seamless tileable ground texture for a grim dark-fantasy action RPG
(Scandinavian, 11th-12th century), seen STRAIGHT DOWN from above:
orthographic top view, no perspective, no horizon, no camera tilt.
Square 1:1, the texture fills the whole frame edge to edge, and the left/right
and top/bottom edges must tile seamlessly. Even, uniform distribution of
detail over the whole frame: no single focal object, no vignette, no
gradient from one side to the other, nothing that would form a visible
pattern when the image repeats many times.
Art direction: realistic, grim, high-end dark-fantasy concept art, crisp
and very detailed. NOT cartoon, NOT stylized, NOT a mobile-game look, no
outlines, no rounded "cookie" stones.
Colour: dark warm grey-brown, low saturation, matching the attached ground
screenshot. The brightest stone is only mid-grey; nothing pale, orange or
sandy.
Light: flat, soft overcast light from directly above, no cast shadows, no
strong highlights. The game adds its own lighting.
No footprints, no boot or shoe prints, no hoof prints, no wheel ruts, no
tracks of any kind. No people, no animals, no text, no runes, no symbols,
no blood, nothing modern.
```

---

## 1. Плиты площадей (площадь ярла и двор храма Бальдра)

Файл: `textures/src/hd/roads_v2/plaza_flagstones_v2.png`
Приложить: `ground_tone_ref.png`, `plaza_scale_ref.png`

```
Old stone paving of a Norse town square in front of a jarl's hall and a
temple courtyard: SMALL rough-cut flagstones of dark grey granite and slate,
laid in loose irregular courses. The image shows an area of about 4 x 4
metres: about 8-10 slabs across the width of the image and about 12-14 rows
from top to bottom. Every slab is different: rectangular and slightly
irregular, 40-80 cm long, worn and rounded at the edges, some cracked, some
chipped, a few sunk or tilted, a few small broken pieces filling gaps.
Joints between slabs are narrow (2-4 cm), clearly darker than the stone:
packed black soil, grit, tiny pebbles, dark moss and a few dry grass blades.
Slab surfaces: worn smooth in places, pitted elsewhere, faint lichen spots,
dark wet stains, soot. No large stones, no carvings, no runes, no knotwork,
no single special slab — all slabs look like ordinary paving of similar
importance.
The attached gameplay screenshot shows the CURRENT paving next to the
character: the slabs there are far too big. The new slabs must be 4-5 times
smaller: one slab is about a third to a half of the character's height.
Use the screenshot ONLY for scale, not for colour or style.
```

**Если хочешь, чтобы арена отличалась от площади ярла** (не обязательно):
сгенерируй второй вариант тем же блоком, заменив первую строку на
`Worn paving of a pagan temple courtyard: SMALL dressed granite slabs laid in
straighter, more regular courses than a town square, darker and older, with
more cracks and soot` и положи как `roads_v2/temple_flagstones.png`.
Тогда в шейдере добавлю отдельный срез для двора храма. Если будет только
один файл, он ляжет на обе площади.

---

## 2. Земля с галькой (замена `ground_cracked.png`)

Файл: `textures/src/hd/ground_pebbles_v2.png`
Приложить: `ground_tone_ref.png`, `ground_bootprint_bad.png`

```
Trodden dark earth of a northern village yard: damp packed dark brown soil
mixed with a lot of small gravel and pebbles. The image shows an area of
about 5 x 5 metres. Pebbles are small: mostly 1-5 cm, scattered evenly all
over, plus a handful of flat stones up to 15-20 cm half-buried in the soil.
Fine cracks in the dried crust here and there, a few tiny twigs, a few dry
grass blades and specks of dark moss. The soil is evenly trampled flat but
has NO footprints and NO tread marks.
The second attached image shows what is WRONG in the current texture:
modern boot prints with a ribbed rubber sole. There must be nothing like
that — no prints of any kind.
```

---

## 3. Утоптанная грязь (замена `ground_dirt_tracks.png`)

Файл: `textures/src/hd/ground_trodden_v2.png`
Приложить: `ground_tone_ref.png`

```
Bare trampled dark earth of a path and a village street after rain: smooth
packed dark brown mud, slightly damp, with subtle uneven low bumps and
shallow dips, a few fine dry cracks, a sprinkle of tiny grit, a few small
pebbles (1-3 cm), scattered pine needles, tiny twigs and a few dark fallen
leaves (small, 3-5 cm). The image shows an area of about 5 x 5 metres.
Detail is even in every direction: NO cart ruts, NO wheel tracks, NO
footprints, no puddles, no stripes, nothing running across the image.
```

---

## Что я сделаю, когда картинки будут

1. **Плиты.**
   - `cobble_road.gd`: срез 4 (а с `temple_flagstones.png` ещё и новый
     срез 5 для двора храма) → `--import` → `normal_bake cobble_layers`.
   - Подгоню `cobble_plaza_k`, чтобы плита была треть-половина героя.
   - Проверю снимками обеих площадей рядом с героем.
2. **Земля.**
   - В `build_terrain.gd` заменю `ground_cracked` и `ground_dirt_tracks`
     в `GROUND_HD` новыми файлами, кроп на всю картинку.
   - Шаг `tiles` → `--import` → `normal_bake ground_layers`.
   - Подгоню тон под соседние слои.
   - Снимками проверю, что повтор не виден.
3. Коллизию и навмеш это не трогает.
