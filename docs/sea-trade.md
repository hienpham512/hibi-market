# The sea and trade (polish-05 §3–§6, 20 Dec 2026)

Level 9 opens the sea (was 12). Buying it brings the **port** as a ruin: repair_port (3,000 coins, 40 planks,
30 stone, 10 rope). Code: `src/features/sea/` (SeaTrade, ImportRequests, Voyages), `src/features/mood/` (MarketMood,
Beauty), UI `src/ui/game/sea_ui.gd`. Decisions D1246–D1258.

## The trade ship and its partners (data/sea/partners)
The cargo and trader ships dock together for a game day, then sail a game day. Each visit is for one partner in turn:
| Partner | Wants (export contracts) | Sells (cargo, imports) |
| --- | --- | --- |
| Port Kohaku 琥珀港 (warm south) | rice, tsukemono, tea leaves, green tea, candles | kokuto, bananas, silk |
| Port Shirayuki 白雪港 (cold north) | jam, honey, dyed cloth, dye, charcoal | wool, smoked carp, blueberries, milk |
| Port Seiran 青嵐港 (far west) | cloth, yunomi, sake bottles, rice; pearls after the reef pier | porcelain, glassware |
A contract: 3–6 crates, each ~1,500 coins' worth at level 9 (+35% a level), 30–150 units; a crate pays its goods
×1.35; all crates: +50% of their pay, 10 心付 (+2 a friendship level), a rare seed, friendship +1 (levels at 2, 5,
9, 14 contracts: bigger cargo, cheaper). Pre-orders: 75% of the price now, delivered when that port's ship docks.
New goods the request names (spices, coconut, cocoa, coffee, books) need art: docs/requests/art-to-generate.md.

## The Import shop's requests
From an Import shop (level 9) and a repaired port: at most 5 in any 48 minutes and 5 open; 1–3 imported goods each,
due in a game day, only goods in stock or on a ship before the deadline; can't be refused. In time: ×1.4 their price,
1–3 心付, a heart. Missed: 30% paid back, a heart lost, the mood −6.

## The tourist liner
The luxury ship: every 2 game days, half a game day in port, 20–40 tourists × mood × beauty (none when Upset).
While in port: more customers (+35% per 30 tourists), tips ×1.5; from level 10 half of them queue for island tickets.

## The market mood (気分)
−100…100 from the listed sources only (orders, import requests, thieves, giants, customers turned away, queues, port
waits, empty stalls, happy tourists, festivals), drifting back to Calm 0.5 a minute. Upset / Grumpy / Calm / Happy /
Thriving scale customers (0.7–1), tips (0.8–1.2), rare customers (0–1.5) and tourists (0–1.25). The HUD shows it under
the level; a click opens "Why?".
