from body import *; import os, cv2, tex
from tex import noise,sm,mix,normal,srgb,gf
from scipy.spatial import cKDTree
OUT=tex.OUT
MASK=os.environ.get('MPFB','../mpfb2')+'/src/mpfb/data/textures/'
def submesh(b,fmask,uvfn,levels=1,W=None):
    """body faces as a subdivided mesh, with uv and weights carried along"""
    vt=b.r['vt']; F=b.F[fmask];FT=b.FT[fmask]; W=b.W if W is None else W; used=np.unique(F); rm=-np.ones(len(b.v),int); rm[used]=np.arange(len(used))
    bpy.ops.wm.read_factory_settings(use_empty=True); me=bpy.data.meshes.new('m'); me.from_pydata(b.v[used].tolist(),[],rm[F].tolist()); ul=me.uv_layers.new(name='uv'); ul.data.foreach_set('uv',uvfn(vt[FT],F).reshape(-1).astype(np.float32)); o=bpy.data.objects.new('o',me); bpy.context.scene.collection.objects.link(o)
    bn=[i for i in range(len(names)) if W[used][:,i].max()>.01]
    for i in bn: a=me.attributes.new('w%d'%i,'FLOAT','POINT'); a.data.foreach_set('value',W[used][:,i].astype(np.float32))
    if levels: s=o.modifiers.new('s','SUBSURF'); s.levels=levels; s.boundary_smooth='PRESERVE_CORNERS'
    e=o.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh(); e.calc_loop_triangles(); n=len(e.vertices); co=np.zeros(n*3,np.float32); e.vertices.foreach_get('co',co); co=co.reshape(-1,3).astype(float); nl=len(e.loops); lv=np.zeros(nl,np.int32); e.loops.foreach_get('vertex_index',lv); uv=np.zeros(nl*2,np.float32); e.uv_layers[0].data.foreach_get('uv',uv); uv=uv.reshape(-1,2); tl=np.zeros(len(e.loop_triangles)*3,np.int32); e.loop_triangles.foreach_get('loops',tl)
    w=np.zeros((n,len(names)))
    for i in bn: a=np.zeros(n,np.float32); e.attributes['w%d'%i].data.foreach_get('value',a); w[:,i]=a
    w/=np.maximum(w.sum(1,keepdims=True),1e-6); key=np.c_[lv,np.round(uv*65536)]; _,fi,inv=np.unique(key,axis=0,return_index=True,return_inverse=True); inv=inv.reshape(-1); tr=lv[tl].reshape(-1,3); vn=vnorm(co,tr); q=lv[fi]
    f=inv[tl].reshape(-1,3); return dict(v=co[q],n=vn[q],uv=np.c_[uv[fi][:,0],1-uv[fi][:,1]].astype(float),w=w[q],f=f,c=np.ones((len(q),3)))
def raster(g,N,attrs):
    """spread vertex values over the texture"""
    o={k:np.zeros((N,N,a.shape[1]),np.float32) for k,a in attrs.items()}; M=np.zeros((N,N),bool); P=g['uv']*N-.5
    for t in g['f']:
        p=P[t]; x0,y0=np.floor(p.min(0)).astype(int)-1; x1,y1=np.ceil(p.max(0)).astype(int)+2; x0=max(x0,0);y0=max(y0,0);x1=min(x1,N);y1=min(y1,N)
        if x1<=x0 or y1<=y0: continue
        X,Y=np.meshgrid(np.arange(x0,x1),np.arange(y0,y1)); d=(p[1,1]-p[2,1])*(p[0,0]-p[2,0])+(p[2,0]-p[1,0])*(p[0,1]-p[2,1])
        if abs(d)<1e-9: continue
        a=((p[1,1]-p[2,1])*(X-p[2,0])+(p[2,0]-p[1,0])*(Y-p[2,1]))/d; b=((p[2,1]-p[0,1])*(X-p[2,0])+(p[0,0]-p[2,0])*(Y-p[2,1]))/d; c=1-a-b; e=1.0/np.sqrt(abs(d))+.02; m=(a>-e)&(b>-e)&(c>-e); inn=(a>=0)&(b>=0)&(c>=0); m&=inn|~M[y0:y1,x0:x1]
        if not m.any(): continue
        B=np.stack([a[m],b[m],c[m]],1); M[y0:y1,x0:x1]|=m
        for k,at in attrs.items(): o[k][y0:y1,x0:x1][m]=B@at[t]
    return o,M
def dilate(im,M,it=12):
    im=im.copy();M=M.copy(); K=np.ones((3,3),np.float32)
    for _ in range(it):
        w=cv2.filter2D(M.astype(np.float32),-1,K); s=cv2.filter2D(im*M[...,None],-1,K); n=(~M)&(w>0); im[n]=(s/np.maximum(w,1)[...,None])[n]; M|=n
    return im
