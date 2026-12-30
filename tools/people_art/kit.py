"""The character workshop: one human base, and everything that can be put on it.
Every method adds geometry to a named part (hidden or shown in the game) under a material called "<texture set>:<tint slot>"."""
import os,sys,types,json
sys.path.insert(0,'tools/slice_art')
from head import *
UP=np.array([0,1.,0]);FW=np.array([0,0,1.]);RT=np.array([1.,0,0])
TOR=['Hips','Spine','Chest','UpperChest','LeftShoulder','RightShoulder','LeftUpperLeg','RightUpperLeg','Neck']
NECK={q[0]:q for q in json.load(open('tools/slice_art/skel.json'))}['Neck'][2][3][1]   # the man's, which the plate was drawn on
wrap=lambda a:(a+np.pi)%(2*np.pi)-np.pi
unit=lambda v:v/np.maximum(np.linalg.norm(v,axis=-1,keepdims=True),1e-9)
def fbm(p,f,seed=0,oct=3):
    r=np.random.default_rng(seed); o=np.zeros(len(p))
    for i in range(oct):
        w=unit(r.normal(size=(9,3)))*f*2**i; o+=np.sin(p@w.T+r.uniform(0,6.28,9)).sum(1)/3*.55**i
    return o
def weld(v):
    _,i,inv=np.unique(np.round(v*20000).astype(np.int64),axis=0,return_index=True,return_inverse=True); return i,inv.reshape(-1)
def clip(g,s):
    """keep the part of a mesh where s>0, cutting triangles cleanly along the line"""
    f=g['f'];k=s[f]>0;n=k.sum(1); A={q:[g[q]] for q in ('v','n','uv','w','c')}; base=len(g['v']); new={}; F=[f[n==3]]; add=[]
    def cut(a,b):
        e=(min(a,b),max(a,b))
        if e not in new: new[e]=base+len(add); add.append((e[0],e[1],s[e[0]]/(s[e[0]]-s[e[1]])))
        return new[e]
    ex=[]
    for t,kk,m in zip(f[(n>0)&(n<3)],k[(n>0)&(n<3)],n[(n>0)&(n<3)]):
        i=int(np.argmax(kk) if m==1 else np.argmin(kk)); a,b,c=t[i],t[(i+1)%3],t[(i+2)%3]; p,q=cut(a,b),cut(a,c); ex+=[(a,p,q)] if m==1 else [(p,b,c),(p,c,q)]
    if ex: F.append(np.array(ex))
    if add:
        a=np.array([x[0] for x in add]);b=np.array([x[1] for x in add]);t=np.array([x[2] for x in add])[:,None]
        for q in A: A[q].append(g[q][a]*(1-t)+g[q][b]*t)
    F=np.concatenate(F); o={q:np.concatenate(x) for q,x in A.items()}; used=np.unique(F); rm=np.zeros(len(o['v']),int); rm[used]=np.arange(len(used)); o={q:x[used] for q,x in o.items()}; o['f']=rm[F]; return o
def rims(g,least=8):
    """the open edges of a mesh, as closed lines"""
    i,inv=weld(g['v']); f=inv[g['f']]; f=f[(f[:,0]!=f[:,1])&(f[:,1]!=f[:,2])&(f[:,0]!=f[:,2])]; e=np.concatenate([f[:,[0,1]],f[:,[1,2]],f[:,[2,0]]]); k={}
    for a,b in e: k[(a,b)]=k.get((a,b),0)+1
    nx={a:b for a,b in k if (b,a) not in k}; out=[]
    while nx:
        a,b=nx.popitem(); L=[a]
        while b in nx: L.append(b); b=nx.pop(b)
        if len(L)>=least: out.append(i[np.array(L)])
    return out
