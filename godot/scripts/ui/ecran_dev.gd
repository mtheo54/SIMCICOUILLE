class_name EcranDev
extends Control
## Le panneau du mode développeur : cinq onglets à gauche, les lignes au milieu, l'explication à droite. Voir ModeDev.

const BLANC := Decoupe.BLANC
const NOIR := Decoupe.NOIR
const ONGLETS := [["POUVOIRS", "jeu", Color(1.0, 0.18, 0.32)], ["MONDE DU DESSUS", "carte", Color(0.1, 0.72, 0.42)], ["VILLE DU DESSOUS", "monde", Color(0.45, 0.35, 1.0)],
	["CRÉATURES", "quetes", Color(1.0, 0.5, 0.1)], ["TEMPS", "reglages", Color(0.2, 0.45, 1.0)]]
const RYTHMES := [0.1, 0.25, 0.5, 1.0, 2.0]
const FORCES := [1.0, 5.0, 100.0]
const NOMBRES := [1, 3, 8]

var dev: ModeDev
var onglet := 0
var _lignes: VBoxContainer
var _defile: ScrollContainer
var _t := 0.0
var _aide := ""
var _espece := 0
var _nombre := 0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	for i in ONGLETS.size():
		add_child(_onglet(i))
	_defile = ScrollContainer.new()
	_defile.position = Vector2(420, 128)
	_defile.size = Vector2(752, 690)
	_defile.follow_focus = true
	_defile.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(_defile)
	_lignes = VBoxContainer.new()
	_lignes.add_theme_constant_override("separation", 6)
	_defile.add_child(_lignes)


func _onglet(i: int) -> Button:
	var b := Button.new()
	b.flat = true
	b.position = Vector2(40, 196 + i * 92)
	b.size = Vector2(350, 80)
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for e in ["normal", "hover", "pressed", "focus", "disabled"]:
		b.add_theme_stylebox_override(e, StyleBoxEmpty.new())
	b.pressed.connect(aller.bind(i))
	b.focus_entered.connect(aller.bind(i))
	b.draw.connect(func():
		var on := i == onglet
		var c: Color = ONGLETS[i][2]
		var pts := Decoupe.froisser(Decoupe.biais(Vector2.ZERO, 350.0 if on else 316.0, 72, 14), i + 2, 3.0, int(_t * 8.0) if on and Qualite.o.fremissement else 0)
		Decoupe.piece(b, pts, BLANC if on else Color(NOIR, 0.9), NOIR if on else Color.TRANSPARENT, 3.0, c if on else Color.TRANSPARENT, Vector2(9, 9))
		Picto.dessiner(b, ONGLETS[i][1], Vector2(46, 36), 32.0 if on else 26.0)
		b.draw_string(ThemeOnirique.gras(), Vector2(86, 47), ONGLETS[i][0], HORIZONTAL_ALIGNMENT_LEFT, -1, 29 if on else 25, NOIR if on else BLANC))
	return b


func ouvrir() -> void:
	visible = true
	_remplir()
	_viser()


func _viser() -> void:
	(_lignes.get_child(1) as Control).grab_focus.call_deferred()


func aller(i: int) -> void:
	if i == onglet:
		return
	onglet = i
	_defile.scroll_vertical = 0
	_remplir()


func _input(e: InputEvent) -> void:
	if not visible or _t < 0.1:
		return
	if e.is_action_pressed("ui_cancel") or (e is InputEventJoypadButton and e.pressed and e.button_index in [JOY_BUTTON_B, JOY_BUTTON_START]):
		dev.fermer()
		get_viewport().set_input_as_handled()
		return
	var sens := 0
	if e is InputEventJoypadButton and e.pressed:
		sens = int(e.button_index == JOY_BUTTON_RIGHT_SHOULDER) - int(e.button_index == JOY_BUTTON_LEFT_SHOULDER)
	elif e is InputEventKey and e.pressed and not e.echo:
		sens = int(e.physical_keycode == KEY_PAGEDOWN) - int(e.physical_keycode == KEY_PAGEUP)
	if sens != 0:
		aller(wrapi(onglet + sens, 0, ONGLETS.size()))
		_viser()
		get_viewport().set_input_as_handled()


func _process(dt: float) -> void:
	_t += dt
	if visible:
		queue_redraw()
		for c in get_children():
			if c is Button:
				c.queue_redraw()


# ---------------------------------------------------------------- lignes

