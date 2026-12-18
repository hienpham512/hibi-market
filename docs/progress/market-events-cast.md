# Market events — the cast (D1109), 18 Dec 2026 — branch `feature/market-events`

Asked: implement docs/requests/market-event-01.md; for now the faces and rigs of the twelve models (spirits no face,
humans a face, e02_guard_b eyes only).

Done:
- docs/events.md (the design, the cast table, what to confirm); docs/cast.md section 10 (e01–e12).
- Raw models copied to art_source/characters/<id>/raw/<id>_raw.glb.
- 10 two-legged characters built with tools/blender/cast_character.py (shared skeleton, clips per group), 5 painted
  faces (tools/paint/paint_cards.py), rig fixes for e06, e07, e11 (rig_fix.json + rerig_character.py).
- tools/blender/event_creatures.py: Umibōzu and Bakekujira on their own rigs, with their clips.
- data/characters/e*.tres for all twelve.

Checked: Blender renders of every clip (docs/screenshots/events/*_rig_poses.jpg for the two-legged ones; the custom
rigs and fixes in the scratch renders); python compile of the changed tools. Godot NOT run (standing instruction):
nothing seen in the game yet — the face cards, the glow, and how the clips play.

Next (the request's order): Phase 1 thieves (data in data/events/, the schedule, catch meter, guards, rewards), then
Daidarabotchi; economy.md / game-flow-v5.md / world.md / seasons.md updates go with those phases.
Open: Yuki-nyūdō's hat brim still bends a little on the wave; Mikoshi-nyūdō's long sleeves stretch a little on
big arm moves; the owner's raw files in art_source/ref/new-market-events/ are left untracked (copied into raw/).

D1111 (same day): Bake-danuki, Daidarabotchi and Yuki-nyūdō re-rigged by hand-read joints after the owner found them wrong (see decisions).
