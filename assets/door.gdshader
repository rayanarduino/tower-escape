shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
void fragment(){
	vec2 p = UV - vec2(.5,.62); float arch = UV.y > .378 ? step(abs(p.x),.49) : step(length((UV-vec2(.5,.378))*vec2(2.6,3.7)),1.28);
	float g = exp(-length(p*vec2(1.3,1.))*3.4); float w = .85+.15*sin(TIME*.7+UV.y*9.+sin(UV.x*7.+TIME*.4)*2.);
	ALBEDO = mix(vec3(.10,.045,.02), vec3(1.5,.86,.42), g*w); ALPHA = arch; ALPHA_SCISSOR_THRESHOLD = .5;
}