def headuv(vt,F):
    """the face island fills most of the page; the rest shares a strip on the right"""
    c=vt.mean(1); isl=(c[:,0]>.635)&(c[:,1]>.145)&(c[:,1]<.83); o=np.empty_like(vt); a=vt[isl]; o[isl]=np.stack([(a[...,0]-.638)/(.998-.638)*.86+.005,(a[...,1]-.145)/(.822-.145)*.985+.007],-1); r=vt[~isl]; o[~isl]=np.stack([r[...,0]*.125+.872,r[...,1]*.6+.2],-1); return o
def eye(g_ball,g_wet,c,r,w,seg=32,rows=24):
    """eyeball looking down +z: iris texture is a disc round the pole; a clear bulging front lies over it"""
    th=np.linspace(0,np.pi,rows+1);ph=np.linspace(0,2*np.pi,seg+1); a,b=np.meshgrid(th,ph,indexing='ij'); d=np.stack([np.sin(a)*np.cos(b),np.sin(a)*np.sin(b),np.cos(a)],-1); uv=np.stack([.5+np.cos(b)*a/np.pi*.98/1.0,.5-np.sin(b)*a/np.pi*.98],-1)*1.; uv=(uv-.5)*.5/.5+.5
    dish=np.where(a<.50,-.10*(1-(a/.50)**2),0)*r; V=d*r; V[...,2]+=dish; f=gridf(rows+1,seg+1,False); g_ball.add((V+c).reshape(-1,3),fixf(f,V.reshape(-1,3),d.reshape(-1,3)),uv.reshape(-1,2),np.repeat(w,(rows+1)*(seg+1),0),d.reshape(-1,3))
    k=rows//2+1; bul=1.012+.075*np.exp(-(a/.36)**2); V2=(d*(r*bul)[...,None])[:k]; f2=gridf(k,seg+1,False); n2=d[:k].reshape(-1,3); g_wet.add((V2+c).reshape(-1,3),fixf(f2,V2.reshape(-1,3),n2),uv[:k].reshape(-1,2),np.repeat(w,k*(seg+1),0),n2)
def iris_tex(name,c0,c1,rim,sclera='e9e2da',slit=False):
    N=512; y,x=np.mgrid[0:N,0:N]; x=(x+.5)/N-.5;y=(y+.5)/N-.5; r=np.sqrt(x*x+y*y)/.98*np.pi; a=np.arctan2(y,x); k=np.random.default_rng(4); f=np.zeros((N,N))
    for q in (17,31,47,71,97): f+=np.sin(a*q+k.uniform(0,6)+np.sin(r*30+q)*.6)*k.uniform(.4,1)
    f/=3; ir=.50; t=np.clip((r-.17)/(ir-.17),0,1); c=mix(srgb(c1)*np.ones((N,N,3)),srgb(c0),t); c*=(1+.25*f*(1-np.abs(t-.5)))[...,None]; c=mix(c,srgb(rim)*np.ones((N,N,3)),sm(.80,1.,t)); pr=.17+.01*np.sin(a*3)
    pu=1-sm(pr-.02,pr+.02,r) if not slit else 1-sm(.8,1.05,np.sqrt((x/.013)**2+(y/.062)**2)); c=c*(1-pu[...,None]); s=srgb(sclera)*np.ones((N,N,3)); vein=np.clip(noise(N,2.,8,120,seed=6)-1.1,0,1)*sm(.55,1.5,r); s=mix(s,srgb('b8453a')*np.ones(3),np.clip(vein*.5+sm(1.0,1.9,r)*.22,0,1)); c=mix(c,s,sm(ir-.02,ir+.045,r)); cv2.imwrite(OUT+name+'_diff.webp',(np.clip(c,0,1)*255).astype(np.uint8)[...,::-1],[cv2.IMWRITE_WEBP_QUALITY,92])
def strands_tex(name,seed=1):
    """four locks of hair side by side: brightness in colour, shape in alpha"""
    H,W=1024,1024; A=np.zeros((H,W),np.float32);C=np.full((H,W),.55,np.float32); r=np.random.default_rng(seed)
    for q in range(4):
        cx=W/4*(q+.5); n=[150,110,75,42][q]
        for i in range(n):
            x0=cx+r.normal()*W/4*.17; x0=np.clip(x0,cx-W/8*.86,cx+W/8*.86); end=H*r.uniform(.60,1.0)*(1-abs(x0-cx)/(W/8)*.22); st=H*r.uniform(-.02,.05); k=r.normal()*22; tip=(cx-x0)*r.uniform(.2,.75); ph=r.uniform(0,6); ys=np.linspace(st,end,26); u=np.linspace(0,1,26); xs=x0+k*u*u+tip*u**2.2+np.sin(u*5+ph)*4; b=float(r.uniform(.42,1.)); p=np.stack([xs,ys],1)
            for j in range(25): wd=int(max(1,round(3.4*(1-u[j])+1))); a_,b_=tuple(int(v) for v in p[j]*8),tuple(int(v) for v in p[j+1]*8); cv2.line(A,a_,b_,1.,wd,cv2.LINE_AA,3); cv2.line(C,a_,b_,b*(.62+.38*u[j]),wd,cv2.LINE_AA,3)
    im=np.dstack([C,C,C,np.clip(A,0,1)]); cv2.imwrite(OUT+name+'_diff.png',(np.clip(im,0,1)*255).astype(np.uint8))
