"""The six callings, a man and a woman of each:  heroes.py Knight m   (or f; run with SKEL=tools/people_art/skel_f.json)"""
import sys; sys.path.insert(0,'tools/people_art')
from kit import *
cls,sex=sys.argv[1],sys.argv[2]; fem=sex=='f'; OUTDIR='assets/people/'
def T(**k):
    """face and build on top of the plain young body: Python names, "__" for "/" and a leading "x_" for left and right"""
    d=dict(WOMAN if fem else MAN); d.update(EXTRA); return {k:v for k,v in d.items() if v}
M_='macrodetails/universal-%s-young-'%('female' if fem else 'male')
STRONG={M_+'maxmuscle-averageweight':1.0,M_+'averagemuscle-averageweight':0.}; HEAVY={M_+'maxmuscle-averageweight':.55,M_+'maxmuscle-maxweight':.45,M_+'averagemuscle-averageweight':0.}; LEAN={M_+'maxmuscle-averageweight':.2,M_+'averagemuscle-averageweight':.45,M_+'averagemuscle-minweight':.35}
CALM={'eyes/*eye-height1-decr':.45,'eyes/*eye-height2-decr':.35,'eyes/*eye-height3-decr':.6,'eyes/*eye-eyefold-down':.35,'mouth/mouth-angles-up':.30,'mouth/mouth-scale-horiz-incr':.10,'eyebrows/eyebrows-trans-down':.2}
F={'Knight':{**STRONG,**CALM,'head/head-oval':.3,'chin/chin-prominent-incr':.25,'chin/chin-width-incr':.25,'chin/chin-bones-incr':.3,'cheek/*cheek-bones-incr':.35,'cheek/*cheek-volume-decr':.35,'nose/nose-hump-decr':.2},
 'Vanguard':{**HEAVY,**CALM,'head/head-square':.7,'chin/chin-width-incr':.6,'chin/chin-prominent-incr':.3,'nose/nose-scale-horiz-incr':.45,'nose/nose-volume-incr':.4,'eyebrows/eyebrows-trans-forward':.4,'cheek/*cheek-volume-incr':.2,'neck/neck-scale-horiz-incr':.6,'neck/neck-scale-depth-incr':.5},
 'Reaver':{**STRONG,**CALM,'head/head-rectangular':.5,'chin/chin-width-incr':.45,'chin/chin-prominent-incr':.35,'nose/nose-hump-incr':.4,'eyebrows/eyebrows-trans-forward':.5,'eyebrows/eyebrows-angle-down':.4,'cheek/*cheek-bones-incr':.5,'cheek/*cheek-volume-decr':.5,'neck/neck-scale-horiz-incr':.4},
 'Sentinel':{**(STRONG if fem else LEAN),**CALM,('macrodetails/african-%s-young'%('female' if fem else 'male')):.75,('macrodetails/caucasian-%s-young'%('female' if fem else 'male')):.25,'head/head-oval':.6,'cheek/*cheek-bones-incr':.5,'nose/nose-scale-horiz-decr':.25},
 'Ranger':{**LEAN,**CALM,'head/head-triangular':.35,'chin/chin-width-decr':.2,'nose/nose-point-up':.25,'cheek/*cheek-bones-incr':.3,'eyes/*eye-corner2-up':.3},
 'Mage':{**LEAN,**CALM,'head/head-oval':.5,'nose/nose-scale-vert-incr':.25,'cheek/*cheek-volume-decr':.4,'cheek/*cheek-bones-incr':.3,**({('macrodetails/caucasian-male-old'):.55,('macrodetails/caucasian-male-young'):.45} if not fem else {'eyes/*eye-corner2-up':.4})}}
