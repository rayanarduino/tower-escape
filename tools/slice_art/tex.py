"""Original tileable PBR materials. Names follow the scan convention: <set>_diff, _nor_gl, _arm (ao, rough, metal)."""
import numpy as np,cv2,sys,os
from scipy.spatial import cKDTree
from scipy.ndimage import gaussian_filter as gf
OUT=os.environ.get('TEXOUT','assets/slice/textures/'); os.makedirs(OUT,exist_ok=True)
R=np.random.default_rng(3)
def noise(n,beta=2.,lo=1,hi=1e9,ax=1.,ay=1.,seed=None):
    r=np.random.default_rng(seed) if seed is not None else R
    f=np.fft.rfft2(r.standard_normal((n,n)).astype(np.float32)); fy=np.fft.fftfreq(n)[:,None]*n*ay; fx=np.fft.rfftfreq(n)[None]*n*ax; k=np.sqrt(fx*fx+fy*fy); k[0,0]=1
    a=k**(-beta/2)*(k>=lo)*(k<=hi); a[0,0]=0; o=np.fft.irfft2(f*a,s=(n,n)); return ((o-o.mean())/o.std()).astype(np.float32)
def G(a,s): return gf(a,s,mode='wrap')
def sm(a,b,x): t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
def normal(h,px,k=1.):
    """h in metres, px metres per pixel"""
    dx=(np.roll(h,-1,1)-np.roll(h,1,1))/(2*px)*k; dy=(np.roll(h,-1,0)-np.roll(h,1,0))/(2*px)*k
    n=np.stack([-dx,dy,np.ones_like(h)],-1); return n/np.linalg.norm(n,axis=-1,keepdims=True)
def cavity(h,px,scales=(.004,.015,.05)):
    o=np.ones_like(h)
    for s in scales: d=G(h,s/px)-h; o*=1-np.clip(d/(s*.55),0,1)*.6
    return np.clip(o,0,1)
def srgb(c): return np.array([int(c[i:i+2],16)/255 for i in (0,2,4)],np.float32)
def mix(a,b,t): return a+(b-a)*t[...,None]
def save(name,alb,h,px,rough,metal=0.,k=1.,ao=None,size=None):
    n=normal(h,px,k); ao=cavity(h,px) if ao is None else ao
    arm=np.stack([ao,np.clip(rough,.03,1)*np.ones_like(h),metal*np.ones_like(h)],-1)
    for s,a,q in (('diff',alb,80),('nor_gl',n*.5+.5,84),('arm',arm,72)):
        im=(np.clip(a,0,1)*255+.5).astype(np.uint8)
        if size: im=cv2.resize(im,(size,size),interpolation=cv2.INTER_AREA)
        cv2.imwrite(OUT+f'{name}_{s}.webp',im[...,::-1],[cv2.IMWRITE_WEBP_QUALITY,q])
def grid(n): 
    y,x=np.mgrid[0:n,0:n].astype(np.float32); return (x+.5)/n,(y+.5)/n
def plaster(name,base,seed):
    N=2048;px=2.5/N; global R; R=np.random.default_rng(seed)
    big=noise(N,3,1,12); trowel=noise(N,2.6,6,120,ax=1.,ay=2.2); fine=noise(N,1.2,150,900); lump=noise(N,2.4,20,200)
    h=trowel*.0011+lump*.0005+fine*.00009
    cr=np.abs(noise(N,2.2,3,90)); crack=(1-sm(0,.035,cr))*sm(.5,1.4,noise(N,3,1,6)); h-=crack*.0012
    chip=sm(2.75,2.95,noise(N,2.7,3,200)+big*.35); h-=chip*.004
    c=np.ones((N,N,3),np.float32)*srgb(base); c*=(1+.045*big+.025*trowel+.02*fine)[...,None]
    c=mix(c,srgb('b9a07c')*np.ones(3,np.float32),np.clip(sm(.6,2.6,noise(N,3.2,2,60))*.28,0,1)); c=mix(c,srgb('a48f78'),chip*.75); c=mix(c,c*.55,crack*.8)
    save(name,c,h,px,np.clip(.86+.05*fine*.4+chip*.08,0,1))
