from head import *; import sys,os
T=dict(MALE); T.update({'macrodetails/universal-male-young-maxmuscle-averageweight':.2,'macrodetails/universal-male-young-averagemuscle-averageweight':0,'macrodetails/universal-male-young-averagemuscle-minweight':.8,'macrodetails/universal-male-old-averagemuscle-averageweight':.0,
'ears/*ear-shape-pointed':1.0,'ears/*ear-scale-incr':1.0,'ears/*ear-scale-vert-incr':.6,'ears/*ear-wing-incr':1.0,'nose/nose-scale-vert-incr':.9,'nose/nose-scale-depth-incr':1.,'nose/nose-scale-horiz-incr':.55,'nose/nose-hump-incr':1.0,'nose/nose-point-down':1.0,'nose/nose-volume-incr':.5,'nose/nose-flaring-incr':.9,'chin/chin-prominent-incr':.9,'chin/chin-prognathism-incr':.6,'chin/chin-width-decr':.6,'chin/chin-triangle':.5,'cheek/*cheek-bones-incr':1.0,'cheek/*cheek-volume-decr':1.0,'eyebrows/eyebrows-angle-down':1.0,'eyebrows/eyebrows-trans-down':.6,'eyes/*eye-scale-incr':.55,'eyes/*eye-corner1-down':.4,'eyes/*eye-corner2-up':.8,'eyes/*eye-bag-incr':.9,'mouth/mouth-scale-horiz-incr':.85,'mouth/mouth-angles-down':.5,'mouth/mouth-upperlip-volume-decr':.7,'mouth/mouth-lowerlip-volume-decr':.5,'mouth/mouth-laugh-lines-in':1.,'forehead/forehead-scale-vert-decr':.6,'forehead/forehead-trans-backward':.6,'forehead/forehead-temple-decr':.5,'head/head-triangular':.0,'head/head-invertedtriangular':.6,'head/head-age-incr':1.0,'stomach/stomach-tone-decr':.3,'neck/neck-trans-forward':.0})
D_='../mpfb2/src/mpfb/data/targets/'
for k in list(T):
    if not os.path.exists(D_+k.replace('*','l-')+'.target.gz'): print('no target',k); T.pop(k)
b=Body(T,cross=1.0); 
# ears drawn out to long points, before anything is fitted to them
em=cv2.imread(MASK+'mpfb_ears.jpg')[...,0]>128; vt=b.r['vt']; ew=np.zeros(len(b.v))
for F,t in zip(b.F,b.FT):
    for v,u in zip(F,vt[t]): ew[v]=max(ew[v],em[min(2047,int((1-u[1])*2048)),min(2047,int(u[0]*2048))])
h=b.W[:,IDX['Head']]>.5
for s in (1,-1):
    m=h&(ew>0)&(np.sign(b.v[:,0])==s); P=b.v[m]; c=np.array([np.abs(P[:,0]).min()*s,P[:,1].min(),P[:,2].mean()]); d=P-c; up=np.clip((P[:,1]-P[:,1].min())/np.ptp(P[:,1]),0,1); out=np.clip(np.abs(P[:,0]-c[0])/np.ptp(P[:,0]),0,1); k=(up**1.7*np.clip(out*1.4,0,1)); b.v[m]=P+np.stack([s*(.115*k**1.3+.012*out),.030*k-.004*(1-up)*0,-.050*k],1)