EXTRA=dict(F[cls]); 
if fem: EXTRA={k:(v*.45 if k.startswith(('chin/chin-w','head/head-s','head/head-r','neck/','nose/nose-v','nose/nose-scale-h')) else v*.55 if 'maxmuscle' in k else v) for k,v in EXTRA.items() if not k.startswith(('chin/chin-w','chin/chin-b','chin/chin-prom'))}; EXTRA.setdefault(M_+'averagemuscle-averageweight',0); EXTRA[M_+'averagemuscle-averageweight']=max(.45,EXTRA[M_+'averagemuscle-averageweight']); EXTRA.update({'eyes/*eye-scale-incr':.22,'eyes/*eye-corner2-up':.3,'chin/chin-width-decr':.35,'chin/chin-triangle':.25,'cheek/*cheek-volume-decr':.55,'cheek/*cheek-bones-incr':.35,'head/head-oval':.7,'head/head-fat-decr':.55,'head/head-scale-horiz-decr':.18,'nose/nose-scale-vert-decr':.25,'nose/nose-volume-decr':.45,'nose/nose-point-width-decr':.4,'nose/nose-width2-decr':.4,'forehead/forehead-nubian-incr':.15,'eyebrows/eyebrows-trans-backward':.35,'mouth/mouth-cupidsbow-incr':.4,'mouth/mouth-scale-horiz-decr':.1,'neck/neck-scale-horiz-decr':.35,'neck/neck-scale-depth-decr':.25,'eyebrows/eyebrows-trans-up':.35,'mouth/mouth-lowerlip-volume-incr':.25,'mouth/mouth-upperlip-volume-incr':.2,'nose/nose-scale-horiz-decr':.45})
else: EXTRA.setdefault('eyes/*eye-scale-incr',.15)
p=Person(T(),fem,{'Vanguard':1.06,'Reaver':1.04}.get(cls,1.),seed=len(cls)*7+fem); J=p.J; b=p.b; SIDES=(('Left',1),('Right',-1))
FACE={'Knight':dict(base='cf9d7f',stubble=0. if fem else .35,hair='6b4a2c'),'Vanguard':dict(base='c08d6c',stubble=0. if fem else .5,hair='4a4038'),'Reaver':dict(base='cd9a7e',stubble=0. if fem else .5,hair='6a2413'),'Sentinel':dict(base='8f6146',stubble=0. if fem else .12,hair='17120f'),'Ranger':dict(base='c99a78',stubble=0. if fem else .28,hair='5a4022'),'Mage':dict(base='d6ab92',stubble=0.,hair='8a8a92')}[cls]
BROW={'Knight':'5a3f26','Vanguard':'3a322c','Reaver':'5e2412','Sentinel':'15110f','Ranger':'55401f' if not fem else '3a2415','Mage':'a9a9b4' if not fem else '2a1f38'}[cls]
if fem and cls=='Knight': BROW='8a6a38'
p.head(tex='%s_%s'%(cls.lower(),sex),mat='head_%s_%s:skin'%(cls.lower(),sex),seed=5+fem,brow=BROW,brows=.6 if fem else 1.,**(dict(lip='b4544e' if cls!='Sentinel' else '9a4a40',lipk=.75,blush=.5) if fem else {}),**FACE)
HAIR={'Knight':('swept','braid'),'Vanguard':(None,'bob'),'Reaver':('wild','wild'),'Sentinel':('knot','braid'),'Ranger':('tousled','pony'),'Mage':('long','long')}[cls][fem]
if HAIR: p.hair(HAIR,dense=.62,long_={'Reaver':1.15,'Mage':1.1 if fem else .75}.get(cls,1.))
wide=lambda q:np.abs(q[:,0])
if cls=='Knight':
    p.shirt('Under','mail:a',sleeve=.66,off=.004,fold=.001,uvs=11); p.trousers('Under','mail:a',off=.004,fold=.001,uvs=11); p.gloves()
    p.gorget(); p.cuirass(); p.sun(); p.faulds(); [p.pauldron(s) for S,s in SIDES]; [p.arm_plate(S) for S,s in SIDES]; [p.leg_plate(S) for S,s in SIDES]; p.belt(y=1.040)
    p.skirt('Skirt','cloth:main',y=.985,L=.42,hem='cloth:trim',r=(.170,.146)); p.panel('Skirt','cloth:main',y=1.03,L=.50,w0=.075,w1=.105,hem='cloth:trim',z=.052); p.cape(clear=.032,belt=.185); [ball(p.G('Cape','brass:trim'),[s*.118,1.468,.056],(.020,.020,.009),one('UpperChest'),14,7) for S,s in SIDES]; tube(p.G('Cape','brass:trim'),np.array([[x*.118,1.462-.020*(1-x*x),.066+.018*(1-x*x)] for x in np.linspace(-1,1,15)]),.0032,one('UpperChest',15),False,6)
    p.helm(kind='wings' if fem else 'sallet',plume='hair:plume')
