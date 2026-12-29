shader_type sky;
// Clear blue, heaped white cloud, sunlit haze at the rim. Still, so the light only has to be worked out once.
uniform vec3 top : source_color = vec3(.16,.46,.90);
uniform vec3 mid : source_color = vec3(.45,.74,.99);
uniform vec3 rim : source_color = vec3(.86,.95,1.0);
uniform float cover : hint_range(0, 1) = 0.0;      // how much of the sky the cloud takes
uniform float stars : hint_range(0, 1) = 0.0;
uniform vec3 cloud_lo : source_color = vec3(.72,.82,.96);
uniform vec3 cloud_hi : source_color = vec3(1.0);
uniform vec3 glare : source_color = vec3(1.,.93,.75);
uniform vec3 moon = vec3(0.,1.,0.);
// whole-number hash: identical on every graphics card, so the noise never tears along cell edges
float h(vec2 p){ uvec2 q=uvec2(ivec2(floor(p))+ivec2(32768)); uint x=q.x*1597334677u^q.y*3812015801u; x^=x>>15u; x*=2246822519u; x^=x>>13u; return float(x&0xffffffu)/16777215.0; }
float n(vec2 p){ vec2 i=floor(p),f=fract(p); f=f*f*(3.-2.*f); return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y); }
float fbm(vec2 p){ float a=.5,s=0.; for(int i=0;i<5;i++){ s+=a*n(p); p=p*2.03+17.; a*=.5; } return s; }
void sky(){
	float y=EYEDIR.y; vec3 c=mix(rim,mid,smoothstep(.0,.18,y)); c=mix(c,top,smoothstep(.15,.85,y));
	if(y>.01){
		vec2 uv=EYEDIR.xz/(y+.22)*1.35; float d=fbm(uv+3.7); float e=fbm(uv+3.7+vec2(.10,-.13));
		float m=smoothstep(.50-cover*.42,.62-cover*.30,d); float lit=smoothstep(-.10,.14,d-e);
		vec3 cl=mix(cloud_lo,cloud_hi,lit); if(stars>.001){
			vec3 g=EYEDIR*95.; vec3 id=floor(g); float r=h(id.xy+id.z*57.); vec3 f=fract(g)-.5;
			c+=stars*step(.985,r)*smoothstep(.30,.0,length(f))*smoothstep(.04,.3,y)*mix(vec3(.75,.85,1.),vec3(1.,.9,.75),fract(r*917.))*(.5+fract(r*311.));
			float md=dot(EYEDIR,moon); c=mix(c,vec3(.93,.95,1.)*(1.05-.35*smoothstep(.45,.6,n(EYEDIR.xy*90.+EYEDIR.z*40.))),smoothstep(.99925,.99940,md)*stars); c+=stars*vec3(.35,.45,.7)*pow(max(md,0.),260.)*.45;
		}
		c=mix(c,cl,m*smoothstep(.02,.16,y));
	} else c=mix(rim,rim*vec3(.72,.80,.86),smoothstep(0.,-.3,y));
	float s=max(dot(EYEDIR,LIGHT0_DIRECTION),0.); c+=glare*(1.-cover)*(pow(s,900.)*3.+pow(s,12.)*.10);
	COLOR=c;
}
