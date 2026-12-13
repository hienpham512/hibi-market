// HIBI Market's toon shader (docs/art-bible.md, "Shading"): Hibi Town's way-A
// look in real time. Values follow its Blender kit (tools/art_pass_3/blender/
// toon_kit.py): a soft ramp of three smooth steps, a lit side at 1.12x the
// painted colour, coloured shadows (warm plum on objects, cool in the landscape),
// painted colour variation and wood grain, a soft darkening at the rim.
// No specular, nothing glossy.
shader_type spatial;
#include "res://src/world/toon/weather_cover.gdshaderinc"
render_mode diffuse_lambert, specular_disabled;

#include "res://src/world/toon/toon_common.gdshaderinc"

uniform vec4 albedo : source_color = vec4(0.8, 0.6, 0.4, 1.0);
uniform sampler2D albedo_texture : source_color, filter_linear_mipmap, repeat_disable;
uniform bool use_texture = false;
// Cards: cut out where the painting is empty; never culled (seen from both sides).
uniform float alpha_cut : hint_range(0.0, 1.0) = 0.0;
// Painted variation (soft noise in the colour, never in the shape): +-6 %.
uniform float noise_amount : hint_range(0.0, 0.3) = 0.06;
uniform float noise_scale = 6.0;
// Wood grain bands (0 = none), along the model's X.
uniform float grain_amount : hint_range(0.0, 0.4) = 0.0;
// Darkening toward a warm brown at the silhouette (shading, not a line).
uniform float rim_amount : hint_range(0.0, 0.5) = 0.10;
// The tint the shaded side leans toward (objects: warm plum; landscape: cool).
uniform vec3 shadow_tint : source_color = vec3(0.42, 0.26, 0.30);
// Lit at night (lantern paper, window panes): emission scaled by the global night glow.
uniform float glow_amount : hint_range(0.0, 4.0) = 0.0;
// A painted fabric pattern laid over the colour (kimono flowers): tileable, with
// alpha, projected from three sides in the model's own space (no UVs needed).
uniform sampler2D pattern_texture : source_color, filter_linear_mipmap, repeat_enable;
uniform bool use_pattern = false;
uniform float pattern_scale = 1.0;
// Characters (D40): a softer, painted light instead of the three crisp steps.
// softness blends the stepped ramp toward a gentle wrap; glow is the warm light
// where skin turns from light to shadow; sheen a soft light on the edges facing
// the light; brush a hand-painted stroke variation in the colour.
uniform float softness : hint_range(0.0, 1.0) = 0.0;
uniform vec3 glow_tint : source_color = vec3(1.0, 0.56, 0.46);
uniform float glow_band : hint_range(0.0, 1.0) = 0.0;
uniform float sheen_amount : hint_range(0.0, 1.0) = 0.0;
uniform float brush_amount : hint_range(0.0, 0.4) = 0.0;
// Hair (D41): soft strand lines along the locks (UV.x runs across them) and a broken highlight ring where the
// light catches the top of the head, as animated hair is painted.
uniform float strand_amount : hint_range(0.0, 0.4) = 0.0;
uniform float strand_count = 40.0;
uniform float ring_amount : hint_range(0.0, 1.0) = 0.0;
// Gentle wind sway for leaves and crops (0 = none), scaled by the global wind.
// How much of the sun's cast shadows a surface takes (1 = all). The Tripo characters take less: their own hair cast
// hard angular shadows on their faces that read as dirt (the owner, 7 Dec: "something scratches the face").
uniform float received_shadow : hint_range(0.0, 1.0) = 1.0;
uniform float sway_amount : hint_range(0.0, 0.2) = 0.0;
uniform float snow_take = 1.0;  // (D212: how much snow it holds: plants a dusting)
// Spirits (docs/vfx.md "Spirits"; SpiritEffects sets these on the spirit's own material copies). spirit_glow: a soft
// glow, strongest at the silhouette, scaled by the night glow (black = none). spirit_tint: multiplies the colour (frost's
// cool tint; white = none). opacity: only read by the translucent variant (SpiritEffects defines SPIRIT_TRANSLUCENT).
uniform vec3 spirit_glow : source_color = vec3(0.0);
uniform vec3 spirit_tint : source_color = vec3(1.0);
uniform float opacity : hint_range(0.0, 1.0) = 1.0;
// The trees' leaf cards (D95): the colour is multiplied by the model's vertex colours (the crown's sun-to-shade
// gradient), and a card turns to face the camera: its four corners sit at its centre, UV2 holds each corner's offset.
uniform bool use_vertex_colour = false;
uniform bool billboard_cards = false;

varying vec3 object_pos;
varying vec3 world_pos;
varying vec3 object_normal;
// D457 (the owner 13 Dec: "laggy with a lot of decorations"): on leaf cards and crowns (dense in vertices, drawn
// over and over where leaves overlap) the painted variation is worked out per vertex, not per pixel: the same soft
// look, a fraction of the cost (its 3 noises were 24 hashes a pixel).
varying float leaf_variation;

