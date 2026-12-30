"""The creatures of the Tower, as bodies.  All of them hang on the same 55 bones as a man, so they move with the game's own animations;
what makes a troll a troll is sculpted here: how thick each limb is, where the head sits, the belly, the hump, the jaw, the nose, the ears, the teeth."""
import re
from kit import *
M_='macrodetails/universal-male-young-'
SRC=open('tools/slice_art/goblin.py',encoding='utf-8').read(); FACE_=eval('{'+re.search(r"('ears/\*ear-shape-pointed'.*?)\}\)",SRC,re.S).group(1)+'}')
HUMAN={k:v for k,v in FACE_.items() if k.startswith(('ears/*ear-shape','cheek/*cheek-bones','head/head-age'))}
def mass(m=.2,lean=.8,avg=0.,fat=0.,heavy=0.): return {**MALE,M_+'maxmuscle-averageweight':m,M_+'averagemuscle-minweight':lean,M_+'averagemuscle-averageweight':avg,M_+'averagemuscle-maxweight':fat,M_+'maxmuscle-maxweight':heavy}
BEASTS={
 'lean':{**mass(),**FACE_,'nose/nose-scale-vert-incr':1.3,'nose/nose-hump-incr':1.4},
 'runt':{**mass(0,1.),**FACE_,'eyes/*eye-scale-incr':1.,'nose/nose-point-down':0.,'nose/nose-scale-vert-decr':.6,'nose/nose-scale-vert-incr':0.,'nose/nose-hump-incr':0.,'nose/nose-volume-incr':1.2,'cheek/*cheek-volume-decr':0.,'cheek/*cheek-volume-incr':.8,'head/head-invertedtriangular':0.,'head/head-round':1.,'mouth/mouth-scale-horiz-incr':1.6,'mouth/mouth-angles-down':0.,'mouth/mouth-angles-up':.6,'eyebrows/eyebrows-angle-down':.2},
 'old':{**mass(0,1.),**FACE_,'nose/nose-scale-vert-incr':1.5,'nose/nose-hump-incr':1.8,'cheek/*cheek-volume-decr':1.6,'head/head-age-incr':1.6,'chin/chin-prominent-incr':1.5,'mouth/mouth-angles-down':1.},
 'gloom':{**mass(0,1.05),**HUMAN,'cheek/*cheek-volume-decr':1.9,'cheek/*cheek-bones-incr':1.3,'eyes/*eye-scale-incr':.9,'eyebrows/eyebrows-angle-down':.8,'nose/nose-scale-depth-decr':1.,'nose/nose-volume-decr':1.,'mouth/mouth-scale-horiz-incr':1.3,'head/head-triangular':0.,'head/head-invertedtriangular':.9,'chin/chin-triangle':.8,'head/head-scale-vert-incr':.5},
 'hob':{**mass(.9,.05,.05),**HUMAN,'head/head-square':.5,'chin/chin-width-incr':.7,'chin/chin-bones-incr':.8,'chin/chin-prominent-incr':.7,'nose/nose-scale-horiz-incr':1.1,'nose/nose-scale-depth-decr':.4,'nose/nose-flaring-incr':1.,'eyebrows/eyebrows-angle-down':1.,'eyebrows/eyebrows-trans-forward':.8,'eyes/*eye-corner2-up':.7,'mouth/mouth-scale-horiz-incr':.6,'mouth/mouth-angles-down':.5,'neck/neck-scale-horiz-incr':.7,'cheek/*cheek-volume-decr':.6},
 'orc':{**mass(1.1,0,0,0,.35),**HUMAN,'head/head-square':1.,'head/head-rectangular':.3,'chin/chin-width-incr':1.3,'chin/chin-bones-incr':1.2,'chin/chin-prominent-incr':1.1,'nose/nose-scale-horiz-incr':.9,'nose/nose-hump-incr':.5,'nose/nose-flaring-incr':.5,'nose/nose-scale-depth-decr':.2,'eyebrows/eyebrows-angle-down':1.,'eyebrows/eyebrows-trans-forward':1.3,'mouth/mouth-scale-horiz-incr':.8,'mouth/mouth-lowerlip-volume-incr':.6,'mouth/mouth-angles-down':.7,'neck/neck-scale-horiz-incr':1.5,'neck/neck-scale-depth-incr':1.1,'cheek/*cheek-volume-decr':.6,'eyes/*eye-scale-decr':.2},
 'ogre':{**mass(.7,0,0,0,.8),**HUMAN,'head/head-square':.7,'head/head-age-incr':.8,'chin/chin-width-incr':1.4,'chin/chin-prominent-incr':1.2,'chin/chin-bones-incr':.9,'nose/nose-scale-horiz-incr':1.3,'nose/nose-volume-incr':1.,'nose/nose-hump-incr':.6,'cheek/*cheek-bones-incr':1.,'eyes/*eye-corner2-up':.8,'mouth/mouth-scale-horiz-incr':1.6,'mouth/mouth-lowerlip-volume-incr':1.,'mouth/mouth-angles-down':1.,'eyebrows/eyebrows-angle-down':1.,'eyebrows/eyebrows-trans-forward':1.6,'neck/neck-scale-horiz-incr':1.5,'neck/neck-scale-depth-incr':1.4},
 'fat':{**mass(.1,0,.1,.8),**FACE_,'cheek/*cheek-volume-decr':0.,'cheek/*cheek-volume-incr':1.3,'head/head-fat-incr':1.,'head/head-invertedtriangular':0.,'head/head-round':.7,'chin/chin-triangle':0.,'chin/chin-width-decr':0.,'chin/chin-width-incr':1.,'neck/neck-double-incr':1.,'neck/neck-scale-horiz-incr':1.2,'nose/nose-volume-incr':1.4,'nose/nose-scale-horiz-incr':1.3,'mouth/mouth-scale-horiz-incr':1.6,'mouth/mouth-lowerlip-volume-incr':1.},
 'bug':{**mass(.7,.0,.0,0,.3),**HUMAN,'head/head-round':.6,'nose/nose-scale-horiz-incr':.6,'nose/nose-scale-vert-decr':.5,'chin/chin-prominent-decr':.6,'eyebrows/eyebrows-angle-down':.7,'mouth/mouth-scale-horiz-incr':.8,'neck/neck-scale-horiz-incr':1.3,'neck/neck-scale-depth-incr':1.,'eyes/*eye-scale-incr':.3},
 'troll':{**mass(.6,.4),**FACE_,'nose/nose-scale-vert-incr':1.6,'nose/nose-volume-incr':1.6,'nose/nose-scale-horiz-incr':1.4,'nose/nose-point-down':.8,'eyes/*eye-scale-incr':0.,'eyes/*eye-scale-decr':.5,'chin/chin-prominent-incr':1.5,'chin/chin-width-decr':0.,'chin/chin-width-incr':.6,'chin/chin-triangle':0.,'head/head-invertedtriangular':0.,'head/head-rectangular':.9,'eyebrows/eyebrows-trans-forward':1.6,'mouth/mouth-scale-horiz-incr':1.4,'mouth/mouth-lowerlip-volume-incr':1.}}