def blocks(n,rows,cols,off=.5,jit=.0,gap=.008,seed=1,vary=.35,size=(1.,1.)):
    """running-bond stones: returns id, distance to edge (m), local uv"""
    r=np.random.default_rng(seed); x,y=grid(n); warp=.0014
    x=(x+noise(n,3,2,30,seed=seed+1)*warp*jit)%1; y=(y+noise(n,3,2,30,seed=seed+2)*warp*jit)%1
    ys=np.cumsum(np.r_[0,1+vary*.5*r.uniform(-1,1,rows)]); ys/=ys[-1]; row=np.clip(np.searchsorted(ys,y,side='right')-1,0,rows-1)
    ident=np.zeros((n,n),np.int32); d=np.full((n,n),9.,np.float32); lu=np.zeros((n,n),np.float32); lv=np.zeros((n,n),np.float32)
    for i in range(rows):
        xs=np.cumsum(np.r_[0,1+vary*r.uniform(-1,1,cols)]); xs/=xs[-1]; o=(i*off+r.uniform(-.1,.1))/cols; m=row==i; xx=(x[m]+o)%1; j=np.clip(np.searchsorted(xs,xx,side='right')-1,0,cols-1)
        dx=np.minimum(xx-xs[j],xs[j+1]-xx)*size[0]; dy=np.minimum(y[m]-ys[i],ys[i+1]-y[m])*size[1]
        rad=.012; ax=np.maximum(rad-dx,0); ay=np.maximum(rad-dy,0); dd=np.where((ax>0)&(ay>0),rad-np.sqrt(ax*ax+ay*ay),np.minimum(dx,dy)); d[m]=dd-gap/2; ident[m]=i*cols+j
        lu[m]=(xx-xs[j])/(xs[j+1]-xs[j])-.5; lv[m]=(y[m]-ys[i])/(ys[i+1]-ys[i])-.5
    return ident,d,lu,lv
def stone(name,rows,cols,S,base,vary_c,seed,bev,gap,depth,rough,rounded,tint2,mortar,vary=.3):
    N=2048;px=S/N; global R; R=np.random.default_rng(seed)
    i,d,u,v=blocks(N,rows,cols,seed=seed,gap=gap,jit=1.5,vary=vary,size=(S,S)); r=np.random.default_rng(seed+9); K=i.max()+1
    d=d+noise(N,2.6,10,120)*.0011; t=np.clip(d/bev,0,1); prof=np.sqrt(np.clip(1-(1-t)**2,0,1))
    tx,ty=r.uniform(-1,1,K)[i],r.uniform(-1,1,K)[i]; surf=noise(N,2.3,8,400); fine=noise(N,1.3,200,1000); pits=np.clip(noise(N,1.6,60,500)-1.7,0,2)
    h=prof*depth+(tx*u+ty*v)*depth*.35+r.uniform(-1,1,K)[i]*depth*.2+surf*.0011+fine*.00018-pits*.0012-rounded*(u*u+v*v)*depth
    h=np.where(d<0,surf*.0008+fine*.0006-.001+np.minimum(d,0)*.1,h)
    c=np.ones((N,N,3),np.float32)*srgb(base); hv=r.uniform(-1,1,(K,1))*vary_c*np.array([.35,.05,-.45])+r.uniform(-1,1,(K,1))*vary_c*1.5; c=c*(1+hv[i])
    c=mix(c,srgb(tint2)*np.ones(3,np.float32),(r.uniform(0,1,K)**2)[i]*.5); c*=(1+.05*surf+.05*fine-.12*pits)[...,None]; c=mix(c,c*1.12+.02,np.clip(1-np.abs(t-.75)*3,0,1)*(t<1)*.5)
    st=sm(.5,2.4,noise(N,3,3,60)); c=mix(c,c*np.array([.78,.74,.66]),st*.5)
    mo=np.ones((N,N,3),np.float32)*srgb(mortar)*(1+.10*fine+.08*surf)[...,None]; c=mix(mo,c,sm(-.001,.0025,d))
    save(name,c.astype(np.float32),h,px,np.where(d<0,.95,rough+.05*surf-.10*np.clip(t,0,1)*(rounded>0)))
