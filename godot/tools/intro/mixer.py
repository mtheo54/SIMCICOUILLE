# Monte la bande de l'introduction : la voix (choix des prises, grave, grande salle) et l'ambiance (vent, horloge, coups sourds,
# grondements : tout est synthétisé ici, aucun échantillon). Écrit assets/intro/{voix,ambiance}.ogg et plans.json (le minutage).
# python mixer.py DOSSIER_PRISES assets/intro
import json, os, subprocess, sys, numpy as np, soundfile as sf
from scipy.signal import butter, sosfilt, fftconvolve, resample_poly

SR = 44100; ICI = os.path.dirname(os.path.abspath(__file__)); PRISES, SORTIE = sys.argv[1], sys.argv[2]
L = {l["id"]: l["dit"] for l in json.load(open(os.path.join(ICI, "narration.json"), encoding="utf8"))}
PRISE = {}                                             # id → numéro de prise (1 sinon)
#         plan        avant  après   (secondes de silence autour de la phrase)
PLANS = [("ville", 3.4, 1.6), ("reveil", 1.3, 1.9), ("insomnie", 1.2, 1.5), ("chute", 1.2, 1.4), ("monde", 1.3, 1.5), ("faim", 1.5, 1.8),
         ("monstres", 1.0, 1.2), ("grosh", 0.55, 0.8), ("hydre", 0.55, 0.8), ("ryu", 0.6, 1.7), ("veille", 1.2, 1.5), ("endormi", 1.6, 2.4),
         ("ames", 1.1, 1.2), ("appel", 1.0, 1.5), ("nuit", 1.6, 6.5)]
LENT = 0.92                                            # débit : un peu plus lent que la prise
GRAVE = 71.0                                           # hauteur visée (Hz) : chaque prise descend vers elle, coffre compris, comme une voix plus vaste
rng = np.random.default_rng(11)

def filtre(x, genre, f, o=2): return sosfilt(butter(o, f, genre, fs=SR, output="sos"), x, axis=0)
def salle(d, coupe, g):
    n = int(SR * d); r = np.random.default_rng(g).standard_normal((n, 2)) * np.exp(-6.2 * np.arange(n) / n)[:, None]; r[:int(SR * 0.018)] = 0
    r = filtre(filtre(r, "low", coupe), "high", 110); return r / np.sqrt((r ** 2).sum(0))
def reverb(x, d, coupe, k, g=1):
    x2 = x if x.ndim == 2 else np.stack([x, x], 1); r = salle(d, coupe, g); y = np.stack([fftconvolve(x2[:, i], r[:, i]) for i in (0, 1)], 1); y[:len(x2)] += 0; s = np.zeros_like(y); s[:len(x2)] = x2; return s + y * k
def T(d): return np.arange(int(SR * d)) / SR
def poser(piste, x, t, g=1.0, pan=0.0):
    x = x if x.ndim == 2 else np.stack([x * (1 - max(pan, 0)), x * (1 + min(pan, 0))], 1); i = int(t * SR); n = min(len(x), len(piste) - i)
    if n > 0: piste[i:i + n] += x[:n] * g

