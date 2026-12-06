# Lessons from Hibi Town

What building Hibi Town (Godot 4.7, Nakama + Go, Android/iOS/Web) taught us, and what HIBI Market does with it.
Source: the Hibi Town repo (`kayba/hibi-town`): AGENTS.md, HANDOFF.md, docs/decisions.md, docs/art_style_guide.md,
docs/art_pass_3_progress.md, docs/turned_art_progress.md, docs/isometric_plan.md, docs/ui_style.md, docs/audio.md,
docs/animation.md, docs/game_clock.md, docs/localization.md, docs/marketplace.md, docs/weak_connections.md,
docs/seasonal_themes.md, docs/ARCHITECTURE_DECISIONS.md.

## 1. Art

### What failed
- **Pixel art drawn at 1× and scaled up 2–5×** looked blocky and low quality on phones. Rule since then: never pixel art again; draw art at 2–3× (masters at 8×) the size it is shown.
- **The first 3D attempt (12 Nov)** was rejected. It had: spheres for trees, bushes and crops ("plastic", not leaves); smooth CG gradients; a cool fill light and white rim (too 3D, not cozy); no outline (objects melted into the ground); small modelled faces (cuteness lost at phone size); colors washed grey in shade.
- **Extruded "2.5D" art** (flat pictures given thickness) read as slabs and was taken back.
- **Turning decorations in 4 painted directions** produced many bugs (pieces swinging off their squares, dark backs, details showing through walls). A big audit had to fix 201 pieces × 4 turns.

### What worked (the owner's choice after the art pass 3 style test)
- **World (buildings, props, crops, animals): stylised 3D done right ("way A").**
  - Shapes: bevelled boxes, planks, tapered thick roofs with overhang; rounded boxes, not spheres. Round only where it matters.
  - Shading: a soft toon ramp with three smooth steps; warm plum/brown shadows; painted colour variation and wood grain.
  - Light: warm key from the top left + warm bounce + warm sky. No cool fill, no rim spark, nothing glossy.
  - Edges: a thin warm-brown outline (inverted hull).
  - Faces and leaves: painted 2D cards, never modelled balls.
- **Characters and small animals: chibi, painted in the same gouache finish ("way C").**
- **The owner's style guide** (hand-painted gouache/watercolour, coloured shadows, cream not white, deep brown/navy not black, lush layered greens, glossy warm food with steam) applies to every picture.
- Always run a **side-by-side style test** before changing art for the whole game.

