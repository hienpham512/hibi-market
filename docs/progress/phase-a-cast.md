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

## Honest gaps
- Heads are still too big on most models (Tripo); the head bone is clamped at -15%. Benji and Sanzo are about
  2 heads tall: regenerate candidates.
- Long robes still tear when sitting (Okane, Momo, Shizu, Kiku...).
- Small white details on Benji's and Sanzo's backs are Tripo geometry, kept.
- Ishida: the face sits on his glasses; his mouth is low under them.
