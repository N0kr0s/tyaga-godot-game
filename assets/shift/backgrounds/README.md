# Боковые продолжения сцен

Магазин теперь использует цельный авторский фон `shop_revised.png` (1884×835),
скопированный из `/home/nokros/Downloads/tyaga_shop_revised.png`.
Прежний `shop_sides_v1.png` больше не подключён к сцене.
Background и Background2 используют новый рисунок; Polygon2D переднего
плана перекрывает продавца прилавком. Контур доступен для правки в Godot.
ArtworkLayout сохраняет пропорции и синхронно размещает оба слоя:
на 16:9 обрезаются боковые края, на широких экранах видно больше рисунка;
при ширине более 1884:835 включается небольшое увеличение с обрезкой по вертикали.
Позиции персонажей и HUD не меняются. Фон проверки паспорта пока прежний.

`shop_sides_v1.png` и `desk_sides_v1.png`: 640×720, два участка по 320×720. Левая половина — продолжение слева, правая — справа. В сценах это обычные TextureRect с AtlasTexture, редактируемые в Godot. Исходные фоны и передние планы в `assets/shift/characters` не изменены.

Центральная композиция остаётся 1280×720. Боковые узлы занимают x=-320..0 и x=1280..1600: получается поддержка до 24:9. Они не растягивают персонажей или документы. Отдельных копий сцен под телефоны нет.

Изображения созданы встроенным инструментом imagegen из существующих фонов, затем уменьшены до 1920×720 и механически вырезаны только боковые участки. Нейросеточный центр не используется в игре. Полные исходные результаты сохранены:

- `/home/nokros/.codex/generated_images/01a240ef-d1b5-7090-83c6-36c34a078993/exec-24317833-45f8-4994-ad27-0fc2c6131480.png`
- `/home/nokros/.codex/generated_images/01a240ef-d1b5-7090-83c6-36c34a078993/exec-79fc05f8-0ab7-4018-8f26-992297d3c669.png`

Промпт магазина: "Use case: precise-object-edit. Edit target is attached TYAGA game shop background. OUTPAINT horizontally to 8:3 aspect ratio (1920x720 composition). Existing 16:9 image must occupy EXACT center TWO THIRDS of resulting width at full original relative height, unaltered in position, color, perspective, scale and content. Extend room ONLY into new left sixth and right sixth, seamlessly continuing window/wall/floor to left and shelving/fridge/wall to right. Preserve entire original central artwork and all Russian sign text. No characters, no UI, no added text. Same hand drawn angular dark outlines muted grey purple cartoon palette. Do not zoom out or change original perspective. Continue flooring and counter where naturally needed at sides, no mirrored copies or repeated whole refrigerators. We will overlay original central image unchanged in engine; side extension must join its exact edges. Output one ultrawide background."

Промпт стола: "Use case: precise-object-edit. Asset type: ultrawide TYAGA 2D game desk inspection background. OUTPAINT attached original image horizontally to 8:3 aspect ratio, e.g. 2048x768. The WHOLE original 16:9 image must occupy EXACT center TWO THIRDS of output width at full relative height, not resized or recropped within that central region. Extend ONLY left outer sixth and right outer sixth with seamless new continuation. On left continue purple window room gray wall floor and counter naturally; on right continue empty wood desktop grain from exact right edge. Keep diagonal divider, coffee, ashtray, sticky notes, lighting fixture, counter and all original center objects EXACTLY positioned and unchanged. No new objects or characters, no text, no UI. Same muted warm brown and gray purple cartoon ink drawing. Output one ultrawide background. Center is going to be overlaid with original image unchanged, so extensions must match original edges exactly."