def tiles():
    """overlapping plain clay tiles, seen flat on"""
    N=2048;S=2.0;px=S/N;rows,cols=12,12; global R; R=np.random.default_rng(8); r=np.random.default_rng(5); x,y=grid(N); y=1-y
    h=np.full((N,N),-1.,np.float32); I=np.zeros((N,N),np.int32); E=np.zeros((N,N),np.float32)
    wob=noise(N,3,3,40)*.0016; ex=S/cols; ey=S/rows
    for row in range(rows):
        for back in (0,1):   # a tile covers its own course and the top of the one below
            yy=((y-row/rows)%1)*S+ (0 if not back else 0); xx=((x+wob+(row%2)*.5/cols)%1)*cols; j=np.minimum(xx.astype(int),cols-1); K=row*cols+j
            lo=(r.uniform(-.008,.008,rows*cols+cols))[K]; q=yy-lo; u=(xx-j-.5)
            arc=.030*(np.abs(u)*2)**3.2; q=q-arc; inside=(q>0)&(q<ey+.02)
            hh=.020-.017*q/ey+(.25-u*u)*.012+(r.uniform(-1,1,rows*cols+cols)*.002)[K]+((r.uniform(-1,1,rows*cols+cols)*.004)[K])*u; edge=np.clip(np.minimum(q,(.5-np.abs(u))*ex-.0015)/.004,0,1); hh=hh-(1-np.sqrt(np.clip(1-(1-edge)**2,0,1)))*.006
            gapm=(.5-np.abs(u))*ex<.0015; hh=np.where(gapm,-.004,hh); m=inside&(hh>h); h=np.where(m,hh,h); I=np.where(m,K,I); E=np.where(m,q,E); break
    K=rows*cols+cols; surf=noise(N,2.2,10,300); fine=noise(N,1.2,150,900); h=np.maximum(h,-.004)+surf*.0005+fine*.00015
    pal=np.stack([srgb(c) for c in ('a4553a','b2623f','9a4a35','bb7250','8d4634','a85c42','c07f58')]); c=pal[r.integers(0,len(pal),K)][I]*(1+r.uniform(-.12,.12,K)[I])[...,None]
    c=c*(1+.07*surf+.05*fine)[...,None]; li=sm(1.0,1.9,noise(N,2.2,14,260)+.5*noise(N,3,2,10)); c=mix(c,srgb('b7b08c')*np.ones(3,np.float32),li*.55); c=mix(c,c*.6,(1-sm(0,.05,E))*0+sm(ey*.7,ey,E)*.45)
    save('roof_tile',c.astype(np.float32),h,px,.80+.06*surf)
def wood(name,base,dark,planks,seed,S=1.6,wear=.4,rough=.68):
    N=2048;px=S/N; global R; R=np.random.default_rng(seed); r=np.random.default_rng(seed); x,y=grid(N)   # grain runs along v
    p=np.minimum((x*planks).astype(int),planks-1); lx=(x*planks-p-.5)*S/planks; off=r.uniform(0,1,planks)[p]; yy=(y+off)%1; iy=(yy*N).astype(int)%N; ix=(x*N).astype(int)
    warp=noise(N,3.4,1,10,ax=1,ay=3)[iy,ix]; fib=noise(N,1.5,40,1000,ax=1,ay=22)[iy,ix]; ring=np.sin((lx/ (S/planks)*9+warp*1.5+off*20)*2*np.pi*.8); ring=np.sign(ring)*np.abs(ring)**.7
    k=noise(N,2.6,3,30,seed=seed+4)[iy,ix]; knot=sm(2.5,3.1,k); crack=(1-sm(0,.05,np.abs(noise(N,2.,8,300,ax=1,ay=26)[iy,ix])))*sm(.6,1.6,noise(N,2.6,2,20,ax=1,ay=4)[iy,ix])
    h=ring*.0006+fib*.00035-crack*.0022-knot*.0008; e=S/planks/2-np.abs(lx)
    if planks>1: t=np.clip((e-.0015)/.005,0,1); h=h-(1-np.sqrt(np.clip(1-(1-t)**2,0,1)))*.004-(e<.0015)*.004+(r.uniform(-1,1,planks)*.0012)[p]
    c=mix(srgb(base)*np.ones((N,N,3),np.float32),srgb(dark),np.clip(.35+.25*ring+.16*fib+knot*.8,0,1)); c*=(1+(r.uniform(-.16,.16,planks))[p]+.10*noise(N,3,1,8))[...,None]; g=c.mean(-1,keepdims=True); w=np.clip(wear*sm(-.5,2,noise(N,2.8,2,40)),0,1)[...,None]; c=c*(1-w)+(g*1.25+.03)*np.array([1.02,1,.95])*w; c=mix(c,c*.35,np.clip(crack+(e<.0015)*(planks>1),0,1))
    save(name,c.astype(np.float32),h,px,rough+.10*fib*.5+crack*.2)
