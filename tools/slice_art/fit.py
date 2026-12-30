"""Fit the MakeHuman CC0 base mesh to the game's 55-bone skeleton, in its T-pose, with morph targets."""
import json,gzip,re,sys,numpy as np,os
D=os.environ.get('MPFB','../mpfb2')+'/src/mpfb/data/'
def load_obj():
    v=[];vt=[];F=[];FT=[];G=[];g=''
    for l in open(D+'3dobjs/base.obj'):
        p=l.split()
        if not p: continue
        if p[0]=='v': v.append([float(x) for x in p[1:4]])
        elif p[0]=='vt': vt.append([float(x) for x in p[1:3]])
        elif p[0]=='g': g=p[1]
        elif p[0]=='f':
            a=[q.split('/') for q in p[1:]]; F.append([int(q[0])-1 for q in a]); FT.append([int(q[1])-1 if len(q)>1 and q[1] else 0 for q in a]); G.append(g)
    return np.array(v),np.array(vt),F,FT,np.array(G)
def target(n):
    o=[];i=[]
    for l in gzip.open(D+'targets/'+n+'.target.gz','rt'):
        p=l.split()
        if len(p)==4 and p[0][0]!='#': i.append(int(p[0])); o.append([float(x) for x in p[1:]])
    return np.array(i),np.array(o)
def morph(v,ts):
    v=v.copy()
    for n,w in ts.items():
        for s in (['l-','r-'] if '*' in n else ['']):
            i,o=target(n.replace('*',s))
            if len(i): np.add.at(v,i,o*w)
    return v
# target skeleton
SK_=json.load(open(os.environ.get('SKEL','tools/slice_art/skel.json'))); names=[b[0] for b in SK_]; B={b[0]:(b[1],np.array(b[2][3])) for b in SK_}
IDX={n:i for i,n in enumerate(names)}
MAP={'pelvis':'Hips','spine_01':'Spine','spine_02':'Chest','spine_03':'UpperChest','neck_01':'Neck','head':'Head','Root':'Hips'}
for s,S in (('l','Left'),('r','Right')):
    MAP.update({f'clavicle_{s}':S+'Shoulder',f'upperarm_{s}':S+'UpperArm',f'lowerarm_{s}':S+'LowerArm',f'hand_{s}':S+'Hand',f'thigh_{s}':S+'UpperLeg',f'calf_{s}':S+'LowerLeg',f'foot_{s}':S+'Foot',f'ball_{s}':S+'Toes'})
    for a,A in (('index','Index'),('middle','Middle'),('ring','Ring'),('pinky','Little')):
        for k,K in (('01','Proximal'),('02','Intermediate'),('03','Distal')): MAP[f'{a}_{k}_{s}']=S+A+K
    for k,K in (('01','Metacarpal'),('02','Proximal'),('03','Distal')): MAP[f'thumb_{k}_{s}']=S+'Thumb'+K
def rot(a,b):
    a=a/np.linalg.norm(a);b=b/np.linalg.norm(b);v=np.cross(a,b);c=a@b;K=np.array([[0,-v[2],v[1]],[v[2],0,-v[0]],[-v[1],v[0],0]])
    return np.eye(3)+K+K@K/(1+c)
def frame(a,b):
    a=a/np.linalg.norm(a);c=np.cross(a,b);c/=np.linalg.norm(c);return np.stack([a,np.cross(c,a),c],1)
