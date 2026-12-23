#!/usr/bin/env python3
"""Monte côte à côte ce qu'ont vu les deux joueurs : python ligne_film.py DOSSIER SORTIE.mp4 (DOSSIER = --dos de ligne_film)"""
import glob, os, subprocess, sys, tempfile
d, sortie = sys.argv[1:3]; l = []
for r in ("hote", "invite"): l.append(sorted((float(os.path.basename(p)[:-4]), p.replace("\\", "/")) for p in glob.glob(d + "/%s/*.jpg" % r)))
a, b = max(x[0][0] for x in l), min(x[-1][0] for x in l); ent = []; t = tempfile.mkdtemp()
for i, x in enumerate(l):
    k = 0; f = open(t + "/%d.txt" % i, "w")
    for n in range(int((b - a) * 30)):
        while k + 1 < len(x) and x[k + 1][0] <= a + n / 30: k += 1
        f.write("file '%s'\nduration 0.033333\n" % x[k][1])
    f.close(); ent += ["-f", "concat", "-safe", "0", "-i", t + "/%d.txt" % i]
subprocess.run(["ffmpeg", "-y", "-loglevel", "error", *ent, "-filter_complex", "[0][1]hstack,fps=30", "-c:v", "libx264", "-crf", "22", "-pix_fmt", "yuv420p", "-movflags", "+faststart", sortie], check=True)
print("%.1f s" % (b - a))
