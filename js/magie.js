/* magie.js — éléments, fusions, sorts et grimoire (d'après docs/MAGIE.md et docs/EQUILIBRAGE.md).
   - Chaque élément a 6 traits : chaleur, masse, mouvement, énergie, vie, ordre.
   - Une fusion de deux éléments (de base ou déjà fusionnés) donne l'élément de la recette, ou un élément GÉNÉRÉ
     à partir des traits additionnés (fusions infinies).
   - Niveau d'une fusion = niveau du plus haut ingrédient + 1.
   - Écrire une fusion demande une maîtrise ≥ 10 × niveau dans chaque ingrédient (sauf en mode test). */
import { hash } from './util.js';

export const TRAITS = ['Chaleur', 'Masse', 'Mouvement', 'Énergie', 'Vie', 'Ordre'];

/* ---------- éléments ---------- */
const E = (nom, niv, col, traits, sorts, desc) => ({ nom, niv, col, traits, sorts, desc });
export const ELEMENTS = {
  // niveau 1
  feu: E('Feu', 1, 0xff6a1a, [1, 0, .3, .8, -.2, .2], ['boule_feu', 'souffle_ardent', 'mur_flammes'], 'Brûle ce qui est inflammable, se propage.'),
  eau: E('Eau', 1, 0x2f8cff, [-.3, .5, .6, .1, .4, 0], ['jet_eau', 'bulle'], 'Pousse, éteint le feu, mouille (et conduit la foudre).'),
  terre: E('Terre', 1, 0xa07a4a, [0, 1, -.3, .1, .2, 0], ['pilier', 'jet_roche', 'mur_pierre'], 'Masse et impact : piliers, rochers, murs.'),
  air: E('Air', 1, 0xcfe9ff, [0, -.6, 1, .3, .1, 0], ['bourrasque', 'aspiration', 'pas_du_vent'], 'Souffle, aspire, porte le corps.'),
  lumiere: E('Lumière', 1, 0xfff1a8, [.3, -.5, .5, .7, .5, 1], ['eclat', 'flash'], 'Aveugle, révèle, blesse les ombres.'),
  ombre: E('Ombre', 1, 0x7a3fd0, [-.2, .2, .2, .4, -.6, -1], ['liens', 'pas_ombre'], 'Entrave et se faufile.'),
  // niveau 2
  plasma: E('Plasma', 2, 0xff4fd8, [1, 0, .5, 1, -.3, .3], ['lance_plasma', 'nova_plasma'], 'Fait fondre le métal, perce.'),
  vapeur: E('Vapeur', 2, 0xd8e4ea, [.5, .1, .7, .4, .1, 0], ['brouillard_brulant', 'propulsion'], 'Brûlante et aveuglante.'),
  lave: E('Lave', 2, 0xff3d00, [1, 1, .1, .6, -.3, 0], ['coulee_lave'], 'Coule, brûle, durcit en roche.'),
  foudre: E('Foudre', 2, 0x8fd0ff, [.4, -.2, .9, 1, -.1, .2], ['eclair', 'foudre_celeste'], 'Saute de cible en cible, suit l’eau et le métal.'),
  soleil: E('Soleil', 2, 0xffd25a, [.9, -.3, .4, .9, .3, .9], ['eruption_solaire'], 'Colonne de feu venue du ciel.'),
  cendre: E('Cendre', 2, 0x8a6a5a, [.6, .2, .3, .4, -.5, -.5], ['pluie_cendres'], 'Braises qui aveuglent et rongent.'),
  maree: E('Marée', 2, 0x1f6fff, [-.4, 1, 1, .2, .5, 0], ['raz_maree', 'geyser'], 'Vagues et geysers.'),
  nature: E('Nature', 2, 0x5fbf3a, [-.1, .7, .1, .2, 1, .2], ['racines', 'haie_ronces'], 'Racines et ronces.'),
  glace: E('Glace', 2, 0x9fe6ff, [-1, .3, .6, .2, .2, .1], ['javelot_glace', 'verglas', 'prison_glace'], 'Gèle, fige, rend le sol glissant.'),
  vie: E('Vie', 2, 0x7dffb0, [0, 0, .3, .5, 1, .5], ['soin', 'regeneration'], 'Soigne.'),
  poison: E('Poison', 2, 0x8be03a, [-.1, .3, .4, .3, -.8, -.4], ['nuage_toxique'], 'Empoisonne la zone.'),
  metal: E('Métal', 2, 0xb8c2cc, [0, 1, -.2, .3, 0, .2], ['peau_metal', 'pluie_acier'], 'Dureté et lames.'),
  sable: E('Sable', 2, 0xe0c080, [.2, .5, .7, .2, 0, 0], ['tempete_sable', 'sables_mouvants'], 'Aveugle, enlise.'),
  cristal: E('Cristal', 2, 0xb8a8ff, [0, .6, 0, .5, .2, .8], ['dome_cristal', 'cristallisation'], 'Protège, rend les choses fragiles.'),
  mort: E('Mort', 2, 0x5a6a5a, [-.2, .5, -.2, .3, -1, -.3], ['drain_vie'], 'Vole la vie.'),
  tempete: E('Tempête', 2, 0xa8c8e8, [0, -.6, 1, .6, 0, -.2], ['tornade'], 'Tornade qui aspire tout.'),
  illusion: E('Illusion', 2, 0xff9ae6, [.1, -.6, .6, .5, .3, .4], ['mirage'], 'Doubles trompeurs.'),
  brume: E('Brume', 2, 0x9a9ab8, [-.1, -.2, .6, .3, -.2, -.6], ['ecran_brume', 'forme_brume'], 'Cache et rend intangible.'),
  sacre: E('Sacré', 2, 0xfff6d0, [.3, -.3, .3, .7, .8, 1], ['rayon_sacre', 'sanctuaire'], 'Soigne les alliés, brûle les ennemis.'),
  arcane: E('Arcane', 2, 0xb06bff, [0, -.2, .5, 1, 0, 0], ['missiles_arcanes'], 'Énergie pure, projectiles chercheurs.'),
  neant: E('Néant', 2, 0x30204a, [-.3, .6, .1, .6, -.8, -1], ['sphere_neant'], 'Désintègre.'),
  // niveau 3
  magnetisme: E('Magnétisme', 3, 0xff5a5a, [.2, .6, .6, 1, -.1, .2], ['aimant'], 'Attire ou repousse le métal.'),
  blizzard: E('Blizzard', 3, 0xd6f2ff, [-1, -.2, 1, .4, .1, 0], ['blizzard'], 'Tempête de neige qui gèle tout.'),
  gravite: E('Gravité', 3, 0x6a5aff, [0, 1, .2, .8, 0, .3], ['apesanteur', 'ecrasement'], 'Fait flotter ou écrase.'),
  espace: E('Espace', 3, 0x8a6bff, [0, -.8, 1, .8, 0, .5], ['teleportation'], 'Téléportation.'),
  temps: E('Temps', 3, 0xe8d8a0, [0, .3, -.5, .9, 0, .8], ['ralenti'], 'Ralentit le monde.'),
  obsidienne: E('Obsidienne', 3, 0x40304a, [.6, 1, .3, .5, -.3, 0], ['lames_obsidienne'], 'Éventail de lames de verre noir.'),
  prisme: E('Prisme', 3, 0xffffff, [.2, .1, .4, .9, .3, 1], ['laser_prismatique'], 'Rayon qui se divise.'),
  orage: E('Orage', 3, 0x7fb0ff, [.3, -.1, .9, 1, 0, 0], ['nuage_orage'], 'Un nuage foudroie la zone.'),
  mecanique: E('Mécanique', 3, 0xc0a070, [0, .9, .3, .6, .6, .3], ['animation'], 'Donne vie à un objet.'),
  miroir: E('Miroir', 3, 0xd0f0ff, [0, .3, .2, .6, .2, .9], ['miroir'], 'Renvoie les projectiles.'),
  plume: E('Plume', 3, 0xf0f8ff, [0, -1, .8, .2, .6, .2], ['planer'], 'Légèreté.'),
  etoile: E('Étoile', 3, 0xffe680, [1, -.2, .4, 1, .2, .8], ['etoile'], 'Une petite étoile brûlante t’accompagne.'),
  explosion: E('Explosion', 3, 0xff8a2a, [1, .2, .8, 1, -.4, -.2], ['detonation'], 'Grosse détonation.'),
  acide: E('Acide', 3, 0xaaff2a, [.4, .2, .4, .4, -.8, -.4], ['jet_acide'], 'Ronge le métal et les armures.'),
  son: E('Son', 3, 0xe0e0ff, [0, .3, 1, .6, 0, .2], ['cri_sonique'], 'Brise les vitres, assomme.'),
  sang: E('Sang', 3, 0xd01030, [.2, .3, .4, .6, .4, -.6], ['frenesie'], 'Frénésie : vitesse et force contre la vie.'),
  esprit: E('Esprit', 3, 0xb0f0ff, [0, -.5, .3, .6, 0, .3], ['possession'], 'Prend le contrôle d’un ennemi.'),
  spores: E('Spores', 3, 0xc0e040, [-.1, .4, .3, .2, .2, -.4], ['spores'], 'Les ennemis se trompent de cible.'),
  petrification: E('Pétrification', 3, 0x9a9a8a, [-.2, 1, -.6, .3, -.5, .3], ['petrification'], 'Change la cible en statue.'),
  velocite: E('Vélocité', 3, 0x80e0ff, [.4, -.6, 1, 1, .1, .2], ['sprint_eclair'], 'Vitesse foudroyante.'),
  cauchemar: E('Cauchemar', 3, 0x50205a, [-.2, -.4, .4, .5, -.3, -.6], ['terreur'], 'Les ennemis fuient.'),
  rouille: E('Rouille', 3, 0xb0582a, [0, .7, -.3, .3, -.2, 0], ['rouille'], 'Ronge le métal.'),
  rempart: E('Rempart', 3, 0xfff0b0, [.1, 1, -.4, .5, .5, 1], ['rempart'], 'Dôme protecteur.'),
  // niveau 4
  telekinesie: E('Télékinésie', 4, 0xa080ff, [0, .5, 1, .8, 0, .3], ['main_invisible'], 'Attrape, porte et lance les objets.'),
  singularite: E('Singularité', 4, 0x200830, [-.3, 1, .3, 1, -.8, -1], ['trou_noir'], 'Aspire tout, puis implose.'),
  vampirisme: E('Vampirisme', 4, 0x900020, [-.1, .4, .4, .7, -.4, -.8], ['morsure'], 'Vole beaucoup de vie.'),
  chronofoudre: E('Chronofoudre', 4, 0xc8b0ff, [.3, .1, .4, 1, 0, .6], ['chronofoudre'], 'Éclairs qui frappent là où l’ennemi sera.'),
};

