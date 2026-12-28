shader_type spatial;
render_mode cull_back;
// One surface for the whole realistic street. Colour R of the vertex is built-in shade, G is cleanliness (1 clean, 0 grimy).
uniform sampler2D diff : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D nor : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D arm : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform vec3 tint : source_color = vec3(1.0);
uniform vec3 grime : source_color = vec3(0.23, 0.19, 0.14);
uniform float scale = 0.4;          // repeats per metre
uniform float bump = 1.0;
uniform float blend = 0.6;          // how far a second, turned copy hides the repeat
uniform float damp = 0.0;           // wear and polish along the middle of a street
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 uv = UV * scale;
	float big = texture(grain, wp.xz * 0.031 + wp.y * vec2(0.043, 0.027)).r;
	float mid = texture(grain, wp.xz * 0.17 + wp.y * vec2(0.13, 0.19)).g;
	vec3 c = texture(diff, uv).rgb; vec3 a = texture(arm, uv).rgb; vec3 n = texture(nor, uv).rgb;
	if (blend > 0.0) {
		vec2 u2 = uv + vec2(0.37, 0.61); float w = smoothstep(0.42, 0.58, big) * blend;
		c = mix(c, texture(diff, u2).rgb, w); a = mix(a, texture(arm, u2).rgb, w); n = mix(n, texture(nor, u2).rgb, w);
	}
	c *= tint * (0.86 + 0.28 * big) * (0.94 + 0.12 * mid);
	float dirt = clamp((1.0 - COLOR.g) * (0.55 + 0.9 * mid), 0.0, 1.0);
	c = mix(c, c * grime * 2.2, dirt * 0.75);
	float worn = damp * smoothstep(5.2, 1.0, abs(wp.x) + (big - 0.5) * 3.0);
	ALBEDO = c * mix(1.0, 0.90, worn);
	NORMAL_MAP = n; NORMAL_MAP_DEPTH = bump * (1.0 - 0.35 * worn);
	ROUGHNESS = clamp(a.g + dirt * 0.12 - worn * 0.20, 0.05, 1.0);
	METALLIC = a.b; AO = a.r * COLOR.r; AO_LIGHT_AFFECT = 0.25;
	SPECULAR = 0.45;
}