### For HIBI Market
- Real-time 3D with the same rules: toon ramp (3 soft steps), warm plum shadows, warm key + bounce, a thin outline (HIBI Market: a darker tone of each object's colour, D30), painted cards for leaves, crops and faces. Reuse the settings of Hibi Town's Blender kit (`tools/art_pass_3/blender/toon_kit.py`, `style_a.py`) as the reference.
- Characters and spirits as 3D chibi models with painted faces, using the same toon shader and outline as the world (not 2D sprites, and not smooth "doll" models).
- 3D makes turning decorations free: no painted facings, no anchor bugs.
- See `art-bible.md`.

## 2. Lighting and time
- **Clock:** 1 real second = 1 game minute (24-minute day), computed from server time and a fixed epoch, so nothing is stored and every player sees the same time. Re-syncs are eased in; the device clock can't change it.
- **Never tie real timers to the game clock.** Crop growth, production, quests, cooldowns and trades use real UTC timestamps. Daily resets use real UTC days.
- **Never lock players out by time.** Hibi Town shops stay always open (a 9-minute closed window every 24 minutes felt bad). In HIBI Market, opening hours are the player's own choice per store, never a forced lockout.
- **Readability:** night is never darker than about half brightness; the HUD is never tinted.
- **Settings:** a "Day & night" toggle (plain daylight) and Reduce motion (no flashing, no bounce).
- **Area identity:** each area has its own night, dawn and sunset colours and lamp glow strength.
- **Performance:** a global tint + glow sprites instead of many real lights worked well on phones and Web. On PC 3D we can afford more, but keep the same idea (few real lights, fake the rest).

## 3. UI
- One design system in code (`UiStyle`): warm wood frame, cream inside, 18 px rounded corners, soft shadow; ribbon headers; round red ✕.
- Button kinds by colour: primary green, buy yellow, info blue, cancel red; a darker lip for depth; press squash + bounce; disabled shows its reason; gold focus ring for keyboard.
- Feedback on every tap (squash + soft sound); rewards fly to their counters; loading spinners, never a silent wait.
- Accessibility: contrast ≥ 4.5:1, text-size setting, never colour alone, Reduce motion.
- Text never cut off with "…"; labels grow or wrap.
- Hay Day is a reference for style and UX only: never copy its art, icons, fonts or logos.

## 4. Localization
- Godot TranslationServer with gettext `.po` files; **keys are the English texts**; auto-translate on Labels and Buttons.
- `tr("You have %d · %s") % [...]`; translations must keep the same placeholders (a test checks).
- Tools to reuse: `tools/localization/update_po.py`, `build_common.py`, `check_glossary.py`, `subset_cjk_fonts.py` (CJK fonts subset to keep size down).
- Item names inside sentences go through `get_display_name()`; never build sentences from pieces.
- Automatic language from the device/browser, with a manual override.
- Machine translations need a native-speaker review before launch.

## 5. Audio
- One `Audio` autoload; buses Master, Music, SFX (HIBI Market adds Ambient and UI).
- Music per area through a `MusicArea` node and a `SoundLibrary` resource; 1.5 s crossfades; never restart the same track.
- `Sfx.play(id)`: safe if missing, same sound at most every 70 ms, 8 voices.
- **Success sounds only after the action is accepted** (by the server online); refusals play `ui_error`.
- Volume defaults: Master 80 %, Music 50 %, Effects 70 %, saved on the device.
- In-house generated placeholder music is fine until commissioned music exists.
- Silence audio before quitting (avoids a click and leak warnings).

## 6. Animation
- **Only animate accepted actions.** Refused actions never animate; online, the motion plays when the server answers.
- Procedural motion (squash, hop, the item's own icon swinging) is a good stand-in when frames don't exist.
- Body motions as data (per-part keyframes, priority, blend), so a new motion is an entry, not a script.
- Every new animation frame multiplies by every cosmetic layer: HIBI Market avoids that by having no character customization.
- Reduce motion: show the key pose, no loops or bounces.

## 7. Game systems
- **Marketplace (works and is tested):** prices 50–500 % of market value, up to 10 listings, 99 items each, 72-hour listings, 5 % seller fee as a coin sink; items held in escrow; both wallets locked in a fixed order; one transaction; append-only ledger; request ids; rate limit 30/min; a test with 5 concurrent buyers.
- **Seasons:** a Seasonal Pass system with drafts, started by the owner in the admin app on the day; season items join the stores permanently from the first live day; themes switch without an app update; content scripts refuse ids that already exist; a test checks every draft.
- **Decorations:** fixed, server-known spots at first (the server can't check free positions it doesn't know), later a placement grid shared by client and server (`farm_layout.json`). HIBI Market: free placement on a grid that the server also knows.
- **No gambling with anything that can be bought.** Store ratings treat even in-game-coin betting as simulated gambling.

## 8. Online and server
- Server-authoritative economy: the client never decides coins, items or prices; every write carries a **request id** and is applied once.
- **Weak connections:** show the predicted result at once, confirm with the server; a small saved queue resends with the same request id (2 s doubling to 30 s); resync from the server when the queue drains; an offline banner.
- **Batch taps:** send quick actions together (after a 0.2 s pause, at most 0.8 s, or 30 actions); one transaction with a savepoint per action.
- **Lean database:** update one row per player instead of a row per action; delete temporary rows in the transaction that finishes them; a daily janitor for anything that piles up; never delete balances, inventories, purchases or the keys that stop double rewards.
- **Safe migrations:** numbered, never edited; move data before dropping; test from empty and from a production copy; a way back; deploy with a backup; no production database work without the owner's yes.
- **Older app builds keep working** with the new server: RPC names and answers keep their shape.

## 9. Workflow with Claude Code
- `AGENTS.md`/`CLAUDE.md` for rules, `HANDOFF.md` for where things stand, one progress file per task, `docs/decisions.md` for every decision (search it before changing a system).
- Feature folders (`src/features/<feature>/`); UI is a view only; data in `data/` as `.tres`; few small autoloads; signals between systems.
- **Never import, export or run tests in the main folder while the Godot editor is open**; use a synced copy for headless work.
- The full test suite grew past 2 hours: keep tests fast, run them in parts, and fix flaky tests early.
- Work on a branch in the main folder (not a worktree), so the owner can open it in the editor; don't merge or push without a yes.
- Never commit keys (`.p8`, `google-services.json`, `.env`); never print passwords.
- A knowledge graph of the code (graphify) saved tokens on a large codebase; worth adding once HIBI Market grows.
- No helper agents on the Mac (they slowed it down).
