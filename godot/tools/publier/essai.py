"""Essaie le téléchargeur contre un faux serveur : reprise, coupures, fichier abîmé, mise à jour, jeu ouvert, serveur absent.

    python tools/publier/telechargeur.py <travail>/essais essai
    python tools/publier/essai.py <travail>/essais [<travail>/envoi]      le deuxième dossier : essaie aussi avec le vrai jeu
"""
import hashlib, http.server, io, json, os, re, shutil, subprocess, sys, tempfile, threading, time, traceback, zipfile
from pathlib import Path

E = Path(sys.argv[1]).resolve()
EXE = str(E / "essai-telechargeur.exe")
BASE = Path(tempfile.mkdtemp(prefix="passe-", dir=E))
etat = {"coupe": 0, "zip": b"", "fiche": {}, "plages": [], "absent": False, "lent": False, "module": b""}


class S(http.server.BaseHTTPRequestHandler):
    def log_message(self, *a): pass
    def do_GET(self):
        if etat["absent"]:
            self.send_error(404); return
        if self.path == "/version.json":
            d = json.dumps(etat["fiche"]).encode(); self.send_response(200); self.send_header("Content-Length", str(len(d))); self.end_headers(); self.wfile.write(d); return
        z = etat["module"] if self.path == "/module.zip" else etat["zip"]; m = re.match(r"bytes=(\d+)-", self.headers.get("Range", "")); a = int(m[1]) if m else 0
        etat["plages"].append(a)
        self.send_response(206 if m else 200)
        if m: self.send_header("Content-Range", "bytes %d-%d/%d" % (a, len(z) - 1, len(z)))
        self.send_header("Content-Length", str(len(z) - a)); self.end_headers()
        fin = len(z)
        if etat["coupe"] > 0:
            etat["coupe"] -= 1; fin = min(len(z), a + len(z) // 4)
        try:
            for i in range(a, fin, 1 << 20):
                self.wfile.write(z[i:min(i + (1 << 20), fin)])
                if etat["lent"]: time.sleep(0.002)      # laisse à l'essai le temps d'arrêter en route, même sur une machine très rapide
        except OSError: pass
        self.close_connection = True


def paquet(version, piege=False):
    p = BASE / "p.zip"
    with zipfile.ZipFile(p, "w") as z:
        z.writestr("../dehors.txt" if piege else "onirique.exe", b"MZ" + version.encode()); z.writestr("onirique.pck", os.urandom(60 << 20)); z.writestr("version.txt", version)
    etat["zip"] = p.read_bytes()
    m = io.BytesIO()
    with zipfile.ZipFile(m, "w") as z: z.writestr("addons/godotsteam/win64/steam_api64.dll", b"valve")
    etat["module"] = m.getvalue()
    etat["fiche"] = {"steam_url": "http://127.0.0.1:8765/module.zip", "steam_taille": len(etat["module"]), "steam_sha256": hashlib.sha256(etat["module"]).hexdigest(), "steam_dll": hashlib.sha256(b"valve").hexdigest(), "version": version, "fichier": "Onirique-windows.zip", "taille": len(etat["zip"]), "sha256": hashlib.sha256(etat["zip"]).hexdigest(), "installe": 60 << 20}


def lance(d, *a):
    r = subprocess.run([EXE, str(d), *a], timeout=100).returncode
    t = (d / "essai.txt").read_text(encoding="utf-8"); (d / "essai.txt").unlink(); return r, t


def annonce(m):
    if os.environ.get("GITHUB_ACTIONS"): print("::error::" + m.strip().replace("%", "%25").replace("\r", "").replace("\n", "%0A"), flush=True)


def plante(*e):
    m = "".join(traceback.format_exception(*e)); print(m); annonce(m + "place libre : %d Mo" % (shutil.disk_usage(E).free >> 20))


sys.excepthook = plante


def v(nom, ok, t=""):
    print("OK  " if ok else "FAUX", nom, "" if ok else "\n" + t); global faux; faux += not ok
    if not ok: annonce(nom + " : " + t)


faux = 0
srv = http.server.ThreadingHTTPServer(("127.0.0.1", 8765), S); threading.Thread(target=srv.serve_forever, daemon=True).start()
d = BASE / "Dossier à moi"
paquet("0.1.1"); r, t = lance(d); v("première installation, dossier avec espace et accent", r == 0 and "fini : 0.1.1" in t, t)
S_DLL = d / "jeu" / "steam_api64.dll"
v("le module Steam est posé", S_DLL.read_bytes() == b"valve" and "steam True" in t, t)
v("plus de fichier temporaire", sorted(x.name for x in d.iterdir()) == ["jeu"], str(list(d.iterdir())))
(d / "jeu" / "onirique.exe").write_bytes(b"ancien")
paquet("0.1.2"); etat["coupe"] = 3; etat["plages"] = []; r, t = lance(d); v("mise à jour malgré trois coupures", r == 0 and "fini : 0.1.2" in t and S_DLL.exists() and len(etat["plages"]) == 4 and etat["plages"][1] > 0, t + str(etat["plages"]))
v("le nouveau remplace l'ancien", (d / "jeu" / "onirique.exe").read_bytes() == b"MZ0.1.2" and not (d / "jeu-ancien").exists())
bon = dict(etat["fiche"]); paquet("0.1.3"); etat["fiche"]["sha256"] = bon["sha256"]; r, t = lance(d); v("un fichier abîmé est refusé, l'ancien jeu reste", r == 1 and "abîmé" in t and (d / "jeu" / "version.txt").read_text() == "0.1.2" and not list(d.glob("*.part")), t)
paquet("0.1.4", True); r, t = lance(d); v("une archive piégée est refusée", r == 1 and "anormale" in t and not (d / "dehors.txt").exists(), t)
paquet("0.1.5")
f = open(d / "jeu" / "onirique.pck", "rb"); r, t = lance(d); f.close(); v("jeu ouvert : message clair, rien de cassé", r == 1 and "ferme-le" in t and (d / "jeu" / "version.txt").read_text() == "0.1.2", t)
n = len(etat["plages"]); r, t = lance(d); v("jeu fermé : il s'installe sans retélécharger", r == 0 and "fini : 0.1.5" in t and len(etat["plages"]) == n, t)
etat["fiche"]["fichier"] = "../../x.zip"; r, t = lance(d); v("un nom de fichier louche est refusé", r == 1 and "illisible" in t, t)
paquet("0.1.6"); etat["fiche"]["installe"] = 10 ** 15; r, t = lance(d); v("disque plein : il le dit avant de commencer", r == 1 and "place" in t, t)
etat["absent"] = True; r, t = lance(d); v("serveur absent : pas de plantage", r == 1, t); etat["absent"] = False
paquet("0.1.7"); S_DLL.unlink(); etat["module"] = b"x" * len(etat["module"]); r, t = lance(d); v("module Steam abîmé : refusé, mais le jeu s'installe", r == 0 and "steam False" in t and "fini : 0.1.7" in t and not S_DLL.exists(), t)
b = dict(etat["fiche"]); paquet("0.1.7"); etat["fiche"] = b; r, t = lance(d, "steam"); v("il est rattrapé au lancement suivant", r == 0 and "manque True, posé True" in t and S_DLL.exists(), t)
if len(sys.argv) > 2:
    etat["zip"] = Path(sys.argv[2], "Onirique-windows.zip").read_bytes(); etat["fiche"] = json.loads(Path(sys.argv[2], "version.json").read_text()); g = BASE / "vrai"; etat["plages"] = []; etat["lent"] = True
    r, t = lance(g, "0.3"); part = [x.stat().st_size for x in g.glob("*.part")]; v("vrai jeu : arrêté en route, il garde le début", r == 1 and bool(part) and part[0] > 1e8, t)
    r, t = lance(g); v("vrai jeu : il reprend et s'installe", r == 0 and part[0] in etat["plages"] and (g / "jeu" / "onirique.pck").exists() and "steam True" in t and (g / "jeu" / "steam_api64.dll").stat().st_size > 1e5, t); print(t)
print("dossier", BASE); print("faux :", faux)
sys.exit(faux > 0)
