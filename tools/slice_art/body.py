"""Shared building blocks: fitted lofts, shells, heads, eyes, hair."""
import bpy,numpy as np,math
from mathutils.bvhtree import BVHTree
from scipy.ndimage import gaussian_filter1d as g1
from fit import fit,MALE,load_obj
from glb import *
def one(b,n=1):
    w=np.zeros((n,len(names)))
    for k,x in (b.items() if isinstance(b,dict) else {b:1.}.items()): w[:,IDX[k]]=x
    return w
def sms(a,b,x): t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
class Body:
    def __init__(s,ts,**k):
        r=fit(ts,**k); s.r=r; s.v=r['v']; s.W=r['W']; s.F=np.array([f for f,g in zip(r['F'],r['G']) if g=='body']); s.FT=np.array([f for f,g in zip(r['FT'],r['G']) if g=='body']); s.T=np.concatenate([s.F[:,[0,1,2]],s.F[:,[0,2,3]]]); s.trees={}
        s.N=vnorm(s.v,s.T); s.full=BVHTree.FromPolygons([tuple(p) for p in s.v],[tuple(map(int,f)) for f in s.T])
    def tree(s,bones,th=.5):
        k=(tuple(bones),th)
        if k not in s.trees: m=s.W[:,[IDX[b] for b in bones]].sum(1); t=s.T[m[s.T].min(1)>th]; s.trees[k]=BVHTree.FromPolygons([tuple(p) for p in s.v],[tuple(map(int,f)) for f in t])
        return s.trees[k]
    def weights(s,P,keep=None):
        """blend of the nearest skin"""
        o=np.zeros((len(P),len(names)))
        for i,p in enumerate(P):
            _,_,fi,_=s.full.find_nearest(tuple(p)); t=s.T[fi]; d=1/(np.linalg.norm(s.v[t]-p,axis=1)+1e-4); o[i]=(s.W[t]*d[:,None]).sum(0)/d.sum()
        if keep is not None: m=np.zeros(len(names)); m[[IDX[k] for k in keep]]=1; q=o*m; b=q.sum(1)<1e-3; q[b]=one(keep[0])[0]; o=q/q.sum(1,keepdims=True)
        return o
    def radii(s,tree,C,U,V,nt,smooth=(1.,1.)):
        """distance to the outermost skin around each centre"""
        R=np.full((len(C),nt),np.nan)
        for i,c in enumerate(C):
            for j in range(nt):
                a=2*math.pi*j/nt; d=U*math.cos(a)+V*math.sin(a); h=tree.ray_cast(tuple(c+d*.45),tuple(-d),.45)
                if h[0] is not None: R[i,j]=.45-h[3]
        for i in range(len(C)):
            b=np.isnan(R[i])
            if b.all(): continue
            if b.any(): x=np.arange(nt); R[i,b]=np.interp(x[b],np.r_[x[~b]-nt,x[~b],x[~b]+nt],np.tile(R[i,~b],3))
        for i in range(len(C)):
            if np.isnan(R[i]).any(): ok=[k for k in range(len(C)) if not np.isnan(R[k]).any()]; R[i]=R[min(ok,key=lambda k:abs(k-i))]
        return g1(g1(R,smooth[1],axis=1,mode='wrap'),smooth[0],axis=0,mode='nearest')
def gridf(n,m,wrap,flip=False,mask=None):
    f=[]
    for i in range(n-1):
        for j in range(m if wrap else m-1):
            if mask is not None and not mask[i,j]: continue
            a,b,c,d=i*m+j,i*m+(j+1)%m,(i+1)*m+(j+1)%m,(i+1)*m+j; f+=[(a,b,c),(a,c,d)] if not flip else [(a,c,b),(a,d,c)]
    return f
def tube(g,P,r,w,closed=True,seg=5,uvs=4.):
    """a rolled edge along a line"""
    P=np.asarray(P,float); n=len(P); T=(np.roll(P,-1,0)-np.roll(P,1,0)) if closed else np.gradient(P,axis=0); T/=np.maximum(np.linalg.norm(T,axis=1,keepdims=True),1e-9); c=P.mean(0); A=P-c; A-=T*(A*T).sum(1,keepdims=True); A/=np.maximum(np.linalg.norm(A,axis=1,keepdims=True),1e-9); B=np.cross(T,A)
    if closed: P=np.vstack([P,P[:1]]);A=np.vstack([A,A[:1]]);B=np.vstack([B,B[:1]]);w=np.vstack([w,w[:1]]);n+=1
    L=np.r_[0,np.cumsum(np.linalg.norm(np.diff(P,axis=0),axis=1))]; th=2*np.pi*np.arange(seg+1)/seg
    N=(A[:,None]*np.cos(th)[None,:,None]+B[:,None]*np.sin(th)[None,:,None]); V=P[:,None]+N*r; uv=np.stack([np.repeat(L[:,None],seg+1,1)*uvs,np.repeat((th*r)[None],n,0)*uvs],-1); f=np.array(gridf(n,seg+1,False)); V=V.reshape(-1,3);N=N.reshape(-1,3)
    if (np.cross(V[f[0,1]]-V[f[0,0]],V[f[0,2]]-V[f[0,0]])@N[f[0,0]])<0: f=f[:,[0,2,1]]
    g.add(V,f,uv.reshape(-1,2),np.repeat(w,seg+1,0),N)
