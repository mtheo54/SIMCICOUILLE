class_name MenuJeu
extends CanvasLayer
## Pause (Échap) : le jeu se fige et se floute, et une mosaïque de grandes tuiles penchées claque à l'écran.
## La grande tuile montre le héros figé dans son mouvement. Les paramètres sont dans EcranReglages.

const FLOU := """shader_type canvas_item;
uniform sampler2D ecran : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform float k = 0.0;
void fragment() {
	vec3 c = vec3(0.0);
	for (int i = 0; i < 12; i++) {
		float a = float(i) * 2.4;
		c += textureLod(ecran, SCREEN_UV + vec2(cos(a), sin(a) * 1.7) * sqrt(float(i) + 0.5) * 0.0035 * k, 2.2 * k).rgb;
	}
	c = c / 12.0;
	c = mix(c, vec3(dot(c, vec3(0.3, 0.6, 0.1))) * vec3(0.75, 0.7, 1.1), 0.6 * k) * (1.0 - 0.45 * k);
	COLOR = vec4(c, 1.0);
}"""

const PENTE := Tuile.PENTE
const BAS := 806.0                      # ligne du bas de la mosaïque : toutes les pentes s'alignent dessus

var monde: Node
var resultat := ""                      # compte rendu du banc d'essai
var _voile: ColorRect
var _toile: Control
var _tuiles: Array[Tuile] = []
var _reglages: EcranReglages
var _progres: EcranProgres
var _ligne: EcranReseau
var _choix: Button
var _choix_t := 0.0                     # vient d'être changée
var _fait := 0                           # pourcentage de complétion, recalculé à chaque ouverture
var _photo: SubViewport
var _pose: Node3D
var _k := 0.0
var _t := 0.0


