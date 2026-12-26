"""Fabrique les bruitages du jeu (aucun enregistrement : tout est calculé ici, donc libre de droits, CC0).

    python godot/tools/bruits/fabrique.py            écrit assets/audio/bruits/<nom>_<variante>.wav
Chaque son mélange des couches : claquement, corps (résonances), souffle par bandes, voix, puis un peu de pièce autour.
Le volume de chacun est calé sur l'ancien son du même nom (Bruits.SONS), pour ne pas dérégler le mélange du jeu.
"""
import re, sys, wave, zlib
from pathlib import Path
import numpy as np

HZ = 32000
ICI = Path(__file__).resolve().parent.parent.parent
SORTIE = ICI / "assets/audio/bruits"
R = np.random.default_rng(1)


def T(d): return np.arange(int(d * HZ)) / HZ
def env(t, a, k): return np.minimum(t / max(a, 1e-4), 1) * np.exp(-np.maximum(t - a, 0) * k)
def filtre(x, bas, haut):
    f = np.fft.rfftfreq(len(x), 1 / HZ); g = 1 / (1 + (f / haut) ** 6) * (1 - 1 / (1 + (f / max(bas, 1)) ** 4))
    return np.fft.irfft(np.fft.rfft(x) * g, len(x))
def souffle(t, bas, haut, a=0.002, k=8.0):
    x = filtre(R.standard_normal(len(t)), bas, haut); return x / (x.std() + 1e-9) * 0.33 * env(t, a, k)
def balaye(t, f0, f1, k=5.0): return np.sin(2 * np.pi * np.cumsum(f1 + (f0 - f1) * np.exp(-t * k)) / HZ)
def modes(t, f, rap, k, a=0.001):      # une matière qui résonne : chaque partiel s'éteint à sa vitesse
    y = np.zeros(len(t))
    for i, r in enumerate(rap):
        y += np.sin(2 * np.pi * f * r * R.uniform(0.992, 1.008) * t + R.uniform(0, 6)) * np.exp(-t * k * (0.6 + 0.4 * r)) / (1 + 0.55 * i)
    return y * np.minimum(t / a, 1) * 0.5
def voix(t, f, formants, rauque=0.3, trem=0.0, vt=24):      # gorge : dents de scie irrégulières passées dans des formants
    f = np.asarray(f) * np.ones(len(t)); j = filtre(R.standard_normal(len(t)), 2, 30); j /= j.std() + 1e-9
    p = np.cumsum(f * (1 + 0.035 * rauque * 3 * j)) / HZ; s = 2 * (p % 1) - 1 + 0.6 * (2 * (p * 0.502 % 1) - 1)
    s = s + rauque * R.standard_normal(len(t)); y = sum(filtre(s, c * 0.8, c * 1.25) * g for c, g in formants)
    return y / (y.std() + 1e-9) * 0.35 * (1 - trem * (0.5 + 0.5 * np.sin(2 * np.pi * vt * t + 2 * j)))
def grains(t, n, f, k=60.0, a=0.0, b=1.0):      # une poignée de petits chocs : os, cailloux, bois qui craque
    y = np.zeros(len(t)); d = t[-1]
    for _ in range(n):
        i = int(d * (a + (b - a) * R.beta(1, 1.6)) * HZ); m = T(0.09)[: len(t) - i]
        y[i:i + len(m)] += (modes(m, f * R.uniform(0.6, 1.7), [1, 2.3, 3.9], k) + 0.4 * souffle(m, f, 9000, 0.001, k * 2) if len(m) > 64 else 0) * R.uniform(0.3, 1)
    return y
def piece(x, duree=0.35, dose=0.18, haut=5000):
    n = len(x) + int(duree * HZ); t = T(duree); i = filtre(R.standard_normal(len(t)), 150, haut) * np.exp(-t * 6.9 / duree); i /= np.sqrt((i ** 2).sum())
    return np.fft.irfft(np.fft.rfft(np.pad(x, (0, n - len(x)))) + dose * np.fft.rfft(x, n) * np.fft.rfft(i, n), n)
