from head import *; import sys
FACE=dict(MALE); FACE.update({'head/head-square':.30,'chin/chin-prominent-incr':.25,'chin/chin-width-incr':.35,'chin/chin-bones-incr':.3,'nose/nose-scale-depth-incr':.10,'nose/nose-hump-incr':.25,'eyebrows/eyebrows-trans-down':.35,'mouth/mouth-scale-vert-incr':.15,'mouth/mouth-angles-up':.35,'mouth/mouth-scale-horiz-decr':.35,'eyes/*eye-height1-incr':.1,'eyes/*eye-height2-incr':.16,'eyes/*eye-height3-incr':.12,'cheek/*cheek-bones-incr':.35,'cheek/*cheek-volume-decr':.45,'neck/neck-scale-horiz-incr':.3})
import os
FACE={k:v for k,v in FACE.items() if os.path.exists('../mpfb2/src/mpfb/data/targets/'+k.replace('*','l-')+'.target.gz') or print('no target',k)}
b=Body(FACE); L=landmarks(b); J=lambda n:np.array(SK[IDX[n]][2][3]); M={}
def G(node,mat): return M.setdefault(node,{}).setdefault(mat,Geo())
HEADB=['Head','Neck','LeftEye','RightEye','Jaw']
def hairline(p):
    x,y,z=np.abs(p[...,0]),p[...,1],p[...,2]; front=1.735-.35*np.clip(x-.030,0,1)-.004*np.cos(x*120); back=1.615; k=sms(.045,.005,z); line=front*(1-k)+back*k; s=(x>.055)*(z<.045)*(z>-.005); line=np.where(s>0,np.minimum(line,1.700-(z<.02)*.03),line); ear=np.exp(-(((y-1.655)/.034)**2+((z+.006)/.022)**2)); return sms(-.004,.006,y-line)*(1-sms(.3,.6,ear*(x>.066)))
b.hairline=hairline
# ---------------------------------------------------------------- head
cen=b.v[b.F].mean(1); hw=b.W[:,IDX['Head']]+b.W[:,IDX['Neck']]; vis=(hw[b.F].min(1)>.25)&(cen[:,1]>1.455); head=submesh(b,vis,headuv,1)
if '--notex' not in sys.argv: human_skin('knight_skin',head,b,base='cf9d7f',hair='4b3322',stubble=.62)
g=G('Head','skin'); g.add(head['v'],head['f'],head['uv'],head['w'],head['n'])
hw1=one('Head')
for s in (1,-1): c=np.array([s*.0294,1.6660,.0678]); eye(G('Head','eye'),G('Head','wet'),c,.0147,hw1)
rng=np.random.default_rng(5); HT=b.tree(['Head'],.4)
near=lambda p:HT.find_nearest(tuple(p))
hc=srgb('6b482e')
for s in (1,-1):   # brows: hairs that fan from the bridge outwards
    for i in range(420):
        u=rng.random()**.85; x=.0125+.040*u; y=1.6795+.0098*np.sin(u*2.0)-.0022*u*u; y+=rng.normal()*.0021*(1.1-u*.65); q,n,_,_=near((s*x,y,.10)); q=np.array(q);n=np.array(n); q=q+n*.0004; d=np.array([s*(.35+.75*u),.95-1.25*u,0])+rng.normal(size=3)*.18; d-=n*(d@n); d/=np.linalg.norm(d); LL=rng.uniform(.0055,.0095); t=np.linspace(0,1,4)[:,None]; fibre(G('Head','fibre'),q+d*LL*t+n*(.0010*np.sin(t*3)),.00020,hw1,hc*rng.uniform(.30,.62))
