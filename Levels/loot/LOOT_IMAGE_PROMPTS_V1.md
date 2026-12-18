# LOOT_IMAGE_PROMPTS_V1 — промпты для 13 изображений

The Last Oath, расходники. 12 иконок предметов и 1 спрайт летящего грузила. Каждый промпт самодостаточен: его копируют в **новый чат GPT** целиком (блоки PROMPT и NEGATIVE REQUIREMENTS) вместе с указанными референсами. Референсы лежат в `TLO_Loot_References.zip`.

Пока картинок нет, игра рисует заглушки кодом. Готовый файл достаточно положить по указанному пути с тем же именем — иконка подхватится сама, код менять не нужно.

## Какой стиль у игры (по фактическим файлам)

Изучены все шесть иконок `Shop/icons/icons_2/`, старые иконки `Shop/icons/`, талисманы `UI/icons_for_sigrid/`, окна сумки и лавки, плашка подобранного предмета, кадры заставки.

| Признак | Что в проекте | Что требуется от новых иконок |
|---|---|---|
| Художественный стиль | Мрачное северное фэнтези, живописный реализм: резкая фактура, видимые волокна, царапины, патина | Тот же приём. Предметы беднее зелий: без оправ, цепей и подвесок |
| Перспектива | Три четверти, чуть сверху (примерно 20–25°), почти без искажений | Так же |
| Свет | Тёплый основной слева сверху, слабый контровой справа, правый низ уходит в темноту | Так же |
| Контраст | Высокий локальный; мелкие яркие блики | Так же, но без внутреннего света |
| Палитра | Бронза, кожа, тёмное железо, кость; акцент — красный или золотой. Средняя насыщенность 0,46–0,76, яркость 0,19–0,63 (замерено) | Природные тона, насыщенность ниже. Свечение оставляем зельям — так игрок сразу отличает припас от магии |
| Детализация | Плотная, но крупные формы читаются первыми | Так же: в HUD иконка всего 34 px |
| Занимаемая область | Предмет доходит до краёв холста, закрашено 45–50% площади | 88% по большей стороне и поле 5%: у нынешних иконок края кое-где касаются границы, повторять это не нужно |
| Тени | Только собственная тень предмета, на «пол» ничего не падает | Так же |
| Прозрачность | Настоящая альфа (1254×1254). Старые иконки и талисманы — непрозрачные квадраты 256×256 с рамкой | Настоящая альфа, 1024×1024. Квадраты с рамкой образцом **не** служат |
| Где видна | Карточка 180 px, лавка, ячейка сумки около 80 px, быстрый слот около 100 px, эффект в HUD 34 px | Проверять в 40 px |

Советы по работе: делать по одной иконке на чат; первой сделать `black_bread`, и если стиль понравится, прикладывать её к следующим запросам **дополнительно** к указанным референсам. Если GPT вернул картинку с фоном — попросить: «Keep the object exactly the same, return it with real alpha transparency».

---

## 1. Чёрный хлеб

**Название предмета:** Чёрный хлеб
**ID:** `black_bread`
**Имя файла:** `black_bread.png`
**Путь размещения:** `UI/icons_loot/black_bread.png`
**Разрешение:** 1024×1024, PNG с прозрачностью
**Назначение:** иконка предмета — сумка, быстрый слот, лавка, плашка находки, значок эффекта в HUD
**Какие референсы приложить к GPT:**
1. `Shop/icons/icons_2/jar_honey.png` (в архиве — `icons/jar_honey.png`)
2. `Shop/icons/icons_2/rune_of_sacrifice.png` (`icons/rune_of_sacrifice.png`)

**Описание художественной задумки:** Бедная, но честная еда. Буханка должна читаться одним тёплым тёмно-коричневым пятном с светлым изломом. Без тарелки и ножа. Главное — не спутать с Хлебом поминовения: здесь форма продолговатая и неровная, без знаков и нити.

**PROMPT:**

```text
Create one game inventory icon. The first two attached images are icons that already exist in the same game: match their rendering technique, camera angle, light direction and level of detail. Do not copy their objects.

SUBJECT. A small rough loaf of dark rye bread, oblong and uneven, hand-shaped. The crust is nearly black-brown, dry and deeply cracked, with a light dusting of pale flour in the cracks. The right end has been broken off by hand, showing the dense, moist, grey-brown crumb inside with a ragged edge. A few small crumbs still cling to the break. On the top crust there is a very faint, shallow dent the size of a child's palm, barely noticeable. Colours: black-brown crust, warm brown edges, grey-brown crumb, dull off-white flour.

ART STYLE. Dark Norse low-fantasy game item icon, painted realism: a finished digital painting with believable materials, crisp fine surface detail (fibres, scratches, pores, dents, dried residue) and controlled painterly brushwork. It must look like it belongs with the attached reference icons from the same game: same rendering technique, same level of detail, same camera, same light. Grounded, worn, medieval, sombre. This is a humble everyday object, so it is plainer than the ornate potions in the references: no glow, no magic, no luxury.

CAMERA. Single object floating on an empty transparent background, seen in three-quarter view from slightly above (about 20-25 degrees), long-lens perspective with almost no distortion.

LIGHTING. One warm key light from the upper left, a faint cool-brown rim light on the right edge, deep dark occlusion in the folds and on the lower right. High local contrast, so that the form reads against a near-black user interface. The lightest highlights are small. There is no cast shadow on the ground and no contact shadow, only shading on the object itself.

COLOUR. Muted natural palette: browns, bone, ochre, iron grey, dirty green. Medium to low saturation. The outer silhouette must stay a little lighter than pure black so that it does not disappear on a black interface.

COMPOSITION. The object is centred and fills about 88 percent of the canvas in its longer dimension, with at least 5 percent of empty transparent margin on every side. Nothing is cropped. Strong simple silhouette that is still recognisable when the icon is reduced to 40 by 40 pixels: big shapes first, tiny details second.

OUTPUT. PNG, 1024 x 1024 pixels, real alpha transparency (RGBA). The background is fully transparent, not white, not black, not a painted checkerboard. Clean antialiased edges without a light or dark halo.
```

**NEGATIVE REQUIREMENTS:**

```text
No text, letters, numbers, labels, watermark or signature. No frame, border, card, slot or user interface. No background, table, floor, cloth, landscape or props around the object. No cast shadow, no fog, no smoke, no sparks, no particles, no aura, no glow. No hands or people. No cropped edges. No cartoon or mobile-game look, no thick outline, no cel shading, no plastic or glossy 3D-render look, no pixel art, no oversaturated colours. No modern objects. Not several variants in one image: exactly one icon. No round loaf, no carved symbol, no string, no butter, no knife, no plate, no golden fluffy wheat bread.
```

**Проверка результата:** размер 1024×1024, формат PNG с альфой (углы полностью прозрачны, нет нарисованной «шахматки»); ничего не обрезано, поле не меньше 5%; нет текста, рамки, тени на «полу» и свечения; нет светлой каймы на чёрном фоне; при уменьшении до 80 px (ячейка сумки) и 40 px (значок эффекта) предмет узнаётся; форма продолговатая, излом виден; рядом с memorial_bread.png предметы не путаются.

---

## 2. Вяленая треска