def sat(x, g=1.6): x = x / (np.abs(x).max() + 1e-9); return np.tanh(x * g)
def arc(t, a, b, c): u = t / t[-1]; return np.interp(u, [0, 0.35, 1], [a, b, c])
CLOCHE, METAL, VERRE, BOIS = [1, 2.0, 2.76, 5.4, 8.9], [1, 1.47, 2.09, 2.56, 3.39, 4.08, 5.9], [1, 2.32, 4.25, 6.63], [1, 2.57, 4.1]


def sons():
    r = R.uniform
    def lame():
        t = T(0.3); a = r(0.06, 0.09); return sum(souffle(t, f, f * 1.9, a, k) * g for f, k, g in [(500, 16, .5), (1400, 20, 1), (3800, 26, .8)]) + 0.10 * modes(t, r(2300, 2900), METAL, 14, 0.05)
    def impact(d=0.7, f=120, m=1.0):
        t = T(d); return balaye(t, f * 2.4, f * .38, 22) * env(t, .001, 8 / m) + .7 * souffle(t, 150, 2600, .001, 15 / m) + .45 * souffle(t, 2000, 9000, .0005, 60) + .25 * grains(t, 9, 420, 70, .04)
    def boum():
        t = T(2.2); return 1.3 * balaye(t, 140, 27, 9) * env(t, .002, 2.6) + .8 * souffle(t, 30, 420, .004, 3) + .5 * souffle(t, 300, 3500, .001, 9) + .35 * souffle(t, 2000, 9000, .0005, 45) + .3 * grains(t, 26, 260, 40, .08, .8)
    def rugit(d=2.4, f=(58, 92, 48)):
        t = T(d); u = np.sin(np.pi * np.minimum(t / d, 1) ** .6) ** .8; return sat((voix(t, arc(t, *f), [(260, 1), (620, .8), (1300, .5), (2600, .25)], .55, .55, r(22, 30)) + .35 * souffle(t, 300, 4500, .3, .4) + .4 * voix(t, arc(t, *f) / 2, [(110, 1)], .3)) * u, 2.4)
    def metal(f=None, k=9, d=.7):
        t = T(d); return modes(t, f or r(560, 760), METAL, k) + .5 * souffle(t, 2500, 11000, .0005, 70) + .25 * balaye(t, 300, 90, 40) * env(t, .001, 30)
    def cloche(f, k=3.0, d=1.6):
        t = T(d); return modes(t, f, CLOCHE, k * .6, .002)
    def note(f, d, k): t = T(d); return modes(t, f, [1, 2, 3.01, 4.2], k, .003) + .3 * modes(t, f * 1.003, [1, 2], k, .003)
    def suite(l, pas, d):
        y = np.zeros(int(d * HZ))
        for i, f in enumerate(l): x = note(f, d - i * pas, 3.2 if i == len(l) - 1 else 6); y[int(i * pas * HZ):][:len(x)] += x[:len(y) - int(i * pas * HZ)]
        return y
    def porte(): t = T(.7); return .5 * voix(t, arc(t, 95, 140, 80), [(700, 1), (1500, .5)], .1, .6, 34) * env(t, .08, 3) + .8 * np.roll(impact(.7, 110)[:len(t)], int(.45 * HZ)) * (t > .45)
    def feu(): t = T(1.8); g = filtre(R.standard_normal(len(t)), 3, 14); g = np.clip(1 + .5 * g / g.std(), .1, 3); return (souffle(t, 60, 500, .15, .6) * 1.2 + .5 * souffle(t, 500, 3000, .2, .9)) * g + .35 * grains(t, 34, 1500, 130)
    return {
        "tir": lambda: (lambda t: balaye(t, 900, 190, 12) * env(t, .003, 11) * .6 + souffle(t, 700, 5000, .008, 14) + .3 * balaye(t, 1800, 400, 20) * env(t, .002, 20))(T(.45)),
        "incante": lambda: (lambda t: .5 * sum(np.sin(2 * np.pi * np.cumsum(np.linspace(f, f * 1.9, len(t))) / HZ + r(0, 6)) / (i + 1.5) for i, f in enumerate([110, 165, 222, 331])) * (t / t[-1]) ** .8 * np.minimum((t[-1] - t) * 9, 1) + .35 * souffle(t, 900, 5000, 1.0, 9) + .12 * grains(t, 16, 2600, 30, .2))(T(1.25)),
        "impact": lambda: sat(impact(), 2), "boum": lambda: sat(boum(), 2.2), "lame": lame,
        "touche": lambda: sat(impact(.28, 170, .5) + .35 * souffle(T(.28), 900, 4200, .001, 32), 1.9),
        "blesse": lambda: sat(impact(.4, 130, .6) + .5 * voix(T(.4), arc(T(.4), 210, 170, 110), [(500, 1), (1100, .5)], .4) * env(T(.4), .01, 12)),
        "saut": lambda: souffle(T(.26), 400, 2600, .05, 16) + .25 * balaye(T(.26), 160, 330, 9) * env(T(.26), .01, 16),
        "dash": lambda: souffle(T(.42), 250, 1800, .05, 9) + .7 * souffle(T(.42), 1800, 8000, .03, 15) + .4 * balaye(T(.42), 210, 60, 12) * env(T(.42), .02, 12),
        "pas": lambda: .8 * balaye(T(.13), 120, 55, 40) * env(T(.13), .002, 45) + .6 * grains(T(.13), 6, 900, 120, 0, .5) + .3 * souffle(T(.13), 400, 2600, .002, 50),
        "choc": lambda: sat(impact(.55, 105, .9) + .3 * modes(T(.55), 190, BOIS, 16), 2.1),
        "eau": lambda: (lambda t: souffle(t, 500, 5500, .02, 7) + .5 * sum(np.where(t > (o := r(.02, .45)), balaye(np.maximum(t - o, 0), 350, r(700, 1500), 30) * np.exp(-np.maximum(t - o, 0) * 38), 0) for _ in range(9)))(T(.75)),
        "gemme": lambda: note(1318.5, .5, 7) + .6 * np.pad(note(1975.5, .43, 8), (int(.5 * HZ) - int(.43 * HZ), 0)),
        "rire": lambda: (lambda t: voix(t, 300 * (1 + .25 * np.exp(-(t * 8 % 1) * 3)) * np.linspace(1.15, .8, len(t)), [(750, 1), (1300, .6), (2800, .2)], .25) * np.maximum(np.sin(2 * np.pi * 7.5 * t), 0) ** .7 * env(t, .01, 1.5))(T(.95)),
        "hurle": lambda: (lambda t: voix(t, arc(t, 230, 470, 390), [(480, 1), (950, .7), (2400, .2)], .15) * np.minimum(t / .15, 1) * np.minimum((t[-1] - t) * 3, 1))(T(1.6)),
        "bloup": lambda: balaye(T(.34), 130, 640, 6) * env(T(.34), .01, 10) + .4 * souffle(T(.34), 200, 1200, .02, 14),
        "cristal": lambda: modes(T(.9), r(1500, 1900), VERRE, 5) + .35 * grains(T(.9), 14, 3200, 45, .02, .6),
        "os": lambda: grains(T(.75), 15, 950, 70), "crisse": lambda: (lambda t: voix(t, arc(t, 900, 1500, 1200), [(2600, 1), (4300, .8)], .5, .8, 38) * env(t, .04, 2.6))(T(.6)),
        "roule": lambda: (lambda t: (souffle(t, 40, 320, .1, 1) * 1.2 + .5 * grains(t, 40, 240, 45)) * np.minimum((t[-1] - t) * 5, 1))(T(1.2)),
        "murmure": lambda: (lambda t: sum(souffle(t, f, f * 1.5, .25, 1.6) * np.clip(filtre(R.standard_normal(len(t)), 3, 11) * 28, 0, 1.6) for f in (900, 1900, 3600)))(T(1.0)),
        "spores": lambda: souffle(T(.8), 300, 4500, .006, 6) + .6 * balaye(T(.8), 170, 60, 14) * env(T(.8), .004, 10),
        "grogne": lambda: (lambda t: sat(voix(t, arc(t, 95, 120, 62), [(300, 1), (720, .6), (1500, .3)], .5, .7, 27) * env(t, .05, 2.4), 2))(T(.8)),
        "craque": lambda: grains(T(.75), 22, 520, 55) + .5 * impact(.75, 150, .5), "coasse": lambda: (lambda t: voix(t, arc(t, 105, 120, 85), [(420, 1), (1150, .7)], .15, .95, 26) * env(t, .02, 2.4))(T(.6)),
        "maracas": lambda: (lambda t: souffle(t, 3800, 11000, .005, .8) * np.maximum(np.sin(2 * np.pi * 6 * t), 0) ** 3 + .25 * grains(t, 26, 4200, 160))(T(.65)),
        "couine": lambda: (lambda t: voix(t, arc(t, 900, 1450, 1100), [(1900, 1), (3300, .6)], .12, .5, 24) * env(t, .02, 5))(T(.4)),
        "bourdonne": lambda: (lambda t: voix(t, 215 + 14 * np.sin(2 * np.pi * 5 * t), [(430, 1), (900, .7), (2200, .4)], .2, .4, 55) * env(t, .08, 1.6))(T(.85)),
        "croa": lambda: (lambda t: voix(t, arc(t, 420, 460, 310), [(1100, 1), (1900, .8)], .6, .4, 45) * np.maximum(np.sin(2 * np.pi * 3.2 * t), 0) ** .6)(T(.64)),
        "rugit": rugit, "souffle_feu": feu,
        "tonnerre": lambda: (lambda t: sat(1.2 * souffle(t, 900, 11000, .0005, 16) + souffle(t, 35, 380, .03, 2) * 1.6 + .6 * grains(t, 22, 700, 60, 0, .4) + .8 * balaye(t, 95, 30, 6) * env(t, .003, 3), 2.2))(T(2.2)),
        "porte": porte, "sonnette": lambda: cloche(1046.5), "depart": lambda: suite([392, 523.25, 783.99], .12, .95),
        "servo": lambda: (lambda t: voix(t, arc(t, 260, 480, 430), [(900, 1), (2100, .7)], .08) * env(t, .04, 5) + .3 * grains(t, 3, 2400, 120, .7))(T(.45)),
        "bip": lambda: suite([1174.7, 1568], .11, .45), "metal": metal,
        "laser": lambda: balaye(T(.4), 2600, 180, 13) * env(T(.4), .001, 9) + .5 * balaye(T(.4), 3900, 260, 15) * env(T(.4), .001, 12) + .35 * souffle(T(.4), 2500, 9000, .001, 28),
        "charge": lambda: (lambda t: (sum(np.sin(2 * np.pi * np.cumsum(120 * m * 6.5 ** (t / t[-1])) / HZ) / (m + 1) for m in (1, 1.5, 2.01, 3)) * .6 + .5 * souffle(t, 700, 6000, 1.0, 12)) * (t / t[-1]) ** .9 * np.minimum((t[-1] - t) * 14, 1))(T(1.15)),
        "sirene": lambda: (lambda t: sat(sum(voix(t, arc(t, 73.4 * m, 75, 58) if m == 1 else arc(t, 110, 111, 87), [(180, 1), (420, .8), (950, .5)], .12) for m in (1, 1.5)) * np.minimum(t / .08, 1) * np.minimum((t[-1] - t) * 1.6, 1), 2.6))(T(2.8)),
        "niveau": lambda: suite([523.25, 659.25, 783.99, 1046.5, 1318.5], .1, 1.5),
        # nouveaux : la parade nette, le coup qui compte, la chute d'un boss
        "parade": lambda: 1.0 * metal(r(1050, 1180), 4.5, 1.0) + .7 * cloche(1568, 4, 1.0) + .5 * impact(1.0, 170, .5),
        "coup_fort": lambda: sat(impact(.9, 95, 1.5) + .5 * souffle(T(.9), 60, 500, .003, 7) + .3 * metal(420, 14, .9), 2.6),
        "victoire": lambda: suite([392, 523.25, 659.25, 783.99, 1046.5], .16, 2.6) + .35 * np.pad(boum(), (0, int(2.6 * HZ) - int(2.2 * HZ))),
    }