func _titre(t: String) -> void:
	var c := Control.new()
	c.custom_minimum_size = Vector2(720, 34)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var coul: Color = ONGLETS[onglet][2]
	c.draw.connect(func(): Decoupe.etiquette(c, Vector2(4, 30), t, 23, BLANC, coul, 0.0, t.length()))
	_lignes.add_child(c)


func _choix(nom: String, options: Array, i: int, aide: String, f: Callable) -> void:
	var l := LigneReglage.liste(nom, options, i, f)
	l.focus_entered.connect(func(): _aide = aide)
	_lignes.add_child(l)


func _oui(nom: String, v: bool, aide: String, f: Callable) -> void:
	_choix(nom, ["Non", "Oui"], int(v), aide, func(x: float): f.call(x > 0.5))


## Un bouton ; il ferme le panneau pour qu'on voie le résultat, sauf si « reste »
func _bouton(nom: String, aide: String, f: Callable, reste := false) -> void:
	var b := EcranReglages.BoutonPapier.new(nom, func():
		if not reste:
			dev.fermer()
		f.call())
	b.custom_minimum_size = Vector2(720, 50)
	b.focus_entered.connect(func(): _aide = aide)
	_lignes.add_child(b)


func _remplir() -> void:
	for c in _lignes.get_children():
		_lignes.remove_child(c)
		c.queue_free()
	var m := dev.monde
	var c := m.combat
	match onglet:
		0:
			_titre("SE DÉPLACER")
			_oui("Voler (F3)", m.heros.vol, "Traverse les murs et va où la caméra regarde. %s monte, %s descend, %s accélère. On peut lancer des sorts en vol." % [Touches.nom("saut"), Touches.nom("glisse"), Touches.nom("dash")], dev.voler)
			_choix("Vitesse de vol", ["Lente", "Normale", "Rapide"], [12.0, 30.0, 70.0].find(m.heros.vol_vitesse), "La touche d'accélération la multiplie par quatre.", func(v: float): m.heros.vol_vitesse = [12.0, 30.0, 70.0][int(v)])
			_titre("COMBAT")
			_oui("Invincible", dev.invincible, "Les coups se voient, mais ne retirent pas de vie.", func(v: bool): dev.invincible = v)
			_oui("Mana infinie", c.mana_illimitee, "Les sorts ne coûtent plus rien.", func(v: bool): c.mana_illimitee = v)
			_oui("Sorts et armes sans attente", c.sans_repos, "Plus aucun temps de recharge entre deux sorts ou deux techniques.", func(v: bool): c.sans_repos = v)
			_oui("Tous les sorts, les armes et le grappin", c.maitrise.tout_debloque, "Rangs 1 à 10, parchemins et légendes compris. Ouvre ensuite la Forge ou l'atelier pour les choisir.", func(v: bool): c.maitrise.tout_debloque = v)
			_choix("Force des coups", ["Normale", "× 5", "× 100"], FORCES.find(Cible.force), "Multiplie les dégâts que tu infliges.", func(v: float): Cible.force = FORCES[int(v)])
			var l := LigneReglage.curseur("Niveau de chaque classe", 1, Specialites.NIVEAU_MAX, 1, int(c.niveaux_spe[0]), "%d", func(v: float): dev.niveau(int(v)))
			l.focus_entered.connect(func(): _aide = "Vie, mana et accès aux quêtes. Les créatures qui apparaissent ensuite suivent un peu ton niveau.")
			_lignes.add_child(l)
			_titre("ÉQUIPEMENT")
			_bouton("CHANGER DE CLASSES", "Ouvre la fiche du héros : les deux classes se choisissent librement.", func(): m.fiche.ouvrir())
			_bouton("OUVRIR LA FORGE", "Fabriquer et choisir les six sorts.", func(): m.forge.ouvrir())
			_bouton("RECEVOIR LES TECHNIQUES DE NUIT", "Les récompenses des services de nuit, sans faire les services.", func():
				for k in Tournee.SERVICES.size():
					m.tournee._donner(k)
				dev.dire("Techniques reçues"))
		1:
			_titre("LIEUX")
			_bouton("PLACE DE LA VILLE", "Le point de départ.", dev.aller_haut.bind(Vector2(0, 32)))
			_bouton("ASCENSEUR VERS LE DESSOUS", "Pour prendre la vraie descente.", dev.aller_haut.bind(Monde.POSTE + Vector2(8, 0)))
			_titre("BIOMES")
			for b in GenMonde.NOMS.size():
				_bouton(String(GenMonde.NOMS[b]).to_upper(), "Au cœur de ce biome.", _biome.bind(b))
			_titre("CHAPITRE 2")
			_bouton("LA PLAQUE", "Au milieu de la place. Tire le levier.", dev.aller_haut.bind(Monde.PLACE + Vector2(0, 8)))
			_bouton("LE PALAIS DU CIEL", "Tu arrives directement sur le quai, ou dans la salle si la Porte est ouverte.", func(): Arene.entrer(m, "palais"))
			_choix("Prétendants battus", ["0", "1", "2", "3"], c.pretendants, "Le palais reprend à celui qui suit.", func(v: float): c.pretendants = int(v))
			_choix("La Porte du ciel", ["Fermée", "Ouverte"], int(c.porte_ciel), "Ouverte, on arrive dans la salle du trône.", func(v: float): c.porte_ciel = v > 0.5)
			_bouton("L'OLYMPIA", "Le parvis, au-dessus du jour. On y défie toujours le suivant.", func(): Arene.entrer(m, "olympia"))
			_choix("Ton rang", ["10", "9", "8", "7", "6", "5", "4", "3", "2", "1"], 10 - c.olympia, "Choisis qui sera le suivant à défier.", func(v: float): c.olympia = 10 - int(v))
			_titre("NIVEAUX SECRETS ET ARCHES")
			for id: String in m.surprises.portes:
				var p: Vector3 = m.surprises.portes[id]
				_bouton(String(Secret.FICHES[id].nom), "Tu arrives devant son entrée cachée.", dev.aller_haut.bind(Vector2(p.x, p.z) + Vector2(0, 9)))
			for id: String in m.surprises.arches:
				var p: Vector3 = m.surprises.arches[id]
				_bouton("ARCHE : " + String(Boss.fiche_de(id).nom).to_upper(), "Toutes ses formes sont ouvertes ici.", dev.aller_haut.bind(Vector2(p.x, p.z) + Vector2(0, 7)))
			_titre("REPAIRES DES BOSS")
			for id: String in m.repaires.lieux:
				var p: Vector3 = m.repaires.lieux[id]
				var q := Vector2(p.x, p.z)
				_bouton(String(Boss.fiche_de(id).nom).to_upper(), "%s. Tu arrives à 50 mètres." % Boss.fiche_de(id).titre, dev.aller_haut.bind(q - q.normalized() * 50.0))
			_titre("MINES")
			for id: String in m.mines.lieux:
				var s: Vector3 = m.mines.seuil(id)
				var f: Dictionary = Mines.fiche_de(id)
				_bouton(String(f.nom).to_upper(), "Devant l'entrée. Niveau %d, trois pages de formules et une arme au fond." % f.niveau, dev.aller_haut.bind(Vector2(s.x, s.z) + Vector2(sin(m.mines.lieux[id][1]), cos(m.mines.lieux[id][1])) * 5.0))
			_titre("SANCTUAIRES")
			for i in m._lieux.size():
				_bouton(Runes.PARCHEMINS[i].to_upper(), "Le sanctuaire qui garde ce parchemin.", dev.aller_haut.bind(m._lieux[i] - m._lieux[i].normalized() * 16.0))
		2:
			var bas := " Le premier voyage construit la ville : une dizaine de secondes de noir."
			_titre("QUARTIERS")
			for i in Plan.LIEUX.size():
				if i == Plan.VILLES.size():
					_titre("NATURE")
				var li: Array = Plan.LIEUX[i]
				_bouton(li[1], "%s. Robots de niveau %d et plus.%s" % [String(li[2]).capitalize(), li[0], bas if not m.envers.construit else ""], dev.aller_bas.bind(dev.lieu_bas.bind(i)))
			_titre("CIRCUITS DE SKATE")
			for k in RouteSkate.CIRCUITS.size():
				_bouton(RouteSkate.CIRCUITS[RouteSkate.CIRCUITS.keys()[k]].nom, "Sur la ligne de départ.", dev.aller_bas.bind(func() -> Vector3: return m.envers.circuits[k].depart() + Vector3.UP * 0.5))
			_titre("BOSS")
			for id: String in ["colosse", "dragon"]:
				_bouton(String(Boss.fiche_de(id).nom).to_upper(), String(Boss.fiche_de(id).titre) + ", à quelques dizaines de mètres.", dev.aller_bas.bind(dev.pres_du_boss.bind(id)))
		3:
			_titre("OBSERVER")
			_oui("Étiquettes", dev.infos, "Au-dessus de chaque créature : son nom, son niveau, sa vie, sa distance, et si elle t'a vu.", func(v: bool): dev.infos = v)
			_oui("Elles t'ignorent", Monstre.aveugle, "Elles vivent leur vie sans t'attaquer, même si tu les touches.", func(v: bool): Monstre.aveugle = v)
			_oui("Figées", dev.figes, "Elles s'arrêtent net, pour en faire le tour.", func(v: bool): dev.figes = v)
			_oui("Groupes naturels", m.menaces.actif, "Laisse le monde faire apparaître ses propres groupes et ses boss.", dev.naturels)
			_titre("FAIRE APPARAÎTRE")
			var l: Array = dev.especes()
			_espece = mini(_espece, l.size() - 1)
			_choix("Espèce", l.map(func(x: String) -> String: return Monstre.NOMS.get(x, x)), _espece, "Des monstres au-dessus, des robots au-dessous.", func(v: float): _espece = int(v))
			_choix("Nombre", ["1", "3", "8"], _nombre, "Ils arrivent devant toi, à une dizaine de mètres.", func(v: float): _nombre = int(v))
			_bouton("FAIRE APPARAÎTRE", "Devant toi, là où tu regardes.", func(): dev.apparaitre(dev.especes()[_espece], NOMBRES[_nombre]))
			_titre("RANGER")
			_bouton("ENLEVER TOUTES LES CRÉATURES", "Les boss restent. D'autres groupes reviendront si « Groupes naturels » est sur Oui.", dev.vider)
			_bouton("RELEVER LES BOSS VAINCUS", "Ils reviennent chez eux tout de suite.", func():
				dev.relever_boss()
				dev.dire("Les boss sont de retour"))
		4:
			_titre("TEMPS")
			_choix("Vitesse du jeu", ["× 0,1", "× 0,25", "× 0,5", "Normale", "× 2"], RYTHMES.find(m.ecran.rythme), "Ralentir aide à regarder une animation ou une attaque.", func(v: float): m.ecran.regler_rythme(RYTHMES[int(v)]))
			_oui("Nuit au-dessus", m.tournee.nuit_forcee, "Le ciel étoilé des services de nuit. La ville du dessous est toujours sombre.", func(v: bool): m.tournee.nuit_forcee = v)
			_titre("MONDE")
			_bouton("AUTRE MONDE", "Génère un nouveau monde du dessus.", func(): m.construire(randi() % 100000))
			_oui("Images par seconde", Qualite.o.afficher_ips, "La fluidité, en haut à droite.", func(v: bool): Qualite.o.afficher_ips = v)


