# Open-front stalls, the lighting upgrade, the stall setup card (9 Dec): D111, D112

Branch `feature/d111-open-front` (from `feature/v4-qa-pass`). Nothing merged or pushed.

## Done
- **Roofs always on:** RoofReveal removed.
- **New open-front models:** the vegetable, sweets and tea shops at lv1–4 (`tools/blender/open_shops.py`).
- **The lighting upgrade** (`src/world/lighting/rich_light.gd`): bounce light, SSAO, bloom, glowing shoji and
  lanterns, a lantern light pool, a night grade and tilt-shift.

## How to see it
`--open-front-demo=<dir> --new-game [--only=lv1,lv2,lv3,lv4,close3,close4,day,night]` (`OpenFrontDemo`):
- builds a street with the three stalls side by side;
- shows each level from the market camera, with close-ups;
- shows day and night with the lighting off and on.

Pictures are in `docs/screenshots/open_front/`.

## Still to do
- The other stall and store types (fish, tofu, the restaurants…) in the same open-front style.
- A fade (dither) for buildings that block the view.
- The 60 fps check on the Windows PC.
