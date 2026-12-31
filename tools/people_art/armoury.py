"""Every weapon, forged to the size, grip and axes of the old ones, so nothing about a fight changes. The first four come from the street's gear.py."""
import sys; sys.path.insert(0,'tools/people_art'); sys.path.insert(0,'tools/slice_art')
src=open('tools/slice_art/gear.py',encoding='utf-8').read().split('\n'); k=next(i for i,l in enumerate(src) if l.startswith('out_=')); exec('\n'.join(src[:k]))
from kit import unit,fbm,lock,strands_tex
UP=np.array([0,1.,0])
def ring(P,a,r): return P
def shaft(n,y0,y1,r,mat='timber',wob=.0,swell=.0,seg=14,m=22):
    y=np.linspace(y0,y1,m); u=np.linspace(0,1,m); lathe(G(n,mat),[(.0,y0)]+[(r*(1+swell*np.sin(np.pi*q)+wob*np.sin(q*37)),t) for q,t in zip(u,y)]+[(.0,y1)],seg,uvs=3)
def grip(n,y0,y1,r,mat='leather_dark',turns=16): k=turns*3; lathe(G(n,mat),[(r*(.98+.09*abs(np.sin(i*np.pi/3))),y0+(y1-y0)*i/k) for i in range(k+1)],14,uvs=8)
def band(n,y,h,r,mat='brass',seg=18): lathe(G(n,mat),[(r*.90,y-h/2),(r,y-h/2),(r*1.05,y-h*.3),(r*1.05,y+h*.3),(r,y+h/2),(r*.90,y+h/2)],seg)
def blade(n,mat,rings,z=0.):
    """closed outlines laid one inside another, each with its thickness: a ground blade, the same on both faces"""
    g=G(n,mat)
    for s in (1,-1):
        for (A,ta),(B,tb) in zip(rings,rings[1:]):
            A,B=np.asarray(A,float),np.asarray(B,float); m=len(A)
            for i in range(m):
                j=(i+1)%m; q=np.array([[*A[i],ta*s],[*A[j],ta*s],[*B[j],tb*s],[*B[i],tb*s]]); N=np.cross(q[2]-q[0],q[3]-q[1]); l=np.linalg.norm(N)
                if l<1e-10: continue
                N=N/l*(1 if N[2]*s>0 else -1); N=np.tile(N,(4,1)); g.add(q+[0,0,z],fixf([(0,1,2),(0,2,3)],q,N),q[:,:2]*4,H(4),N)
        P,t=rings[-1]; P=np.asarray(P,float); c=P.mean(0); V=np.array([[*c,t*s]]+[[*p,t*s] for p in P]); N=np.tile([0,0,1.*s],(len(V),1)); g.add(V+[0,0,z],fixf([(0,i+1,(i+1)%len(P)+1) for i in range(len(P))],V,N),V[:,:2]*4,H(len(V)),N)
