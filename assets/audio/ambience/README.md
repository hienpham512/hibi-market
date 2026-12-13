# Ambience files (D541)

Drop the generated sounds here as `.ogg` (Ogg Vorbis). The game finds them by name: no code to change.
Until an area has its bed, the old loops keep playing there.

## Beds (long seamless loops, 1–3 minutes)

| Area | Day | Night |
| --- | --- | --- |
| Farm | `farm/farm_day_bed.ogg` | `farm/farm_night_bed.ogg` |
| Market | `market/market_day_bed.ogg` | `market/market_night_bed.ogg` |
| Woods | `woods/woods_day_bed.ogg` | `woods/woods_night_bed.ogg` |
| Mountain | `mountain/mountain_day_bed.ogg` | `mountain/mountain_night_bed.ogg` |

Day is 5:00–19:00 game time, night 19:00–5:00.

## One-shots (short, played every 7–18 s over the bed, a little varied in pitch)

Any file named `day_<anything>.ogg` or `night_<anything>.ogg` in an area's folder is used; add as many as you like.
Suggested names for your list:

- Farm day: `farm/day_hen.ogg`, `farm/day_cow.ogg`, `farm/day_wind_chime.ogg`, `farm/day_uguisu.ogg`
- Farm night: `farm/night_owl.ogg`, `farm/night_frog.ogg`
- Market day: `market/day_grill.ogg`, `market/day_geta.ogg`, `market/day_coins.ogg`, `market/day_noren.ogg`
- Market night: `market/night_temple_bell.ogg`, `market/night_magic_bell.ogg`
- Woods day: `woods/day_woodpecker.ogg`, `woods/day_branch.ogg`
- Woods night: `woods/night_owl.ogg`, `woods/night_fireflies.ogg`
- Mountain day: `mountain/day_hawk.ogg`, `mountain/day_pebbles.ogg`
- Mountain night: `mountain/night_wolf.ogg`

## Weather (over any area's bed)

- `weather/rain.ogg` — loop, in the rain
- `weather/wind.ogg` — loop, in heavy snow
- `weather/thunder.ogg` — one-shot, now and then in heavy rain

## Voices

- Market lines (text-to-speech): replace the files in `assets/audio/voice/<set>/<line>.ogg`, same names
  (lines: hello, welcome, buy, thanks, yum, order, yay, bye).
- Night spirits: `assets/audio/voice/spirit/giggle.ogg` and `assets/audio/voice/spirit/hum.ogg`, played now and
  then from a spirit customer at the night market.

Keep them quiet and even: the game plays one-shots at -5 to -12 dB and the weather at -4 dB under the bed.