**Название предмета:** Вяленая треска
**ID:** `dried_cod`
**Имя файла:** `dried_cod.png`
**Путь размещения:** `UI/icons_loot/dried_cod.png`
**Разрешение:** 1024×1024, PNG с прозрачностью
**Назначение:** иконка предмета — сумка, быстрый слот, лавка, плашка находки, значок эффекта в HUD
**Какие референсы приложить к GPT:**
1. `Shop/icons/icons_2/jar_honey.png` (в архиве — `icons/jar_honey.png`)
2. `Shop/icons/icons_2/valkyrie's_song.png` (`icons/valkyries_song.png`)

**Описание художественной задумки:** Две рыбины крест-накрест или рядом, стянутые бечёвкой, — узнаваемый силуэт хвостов. Сухая, жёсткая, дорожная еда, а не свежий улов.

**PROMPT:**

```text
Create one game inventory icon. The first two attached images are icons that already exist in the same game: match their rendering technique, camera angle, light direction and level of detail. Do not copy their objects.

SUBJECT. Two small wind-dried cod (Norse stockfish) laid side by side on a slight diagonal, heads removed, tails pointing to the upper right and spreading slightly apart, tied together around the middle with two turns of coarse linen twine and a simple knot. The skin is grey-brown, wrinkled, leathery and stiff. The belly is split open and shows dry yellowish-beige flesh. Patches of white salt crystals sit along the folds and fins. The fins and tails are brittle, with slightly chipped edges. Colours: grey-brown, dull beige, straw-coloured twine, dirty white salt.

ART STYLE. Dark Norse low-fantasy game item icon, painted realism: a finished digital painting with believable materials, crisp fine surface detail (fibres, scratches, pores, dents, dried residue) and controlled painterly brushwork. It must look like it belongs with the attached reference icons from the same game: same rendering technique, same level of detail, same camera, same light. Grounded, worn, medieval, sombre. This is a humble everyday object, so it is plainer than the ornate potions in the references: no glow, no magic, no luxury.

CAMERA. Single object floating on an empty transparent background, seen in three-quarter view from slightly above (about 20-25 degrees), long-lens perspective with almost no distortion.

LIGHTING. One warm key light from the upper left, a faint cool-brown rim light on the right edge, deep dark occlusion in the folds and on the lower right. High local contrast, so that the form reads against a near-black user interface. The lightest highlights are small. There is no cast shadow on the ground and no contact shadow, only shading on the object itself.

COLOUR. Muted natural palette: browns, bone, ochre, iron grey, dirty green. Medium to low saturation. The outer silhouette must stay a little lighter than pure black so that it does not disappear on a black interface.

COMPOSITION. The object is centred and fills about 88 percent of the canvas in its longer dimension, with at least 5 percent of empty transparent margin on every side. Nothing is cropped. Strong simple silhouette that is still recognisable when the icon is reduced to 40 by 40 pixels: big shapes first, tiny details second.

OUTPUT. PNG, 1024 x 1024 pixels, real alpha transparency (RGBA). The background is fully transparent, not white, not black, not a painted checkerboard. Clean antialiased edges without a light or dark halo.
```

**NEGATIVE REQUIREMENTS:**

```text
No text, letters, numbers, labels, watermark or signature. No frame, border, card, slot or user interface. No background, table, floor, cloth, landscape or props around the object. No cast shadow, no fog, no smoke, no sparks, no particles, no aura, no glow. No hands or people. No cropped edges. No cartoon or mobile-game look, no thick outline, no cel shading, no plastic or glossy 3D-render look, no pixel art, no oversaturated colours. No modern objects. Not several variants in one image: exactly one icon. No fresh shiny wet fish, no blue or silver gloss, no eyes staring at the viewer, no water, no ice, no fish bones only, no fishing rod.
```

**Проверка результата:** размер 1024×1024, формат PNG с альфой (углы полностью прозрачны, нет нарисованной «шахматки»); ничего не обрезано, поле не меньше 5%; нет текста, рамки, тени на «полу» и свечения; нет светлой каймы на чёрном фоне; при уменьшении до 80 px (ячейка сумки) и 40 px (значок эффекта) предмет узнаётся; две рыбы и бечёвка видны в 40 px; рыба сухая, без блеска.

---

## 3. Хвойный отвар

**Название предмета:** Хвойный отвар
**ID:** `pine_brew`
**Имя файла:** `pine_brew.png`
**Путь размещения:** `UI/icons_loot/pine_brew.png`
**Разрешение:** 1024×1024, PNG с прозрачностью
**Назначение:** иконка предмета — сумка, быстрый слот, лавка, плашка находки, значок эффекта в HUD
**Какие референсы приложить к GPT:**
1. `Shop/icons/icons_2/jar_honey.png` (в архиве — `icons/jar_honey.png`)
2. `Shop/icons/icons_2/valhalla_elixir.png` (`icons/valhalla_elixir.png`)

**Описание художественной задумки:** Самое простое стекло в игре: мутное, кривое, домашнее. От дорогих зелий его отличает зелень, деревянная пробка и веточка сосны — они и должны читаться.

**PROMPT:**

```text
Create one game inventory icon. The first two attached images are icons that already exist in the same game: match their rendering technique, camera angle, light direction and level of detail. Do not copy their objects.

SUBJECT. A small pot-bellied bottle of thick, cloudy, greenish hand-blown glass with tiny bubbles and an uneven wall. It is filled about three quarters with a murky brown-green herbal brew with sediment at the bottom. It is closed by a plain whittled wooden stopper. A short fresh pine twig with dark green needles is tied to the neck with rough twine and leans to the right beyond the silhouette. The glass has soft dull reflections and dried drips under the stopper. Colours: bottle green, olive brown, pale wood, dark pine green.

ART STYLE. Dark Norse low-fantasy game item icon, painted realism: a finished digital painting with believable materials, crisp fine surface detail (fibres, scratches, pores, dents, dried residue) and controlled painterly brushwork. It must look like it belongs with the attached reference icons from the same game: same rendering technique, same level of detail, same camera, same light. Grounded, worn, medieval, sombre. This is a humble everyday object, so it is plainer than the ornate potions in the references: no glow, no magic, no luxury.

CAMERA. Single object floating on an empty transparent background, seen in three-quarter view from slightly above (about 20-25 degrees), long-lens perspective with almost no distortion.

LIGHTING. One warm key light from the upper left, a faint cool-brown rim light on the right edge, deep dark occlusion in the folds and on the lower right. High local contrast, so that the form reads against a near-black user interface. The lightest highlights are small. There is no cast shadow on the ground and no contact shadow, only shading on the object itself.

COLOUR. Muted natural palette: browns, bone, ochre, iron grey, dirty green. Medium to low saturation. The outer silhouette must stay a little lighter than pure black so that it does not disappear on a black interface.

COMPOSITION. The object is centred and fills about 88 percent of the canvas in its longer dimension, with at least 5 percent of empty transparent margin on every side. Nothing is cropped. Strong simple silhouette that is still recognisable when the icon is reduced to 40 by 40 pixels: big shapes first, tiny details second.

OUTPUT. PNG, 1024 x 1024 pixels, real alpha transparency (RGBA). The background is fully transparent, not white, not black, not a painted checkerboard. Clean antialiased edges without a light or dark halo.
```

