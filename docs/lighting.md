# HIBI Market — Lighting, Time of Day and Weather

Lighting carries most of the Ghibli feeling. All lighting is driven by the `GameClock` autoload.

## Day cycle
- One in-game day = 24 real minutes: 1 real second = 1 game minute (same as Hibi Town). Testing builds can speed it up.
- The clock is computed from server time and a fixed epoch (nothing stored; every player sees the same time). Offline, it uses the device clock with the same epoch. Re-syncs are eased in.
- **Real timers never use the game clock:** production, growth, quests, cooldowns and trades use real UTC timestamps.

## Rules learned from Hibi Town
- Night is never darker than about half brightness, so crops, prices and customers stay readable.
- The HUD is never tinted by time or weather.
- Settings: "Day & night" off = plain daylight; Reduce motion = no flashing or flicker.
- Lamps check the time every few seconds, not every frame; everything off screen stops.
- Sun light: warm key from the top left in daytime (matches the art bible); never a cool fill.
- Periods: morning, afternoon, golden hour, ōmagatoki (dusk), night, dawn.
- Each period has a preset; the game blends between presets smoothly.

## Period presets
| Period | Sun | Sun color | Ambient / shadow color | Grading |
| --- | --- | --- | --- | --- |
| Dawn | low, east | pale peach | cool lavender | soft, misty |
| Morning | rising | warm white | light blue | fresh, slightly bright |
| Afternoon | high | neutral warm | soft blue | clear, full color |
| Golden hour | low, west | deep gold | warm purple | warm, saturated |
| Ōmagatoki | setting | red-orange | magenta-purple | dramatic, lanterns light up |
| Night | moon | pale blue | deep indigo | dark, lanterns as main light |

Values (exact colors, energy, angles) live in Resources under `data/lighting/` so they can be tuned without code.

## Light sources
- **Sun / moon:** one DirectionalLight3D, rotated and recolored by the clock. Soft shadows.
- **Sky:** painted gradient sky shader; clouds as painted layers that drift.
- **Lanterns:** warm OmniLight3D with short range; bloom; light flicker. Use few real lights and fake the rest with emissive textures and light cards for performance.
- **Ambient:** set from the period preset; shadows stay colored.

## Ōmagatoki moment
A short scripted transition (about 20–30 real seconds):
1. Sky turns red-orange, then purple.
2. Lanterns light up one after another along the paths.
3. Human customers leave; spirits appear through the gate.
4. Music and ambient sounds change (see `music-sound.md`).

## Weather
| Weather | Light change | Effects |
| --- | --- | --- |
| Clear | default | — |
| Cloudy | softer, flatter light | slower cloud layers |
| Rain | darker, more saturated, wet sheen | rain, puddles, splashes |
| Storm | darker, flashes | heavy rain, lightning, wind |
| Snow | brighter, cooler, soft | snowfall, snow on roofs |
| Fog | low contrast, distance fade | ground fog |
| Full moon | brighter night, silver-blue | moon glow, rare spirits |

### Temperature and the weather's rules for customers (polish-02 #19, #39; D326)
- Temperature: the season's mean (spring 14, summer 28, autumn 17, winter 3 °C) shifted by the weather and the hour;
  shown top right beside the weather, time, day and customers in town.
- The rules are data (`data/weather_rules/*.tres`, written by `tools/data/weather_rules.py`): rain, snow, cold
  (≤ 5 °C), hot (≥ 27 °C, clear or cloudy), wind (heavy clear/cloudy/petals/leaves hours), blossom breeze, falling
  leaves. Each says which seats can be used, what shelters (piece tags: covered, shade, cool, warm), how many customers
  bring their own (umbrella, fan) and how a helping business raises that, the patience and eating time without
  shelter, the goods wanted, and the tips card's lines. A new weather or rule is a new .tres, no code.
- When the rules in force change, a short tips card says what customers need now (Settings: on/off).

## Seasons
Each season shifts the palette: spring pinks, summer deep greens, autumn reds and golds, winter cool whites.
Seasonal grading is layered on top of the time-of-day grading.

## Performance rules
- Max ~8 real dynamic lights visible at once; fake the rest.
- Shadows only from the sun/moon.
- Use one WorldEnvironment; change its values, don't swap scenes.

## Polish-04 notes (D375)
- The World Map's miniature has its own small world and light (one warm sun with shadows, a soft ambient, no fog):
  it never changes the game's own lighting. While it is open the place behind it is not drawn at all.
- The luxury ship casts no shadow (on the water it would not show) and is not drawn past 260 m.
