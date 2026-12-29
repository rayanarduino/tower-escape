"""The slice's sword, shield, cleaver and club: same size, same grip point and same axes as the old ones."""
from body import *
M={}; H=lambda n=1:one('Hips',n)
def G(node,mat): return M.setdefault(node,{}).setdefault(mat,Geo())
def lathe(g,prof,seg=20,c=(0,0,0),uvs=4.,R=None,sq=(1,1)):
    prof=np.array(prof,float); th=2*np.pi*np.arange(seg+1)/seg; V=np.stack([np.stack([np.cos(th)*r*sq[0],0*th+y,np.sin(th)*r*sq[1]],1) for r,y in prof]); d=np.gradient(prof,axis=0); nn=np.stack([d[:,1],-d[:,0]],1); nn/=np.linalg.norm(nn,axis=1,keepdims=True)+1e-9; N=np.stack([np.stack([np.cos(th)*a/sq[0],0*th+b,np.sin(th)*a/sq[1]],1) for a,b in nn]); N/=np.linalg.norm(N,axis=2,keepdims=True); L=np.r_[0,np.cumsum(np.linalg.norm(np.diff(prof,axis=0),axis=1))]; uv=np.stack([np.repeat((th*prof[:,0].max())[None],len(prof),0),np.repeat(L[:,None],seg+1,1)],-1)*uvs; V=V.reshape(-1,3);N=N.reshape(-1,3)
    if R is not None: V=V@R.T;N=N@R.T
    V=V+np.array(c); g.add(V,fixf(gridf(len(prof),seg+1,False),V,N),uv.reshape(-1,2),H(len(V)),N)
def flat(g,P,uvs=4.):
    """faceted sheet from rings of points: every facet keeps its own normal, for ground steel"""
    P=np.array(P); n,m=P.shape[:2]
    for i in range(n-1):
        for j in range(m):
            q=np.array([P[i,j],P[i,(j+1)%m],P[i+1,(j+1)%m],P[i+1,j]]); N=np.cross(q[1]-q[0],q[3]-q[0])+np.cross(q[2]-q[1],q[3]-q[1]); l=np.linalg.norm(N)
            if l<1e-12: continue
            N/=l; c=P[i].mean(0); 
            if N@(q.mean(0)-c)<0: N=-N
            N=np.tile(N,(4,1)); g.add(q,fixf([(0,1,2),(0,2,3)],q,N),q[:,[0,1]]*uvs,H(4),N)
# sword
t=np.r_[0,np.linspace(.04,.86,12),.92,.96,.99,1.0]; R=[]
for u in t:
    y=.115+u*.855; w=(.0250-.0065*u)*(1 if u<.86 else np.sqrt(max(1-((u-.86)/.14)**1.7,0))+.001); th=(.0046-.0014*u)*(1 if u<.9 else max((1-u)/.1,.05)); f=.62 if u<.62 else 1.0; k=w*.28
    R.append([[w,y,0],[k,y,th],[k*.45,y,th*f],[-k*.45,y,th*f],[-k,y,th],[-w,y,0],[-k,y,-th],[-k*.45,y,-th*f],[k*.45,y,-th*f],[k,y,-th]])
flat(G('w_sword','steel'),R)
x=np.linspace(-1,1,25); P=np.stack([x*.112,.108+.020*np.abs(x)**2.2,0*x],1); g=G('w_sword','steel')
for i in range(24): pass
th=2*np.pi*np.arange(11)/10; rr=.0072+.0052*np.abs(x)**3; V=P[:,None]+np.stack([0*th,np.cos(th),np.sin(th)*1.15],1)[None]*rr[:,None,None]; N=np.repeat(np.stack([0*th,np.cos(th),np.sin(th)],1)[None],25,0); V=V.reshape(-1,3);N=N.reshape(-1,3); g.add(V,fixf(gridf(25,11,False),V,N),V[:,:2]*4,H(275),N)
for s in (1,-1): ball(G('w_sword','brass'),[s*.115,.129,0],.0135,H(),12,8)
lathe(G('w_sword','brass'),[(.0,.094),(.021,.095),(.024,.104),(.021,.114),(.013,.118)],16,sq=(1.25,.62))
gr=[(.0145+.0018*abs(np.sin(i*np.pi/2))+.0022*np.sin(np.pi*i/22),-.108+.202*i/22) for i in range(23)]; lathe(G('w_sword','leather_dark'),gr,14,uvs=8,sq=(1.05,.88))
lathe(G('w_sword','steel'),[(0,-.170),(.012,-.168),(.026,-.156),(.030,-.140),(.026,-.124),(.014,-.113),(.012,-.106)],18,sq=(1,.62)); 
for s in (1,-1): ball(G('w_sword','brass'),[0,-.140,s*.0175],(.013,.013,.004),H(),14,6)
# shield
def outline(a):
    c,s=np.cos(a),np.sin(a); y0=.400 if s>0 else .520; p=2.5 if s>0 else 2.05; r=(np.abs(c/.320)**p+np.abs(s/y0)**p)**(-1/p); return np.array([c*r,s*r])