func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	ThemeOnirique.adapter(get_window())
	var racine := Control.new()
	racine.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(racine)
	_voile = ColorRect.new()
	_voile.set_anchors_preset(Control.PRESET_FULL_RECT)
	var petite := Materiel.puissance(Materiel.info().carte) == 0 or Qualite.niveau == 0 or bool(Qualite.o.get("patate", false))
	if petite:
		# Sur GPU 2 Go VRAM (GTX 1050…), hint_screen_texture avec mipmaps sature la VRAM et corrompt le rendu 3D en noir
		_voile.color = Color(0.05, 0.05, 0.12, 0.0)
	else:
		var sm := ShaderMaterial.new()
		sm.shader = Shader.new()
		sm.shader.code = FLOU
		_voile.material = sm
	racine.add_child(_voile)
	_toile = Control.new()
	_toile.set_anchors_preset(Control.PRESET_FULL_RECT)
	_toile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toile.draw.connect(_dessin)
	racine.add_child(_toile)
	_choix = Button.new()                  # la difficulté se change ici, d'un clic ou d'une touche, même devant un boss
	_choix.flat = true
	_choix.focus_mode = Control.FOCUS_NONE
	_choix.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for e in ["normal", "hover", "pressed"]:
		_choix.add_theme_stylebox_override(e, StyleBoxEmpty.new())
	_choix.pressed.connect(_changer_difficulte)
	_toile.add_child(_choix)
	_studio()
	# [nom, pictogramme, couleur, aide, action, x, y, largeur, hauteur] (indices conservés pour les tests auto !)
	# Organisation intuitive en 3 zones : Héro (gauche) · Aventure & Multi (centre/droite) · Outils (bas)
	for d in [
		["REPRENDRE", "reprendre", Color(1.0, 0.16, 0.3), "Retourner dans le monde (Échap)", fermer, 44, 178, 496, 424],
		["FORGE", "forge", Color(1.0, 0.5, 0.1), "[F] Fabriquer et choisir tes six sorts et tes armes", _ouvrir_forge, 600, 198, 290, 184],
		["FICHE", "fiche", Color(0.56, 0.28, 1.0), "[I] Tes deux classes, leurs niveaux et leurs passifs", _ouvrir_fiche, 904, 198, 290, 184],
		["CARTE", "carte", Color(0.1, 0.72, 0.42), "[M] Voir tout le monde du dessus et te repérer", _ouvrir_carte, 1208, 198, 290, 184],
		["PARAMÈTRES", "reglages", Color(0.2, 0.45, 1.0), "Graphismes, Mode Patate, écran, son, touches et confort", _voir_reglages, 1208, 428, 290, 180],
		["QUÊTES", "quetes", Color(0.93, 0.66, 0.05), "[J] Histoire principale, quêtes, missions et ÉVÉNEMENTS", _ouvrir_journal, 600, 428, 290, 180],
		["GALERIE", "banc", Color(0.95, 0.2, 0.15), "Choisir un autre boss, changer tes classes ou quitter le combat", _ouvrir_galerie, 782, 672, 168, 132] if Partie.galerie else
		["NOUVEAU", "monde", Color(0.0, 0.68, 0.75), "Partir dans un autre monde généré avec tes sorts et niveaux", _nouveau_monde, 782, 672, 168, 132],
		["FLUIDITÉ", "banc", Color(0.42, 0.5, 0.62), "Mesurer la fluidité du jeu sur ta machine", _banc, 964, 672, 168, 132],
		["ACCUEIL", "accueil", Color(0.92, 0.3, 0.62), "Sauvegarder et revenir à l'écran d'accueil", _accueil, 1146, 672, 168, 132],
		["QUITTER", "quitter", Color(0.24, 0.22, 0.34), "Sauvegarder et fermer le jeu", func(): get_tree().quit(), 1328, 672, 168, 132],
		["PROGRESSION", "acces", Color(0.98, 0.7, 0.1), "Ce que tu as déjà accompli et ce qu'il te reste à faire", _voir_progres, 44, 672, 244, 132],
		["GRAND LIVRE", "quetes", Color(0.78, 0.2, 0.16), "[B] Toutes les formules, armes trouvées et runes", _ouvrir_livre, 302, 672, 244, 132],
		["DÉVELOPPEUR", "banc", Color(0.95, 0.2, 0.15), "Voler, aller partout, faire apparaître des créatures", _ouvrir_dev, 904, 428, 290, 180] if Partie.dev else
		["EN LIGNE", "amis", Color(0.1, 0.62, 0.95), "Jouer à plusieurs et ouvrir le Panthéon du Roi Soleil", _voir_ligne, 904, 428, 290, 180],
		["GUILDE", "clan", Color(0.72, 0.16, 0.62), "[O] Ta guilde, son village et les combats entre joueurs", _ouvrir_clan, 600, 672, 168, 132],
	]:
		var t := Tuile.new(d[0], d[1], d[2], d[3], d[4])
		t.position = Vector2(d[5] + (BAS - d[6] - d[8]) * PENTE, d[6])
		t.size = Vector2(d[7] + d[8] * PENTE, d[8])
		t.venue = Vector2(-700, 0) if _tuiles.is_empty() else [Vector2(0, -500), Vector2(900, 0), Vector2(0, 500)][mini((_tuiles.size() - 1) / 3, 2)]
		_toile.add_child(t)
		_tuiles.append(t)
	_tuiles[10].venue = Vector2(-700, 0)
	_tuiles[11].venue = Vector2(-700, 0)
	_tuiles[0].image = _photo.get_texture()
	_reglages = EcranReglages.new()
	_reglages.visible = false
	_reglages.change.connect(func():
		if monde:
			monde.appliquer_qualite())
	_reglages.retour.connect(_voir_reglages)
	racine.add_child(_reglages)
	_progres = EcranProgres.new()
	_progres.retour.connect(_voir_progres)
	racine.add_child(_progres)
	_ligne = EcranReseau.new()
	_ligne.retour.connect(_voir_ligne)
	racine.add_child(_ligne)
	visible = false


