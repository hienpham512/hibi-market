# Phase A — the rest of the cast (owner's request 7 Dec, `docs/requests/2026-12-07-cast-objects-rarity.md`)

Branch `feature/phase-a-cast`. Decisions D56 (no outlines, asked during this phase), D57.

## A1: 12 sellers + 6 farm workers (checkpoint ★ A1)
- Import report: all 18 T-posed, 9–10k triangles, one piece. Sanzo came facing backwards (`turn`); several had
  Tripo's closed eyes painted on (Okane, Hiro, Ume, Kazu, Tama: `flatten: "eyes"`); chin hints for Okane, Momo, Kiku;
  beards for Kazu and Iwao; Ishida's spectacles are modelled (face on them). Sheet: `docs/screenshots/cast_a1/import_sheet.jpg`.
- Faces: `docs/faces.md` section 3b, painted in the round 5 look (closed resting mouths, no wrinkle marks).
- Animations: shared idle, walk, sit, look, buy, wave; sellers idle_counter, serve, call_out; farm workers their own
  work loop (hoe, plant rice, prune, feed chickens, stir, chop); everyone a "special" act from their personality
  (table in D57 and `SPECIALS` in `tools/blender/cast_character.py`). Day customers got theirs too.
- Fixes the owner asked for during A1: hair in front of the face (fringe mask), arms (Benji, Toshi, Ume), the face
  fitted to the head (skin-based placement; Hana's old 0.82 cut removed), Ishida's face colour and eyes in his glasses.
- Shots: `docs/screenshots/cast_a1/` (lineup_sheet, faces_sheet, poses_special).
- Names translated in all 9 languages.

## A2: 6 special characters + 24 spirits (checkpoint ★ A2)
- Import: all T-posed, one piece; the sheet `docs/screenshots/cast_a2/import_sheet.jpg`. Ponkichi came backwards
  (`turn`); Kurobane's wings are left out of the arm measure (`arms_front`); Kame has a beard; Kuroda and Funaki had
  painted closed eyes (painted over, eyes painted, moustaches kept).
- Faces: `docs/faces.md` 3c (prepared by a helper agent): animal eyes, cat mouths, Ichi's one modelled eye, Karakasa's
  one eye, dot eyes for Ittan-momen and Kodama, Chochin's lantern mouth, the Ferryman's glow.
- Signature moves for all 30 (a helper agent wrote the 26 human-shaped ones; the four objects are keyed in
  `object_actions`). Spirit effects in the game (a helper agent wrote `SpiritEffects`; data from `EFFECTS`).
- Shots: `docs/screenshots/cast_a2/` (lineup_night, faces_sheet, faces_angle_sheet, specials_sheet, specials/*.gif).
- Names translated in all 9 languages.
- Fixes during A2 (the owner): Ponkichi's sleeves follow and are slimmed to the arms (his coat's square sides are
  the model's), his whole painted face kept (no card); Kurobane's wings stay on his back (`wings`: dark feathers to
  the chest) in idle, walk and look; chin hints for Nekomata, Usagi, Yuki, Ichi and Kame's hat left out (their faces
  were missed or misplaced); Kinzo faces front; a softer night glow.
- In the cast test every character has its name and id over its head (N hides them) for testing.
- The test copy keeps the textures Godot pulls out of the models (they were deleted at each sync, and new faces
  failed to load).
- Heads are still too big on most models (Tripo); the head bone is clamped at -15%. Benji and Sanzo are about
  2 heads tall: regenerate candidates.
- Long robes still tear when sitting (Okane, Momo, Shizu, Kiku...).
- Small white details on Benji's and Sanzo's backs are Tripo geometry, kept.
- Ishida: the face sits on his glasses; his mouth is low under them.
- A2: Kurobane's right wing still lifts a little with his arm in the wave (truly separate wings need wing bones with
  hand-made weights); Ponkichi's coat has boxy square sides; Ichi's painted mouth is not visible yet.
- A2: Ichi measured 8 heads (his chin read too high: the modelled eye); Nurarihyon's tall head; Amabie's fish tail
  walks like legs; the object spirits' moves are simple keyed bobs and turns (no bending). Translucent Zashiki-warashi
  may lose her sun shadow. Heads too big on most, as before.