MAN={'macrodetails/caucasian-male-young':1.,'macrodetails/universal-male-young-maxmuscle-averageweight':.35,'macrodetails/universal-male-young-averagemuscle-averageweight':.65,'macrodetails/proportions/male-young-averagemuscle-averageweight-idealproportions':.6}
WOMAN={'macrodetails/caucasian-female-young':1.,'macrodetails/universal-female-young-maxmuscle-averageweight':.25,'macrodetails/universal-female-young-averagemuscle-averageweight':.75,'macrodetails/proportions/female-young-averagemuscle-averageweight-idealproportions':.6}
class Person:
    def __init__(s,targets,female=False,cross=1.,seed=1):
        T={k:v for k,v in targets.items() if os.path.exists(MASK+'../targets/'+k.replace('*','l-')+'.target.gz') or print('no target',k)}
        s.b=Body(T,cross=cross); s.fem=female; s.M={}; s.rng=np.random.default_rng(seed); landmarks(s.b); b=s.b
        s.G_=np.array(b.r['G']); s.F_=b.r['F']; s.FT_=b.r['FT']; s.eyes=[]
        for k in ('helper-l-eye','helper-r-eye'): ii=sorted({i for f,q in zip(s.F_,s.G_) if q==k for i in f}); P=b.v[ii]; s.eyes.append(((P.min(0)+P.max(0))/2,np.ptp(P[:,1])/2))
        s.o=np.array([0,s.eyes[0][0][1]-1.6660,s.eyes[0][0][2]-.0678]); s.HT=b.tree(['Head'],.4); s.tights=s._group('helper-tights'); s.neck=s.J('Neck'); s._t={}; s.over_ok=True
        hd=b.v[(b.W[:,IDX['Head']]>.6)&(np.arange(len(b.v))<13380)]; s.top=hd[:,1].max()
    def _group(s,g): i=np.where(s.G_==g)[0]; return np.array([s.F_[k] for k in i]),np.array([s.FT_[k] for k in i])
    def J(s,n): return np.array(SK[IDX[n]][2][3])
    def G(s,node,mat): return s.M.setdefault(node,{}).setdefault(mat,Geo())
    def put(s,node,mat,g,uvs=1.): s.G(node,mat).add(g['v'],g['f'],g['uv']*uvs,g['w'],g['n'],g['c'])
    # ------------------------------------------------------------ skin, eyes, hair
    def head(s,node='Head',mat='skin_head:skin',levels=1,tex=None,lashes=True,brow='5a3d28',brows=1.,wet=True,**k):
        b=s.b; cen=b.v[b.F].mean(1); hw=b.W[:,IDX['Head']]+b.W[:,IDX['Neck']]; vis=(hw[b.F].min(1)>.05)&(cen[:,1]>s.neck[1]-.075); g=submesh(b,vis,headuv,levels); s.hg=g
        if tex and '--notex' not in sys.argv: s.skin_head(tex,**k)
        s.put(node,mat,g); w=one('Head')
        for c,r in s.eyes: eye(s.G(node,'eye:iris'),s.G(node,'wet:') if wet else Geo(),c,r,w,24 if levels else 14,16 if levels else 8)
        hc=srgb(brow); near=s.near; rng=s.rng; eb=s.G(node,'fibre:hair')
        for sd in (1,-1):
            for i in range(int(420*brows)):
                u=rng.random()**.85; x=.0125+.040*u; y=1.6805+(.0085 if not s.fem else .0105)*np.sin(u*2.0)-.0022*u*u+rng.normal()*(.0021 if not s.fem else .0014)*(1.1-u*.65); q,n=near(np.array([sd*x,y,.10])+s.o); q=q+n*.0004; d=np.array([sd*(.35+.75*u),.95-1.25*u,0])+rng.normal(size=3)*.18; d-=n*(d@n); d/=np.linalg.norm(d); t=np.linspace(0,1,4)[:,None]; fibre(eb,q+d*rng.uniform(.0055,.0095)*t+n*(.0010*np.sin(t*3)),.00022/max(brows,.3)**.7,w,np.ones(3)*rng.uniform(.34,.66))
        if lashes:
            for k_ in ('helper-l-eyelashes-1','helper-l-eyelashes-2','helper-r-eyelashes-1','helper-r-eyelashes-2'):
                P=b.v[sorted({i for f,q in zip(s.F_,s.G_) if q==k_ for i in f})]; low=k_.endswith('1'); c=s.eyes[0 if '-l-' in k_ else 1][0]; R=np.linalg.norm(P-c,axis=1); root=P[R<np.median(R)]; root=root[np.argsort(root[:,0])]
                if len(root)<3: continue
                for i in range(int((110 if not low else 40)*(1.3 if s.fem else 1))):
                    u=rng.random()*(len(root)-1); j=int(u); p=root[j]*(1-u+j)+root[j+1]*(u-j); d=(p-c)*[.9,.5,1.1]; d/=np.linalg.norm(d); L=rng.uniform(.0045,.0075)*(.55 if low else 1.25 if s.fem else 1); t=np.linspace(0,1,4)[:,None]; fibre(s.G(node,'fibre:lash'),p+d*L*t+np.array([0,(-1 if low else 1)*.0038,0])*t*t,.00016,w,np.array([.05,.035,.03]))
        return g
    def near(s,p): q,n,_,_=s.HT.find_nearest(tuple(p)); return np.array(q),np.array(n)
    def skin_head(s,name,N=2048,**k):
        """the painter thinks in the first knight's coordinates, so the face is moved there for it"""
        g=dict(s.hg); g['v']=g['v']-s.o; L=dict(s.b.land); lips=s.b.lips; s.b.land={q:v-s.o for q,v in L.items()}; s.b.lips=lambda p:lips(p+s.o.astype(p.dtype)); human_skin(name,g,s.b,N=N,scalp=False,**k); q=cv2.imread(OUT+name+'_nor_gl.webp'); cv2.imwrite(OUT+name+'_nor_gl.webp',cv2.resize(q,(N//2,N//2),interpolation=cv2.INTER_AREA),[cv2.IMWRITE_WEBP_QUALITY,86]); q=cv2.imread(OUT+name+'_arm.webp'); cv2.imwrite(OUT+name+'_arm.webp',cv2.resize(q,(N//4,N//4),interpolation=cv2.INTER_AREA),[cv2.IMWRITE_WEBP_QUALITY,82]); s.b.land=L; s.b.lips=lips
    def skin(s,field,node='Body',mat='skin_body:skin',levels=0,lift=0.):
        """bare skin wherever field(p)>0"""
        b=s.b; g=submesh(b,np.ones(len(b.F),bool),lambda t,F:t*1.,levels) if ('sk',levels) not in s._t else s._t[('sk',levels)]; s._t[('sk',levels)]=g; hd=b.W; q=clip(g,field(g['v'])); s.put(node,mat,q); return q
    def hairline(s,p):
        p=p-s.o; x,y,z=np.abs(p[...,0]),p[...,1],p[...,2]; front=(1.737 if s.fem else 1.735)-.35*np.clip(x-.030,0,1)-.003*np.cos(x*120); back=1.612; k=sms(.045,.005,z); line=front*(1-k)+back*k; sd=(x>.055)*(z<.045)*(z>-.005); line=np.where(sd>0,np.minimum(line,1.700-(z<.02)*.03),line); ear=np.exp(-(((y-1.655)/.034)**2+((z+.006)/.022)**2)); return sms(-.004,.006,y-line)*(1-sms(.3,.6,ear*(x>.066)))
    def roots(s,n,field):
        b=s.b; t=b.T[(b.W[:,IDX['Head']][b.T].min(1)>.4)]; a=np.linalg.norm(np.cross(b.v[t[:,1]]-b.v[t[:,0]],b.v[t[:,2]]-b.v[t[:,0]]),axis=1); m=n*14; c=s.rng.choice(len(t),m,p=a/a.sum()); ba=s.rng.dirichlet([1,1,1],m); P=(b.v[t[c]]*ba[...,None]).sum(1); f=field(P); P=P[f>.5]; return P[s.rng.choice(len(P),min(n,len(P)),replace=False)]
    def scalp(s,node='Hair',mat='scalp:hair'):
        g=s.hg; q=clip(g,s.hairline(g['v'])-.35); q['v']=q['v']+q['n']*.0012; q['c']=np.ones_like(q['v'])*.62; s.put(node,mat,q)
    def hang(s,q):
        """long hair follows the head at the top and the shoulders further down"""
        k=sms(1.56,1.44,q[:,1]-s.o[1])[:,None]*.75; return one('Head',len(q))*(1-k)+one('UpperChest',len(q))*k
    def strand(s,p,dirf,L,K,h,w0,w1,shade,node,mat,tuft=None,grav=0.,free=0.,taper=.75):
        """one lock grown from p: it hugs the head up to height h, then falls"""
        q,n=s.near(p); pl=[];nl=[]; d=None; full=s.b.full
        for i in range(K):
            u=i/(K-1); hh=.0012+h*np.sin(min(u*2.2,1.57))
            if i==0 or u<=1-free: 
                if i: q,n2=s.near(q); n=unit(n2*.6+n*.4)
                c=q+n*hh
            else:
                c,nb,_,dd=full.find_nearest(tuple(cc)); c=np.array(c);nb=np.array(nb); side=(cc-c)@nb; m=h*.8+.004
                if side<m: c=cc+nb*(m-side); 
                else: c=cc
                n=unit(n*.7+nb*.3)
            pl.append(c);nl.append(n.copy()); e=dirf(c-s.o,u); e=e if d is None else d*.45+unit(e)*.55
            if grav: e=unit(e)+np.array([0,-grav*u,0])
            if u<=1-free: e=e-n*(e@n)
            d=unit(e); cc=c+d*L/(K-1); q=c-n*hh+d*L/(K-1)
        P=np.array(pl); lock(s.G(node,mat),P,np.array(nl),w0,w1,one('Head'),np.ones(3)*shade,int(tuft if tuft is not None else s.rng.integers(0,4)))
        G=s.G(node,mat); G.w[-1]=s.hang(G.v[-1])
    def hair(s,style='swept',node='Hair',dense=1.,long_=1.):
        mat='hair:hair'; r=s.rng; s.scalp(node); sg=lambda x:np.sign(x) if abs(x)>1e-6 else 1.
        def swept(p,u):
            x,y,z=p; top=sms(1.70,1.755,y); side=np.array([sg(x)*.10,-.95,-.55]); fr=np.array([sg(x+.018)*.50,.42 if z>.03 else -.05,-1.]); bk=np.array([x*2.,-1.,-.25]); k=sms(-.03,-.09,z); return (side*(1-top)+fr*top)*(1-k)+bk*k
        def parted(p,u):
            x,y,z=p; q=x-.022; return np.array([sg(q)*(1.1 if y>1.735 else .28),-.35-1.1*sms(1.76,1.70,y),.10*sms(.02,.07,z)-.45*sms(.03,-.03,z)])
        def back(p,u): x,y,z=p; return np.array([x*1.2,.15 if z>.05 else -.35-.6*sms(1.70,1.62,y),-1.])
        def tousle(p,u): x,y,z=p; return swept(p,u)*np.array([1,.7,.55])+np.array([np.sin(z*60+y*40)*.45,.12,np.cos(x*50)*.35])
        n=lambda k:int(k*dense)
        if style in ('swept','tousled'):
            df=swept if style=='swept' else tousle
            for ly,(c,L,h,w) in enumerate(((520,.052,.0032,.017),(560,.064,.0085,.018),(380,.074,.0140,.017))):
                for p in s.roots(n(c),s.hairline): lo=sms(1.70,1.63,p[1]-s.o[1]); j=r.normal(size=3)*.2; s.strand(p,lambda q,u:df(q,u)+j,L*r.uniform(.75,1.2)*(1-.5*lo),5,h*(1-.7*lo)*(1.25 if style=='tousled' else 1),w/dense**.5,w*.7,r.uniform(.55,1.1)*(.74+.13*ly),node,mat)
        elif style=='crop':
            for ly,(c,L,h,w) in enumerate(((700,.026,.0022,.014),(700,.030,.0050,.014))):
                for p in s.roots(n(c),s.hairline): j=r.normal(size=3)*.3; s.strand(p,lambda q,u:swept(q,u)+j,L*r.uniform(.75,1.2),4,h,w/dense**.5,w*.7,r.uniform(.6,1.05)*(.8+.1*ly),node,mat)
        elif style in ('long','bob','wild'):
            Lm={'long':.40,'bob':.23,'wild':.30}[style]*long_
            for ly,(c,h,w) in enumerate(((420,.0035,.022),(520,.0095,.023),(330,.0150,.021))):
                for p in s.roots(n(c),s.hairline):
                    q=p-s.o; j=r.normal(size=3)*(.10 if style!='wild' else .34); L=Lm*r.uniform(.82,1.08)*(.62+.38*sms(1.62,1.76,q[1]))*(1 if q[2]<.05 or style!='wild' else .7)
                    s.strand(p,lambda c_,u:((parted(c_,u) if style!='wild' else back(c_,u)+np.array([sg(c_[0])*.75,.35*(1-u),0])) if u<.42 else np.array([c_[0]*1.2*(1-u)+sg(c_[0])*(.25*(style=='wild')+1.0*sms(.03,.07,c_[2])*sms(.060,.045,abs(c_[0]))),-1.,-.10+(-.55 if style=='wild' and c_[2]>-.02 else -.05)]))+j*(1-.4*u),L,9 if Lm>.25 else 7,h*(1 if style!='wild' else 1.5),w/dense**.5,w*.55,r.uniform(.6,1.1)*(.74+.12*ly),node,mat,free=.62,grav=.6)
        elif style in ('pony','bun','braid','knot'):
            tie=np.array([0,1.735,-.098]) if style=='pony' else np.array([0,1.700,-.105]) if style!='knot' else np.array([0,1.800,-.045])
            for ly,(c,h,w) in enumerate(((460,.0030,.019),(420,.0060,.018))):
                for p in s.roots(n(c),s.hairline):
                    D=np.linalg.norm(tie-(p-s.o)); j=r.normal(size=3)*.05; s.strand(p,lambda q,u:unit(tie-q)+j+np.array([0,.55,-.75])*sms(-.01,.05,q[2]),min(D*1.05,.21),6,h,w/dense**.5,w*.6,r.uniform(.6,1.08)*(.8+.1*ly),node,mat)
            at=tie+s.o+np.array([0,0,-.012])
            if style in ('bun','knot'):
                R=.040 if style=='bun' else .034
                for i in range(n(150)):
                    a=r.uniform(0,6.28); ax=unit(np.array([r.normal()*.5,r.normal()*.5,1.]) if style=='bun' else np.array([r.normal()*.5,1.,r.normal()*.5])); u_=unit(np.cross(ax,[.3,.8,.5]));v_=np.cross(ax,u_); t=np.linspace(0,1.9,7)+a; rr=R*r.uniform(.72,1.)*np.sqrt(1-r.uniform(-.6,.6)**2); P=at+ax*r.uniform(-.018,.018)+(u_*np.cos(t)[:,None]+v_*np.sin(t)[:,None])*rr; lock(s.G(node,mat),P,unit(P-at),.016/dense**.5,.010,one('Head'),np.ones(3)*r.uniform(.6,1.05),int(r.integers(0,3)))
                ball(s.G(node,'scalp:hair'),at,R*.72,one('Head'),10,6)
            else:
                L=(.30 if style=='pony' else .42)*long_
                if style=='pony':
                    for i in range(n(170)):
                        a=r.uniform(0,6.28); o=np.array([np.cos(a),np.sin(a),0])*.012; t=np.linspace(0,1,9)[:,None]; l=L*r.uniform(.75,1.05); sp=np.array([np.cos(a)*.030,0,np.sin(a)*.022]); P=at+o*(1-t)+np.array([0,.020,-.055])*np.sin(np.minimum(t*3.2,3.14))*(1-t*.3)+np.array([0,-l,-.040])*t**1.15+sp*np.sin(t*2.6); k0=len(s.G(node,mat).v); lock(s.G(node,mat),P,unit(np.array([np.cos(a),0,np.sin(a)])+np.zeros((9,3))),.020/dense**.5,.010,one('Head'),np.ones(3)*r.uniform(.6,1.1),int(r.integers(0,4))); s.G(node,mat).w[k0]=s.hang(s.G(node,mat).v[k0])
                else:
                    t=np.linspace(0,1,40); c=at+np.stack([0*t,-L*t+.012*np.sin(np.minimum(t*6,3.14)),-.030*np.sin(np.minimum(t*4,2.6))-.02*t],1); amp=.0165*(1-.45*t)
                    for k_ in range(3): ph=t*L*62+k_*2*np.pi/3; P=c+np.stack([np.sin(ph)*amp,0*t,np.sin(ph*2)*amp*.55],1); tube(s.G(node,'braid:hair'),P,.0125,s.hang(P),False,7,uvs=9)
                    for i in range(26): a=r.uniform(0,6.28); P=c[-1]+np.linspace(0,1,4)[:,None]*np.array([np.cos(a)*.016,-.055,np.sin(a)*.012]); lock(s.G(node,mat),P,np.tile([np.cos(a),0,np.sin(a)],(4,1)),.014,.006,one('Head'),np.ones(3)*r.uniform(.6,1),3); s.G(node,mat).w[-1]=s.hang(P.repeat(3,0))
                    tube(s.G(node,'leather:tie'),c[-2]+np.stack([np.cos(np.arange(10)*.628)*.013,0*np.arange(10),np.sin(np.arange(10)*.628)*.011],1),.004,s.hang(np.tile(c[-2],(10,1))),True,5)
                tube(s.G(node,'leather:tie'),at+np.stack([np.cos(np.arange(12)*.5236)*.017,np.sin(np.arange(12)*.5236)*.017,0*np.arange(12)-.006],1),.0045,one('Head',12),True,5)
        elif style=='fringe':   # what is left round the back of a bald head
            for p in s.roots(n(520),lambda P:s.hairline(P)*sms(1.715,1.700,P[:,1]-s.o[1])*sms(.02,-.01,P[:,2]-s.o[2])): s.strand(p,swept,.032*r.uniform(.7,1.2),4,.004,.015,.010,r.uniform(.6,1.05),node,mat)
    def beard(s,L=.03,node='Beard',dense=1.,stache=True,point=.6):
        """L is how far it reaches below the chin"""
        lm={k:v-s.o for k,v in s.b.land.items()}; r=s.rng; my=lm['mouth'][1]; lips=s.b.lips
        def field(P):
            q=P-s.o; ax=np.abs(q[:,0]); y,z=q[:,1],q[:,2]; jaw=sms(my-.006,my-.014,y)*sms(1.535,1.548,y)*sms(.0,.03,z); side=sms(.048,.060,ax)*sms(1.660,1.64,y)*sms(1.55,1.57,y)*sms(.000,.014,z)*sms(.062,.050,z); return np.maximum(jaw,side)*(1-lips(P))
        for ly in range(3):
            for p in s.roots(int((260,340,240)[ly]*dense),field):
                q=p-s.o; mid=np.exp(-(q[0]/.034)**2)*sms(.03,.07,q[2]); l=(.016+L*(1-point+point*mid)*sms(1.66,1.60,q[1]))*r.uniform(.8,1.15); j=r.normal(size=3)*.16
                s.strand(p,lambda c,u:np.array([-c[0]*(3+8*u*point)*(L>.05)+np.sign(c[0])*.1,-1.,.34*(1-u)])+j,l,5 if L<.05 else 7,.004+.005*ly,.013/dense**.5,.007,r.uniform(.55,1.05)*(.78+.12*ly),node,'hair:hair',free=.7 if l>.03 else .4,grav=.4)
        if stache:
            for i in range(int(230*dense)):
                x=r.uniform(-1,1)*.029; p,n=s.near(np.array([x,my+.0105-.10*abs(x)+r.normal()*.0016,.12])+s.o); d=np.array([np.sign(x)*1.,-.55-.5*(abs(x)>.02),.10]); s.strand(p,lambda c,u:d,.017*r.uniform(.8,1.4),4,.0042,.0085/dense**.5,.004,r.uniform(.6,1.05),node,'hair:hair')
    # ------------------------------------------------------------ sewn clothes: cut from a shell round the whole body
    def garment(s,field,node,mat,off=.008,fold=.004,smooth=8,levels=1,hem='',hr=.0035,uvs=5.,seed=0,th=0.,keep=None,folds=None):
        key=('g',levels,smooth)
        if key not in s._t:
            g=submesh(types.SimpleNamespace(v=s.b.v,F=s.tights[0],FT=s.tights[1],r=s.b.r,W=s.b.W),np.ones(len(s.tights[0]),bool),lambda t,F:t*1.,levels); i,inv=weld(g['v']); V=g['v'][i]; f=inv[g['f']]; e=np.unique(np.sort(np.concatenate([f[:,[0,1]],f[:,[1,2]],f[:,[2,0]]]),1),axis=0)
            c=np.zeros(len(V)); np.add.at(c,e[:,0],1);np.add.at(c,e[:,1],1)
            def relax(V,k):
                for _ in range(k): a=np.zeros_like(V); np.add.at(a,e[:,0],V[e[:,1]]);np.add.at(a,e[:,1],V[e[:,0]]); V=V*.5+a/c[:,None]*.5
                return V
            # smooth away the body's own relief, but never let the cloth sink into it: what is pushed out is smoothed as well
            for turn in range(3 if smooth>10 else 1):
                V=relax(V,smooth); n0=vnorm(V,f); up=np.zeros(len(V))
                for q in range(len(V)):
                    h,n,_,d=s.b.full.find_nearest(tuple(V[q])); k=(V[q]-np.array(h))@np.array(n); up[q]=max(.004-k,0)
                up=relax(up[:,None],3)[:,0]*1.5; V=V+n0*up[:,None]
            s._t[key]=(g,V,inv,f)
        g,V,inv,f=s._t[key]; g=dict(g); n=vnorm(V,f); o=off(V) if callable(off) else np.full(len(V),off)
        a=np.abs(V[:,0]); arm=sms(.17,.24,a); st=np.stack([V[:,0]*(1.25-arm*.95),V[:,1]*(.30+arm*.95),V[:,2]*1.25],1); w=fbm(st,34,seed)*.75+fbm(st,75,seed+7,2)*.3; E=abs(s.J('LeftLowerArm')[0]); w=w+arm*(np.sin(a*150+V[:,2]*28+fbm(V,20,seed))*1.1*np.exp(-((a-E)/.055)**2)); K=s.J('LeftLowerLeg')[1]; w=w+(1-arm)*np.sin(V[:,1]*135+a*40+fbm(V,18,seed+3))*np.exp(-((V[:,1]-K)/.055)**2)
        if levels==0: w=fbm(st,13,seed)*.8+arm*(np.sin(a*95+V[:,2]*20)*.6*np.exp(-((a-E)/.06)**2))   # a coarse cloth can only hold broad folds
        if folds is not None: w=w+folds(V)
        V=V+n*(o+fold*w)[:,None]; g['v']=V[inv]; g['n']=vnorm(V,f)[inv]; q=clip(g,field(g['v']))
        if keep: q['w']=s.b.weights(q['v'],keep)
        s.put(node,mat,q,uvs)
        if th: s.G(node,mat).add(q['v']-q['n']*th,q['f'][:,[0,2,1]],q['uv']*uvs,q['w'],-q['n'],q['c']*.7)
        if hem:
            for L in rims(q): P=g1(q['v'][L],1.2,axis=0,mode='wrap'); tube(s.G(node,hem),P,hr,q['w'][L],True,6)
        return q
    def neckline(s,p,r,drop=0.,back=.0):
        """distance outside a round neck opening, cut lower at the front if asked"""
        c=s.neck+np.array([0,.0,.012]); d=p-c; f=np.clip(d[:,2],0,1); return np.sqrt((d[:,0])**2+(d[:,2]*1.05)**2+(np.minimum(d[:,1],0)*(.55 if not drop else .55/(1+drop*14*sms(.01,.07,f))))**2)-r
    def shirt(s,node,mat,sleeve=.60,y0=.93,neck=.072,drop=0.,off=.008,**k): # sleeve: distance of the cuff from the middle of the body
        return s.garment(lambda p:np.minimum(np.minimum(sleeve-np.abs(p[:,0]),np.where(np.abs(p[:,0])<.3,p[:,1]-y0,1.)),s.neckline(p,neck,drop)),node,mat,off,**k)
    def trousers(s,node,mat,y0=.12,y1=1.02,off=.007,**k): return s.garment(lambda p:np.where(np.abs(p[:,0])<.34,np.minimum(y1-p[:,1],p[:,1]-y0),-1.),node,mat,off,**k)
    def torso(s,y0,y1,n,nt,off,top=None,bot=None,keep=('Spine','Chest','UpperChest','Hips'),smooth=(1.2,1.6),arc=None):
        b=s.b; ys=np.linspace(min(y0,.86),y1,n+6); C=np.stack([0*ys,ys,np.interp(ys,[.8,.95,1.1,1.25,1.4,1.5],[-.035,-.035,-.02,-.02,-.03,-.03])],1); a=np.linspace(*arc,nt) if arc else 2*np.pi*np.arange(nt)/nt; k=('R',y0,y1,n,smooth)
        if k not in s._t: s._t[k]=b.radii(b.tree(TOR,.62),C,FW,RT,48,smooth)
        R=s._t[k]; O=np.zeros((n,nt,3)); X=2*np.pi*np.arange(49)/48
        for j,x in enumerate(a): yy=np.linspace(bot(x) if bot else y0,top(x) if top else y1,n); rr=np.array([np.interp(x%(2*np.pi),X,np.r_[q,q[:1]]) for q in R]); r=np.interp(yy,ys,rr)+np.array([off(y,x) for y in yy]); O[:,j]=np.stack([r*np.sin(x),yy,np.interp(yy,ys,C[:,2])+r*np.cos(x)],1)
        return O,b.weights(O.reshape(-1,3),keep)
    def belt(s,node='Belt',mat='leather:belt',y=1.045,h=.045,off=.024,metal='brass:trim',size=1.):
        O,_=s.torso(y,y+h,5,56,lambda y_,a:off); wt=one({'Spine':.5,'Hips':.5}); plate(s.G(node,mat),O,np.repeat(wt,280,0),True,.004,trim=s.G(node,mat),tr=.0026); z=O[2,0]
        if metal: q=np.array([[x,y_,0] for x,y_ in ((-.027,-.026),(.027,-.026),(.027,.026),(-.027,.026))])*size; q=np.concatenate([np.linspace(q[i],q[(i+1)%4],6)[:-1] for i in range(4)]); tube(s.G(node,metal),q+z+[0,0,.008],.0044,np.repeat(wt,20,0),True,8); tube(s.G(node,metal),np.array([[-.027*size,0,.009],[0,0,.012],[.027*size,0,.009]])+z,.003,np.repeat(wt,3,0),False,6)
        return O
    def hung(s,P,leg=.8):
        H=s.J('LeftUpperLeg')[1]; K=s.J('LeftLowerLeg')[1]; sd=sms(-.055,.055,P[:,0]); lg=np.minimum(leg*1.2,1.)*sms(H+.06,H-.16,P[:,1])*(.62+.38*sms(-.12,.02,P[:,2])); kn=sms(K+.05,K-.30,P[:,1])*.45*lg; w=np.zeros((len(P),len(names))); w[:,IDX['Hips']]=1-lg
        for S,q in (('Left',sd),('Right',1-sd)): w[:,IDX[S+'UpperLeg']]=(lg-kn)*q; w[:,IDX[S+'LowerLeg']]=kn*q
        return w
    def over(s,p,gap):
        """how far out the skirt already is under a point"""
        O=getattr(s,'sk',None)
        if O is None: return 0.
        d=O.reshape(-1,3)-[0,0,-.018]; a=np.arctan2(p[0],p[2]+.018); k=(np.abs(wrap(np.arctan2(d[:,0],d[:,2])-a))<.16)&(np.abs(d[:,1]-p[1])<.035); return np.hypot(d[k,0],d[k,2]).max()+gap if k.any() else 0.
    def skirt(s,node,mat,y=1.0,L=.45,r=(.165,.142),flare=.05,wave=1.,hem='',n=18,m=128,slit=None,seed=0,uvs=8.33,leg=.8,ragged=0.,back=1.,lift=0.,shoulder=.022,bell=0.):
        """cloth hung from the waist; slit=(centre angle, half width) leaves an opening"""
        a=2*np.pi*np.arange(m)/m if slit is None else np.linspace(slit[0]+slit[1],slit[0]+2*np.pi-slit[1],m); O=np.zeros((n,m,3)); rg=np.random.default_rng(seed); ph=rg.uniform(0,6,6); hipw=abs(s.J('LeftUpperLeg')[0])
        rag=ragged*(np.abs(np.sin(a*9+ph[0]))*.5+np.abs(np.sin(a*23+ph[1]))*.3+rg.random(m)*.2) if ragged else 0*a
        ys=np.linspace(max(y-L,.86),y,8); Oq,_=s.torso(max(y-min(L,.18),.84),y,6,48,lambda y_,q:.012)
        for i in range(n):
            u=i/(n-1); LL=L*(1+(back-1)*(1-np.cos(a))/2)-rag; yy=y-LL*u; f=(np.sin(a*11+ph[2]+.6*np.sin(a*3))*.55+np.sin(a*17+ph[3])*.30+np.sin(a*5+ph[4])*.35)*(.002+.021*wave*u**1.2); R=np.array(r)+flare*u**.9+shoulder*sms(.0,.30,u)
            O[i]=np.stack([np.sin(a)*(R[0]+f),yy+.006*np.sin(a*4+1)*u,-.018+np.cos(a)*(R[1]+f)+lift*u*np.clip(np.cos(a),0,1)],1)
        # keep it outside the hips
        for j in range(m):
            x=Oq[:,int(round((a[j]%(2*np.pi))/(2*np.pi)*48))%48]; rq=np.interp(O[:,j,1],x[:,1],np.hypot(x[:,0],x[:,2]+.018)); ro=np.hypot(O[:,j,0],O[:,j,2]+.018); k=np.where(O[:,j,1]>x[0,1],np.maximum(1,rq/np.maximum(ro,1e-6)),1); O[:,j,0]*=k; O[:,j,2]=(O[:,j,2]+.018)*k-.018
        if bell: # thick thighs: never narrower than the hip above it, and wider with every row
            R_=np.hypot(O[...,0],O[...,2]+.018); hip=R_[:max(2,n//3)].max(0); T=np.maximum(R_,(hip+bell)*sms(0.,.35,np.linspace(0,1,n))[:,None]); q_=T/np.maximum(R_,1e-6); O[...,0]*=q_; O[...,2]=(O[...,2]+.018)*q_-.018
        for _ in range(2): O[1:-1]=O[1:-1]*.5+(O[:-2]+O[2:])*.25
        w=s.hung(O.reshape(-1,3),leg); s.sk=np.concatenate([getattr(s,'sk',np.zeros((0,3))),O.reshape(-1,3)])
        W=w.reshape(n,m,-1); plate(s.G(node,mat),O,w,slit is None,0,uvs=uvs)
        if hem: c=np.array([0,0,-.018]); H_=O[-2:]*1.; H_=np.concatenate([O[-2:-1]*.0+O[-1:]+(O[-2:-1]-O[-1:])*min(1.,.028/max(L/(n-1),.001)),O[-1:]+[0,-.001,0]]); H_=H_+(H_-c)*[.012,0,.012]; plate(s.G(node,hem),H_,np.concatenate([W[-1],W[-1]]),slit is None,.0012,uvs=uvs)
        if hem and slit is not None:
            for e in (slice(0,2),slice(-2,None)): q=O[:,e].copy(); q=q+(q-[0,0,-.018])*[.012,0,.012]; plate(s.G(node,hem),q,W[:,e].reshape(2*n,-1),False,.0012,uvs=uvs)
        return O
    def panel(s,node,mat,y=1.0,L=.44,w0=.10,w1=.13,hem='',front=True,z=.028,emblem=None,uvs=8.33):
        """a tabard tail hung from the belt"""
        n,m=16,15; O=np.zeros((n,m,3)); sg=1 if front else -1; Q,_=s.torso(.86,y,8,48,lambda y_,a:z); prof=Q[:,0 if front else 24]
        for i in range(n): u=i/(n-1); v=np.linspace(-1,1,m); yy=y-L*u; z0=np.interp(yy,prof[:,1],prof[:,2]) if front else np.interp(yy,prof[:,1],prof[:,2]); z0+=sg*(.010+.035*u); O[i]=np.stack([v*(w0+(w1-w0)*u),yy-.018*(1-np.abs(v))*u*u*1.5,z0-sg*np.abs(v)**2*(.028+.008*u)+sg*np.sin(v*7+.5)*.005*u],1)
        for i in range(n):
            for j in range(m): r=s.over(O[i,j],.012); O[i,j,2]=max(O[i,j,2],np.sqrt(max(r*r-O[i,j,0]**2,0))-.018) if front else O[i,j,2]
        O[:,:,2]=g1(O[:,:,2],1.,axis=1,mode='nearest'); W=s.hung(O.reshape(-1,3)); plate(s.G(node,mat),O,W,False,.0015,uvs=uvs)
        if hem:
            Wg=W.reshape(n,m,-1); up=np.array([0,0,sg*.0022])
            for part,ww in ((O[-2:],Wg[-2:]),(O[:,:2],Wg[:,:2]),(O[:,-2:],Wg[:,-2:])): plate(s.G(node,hem),part+up,ww.reshape(-1,len(names)),False,.001,uvs=uvs)
        return O
    def cape(s,node='Cape',mat='cloth:cape',trim='cloth:trim',L=1.02,w0=.205,w1=.165,at=(0,1.478,-.128),ragged=0.,wave=1.,clear=0.,belt=0.):
        n,m=26,33; O=np.zeros((n,m,3)); q=np.linspace(-1,1,m); r=np.random.default_rng(3); rag=ragged*(np.abs(np.sin(q*21))*.6+r.random(m)*.4)
        for i in range(n): v=i/(n-1); W=w0+w1*v**.8; f=(np.sin(q*8.5+.4)*.55+np.sin(q*14+1.1)*.35+np.sin(q*4)*.3)*(.004+.030*v**.9)*wave; O[i]=np.stack([q*W*(1-.03*np.abs(f)),-(L-rag)*v-.010*np.abs(q)*v+.012*np.sin(q*6)*v,-(.022+.175*v**.72)+f+np.abs(q)**2.2*(.105*(1-v)**1.2+.018)],1)
        O=O+np.array(at)
        if clear and hasattr(s,'sk'): # hangs clear of the skirts behind
            K=s.sk[s.sk[:,2]<0]; K=np.concatenate([K,[[x,y_,-belt] for x in np.linspace(-.17,.17,9) for y_ in (.94,1.0,1.06)]]) if belt else K; d=np.hypot(O[...,None,0]-K[:,0],O[...,None,1]-K[:,1]); z=np.where(d<.07,K[:,2],9.).min(-1); z=np.where(z>8,O[...,2],np.minimum(O[...,2],z-clear)); z=np.minimum.accumulate(z,0); O[...,2]=g1(g1(z,1.6,axis=0,mode='nearest'),1.6,axis=1,mode='nearest')
        W=one('UpperChest',n*m); plate(s.G(node,mat),O,W,False,.0,uvs=8.33); g=s.G(node,mat)
        if trim:
            for part in (O[-2:],O[:,:2],O[:,-2:]): plate(s.G(node,trim),part+[0,0,-.0014],W[:part.shape[0]*part.shape[1]],False,.0015,uvs=8.33)
    def hood(s,node='Hood',mat='cloth:hood',hem='cloth:trim',up=True,point=.03,size=1.,front=.118,lift=0.):
        """a hood drawn up round the face, with its shoulder cape"""
        o=s.o; c=np.array([0,1.665,-.012])+o; n,m=22,41; a=np.linspace(-2.35,2.35,m)   # 0 is the crown
        O=np.zeros((n,m,3))
        for i in range(n):
            u=i/(n-1); z=front-(front+.132)*u; R=np.sqrt(max(1-((u-.40)/.66)**2,.0))**.8 if u>.4 else 1-.06*((.4-u)/.4)**2; rx=.108*size*R; ry=.130*size*R
            O[i]=np.stack([c[0]+np.sin(a)*rx*(1-.10*sms(1.6,2.35,np.abs(a))),c[1]+np.cos(a)*ry+.004+.012*(u<.1)+point*sms(.6,1.,u)*.3*np.maximum(np.cos(a),0),c[2]+z-(.052*np.clip(-np.cos(a),0,1))*(u<.6)+.012*np.cos(a)*(1-u)],1)
        O[1:-1]=O[1:-1]*.6+(O[:-2]+O[2:])*.2; f=fbm(O.reshape(-1,3),30,4).reshape(n,m)*.0025; O=O+(O-c)/np.linalg.norm(O-c,axis=2,keepdims=True)*f[...,None]
        k=sms(1.60,1.52,O.reshape(-1,3)[:,1]-o[1])*.35; w=one('Head',n*m)*(1-k)[:,None]+one('Neck',n*m)*k[:,None]; plate(s.G(node,mat),O,w,False,.004,uvs=6,trim=s.G(node,hem),tr=.0045,trims=(1,0,0,0))
        s.cowl(node,mat,hem,r1=.225,y1=1.375,neck=.088,lift=lift)
    def cowl(s,node,mat,hem='',r1=.22,y1=1.38,neck=.080,yt=None,wave=.007,ragged=0.,uvs=6,lift=0.):
        """a round shoulder cape"""
        n,m=13,72; a=2*np.pi*np.arange(m)/m; yt=yt or s.neck[1]+.050; O=np.zeros((n,m,3)); T=s.b.full; cz=s.neck[2]+.006; rag=ragged*(np.abs(np.sin(a*8))+.4*np.abs(np.sin(a*19+1)))
        for i in range(n):
            u=i/(n-1); 
            for j in range(m):
                d=np.array([np.sin(a[j]),0,np.cos(a[j])]); y=yt-(yt-y1+rag[j]*0-0)*u**1.35-rag[j]*u; r0=neck+(r1*(1+(.16 if not lift else .0)*abs(np.sin(a[j])))-neck)*u**.78; q=np.array([0,y,cz])+d*r0; h=T.ray_cast(tuple(np.array([0,y,cz])+d*.6),tuple(-d),.6)
                if h[0] is not None and u>.05: rs=min(.6-h[3],.262 if not lift else .212); r0=max(r0,rs+.018)
                O[i,j]=np.array([0,y,cz])+d*(r0+wave*u*np.sin(a[j]*13+2*np.sin(a[j]*2)))
        if lift: # over whatever the shoulders already wear
            for i in range(2,n):
                for j in range(m):
                    x,y,z=O[i,j]; h=T.ray_cast((x,1.75,z),(0,-1,0),.5) if .10<abs(x)<.26 else (None,)
                    if h[0] is not None: O[i,j,1]=max(y,h[0][1]+lift)
                    q=np.array([x,0,z-cz]); q/=np.linalg.norm(q)+1e-6; O[i,j]+=q*lift*.35
        O=g1(g1(O,1.4,axis=1,mode='wrap'),.8,axis=0,mode='nearest'); P=O.reshape(-1,3); w=s.b.weights(P,('UpperChest','Neck','LeftShoulder','RightShoulder','LeftUpperArm','RightUpperArm')); k=np.repeat(sms(0,.35,np.linspace(0,1,n)),m); w=one({'Neck':.6,'UpperChest':.4},len(P))*(1-k)[:,None]+w*k[:,None]; w[:,IDX['LeftUpperArm']]*=.6 if not lift else 1.;w[:,IDX['RightUpperArm']]*=.6 if not lift else 1.; w/=w.sum(1,keepdims=True); plate(s.G(node,mat),O,w,True,.003,uvs=uvs,trim=s.G(node,hem) if hem else None,trims=(0,1,0,0),tr=.0045); return O
    def tufts(s,node,mat,P,N,D,W,L=.05,w=.030,shade=(.55,1.1),K=4,droop=.5):
        """fur: short locks along points P, growing along D"""
        r=s.rng
        for p,n,d,wt in zip(P,N,D,W):
            d=unit(d+r.normal(size=3)*.22); t=np.linspace(0,1,K)[:,None]; l=L*r.uniform(.7,1.2); q=p+(d*t+n*np.sin(t*2.4)*.28-UP*droop*t*t*.6)*l; lock(s.G(node,mat),q,np.tile(unit(n+d*.2),(K,1)),w,w*.55,wt[None],np.ones(3)*r.uniform(*shade),int(r.integers(0,4)))
    def fur_collar(s,node='Fur',mat='hair:fur',r1=.205,y1=1.40,rows=5,per=58,L=.062,neck=.085):
        O=s.cowl(node,'leather_dark:fur',r1=r1,y1=y1,neck=neck,wave=.0); n,m=O.shape[:2]; c=np.array([0,1.36,s.neck[2]]); r=s.rng
        for k in range(rows):
            for j in range(per): i=np.clip((k+.6)/rows*(n-1)*r.uniform(.92,1.08),0,n-1.01); x=(j+r.random())/per*m; i0=int(i);j0=int(x)%m; p=O[i0,j0]*(1-i+i0)+O[i0+1,j0]*(i-i0); nn=unit(p-c); dn=unit(O[min(i0+1,n-1),j0]-O[max(i0-1,0),j0]); s.tufts(node,mat,[p],[nn],[dn+nn*.35],s.b.weights(p[None],('UpperChest','Neck','LeftShoulder','RightShoulder')),L)
    # ------------------------------------------------------------ boots, gloves, leather
    def boots(s,node='Boots',mat='leather:boots',top=.80,cuff=True,trim='leather_dark:boots',off=.011,sole=True,metal=None):
        b=s.b
        for sd,S in ((1,'Left'),(-1,'Right')):
            K,F=s.J(S+'LowerLeg'),s.J(S+'Foot'); leg=[S+'UpperLeg',S+'LowerLeg',S+'Foot']; O=limb(b,leg,K,F,FW,np.linspace(1-top,.95,16),26,lambda t,a:off+.007*np.exp(-((t-1+top)/.05)**2)+.0022*np.sin(t*60+a*2)*sms(.55,.9,t),(1.8,1.5)); plate(s.G(node,mat),O,one(S+'LowerLeg',16*26),True,.003,uvs=4,trim=s.G(node,trim),tr=.0035,trims=(1,0,0,0))
            if cuff: O=limb(b,leg,K,F,FW,np.linspace(1-top-.005,1-top+.13,5),26,lambda t,a:off+.012,(1.8,1.5)); plate(s.G(node,trim),O,one(S+'LowerLeg',130),True,.003,uvs=4,trim=s.G(node,trim),tr=.003)
            s.foot(node,mat,S,.010,trim if sole else None,cap=metal)
            for q in (.62,.82) if metal else (): O=limb(b,leg,K,F,FW,np.linspace(q-.022,q+.022,3),26,lambda t,a:off+.006,(1.8,1.5)); plate(s.G(node,trim),O,one(S+'LowerLeg',78),True,.002); ball(s.G(node,metal),O[1,0]+[0,0,.004],(.011,.011,.004),one(S+'LowerLeg'),10,5)
    def foot(s,node,mat,S,off=.010,sole=None,lames=False,trim=None,cap=None):
        b=s.b; ft=[S+'Foot',S+'Toes']; fv=b.v[(b.W[:,[IDX[q] for q in ft]].sum(1)>.6)&(np.arange(len(b.v))<13380)]; zmin,zmax=fv[:,2].min(),fv[:,2].max(); zs=np.linspace(zmin-.010,zmax+.020,24); xs=[];hs=[];wd=[]
        for z in zs: q=fv[np.abs(fv[:,2]-np.clip(z,zmin+.012,zmax-.018))<.014]; xs.append((q[:,0].max()+q[:,0].min())/2); wd.append((q[:,0].max()-q[:,0].min())/2+off); hs.append(min(q[:,1].max(),.120)+off)
        xs,wd,hs=g1(xs,2.2,mode='nearest'),g1(wd,2,mode='nearest'),g1(hs,1.5,mode='nearest'); e=np.sqrt(np.clip(1-np.clip((zs-(zmax-.045))/.066,0,1)**2,0,1))*np.sqrt(np.clip(1-np.clip(((zmin+.03)-zs)/.041,0,1)**2.,0,1)); e=np.maximum(e,.04); m=20; O=np.zeros((24,m,3)); a_=np.linspace(-np.pi/2,np.pi/2,m)
        for i,z in enumerate(zs): st=.0022*((i%4)/4.)*(z>0)*lames; O[i]=np.stack([xs[i]+np.sin(a_)*(wd[i]+st)*(.35+.65*e[i]),.004+np.cos(a_)**.75*(hs[i]+st)*(.10+.90*e[i]**.8)*(e[i]>.05),np.full(m,z)],1)
        P=O.reshape(-1,3); k=sms(.085,.125,P[:,2]); w=np.zeros((len(P),len(names))); w[:,IDX[S+'Toes']]=k; w[:,IDX[S+'Foot']]=1-k; plate(s.G(node,mat),O,w,False,.002,uvs=4,trim=s.G(node,trim) if trim else None,trims=(0,0,1,1),tr=.0024); W=w.reshape(24,m,-1); q=np.stack([O[:,0]*[1,0,1]+[0,.001,0],O[:,-1]*[1,0,1]+[0,.001,0]],1); plate(s.G(node,sole or 'leather_dark:boots'),q,W[:,[0,-1]].reshape(48,-1),False,0)
        if sole:
            E=np.concatenate([O[:,0],O[::-1,-1]]); tube(s.G(node,sole),E*[1.02,1,1]+[0,.003,0],.0065,np.concatenate([W[:,0],W[::-1,-1]]),True,6)
        if cap: C=O[-8:]*1.; C=C+unit(C-np.array([xs[-8],.02,zs[-10]]))*.0035; plate(s.G(node,cap),C,W[-8:].reshape(-1,len(names)),False,.001)
    def gloves(s,node='Gloves',mat='leather_dark:gloves',fingers=True,cuff=None,off=.0026):
        b=s.b
        for sd,S in ((1,'Left'),(-1,'Right')):
            hb=[i for i,q in enumerate(names) if q.startswith(S) and any(k in q for k in('Hand','Thumb','Index','Middle','Ring','Little'))]; hw=b.W[:,hb].sum(1); fm=hw[b.F].min(1)>.40
            if not fingers: far=b.W[:,[i for i in hb if 'Intermediate' in names[i] or 'Distal' in names[i]]].sum(1); fm&=far[b.F].max(1)<.55
            g=submesh(b,fm,lambda t,F:t*1.,0); g['v']=g['v']+g['n']*off; s.put(node,mat,g,4.5)
            if cuff: E,H=s.J(S+'LowerArm'),s.J(S+'Hand'); O=limb(b,[S+'LowerArm',S+'Hand',S+'UpperArm'],E,H,UP,np.linspace(.80,1.03,6),24,lambda t,a:.010+.012*sms(.98,.80,t),(1.5,1.5)); plate(s.G(node,cuff),O,one({S+'Hand':.5,S+'LowerArm':.5},144),True,.002,trim=s.G(node,cuff),tr=.0026)
    def bracer(s,S,node='Bracers',mat='leather:bracer',strap='leather_dark:belt',t0=.30,t1=.86,off=.011,studs=None,straps=3):
        b=s.b; E,H=s.J(S+'LowerArm'),s.J(S+'Hand'); ar=[S+'LowerArm',S+'Hand',S+'UpperArm']; O=limb(b,ar,E,H,UP,np.linspace(t0,t1,10),26,lambda t,a:off+.0015*np.cos(a*2),(1.6,1.5)); plate(s.G(node,mat),O,one(S+'LowerArm',260),True,.003,uvs=4,trim=s.G(node,mat),tr=.0032)
        for i in range(straps):
            q=t0+(t1-t0)*(i+.5)/straps; B=limb(b,ar,E,H,UP,np.linspace(q-.026,q+.026,3),26,lambda t,a:off+.0045,(1.6,1.5)); plate(s.G(node,strap),B,one(S+'LowerArm',78),True,.002)
            if studs: ball(s.G(node,studs),B[1,3]+[0,.002,0],(.007,.004,.007),one(S+'LowerArm'),8,5)
    def wraps(s,S,limb_='LowerArm',t0=.3,t1=.93,node='Wraps',mat='sack:wrap',turns=9):
        b=s.b; nx={'LowerArm':'Hand','LowerLeg':'Foot'}[limb_]; pr={'LowerArm':'UpperArm','LowerLeg':'UpperLeg'}[limb_]; O=limb(b,[S+limb_,S+nx,S+pr],s.J(S+limb_),s.J(S+nx),UP if 'Arm' in limb_ else FW,np.linspace(t0,t1,turns*3),24,lambda t,a:.006+.0034*np.abs(np.sin((t-t0)/(t1-t0)*turns*np.pi+a*.5)),(.7,1.2)); plate(s.G(node,mat),O,one(S+limb_,turns*72),True,.002,uvs=6)
    def strap(s,P,node='Straps',mat='leather:belt',wd=.017,lift=.026,keep=('Chest','UpperChest','Spine','LeftShoulder','RightShoulder'),studs=None):
        """a strap laid over the body through points on it"""
        P=np.array(P,float); t=np.linspace(0,len(P)-1,34); Q=np.stack([np.interp(t,range(len(P)),P[:,i]) for i in range(3)],1); o=[];n=[]
        T=s.b.tree(TOR,.5)
        for q in Q: h,nn,_,_=T.find_nearest(tuple(q)); o.append(np.array(h));n.append(np.array(nn))
        n=unit(g1(np.array(n),2.5,axis=0,mode='nearest')); o=g1(np.array(o),1.6,axis=0,mode='nearest')+n*lift; d=unit(np.gradient(o,axis=0)); sd=np.cross(d,n); O=np.stack([o-sd*wd,o+n*.0015,o+sd*wd],1); W=np.repeat(s.b.weights(o,keep),3,0); plate(s.G(node,mat),O,W,False,.0035,uvs=4)
        if studs:
            for i in range(3,31,4): ball(s.G(node,studs),o[i]+n[i]*.004,(.006,.006,.004),s.b.weights(o[i][None],keep),8,4)
        return o,n
    def pouch(s,at,size=(.045,.055,.028),yaw=0.,node='Belt',mat='leather:pouch',bone='Hips',metal='brass:trim'):
        at=np.array(at,float); c,q=np.cos(yaw),np.sin(yaw); R=np.array([[c,0,q],[0,1,0],[-q,0,c]]); w=one(bone); ball(s.G(node,mat),at,np.array(size),w,14,9,uvs=3,R=R); ball(s.G(node,'leather_dark:belt'),at+R@np.array([0,size[1]*.38,size[2]*.10]),np.array(size)*[1.04,.62,1.06],w,14,8,uvs=3,R=R)
        if metal: ball(s.G(node,metal),at+R@np.array([0,-.002,size[2]*1.05]),(.007,.007,.004),w,8,5)
    # ------------------------------------------------------------ plate
    def gorget(s,node='Armor',mat='steel:plate',trim='brass:trim',lift=0.):
        q=[];o=s.neck[1]-NECK
        for u in np.linspace(0,1,9): r=.168-.071*sms(0,.70,u)+.006*sms(.85,1,u)+lift; q.append([[np.sin(a)*r*1.04,1.462+o+.070*u+.012*np.cos(a)*(-.5)*(1-u),-.016+.006*(1-u)+np.cos(a)*r*(.95+.03*(1-u))] for a in 2*np.pi*np.arange(48)/48])
        q=np.array(q); y=q.reshape(-1,3)[:,1]-o; w=np.zeros((len(y),len(names))); k=sms(1.49,1.53,y)*.45; w[:,IDX['Neck']]=k; w[:,IDX['UpperChest']]=1-k; plate(s.G(node,mat),q,w,True,.003,trim=s.G(node,trim),tr=.0032)
    def cuirass(s,node='Armor',mat='steel:plate',trim='brass:trim',y0=1.045,off=.021,ridge=1.,rivet=True,top=1.462,th=.003,sg=None):
        fem=s.fem
        def cu(y,a):
            f=np.cos(a);fr=max(f,0)**1.5;bk=max(-f,0)**1.5;r=off+fr*(.024*np.exp(-((y-1.30)/.115)**2)+.004)+bk*.008*np.exp(-((y-1.36)/.08)**2); d=abs(wrap(a)); r+=ridge*fr*.0075*np.exp(-(d/.10)**2)*sms(1.44,1.36,y); return r-.006*np.exp(-((y-1.085)/.030)**2)
        ct=lambda a:top-.135*np.exp(-((abs(wrap(a))-1.62)/.50)**4)-.012*np.exp(-(abs(wrap(a))/.35)**2)
        O,_=s.torso(y0,top+.013,28,64,cu,ct,None,('Chest','UpperChest','Spine'),sg or ((1.6,2.6) if fem else (1.2,1.6))); y=O.reshape(-1,3)[:,1]; w=np.zeros((len(y),len(names))); k=sms(1.10,1.24,y); w[:,IDX['UpperChest']]=k*.75; w[:,IDX['Chest']]=1-k*.75; plate(s.G(node,mat),O,w,True,th,trim=s.G(node,trim),tr=.0036); s.cu=O
        if rivet:
            for a in np.linspace(-1.05,1.05,9): j=int(round((a%(2*np.pi))/(2*np.pi)*64))%64; ball(s.G(node,trim),O[1,j]+[0,.012,0]+np.array([np.sin(a),0,np.cos(a)])*.001,.0042,one('Chest'),7,4)
        return O
    def sun(s,node='Armor',mat='brass:trim',row=16,size=1.,rays=16):
        """the raised sun of the city of the Tower"""
        O=s.cu; c=O[row,0]+np.array([0,0,.0015]); B=s.G(node,mat); w=one({'Chest':.4,'UpperChest':.6})
        for i in range(rays):
            a=2*np.pi*i/rays; L=(.052 if i%2==0 else .036)*size; q=np.array([np.sin(a),np.cos(a),0]); pr=[]
            for x in (.020*size,.020*size+(L-.020*size)*.5,L): p=c+q*x; z=np.interp(p[1],O[:,0,1],O[:,0,2])-abs(p[0])**2*2.2-abs(p[0])*.16; pr.append([p[0],p[1],z+.0035])
            pr=np.array(pr); sd=np.array([np.cos(a),-np.sin(a),0]); wd=np.array([.0050,.0032,.0004])*size; V=np.concatenate([pr-sd*wd[:,None],pr+[0,0,.0028],pr+sd*wd[:,None]]); f=[(0,3,4),(0,4,1),(1,4,5),(1,5,2),(3,6,7),(3,7,4),(4,7,8),(4,8,5)]; N=np.concatenate([np.tile([-sd[0]*.7,-sd[1]*.7,.7],(3,1)),np.tile([0,0,1.],(3,1)),np.tile([sd[0]*.7,sd[1]*.7,.7],(3,1))]); B.add(V,fixf(f,V,N),V[:,:2]*4,np.repeat(w,9,0),N)
        ball(B,c+[0,0,.0005],np.array((.0165,.0165,.0065))*size,w,18,9)
    def faulds(s,node='Armor',mat='steel:plate',trim='brass:trim',n=3,y=1.075,h=.060,grow=.009,off=.024):
        for i in range(n):
            y0=y-i*.0535;y1=y0-h-.006*i;o0=off+i*.004;o1=o0+grow+.002*i; O,_=s.torso(y1,y0,6,56,lambda q,a:o1+(o0-o1)*(q-y1)/(y0-y1)); w=one({'Hips':.65,'Spine':.35} if i==0 else 'Hips',6*56); plate(s.G(node,mat),O,w,True,.0025,trim=s.G(node,trim),trims=(1,0,1,1),tr=.0028)
    def pauldron(s,sd,node='Armor',mat='steel:plate',trim='brass:trim',size=1.,lames=4,crest=0.,spikes=0,horn='bone:horn',flat=False):
        S='Left' if sd>0 else 'Right'; A=s.J(S+'UpperArm'); c=A+[sd*.022,.002,.006]; m=29; a=np.linspace(-2.25,2.25,m); O=np.zeros((11,m,3)); ST=s.G(node,mat); BR=s.G(node,trim)
        for i,u in enumerate(np.linspace(0,1,11)): th=np.pi*.5*u*1.02; rx=-.075*size*np.cos(th); rr=(.028+.082*np.sin(th)**.85)*size; O[i]=np.stack([np.full(m,c[0]+sd*(rx+.012)),c[1]+np.cos(a)*rr+crest*np.exp(-(a/.30)**2)*np.sin(np.pi*min(u*1.1,1)),c[2]+np.sin(a)*rr*1.02],1)
        plate(ST,O,one({S+'UpperArm':.72,S+'Shoulder':.28},11*m),False,.003,trim=BR,tr=.0034*size**.5)
        for i in range(lames):
            x0=(.012+i*.034)*size;x1=x0+.044*size;r0=(.1125-i*.0075)*size;r1=r0+.0045;aa=np.linspace(-2.15+i*.06,2.15-i*.06,25); O2=np.stack([np.stack([np.full(25,c[0]+sd*(x0+(x1-x0)*v)),c[1]+np.cos(aa)*(r0+(r1-r0)*v**2),c[2]+np.sin(aa)*(r0+(r1-r0)*v**2)*1.02],1) for v in np.linspace(0,1,4)]); plate(ST,O2,one({S+'UpperArm':.86+.14*(i>0),S+'Shoulder':.14*(i==0)},100),False,.0025,trim=BR,trims=(0,1,0,0),tr=.0026)
            for j in (3,-4): ball(BR,O2[2,j]+np.array([0,np.cos(aa[j]),np.sin(aa[j])])*.001,.0042,one(S+'UpperArm'),7,4)
        for i in range(spikes):
            q=(i-(spikes-1)/2)*.62; b0=np.array([c[0]-sd*.012*size,c[1]+np.cos(q)*.098*size,c[2]+np.sin(q)*.098*size]); d=unit(np.array([sd*.45,np.cos(q),np.sin(q)])); s.horn(b0,d,np.array([sd*.6,.6,0]),.115*size*(1-.18*abs(q)),.019*size,one({S+'UpperArm':.72,S+'Shoulder':.28}),node,horn)
        return O
    def horn(s,p,d,bend,L,r,w,node,mat,seg=10,n=9,curl=.5):
        t=np.linspace(0,1,n)[:,None]; P=np.array(p)+unit(np.array(d,float))*L*t+unit(np.array(bend,float))*L*curl*t*t; T=unit(np.gradient(P,axis=0)); u=unit(np.cross(T,[.31,.2,.93])); v=np.cross(T,u); a=2*np.pi*np.arange(seg+1)/seg; R=r*(1-t[:,0]**1.4*.96)*(1+.05*np.sin(t[:,0]*40)); N=u[:,None]*np.cos(a)[None,:,None]+v[:,None]*np.sin(a)[None,:,None]; V=(P[:,None]+N*R[:,None,None]).reshape(-1,3); N=N.reshape(-1,3); s.G(node,mat).add(V,fixf(gridf(n,seg+1,False),V,N),np.stack([np.tile(a/6.28,n),np.repeat(t[:,0],seg+1)],1)*2,np.repeat(w,n*(seg+1),0),N,np.repeat((.62+.38*t),seg+1,0)*np.ones((1,3)))
    def arm_plate(s,S,node='Armor',mat='steel:plate',trim='brass:trim',strap='leather:belt',upper=True,elbow=True,gauntlet=True,big=0.):
        b=s.b; sd=1 if S=='Left' else -1; A,E,H=s.J(S+'UpperArm'),s.J(S+'LowerArm'),s.J(S+'Hand'); arm=[S+'UpperArm',S+'LowerArm',S+'Shoulder']; ST=s.G(node,mat);BR=s.G(node,trim); W2=one({S+'LowerArm':.5,S+'UpperArm':.5}); ef=np.linalg.norm(E-A)/np.linalg.norm(H-A)
        if upper: O=limb(b,arm,A,E,UP,np.linspace(.50,.86,7),28,lambda t,a:.013+big+.004*np.exp(-((t-.86)/.04)**2),(2,1.5)); plate(ST,O,one(S+'UpperArm',7*28),True,.0025,trim=BR,tr=.0026)
        if elbow:
            O=limb(b,arm,A,H,UP,np.linspace(ef-.07,ef+.09,10),28,lambda t,a:.014+big+.017*np.exp(-((t-ef)/.026)**2)*(1+.35*np.cos(a-(-1.9 if sd>0 else 1.9))),(2,1.5)); x=(O.reshape(-1,3)[:,0]-A[0])/(H[0]-A[0]); w=np.zeros((len(x),len(names))); k=sms(ef-.05,ef+.04,x); w[:,IDX[S+'LowerArm']]=k; w[:,IDX[S+'UpperArm']]=1-k; plate(ST,O,w,True,.0025,trim=BR,tr=.0024)
            z=O.reshape(-1,3)[:,2].min(); ball(ST,[E[0]+sd*.004,E[1],z+.004],(.038,.042,.011),W2,16,8); ball(BR,[E[0]+sd*.004,E[1],z-.007],(.010,.010,.006),W2,10,6)
        O=limb(b,arm+[S+'Hand'],E,H,UP,np.linspace(.17,.80,12),28,lambda t,a:.0105+big+.004*np.exp(-((t-.17)/.05)**2)+.003*np.exp(-(a/.22)**2),(2,1.5)); plate(ST,O,one(S+'LowerArm',12*28),True,.0025,trim=BR,tr=.0026)
        for q in (.36,.62) if strap else (): O=limb(b,arm+[S+'Hand'],E,H,UP,np.linspace(q-.022,q+.022,3),28,lambda t,a:.0145+big+.003*np.exp(-(a/.22)**2),(2,1.5)); plate(s.G(node,strap),O,one(S+'LowerArm',84),True,.002)
        if gauntlet:
            O=limb(b,arm+[S+'Hand'],E,H,UP,np.linspace(.74,1.02,8),28,lambda t,a:.0175+big+.020*sms(.95,.74,t),(2.5,2)); plate(ST,O,one({S+'Hand':.55,S+'LowerArm':.45},8*28),True,.0025,trim=BR,tr=.0026); s.hand_plate(S,node,mat,trim)
    def hand_plate(s,S,node,mat,trim):
        b=s.b; H=s.J(S+'Hand'); hb=[q for q in names if q.startswith(S) and any(k in q for k in('Hand','Thumb','Index','Middle','Ring','Little'))]; T=b.tree(hb,.4); mp=s.J(S+'MiddleProximal')
        def patch(P0,P1,W0,W1,n,m,lift,crown):
            O=np.zeros((n,m,3))
            for i in range(n):
                u=i/(n-1);p=P0+(P1-P0)*u;wd=W0+(W1-W0)*u
                for j in range(m): q=p+FW*wd*(-1+2*j/(m-1)); h=T.ray_cast((q[0],q[1]+.08,q[2]),(0,-1,0),.12); O[i,j]=[q[0],h[0][1] if h[0] is not None else np.nan,q[2]]
                r=O[i,:,1]; ok=~np.isnan(r); O[i,:,1]=np.interp(np.arange(m),np.arange(m)[ok],r[ok]) if ok.any() else P0[1]
            O[...,1]=g1(g1(O[...,1],1,axis=0,mode='nearest'),1.2,axis=1,mode='nearest')+lift-crown*np.abs(np.linspace(-1,1,m))**2.5; return O
        for i in range(3): u0,u1=.14+i*.27,.47+i*.27; plate(s.G(node,mat),patch(H+(mp-H)*u0,H+(mp-H)*u1,.036+.004*i,.038+.004*i,4,9,.0058+.0012*(2-i),.007),one(S+'Hand',36),False,.002,trim=s.G(node,trim),trims=(0,1,0,0),tr=.0018)
        for fn in ('Index','Middle','Ring','Little'):
            P=[s.J(S+fn+k) for k in('Proximal','Intermediate','Distal')]; P.append(P[2]+(P[2]-P[1])*.8)
            for k,kn in enumerate(('Proximal','Intermediate','Distal')): plate(s.G(node,mat),patch(P[k]+(P[k+1]-P[k])*(-.10 if k==0 else .06),P[k]+(P[k+1]-P[k])*.97,.0092-.0008*k,.0086-.0009*k,3,6,.0040,.0045),one(S+fn+kn,18),False,.0014)
    def leg_plate(s,S,node='Armor',mat='steel:plate',trim='brass:trim',strap='leather:belt',thigh=True,foot=True,big=0.):
        b=s.b; sd=1 if S=='Left' else -1; HP,K,F=s.J(S+'UpperLeg'),s.J(S+'LowerLeg'),s.J(S+'Foot'); leg=[S+'UpperLeg',S+'LowerLeg']; ST=s.G(node,mat);BR=s.G(node,trim); kf=np.linalg.norm(K-HP)/np.linalg.norm(F-HP); W2=one({S+'LowerLeg':.5,S+'UpperLeg':.5})
        if thigh:
            O=limb(b,leg,HP,K,FW,np.linspace(.34,.88,12),23,lambda t,a:.014+big+.004*np.exp(-(a/.16)**2)+.003*np.exp(-((t-.34)/.04)**2),(2,1.6),arc=(-1.95,1.95)); plate(ST,O,one(S+'UpperLeg',12*23),False,.0028,trim=BR,tr=.0028)
            for q in (.50,.74) if strap else (): O=limb(b,leg,HP,K,FW,np.linspace(q-.02,q+.02,3),28,lambda t,a:.011,(2,1.6)); plate(s.G(node,strap),O,one(S+'UpperLeg',84),True,.002)
        O=limb(b,leg,HP,F,FW,np.linspace(kf-.082,kf+.088,11),25,lambda t,a:.014+big+.021*np.exp(-((t-kf)/.030)**2)*max(np.cos(a),0)**.8+.004*np.exp(-(a/.15)**2),(1.8,1.6),arc=(-1.9,1.9)); y=O.reshape(-1,3)[:,1]; k=sms(K[1]+.045,K[1]-.035,y); w=np.zeros((len(y),len(names))); w[:,IDX[S+'LowerLeg']]=k; w[:,IDX[S+'UpperLeg']]=1-k; plate(ST,O,w,False,.0028,trim=BR,tr=.0026)
        ball(ST,K+[sd*.064,0,0],(.012,.046,.044),W2,16,8); ball(BR,K+[sd*.0745,0,0],(.006,.010,.010),W2,10,6)
        O=limb(b,leg+[S+'Foot'],K,F,FW,np.linspace(.16,.93,15),28,lambda t,a:.0115+big+.0045*np.exp(-(a/.13)**2)+.006*np.exp(-((t-.93)/.05)**2),(2,1.6)); plate(ST,O,one(S+'LowerLeg',15*28),True,.0028,trim=BR,tr=.0028)
        if foot: s.foot(node,mat,S,.010,None,True,trim)
    def scales(s,y0,y1,node='Armor',mat='lamellar:a',mat2='lamellar:b',cord='cloth:trim',off=.020,rows=9,per=34,top=None):
        """small laced plates in overlapping rows"""
        O,_=s.torso(y0,y1,rows*2+1,per*2,lambda y,a:off+.010*max(np.cos(a),0)*np.exp(-((y-1.30)/.12)**2),top,None,('Spine','Chest','UpperChest'),(1.4,2.2)); n,m=O.shape[:2]
        for i in range(rows):
            for j in range(per):
                k=j*2+(i%2); a=O[i*2+2,k%m];b_=O[i*2,k%m]; l=O[i*2+1,(k-1)%m];r=O[i*2+1,(k+1)%m]; up=a-b_; H=np.linalg.norm(up)
                if H<.012: continue
                rt=(r-l)*.54; nn=unit(np.cross(rt,up)); c=(a+b_)/2; q=np.linspace(-1,1,4); V=[]
                for v,bul in ((.62,.0005),(.15,.0030),(-.40,.0056),(-.66,.0064)): V.append([c+up*(v-(.10*x*x if v<-.5 else 0))+rt*x*(1 if v>-.6 else .72)+nn*(bul+.0022*(1-x*x)) for x in q])
                V=np.array(V); w=s.b.weights(c[None],('Spine','Chest','UpperChest')); plate(s.G(node,mat if i%2 else mat2),V,np.repeat(w,16,0),False,.0,uvs=9); ball(s.G(node,cord),c+up*.10+nn*.0052,(.0032,.0045,.002),w,5,3)
        return O
    def flaps(s,node,mat,trim,y=1.0,L=.24,n=15,arc=(-np.pi,np.pi),off=.030,w=.9,stud=None):
        """leather straps hung in a row from the belt"""
        late=[]; Q,_=s.torso(.86,y,6,48,lambda y_,a:off); H=np.linspace(arc[0],arc[1],n+1)
        for i in range(n):
            a=(H[i]+H[i+1])/2; j=int(round((a%(2*np.pi))/(2*np.pi)*48))%48; p=Q[-1,j]; d=np.array([np.sin(a),0,np.cos(a)]); t=np.array([np.cos(a),0,-np.sin(a)]); r=np.hypot(p[0],p[2]+.02); wd=r*(H[1]-H[0])*.5*w; O=np.zeros((7,3,3))
            for k in range(7): u=k/6; yy=y-L*u; r2=np.interp(yy,Q[:,j,1],np.hypot(Q[:,j,0],Q[:,j,2]+.02))+.020*u; r2=max(r2,r+.02*u,s.over([d[0],yy,d[2]-.018],.007) if s.over_ok else 0.); c=np.array([0,yy,-.02])+d*(r2+.003*(i%2)); O[k]=[c-t*wd*(1+.12*u)-d*.004,c+d*.002-UP*.012*(k==6),c+t*wd*(1+.12*u)-d*.004]
            late.append(O.reshape(-1,3)); W=s.hung(O.reshape(-1,3)); plate(s.G(node,mat),O,W,False,.003,uvs=5,trim=s.G(node,trim),tr=.0024,trims=(0,1,1,1))
            if stud:
                for k in (2,4): ball(s.G(node,stud),O[k,1]+d*.003,(.006,.006,.006),W[k*3:k*3+1],7,4)
        s.sk=np.concatenate([getattr(s,'sk',np.zeros((0,3)))]+late)
    def helm(s,node='Helm',mat='steel:plate',trim='brass:trim',kind='sallet',plume=None):
        """an open helm that leaves the face to be seen"""
        o=s.o; c=np.array([0,1.700,-.010])+o; n,m=16,49; a=np.linspace(-np.pi,np.pi,m); O=np.zeros((n,m,3)); rx,ry,rz=.0985,.125,.124
        for i in range(n):
            u=i/(n-1); th=u*np.pi*.5; r=np.sin(th); y=c[1]+np.cos(th)*ry*(1+.0); O[i]=np.stack([np.sin(a)*rx*r,np.full(m,y),c[2]+np.cos(a)*rz*r],1)
        W=one('Head',n*m); ST=s.G(node,mat);BR=s.G(node,trim); plate(ST,O,W,False,.003,trim=BR,trims=(0,0,0,0)); g=a; low=np.where(np.abs(a)<1.05,0.,sms(1.05,1.25,np.abs(a))); S2=np.zeros((9,m,3))
        for i in range(9): u=i/8; d=low*(.125+.03*sms(2.2,3.1,np.abs(a)))+.006; S2[i]=np.stack([np.sin(a)*rx*(1.012-.03*u*low),c[1]-d*u,c[2]+np.cos(a)*rz*(1.012+.02*u*u*(np.abs(a)>2.0))],1)
        plate(ST,S2,one('Head',9*m),False,.003,trim=BR,trims=(1,1,0,0),tr=.0034)
        t=np.linspace(-1.15,1.45,15); P=np.stack([0*t,c[1]+np.cos(t)*(ry+.004),c[2]-np.sin(t)*(rz+.004)*1.],1); tube(BR,P,.0058,one('Head',15),False,8)
        for q in (-2.0,-1.35,1.35,2.0): ball(BR,[np.sin(q)*rx*1.03,c[1]-.012,c[2]+np.cos(q)*rz*1.03],.0052,one('Head'),8,5)
        if kind=='nasal': N=np.stack([[[x*.010*(1+.5*(u<.2)),c[1]+.004-.062*u,c[2]+rz*1.02+.010*np.sin(u*2)-abs(x)*.004] for x in (-1,0,1)] for u in np.linspace(0,1,6)]); plate(ST,N,one('Head',18),False,.003,trim=BR,tr=.0024)
        if kind=='wings':
            for sd in (1,-1):
                s.wing(sd,[sd*(rx+.003),c[1]-.004,c[2]+.030],node,trim,.125,7)
        if kind=='horns':
            for sd in (1,-1): s.horn([sd*rx*.92,c[1]+.030,c[2]],[sd*1.,.25,.05],[0,1,.25],.17,.026,one('Head'),node,'bone:horn',12,12,.85)
        if plume:
            for i in range(120): q=s.rng.uniform(-.9,1.4); p=np.array([0,c[1]+np.cos(q)*ry,c[2]-np.sin(q)*rz]); s.tufts(node,plume,[p],[RT*s.rng.choice([-1,1])],[np.array([s.rng.normal()*.12,np.cos(q)*.9,-np.sin(q)-.55])],one('Head'),L=.085,w=.030,droop=.35)
    def wing(s,sd,at,node,mat,L=.095,n=6):
        """a swept metal wing: broad feathers laid over one another"""
        at=np.array(at,float)
        for k in range(n):
            t=k/(n-1); d=unit(np.array([sd*(.16+.10*t),.20+.95*t,-1.+.55*t])); l=L*(1.05-.42*abs(t-.45)); w0=.0125; up=unit(np.cross(d,[sd,0,0]))*-sd*sd; up=unit(np.cross([sd,0,0],d)); O=[]
            for u in np.linspace(0,1,6): c=at+np.array([sd*(.0012*(n-k)),.0045*k,.004-.004*k])+d*l*u+np.array([sd,0,0])*.018*u*u; wd=w0*np.sin(np.pi*min(.25+u*.72,1.))**.6*(1 if u<1 else .15); O.append([c-up*wd,c+np.array([sd*.0018,0,0]),c+up*wd])
            plate(s.G(node,mat),np.array(O),one('Head',18),False,.0016)
    def finish(s,path,ao=20,skip=('hair','fibre','wet','eye'),alone=()):
        out={k:{q:g.done() for q,g in p.items() if g.v} for k,p in s.M.items()}
        if ao and '--noao' not in sys.argv:
            deep={k:{('hair' if q.split(':')[0] in skip else q)+'#'+q:g for q,g in p.items()} for k,p in out.items() if not k.startswith('Helm') and not k.startswith('Plus')}
            sk=[q for p in deep.values() for q in p if q.split('#')[0].split(':')[0] in ('hair',)]
            if not alone: bake_ao(deep,sk,.11,ao)
            else: # a wardrobe: each garment is shaded by itself and by the body, never by the others
                for k in deep:
                    if k in alone: bake_ao({q:deep[q] for q in alone if q in deep},sk,.09,ao,only=(k,))
                    else: bake_ao({k:deep[k],**({q:deep[q] for q in ('Head',) if q in deep})},sk,.09,ao,only=(k,))
        for p in out.values():
            for g in p.values(): g['c']=np.clip(g['c'],0,1)
        os.makedirs(os.path.dirname(path),exist_ok=True); print(path,{k:sum(len(g['f']) for g in p.values()) for k,p in out.items()},'tris',write(path,out,True)); return out