lash={k:sorted({i for f,q in zip(b.r['F'],b.r['G']) if q==k for i in f}) for k in ('helper-l-eyelashes-1','helper-l-eyelashes-2','helper-r-eyelashes-1','helper-r-eyelashes-2')}
for k,ii in lash.items():
    P=b.v[ii]; low=k.endswith('1'); s=1 if '-l-' in k else -1; c=np.array([s*.0294,1.6660,.0678]); R=np.linalg.norm(P-c,axis=1); root=P[R<np.median(R)]; root=root[np.argsort(root[:,0])]
    if len(root)<3: continue
    for i in range(80 if not low else 45):
        u=rng.random()*(len(root)-1); j=int(u); p=root[j]*(1-u+j)+root[j+1]*(u-j); d=(p-c)*[.9,.5,1.1]; d/=np.linalg.norm(d); LL=rng.uniform(.0045,.0075)*(.6 if low else 1); t=np.linspace(0,1,4)[:,None]; fibre(G('Head','fibre'),p+d*LL*t+np.array([0,(-1 if low else 1)*.0035,0])*t*t,.00013,hw1,np.array([.03,.022,.018]))
# hair: ribbons laid along the skull, swept back from the brow
strands_tex('hair')
pts=[];tri=b.T[(b.W[:,IDX['Head']][b.T].min(1)>.5)]; ar=np.linalg.norm(np.cross(b.v[tri[:,1]]-b.v[tri[:,0]],b.v[tri[:,2]]-b.v[tri[:,0]]),axis=1); ch=rng.choice(len(tri),60000,p=ar/ar.sum()); ba=rng.dirichlet([1,1,1],60000); P=(b.v[tri[ch]]*ba[...,None]).sum(1); P=P[hairline(P)>.55]
def dirf(p):
    x,y,z=p; top=sms(1.70,1.755,y); side=np.array([np.sign(x)*.10,-.95,-.55]); fr=np.array([np.sign(x+.018)*.50,.42 if z>.03 else -.05,-1.0]); bk=np.array([x*2.,-1.,-.25]); k=sms(-.03,-.09,z); d=(side*(1-top)+fr*top)*(1-k)+bk*k; return d
taken=[];
for layer,(n,L0,lift,w0) in enumerate(((520,.050,.0030,.017),(620,.062,.0075,.018),(420,.070,.0125,.016))):
    sel=P[rng.choice(len(P),n)]
    for p in sel:
        q,nn,_,_=near(p); q=np.array(q);nn=np.array(nn); low=sms(1.70,1.63,p[1]); LL=L0*rng.uniform(.75,1.2)*(1-.55*low); lf=lift*(1-.75*low); K=5; pl=[];nl=[]; jit=rng.normal(size=3)*.22; front=sms(.03,.07,p[2])*sms(1.70,1.73,p[1])
        for i in range(K):
            u=i/(K-1); h=.0012+lf*np.sin(min(u*2.2,1.57))*(1+.9*front)-.35*lf*u*u; pl.append(q+nn*h);nl.append(nn); d=dirf(q)+jit; d=d-nn*(d@nn); d/=np.linalg.norm(d); q2,n2,_,_=near(q+d*LL/(K-1)); q=np.array(q2); nn=np.array(n2)*.6+nn*.4; nn/=np.linalg.norm(nn)
        lock(G('Hair','hair'),np.array(pl),np.array(nl),w0,w0*.75,hw1,hc*rng.uniform(.55,1.15)*(.72+.14*layer),int(rng.integers(0,3)) if layer<2 else int(rng.integers(1,4)))
