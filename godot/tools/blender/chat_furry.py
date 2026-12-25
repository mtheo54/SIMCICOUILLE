"""Tenue n°13. SEUL=furry avec make_heros.py. FURRY_SOURCES peut désigner
un dossier hors du projet où garder les pièces éditables en .blend et .fbx.
"""
import math
import os
from math import sin, cos, tau
import bpy
import bmesh
from mathutils import Vector as V
from lowpoly_base import M, _fin, lp_bloc, lp_boule, lp_cone, lp_tube

PALETTE = {
    "neige": "f7f3ff", "ombre": "c1c1e0", "encre": "211b34", "iris": "22ddce",
    "miel": "ffae39", "rose": "ff83a6", "grenade": "db2959", "blush": "ffbbcd",
    "denim": "464261", "revers": "696488", "noir": "110f23", "reflet": "ffffff",
}


def matieres():
    for nom, rgb in PALETTE.items():
        m = bpy.data.materials.new("f_" + nom)
        m.use_nodes = True
        c = [pow(int(rgb[i:i+2], 16) / 255, 2.2) for i in (0, 2, 4)]
        m.diffuse_color = (*c, 1)
        p = m.node_tree.nodes.get("Principled BSDF")
        p.inputs["Base Color"].default_value = (*c, 1)
        p.inputs["Roughness"].default_value = .35 if nom in ("miel", "iris", "noir") else .8
        M[nom] = m


def volume(nom, mat, sections):
    """Relie des anneaux de même taille, dans l'ordre de la coupe."""
    bm = bmesh.new()
    rangs = [[bm.verts.new(p) for p in r] for r in sections]
    bm.faces.new(rangs[0][::-1])
    for a, b in zip(rangs, rangs[1:]):
        for i in range(len(a)):
            bm.faces.new((a[i-1], a[i], b[i], b[i-1]))
    bm.faces.new(rangs[-1])
    return _fin(nom, bm, mat)


def profil(nom, mat, coupes, n=12):
    return volume(nom, mat, [[(x + rx*sin(tau*i/n), y - ry*cos(tau*i/n), z)
                              for i in range(n)] for x, y, z, rx, ry in coupes])


def plaque(nom, mat, contour, y, ep=.008):
    return volume(nom, mat, [[(x, y + d, z) for x, z in contour] for d in (0, ep)])


def rond(nom, mat, c, r, sub=2):
    return lp_boule(nom, c, 1, mat, sx=r[0], sy=r[1], sz=r[2], sub=sub)


def anneau(nom, mat, x, y, z, rayon, ep):
    for i in range(12):
        def p(j):
            return (x + rayon*cos(j*tau/12), y, z + rayon*sin(j*tau/12))
        lp_tube(nom, p(i), p(i+1), ep, mat, n=5)