elif cls=='Vanguard':
    p.shirt('Shirt','quilt:main',sleeve=.64,y0=.86,smooth=20,off=.014,fold=.003,neck=.080,uvs=5); p.trousers('Trousers','leather_dark:trousers',off=.003,fold=.001); p.gloves(cuff='leather_dark:gloves')
    p.cuirass(mat='steel_dark:plate',off=.034,ridge=.2,th=.004,top=1.440); O=p.cu
    for a0 in (-1,1): p.strap([[a0*.15,1.47,.05],[a0*.10,1.36,.16],[0,1.27,.18],[-a0*.12,1.15,.15]],node='Armor',wd=.019,lift=.055,studs='brass:trim')
    c=O[17,0]; ball(p.G('Armor','brass:trim'),c+[0,-.02,.016],(.052,.052,.016),one('UpperChest'),24,8); ball(p.G('Armor','steel_dark:plate'),c+[0,-.02,.026],(.030,.030,.014),one('UpperChest'),20,8)
    for S,s in SIDES: p.pauldron(s,mat='steel_dark:plate',size=1.32,lames=4,crest=.012); p.arm_plate(S,mat='steel_dark:plate',upper=False,big=.007); p.leg_plate(S,mat='steel_dark:plate',big=.004)
    p.faulds(mat='steel_dark:plate',n=2,off=.036); p.belt(y=1.035,h=.066,off=.050,size=1.35); p.skirt('Skirt','leather_dark:skirt',y=.99,L=.33,wave=.4,uvs=4,shoulder=.012); p.flaps('Skirt','leather:main','brass:trim',y=1.0,L=.31,n=13,off=.046,stud='brass:trim'); p.fur_collar(r1=.200,y1=1.415,rows=4,per=50,L=.055)
    p.panel('Skirt','cloth:main',y=1.02,L=.46,w0=.085,w1=.105,hem='brass_cloth:trim',z=.075)
    if not fem: p.beard(.115,point=.75,dense=.6)
    p.helm(mat='steel_dark:plate',kind='nasal')