K=72;A=2*np.pi*np.arange(K)/K; O=np.array([outline(a) for a in A]); dome=lambda x,y:.088*(1-np.clip((x/.34)**2+((y+.06)/.50)**2,0,1.05))
rings=np.linspace(.06,1,13); S=np.stack([np.stack([O[:,0]*q,-.06*(1-q)+O[:,1]*q,dome(O[:,0]*q,-.06*(1-q)+O[:,1]*q)],1) for q in rings]); V=S.reshape(-1,3); F=np.array(gridf(13,K,True)); N=vnorm(V,F); s_=np.sign(N[:,2].sum()); N*=s_; UV=V[:,:2]*8.33
g=G('w_shield','cloth'); g.add(V,fixf(F,V,N),UV,H(len(V)),N); Vb=V-[0,0,.012]; G('w_shield','planks').add(Vb,fixf(F,Vb,-N),V[:,:2]*1.6,H(len(V)),-N)
tube(G('w_shield','steel'),np.c_[O,dome(O[:,0],O[:,1])-.006],.0135,H(K),True,9)
for q,mt,r in ((.62,'brass',.0045),(.50,'brass',.0030)): P=np.stack([O[:,0]*q,-.06*(1-q)+O[:,1]*q],1); tube(G('w_shield',mt),np.c_[P,dome(P[:,0],P[:,1])+.0015],r,H(K),True,7)
lathe(G('w_shield','steel'),[(.098,-.004),(.096,.004),(.074,.007),(.066,.016),(.058,.036),(.038,.052),(.014,.060),(0,.061)],28,c=(0,-.06,.086),R=np.array([[1,0,0],[0,0,-1],[0,1,0]]))
for i in range(16): a=2*np.pi*i/16; p=outline(a)*.945; ball(G('w_shield','brass'),[p[0],p[1]-.06*.055,dome(p[0],p[1])+.003],(.0085,.0085,.005),H(),9,5)
for i in range(8): a=2*np.pi*i/8; p=np.array([np.cos(a)*.086,-.06+np.sin(a)*.086]); ball(G('w_shield','steel'),[p[0],p[1],.093],(.006,.006,.004),H(),8,4)
for i in range(12):
    a=2*np.pi*i/12; d=np.array([np.cos(a),np.sin(a)]); L=.175 if i%2==0 else .140; sd=np.array([-d[1],d[0]]); pr=[]
    for r,w in ((.106,.0150),(.13,.0125),(L,.0006)): c=np.array([0,-.06])+d*r; z=dome(*c)+.0035; pr.append([[*(c-sd*w),z-.002],[*c,z+.0045],[*(c+sd*w),z-.002]])
    V=np.array(pr).transpose(1,0,2).reshape(-1,3); N=np.r_[np.tile([-sd[0]*.6,-sd[1]*.6,.8],(3,1)),np.tile([0,0,1.],(3,1)),np.tile([sd[0]*.6,sd[1]*.6,.8],(3,1))]; f=[(0,3,4),(0,4,1),(1,4,5),(1,5,2),(3,6,7),(3,7,4),(4,7,8),(4,8,5)]; G('w_shield','brass').add(V,fixf(f,V,N),V[:,:2]*4,H(9),N)