VARIANTES = {"pas": 5, "lame": 5, "touche": 5, "impact": 4, "choc": 4, "metal": 4, "tir": 3, "dash": 3, "boum": 3, "craque": 3, "rugit": 3, "grogne": 3, "laser": 3, "coup_fort": 3, "blesse": 3, "parade": 2}
PIECE = {"boum": (.9, .3), "tonnerre": (1.2, .35), "rugit": (.9, .28), "sirene": (1.2, .35), "hurle": (1.0, .35), "sonnette": (.8, .25), "niveau": (.8, .25), "victoire": (1.2, .3), "parade": (.7, .25), "murmure": (.9, .35), "cristal": (.8, .3), "pas": (.05, .04), "coup_fort": (.6, .22)}


def fort(x, hz): n = int(.06 * hz); c = np.cumsum(np.pad(x ** 2, (1, n))); return np.sqrt((c[n:] - c[:-n]).max() / n)


def ancien(s, hache):       # la force de l'ancien son, pour garder le mélange
    t = np.arange(int(s[0] * 22050)) / 22050; u = t / t[-1]; a = s[2] + (s[3] - s[2]) * np.sqrt(u); b = np.random.default_rng(2).uniform(-1, 1, len(t)); p = np.zeros(len(t)); q = 0.0
    for i in range(len(t)): q += (b[i] - q) * a[i]; p[i] = q
    ton = np.sin(2 * np.pi * np.cumsum(s[4] + (s[5] - s[4]) * np.sqrt(u)) / 22050) if s[4] > 0 else (np.sin(t * 5000) if s[6] > 0 else 0)
    e = np.exp(-t * s[7]) * np.minimum(t / s[8], 1); e = e * np.maximum(np.sin(2 * np.pi * hache * t), 0) ** 2 if hache else e
    return fort(np.clip((p * (1 + 1.6 * (1 - s[2])) * s[1] + ton * s[6] * .6) * e, -1, 1), 22050)