/* ---------- recettes (clé = ingrédients triés) ---------- */
const RC = [
  ['feu', 'feu', 'plasma'], ['feu', 'eau', 'vapeur'], ['feu', 'terre', 'lave'], ['feu', 'air', 'foudre'], ['feu', 'lumiere', 'soleil'], ['feu', 'ombre', 'cendre'],
  ['eau', 'eau', 'maree'], ['eau', 'terre', 'nature'], ['eau', 'air', 'glace'], ['eau', 'lumiere', 'vie'], ['eau', 'ombre', 'poison'],
  ['terre', 'terre', 'metal'], ['terre', 'air', 'sable'], ['terre', 'lumiere', 'cristal'], ['terre', 'ombre', 'mort'],
  ['air', 'air', 'tempete'], ['air', 'lumiere', 'illusion'], ['air', 'ombre', 'brume'],
  ['lumiere', 'lumiere', 'sacre'], ['lumiere', 'ombre', 'arcane'], ['ombre', 'ombre', 'neant'],
  ['foudre', 'metal', 'magnetisme'], ['glace', 'tempete', 'blizzard'], ['arcane', 'terre', 'gravite'], ['arcane', 'air', 'espace'], ['arcane', 'sable', 'temps'],
  ['lave', 'eau', 'obsidienne'], ['cristal', 'lumiere', 'prisme'], ['vapeur', 'foudre', 'orage'], ['metal', 'vie', 'mecanique'], ['cristal', 'illusion', 'miroir'],
  ['air', 'vie', 'plume'], ['soleil', 'plasma', 'etoile'], ['feu', 'vapeur', 'explosion'], ['poison', 'feu', 'acide'], ['air', 'metal', 'son'],
  ['vie', 'ombre', 'sang'], ['vie', 'mort', 'esprit'], ['nature', 'poison', 'spores'], ['cristal', 'mort', 'petrification'], ['foudre', 'air', 'velocite'],
  ['illusion', 'ombre', 'cauchemar'], ['metal', 'eau', 'rouille'], ['sacre', 'terre', 'rempart'],
  ['gravite', 'air', 'telekinesie'], ['gravite', 'neant', 'singularite'], ['sang', 'mort', 'vampirisme'], ['temps', 'foudre', 'chronofoudre'],
];
export const cle = (a, b) => [a, b].sort().join('+');
export const RECETTES = {}; for (const [a, b, r] of RC) RECETTES[cle(a, b)] = r;