**NEGATIVE REQUIREMENTS:**

```text
No text, letters, numbers, labels, watermark or signature. No frame, border, card, slot or user interface. No background, table, floor, cloth, landscape or props around the object. No cast shadow, no fog, no smoke, no sparks, no particles, no aura, no glow. No hands or people. No cropped edges. No cartoon or mobile-game look, no thick outline, no cel shading, no plastic or glossy 3D-render look, no pixel art, no oversaturated colours. No modern objects. Not several variants in one image: exactly one icon. No glowing liquid, no metal ornaments, no runes, no pendant, no clean laboratory glass, no bright emerald or neon green, no cork with a wax seal.
```

**Проверка результата:** размер 1024×1024, формат PNG с альфой (углы полностью прозрачны, нет нарисованной «шахматки»); ничего не обрезано, поле не меньше 5%; нет текста, рамки, тени на «полу» и свечения; нет светлой каймы на чёрном фоне; при уменьшении до 80 px (ячейка сумки) и 40 px (значок эффекта) предмет узнаётся; зелёный приглушённый, жидкость не светится; веточка сосны выходит за силуэт бутылки.

---

## 4. Корень дягиля

**Название предмета:** Корень дягиля
**ID:** `angelica_root`
**Имя файла:** `angelica_root.png`
**Путь размещения:** `UI/icons_loot/angelica_root.png`
**Разрешение:** 1024×1024, PNG с прозрачностью
**Назначение:** иконка предмета — сумка, быстрый слот, лавка, плашка находки, значок эффекта в HUD
**Какие референсы приложить к GPT:**
1. `Shop/icons/icons_2/rune_of_sacrifice.png` (`icons/rune_of_sacrifice.png`)
2. `Shop/icons/icons_2/jar_honey.png` (в архиве — `icons/jar_honey.png`)

**Описание художественной задумки:** Корень прямо из земли: кривой, узловатый, чуть похожий на руку. Ни бутылки, ни мешочка. Увядшие листья дают зелёный акцент сверху.

**PROMPT:**

```text
Create one game inventory icon. The first two attached images are icons that already exist in the same game: match their rendering technique, camera angle, light direction and level of detail. Do not copy their objects.

SUBJECT. One thick twisted angelica root, freshly pulled from the ground, placed diagonally from the lower left to the upper right. The root is light brown, ringed and knobbly, and splits at the bottom into three or four thick branches and several thin hairy rootlets. Dark damp earth is stuck in the creases. At the top there is a short cut stem with three or four small wilted, drooping leaves in dull green with yellowing edges. The skin is scraped in one place and shows pale cream flesh. Colours: light brown, cream, dark soil brown, faded olive green.

ART STYLE. Dark Norse low-fantasy game item icon, painted realism: a finished digital painting with believable materials, crisp fine surface detail (fibres, scratches, pores, dents, dried residue) and controlled painterly brushwork. It must look like it belongs with the attached reference icons from the same game: same rendering technique, same level of detail, same camera, same light. Grounded, worn, medieval, sombre. This is a humble everyday object, so it is plainer than the ornate potions in the references: no glow, no magic, no luxury.

CAMERA. Single object floating on an empty transparent background, seen in three-quarter view from slightly above (about 20-25 degrees), long-lens perspective with almost no distortion.

LIGHTING. One warm key light from the upper left, a faint cool-brown rim light on the right edge, deep dark occlusion in the folds and on the lower right. High local contrast, so that the form reads against a near-black user interface. The lightest highlights are small. There is no cast shadow on the ground and no contact shadow, only shading on the object itself.

COLOUR. Muted natural palette: browns, bone, ochre, iron grey, dirty green. Medium to low saturation. The outer silhouette must stay a little lighter than pure black so that it does not disappear on a black interface.

COMPOSITION. The object is centred and fills about 88 percent of the canvas in its longer dimension, with at least 5 percent of empty transparent margin on every side. Nothing is cropped. Strong simple silhouette that is still recognisable when the icon is reduced to 40 by 40 pixels: big shapes first, tiny details second.

OUTPUT. PNG, 1024 x 1024 pixels, real alpha transparency (RGBA). The background is fully transparent, not white, not black, not a painted checkerboard. Clean antialiased edges without a light or dark halo.
```

**NEGATIVE REQUIREMENTS:**

```text
No text, letters, numbers, labels, watermark or signature. No frame, border, card, slot or user interface. No background, table, floor, cloth, landscape or props around the object. No cast shadow, no fog, no smoke, no sparks, no particles, no aura, no glow. No hands or people. No cropped edges. No cartoon or mobile-game look, no thick outline, no cel shading, no plastic or glossy 3D-render look, no pixel art, no oversaturated colours. No modern objects. Not several variants in one image: exactly one icon. No human face or mandrake body, no flower, no carrot or ginseng look in bright orange, no pot, no bundle of several roots, no lush bright leaves.
```

**Проверка результата:** размер 1024×1024, формат PNG с альфой (углы полностью прозрачны, нет нарисованной «шахматки»); ничего не обрезано, поле не меньше 5%; нет текста, рамки, тени на «полу» и свечения; нет светлой каймы на чёрном фоне; при уменьшении до 80 px (ячейка сумки) и 40 px (значок эффекта) предмет узнаётся; корень не похож на морковь или мандрагору с лицом; листья тусклые.

---

## 5. Кабаний жир

**Название предмета:** Кабаний жир
**ID:** `boar_fat`
**Имя файла:** `boar_fat.png`
**Путь размещения:** `UI/icons_loot/boar_fat.png`
**Разрешение:** 1024×1024, PNG с прозрачностью
**Назначение:** иконка предмета — сумка, быстрый слот, лавка, плашка находки, значок эффекта в HUD
**Какие референсы приложить к GPT:**
1. `Shop/icons/icons_2/jar_honey.png` (в архиве — `icons/jar_honey.png`)
2. `Shop/icons/icons_2/rune_of_sacrifice.png` (`icons/rune_of_sacrifice.png`)

**Описание художественной задумки:** Низкая плошка с жиром. Узнаётся по светлому овалу жира в тёмном дереве; след пальца — вторая по важности деталь.

**PROMPT:**