def ball(g,c,r,w,seg=10,rows=6,uvs=4.,R=None):
    r=np.ones(3)*r; th=np.linspace(0,np.pi,rows+1);ph=np.linspace(0,2*np.pi,seg+1); a,b=np.meshgrid(th,ph,indexing='ij'); d=np.stack([np.sin(a)*np.cos(b),np.cos(a),np.sin(a)*np.sin(b)],-1); V=d*r;N=d/r;N/=np.linalg.norm(N,axis=-1,keepdims=True)
    if R is not None: V=V@R.T;N=N@R.T
    g.add((V+c).reshape(-1,3),fixf(gridf(rows+1,seg+1,False),(V+c).reshape(-1,3),N.reshape(-1,3)),np.stack([b*r[0],a*r[1]],-1).reshape(-1,2)*uvs,np.repeat(w,(rows+1)*(seg+1),0),N.reshape(-1,3))
def fixf(f,V,N):
    f=np.array(f); fn=np.cross(V[f[:,1]]-V[f[:,0]],V[f[:,2]]-V[f[:,0]]); m=(fn*N[f].sum(1)).sum(1)<0; f[m]=f[m][:,[0,2,1]]; return f
def plate(g,O,w,wrap,th=.003,uvs=4.,trim=None,tr=.0026,tw=None,trims=(1,1,1,1),mask=None):
    """a sheet of metal or hide from a grid of points facing outward, with thickness and rolled edges"""
    n,m=O.shape[:2]; V=O.reshape(-1,3); F=np.array(gridf(n,m,wrap,mask=mask)); N=vnorm(V,F); c=O.mean((0,1)); 
    if (N*(V-c)).sum()<0: F=F[:,[0,2,1]];N=-N
    du=np.linalg.norm(np.diff(O,axis=1),axis=2).mean(0); u=np.r_[0,np.cumsum(du)]; dv=np.linalg.norm(np.diff(O,axis=0),axis=2).mean(1); v=np.r_[0,np.cumsum(dv)]; UV=np.stack(np.meshgrid(u,v,indexing='xy'),-1)*uvs
    if wrap: # doubled seam so the texture does not run backwards
        O2=np.concatenate([O,O[:,:1]],1); w2=np.concatenate([w.reshape(n,m,-1),w.reshape(n,m,-1)[:,:1]],1).reshape(n*(m+1),-1); N2=np.concatenate([N.reshape(n,m,3),N.reshape(n,m,3)[:,:1]],1).reshape(-1,3); u=np.r_[u,u[-1]+np.linalg.norm(O[:,0]-O[:,-1],axis=1).mean()]; k=max(1,round(u[-1]*uvs))/(u[-1]*uvs); UV=np.stack(np.meshgrid(u*k,v,indexing='xy'),-1)*uvs; V=O2.reshape(-1,3);w_=w2;N_=N2;F=fixf(gridf(n,m+1,False,mask=mask),V,N_)
    else: w_=w;N_=N
    g.add(V,F,UV.reshape(-1,2),w_,N_)
    if th>0: g.add(V-N_*th,F[:,[0,2,1]],UV.reshape(-1,2),w_,-N_)
    if trim is not None:
        W=w.reshape(n,m,-1); E=[(O[0],W[0],wrap,trims[0]),(O[-1],W[-1],wrap,trims[1])]
        if not wrap: E+=[(O[:,0],W[:,0],False,trims[2]),(O[:,-1],W[:,-1],False,trims[3])]
        for P,ww,cl,on in E:
            if on: tube(trim,P,tr,ww,cl)
def limb(b,bones,A,B,up,t,nt,off,smooth=(1.,1.),arc=None,th=.5):
    """grid of points around a limb: t runs from joint A to joint B; off(t, angle) in metres; angle 0 is 'up'"""
    A,B,up=map(np.asarray,(A,B,up)); d=(B-A)/np.linalg.norm(B-A); U=up-d*(up@d); U/=np.linalg.norm(U); V=np.cross(d,U); C=np.array([A+(B-A)*x for x in t]); R=b.radii(b.tree(bones,th),C,U,V,48,smooth)
    a=2*np.pi*np.arange(nt)/nt if arc is None else np.linspace(arc[0],arc[1],nt); r=np.stack([np.interp(a%(2*np.pi),2*np.pi*np.arange(49)/48,np.r_[q,q[:1]]) for q in R]); r=r+np.array([[off(x,(y+np.pi)%(2*np.pi)-np.pi) for y in a] for x in t])
    return C[:,None]+(U*np.cos(a)[:,None]+V*np.sin(a)[:,None])[None]*r[...,None]
def bake_ao(meshes,skip=(),dist=.12,samples=48,only=None):
    """ambient shade from the figure itself, kept in vertex colours"""
    Vs=[];Fs=[];k=0
    for nm,ps in meshes.items():
        for mn,g in ps.items():
            if mn in skip: continue
            Vs.append(g['v']);Fs.append(g['f']+k);k+=len(g['v'])
    V=np.concatenate(Vs);F=np.concatenate(Fs); T=BVHTree.FromPolygons(V.tolist(),F.tolist()); r=np.random.default_rng(1); D=r.normal(size=(samples,3));D/=np.linalg.norm(D,axis=1,keepdims=True)
    for nm,ps in meshes.items():
        if only and nm not in only: continue
        for mn,g in ps.items():
            if mn in skip: continue
            o=np.ones(len(g['v']))
            for i,(p,n) in enumerate(zip(g['v'],g['n'])):
                d=D*np.sign(D@n)[:,None]; q=p+n*.0025; s=0.;tw=0.
                for e in d:
                    c=e@n; h=T.ray_cast(tuple(q),tuple(e),dist); tw+=c; s+=c*(1 if h[0] is None else (h[3]/dist)**1.0*.9)
                o[i]=s/tw
            g['c']=g['c']*np.clip(o,0,1)[:,None]**1.25