# ---------------------------------------------------------------- la voix
def hauteur(x, sr):
    n = int(sr * .05); fs = []
    for i in range(0, len(x) - n, n // 2):
        y = x[i:i + n] * np.hanning(n)
        if np.sqrt((y * y).mean()) < .01: continue
        a = np.correlate(y, y, "full")[n - 1:]; lo, hi = int(sr / 300), int(sr / 45); j = lo + a[lo:hi].argmax()
        if a[j] > .35 * a[0]: fs.append(sr / j)
    return np.median(fs)
def phrase(nom):
    f = os.path.join(PRISES, "%s_%d.wav" % (nom, PRISE.get(nom, 1))); x, sr = sf.read(f); x = x if x.ndim == 1 else x.mean(1)
    e = np.convolve(np.abs(x), np.ones(int(sr * .02)) / int(sr * .02), "same"); k = np.where(e > 0.012)[0]; x = x[max(k[0] - int(sr * .03), 0):k[-1] + int(sr * .12)]
    k = float(np.clip(GRAVE / hauteur(x, sr), 0.80, 0.96))
    p = subprocess.run(["ffmpeg", "-v", "error", "-f", "f32le", "-ar", str(sr), "-ac", "1", "-i", "-", "-af", "asetrate=%d,atempo=%.4f,aresample=%d" % (round(sr * k), LENT / k, SR), "-f", "f32le", "-"], input=x.astype(np.float32).tobytes(), stdout=subprocess.PIPE, check=True)
    x = np.frombuffer(p.stdout, np.float32).astype(np.float64)
    x = filtre(x, "high", 45); x = x + 0.75 * filtre(x, "band", [62, 150]) + 0.28 * filtre(x, "band", [2300, 5200])   # poitrine, puis netteté
    x /= np.sqrt((x[np.abs(x) > 0.01] ** 2).mean()) / 0.13
    e = np.sqrt(sosfilt(butter(1, 9, fs=SR, output="sos"), x * x).clip(1e-9)); x = x * np.minimum(1, (0.13 / e) ** 0.45); x = np.tanh(x * 1.5) / 1.5
    f = int(SR * .012); x[:f] *= np.linspace(0, 1, f); x[-f:] *= np.linspace(1, 0, f); return x

voix = {p[0]: phrase(p[0]) for p in PLANS}
plans = []; t = 0.0
for nom, av, ap in PLANS:
    d = len(voix[nom]) / SR; plans.append({"id": nom, "debut": round(t, 3), "voix": round(t + av, 3), "fin_voix": round(t + av + d, 3), "fin": round(t + av + d + ap, 3)}); t += av + d + ap
DUREE = t; P = {p["id"]: p for p in plans}
v = np.zeros((int(SR * (DUREE + 0.1)), 2))
for p in plans: poser(v, voix[p["id"]], p["voix"])
v = reverb(v, 2.6, 3200, 0.20)[:len(v)]; v *= 0.89 / np.abs(v).max()

# ---------------------------------------------------------------- l'ambiance
a = np.zeros((int(SR * (DUREE + 0.1)), 2)); N = len(a); tt = np.arange(N) / SR
def rampe(pts): return np.interp(tt, [p[0] for p in pts], [p[1] for p in pts])
# bourdon : deux graves qui battent, un souffle filtré
force = rampe([(0, 0), (3, .5), (P["insomnie"]["debut"], .55), (P["monde"]["debut"], .5), (P["monde"]["voix"], .22), (P["faim"]["debut"], .3), (P["faim"]["fin"], .8), (P["ryu"]["fin"] - .4, 1.0), (P["veille"]["debut"], .55), (P["endormi"]["debut"], .35), (P["endormi"]["voix"], .06), (P["ames"]["debut"], .2), (P["appel"]["fin"], .95), (P["nuit"]["voix"], .15), (P["nuit"]["fin_voix"], .1), (P["nuit"]["fin_voix"] + 1.0, 1.0), (DUREE, 0)])
for f, g, q in [(36.7, .30, 0), (36.95, .26, 1), (55.0, .16, 0), (55.3, .14, 1), (73.4, .07, 0), (87.3, .05, 1)]:
    ph = np.cumsum(f * (1 + 0.002 * np.sin(tt * 0.31 + f))) / SR; s = sum(np.sin(2 * np.pi * ph * k) / k ** 1.7 for k in range(1, 7)); a[:, q] += s * g * force * .50; a[:, 1 - q] += s * g * force * .29
# chœur grave : une foule de voix désaccordées sur un seul accord tenu (pas de mélodie : la musique, c'est toi)
def choeur(notes, env, voyelle=((360, 90, 1.0), (640, 110, .55), (2350, 260, .10))):
    s = np.zeros((N, 2)); r = np.random.default_rng(23)
    for f in notes:
        for k in range(7):
            ph = np.cumsum(f * 2 ** ((r.normal(0, 9) + 7 * np.sin(2 * np.pi * r.uniform(4.2, 5.4) * tt + r.uniform(0, 6))) / 1200)) / SR + r.random(); x = 2 * (ph % 1) - 1; g = r.uniform(.25, .75); s[:, 0] += x * g; s[:, 1] += x * (1 - g)
    s = sum(filtre(s, "band", [c - l, c + l]) * g for c, l, g in voyelle) + filtre(s, "low", 230) * .5
    return s / np.sqrt((s ** 2).mean()) * env[:, None]
q = P["nuit"]["fin_voix"] + 1.0; o = P["ryu"]["fin"]
a += reverb(choeur([73.4, 110.0, 146.8, 174.6], rampe([(0, 0), (P["reveil"]["voix"], 0), (P["reveil"]["fin_voix"], .05), (P["insomnie"]["fin"], .03), (P["faim"]["debut"], .02), (P["faim"]["fin"], .13), (P["monstres"]["fin"], .17), (o - .3, .24), (o + 1.2, .05), (P["endormi"]["debut"], 0), (P["appel"]["debut"], .03), (P["appel"]["fin"], .20), (P["nuit"]["debut"] + .4, 0), (q - .02, 0), (q + .12, .34), (q + 2.5, .24), (DUREE, 0)])), 3.0, 2600, .5, 7)[:N]
a += reverb(choeur([87.3, 130.8, 220.0], rampe([(0, 0), (P["chute"]["fin"], 0), (P["monde"]["voix"], .06), (P["monde"]["fin"], .02), (P["faim"]["debut"] + 1, 0), (DUREE, 0)]), ((520, 120, 1.0), (980, 130, .5), (2600, 300, .12))), 3.6, 3400, .6, 9)[:N]
b = rng.standard_normal((N, 2)); w = filtre(b, "band", [180, 620]) * (0.5 + 0.5 * np.sin(tt * 0.55) * np.sin(tt * 0.23 + 1))[:, None]; a += w * rampe([(0, .0), (2, .10), (P["chute"]["debut"], .06), (P["chute"]["voix"], .20), (P["monde"]["voix"], .12), (P["faim"]["voix"], .22), (P["grosh"]["debut"], .1), (P["endormi"]["debut"], .02), (P["appel"]["debut"], .14), (DUREE - 3, .05), (DUREE, 0)])[:, None]

def coup(f0=62, f1=27, d=2.8, dur=1.0):
    t = T(d); f = f1 + (f0 - f1) * np.exp(-t * 11); s = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * 2.1); c = filtre(rng.standard_normal(len(t)), "low", 900) * np.exp(-t * 26) * 1.4 * dur
    return np.tanh((s * 1.5 + c) * 1.3)
