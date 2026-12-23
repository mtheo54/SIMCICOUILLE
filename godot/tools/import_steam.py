"""Installe le module GodotSteam (jeu en ligne entre amis par Steam) à partir de son archive officielle.

Le module est libre (MIT), mais il est livré avec steam_api64.dll, un fichier de Valve qui n'est pas libre : rien de tout cela
n'est dans le dépôt Git (godot/addons/godotsteam/ est ignoré). Chacun l'installe depuis l'archive :

    https://codeberg.org/godotsteam/godotsteam/releases/tag/v4.24-gde   (godotsteam-4.24-gdextension-plugin-4.4.zip)
    python godot/tools/import_steam.py "D:/chemin/vers/godotsteam-4.24-gdextension-plugin-4.4.zip"

Sans ce module, le jeu tourne normalement : on peut encore jouer à plusieurs par adresse IP.
"""
import hashlib, sys, zipfile
from pathlib import Path

ICI = Path(__file__).resolve().parent.parent / "addons" / "godotsteam"
EMPREINTE = "d4358888959a03f4df0c71aafbcdca8f34b8cb9d4522aa5c8454f0e9e3debbf7"      # version 4.24, la seule essayée
D = "libgodotsteam.windows.template_%s.x86_64.dll"
EXTENSION = """[configuration]
entry_symbol = "godotsteam_init"
compatibility_minimum = "4.4"

[libraries]
windows.debug.x86_64 = "res://addons/godotsteam/win64/%s"
windows.release.x86_64 = "res://addons/godotsteam/win64/%s"

[dependencies]
windows.x86_64 = { "res://addons/godotsteam/win64/steam_api64.dll": "" }
""" % (D % "debug", D % "release")

octets = Path(sys.argv[1]).read_bytes()
if hashlib.sha256(octets).hexdigest() != EMPREINTE:
    sys.exit("Ce n'est pas l'archive attendue (GodotSteam 4.24) : rien n'a été installé.")
with zipfile.ZipFile(sys.argv[1]) as z:
    (ICI / "win64").mkdir(parents=True, exist_ok=True)
    for f in (D % "debug", D % "release", "steam_api64.dll"):
        (ICI / "win64" / f).write_bytes(z.read("addons/godotsteam/win64/" + f))
    (ICI / "license.md").write_bytes(z.read("addons/godotsteam/license.md"))
(ICI / "godotsteam.gdextension").write_text(EXTENSION, encoding="utf-8")
print("GodotSteam installé dans", ICI)
