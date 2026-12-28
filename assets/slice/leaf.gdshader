shader_type spatial;
// Leaves, petals and bunting: thin, two-sided, lit through from behind, never quite still.
render_mode cull_disabled;
uniform float sway = .01;
varying vec3 at;
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; VERTEX += vec3(sin(TIME * 1.7 + at.z * 2.3 + at.y * 3.0), .3 * sin(TIME * 2.3 + at.x * 4.0), cos(TIME * 1.4 + at.x * 2.1)) * sway * (1.0 - COLOR.a); }
void fragment() {
	vec3 c = pow(COLOR.rgb, vec3(2.2)); if (!FRONT_FACING) { NORMAL = -NORMAL; }
	ALBEDO = c; ROUGHNESS = .7; SPECULAR = .3; BACKLIGHT = c * .45;
}
