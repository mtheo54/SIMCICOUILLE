"""Copie les sons utilisés par le jeu depuis le pack « Cymatics - Ultimate Percussion Vol 1 ».

Le pack est sous licence Cymatics : ses fichiers ne sont pas redistribuables tels quels, ils ne sont donc pas
dans le dépôt Git (godot/assets/audio/cymatics/ est ignoré). Chacun copie les sons depuis sa propre copie du pack :

    python godot/tools/import_cymatics.py "C:/chemin/vers/Cymatics - Utimate Percussion Vol 1"

Sans ces fichiers, le jeu tourne normalement, simplement sans ces sons.
"""
import shutil
import sys
from pathlib import Path

F, L, S, V, P = "One Shots - Foley", "One Shots - Live", "One Shots - Shakers", "One Shots - Various", "Loops"

# nom dans le jeu -> (dossier du pack, nom du fichier sans le préfixe « Cymatics - »)
SOUNDS = {
    # interface
    "ui_tap_1": (F, "Pen Tap 1"), "ui_tap_2": (F, "Pen Tap 2"), "ui_tap_3": (F, "Pen Tap 3"),
    "ui_switch_1": (F, "Thick Switch"),
    "chime_1": (L, "Tingsha Bells"),
    # construction
    "build_1": (V, "Wood Tom Perc"), "build_2": (V, "Wood Tonk Perc"), "build_3": (F, "Wrapped Wood Strike"),
    "road_1": (F, "Nylon Stick"), "road_2": (F, "Various Stick Hit 2"), "road_3": (F, "Various Stick Hit 3"),
    "tree_1": (F, "Bag Crunch"), "tree_2": (F, "Gift Bag 2"), "tree_3": (F, "Gum Pack 1"),
    "erase_1": (F, "Plastic Scrape"), "erase_2": (F, "Soda Can 2"), "erase_3": (F, "Soda Can 3"),
    "move_1": (F, "Toolbox"),
    "rotate_1": (F, "Dice Box 1"),
    "deny_1": (F, "Empty Jug 1"), "deny_2": (F, "Empty Jug 2"),
    # promenade
    "step_1": (S, "Homemade Gravel Shaker 1"), "step_2": (S, "Homemade Gravel Shaker 2"),
    "step_3": (S, "Homemade Gravel Shaker 3"), "step_4": (S, "Homemade Rock Shaker 1"),
    "step_5": (S, "Homemade Rock Shaker 2"), "step_6": (S, "Homemade Rock Shaker 3"),
    "step_7": (S, "Homemade Rock Shaker 4"), "step_8": (S, "Homemade Rock Shaker 5"),
    "land_1": (S, "Homemade Stacked Shakers 3"), "land_2": (S, "Homemade Stacked Shakers 2"),
    # voitures
    "car_in_1": (F, "Key Rattle 1"), "car_out_1": (F, "Key Rattle 3"),
    # musicien de rue sur la Grande Place
    "plaza_1": (P, "Eternal Perc Loop - 88 BPM"), "plaza_2": (P, "Rudolph Perc Loop - 87 BPM"),
    "plaza_3": (P, "Virtuoso Perc Loop - 93 BPM"), "plaza_4": (P, "Development Perc Loop - 78 BPM"),
    "plaza_5": (P, "Wiggle Perc Loop - 95 BPM"),
}


def main() -> int:
    if len(sys.argv) < 2:
        print(__doc__)
        return 1
    pack = Path(sys.argv[1])
    out = Path(__file__).resolve().parent.parent / "assets" / "audio" / "cymatics"
    out.mkdir(parents=True, exist_ok=True)
    missing = 0
    for name, (folder, file) in SOUNDS.items():
        src = pack / folder / f"Cymatics - {file}.wav"
        if not src.is_file():
            print("introuvable :", src)
            missing += 1
            continue
        shutil.copyfile(src, out / f"{name}.wav")
    print(f"{len(SOUNDS) - missing} sons copiés dans {out}")
    return 0 if missing == 0 else 2


if __name__ == "__main__":
    sys.exit(main())
