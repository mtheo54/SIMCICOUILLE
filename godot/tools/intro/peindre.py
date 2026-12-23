# Du rendu brut au tableau : brume selon la profondeur, halo, coups de pinceau (Kuwahara), étalonnage, toile.
# python peindre.py DOSSIER_EXR assets/intro [nom…]   → nom.jpg (image) et nom_p.jpg (relief : clair = près)
import os, sys, numpy as np, cv2
from scipy.ndimage import grey_dilation
from voir import lire

#        brume (couleur, début, fin, force)          teinte ombres        teinte lumières      expo contraste sat
R = {
 "ville":    ((0.16, 0.10, 0.42), 90, 900, 0.72, (0.02, 0.01, 0.07), (1.00, 0.93, 0.86), 0.80, 1.15, 0.95),
 "reveil":   ((0.22, 0.07, 0.20), 30, 190, 0.45, (0.03, 0.01, 0.04), (1.00, 0.86, 0.74), 0.85, 1.25, 0.95),
 "insomnie": ((0.10, 0.13, 0.32), 4, 46, 0.80, (0.01, 0.02, 0.05), (0.86, 0.95, 1.00), 0.85, 1.15, 0.80),
 "chute":    ((0.12, 0.12, 0.30), 20, 130, 0.60, (0.01, 0.01, 0.05), (0.92, 0.95, 1.00), 1.15, 1.20, 0.75),
 "monde":    ((0.72, 0.42, 0.26), 90, 460, 0.42, (0.04, 0.02, 0.07), (1.00, 0.86, 0.60), 0.85, 1.22, 0.80),
 "faim":     ((0.22, 0.25, 0.42), 20, 260, 0.45, (0.01, 0.01, 0.04), (0.92, 0.96, 1.00), 0.85, 1.15, 0.70),
 "monstres": ((0.42, 0.06, 0.03), 14, 180, 0.55, (0.04, 0.00, 0.01), (1.00, 0.80, 0.62), 0.75, 1.25, 1.00),
 "grosh":    ((0.20, 0.10, 0.04), 7, 50, 0.65, (0.03, 0.02, 0.01), (1.00, 0.86, 0.62), 1.45, 1.22, 0.80),
 "hydre":    ((0.10, 0.17, 0.05), 14, 75, 0.55, (0.00, 0.03, 0.02), (0.96, 1.00, 0.72), 1.15, 1.28, 0.78),
 "ryu":      ((0.30, 0.02, 0.02), 14, 160, 0.50, (0.03, 0.00, 0.01), (1.00, 0.86, 0.78), 0.95, 1.22, 0.95),
 "veille":   ((0.30, 0.12, 0.26), 110, 480, 0.50, (0.03, 0.01, 0.05), (1.00, 0.90, 0.84), 1.20, 1.18, 0.95),
 "endormi":  ((0.05, 0.05, 0.12), 20, 40, 0.10, (0.01, 0.01, 0.04), (1.00, 0.94, 0.84), 0.90, 1.18, 0.95),
 "ames":     ((0.10, 0.06, 0.28), 4, 14, 0.35, (0.02, 0.01, 0.06), (1.00, 0.94, 0.90), 0.62, 1.35, 0.90),
 "appel":    ((0.34, 0.20, 0.42), 60, 420, 0.30, (0.02, 0.01, 0.06), (1.00, 0.90, 0.84), 1.60, 1.12, 0.90),
 "nuit":     ((0.05, 0.04, 0.14), 40, 160, 0.40, (0.01, 0.01, 0.05), (0.92, 0.92, 1.00), 0.65, 1.20, 0.80),
}