/* ---------- sorts ----------
   forme : projectile | rayon | cone | zone | mur | pilier | chaine | soi | teleport | singularite | vague | invocation | tornade | saisie | animation
   effets (eff) : deg, brule, gele, mouille, elec, poison, soin, pousse, leve, attire, immobilise, aveugle, ralentit, petrifie,
                  desintegre, fond, brise, vol, corrode, peur, apesanteur, possession, confusion */
const S = (nom, forme, cout, recharge, p, desc) => ({ nom, forme, cout, recharge, p, desc });
export const SORTS = {
  boule_feu: S('Boule de feu', 'projectile', 14, .55, { v: 30, g: .12, taille: .32, impact: { rayon: 3.4, deg: 34, pousse: 14, brule: 1, explo: true } }, 'Explose et enflamme ce qu’elle touche.'),
  souffle_ardent: S('Souffle ardent', 'cone', 22, 0, { canal: true, portee: 9, angle: .42, eff: { deg: 26, brule: .9 } }, 'Cône de flammes tant qu’on maintient.'),
  mur_flammes: S('Mur de flammes', 'mur', 24, 3, { type: 'feu', longueur: 9, hauteur: 2.2, duree: 9, eff: { deg: 22, brule: 1 } }, 'Une ligne de feu barre le passage.'),
  jet_eau: S('Jet d’eau', 'cone', 12, 0, { canal: true, portee: 13, angle: .16, eff: { pousse: 26, mouille: 1, eteint: 1, deg: 2 } }, 'Repousse, éteint les feux, mouille.'),
  bulle: S('Bulle', 'projectile', 16, 1.2, { v: 16, g: 0, taille: .5, impact: { rayon: 0, bulle: 3.5, mouille: 1 } }, 'Enferme la cible dans une bulle qui flotte.'),
  pilier: S('Pilier', 'pilier', 18, 1.2, { rayon: 1.3, hauteur: 4, leve: 16, eff: { deg: 18 } }, 'Une colonne de roche jaillit sous la cible.'),
  jet_roche: S('Jet de roche', 'projectile', 14, .8, { v: 26, g: 1, taille: .45, roche: true, impact: { rayon: 1.2, deg: 30, pousse: 16 } }, 'Arrache un bloc du sol et le lance.'),
  mur_pierre: S('Mur de pierre', 'mur', 20, 4, { type: 'pierre', longueur: 5, hauteur: 3, duree: 25, solide: true }, 'Mur de couverture.'),
  bourrasque: S('Bourrasque', 'cone', 14, .8, { portee: 14, angle: .5, eff: { pousse: 42, leve: 9 } }, 'Un souffle balaie gens et objets.'),
  aspiration: S('Aspiration', 'cone', 14, .8, { portee: 16, angle: .4, eff: { attire: 28 } }, 'Attire tout ce qui est devant.'),
  pas_du_vent: S('Pas du vent', 'soi', 12, 8, { bonus: { plume: 20 } }, 'Double saut pendant 20 s.'),
  eclat: S('Éclat', 'projectile', 9, .3, { v: 55, g: 0, taille: .16, impact: { rayon: 0, deg: 16, aveugle: 1.5 } }, 'Trait de lumière rapide qui éblouit.'),
  flash: S('Flash', 'zone', 16, 4, { soi: true, instant: true, rayon: 11, eff: { aveugle: 3.5 } }, 'Aveugle tout le monde autour.'),
  liens: S('Liens d’ombre', 'projectile', 14, 1.5, { v: 40, g: 0, taille: .22, impact: { rayon: 1.5, immobilise: 3, deg: 8 } }, 'Des mains noires clouent la cible au sol.'),
  pas_ombre: S('Pas de l’ombre', 'teleport', 16, 1.5, { portee: 16 }, 'Téléportation courte.'),
  lance_plasma: S('Lance de plasma', 'rayon', 26, 0, { canal: true, portee: 32, largeur: .14, eff: { deg: 55, brule: .4, fond: 1 } }, 'Rayon continu qui fait fondre le métal.'),
  nova_plasma: S('Nova de plasma', 'zone', 34, 5, { soi: true, instant: true, rayon: 8, eff: { deg: 55, pousse: 30, brule: 1 } }, 'Explosion autour de soi.'),
  brouillard_brulant: S('Brouillard brûlant', 'zone', 22, 4, { rayon: 5, duree: 7, eff: { deg: 9, aveugle: .5 } }, 'Nuage de vapeur qui cache et ébouillante.'),
  propulsion: S('Propulsion', 'soi', 12, 2, { saut: 17 }, 'Jet de vapeur sous les pieds : énorme bond.'),
  coulee_lave: S('Coulée de lave', 'projectile', 26, 2.5, { v: 20, g: 1, taille: .45, impact: { rayon: 2, deg: 20, brule: 1, flaque: 'lave', duree: 10 } }, 'Laisse une flaque de lave brûlante.'),
  eclair: S('Éclair', 'chaine', 18, .6, { portee: 26, sauts: 3, eff: { deg: 34, elec: 1 } }, 'Frappe et rebondit sur 3 cibles.'),
  foudre_celeste: S('Foudre céleste', 'zone', 26, 3, { delai: .8, instant: true, rayon: 3.2, ciel: 'foudre', eff: { deg: 75, elec: 1, pousse: 18 } }, 'La foudre tombe sur le point visé.'),
  eruption_solaire: S('Éruption solaire', 'zone', 40, 6, { delai: 1.2, instant: true, rayon: 5, ciel: 'soleil', eff: { deg: 90, brule: 1, pousse: 24 } }, 'Colonne de feu venue du ciel.'),
  pluie_cendres: S('Pluie de cendres', 'zone', 22, 5, { rayon: 6, duree: 8, eff: { deg: 7, aveugle: .6, brule: .15 } }, 'Braises brûlantes qui aveuglent.'),
  raz_maree: S('Raz-de-marée', 'vague', 34, 5, { largeur: 10, vitesse: 13, duree: 2.2, eff: { pousse: 45, leve: 8, mouille: 1, eteint: 1 } }, 'Une vague balaie tout devant toi.'),
  geyser: S('Geyser', 'pilier', 18, 1.5, { rayon: 1.6, hauteur: 6, leve: 22, eau: true, eff: { mouille: 1, deg: 6 } }, 'L’eau jaillit du sol et projette en l’air.'),
  racines: S('Racines', 'zone', 18, 3, { rayon: 4, duree: 4, eff: { immobilise: 1.2 } }, 'Des racines attrapent les jambes.'),
  haie_ronces: S('Haie de ronces', 'mur', 22, 4, { type: 'ronces', longueur: 8, hauteur: 1.6, duree: 18, eff: { deg: 14, ralentit: 1 } }, 'Mur d’épines.'),
  javelot_glace: S('Javelot de glace', 'projectile', 12, .45, { v: 48, g: .05, taille: .2, glace: true, impact: { rayon: 0, deg: 28, gele: .45, pousse: 8 } }, 'Pic qui transperce et gèle.'),
  verglas: S('Verglas', 'zone', 20, 4, { rayon: 6, duree: 14, sol: 'glace', eff: { glisse: 1, gele: .05 } }, 'Le sol devient une patinoire.'),
  prison_glace: S('Prison de glace', 'projectile', 22, 2.5, { v: 30, g: 0, taille: .35, impact: { rayon: 1.2, gele: 1.2 } }, 'Fige la cible dans la glace.'),
  soin: S('Soin', 'soi', 20, 2, { soin: 40 }, 'Rend de la vie.'),
  regeneration: S('Régénération', 'soi', 24, 10, { bonus: { regen: 15 } }, 'Soigne lentement pendant 15 s.'),
  nuage_toxique: S('Nuage toxique', 'zone', 20, 4, { rayon: 5, duree: 10, eff: { poison: 1 } }, 'Gaz vert qui empoisonne.'),
  peau_metal: S('Peau de métal', 'soi', 22, 12, { bonus: { peau: 10 } }, '−70 % de dégâts, plus lent.'),
  pluie_acier: S('Pluie d’acier', 'zone', 30, 5, { delai: .6, instant: true, rayon: 4, ciel: 'acier', eff: { deg: 55, pousse: 8 } }, 'Des lames tombent du ciel.'),
  tempete_sable: S('Tempête de sable', 'zone', 22, 5, { rayon: 7, duree: 8, eff: { aveugle: .8, ralentit: 1, deg: 3 } }, 'Bouche la vue et ralentit.'),
  sables_mouvants: S('Sables mouvants', 'zone', 22, 5, { rayon: 4, duree: 7, eff: { ralentit: 1, enlise: 1 } }, 'Le sol aspire ce qui est dessus.'),
  dome_cristal: S('Dôme de cristal', 'mur', 26, 8, { type: 'dome', rayon: 3.2, duree: 12, solide: true }, 'Dôme qui arrête les balles jusqu’à rupture.'),
  cristallisation: S('Cristallisation', 'projectile', 18, 1.5, { v: 34, g: 0, taille: .25, impact: { rayon: 1.8, cristal: 1 } }, 'Rend les objets fragiles comme du verre.'),
  drain_vie: S('Drain de vie', 'rayon', 18, 0, { canal: true, portee: 18, largeur: .08, eff: { deg: 22, vol: .6 } }, 'Vole la vie de la cible.'),
  tornade: S('Tornade', 'tornade', 36, 6, { rayon: 4, duree: 8, vitesse: 4 }, 'Tornade qui aspire objets et gens.'),
  mirage: S('Mirage', 'invocation', 20, 8, { nb: 3, duree: 9 }, 'Trois doubles attirent les tirs.'),
  ecran_brume: S('Écran de brume', 'zone', 16, 4, { soi: true, rayon: 6, duree: 8, eff: { cache: 1 } }, 'Nuage épais : les ennemis ne te voient plus.'),
  forme_brume: S('Forme de brume', 'soi', 20, 8, { bonus: { intangible: 4 } }, 'Intangible pendant 4 s.'),
  rayon_sacre: S('Rayon sacré', 'rayon', 20, 0, { canal: true, portee: 24, largeur: .12, eff: { deg: 30, soinAllie: 30 } }, 'Blesse les ennemis, soigne les alliés.'),
  sanctuaire: S('Sanctuaire', 'zone', 30, 12, { soi: true, rayon: 6, duree: 10, eff: { soinAllie: 8 } }, 'Zone qui soigne.'),
  missiles_arcanes: S('Missiles arcanes', 'projectile', 16, .7, { v: 26, g: 0, taille: .2, nb: 3, ecart: .35, tete: 1, impact: { rayon: .8, deg: 15, pousse: 6 } }, 'Trois projectiles chercheurs.'),
  sphere_neant: S('Sphère du néant', 'singularite', 30, 5, { rayon: 4, duree: 2.5, force: 20, fin: 0 }, 'Désintègre ce qui est au centre.'),
  aimant: S('Aimant', 'cone', 16, 0, { canal: true, portee: 22, angle: .35, eff: { attireMetal: 40 } }, 'Attire tout ce qui est en métal.'),
  blizzard: S('Blizzard', 'zone', 36, 6, { rayon: 9, duree: 9, eff: { gele: .25, deg: 5, pousse: 3 }, sol: 'glace' }, 'Tempête de neige.'),
  apesanteur: S('Apesanteur', 'zone', 28, 5, { rayon: 7, duree: 7, eff: { apesanteur: 1 } }, 'Tout flotte dans la zone.'),
  ecrasement: S('Écrasement', 'zone', 28, 4, { instant: true, rayon: 3, eff: { ecrase: 1, deg: 40 } }, 'Gravité ×10 sur la zone visée.'),
  teleportation: S('Téléportation', 'teleport', 22, 2, { portee: 45 }, 'Se téléporter au point visé.'),
  ralenti: S('Ralenti', 'soi', 34, 15, { ralenti: 5 }, 'Le monde ralentit pendant 5 s.'),
  lames_obsidienne: S('Lames d’obsidienne', 'projectile', 20, .9, { v: 40, g: .1, taille: .2, nb: 5, ecart: .5, lame: true, impact: { rayon: 0, deg: 22, saigne: 1 } }, 'Éventail de lames.'),
  laser_prismatique: S('Laser prismatique', 'rayon', 28, 0, { canal: true, portee: 30, largeur: .1, divise: 4, eff: { deg: 40, brule: .2 } }, 'Rayon qui se divise sur les surfaces.'),
  nuage_orage: S('Nuage d’orage', 'zone', 34, 7, { rayon: 7, duree: 9, nuage: true, eff: { frappe: 1 } }, 'Un nuage foudroie ce qui est dessous.'),
  animation: S('Animation', 'animation', 26, 8, { duree: 15 }, 'L’objet visé s’anime et attaque tes ennemis.'),
  miroir: S('Miroir', 'soi', 22, 10, { bonus: { miroir: 6 } }, 'Renvoie les projectiles pendant 6 s.'),
  planer: S('Planer', 'soi', 12, 10, { bonus: { planer: 25, plume: 25 } }, 'Maintiens Espace en l’air pour planer.'),
  etoile: S('Étoile', 'soi', 36, 14, { bonus: { etoile: 12 } }, 'Une étoile tourne autour de toi et brûle les proches.'),
  detonation: S('Détonation', 'zone', 40, 5, { delai: .5, instant: true, rayon: 6, explo: true, eff: { deg: 80, pousse: 40, brule: 1 } }, 'Grosse explosion au point visé.'),
  jet_acide: S('Jet d’acide', 'projectile', 16, .8, { v: 30, g: .5, taille: .3, impact: { rayon: 1.6, deg: 18, corrode: 1, poison: .5 } }, 'Ronge le métal et les armures.'),
  cri_sonique: S('Cri sonique', 'cone', 22, 2.5, { portee: 16, angle: .6, eff: { deg: 14, brise: 1, etourdit: 2, pousse: 14 } }, 'Brise les vitres et assomme.'),
  frenesie: S('Frénésie', 'soi', 10, 12, { bonus: { frenesie: 8 } }, 'Vitesse et dégâts ×1,6, mais on perd de la vie.'),
  possession: S('Possession', 'projectile', 30, 10, { v: 30, g: 0, taille: .25, impact: { rayon: 0, possession: 10 } }, 'L’ennemi touché se bat pour toi 10 s.'),
  spores: S('Spores', 'zone', 26, 7, { rayon: 6, duree: 8, eff: { confusion: 1 } }, 'Les ennemis s’attaquent entre eux.'),
  petrification: S('Pétrification', 'projectile', 26, 5, { v: 28, g: 0, taille: .3, impact: { rayon: 0, petrifie: 6 } }, 'Change la cible en statue 6 s.'),
  sprint_eclair: S('Sprint éclair', 'soi', 14, 8, { bonus: { vitesse: 6 } }, 'Course à toute vitesse pendant 6 s.'),
  terreur: S('Terreur', 'zone', 28, 8, { soi: true, instant: true, rayon: 12, eff: { peur: 5 } }, 'Les ennemis fuient.'),
  rouille: S('Rouille', 'projectile', 14, 1, { v: 30, g: .2, taille: .25, impact: { rayon: 2, corrode: 1.5 } }, 'Ronge le métal jusqu’à le briser.'),
  rempart: S('Rempart', 'mur', 34, 14, { type: 'dome', rayon: 4, duree: 14, solide: true, dore: true }, 'Grand dôme protecteur.'),
  main_invisible: S('Main invisible', 'saisie', 4, 0, { canal: true, portee: 30 }, 'Maintiens pour attraper un objet ; relâche pour le lancer.'),
  trou_noir: S('Trou noir', 'singularite', 60, 12, { rayon: 12, duree: 4, force: 60, fin: 7 }, 'Aspire tout dans 12 m, puis implose.'),
  morsure: S('Morsure', 'rayon', 22, 0, { canal: true, portee: 10, largeur: .12, eff: { deg: 40, vol: 1 } }, 'Vole énormément de vie de près.'),
  chronofoudre: S('Chronofoudre', 'zone', 40, 7, { rayon: 12, duree: 4, nuage: true, eff: { frappe: 2 } }, 'Éclairs prédictifs sur tous les ennemis proches.'),
};