b.N=vnorm(b.v,b.T); b.full=BVHTree.FromPolygons(b.v.tolist(),b.T.tolist()); b.trees={}
L=landmarks(b); J=lambda n:np.array(SK[IDX[n]][2][3]); M={}; rng=np.random.default_rng(11)
def G(node,mat): return M.setdefault(node,{}).setdefault(mat,Geo())
def gob_skin(name,g,kind,N=2048,seed=21):
    A,Mk=raster(g,N,{'p':g['v'],'n':g['n']}); p,nm=A['p'],A['n']; x,y,z=p[...,0],p[...,1],p[...,2]; ax=np.abs(x)
    # patterns live in space, so they cross every seam of the page cleanly
    r=np.random.default_rng(seed); 
    def cells(k,n=1): 
        q=r.uniform([-1,-.05,-.4],[1,1.9,.4],(int(k),3)); d,_=cKDTree(q).query(p[Mk],k=2); o=np.zeros((N,N),np.float32);o2=o.copy(); o[Mk]=d[:,0];o2[Mk]=d[:,1]-d[:,0]; return o,o2
    def fbm(f,oct=4):
        o=np.zeros((N,N),np.float32); q=p[Mk]
        for i in range(oct):
            w=r.normal(size=(18,3));w/=np.linalg.norm(w,axis=1,keepdims=True); o[Mk]+=np.sin(q@(w.T*f*2**i*r.uniform(.7,1.3,18))+r.uniform(0,6,18)).sum(1)/4.2*.6**i
        return o
    big=fbm(9);med=fbm(45);_,ed=cells(90000);d1,_=cells(2600);_,e2=cells(42000)
    fold=np.exp(-(np.sin((y+.010*med+.012*big)*2*np.pi/.017)/.35)**2*0-((((y+.0035*med+.005*big+.35*ax*(kind=='head'))/.0135)%1-.5)/.10)**2)*sm(.1,.9,fbm(16)); c0=0
    n3=noise(N,1.0,200,1000,seed=seed); c=srgb('7f8254')*np.ones((N,N,3),np.float32); c=mix(c,srgb('5b6340')*np.ones(3),np.clip(.45+.4*big,0,1)); c=mix(c,srgb('a8946a')*np.ones(3),np.clip(sm(.2,-.9,nm[...,1])*.6+sm(.3,1.3,med)*.25,0,1)); c*=(1+.05*n3)[...,None]
    spot=1-sm(.004,.011,d1+.004*med); c=mix(c,srgb('3e4526')*np.ones(3),spot*.55); wr=1-sm(0,.0030,e2); c=mix(c,c*.80,wr*.30*sm(-.3,.8,med))
    lm=L; B=lambda cx,cy,cz,rad:np.exp(-(((ax-cx)**2+(y-cy)**2+(z-cz)**2)/rad**2)); red=np.zeros((N,N),np.float32); lp=red*0;wart=red*0
    if kind=='head':
        red=.65*B(0,lm['nose'][1],lm['nose'][2],.026)+.8*sm(.080,.15,ax)*(y>1.60)+.5*B(.031,1.654,.085,.016)+.25*B(.05,lm['nose'][1],lm['nose'][2]-.05,.028); lp=np.clip(b.lips(p),0,1); red=np.maximum(red,lp*.8); sock=B(.030,1.668,.082,.020); c=mix(c,c*.52,np.clip(sock,0,1)*.7)
        q=np.array([[.021,1.612,.10],[-.043,1.645,.07],[.012,1.725,.085],[-.02,1.56,.085],[.055,1.70,.045]]); 
        for w in q: hh,_,_,_=b.full.find_nearest(tuple(w)); dd=np.linalg.norm(p-np.array(hh),axis=-1); wart=np.maximum(wart,np.sqrt(np.clip(1-(dd/.0042)**2,0,1)))
        c=mix(c,srgb('8a7a44')*np.ones(3),wart*.7)
    else:
        fing=np.clip((ax-.84)/.09,0,1); c=mix(c,srgb('5a4a34')*np.ones(3),fing*.55); feet=sm(.10,.02,y); c=mix(c,srgb('4a3d2c')*np.ones(3),feet*.6)
        nail=cv2.imread(MASK+'mpfb_fingernails.jpg')[...,0].astype(np.float32)/255+cv2.imread(MASK+'mpfb_toenails.jpg')[...,0].astype(np.float32)/255; nail=cv2.resize(nail,(N,N)); c=mix(c,srgb('2e281e')*np.ones(3),np.clip(nail,0,1)); 
    c=mix(c,c*.70,fold*.45); c=mix(c,srgb('8e4f38')*np.ones(3),np.clip(red,0,1)*.55)
    dirt=sm(.3,1.4,big+.5*med)*sm(1.3,.3,y)*.4; c=mix(c,srgb('3a2f22')*np.ones(3),dirt); ht=sm(0,.0020,ed)*.00016+sm(0,.0035,e2)*.00022*sm(-.6,.8,med)-fold*.0006+wart*.0022-spot*.0001+n3*.00002+med*.00012; px=.00022 if kind=='head' else .0009; nn=normal(ht.astype(np.float32),px,1.0 if kind=='head' else 1.7); ro=.50+.06*med-.10*np.clip(red,0,1)+.12*dirt-.04*wart; tr=np.clip(.3+.7*sm(.09,.14,ax)*(y>1.6)*(kind=='head'),0,1)*np.ones((N,N))
    for s,a,qq in (('diff',c,90),('nor_gl',nn*.5+.5,88),('arm',np.stack([np.ones((N,N)),ro,tr],-1),80)): a=dilate(a.astype(np.float32),Mk); cv2.imwrite(OUT+f'{name}_{s}.webp',(np.clip(a,0,1)*255).astype(np.uint8)[...,::-1],[cv2.IMWRITE_WEBP_QUALITY,qq])
