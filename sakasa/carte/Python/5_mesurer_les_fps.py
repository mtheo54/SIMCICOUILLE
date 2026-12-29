# ÉTAPE 5 : mesure les images par seconde sur 8 vues du quartier et écrit Saved/SAKASA_fps.csv.
# À lancer deux fois pour connaître le coût de l'ambiance : une fois avec AMBIANCE = True, une fois avec False.
import os, sys, time
import unreal
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from sakasa import *

AMBIANCE = True
CHAUFFE, DUREE = 2.0, 5.0   # secondes par vue


class Mesure:
    def __init__(self):
        self.vues, self.i, self.t, self.dt, self.res = scene()['vues'], -1, 0.0, [], []
        L = sous(unreal.LevelEditorSubsystem)
        L.editor_set_viewport_realtime(True)
        L.editor_set_game_view(True)
        for c in ('t.MaxFPS 0', 'r.VSync 0', 'r.VSyncEditor 0', 'r.ScreenPercentage 66.67') + tuple(
                '%s %d' % (k, v if AMBIANCE else 0) for k, v in (('r.SSR.Quality', 2), ('r.AmbientOcclusionLevels', 1), ('r.BloomQuality', 4), ('r.Fog', 1))):
            commande(c)
        self.h = unreal.register_slate_post_tick_callback(self.tic)

    def vue(self):
        p, r = camera(self.vues[self.i][1:6])
        sous(unreal.UnrealEditorSubsystem).set_level_viewport_camera_info(p, r)

    def tic(self, d):
        try:
            self.t += d
            if self.i >= 0 and self.t > CHAUFFE:
                self.dt.append(d)
            if self.i < 0 or self.t > CHAUFFE + DUREE:
                if self.dt:
                    s = sorted(self.dt, reverse=True)
                    k = max(1, len(s) // 100)
                    self.res.append((self.vues[self.i][0], len(s) / sum(s), k / sum(s[:k])))
                    dit('%-18s %6.1f images/s   1 %% le plus lent : %6.1f' % self.res[-1])
                self.i, self.t, self.dt = self.i + 1, 0.0, []
                if self.i >= len(self.vues):
                    return self.fin()
                self.vue()
        except Exception:
            unreal.unregister_slate_post_tick_callback(self.h)
            raise

    def fin(self):
        unreal.unregister_slate_post_tick_callback(self.h)
        for c in ('r.SSR.Quality 2', 'r.AmbientOcclusionLevels 1', 'r.BloomQuality 4', 'r.Fog 1'):
            commande(c)
        f = os.path.join(unreal.SystemLibrary.get_project_saved_directory(), 'SAKASA_fps.csv')
        neuf = not os.path.exists(f)
        with open(f, 'a', encoding='utf-8') as h:
            if neuf:
                h.write('date;ambiance;vue;images_par_seconde;un_pour_cent_le_plus_lent\n')
            for r in self.res:
                h.write('%s;%s;%s;%.1f;%.1f\n' % ((time.strftime('%Y-%m-%d %H:%M'), 'oui' if AMBIANCE else 'non') + r))
        moy = sum(r[1] for r in self.res) / len(self.res)
        dit('moyenne %.1f images/s, pire vue %.1f. Résultat ajouté à %s' % (moy, min(r[1] for r in self.res), f))


MESURE = Mesure()
