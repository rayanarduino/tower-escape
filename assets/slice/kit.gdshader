shader_type spatial;
// One scan, painted. The scan gives grain, relief and shine; the vertex colour gives the town's own paint, and in its alpha how clean the spot is.
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D arm_tex : filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white; // r shade in the cracks, g roughness, b metal
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable, hint_default_white;
uniform vec3 mean : source_color = vec3(1.0);   // average colour of the scan, divided out so the paint keeps its own
uniform float contrast = 1.0;                  // how strongly the scan shows through the paint
uniform float relief = 1.0;
uniform float rough_add = 0.0;
uniform bool has_scan = true;
uniform float sway = 0.0;                      // cloth and leaves move a little in the wind
varying vec3 at;
void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (sway > 0.0) { VERTEX += vec3(sin(TIME * 1.3 + at.z * 1.7 + at.y), 0.0, cos(TIME * 1.1 + at.x * 1.9)) * sway; }
}
void fragment() {
	vec3 paint = pow(COLOR.rgb, vec3(2.2)); vec3 rel = vec3(1.0); vec3 arm = vec3(1.0, .85, 0.0);
	if (has_scan) {
		vec3 t = texture(albedo_tex, UV).rgb; rel = clamp(mix(vec3(1.0), t / max(mean, vec3(.02)), contrast), 0.0, 2.2);
		arm = texture(arm_tex, UV).rgb; NORMAL_MAP = texture(normal_tex, UV).rgb; NORMAL_MAP_DEPTH = relief;
	}
	// broad, slow changes, so no wall repeats; then dirt that gathers in patches where the vertex colour says it may
	float slow = texture(noise_tex, vec2(at.x + at.z * .73, at.y * .8 + at.z * .31) * .11).r; float fine = texture(noise_tex, vec2(at.x - at.z, at.y + at.x * .2) * .9).r;
	float dirt = clamp((1.0 - COLOR.a) * (.45 + 1.1 * slow) + (1.0 - COLOR.a) * (fine - .5) * .6, 0.0, 1.0);
	vec3 c = paint * rel * mix(.90, 1.08, slow); c = mix(c, c * vec3(.50, .45, .37), dirt);
	ALBEDO = min(c, vec3(.92)); AO = mix(1.0, arm.r, .9); AO_LIGHT_AFFECT = .25; ROUGHNESS = clamp(arm.g + rough_add + dirt * .1, .08, 1.0); METALLIC = arm.b; SPECULAR = .45;
}
