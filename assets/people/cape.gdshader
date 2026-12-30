shader_type spatial;
render_mode cull_disabled;
// A hanging cloth that ripples more toward the hem and with speed.
uniform sampler2D diff : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D nor : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D arm : filter_linear_mipmap, repeat_enable;
uniform vec3 tint = vec3(1.0);
uniform float top = 1.478;
uniform float drop = 1.02;
instance uniform float wind = 0.2;
void vertex() {
	Z_CLIP_SCALE = .980; // over the skirt, which is drawn a little near as well (People.mat)
	float v = clamp((top - VERTEX.y) / drop, 0.0, 1.0); float a = v * v * (0.012 + 0.055 * wind); float t = TIME * (2.2 + 5.5 * wind);
	float w = sin(t - v * 5.0 + VERTEX.x * 6.0) + 0.5 * sin(t * 1.7 - v * 9.0 - VERTEX.x * 11.0);
	VERTEX.z += w * a; VERTEX.x += sin(t * 0.8 - v * 4.0) * a * 0.5; NORMAL = normalize(NORMAL + vec3(-cos(t - v * 5.0 + VERTEX.x * 6.0) * a * 6.0, 0.0, 0.0));
}
void fragment() {
	vec3 c = texture(diff, UV).rgb * tint; ALBEDO = c * COLOR.rgb; NORMAL_MAP = texture(nor, UV).rgb; ROUGHNESS = texture(arm, UV).g; BACKLIGHT = c * 0.35; SPECULAR = 0.3;
}