void vertex() {
	if (billboard_cards) {
		mat3 inv = inverse(mat3(MODELVIEW_MATRIX));
		// (and a little toward the camera, by its size, so a card lies over the clump's body rather than through it)
		VERTEX += normalize(inv[0]) * UV2.x + normalize(inv[1]) * UV2.y + normalize(inv[2]) * length(UV2) * 0.55;
	}
	object_pos = VERTEX;
	object_normal = NORMAL;
	leaf_variation = 1.0;
	if (noise_amount > 0.0 && (alpha_cut > 0.0 || use_vertex_colour)) {
		leaf_variation = painted_variation(VERTEX, noise_amount, noise_scale).x;
	}
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (sway_amount > 0.0) {
		VERTEX += wind_offset(world_pos, max(VERTEX.y, 0.0), TIME) * sway_amount;
	}
}

void fragment() {
	vec4 colour = albedo;
	if (use_texture) {
		colour *= texture(albedo_texture, UV);
	}
	if (alpha_cut > 0.0 && colour.a < alpha_cut) {
		discard;
	}
	vec3 base = colour.rgb;
	if (use_vertex_colour) {
		base *= COLOR.rgb;
	}
	if (use_pattern) {
		vec3 w = pow(abs(normalize(object_normal)), vec3(4.0));
		w /= (w.x + w.y + w.z);
		vec3 p = object_pos * pattern_scale;
		vec4 pat = texture(pattern_texture, p.zy) * w.x + texture(pattern_texture, p.xz) * w.y + texture(pattern_texture, p.xy) * w.z;
		base = mix(base, pat.rgb, pat.a);
	}
	if (noise_amount > 0.0) {
		base *= (alpha_cut > 0.0 || use_vertex_colour) ? vec3(leaf_variation) : painted_variation(object_pos, noise_amount, noise_scale);
	}
	if (strand_amount > 0.0) {
		float across = UV.x * strand_count;
		float line = 1.0 - smoothstep(0.0, 0.18, abs(fract(across) - 0.5) - 0.32);
		base *= 1.0 - line * strand_amount * (0.6 + 0.4 * value_noise(vec3(across, UV.y * 3.0, 0.0)));
		vec3 world_n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
		float ring = smoothstep(0.42, 0.55, world_n.y) * (1.0 - smoothstep(0.66, 0.8, world_n.y));
		ring *= smoothstep(0.35, 0.65, value_noise(vec3(UV.x * strand_count * 0.35, 0.0, 1.0)));
		base = mix(base, base * 1.35 + vec3(0.08), ring * ring_amount);
	}
	if (brush_amount > 0.0) {
		// long soft strokes, as if laid with a flat brush
		float stroke = value_noise(object_pos * vec3(22.0, 5.0, 22.0)) * 0.6 + value_noise(object_pos * vec3(7.0, 30.0, 7.0)) * 0.4;
		base *= 1.0 + (stroke - 0.5) * brush_amount;
	}
	if (grain_amount > 0.0) {
		base *= wood_grain(object_pos, grain_amount);
	}
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	base = mix(base, RIM_COLOUR, rim_amount * 3.0 * pow(1.0 - facing, 3.0));
	base *= spirit_tint;
	vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	if (snow_take > 0.0) {  // (D212: the weather on it; never on characters or icons)
		base = snow_on_part(wet_on(base, world_pos), wn, world_pos, sway_amount > 0.0 ? min(snow_take, 0.35) : snow_take);
	}
	ALBEDO = base;
	EMISSION = base * glow_amount * night_glow;
	EMISSION += spirit_glow * (0.25 + 0.75 * pow(1.0 - facing, 2.0)) * night_glow;
#ifdef SPIRIT_TRANSLUCENT
	ALPHA = opacity;
#endif
}

void light() {
	float att = LIGHT_IS_DIRECTIONAL ? mix(1.0, ATTENUATION, received_shadow) : ATTENUATION;
	if (softness <= 0.0) {
		DIFFUSE_LIGHT += toon_light(NORMAL, LIGHT, LIGHT_COLOR, att, LIGHT_IS_DIRECTIONAL, shadow_tint);
	} else {
		float ndl = dot(NORMAL, LIGHT);
		float stepped = toon_ramp(clamp(ndl, 0.0, 1.0) * att);
		float wrap = smoothstep(0.0, 1.0, clamp((ndl + 0.4) / 1.4, 0.0, 1.0)) * mix(1.0, att, 0.8);
		float r = mix(stepped, wrap, softness);
		vec3 lit = LIGHT_COLOR / PI * r * 1.1;
		if (LIGHT_IS_DIRECTIONAL) {
			lit += LIGHT_COLOR / PI * (1.0 - r) * shadow_tint * shadow_fill;
		}
		float band = exp(-pow((ndl - 0.08) / 0.24, 2.0));
		lit += LIGHT_COLOR / PI * glow_tint * band * glow_band * mix(1.0, att, 0.5);
		float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0) * clamp(ndl + 0.3, 0.0, 1.0);
		lit += LIGHT_COLOR / PI * edge * sheen_amount * att;
		DIFFUSE_LIGHT += lit;
	}
}