def tic(h): t = T(.09); return (np.sin(2 * np.pi * h * t) * np.exp(-t * 95) + .7 * filtre(rng.standard_normal(len(t)), "high", 2600) * np.exp(-t * 210))
def cloche(f, d=7.0):
    t = T(d); return sum(g * np.sin(2 * np.pi * f * r * t + i) * np.exp(-t * (0.55 + i * 0.42)) for i, (r, g) in enumerate([(0.5, .7), (1, 1), (1.19, .55), (1.5, .35), (2.0, .5), (2.52, .28), (3.01, .2), (4.17, .12)])) * np.minimum(t * 260, 1)
def montee(d):
    t = T(d); u = t / d; x = rng.standard_normal(len(t)); return (filtre(x, "band", [300, 1800]) * u ** 3 * 0.9 + np.sin(2 * np.pi * np.cumsum(45 + 130 * u ** 2.4) / SR) * u ** 2 * 0.5) * np.minimum((1 - u) * 60, 1)
def grogne(d, f, rauque=.8):
    t = T(d); u = t / d; g = f * (1 + .25 * np.sin(np.pi * u) + .05 * np.sin(2 * np.pi * 5.3 * t)) * (1 + .04 * filtre(rng.standard_normal(len(t)), "low", 28) * 14); s = (np.cumsum(g) / SR) % 1 * 2 - 1
    s = s * (1 + rauque * filtre(rng.standard_normal(len(t)), "low", 70) * 6) + .4 * rng.standard_normal(len(t)); y = sum(filtre(s, "band", q) * k for q, k in [([90, 260], 1.0), ([420, 760], .7), ([1100, 1700], .28)]); return np.tanh(y * 1.6) * np.sin(np.pi * np.minimum(u * 1.25, 1)) ** .6 * (1 - u) ** .35
e = np.zeros_like(a)
for i, p in enumerate(plans):                          # un coup sourd à chaque tableau
    if p["id"] not in ("monde", "endormi", "nuit", "ames"): poser(e, coup(), p["debut"], {"ville": .5, "insomnie": .5, "chute": .6}.get(p["id"], .95))
# les coupes du film, à l'intérieur d'une phrase, et les chocs qu'on y voit (decoupage.json, film.gd)
DEBUT = {}
for p in plans:
    t = p["debut"]
    for j, (nom, part) in enumerate(json.load(open(os.path.join(ICI, "decoupage.json"), encoding="utf8"))[p["id"]]): DEBUT[nom] = t; t += (p["fin"] - p["debut"]) * part
