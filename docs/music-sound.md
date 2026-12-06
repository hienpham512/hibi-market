# HIBI Market — Music and Sound

## Core sound
- Ghibli-like orchestra: piano, soft strings, flute, clarinet, harp. Warm, gentle melodies, often waltz or lilting rhythms.
- Japanese color: koto, shakuhachi, shinobue, shamisen, soft taiko for festivals.
- Original melodies only, in that spirit. Never copy Ghibli songs or melodies.
- Same musical world as Hibi Town.

## Day and night
| Time | Mood | Instruments |
| --- | --- | --- |
| Morning | fresh, hopeful | piano, flute, light pizzicato |
| Afternoon | busy, cheerful market | full ensemble, shamisen rhythm |
| Ōmagatoki | short magical transition | wind chimes, bell, rising strings |
| Night | mysterious but cozy | koto, shakuhachi, celesta, soft pads |

## Adaptive music
- Market growth: one stall = solo piano; instruments join as stores open.
- Weather: rain → softer, slower variations; snow → bells and celesta.
- Seasons: a main theme per season.
- Godot: AudioStreamInteractive / AudioStreamSynchronized for switching and layering.

## Ambient
Summer cicadas, frogs in rain, fūrin wind chimes, temple bell at dusk, wooden sandals on stone, festival crowds, market chatter (day), soft spirit whispers (night).

## UI sounds
Wooden clicks, soft coin jingles, small bell on a sale, paper slide for panels.

## Sourcing
| Option | Use for |
| --- | --- |
| Commissioned composer | main theme, seasonal themes (~10–15 tracks at launch, 2–3 per season) |
| Royalty-free libraries | ambient sounds, some UI sounds |
| AI tools | not for identity tracks; Steam requires AI disclosure |

## Technical (based on Hibi Town's `Audio` autoload, `docs/audio.md`)
- Audio buses: Master → Music, Ambient, SFX, UI.
- One `Audio` autoload plays all music and sounds and survives scene changes.
- Music and sounds are listed in a `SoundLibrary` resource (id → file + dB tweak); adding one needs no code.
- Crossfade 1.5 s between tracks; never restart or double a track already playing.
- `Sfx.play(id)`: safe if the sound is missing; the same sound at most every 70 ms; 8 voices, oldest reused.
- **Success sounds only after the action is accepted** (by the server for online actions); refusals play `ui_error`.
- Music and ambient as streamed .ogg (Vorbis q4); short SFX as .wav.
- Volume sliders per bus, saved on the device; defaults Master 80 %, Music 50 %, Effects 70 %.
- Silence audio, then quit two frames later (no click, no leak warnings).
- In-house generated placeholder music (Hibi Town's `tools/audio/generate_audio.py`) until the composer's tracks exist.