```text
Create one game inventory icon. The first two attached images are icons that already exist in the same game: match their rendering technique, camera angle, light direction and level of detail. Do not copy their objects.

SUBJECT. A low, wide, crudely carved wooden bowl, dark and grease-stained, with visible knife marks and one small crack in the rim. It is filled to the top with thick, dense, yellowish-white rendered boar fat with a matte waxy surface. One clear groove left by a finger runs across the fat, with a small raised ridge at its end. A little fat is smeared over the rim on the left side. Two or three short dark boar bristles are stuck in the fat. The view is high enough for the surface of the fat to be a large light oval. Colours: dark brown wood, ivory, pale dirty yellow.

ART STYLE. Dark Norse low-fantasy game item icon, painted realism: a finished digital painting with believable materials, crisp fine surface detail (fibres, scratches, pores, dents, dried residue) and controlled painterly brushwork. It must look like it belongs with the attached reference icons from the same game: same rendering technique, same level of detail, same camera, same light. Grounded, worn, medieval, sombre. This is a humble everyday object, so it is plainer than the ornate potions in the references: no glow, no magic, no luxury.

CAMERA. Single object floating on an empty transparent background, seen in three-quarter view from slightly above (about 20-25 degrees), long-lens perspective with almost no distortion.

LIGHTING. One warm key light from the upper left, a faint cool-brown rim light on the right edge, deep dark occlusion in the folds and on the lower right. High local contrast, so that the form reads against a near-black user interface. The lightest highlights are small. There is no cast shadow on the ground and no contact shadow, only shading on the object itself.

COLOUR. Muted natural palette: browns, bone, ochre, iron grey, dirty green. Medium to low saturation. The outer silhouette must stay a little lighter than pure black so that it does not disappear on a black interface.

COMPOSITION. The object is centred and fills about 88 percent of the canvas in its longer dimension, with at least 5 percent of empty transparent margin on every side. Nothing is cropped. Strong simple silhouette that is still recognisable when the icon is reduced to 40 by 40 pixels: big shapes first, tiny details second.

OUTPUT. PNG, 1024 x 1024 pixels, real alpha transparency (RGBA). The background is fully transparent, not white, not black, not a painted checkerboard. Clean antialiased edges without a light or dark halo.
```

**NEGATIVE REQUIREMENTS:**

```text
No text, letters, numbers, labels, watermark or signature. No frame, border, card, slot or user interface. No background, table, floor, cloth, landscape or props around the object. No cast shadow, no fog, no smoke, no sparks, no particles, no aura, no glow. No hands or people. No cropped edges. No cartoon or mobile-game look, no thick outline, no cel shading, no plastic or glossy 3D-render look, no pixel art, no oversaturated colours. No modern objects. Not several variants in one image: exactly one icon. No melted liquid oil, no cream cake or ice cream look, no spoon, no meat, no boar head, no tusks, no pure white.
```

**Проверка результата:** размер 1024×1024, формат PNG с альфой (углы полностью прозрачны, нет нарисованной «шахматки»); ничего не обрезано, поле не меньше 5%; нет текста, рамки, тени на «полу» и свечения; нет светлой каймы на чёрном фоне; при уменьшении до 80 px (ячейка сумки) и 40 px (значок эффекта) предмет узнаётся; жир матовый и плотный, след пальца виден в карточке; не похоже на сметану или мороженое.

---

## 6. Сосновая смола

**Название предмета:** Сосновая смола
**ID:** `pine_resin`
**Имя файла:** `pine_resin.png`
**Путь размещения:** `UI/icons_loot/pine_resin.png`
**Разрешение:** 1024×1024, PNG с прозрачностью
**Назначение:** иконка предмета — сумка, быстрый слот, лавка, плашка находки, значок эффекта в HUD
**Какие референсы приложить к GPT:**
1. `Shop/icons/icons_2/jar_honey.png` (в архиве — `icons/jar_honey.png`)
2. `Shop/icons/icons_2/rune_of_sacrifice.png` (`icons/rune_of_sacrifice.png`)

**Описание художественной задумки:** Кусок коры, а не баночка. Янтарь тусклый, застывший — без внутреннего огня, который есть у Мёда Поэзии: иначе их перепутают. Иконка jar_honey здесь важна как отрицательный пример: янтарь смолы должен быть заметно тусклее.

**PROMPT:**

```text
Create one game inventory icon. The first two attached images are icons that already exist in the same game: match their rendering technique, camera angle, light direction and level of detail. Do not copy their objects.

SUBJECT. A hand-sized slab of dark pine bark, thick, layered and flaky, standing slightly tilted. Heavy drips of old hardened pine resin run down its face and collect in two or three big drops at the lower edge. The resin is dark amber, semi-opaque and dusty, with a few trapped bubbles and only small dull highlights. Several dry pine needles and bits of bark are stuck to it. The broken edges of the bark show reddish-brown wood fibres. Colours: grey-black bark, rusty brown, dull dark amber.

ART STYLE. Dark Norse low-fantasy game item icon, painted realism: a finished digital painting with believable materials, crisp fine surface detail (fibres, scratches, pores, dents, dried residue) and controlled painterly brushwork. It must look like it belongs with the attached reference icons from the same game: same rendering technique, same level of detail, same camera, same light. Grounded, worn, medieval, sombre. This is a humble everyday object, so it is plainer than the ornate potions in the references: no glow, no magic, no luxury.

CAMERA. Single object floating on an empty transparent background, seen in three-quarter view from slightly above (about 20-25 degrees), long-lens perspective with almost no distortion.

LIGHTING. One warm key light from the upper left, a faint cool-brown rim light on the right edge, deep dark occlusion in the folds and on the lower right. High local contrast, so that the form reads against a near-black user interface. The lightest highlights are small. There is no cast shadow on the ground and no contact shadow, only shading on the object itself.

COLOUR. Muted natural palette: browns, bone, ochre, iron grey, dirty green. Medium to low saturation. The outer silhouette must stay a little lighter than pure black so that it does not disappear on a black interface.

COMPOSITION. The object is centred and fills about 88 percent of the canvas in its longer dimension, with at least 5 percent of empty transparent margin on every side. Nothing is cropped. Strong simple silhouette that is still recognisable when the icon is reduced to 40 by 40 pixels: big shapes first, tiny details second.

OUTPUT. PNG, 1024 x 1024 pixels, real alpha transparency (RGBA). The background is fully transparent, not white, not black, not a painted checkerboard. Clean antialiased edges without a light or dark halo.
```

**NEGATIVE REQUIREMENTS:**

```text
No text, letters, numbers, labels, watermark or signature. No frame, border, card, slot or user interface. No background, table, floor, cloth, landscape or props around the object. No cast shadow, no fog, no smoke, no sparks, no particles, no aura, no glow. No hands or people. No cropped edges. No cartoon or mobile-game look, no thick outline, no cel shading, no plastic or glossy 3D-render look, no pixel art, no oversaturated colours. No modern objects. Not several variants in one image: exactly one icon. No glowing or fiery amber, no honey, no jar, no polished gemstone, no insect inside, no tree trunk, no bright orange.
```

**Проверка результата:** размер 1024×1024, формат PNG с альфой (углы полностью прозрачны, нет нарисованной «шахматки»); ничего не обрезано, поле не меньше 5%; нет текста, рамки, тени на «полу» и свечения; нет светлой каймы на чёрном фоне; при уменьшении до 80 px (ячейка сумки) и 40 px (значок эффекта) предмет узнаётся; янтарь тусклый, рядом с «Мёдом Поэзии» предметы не путаются.

---

## 7. Костяная крошка

**Название предмета:** Костяная крошка
**ID:** `bone_grit`
**Имя файла:** `bone_grit.png`
**Путь размещения:** `UI/icons_loot/bone_grit.png`
**Разрешение:** 1024×1024, PNG с прозрачностью
**Назначение:** иконка предмета — сумка, быстрый слот, лавка, плашка находки, значок эффекта в HUD
**Какие референсы приложить к GPT:**
1. `Shop/icons/icons_2/jar_honey.png` (в архиве — `icons/jar_honey.png`)
2. `Shop/icons/icons_2/berserk.png` (`icons/berserk.png`)