# ---------------------------------------------------------------- padding and mail
TOR=['Hips','Spine','Chest','UpperChest','LeftShoulder','RightShoulder','LeftUpperLeg','RightUpperLeg','Neck']; UP=np.array([0,1,0.]);FW=np.array([0,0,1.])
def torso(y0,y1,n,nt,off,top=None,keep=('Spine','Chest','UpperChest','Hips'),smooth=(1.2,1.6),arc=None):
    ys=np.linspace(y0,y1,n); C=np.stack([np.zeros(n),ys,np.interp(ys,[.8,.95,1.1,1.25,1.4,1.5],[-.035,-.035,-.02,-.02,-.03,-.03])],1); T=b.tree(TOR,.62); a=np.linspace(*arc,nt) if arc else 2*np.pi*np.arange(nt)/nt; R=b.radii(T,C,FW,np.array([1.,0,0]),48,smooth); O=np.zeros((n,nt,3))
    for j,x in enumerate(a):
        yt=y1 if top is None else top(x); yy=np.linspace(y0,yt,n); r=np.array([np.interp(y,ys,[np.interp(x%(2*np.pi),2*np.pi*np.arange(49)/48,np.r_[q,q[:1]]) for q in R]) for y in yy]); r=r+np.array([off(y,x) for y in yy]); z=np.interp(yy,ys,C[:,2]); O[:,j]=np.stack([r*np.sin(x),yy,z+r*np.cos(x)],1)
    return O,b.weights(O.reshape(-1,3),keep)
cap=lambda w,k: w
O,w=torso(.93,1.46,26,56,lambda y,a:.010); plate(G('Padding','mail'),O,w,True,0,uvs=10)
O,w=torso(1.425,1.535,8,40,lambda y,a:.012+.010*(y<1.45),keep=('UpperChest','Neck')); 
ys=np.linspace(1.44,1.532,8); nk=[];
for y in ys: u=(y-1.44)/.092; rr=.150*max(1-u,0)**1.3+.071; nk.append([[np.sin(a)*rr*1.02,y,-.030+.012*u+np.cos(a)*rr*.86] for a in 2*np.pi*np.arange(40)/40])
nk=np.array(nk); plate(G('Padding','mail'),nk,b.weights(nk.reshape(-1,3),('UpperChest','Neck')),True,0,uvs=10)
for s,S in ((1,'Left'),(-1,'Right')):
    A,E,H=J(S+'UpperArm'),J(S+'LowerArm'),J(S+'Hand'); ab=[S+'Shoulder',S+'UpperArm',S+'LowerArm',S+'Hand']; t=np.linspace(-.12,.96,34); O=limb(b,ab,A,H,UP,t,26,lambda t,a:.0065+.003*np.sin(t*70)*(t<.55)*.35,(1.,1.2)); plate(G('Padding','mail'),O,b.weights(O.reshape(-1,3),ab+['UpperChest']),True,0,uvs=10)
    HP,K,F=J(S+'UpperLeg'),J(S+'LowerLeg'),J(S+'Foot'); lb=['Hips',S+'UpperLeg',S+'LowerLeg',S+'Foot']; t=np.linspace(.02,.97,34); O=limb(b,[S+'UpperLeg',S+'LowerLeg',S+'Foot'],HP,F,FW,t,28,lambda t,a:.0065,(1.,1.2),th=.45); plate(G('Padding','mail'),O,b.weights(O.reshape(-1,3),lb),True,0,uvs=10)
# ---------------------------------------------------------------- plate
ST=G('Armor','steel');BR=G('Armor','brass');LE=G('Armor','leather')
def rivets(P,n_,wt,r=.0042,mat=BR):
    for p,n in zip(P,n_): ball(mat,np.asarray(p)+np.asarray(n)*.0008,r,wt,7,4)
def cu(y,a):
    f=np.cos(a); front=max(f,0)**1.5; back=max(-f,0)**1.5; chest=np.exp(-((y-1.30)/.115)**2); r=.021+front*(.024*chest+.004)+back*.008*np.exp(-((y-1.36)/.08)**2); d=np.abs((a+np.pi)%(2*np.pi)-np.pi); r+=front*.0075*np.exp(-(d/.10)**2)*sms(1.44,1.36,y); r-=.006*np.exp(-((y-1.085)/.030)**2); return r
