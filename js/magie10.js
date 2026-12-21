/* magie10.js — la science et les hauts niveaux, jusqu'au niveau 10 (docs/MAGIE.md, sections 1 et 3).
   5 éléments scientifiques de base, leurs fusions entre eux et avec la magie, puis les chaînes qui mènent
   aux nukes, aux pouvoirs de temps et d'espace, et aux cinq ultimes (Big Bang, Genèse, Ascension, Apocalypse, Fin des temps).
   Les traits d'un élément fusionné sont calculés à partir de ses ingrédients. */
import { ELEMENTS, SORTS, RECETTES, cle } from './magie.js';

const S = (nom, forme, cout, recharge, p, desc) => ({ nom, forme, cout, recharge, p, desc });
const pj = (nom, p, desc, cout = 16, r = .8) => S(nom, 'projectile', cout, r, { v: 34, g: .1, taille: .3, ...p }, desc);
const zo = (nom, p, desc, cout = 24, r = 4) => S(nom, 'zone', cout, r, p, desc);
const soi = (nom, p, desc, cout = 18, r = 8) => S(nom, 'soi', cout, r, p, desc);
const sp = (nom, forme, p, desc, cout = 40, r = 8) => S(nom, forme, cout, r, p, desc);

/* [id, nom, niveau, couleur, ingrédient A, ingrédient B, sort, description] */
const L = [
  // ----- science, niveau 1 -----
  ['atome', 'Atome', 1, 0x5ef0ff, null, null, pj('Particule', { v: 70, taille: .14, impact: { rayon: 0, deg: 14, elec: .3 } }, 'Particule chargée très rapide.', 8, .25), 'Énergie du noyau.'],
  ['molecule', 'Molécule', 1, 0x7affc0, null, null, pj('Catalyse', { g: .4, impact: { rayon: 1.4, corrode: .6, poison: .5, deg: 10 } }, 'Fiole qui ronge et empoisonne.', 12), 'Chimie.'],
  ['circuit', 'Circuit', 1, 0x40c0ff, null, null, zo('Scanner', { soi: true, instant: true, rayon: 35, eff: { marque: 12 } }, 'Marque les ennemis : +25 % de dégâts reçus.', 12, 6), 'Électronique.'],
  ['cellule', 'Cellule', 1, 0xff80b0, null, null, soi('Adrénaline', { bonus: { vitesse: 6, regen: 6 } }, 'Vitesse et soin pendant 6 s.', 14), 'Biologie.'],
  ['engrenage', 'Engrenage', 1, 0xc0a060, null, null, sp('Tourelle', 'tourelle', { modele: 'tourelle', nb: 1, duree: 25, cadence: .35, deg: 8 }, 'Pose une tourelle automatique.', 20, 8), 'Mécanique.'],
  // ----- science + science, niveau 2 -----
  ['fission', 'Fission', 2, 0x9cff5a, 'atome', 'atome', pj('Rayon de fission', { v: 42, impact: { rayon: 1.6, deg: 26, poison: .8 } }, 'Projectile qui irradie.'), 'Noyau qui se brise.'],
  ['isotope', 'Isotope', 2, 0xb0ff80, 'atome', 'molecule', pj('Traceur', { v: 60, taille: .14, impact: { rayon: 0, deg: 6, marque: 20 } }, 'Marque une cible 20 s.', 6, .3), 'Atome marqué.'],
  ['accelerateur', 'Accélérateur', 2, 0x60d8ff, 'atome', 'circuit', S('Faisceau de particules', 'rayon', 22, 0, { canal: true, portee: 40, largeur: .07, eff: { deg: 42, pousse: 2 } }, 'Faisceau qui traverse tout.'), 'Particules lancées à toute vitesse.'],
  ['mutation', 'Mutation', 2, 0xd060ff, 'atome', 'cellule', soi('Mutation', { bonus: { mutant: 12 } }, 'Corps géant et dégâts +40 % pendant 12 s.', 20, 14), 'Corps qui change.'],
  ['reacteur', 'Réacteur', 2, 0x60ffd0, 'atome', 'engrenage', soi('Réacteur portatif', { bonus: { reacteur: 15 } }, 'Mana qui se recharge 4 fois plus vite.', 10, 20), 'Énergie continue.'],
  ['polymere', 'Polymère', 2, 0xf0e080, 'molecule', 'molecule', S('Mousse polymère', 'mur', 16, 4, { type: 'pierre', longueur: 6, hauteur: 2.4, duree: 15, solide: true, couleur: 0xf0e0a0 }, 'Mousse qui durcit en mur.'), 'Plastique.'],
  ['batterie', 'Batterie', 2, 0x80c0ff, 'molecule', 'circuit', S('Décharge', 'chaine', 16, .7, { portee: 20, sauts: 2, eff: { deg: 28, elec: 1 } }, 'Décharge électrique.'), 'Énergie stockée.'],
  ['virus', 'Virus', 2, 0x90e040, 'molecule', 'cellule', pj('Virus', { impact: { rayon: 2.5, poison: 1.6, deg: 4 } }, 'Rend malade et contamine.'), 'Contagion.'],
  ['carburant', 'Carburant', 2, 0xff9a30, 'molecule', 'engrenage', pj('Cocktail', { g: 1, v: 22, impact: { rayon: 2.6, deg: 14, brule: 1, flaque: 'feu', duree: 9 } }, 'Bouteille d’essence qui s’enflamme.'), 'Ça brûle très bien.'],
  ['processeur', 'Processeur', 2, 0x40e0ff, 'circuit', 'circuit', soi('Overclock', { ralenti: 4 }, 'Réflexes ×2 : le monde ralentit 4 s.', 22, 14), 'Calcul.'],
  ['implant', 'Implant', 2, 0xff60a0, 'circuit', 'cellule', zo('Vision thermique', { soi: true, instant: true, rayon: 60, eff: { marque: 20 } }, 'Repère tous les ennemis proches.', 12, 10), 'Œil augmenté.'],
  ['robot', 'Robot', 2, 0xa0b0c0, 'circuit', 'engrenage', sp('Drone', 'tourelle', { modele: 'drone', nb: 1, duree: 22, cadence: .45, deg: 7 }, 'Un drone te suit et tire.', 18, 8), 'Machine.'],
  ['adn', 'ADN', 2, 0xff70d0, 'cellule', 'cellule', sp('Double génétique', 'invoque', { type: 'brute', nb: 1, duree: 20 }, 'Un double se bat pour toi.', 22, 12), 'Code du vivant.'],
  ['exosquelette', 'Exosquelette', 2, 0xb0a080, 'cellule', 'engrenage', soi('Exosquelette', { bonus: { exo: 20 } }, 'Sauts ×1,5, coups ×2, résiste aux chocs.', 20, 20), 'Armature.'],
  ['moteur', 'Moteur', 2, 0xd08040, 'engrenage', 'engrenage', soi('Turbo', { bonus: { vitesse: 10 } }, 'Vitesse pendant 10 s.', 14, 12), 'Puissance.'],
  // ----- magie + science, niveau 2 -----
  ['radiation', 'Radiation', 2, 0x7aff40, 'feu', 'atome', zo('Radiation', { rayon: 5, duree: 9, eff: { poison: .9 }, visuel: 'radiation' }, 'Zone radioactive.'), 'Invisible et mortelle.'],
  ['napalm', 'Napalm', 2, 0xff5a10, 'feu', 'molecule', pj('Napalm', { g: .6, impact: { rayon: 2.6, deg: 16, brule: 1, flaque: 'feu', duree: 12 } }, 'Gel collant qui brûle longtemps.', 18, 1.5), 'Feu collant.'],
  ['surtension', 'Surtension', 2, 0xa0e0ff, 'feu', 'circuit', S('Surtension', 'chaine', 20, .9, { portee: 24, sauts: 4, eff: { deg: 30, elec: 1 } }, 'Arc qui saute sur 4 cibles.'), 'Surcharge.'],
  ['fievre', 'Fièvre', 2, 0xff7060, 'feu', 'cellule', pj('Fièvre', { impact: { rayon: 1.5, ralentit: 1, poison: .5, deg: 8 } }, 'Affaiblit et ralentit.'), 'Corps brûlant.'],
  ['forge', 'Forge', 2, 0xffa040, 'feu', 'engrenage', pj('Lames forgées', { nb: 3, ecart: .25, lame: true, v: 44, impact: { rayon: 0, deg: 20, saigne: 1 } }, 'Trois lames chauffées à blanc.'), 'Métal en fusion.'],
  ['eau_lourde', 'Eau lourde', 2, 0x2050c0, 'eau', 'atome', pj('Eau lourde', { g: 1, v: 26, impact: { rayon: 2, deg: 20, pousse: 12, ralentit: 1, mouille: 1 } }, 'Masse d’eau très dense.'), 'Eau dense.'],
  ['solvant', 'Solvant', 2, 0xa0ff90, 'eau', 'molecule', S('Solvant', 'cone', 16, 0, { canal: true, portee: 9, angle: .25, eff: { corrode: 1, deg: 12 } }, 'Jet qui dissout le métal.'), 'Dissout.'],
  ['electrolyse', 'Électrolyse', 2, 0x60b0ff, 'eau', 'circuit', zo('Électrolyse', { rayon: 6, duree: 6, eff: { elec: 1, mouille: 1, deg: 8 } }, 'Électrifie toute l’eau de la zone.'), 'Eau électrisée.'],
  ['serum', 'Sérum', 2, 0x90ffd0, 'eau', 'cellule', soi('Sérum', { soin: 60 }, 'Grosse dose de soin.', 26, 6), 'Remède.'],
  ['hydraulique', 'Hydraulique', 2, 0x7090b0, 'eau', 'engrenage', S('Vérin', 'pilier', 18, 1.2, { rayon: 1.4, hauteur: 3.5, leve: 26, eff: { deg: 14 } }, 'Un vérin projette tout en l’air.'), 'Pression.'],
  ['uranium', 'Uranium', 2, 0x8aff30, 'terre', 'atome', pj('Pierre irradiée', { roche: true, g: 1, v: 26, taille: .4, impact: { rayon: 2, deg: 24, poison: 1, pousse: 12 } }, 'Rocher radioactif.'), 'Minerai instable.'],
  ['beton', 'Béton', 2, 0x9a9a98, 'terre', 'molecule', S('Mur de béton', 'mur', 18, 5, { type: 'pierre', longueur: 7, hauteur: 3.5, duree: 40, solide: true, couleur: 0xb0b0ac }, 'Grand mur de béton.'), 'Dur.'],
  ['silicium', 'Silicium', 2, 0xc0e0ff, 'terre', 'circuit', S('Mur de verre', 'mur', 16, 4, { type: 'pierre', longueur: 5, hauteur: 2.6, duree: 20, solide: true, verre: true }, 'Mur transparent pare-balles.'), 'Verre.'],
  ['fossile', 'Fossile', 2, 0xc8b090, 'terre', 'cellule', pj('Fossile', { roche: true, g: 1.2, v: 24, taille: .6, impact: { rayon: 1.6, deg: 40, pousse: 22 } }, 'Énorme bloc de roche ancienne.', 20, 1.4), 'Vie pétrifiée.'],
  ['foreuse', 'Foreuse', 2, 0xb08050, 'terre', 'engrenage', S('Foreuse', 'rayon', 16, 0, { canal: true, portee: 7, largeur: .25, eff: { deg: 45, pousse: 6 } }, 'Perce tout de près.'), 'Creuse.'],
  ['ion', 'Ion', 2, 0x80f0ff, 'air', 'atome', soi('Propulseur ionique', { saut: 14, bonus: { planer: 6 } }, 'Bond puis vol plané.', 14, 4), 'Air chargé.'],
  ['gaz', 'Gaz', 2, 0xd0e080, 'air', 'molecule', zo('Nuage de gaz', { rayon: 5, duree: 16, eff: { gaz: 1, aveugle: .2 } }, 'Explose au contact d’une flamme.', 18, 4), 'Inflammable.'],
  ['radio', 'Radio', 2, 0xd0d0ff, 'air', 'circuit', zo('Brouillage', { soi: true, instant: true, rayon: 20, eff: { etourdit: 1.5, aveugle: 1 } }, 'Désoriente tout le monde autour.', 18, 8), 'Ondes.'],
  ['pollen', 'Pollen', 2, 0xf0f080, 'air', 'cellule', zo('Pollen', { rayon: 5, duree: 9, eff: { ralentit: 1, confusion: .4 } }, 'Nuage qui embrouille.'), 'Allergie.'],
  ['helice', 'Hélice', 2, 0xb0d0e0, 'air', 'engrenage', soi('Hélice', { saut: 10, bonus: { planer: 15 } }, 'Vol plané pendant 15 s.', 14, 10), 'Rotor.'],
  ['photon', 'Photon', 2, 0xffffc0, 'lumiere', 'atome', pj('Photon', { v: 90, taille: .12, impact: { rayon: 0, deg: 22, aveugle: .5 } }, 'Trait de lumière ultra rapide.', 10, .3), 'Grain de lumière.'],
  ['phosphore', 'Phosphore', 2, 0xfff0e0, 'lumiere', 'molecule', pj('Phosphore', { impact: { rayon: 2.2, brule: 1, aveugle: 1.5, deg: 14 } }, 'Brûle et éblouit.'), 'Brûle blanc.'],
  ['hologramme', 'Hologramme', 2, 0x80ffff, 'lumiere', 'circuit', S('Hologramme', 'invocation', 16, 8, { nb: 2, duree: 10 }, 'Deux faux toi.'), 'Lumière trompeuse.'],
  ['photosynthese', 'Photosynthèse', 2, 0xb0ff60, 'lumiere', 'cellule', soi('Photosynthèse', { bonus: { regen: 20 } }, 'Soin lent 20 s.', 16, 20), 'Vie solaire.'],
  ['lentille', 'Lentille', 2, 0xffe080, 'lumiere', 'engrenage', S('Lentille', 'rayon', 20, 0, { canal: true, portee: 36, largeur: .1, eff: { deg: 30, brule: .6 } }, 'Concentre le soleil en rayon brûlant.'), 'Optique.'],
  ['matiere_noire', 'Matière noire', 2, 0x301848, 'ombre', 'atome', zo('Matière noire', { rayon: 6, duree: 8, eff: { ralentit: 1, enlise: 1 } }, 'Tout devient lourd.'), 'Masse invisible.'],
  ['neurotoxine', 'Neurotoxine', 2, 0x90c040, 'ombre', 'molecule', pj('Neurotoxine', { impact: { rayon: 1.2, immobilise: 4, deg: 8 } }, 'Paralyse 4 s.'), 'Paralysie.'],
  ['piratage', 'Piratage', 2, 0x40ff90, 'ombre', 'circuit', pj('Piratage', { v: 50, taille: .15, impact: { rayon: 0, possession: 7 } }, 'Prend le contrôle d’un ennemi 7 s.', 22, 6), 'Contrôle.'],
  ['necrose', 'Nécrose', 2, 0x506040, 'ombre', 'cellule', S('Nécrose', 'rayon', 18, 0, { canal: true, portee: 16, largeur: .08, eff: { deg: 24, vol: .3, poison: .3 } }, 'Ronge la chair.'), 'Mort des tissus.'],
  ['furtif', 'Furtif', 2, 0x404060, 'ombre', 'engrenage', soi('Furtif', { bonus: { invisible: 8 } }, 'Les ennemis ne te voient plus 8 s.', 18, 14), 'Discrétion.'],
  // ----- niveau 3 -----
  ['laser', 'Laser', 3, 0xff3050, 'photon', 'circuit', S('Laser', 'rayon', 22, 0, { canal: true, portee: 45, largeur: .05, eff: { deg: 60, fond: 1, brule: .3 } }, 'Rayon précis qui découpe le métal.'), 'Lumière cohérente.'],
  ['plutonium', 'Plutonium', 3, 0x50ff50, 'uranium', 'fission', pj('Réaction en chaîne', { impact: { rayon: 3, deg: 40, pousse: 14, explo: true, chaine: 4 } }, 'Explosion qui en déclenche d’autres.', 28, 2), 'Très instable.'],
  ['thermite', 'Thermite', 3, 0xffd040, 'metal', 'napalm', pj('Thermite', { g: .5, impact: { rayon: 1.6, deg: 40, fond: 1, brule: 1, flaque: 'feu', duree: 6 } }, 'Brûle à travers le métal.'), 'Chaleur extrême.'],
  ['drone', 'Drone', 3, 0x90a0b0, 'robot', 'helice', sp('Drones d’attaque', 'tourelle', { modele: 'drone', nb: 3, duree: 25, cadence: .4, deg: 8 }, 'Trois drones armés.', 30, 12), 'Essaim volant.'],
  ['nanites', 'Nanites', 3, 0xc0c0d0, 'robot', 'cellule', soi('Nanites soignants', { soin: 25, bonus: { regen: 20 } }, 'Répare le corps.', 24, 12), 'Machines minuscules.'],
  ['epidemie', 'Épidémie', 3, 0xa0e030, 'virus', 'air', zo('Épidémie', { rayon: 7, duree: 10, eff: { poison: 1.2 } }, 'Maladie qui se propage.'), 'Contagion.'],
  ['clone', 'Clone', 3, 0xff90e0, 'adn', 'vie', sp('Clone', 'invoque', { type: 'brute', nb: 2, duree: 40 }, 'Deux clones se battent pour toi.', 30, 15), 'Copie.'],
  ['zombie', 'Zombie', 3, 0x70a050, 'virus', 'mort', sp('Zombies', 'invoque', { type: 'brute', nb: 3, duree: 25, zombie: true }, 'Trois zombies se lèvent pour toi.', 30, 15), 'Mort-vivant.'],
  ['mecha', 'Mécha', 3, 0x9090a0, 'exosquelette', 'metal', soi('Mécha', { bonus: { peau: 15, exo: 15 } }, 'Armure robot 15 s.', 30, 20), 'Robot pilotable.'],
  ['iem', 'IEM', 3, 0x80e0ff, 'accelerateur', 'foudre', zo('IEM', { soi: true, instant: true, rayon: 25, eff: { etourdit: 3, elec: 1, deg: 10 } }, 'Coupe tout ce qui est électrique.', 30, 10), 'Impulsion.'],
  ['canon_electrique', 'Canon électrique', 3, 0x60c0ff, 'accelerateur', 'metal', pj('Canon électrique', { v: 140, taille: .18, glace: true, impact: { rayon: 0, deg: 90, pousse: 40 } }, 'Projectile à vitesse folle.', 26, 2), 'Railgun.'],
  ['cryogenie', 'Cryogénie', 3, 0xc0f0ff, 'gaz', 'glace', zo('Cryogénie', { instant: true, rayon: 4.5, eff: { gele: 1.6 } }, 'Congèle instantanément.', 26, 5), 'Froid absolu.'],
  ['mutant', 'Mutant', 3, 0xb040ff, 'mutation', 'vie', soi('Mutant', { bonus: { mutant: 20, exo: 20 } }, 'Tu deviens un mutant géant.', 30, 25), 'Monstre.'],
  ['roquette', 'Roquette', 3, 0xff7030, 'carburant', 'feu', pj('Roquette', { v: 40, g: .02, impact: { rayon: 4, deg: 50, pousse: 22, brule: 1, explo: true } }, 'Tir de roquette.', 22, 1.2), 'Propulsée.'],
  ['technomancie', 'Technomancie', 3, 0x60ffc0, 'processeur', 'arcane', zo('Technomancie', { soi: true, instant: true, rayon: 14, eff: { possession: 8 } }, 'Les ennemis proches passent dans ton camp.', 40, 20), 'Magie des machines.'],
  ['gaz_innervant', 'Gaz innervant', 3, 0xb0d040, 'neurotoxine', 'gaz', zo('Gaz innervant', { rayon: 6, duree: 10, eff: { immobilise: .6, poison: 1.4 } }, 'Paralysant et mortel.'), 'Gaz de combat.'],
  // ----- niveau 4 -----
  ['bombe_sale', 'Bombe sale', 4, 0x9aff40, 'radiation', 'explosion', sp('Bombe sale', 'nuke', { rayon: 9, deg: 90, delai: 1, radiation: 20, echelle: .5 }, 'Explosion et zone radioactive.', 40, 10), 'Sale.'],
  ['missile', 'Missile', 4, 0xff6040, 'roquette', 'processeur', pj('Missile guidé', { v: 30, tete: 1, taille: .3, impact: { rayon: 5, deg: 70, pousse: 30, brule: 1, explo: true } }, 'Suit la cible verrouillée.', 30, 2), 'Guidé.'],
  ['electroaimant', 'Électroaimant', 4, 0xff5070, 'magnetisme', 'batterie', S('Électroaimant', 'cone', 20, 0, { canal: true, portee: 32, angle: .4, eff: { attireMetal: 90 } }, 'Grue magnétique géante.'), 'Aimant géant.'],
  ['antigravite', 'Antigravité', 4, 0x9080ff, 'gravite', 'accelerateur', soi('Antigravité', { bonus: { vol: 20 } }, 'Tu voles 20 s (Espace pour monter, Ctrl pour descendre).', 30, 25), 'Défie la gravité.'],
  ['coeur_critique', 'Cœur critique', 4, 0x60ff60, 'plutonium', 'reacteur', zo('Fusion du cœur', { soi: true, rayon: 6, duree: 6, suit: true, eff: { brule: 1, deg: 30 } }, 'Tout fond autour de toi.', 36, 10), 'Point de fusion.'],
  ['cyborg', 'Cyborg', 4, 0xb0c0d0, 'mutant', 'implant', soi('Cyborg', { bonus: { peau: 15, vitesse: 15, exo: 15 } }, 'Corps mi-machine.', 36, 25), 'Homme-machine.'],
  ['essaim', 'Essaim', 4, 0xb0b0c0, 'nanites', 'tempete', zo('Essaim', { rayon: 5, duree: 10, eff: { corrode: 2, deg: 12 } }, 'Nanites qui dévorent tout.'), 'Nuée.'],
  ['peste', 'Peste', 4, 0x80a030, 'epidemie', 'mort', zo('Peste', { rayon: 12, duree: 12, eff: { poison: 2 } }, 'Maladie mortelle sur la zone.', 40, 10), 'Fléau.'],
  ['horde', 'Horde', 4, 0x608040, 'zombie', 'clone', sp('Horde', 'invoque', { type: 'brute', nb: 6, duree: 25, zombie: true }, 'Six zombies à tes ordres.', 45, 20), 'Armée des morts.'],
  ['cryo_bombe', 'Cryo-bombe', 4, 0xd0f8ff, 'cryogenie', 'explosion', zo('Cryo-bombe', { delai: .4, instant: true, rayon: 10, ciel: 'glace', eff: { gele: 1.6, deg: 30, pousse: 10 } }, 'Explosion qui gèle tout.', 40, 8), 'Hiver instantané.'],
  ['ia', 'IA', 4, 0x60e0ff, 'processeur', 'esprit', sp('IA alliée', 'tourelle', { modele: 'drone', nb: 2, duree: 40, cadence: .25, deg: 9 }, 'Deux drones très précis.', 36, 15), 'Intelligence.'],
  ['meteore', 'Météore', 4, 0xff8040, 'gravite', 'lave', zo('Météore', { delai: 1.6, instant: true, rayon: 6, ciel: 'meteore', eff: { deg: 90, pousse: 40, brule: 1 } }, 'Un météore tombe sur le point visé.', 40, 6), 'Pierre céleste.'],
  // ----- niveau 5 -----
  ['ogive', 'Ogive nucléaire', 5, 0xc0ff60, 'coeur_critique', 'explosion', sp('Nuke tactique', 'nuke', { rayon: 16, deg: 160, delai: 3, radiation: 15, pose: true, echelle: .7 }, 'Charge posée, minuteur de 3 s.', 60, 15), 'Arme nucléaire.'],
  ['fusion_nucleaire', 'Fusion nucléaire', 5, 0xfff080, 'coeur_critique', 'etoile', S('Rayon de fusion', 'rayon', 40, 0, { canal: true, portee: 45, largeur: .35, eff: { deg: 120, brule: 1, fond: 1, pousse: 4 } }, 'Rayon chaud comme le soleil.'), 'Énergie des étoiles.'],
  ['supernova', 'Supernova', 5, 0xffe0a0, 'singularite', 'soleil', zo('Supernova', { soi: true, instant: true, explo: true, rayon: 14, epargne: true, eff: { deg: 150, pousse: 60, brule: 1 } }, 'Tu exploses comme une étoile.', 70, 20), 'Mort d’une étoile.'],
  ['trou_de_ver', 'Trou de ver', 5, 0x8060ff, 'singularite', 'espace', S('Trou de ver', 'teleport', 30, 3, { portee: 140 }, 'Téléportation très lointaine.'), 'Raccourci de l’espace.'],
  ['titan', 'Titan', 5, 0xd0d0e0, 'ia', 'mecha', sp('Titan', 'tourelle', { modele: 'titan', nb: 1, duree: 40, cadence: .9, deg: 30 }, 'Robot géant allié.', 60, 30), 'Colosse.'],
  ['champ_de_force', 'Champ de force', 5, 0x90c0ff, 'antigravite', 'rempart', S('Champ de force', 'mur', 40, 20, { type: 'dome', rayon: 6, duree: 30, solide: true }, 'Dôme indestructible.'), 'Bouclier.'],
  ['satellite', 'Satellite', 5, 0xe0e0ff, 'missile', 'radio', zo('Satellite espion', { soi: true, instant: true, rayon: 200, eff: { marque: 60 } }, 'Tous les ennemis marqués 60 s.', 30, 30), 'Œil dans le ciel.'],
  ['apocalypse_zombie', 'Apocalypse zombie', 5, 0x507030, 'horde', 'epidemie', sp('Apocalypse zombie', 'invoque', { type: 'brute', nb: 10, duree: 30, zombie: true }, 'Dix zombies se lèvent.', 70, 30), 'Fin du monde.'],
  ['pluie_meteores', 'Pluie de météores', 5, 0xff7030, 'meteore', 'tempete', sp('Pluie de météores', 'pluie', { ciel: 'meteore', nb: 14, rayon: 22, duree: 6, eff: { deg: 70, pousse: 30, brule: 1 } }, 'Bombardement de météores.', 70, 20), 'Déluge de feu.'],
  ['nanoforge', 'Nanoforge', 5, 0xd0c0a0, 'essaim', 'forge', sp('Nanoforge', 'construit', { nb: 14 }, 'Fabrique des murs, des caisses et des barils.', 40, 10), 'Fabrique tout.'],
  ['stase', 'Stase', 5, 0xd0e0ff, 'chronofoudre', 'glace', soi('Stase', { stase: 8 }, 'Le temps s’arrête pour les autres 8 s.', 60, 30), 'Temps figé.'],
  // ----- niveau 6 -----
  ['bombe_atomique', 'Bombe atomique', 6, 0xd0ff80, 'ogive', 'missile', sp('Bombe atomique', 'nuke', { rayon: 30, deg: 300, delai: 4, radiation: 25, ciel: true, echelle: 1 }, 'Missile nucléaire : champignon et souffle.', 90, 30), 'Atome déchaîné.'],
  ['laser_orbital', 'Laser orbital', 6, 0xff4060, 'satellite', 'laser', sp('Laser orbital', 'orbital', { duree: 8, rayon: 2.5, eff: { deg: 140, brule: 1, pousse: 6 } }, 'Rayon depuis l’espace, tu le diriges.', 70, 20), 'Arme spatiale.'],
  ['soleil_artificiel', 'Soleil artificiel', 6, 0xffd060, 'fusion_nucleaire', 'arcane', zo('Soleil artificiel', { rayon: 20, duree: 30, soleilFixe: true, eff: { deg: 4, brule: .15 } }, 'Un soleil au-dessus de la zone.', 60, 40), 'Lumière éternelle.'],
  ['boucle_temporelle', 'Boucle temporelle', 6, 0xe0d0a0, 'stase', 'temps', soi('Boucle temporelle', { retour: 6 }, 'Retour 6 s en arrière (position et vie).', 40, 20), 'Le temps boucle.'],
  ['usine_autonome', 'Usine autonome', 6, 0xa09080, 'nanoforge', 'robot', sp('Usine autonome', 'tourelle', { modele: 'usine', nb: 1, duree: 40, cadence: 4, deg: 7 }, 'Fabrique des drones en continu.', 70, 40), 'Production.'],
  ['portail', 'Portail', 6, 0x9a70ff, 'trou_de_ver', 'prisme', sp('Portail', 'portail', { duree: 40 }, 'Deux portails reliés : ici et au point visé.', 40, 10), 'Passage.'],
  ['hiver_nucleaire', 'Hiver nucléaire', 6, 0xc0c8d0, 'ogive', 'blizzard', zo('Hiver nucléaire', { rayon: 40, duree: 30, sol: 'glace', eff: { gele: .15, poison: .3 }, visuel: 'hiver' }, 'Neige grise et froid partout.', 70, 40), 'Ciel noir.'],
  ['magnetar', 'Magnétar', 6, 0xff4080, 'supernova', 'magnetisme', zo('Magnétar', { duree: 6, rayon: 60, eff: { attireMetal: 25 } }, 'Tout le métal est aspiré vers un point.', 60, 20), 'Étoile magnétique.'],
  // ----- niveau 7 -----
  ['bombe_h', 'Bombe H', 7, 0xffffa0, 'bombe_atomique', 'fusion_nucleaire', sp('Bombe H', 'nuke', { rayon: 45, deg: 500, delai: 5, radiation: 30, ciel: true, echelle: 1.4 }, 'Rase tout un quartier.', 120, 45), 'Fusion thermonucléaire.'],
  ['barres_divines', 'Barres divines', 7, 0xe0e8f0, 'laser_orbital', 'metal', sp('Barres divines', 'pluie', { ciel: 'barre', nb: 8, rayon: 30, duree: 4, cibles: true, eff: { deg: 150, pousse: 40 } }, 'Barres de métal lâchées depuis l’orbite.', 80, 25), 'Bombardement cinétique.'],
  ['dimension_de_poche', 'Dimension de poche', 7, 0x7050c0, 'portail', 'espace', sp('Dimension de poche', 'poche', { duree: 30 }, 'Ouvre ton repaire au-dessus du monde.', 50, 30), 'Ailleurs.'],
  ['moteur_de_distorsion', 'Moteur de distorsion', 7, 0x90a0ff, 'portail', 'moteur', soi('Moteur de distorsion', { bonus: { vitesse: 10, intangible: 3 } }, 'Vitesse folle, traverse la matière.', 50, 20), 'Vitesse impossible.'],
  ['age_de_glace', 'Âge de glace', 7, 0xe8f8ff, 'hiver_nucleaire', 'blizzard', zo('Âge de glace', { rayon: 90, duree: 40, sol: 'glace', gelBassin: true, eff: { gele: .25 }, visuel: 'hiver' }, 'Toute l’arène gèle, le bassin aussi.', 90, 60), 'Glaciation.'],
  ['esprit_ruche', 'Esprit-ruche', 7, 0x90f0e0, 'usine_autonome', 'esprit', zo('Esprit-ruche', { soi: true, instant: true, rayon: 45, eff: { possession: 20 } }, 'Tous les ennemis proches t’obéissent.', 90, 40), 'Conscience unique.'],
  ['machine_temporelle', 'Machine temporelle', 7, 0xd8c890, 'boucle_temporelle', 'engrenage', soi('Machine temporelle', { retour: 12, soin: 100 }, 'Retour 12 s en arrière, vie pleine.', 70, 40), 'Voyage dans le temps.'],
  // ----- niveau 8 -----
  ['bombe_tsar', 'Bombe tsar', 8, 0xffffff, 'bombe_h', 'explosion', sp('Bombe tsar', 'nuke', { rayon: 70, deg: 900, delai: 6, radiation: 35, ciel: true, echelle: 2 }, 'La plus grosse bombe : rase toute l’arène.', 160, 60), 'Démesure.'],
  ['gelee_grise', 'Gelée grise', 8, 0x9090a0, 'esprit_ruche', 'nanites', zo('Gelée grise', { rayon: 2, croit: 18, duree: 20, eff: { desintegre: 1, deg: 25, corrode: 2 }, visuel: 'gelee' }, 'Des nanites dévorent tout en s’étendant.', 90, 40), 'Dévore tout.'],
  ['effacement', 'Effacement', 8, 0x101010, 'machine_temporelle', 'neant', pj('Effacement', { v: 50, taille: .25, impact: { rayon: 1.5, efface: 1 } }, 'La cible disparaît comme si elle n’avait jamais existé.', 80, 12), 'Néant temporel.'],
  ['impact_comete', 'Impact de comète', 8, 0xa0e0ff, 'barres_divines', 'glace', zo('Impact de comète', { delai: 3, instant: true, rayon: 20, ciel: 'comete', eff: { deg: 300, pousse: 80, gele: .5 } }, 'Cratère géant.', 130, 50), 'Venue du ciel.'],
  ['invasion', 'Invasion dimensionnelle', 8, 0x6030a0, 'dimension_de_poche', 'cauchemar', sp('Invasion', 'invoque', { type: 'monstre', nb: 8, duree: 40, hostiles: true }, 'Des créatures d’ailleurs attaquent tout le monde.', 80, 40), 'Autre dimension.'],
  // ----- niveau 9 -----
  ['antimatiere', 'Antimatière', 9, 0xf0f0ff, 'bombe_tsar', 'accelerateur', sp('Antimatière', 'nuke', { rayon: 60, deg: 2000, delai: 2, annihile: true, echelle: 1.8 }, 'Annihile tout, sans radiations.', 200, 80), 'Matière inversée.'],
  ['extinction', 'Extinction', 9, 0x805030, 'impact_comete', 'peste', sp('Extinction', 'pluie', { ciel: 'meteore', nb: 24, rayon: 60, duree: 10, peste: true, eff: { deg: 90, pousse: 30, brule: 1 } }, 'Météores et peste sur toute l’arène.', 180, 80), 'Fin de la vie.'],
  ['fusion_des_mondes', 'Fusion des mondes', 9, 0xb080ff, 'invasion', 'moteur_de_distorsion', sp('Fusion des mondes', 'melange', { duree: 12 }, 'Le monde se mélange : tout est téléporté au hasard.', 150, 60), 'Réalités mêlées.'],
  ['dieu_machine', 'Dieu-machine', 9, 0xfff0d0, 'gelee_grise', 'sacre', sp('Dieu-machine', 'tourelle', { modele: 'colosse', nb: 1, duree: 45, cadence: .5, deg: 60 }, 'Une entité robotique colossale combat pour toi.', 200, 90), 'Divinité mécanique.'],
  // ----- niveau 10 : les ultimes -----
  ['big_bang', 'Big Bang', 10, 0xffffff, 'antimatiere', 'singularite', sp('Big Bang', 'bigbang', { rayon: 55 }, 'Tout disparaît, puis un nouveau terrain naît.', 300, 120), 'Commencement.'],
  ['genese', 'Genèse', 10, 0x9aff9a, 'dieu_machine', 'vie', sp('Genèse', 'genese', { rayon: 14 }, 'Fait naître une colline, une forêt et des ressources.', 250, 90), 'Création.'],
  ['ascension', 'Ascension', 10, 0xfff8c0, 'dieu_machine', 'esprit', soi('Ascension', { bonus: { ascension: 25, vol: 25, intangible: 25 } }, 'Être divin 25 s : vol, invincible, sorts gratuits.', 250, 120), 'Divinité.'],
  ['apocalypse', 'Apocalypse', 10, 0xff3010, 'extinction', 'bombe_tsar', sp('Apocalypse', 'pluie', { ciel: 'meteore', nb: 40, rayon: 65, duree: 14, peste: true, nukes: 3, eff: { deg: 120, pousse: 40, brule: 1 } }, 'Bombes, météores et peste en même temps.', 300, 150), 'Fin du monde.'],
  ['fin_des_temps', 'Fin des temps', 10, 0xd8d0ff, 'fusion_des_mondes', 'machine_temporelle', soi('Fin des temps', { stase: 20 }, 'Le temps s’arrête pour tous sauf toi pendant 20 s.', 280, 120), 'Arrêt du temps.'],
];

/* traits des éléments scientifiques de base */
const BASE = {
  atome: [.3, .4, .2, 1, -.2, .4], molecule: [.1, .3, .4, .4, .2, 0], circuit: [.1, .1, .3, .8, 0, .8], cellule: [0, .2, .2, .3, 1, .1], engrenage: [0, .8, .5, .4, 0, .6],
};
let ok = 0;
for (const [id, nom, niv, col, a, b, sort, desc] of L) {
  const sid = 's10_' + id; SORTS[sid] = sort;
  let traits = BASE[id];
  if (!traits) {
    const A = ELEMENTS[a], B = ELEMENTS[b];
    traits = A.traits.map((v, i) => Math.max(-1, Math.min(1, (v + B.traits[i]) / 1.6)));
    RECETTES[cle(a, b)] = id;
  }
  ELEMENTS[id] = { nom, niv, col, traits, sorts: [sid], desc };
  ok++;
}
export const NB_SCIENCE = ok;
