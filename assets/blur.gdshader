shader_type canvas_item;
// Softens and cools whatever is behind a menu, so text always sits on something quiet.
uniform sampler2D scr : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform float dim : hint_range(0, 1) = .5;
uniform vec4 tint : source_color = vec4(.03, .028, .025, 1);
void fragment() {
	vec3 c = vec3(0); vec2 px = SCREEN_PIXEL_SIZE * 5.0;
	for (int i = -1; i <= 1; i++) for (int j = -1; j <= 1; j++) c += textureLod(scr, SCREEN_UV + vec2(float(i), float(j)) * px, 2.6).rgb;
	COLOR = vec4(mix(c / 9.0, tint.rgb, dim), 1.0);
}
