# Outils communs du kit SAKASA pour Unreal 5.8 (testé seulement sur une imitation d'Unreal, voir LISEZMOI).
import json, math, os, time
import unreal
import importlib, reglages
importlib.reload(reglages)

ICI = os.path.dirname(os.path.abspath(__file__))
KIT = os.path.dirname(ICI)
JEU = '/Game/SAKASA'
CARTE = JEU + '/Maps/Quartier'
MEL = unreal.MaterialEditingLibrary
EAL = unreal.EditorAssetLibrary
ALERTES = []


def dit(t):
    unreal.log('[SAKASA] ' + t)


def alerte(t):
    ALERTES.append(t)
    unreal.log_warning('[SAKASA] ' + t)


def bilan(titre):
    dit('%s : terminé, %d alerte(s).' % (titre, len(ALERTES)))
    for a in ALERTES:
        unreal.log_warning('[SAKASA]   - ' + a)


def scene():
    with open(os.path.join(KIT, 'Donnees', 'scene.json'), encoding='utf-8') as f:
        return json.load(f)


def regle(objet, **valeurs):
    """Pose des propriétés une par une : un nom refusé par cette version d'Unreal donne une alerte, pas un arrêt."""
    for nom, v in valeurs.items():
        try:
            objet.set_editor_property(nom, v)
        except Exception as e:
            alerte('%s.%s refusé : %s' % (type(objet).__name__, nom, str(e)[:120]))


def sous(cls):
    return unreal.get_editor_subsystem(cls)


def acteurs(cls=None, etiquette=None):
    r = []
    for a in sous(unreal.EditorActorSubsystem).get_all_level_actors():
        if cls and not isinstance(a, cls):
            continue
        if etiquette and etiquette not in [str(t) for t in a.get_editor_property('tags')]:
            continue
        r.append(a)
    return r


def marque(a, nom, dossier):
    a.set_actor_label(nom)
    a.set_folder_path('SAKASA/' + dossier)
    a.set_editor_property('tags', [unreal.Name('SAKASA'), unreal.Name('SAKASA_' + dossier.split('/')[0])])


def nouvel(cls, nom, dossier, p=(0, 0, 0), rot=None):
    a = sous(unreal.EditorActorSubsystem).spawn_actor_from_class(cls, unreal.Vector(*p), rot or unreal.Rotator())
    if not a:
        raise RuntimeError('Unreal refuse de créer ' + nom)
    marque(a, nom, dossier)
    return a


def efface(dossier):
    """N'efface que ce que le kit a posé (étiquette SAKASA_...)."""
    v = acteurs(etiquette='SAKASA_' + dossier)
    if v:
        sous(unreal.EditorActorSubsystem).destroy_actors(v)
    return len(v)


def commande(c):
    unreal.SystemLibrary.execute_console_command(sous(unreal.UnrealEditorSubsystem).get_editor_world(), c)


# ------------------------------------------------------------------ repère : glTF (mètres, Y en haut) -> Unreal (cm, Z en haut)
# axes[i] = (axe glTF, signe) qui donne l'axe Unreal i. Vérifié à l'import avec un modèle témoin.
AXES = [(0, 1), (2, 1), (1, 1)]


def point(p):
    return unreal.Vector(*[p[a] * s * 100.0 for a, s in AXES])


def pose(m):
    """m : 12 nombres, matrice 3x4 par lignes, repère glTF."""
    R = [[m[AXES[i][0] * 4 + AXES[j][0]] * AXES[i][1] * AXES[j][1] for j in range(3)] for i in range(3)]
    ech = [math.sqrt(sum(R[i][j] ** 2 for i in range(3))) or 1.0 for j in range(3)]
    R = [[R[i][j] / ech[j] for j in range(3)] for i in range(3)]
    t = R[0][0] + R[1][1] + R[2][2]
    if t > 0:
        s = math.sqrt(t + 1) * 2
        q = ((R[2][1] - R[1][2]) / s, (R[0][2] - R[2][0]) / s, (R[1][0] - R[0][1]) / s, s / 4)
    else:
        i = max(range(3), key=lambda k: R[k][k])
        j, k = (i + 1) % 3, (i + 2) % 3
        s = math.sqrt(max(1e-9, 1 + R[i][i] - R[j][j] - R[k][k])) * 2
        q = [0, 0, 0, (R[k][j] - R[j][k]) / s]
        q[i], q[j], q[k] = s / 4, (R[j][i] + R[i][j]) / s, (R[k][i] + R[i][k]) / s
    return unreal.Transform(point([m[3], m[7], m[11]]), unreal.Quat(*q).rotator(), unreal.Vector(*ech))


def camera(v):
    """vue du jeu web (x, y, z, lacet, tangage) -> position et rotation Unreal"""
    x, y, z, l, t = v
    d = unreal.Vector(-math.sin(l) * math.cos(t), -math.cos(l) * math.cos(t), math.sin(t))
    g = [d.x, d.z, d.y]
    w = [g[a] * s for a, s in AXES]
    return point([x, y, z]), unreal.Rotator(roll=0, pitch=math.degrees(math.asin(max(-1, min(1, w[2])))),
                                            yaw=math.degrees(math.atan2(w[1], w[0])))
