shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// The way in: slow rings of light falling toward the middle.
// whole-number hash: identical on every graphics card, so the noise never tears along cell edges
float h(vec2 p){ uvec2 q=uvec2(ivec2(floor(p))+ivec2(32768)); uint x=q.x*1597334677u^q.y*3812015801u; x^=x>>15u; x*=2246822519u; x^=x>>13u; return float(x&0xffffffu)/16777215.0; }
float n(vec2 p){ vec2 i=floor(p),f=fract(p); f=f*f*(3.-2.*f); return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y); }
void fragment(){
	vec2 p=(UV-vec2(.5,.55))*vec2(1.,1.35); float r=length(p); float a=atan(p.y,p.x);
	float s=n(vec2(a*1.6+r*7.-TIME*.35,r*9.+TIME*.8)); float s2=n(vec2(a*3.2-r*11.+TIME*.5,r*5.-TIME*1.1));
	vec3 c=mix(vec3(.02,.09,.30),vec3(.16,.52,1.),smoothstep(.25,.8,s)); c=mix(c,vec3(.75,.95,1.),smoothstep(.62,.95,s*s2*2.)); c+=vec3(.5,.8,1.)*smoothstep(.22,.0,r)*.9;
	ALBEDO=c*1.25;
}
