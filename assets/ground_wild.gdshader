shader_type spatial;
// Wild ground seen up close and far off: sand with ripples and wet patches, or snow with drifts.
render_mode diffuse_toon, specular_disabled;
uniform vec3 base : source_color = vec3(.62,.55,.44);
uniform vec3 deep : source_color = vec3(.44,.40,.34);
uniform vec3 pale : source_color = vec3(.80,.72,.56);
uniform float ripple = 1.0;
varying vec3 wp;
float h(vec2 p){ return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453); }
float n(vec2 p){ vec2 i=floor(p), f=fract(p); f=f*f*(3.-2.*f); return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y); }
void vertex(){ wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz; }
void fragment(){
	vec2 p=wp.xz; float d=length(p-CAMERA_POSITION_WORLD.xz); float big=n(p*.055)*.65+n(p*.17)*.35; float fine=n(p*.9);
	float r=sin(p.y*5.2+n(p*.35)*9.+p.x*.5)*.5+.5; r=smoothstep(.55,.95,r)*(1.-smoothstep(12.,46.,d))*ripple*smoothstep(.35,.6,n(p*.11+3.));
	vec3 c=mix(deep,base,smoothstep(.30,.52,big)); c=mix(c,pale,smoothstep(.58,.74,big)*.7); c*=.95+fine*.10; ALBEDO=mix(c,pale,r*.45); ROUGHNESS=1.;
}
