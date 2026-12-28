shader_type spatial;
render_mode cull_disabled, depth_prepass_alpha;
uniform sampler2D diff : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 tint : source_color = vec3(1.0);
uniform float sway = 0.05;
varying vec3 wp;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float t = TIME; float k = COLOR.b * sway;
	VERTEX.x += sin(t * 1.3 + wp.x * 0.7 + wp.y) * k + sin(t * 3.7 + wp.z * 3.1 + wp.x * 2.0) * k * 0.35;
	VERTEX.z += cos(t * 1.1 + wp.z * 0.8) * k * 0.7;
}
void fragment() {
	vec4 c = texture(diff, UV); ALPHA = c.a; ALPHA_SCISSOR_THRESHOLD = 0.42;
	ALBEDO = c.rgb * tint * (0.55 + 0.6 * COLOR.r); ROUGHNESS = 0.62; SPECULAR = 0.3; AO = COLOR.r; AO_LIGHT_AFFECT = 0.3;
	BACKLIGHT = c.rgb * tint * vec3(0.55, 0.6, 0.25);
	if (!FRONT_FACING) NORMAL = -NORMAL;
}