def ctop(a): d=abs((a+np.pi)%(2*np.pi)-np.pi); s=np.exp(-((d-1.62)/.50)**4); return 1.462-.135*s-.012*np.exp(-(d/.35)**2)
O,w=torso(1.045,1.475,30,72,cu,ctop,('Chest','UpperChest','Spine')); wc=w*0; yv=O.reshape(-1,3)[:,1]; k=sms(1.10,1.24,yv); wc[:,IDX['UpperChest']]=k*.75; wc[:,IDX['Chest']]=1-k*.75; plate(ST,O,wc,True,.003,trim=BR,tr=.0036)
CO=O
for a in np.linspace(-1.05,1.05,11): j=int(round((a%(2*np.pi))/(2*np.pi)*72))%72; p=O[1,j]; rivets([p+[0,.012,0]],[[np.sin(a),0,np.cos(a)]],one('Chest'))
# a raised sun on the breast, for the city of the Tower
c=O[17,0]+np.array([0,0,.0015]); u=np.linspace(0,1,2)
for i in range(16):
    a=2*np.pi*i/16; L_=.052 if i%2==0 else .036; q=np.array([np.sin(a),np.cos(a),0]); pr=[]
    for x in (.020,.020+(L_-.020)*.5,L_): p=c+q*x; z=np.interp(p[1],O[:,0,1],O[:,0,2])-abs(p[0])*abs(p[0])*2.2-(abs(p[0])*.16); pr.append([p[0],p[1],z+.0035])
    pr=np.array(pr); sd=np.array([np.cos(a),-np.sin(a),0]); wd=np.array([.0050,.0032,.0004]); V=np.concatenate([pr-sd*wd[:,None],pr+[0,0,.0028],pr+sd*wd[:,None]]); f=[]
    for r_ in (0,1): f+=gridf(1,1,False) 
    f=[(0,3,4),(0,4,1),(1,4,5),(1,5,2),(3,6,7),(3,7,4),(4,7,8),(4,8,5)]; N=np.concatenate([np.tile([-sd[0]*.7,-sd[1]*.7,.7],(3,1)),np.tile([0,0,1.],(3,1)),np.tile([sd[0]*.7,sd[1]*.7,.7],(3,1))]); BR.add(V,fixf(f,V,N),V[:,:2]*4,one('Chest',9)*.4+one('UpperChest',9)*.6,N)
ball(BR,c+[0,0,.0005],(.0165,.0165,.0065),one('Chest')*.4+one('UpperChest')*.6,20,10)
for i,(y0,y1,o0,o1) in enumerate(((1.075,1.012,.024,.030),(1.022,.955,.027,.038),(.965,.893,.033,.048))):   # faulds
    O,_=torso(y1,y0,7,64,lambda y,a:o1+(o0-o1)*(y-y1)/(y0-y1)); y=O.reshape(-1,3)[:,1]; w=np.zeros((len(y),len(names))); k=sms(1.02,.90,y)*.0; w[:,IDX['Hips']]=1-.35*(i==0); w[:,IDX['Spine']]=.35*(i==0); plate(ST,O,w,True,.0025,trim=BR,trims=(1,0,1,1),tr=.0028)
