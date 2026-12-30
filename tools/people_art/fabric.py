"""Textures the new characters need on top of the street's own: eyes, hair, bare skin, quilting, plaited hair."""
import sys; sys.path.insert(0,'tools/people_art')
from kit import *; from tex import save,noise,sm,mix,srgb,gf,G as blur
import shutil
for n in ('steel','brass','iron','leather','leather_dark','cloth','sack','mail','timber'):
    for k in ('diff','nor_gl','arm'): shutil.copy(f'assets/slice/textures/{n}_{k}.webp',OUT)
for n in ('goblin_head','goblin_body'):
    for k in ('diff','nor_gl','arm'): q=cv2.imread(f'assets/slice/textures/{n}_{k}.webp'); q=q if k=='diff' else cv2.resize(q,(1024,1024),interpolation=cv2.INTER_AREA); cv2.imwrite(OUT+f'{n}_{k}.webp',q,[cv2.IMWRITE_WEBP_QUALITY,86])
strands_tex('hair')
im=cv2.imread(OUT+'hair_diff.png',-1).astype(np.float32); im[...,3]=np.clip(gf(im[...,3],(3,1.2))*1.7,0,255); im[...,:3]=np.clip(gf(im[...,:3],(2,.6,0))*1.45,0,255); cv2.imwrite(OUT+'hair_diff.png',im.astype(np.uint8))   # fuller locks, so they do not break into feathers from a distance
for n,a,b,c in (('blue','3f6d92','8fb4c8','1b2a3c'),('brown','5b3a1e','9a6a38','20120a'),('green','4a7040','a0a860','1a2a16'),('grey','66737c','a9b6bd','22282e'),('violet','6a4c92','b094c8','281a3c'),('amber','9a6420','dca048','331c08')): iris_tex('eye_'+n,a,b,c)
iris_tex('eye_goblin','b9851c','f0c541','3a2208',sclera='d9c79a',slit=True)
N=1024; y,x=np.mgrid[0:N,0:N]/N
# quilting: stitched diamonds over a soft weave
u=(x+y)*6;v=(x-y)*6; d=np.minimum(np.abs((u%1)-.5),np.abs((v%1)-.5)); d=.5-np.maximum(np.abs((u%1)-.5),np.abs((v%1)-.5)); puff=np.clip(d/.5,0,1)**.45; weave=np.sin(x*N*.55)*np.sin(y*N*.55); st=(d<.012)*((np.sin((x*np.where(np.abs((u%1)-.5)>np.abs((v%1)-.5),1,-1)+y)*180)>0)); n1=noise(N,1.6,6,300,seed=5)
h=puff*.0055+weave*.00006+n1*.00012+st*.0006; a=np.ones((N,N,3))*.86; a*=(.70+.30*sm(0,.35,puff))[...,None]*(1+.05*n1+.02*weave)[...,None]; a=mix(a,np.ones((N,N,3))*.98,st*.6); save('quilt',a,h.astype(np.float32),.25/N*1.,.86,0.,size=512)
# wool cloth: a fine weave that reads as one colour from a step away, with a little pilling
w=np.sin(x*2*np.pi*96)*np.sin(y*2*np.pi*96); n1=noise(N,1.8,3,90,seed=11); n2=noise(N,.8,60,500,seed=12); save('cloth',np.clip(np.ones((N,N,3))*(.90+.028*w+.030*n1+.022*n2)[...,None],0,1),(w*.00007+n2*.00005+n1*.00012).astype(np.float32),.12/N,.90,0.,size=512)
# a prison's stripes, and an apron nobody has washed
st=sm(.42,.48,np.abs(((x*4)%1)-.5)*2); a=mix(srgb('b9ac8c')*np.ones((N,N,3)),srgb('5a5350')*np.ones(3),st)*(.95+.05*n1+.03*w)[...,None]; save('cloth_stripe',np.clip(a,0,1),(w*.00007+n2*.00005+n1*.00014).astype(np.float32),.12/N,.92,0.,size=512)
q=noise(N,2.6,2,40,seed=21); a=mix(srgb('d9cfbb')*np.ones((N,N,3)),srgb('6b2a1c')*np.ones(3),sm(.7,1.5,q)*.85); a=mix(a,srgb('8a7a55')*np.ones(3),sm(.5,1.6,noise(N,2.4,2,30,seed=22))*.5)*(.96+.03*n1+.03*w)[...,None]; save('cloth_stain',np.clip(a,0,1),(w*.00007+n2*.00005).astype(np.float32),.12/N,.90,0.,size=512)
# plaited hair: fine strands running along the lock
n=noise(N,1.2,8,500,ax=1,ay=.03,seed=9); n2=noise(N,1.6,3,60,ax=1,ay=.05,seed=10); a=np.ones((N,N,3))*(.78+.16*n+.07*n2)[...,None]; save('braid',np.clip(a,.1,1),(n*.0003+n2*.0003).astype(np.float32),.1/N,.5,0.,size=512)
# bare skin for arms, hands and legs, on the base body's own page
def bodyskin(name,targets,fem,base):
    p=Person(targets,fem); b=p.b; g=submesh(b,np.ones(len(b.F),bool),lambda t,F:t*1.,0); N=1024; A,Mk=raster(g,N,{'p':g['v'],'n':g['n']}); q=A['p'];nm=A['n']; ax=np.abs(q[...,0]); n1=noise(N,2.4,4,60,seed=3);n2=noise(N,1.8,30,400,seed=4);n3=noise(N,1.,150,500,seed=5)
    c=srgb(base)*np.ones((N,N,3),np.float32)*(1+.035*n1+.025*n2+.015*n3)[...,None]; H=p.J('LeftHand')[0]; I=p.J('LeftIndexProximal')[0]; E=p.J('LeftLowerArm')[0]; red=np.exp(-((ax-I)/.012)**2)*(nm[...,1]>.2)*.7+.5*sm(I+.02,I+.09,ax)+.45*np.exp(-((ax-E)/.03)**2)*(nm[...,2]<0); c=mix(c,c*np.array([1.03,.78,.72],np.float32),np.clip(red,0,1)*.8)
    vein=np.exp(-(np.sin(q[...,2]*190+n1*1.2+ax*9)/.16)**2)*sm(H-.10,H,ax)*(nm[...,1]>.5)*sm(I,I-.02,ax); c=mix(c,c*np.array([.90,.95,1.],np.float32),vein*.5); nail=cv2.resize(cv2.imread(MASK+'mpfb_fingernails.jpg')[...,0].astype(np.float32)/255,(N,N)); c=mix(c,srgb('e2b8a4')*np.ones(3,np.float32),np.clip(nail,0,1)*.8)
    ht=(n3*.00004+n2*.00006+vein*.0003+nail*.0004).astype(np.float32); nn=tex.normal(ht,.0009); ro=.55+.03*n2-.22*nail
    for s,a,qq in (('diff',c,90),('nor_gl',nn*.5+.5,88),('arm',np.stack([np.ones((N,N)),ro,np.full((N,N),.4)],-1),80)): a=dilate(a.astype(np.float32),Mk); cv2.imwrite(OUT+f'{name}_{s}.webp',(np.clip(a,0,1)*255).astype(np.uint8)[...,::-1],[cv2.IMWRITE_WEBP_QUALITY,qq])
bodyskin('skin_body',MAN,False,'cd9b7d'); print('done')