WEARS={'runt':'weak','lean':'goblin warrior archer bomber horn thief golden duelist easy','old':'shaman mending candle','gloom':'stalker sister blind quiet','fat':'chief','bug':'bugbear','hob':'hob_raider hob_soldier hob_archer iron ash champion','orc':'orc_raider orc_guard orc_shaman butcher captain castellan','ogre':'wild_ogre jailer cooper cook','troll':'stone_troll sitter bell'}
EARS={'fat':(.120,-.010,-.045),'bug':(.018,.050,-.004),'lean':(.125,.035,-.05),'runt':(.120,.110,-.02),'old':(.130,-.035,-.055),'gloom':(.055,.150,-.045),'hob':(.040,.055,-.035),'orc':(.030,.012,-.030),'ogre':(.022,-.006,-.004),'troll':(.105,-.045,-.050)}  # out, up, back
class Beast(Person):
    def __init__(s,kind,**k):
        T={q:v for q,v in BEASTS[kind].items() if v}; super().__init__(T,False,{'orc':1.14,'fat':1.1,'bug':1.12,'ogre':1.16,'hob':1.05,'troll':1.02,'runt':.92,'old':.95}.get(kind,1.),**k); s.kind=kind; b=s.b; s.N0=len(b.v)
        em=cv2.imread(MASK+'mpfb_ears.jpg')[...,0]>128; vt=b.r['vt']; ew=np.zeros(len(b.v))
        for F,t in zip(b.F,b.FT):
            for v,u in zip(F,vt[t]): ew[v]=max(ew[v],em[min(2047,int((1-u[1])*2048)),min(2047,int(u[0]*2048))])
        h=b.W[:,IDX['Head']]>.5; out_,up_,bk_=EARS[kind]
        for q in (1,-1):
            m=h&(ew>0)&(np.sign(b.v[:,0])==q); P=b.v[m]; c=np.array([np.abs(P[:,0]).min()*q,P[:,1].min(),P[:,2].mean()]); d=P-c; up=np.clip((P[:,1]-P[:,1].min())/np.ptp(P[:,1]),0,1); o=np.clip(np.abs(P[:,0]-c[0])/np.ptp(P[:,0]),0,1); w=up**(1.7 if kind!='runt' else 1.0)*np.clip(o*1.4,0,1); b.v[m]=P+np.stack([q*(out_*w**1.3+.012*o),up_*w+(.0 if kind not in ('runt','gloom') else .03*np.sin(up*3.14)*o),bk_*w],1)
        s.ears=h&(ew>0); s.head_w=np.clip(b.W[:,IDX['Head']]+b.W[:,IDX['Neck']]*.6,0,1); getattr(s,'_'+kind,lambda:0)(); s.settle()
    # -------------------------------------------- the sculptor's tools
    def W(s,*n): return np.clip(sum(s.b.W[:,IDX[q]] for q in n),0,1)
    def limb(s,a,z,k,at=.5,sp=.6,flat=1.):
        """thicken one bone's flesh; k is how much, at/sp where along it the bulge is"""
        for S in ('Left','Right'):
            A,B=s.J(S+a),s.J(S+z); d=B-A; L=np.linalg.norm(d); d/=L; v=s.b.v; t=(v-A)@d/L; q=v-A-np.outer(t*L,d); w=s.W(S+a); f=1+(k-1)*w*(.45+.55*np.exp(-((t-at)/sp)**2)); s.b.v=v+q*(f-1)[:,None]*np.array([1,1,flat])
    def trunk(s): return 1-s.W(*[S+n for S in ('Left','Right') for n in ('UpperArm','LowerArm','Hand')])
    def girth(s,kx,kz,y0,y1,soft=.10,cz=-.01):
        v=s.b.v; w=sms(y0-soft,y0+soft,v[:,1])*sms(y1+soft,y1-soft,v[:,1])*s.trunk()*(np.abs(v[:,0])<.34); s.b.v=v+np.stack([v[:,0]*(kx-1)*w,0*w,(v[:,2]-cz)*(kz-1)*w],1)
    def push(s,c,rad,vec,mirror=True,only=None):
        for q in ((1,-1) if mirror and abs(c[0])>1e-6 else (1,)):
            C=np.array(c)*[q,1,1]; V=np.array(vec,float)*[q,1,1]; d=(s.b.v-C)/np.array(rad); w=np.exp(-(d**2).sum(1)*1.2); w=w if only is None else w*only; s.b.v=s.b.v+V*w[:,None]
    def swell(s,c,rad,k,only=None):
        d=s.b.v-np.array(c); w=np.exp(-((d/np.array(rad))**2).sum(1)*1.2); w=w if only is None else w*only; s.b.v=s.b.v+d*w[:,None]*k
    def shift_head(s,dy,dz): s.b.v=s.b.v+np.array([0,dy,dz])*s.head_w[:,None]
    def face(s): s.land_(); L=s.b.land; return np.array(L['nose'],float),np.array(L['mouth'],float),s.eyes[0][0].copy()
    def land_(s):
        s.b.N=vnorm(s.b.v,s.b.T); s.eyes=[]
        for k in ('helper-l-eye','helper-r-eye'): ii=sorted({i for f,q in zip(s.F_,s.G_) if q==k for i in f}); P=s.b.v[ii]; s.eyes.append(((P.min(0)+P.max(0))/2,np.ptp(P[:,1])/2))
        o=np.array([0,s.eyes[0][0][1]-1.6660,s.eyes[0][0][2]-.0678]); v=s.b.v; s.b.v=v-o; landmarks(s.b); s.b.v=v; s.b.land={k:q+o for k,q in s.b.land.items()}   # the finder looks where a man's face would be
    def lumps(s,amp,freq,only=None,sharp=1.):
        n=fbm(s.b.v,freq,3); n=np.clip(n,0,None)**sharp*amp; s.b.N=vnorm(s.b.v,s.b.T); N=s.b.N; w=1-np.exp(-(((s.b.v-s.eyes[0][0])/.03)**2).sum(1))-np.exp(-(((s.b.v-s.eyes[1][0])/.03)**2).sum(1)); w=np.clip(w,0,1)*(np.arange(len(s.b.v))<13380)*(s.W(*[S+n for S in ('Left','Right') for n in ('Hand',)])<.3); w=w if only is None else w*only; s.b.v=s.b.v+N*(n*w)[:,None]
    def settle(s):
        b=s.b; s.land_(); b.full=BVHTree.FromPolygons(b.v.tolist(),b.T.tolist()); b.trees={}; s.HT=b.tree(['Head'],.4); s.o=np.array([0,s.eyes[0][0][1]-1.6660,s.eyes[0][0][2]-.0678]); hd=b.v[(b.W[:,IDX['Head']]>.6)&(np.arange(len(b.v))<13380)&~s.ears]; s.top=hd[:,1].max(); s._t={}
    # -------------------------------------------- the creatures
    def _runt(s):
        s.push([0,1.10,.10],[.15,.14,.14],[0,-.015,.085],only=s.trunk()); s.girth(.90,.95,1.28,1.45); s.limb('UpperArm','LowerArm',.80); s.limb('UpperLeg','LowerLeg',.84); n,m,e=s.face(); s.swell(n,[.020,.020,.022],.45); s.swell(e,[.02,.018,.02],.12); s.swell(s.eyes[1][0],[.02,.018,.02],.12); s.push(m,[.05,.02,.03],[0,0,.006])
    def _lean(s): n,m,e=s.face(); s.push(n,[.022,.022,.03],[0,-.012,.020]); s.push([0,1.10,.10],[.11,.10,.12],[0,-.006,.026],only=s.trunk())
    def _old(s): s.shift_head(-.035,.045); n,m,e=s.face(); s.push(n,[.020,.026,.03],[0,-.024,.030]); s.push(m-[0,.045,0],[.03,.025,.03],[0,.004,.022]); s.push([0,1.42,-.12],[.13,.10,.08],[0,.030,-.060],only=s.trunk()); s.limb('UpperArm','LowerArm',.82); s.limb('LowerArm','Hand',.86)
    def _gloom(s):
        s.shift_head(-.01,.030); n,m,e=s.face(); d=(s.b.v-n)/np.array([.024,.030,.03]); w=np.exp(-(d**2).sum(1)*1.2); s.b.v[:,2]-=w*.017; s.push(m,[.045,.018,.03],[0,0,.010]); s.push([.045,e[1]-.045,e[2]-.012],[.018,.022,.03],[-.010,0,-.010]); s.girth(.86,.88,1.02,1.16); s.limb('UpperArm','LowerArm',.80); s.limb('LowerArm','Hand',.84); s.limb('UpperLeg','LowerLeg',.82); s.limb('LowerLeg','Foot',.86)
    def _fat(s):
        s._brawn(1.30,1.22,1.36,1.20,.028); s.girth(1.26,1.30,1.00,1.28); s.push([0,1.10,.13],[.18,.15,.16],[0,-.040,.140],only=s.trunk()); s.push([.09,1.34,.11],[.06,.05,.06],[.004,-.018,.030],only=s.trunk()); s.shift_head(-.040,.040); n,m,e=s.face(); s.push(n,[.024,.024,.03],[0,-.016,.026]); s.swell(n,[.022,.018,.022],.4); s.push([.050,m[1]-.010,m[2]-.045],[.035,.035,.04],[.022,-.012,.006]); s.lumps(.005,30,sharp=1.6)
    def _bug(s):
        s._brawn(1.36,1.50,1.20,1.30,.050); s.girth(1.10,1.20,1.10,1.42); s.shift_head(-.045,.055); n,m,e=s.face(); s.push([0,(n[1]+m[1])/2,n[2]-.014],[.030,.028,.034],[0,-.002,.040]); s.push(m-[0,.02,0],[.030,.022,.035],[0,.002,.024]); s.swell(s.face()[0],[.014,.010,.014],.5); s.push([0,e[1]+.022,e[2]+.02],[.05,.012,.03],[0,-.002,.010])
    def _hob(s): n,m,e=s.face(); s.push([0,e[1]+.022,e[2]+.02],[.055,.012,.03],[0,-.002,.010]); s.push(m-[0,.028,0],[.035,.022,.03],[0,0,.012]); s.limb('UpperArm','LowerArm',1.12,.35); s.limb('LowerArm','Hand',1.12,.25); s.push([.10,1.47,-.03],[.07,.05,.07],[0,.020,-.004])
    def _brawn(s,arm,fore,leg,calf,trap):
        s.limb('UpperArm','LowerArm',arm,.30); s.limb('LowerArm','Hand',fore,.28); s.limb('UpperLeg','LowerLeg',leg,.35); s.limb('LowerLeg','Foot',calf,.35); s.push([.105,1.465,-.04],[.085,.06,.08],[.004,trap,-.018]); s.limb('Foot','Toes',1.18,.4,1.2,1.)
    def _orc(s): # a wall of muscle with a warrior's face
        s._brawn(1.72,1.72,1.34,1.30,.078); s.girth(1.22,1.34,1.24,1.44); s.girth(1.05,1.08,1.02,1.12); s.push([.085,1.335,.10],[.075,.055,.06],[.004,-.004,.030],only=s.trunk()); s.push([0,1.40,-.12],[.18,.11,.08],[0,.026,-.050],only=s.trunk()); s.shift_head(-.040,.045); n,m,e=s.face()
        s.push([0,e[1]+.022,e[2]+.022],[.060,.013,.03],[0,-.004,.017]); s.push(m-[0,.026,0],[.050,.026,.040],[0,.002,.024]); s.push([.054,m[1]-.016,m[2]-.055],[.03,.035,.04],[.020,-.006,.006]); h=s.head_w*sms(e[1]+.03,e[1]+.13,s.b.v[:,1]); s.b.v[:,2]-=h*.014
    def _ogre(s): # half again a man, red, horned, with a belly under the muscle
        s._brawn(1.85,1.80,1.52,1.52,.085); s.girth(1.32,1.40,1.22,1.46); s.girth(1.22,1.24,1.00,1.20); s.push([.095,1.330,.12],[.085,.065,.07],[.006,-.010,.046],only=s.trunk()); s.push([0,1.095,.13],[.17,.13,.15],[0,-.020,.095],only=s.trunk()); s.push([0,1.41,-.13],[.19,.12,.09],[0,.034,-.070],only=s.trunk()); s.shift_head(-.060,.065); n,m,e=s.face()
        s.push([0,e[1]+.022,e[2]+.022],[.060,.014,.03],[0,-.006,.024]); s.push(m-[0,.024,0],[.056,.028,.040],[0,0,.030]); s.push([.058,m[1]-.014,m[2]-.05],[.035,.04,.045],[.026,-.008,.006]); h=s.head_w*sms(e[1]+.02,e[1]+.12,s.b.v[:,1]); s.b.v[:,2]-=h*.014; s.lumps(.005,26,sharp=1.6)
    def _troll(s):
        s._brawn(1.12,1.50,1.05,1.18,.070); s.girth(1.04,1.15,1.24,1.42); s.push([0,1.40,-.13],[.16,.14,.09],[0,.050,-.115],only=s.trunk()); s.push([0,1.08,.12],[.13,.12,.12],[0,-.02,.05],only=s.trunk()); s.shift_head(-.075,.100); n,m,e=s.face()
        s.push(n,[.024,.030,.04],[0,-.034,.048]); s.swell(n+[0,-.03,.04],[.022,.022,.022],.55); s.push(m-[0,.034,0],[.045,.030,.04],[0,-.004,.034]); s.push([0,e[1]+.022,e[2]+.022],[.062,.014,.03],[0,-.004,.024]); s.lumps(.017,20,sharp=1.4)
    # -------------------------------------------- teeth, horns, hair
    def teeth(s):
        m=s.b.land['mouth']; HB=s.b.tree(['Head'],.4); w=one('Head'); K={'lean':[(.0225,.026,.0042),(.0110,.009,.0026)],'runt':[(.0240,.014,.0038),(.013,.010,.0030),(.004,.009,.0028)],'old':[(.0200,.018,.0036)],'gloom':[(x,.013,.0021) for x in (.004,.010,.016,.022,.027)],'hob':[(.0215,.022,.0046)],'orc':[(.0270,.040,.0072),(.0140,.013,.0042)],'ogre':[(.0300,.050,.0085),(.0170,.018,.0055),(.0240,-.020,.0050)],'fat':[(.0270,.034,.0058),(.0130,.012,.0036)],'bug':[(.0140,-.026,.0046),(.0150,.018,.0040)],'troll':[(.0280,.044,.0070),(.0120,.016,.0050)]}[s.kind]
        for x,L,rr in K:
            for q in (1,-1):
                h=HB.ray_cast((x*q,m[1]-.004,.45),(0,0,-1)); z=h[0][2] if h[0] else m[2]; s.horn([x*q,m[1]-.009 if L>0 else m[1]+.006,z-.004],[q*.22*(L>0),1 if L>0 else -1,.22*(L>0)+.05],[0,.3,-.35],abs(L)*(1 if q>0 or s.kind not in ('ogre','troll') else .7),rr,w,'Head','bone:tooth',9,8,.35)
                if s.kind in ('gloom','runt'): s.horn([x*q*1.05,m[1]+.004,z-.003],[0,-1,.1],[0,0,.01],L*.8,rr,w,'Head','bone:tooth',7,5,0.)
        if s.kind=='ogre':
            for q in (1,-1): p=s.near([q*.048,s.eyes[0][0][1]+.070,s.eyes[0][0][2]+.05]); s.horn(p[0]-p[1]*.010,[q*.75,.75,.45],[q*.1,1.,-.35],.150,.0215,w,'Head','bone:horn',14,11,.8)
    def crown_pts(s,n,f):
        b=s.b; tri=b.T[(b.W[:,IDX['Head']][b.T].min(1)>.5)]; tri=tri[~s.ears[tri].any(1)]; c=b.v[tri].mean(1)-s.o; tri=tri[f(c)]; ar=np.linalg.norm(np.cross(b.v[tri[:,1]]-b.v[tri[:,0]],b.v[tri[:,2]]-b.v[tri[:,0]]),axis=1); t=tri[s.rng.choice(len(tri),n,p=ar/ar.sum())]; u=s.rng.dirichlet([1,1,1],n); return (b.v[t]*u[...,None]).sum(1),unit(b.N[t].mean(1))
    def mane(s):
        r=s.rng; w=one('Head'); k=s.kind; tf=lambda P,N,D,L,ww,dr,node='Hair',mat='hair:hair',W=w,**q:[s.tufts(node,mat,[p],[n],[d+r.normal(size=3)*.18],W,L=L*r.uniform(.7,1.2),w=ww,droop=dr,**q) for p,n,d in zip(P,N,D)]
        if k in ('lean','runt','fat'): P,N=s.crown_pts(46 if k!='runt' else 26,lambda c:(c[:,1]>1.735)&(c[:,2]<.045)&(np.abs(c[:,0])<.035)); tf(P,N,[np.array([0,.45,-1.])]*len(P) if k!='runt' else list(N),.085 if k!='runt' else .055,.016,.35)
        elif k=='old': P,N=s.crown_pts(60,lambda c:(c[:,1]>1.66)&(c[:,1]<1.73)&(c[:,2]<.02)); tf(P,N,[np.array([n[0]*.5,-1.,-.2]) for n in N],.15,.014,.6)
        elif k=='hob': # hair drawn up into a black warrior's tail
            top=np.array([0,1.800,-.045])+s.o; P,N=s.crown_pts(330,lambda c:(c[:,1]>1.690-.35*np.clip(c[:,2],-.1,.05)*-1)&(c[:,2]<.055)&(c[:,1]>1.60)); [lock(s.G('Hair','hair:hair'),np.stack([p+n*.003*np.sin(t*3.1)+(top-p)*t+n*np.linalg.norm(top-p)*.22*np.sin(t*3.14) for t in np.linspace(0,1,6)]),np.tile(n,(6,1)),.013,.008,w,np.ones(3)*r.uniform(.6,1.05),int(r.integers(0,3))) for p,n in zip(P,N)]
            for i in range(150): a=r.uniform(0,6.28); L=r.uniform(.20,.34); t=np.linspace(0,1,8)[:,None]; d=np.array([np.cos(a)*.035,0,np.sin(a)*.03]); C=top+[0,.012,0]+d*.4+np.array([0,.055,-.03])*np.sin(np.minimum(t*3.6,3.14))+np.array([0,-L,-.055])*t**1.5+d*t*1.2; lock(s.G('Hair','hair:hair'),C,np.tile(unit(d+[0,.01,-.02]),(8,1)),.016,.008,s.hang(np.repeat(C,1,0))[0:1] if False else w,np.ones(3)*r.uniform(.55,1.05),int(r.integers(0,3)))
            tube(s.G('Hair','brass:ring'),top+np.stack([np.cos(np.arange(14)*.4488)*.018,0*np.arange(14)+.004,np.sin(np.arange(14)*.4488)*.018],1),.0065,one('Head',14),True,7)
        elif k=='orc': # a stiff crest and two braids of beard
            P,N=s.crown_pts(190,lambda c:(np.abs(c[:,0])<.020)&(c[:,1]>1.66)&(c[:,2]<.060)); tf(P,N,[n*1.+np.array([0,.25,-.7]) for n in N],.110,.018,.25)
        elif k=='troll': # moss and weed, down over the shoulders and along the back
            P,N=s.crown_pts(170,lambda c:(c[:,1]>1.68)&(c[:,2]<.050)); tf(P,N,[np.array([n[0]*.55,-.9,min(n[2],0)*.4-.30]) for n in N],.19,.020,1.1)
            b=s.b; cand=np.where((b.v[:,2]<-.09)&(b.v[:,1]>1.22)&(b.v[:,1]<1.56)&(np.abs(b.v[:,0])<.20)&(np.arange(len(b.v))<13380))[0]
            for i in r.choice(cand,150): s.tufts('Hair','hair:hair',[b.v[i]],[b.N[i]],[np.array([b.v[i][0]*2,-1.,-.35])],b.W[i:i+1],L=r.uniform(.09,.16),w=.022,droop=.5)
        elif k=='bug': # fur from crown to heel
            b=s.b; ok=(np.arange(len(b.v))<13380)&(s.W('LeftHand','RightHand','LeftFoot','RightFoot','LeftToes','RightToes')<.3); tri=b.T[ok[b.T].all(1)&~s.ears[b.T].any(1)&(np.array([len(set(t)) for t in b.T])==3)]; c=b.v[tri].mean(1); body_=np.unique(b.F); inb=np.zeros(len(b.v),bool); inb[body_]=True; keep=inb[tri].all(1); tri=tri[keep]; c=c[keep]; L=s.b.land; fd=np.linalg.norm((c-(L['nose']+L['mouth'])/2+[0,-.03,.02])/np.array([.075,.095,.08]),axis=1); tri=tri[fd>1.]; c=c[fd>1.]; ar=np.linalg.norm(np.cross(b.v[tri[:,1]]-b.v[tri[:,0]],b.v[tri[:,2]]-b.v[tri[:,0]]),axis=1); ar=ar*(1+2.2*(c[:,1]>1.5)); t=tri[r.choice(len(tri),2100,p=ar/ar.sum())]; u=r.dirichlet([1,1,1],2100); P=(b.v[t]*u[...,None]).sum(1); N=unit(b.N[t].mean(1)); down=np.where((np.abs(P[:,0])>.24)[:,None],np.stack([np.sign(P[:,0]),0*P[:,0]-.35,0*P[:,0]-.1],1),np.array([0,-1.,-.12]))
            for p,n,d,q in zip(P,N,down,b.W[t[:,0]]): s.tufts('Hair','hair:hair',[p],[n],[d+n*.45+r.normal(size=3)*.16],q[None],L=r.uniform(.045,.080),w=.028,droop=.3,K=3)
        elif k=='ogre': P,N=s.crown_pts(260,lambda c:(c[:,1]>1.69)&(c[:,2]<.030)); tf(P,N,[np.array([n[0]*.5,-.15,-.9]) for n in N],.17,.022,.7)