def fit(ts,cross=1.0,head=1.0):
    v,vt,F,FT,G=load_obj(); v=morph(v,ts)*.1
    grp={}
    for f,g in zip(F,G): grp.setdefault(g,set()).update(f)
    J={g:v[list(s)].mean(0) for g,s in grp.items() if g.startswith('joint-')}
    rig=json.load(open(D+'rigs/standard/rig.game_engine.json')); rig=rig.get('bones',rig)
    def pos(e):
        if e['strategy']=='CUBE': return J[e['cube_name']]
        if e['strategy']=='VERTEX': return v[e['vertex_index']]
        if e['strategy']=='MEAN': return v[e['vertex_indices']].mean(0)
        raise Exception(e)
    H={k:pos(b['head']) for k,b in rig.items()}; T={k:pos(b['tail']) for k,b in rig.items()}
    W=np.zeros((len(v),len(names)))
    WS={}
    for k,l in json.load(open(D+'rigs/standard/weights.game_engine.json'))['weights'].items():
        w=np.zeros(len(v))
        for i,x in l: w[i]=x
        WS[k]=w
    t=lambda n:B[n][1]
    ground=v[list(grp['body'])][:,1].min()
    s=(t('Neck')[1])/(H['neck_01'][1]-ground)
    X={}
    eyeS=(J['joint-l-eye']+J['joint-r-eye'])/2; eyeT=(t('LeftEye')+t('RightEye'))/2
    # the eye joint cube centre is the eyeball centre
    sp=['pelvis','spine_01','spine_02','spine_03','neck_01']
    # spine: heights follow the skeleton, depth stays anatomical
    zoff=-.030-(H['spine_03'][2]*s)   # chest sits over the hips like the old body
    sy_src=[ground,H['thigh_l'][1],H['spine_03'][1]*.5+H['spine_02'][1]*.5,H['neck_01'][1]]
    def spine(p,yref):
        q=p*np.array([s*cross,s,s*cross]); q[:,1]-=ground*s; q[:,2]+=zoff; return q
    hipshift=t('LeftUpperLeg')[1]-(H['thigh_l'][1]-ground)*s; shl=t('LeftUpperArm')[1]-(H['upperarm_l'][1]-ground)*s
    for k in H:
        X[k]=None
    out=np.zeros_like(v); tot=np.zeros(len(v))
    def yblend(q):
        y0=t('LeftUpperLeg')[1]-hipshift; y1=t('LeftUpperArm')[1]-shl
        u=np.clip((q[:,1]-y0)/(y1-y0),0,1)[:,None]; return q+np.hstack([0*u,hipshift*(1-u)+shl*u,0*u])
    for k,w in WS.items():
        m=w>0
        if not m.any(): continue
        n=MAP[k]; p=v[m]
        if k in ('Root','pelvis','spine_01','spine_02','spine_03'): q=yblend(spine(p,0))
        elif k=='head':
            q=(p-eyeS)*s*head+eyeT
        elif k=='neck_01':
            a=yblend(spine(p,0)); b=(p-eyeS)*s*head+eyeT; h0=H['neck_01'][1];h1=J['joint-head'][1] if 'joint-head' in J else T['neck_01'][1]
            u=np.clip((p[:,1]-h0+.02)/(h1-h0+.02),0,1); u=(u*u*(3-2*u))[:,None]; q=a*(1-u)+b*u
        else:
            c=k.rsplit('_',1)[0]; sd=k[-1]; S='Left' if sd=='l' else 'Right'; hs=H[k]; ht=t(n)
            if c=='clavicle': ds=H['upperarm_'+sd]-hs; q=yblend(spine(p,0)); base=yblend(spine(H['upperarm_'+sd][None],0))[0]; u=np.clip((np.abs(p[:,0])-abs(hs[0]))/(abs(H['upperarm_'+sd][0])-abs(hs[0])),0,1.2)[:,None]; q=q+(t(S+'UpperArm')-base)*u
            else:
                nxt={'upperarm':('lowerarm_','LowerArm'),'lowerarm':('hand_','Hand'),'thigh':('calf_','LowerLeg'),'calf':('foot_','Foot')}.get(c)
                if nxt:
                    ds=H[nxt[0]+sd]-hs; dt=t(S+nxt[1])-ht; L=np.linalg.norm(dt)/(np.linalg.norm(ds)*s)
                    if c in('upperarm','lowerarm'):
                        # keep the palm facing down: use the hand's own sideways line as the second axis
                        side=H['index_01_'+sd]-H['pinky_01_'+sd]; ts_=np.array([0,0,1.])
                        if c=='upperarm': side=side*.35+rot(dt,ds)@ts_*.65*np.linalg.norm(side)
                        R=frame(dt,ts_)@frame(ds,side).T
                    else: R=rot(ds,dt)
                    a=ds/np.linalg.norm(ds); r=(p-hs)*s; al=(r@a)[:,None]; r=r+a*al*(L-1); r=(r-a*(r@a)[:,None])*cross+a*(r@a)[:,None]; q=r@R.T+ht
                elif c=='hand':
                    side=H['index_01_'+sd]-H['pinky_01_'+sd]; ds=H['middle_01_'+sd]-hs; dt=t(S+'MiddleProximal')-ht; R=frame(dt,t(S+'IndexProximal')-t(S+'LittleProximal'))@frame(ds,side).T; k2=np.linalg.norm(dt)/np.linalg.norm(ds); q=(p-hs)@R.T*k2+ht; HS=k2
                elif c in('foot','ball'):
                    ds=H['ball_'+sd]-H['foot_'+sd]; ds=ds*[1,0,1]; R=rot(ds,np.array([0,0,1.])); a0=H['foot_'+sd]; at=t(S+'Foot'); q=(p-a0)@R.T*s; q=q+at; gy=(ground-a0[1])*s+at[1]; q[:,1]=(q[:,1]-gy)*(at[1]/(at[1]-gy))
                else:
                    f,kk=c.rsplit('_',1); nx={'01':'02','02':'03','03':None}[kk]; hand_k=np.linalg.norm(t(S+'MiddleProximal')-t(S+'Hand'))/np.linalg.norm(H['middle_01_'+sd]-H['hand_'+sd])
                    if nx: ds=H[f'{f}_{nx}_{sd}']-hs; dt=t(MAP[f'{f}_{nx}_{sd}'])-ht; L=np.linalg.norm(dt)/np.linalg.norm(ds)
                    else: ds=T[k]-hs; dt=t(n)-t(MAP[f'{f}_02_{sd}']); L=hand_k
                    side=H['index_01_'+sd]-H['pinky_01_'+sd]; st=t(S+'IndexProximal')-t(S+'LittleProximal')
                    R=frame(dt,st)@frame(ds,side).T if f!='thumb' else rot(ds@(frame(t(S+'MiddleProximal')-t(S+'Hand'),st)@frame(H['middle_01_'+sd]-H['hand_'+sd],side).T).T,dt)@(frame(t(S+'MiddleProximal')-t(S+'Hand'),st)@frame(H['middle_01_'+sd]-H['hand_'+sd],side).T)
                    a=ds/np.linalg.norm(ds); r=(p-hs); al=(r@a)[:,None]; r=(r-a*al)*hand_k+a*al*L; q=r@R.T+ht
        out[m]+=q*w[m][:,None]; tot[m]+=w[m]; W[m,IDX[n]]+=w[m]
    ok=tot>0; out[ok]/=tot[ok][:,None]; W[ok]/=W[ok].sum(1)[:,None]
    return dict(v=out,vt=vt,F=F,FT=FT,G=G,W=W,ok=ok,src=v,s=s)
MALE={'macrodetails/caucasian-male-young':1.0,'macrodetails/universal-male-young-maxmuscle-averageweight':.55,'macrodetails/universal-male-young-averagemuscle-averageweight':.45}