elif cls=='Reaver':
    fur=lambda: p.fur_collar(r1=.235,y1=1.375,rows=6,per=60,L=.078)
    p.skin(lambda q:np.minimum(wide(q)-.10,q[:,1]-1.0)); p.shirt('Shirt','leather:vest',sleeve=.235 if not fem else .245,y0=.95,neck=.092,drop=.7 if not fem else .15,off=.012,smooth=30,fold=.003,hem='leather_dark:belt',hr=.005,uvs=10)
    p.trousers('Trousers','cloth:trousers',y0=.31,off=.012,fold=.003); p.boots(top=.72,trim='leather_dark:boots'); r=p.rng
    for S,s in SIDES: # fur round the boot tops
        K,F_=J(S+'LowerLeg'),J(S+'Foot'); c=K+(F_-K)*.27
        for i in range(74): a=r.uniform(0,6.28); d=np.array([np.sin(a),0,np.cos(a)]); p.tufts('Fur','hair:fur',[c+d*np.array([.064,0,.066])+UP*r.uniform(-.02,.03)],[d],[d*.35-UP],one(S+'LowerLeg'),L=.062)
    fur(); p.pauldron(1,mat='steel_dark:plate',trim='bone:horn',size=1.12,lames=3,spikes=3); [p.bracer(S,studs='steel:plate',t0=.24,t1=.90) for S,s in SIDES]; p.gloves(fingers=False)
    p.strap([[-.15,1.46,.07],[-.05,1.32,.16],[.07,1.18,.15],[.15,1.06,.10]],node='Straps',studs='bone:horn'); p.strap([[-.15,1.46,-.12],[-.02,1.30,-.18],[.10,1.14,-.16],[.16,1.06,-.10]],node='Straps')
    p.belt(h=.070,y=1.015,off=.030,size=1.4); p.skirt('Skirt','cloth:main',y=1.0,L=.44,ragged=.10,wave=.9); p.flaps('Skirt','leather:main','leather_dark:belt',y=1.015,L=.24,n=9,arc=(1.0,2*np.pi-1.0),off=.036); p.panel('Skirt','cloth:main',y=1.02,L=.52,w0=.075,w1=.10,hem='leather_dark:belt',z=.040)
    c=p._t; w=one('Hips'); q=np.array([0,1.050,.0]); h=b.full.ray_cast((0,1.050,.5),(0,0,-1)); z=h[0][2]+.040; G=p.G('Belt','bone:horn')  # the skull on the buckle
    ball(G,[0,1.058,z],(.032,.034,.026),w,16,10); ball(G,[0,1.030,z+.008],(.019,.017,.019),w,12,7); [ball(p.G('Belt','leather_dark:belt'),[x*.0115,1.056,z+.0225],(.0078,.0085,.006),w,9,6) for x in (-1,1)]; [p.horn([x*.026,1.075,z],[x,.35,.2],[0,1,.2],.055,.008,w,'Belt','bone:horn',8,8,.7) for x in (-1,1)]
    p.cape(mat='hide:cape',trim='',L=.62,w0=.20,w1=.07,at=(0,1.45,-.150),ragged=.20); p.pouch([.155,.975,.085],yaw=.9)
    if not fem: p.beard(.075,point=.5,dense=.7)
    p.helm(mat='steel_dark:plate',kind='horns')
