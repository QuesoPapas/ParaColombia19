# Retratos del celular

Archivo: phone_cast.png. Generado con la herramienta integrada imagegen el 25 de noviembre de 2026. Atlas de cuatro cuadrantes: cameo de Abelardo, tigre original, reportera Lupa y asesor Profe Café. Los diálogos se escriben aparte en data/phone.json; no son declaraciones reales. No se han sustituido los personajes ficticios de los eventos delictivos.

Prompt usado:
Create one square 2x2 sprite portrait atlas for a Colombian political satire videogame. Exactly four equally sized square cells, no gutters, no text, no lettering. Strict retro handheld console pixel art, visible large square pixels, limited 20 color palette navy teal ochre cream, hard pixel edges no antialias no gradients. Each bust centered and fully contained in its quadrant against flat dark teal background. Top left: caricature of Colombian public figure Abelardo de la Espriella, slick dark hair and neatly trimmed dark beard, dark suit white shirt gold tie, raised eyebrow confident comic expression. Top right: original friendly orange tiger mascot with black stripes wearing tiny navy tie, humorous raised paw. Bottom left: original young female meme reporter wearing chunky headphones and purple jacket, mischievous smile. Bottom right: original tired presidential aide with glasses, rolled sleeves holding a coffee mug. All four same coherent 1990s RPG character portrait style, readable when rendered 64x64 each. These are clearly satirical fictional illustrations, no campaign logos.

La UI selecciona cada cuadrante mediante AtlasTexture, lo muestra a 64×64 con filtro nearest y conserva el archivo original. El atlas es una ilustración generada de estética pixel art; no se afirma que sus colores o rejilla estén cuantizados exactamente según el prompt.

## Stickers del tigre

Archivo: tiger_stickers.png. Herramienta integrada imagegen, usando phone_cast.png como referencia visual. Tres celdas iguales recortadas mediante AtlasTexture, sin modificar el archivo original; filtro nearest en el juego. Prompt:

Using ONLY the tiger in the top right quadrant of this reference as character reference, make a NEW horizontal sticker sprite sheet: three equal square cells in ONE ROW, transparent background, no lettering. Same orange friendly tiger, cream muzzle, dark navy tie and black stripes. Cell 1 joyful waving tiger with tiny pixel heart. Cell 2 confident roaring tiger, arms up. Cell 3 stressed comic tiger holding coffee, single sweat drop. Chest-up stickers with entire paws fully within each cell, generous transparent margin around each, same scale aligned centers, no overlap across cells. Chunky authentic 1990s console pixel art, deliberately low detail readable at 64 pixels, hard grid-aligned edges and flat limited palette, thin cream sticker outlines. Exclude the humans and backgrounds from the reference. Output aspect 3:1.


## NODO 404

Archivo: anonymous.png. Generado con la herramienta integrada imagegen como retrato original de un personaje ficticio. No es un retrato de Jhonathan. Prompt utilizado:

One square portrait sprite for an original fictional hacker videogame character, chest up, black hood, stylized ivory Guy Fawkes Anonymous mask, thin dark mustache and pointed goatee on the mask, emerald pixel reflections, mysterious calm pose. Authentic chunky 1990s 16-bit pixel art with limited black navy green ivory palette, hard staircase edges, no photographic detail, no lettering. Dark green terminal background with a few abstract pixel code marks. Centered readable silhouette at 48x48 pixels. No weapons, no real person's face. Single portrait, no collage.


## Relieve de campaña

El recurso `art/relieve.png` se generó con la herramienta integrada ImageGen. Se proporcionaron el atlas registrado del proyecto y la primera referencia visual. La interfaz, el sombreado de bloqueo y los marcadores se dibujan por separado en Godot.

> Make a final game texture. Image 1 is exact registration template for terrain locations, framing and Colombia silhouette. Preserve full 430:290 landscape aspect ratio, exact scale and positions of coastline, Colombia and neighbors. Render ONLY a full bleed top-down unlabeled map in the sophisticated densely hand-pixelled shaded relief style of the left panel of reference 2. Deep navy teal ocean with subtle square navigation grid and small ornamental compass rose at left. Desaturated slate-teal neighboring relief. Colombia highlighted olive/yellow green with dark ink borders, fine winding rivers, textured cordilleras and subtle valleys. Geographic south Amazon, northern Guajira tip. No icons, text, markers, buildings, animals, phone, frames, or UI. Do not zoom compared to template 1. Pixel art like vintage political strategy cartridge. Delicate engraving, not flat vector.
