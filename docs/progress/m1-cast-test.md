# M1 — Cast test: the 24 Tripo day customers (round 2, 7 Dec)

Branch `feature/m1-look-dev`. Round 1 (6 Dec) tested the first six (c01–c06 v1, shots in
`docs/screenshots/cast_test/round1_v1/`). Round 2 runs all 24 day customers (c01–c06 regenerated) through the
pipeline: import report, cleanup, class height, own face, shared rig and animations, character data, line-up, face
sheet, fps. Decisions D46–D50.

## How to run
- Import report only: `blender -b --factory-startup --python tools/blender/cast_character.py -- --report c01_hana ...`
  (writes `docs/screenshots/cast_test/data/import/<id>.json`); sheet: `blender ... tools/blender/raw_sheet.py -- DIR ids`
  then `python3 tools/paint/raw_report_sheet.py DIR docs/screenshots/cast_test/import_sheet.jpg`.
- Build: `blender -b --factory-startup --python tools/blender/cast_character.py -- [ids]` (all 24 in about 10 min):
  exports `assets/models/characters/<id>/char_customer_<id>.glb`, writes `data/characters/<id>.tres` and
  `docs/screenshots/cast_test/data/<id>.json`.
- Faces: `python3 tools/paint/paint_cards.py face_layers_cast` (24 atlases next to the models); preview
  `python3 tools/paint/preview_cast_faces.py`.
- Godot: press Play (main scene is the cast test for now). Free camera: wheel/pinch zoom, right-drag or Option+drag
  turn and tilt, WASD / Shift+drag pan, Home reset; 1/2/3 hour; T stress test.
- Shots: `tools/capture_cast_test.sh` (`CAST_CAPTURE_ARGS=--faces-only` for the face sheet only).
- Report table: `python3 tools/paint/cast_report.py`.

## 1. Import report (what Tripo made)
- All 24: one mesh, one island, about 9,400–9,900 triangles, 0.98 m tall, T-pose (arm span 0.69–0.97 of the
  height), 4096² colour + roughness-metal + normal maps (PBR on despite the prompt), no base.
- **Facing:** 23 face +X and one (Chiyo) faces −X; the first batch faced −Y. The pipeline now turns them (D50).
- **Faces:** blank except Tetsu and Goro (painted closed eyes, beards) and Genzo (glasses, moustache). Tripo paints
  soft blush on several.