for s,S in ((1,'Left'),(-1,'Right')):
    A,E,H=J(S+'UpperArm'),J(S+'LowerArm'),J(S+'Hand'); arm=[S+'UpperArm',S+'LowerArm',S+'Shoulder']; ax=np.array([s*1.,0,0])
    # shoulder: a dome and four lames sliding down the arm
    c=A+[s*.022,.002,.006]; n,m=13,33; a=np.linspace(-2.25,2.25,m); prof=np.linspace(0,1,n); O=np.zeros((n,m,3))
    for i,u in enumerate(prof): th=np.pi*.5*u*1.02; rx=-.075*np.cos(th)+.0; rr=.028+.082*np.sin(th)**.85; O[i]=np.stack([np.full(m,c[0]+s*(rx+.012)),c[1]+np.cos(a)*rr*1.0,c[2]+np.sin(a)*rr*1.02],1)
    w=one({S+'UpperArm':.72,S+'Shoulder':.28},n*m); plate(ST,O,w,False,.003,trim=BR,trims=(1,1,1,1),tr=.0032)
    for i in range(4):
        x0=.012+i*.034; x1=x0+.044; r0=.1125-i*.0075; r1=r0+.0045; aa=np.linspace(-2.15+i*.06,2.15-i*.06,29); q=np.linspace(0,1,5); O=np.stack([np.stack([np.full(29,c[0]+s*(x0+(x1-x0)*v)),c[1]+np.cos(aa)*(r0+(r1-r0)*v**2),c[2]+np.sin(aa)*(r0+(r1-r0)*v**2)*1.02],1) for v in q]); plate(ST,O,one({S+'UpperArm':.86+.14*(i>0),S+'Shoulder':.14*(i==0)},5*29),False,.0025,trim=BR,trims=(0,1,0,0),tr=.0024)
        rivets([O[3,3],O[3,-4]],[[0,np.cos(aa[3]),np.sin(aa[3])],[0,np.cos(aa[-4]),np.sin(aa[-4])]],one(S+'UpperArm'))
    # upper arm, elbow, forearm
    O=limb(b,arm,A,E,UP,np.linspace(.50,.86,8),32,lambda t,a:.013+.004*np.exp(-((t-.86)/.04)**2),(2,1.5)); plate(ST,O,one(S+'UpperArm',8*32),True,.0025,trim=BR,tr=.0026)
    O=limb(b,arm,A,H,UP,np.linspace(.44,.60,11),32,lambda t,a:.014+.017*np.exp(-((t-.508)/.026)**2)*(1+.35*np.cos(a-(-1.9 if s>0 else 1.9))),(2,1.5)); x=(O.reshape(-1,3)[:,0]-A[0])/(H[0]-A[0]); w=np.zeros((len(x),len(names))); k=sms(.46,.55,x); w[:,IDX[S+'LowerArm']]=k; w[:,IDX[S+'UpperArm']]=1-k; plate(ST,O,w,True,.0025,trim=BR,tr=.0024)
    ball(ST,E+[s*.004,-.0,-.052],(.040,.044,.013),one({S+'LowerArm':.5,S+'UpperArm':.5}),20,10); ball(BR,E+[s*.004,0,-.063],(.010,.010,.006),one({S+'LowerArm':.5,S+'UpperArm':.5}),10,6)
    O=limb(b,arm+[S+'Hand'],E,H,UP,np.linspace(.17,.80,14),32,lambda t,a:.0105+.004*np.exp(-((t-.17)/.05)**2)+.003*np.exp(-(a/.22)**2),(2,1.5)); plate(ST,O,one(S+'LowerArm',14*32),True,.0025,trim=BR,tr=.0026)
    for q in (.36,.62): O=limb(b,arm+[S+'Hand'],E,H,UP,np.linspace(q-.022,q+.022,3),32,lambda t,a:.0145+.003*np.exp(-(a/.22)**2),(2,1.5)); plate(LE,O,one(S+'LowerArm',96),True,.002)
    # gauntlet: flared cuff, back plate and finger plates over a glove
    O=limb(b,arm+[S+'Hand'],E,H,UP,np.linspace(.74,1.02,9),32,lambda t,a:.0175+.020*sms(.95,.74,t),(2.5,2)); w=one({S+'Hand':.55,S+'LowerArm':.45},9*32); plate(ST,O,w,True,.0025,trim=BR,tr=.0026)
    hb=[i for i,q in enumerate(names) if q.startswith(S) and any(k in q for k in('Hand','Thumb','Index','Middle','Ring','Little'))]; hw_=b.W[:,hb].sum(1); fm=hw_[b.F].min(1)>.45; gl=submesh(b,fm,lambda t,F:t*[1,1],0); gl['v']=gl['v']+gl['n']*.0026; G('Gloves','leather_dark').add(gl['v'],gl['f'],gl['uv']*4.5,gl['w'],gl['n'])
    HT_=b.tree([names[i] for i in hb],.4); mp,ip,lp=J(S+'MiddleProximal'),J(S+'IndexProximal'),J(S+'LittleProximal')
    def patch(P0,P1,W0,W1,n,m,lift,crown): 
        O=np.zeros((n,m,3))
        for i in range(n):
            u=i/(n-1);p=P0+(P1-P0)*u;wd=W0+(W1-W0)*u
            for j in range(m): v=-1+2*j/(m-1); q=p+FW*wd*v; h=HT_.ray_cast((q[0],q[1]+.08,q[2]),(0,-1,0),.12); y=h[0][1] if h[0] is not None else None; O[i,j]=[q[0],y if y is not None else np.nan,q[2]]
            r=O[i,:,1]; ok=~np.isnan(r); O[i,:,1]=np.interp(np.arange(m),np.arange(m)[ok],r[ok]) if ok.any() else P0[1]
        O[...,1]=g1(g1(O[...,1],1,axis=0,mode='nearest'),1.2,axis=1,mode='nearest')+lift-crown*np.abs(np.linspace(-1,1,m))**2.5; return O
    for i in range(3): u0,u1=.14+i*.27,.14+i*.27+.33; O=patch(H+(mp-H)*u0,H+(mp-H)*u1,.036+.004*i,.038+.004*i,5,11,.0058+.0012*(2-i),.007); plate(ST,O,one(S+'Hand',55),False,.002,trim=BR,trims=(0,1,0,0),tr=.0018)
    for fn in ('Index','Middle','Ring','Little'):
        P=[J(S+fn+k) for k in('Proximal','Intermediate','Distal')]; P.append(P[2]+(P[2]-P[1])*.8)
        for k,kn in enumerate(('Proximal','Intermediate','Distal')): O=patch(P[k]+(P[k+1]-P[k])*(-.10 if k==0 else .06),P[k]+(P[k+1]-P[k])*.97,.0092-.0008*k,.0086-.0009*k,4,7,.0040,.0045); plate(ST,O,one(S+fn+kn,28),False,.0014)
    # legs
    HP,K,F=J(S+'UpperLeg'),J(S+'LowerLeg'),J(S+'Foot'); leg=[S+'UpperLeg',S+'LowerLeg']; front=np.exp
    O=limb(b,leg,HP,K,FW,np.linspace(.34,.88,14),25,lambda t,a:.014+.004*np.exp(-(a/.16)**2)+.003*np.exp(-((t-.34)/.04)**2),(2,1.6),arc=(-1.95,1.95)); plate(ST,O,one(S+'UpperLeg',14*25),False,.0028,trim=BR,tr=.0028)
    for q in (.50,.74): O=limb(b,leg,HP,K,FW,np.linspace(q-.02,q+.02,3),32,lambda t,a:.011,(2,1.6)); plate(LE,O,one(S+'UpperLeg',96),True,.002)
    LL=np.linalg.norm(F-HP); O=limb(b,leg,HP,F,FW,np.linspace(.405,.575,12),27,lambda t,a:.014+.021*np.exp(-((t-.487)/.030)**2)*max(np.cos(a),0)**.8+.004*np.exp(-(a/.15)**2),(1.8,1.6),arc=(-1.9,1.9)); y=O.reshape(-1,3)[:,1]; k=sms(K[1]+.045,K[1]-.035,y); w=np.zeros((len(y),len(names))); w[:,IDX[S+'LowerLeg']]=k; w[:,IDX[S+'UpperLeg']]=1-k; plate(ST,O,w,False,.0028,trim=BR,tr=.0026)
    ball(ST,K+[s*.064,0,.0],(.012,.046,.044),one({S+'LowerLeg':.5,S+'UpperLeg':.5}),20,10); ball(BR,K+[s*.0745,0,0],(.006,.010,.010),one({S+'LowerLeg':.5,S+'UpperLeg':.5}),10,6)
    O=limb(b,leg+[S+'Foot'],K,F,FW,np.linspace(.16,.93,18),32,lambda t,a:.0115+.0045*np.exp(-(a/.13)**2)+.006*np.exp(-((t-.93)/.05)**2),(2,1.6)); plate(ST,O,one(S+'LowerLeg',18*32),True,.0028,trim=BR,tr=.0028)
    # sabaton: overlapping lames from ankle to toe
    ft=[S+'Foot',S+'Toes']; T=b.tree(ft,.4); zs=np.linspace(-.095,.175,28); fv=b.v[(b.W[:,[IDX[q] for q in ft]].sum(1)>.6)&(np.arange(len(b.v))<13380)]; O=np.zeros((28,24,3)); aa=np.linspace(-2.2,2.2,24)
    zmin,zmax=fv[:,2].min(),fv[:,2].max(); zs=np.linspace(zmin-.010,zmax+.022,28); xs=[];hs=[];wd=[]
    for z in zs: q=fv[np.abs(fv[:,2]-np.clip(z,zmin+.012,zmax-.018))<.014]; xs.append((q[:,0].max()+q[:,0].min())/2); wd.append((q[:,0].max()-q[:,0].min())/2+.010); hs.append(min(q[:,1].max(),.125)+.010)
    xs,wd,hs=g1(xs,2.5,mode='nearest'),g1(wd,2,mode='nearest'),g1(hs,1.6,mode='nearest'); e=np.sqrt(np.clip(1-np.clip((zs-(zmax-.045))/.067,0,1)**2,0,1))*np.sqrt(np.clip(1-np.clip(((zmin+.03)-zs)/.040,0,1)**2.,0,1)); e=np.maximum(e,.04)
    for i,z in enumerate(zs):
        step=.0022*((i%4)/4.)*(z>.0); a_=np.linspace(-np.pi/2,np.pi/2,24); O[i]=np.stack([xs[i]+np.sin(a_)*(wd[i]+step)*(.35+.65*e[i]),.003+np.cos(a_)**.75*(hs[i]+step)*(.45+.55*e[i])*(e[i]>.05),np.full(24,z)],1)
    y=O.reshape(-1,3); k=sms(.085,.125,y[:,2]); w=np.zeros((len(y),len(names))); w[:,IDX[S+'Toes']]=k; w[:,IDX[S+'Foot']]=1-k; plate(ST,O,w,False,.002,trim=BR,trims=(0,0,1,1),tr=.0024)
    sole=np.stack([O[:,0]*[1,0,1]+[0,.0015,0],O[:,-1]*[1,0,1]+[0,.0015,0]],1); plate(G('Armor','leather_dark'),sole,w.reshape(28,24,-1)[:,[0,-1]].reshape(56,-1),False,0)
