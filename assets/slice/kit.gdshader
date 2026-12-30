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
uniform float wet : hint_range(0.0, 1.0) = 0.0;     // puddles and damp
uniform float vary : hint_range(0.0, 1.0) = 0.0;
uniform float rain : hint_range(0.0, 1.0) = 0.0;    // it is raining on everything that is out of doors
uniform float snow : hint_range(0.0, 1.0) = 0.0;
varying vec3 at;
varying float open_sky;
void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; open_sky = 1.0 - UV2.x;
	if (sway > 0.0) { VERTEX += vec3(sin(TIME * 1.3 + at.z * 1.7 + at.y), 0.0, cos(TIME * 1.1 + at.x * 1.9)) * sway; }
}
void fragment() {
	vec3 paint = pow(COLOR.rgb, vec3(2.2)); vec3 rel = vec3(1.0); vec3 arm = vec3(1.0, .85, 0.0); vec3 nm = vec3(0.5, 0.5, 1.0);
	if (has_scan) {
		vec3 t = texture(albedo_tex, UV).rgb; rel = clamp(mix(vec3(1.0), t / max(mean, vec3(.02)), contrast), 0.0, 2.2);
		arm = texture(arm_tex, UV).rgb; nm = texture(normal_tex, UV).rgb;
	}

	// broad, slow changes, so no wall repeats; then dirt that gathers in patches where the vertex colour says it may
	float slow = texture(noise_tex, vec2(at.x + at.z * .73, at.y * .8 + at.z * .31) * .11).r;
	float fine = texture(noise_tex, vec2(at.x - at.z, at.y + at.x * .2) * .9).r;
	float dirt = clamp((1.0 - COLOR.a) * (.45 + 1.1 * slow) + (1.0 - COLOR.a) * (fine - .5) * .6, 0.0, 1.0);
	vec3 c = paint * rel * mix(.90, 1.08, slow); c = mix(c, c * vec3(.50, .45, .37), dirt);

	float ao = mix(1.0, arm.r, .9);
	float metallic = arm.b;
	float specular = .45;

	// after rain: damp patches, and standing water where the joints and gutters lie lowest; only on ground that faces up
	if (wet > 0.0) {
		vec3 world_normal = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
		float up = smoothstep(.7, .95, world_normal.y);
		float n = texture(noise_tex, at.xz * .045).r * .65 + texture(noise_tex, at.xz * .21).g * .35;
		float low = (1.0 - arm.r) * .25 + (1.0 - COLOR.a) * .3;
		float damp = up * wet * smoothstep(.48, .66, n + low);
		float puddle = up * wet * smoothstep(.63, .68, n + low);
		c = mix(c, c * .6, damp);
		arm.g = mix(arm.g, arm.g * .6, damp);
		c = mix(c, c * .4, puddle);
		arm.g = mix(arm.g, .05, puddle);
		nm = mix(nm, vec3(.5, .5, 1.0), puddle);
		ao = mix(ao, 1.0, puddle);
		metallic = mix(metallic, 0.0, puddle);
		specular = mix(specular, .5, puddle);
	}

	// tone that drifts from metre to metre and from stone to stone, so the scan is not seen to repeat
	if (vary > 0.0) {
		float tone = texture(noise_tex, at.xz * (1.0 / 6.0)).r - 0.5;
		vec2 stone = floor(at.xz / 0.16);
		float hash = fract(sin(dot(stone, vec2(12.9898, 78.233))) * 43758.5453) - 0.5;
		c *= 1.0 + vary * (tone * .55 + hash * .16); c *= mix(vec3(1.0), vec3(1.05, 1.0, .93), clamp(tone * 4.0, -1.0, 1.0) * vary);
	}

	ALBEDO = min(c, vec3(.92));
	AO = ao; AO_LIGHT_AFFECT = .25;
	ROUGHNESS = clamp(arm.g + rough_add + dirt * .1, .08, 1.0);
	METALLIC = metallic; SPECULAR = specular;
	if (has_scan) { NORMAL_MAP = nm; NORMAL_MAP_DEPTH = relief; }
	if (rain > 0.0 || snow > 0.0) {
		float up = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y; float r = rain * open_sky; float n = texture(noise_tex, at.xz * .23).r;
		ALBEDO *= mix(1.0, .62, r * (.45 + .55 * max(up, 0.0))); ROUGHNESS = mix(ROUGHNESS, .22, r * max(up, .25) * .8);
		float s = snow * open_sky * smoothstep(.35, .75, up + (n - .5) * .5); ALBEDO = mix(ALBEDO, vec3(.86, .89, .95), s); ROUGHNESS = mix(ROUGHNESS, .85, s); METALLIC *= 1.0 - s; NORMAL_MAP_DEPTH *= 1.0 - s * .8;
	}
}