def nuage(h, l, e, graine, o=5):
    g = np.random.default_rng(graine); a = np.zeros((h, l), np.float32); s = 0
    for k in range(o):
        n = max(int(e * 2 ** k), 2); p = 0.55 ** k; s += p
        a += p * cv2.resize(g.random((max(n * h // l, 2), n), np.float32), (l, h), interpolation=cv2.INTER_CUBIC)
    a /= s; return np.clip((a - a.min()) / (a.max() - a.min()), 0, 1)

def kuwahara(im, r):
    """Huit secteurs autour de chaque point ; on garde surtout la moyenne des plus calmes : des aplats, des bords nets"""
    y, x = np.mgrid[-r:r + 1, -r:r + 1]; a = np.arctan2(y, x); d = np.hypot(x, y); num = 0; den = 0; g = im.mean(2)
    for k in range(8):
        e = np.abs((a - k * np.pi / 4 + np.pi) % (2 * np.pi) - np.pi); w = np.where((d <= r) & (e <= np.pi / 5), np.exp(-(d / (r * 0.7)) ** 2), 0).astype(np.float32); w /= w.sum()
        m = cv2.filter2D(im, -1, w); v = np.maximum(cv2.filter2D(g * g, -1, w) - cv2.filter2D(g, -1, w) ** 2, 0); q = 1 / (1e-5 + v) ** 1.5
        num = num + m * q[..., None]; den = den + q
    return num / den[..., None]

def peindre(src, dst, nom):
    br, d0, d1, f, om, lu, ex, co, sa = R[nom]; l, z = lire(os.path.join(src, nom + ".exr")); l = np.minimum(l.astype(np.float32), 30.0); z = z.astype(np.float32); h, w = z.shape; e = w / 1600
    t = np.clip((z - d0) / (d1 - d0), 0, 1); n = nuage(h, w, 3, len(nom) * 7); k = np.clip(t ** 0.75 * f * (0.62 + 0.75 * n), 0, 0.95)
    ciel = z > 5e3; k = np.where(ciel, f * 0.35 * (0.4 + n), k)[..., None]
    c = np.array(br, np.float32) ** 1.5; vif = np.clip(l.max(2, keepdims=True) - 1.0, 0, 1)
    l = l * (1 - k * (1 - 0.6 * vif)) + c * k
    if nom == "chute":                                 # un puits de lumière tombe avec les rêves
        X = (np.linspace(-1, 1, w)[None] - 0.05); Y = np.linspace(0, 1, h)[:, None]; r = np.exp(-(X / (0.13 + 0.30 * Y)) ** 2) * (1 - 0.55 * Y) * (0.7 + 0.5 * cv2.resize(nuage(4, w, 14, 9), (w, h)))
        l = l + (r * np.clip((z - 25) / 60, 0, 1))[..., None] * np.array((0.10, 0.13, 0.26), np.float32)
    # halo : les lumières bavent dans la brume
    b = np.maximum(l - 0.8, 0); b = np.minimum(b, 6)
    for s, p in [(6, 0.16), (22, 0.13), (80, 0.10)]: l = l + cv2.GaussianBlur(b, (0, 0), s * e) * p
    x = l * ex; x = np.clip((x * (2.51 * x + 0.03)) / (x * (2.43 * x + 0.59) + 0.14), 0, 1) ** (1 / 2.2)
    # pinceau : deux tailles, la grosse où l'image est calme
    a, g = kuwahara(x, max(int(7 * e), 2)), kuwahara(x, max(int(3 * e), 2))
    dt = np.abs(x.mean(2) - cv2.GaussianBlur(x.mean(2), (0, 0), 4 * e)); dt = np.clip(cv2.GaussianBlur(dt, (0, 0), 5 * e) * 14, 0, 1)[..., None]; x = a * (1 - dt) + g * dt
    # étalonnage
    y = x.mean(2, keepdims=True); x = y + (x - y) * sa; x = np.clip((x - 0.5) * co + 0.47, 0, 1); x = np.array(om) * (1 - x) ** 2 * 0.8 + x * (np.array(lu) * y + (1 - y))
    # traces de brosse et toile
    g = np.random.default_rng(3).random((h, w)).astype(np.float32); ang = nuage(h, w, 4, 5) * np.pi; tr = 0
    for i in range(4):
        q = int(15 * e) | 1; ker = cv2.warpAffine(np.pad(np.ones((1, q), np.float32), ((q // 2, q // 2), (0, 0))), cv2.getRotationMatrix2D((q // 2, q // 2), i * 45, 1), (q, q)); ker /= ker.sum()
        tr = tr + cv2.filter2D(g, -1, ker) * np.maximum(np.cos(2 * (ang - i * np.pi / 4)), 0)
    tr = (tr - tr.mean()) / tr.std(); x = x * (1 + tr[..., None] * 0.035) + (np.random.default_rng(1).random((h, w, 1)) - 0.5) * 0.02
    v = np.hypot((np.linspace(-1, 1, w)[None]), (np.linspace(-1, 1, h)[:, None])); x = x * (1 - 0.42 * np.clip(v - 0.5, 0, 1) ** 1.5)[..., None]
    if w >= 1600: x = cv2.resize(x.astype(np.float32), (1920, 1080), interpolation=cv2.INTER_LANCZOS4)
    cv2.imwrite(os.path.join(dst, nom + ".jpg"), (np.clip(x, 0, 1) * 255).astype(np.uint8)[..., ::-1], [1, 90])
    # relief : l'inverse de la distance, élargi (les bords proches débordent) puis adouci
    p = np.percentile(z[~ciel], 2) if (~ciel).any() else 1; r = np.where(ciel, 0, np.clip(p / np.maximum(z, 1e-3), 0, 1)) ** 0.6
    r = cv2.resize(r.astype(np.float32), (480, 270), interpolation=cv2.INTER_AREA); r = cv2.GaussianBlur(grey_dilation(r, size=(7, 7)), (0, 0), 3.0)
    cv2.imwrite(os.path.join(dst, nom + "_p.jpg"), (np.clip(r, 0, 1) * 255).astype(np.uint8), [1, 92])

if __name__ == "__main__":
    os.makedirs(sys.argv[2], exist_ok=True)
    for n in sys.argv[3:] or R: peindre(sys.argv[1], sys.argv[2], n); print(n, flush=True)