# gorget
gg=[]
for u in np.linspace(0,1,9): r=.168-.071*sms(0,.70,u)+.006*sms(.85,1,u); gg.append([[np.sin(a)*r*1.04,1.462+.070*u+.012*np.cos(a)*(-.5)*(1-u),-.016+.006*(1-u)+np.cos(a)*r*(.95+.03*(1-u))] for a in 2*np.pi*np.arange(48)/48])
gg=np.array(gg); y=gg.reshape(-1,3)[:,1]; w=np.zeros((len(y),len(names))); k=sms(1.49,1.53,y)*.45; w[:,IDX['Neck']]=k; w[:,IDX['UpperChest']]=1-k; plate(ST,gg,w,True,.003,trim=BR,tr=.0032)
# belt with a buckle, over the faulds' top edge
O,_=torso(1.045,1.088,5,64,lambda y,a:.0265); plate(LE,O,one({'Spine':.5,'Hips':.5},5*64),True,.003); bz=O[2,0]
for q,(dx,dy) in enumerate(((0,1),(0,-1),(1,0),(-1,0))): pass
fr=np.array([[x,y,0] for x,y in ((-.027,-.025),(.027,-.025),(.027,.025),(-.027,.025))]); fr=np.concatenate([np.linspace(fr[i],fr[(i+1)%4],6)[:-1] for i in range(4)]); tube(BR,fr+bz+[0,0,.007],.0042,one({'Spine':.5,'Hips':.5},20),True,8); tube(BR,np.array([[-.027,0,.008],[0,0,.011],[.027,0,.008]])+bz,.0028,one({'Spine':.5,'Hips':.5},3),False,6)
# ---------------------------------------------------------------- cloth: skirt and tabard under the faulds
n,m=22,144; a=2*np.pi*np.arange(m)/m; O=np.zeros((n,m,3)); r0=np.random.default_rng(9)
for i in range(n):
    u=i/(n-1); y=.985-.43*u; f=(np.sin(a*11+.6*np.sin(a*3))*.55+np.sin(a*17+1.3)*.30+np.sin(a*5+2)*.35)*(.002+.020*u**1.2); R=np.array([.170,.146])+np.array([.050,.050])*u**.9+.024*sms(.14,.36,u); O[i]=np.stack([np.sin(a)*(R[0]+f),y+.008*np.sin(a*4+1)*u+.012*np.sin(a*9)*u*u,-.018+np.cos(a)*(R[1]+f)],1)