def metal(name,base,seed,S=.5,rough=.30,wear=.5,rust=0.,ham=.4):
    N=1024;px=S/N; global R; R=np.random.default_rng(seed); 
    P=np.random.default_rng(seed).uniform(0,1,(900,2)); x,y=grid(N); d,_=cKDTree(P,boxsize=1).query(np.stack([x,y],-1).reshape(-1,2)%1,k=1); dent=G(d.reshape(N,N).astype(np.float32)**2*900,3)
    scr=np.zeros((N,N),np.float32); r=np.random.default_rng(seed)
    for i in range(420):
        a=r.uniform(0,np.pi); L=r.uniform(20,220)*(r.random()**2+.1); p=r.uniform(0,N,2); q=p+L*np.array([np.cos(a),np.sin(a)]); v=float(r.uniform(.2,1))
        for ox in(-N,0,N):
            for oy in(-N,0,N):
                if -9<max(p[0],q[0])+ox and min(p[0],q[0])+ox<N+9 and -9<max(p[1],q[1])+oy and min(p[1],q[1])+oy<N+9: cv2.line(scr,(int(p[0]+ox),int(p[1]+oy)),(int(q[0]+ox),int(q[1]+oy)),v,1,cv2.LINE_AA)
    sm1=noise(N,2.4,3,200); f=noise(N,1.,100,500); h=dent*.0006*ham-scr*.00008+f*.000006+sm1*.00006
    ru=sm(1.0,2.2,noise(N,2.2,5,300)+sm1*.4)*rust; c=srgb(base)*np.ones((N,N,3),np.float32)*(1+.04*sm1+.06*scr)[...,None]; c=mix(c,srgb('6a3d22')*(1+.2*f)[...,None],ru)
    save(name,c.astype(np.float32),h,px,np.clip(rough+.07*sm1*wear*2+scr*.12+ru*.5,.12,1),metal=1-ru*.85,ao=np.ones((N,N),np.float32))
def leather(name,base,seed,S=.4,rough=.55):
    N=1024;px=S/N; global R; R=np.random.default_rng(seed); r=np.random.default_rng(seed); P=r.uniform(0,1,(9000,2)); x,y=grid(N); d,i=cKDTree(P,boxsize=1).query(np.stack([x,y],-1).reshape(-1,2)%1,k=2); e=(d[:,1]-d[:,0]).reshape(N,N).astype(np.float32)*N
    cr=(1-sm(0,.05,np.abs(noise(N,2.2,3,60))))*sm(.0,1.5,noise(N,3,1,8)); b=noise(N,2.6,2,60); h=sm(0,5,e)*.00022-cr*.0005+b*.0002; c=srgb(base)*np.ones((N,N,3),np.float32)*(1+.10*b-.18*(1-sm(0,4,e)))[...,None]; sc=sm(1.2,2.4,noise(N,1.8,6,300)); c=mix(c,c*1.7+.04,sc*.4)
    save(name,c.astype(np.float32),h,px,rough+.10*(1-sm(0,4,e))+sc*.12-cr*0)
def cloth(name,base,seed,S=.12,rough=.92,k=1.):
    N=1024;px=S/N;T=48; global R; R=np.random.default_rng(seed); x,y=grid(N); w1=noise(N,2.4,2,40)*.0012;w2=noise(N,2.4,2,40)*.0012; u=(x+w1)*T;v=(y+w2)*T; a=np.sin(u*np.pi)**2;b=np.sin(v*np.pi)**2; over=((np.floor(u)+np.floor(v))%2)
    A=np.sqrt(a)*(.6+.4*np.where(over>0,1,.25)*np.sqrt(b));Bz=np.sqrt(b)*(.6+.4*np.where(over>0,.25,1)*np.sqrt(a)); h=np.maximum(A,Bz)*.0005*k; f=noise(N,.8,120,512); h+=f*.00002; sl=noise(N,2.,2,30,ay=6)+noise(N,2.,2,30,ax=6)
    c=srgb(base)*np.ones((N,N,3),np.float32)*(.72+.34*np.maximum(A,Bz)+.03*sl+.03*f)[...,None]; save(name,c.astype(np.float32),h,px,rough)