## Petit studio photo : le héros, copié dans la pose où la pause l'a surpris
func _studio() -> void:
	var petite := Materiel.puissance(Materiel.info().carte) == 0 or Qualite.niveau == 0 or bool(Qualite.o.get("patate", false))
	_photo = SubViewport.new()
	_photo.size = Vector2i(420, 420) if petite else Vector2i(640, 640)
	_photo.own_world_3d = true
	_photo.transparent_bg = true
	_photo.msaa_3d = Viewport.MSAA_DISABLED if petite else Viewport.MSAA_2X
	_photo.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_photo)
	var soleil := DirectionalLight3D.new()
	soleil.rotation = Vector3(-0.6, 0.7, 0)
	soleil.light_energy = 0.62
	_photo.add_child(soleil)
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_CLEAR_COLOR
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color(0.75, 0.72, 0.9)
	we.environment.ambient_light_energy = 0.5
	_photo.add_child(we)
	var cam := Camera3D.new()
	cam.fov = 27.0
	_photo.add_child(cam)
	cam.position = Vector3(0, 1.05, 4.9)
	cam.look_at(Vector3(0, 0.93, 0))


func _photographier() -> void:
	if _pose:
		_pose.queue_free()
		_pose = null
	if monde == null or monde.heros == null or monde.heros.corps == null:
		return
	_pose = monde.heros.corps.duplicate(0)       # sans ses scripts : c'est une photo
	_pose.transform = Transform3D.IDENTITY
	_photo.add_child(_pose)


func _voir_reglages() -> void:
	var on := not _reglages.visible
	_toile.visible = not on
	if on:
		_reglages.ouvrir()
	else:
		_reglages.visible = false
		_tuiles[4].grab_focus()


func _voir_progres() -> void:
	var on := not _progres.visible
	_toile.visible = not on
	if on:
		_progres.ouvrir(monde.combat.etat_partie())
	else:
		_progres.visible = false
		_tuiles[10].grab_focus()


func _voir_ligne() -> void:
	var on := not _ligne.visible
	_toile.visible = not on
	if on:
		_ligne.ouvrir(true)
	else:
		_ligne.visible = false
		_tuiles[12].grab_focus()


func _process(dt: float) -> void:
	if not visible:
		return
	_t += dt
	_k = minf(_k + dt, 2.0)
	_choix_t = maxf(_choix_t - dt * 5.0, 0.0)
	var fk := 1.0 - pow(1.0 - clampf(_k * 5.0, 0.0, 1.0), 3.0)
	if _voile.material is ShaderMaterial:
		(_voile.material as ShaderMaterial).set_shader_parameter("k", fk)
	else:
		_voile.color.a = 0.78 * fk
	var choisie := -1
	for i in _tuiles.size():
		if _tuiles[i].has_focus():
			choisie = i
	for i in _tuiles.size():
		_tuiles[i].entree = clampf((_k - i * 0.028) / 0.22, 0.0, 1.0)
		_tuiles[i].terne = move_toward(_tuiles[i].terne, 1.0 if choisie >= 0 and choisie != i else 0.0, dt * 7.0)
	if _pose:
		_pose.rotation.y = 0.3 + sin(_t * 0.7) * 0.35
	_toile.queue_redraw()


