"""Fabrique le jeu à distribuer (Windows 64 bits) : onirique.exe, le launcher, le zip, les morceaux des mises à jour et version.json, que lit le launcher.

    python tools/publier/publier.py D:/dossier/de/travail

Il faut Godot 4.8 (variable GODOT) et, dans <travail>/modeles, windows_release_x86_64.exe tiré des modèles d'export officiels et
godotsteam.zip, l'archive officielle du module Steam (adresse et empreinte dans tools/import_steam.py).
Seuls les fichiers ENREGISTRÉS dans Git partent dans le jeu, plus le module GodotSteam (libre, MIT). Ni les sons Cymatics, ni
steam_api64.dll (à Valve, non libre) : le téléchargeur prend ce dernier dans l'archive officielle, chez chaque joueur. Le projet lui-même n'est jamais modifié : on travaille sur une copie.
"""
import hashlib, io, json, os, re, shutil, subprocess, sys, tarfile, zipfile
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from morceaux import decouper

sys.stdout.reconfigure(encoding="utf-8")

GODOT = os.environ.get("GODOT", "godot")
PROJET = Path(__file__).resolve().parents[2]
TRAVAIL = Path(sys.argv[1]).resolve()
COPIE, SORTIE, ENVOI = TRAVAIL / "projet", TRAVAIL / "Onirique", TRAVAIL / "envoi"
STEAM_ZIP = TRAVAIL / "modeles" / "godotsteam.zip"
STEAM_URL = "https://codeberg.org/godotsteam/godotsteam/releases/download/v4.24-gde/godotsteam-4.24-gdextension-plugin-4.4.zip"
DLL = "steam_api64.dll"
INUTILES = ["tools", "README.md", ".gitignore"]


def git(*a):
    return subprocess.run(["git", "-C", str(PROJET), *a], check=True, capture_output=True).stdout


def godot(*a):
    r = subprocess.run([GODOT, "--headless", "--path", str(COPIE), *a], capture_output=True, text=True, encoding="utf-8", errors="replace")
    (TRAVAIL / "journal.txt").write_text(r.stdout + r.stderr, encoding="utf-8")
    graves = [l for l in (r.stdout + r.stderr).splitlines() if re.search(r"Parse Error|SHADER ERROR|Failed to load script|export.*(fail|error)", l, re.I)]
    if r.returncode or graves:
        sys.exit("Godot a échoué (%s), voir %s\n%s" % (r.returncode, TRAVAIL / "journal.txt", "\n".join(graves[:10])))


def copier():
    """La copie du projet, d'après le dernier enregistrement Git ; le cache d'import est repris, il est long à refaire."""
    if git("status", "--porcelain", "--", str(PROJET)).strip():
        sys.exit("Il reste des changements non enregistrés dans godot/ : les enregistrer d'abord.")
    garde = COPIE / ".godot"
    for x in (COPIE.iterdir() if COPIE.exists() else []):
        if x != garde:
            shutil.rmtree(x) if x.is_dir() else x.unlink()
    COPIE.mkdir(parents=True, exist_ok=True)
    haut = Path(git("rev-parse", "--show-toplevel").decode().strip())
    with tarfile.open(fileobj=io.BytesIO(subprocess.run(["git", "-C", str(haut), "archive", "HEAD:godot"], check=True, capture_output=True).stdout)) as t:
        t.extractall(COPIE, filter="data")
    subprocess.run([sys.executable, str(COPIE / "tools" / "import_steam.py"), str(STEAM_ZIP)], check=True)      # vérifie l'empreinte
    for x in INUTILES:
        x = COPIE / x
        shutil.rmtree(x) if x.is_dir() else x.unlink(missing_ok=True)
    if not garde.exists() and (PROJET / ".godot" / "imported").exists():
        shutil.copytree(PROJET / ".godot" / "imported", garde / "imported", ignore=lambda d, n: [x for x in n if x.startswith("plan_")])


def regler(version):
    p = COPIE / "project.godot"
    s = p.read_text(encoding="utf-8")
    s = s.replace('config/name="Simcicouille"', 'config/name="Onirique"\nconfig/version="%s"\nconfig/icon="res://icone.png"\nboot_splash/show_image=false\nboot_splash/bg_color=Color(0.03, 0.02, 0.07, 1)' % version)
    assert "Onirique" in s
    p.write_text(s, encoding="utf-8", newline="\n")
    ici = Path(__file__).resolve().parent
    shutil.copy(ici / "icone.png", COPIE / "icone.png")
    shutil.copy(ici / "onirique.ico", COPIE / "onirique.ico")
    o = {"custom_template/release": str(TRAVAIL / "modeles" / "windows_release_x86_64.exe").replace("\\", "/"), "debug/export_console_wrapper": 0,
         "binary_format/embed_pck": False, "binary_format/architecture": "x86_64", "texture_format/s3tc_bptc": True, "texture_format/etc2_astc": False,
         "application/modify_resources": True, "application/icon": "res://onirique.ico", "application/file_version": version + ".0", "application/product_version": version + ".0",
         "application/product_name": "Onirique", "application/file_description": "Onirique", "application/company_name": "FC Onirique", "codesign/enable": False}
    v = lambda x: json.dumps(x, ensure_ascii=False)
    (COPIE / "export_presets.cfg").write_text("""[preset.0]

name="Windows"
platform="Windows Desktop"
runnable=true
export_filter="all_resources"
include_filter="*.json,*.txt,LICENSE.md"
exclude_filter="*.blend"
export_path=""
script_export_mode=2

[preset.0.options]

""" + "\n".join("%s=%s" % (k, v(x)) for k, x in o.items()) + "\n", encoding="utf-8", newline="\n")


