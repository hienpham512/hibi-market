# 12 Dec — animals from the owner's models, rigged bugs, the Animal Studio, performance, levelling (D391–D401)

## What was done
- Cow, hen, shiba, then every other animal from the owner's Tripo models (D393–D396): cleaned, 15k triangles, rigged,
  keyed walk / idle / eat / sleep, textures kept. Tool: `tools/blender/animals_tripo.py`.
- Bugs drawn and rigged here (D398): `tools/blender/bugs_rig.py`.
- Animal Studio, a dev tool in Settings → Developer (D397).
- Pixel budget per graphics level; Medium without SSAO and with 35% farm grass (D399–D400).
- Levelling 200 × level^1.5 (D401).

## How to test
- Settings → Developer → Animal Studio: pick an animal, play Idle / Walk / Eat / Sleep, tick Live; turn a bone,
  Save, and see it in the farm or the woods.
- The farm with every pen built; the woods and the mountain (wild animals); trees with bugs.
- Full screen on the Mac: the frame rate (the HUD or the editor's monitor); Settings → Graphics High brings back
  the corner shade and all the grass.
- A new game: level 2 at 200 XP.
- Probes (on the synced copy): `tools/smoke/animal_studio_probe.gd`, `save_fps.gd` / `ab_fps.gd` on a copy of the
  save in user://perf_saves/, `triangle_census.gd`.

## Not done / to check
- The animals and bugs were not watched moving in a running game by Claude (icons and Blender renders only).
- Serow, goat, heron still from imperfect Tripo models; the firefly is drawn here now.
- The pets-with-customers feature is not built (prompts and the ginger cat model only).
- Absolute frame rates vary with the Mac's heat and memory; only A/B differences were measured reliably.
