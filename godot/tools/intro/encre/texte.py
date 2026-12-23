# lit l'encodeur de texte couche par couche (jamais plus de 3 Go) ; texte.py fichier.txt...
import sys,os,time,torch,hashlib,gc
from gguf import GGUFReader
from gguf.quants import dequantize
from transformers import AutoTokenizer,UMT5Config
from transformers.models.umt5.modeling_umt5 import UMT5EncoderModel
R=os.path.dirname(os.path.abspath(__file__)); M=os.environ.get('ONIRIQUE_MODELES',R); torch.set_num_threads(4); torch.set_grad_enabled(False); T=time.time()
def clef(p): return '%s/film/txt_%s.pt'%(M,hashlib.md5(p.encode()).hexdigest()[:10])
P=[open(f).read().strip() for f in sys.argv[1:]]; P=[p for p in P if not os.path.exists(clef(p))]
if not P: sys.exit()
g={t.name:t for t in GGUFReader(M+'/wan/umt5-Q8.gguf').tensors}
def lit(n): t=g[n]; return torch.from_numpy(dequantize(t.data,t.tensor_type).copy()).to(torch.bfloat16)
c=UMT5Config.from_pretrained(M+'/wan/text_encoder'); c._attn_implementation='eager'
with torch.device('meta'): m=UMT5EncoderModel(c)
e=m.encoder; tk=AutoTokenizer.from_pretrained(M+'/wan/tokenizer')
i=tk(P,padding='max_length',max_length=256,truncation=True,return_tensors='pt'); L=int(i.attention_mask.sum(1).max()); ids=i.input_ids[:,:L]; am=i.attention_mask[:,:L]
w=lit('token_embd.weight'); x=w[ids].clone(); del w; gc.collect()
mk=(1.0-am[:,None,None].to(torch.bfloat16))*torch.finfo(torch.bfloat16).min
N={'layer.0.SelfAttention.q':'attn_q','layer.0.SelfAttention.k':'attn_k','layer.0.SelfAttention.v':'attn_v','layer.0.SelfAttention.o':'attn_o','layer.0.SelfAttention.relative_attention_bias':'attn_rel_b','layer.0.layer_norm':'attn_norm','layer.1.DenseReluDense.wi_0':'ffn_gate','layer.1.DenseReluDense.wi_1':'ffn_up','layer.1.DenseReluDense.wo':'ffn_down','layer.1.layer_norm':'ffn_norm'}
for k,b in enumerate(e.block):
    b.load_state_dict({a+'.weight':lit('enc.blk.%d.%s.weight'%(k,z)) for a,z in N.items()},assign=True); b.eval()
    r=b(x,attention_mask=mk); x=r[0] if isinstance(r,tuple) else r; e.block[k]=torch.nn.Identity()
e.final_layer_norm.load_state_dict({'weight':lit('enc.output_norm.weight')},assign=True); x=e.final_layer_norm(x)
os.makedirs(M+'/film',exist_ok=True)
for j,p in enumerate(P):
    o=torch.zeros(1,512,4096,dtype=torch.bfloat16); n=int(am[j].sum()); o[0,:n]=x[j,:n]; torch.save(o,clef(p)); print(clef(p),n,float(o[0,:n].float().std()),torch.isfinite(o).all().item(),round(time.time()-T))