def tete():
    profil("Museau", "neige", [(0, -.048, 1.316, .076, .081), (0, -.04, 1.373, .176, .158),
          (0, -.024, 1.46, .23, .202), (0, -.008, 1.558, .229, .2),
          (0, .003, 1.632, .168, .154), (0, .008, 1.667, .085, .087)], 16)
    for s in (-1, 1):
        # Pavillon à rebord, touffes dans l'oreille et sur les joues.
        profil("Oreilles", "neige", [(s*.151, .015, 1.526, .102, .077),
               (s*.175, .009, 1.652, .106, .069), (s*.216, .01, 1.755, .06, .044),
               (s*.258, .018, 1.843, .005, .006)], 8)
        volume("Oreilles", "rose", [[(s*x,y+d,z) for x,y,z in
               [(.102,-.059,1.614),(.246,-.018,1.786),(.254,-.047,1.65),(.213,-.064,1.575)]]
               for d in (0,.038)])
        plaque("Oreilles", "grenade", [(s*x,z) for x,z in [(.147,1.603),(.228,1.708),
               (.204,1.593)]], -.064, .012)
        for k in range(2):
            lp_cone("Oreilles", (s*(.177+k*.022),-.061,1.595-k*.008),
                    (s*(.22+k*.037),-.079,1.648-k*.03),.029,"neige",n=5)
        for x,z,tx,tz,r in [(.173,1.465,.309,1.423,.074),(.15,1.415,.264,1.35,.067),
                            (.132,1.395,.188,1.31,.048),(.165,1.517,.269,1.523,.046)]:
            lp_cone("Joues", (s*x,-.052,z),(s*tx,-.063,tz),r,"neige",n=6)
        lp_cone("Nuque", (s*.123,.117,1.504), (s*.194,.154,1.399),.065,"neige",n=6)
        lp_cone("Nuque", (s*.086,.133,1.47), (s*.121,.159,1.355),.061,"neige",n=6)
        # Blanc, paupière et iris suivent la courbure du crâne.
        def oeil(nom, mat, x, profondeur, z, rx, ry, rz, pente=0):
            o = rond(nom, mat, (0,0,0), (rx, ry, rz))
            for v in o.data.vertices:
                a,b,c = v.co
                v.co = (s*(x + a*.915 - b*.4), profondeur + a*.4 + b*.915, z+c+a*pente)
        oeil("Regard","noir",.093,-.206,1.492,.071,.016,.055,.25)
        oeil("Regard","reflet",.093,-.211,1.486,.06,.016,.044,.23)
        oeil("Regard","iris" if s==1 else "miel",.089,-.221,1.488,.043,.017,.043,.14)
        oeil("Regard","noir",.085,-.23,1.497,.023,.014,.036,.12)
        oeil("Regard","reflet",.073,-.246,1.513,.011,.007,.012)
        oeil("Regard","reflet",.103,-.232,1.472,.006,.005,.006)
        lp_cone("Regard", (s*.133,-.191,1.52),(s*.187,-.164,1.557),.021,"noir",n=5)
        lp_cone("Regard", (s*.056,-.201,1.563),(s*.131,-.162,1.588),.012,"denim",n=5)
        oeil("Joues","blush",.147,-.173,1.43,.033,.01,.012,.12)
        rond("Museau","reflet",(s*.035,-.212,1.411),(.054,.034,.039))
        lp_tube("Museau",(0,-.249,1.406),(s*.022,-.249,1.397),.004,"encre")
        lp_cone("Museau",(s*.022,-.249,1.397),(s*.052,-.248,1.406),.0045,"encre")
    plaque("Museau","grenade",[(-.033,1.43),(-.022,1.437),(.022,1.437),(.033,1.43),(0,1.408)],-.254,.024)
    rond("Museau","blush",(-.01,-.256,1.429),(.011,.003,.004),1)
    for x,tx,ty,tz in [(-.055,-.132,-.203,1.59),(-.016,-.026,-.231,1.547),
                       (.052,.092,-.198,1.598),(.004,.051,-.063,1.723)]:
        lp_cone("Meche",(x,-.104,1.633),(tx,ty,tz),.068,"neige",n=6)
    anneau("Piercings","miel",.258,-.023,1.624,.029,.007)
    for z in (1.667,1.694):
        rond("Piercings","miel",(.267,-.026,z),(.011,.013,.011),1)
    for z in (1.67,1.702):
        lp_bloc("Piercings",(-.25,-.021,z),(.06,.069,.014),"encre",rot=(0,.32,0))


def numero():
    # Deux écussons en relief, lisibles des deux côtés.
    un = [(-.084,1.162),(-.064,1.182),(-.036,1.182),(-.036,1.066),(-.018,1.066),
          (-.018,1.041),(-.084,1.041),(-.084,1.066),(-.066,1.066),(-.066,1.147),(-.084,1.137)]
    trois = [(.0,1.182),(.066,1.182),(.084,1.164),(.084,1.123),(.072,1.112),
             (.084,1.1),(.084,1.058),(.067,1.041),(.0,1.041),(.0,1.068),(.051,1.068),
             (.051,1.099),(.016,1.099),(.016,1.124),(.051,1.124),(.051,1.155),(.0,1.155)]
    for s in (1,-1):
        for points in (un, trois):
            plaque("Dossard", "encre", [(x*s,z) for x,z in points], -.158*s, .025*s)


def tenue():
    profil("Jersey", "neige", [(0,0,.931,.196,.134),(0,0,.995,.178,.134),
           (0,0,1.054,.182,.145),(0,0,1.19,.212,.155),(0,0,1.259,.21,.128)],16)
    profil("Jersey","rose",[(0,0,1.19,.216,.159),(0,0,1.238,.243,.153),(0,0,1.287,.155,.132)])
    profil("Jersey","rose",[(0,0,.937,.198,.14),(0,0,.962,.193,.139)])
    numero()
    profil("Col","encre",[(0,0,1.244,.14,.146),(0,0,1.306,.159,.151),(0,0,1.339,.13,.131)])
    profil("Col","grenade",[(0,-.012,1.25,.146,.148),(0,0,1.284,.168,.162),(0,0,1.301,.166,.154)])
    anneau("Grelot","miel",0,-.169,1.267,.018,.005)
    rond("Grelot","miel",(0,-.167,1.236),(.033,.028,.032))
    lp_bloc("Grelot",(0,-.194,1.227),(.036,.004,.005),"encre")
    rond("Grelot","encre",(0,-.196,1.227),(.006,.003,.007),1)


