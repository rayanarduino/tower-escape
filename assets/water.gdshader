shader_type spatial;
render_mode diffuse_toon, specular_toon;
varying vec3 wp;
void vertex(){ wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz; }
float w(vec2 p){ return sin(p.x*1.7+TIME*.9)*sin(p.y*1.3-TIME*.7)+sin((p.x+p.y)*2.9+TIME*1.3)*.5; }
void fragment(){
	float a=w(wp.xz*.8); float f=pow(1.-max(dot(NORMAL,VIEW),0.),2.);
	ALBEDO=mix(vec3(.10,.42,.66),vec3(.50,.80,.96),f*.8+smoothstep(.9,1.2,a)*.6); ROUGHNESS=.25; SPECULAR=.4;
}
