// The world's forests in the soft style (D118): each tree a trunk and a crown of painted leaf cards (the same leaf
// masses as the trees in town), coloured by the tree's own green, lighter toward the top, in a soft wrapped light.
// UV2.x: 0 at the foot .. 1 at the top; UV2.y: 1 on a leaf card, 0 on the trunk.
shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_disabled;

#include "res://src/world/toon/toon_common.gdshaderinc"

uniform sampler2D leaves : source_color, filter_linear_mipmap, repeat_disable;
uniform vec3 trunk_colour : source_color = vec3(0.34, 0.26, 0.21);

varying vec3 tint;
varying float crown;
varying float leaf;

void vertex() {
	tint = COLOR.rgb;
	crown = UV2.x;
	leaf = UV2.y;
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.x += sin(TIME * 0.9 + world.x * 0.15 + world.z * 0.11) * 0.06 * wind_strength * crown * crown;
}

void fragment() {
	if (leaf > 0.5) {
		vec4 t = texture(leaves, UV);
		if (t.a < 0.5) {
			discard;
		}
		ALBEDO = tint * t.rgb * (0.62 + 0.5 * crown);
		// (soft round crowns: the cards' normals lean toward the sky)
		NORMAL = normalize(mix(NORMAL * (FRONT_FACING ? 1.0 : -1.0), (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz, 0.55));
	} else {
		ALBEDO = trunk_colour;
	}
}

void light() {
	float wrap = clamp((dot(NORMAL, LIGHT) + 0.6) / 1.6, 0.0, 1.0);
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * wrap * mix(1.0, ATTENUATION, 0.7);
}
