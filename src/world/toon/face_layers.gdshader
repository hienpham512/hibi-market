// The layered painted face (docs/asset-pipeline.md 6.3) for the Tripo cast: one face card, its layers stacked
// from one atlas (tools/paint/paint_cards.py face_layers_cast; 4 x 4 cells, each a whole face frame): blush,
// nose, open eyes (the eye whites, the iris sliding toward `look` inside them, the lash line over it) or a closed /
// happy / sleepy eye line, brows (moving up and down), and a mouth. The owner's reference style (6 Dec). `expression` uses MarketCharacter's FaceExpression order, so blinking and
// expressions work exactly as with the one-picture atlases (face.gdshader). Lit like face.gdshader: the scene's
// light colour, never the shadow band, never shadowed.
shader_type spatial;
render_mode blend_mix, depth_draw_never, diffuse_lambert, specular_disabled, shadows_disabled;

uniform sampler2D atlas : source_color, filter_linear_mipmap, repeat_disable;
// How far the pupils slide at look = (+-1, +-1), in face widths.
uniform float look_reach = 0.035;
uniform float alpha_cut : hint_range(0.0, 1.0) = 0.02;
// How far the card is drawn toward the camera, in metres: the head's low-poly surface poked through the card between
// its grid points and cut the eyes into scratches (the owner, 7 Dec). Small enough that a fringe in front still hides it.
uniform float face_lift = 0.012;
instance uniform int expression = 0;
instance uniform vec2 look = vec2(0.0);

const vec2 GRID = vec2(4.0, 4.0);
// atlas cells (FACE_LAYERS in paint_cards.py)
const int EYE_WHITE = 0;
const int IRIS = 1;
const int EYES_CLOSED = 2;
const int EYES_HAPPY = 3;
const int BROWS = 4;
const int MOUTH_REST = 5;
const int MOUTH_OPEN = 6;
const int MOUTH_O = 7;
const int MOUTH_WAVY = 8;
const int BLUSH = 9;
const int NOSE = 10;
const int EYES_SLEEPY = 11;
const int EYE_LID = 12;
const int MOUTH_SMILE = 13;
// Where hair lies over the face seen from the front (white = the face shows), written by
// tools/blender/cast_character.py; an empty cell (alpha 0) means no mask.
const int FRINGE_MASK = 15;
// An opaque corner in cell 14 marks a one-eyed face (Ichi, Karakasa: tools/paint/paint_cards.py "eyes": 1): its iris
// scales about the middle of the face, where the painter puts the eye.
const int ONE_EYE_FLAG = 14;
const vec2 ONE_EYE_CENTRE = vec2(0.5, 0.47);

vec4 cell(int index, vec2 uv) {
	if (uv.x < 0.0 || uv.x > 1.0 || uv.y < 0.0 || uv.y > 1.0) {
		return vec4(0.0);
	}
	vec2 at = vec2(float(index % 4), float(index / 4));
	return texture(atlas, (uv + at) / GRID);
}

vec4 over(vec4 below, vec4 above) {
	float a = above.a + below.a * (1.0 - above.a);
	vec3 rgb = a > 0.0 ? (above.rgb * above.a + below.rgb * below.a * (1.0 - above.a)) / a : vec3(0.0);
	return vec4(rgb, a);
}

void vertex() {
	vec4 view = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	view.xyz += normalize(-view.xyz) * face_lift;
	POSITION = PROJECTION_MATRIX * view;
}

void fragment() {
	// per expression (NEUTRAL, BLINK, HAPPY, SURPRISED, SLEEPY, WORRIED, TALKING_A, TALKING_B)
	int e = clamp(expression, 0, 7);
	int eyes[8] = {IRIS, EYES_CLOSED, EYES_HAPPY, IRIS, EYES_SLEEPY, IRIS, IRIS, IRIS};
	int mouths[8] = {MOUTH_REST, MOUTH_REST, MOUTH_SMILE, MOUTH_O, MOUTH_REST, MOUTH_WAVY, MOUTH_OPEN, MOUTH_O};
	float brow_lift[8] = {0.0, 0.0, 0.015, 0.04, -0.012, 0.025, 0.0, 0.0};
	float blush[8] = {0.6, 0.6, 1.0, 0.7, 0.5, 0.4, 0.6, 0.6};
	float iris_size[8] = {1.0, 1.0, 1.0, 0.88, 1.0, 0.95, 1.0, 1.0};

	// the hair mask hides what lies under hair (blush, nose, brows), never the eyes or the mouth (the owner, 7 Dec: "just
	// build the eyes", "a mouth under the beard"; the eyes are placed under the hairline: cast_character.py lay_face)
	vec4 mask = cell(FRINGE_MASK, UV);
	float hair = mask.a > 0.5 ? mask.r : 1.0;
	vec4 c = cell(BLUSH, UV);
	c.a *= blush[e] * hair;
	vec4 nose = cell(NOSE, UV);
	nose.a *= hair;
	c = over(c, nose);
	if (eyes[e] == IRIS) {
		// the whites, the iris slid toward `look` (smaller when surprised) inside them, the lash line on top
		vec4 white = cell(EYE_WHITE, UV);
		c = over(c, white);
		bool one_eye = cell(ONE_EYE_FLAG, vec2(0.02)).a > 0.5;
		// D195: an opaque top-right corner of cell 14 marks a Hana-style face (paint_cards HANA ex: eyes wider apart)
		float eye_x = cell(ONE_EYE_FLAG, vec2(0.98, 0.02)).a > 0.5 ? 0.265 : 0.31;
		vec2 eye_centre = one_eye ? ONE_EYE_CENTRE : vec2(UV.x < 0.5 ? eye_x : 1.0 - eye_x, 0.5);
		vec2 uv = eye_centre + (UV - eye_centre) / iris_size[e] - look * look_reach;
		vec4 iris = cell(IRIS, uv);
		iris.a *= white.a;
		c = over(c, iris);
		c = over(c, cell(EYE_LID, UV));
	} else {
		c = over(c, cell(eyes[e], UV));
	}
	vec4 brows = cell(BROWS, UV + vec2(0.0, brow_lift[e]));
	brows.a *= hair;
	c = over(c, brows);
	c = over(c, cell(mouths[e], UV));  // (never hidden either: on a beard it shows under the moustache)
	if (c.a < alpha_cut) {
		discard;
	}
	ALBEDO = c.rgb;
	ALPHA = c.a;
}

void light() {
	float reach = LIGHT_IS_DIRECTIONAL ? 1.0 : ATTENUATION;
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * reach;
}