elif cls=='Sentinel':
    p.shirt('Shirt','cloth:light',sleeve=.40,y0=.90,off=lambda V:.003+.010*sms(.20,.27,np.abs(V[:,0])),fold=.002,hem='cloth:trim',hr=.004); p.skin(lambda q:wide(q)-.33); p.trousers('Trousers','cloth:light',y0=.43,off=.003,fold=.0012)
    p.scales(1.055,1.44,rows=9,off=.026,top=lambda a:1.452-.120*np.exp(-((abs(wrap(a))-1.60)/.48)**4)-.03*np.exp(-(abs(wrap(a))/.3)**2)); p.cowl('Armor','cloth:light','cloth:trim',r1=.165,y1=1.435,neck=.080,wave=0.)
    for S,s in SIDES:
        A=J(S+'UpperArm')
        for i in range(4): # laced shoulder guards
            m=17;a=np.linspace(-1.25,1.25,m); x0=-.035+i*.046; r0=.098-.004*i; O=np.stack([np.stack([np.full(m,A[0]+s*(x0+.058*v)),A[1]+.004+np.cos(a)*(r0+.006*v),A[2]+np.sin(a)*(r0+.006*v)*1.08],1) for v in np.linspace(0,1,4)]); plate(p.G('Armor','lamellar:a' if i%2 else 'lamellar:b'),O,one({S+'UpperArm':.5+.13*i,S+'Shoulder':.5-.13*i},4*m),False,.0025,uvs=6,trim=p.G('Armor','silver:trim'),tr=.0028)
        p.bracer(S,mat='lamellar:a',strap='leather:belt',off=.012,studs='silver:trim',straps=2); p.leg_plate(S,mat='lamellar:a',trim='silver:trim',strap='',thigh=False,foot=False); p.wraps(S,'LowerArm',.86,.99,turns=3,mat='cloth:light')
    p.boots(top=.30,cuff=False,trim='leather:boots'); p.belt(mat='cloth:sash',h=.075,y=1.0,off=.040,metal='silver:trim'); p.skirt('Skirt','cloth:light',y=1.0,L=.46,hem='cloth:trim',wave=1.0,shoulder=.010); p.flaps('Skirt','lamellar:a','silver:trim',y=1.0,L=.25,n=14,off=.034,stud='silver:trim'); p.panel('Skirt','cloth:main',y=1.01,L=.54,w0=.07,w1=.095,hem='cloth:trim',z=.056)
    p.cape(mat='cloth:light',L=1.0,w0=.12,w1=.13,wave=.8,clear=.032,belt=.185); o=p.o   # winged circlet
    G=p.G('Crown','silver:trim'); a=2*np.pi*np.arange(40)/40; tube(G,np.stack([np.sin(a)*.1005,1.716+o[1]+.012*np.cos(a),-.012+o[2]+np.cos(a)*.1215],1),.0052,one('Head',40),True,8); ball(p.G('Crown','gem:a'),[0,1.732+o[1],.112+o[2]],(.012,.016,.007),one('Head'),14,8)
    for s in (1,-1):
        p.wing(s,np.array([s*.104,1.708,.022])+o,'Crown','silver:trim')
    p.helm(kind='wings',trim='silver:trim')