def inset(P,c,k): P=np.asarray(P,float); return P+(np.asarray(c)-P)*k
def arc(c,r,a0,a1,n): a=np.linspace(a0,a1,n); return [[c[0]+np.cos(q)*r[0],c[1]+np.sin(q)*r[1]] for q in a]
# ---- axe: a bearded head with a brass inlay and a back spike
shaft('w_axe',-.42,.735,.0165,swell=.10); grip('w_axe',-.16,.10,.0195); band('w_axe',-.41,.03,.021); band('w_axe',.105,.012,.0225); band('w_axe',-.165,.012,.0225); lathe(G('w_axe','steel'),[(.0,.795),(.006,.780),(.018,.760),(.021,.735),(.021,.722)],14)
edge=arc((.02,.600),(.300,.300),.86,-.98,15); O=[[.022,.690],[.075,.692],[.130,.725]]+edge+[[.115,.500],[.070,.540],[.022,.545]]; O=np.array(O); O[:,0]=np.minimum(O[:,0],.320); c=(.05,.615)
I=O.copy(); I[3:18]=inset(O[3:18],c,.17); blade('w_axe','steel',[(O,.0),(I,.0065),(inset(I,c,.22),.0100),(inset(I,c,.62),.0125)])
X=inset(I,c,.40); g=G('w_axe','brass')
for s in (1,-1): tube(g,np.stack([X[2:19,0],X[2:19,1],np.full(17,.0108*s)],1),.0026,H(17),False,6)
B=np.array([[-.018,.680],[-.060,.668],[-.110,.640],[-.167,.610],[-.110,.600],[-.060,.575],[-.018,.555]]); blade('w_axe','steel',[(B,.001),(inset(B,(-.03,.617),.30),.0100),(inset(B,(-.03,.617),.7),.0120)])
lathe(G('w_axe','steel'),[(.022,.538),(.028,.545),(.028,.690),(.022,.697)],16,sq=(1.,.95)); [band('w_axe',y,.014,.0285) for y in (.556,.680)]
# ---- hammer: a block of pale stone bound in iron and brass
shaft('w_hammer',-.38,.70,.0185,swell=.08); grip('w_hammer',-.16,.12,.0215); grip('w_hammer',.26,.40,.0212); band('w_hammer',-.37,.035,.024,'iron'); [band('w_hammer',y,.013,.0245) for y in (-.165,.125,.255,.405)]
def block(n,mat,x0,x1,hy,hz,cy,bev=.02,uv=3.,m=36):
    th=2*np.pi*np.arange(m)/m; sq=lambda a,e:np.sign(a)*np.abs(a)**e; R=[]
    for x,k in ((x0+.002,.0),(x0,.86),(x0+bev*.5,.96),(x0+bev,1.),(x1-bev,1.),(x1-bev*.5,.96),(x1,.86),(x1+.002,.0)): R.append(np.stack([np.full(m,x),cy+sq(np.sin(th),.34)*hy*k,sq(np.cos(th),.34)*hz*k],1))
    P=np.array(R); g=G(n,mat); flat(g,P,uv)
block('w_hammer','stone',-.206,.206,.118,.120,.800,.030)
for x in (-.196,.196): block('w_hammer','iron',x-.018,x+.018,.124,.126,.800,.008)
for x in (-.100,.100): block('w_hammer','iron',x-.022,x+.022,.128,.131,.800,.006); block('w_hammer','brass',x-.006,x+.006,.131,.135,.800,.003)
for x in (-.100,.100):
    for y in (-.07,.0,.07):
        for s in (1,-1): ball(G('w_hammer','brass'),[x,.800+y,s*.132],(.0085,.0085,.004),H(),9,5)
lathe(G('w_hammer','iron'),[(.0,.940),(.016,.938),(.034,.932),(.042,.920),(.042,.905)],16); lathe(G('w_hammer','iron'),[(.042,.690),(.036,.672),(.022,.655)],16)
for s in (1,-1): # the sun of the city, cut into the stone and filled
    q=np.array([[np.cos(a)*(.044 if i%2 else .022),.800+np.sin(a)*(.044 if i%2 else .022)] for i,a in enumerate(2*np.pi*np.arange(16)/16)]); V=np.array([[0,.8,s*.1245]]+[[*p,s*.1215] for p in q]); N=np.tile([0,0,1.*s],(17,1)); G('w_hammer','brass').add(V,fixf([(0,i+1,(i+1)%16+1) for i in range(16)],V,N),V[:,:2]*4,H(17),N)
