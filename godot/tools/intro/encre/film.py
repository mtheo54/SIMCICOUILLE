# usage : film.py nom image.png largeur hauteur images graine "prompt" ; anime une image de départ (3 pas)
import sys,time,gc,torch,os
from PIL import Image
import numpy as np
R=os.path.dirname(os.path.abspath(__file__)); M=os.environ.get('ONIRIQUE_MODELES',R); torch.set_num_threads(4); torch.set_grad_enabled(False)
DV='cuda' if torch.cuda.is_available() else 'cpu'
nom,img,W,H,N,G=sys.argv[1],sys.argv[2],int(sys.argv[3]),int(sys.argv[4]),int(sys.argv[5]),int(sys.argv[6]); prompt=open(sys.argv[7]).read().strip() if os.path.exists(sys.argv[7]) else sys.argv[7]
D=M+'/film'; os.makedirs(D,exist_ok=True); T=time.time()
def dit(*a): print('[%4d s]'%(time.time()-T),*a,flush=True)
import hashlib; fe='%s/txt_%s.pt'%(D,hashlib.md5(prompt.encode()).hexdigest()[:10])
if not os.path.exists(fe):
    import subprocess; subprocess.run([sys.executable,R+'/texte.py',sys.argv[7]],check=True); dit('texte')
emb=torch.load(fe).to(DV)
from diffusers import AutoencoderKLWan,WanTransformer3DModel
vae=AutoencoderKLWan.from_pretrained(M+'/wan/vae',torch_dtype=torch.bfloat16).to(DV)
m=torch.tensor(vae.config.latents_mean).view(1,-1,1,1,1); s=torch.tensor(vae.config.latents_std).view(1,-1,1,1,1)
im=Image.open(img).convert('RGB').resize((W,H),Image.LANCZOS); x=(torch.from_numpy(np.array(im)).float()/127.5-1).permute(2,0,1)[None,:,None]
cond=(vae.encode(x.to(DV,torch.bfloat16)).latent_dist.mode().float().cpu()-m)/s; dit('image',tuple(cond.shape))
tr=WanTransformer3DModel.from_pretrained(M+'/wan/transformer',torch_dtype=torch.bfloat16,low_cpu_mem_usage=True)
if DV=='cuda':
    vae.to('cpu'); torch.cuda.empty_cache()
    if torch.cuda.get_device_properties(0).total_memory>13e9: tr.to(DV)
    else: tr.enable_group_offload(onload_device=torch.device(DV),offload_device=torch.device('cpu'),offload_type='block_level',num_blocks_per_group=1,use_stream=True)
dit('modele',DV)
F=(N-1)//4+1; g=torch.Generator().manual_seed(G); lat=torch.randn(1,cond.shape[1],F,cond.shape[3],cond.shape[4],generator=g)
mask=torch.ones(1,1,F,cond.shape[3],cond.shape[4]); mask[:,:,0]=0
TS=[1000.,757.,522.]
for k,t in enumerate(TS):
    z=(1-mask)*cond+mask*lat; tt=(mask[0,0][:,::2,::2]*t).flatten()[None]
    v=tr(hidden_states=z.to(DV,torch.bfloat16),timestep=tt.to(DV),encoder_hidden_states=emb,return_dict=False)[0].float().cpu()
    x0=z-t/1000*v
    lat=x0 if k==len(TS)-1 else (1-TS[k+1]/1000)*x0+TS[k+1]/1000*torch.randn(x0.shape,generator=g)
    dit('pas',k+1)
lat=(1-mask)*cond+mask*lat; torch.save(lat,'%s/%s.pt'%(D,nom)); del tr; gc.collect()
if DV=='cuda': torch.cuda.empty_cache(); vae.to(DV)
o=vae.decode((lat*s+m).to(DV,torch.bfloat16),return_dict=False)[0][0].float().cpu().clamp(-1,1); dit('decode',tuple(o.shape))
import imageio
f='%s/%s.mp4'%(D,nom); imageio.mimwrite(f,((o.permute(1,2,3,0)+1)*127.5).round().byte().numpy(),fps=24,codec='libx264',quality=9,macro_block_size=8); dit(f)