- **Heads are too big.** Measured chin to crown (hats left out) the same way as the approved reference
  (`approved_proportions_child.png` measures 3.77, the doc says about 3.8): Tripo gives 2.4–4.0 heads where the
  classes ask 3.5–4.25. Only Mio (3.48 vs 3.5) and Shun (4.0 vs 4.25) are close. Sheet: `import_sheet.jpg`
  (red: measured chin, green: the class's chin).

## 2. What the pipeline does now
- Turns the model to face −Y (feet, then a skin check), welds seams, keeps the colour map at 1024 px.
- **Repaint (test stand-in, D48):** 20 flat colours (k-means) nudged into the art bible's rules, 30% of the
  original detail kept. Hair keeps its colour (checked raw vs final: `heads_raw_vs_final.jpg`).
- **No face flattening** by default (it had painted the fringe skin-coloured, the owner's note 7 Dec); Tetsu and Goro
  only lose the dark painted eye lines.
- Reduce to 5,000 triangles (children 4,500). Shared KayKit skeleton fitted to measured joints; bone-heat weights;
  everything above the chin follows the head and neck only (Kaito's hat brim folded with his arms).
- Animations: idle, procedural walk (knees, elbows, heel–toe), look at stall, buy (happy face), wave, sit; narrower
  stance for the women and girls.
- **Chin:** the step where the face surface meets the neck (the skin narrows a little above the real chin); manual
  for the three beards. **Head:** the head bone scaled toward the class, limited to ±15% (D47).
- **Face card:** sized from the head's widest part, eyes 0.27 head heights above the chin (the owner, 7 Dec: "lower,
  anime look"); behind a fringe only a fringe's depth; on Genzo's glasses.
- **Height:** the class height (D46). Character data: `data/characters/<id>.tres` (D49).

## 3. Faces
Each character's own face from docs/faces.md in the reference style (`assets/models/characters/<id>/face_<id>.png`):
eyes, iris colour, lashes, lid, brows (per side), mouth (closed, grin with teeth, Kenta's tooth gap), blush, and
marks (freckles, plaster, tired shading, wrinkles, stubble, paint smudge, beauty mark, brow scar, red dots, dust,
flower blush, sparkle, spectacles). Full expression set (neutral, blink, happy, surprised, sleepy, worried, talk A/B),
auto-blink, pupils look at the stall. Sheets: `faces_painted.png` (atlas preview), `faces_sheet.jpg` (in game:
morning and night, neutral and happy).

## 4. Results per character
Proportions: pass within 5% of the class's heads tall after the head bone, needs fix within 12%, regenerate beyond.
Rig: edge stretch p99 under 1.8 and no unweighted vertices. Animation: feet within 1.5 cm of the ground walking, a
sane seat, nothing tearing. Notes from the sheets are in `tools/paint/cast_report.py` (NOTES).

| Id | Proportions | Silhouette | Rig | Animation | Face | Scale | Performance | Verdict |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| c01_hana | fix | pass | pass | fix | pass | pass | pass | **needs fix** |
| c02_kenta | regen | pass | pass | pass | pass | pass | pass | **regenerate** |
| c03_mio | pass | pass | fix | pass | pass | pass | pass | **needs fix** |
| c04_fumi | regen | pass | pass | fix | pass | pass | pass | **regenerate** |
| c05_genzo | regen | pass | pass | pass | fix | pass | pass | **regenerate** |
| c06_yui | regen | pass | pass | pass | pass | pass | pass | **regenerate** |
| c07_sota | regen | pass | pass | fix | pass | pass | pass | **regenerate** |
| c08_tetsu | regen | pass | pass | pass | pass | pass | pass | **regenerate** |
| c09_kaito | regen | pass | pass | pass | pass | pass | pass | **regenerate** |
| c10_sakura | regen | pass | pass | pass | pass | pass | pass | **regenerate** |
| c11_ren | fix | pass | pass | pass | pass | pass | pass | **needs fix** |
| c12_daichi | regen | pass | fix | fix | pass | pass | pass | **regenerate** |
| c13_akane | regen | pass | fix | fix | pass | pass | pass | **regenerate** |
| c14_shun | pass | pass | pass | fix | pass | pass | pass | **needs fix** |
| c15_chiyo | fix | pass | pass | fix | pass | pass | pass | **needs fix** |
| c16_haru | regen | pass | pass | fix | pass | pass | pass | **regenerate** |
| c17_kotaro | fix | pass | pass | pass | pass | pass | pass | **needs fix** |
| c18_nao | fix | pass | pass | pass | pass | pass | pass | **needs fix** |
| c19_midori | fix | pass | pass | pass | pass | pass | pass | **needs fix** |
| c20_riku | pass | pass | pass | pass | pass | pass | pass | **pass** |
| c21_emi | regen | pass | pass | pass | pass | pass | pass | **regenerate** |
| c22_goro | regen | pass | pass | pass | fix | pass | pass | **regenerate** |
| c23_asa | fix | pass | pass | fix | pass | pass | pass | **needs fix** |
| c24_yoshi | regen | pass | pass | pass | pass | pass | pass | **regenerate** |

- **c01_hana** (teen, needs fix): proportions: 3.68 heads after the head bone x0.85 (class 4.0, Tripo 3.28); animation: long skirt tears when sitting.
- **c02_kenta** (child, regenerate): proportions: 2.6 heads after the head bone x0.85 (class 3.8, Tripo 2.36).
- **c03_mio** (small_child, needs fix): rig: edge stretch p99 3.515, 0 unweighted.
- **c04_fumi** (elder, regenerate): proportions: 3.4 heads after the head bone x0.85 (class 4.0, Tripo 3.04); animation: long skirt tears when sitting.
- **c05_genzo** (elder, regenerate): proportions: 3.0 heads after the head bone x0.85 (class 4.0, Tripo 2.7); face: eyes small behind his modelled glasses.
- **c06_yui** (adult, regenerate): proportions: 3.39 heads after the head bone x0.85 (class 4.25, Tripo 3.03).
- **c07_sota** (teen, regenerate): proportions: 3.42 heads after the head bone x0.85 (class 4.0, Tripo 3.06); animation: feet dip 0.4 cm at most while walking; seat -0.0 m (seat measure looks wrong).
- **c08_tetsu** (elder, regenerate): proportions: 2.92 heads after the head bone x0.85 (class 4.0, Tripo 2.63).
- **c09_kaito** (adult, regenerate): proportions: 2.71 heads after the head bone x0.85 (class 4.25, Tripo 2.45).
- **c10_sakura** (adult, regenerate): proportions: 3.7 heads after the head bone x0.85 (class 4.25, Tripo 3.29).
- **c11_ren** (adult, needs fix): proportions: 3.95 heads after the head bone x0.85 (class 4.25, Tripo 3.51).
- **c12_daichi** (big_adult, regenerate): proportions: 3.28 heads after the head bone x0.85 (class 4.25, Tripo 2.94); rig: one edge near the belt stretches 28x when sitting; animation: feet dip 2.3 cm at most while walking; seat 0.234 m.
- **c13_akane** (adult, regenerate): proportions: 3.13 heads after the head bone x0.85 (class 4.25, Tripo 2.81); rig: edge stretch p99 1.987, 0 unweighted; animation: long hakama tears when sitting.
- **c14_shun** (adult, needs fix): animation: feet dip 2.2 cm at most while walking; seat 0.228 m.
- **c15_chiyo** (adult, needs fix): proportions: 3.8 heads after the head bone x0.85 (class 4.25, Tripo 3.38); animation: long kimono tears when sitting; umbrella hangs from the hand.
- **c16_haru** (adult, regenerate): proportions: 3.25 heads after the head bone x0.85 (class 4.25, Tripo 2.91); animation: feet dip 2.1 cm at most while walking; seat 0.054 m.
- **c17_kotaro** (big_adult, needs fix): proportions: 3.77 heads after the head bone x0.85 (class 4.25, Tripo 3.35).
- **c18_nao** (adult, needs fix): proportions: 3.94 heads after the head bone x0.85 (class 4.25, Tripo 3.5).
- **c19_midori** (tall_elder, needs fix): proportions: 3.78 heads after the head bone x0.85 (class 4.25, Tripo 3.37).
- **c20_riku** (adult, pass): all pass.
- **c21_emi** (adult, regenerate): proportions: 2.88 heads after the head bone x0.85 (class 4.25, Tripo 2.6).
- **c22_goro** (elder, regenerate): proportions: 2.92 heads after the head bone x0.85 (class 4.0, Tripo 2.63); face: Tripo's painted closed eyes show around the card under the heavy brows.
- **c23_asa** (small_child, needs fix): proportions: 3.29 heads after the head bone x0.85 (class 3.5, Tripo 2.95); animation: feet dip 1.1 cm at most while walking; seat 0.0 m (seat measure looks wrong).
- **c24_yoshi** (teen, regenerate): proportions: 3.41 heads after the head bone x0.85 (class 4.0, Tripo 3.05).

## 5. Performance
Apple M4, Godot editor open, 960×540 window, vsync off: 30 characters (24 in the line-up, 6 walking) 44.9 fps
average (p99 26.9 ms); 54 (24 more walking) 42.4 fps (p99 27.8 ms). Adding 24 walkers costs about 1.3 ms. Round 1
measured 153 fps with 12, so this round's lower number is mostly the scene (two height charts, the line-up close to
the camera) or the Mac being busy; not yet profiled. `stress.json`, `stress_24.jpg`. Round 3 (after the owner's
fixes, same scene): 102.6 fps with 30, 75.0 with 54 (p99 30.9 ms) — the Mac was less busy, so the two runs do not
compare; the fixes add no geometry.

## 6. Problems found
1. **Heads 10–40% too big** on most models: Tripo ignores the heads-tall numbers. 16 of 24 still miss their class
   after the ±15% head bone.
2. **Long skirts and hakama tear when sitting** (Hana, Fumi, Akane, Chiyo): the legs pull the skirt; needs skirt
   bones or a sit pose with closed knees.
3. **Seat height measures 0** for Sota and Asa (the measure picks the feet); Haru 0.05 m. They sit wrongly on the bench.
4. Daichi: one edge near the belt stretches 28× sitting. Mio and Kotaro: stretch p99 over 3 in one pose (head bone
   scale on the hair).
5. Feet dip about 2 cm at one moment of the walk for Daichi, Shun, Haru (and 1 cm Asa).
6. Faces: Kaito's eyes sink into his round face under the hat; Genzo's eyes barely show behind his modelled glasses;
   Goro's painted eyes mix with the card.
7. Tripo still exports PBR maps and faces +X.

## 7. What to change before generating more
- **Proportions:** put the heads-tall number first and as a picture: generate from a front concept image drawn at
  the class proportion (image-to-3D) instead of text; or add "small head, head is one quarter of the height" and
  "oversized head" to the negative prompt. Reject in Tripo's preview anything over the class by more than 15%.
- **Faces:** keep "blank face, no eyes, no brows, no mouth"; ask for "no glasses, no beard covering the chin" (glasses
  and beards can be face-card marks); keep fringes above the eyebrows ("short fringe above the brows").
- **Hats:** wide hats (Kaito, Haru) as separate props, or "small hat sitting high on the head".
- **Skirts:** "kimono ending above the ankles, legs visible" or plan skirt bones for long robes.
- **Settings:** texture "standard / no PBR"; face count 10k is fine; T-pose is fine (all came T-posed).

## 8. The owner's fixes, 7 Dec (round 3, D51)
| Owner's note | Cause | Fix |
| --- | --- | --- |
| Hands look weird when rigged (Kenta: fins at the shoulders) | the chin of big-headed children is above the sleeves' top; everything above the chin was given to the head, so the sleeve tops stayed up when the arms came down | above the chin only what is not arm follows the head (out past the shoulders and under the sleeve's top stays the arm's); the head part is rigid |
| Faces scratched and incomplete | the low-poly head poked through the face card between its grid points | the face shader draws the card 1.2 cm toward the camera (`face_lift`) |
| Kaito: hat, arms and hands wrong | the hat's brim is wider than his arms, so the arm bones were fitted to the brim | `arms_below` 0.68: the arms measured under the brim; the hat rigid on the head |
| Women's arms walk like men's | one walk for everyone | women (cast.md: girl, woman, maiden) swing 10° instead of 24°, arms close to the body, elbows softly bent, hands toward the thighs, shoulders turning half as much |
| Tetsu: no face render | | `no_face`: no card, Tripo's painted face kept (`keeps_model_face` in his data) |
| Kenta: no open mouth; no open mouth by default for anyone | four faces had a grin as the resting mouth, and happy (buy, wave) opened the mouth | resting mouths always closed; happy is a new closed-smile layer (atlas cell 13); open only when talking or surprised; Kenta (`never_open`) never |

Shots: `fix_7dec/poses_check.jpg` (Kenta, Kaito, Tetsu, Hana in every pose), `fix_7dec/poses_all.jpg` (all 24 idle
and walking), `faces_sheet.jpg` and the line-up sheets re-captured. Verdicts unchanged in count (1 pass, 9 need fix,
14 regenerate): the regenerate verdicts are the heads-too-big ones, which the fixes do not touch. Kaito's face is
now fine, so his only remaining problem is his proportions. Some faces in the sheet were caught mid-blink.

## 9. The owner's face fixes, 7 Dec (round 4, D52)
| Owner's note | Fix |
| --- | --- |
| Hana's face too big for her head | face card 0.82 of the head's width |
| Fumi, Genzo, Goro already have brows | no painted brows (`no_brows`) |
| Genzo's eyes over his glasses | eyes lowered into the rims (face lift 0.12 → 0.04) |
| Asa: lower and cuter | card 0.05 head lower, 0.95 size; rounder eyes, soft arched brows, a small smile |
| Scratches on and under the cheeks | sun shadow filter and bias; characters take cast shadows at 40% (no hard hair shadows on faces); cheeks repainted in one skin shade; laugh lines, wrinkles, stubble and dust marks off |
| Mouths look weird | a new tapered symmetric smile; happy a wider one; talking without teeth |

Close-ups: `CAST_KEEP_RAW=1 CAST_CAPTURE_ARGS=--faces-only tools/capture_cast_test.sh` keeps the full-size frames in
`docs/screenshots/cast_test/_raw/` (not committed).

## 10. Cuter faces and clean skin, 7 Dec (round 5, D53)
- Faces: bigger eye shine, finer and higher brows, a smaller mouth closer under the eyes, a fuller blush, a lighter
  lower lid (`CUTE` in `tools/paint/paint_cards.py`). Bigger eyes were tried and taken back (too big).
- Dust: the whole head's skin flattened to one colour (`flatten_face(..., "skin")`), no painted noise on the
  characters' material.
- Daichi: the painted brow scar is gone (it read as a scratch).

## Not done / honest gaps
- The repaint is automatic colour grouping, not a hand repaint.
- The sitting pose for long skirts, the seat measure and the 2 cm walking dip are not fixed.
- Turntables were not re-rendered this round (round 1 has them).
- One unit test still fails, as before this task: the old placeholder characters are over the triangle budget (waits for
  the owner's yes on 8,000).
