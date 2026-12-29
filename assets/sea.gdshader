shader_type spatial;
// Open water: deep blue, paler toward the horizon, with broken lines of foam that drift.
render_mode diffuse_toon, specular_toon;
uniform float dark = 0.0;
varying vec3 wp;
void vertex(){ wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz; }
float w(vec2 p){ return sin(p.x*1.1+TIME*.5)*sin(p.y*.9-TIME*.4)+sin((p.x*.6+p.y)*1.7+TIME*.7)*.5+sin(p.x*2.3-p.y*1.1-TIME*.6)*.25; }
void fragment(){
	float d=length(wp.xz-CAMERA_POSITION_WORLD.xz); float n=1.-smoothstep(30.,220.,d);
	float a=w(wp.xz*.55), b=w(wp.xz*.19+7.);
	vec3 c=mix(vec3(.05,.33,.50),vec3(.10,.50,.66),smoothstep(-.8,.9,b));
	c=mix(c,vec3(.36,.66,.80),smoothstep(60.,1200.,d)*.75);
	float foam=smoothstep(.05,.0,abs(a-.55))*smoothstep(-.2,.6,b)*n;
	ALBEDO=mix(c,vec3(.86,.95,.97),foam*.55); ROUGHNESS=.55; SPECULAR=.12;
}
