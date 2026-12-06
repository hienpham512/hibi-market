# HIBI Market — Animation

Animation should feel hand-made, soft and alive. The world is never fully still.

## Principles
- Gentle, bouncy timing with squash and stretch on small actions.
- Ease in / ease out on everything; no linear motion.
- Small idle motion everywhere (sway, breathing, bobbing) so the scene feels alive.
- Feedback animation on every player action (tap, harvest, sell, upgrade).

## Characters (2D sprites)
- Frame-by-frame or cut-out sprite animation; 8–12 fps for a hand-drawn feel.
- Each customer needs: walk, idle, look at stall, buy (happy reaction), leave.
- Spirits add: float idle, appear (fade + rise), disappear (fade + sparkle).
- Tsukumogami helpers: hop, work loop, celebrate.
- Shadows under sprites: soft painted blob.

## World and props
| Element | Animation |
| --- | --- |
| Crops | grow stages (sprout → young → ripe), wind sway, harvest pop |
| Trees and grass | wind sway (shader), leaf cards flutter |
| Stalls | awning flaps in wind, noren curtains sway, items bounce when sold |
| Lanterns | slight swing, flicker |
| Water | flowing texture, ripples |
| Animals (optional) | cats, birds, koi — simple loops |
| Workshops | working loop while producing (steam, turning wheel) |

## UI animation
- Buttons: soft press (scale 0.95) and release bounce.
- Panels: slide + fade in, 0.2–0.3 s.
- Coins and kitsunebi fly from the sale to the counter.
- Level up: a short celebratory animation with a bell sound.

## Construction and upgrades
- Building placement: drop with a small bounce and dust puff.
- Upgrade: wrap in cloth or bamboo scaffold → reveal with sparkles.

## Rules learned from Hibi Town
- **Only animate accepted actions.** A refused action never animates; online, the motion plays when the server answers (or on the local prediction, rolled back if refused).
- Procedural motion (squash, hop, the item's icon swinging) is the stand-in until real frames exist.
- Motions as data (per-part keyframes, duration, priority, blend), so a new motion is a data entry, not a script.
- Reduce motion: show the key pose only, no loops, hops or bounces.
- Idle life: after a few seconds still, characters glance around.
- No character customization keeps animation cheap (in Hibi Town every frame multiplied by every cosmetic layer).

## Technical
- 3D props: animate with AnimationPlayer or shaders (sway via vertex shader, not bones, for vegetation).
- 2D sprites: AnimatedSprite3D or Sprite3D with sprite sheets.
- Use Tweens for UI and small feedback motion.
- Pool animated NPCs; stop animation on off-screen objects.