func _dessin() -> void:
	var vp := _toile.size
	var pas := int(_t * 8.0) if Qualite.o.fremissement else 0
	var e := 1.0 - pow(1.0 - clampf(_k / 0.2, 0.0, 1.0), 3.0)
	# deux grandes bandes en travers du fond + éclair rouge Persona 5
	_toile.draw_colored_polygon(PackedVector2Array([Vector2(vp.x * 0.62, -10), Vector2(vp.x + 20, -10), Vector2(vp.x + 20, vp.y * 0.5), Vector2(vp.x * 0.35 * e, vp.y + 10), Vector2(-20, vp.y + 10)]), Color(Decoupe.NOIR, 0.62))
	_toile.draw_colored_polygon(PackedVector2Array([Vector2(vp.x * 0.56, -10), Vector2(vp.x * 0.585, -10), Vector2(vp.x * 0.30, vp.y + 10), Vector2(vp.x * 0.275, vp.y + 10)]), Color(1.0, 0.16, 0.3, 0.42 * e))
	# Repères de section ultra-lisibles (Persona 5 / Smash Bros), bien dégagés à droite de REPRENDRE
	_toile.draw_set_transform(Vector2(692.0, 185.0), -0.01)
	Decoupe.etiquette(_toile, Vector2.ZERO, "AVENTURE  ·  F / I / M", 17, Decoupe.NOIR, ThemeOnirique.OR, 0.0, 301, 0)
	_toile.draw_set_transform(Vector2(660.0, 415.0), -0.01)
	Decoupe.etiquette(_toile, Vector2.ZERO, "QUÊTES  ·  MULTI & PANTHÉON  ·  SYSTÈME", 17, Decoupe.BLANC, Decoupe.NOIR, 0.0, 302, 0, Color(0.1, 0.62, 0.95))
	_toile.draw_set_transform(Vector2(628.0, 658.0), -0.01)
	Decoupe.etiquette(_toile, Vector2.ZERO, "OUTILS  ·  SESSION", 16, Decoupe.BLANC, Decoupe.NOIR, 0.0, 303, 0)
	_toile.draw_set_transform(Vector2(66.0, 658.0), -0.01)
	Decoupe.etiquette(_toile, Vector2.ZERO, "BILAN & GRIMOIRE", 16, Decoupe.BLANC, Decoupe.NOIR, 0.0, 304, 0)
	_toile.draw_set_transform(Vector2(50 - (1.0 - e) * 600.0, 150), -0.05)
	Decoupe.etiquette(_toile, Vector2.ZERO, "PAUSE", 98, Decoupe.NOIR, Decoupe.BLANC, 0.0, 7, pas, Color(1.0, 0.16, 0.3))
	_toile.draw_set_transform(Vector2.ZERO)
	if monde and monde.combat:
		var x := vp.x - 40.0
		for t in [["MONDE N° %d" % monde.gen.graine, Decoupe.BLANC, Decoupe.NOIR], ["QUALITÉ " + Qualite.nom_niveau().to_upper(), Decoupe.BLANC, Decoupe.NOIR], [Specialites.titre(monde.combat.duo[0], monde.combat.duo[1]).to_upper(), Decoupe.NOIR, Decoupe.BLANC], ["NIVEAU %d" % monde.combat.niveau_heros(), Decoupe.NOIR, ThemeOnirique.OR]]:
			x -= Decoupe.etiquette(_toile, Vector2(x, 118), t[0], 27, t[1], t[2], 1.0, String(t[0]).length()) + 8.0
		var c: Color = [Color(0.1, 0.72, 0.42), Color(0.2, 0.45, 1.0), Color(1.0, 0.5, 0.1), Color(1.0, 0.16, 0.3)][clampi(int(Qualite.o.difficulte), 0, 3)]
		var dx := vp.x - 40.0
		dx -= Decoupe.etiquette(_toile, Vector2(dx, 72.0 - _choix_t * 7.0), "DIFFICULTÉ " + Difficulte.texte(), 30, Decoupe.BLANC, c, 1.0, 21 + int(Qualite.o.difficulte), pas) + 8.0
		dx -= Decoupe.etiquette(_toile, Vector2(dx, 72), "%s : CHANGER" % Touches.nom("agir"), 24, Decoupe.NOIR, Decoupe.BLANC, 1.0, 4)
		_choix.position = Vector2(dx, 32)
		_choix.size = Vector2(vp.x - 40.0 - dx, 46)
	# bande d'aide
	_toile.draw_colored_polygon(PackedVector2Array([Vector2(-10, 832), Vector2(vp.x + 10, 824), Vector2(vp.x + 10, vp.y + 10), Vector2(-10, vp.y + 10)]), Color(Decoupe.NOIR, 0.94))
	var f := ThemeOnirique.gras()
	var aide := ""
	for t in _tuiles:
		if t.has_focus():
			aide = t.aide
			_toile.draw_colored_polygon(Decoupe.biais(Vector2(50, 846), 13, 36, 7), t.couleur)
	if resultat != "" and _tuiles[0].has_focus():
		aide = resultat
	_toile.draw_string(f, Vector2(82, 876), aide, HORIZONTAL_ALIGNMENT_LEFT, vp.x - 420, 30, Decoupe.BLANC)
	_toile.draw_string(ThemeOnirique.normal(), Vector2(vp.x - 340, 874), "%s : REPRENDRE" % Touches.retour(), HORIZONTAL_ALIGNMENT_RIGHT, 300, 22, Color(Decoupe.BLANC, 0.65))


