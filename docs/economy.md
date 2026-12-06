# HIBI Market — Economy (starting values, to be tuned)

All values live in Resources under `data/` so they can be balanced without code.

## Crops
| Crop | Grow time | Seed cost | Sell price (raw) | Unlock level |
| --- | --- | --- | --- | --- |
| Rice | 2 min | 1 | 3 | 1 |
| Daikon | 5 min | 2 | 6 | 1 |
| Soybeans | 10 min | 3 | 9 | 2 |
| Tea leaves | 20 min | 5 | 15 | 3 |
| Azuki beans | 30 min | 6 | 18 | 4 |
| Buckwheat | 45 min | 8 | 24 | 6 |

## Recipes
| Product | Workshop | Ingredients | Time | Sell price |
| --- | --- | --- | --- | --- |
| Mochi | sweets kitchen | 3 rice | 5 min | 15 |
| Dango | sweets kitchen | 2 rice + 1 azuki | 10 min | 30 |
| Tofu | tofu press | 3 soybeans | 15 min | 35 |
| Green tea | tea roaster | 2 tea leaves | 10 min | 38 |
| Matcha | tea roaster | 4 tea leaves | 30 min | 80 |
| Soba | noodle bench | 3 buckwheat | 30 min | 90 |

Rule of thumb: product price ≈ ingredient value × 1.3–1.6, plus a time bonus.

## Market level
- XP needed for level n: `100 × n^1.5` (starting curve).
- Each level unlocks a store, recipe, decoration or farm plot.

## Store upgrades
| Level | Cost | Effect |
| --- | --- | --- |
| Manual | — | player restocks |
| Helper | coins + kitsunebi | auto-restock from storehouse |
| Automatic | more coins + kitsunebi | makes and sells on its own |

## Demand modifiers
| Condition | Effect |
| --- | --- |
| Rain | umbrellas ×2, hot food ×1.5 |
| Snow | warm drinks ×1.5 |
| Full moon | spirit customers ×1.5, rare spirits possible |
| Festival | festival products ×2 |
| High price setting | +30% price, −25% buy chance |
| Low price setting | −20% price, +30% buy chance |

## Trading (rules proven in Hibi Town's market board, `docs/marketplace.md`)
- Prices 50–500 % of the item's market value.
- Listing slots: 4 at start, rising with market level to 10; up to 99 items per listing.
- Listings last 72 hours; unsold or expired items can be taken back.
- Seller receives the total minus a 5 % fee (a coin sink against inflation).
- Items move into escrow when listed; a buy is one server transaction (both wallets locked in a fixed order).
- Every coin movement goes into an append-only ledger; every write has a request id; rate limit 30/min.
- Seasonal and main markets have separate boards.
- No betting of coins or items, ever.