def lock(g,P,N_,w0,w1,wt,col,q,bow=.25):
    """one ribbon of hair along points P with surface normals N_"""
    n=len(P); T=np.gradient(P,axis=0);T/=np.linalg.norm(T,axis=1,keepdims=True)+1e-9; S=np.cross(T,N_);S/=np.linalg.norm(S,axis=1,keepdims=True)+1e-9; u=np.linspace(0,1,n); w=(w0+(w1-w0)*u)[:,None]; V=np.stack([P-S*w/2-N_*w*bow*.5,P+N_*w*bow*.25,P+S*w/2-N_*w*bow*.5],1); NN=np.stack([N_-S*.55,N_,N_+S*.55],1);NN/=np.linalg.norm(NN,axis=2,keepdims=True); uv=np.stack([np.stack([np.full(n,q/4+.01),np.full(n,q/4+.125),np.full(n,q/4+.24)],1),np.repeat(u[:,None],3,1)*.98+.005],-1); g.add(V.reshape(-1,3),fixf(gridf(n,3,False),V.reshape(-1,3),NN.reshape(-1,3)),uv.reshape(-1,2),np.repeat(wt,n*3,0),NN.reshape(-1,3),np.repeat(col[None],n*3,0))
def fibre(g,P,r,wt,col):
    """a single stiff hair: brows and lashes"""
    n=len(P);T=np.gradient(P,axis=0);T/=np.linalg.norm(T,axis=1,keepdims=True)+1e-9;S=np.cross(T,[0,0,1.]);S/=np.linalg.norm(S,axis=1,keepdims=True)+1e-9;u=np.linspace(0,1,n)[:,None];V=np.stack([P-S*r*(1-u*.9),P+S*r*(1-u*.9)],1); N=np.cross(S,T);N*=np.sign(N[:,2:3]+1e-9);N=np.repeat(N[:,None],2,1).reshape(-1,3); g.add(V.reshape(-1,3),fixf(gridf(n,2,False),V.reshape(-1,3),N),np.zeros((2*n,2)),np.repeat(wt,2*n,0),N,np.repeat(col[None],2*n,0))