for y in (.10,-.12): x=np.linspace(-1,1,13); P=np.stack([np.stack([x*.10,0*x+y+q,.050-.066*(1-x*x)-.0],1) for q in (-.018,0,.018)]); plate(G('w_shield','leather'),P,H(39),False,.004)
# cleaver: thick iron, ground on one side, notched by use
out=np.array([(-.022,.105),(-.030,.30),(-.050,.50),(-.064,.66),(-.030,.700),(.030,.720),(.082,.690),(.106,.60),(.103,.52),(.090,.505),(.099,.485),(.094,.37),(.080,.30),(.071,.292),(.074,.27),(.050,.18),(.022,.125)]); cen=np.array([.012,.42]); inn=cen+(out-cen)*[.62,.93]; ed=[np.c_[out,0*out[:,0]+z] for z in (-.0035,.0035)]; g=G('w_cleaver','iron')
for s in (1,-1):
    a=np.c_[inn,np.full(len(inn),s*.0115)]; b_=np.c_[out,np.full(len(out),s*.0022)]; n=len(out)
    for i in range(n):
        j=(i+1)%n; q=np.array([b_[i],b_[j],a[j],a[i]]); N=np.cross(q[1]-q[0],q[2]-q[0]); N/=np.linalg.norm(N); N*=np.sign(N[2])*s; N=np.tile(N,(4,1)); g.add(q,fixf([(0,1,2),(0,2,3)],q,N),q[:,:2]*4,H(4),N); c=np.r_[cen,s*.0115]; q=np.array([a[i],a[j],c]); N=np.tile([0,0,float(s)],(3,1)); g.add(q,fixf([(0,1,2)],q,N),q[:,:2]*4,H(3),N)
n=len(out); 
for i in range(n): j=(i+1)%n; q=np.array([[*out[i],-.0022],[*out[j],-.0022],[*out[j],.0022],[*out[i],.0022]]); d=out[j]-out[i]; N=np.array([d[1],-d[0],0]); N/=np.linalg.norm(N); N*=np.sign(N[:2]@((out[i]+out[j])/2-cen)); N=np.tile(N,(4,1)); g.add(q,fixf([(0,1,2),(0,2,3)],q,N),q[:,:2]*4,H(4),N)
lathe(G('w_cleaver','sack'),[(.0,-.121),(.019,-.119)]+[(.0195+.0022*abs(np.sin(i*1.57)),-.112+.226*i/24) for i in range(25)],12,uvs=10)
# club: a root with bands and nails
r=np.random.default_rng(3); ys=np.linspace(-.16,.74,34); rad=.021+.050*np.clip((ys+.02)/.70,0,1)**1.6; rad[-1]=.012;rad[-2]=.046;rad[0]=.010; th=2*np.pi*np.arange(19)/18; nz=np.array([[1+.13*np.sin(a*3+y*9)+.07*np.sin(a*5-y*21)+.05*np.sin(y*40) for a in th] for y in ys]); V=np.stack([np.cos(th)[None]*rad[:,None]*nz+.012*np.sin(ys*6)[:,None],np.repeat(ys[:,None],19,1),np.sin(th)[None]*rad[:,None]*nz],-1).reshape(-1,3); F=np.array(gridf(34,19,False)); N=vnorm(V,F); 
if (N*(V*[1,0,1])).sum()<0: N=-N
G('w_club','timber').add(V,fixf(F,V,N),np.stack([np.tile(th*.05,34),np.repeat(ys,19)],1)*2,H(len(V)),N)
for y in (.47,.62): rr=np.interp(y,ys,rad)*1.13; lathe(G('w_club','iron'),[(rr,y-.018),(rr+.005,y-.015),(rr+.006,y+.015),(rr,y+.018)],18,c=(.012*np.sin(y*6),0,0))
for i in range(11): a=i*2.4;y=.44+.022*i;rr=np.interp(y,ys,rad)*1.02; d=np.array([np.cos(a),.15,np.sin(a)]);d/=np.linalg.norm(d);u=np.cross(d,[0,1,0]);u/=np.linalg.norm(u);w=np.cross(u,d); lathe(G('w_club','iron'),[(.0075,0),(.0065,.012),(.0012,.046),(0,.047)],7,c=np.array([np.cos(a)*rr+.012*np.sin(y*6),y,np.sin(a)*rr]),R=np.stack([u,d,w],1))
out_={k:{q:g.done() for q,g in p.items()} for k,p in M.items()}; os_='assets/slice/gear'; import os; os.makedirs(os_,exist_ok=True); print({k:sum(len(g['f']) for g in p.values()) for k,p in out_.items()},write(os_+'/gear.glb',out_)); np.save('/tmp/gear.npy',out_,allow_pickle=True)
