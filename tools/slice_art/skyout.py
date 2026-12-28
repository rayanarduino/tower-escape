import numpy as np,cv2,sys
W=int(sys.argv[1]);a=np.fromfile('/tmp/sky.raw',np.float32).reshape(W//2,W,3); print(a.max(),np.percentile(a,[5,50,95]))
g=np.array([.36,.34,.30]); H=W//2; y=(np.arange(H)+.5)/H; k=np.clip((y-.5)/.02,0,1)[:,None,None]; a=a*(1-k)+g*k      # ground colour below the horizon, for bounce
b=np.clip(a/2.0,0,1); b=np.where(b<.0031308,b*12.92,1.055*b**(1/2.4)-.055); b=b*255+np.random.default_rng(1).uniform(-.5,.5,b.shape); cv2.imwrite(sys.argv[2],np.clip(b+.0,0,255).round().astype(np.uint8)[...,::-1],[cv2.IMWRITE_WEBP_QUALITY,93])
p=a[:H//2+20]; p=p*1.0; p=p*(1+p/9)/(1+p); cv2.imwrite('/tmp/sky.jpg',(np.clip(p,0,1)**(1/2.2)*255).astype(np.uint8)[...,::-1])
