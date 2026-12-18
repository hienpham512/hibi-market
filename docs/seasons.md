# HIBI Market — Seasons

## Rules
- Joining a season is optional; players can keep playing only the main market.
- **One shared farm** in both the main game and the season. Farm progress counts live in both.
- **Two markets:** the main market (本店) is permanent; the seasonal market (季節の市) starts fresh each season.
- Each season: its own theme, products, decorations, spirit customers, music and a free reward track (季節の巻物).
- At season end the seasonal market closes; its rewards, recipes, titles and decorations move to the main market.
- Seasonal products may return later in the main market as rare items.

## Timing
- Length: 10–12 weeks, with a short break between seasons. Four seasons a year.
- Late joiners: goals get easier over time, or a small boost for joining late.

## Trading
- Separate trade boards for seasonal and main markets.

## Market tour and contest
- Featured markets each week (most liked + staff pick).
- End-of-season decoration contest: top markets win a unique title or decoration.

## First season ideas
| Season | Theme | Products | Spirits | Music |
| --- | --- | --- | --- | --- |
| 桜の市 (spring) | hanami under the cherry trees | sakura mochi, hanami dango | petal spirits | light, flute-led |
| 夏祭り (summer) | summer festival night | kakigōri, yakisoba, goldfish | lantern spirits, kappa | taiko, festival flutes |
| 月見の市 (autumn) | moon viewing | tsukimi dango, chestnut sweets | moon rabbits | koto, calm strings |
| 雪灯りの市 (winter) | snow lanterns | amazake, oden | yuki-onna, snow spirits | bells, celesta |

## Lessons from Hibi Town's seasonal passes
- Prepare seasons as **drafts** in advance; the owner presses Start in the admin app on the day. No app update needed.
- Season items join the main stores permanently from the season's first live day, so nothing feels lost forever.
- Each season is made by a content script that refuses ids that already exist; a test checks every draft.
- Seasonal themes (decorations, falling petals or snow, tint, music) switch on from the server.
- Check every seasonal decoration and product in all languages before shipping.

## Technical
- Each season is a content pack (Resources + assets) loaded by a season ID.
- One save slot per season plus the main save; the farm is shared.
- Server table: season ID, start/end dates, realm ID for trading, leaderboards.

## Business note
Plan the first 2–3 seasons before launch. Optional cosmetic-only DLC may fund later seasons; it never affects trading or progress.

## Temperature and weather rules (polish-02 #19, #39; D326)
Each season has a mean temperature (spring 14, summer 28, autumn 17, winter 3 °C), shifted by the weather and the hour
and shown top right. The weather's rules for customers are data (`data/weather_rules`): summer's hot clear hours want
shade and cool sweets, winter's cold and snow want covered or warm places and hot food, rain closes open seats, wind
the light ones; blossom breeze (spring) and falling leaves (autumn) bring their own wanted goods.

## Weather through the day and the giants (D1134, D1128)
Each game day has one seeded weather plan of 3–5 spells (2–4 changes), from the season's odds; changes fade over 20 s;
the forecast (7 days) reads the same plan. The giants follow it: Mikoshi-nyūdō on cloudy autumn nights, Umibōzu on
rainy nights once the sea is open, Ōgama on rainy spring and summer nights, Yuki-nyūdō on snowy winter nights,
Bakekujira at the full moon once a season, Daidarabotchi otherwise. Their liked goods are only those in season.