**Описание художественной задумки:** Раскрытый мешочек: тёмная ткань, светлая горка кости. Жутковатая деталь — пара обломков, похожих на зубы, — только для тех, кто вглядится.

**PROMPT:**

```text
Create one game inventory icon. The first two attached images are icons that already exist in the same game: match their rendering technique, camera angle, light direction and level of detail. Do not copy their objects.

SUBJECT. A small open pouch of coarse dark linen, its neck untied and folded outwards, with a loose rough cord hanging down at the right. The pouch is full of off-white crushed bone: fine chalky grit with several larger sharp splinters sticking out of the top. Two of the fragments look like broken teeth, but this is subtle. A little grit has spilled over the rim and clings to the cloth. The fabric is patched, frayed and stained with grease. Colours: dark grey-brown cloth, chalky ivory, cold grey, a trace of yellowed bone.

ART STYLE. Dark Norse low-fantasy game item icon, painted realism: a finished digital painting with believable materials, crisp fine surface detail (fibres, scratches, pores, dents, dried residue) and controlled painterly brushwork. It must look like it belongs with the attached reference icons from the same game: same rendering technique, same level of detail, same camera, same light. Grounded, worn, medieval, sombre. This is a humble everyday object, so it is plainer than the ornate potions in the references: no glow, no magic, no luxury.

CAMERA. Single object floating on an empty transparent background, seen in three-quarter view from slightly above (about 20-25 degrees), long-lens perspective with almost no distortion.

LIGHTING. One warm key light from the upper left, a faint cool-brown rim light on the right edge, deep dark occlusion in the folds and on the lower right. High local contrast, so that the form reads against a near-black user interface. The lightest highlights are small. There is no cast shadow on the ground and no contact shadow, only shading on the object itself.

COLOUR. Muted natural palette: browns, bone, ochre, iron grey, dirty green. Medium to low saturation. The outer silhouette must stay a little lighter than pure black so that it does not disappear on a black interface.

COMPOSITION. The object is centred and fills about 88 percent of the canvas in its longer dimension, with at least 5 percent of empty transparent margin on every side. Nothing is cropped. Strong simple silhouette that is still recognisable when the icon is reduced to 40 by 40 pixels: big shapes first, tiny details second.

OUTPUT. PNG, 1024 x 1024 pixels, real alpha transparency (RGBA). The background is fully transparent, not white, not black, not a painted checkerboard. Clean antialiased edges without a light or dark halo.
```

**NEGATIVE REQUIREMENTS:**

```text
No text, letters, numbers, labels, watermark or signature. No frame, border, card, slot or user interface. No background, table, floor, cloth, landscape or props around the object. No cast shadow, no fog, no smoke, no sparks, no particles, no aura, no glow. No hands or people. No cropped edges. No cartoon or mobile-game look, no thick outline, no cel shading, no plastic or glossy 3D-render look, no pixel art, no oversaturated colours. No modern objects. Not several variants in one image: exactly one icon. No skull, no whole bones, no blood, no glowing dust, no flour sack, no coins, no printed label, no pile of grit on the ground next to the pouch.
```

**Проверка результата:** размер 1024×1024, формат PNG с альфой (углы полностью прозрачны, нет нарисованной «шахматки»); ничего не обрезано, поле не меньше 5%; нет текста, рамки, тени на «полу» и свечения; нет светлой каймы на чёрном фоне; при уменьшении до 80 px (ячейка сумки) и 40 px (значок эффекта) предмет узнаётся; светлая горка контрастирует с мешочком; нет черепов и крови.

---

## 8. Рыбацкое грузило

**Название предмета:** Рыбацкое грузило
**ID:** `fishing_sinker`
**Имя файла:** `fishing_sinker.png`
**Путь размещения:** `UI/icons_loot/fishing_sinker.png`
**Разрешение:** 1024×1024, PNG с прозрачностью
**Назначение:** иконка предмета — сумка, быстрый слот, лавка, плашка находки, значок эффекта в HUD
**Какие референсы приложить к GPT:**
1. `Shop/icons/icons_2/rune_of_sacrifice.png` (`icons/rune_of_sacrifice.png`)
2. `Shop/icons/icons_2/fenrir.png` (`icons/fenrir.png`)

**Описание художественной задумки:** Тяжёлая капля тёмного свинца с ушком и обрывком верёвки. В сетке сумки должна читаться как «камень с хвостиком», который хочется бросить.

**PROMPT:**

```text
Create one game inventory icon. The first two attached images are icons that already exist in the same game: match their rendering technique, camera angle, light direction and level of detail. Do not copy their objects.

SUBJECT. A single heavy teardrop-shaped fishing sinker made of old darkened lead, narrow at the top and swollen at the bottom, slightly tilted to the left. A round hole is drilled through the narrow top, and a short torn piece of coarse salt-stiffened fishing rope is knotted through it, with frayed ends going up to the right. The metal is dull, dented and scratched, with hammer marks, a few brighter grey scrapes and a thin whitish oxide in the dents. Colours: dark blue-grey lead, pale grey scratches, dirty beige rope.

ART STYLE. Dark Norse low-fantasy game item icon, painted realism: a finished digital painting with believable materials, crisp fine surface detail (fibres, scratches, pores, dents, dried residue) and controlled painterly brushwork. It must look like it belongs with the attached reference icons from the same game: same rendering technique, same level of detail, same camera, same light. Grounded, worn, medieval, sombre. This is a humble everyday object, so it is plainer than the ornate potions in the references: no glow, no magic, no luxury.

CAMERA. Single object floating on an empty transparent background, seen in three-quarter view from slightly above (about 20-25 degrees), long-lens perspective with almost no distortion.

LIGHTING. One warm key light from the upper left, a faint cool-brown rim light on the right edge, deep dark occlusion in the folds and on the lower right. High local contrast, so that the form reads against a near-black user interface. The lightest highlights are small. There is no cast shadow on the ground and no contact shadow, only shading on the object itself.

COLOUR. Muted natural palette: browns, bone, ochre, iron grey, dirty green. Medium to low saturation. The outer silhouette must stay a little lighter than pure black so that it does not disappear on a black interface.

COMPOSITION. The object is centred and fills about 88 percent of the canvas in its longer dimension, with at least 5 percent of empty transparent margin on every side. Nothing is cropped. Strong simple silhouette that is still recognisable when the icon is reduced to 40 by 40 pixels: big shapes first, tiny details second.

OUTPUT. PNG, 1024 x 1024 pixels, real alpha transparency (RGBA). The background is fully transparent, not white, not black, not a painted checkerboard. Clean antialiased edges without a light or dark halo.
```

**NEGATIVE REQUIREMENTS:**

```text
No text, letters, numbers, labels, watermark or signature. No frame, border, card, slot or user interface. No background, table, floor, cloth, landscape or props around the object. No cast shadow, no fog, no smoke, no sparks, no particles, no aura, no glow. No hands or people. No cropped edges. No cartoon or mobile-game look, no thick outline, no cel shading, no plastic or glossy 3D-render look, no pixel art, no oversaturated colours. No modern objects. Not several variants in one image: exactly one icon. No fishing hook, no fish, no net, no chain, no polished chrome, no bell, no modern swivel, no glossy reflections.
```

