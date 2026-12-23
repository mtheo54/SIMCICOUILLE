# Planche des tableaux bruts : python voir.py DOSSIER sortie.jpg nom…
import sys, numpy as np, OpenEXR, cv2
def lire(f):
    c = {k: v.pixels for p in OpenEXR.File(f, separate_channels=False).parts for k, v in p.channels.items()}
    return [v for k, v in c.items() if "Combined" in k][0][..., :3], [v for k, v in c.items() if "Depth" in k][0]
def ecran(l, e=1.0):                                  # courbe filmique simple
    x = np.maximum(l * e, 0); return np.clip((x * (2.51 * x + 0.03)) / (x * (2.43 * x + 0.59) + 0.14), 0, 1) ** (1 / 2.2)
if __name__ == "__main__":
    n = sys.argv[3:]; W = np.zeros((-(-len(n) // 3) * 270, 1440, 3), np.uint8)
    for i, x in enumerate(n):
        l, z = lire("%s/%s.exr" % (sys.argv[1], x)); W[i // 3 * 270:i // 3 * 270 + 270, i % 3 * 480:i % 3 * 480 + 480] = cv2.resize((ecran(l) * 255).astype(np.uint8), (480, 270))[..., ::-1]
    cv2.imwrite(sys.argv[2], W, [1, 90])
