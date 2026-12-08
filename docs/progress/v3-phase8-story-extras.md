# Game flow v3 phase 8: story goals, extras, achievements (D93)

Branch `feature/v3-phase8-story-extras` (from `feature/v3-phase7-waters`).

- Extras (src/features/extras/extras.gd): special, fair, rush, blessing, achievements, titles.
- GameState: blessing_until, achievements, lifetime, fair_prizes. Rules: the special in sell, the blessing in growth
  and fishing, the Mythic favour in customer_extras, fair_prize, earn_achievement.
- GamePlay: the day's start, the HUD's day line, the fair prize, achievements and their window; MarketVisitors:
  rush and fair crowds; the gate's title; the game menu's Achievements button. Story goals retuned (story_data.py).
- Tests: tests/unit/test_extras.gd (2). Demo: `--extras-demo=<dir> --new-game`; docs/screenshots/extras/.