def human_skin(name,g,b,base='d2a184',stubble=.6,hair='4a321f',seed=3,scalp=True,N=2048,lip='a9604f',lipk=.62,blush=0.):
    A,M=raster(g,N,{'p':g['v'],'n':g['n']}); p=A['p'];nm=A['n']; x,y,z=p[...,0],p[...,1],p[...,2]; ax=np.abs(x); e=np.array([.0326,1.6656]); r=np.random.default_rng(seed)
    n1=noise(N,2.4,4,60,seed=seed);n2=noise(N,1.8,30,500,seed=seed+1);n3=noise(N,1.0,200,1000,seed=seed+2)
    c=srgb(base)*np.ones((N,N,3),np.float32); c*=(1+.030*n1+.022*n2+.018*n3)[...,None]
    B=lambda cx,cy,cz,rad:np.exp(-(((ax-cx)**2+(y-cy)**2+(z-cz)**2)/rad**2)); lm=b.land
    red=.24*B(.045,lm['nose'][1]+.004,lm['nose'][2]-.035,.026)+.42*B(0,lm['nose'][1],lm['nose'][2],.018)+.15*B(0,lm['chin'][1],lm['chin'][2],.016)+.55*sm(.073,.088,ax)*(y>1.62)*(y<1.70)+.10*B(0,1.73,lm['nose'][2]-.03,.03)
    c=mix(c,c*np.array([1.03,.74,.68],np.float32),np.clip(red*(1+.25*n2),0,1)); c=mix(c,c*np.array([1.04,.74,.70],np.float32),blush*B(.047,lm['nose'][1]+.006,lm['nose'][2]-.045,.024)); shade=B(e[0],e[1]-.012,.085,.014); c=mix(c,c*np.array([.80,.70,.72],np.float32),np.clip(shade*.55,0,1))
    fr=(noise(N,1.3,60,260,seed=seed+5)>2.35)&(ax<.07)&(y>1.60)&(y<1.70); c=mix(c,c*np.array([.80,.66,.55],np.float32),gf(fr.astype(np.float32),1.1)*.8)
    lp=b.lips(p); c=mix(c,srgb(lip)*(1+.05*n2)[...,None],np.clip(lp,0,1)*lipk); seam=np.exp(-((y-lm['mouth'][1])/.0016)**2)*sm(.021,.014,ax)*(z>.07); c=mix(c,c*.45,np.clip(seam,0,1)*.8)
    jaw=sm(lm['mouth'][1]+.020,lm['mouth'][1]+.004,y)*sm(1.545,1.565,y)*sm(-.005,.03,z); mou=sm(.034,.022,ax)*sm(lm['nose'][1]-.004,lm['nose'][1]-.012,y)*(y>1.55)*(z>.06); side=sm(.050,.064,ax)*sm(1.665,1.62,y)*sm(1.56,1.58,y)*sm(-.005,.012,z); bd=np.clip(np.maximum(np.maximum(jaw,mou),side)*(1-lp),0,1); dots=np.clip(noise(N,.6,250,1000,seed=seed+6)-.35,0,1.6)/1.6; c=mix(c,srgb(hair)*.8*np.ones(3,np.float32),bd*stubble*(.30+.60*dots))
    if scalp: h=b.hairline(p); c=mix(c,srgb(hair)*.55*(1+.12*n3)[...,None],np.clip(h,0,1)*.92)
    ln=noise(N,2.,20,300,ax=1,ay=1,seed=seed+8); fore=np.zeros_like(y)
    for k,yy in enumerate((1.712,1.722,1.733)): fore+=np.exp(-((y-yy-.0025*np.cos(x*45+k))/.0009)**2)*sm(.045,.02,ax)*(z>.05)
    px=.00016; ht=-n3*.000010+n2*.000022-fore*.00010+lp*np.sin(x*2600+n2)*.00005+bd*dots*.00004; nn=normal(ht.astype(np.float32),px)
    rough=.52+.03*n2-.10*np.clip(red,0,1)-.12*lp+.06*bd; tr=np.clip(.35+.65*(sm(.070,.085,ax)*(y>1.62)*(y<1.70))+.35*B(0,lm['nose'][1],lm['nose'][2],.016),0,1)
    for s,a,q in (('diff',c,92),('nor_gl',nn*.5+.5,90),('arm',np.stack([np.ones_like(x),rough,tr],-1),82)): a=dilate(a.astype(np.float32),M); cv2.imwrite(OUT+f'{name}_{s}.webp',(np.clip(a,0,1)*255).astype(np.uint8)[...,::-1],[cv2.IMWRITE_WEBP_QUALITY,q])
def landmarks(b):
    """nose tip, mouth and chin found on the face itself"""
    f=np.array([ [i for i in range(len(b.v))] ])[0]; h=b.W[:,IDX['Head']]>.5; body=np.zeros(len(b.v),bool);body[np.unique(b.F)]=True; m=h&body&(np.abs(b.v[:,0])<.006)&(b.v[:,2]>.05); P=b.v[m]; no=P[(P[:,1]<1.66)&(P[:,1]>1.60)]; nose=no[no[:,2].argmax()]
    up=b.r['v'][15060:15128]; mouth=np.array([0,0,0.]); i=[k for k in range(len(b.v)) if m[k]]; 
    lipm=cv2.imread(MASK+'mpfb_lips.jpg')[...,0]>128; vt=b.r['vt']; hit=[]
    for F,T in zip(b.F,b.FT):
        for v,t in zip(F,T):
            u=vt[t]; 
            if lipm[min(2047,int((1-u[1])*2048)),min(2047,int(u[0]*2048))]: hit.append(v)
    L=np.unique(hit); Q=b.v[L]; b.lipv=Q; mid=Q[(np.abs(Q[:,0])<.004)]; ys=np.sort(mid[:,1]); gap=np.diff(ys); k=gap.argmax(); mouth=np.array([0,(ys[k]+ys[k+1])/2 if gap[k]<.01 else ys.mean(),mid[:,2].max()]); chin=P[(P[:,1]<mouth[1]-.02)]; chin=chin[chin[:,2].argmax()]
    b.land=dict(nose=nose,mouth=mouth,chin=chin); t=cKDTree(Q)
    b.lips=lambda p: 1-sm(.0020,.0044,t.query(p.reshape(-1,3),distance_upper_bound=.02)[0].reshape(p.shape[:-1]).clip(0,1)); return b.land
if __name__=='__main__':
    b=Body(MALE); print({k:v.round(4) for k,v in landmarks(b).items()}, len(b.lipv))
