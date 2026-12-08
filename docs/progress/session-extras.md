# The rest of the v4 session (9 Dec): D107

Branch `feature/v4-session-extras` (from `feature/v4-cozy-world`). Nothing merged or pushed.

## Done
- **Restaurant seats:** wait for a seat, sit, eat, pay. No Serve button there.
- **"Likely today"** on the closed market's sign: portraits by tier colour, silhouettes for customers not met yet.
- **Build mode** stands every customer still.

## How to see it
`--session-extras-demo=<dir> --new-game` (`SessionExtrasDemo`) takes pictures in `docs/screenshots/session_extras/`:
- the closed sign's preview;
- people eating at the café and the tea house;
- the restaurant's Queue tab;
- build mode.

## Tests
229 pass. The one failure is the old `test_placeholders_within_budget`.

## Section 18 of v4 now
Every phase is built, from 0 to 10. What's left is art depth (hand-painted textures, civic building interiors,
character art), best done after agreeing a direction with the owner.