func _biome(b: int) -> void:
	var p: Vector2 = dev.monde._trouver(b)
	if p == Vector2.INF:
		dev.dire("Ce monde n'a pas assez de ce biome")
	else:
		dev.aller_haut(p)


func _draw() -> void:
	var vp := get_viewport_rect().size
	var c: Color = ONGLETS[onglet][2]
	draw_rect(Rect2(Vector2.ZERO, vp), Color(0.03, 0.025, 0.08, 0.86))
	draw_colored_polygon(PackedVector2Array([Vector2(560, -10), Vector2(940, -10), Vector2(700, vp.y + 10), Vector2(320, vp.y + 10)]), Color(c, 0.35))
	draw_set_transform(Vector2(50, 104), -0.045)
	Decoupe.etiquette(self, Vector2.ZERO, "DÉVELOPPEUR", 56, NOIR, BLANC, 0.0, 7, 0, c)
	draw_set_transform(Vector2.ZERO)
	var x := 1206.0
	var l := vp.x - x - 40.0
	if l > 150.0 and _aide != "":
		Decoupe.piece(self, Decoupe.froisser(Decoupe.biais(Vector2(x, 196), l, 300, 12), onglet + 9, 4.0), BLANC, NOIR, 4.0, c, Vector2(12, 12))
		draw_multiline_string(ThemeOnirique.gras(), Vector2(x + 34, 246), _aide, HORIZONTAL_ALIGNMENT_LEFT, l - 64.0, 25, 9, NOIR)
	draw_string(ThemeOnirique.normal(), Vector2(56, vp.y - 42), "%s ou F2 : FERMER" % Touches.retour(), HORIZONTAL_ALIGNMENT_LEFT, -1, 21, Color(BLANC, 0.75))
	draw_string(ThemeOnirique.normal(), Vector2(420, vp.y - 42), "Rien de ce mode ne s'écrit dans ta sauvegarde.", HORIZONTAL_ALIGNMENT_LEFT, -1, 21, Color(BLANC, 0.75))
