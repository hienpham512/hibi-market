# The books, the charcoal grill, feeding by hovering (8 Dec): D98

Branch `feature/v3-books-workshops` (from `feature/v3-polish-workshops`). Nothing merged or pushed.

## Done
- Feeding and collecting animals by hovering.
- The Books window: the Customer Book plus the Recipe, Fish and Harvest Books, each with two rewards.
- The charcoal grill: models, building site, five dishes with art and line icons, a staff job, its sign.
- All new words in 9 languages.

## How to see it
`--farm-v2-demo=<dir> --new-game` now also takes v07b–v07e (the grill, its recipes, the Recipe and Harvest Books).

## Tests
217 pass. The one failure is the old `test_placeholders_within_budget`.
New: `test_farm_v2.gd :: test_books_and_the_grill`.

## Not done / notes
- **Saves from before D98 start these books empty:** the new records begin now.
- **Still not built:** the sushi bench, the smokehouse and the noodle bench (more dishes); traps, nets, seaweed lines
  and the fishing boat; staff hearts and stories; photo mode; a timing catch for fishing.