cen=b.v[b.F].mean(1); hw=b.W[:,IDX['Head']]+b.W[:,IDX['Neck']]; uc=b.r['vt'][b.FT].mean(1); vh=((uc[:,0]>.635)&(uc[:,1]>.145)&(uc[:,1]<.83))|((uc[:,0]<.16)&(uc[:,1]>.53)&(uc[:,1]<.65))|((uc[:,0]>.755)&(uc[:,1]<.145)); head=submesh(b,vh,headuv,1); body=submesh(b,~vh,lambda t,F:t,0)
if '--notex' not in sys.argv: gob_skin('goblin_head',head,'head'); gob_skin('goblin_body',body,'body')
g=G('Head','goblin_head'); g.add(head['v'],head['f'],head['uv'],head['w'],head['n']); g=G('Body','goblin_body'); g.add(body['v'],body['f'],body['uv'],body['w'],body['n'])
hw1=one('Head')
for s,k in ((1,'helper-l-eye'),(-1,'helper-r-eye')):
    ii=sorted({i for f,q in zip(b.r['F'],b.r['G']) if q==k for i in f}); P=b.v[ii]; c=(P.min(0)+P.max(0))/2; r=np.ptp(P[:,1])/2; eye(G('Head','eye'),G('Head','wet'),c,r,hw1)
iris_tex('eye_goblin','b9851c','f0c541','3a2208',sclera='d9c79a',slit=True)
# teeth: two lower tusks and an uneven row
mz=L['mouth']; bone=G('Head','bone')
HB=b.tree(['Head'],.4)
for x,hh,rr in ((-.0225,.021,.0042),(.0225,.017,.0042),(-.0125,.0075,.0026),(.0110,.0065,.0026)):
    h_=HB.ray_cast((x,mz[1]-.0035,.3),(0,0,-1)); q=np.array(h_[0]); t=np.linspace(0,1,7); P=np.stack([x+np.sign(x)*.003*t**2,mz[1]-.005+hh*t,q[2]-.0022+.0050*np.sin(t*2.0)],1); th=2*np.pi*np.arange(9)/8; R=rr*(1-t**2.2*.93); V=P[:,None]+np.stack([np.cos(th),0*th,np.sin(th)],1)[None]*R[:,None,None]; N=np.repeat(np.stack([np.cos(th),.25+0*th,np.sin(th)],1)[None],7,0).reshape(-1,3); N/=np.linalg.norm(N,axis=1,keepdims=True); V=V.reshape(-1,3); bone.add(V,fixf(gridf(7,9,False),V,N),np.tile([.5,.5],(63,1)),np.repeat(hw1,63,0),N,np.repeat((np.array([.86,.74,.50])*(.45+.55*np.repeat(t,9))[:,None]),1,0))
# claws
for S,s in (('Left',1),('Right',-1)):
    for fn in ('Thumb','Index','Middle','Ring','Little'):
        P=[J(S+fn+k) for k in (('Metacarpal','Proximal','Distal') if fn=='Thumb' else ('Proximal','Intermediate','Distal'))]; d=P[2]-P[1]; d/=np.linalg.norm(d); fv=b.v[(b.W[:,IDX[S+fn+'Distal']]>.5)&(np.arange(len(b.v))<13380)]; tip=fv[(fv@d).argmax()]; t=np.linspace(0,1,6); C=tip[None]+d*(-.007+.021*t)[:,None]+np.array([0,1,0])*(.002-.007*t**2)[:,None]; th=2*np.pi*np.arange(8)/7; u=np.cross(d,[0,1,0]);u/=np.linalg.norm(u);v=np.cross(u,d); ring=np.cos(th)[:,None]*u*1.25+np.sin(th)[:,None]*v*.75; V=(C[:,None]+ring[None]*(.0052*(1-t**1.6*.95))[:,None,None]).reshape(-1,3); N=np.repeat(ring[None],6,0).reshape(-1,3); N/=np.linalg.norm(N,axis=1,keepdims=True); bone.add(V,fixf(gridf(6,8,False),V,N),np.tile([.5,.5],(48,1)),one(S+fn+'Distal',48),N,np.repeat(np.array([[.17,.13,.09]]),48,0))