elif cls=='Ranger':
    p.shirt('Shirt','cloth:shirt',sleeve=.655,y0=.90,off=lambda V:.004+.006*sms(.18,.25,np.abs(V[:,0]))*sms(.56,.46,np.abs(V[:,0])),fold=.0045); p.shirt('Vest','leather:vest',sleeve=.215,y0=.96,neck=.085,drop=.25,off=.017,fold=.002,smooth=30,hem='leather_dark:belt',hr=.004,uvs=10); p.trousers('Trousers','cloth:trousers',y0=.36,off=.009,fold=.0028); p.boots(top=.86); p.gloves(fingers=False)
    for y in (1.36,1.31,1.26,1.21,1.16): # lacing
        for s in (1,-1): q=[]; [q.append([x,y+s*x*.6,(b.full.ray_cast((x,y+s*x*.6,.5),(0,0,-1))[0] or [0,0,.1])[2]+.0275]) for x in np.linspace(-.021,.021,6)]; tube(p.G('Vest','sack:cord'),np.array(q),.0024,b.weights(np.array(q),('Chest','UpperChest','Spine')),False,5)
    p.skirt('Skirt','cloth:main',y=1.0,L=.32,slit=(0,.22),hem='cloth:trim',wave=.9); [p.bracer(S,studs='brass:trim',t0=.26,t1=.88,off=.015) for S,s in SIDES]; p.belt(h=.045,y=1.015,off=.030); p.pouch([.165,.985,.075],yaw=1.0); p.pouch([.10,.985,.145],(.034,.042,.024),yaw=.45); p.strap([[-.15,1.46,.06],[-.05,1.33,.16],[.07,1.18,.15],[.16,1.04,.09]],studs='brass:trim')
    p.hood(mat='cloth:hood'); p.cape(mat='cloth:hood',trim='cloth:trim',L=.70,w0=.17,w1=.12,clear=.032,belt=.185,at=(0,1.45,-.135))
    A=np.array([.12,1.10,-.215]);B=np.array([-.135,1.50,-.225]); d=unit(B-A); u=unit(np.cross(d,FW)); v=np.cross(d,u); w=one({'UpperChest':.8,'Chest':.2}); a=2*np.pi*np.arange(20)/20; O=np.stack([A+(B-A)*t+(u*np.cos(a)[:,None]*1.0+v*np.sin(a)[:,None]*.8)*r for t,r in ((0,.034),(.02,.045),(.5,.050),(.97,.056),(1,.057))]); plate(p.G('Quiver','leather:vest'),O,np.repeat(w,100,0),True,.004,uvs=4,trim=p.G('Quiver','brass:trim'),tr=.004)
    for t in (.12,.55,.86): q=A+(B-A)*t; tube(p.G('Quiver','leather_dark:belt'),q+(u*np.cos(a)[:,None]+v*np.sin(a)[:,None]*.8)*(.0485+.008*t),.005,np.repeat(w,20,0),True,6)
    for i in range(9): # arrows
        o=(u*np.cos(i*2.4)*.8+v*np.sin(i*2.4)*.65)*.036*np.sqrt((i+.5)/9); e=B+o+d*(.095+.02*np.sin(i*5)); tube(p.G('Quiver','bone:horn'),np.stack([B+o-d*.05,(B+o+e)/2,e]),.0036,np.repeat(w,3,0),False,5)
        for k in range(3): x=unit(u*np.cos(k*2.09+i)+v*np.sin(k*2.09+i)); q=np.stack([[e-d*.070,e-d*.058+x*.015],[e-d*.012,e+d*.002+x*.013]]); plate(p.G('Quiver','cloth:feather'),q,np.repeat(w,4,0),False,.0008)
    H=np.array([-.205,.90,.01]); w=one({'Hips':.6,'RightUpperLeg':.4}); q=np.stack([[H+[0,-.13+.20*t,0]+np.array([.010*np.cos(x),0,.019*np.sin(x)])*(1.1 if t else .7) for x in a] for t in (0,.5,1)]); plate(p.G('Belt','leather_dark:belt'),q,np.repeat(w,60,0),True,.002); tube(p.G('Belt','bone:horn'),np.stack([H+[0,.075+.02*i,0] for i in range(5)]),.0105,np.repeat(w,5,0),False,8); ball(p.G('Belt','brass:trim'),H+[0,.165,0],(.013,.010,.013),w,10,6); ball(p.G('Belt','brass:trim'),H+[0,.074,0],(.010,.007,.026),w,10,6)
    p.helm(mat='leather:vest',trim='brass:trim',kind='nasal')
