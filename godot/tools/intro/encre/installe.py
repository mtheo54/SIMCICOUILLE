#!/usr/bin/env python3
"""Télécharge les trois modèles libres (Apache 2.0), environ 34 Go, à côté de ce script, ou dans le dossier donné par la
variable ONIRIQUE_MODELES (un autre disque par exemple). Reprend où il s'est arrêté.
Avant : pip install torch (version CUDA si carte Nvidia) puis pip install -r requis.txt"""
import os, shutil
from huggingface_hub import hf_hub_download, snapshot_download
R = os.path.dirname(os.path.abspath(__file__))
M = os.environ.get('ONIRIQUE_MODELES', R)
snapshot_download("black-forest-labs/FLUX.2-klein-4B", local_dir=M + "/klein", allow_patterns=["model_index.json", "*/*"])
snapshot_download("FastVideo/FastWan2.2-TI2V-5B-FullAttn-Diffusers", local_dir=M + "/wan",
                  allow_patterns=["model_index.json", "transformer/*", "vae/*", "tokenizer/*", "scheduler/*", "text_encoder/config.json"])
if not os.path.exists(M + "/wan/umt5-Q8.gguf"):
    f = hf_hub_download("city96/umt5-xxl-encoder-gguf", "umt5-xxl-encoder-Q8_0.gguf", local_dir=M + "/wan")
    shutil.move(f, M + "/wan/umt5-Q8.gguf")
print("modèles prêts")
