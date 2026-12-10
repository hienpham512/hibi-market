shader_type spatial;
// The look of whatever the mouse is over that can be clicked. D214 (the owner: "I don't like the new hovering effect;
// it should keep the original colour and shadow of the object and just make it a bit brighter"): this pass reads what
// is already drawn there (the object, lit and shadowed) and adds a share of it back, so every colour, shade and shadow
// stays as it is, only a touch brighter. No outline, no tint, no light of its own.
render_mode unshaded, blend_add, depth_draw_never, cull_back, fog_disabled, shadows_disabled;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear;
uniform float brighten = 0.35;  // (about 12% brighter on screen, after the tone mapping)

void fragment() {
	ALBEDO = textureLod(screen_tex, SCREEN_UV, 0.0).rgb * brighten;
}
