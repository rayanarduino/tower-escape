#include <stdio.h>
#include <stdlib.h>
#include <math.h>
#include <pthread.h>
typedef struct{float x,y,z;}v3; static float P[64][64][64],Q[64][64][64];
static float rnd(unsigned*s){*s=*s*1664525u+1013904223u;return (*s>>8)/16777216.f;}
static inline float samp(float t[64][64][64],float x,float y,float z){float fx=floorf(x),fy=floorf(y),fz=floorf(z);int i=(int)fx&63,j=(int)fy&63,k=(int)fz&63;x-=fx;y-=fy;z-=fz;x=x*x*(3-2*x);y=y*y*(3-2*y);z=z*z*(3-2*z);int a=(i+1)&63,b=(j+1)&63,c=(k+1)&63;
#define L(a,b,t) ((a)+((b)-(a))*(t))
return L(L(L(t[i][j][k],t[a][j][k],x),L(t[i][b][k],t[a][b][k],x),y),L(L(t[i][j][c],t[a][j][c],x),L(t[i][b][c],t[a][b][c],x),y),z);}
static float ws(float x,float y,float z,int n){ // billows: 1-distance to scattered points
 float fx=floorf(x),fy=floorf(y),fz=floorf(z),m=9;for(int i=-1;i<2;i++)for(int j=-1;j<2;j++)for(int k=-1;k<2;k++){int a=((int)fx+i)&63,b=((int)fy+j)&63,c=((int)fz+k)&63;float dx=fx+i+P[a][b][c]-x,dy=fy+j+Q[a][b][c]-y,dz=fz+k+P[c][a][b]-z,d=dx*dx+dy*dy+dz*dz;if(d<m)m=d;}return 1-sqrtf(m);}
static float cs(float a,float b,float x){x=(x-a)/(b-a);x=x<0?0:x>1?1:x;return x*x*(3-2*x);}
#define B0 1100.f
#define B1 3100.f
static float dens(float x,float y,float z,int hi){float h=(y-B0)/(B1-B0);if(h<0||h>1)return 0;float cov=samp(P,x*.00021+3.1f,.5f,z*.00021+7.7f)*.62f+samp(Q,x*.00052,.3f,z*.00052)*.38f;cov=cs(.475,.78,cov);if(cov<=.01)return 0;
 float top=.18f+.82f*cov,sh=cs(0,.07,h)*(1-cs(top*.45f,top,h));if(sh<=0)return 0;float d=ws(x*.0011,y*.0013,z*.0011,1)*.62f+ws(x*.0027,y*.0029,z*.0027,1)*.27f;if(hi)d+=(ws(x*.0068,y*.0068,z*.0068,1)-.4f)*.17f+(ws(x*.016,y*.016,z*.016,1)-.4f)*.075f;else d+=.03f;d=d-(1-cov*sh*1.02f)*.72f-.05f;return d>0?d*2.2f:0;}
static v3 S={.314,.743,.591}; int W,H;float*O;
static void sky(v3 d,float*c){float mu=d.x*S.x+d.y*S.y+d.z*S.z,y=d.y<.0f?0:d.y;float h=expf(-y*5.2f),z=1-h;c[0]=.115f*z+.56f*h;c[1]=.255f*z+.70f*h;c[2]=.60f*z+.86f*h;float g=powf(mu>0?mu:0,8)*.10f+powf(mu>0?mu:0,64)*.22f+powf(mu>0?mu:0,900)*1.2f;c[0]+=g;c[1]+=g*.93f;c[2]+=g*.80f;}
static float hg(float m,float g){return (1-g*g)/powf(1+g*g-2*g*m,1.5f)*.25f;}
static void*run(void*a){int id=(int)(long)a;unsigned s=id*77+5;for(int j=id;j<H;j+=2)for(int i=0;i<W;i++){float th=(j+.5f)/H*M_PI,ph=(i+.5f)/W*2*M_PI-M_PI;v3 d={sinf(ph)*sinf(th),cosf(th),-cosf(ph)*sinf(th)};float c[3];sky(d,c);if(d.y>.012f){float R=60000;// gentle curve of the world keeps far banks low
 float t0=B0/(d.y+.02f),t1=B1/(d.y+.02f);if(t0<42000){int N=170;if(t1>t0+16000)t1=t0+16000;float dt=(t1-t0)/N,T=1,l=0,am=0,t=t0+dt*rnd(&s),wd=0,wt=0;float mu=d.x*S.x+d.y*S.y+d.z*S.z,pf=hg(mu,.72f)*.55f+hg(mu,-.18f)*.75f+.16f;
 for(int k=0;k<N&&T>.012f;k++,t+=dt){float x=d.x*t,y=(d.y+.02f)*t,z=d.z*t;float q=dens(x,y,z,1);if(q<=0)continue;float od=0,st=60;float px=x,py=y,pz=z;for(int m=0;m<6;m++){px+=S.x*st;py+=S.y*st;pz+=S.z*st;od+=dens(px,py,pz,m<2)*st;st*=1.65f;}float e=q*.0115f*dt,A=expf(-e);float li=expf(-od*.0085f)*.8f+expf(-od*.0018f)*.28f;float hh=(y-B0)/(B1-B0);l+=T*(1-A)*li*pf*5.4f*(1-.45f*expf(-q*9));am+=T*(1-A)*(.42f+.62f*hh);wd+=T*(1-A)*t;wt+=T*(1-A);T*=A;}
 if(wt>0){float f=expf(-powf(wd/wt/21000.f,1.25f));float cl[3]={l*1.0f+am*.50f,l*.955f+am*.60f,l*.89f+am*.76f};float b[3];v3 e=d;if(e.y>.05f)e.y=.05f;sky(e,b);for(int k=0;k<3;k++)c[k]=c[k]*T+(cl[k]*f+c[k]*(1-f))*(1-T);}}}
 for(int k=0;k<3;k++)O[(j*W+i)*3+k]=c[k];}return 0;}
int main(int c,char**v){W=atoi(v[1]);H=W/2;O=calloc(W*H*3,4);unsigned s=atoi(v[3]);for(int i=0;i<64;i++)for(int j=0;j<64;j++)for(int k=0;k<64;k++){P[i][j][k]=rnd(&s);Q[i][j][k]=rnd(&s);}pthread_t t[2];for(long i=0;i<2;i++)pthread_create(t+i,0,run,(void*)i);for(int i=0;i<2;i++)pthread_join(t[i],0);FILE*f=fopen(v[2],"wb");fwrite(O,4,W*H*3,f);fclose(f);}
