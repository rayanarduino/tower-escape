"""Leaf and petal pictures for trees and window boxes."""
import numpy as np,cv2
from tex import OUT,noise
r=np.random.default_rng(4)
def leaf(im,a,x,y,ang,L,wd,col):
    n=14;t=np.linspace(0,1,n);w=np.sin(np.pi*t**.8)*wd*L; d=np.array([np.cos(ang),np.sin(ang)]);s=np.array([-d[1],d[0]]); c=np.array([x,y])+np.outer(t*L,d)+np.outer(np.sin(t*2)*L*.08,s); P=np.vstack([c+w[:,None]*s,(c-w[:,None]*s)[::-1]]); q=(P*8).astype(np.int32); cv2.fillPoly(a,[q],255,cv2.LINE_AA,3); cv2.fillPoly(im,[q],col,cv2.LINE_AA,3); h=(np.vstack([c+w[:,None]*s,c[::-1]])*8).astype(np.int32); cv2.fillPoly(im,[h],tuple(min(255,v*1.16) for v in col),cv2.LINE_AA,3); cv2.polylines(im,[(c*8).astype(np.int32)],False,tuple(min(255,v*1.35) for v in col),1,cv2.LINE_AA,3)
def page(name,n,L,wd,cols,bg,flowers=None):
    N=1024;im=np.zeros((N,N,3),np.float32);im[:]=bg;a=np.zeros((N,N),np.uint8)
    for k in range(16): cv2.line(im,(N//2,N-40),tuple(int(v) for v in (N/2+np.cos(-np.pi*k/15)*N*.36*r.uniform(.6,1),N*.55+np.sin(-np.pi*k/15)*N*.40*r.uniform(.6,1))),(28,44,60),4,cv2.LINE_AA)
    for i in range(n):
        q=r.uniform(0,2*np.pi);R=N*.43*np.sqrt(r.random()); x,y=N/2+np.cos(q)*R*.95,N/2+np.sin(q)*R*.92; b=r.uniform(.55,1.15)*(.7+.3*i/n); c=cols[r.integers(len(cols))]; l=L*r.uniform(.7,1.25); leaf(im,a,x,y,q+r.normal()*.8,l*(1 if R<N*.36 else .8),wd,tuple(float(v*b) for v in c))
    if flowers:
        for i in range(34):
            q=r.uniform(0,2*np.pi);R=N*.38*np.sqrt(r.random());x,y=N/2+np.cos(q)*R,N/2+np.sin(q)*R*.85;c=flowers[r.integers(len(flowers))];s=r.uniform(26,40)
            for k in range(5): z=2*np.pi*k/5+i;p=(int((x+np.cos(z)*s*.55)*8),int((y+np.sin(z)*s*.55)*8));cv2.circle(a,p,int(s*.46*8),255,-1,cv2.LINE_AA,3);cv2.circle(im,p,int(s*.46*8),tuple(float(v*r.uniform(.88,1.08)) for v in c),-1,cv2.LINE_AA,3)
            cv2.circle(im,(int(x*8),int(y*8)),int(s*.2*8),(60,190,235),-1,cv2.LINE_AA,3)
    cv2.imwrite(OUT+name+'_diff.png',np.dstack([np.clip(im,0,255).astype(np.uint8),a]))
page('leaves',430,78,.30,[(52,112,86),(44,98,74),(62,128,104),(50,120,112)],(44,96,76))
page('flowers',260,84,.24,[(60,120,80),(52,104,66)],(50,104,66),[(70,60,205),(240,240,246),(80,170,240),(170,90,200)])
