# HIBI Market — Visual Effects (VFX)

Effects are soft, painterly and magical, never flashy or realistic.

## Style rules
- Hand-painted particle textures (soft blobs, petals, leaves, sparkles); no realistic smoke or fire.
- Palette-matched colors; warm for human-world effects, cool/teal and lantern-orange for spirit effects.
- Short and gentle; effects support the scene, never cover it.

## Gameplay feedback
| Event | Effect |
| --- | --- |
| Harvest | crop pops, small leaf burst |
| Product made | soft puff of steam, item pops out |
| Sale | coin or kitsunebi sparkle flying to the counter |
| Upgrade | sparkles, cloth reveal, small light rays |
| Level up | lantern-light burst, falling petals |
| Regular customer happy | heart or flower pop above the character |

## Spirits
- Kitsunebi: floating blue-white flames around fox spirits.
- Appear / disappear: fade with rising sparkles.
- Glow, transparency and soft dissolve shaders on spirit models.
- Soft trail when spirits float.

## Weather and atmosphere
- Rain: painted streaks, ground splashes, puddle ripples.
- Snow: slow flakes, light accumulation on roofs.
- Wind: drifting leaves or petals by season.
- Fireflies on summer nights, fog patches at dawn.
- Sakura petals in spring, falling maple leaves in autumn.

## Festivals
- Fireworks (painted style) for summer matsuri.
- Floating lanterns for Obon.
- Moon glow and susuki grass for tsukimi.

## Technical
- Godot GPUParticles3D; CPUParticles3D as fallback.
- Particle budget: keep total active particles low (start ~5,000) and test on the Windows PC.
- Bloom from WorldEnvironment for glows; avoid many overdraw-heavy transparent layers.
- All effects as reusable scenes in `scenes/vfx/`.
