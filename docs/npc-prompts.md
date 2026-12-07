# HIBI Market — NPC Prompt Guide (Tripo and other image/text-to-3D tools)

How to generate many NPCs that all look like they belong to HIBI Market, and how they become game-ready.
Follow `art-bible.md` (Characters and spirits) and `asset-pipeline.md` (Part A). Never use Oboro no Ichi images or
names in prompts (`inspiration-oboro.md`).

## 0. Start here: the first test (two characters)
Before producing many parts, generate **two test characters** to approve the style and test the cleanup:
one human (**Ume, the rice farmer**) and one spirit (**Lady Byakko, the fox spirit**). Only after they look right in the look-dev scene,
move on to base bodies and outfits (section 1).

### 0.1 Prompts
Use the prompts from `cast.md`: **`f02_ume`** (rice farmer) and **`y01_kitsune_lady`** (fox spirit). They follow the
template with the full style block and an "Avoid:" sentence; use the negative prompt from `cast.md` if the field exists.

### 0.2 Settings (names vary by plan; pick the closest)
- **Low-poly / smart mesh** with a face limit around **10,000–20,000**; never the ultra-detail mode (the first test
  came out at 1.92M triangles).
- Texture on; PBR off if there is a choice.
- Auto-rig off, or preview only (the final rig is our shared skeleton).
- Generate **3–4 versions** of each.

### 0.3 Picking the best version
- [ ] Head size matches the character's proportion class in `cast.md` (e.g. child about 3.8 heads, adult about 4.25), like the approved model `art_source/characters/_reference/approved_proportions_child.png`: round head, big but not huge, visible neck, natural small body. Not a square or box head.
- [ ] T-pose (or A-pose), empty hands, no base or ground under the feet.
- [ ] Japanese clothes, clean simple silhouette, no modern items.
- [ ] Generated face details are acceptable (they get flattened), but blank is better.
- Too tall or realistic? Put "large round head, about 3.5 heads tall, anime chibi" at the very start. Head too square? Add "round head, soft rounded cheeks, no square head" and put "square head, box head, blocky" in the negative prompt.

### 0.4 Export and hand over
- Export **GLB** and save as:
  - `art_source/characters/f02_ume/raw/f02_ume_raw.glb`
  - `art_source/characters/y01_kitsune_lady/raw/y01_kitsune_lady_raw.glb`
- Then ask Claude Code:
```
Read docs/npc-prompts.md section 8 and docs/asset-pipeline.md Part A.
Process the two raw Tripo models in art_source/characters/ (f02_ume, y01_kitsune_lady):
scale, clean, flatten the face, reduce to budget, repaint in the palette, add the layered
animated face (6.3), rig on the shared skeleton with idle and walk, import them into the
look-dev scene, record them in LICENSES.md, and show me screenshots side by side with
Hibi Town. Report triangle counts before and after.
```
- Approved? Continue with the rest of the cast in `cast.md`. Not right? Adjust the style block from the
  screenshots before generating more.

### 0.5 About faces (why "blank")
Every character **has animated eyes, eyebrows and a mouth** in the game. The prompt asks for a blank face only
because generated eyes and mouths are baked into the texture or mesh and can't move. Claude Code adds the layered,
painted, animated face afterwards (asset-pipeline 6.3): blinking, looking around, eyebrows, mouth shapes, a talk
loop, blush. Bodies are rigged on the shared skeleton for walking, browsing, buying, waving, sitting and eating.

## 1. The strategy: a fixed cast
HIBI Market has a **fixed cast of 86 unique characters** (`cast.md`): 24 day customers (6 of them regulars),
12 stall sellers, 6 farm workers, 6 special characters, 24 spirit night customers, 8 tsukumogami helpers and
6 animals. **Each character has one body and one outfit that never change**: no mix-and-match variants, no
customization. Players get to know every face.

Each character is generated once from its own prompt, cleaned, given its painted animated face, and rigged on the
shared skeleton for its body type so animations are reused.

## 2. Best input: concept image → image-to-3D
Text-to-3D alone drifts in style from one NPC to the next. For consistency:
1. Make a **concept image** for each body/outfit/regular/spirit (the owner's drawing, Hibi Town's art redrawn, or an
   image tool using the style block below). Front view, A-pose, plain background, flat colours, blank face.
2. If the tool supports it, give **front + side + back** views (multiview) for the cleanest mesh.
3. Generate 3–4 versions; keep the cleanest **silhouette**, not the most detail.
Text prompts (sections 3–6) work for quick tests and for making the concept images.

