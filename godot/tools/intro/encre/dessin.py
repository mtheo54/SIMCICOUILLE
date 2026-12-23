# usage : dessin.py plan [graine] [largeur] [hauteur] ; images de départ, style encre sur parchemin
import sys,time,gc,torch,os
from PIL import Image
from diffusers import Flux2KleinPipeline
from diffusers.utils import load_image
R=os.path.dirname(os.path.abspath(__file__)); M=os.environ.get('ONIRIQUE_MODELES',R); torch.set_num_threads(4); torch.set_grad_enabled(False)
GPU=torch.cuda.is_available()
from plans import PLANS,STYLE
noms=sys.argv[1].split(','); g=int(sys.argv[2]) if len(sys.argv)>2 else 1; W=int(sys.argv[3]) if len(sys.argv)>3 else 1280; H=int(sys.argv[4]) if len(sys.argv)>4 else 704
t=time.time()
p=Flux2KleinPipeline.from_pretrained(M+'/klein',transformer=None,torch_dtype=torch.bfloat16,low_cpu_mem_usage=True)
if GPU: p.text_encoder.to('cuda')
emb={n:p.encode_prompt(PLANS[n]['image']+' '+PLANS[n].get('style',STYLE))[0].cpu() for n in noms}
print('texte',round(time.time()-t),flush=True); p.text_encoder=None; del p; gc.collect()
if GPU: torch.cuda.empty_cache()
from diffusers import Flux2Transformer2DModel
tr=Flux2Transformer2DModel.from_pretrained(M+'/klein/transformer',torch_dtype=torch.bfloat16,low_cpu_mem_usage=True)
p=Flux2KleinPipeline.from_pretrained(M+'/klein',transformer=tr,text_encoder=None,torch_dtype=torch.bfloat16)
if GPU: p.enable_model_cpu_offload()
print('charge',round(time.time()-t),flush=True)
for n in noms:
    refs=[Image.open(R+'/src/'+x).convert('RGB') for x in PLANS[n]['refs']]
    for r in refs: r.thumbnail((640,640))
    t=time.time()
    im=p(image=refs or None,prompt_embeds=emb[n].to('cuda') if GPU else emb[n],width=W,height=H,num_inference_steps=4,guidance_scale=1.0,generator=torch.Generator().manual_seed(g)).images[0]
    f='%s/img/%s_%d.png'%(R,n,g); os.makedirs(R+'/img',exist_ok=True); im.save(f); print(f,round(time.time()-t),'s',flush=True)