elif cls=='Mage':
    p.shirt('Shirt','cloth:main',sleeve=.50,y0=.92,off=.011,fold=.006); p.trousers('Trousers','cloth:trousers',off=.006,fold=.004); p.boots(top=.45,cuff=False)
    for S,s in SIDES: # wide hanging sleeves
        E,H=J(S+'LowerArm'),J(S+'Hand'); A=J(S+'UpperArm'); m=40;n=14;a=2*np.pi*np.arange(m)/m; O=np.zeros((n,m,3)); xs=np.linspace(.62,1.0,n)
        for i,t in enumerate(xs): u=i/(n-1); c=A+(H-A)*t; r=.050+.062*u**1.2; dr=np.clip(-np.cos(a),0,1)**1.2*.085*u**1.4; O[i]=np.stack([np.full(m,c[0])+s*.012*np.sin(a*5)*u,c[1]+np.cos(a)*r*.80-dr+.004*np.sin(a*7+u*4),c[2]+np.sin(a)*r*1.0+.005*u*np.sin(a*9+1)],1)
        O=g1(O,1.0,axis=0,mode='nearest'); W=np.zeros((n*m,len(names))); k=np.repeat(sms(.45,.75,xs),m); W[:,IDX[S+'LowerArm']]=k; W[:,IDX[S+'UpperArm']]=1-k; plate(p.G('Shirt','cloth:main'),O,W,True,.003,uvs=6); q=O[-3:]; q=q+unit(q-(H+0))*[0,.0025,.0025]; plate(p.G('Shirt','cloth:trim'),q,W[-3*m:],True,.002,uvs=6); p.wraps(S,'LowerArm',.35,.95,node='Shirt',mat='cloth:light',turns=8)
    p.skirt('Skirt','cloth:main',y=1.02,L=.86,slit=(0,.26),hem='cloth:trim',flare=.13,wave=1.25,n=24,leg=.72); p.skirt('Skirt','cloth:light',y=1.0,L=.80,flare=.085,wave=.8,n=20,leg=.74,shoulder=.010); p.panel('Skirt','cloth:light',y=1.02,L=.66,w0=.055,w1=.080,hem='cloth:trim',z=.050)
    p.belt(mat='cloth:sash',h=.085,y=1.005,off=.027,size=1.2); p.cowl('Mantle','cloth:mantle','cloth:trim',r1=.235,y1=1.345,neck=.086); p.cowl('Mantle','cloth:trim','brass:trim',r1=.135,y1=1.455,neck=.080,yt=p.neck[1]+.057,wave=0.)
    c=np.array([0,1.405,0]); z=(b.full.ray_cast((0,1.405,.5),(0,0,-1))[0])[2]+.040; ball(p.G('Mantle','brass:trim'),[0,1.405,z],(.026,.030,.009),one('UpperChest'),18,8); ball(p.G('Mantle','gem:a'),[0,1.405,z+.006],(.016,.020,.010),one('UpperChest'),14,8)
    p.cape(mat='cloth:mantle',trim='cloth:trim',L=1.08,w0=.17,w1=.20,clear=.032,belt=.185,at=(0,1.45,-.140))
    w=one({'Hips':.7,'LeftUpperLeg':.3}); B=np.array([.215,.90,.02])  # the book at the belt
    for q,mt,e in (((.022,.075,.055),'leather:book',0),((.018,.070,.057),'paper:page',.003)): 
        X=np.array([[x,y,z] for x in(-1,1) for y in(-1,1) for z in(-1,1)],float)*q+B+[0,0,e]; f=np.array([(0,1,3),(0,3,2),(4,6,7),(4,7,5),(0,4,5),(0,5,1),(2,3,7),(2,7,6),(0,2,6),(0,6,4),(1,5,7),(1,7,3)]); V=X[f].reshape(-1,3); N=np.repeat(unit(np.cross(X[f[:,1]]-X[f[:,0]],X[f[:,2]]-X[f[:,0]])),3,0); N*=np.sign((N*(V-B)).sum(1))[:,None]; p.G('Belt',mt).add(V,fixf(np.arange(36).reshape(-1,3),V,N),V[:,1:]*4,np.repeat(w,36,0),N)
    p.pouch([-.17,.965,.075],yaw=-1.); 
    for i,x in enumerate((-.13,-.10)): z=(b.full.ray_cast((x,1.0,.5),(0,0,-1))[0])[2]+.045; ball(p.G('Belt','gem:%s'%'ab'[i%2]),[x,.955,z],(.012,.020,.012),one('Hips'),12,8); ball(p.G('Belt','brass:trim'),[x,.978,z],(.006,.007,.006),one('Hips'),8,5)
    if not fem: p.beard(.150,point=.7,dense=.8)
    G=p.G('Crown','brass:trim'); o=p.o; a=2*np.pi*np.arange(40)/40; tube(G,np.stack([np.sin(a)*.1045,1.716+o[1]+.012*np.cos(a),-.012+o[2]+np.cos(a)*.125],1),.0040,one('Head',40),True,8); ball(p.G('Crown','gem:a'),[0,1.730+o[1],.115+o[2]],(.010,.014,.006),one('Head'),14,8)
    p.helm(kind='sallet')
p.finish(OUTDIR+'%s_%s.glb'%(cls.lower(),sex))