## 3. The style block (put at the start of every prompt)
Matches the reference model the owner chose (`anime_boy_3d_model.glb`): **stylized anime chibi, about 3.5 heads
tall, a large round head with soft cheeks and full soft hair**, slim short limbs. Faces stay blank for generation.
```
Stylized anime chibi 3D game character, about 3.5 heads tall, large round head with soft rounded cheeks and a smooth
blank face (no eyes, no nose, no mouth), full soft hair volume, small body, slim short limbs, simple hands, clear
readable silhouette, soft flat hand-painted colours, warm earthy palette. A-pose, empty hands, full body, front view,
plain background, no base.
```
Children: "a child about 3 heads tall ... soft chubby cheeks". Spirits: add "a gentle friendly Japanese yokai spirit,
cute not scary, slightly mysterious" and "full soft hair or fur volume". Object and nature spirits use a creature
block (section 6).
(Blank face for generation only; the animated painted face is added later, see 0.5.)

## 4. The negative block (if the tool has a negative prompt field)
```
realistic, photorealistic, PBR, glossy, plastic, shiny skin, sculpted face, detailed eyes, anime eyes, eyelashes, square head, box head, blocky,
nose, mouth, teeth, modern clothes, hoodie, jacket with zipper, jeans, sneakers, t-shirt, logos, text, letters,
weapons, armour, sci-fi, multiple characters, base, pedestal, ground plane, dynamic pose, running, sitting,
holding large objects, thin hair strands, hair cards, high-frequency wrinkles, baked shadows, dark lighting,
realistic proportions, tall adult proportions
```
If there is no negative field, end the prompt with: "Not realistic, no modern clothes, no facial features, no
props in hands."

## 5. Prompt template
```
[STYLE BLOCK] Character: {who}, {age and build}. Outfit: {clothes, colours, pattern}. Hair/headwear: {hair}.
Small details: {1–2 details only}. Mood: {gentle/cheerful/sleepy}.
```
Rules: one character per prompt; **at most two small details**; colours from the palette; hands empty (props are
separate meshes); headwear simple and chunky.

## 6. The prompts
All character prompts are in **`cast.md`**, one per character, following the template in section 5 with the full
style block.

## 7. Tool settings (Tripo or similar)
- Mode: **image-to-3D** (multiview if possible) from the concept image; text-to-3D only for tests.
- Prefer **low-poly / smart low-poly / quad** output if offered, with a face limit around **10–20k** (we reduce to
  3–6k afterwards). Avoid ultra-detail modes: the current test model came out at **1.92 million triangles**.
- Texture: standard (not PBR). We repaint anyway, so texture detail matters less than clean shapes.
- Rigging: use the tool's auto-rig only for quick previews. Final rigs go on **our shared skeleton**
  (asset-pipeline 6.4) so all animations are shared.
- Export **GLB**. Name it with the id from this doc (e.g. `char_farmer_woman_raw.glb`) and put it in
  `art_source/characters/<id>/raw/`.
- Record the tool, date and generation id in `LICENSES.md` (Steam AI disclosure; check the plan's commercial terms).

## 8. After generation (Claude Code)
1. Check: one character, A-pose, chibi proportions, clean silhouette, no modern clothes; reject otherwise.
2. Scale to height (asset-pipeline section 2), feet at origin, facing −Y.
3. Clean: remove floaters, merge, fix normals; **flatten the face area**; delete generated eyes/mouth.
4. **Reduce to budget** (3–6k humans, 3–8k spirits, 1.5–4k helpers) with decimate/remesh; keep loops at joints.
5. Keep body, outfit and hair as one character (fixed cast); separate only parts that need their own animation (tails, ears, sleeves, hair clumps, held props); clean UVs.
6. **Repaint** textures: palette fills + painted strokes; no baked light.
7. Add the **layered animated face** (asset-pipeline 6.3: eyes, pupils, brows, mouth, blush); rig on the shared skeleton; weight-check in test poses.
8. Export to `assets/models/characters/<id>/`, import with the character import script, run the review checklist
   (asset-pipeline section 9).

## 9. Notes on the first Tripo test (`anime_boy_3d_model.glb`, 6 Dec)
- 1.92M triangles, a single mesh, no rig, one 2048² JPEG texture with fragmented UVs and **baked shading**.
- Modern dark clothes and generated anime eyes on the texture; proportions taller than our chibi target.
- Useful to test the cleanup script (reduce, scale, face flattening), not as a game character.
