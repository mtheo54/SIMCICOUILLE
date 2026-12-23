# La voix de l'introduction. Modèle libre Qwen3-TTS (licence Apache 2.0) ; aucune voix réelle n'est imitée :
#   1. « timbre » : une voix est créée d'après une description écrite ;
#   2. « lire »   : cette voix de synthèse dit chaque phrase de narration.json (plusieurs prises).
# pip install qwen-tts soundfile ; python voix.py timbre DOSSIER ; python voix.py lire DOSSIER [graines…]
# Puis mixer.py choisit les prises et les traite.
import json, os, sys, time, torch, soundfile as sf
from qwen_tts import Qwen3TTSModel

ICI = os.path.dirname(os.path.abspath(__file__))
TIMBRE = ("A very old man with an extremely deep, gravelly bass voice, native British English. Dark fantasy narrator telling a tragic legend: "
          "very slow pace, ominous, weary, solemn, breathy low register, long dramatic pauses. Realistic theatre actor, cinematic recording.")
ESSAI = "A hundred years ago, a city chose never to sleep again. They built a machine. The Waker. And sleep died."
quoi, dos = sys.argv[1], sys.argv[2]
torch.set_num_threads(int(os.environ.get("FILS", "3")))
def modele(nom): return Qwen3TTSModel.from_pretrained("Qwen/Qwen3-TTS-12Hz-1.7B-" + nom, device_map="cpu", dtype=torch.float32)

if quoi == "timbre":
    torch.manual_seed(8)
    w, sr = modele("VoiceDesign").generate_voice_design(text=ESSAI, language="English", instruct=TIMBRE, max_new_tokens=300)
    sf.write(os.path.join(dos, "timbre.wav"), w[0], sr)
else:
    m = modele("Base")
    p = m.create_voice_clone_prompt(ref_audio=os.path.join(dos, "timbre.wav"), ref_text=ESSAI, x_vector_only_mode=False)
    seuls = os.environ.get("SEULS", "").split(",") if os.environ.get("SEULS") else None
    for g in [int(x) for x in sys.argv[3:]] or [1]:
        for l in json.load(open(os.path.join(ICI, "narration.json"), encoding="utf8")):
            if seuls and l["id"] not in seuls: continue
            t = time.time(); torch.manual_seed(g * 100 + 7)
            w, sr = m.generate_voice_clone(text=l["dit"], language="English", voice_clone_prompt=p, max_new_tokens=260)
            sf.write(os.path.join(dos, "%s_%d.wav" % (l["id"], g)), w[0], sr)
            print(l["id"], g, "%.1f s en %.0f" % (len(w[0]) / sr, time.time() - t), flush=True)
print("fini", flush=True)
