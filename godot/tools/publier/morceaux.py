"""Découpe le jeu en petits morceaux reconnaissables : le launcher ne télécharge que ceux qui ont changé.

`decouper` écrit contenu.json (pour chaque fichier : sa taille, son empreinte, ses segments et l'empreinte de chaque morceau) et, si on le
demande, tous les fichiers bout à bout dans un seul gros fichier, où le launcher va chercher des plages. Les segments suivent les fichiers rangés dans le .pck : une image
ajoutée au milieu décale les suivantes, sans que leurs morceaux changent.
"""
import base64, hashlib, json, struct
from pathlib import Path

BLOC, CLE = 16384, 10


def segments(p: Path):
    """Où couper : au début et à la fin de chaque fichier rangé dans un .pck de Godot, sinon d'un seul tenant."""
    taille = p.stat().st_size
    if p.suffix != ".pck":
        return [taille]
    try:
        with p.open("rb") as f:
            magie, forme = struct.unpack("<4sI", f.read(8))
            if magie != b"GDPC" or forme < 3:
                return [taille]
            f.seek(20)
            drapeaux, base, index = struct.unpack("<IQQ", f.read(20))
            f.seek(index)
            coupes = {0, index, taille}
            for _ in range(struct.unpack("<I", f.read(4))[0]):
                f.seek(struct.unpack("<I", f.read(4))[0], 1)
                o, t = struct.unpack("<QQ", f.read(16))
                f.seek(20, 1)
                o += base if drapeaux & 2 else 0
                coupes |= {o, o + t}
    except (struct.error, OSError):
        return [taille]
    c = sorted(x for x in coupes if 0 <= x <= taille)
    return [b - a for a, b in zip(c, c[1:])]


def decouper(dossier: Path, contenu: Path, brut: Path | None = None):
    l, suite = [], brut.open("wb") if brut else None
    for p in sorted(x for x in dossier.rglob("*") if x.is_file() and x != contenu):
        s, tout, cles = segments(p), hashlib.sha256(), bytearray()
        with p.open("rb") as f:
            for n in s:
                while n > 0:
                    b = f.read(min(BLOC, n))
                    n -= len(b)
                    tout.update(b)
                    cles += hashlib.sha256(b).digest()[:CLE]
                    if suite:
                        suite.write(b)
        l.append({"nom": p.relative_to(dossier).as_posix(), "taille": p.stat().st_size, "sha256": tout.hexdigest(), "segments": s, "cles": base64.b64encode(cles).decode()})
    if suite:
        suite.close()
    contenu.write_text(json.dumps({"bloc": BLOC, "fichiers": l}, separators=(",", ":")), encoding="utf-8")
    return hashlib.sha256(contenu.read_bytes()).hexdigest()