**Проверка результата:** размер 1024×1024, формат PNG с альфой (углы полностью прозрачны, нет нарисованной «шахматки»); ничего не обрезано, поле не меньше 5%; нет текста, рамки, тени на «полу» и свечения; нет светлой каймы на чёрном фоне; при уменьшении до 80 px (ячейка сумки) и 40 px (значок эффекта) предмет узнаётся; силуэт — капля с верёвкой; металл отделяется от чёрного фона.

---

## 9. Хлеб поминовения

**Название предмета:** Хлеб поминовения
**ID:** `memorial_bread`
**Имя файла:** `memorial_bread.png`
**Путь размещения:** `UI/icons_loot/memorial_bread.png`
**Разрешение:** 1024×1024, PNG с прозрачностью
**Назначение:** иконка предмета — сумка, быстрый слот, лавка, плашка находки, значок эффекта в HUD
**Какие референсы приложить к GPT:**
1. `Shop/icons/icons_2/valkyrie's_song.png` (`icons/valkyries_song.png`)
2. `Shop/icons/icons_2/jar_honey.png` (в архиве — `icons/jar_honey.png`)
3. знак солнца Бальдра — `Cinematics/intro/frames/01_baldur_blessing.png` (`lore/baldur_sun.png`), смотреть на белые знамёна

**Описание художественной задумки:** Обрядовый хлеб редкого достоинства: круглый, светлее чёрного, со знаком солнца Бальдра, перевязан нитью, в бороздах пепел. Должен отличаться от Чёрного хлеба с первого взгляда — формой, цветом и знаком.

**PROMPT:**

```text
Create one game inventory icon. The first two attached images are icons that already exist in the same game: match their rendering technique, camera angle, light direction and level of detail. Do not copy their objects. The third attached image is story art: use it only to copy the sun sign, not its style of lighting or its scenery.

SUBJECT. A small perfectly round ritual bread, flat and domed, baked with care. The crust is a warm golden-brown, clearly lighter than ordinary rye bread. On the top, the sign of the sun of the god Baldur is carved deeply into the crust: one plain circle in the centre with alternating long and short straight pointed rays around it, exactly as on the white banners in the attached lore image. The carved grooves are filled with fine grey ash. Two turns of thin undyed linen thread cross over the bread and are tied in a small knot near the edge, without hiding the sun sign. The bread is tilted towards the viewer so that the sign is fully readable. Colours: golden brown, darker baked edges, cold ash grey, off-white thread.

ART STYLE. Dark Norse low-fantasy game item icon, painted realism: a finished digital painting with believable materials, crisp fine surface detail (fibres, scratches, pores, dents, dried residue) and controlled painterly brushwork. It must look like it belongs with the attached reference icons from the same game: same rendering technique, same level of detail, same camera, same light. Grounded, worn, medieval, sombre. This is a humble everyday object, so it is plainer than the ornate potions in the references: no glow, no magic, no luxury.

CAMERA. Single object floating on an empty transparent background, seen in three-quarter view from slightly above (about 20-25 degrees), long-lens perspective with almost no distortion.

LIGHTING. One warm key light from the upper left, a faint cool-brown rim light on the right edge, deep dark occlusion in the folds and on the lower right. High local contrast, so that the form reads against a near-black user interface. The lightest highlights are small. There is no cast shadow on the ground and no contact shadow, only shading on the object itself.

COLOUR. Muted natural palette: browns, bone, ochre, iron grey, dirty green. Medium to low saturation. The outer silhouette must stay a little lighter than pure black so that it does not disappear on a black interface.

COMPOSITION. The object is centred and fills about 88 percent of the canvas in its longer dimension, with at least 5 percent of empty transparent margin on every side. Nothing is cropped. Strong simple silhouette that is still recognisable when the icon is reduced to 40 by 40 pixels: big shapes first, tiny details second.

OUTPUT. PNG, 1024 x 1024 pixels, real alpha transparency (RGBA). The background is fully transparent, not white, not black, not a painted checkerboard. Clean antialiased edges without a light or dark halo.
```

**NEGATIVE REQUIREMENTS:**

```text
No text, letters, numbers, labels, watermark or signature. No frame, border, card, slot or user interface. No background, table, floor, cloth, landscape or props around the object. No cast shadow, no fog, no smoke, no sparks, no particles, no aura, no glow. No hands or people. No cropped edges. No cartoon or mobile-game look, no thick outline, no cel shading, no plastic or glossy 3D-render look, no pixel art, no oversaturated colours. No modern objects. Not several variants in one image: exactly one icon. No oblong loaf, no broken edge, no Christian cross, no swastika or other modern or political symbol, no smiling sun with a face, no gold metal, no candle, no glowing carving.
```

**Проверка результата:** размер 1024×1024, формат PNG с альфой (углы полностью прозрачны, нет нарисованной «шахматки»); ничего не обрезано, поле не меньше 5%; нет текста, рамки, тени на «полу» и свечения; нет светлой каймы на чёрном фоне; при уменьшении до 80 px (ячейка сумки) и 40 px (значок эффекта) предмет узнаётся; круглый и светлее black_bread; знак — круг с прямыми лучами, без лица и без посторонних символов.

---

## 10. Желчь медведя

**Название предмета:** Желчь медведя
**ID:** `bear_bile`
**Имя файла:** `bear_bile.png`
**Путь размещения:** `UI/icons_loot/bear_bile.png`
**Разрешение:** 1024×1024, PNG с прозрачностью
**Назначение:** иконка предмета — сумка, быстрый слот, лавка, плашка находки, значок эффекта в HUD
**Какие референсы приложить к GPT:**
1. `Shop/icons/icons_2/berserk.png` (`icons/berserk.png`)
2. `Shop/icons/icons_2/fenrir.png` (`icons/fenrir.png`)

**Описание художественной задумки:** Изогнутый рог — силуэт, которого больше нет ни у одного предмета в сумке. Грубое охотничье снадобье, не зелье.

**PROMPT:**

```text
Create one game inventory icon. The first two attached images are icons that already exist in the same game: match their rendering technique, camera angle, light direction and level of detail. Do not copy their objects.

SUBJECT. A small curved flask made from a single dark animal horn, wide at the top and tapering to a blunt point at the lower left. The wide end is closed by a rough wooden stopper. The horn is wrapped in the middle and near the neck with old brown leather strips, tied with a leather knot whose ends hang down. The surface is brown-black with paler streaks, worn and slightly polished by hands. A dark, almost black, greenish-brown liquid has leaked from under the stopper, run down the side and dried into a crust. Colours: black-brown horn, honey-brown streaks, dark leather, pale wood, dark olive-brown residue.

ART STYLE. Dark Norse low-fantasy game item icon, painted realism: a finished digital painting with believable materials, crisp fine surface detail (fibres, scratches, pores, dents, dried residue) and controlled painterly brushwork. It must look like it belongs with the attached reference icons from the same game: same rendering technique, same level of detail, same camera, same light. Grounded, worn, medieval, sombre. This is a humble everyday object, so it is plainer than the ornate potions in the references: no glow, no magic, no luxury.

CAMERA. Single object floating on an empty transparent background, seen in three-quarter view from slightly above (about 20-25 degrees), long-lens perspective with almost no distortion.

LIGHTING. One warm key light from the upper left, a faint cool-brown rim light on the right edge, deep dark occlusion in the folds and on the lower right. High local contrast, so that the form reads against a near-black user interface. The lightest highlights are small. There is no cast shadow on the ground and no contact shadow, only shading on the object itself.

COLOUR. Muted natural palette: browns, bone, ochre, iron grey, dirty green. Medium to low saturation. The outer silhouette must stay a little lighter than pure black so that it does not disappear on a black interface.

COMPOSITION. The object is centred and fills about 88 percent of the canvas in its longer dimension, with at least 5 percent of empty transparent margin on every side. Nothing is cropped. Strong simple silhouette that is still recognisable when the icon is reduced to 40 by 40 pixels: big shapes first, tiny details second.

OUTPUT. PNG, 1024 x 1024 pixels, real alpha transparency (RGBA). The background is fully transparent, not white, not black, not a painted checkerboard. Clean antialiased edges without a light or dark halo.
```

