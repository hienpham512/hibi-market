// HIBI Market's stylized water (docs/asset-pipeline.md section 17; docs/world.md
// "the water is the market's identity"). One shader, parameters per body of
// water (data/water/*.tres): a river flows, a lake only swells.
// Painted, not realistic: flat colour bands by depth (shallow teal near the
// shore to deep blue), soft cream foam lines wherever the water meets stone,
// posts or banks (read from the depth buffer, so any shore works), highlight
// streaks drifting with the flow, glints in the colour of the light (gold at
// golden hour, silver under the moon), and the sky's horizon colour at
// grazing angles so the water's colour tells the time of day. No reflections,
// no refraction.
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_lambert, specular_disabled, ambient_light_disabled;

#include "res://src/world/toon/toon_common.gdshaderinc"

global uniform vec4 sky_horizon_colour;
global uniform vec4 water_tint;  // the hour's water colour (alpha = amount), from the lighting presets

uniform sampler2D depth_texture : hint_depth_texture, filter_linear;
uniform vec3 shallow_colour : source_color = vec3(0.45, 0.76, 0.72);
uniform vec3 mid_colour : source_color = vec3(0.28, 0.58, 0.66);
uniform vec3 deep_colour : source_color = vec3(0.20, 0.40, 0.58);
uniform vec3 foam_colour : source_color = vec3(0.98, 0.96, 0.90);
// Where the bands change (metres of water seen through).
uniform float mid_depth = 0.35;
uniform float deep_depth = 0.9;
uniform float band_softness : hint_range(0.0, 0.3) = 0.06;
uniform float foam_width = 0.14;
// A second, thinner foam line a little out from the shore, breathing slowly.
uniform float foam_line_amount : hint_range(0.0, 1.0) = 0.7;
// Direction (x, z in the world) and speed of the flow; zero speed for a lake.
uniform vec2 flow_direction = vec2(1.0, 0.0);
uniform float flow_speed = 0.35;
uniform float streak_amount : hint_range(0.0, 1.0) = 0.45;
uniform float glint_amount : hint_range(0.0, 2.0) = 0.8;
// Gentle swell of the surface (metres).
uniform float swell = 0.015;
// How much the hour's water tint colours this water (the lake and sea keep more of their own blue at golden hour).
uniform float tint_strength : hint_range(0.0, 1.0) = 1.0;
uniform float sky_amount : hint_range(0.0, 1.0) = 0.35;
// At night the water settles toward a deep indigo, so lantern light reads warm on it.
uniform vec3 night_colour : source_color = vec3(0.24, 0.24, 0.32);
uniform float night_amount : hint_range(0.0, 1.0) = 0.75;
// The water's own soft fill (instead of the scene's ambient light, whose strong
// night blue would saturate it): how much of its colour shows without direct light.
uniform float fill : hint_range(0.0, 1.0) = 0.42;
uniform float shallow_alpha : hint_range(0.0, 1.0) = 0.6;
uniform float deep_alpha : hint_range(0.0, 1.0) = 0.94;

varying vec3 world_pos;
varying float glint_mask;
varying vec3 sparkle_glow;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float t = TIME * 0.6;
	VERTEX.y += (sin(world_pos.x * 0.7 + t) + sin(world_pos.z * 1.1 - t * 1.3)) * 0.5 * swell;
}

void fragment() {
	// how much water this pixel looks through: the scene behind minus the surface
	float scene_depth = texture(depth_texture, SCREEN_UV).r;
	vec4 scene_view = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, scene_depth, 1.0);
	scene_view.xyz /= scene_view.w;
	float through = max(-scene_view.z - (-VERTEX.z), 0.0);

	vec2 along = normalize(flow_direction + vec2(0.0001));
	vec2 across = vec2(-along.y, along.x);
	vec2 p = vec2(dot(world_pos.xz, along), dot(world_pos.xz, across));
	vec2 drift = vec2(TIME * flow_speed, 0.0);
	float wobble = (fbm(vec3((p - drift) * 0.9, TIME * 0.05)) - 0.5) * 0.12;

	// painted colour bands
	float d = through + wobble;
	vec3 colour = mix(shallow_colour, mid_colour, smoothstep(mid_depth - band_softness, mid_depth + band_softness, d));
	colour = mix(colour, deep_colour, smoothstep(deep_depth - band_softness, deep_depth + band_softness, d));
	colour *= painted_variation(vec3(p * 0.5, 0.0), 0.04, 1.5);

	// highlight streaks drifting with the flow (long and thin along it)
	float streak = value_noise(vec3((p - drift * 1.4) * vec2(0.45, 7.0), TIME * 0.08));
	streak *= value_noise(vec3((p - drift) * 0.25, 3.0));  // only here and there
	// more streaks when the hour tints the water: the sun's path, gold at golden hour
	streak = smoothstep(0.36 - 0.12 * water_tint.a, 0.5 - 0.1 * water_tint.a, streak) * streak_amount;
	// the hour's tint touches the water's body lightly and mostly lives in the sparkle
	colour = mix(colour, mix(colour * 1.1, water_tint.rgb, 0.5), water_tint.a * 0.6 * tint_strength);
	vec3 sparkle = mix(foam_colour, water_tint.rgb, min(water_tint.a * 1.6, 1.0));
	colour = mix(colour, sparkle, clamp(streak * (0.6 + 1.2 * water_tint.a), 0.0, 1.0));
	sparkle_glow = sparkle * streak * water_tint.a;
	glint_mask = streak;

	colour = mix(colour, night_colour, night_glow * night_amount);
	// the sky's horizon colour: a little everywhere, more at grazing angles, so the
	// water's colour tells the time of day (warm at golden hour, dark at night)
	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	colour = mix(colour, sky_horizon_colour.rgb, clamp(sky_amount * (0.15 + fresnel), 0.0, 1.0));

	// foam where the water meets anything (shore, wall, steps, posts)
	float foam_noise = (fbm(vec3(world_pos.xz * 2.2 - drift * 0.6, TIME * 0.15)) - 0.5) * 0.08;
	float foam = 1.0 - smoothstep(foam_width * 0.55, foam_width, through + foam_noise);
	float ring = foam_width * (2.1 + 0.25 * sin(TIME * 0.9));
	float line = (1.0 - smoothstep(0.0, 0.035, abs(through + foam_noise - ring))) * foam_line_amount;
	foam = max(foam, line * step(0.0, through - foam_width));
	colour = mix(colour, foam_colour, foam);

	ALBEDO = colour;
	EMISSION = colour * fill * mix(1.0, 0.7, night_glow) + sparkle_glow * 1.4;
	ALPHA = max(mix(shallow_alpha, deep_alpha, smoothstep(0.0, deep_depth, through)), foam);
}

void light() {
	// flat, painterly light: the light's colour, barely shaded by the swell
	float ndl = clamp(dot(NORMAL, LIGHT), 0.0, 1.0);
	float reach = LIGHT_IS_DIRECTIONAL ? 1.0 : ATTENUATION;
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * reach * (0.8 + 0.2 * ndl);
	// glints in the light's own colour, on the streaks facing the light
	vec3 h = normalize(LIGHT + VIEW);
	float spec = pow(clamp(dot(NORMAL, h), 0.0, 1.0), 24.0);
	DIFFUSE_LIGHT += LIGHT_COLOR * reach * spec * glint_mask * glint_amount / max(ALBEDO, vec3(0.1));
}
