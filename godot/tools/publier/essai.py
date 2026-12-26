"""Essaie le téléchargeur contre un faux serveur : reprise, coupures, fichier abîmé, mise à jour, jeu ouvert, serveur absent.

    python tools/publier/telechargeur.py <travail>/essais essai
    python tools/publier/essai.py <travail>/essais [<travail>/envoi]      le deuxième dossier : essaie aussi avec le vrai jeu
"""
import hashlib, http.server, io, json, os, re, shutil, struct, subprocess, sys, tempfile, threading, time, traceback, zipfile
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from morceaux import decouper

E = Path(sys.argv[1]).resolve()
EXE = str(E / "essai-telechargeur.exe")
BASE = Path(tempfile.mkdtemp(prefix="passe-", dir=E))
etat = {"coupe": 0, "zip": b"", "fiche": {}, "plages": [], "absent": False, "lent": False, "module": b"", "contenu": b"", "brut": b"", "recu": 0}


class S(http.server.BaseHTTPRequestHandler):
    def log_message(self, *a): pass
    def do_GET(self):
        if etat["absent"]:
            self.send_error(404); return
        if self.path == "/version.json":
            d = json.dumps(etat["fiche"]).encode(); self.send_response(200); self.send_header("Content-Length", str(len(d))); self.end_headers(); self.wfile.write(d); return
        if self.path == "/contenu.json":
            d = etat["contenu"]; self.send_response(200); self.send_header("Content-Length", str(len(d))); self.end_headers(); self.wfile.write(d); return
        if self.path == "/brut.bin":
            m = re.match(r"bytes=(\d+)-(\d+)", self.headers["Range"]); d = etat["brut"][int(m[1]):int(m[2]) + 1]; self.send_response(206); self.send_header("Content-Length", str(len(d))); self.end_headers()
            if etat["coupe"] > 0 and len(d) > 1000: etat["coupe"] -= 1; d = d[:len(d) // 2]; self.close_connection = True
            etat["recu"] += len(d); self.wfile.write(d); return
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
    with zipfile.ZipFile(m, "w") as z: z.writestr(zipfile.ZipInfo("addons/godotsteam/win64/steam_api64.dll"), b"valve")      # heure fixe : le même module a toujours la même empreinte
    etat["module"] = m.getvalue()
    etat["fiche"] = {"steam_url": "http://127.0.0.1:8765/module.zip", "steam_taille": len(etat["module"]), "steam_sha256": hashlib.sha256(etat["module"]).hexdigest(), "steam_dll": hashlib.sha256(b"valve").hexdigest(), "version": version, "fichier": "Onirique-windows.zip", "taille": len(etat["zip"]), "sha256": hashlib.sha256(etat["zip"]).hexdigest(), "installe": 60 << 20}


def pck(l):
    """Un vrai .pck de Godot en miniature : l'en-tête, les fichiers, l'index"""
    corps, index = b"", struct.pack("<I", len(l))
    for nom, d in sorted(l.items()):
        n = nom.encode() + b"\0" * (-len(nom) % 4); index += struct.pack("<I", len(n)) + n + struct.pack("<QQ", len(corps), len(d)) + hashlib.md5(d).digest() + b"\0" * 4
        corps += d + b"\0" * (-len(d) % 16)
    return struct.pack("<4s5IQQ", b"GDPC", 4, 4, 8, 0, 2, 112, 112 + len(corps)) + b"\0" * 72 + corps + index


def complet(version, l, lanceur=b""):
    """Une version publiée au complet : le zip, la liste des morceaux et le gros fichier où les prendre"""
    s = BASE / ("sortie-" + version); s.mkdir()
    (s / "onirique.exe").write_bytes(b"MZ" + version.encode()); (s / "onirique.pck").write_bytes(pck(l)); (s / "version.txt").write_text(version)
    if lanceur: (s / "lanceur.exe").write_bytes(lanceur)
    h = decouper(s, s / "contenu.json", BASE / "brut.bin"); etat["contenu"] = (s / "contenu.json").read_bytes(); etat["brut"] = (BASE / "brut.bin").read_bytes(); etat["recu"] = 0; etat["plages"] = []
    p = BASE / "p.zip"
    with zipfile.ZipFile(p, "w") as z:
        for x in s.iterdir(): z.write(x, x.name)
    etat["zip"] = p.read_bytes()
    etat["fiche"].update({"version": version, "fichier": "Onirique-windows.zip", "taille": len(etat["zip"]), "sha256": hashlib.sha256(etat["zip"]).hexdigest(), "installe": sum(x.stat().st_size for x in s.iterdir()), "contenu": "contenu.json", "contenu_sha256": h, "brut": "brut.bin"})
    return s


def pareil(a, b):
    f = lambda d: {x.name: hashlib.sha256(x.read_bytes()).hexdigest() for x in d.iterdir() if x.name != "steam_api64.dll"}
    return f(a) == f(b)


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
# les mises à jour par morceaux
paquet("0.1.7"); l = {"f%03d" % i: os.urandom(200000 + i * 7) for i in range(200)}; s = complet("0.1.8", l); r, t = lance(d); v("depuis une version sans liste : tout le zip", r == 0 and "fini : 0.1.8" in t and etat["recu"] == 0 and pareil(s, d / "jeu"), t)
l["f050"] = os.urandom(300000); l["f0505"] = os.urandom(5000); del l["f120"]; b = bytearray(l["f150"]); b[100000] ^= 255; l["f150"] = bytes(b); s = complet("0.1.9", l); r, t = lance(d)
v("mise à jour par morceaux (%d Ko au lieu de %d Mo)" % (etat["recu"] // 1000, len(etat["zip"]) // 1000000), r == 0 and "fini : 0.1.9" in t and etat["recu"] < 600000 and not etat["plages"] and pareil(s, d / "jeu"), t)
v("le module Steam a suivi, rien ne traîne", S_DLL.exists() and sorted(x.name for x in d.iterdir()) == ["jeu"], str(list(d.iterdir())))
for i in range(60, 90): l["f%03d" % i] = os.urandom(200000)
s = complet("0.1.10", l); etat["coupe"] = 3; r, t = lance(d); v("trois coupures : il reprend où il en était", r == 0 and "nouvel essai" in t and etat["recu"] < 7e6 and not etat["plages"] and pareil(s, d / "jeu"), t + str(etat["recu"]))
l["f001"] = os.urandom(9000); s = complet("0.1.11", l); p = d / "jeu" / "onirique.pck"; b = bytearray(p.read_bytes()); b[len(b) // 2] ^= 255; p.write_bytes(b); r, t = lance(d); v("jeu abîmé chez le joueur : il reprend tout et répare", r == 0 and etat["plages"] == [0] and pareil(s, d / "jeu"), t)
l["f002"] = os.urandom(9000); s = complet("0.1.12", l); etat["brut"] = os.urandom(len(etat["brut"])); r, t = lance(d); v("morceaux abîmés à l'envoi : il reprend tout", r == 0 and etat["plages"] == [0] and pareil(s, d / "jeu"), t)
l["f003"] = os.urandom(9000); s = complet("0.1.13", l); etat["fiche"]["contenu_sha256"] = "0" * 64; r, t = lance(d); v("liste falsifiée : refusée, il reprend tout", r == 0 and etat["recu"] == 0 and pareil(s, d / "jeu"), t)
s = complet("0.1.14", {"g%03d" % i: os.urandom(200000) for i in range(200)}); r, t = lance(d); v("presque tout a changé : il prend le zip", r == 0 and etat["recu"] == 0 and pareil(s, d / "jeu"), t)
l = {"a": os.urandom(400000)}; s = complet("0.1.15", l); lance(d); l["b"] = os.urandom(400000); s = complet("0.1.16", l); f = open(d / "jeu" / "onirique.pck", "rb"); r, t = lance(d); f.close(); n = etat["recu"]
r2, t2 = lance(d); v("jeu ouvert pendant la mise à jour : message clair, puis rien à retélécharger", r == 1 and "ferme-le" in t and r2 == 0 and etat["recu"] == n and pareil(s, d / "jeu"), t + t2)
# le launcher se remplace lui-même
O = d / "Onirique.exe"; O.write_bytes(b"MZ tout premier"); s = complet("0.1.17", l, Path(EXE).read_bytes()); r, t = lance(d); r, t = lance(d, "renouveler"); time.sleep(2)
v("un launcher plus récent prend la place de l'ancien et démarre", "relève True" in t and O.read_bytes() == Path(EXE).read_bytes() and (d / "suite.txt").exists(), t); r, t = lance(d, "renouveler"); v("à jour, il ne se relance pas en boucle", "relève False" in t, t)
# le jeu déplacé sur un autre disque : il le trouve tout seul
def pose(x):
    (x / "jeu").mkdir(parents=True)
    for n in ("onirique.exe", "onirique.pck", "version.txt"): (x / "jeu" / n).write_bytes(b"0.1.1")
    return x
T = BASE / "disques"; ail = T / "telechargements"; nor = T / "C" / "habituel"; c_, d_ = T / "C", T / "D"; ail.mkdir(parents=True); c_.mkdir(); d_.mkdir()
trouve = lambda ou=ail: lance(d, "trouver", str(ou), str(nor), str(c_), str(d_))[1]
v("jeu nulle part : sa place habituelle", trouve() == str(nor), trouve()); pose(nor); v("jeu à sa place habituelle", trouve() == str(nor), trouve())
(d_ / "Onirique" / "jeu-installe" / "jeu").mkdir(parents=True); v("un dossier vide du même nom ne le trompe pas", trouve() == str(nor), trouve()); shutil.rmtree(d_ / "Onirique")
a = pose(d_ / "Onirique"); v("jeu dans D:/Onirique", trouve() == str(a), trouve()); b = pose(a / "jeu-installe"); v("jeu dans D:/Onirique/jeu-installe", trouve() == str(b), trouve())
o = pose(T / "ailleurs"); v("launcher à côté du jeu, n'importe où", trouve(o) == str(o), trouve(o))
v("ouvert par l'ancien chemin : il va au vrai", trouve(nor) == str(b), trouve(nor))
if len(sys.argv) > 2:
    etat["zip"] = Path(sys.argv[2], "Onirique-windows.zip").read_bytes(); etat["fiche"] = json.loads(Path(sys.argv[2], "version.json").read_text(encoding="utf-8")); etat["contenu"] = Path(sys.argv[2], "contenu.json").read_bytes(); etat["brut"] = b""; g = BASE / "vrai"; etat["plages"] = []; etat["lent"] = True
    r, t = lance(g, "0.3"); part = [x.stat().st_size for x in g.glob("*.part")]; v("vrai jeu : arrêté en route, il garde le début", r == 1 and bool(part) and part[0] > 1e8, t)
    r, t = lance(g); v("vrai jeu : il reprend et s'installe", r == 0 and part[0] in etat["plages"] and (g / "jeu" / "onirique.pck").exists() and "steam True" in t and (g / "jeu" / "steam_api64.dll").stat().st_size > 1e5, t); print(t)
print("dossier", BASE); print("faux :", faux)
sys.exit(faux > 0)