**NEGATIVE REQUIREMENTS:**

```text
No text, letters, numbers, labels, watermark or signature. No frame, border, card, slot or user interface. No background, table, floor, cloth, landscape or props around the object. No cast shadow, no fog, no smoke, no sparks, no particles, no aura, no glow. No hands or people. No cropped edges. No cartoon or mobile-game look, no thick outline, no cel shading, no plastic or glossy 3D-render look, no pixel art, no oversaturated colours. No modern objects. Not several variants in one image: exactly one icon. No drinking horn for feasts with metal rims, no silver fittings, no bear head, no claws, no runes, no bright green poison, no blood red.
```

**Проверка результата:** размер 1024×1024, формат PNG с альфой (углы полностью прозрачны, нет нарисованной «шахматки»); ничего не обрезано, поле не меньше 5%; нет текста, рамки, тени на «полу» и свечения; нет светлой каймы на чёрном фоне; при уменьшении до 80 px (ячейка сумки) и 40 px (значок эффекта) предмет узнаётся; изогнутый силуэт рога читается в 40 px; нет серебряных оковок.

---

## 11. Воск клятвы

**Название предмета:** Воск клятвы
**ID:** `oath_wax`
**Имя файла:** `oath_wax.png`
**Путь размещения:** `UI/icons_loot/oath_wax.png`
**Разрешение:** 1024×1024, PNG с прозрачностью
**Назначение:** иконка предмета — сумка, быстрый слот, лавка, плашка находки, значок эффекта в HUD
**Какие референсы приложить к GPT:**
1. `Shop/icons/icons_2/valkyrie's_song.png` (`icons/valkyries_song.png`)
2. `Shop/icons/icons_2/rune_of_sacrifice.png` (`icons/rune_of_sacrifice.png`)
3. знак солнца Бальдра — `Cinematics/intro/frames/01_baldur_blessing.png` (`lore/baldur_sun.png`), смотреть на белые знамёна

**Описание художественной задумки:** Редкая святыня, но без сияния: старый обломок воска с оттиском солнца. Золотисто-белый — самый светлый предмет набора.

**PROMPT:**

```text
Create one game inventory icon. The first two attached images are icons that already exist in the same game: match their rendering technique, camera angle, light direction and level of detail. Do not copy their objects. The third attached image is story art: use it only to copy the sun sign, not its style of lighting or its scenery.

SUBJECT. An uneven broken lump of old beeswax, about the size of a palm, golden-white and slightly translucent at its thin edges. In the middle of the front face there is a pressed seal, a round imprint with the sign of the sun of the god Baldur: one plain circle with alternating long and short straight pointed rays, exactly as on the white banners in the attached lore image. A thin crack runs through the imprint. Dark soot has settled along the upper edge and inside the relief. Next to the seal there is one clear human fingerprint pressed into the wax. The lower edge shows old hardened drips. Colours: pale gold, cream, warm ochre in the depth, grey-black soot.

ART STYLE. Dark Norse low-fantasy game item icon, painted realism: a finished digital painting with believable materials, crisp fine surface detail (fibres, scratches, pores, dents, dried residue) and controlled painterly brushwork. It must look like it belongs with the attached reference icons from the same game: same rendering technique, same level of detail, same camera, same light. Grounded, worn, medieval, sombre. This is a humble everyday object, so it is plainer than the ornate potions in the references: no glow, no magic, no luxury.

CAMERA. Single object floating on an empty transparent background, seen in three-quarter view from slightly above (about 20-25 degrees), long-lens perspective with almost no distortion.

LIGHTING. One warm key light from the upper left, a faint cool-brown rim light on the right edge, deep dark occlusion in the folds and on the lower right. High local contrast, so that the form reads against a near-black user interface. The lightest highlights are small. There is no cast shadow on the ground and no contact shadow, only shading on the object itself.

COLOUR. Muted natural palette: browns, bone, ochre, iron grey, dirty green. Medium to low saturation. The outer silhouette must stay a little lighter than pure black so that it does not disappear on a black interface.

COMPOSITION. The object is centred and fills about 88 percent of the canvas in its longer dimension, with at least 5 percent of empty transparent margin on every side. Nothing is cropped. Strong simple silhouette that is still recognisable when the icon is reduced to 40 by 40 pixels: big shapes first, tiny details second.

OUTPUT. PNG, 1024 x 1024 pixels, real alpha transparency (RGBA). The background is fully transparent, not white, not black, not a painted checkerboard. Clean antialiased edges without a light or dark halo.
```

**NEGATIVE REQUIREMENTS:**

```text
No text, letters, numbers, labels, watermark or signature. No frame, border, card, slot or user interface. No background, table, floor, cloth, landscape or props around the object. No cast shadow, no fog, no smoke, no sparks, no particles, no aura, no glow. No hands or people. No cropped edges. No cartoon or mobile-game look, no thick outline, no cel shading, no plastic or glossy 3D-render look, no pixel art, no oversaturated colours. No modern objects. Not several variants in one image: exactly one icon. No candle, no wick, no flame, no red sealing wax, no paper, no envelope, no coin or metal medallion, no Christian cross, no swastika, no sun with a face, no glow.
```

**Проверка результата:** размер 1024×1024, формат PNG с альфой (углы полностью прозрачны, нет нарисованной «шахматки»); ничего не обрезано, поле не меньше 5%; нет текста, рамки, тени на «полу» и свечения; нет светлой каймы на чёрном фоне; при уменьшении до 80 px (ячейка сумки) и 40 px (значок эффекта) предмет узнаётся; это кусок воска, а не свеча и не монета; оттиск — круг с прямыми лучами.

---

## 12. Чёрное причастие

**Название предмета:** Чёрное причастие
**ID:** `black_communion`
**Имя файла:** `black_communion.png`
**Путь размещения:** `UI/icons_loot/black_communion.png`
**Разрешение:** 1024×1024, PNG с прозрачностью
**Назначение:** иконка предмета — сумка, быстрый слот, лавка, плашка находки, значок эффекта в HUD
**Какие референсы приложить к GPT:**
1. `Shop/icons/icons_2/valhalla_elixir.png` (`icons/valhalla_elixir.png`)
2. `Shop/icons/icons_2/fenrir.png` (`icons/fenrir.png`)
3. знак Тёмного Солнца — `Cinematics/intro/frames/05_dark_sun_order.png` (`lore/dark_sun_order.png`), смотреть на щиты и знамёна

