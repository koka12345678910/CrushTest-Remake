# Хольмвик — партия 8: толстая боковая стена

Стена, идущая сверху вниз (восточная, x = 1960), сейчас узкая: в открытом поле
читается как столб, а не как крепостная стена. Нужна одна новая картинка.

**Куда положить:** `reference_map_level/textures/src/hd/props_v7/wall_run_v2.png`
(старый `wall_run.png` не удалять).

**Приложить к промпту:**
- `textures/src/hd/refs/east_wall_now.png` — как стена выглядит сейчас;
- `textures/src/hd/props_v7/wall_tile_a.png` — стиль и камень.

Один новый чат, одна картинка. Фон прозрачный (белый или серый тоже уберу).

```
Single game asset for a grim dark-fantasy action RPG, high top-down 3/4
camera, orthographic (no perspective distortion), looking down at about 45-50
degrees. Subject: one straight section of a massive Norse fortress wall
(11th-12th century) that runs VERTICALLY on screen, from the top of the image
to the bottom, going away from the viewer. Because the wall runs away from the
camera we see mostly its TOP: a WIDE walkway (wide enough for three warriors
side by side) paved with worn dark stone and old timber planks, a row of heavy
merlons along BOTH edges of the walkway, and on the LEFT side a narrow strip of
the vertical wall face going down: huge rough-hewn granite blocks, stone
corbels, a thick sloped plinth at the bottom. The wall must look thick, heavy
and ancient, not like a thin fence or a pole. Total width of the wall about one
third of its length. The segment is PERFECTLY STRAIGHT and strictly vertical,
same width from top to bottom, cut flat at the top and bottom ends so copies
can be stacked into an endless wall. No towers, no buttresses, no gate, no end
caps. Match the attached wall image exactly in stone colour, block size and
weathering: dark warm grey-brown, low saturation, nothing pale or whitish.
Siege damage: scorch marks, a few knocked-out stones, broken planks. Overcast
dim light from the top-left, strong ambient occlusion. Very high detail, crisp
sharp edges, no blur. Transparent background (PNG with alpha). No ground, no
grass, no people, no text, no fog, no glow. Image format: tall portrait 1:2.
```