# a few coarse hairs on crown and ears
strands_tex('hair')
tri=b.T[(b.W[:,IDX['Head']][b.T].min(1)>.5)]; cc=b.v[tri].mean(1); pick=tri[(cc[:,1]>1.735)&(cc[:,2]<.045)&(np.abs(cc[:,0])<.035)]
for i in range(70):
    t=pick[rng.integers(len(pick))]; p=(b.v[t]*rng.dirichlet([1,1,1])[:,None]).sum(0); n=b.N[t].mean(0); n/=np.linalg.norm(n); d=n*.35+np.array([rng.normal()*.5,.1,-1.]); d/=np.linalg.norm(d); LL=rng.uniform(.06,.12); u=np.linspace(0,1,6)[:,None]; P=p+d*LL*u+np.array([0,-1,0])*LL*.55*u*u; lock(G('Hair','hair'),P,np.repeat(n[None],6,0),.012,.006,hw1,np.array([.10,.085,.06])*rng.uniform(.6,1.3),3)
# ---------------------------------------------------------------- clothes: hide jerkin, rags, rope and straps
FW=np.array([0,0,1.]);UP=np.array([0,1,0.]); TOR=['Hips','Spine','Chest','UpperChest','LeftShoulder','RightShoulder','LeftUpperLeg','RightUpperLeg','Neck']
def torso(y0,y1,n,nt,off,top=None,bot=None,keep=('Spine','Chest','UpperChest','Hips'),smooth=(1.2,1.6),arc=None):
    ys=np.linspace(min(y0,.86),y1,n+6); C=np.stack([0*ys,ys,np.interp(ys,[.8,.95,1.1,1.25,1.4,1.5],[-.035,-.035,-.02,-.02,-.03,-.03])],1); TT=b.tree(TOR,.62); a=np.linspace(*arc,nt) if arc else 2*np.pi*np.arange(nt)/nt; R=b.radii(TT,C,FW,np.array([1.,0,0]),48,smooth); O=np.zeros((n,nt,3))
    for j,x in enumerate(a):
        yy=np.linspace(bot(x) if bot else y0,top(x) if top else y1,n); r=np.array([np.interp(y,ys,[np.interp(x%(2*np.pi),2*np.pi*np.arange(49)/48,np.r_[q,q[:1]]) for q in R]) for y in yy])+np.array([off(y,x) for y in yy]); O[:,j]=np.stack([r*np.sin(x),yy,np.interp(yy,ys,C[:,2])+r*np.cos(x)],1)
    return O,b.weights(O.reshape(-1,3),keep)
wob=lambda a,k=0:np.sin(a*7+k)*.5+np.sin(a*13+k*2)*.3+np.sin(a*23+k)*.25
top=lambda a:1.452-.150*np.exp(-((abs((a+np.pi)%(2*np.pi)-np.pi)-1.60)/.46)**4)-.10*np.exp(-(((a+np.pi)%(2*np.pi)-np.pi)/.20)**2)
O,w=torso(.98,1.45,26,72,lambda y,a:.021+.004*np.sin(a*9+y*22)*.6+.003*np.sin(y*60+a*3),top,lambda a:.965+.020*wob(a)); plate(G('Clothes','leather'),O,w,True,.004,uvs=2.5,trim=G('Clothes','sack'),tr=.0040,trims=(0,1,0,0))
for y in (1.36,1.30,1.24,1.18): 
    P=[]; 
    for x in np.linspace(-.020,.020,7): h_=b.full.ray_cast((x,y+x*.35,.35),(0,0,-1)); P.append([x,y+x*.35,(h_[0][2] if h_[0] else .1)+.027])
    tube(G('Clothes','sack'),np.array(P),.0028,b.weights(np.array(P),('Chest','UpperChest','Spine')),False,6)
