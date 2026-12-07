# HIBI Market — Faces

Every character has its **own painted face**, in one shared style, on the layered animated face system
(`asset-pipeline.md` 6.3). Style reference: **`assets/refs/characters_body_and_face.png`** (approved by the owner).

## 1. The face style (from the reference)
- **Eyes:** large, round, warm and friendly; dark brown iris (unless noted), a big soft white highlight at the
  top and a small one below; a dark warm-brown upper lash line, slightly thicker at the outer corner; a thin lower line
  only at the outer corner. Eyes sit a little below the middle of the head, spaced about one eye-width apart.
- **Eyebrows:** thin, soft, slightly arched, in the hair colour (darkened), set well above the eyes.
- **Nose:** very small and subtle: a soft shadow or a tiny line, never a sculpted shape.
- **Mouth:** small, gentle, a soft closed smile by default; slightly darker than the skin, a hint of colour.
- **Cheeks:** soft warm blush, very subtle by default (stronger in the "happy" expression).
- **Skin:** smooth, warm, slightly glossy-soft like a collectible figure; no realistic pores or lines except the
  elders' few soft wrinkle lines.
- **Lines:** warm dark brown, never pure black.
- Must stay readable and cute at game zoom; check at the closest and the default zoom.

## 2. What differs per character
Age (eye size, wrinkles), personality (eyebrow angle, resting mouth), eye colour, special marks (freckles, beard
shading, glasses), and the resting expression. Every face still uses the same expression set: neutral, blink,
happy, surprised, sleepy, worried, talk A/B (`asset-pipeline.md` 6.3).

## 3. The 24 day customers
| Id | Name | Eyes | Brows | Mouth (resting) | Special |
| --- | --- | --- | --- | --- | --- |
| c01_hana | Hana | big bright brown eyes, lively highlights | thin, arched, happy | open little smile | light freckles on the nose |
| c02_kenta | Kenta | round dark eyes, extra big highlights | short, thick, raised | wide grin, one tooth gap | a small plaster on the cheek |
| c03_mio | Mio | very big round dark eyes, slightly droopy (shy) | soft, low | tiny closed smile | rosy cheeks |
| c04_fumi | Grandma Fumi | smaller kind eyes, often half-smiling (curved) | thin grey, gently raised | warm soft smile | soft laugh lines at the eyes |
| c05_genzo | Grandpa Genzo | small sleepy kind eyes behind round glasses | bushy white | calm small smile under a white beard | wrinkle lines at the eyes; glasses are modelled or painted on the face plane |
| c06_yui | Yui | warm brown almond eyes | soft, relaxed | bright smile | a little tired shading under the eyes (subtle) |
| c07_sota | Sota | serious dark eyes, slightly narrowed | straight, slightly frowning | small straight mouth | — |
| c08_tetsu | Old Tetsu | narrow squinting eyes (sun-weathered) | sparse white, drooping | crooked half smile | deep smile wrinkles, tanned skin |
| c09_kaito | Kaito | clever bright eyes, slight smirk look | one slightly higher | confident smile | a faint stubble shading |
| c10_sakura | Sakura | dreamy hazel eyes, looking a little up | soft arches | gentle smile | a small paint smudge on the cheek |
| c11_ren | Ren | relaxed half-closed eyes | soft | easy smile | a beauty mark under one eye |
| c12_daichi | Daichi | big friendly eyes | thick, strong | big laugh | a small scar on the eyebrow |
| c13_akane | Akane | calm deep-brown eyes with long lashes | neat, thin | serene small smile | a tiny red dot of makeup at the outer eye corners |
| c14_shun | Shun | gentle downcast eyes | thin, peaceful | soft closed smile | — |
| c15_chiyo | Chiyo | elegant narrow eyes with long lashes | thin, high arches | refined closed smile | red lips (subtle) |
| c16_haru | Haru | kind tired eyes | soft, slightly worried | small hopeful smile | light dust/sun shading on the cheeks |
| c17_kotaro | Kotaro | small round happy eyes in a round face | thick, high | big cheerful smile | very round cheeks with strong blush |
| c18_nao | Nao | thoughtful grey-brown eyes, looking aside | thin, soft | faint smile | — |
| c19_midori | Midori-sensei | sharp but kind eyes behind round spectacles | thin, slightly raised (strict) | tidy small smile | soft wrinkles; spectacles |
| c20_riku | Riku | bright eager eyes | neat | friendly smile | — |
| c21_emi | Emi | sparkling big eyes, extra highlights | arched, happy | open smile | a little painted flower blush |
| c22_goro | Goro | small eyes under heavy brows (grumpy) | very bushy grey, frowning | grumpy flat mouth under a grey beard | weathered wrinkles; his "happy" expression is a surprising big smile |
| c23_asa | Little Asa | big determined dark eyes | small, slightly furrowed (serious little helper) | small brave smile | rosy cheeks |
| c24_yoshi | Yoshi | shy, refined dark eyes, looking down | thin, worried | small shy smile | very pale smooth skin |

## 4. How faces are made (Claude Code)
1. Remove or flatten any face Tripo generated (eyes, mouth or nose in the mesh or texture); keep a smooth face area.
2. Paint each character's face layers in the style of section 1 with the details in section 3:
   eye shape and highlights, pupils, brows, mouth shapes, blush, special marks.
3. Each face gets the full expression set and auto-blink; check that the face sits right on that head shape.
4. Save to `assets/models/characters/<id>/` as `face_<id>.png` (layers) and record it in the character data.
5. Review at default and closest zoom, by day and at night, side by side with the reference image.
