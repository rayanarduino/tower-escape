shader_type spatial;
render_mode diffuse_toon, specular_disabled;
// The painted city: vertex colours, two-step light. Panes and lamps carry a number in alpha and light up after dark; rain darkens, snow settles on whatever faces the sky.
uniform float dark : hint_range(0, 1) = 0.0;
uniform float late : hint_range(0, 1) = 0.0;
uniform float wet : hint_range(0, 1) = 0.0;
uniform float snow : hint_range(0, 1) = 0.0;
uniform vec4 room[12];      // buildings that can be entered: middle x and z, half width, half depth
uniform vec4 turn[12];      // sine and cosine of their turn, ceiling height, unused
uniform int rooms = 0;
uniform float under = -1000.0; // below this there is no weather: a mine
varying vec3 up_out;        // how far the surface faces up, whether it is under the sky, height
vec3 lin(vec3 c) { return mix(pow((c + vec3(.055)) * (1.0 / 1.055), vec3(2.4)), c * (1.0 / 12.92), lessThan(c, vec3(.04045))); }
void vertex() {
	if (!OUTPUT_IS_SRGB) COLOR.rgb = lin(COLOR.rgb);
	up_out = vec3(0.0);
	if (wet + snow > .001) {
		vec3 p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; up_out.x = normalize(MODEL_NORMAL_MATRIX * NORMAL).y; up_out.y = step(under, p.y);
		for (int i = 0; i < rooms; i++) {
			vec2 d = p.xz - room[i].xy; vec2 q = vec2(d.x * turn[i].y - d.y * turn[i].x, d.x * turn[i].x + d.y * turn[i].y);
			if (abs(q.x) < room[i].z && abs(q.y) < room[i].w && p.y < turn[i].z) up_out.y = 0.0;
		}
	}
}
void fragment() {
	vec3 c = COLOR.rgb; ROUGHNESS = .9; float open = up_out.y;
	c *= 1.0 - .30 * wet * open;
	c = mix(c, vec3(.86, .91, 1.0), snow * open * smoothstep(.35, .75, up_out.x));
	if (COLOR.a < .95) {
		float id = clamp((COLOR.a - .1) / .8, 0.0, 1.0); float on = smoothstep(.0, .06, dark - mix(.22, .85, id)) * (1.0 - step(.02, id) * step(id, late * .82));
		c = mix(c, vec3(.75, .42, .16), on); EMISSION = mix(vec3(1.0, .60, .24), vec3(1.0, .74, .42), fract(id * 7.0)) * on * (id < .02 ? 2.6 : 1.15);
	}
	ALBEDO = c;
}
