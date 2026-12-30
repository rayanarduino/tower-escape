"""Small GLB writer: skinned meshes on the game's own 55-bone skeleton."""
import json,struct,numpy as np
import os
SK=json.load(open(os.environ.get('SKEL','tools/slice_art/skel.json'))); names=[b[0] for b in SK]; IDX={n:i for i,n in enumerate(names)}
def _m(b): m=np.eye(4); 
def mat(b):
    m=np.eye(4)
    for i in range(4): m[:3,i]=b[2][i]
    return m
GR=[mat(b) for b in SK]
class Geo:
    def __init__(s): s.v=[];s.n=[];s.uv=[];s.c=[];s.w=[];s.f=[];s.k=0
    def add(s,v,f,uv,w,n=None,c=None):
        v=np.asarray(v,float); f=np.asarray(f,int).reshape(-1,3); n=vnorm(v,f) if n is None else n
        s.v.append(v);s.n.append(n);s.uv.append(np.asarray(uv,float));s.w.append(w);s.c.append(np.ones((len(v),3)) if c is None else c);s.f.append(f+s.k);s.k+=len(v)
    def done(s): return {k:np.concatenate(getattr(s,k)) for k in ('v','n','uv','w','c','f')}
def vnorm(v,f):
    a=np.cross(v[f[:,1]]-v[f[:,0]],v[f[:,2]]-v[f[:,0]]); n=np.zeros_like(v)
    for i in range(3): np.add.at(n,f[:,i],a)
    l=np.linalg.norm(n,axis=1,keepdims=True); return n/np.maximum(l,1e-12)
def write(path,meshes,small=False):
    """meshes: {node name: {material: geo dict}}"""
    bl=b'';bv=[];ac=[]
    def acc(a,t,ct,mm=False,stride=0,norm=False):
        nonlocal bl
        a=np.ascontiguousarray(a); d=a.tobytes(); bv.append({'buffer':0,'byteOffset':len(bl),'byteLength':len(d)}); bl+=d+b'\0'*(-len(d)%4)
        e={'bufferView':len(bv)-1,'componentType':ct,'count':len(a),'type':t}
        if stride: bv[-1]['byteStride']=stride
        if norm: e['normalized']=True
        if mm: e['min']=a.min(0).tolist();e['max']=a.max(0).tolist()
        ac.append(e); return len(ac)-1
    nodes=[];mats=[];M=[]
    for i,b in enumerate(SK):
        l=GR[i] if b[1]<0 else np.linalg.inv(GR[b[1]])@GR[i]; nodes.append({'name':b[0],'matrix':l.T.reshape(-1).tolist()})
    for i,b in enumerate(SK):
        if b[1]>=0: nodes[b[1]].setdefault('children',[]).append(i)
    ib=acc(np.stack([np.linalg.inv(g).T for g in GR]).astype('<f4').reshape(-1,16),'MAT4',5126); roots=[i for i,b in enumerate(SK) if b[1]<0]; top=list(roots); tris=0
    for name,parts in meshes.items():
        pr=[]
        for mn,g in parts.items():
            if mn not in mats: mats.append(mn)
            o=np.argsort(-g['w'],1)[:,:4]; w=np.take_along_axis(g['w'],o,1); w=w/w.sum(1,keepdims=True); o=np.where(w>0,o,0); tris+=len(g['f'])
            if small: # a third of the size: whole bytes for colour, weight and direction
                q=np.clip(w*255+.5,0,255).astype(np.uint8); q[:,0]=255-q[:,1:].astype(int).sum(1); nn=np.hstack([np.round(g['n']*127),np.zeros((len(o),1))]).astype(np.int8)
                at={'POSITION':acc(g['v'].astype('<f4'),'VEC3',5126,True),'NORMAL':acc(nn,'VEC3',5120,stride=4,norm=True),'TEXCOORD_0':acc(g['uv'].astype('<f4'),'VEC2',5126),'COLOR_0':acc(np.hstack([np.clip(g['c'],0,1)*255+.5,np.full((len(o),1),255)]).astype(np.uint8),'VEC4',5121,norm=True),'JOINTS_0':acc(o.astype(np.uint8),'VEC4',5121),'WEIGHTS_0':acc(q,'VEC4',5121,norm=True)}
            else:
                at={'POSITION':acc(g['v'].astype('<f4'),'VEC3',5126,True),'NORMAL':acc(g['n'].astype('<f4'),'VEC3',5126),'TEXCOORD_0':acc(g['uv'].astype('<f4'),'VEC2',5126),'COLOR_0':acc(np.hstack([g['c'],np.ones((len(g['c']),1))]).astype('<f4'),'VEC4',5126),'JOINTS_0':acc(o.astype('<u2'),'VEC4',5123),'WEIGHTS_0':acc(w.astype('<f4'),'VEC4',5126)}
            pr.append({'attributes':at,'indices':acc(g['f'].astype('<u2' if small and len(g['v'])<65536 else '<u4').reshape(-1),'SCALAR',5123 if small and len(g['v'])<65536 else 5125),'material':mats.index(mn)})
        M.append({'name':name,'primitives':pr}); nodes.append({'name':'mesh_'+name,'mesh':len(M)-1,'skin':0}); top.append(len(nodes)-1)
    J={'asset':{'version':'2.0','generator':'tower-escape art scripts'},'scene':0,'scenes':[{'nodes':top}],'nodes':nodes,'meshes':M,'materials':[{'name':m,'doubleSided':True} for m in mats],'skins':[{'joints':list(range(len(SK))),'inverseBindMatrices':ib,'skeleton':roots[0]}],'accessors':ac,'bufferViews':bv,'buffers':[{'byteLength':len(bl)}]}
    j=json.dumps(J).encode(); j+=b' '*(-len(j)%4); open(path,'wb').write(struct.pack('<III',0x46546C67,2,28+len(j)+len(bl))+struct.pack('<II',len(j),0x4E4F534A)+j+struct.pack('<II',len(bl),0x004E4942)+bl); return tris