P=O.reshape(-1,3); u=np.repeat(np.linspace(0,1,n),m); side=sms(-.055,.055,P[:,0]); leg=.80*sms(.04,.85,u)*(.45+.55*sms(-.10,.04,P[:,2])); w=np.zeros((len(P),len(names))); w[:,IDX['Hips']]=1-leg; w[:,IDX['LeftUpperLeg']]=leg*side; w[:,IDX['RightUpperLeg']]=leg*(1-side); plate(G('Skirt','cloth'),O[:-1],w[:(n-1)*m],True,0,uvs=8.33); plate(G('Skirt','cloth_trim'),O[-3:]+(O[-3:]-[0,0,-.03])*[.004,0,.004],w[-3*m:],True,.0015,uvs=8.33)
# ---------------------------------------------------------------- cape, hung from its own pivot in the game: exported unskinned with weight on UpperChest
n,m=30,41; O=np.zeros((n,m,3)); s=np.linspace(-1,1,m)
for i in range(n):
    v=i/(n-1); W=.205+.165*v**.8; f=(np.sin(s*8.5+.4)*.55+np.sin(s*14+1.1)*.35+np.sin(s*4)*.3)*(.004+.030*v**.9); O[i]=np.stack([s*W*(1-.03*np.abs(f)),-1.02*v-.010*np.abs(s)*v+.012*np.sin(s*6)*v,-(.022+.175*v**.72)+f+np.abs(s)**2.2*(.105*(1-v)**1.2+.018)],1)
