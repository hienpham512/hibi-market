// The soft style (D115, docs/art-bible.md "The soft style"): the world's solid surfaces in Godot's own light (soft
// Burley diffuse, a little specular, real cast shadows, SSAO and bounce light from the environment) instead of the
// toon ramp. Each material family lays a detail map over its painted colour (tile courses, plaster mottling, wood
// grain, cobbles, straw fibres) with a matching normal map, projected from three sides in the model's own space (no
// UVs needed; a placed building keeps its pattern when turned). Bottoms darken a little where dust and damp gather.
// Lit parts (lantern paper, shoji) glow at night with the global night glow.
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

global uniform float night_glow;
#include "res://src/world/toon/weather_cover.gdshaderinc"

uniform vec4 albedo : source_color = vec4(0.8, 0.6, 0.4, 1.0);
// D956: a model's parts of one family joined into one mesh, each part's colour in its vertices (linear), albedo white
uniform bool use_vertex_colour = false;
uniform float snow_take = 1.0;  // (D212: how much snow it holds: plants a dusting)
uniform sampler2D detail_map : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D detail_normal : hint_normal, filter_linear_mipmap, repeat_enable;
// How many metres one repeat of the detail covers, and how strongly it shows.
uniform float detail_size = 1.5;
uniform float detail_strength : hint_range(0.0, 1.0) = 1.0;
uniform float bump_strength : hint_range(0.0, 2.0) = 1.0;
uniform float roughness_value : hint_range(0.0, 1.0) = 0.85;
uniform float specular_value : hint_range(0.0, 1.0) = 0.3;
// A slow large tint variation over the surface (weathering), +-.
uniform float macro_amount : hint_range(0.0, 0.3) = 0.08;
// Dust at the foot: darkening under this height (metres, model space).
uniform float foot_height = 0.35;
uniform float foot_amount : hint_range(0.0, 0.5) = 0.18;
// Lit at night: the colour it glows with (lantern paper, shoji, the warm back of a shop).
uniform float glow_amount : hint_range(0.0, 4.0) = 0.0;
uniform vec3 glow_colour : source_color = vec3(1.0, 0.72, 0.42);

varying vec3 object_pos;
varying vec3 object_normal;

void vertex() {
	object_pos = VERTEX;
	object_normal = NORMAL;
}

float hash(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float value_noise(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void fragment() {
	vec3 n = normalize(object_normal);
	vec3 w = pow(abs(n), vec3(4.0));
	w /= (w.x + w.y + w.z);
	vec3 p = object_pos / detail_size;
	vec2 uv_x = p.zy;
	vec2 uv_y = p.xz;
	vec2 uv_z = p.xy;
	float d = texture(detail_map, uv_x).r * w.x + texture(detail_map, uv_y).r * w.y + texture(detail_map, uv_z).r * w.z;
	vec3 base = albedo.rgb * (use_vertex_colour ? COLOR.rgb : vec3(1.0)) * mix(1.0, d * 2.0, detail_strength);
	base *= 1.0 + (value_noise(object_pos * 0.7) - 0.5) * 2.0 * macro_amount;
	base *= 1.0 - foot_amount * (1.0 - smoothstep(0.0, foot_height, object_pos.y));
	// triplanar normal map (whiteout blend), then into view space
	vec3 tx = texture(detail_normal, uv_x).xyz * 2.0 - 1.0;
	vec3 ty = texture(detail_normal, uv_y).xyz * 2.0 - 1.0;
	vec3 tz = texture(detail_normal, uv_z).xyz * 2.0 - 1.0;
	tx.xy *= bump_strength;
	ty.xy *= bump_strength;
	tz.xy *= bump_strength;
	tx = vec3(tx.xy + n.zy, abs(tx.z) * n.x);
	ty = vec3(ty.xy + n.xz, abs(ty.z) * n.y);
	tz = vec3(tz.xy + n.xy, abs(tz.z) * n.z);
	vec3 bumped = normalize(tx.zyx * w.x + ty.xzy * w.y + tz.xyz * w.z);
	NORMAL = normalize((VIEW_MATRIX * (MODEL_MATRIX * vec4(bumped, 0.0))).xyz);
	vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (snow_take > 0.0) {  // (D212: the weather on it; D1336: none at all on what takes no snow, as in toon)
		base = snow_on_part(wet_on(base, wp), wn, wp, snow_take);
	}
	ALBEDO = base;
	ROUGHNESS = snow_take > 0.0 ? wet_roughness(roughness_value, wn, wp) : roughness_value;
	SPECULAR = specular_value;
	EMISSION = mix(base, glow_colour, 0.5) * glow_amount * night_glow;
}
