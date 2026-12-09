# Open-front stalls, the lighting upgrade, the stall setup card (9 Dec): D111, D112

Branch `feature/d111-open-front` (from `feature/v4-qa-pass`). Nothing merged or pushed.

## Done
- **Roofs always on:** RoofReveal removed.
- **New open-front models:** the vegetable, sweets and tea shops at lv1–4 (`tools/blender/open_shops.py`).
- **The lighting upgrade** (`src/world/lighting/rich_light.gd`): bounce light, SSAO, bloom, glowing shoji and
  lanterns, a lantern light pool, a night grade and tilt-shift.
- **The setup card** (D113): goods, quantities, prices, order and room by level. Goods are reserved from the
  storehouse and come back after the market. Shortcuts: Same as last market, Fill from storehouse, Clear.

## How to see it
`--open-front-demo=<dir> --new-game [--only=lv1,lv2,lv3,lv4,close3,close4,day,night]` (`OpenFrontDemo`):
- builds a street with the three stalls side by side;
- shows each level from the market camera, with close-ups;
- shows day and night with the lighting off and on.

Pictures are in `docs/screenshots/open_front/`. Add `--only=card` for the setup card's pictures, in
`docs/screenshots/open_front/setup_card/`.

## Tests
231 pass, including two new ones for the setup card and for sellers restocking only up to the card. The one failure
is the old `test_placeholders_within_budget`. The tutorial demo (11 steps) and the market-day demo still run to the
end.

## Still to do
- The other stall and store types (fish, tofu, the restaurants…) in the same open-front style.
- A fade (dither) for buildings that block the view.
- The 60 fps check on the Windows PC.
