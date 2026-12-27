shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec3 tint : source_color = vec3(.6,.7,1.);
uniform float strength = .040;
// slow streaks, as if something high up keeps crossing the light
void fragment(){
	float edge = pow(abs(dot(normalize(NORMAL), normalize(VIEW))), 2.6);
	float fall = pow(1.0 - UV.y, .75) * smoothstep(0., .05, UV.y);
	float a = UV.x * 6.28318;
	float streak = .72 + .16 * sin(a * 5.0 + TIME * .11) + .12 * sin(a * 11.0 - TIME * .17);
	ALBEDO = tint * strength * edge * fall * streak * 1.7;
}
