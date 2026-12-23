# Monte le film de l'introduction : range les prises tournées par film.gd selon decoupage.json et plans.json, fondus entre les phrases,
# coupes franches dans une phrase et sur les boss, bords assombris, grain léger. Écrit assets/intro/film.ogv (Godot ne lit que le Theora).
# python monter.py DOSSIER_IMAGES assets/intro/film.ogv
import json, os, subprocess, sys, numpy as np, cv2

ICI = os.path.dirname(os.path.abspath(__file__)); IMG, SORTIE = sys.argv[1], sys.argv[2]
IPS, L, H = 24, 1920, 864
plans = json.load(open(os.path.join(ICI, "../../assets/intro/plans.json"))); decoupe = json.load(open(os.path.join(ICI, "decoupage.json"), encoding="utf8"))
FRANC = {"monstres", "grosh", "hydre", "ryu"}          # ces phrases arrivent d'un coup
FONDU = 9                                              # images
rng = np.random.default_rng(3)
y, x = np.mgrid[0:H, 0:L]; r = np.hypot((x - L / 2) / (L / 2), (y - H / 2) / (H / 2)); BORDS = (1 - 0.42 * np.clip((r - 0.55) / 0.85, 0, 1) ** 1.6)[..., None].astype(np.float32)
GRAINS = [cv2.GaussianBlur(rng.normal(0, 1, (H, L)).astype(np.float32), (0, 0), 0.8)[..., None] * 3.2 for _ in range(7)]
GAIN = {"monstres_b": 1.15, "veille_c": 1.1, "monde_d": 0.92}          # prises trop sombres ou trop claires une fois montées
manque = set()

def image(nom, i):
    while i >= 0:
        a = cv2.imread(os.path.join(IMG, "%s_%05d.jpg" % (nom, i)))
        if a is not None: return (cv2.resize(a, (L, H), interpolation=cv2.INTER_AREA) if a.shape[:2] != (H, L) else a).astype(np.float32) * GAIN.get(nom, 1.0)
        manque.add((nom, i)); i -= 1
    return np.zeros((H, L, 3), np.float32)

# suite des morceaux : [première image du film, nom, fondu ?]
morceaux = []
for p in plans:
    t = p["debut"]
    for k, (nom, part) in enumerate(decoupe[p["id"]]):
        morceaux.append([round(t * IPS), nom, k == 0 and p["id"] not in FRANC and p is not plans[0]]); t += (p["fin"] - p["debut"]) * part
total = round(min(plans[-1]["fin"], float(os.environ.get("FIN", 1e9))) * IPS)     # DEBUT=22 FIN=60 : un morceau ; QUALITE=5 : 55 Mo (à 8, le dépôt refuse le fichier)
f = subprocess.Popen(["ffmpeg", "-v", "error", "-y", "-f", "rawvideo", "-pix_fmt", "bgr24", "-s", "%dx%d" % (L, H), "-r", str(IPS), "-i", "-", "-c:v", "libtheora", "-q:v", os.environ.get("QUALITE", "5"), "-g", "24", "-pix_fmt", "yuv420p", SORTIE], stdin=subprocess.PIPE)
for n in range(round(float(os.environ.get("DEBUT", 0)) * IPS), total):
    k = max(i for i, m in enumerate(morceaux) if m[0] <= n); d, nom, fondu = morceaux[k]; a = image(nom, n - d)
    if fondu and n - d < FONDU:
        d0, avant, _ = morceaux[k - 1]; u = (n - d + 1) / (FONDU + 1); a = a * u + image(avant, n - d0) * (1 - u)
    a = a * BORDS; lum = a.mean(2, keepdims=True); a += GRAINS[n % 7] * (0.35 + 0.65 * np.clip(lum / 90, 0, 1))
    f.stdin.write(np.clip(a, 0, 255).astype(np.uint8).tobytes())
f.stdin.close(); f.wait(); print("%d images, %.1f s, %.1f Mo" % (total, total / IPS, os.path.getsize(SORTIE) / 1e6), "; manquantes : %d" % len(manque))