n,m=16,110;a=2*np.pi*np.arange(m)/m;O=np.zeros((n,m,3))
for i in range(n): u=i/(n-1); f=(np.sin(a*9+.7*np.sin(a*2))*.6+np.sin(a*16+1)*.4)*(.003+.018*u); y=1.005-(.30+.045*wob(a,2)+.05*np.sin(a*2+1))*u; O[i]=np.stack([np.sin(a)*(.182+.045*u**.8+f),y,-.022+np.cos(a)*(.160+.050*u**.8+f)],1)
P=O.reshape(-1,3);u=np.repeat(np.linspace(0,1,n),m);side=sms(-.05,.05,P[:,0]);lg=.78*sms(.05,.9,u);w=np.zeros((len(P),len(names)));w[:,IDX['Hips']]=1-lg;w[:,IDX['LeftUpperLeg']]=lg*side;w[:,IDX['RightUpperLeg']]=lg*(1-side); plate(G('Clothes','sack_dark'),O,w,True,0,uvs=5)
O,w=torso(.985,1.022,4,64,lambda y,a:.032+.003*np.sin(a*30+y*300)); plate(G('Clothes','leather_dark'),O,one({'Spine':.4,'Hips':.6},256),True,.004); z=O[2,0]; q=np.array([[np.cos(t)*.024,np.sin(t)*.022,.008] for t in 2*np.pi*np.arange(16)/16])+z; tube(G('Clothes','iron'),q,.0042,one({'Spine':.4,'Hips':.6},16),True,7)
def limb_(S,A,B,bones,t0,t1,n,off,wt,mat,**k): O=limb(b,bones,A,B,UP if 'Arm' in bones[0] else FW,np.linspace(t0,t1,n),28,off,(1,1.2)); plate(G('Clothes',mat),O,wt if len(wt)>1 else np.repeat(wt,n*28,0),True,.003,**k)
for s,S in ((1,'Left'),(-1,'Right')):
    E,H=J(S+'LowerArm'),J(S+'Hand'); K,F=J(S+'LowerLeg'),J(S+'Foot'); limb_(S,E,H,[S+'LowerArm',S+'Hand',S+'UpperArm'],.34,.93,22,lambda t,a:.007+.0032*np.abs(np.sin(t*42+a*.5)),one(S+'LowerArm'),'sack',uvs=6)
    for q in (.42,.80): limb_(S,E,H,[S+'LowerArm',S+'Hand',S+'UpperArm'],q-.03,q+.03,3,lambda t,a:.0135,one(S+'LowerArm'),'leather_dark')
    limb_(S,K,F,[S+'LowerLeg',S+'Foot',S+'UpperLeg'],.36,.97,26,lambda t,a:.007+.0034*np.abs(np.sin(t*40-a*.5)),one(S+'LowerLeg'),'sack_dark',uvs=6)
    for q in (.48,.70,.90): limb_(S,K,F,[S+'LowerLeg',S+'Foot',S+'UpperLeg'],q-.018,q+.018,3,lambda t,a:.0140,one(S+'LowerLeg'),'leather')
# one battered shoulder plate, held by a strap
c=J('LeftUpperArm')+[.020,.004,.004]; nn_,m=10,27; aa=np.linspace(-1.75,1.75,m); O=np.zeros((nn_,m,3))
for i in range(nn_): u=i/(nn_-1);th=np.pi*.5*u; rr=.022+.074*np.sin(th)**.8+.003*np.sin(aa*3+u*5); O[i]=np.stack([c[0]-.062*np.cos(th)+.055*u**3+.002*np.sin(aa*7),c[1]+np.cos(aa)*rr,c[2]+np.sin(aa)*rr*1.05],1)
plate(G('Clothes','iron'),O,one({'LeftUpperArm':.75,'LeftShoulder':.25},nn_*m),False,.004,trim=G('Clothes','iron'),tr=.0040)
for k in (6,13,20): ball(G('Clothes','iron'),O[7,k]+[0,.002,0],.0068,one({'LeftUpperArm':.75,'LeftShoulder':.25}),8,5)
t=np.linspace(0,1,34); P=[]
for u in t: a_=.45-1.25*u; y=1.405-.40*u; q=torso; h_=b.tree(TOR,.62).ray_cast((np.sin(a_)*.5,y,-.02+np.cos(a_)*.5),(-np.sin(a_),0,-np.cos(a_)),.6); p=np.array(h_[0]) if h_[0] else np.array([np.sin(a_)*.15,y,np.cos(a_)*.12]); P.append(p+np.array([np.sin(a_),0,np.cos(a_)])*.030)
P=g1(np.array(P),1.5,axis=0,mode='nearest'); d=np.gradient(P,axis=0);d/=np.linalg.norm(d,axis=1,keepdims=True); out_=P-[0,0,-.02];out_[:,1]=0;out_/=np.linalg.norm(out_,axis=1,keepdims=True);sd=np.cross(d,out_); O=np.stack([P-sd*.015,P+out_*.002,P+sd*.015],1); plate(G('Clothes','leather_dark'),O,b.weights(O.reshape(-1,3),('Chest','UpperChest','Spine')),False,.003)
out={k:{q:g.done() for q,g in p.items()} for k,p in M.items()}; print({k:{q:len(g['f']) for q,g in p.items()} for k,p in out.items()})
if '--noao' not in sys.argv: bake_ao(out,('hair','wet','eye'))
np.save('/tmp/goblin.npy',out,allow_pickle=True); os.makedirs('assets/slice/goblin',exist_ok=True); print('tris',write('assets/slice/goblin/goblin.glb',out))