def manche(s):
    epaule = V((s*.19,0,1.24))
    coude = V((s*.36,0,1.02))
    rond("Manche","rose",epaule,(.103,.115,.098))
    for a,b,r,t,mat in [(0,.45,.103,.101,"rose"),(.45,.56,.101,.101,"neige"),
                        (.56,.63,.101,.102,"rose"),(.63,.74,.102,.102,"neige"),
                        (.74,.82,.102,.102,"rose"),(.82,1.04,.069,.072,"encre")]:
        lp_cone("Manche",epaule.lerp(coude,a),epaule.lerp(coude,b),r,mat,n=10,r2=t)
    rond("Manche","encre",coude,(.071,.073,.072))


def bras(s):
    a,b = V((s*.36,0,1.02)), V((s*.45,-.02,.82))
    lp_cone("Thermique",a,b,.074,"encre",n=9,r2=.056)
    for k in (.53,.73):
        lp_tube("Thermique",a.lerp(b,k),a.lerp(b,k+.08),.068,"rose" if k<.6 else "revers",n=9)
    lp_tube("Thermique",a.lerp(b,.87),b,.064,"denim",n=9)


def main(s):
    rond("Mitaine","neige",(s*.463,-.024,.785),(.067,.073,.086))
    for i in range(-1,2):
        rond("Mitaine","neige",(s*(.477+.038*i),-.052,.738+abs(i)*.008),(.032,.049,.043))
    rond("Mitaine","neige",(s*.426,-.082,.783),(.031,.041,.046))

def bassin():
    profil("Ceinture","denim",[(0,0,.739,.184,.128),(0,0,.825,.207,.142),(0,0,.949,.18,.13)])
    profil("Ceinture","encre",[(0,0,.876,.205,.152),(0,0,.933,.196,.146)])
    lp_bloc("Boucle",(0,-.153,.903),(.079,.026,.057),"miel")
    lp_bloc("Boucle",(0,-.169,.903),(.053,.01,.03),"encre")
    for s in (-1,1):
        for i in (1,2,3):
            a=s*i*.37
            rond("Boucle","ombre",(.201*sin(a),-.15*cos(a),.904),(.01,.01,.01),1)
    anneau("Boucle","miel",-.144,-.128,.858,.038,.007)
    lp_bloc("Boucle",(-.149,-.139,.787),(.037,.018,.092),"grenade",rot=(0,.15,0))


def pantalon(s, bas):
    coupes = ([(.11,0,.5,.104,.116),(.114,.004,.445,.11,.123),(.122,.01,.37,.122,.136),
               (.127,.012,.279,.125,.146),(.13,.01,.241,.116,.14),(.131,.01,.207,.13,.153),
               (.129,.01,.162,.117,.148),(.122,.01,.125,.084,.103)] if bas else
              [(.098,0,.845,.104,.132),(.103,0,.747,.106,.133),(.109,-.011,.54,.11,.123),
               (.11,0,.468,.107,.116),(.111,.0,.431,.091,.108)])
    profil("Jean","denim",[(s*x,y,z,w,d) for x,y,z,w,d in coupes])
    # Passepoil contrasté suivant les plis du pantalon.
    volume("Passepoil","rose",[[(s*(x+.88*w+dx),y-.5*d+dy,z)
           for dx,dy in ((-.019,-.012),(.004,-.012),(.012,.009),(-.019,.009))] for x,y,z,w,d in coupes])
    if bas:
        profil("Ourlet","revers",[(s*.122,.01,.116,.092,.116),(s*.127,.01,.158,.119,.149)])
    else:
        lp_bloc("Poche",(s*.203,-.014,.663),(.055,.155,.148),"revers",rot=(0,-s*.06,0),effile=1.15)
        lp_bloc("Poche",(s*.223,-.014,.709),(.03,.167,.056),"encre")
        rond("Poche","miel",(s*.241,-.048,.696),(.007,.012,.014),1)


def pied(s):
    rond("Patte","neige",(s*.119,-.039,.091),(.094,.147,.088))
    for k in (-1,0,1):
        x = s*(.12+k*.06)
        rond("Patte","neige",(x,-.145+abs(k)*.013,.051),(.046,.068,.05))
        lp_cone("Patte",(x,-.187+abs(k)*.013,.047),(x,-.226+abs(k)*.013,.027),.018,"encre",n=5)