/* ---------- éléments générés (fusions inconnues) ---------- */
const PREF = [['Pyro', 'Cryo'], ['Litho', 'Aéro'], ['Kiné', 'Stase'], ['Électro', 'Torpo'], ['Bio', 'Nécro'], ['Lumi', 'Umbra']];
const SUFF = [['flamme', 'givre'], ['roc', 'souffle'], ['tourbillon', 'calme'], ['foudre', 'sommeil'], ['sève', 'cendre'], ['lueur', 'ombre']];
export function genere(a, b) {
  const A = ELEMENTS[a], B = ELEMENTS[b];
  const t = A.traits.map((v, i) => (v + B.traits[i]) / 1.6);
  const ord = t.map((v, i) => [Math.abs(v), i, v]).sort((x, y) => y[0] - x[0]);
  const [, i1, v1] = ord[0], [, i2, v2] = ord[1];
  const nom = PREF[i1][v1 >= 0 ? 0 : 1] + SUFF[i2][v2 >= 0 ? 0 : 1];
  const ca = A.col, cb = B.col;
  const col = (((((ca >> 16) & 255) + ((cb >> 16) & 255)) >> 1) << 16) | (((((ca >> 8) & 255) + ((cb >> 8) & 255)) >> 1) << 8) | (((ca & 255) + (cb & 255)) >> 1);
  const niv = Math.min(10, Math.max(A.niv, B.niv) + 1);
  const id = 'g_' + [a, b].sort().join('_');
  const k = 1 + (niv - 1) * .35;
  // forme et effets dérivés des traits
  const [ch, ma, mo, en, vi, or] = t, eff = {};
  if (ch > .2) eff.brule = Math.min(1, ch); if (ch < -.2) eff.gele = Math.min(1, -ch * .6);
  if (en > .3) eff.deg = Math.round(14 * en * k); if (ma > .4) { eff.pousse = Math.round(14 * ma * k); eff.deg = (eff.deg || 0) + Math.round(8 * ma * k); }
  if (mo > .5) eff.pousse = Math.round((eff.pousse || 0) + 12 * mo * k); if (vi < -.4) eff.vol = .4; if (vi > .5) eff.soinAllie = Math.round(10 * vi * k);
  if (or > .5) eff.aveugle = 1.2; if (or < -.5) eff.immobilise = 1.5; if (en > .7 && ch > .2) eff.elec = .6;
  if (!eff.deg && !eff.soinAllie) eff.deg = Math.round(10 * k);
  let sort;
  if (vi > .6 && en < .5) sort = S('Souffle de ' + nom, 'soi', 18, 3, { soin: Math.round(25 * k) }, 'Soin généré par la fusion.');
  else if (or < -.6) sort = S('Gouffre de ' + nom, 'singularite', 24 * k, 5, { rayon: 3 + niv * .5, duree: 2, force: 14 * k, fin: 0 }, 'Aspire et broie.');
  else if (mo > .7) sort = S('Vague de ' + nom, 'cone', 16 * k, 1, { portee: 12, angle: .45, eff }, 'Déferlante générée par la fusion.');
  else if (en > .8) sort = S('Arc de ' + nom, 'chaine', 16 * k, .8, { portee: 22, sauts: 2 + Math.floor(niv / 3), eff }, 'Décharge qui rebondit.');
  else if (ma > .7) sort = S('Météore de ' + nom, 'zone', 26 * k, 3, { delai: .7, instant: true, rayon: 3 + niv * .3, ciel: 'roche', eff }, 'Un bloc tombe du ciel.');
  else sort = S('Projectile de ' + nom, 'projectile', 14 * k, .6, { v: 32, g: .15, taille: .3, impact: { rayon: 2 + niv * .2, ...eff, explo: ch > .5 } }, 'Projectile généré par la fusion.');
  sort.genere = true;
  SORTS['s_' + id] = sort;
  const el = { nom, niv, col, traits: t, sorts: ['s_' + id], desc: 'Élément découvert par fusion : ' + A.nom + ' + ' + B.nom + '.', genere: true, de: [a, b] };
  ELEMENTS[id] = el;
  return id;
}
/* résultat d'une fusion (sans l'enregistrer comme découverte) */
export function fusion(a, b) {
  if (!ELEMENTS[a] || !ELEMENTS[b]) return null;
  const r = RECETTES[cle(a, b)];
  if (r) return r;
  const id = 'g_' + [a, b].sort().join('_');
  return ELEMENTS[id] ? id : genere(a, b);
}
export const niveauFusion = (a, b) => Math.min(10, Math.max(ELEMENTS[a].niv, ELEMENTS[b].niv) + 1);

