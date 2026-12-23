# couleur.py clip dessin sortie [cadence] : ramène le clip aux couleurs du dessin (une seule correction pour tout le plan)
import sys,numpy as np,imageio.v2 as iio,cv2
c,d,o=sys.argv[1:4]; fps=float(sys.argv[4]) if len(sys.argv)>4 else 24
a=np.stack([f for f in iio.get_reader(c)])[4:]; h,w=a.shape[1:3]
r=cv2.resize(cv2.cvtColor(cv2.imread(d),cv2.COLOR_BGR2RGB),(w,h),interpolation=cv2.INTER_AREA)
L=lambda x:cv2.cvtColor(x.astype(np.float32)/255,cv2.COLOR_RGB2LAB)
ref=L(r); e=np.concatenate([L(x)[::3,::3] for x in a[::6]]); q=np.linspace(0,100,65)
T=[]
for k in range(3):
    s=np.percentile(e[...,k],q); t=np.percentile(ref[...,k],q); s=s+np.arange(65)*1e-4; T.append((s,t))
W=iio.get_writer(o,fps=fps,codec='libx264',quality=9.5,macro_block_size=8)
for x in a:
    l=L(x)
    for k in range(3): l[...,k]=0.15*l[...,k]+0.85*np.interp(l[...,k],*T[k]).astype(np.float32)
    W.append_data((np.clip(cv2.cvtColor(l,cv2.COLOR_LAB2RGB),0,1)*255).round().astype(np.uint8))
W.close()