for nom, g in (("reveil_b", .4), ("reveil_c", .6), ("insomnie_b", .3), ("chute_b", .3), ("faim_b", .6), ("monstres_b", .75), ("monstres_c", .75), ("ryu_b", .8), ("veille_b", .7), ("veille_c", .5), ("ames_b", .35), ("appel_a", .5), ("appel_b", .6), ("appel_c", .6)): poser(e, coup(70, 30, 1.8, 1.4), DEBUT[nom], g)
for nom, d, g in (("grosh_a", 2.12, 1.0), ("appel_a", .95, .5), ("appel_b", 1.0, .6)): poser(e, coup(110, 26, 3.2, 2.4), DEBUT[nom] + d, g)
k = 0; t = 0.8
while t < P["insomnie"]["debut"]: poser(e, tic(1900 if k % 2 else 1500), t, .16 if t < P["reveil"]["debut"] else .34, .35 if k % 2 else -.35); k += 1; t += .75    # l'horloge
poser(e, cloche(98), P["reveil"]["voix"] + (P["reveil"]["fin_voix"] - P["reveil"]["voix"]) * .42, .50); poser(e, cloche(73.4), P["reveil"]["fin_voix"] + .1, .42)
for i in range(7): poser(e, coup(90, 40, 1.4, 2.0), P["chute"]["debut"] + .8 + i * .93, .10 + .02 * (i % 3), (-1) ** i * .5)
for i, f in enumerate([196, 233.1, 293.7]): poser(e, cloche(f, 9), P["monde"]["debut"] + .3 + i * .8, .10, (i - 1) * .4)
poser(e, montee(P["monstres"]["debut"] - P["faim"]["voix"] - 1), P["faim"]["voix"] + 1, .5)
t = T(3); poser(e, sum(np.sin(2 * np.pi * f * t) for f in (2093, 2217, 2349)) * np.exp(-t * 1.3) * np.minimum(t * 5, 1), P["faim"]["debut"], .035)
poser(e, grogne(2.6, 52), P["monstres"]["debut"] + .3, .30); poser(e, grogne(1.5, 78, .5), P["grosh"]["debut"] + .05, .34, -.3); poser(e, grogne(1.2, 120, .4), P["hydre"]["debut"] + .05, .20, -.6); poser(e, grogne(1.3, 104, .5), P["hydre"]["debut"] + .3, .20, .6); poser(e, grogne(3.4, 40, 1.1), P["ryu"]["debut"] + .05, .55)
poser(e, grogne(2.6, 46, 1.0), P["ryu"]["fin_voix"] - .2, .50)
q = P["endormi"]; t = q["debut"] + .5
while t < q["fin_voix"] - .8: [poser(e, coup(70, 42, .5, .3), t + d, .34 * g) for d, g in ((0, 1), (.26, .7))]; t += 1.35     # un cœur
P["endormi"]["noir"] = round(q["fin_voix"] - .55, 3); t = T(.05); poser(e, (rng.standard_normal(len(t)) * np.exp(-t * 260) + np.sin(2 * np.pi * 850 * t) * np.exp(-t * 120)), P["endormi"]["noir"], .5)
for i in (0, 1): poser(e, montee(1.1) * .5 + 0, P["ames"]["voix"] - .9 + i * 2.4, .22, .6 - 1.2 * i)
poser(e, montee(P["nuit"]["debut"] - P["appel"]["voix"]), P["appel"]["voix"], .55)
t = P["nuit"]["debut"] + .3; k = 0
while t < P["nuit"]["fin_voix"]: poser(e, tic(1900 if k % 2 else 1500), t, .42, .3 if k % 2 else -.3); k += 1; t += .75
P["nuit"]["titre"] = round(P["nuit"]["fin_voix"] + 1.0, 3); poser(e, coup(80, 24, 4.5, 1.6), P["nuit"]["titre"], 1.25); poser(e, cloche(49, 6), P["nuit"]["titre"], .55); poser(e, cloche(73.4, 6), P["nuit"]["titre"], .3)
a = a + reverb(e, 3.6, 2400, .34, 5)[:N]
# la voix d'abord : l'ambiance s'efface sous elle
env = np.sqrt(sosfilt(butter(1, 3, fs=SR, output="sos"), (v ** 2).mean(1)).clip(0)); a *= (1 - .40 * np.clip(env / .08, 0, 1))[:, None]
a = np.tanh(a / np.percentile(np.abs(a), 99.8) * .85) * .82; f = int(SR * 1.6); a[-f:] *= np.linspace(1, 0, f)[:, None]
os.makedirs(SORTIE, exist_ok=True)
for n, x in (("voix", v), ("ambiance", a)):
    w = os.path.join(PRISES, "_" + n + ".wav"); sf.write(w, x, SR); subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", w, "-c:a", "libvorbis", "-q:a", "5", os.path.join(SORTIE, n + ".ogg")], check=True)
json.dump(plans, open(os.path.join(SORTIE, "plans.json"), "w"), indent=1); sf.write(os.path.join(PRISES, "_mix.wav"), np.clip(v * .95 + a * .80, -1, 1), SR)
print("durée %.1f s" % DUREE); [print("%-9s %6.1f → %6.1f" % (p["id"], p["debut"], p["fin"])) for p in plans]
