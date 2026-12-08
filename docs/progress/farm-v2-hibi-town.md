# The farm like Hibi Town's (8 Dec): D97

Branch `feature/v3-polish-workshops` (from `feature/playtest-fixes-trees`). Nothing merged or pushed.

## Done
- **Animals one by one:** click to feed or collect; markers over each animal; Feed all, Collect all and one more animal
  from the pen's bubble; bigger pens and pricier animals in Tama's Animals tab.
- **The feed mill:** a model (lv1 to lv3), a building site, cow feed, art and icons.
- **Today's tasks:** the Today dock button with its dot, 4 tasks a day.
- **The farm cat and dog:** petting with hearts and a daily gift.
- **Seasons and weather:** particles, light and tint, the clock's label.
- **Undo and laid paths:** undoing a building also removes the path laid for it.
- All new words in 9 languages.

## How to see it
`--farm-v2-demo=<dir> --new-game` takes v01–v13 (pens, feeding, eggs ready, the coop's bubble, more chickens, the feed
mill, the store's animals, today's tasks, petting the cat, snow, rain, petals, leaves).

## Tests
216 pass. The one failure is the old `test_placeholders_within_budget` (the owner's models).
- New: `test_farm_v2.gd` (tasks, petting, weather).
- The animals part of `test_market_rules.gd :: test_the_farm_grows` was rewritten.

## Not done / notes
- **Snowflakes look big close up** at the nearest zoom. They're sized for the usual view.
- **Tasks only count what happens after they're drawn:** a task like "place decorations" doesn't count earlier work
  that day.
- **The cat and dog can be hard to click:** they wander, and a click must land within 1 m.
- **Animals are clicked, not hovered:** there's no hover feeding yet.