func ouvrir() -> void:
	visible = true
	if monde:
		monde.combat.relacher()
		monde.combat.sauver()
		_fait = Progres.calculer(monde.combat.etat_partie()).pour_cent
		_tuiles[10].jauge = _fait
	_k = 0.0
	_reglages.visible = false
	_progres.visible = false
	_ligne.visible = false
	_toile.visible = true
	_photographier()
	_photo.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	Reseau.pause(true)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_tuiles[0].grab_focus()


func fermer() -> void:
	visible = false
	_photo.render_target_update_mode = SubViewport.UPDATE_DISABLED
	Reseau.pause(false)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _input(e: InputEvent) -> void:
	var echap: bool = e is InputEventKey and e.pressed and not e.echo and e.physical_keycode == KEY_ESCAPE
	var start: bool = e is InputEventJoypadButton and e.pressed and e.button_index == JOY_BUTTON_START
	var rond: bool = visible and e is InputEventJoypadButton and e.pressed and e.button_index == JOY_BUTTON_B
	if visible and _toile.visible and Touches.appui(e, "agir"):
		_changer_difficulte()
		get_viewport().set_input_as_handled()
		return
	if echap or start or rond:
		if monde and monde.dev and monde.dev.ecran.visible:
			return                     # le panneau du développeur se ferme lui-même
		if monde and monde.galerie and monde.galerie.ecran.visible:
			return
		if monde and (monde.forge.visible or monde.fiche.visible or monde.journal.visible or monde.grimoire.visible or monde.ecran_clan.visible):
			return                     # Échap ferme d'abord la Forge ou la fiche
		if _reglages._choisie and is_instance_valid(_reglages._choisie) and _reglages._choisie._ecoute:
			return                     # Échap annule d'abord la touche qu'on redéfinit
		if _progres.visible or _ligne.visible:
			return                     # la page Progression se ferme elle-même
		if not visible:
			if monde and monde.interface and monde.interface.carte_ouverte:
				monde.ouvrir_carte(false)
			else:
				ouvrir()
		elif _reglages.visible:
			_voir_reglages()
		else:
			fermer()
		get_viewport().set_input_as_handled()


func _changer_difficulte() -> void:
	Difficulte.changer((int(Qualite.o.difficulte) + 1) % 4, get_tree())
	Qualite.sauver()
	_choix_t = 1.0


func _notification(n: int) -> void:
	if n == NOTIFICATION_APPLICATION_FOCUS_OUT:
		Qualite.son(false)
	elif n == NOTIFICATION_APPLICATION_FOCUS_IN:
		Qualite.son(true)


func _ouvrir_galerie() -> void:
	fermer()
	if monde and monde.galerie:
		monde.galerie.ouvrir()


func _ouvrir_dev() -> void:
	fermer()
	monde.dev.ouvrir()


func _ouvrir_forge() -> void:
	fermer()
	if monde and not monde.libre:
		monde.forge.ouvrir()


func _ouvrir_fiche() -> void:
	fermer()
	if monde and not monde.libre:
		monde.fiche.ouvrir()


func _ouvrir_journal() -> void:
	fermer()
	if monde and not monde.libre:
		monde.journal.ouvrir(monde.quetes.pres_du_tableau())


func _ouvrir_clan() -> void:
	fermer()
	if monde and not monde.libre:
		monde.ecran_clan.ouvrir()


func _ouvrir_livre() -> void:
	fermer()
	if monde and not monde.libre:
		monde.grimoire.ouvrir()


func _ouvrir_carte() -> void:
	fermer()
	if monde and not monde.libre:
		monde.ouvrir_carte(true)


func _accueil() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/accueil.tscn")


func _nouveau_monde() -> void:
	fermer()
	if monde and Reseau.actif:
		monde.ecran.message("Quitte d'abord la partie en ligne", Color(1, 0.7, 0.5))
	elif monde:
		monde.construire(randi() % 100000)


func _banc() -> void:
	fermer()
	if monde:
		monde.banc_essai()