def main():
    global R
    src = (ICI / "scripts/monde/bruits.gd").read_text(encoding="utf8")
    vieux = {m[1]: [float(x) for x in m[2].split(",")] for m in re.finditer(r'"(\w+)": \[([\d., -]+)\]', src)}
    haches = {m[1]: float(m[2]) for m in re.finditer(r'"(\w+)": ([\d.]+)', src[src.index("const HACHES"):src.index("const VOLUME")])}
    SORTIE.mkdir(parents=True, exist_ok=True); total = 0
    for nom in sons():
        for v in range(VARIANTES.get(nom, 2)):
            R = np.random.default_rng(zlib.crc32(("%s%d" % (nom, v)).encode())); x = np.asarray(sons()[nom](), float)
            x = piece(x - x.mean(), *PIECE.get(nom, (.22, .12))); x *= np.minimum(np.arange(len(x)) / 24, 1); q = np.nonzero(np.abs(x) > np.abs(x).max() * .003)[0][-1] + 1; x = x[:q]; n = min(600, q); x[-n:] *= np.linspace(1, 0, n)
            but = ancien(vieux[nom], haches.get(nom, 0)) if nom in vieux else .3
            g = but / fort(x, HZ); y = x * g; c = np.abs(y).max(); y = np.tanh(y * 1.0) if c > .9 else y; y = np.clip(y, -.98, .98)
            with wave.open(str(SORTIE / ("%s_%d.wav" % (nom, v + 1))), "wb") as w: w.setnchannels(1); w.setsampwidth(2); w.setframerate(HZ); w.writeframes((y * 32767).astype("<i2").tobytes())
            total += len(y) * 2
            f = np.abs(np.fft.rfft(y)) ** 2; print("%-12s %d  %.2f s  crête %.2f  force %.2f / %.2f  centre %5d Hz" % (nom, v + 1, len(y) / HZ, np.abs(y).max(), fort(y, HZ), but, (f * np.fft.rfftfreq(len(y), 1 / HZ)).sum() / f.sum())) if v == 0 or "tout" in sys.argv else None
    print("%.1f Mo" % (total / 1e6))


if __name__ == "__main__": main()
