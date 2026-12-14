# Ассеты миниигры

Растровые ассеты созданы встроенным инструментом `image_gen` по локальным референсам пользователя; CLI/API-генерация не использовалась. Все потребляемые сценой файлы сохранены в этой папке. Исходные референсы: `template/TYAGA_Vape_Shop_UI_A.png` и `~/Pictures/tyaga-game/{ui1.png,yan.jpg,nokros.jpg,glack.jpg}`.

- `shop_interior.png` — рисованный магазин без людей и UI, 1536×1024.
- `yan.png`, `nokros.png`, `glak.png` — отдельные продавцы с прозрачностью.
- `customer.png` — отдельный покупатель с прозрачностью; лёгкое тонирование различает клиентов в прототипе.
- `icons/*.svg` — созданные для проекта редактируемые векторные иконки шести жидкостей, устройств, картриджа и клубники.
- `select.wav`, `success.wav`, `error.wav` — короткие синтезированные сигналы действий.
- `styles/*.tres` — редактируемые Godot-стили обратной связи.
- `fonts/NotoSans-{Regular,Bold}.ttf` — Noto Sans с кириллицей; лицензия SIL OFL в `fonts/OFL.txt`.

Передний план прилавка использует ту же текстуру магазина через редактируемый `Polygon2D` и UV-координаты. Дополнительного растра для него нет.

## Финальные промпты встроенного image_gen

### shop_interior.png

Reference: `template/TYAGA_Vape_Shop_UI_A.png`. Transparent background: false.

> Use case: illustration-story. Asset type: background plate for Godot 2D game. Input image is style and composition reference only. Generate a polished hand drawn Russian small vape shop interior in exactly this restrained blue gray, warm beige, fine dark ink cartoon style. NO PEOPLE, NO UI, no catalog, no speech bubbles. Landscape 3:2 composition of shop working area, glass windows on left showing Soviet apartment buildings and trees, wall product shelves behind the counter on right, thin icy blue shelf lights, hanging pothos plants, a restrained strawberry corporate mark, worn paper posters reading ТЯГА and КРЕПЧЕ ЧЕМ МОТИВАЦИЯ. Counter stretches across lower quarter with wood top, simple payment terminal on right, small display of colored POD devices. Center right behind counter must be clear space where a waist-up seller sprite will be placed. Left foreground clear for customer sprite. Fixed camera slightly angled. Beautiful detailed illustrated environment matching reference, subdued naturally lit overcast afternoon, no orange style, no photorealism. Asset extends to all edges.

### yan.png

Reference: `template/TYAGA_Vape_Shop_UI_A.png`. Transparent background: true.

> Use case: illustration-story. Asset type: single 2D game character sprite with real transparent background. Reference image gives drawing style and seller identity. Draw ONLY the seller Yan: very tall narrow slim man, elongated face, long loose brown hair to shoulders, full brown beard, tired half-lidded eyes and quiet amused look, cream beige hoodie. Three quarter front view facing left. Visible head, torso and arms through below waist, one hand resting on an imaginary counter, other holding a small e-liquid bottle. Full silhouette with margin, all of both elbows visible. Crisp fine dark hand ink outline, gentle shaded warm gray colors, polished cartoon illustration exactly like reference, no heavy outline. Neutral idle pose. No background, no counter, no floor, no UI, no lettering, no other characters. Real transparent background.

### customer.png

Reference: `template/TYAGA_Vape_Shop_UI_A.png`. Transparent background: true.

> Use case: illustration-story. Asset type: single 2D game customer sprite real transparent background. Reference image is style reference. Draw ONLY one young adult male customer in 3/4 side profile looking right, black knit beanie, brown hair emerging from beanie, slight stubble, expressive tired eyes, oversized charcoal gray hoodie, a muted black backpack with visible straps and pockets, gray olive cargo pants. Frame from beanie to mid-thigh, arms down and one hand in pocket. Human natural character not a caricature. Crisp fine dark ink contour, delicate muted shaded colors matching supplied hand drawn shop reference. Silhouette fills portrait image with small padding, no clipped head or arms. No counter, no environment, no ground, no interface, no text, no other characters. Transparent background.

### nokros.png

References: `~/Pictures/tyaga-game/nokros.jpg`, `template/TYAGA_Vape_Shop_UI_A.png`. Transparent background: true.

> Use case: identity-preserve. Asset type: single transparent waist-up 2D game shopkeeper sprite. Image 1 is exact Nokros character identity; image 2 is shop ink drawing style. Draw Nokros from head to hips, both elbows entirely visible, triangle shaped broad shoulders tapering narrow waist, angular diamond face, messy shoulder length brown hair, thin rectangular glasses, narrow mustache and small goatee. Black hoodie with tiny outlined crown. One forearm resting at waist level on invisible counter, other hand holding a WHITE computer keycap antistress keychain. Three quarter front facing left, relaxed tired half-lidded expression. Preserve recognizable proportions and facial identity of reference 1. Restrained gray blue beige hand drawn palette, fine expressive ink outlines and soft shading matching reference 2. Real transparent background with small margin around silhouette. ONLY character, no counter, no text, no environment, no character sheet, no UI.

### glak.png

References: `~/Pictures/tyaga-game/glack.jpg`, `template/TYAGA_Vape_Shop_UI_A.png`. Transparent background: true.

> Use case: identity-preserve. Asset type: single transparent waist-up 2D game shopkeeper sprite. Image 1 is exact Glak character identity; image 2 is shop ink drawing style. Draw Glak head to hips, both elbows entirely visible, very broad SQUARE massive silhouette, short neck, round oval clean shaven face, NO beard, NO glasses, voluminous short dark messy hair with fringe over forehead and tired half-lidded eyes. Black oversized loose hoodie with tiny neutral circle mark. One forearm resting at waist level on invisible counter, other hand holding a dark smartphone ready for a photo. Three quarter front facing left, calm neutral expression. Preserve recognizable proportions and face from reference 1, do not make him a skinny beard man. Fine expressive dark ink outlines, subdued gray blue beige palette and soft cartoon shading matching reference 2. Real transparent background, small margin around whole silhouette. ONLY character, no counter, no text, no environment, no character sheet, no UI.