# ---- spear: a leaf blade with lugs, a tassel and a steel foot
shaft('w_spear',-.84,1.09,.0150,m=26); grip('w_spear',-.16,.14,.0180); [band('w_spear',y,.012,.0200,'silver') for y in (-.165,.145)]; lathe(G('w_spear','silver'),[(.0,-.930),(.004,-.915),(.012,-.865),(.018,-.842),(.0165,-.80)],14)
lathe(G('w_spear','silver'),[(.0170,1.03),(.0205,1.035),(.0205,1.06),(.0165,1.075),(.0135,1.17),(.0150,1.185),(.0120,1.20)],16); t=np.linspace(0,1,15); w=.045*np.sin(np.pi*np.clip(t*.80+.115,0,1))**1.25; w[-1]=.0006; y=1.18+.37*t; L=np.concatenate([np.stack([w,y],1),np.stack([-w[::-1],y[::-1]],1)]); M_=np.concatenate([np.stack([w*.42,y],1),np.stack([-w[::-1]*.42,y[::-1]],1)]); C_=np.concatenate([np.stack([w*.10,y],1),np.stack([-w[::-1]*.10,y[::-1]],1)]); blade('w_spear','steel',[(L,.0),(M_,.0045),(C_,.0085)])
for s in (1,-1): B=np.array([[s*.010,1.125],[s*.030,1.120],[s*.045,1.138],[s*.030,1.146],[s*.010,1.150]]); blade('w_spear','silver',[(B,.001),(inset(B,(s*.02,1.135),.4),.005)])
r=np.random.default_rng(3)
for i in range(64): a=r.uniform(0,6.28); d=np.array([np.cos(a),0,np.sin(a)]); q=np.linspace(0,1,5)[:,None]; from_=np.array([0,1.045,0])+d*.018; lock(G('w_spear','hair'),from_+d*.016*np.sin(q*2.2)-UP*q*r.uniform(.085,.125),np.tile(d,(5,1)),.013,.009,H(),np.ones(3)*r.uniform(.6,1.05),int(r.integers(0,3)))
# ---- bow: laminated and recurved, with horn tips
yy=np.linspace(-1,1,61); xs=.040-.237*np.abs(yy)**2.05*(1-.0*np.abs(yy))+.030*np.sin(np.pi*np.clip((np.abs(yy)-.72)/.28,0,1))*np.abs(yy); P=np.stack([xs,yy*.7233,0*yy],1); P[[0,-1],0]=-.197; Tn=unit(np.gradient(P,axis=0)); Nn=np.stack([Tn[:,1],-Tn[:,0],0*yy],1); a=2*np.pi*np.arange(13)/12
def limbs(sel,mat,kw,kt,off=0.):
    q=np.abs(yy[sel]); wz=(.0172-.0095*q)*kw; wx=(.0118-.0055*q)*kt; V=P[sel][:,None]+Nn[sel][:,None]*(np.cos(a)[None,:,None]*wx[:,None,None]+off)+np.array([0,0,1.])*np.sin(a)[None,:,None]*wz[:,None,None]; N=unit(Nn[sel][:,None]*np.cos(a)[None,:,None]/kt+np.array([0,0,1.])*np.sin(a)[None,:,None]); n=len(V); g=G('w_bow',mat); V=V.reshape(-1,3);N=N.reshape(-1,3); g.add(V,fixf(gridf(n,13,False),V,N),np.stack([np.tile(a*.03,n),np.repeat(yy[sel]*.72,13)],1)*4,H(len(V)),N)
limbs(np.arange(61),'timber',1.,1.); limbs(np.arange(61),'horn_dark',.86,.45,-.0060); limbs(np.arange(27,34),'leather',1.22,1.45)
for s in (np.arange(24,27),np.arange(34,37),np.arange(10,12),np.arange(49,51)): limbs(s,'brass',1.12,1.2)
limbs(np.arange(0,4),'bone',1.25,1.3); limbs(np.arange(57,61),'bone',1.25,1.3)
# ---- staff: a living root closed round a crystal
y=np.linspace(-.8,.80,48); c=np.stack([.007*np.sin(y*7)+.004*np.sin(y*17+1),y,.006*np.cos(y*6+.5)],1); rr=.0165*(1+.13*np.sin(y*21)+.10*np.sin(y*9+2)+.35*np.clip((y-.62)/.18,0,1)); c[np.abs(y)<.2]*=[.4,1,.4]
def vine(n,mat,c,r,seg=11): V=[];N=[];T_=unit(np.gradient(c,axis=0)); u=unit(np.cross(T_,[.2,.1,.97])); v=np.cross(T_,u); a=2*np.pi*np.arange(seg+1)/seg; N=u[:,None]*np.cos(a)[None,:,None]+v[:,None]*np.sin(a)[None,:,None]; V=c[:,None]+N*np.asarray(r)[:,None,None]*(1+.07*np.sin(a*3+c[:,1:2]*30))[...,None]; k=len(c); L=np.r_[0,np.cumsum(np.linalg.norm(np.diff(c,axis=0),axis=1))]; G(n,mat).add(V.reshape(-1,3),fixf(gridf(k,seg+1,False),V.reshape(-1,3),N.reshape(-1,3)),np.stack([np.tile(a*.02,k),np.repeat(L,seg+1)],1)*3.,H(k*(seg+1)),N.reshape(-1,3))
vine('w_staff','timber',c,rr); t=np.linspace(0,1,40); vine('w_staff','timber',np.stack([np.cos(t*11)*(.021+.004*t),.30+.48*t,np.sin(t*11)*(.021+.004*t)],1),.0062*(1-.35*t),7); grip('w_staff',-.13,.13,.0200); [band('w_staff',q,.012,.0225) for q in (-.135,.135)]; band('w_staff',-.785,.03,.0215,'brass')
for i in range(5): q=2*np.pi*i/5+.3; t=np.linspace(0,1,14); R_=.022+.100*np.sin(t*2.45)**1.1*(1-.25*t); vine('w_staff','timber',np.stack([np.cos(q+t*.9)*R_,.76+.255*t,np.sin(q+t*.9)*R_],1),.0125*(1-t*.86)+.0008,8)
def crystal(n,c,h,r,seg=6,tw=0.): 
    P=[[[0,-h*.62,0]]*seg,[[np.cos(2*np.pi*i/seg)*r*.86,-h*.24,np.sin(2*np.pi*i/seg)*r*.86] for i in range(seg)],[[np.cos(2*np.pi*i/seg+tw)*r,h*.10,np.sin(2*np.pi*i/seg+tw)*r] for i in range(seg)],[[0,h*.60,0]]*seg]; flat(G(n,'gem'),np.array(P)+np.array(c),3.)