O=O+np.array([0,1.478,-.128]); W=one('UpperChest',n*m); plate(G('Cape','cloth'),O[:-1,1:-1],W[:(n-1)*(m-2)],False,.0,uvs=8.33)
for part in (O[-3:],O[:,:3],O[:,-3:]): plate(G('Cape','cloth_trim'),part+[0,0,-.0012],W[:part.shape[0]*part.shape[1]],False,.0015,uvs=8.33)
for s in (1,-1): ball(BR,[s*.118,1.468,.056],(.020,.020,.009),one('UpperChest'),16,8)
tube(BR,np.array([[x*.118,1.462-.020*(1-x*x),.062+.018*(1-x*x)] for x in np.linspace(-1,1,17)]),.0032,one('UpperChest',17),False,6)
out={k:{q:g.done() for q,g in p.items()} for k,p in M.items()}
print({k:{q:len(g['f']) for q,g in p.items()} for k,p in out.items()})
np.save('/tmp/knight.npy',out,allow_pickle=True)
if '--noao' not in sys.argv: bake_ao(out,('hair','fibre','wet','eye'))
os.makedirs('assets/slice/knight',exist_ok=True); print('tris',write('assets/slice/knight/knight.glb',out))
iris_tex('eye_human','3f6d92','7f9fb0','1d2a38')
