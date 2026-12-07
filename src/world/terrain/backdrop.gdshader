// Far mountain ranges (WorldBackdrop): painted layers that fade into the distance (the depth fog does the rest),
// darker at their feet, a soft lit side, snow on the tallest peaks.
shader_type spatial;
render_mode unshaded, cull_disabled;

uniform vec3 foot : source_color = vec3(0.30, 0.42, 0.46);
uniform vec3 top : source_color = vec3(0.50, 0.62, 0.70);
uniform vec3 snow : source_color = vec3(0.94, 0.95, 0.97);
uniform float snow_line = 0.86;
uniform float lit = 0.12;

varying float height01;
varying vec3 world_normal;

void vertex() {
	height01 = UV.y;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 colour = mix(foot, top, smoothstep(0.0, 0.8, height01));
	colour *= 1.0 + lit * clamp(dot(world_normal, normalize(vec3(-0.5, 0.6, 0.4))), -1.0, 1.0);
	colour = mix(colour, snow, smoothstep(snow_line, snow_line + 0.05, height01));
	ALBEDO = colour;
}