def licences():
    t = ["ONIRIQUE\n========\n\nFait avec Godot Engine (licence MIT) : https://godotengine.org/license\n",
         "Modèles, textures et animations libres : Quaternius, Poly Haven, ambientCG, mint.gg, FabinhoSC (CC0).",
         "Polices : Barlow Condensed, Cinzel, Cormorant Garamond, Zen Kaku Gothic New, Yuji Syuku (SIL Open Font License 1.1).",
         "Voix de l'introduction : fabriquée avec Qwen3-TTS (Apache 2.0).\n"]
    for f in git("ls-files", "--full-name", ".").decode().splitlines():
        if re.search(r"(LICEN[SC]E|OFL)[^/]*\.(txt|md)$", f) and "/tools/" not in f:
            t.append("\n%s\n%s\n\n%s" % (f, "-" * len(f), (PROJET.parent / f).read_text(encoding="utf-8", errors="replace").strip()))
    t.append("\nGodotSteam\n----------\n\n" + (COPIE / "addons/godotsteam/license.md").read_text(encoding="utf-8").strip())
    t.append("\nsteam_api64.dll, posé par le téléchargeur, appartient à Valve Corporation.")
    return "\n".join(t) + "\n"


def nouveautes():
    """Les lignes de « Nouveau dans cette version » (NOTES.md) : le launcher les affiche"""
    s = (Path(__file__).resolve().parent / "NOTES.md").read_text(encoding="utf-8").split("\n## ")[0]
    return [re.sub(r"[*`]", "", l[2:].strip()) for l in s.splitlines() if l.startswith("- ")]


def main():
    version = "0.1.%s" % git("rev-list", "--count", "HEAD").decode().strip()
    print("Onirique", version, flush=True)
    copier()
    regler(version)
    print("import…", flush=True)
    if not (COPIE / ".godot" / "imported").exists():      # projet tout neuf : le premier passage découvre les modules, le second est le bon
        subprocess.run([GODOT, "--headless", "--path", str(COPIE), "--import"], capture_output=True)
    godot("--import")
    shutil.rmtree(SORTIE, ignore_errors=True)
    SORTIE.mkdir(parents=True)
    print("export…", flush=True)
    godot("--export-release", "Windows", str(SORTIE / "onirique.exe"))
    empreinte_dll = hashlib.sha256((SORTIE / DLL).read_bytes()).hexdigest()
    (SORTIE / DLL).unlink()
    interdits = [p for p in SORTIE.rglob("*") if re.search("steam_api|cymatics", p.name, re.I)]
    if interdits or not (SORTIE / "onirique.pck").exists() or not list(SORTIE.glob("libgodotsteam*release*.dll")):
        sys.exit("export incomplet ou fichier interdit : %s" % interdits)
    (SORTIE / "LICENCES.txt").write_text(licences(), encoding="utf-8")
    (SORTIE / "version.txt").write_text(version, encoding="utf-8")
    ENVOI.mkdir(exist_ok=True)
    subprocess.run([sys.executable, str(Path(__file__).resolve().parent / "telechargeur.py"), str(ENVOI), "version=" + version], check=True)
    shutil.copy(ENVOI / "Onirique-Telechargeur.exe", SORTIE / "lanceur.exe")
    print("morceaux…", flush=True)
    empreinte_contenu = decouper(SORTIE, SORTIE / "contenu.json", ENVOI / "Onirique-contenu.bin")
    shutil.copy(SORTIE / "contenu.json", ENVOI / "contenu.json")
    print("zip…", flush=True)
    z = ENVOI / "Onirique-windows.zip"
    with zipfile.ZipFile(z, "w", zipfile.ZIP_DEFLATED, compresslevel=6) as a:
        for p in sorted(SORTIE.rglob("*")):
            if p.is_file():
                a.write(p, p.relative_to(SORTIE).as_posix())
    h = hashlib.sha256()
    with z.open("rb") as f:
        while b := f.read(1 << 22):
            h.update(b)
    d = {"version": version, "fichier": z.name, "taille": z.stat().st_size, "sha256": h.hexdigest(), "installe": sum(p.stat().st_size for p in SORTIE.rglob("*") if p.is_file()),
         "steam_url": STEAM_URL, "steam_taille": STEAM_ZIP.stat().st_size, "steam_sha256": hashlib.sha256(STEAM_ZIP.read_bytes()).hexdigest(), "steam_dll": empreinte_dll,
         "contenu": "contenu.json", "contenu_sha256": empreinte_contenu, "brut": "Onirique-contenu.bin", "nouveautes": nouveautes()}
    (ENVOI / "version.json").write_text(json.dumps(d, indent=1), encoding="utf-8")
    print(json.dumps(d, indent=1))


main()