def mail():
    N=1024;S=.10;px=S/N;T=10; x,y=grid(N); h=np.zeros((N,N),np.float32)
    for row in range(-1,T*2+2):
        cy=row/(2*T); 
        for s in (0,):
            u=((x*T+(row%2)*.5)%1-.5)/T; v=(y-cy+.5)%1-.5; rr=np.sqrt(u*u+(v*1.0)**2); ro=.40/T*1.25; t=np.abs(rr-ro)/(.13/T); z=np.sqrt(np.clip(1-t*t,0,1))*.0011+ (u*(1 if row%2 else -1)*.10+v*.05)*S*(t<1); h=np.where(t<1,np.maximum(h,z+.0008),h)
    m=(h>.0005).astype(np.float32); c=srgb('b4b6bb')*np.ones((N,N,3),np.float32)*(.18+.82*m)[...,None]; save('mail',c,h,px,.42+.4*(1-m),metal=m*.95,k=1.2,ao=np.clip(.25+h/.0018*.75,0,1))
def skin_detail():
    """pores and fine lines, for a second normal layer"""
    N=1024;S=.10;px=S/N; r=np.random.default_rng(2); P=r.uniform(0,1,(16000,2)); x,y=grid(N); d,_=cKDTree(P,boxsize=1).query(np.stack([x,y],-1).reshape(-1,2)%1,k=2); e=(d[:,1]-d[:,0]).reshape(N,N).astype(np.float32)*N; p=d[:,0].reshape(N,N).astype(np.float32)*N
    h=sm(0,3.2,e)*.00006-np.exp(-(p/1.6)**2)*.00005+noise(N,1.6,20,400)*.000012; cv2.imwrite(OUT+'skin_detail_nor_gl.webp',((normal(h,px)*.5+.5)*255).astype(np.uint8)[...,::-1],[cv2.IMWRITE_WEBP_QUALITY,92])
ALL={'plaster_white':lambda:plaster('plaster_white','e9e1d0',1),'plaster_ochre':lambda:plaster('plaster_ochre','dcc08d',2),'plaster_rose':lambda:plaster('plaster_rose','d9ad92',4),
'ashlar':lambda:stone('ashlar',6,4,2.4,'bfb39c',.05,11,.014,.009,.010,.82,0.,'a79a86','a99f8c'),'rubble':lambda:stone('rubble',9,6,2.4,'a89d8b',.09,12,.045,.016,.026,.86,.5,'8d8478','a39a88',vary=.5),
'paving':lambda:stone('paving',12,6,3.0,'a69c8c',.08,13,.030,.012,.016,.72,.55,'8a8177','857a68',vary=.35),'slab':lambda:stone('slab',4,3,3.0,'b8ad9a',.06,14,.014,.010,.009,.76,0.,'a0958a','8f8573'),
'roof_tile':tiles,'timber':lambda:wood('timber','6b4a30','3a2618',1,21,S=1.2),'planks':lambda:wood('planks','8a6340','4d3320',8,22),'door':lambda:wood('door','6f4a2c','38220f',7,23,S=1.4,wear=.15,rough=.5),
'steel':lambda:metal('steel','c4c6ca',31,rough=.30,wear=.28),'iron':lambda:metal('iron','5c5a58',32,rough=.55,rust=.5,ham=1.),'brass':lambda:metal('brass','d9ae5c',33,rough=.30),
'leather':lambda:leather('leather','5a3a24',41),'leather_dark':lambda:leather('leather_dark','2f221a',42),'cloth':lambda:cloth('cloth','c8c8c8',51),'sack':lambda:cloth('sack','a58a62',52,S=.20,k=1.6),'mail':mail,'skin':skin_detail}
if __name__=='__main__':
    for k in (sys.argv[1:] or ALL): ALL[k]()