crystal('w_staff',(0,.885,0),.195,.038,6,.25); [crystal('w_staff',(np.cos(q)*.046,.845,np.sin(q)*.046),.070,.012,5) for q in (.8,2.9,5.0)]
# ---- greatsword
t=np.r_[0,.05,.10,.105,np.linspace(.16,.88,12),.93,.965,.99,1.]; R=[]
for u in t: y=.075+u*1.375; w=(.030 if u<=.10 else .049-.017*u)*(1 if u<.88 else np.sqrt(max(1-((u-.88)/.12)**1.6,0))+.001); th=(.0068-.0024*u)*(1 if u<.93 else max((1-u)/.07,.05)); f=.58 if .02<u<.66 else 1.; k=w*(.30 if u>.1 else .72); R.append([[w,y,0],[k,y,th],[k*.42,y,th*f],[-k*.42,y,th*f],[-k,y,th],[-w,y,0],[-k,y,-th],[-k*.42,y,-th*f],[k*.42,y,-th*f],[k,y,-th]])
flat(G('w_greatsword','steel'),R); x=np.linspace(-1,1,25); vine('w_greatsword','brass',np.stack([x*.196,.052+.050*np.abs(x)**2.4,0*x],1),.0118+.0040*np.abs(x)**3,10); [ball(G('w_greatsword','brass'),[s*.196,.106,0],.0145,H(),12,8) for s in (1,-1)]; lathe(G('w_greatsword','brass'),[(.0,.030),(.026,.032),(.030,.050),(.027,.068),(.018,.080)],18,sq=(1.5,.72)); ball(G('w_greatsword','gem'),[0,.052,.021],(.012,.012,.006),H(),12,7); ball(G('w_greatsword','gem'),[0,.052,-.021],(.012,.012,.006),H(),12,7)
grip('w_greatsword',-.205,.034,.0165,turns=18); band('w_greatsword',-.085,.010,.0185); lathe(G('w_greatsword','brass'),[(.0,-.270),(.014,-.267),(.027,-.250),(.030,-.232),(.024,-.212),(.015,-.203)],16)
MATS={'steel':'steel:plate','brass':'brass:trim','leather_dark':'leather_dark:grip','leather':'leather:grip','iron':'iron:iron','planks':'timber:wood','timber':'timber:wood','cloth':'cloth:shield','cloth_trim':'cloth:trim','sack':'sack:grip','bone':'bone:horn','horn_dark':'bone:dark','stone':'stone:stone','gem':'gem:a','hair':'hair:tassel','silver':'silver:trim'}
out={n:{} for n in M}
for n,p in M.items():
    q={}
    for k,g in p.items(): q.setdefault(MATS.get(k,k+':x'),[]).append(g.done())
    for k,gs in q.items(): o=0;f=[]; [f.append(g['f']+sum(len(h['v']) for h in gs[:i])) for i,g in enumerate(gs)]; out[n][k]={a:np.concatenate([g[a] for g in gs]) for a in ('v','n','uv','w','c')}|{'f':np.concatenate(f)}
print({n:(sum(len(g['f']) for g in p.values()),sorted(p),np.concatenate([g['v'] for g in p.values()]).min(0).round(3).tolist(),np.concatenate([g['v'] for g in p.values()]).max(0).round(3).tolist()) for n,p in out.items()}); write('assets/people/weapons.glb',out,True)