**Описание художественной задумки:** Самый опасный предмет набора. Почти чёрный металл, медь и одно тусклое красное кольцо. Красный — единственный холодный ужас на картинке, но он не светится.

**PROMPT:**

```text
Create one game inventory icon. The first two attached images are icons that already exist in the same game: match their rendering technique, camera angle, light direction and level of detail. Do not copy their objects. The third attached image is story art: use it only to copy the sign on the shields and banners, not its scenery.

SUBJECT. A small squat ritual vessel made of almost black forged metal with a narrow neck and a low domed copper lid, tarnished to brown with a little green patina. On the front of the body the sign of the Dark Sun is engraved: a solid black disc surrounded by a thin ragged crown of short flame-like points, inlaid with dull dried-blood-red enamel, similar to the sun emblem in the attached lore images. A thick dark liquid has run down from under the lid over the neck and dried there. The metal has scratches, as if someone had tried to scrape the sign off with a knife. A faint cold edge light separates the black body from a dark background. Colours: black iron, dark steel-grey highlights, tarnished copper, dull dark red.

ART STYLE. Dark Norse low-fantasy game item icon, painted realism: a finished digital painting with believable materials, crisp fine surface detail (fibres, scratches, pores, dents, dried residue) and controlled painterly brushwork. It must look like it belongs with the attached reference icons from the same game: same rendering technique, same level of detail, same camera, same light. Grounded, worn, medieval, sombre. This is a humble everyday object, so it is plainer than the ornate potions in the references: no glow, no magic, no luxury.

CAMERA. Single object floating on an empty transparent background, seen in three-quarter view from slightly above (about 20-25 degrees), long-lens perspective with almost no distortion.

LIGHTING. One warm key light from the upper left, a faint cool-brown rim light on the right edge, deep dark occlusion in the folds and on the lower right. High local contrast, so that the form reads against a near-black user interface. The lightest highlights are small. There is no cast shadow on the ground and no contact shadow, only shading on the object itself.

COLOUR. Muted natural palette: browns, bone, ochre, iron grey, dirty green. Medium to low saturation. The outer silhouette must stay a little lighter than pure black so that it does not disappear on a black interface.

COMPOSITION. The object is centred and fills about 88 percent of the canvas in its longer dimension, with at least 5 percent of empty transparent margin on every side. Nothing is cropped. Strong simple silhouette that is still recognisable when the icon is reduced to 40 by 40 pixels: big shapes first, tiny details second.

OUTPUT. PNG, 1024 x 1024 pixels, real alpha transparency (RGBA). The background is fully transparent, not white, not black, not a painted checkerboard. Clean antialiased edges without a light or dark halo.
```

**NEGATIVE REQUIREMENTS:**

```text
No text, letters, numbers, labels, watermark or signature. No frame, border, card, slot or user interface. No background, table, floor, cloth, landscape or props around the object. No cast shadow, no fog, no smoke, no sparks, no particles, no aura, no glow. No hands or people. No cropped edges. No cartoon or mobile-game look, no thick outline, no cel shading, no plastic or glossy 3D-render look, no pixel art, no oversaturated colours. No modern objects. Not several variants in one image: exactly one icon. No glowing red, no fire, no light inside the engraving, no skull, no horns, no chain, no Christian chalice or cross, no pentagram, no bright fresh blood, no glass, no visible liquid inside.
```

**Проверка результата:** размер 1024×1024, формат PNG с альфой (углы полностью прозрачны, нет нарисованной «шахматки»); ничего не обрезано, поле не меньше 5%; нет текста, рамки, тени на «полу» и свечения; нет светлой каймы на чёрном фоне; при уменьшении до 80 px (ячейка сумки) и 40 px (значок эффекта) предмет узнаётся; чёрный корпус не сливается с чёрным фоном интерфейса; красное кольцо тусклое, не светится.

---

## 13. Рыбацкое грузило в полёте (спрайт)

**Название предмета:** Рыбацкое грузило, летящий снаряд
**ID:** `fishing_sinker_fly`
**Имя файла:** `fishing_sinker_fly.png`
**Путь размещения:** `Levels/items/art/fishing_sinker_fly.png`
**Разрешение:** итог 64×64, PNG с прозрачностью. Генерировать в 1024×1024, затем уменьшить до 64×64 (Lanczos или бикубически)
**Назначение:** спрайт брошенного грузила в мире. Игра сама его вращает и показывает размером около 14 px
**Какие референсы приложить к GPT:**
1. `Player_scene/arrow.png` (в архиве — `projectile/arrow.png`) — нынешний снаряд, тоже 64×64: простая форма, светлое на тёмном
2. готовую иконку `UI/icons_loot/fishing_sinker.png`, если она уже сделана, — чтобы это был тот же предмет
3. `ui/world_view.png` — как выглядит мир, в котором снаряд летит

**Описание художественной задумки:** та же свинцовая капля, но упрощённая до знака: на экране она размером с монету и крутится. Важны только силуэт, светлый блик и короткий хвостик верёвки. Мелкие царапины пропадут.

**PROMPT:**

```text
Create one small game projectile sprite for a dark Norse top-down action game. The first attached image is an existing projectile sprite from the same game and shows how simple and readable such a sprite must be. If an icon of a fishing sinker is attached, draw the same object in a simplified form.

SUBJECT. One heavy teardrop-shaped lead fishing sinker seen straight from the side, narrow end up, round end down. A small round hole at the narrow end with a very short stub of rope through it, no longer than a fifth of the sinker.

STYLE. Simplified painted realism with large clear shapes: three or four tonal steps, one bright highlight on the upper left, one dark side on the lower right, a thin slightly darker edge. No fine texture, because the sprite is shown only about 14 pixels high in the game. Colours: medium blue-grey lead that is clearly lighter than dark ground, pale grey highlight, dirty beige rope.

COMPOSITION. The game rotates the sprite around the centre of the canvas, so the visual centre of mass of the object must be exactly in the centre of the canvas. The object is upright, not tilted, and fills about 75 percent of the canvas height, with equal empty margins at the top and bottom. Compact, almost symmetrical silhouette that reads well at any rotation angle.

OUTPUT. PNG, 1024 x 1024 pixels, real alpha transparency (RGBA), fully transparent background, clean edges without a halo. It will be downscaled to 64 x 64 pixels, so keep every shape big enough to survive that.
```

**NEGATIVE REQUIREMENTS:**

```text
No motion trail, no speed lines, no blur, no particles, no sparks, no glow, no shadow on the ground. No background, frame, text or watermark. No long rope, no hook, no fish, no hand. No perspective tilt, no several objects, no animation frames or sprite sheet. No thin details, no pixel art, no cartoon outline, no glossy chrome.
```

**Проверка результата:** после уменьшения до 64×64 капля видна на тёмном и на травяном фоне; предмет стоит ровно по центру (при повороте на 180° не «прыгает»); углы прозрачны; нет шлейфа и размытия; итоговый файл ровно 64×64.
