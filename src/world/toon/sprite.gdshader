// Painted characters in the 3D world (art bible "Characters"): upright sprites
// that turn to face the camera around their vertical axis, so a camera turn
// never shows a flat edge. Shown as painted, tinted by the light of the hour.
// Spirits: a soft glow, a little see-through, floating (vfx.md "Spirits").
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_opaque, shadows_disabled;

global uniform vec4 character_tint;
global uniform float night_glow;

uniform sampler2D picture : source_color, filter_linear_mipmap, repeat_disable;
uniform bool spirit = false;
// 0 = always shown; 1 = day only (fades out at night); 2 = night only.
uniform int shown_when = 0;
uniform vec3 glow_colour : source_color = vec3(0.62, 0.80, 1.0);
uniform float float_height = 0.0;

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], vec4(0.0, 1.0, 0.0, 0.0),
		vec4(normalize(cross(INV_VIEW_MATRIX[0].xyz, vec3(0.0, 1.0, 0.0))), 0.0), MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0),
		vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0), vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0), vec4(0.0, 0.0, 0.0, 1.0));
	if (spirit) {
		VERTEX.y += float_height + sin(TIME * 1.6) * 0.06;
	}
	MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
}

void fragment() {
	vec4 c = texture(picture, UV);
	float shown = 1.0;
	if (shown_when == 1) {
		shown = 1.0 - smoothstep(0.3, 0.7, night_glow);
	} else if (shown_when == 2) {
		shown = smoothstep(0.3, 0.7, night_glow);
	}
	float a = c.a * shown;
	if (spirit) {
		a *= 0.88;
	}
	if (a < 0.5) {
		discard;
	}
	vec3 colour = c.rgb * character_tint.rgb;
	if (spirit) {
		colour = mix(colour, c.rgb, 0.6) + glow_colour * 0.18;
	}
	ALBEDO = colour;
}