/* ---------- glyphe d'un élément : tracé à reproduire à la souris (points dans [-1,1]) ---------- */
export function glyphe(id) {
  let h = hash(id + 'glyphe');
  const r = () => { h ^= h << 13; h ^= h >>> 17; h ^= h << 5; return ((h >>> 0) % 1000) / 1000; };
  const n = 4 + Math.floor(r() * 3), pts = [];
  let a = r() * 6.28;
  for (let i = 0; i < n; i++) { a += 1.2 + r() * 2.2; const rr = .35 + r() * .55; pts.push([Math.cos(a) * rr, Math.sin(a) * rr]); }
  return pts;
}

/* ---------- grimoire du joueur ---------- */
const SAUVE = 'arene_grimoire_v2';
export const GRIM = {
  test: true,                                   // mode test : tout est permis tout de suite
  manaInfini: true,                             // mana illimité
  pages: [], pagesMax: 6,
  maitrise: {}, connus: new Set(['feu', 'eau', 'terre', 'air', 'lumiere', 'ombre']),
  enchant: {},                                  // arme → [élément, …]
  capacite: 10,
};
export function charger() {
  try {
    const d = JSON.parse(localStorage.getItem(SAUVE) || 'null'); if (!d) return defaut();
    GRIM.test = d.test ?? true; GRIM.manaInfini = d.manaInfini ?? true; GRIM.maitrise = d.maitrise || {}; GRIM.enchant = d.enchant || {};
    for (const id of d.connus || []) { if (!ELEMENTS[id] && id.startsWith('g_')) { const [, a, b] = id.split('_'); if (ELEMENTS[a] && ELEMENTS[b]) genere(a, b); } if (ELEMENTS[id]) GRIM.connus.add(id); }
    GRIM.pages = (d.pages || []).filter(p => SORTS[p.sort] && ELEMENTS[p.el]);
    if (!GRIM.pages.length) defaut();
  } catch { defaut(); }
}
function defaut() {
  GRIM.pages = [
    { el: 'feu', sort: 'boule_feu', q: 1 }, { el: 'foudre', sort: 'eclair', q: 1 }, { el: 'telekinesie', sort: 'main_invisible', q: 1 },
    { el: 'singularite', sort: 'trou_noir', q: 1 }, { el: 'pluie_meteores', sort: 's10_pluie_meteores', q: 1 }, { el: 'bombe_atomique', sort: 's10_bombe_atomique', q: 1 },
  ];
  for (const p of GRIM.pages) GRIM.connus.add(p.el);
  GRIM.enchant = { epee: ['feu'], pistolet: [], fusil: ['foudre'], poings: [] };
}
export function sauver() {
  localStorage.setItem(SAUVE, JSON.stringify({ test: GRIM.test, manaInfini: GRIM.manaInfini, pages: GRIM.pages, maitrise: GRIM.maitrise, connus: [...GRIM.connus], enchant: GRIM.enchant }));
}
export const maitrise = (el) => GRIM.maitrise[el] || 0;
export function toutDecouvrir() { for (const id in ELEMENTS) if (!ELEMENTS[id].genere) GRIM.connus.add(id); sauver(); }
export function gagnerMaitrise(el, n) { GRIM.maitrise[el] = Math.min(100, maitrise(el) + n); }
/* peut-on écrire la fusion a+b ? renvoie {ok, raison} */
export function peutFusionner(a, b) {
  const niv = niveauFusion(a, b);
  if (GRIM.test) return { ok: true, niv };
  const seuil = 10 * niv;
  if (maitrise(a) < seuil || maitrise(b) < seuil) return { ok: false, niv, raison: `Il faut ${seuil} de maîtrise en ${ELEMENTS[a].nom} et en ${ELEMENTS[b].nom}.` };
  return { ok: true, niv };
}
export const coutEnchant = (el) => ELEMENTS[el]?.niv || 1;
export function pointsEnchant() { let n = 0; for (const k in GRIM.enchant) for (const el of GRIM.enchant[k]) n += coutEnchant(el); return n; }
