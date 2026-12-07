# HIBI Market — Animation

Animation should feel hand-made, soft and alive. The world is never fully still.

## Principles
- Gentle, bouncy timing with squash and stretch on small actions.
- Ease in / ease out on everything; no linear motion.
- Small idle motion everywhere (sway, breathing, bobbing) so the scene feels alive.
- Feedback animation on every player action (tap, harvest, sell, upgrade).

## Characters (3D, skeletal animation)
- Rigged in Blender with a simple shared skeleton per body type, so animations are reused across characters.
- Animated in Blender, exported with the model as glTF animations; played with AnimationTree (blend between idle, walk and actions).
- Snappy, hand-made timing: strong key poses, a little squash and stretch (bone scale), overlap on ears, tails, sleeves.
- Optional "stepped" feel: sample some actions at 12 fps for a hand-animated look (test in look-dev).
- Each customer needs: idle, walk, look at stall, browse, buy (happy reaction), wait, leave, wave.
- Spirits add: float idle, appear (fade + rise), disappear (fade + sparkle), special per spirit (fox tail swish, tanuki belly drum).
- Tsukumogami helpers: hop, work loop, celebrate, sleep.
- Faces: layered painted faces (asset-pipeline 6.3): eye and mouth flipbooks, sliding pupils (look-at), moving eyebrows, blush; auto-blink, expression presets, a 2–3 shape talk loop; keyed in animations or set by code.
- Contact shadow: a soft painted blob under each character, plus the sun shadow.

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
- Characters: Skeleton3D + AnimationTree; shared animation libraries per body type; root motion off (paths move the character).
- Level of detail: fewer bones/animations far away; pause animation off screen.
- Use Tweens for UI and small feedback motion.
- Pool animated NPCs; stop animation on off-screen objects.