def queue():
    # Un seul tube fermé. Les deux articulations partagent les sommets des anneaux voisins.
    courbe = [(0,.086,.86),(.025,.185,.829),(.08,.286,.773),(.156,.363,.695),
              (.255,.429,.601),(.368,.473,.551),(.492,.486,.551),(.589,.482,.607),
              (.652,.458,.696),(.676,.419,.803),(.654,.382,.906),(.601,.347,.978),(.533,.34,1.008)]
    rayons = [.042,.052,.059,.063,.073,.079,.086,.091,.094,.09,.075,.05,.008]
    p = [V(c) for c in courbe]
    u = V((1,0,0))
    anneaux = []
    for i, c in enumerate(p):
        axe = (p[min(i+1,len(p)-1)] - p[max(0,i-1)]).normalized()
        v = axe.cross(u).normalized()
        u = v.cross(axe).normalized()
        anneaux.append([c+(u*cos(j*tau/10)+v*sin(j*tau/10))*rayons[i] for j in range(10)])
    o = volume("Queue", "neige", anneaux)
    for mat in ("grenade","rose","ombre"):
        o.data.materials.append(M[mat])
    for f in o.data.polygons:
        i = min(f.vertices)//10
        f.material_index = {2:3, 6:1, 7:2, 9:2}.get(i,0)
    os = {}
    for k in range(3):
        nom = "queue_" + str(k)
        os[nom] = (p[4*k], p[4*k+4], "hanches" if not k else "queue_"+str(k-1))
        groupe = o.vertex_groups.new(name=nom)
        for i in range(len(p)):
            poids = max(0, min(1, (4 - abs(i-4*k-2))/4))
            if i < 2 or i > 10:
                poids = float(k == (0 if i < 2 else 2))
            if poids:
                groupe.add(list(range(i*10,i*10+10)), poids, "REPLACE")
    return os


def creer(Os):
    matieres()
    with Os("tete"):
        tete()
    with Os("torse"):
        tenue()
    with Os("echarpe"):
        for s in (-1,1):
            lp_bloc("Ruban",(.058*s,.24,1.209),(.077,.256,.022),"grenade",rot=(-.41,0,-.28*s))
            lp_bloc("Ruban",(.085*s,.33,1.168),(.079,.022,.025),"rose",rot=(-.41,0,-.28*s))
    with Os("hanches"):
        bassin()
    for s,c in ((1,"g"),(-1,"d")):
        with Os("bras_"+c):
            manche(s)
        with Os("avbras_"+c):
            bras(s)
        with Os("main_"+c):
            main(s)
        with Os("cuisse_"+c):
            pantalon(s, False)
        with Os("jambe_"+c):
            pantalon(s, True)
        with Os("pied_"+c):
            pied(s)
    return queue()


def sources(arm, pieces, dossier):
    """Garder séparés les éléments retouchables. Les réunir seulement pour le GLB."""
    os.makedirs(dossier, exist_ok=True)
    lots = {}
    for o in pieces:
        cle = o.vertex_groups[0].name, o.name.split(".")[0]
        lots.setdefault(cle, []).append(o)
    resultat = []
    for (os_nom, nom), lot in lots.items():
        bpy.ops.object.select_all(action="DESELECT")
        for o in lot:
            o.select_set(True)
        o = lot[0]
        bpy.context.view_layer.objects.active = o
        if len(lot) > 1:
            bpy.ops.object.join()
        o.name = nom + " - " + os_nom
        o.data.name = o.name
        o.parent = arm
        o.modifiers.new("Squelette", "ARMATURE").object = arm
        resultat.append(o)
    arm.data.display_type = "OCTAHEDRAL"
    arm.show_in_front = False
    bpy.ops.object.select_all(action="SELECT")
    bpy.context.view_layer.objects.active = arm
    bpy.ops.export_scene.fbx(filepath=os.path.join(dossier,"FURRY_13.fbx"),use_selection=True,
                             object_types={"ARMATURE","MESH"}, add_leaf_bones=False, bake_anim=False,
                             axis_forward="-Z",axis_up="Y",apply_scale_options="FBX_SCALE_UNITS")
    bpy.ops.object.select_all(action="DESELECT")
    for area in bpy.context.screen.areas:
        if area.type == "VIEW_3D":
            vue = area.spaces.active
            vue.shading.color_type = "MATERIAL"
            vue.shading.show_cavity = True
            vue.overlay.show_floor = vue.overlay.show_axis_x = vue.overlay.show_axis_y = False
            vue.overlay.show_bones = False
            vue.region_3d.view_distance = 3.25
            vue.region_3d.view_location = V((.06,0,.95))
            vue.region_3d.view_rotation = V((-.35,1,-.13)).to_track_quat("-Z","Y")
            vue.region_3d.view_perspective = "ORTHO"
    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(dossier,"FURRY_13.blend"),copy=True,compress=True)
    for o in resultat:
        o.parent = None
        o.modifiers.clear()
    return resultat
