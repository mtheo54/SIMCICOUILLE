extends Node3D
## Écran d'accueil. Les héros attendent sur une île flottante, au-dessus d'une mer de nuages au couchant.
##   Principal : jouer, options, arène, ancienne ville, quitter
##   Héros : la caméra va vers le héros choisi, qui montre son double saut ; graine du monde ; entrer
## Souris, clavier (flèches, Entrée, Échap) ou manette.

const HEROS := [
	{"classe": "aventurier", "nom": "AVENTURIER", "role": "Combattant, Ingénieur (Vespa) ou Médecin (Brancard)", "saut": "Vrille", "texte": "Choisis ton métier ci-dessous (Combattant, Ingénieur ou Médecin)."},
	{"classe": "magicien", "nom": "MAGICIEN", "role": "Maître des sorts forgés et skate arcanique", "saut": "Frappe magique", "texte": "Un sort frappe le sol là où tu vises et te propulse en l'air."},
	{"classe": "scientifique", "nom": "SCIENTIFIQUE", "role": "Armes légendaires, réacteur et hoverboard plasma", "saut": "Réacteur dorsal", "texte": "Tiens Espace pour voler, les mitrailleuses arrosent le sol."},
	{"classe": "samourai", "nom": "SAMOURAÏ", "role": "Katana tranchant, nuage céleste et parades mortelles", "saut": "Vrille", "texte": "Chacun de ses coups lance une lame d'air."},
	{"classe": "hors_la_loi", "nom": "HORS-LA-LOI", "role": "Revolvers jumeaux, moto chopper et chasse d'ombre", "saut": "Vrille", "texte": "25 % de critiques (×2) et coup de maître Dernière chasse."},
	{"classe": "furry", "nom": "FURRY", "role": "Six griffes, bond félin et Fureur sauvage", "saut": "Bond félin", "texte": "Bondis dans la direction voulue en plein vol. Coup de maître : Fureur sauvage (10 s à quatre pattes)."},
	{"classe": "conducteur", "nom": "CONDUCTEUR", "role": "Flash de phare aveuglant et BB-26000 Corail", "saut": "Vrille", "texte": "Talent T : Phare plein feu (lumière). Coup de maître W : balance un train BB-26000 Corail dans la face des boss !"},
	{"classe": "floriste", "nom": "BLUMENMANN", "role": "Très lent, très solide, frappe lourd au frigo fleuri", "saut": "Vrille", "texte": "« Blumen für alle ! » Slide sur son frigo lourd (étincelles), fait pousser un champ de fleurs 3D qui soigne et blesse (T) et écrase un frigo géant fleuri (W)."},
]
const TITRE := """shader_type canvas_item;
void fragment() {
	float y = clamp((SCREEN_UV.y - 0.12) / 0.2, 0.0, 1.0);
	vec3 c = mix(vec3(1.0, 0.95, 0.75), vec3(1.0, 0.56, 0.32), y);
	float r = abs(fract(SCREEN_UV.x * 0.9 + SCREEN_UV.y * 0.35 - TIME * 0.13) - 0.5);
	c += vec3(0.6, 0.55, 0.45) * smoothstep(0.06, 0.0, r);
	COLOR = vec4(c, texture(TEXTURE, UV).a * COLOR.a);
}"""

var _cam: Camera3D
var _t := 0.0
var _heros: Array[Heros] = []
var _nuages: Array[MeshInstance3D] = []
var _iles: Array[Node3D] = []
var _ecrans := {}
var _ecran := ""
var _choix := 0
var _demo := 0.0
const OEIL := Vector3(-2.6, 2.3, 12.6)
const VISE := Vector3(-2.6, 1.35, 0)
var _oeil := OEIL
var _vise := VISE
var _nom: Label
var _role: Label
var _saut: Label
var _saut_texte: Label
var _points: Control
var _points_titre: Label
var _points_trait: ColorRect
var _etape_heros := 1                    # 1 : choix de la 1re classe, 2 : choix de la 2e classe
var _titre_etape: Label
var _bloc_etape1: VBoxContainer
var _bloc_etape2: VBoxContainer
var _btn_suivant: ItemMenu
var _btn_retour_e1: ItemMenu
var _voile: ColorRect
var _ligne_un: LigneReglage
var _ligne_deux: LigneReglage
var _duo_texte: Label
var _un := "combattant"
var _deux := "magicien"
## classes que porte l'aventurier (les autres héros ont la leur)
const METIERS := ["combattant", "ingenieur", "medecin"]
const SKINS := [["defaut", "Classique"], ["fkc", "Employé FKC"], ["mcdon", "Chef Burger"], ["gigachad", "Le Musclé"], ["gigachat", "Le Chat musclé"], ["banane", "Homme-Banane"], ["cone", "Cône de chantier"], ["sus", "Cosmonaute"]]
var _ligne_skin: LigneReglage
var _graine: LineEdit
var _noir: ColorRect
var _charge: Label
var _env: Environment
var _progres: EcranProgres
var _ligne: EcranReseau
var _puis_ligne := false                 # on choisit son héros avant d'aller en ligne
var _entrer: ItemMenu
var _soleil: DirectionalLight3D


static var _dev_ouvert := false


var _ligne_mode: LigneReglage
var _rapide := false


func _ready() -> void:
	Partie.dev = false
	Partie.galerie = false
	Partie.rapide = false
	Lanceur.ranger(get_tree().root)
	Qualite.charger()
	Qualite.fenetre()
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF     # ce qui bouge à chaque image n'en a pas besoin ; le héros le remet
	Musique.jouer(get_tree(), "accueil")
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	ThemeOnirique.adapter(get_window())
	_decor()
	_interface()
	_aller("principal")
	# « -- --dev » : ouvre tout de suite le mode développeur (une seule fois, on peut ensuite revenir à l'accueil)
	if not _dev_ouvert and "--dev" in OS.get_cmdline_user_args():
		_dev_ouvert = true
		_developper.call_deferred()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--captures="):
			_captures(a.substr(11))


# ---------------------------------------------------------------------------------------------- décor

func _objet(nom: String, pos: Vector3, e: float, rot := 0.0) -> Node3D:
	var feuillu := Arbres.existe(nom)
	var o: Node3D = Arbres.seul(nom) if feuillu else (load("res://assets/monde/%s.glb" % nom) as PackedScene).instantiate()
	add_child(o)
	o.position = pos
	o.scale = Vector3.ONE * e
	o.rotation.y = rot
	if not feuillu:
		Toon.appliquer(o, 0.012, false)
	return o


func _decor() -> void:
	_env = Environment.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color(0.13, 0.16, 0.42)
	sm.sky_horizon_color = Color(1.0, 0.56, 0.42)
	sm.sky_curve = 0.22
	sm.ground_horizon_color = Color(1.0, 0.56, 0.42)
	sm.ground_bottom_color = Color(0.42, 0.26, 0.5)
	sm.sun_angle_max = 14.0
	sm.sun_curve = 0.06
	_env.sky = Sky.new()
	_env.sky.sky_material = sm
	_env.background_mode = Environment.BG_SKY
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.ambient_light_color = Color(0.5, 0.42, 0.75)
	_env.ambient_light_energy = 0.55
	_env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	_env.tonemap_white = 1.8
	_env.fog_enabled = true
	_env.fog_light_color = Color(0.98, 0.58, 0.5)
	_env.fog_density = 0.0045
	_env.fog_sky_affect = 0.0
	_env.glow_enabled = true
	_env.glow_intensity = 0.5
	var we := WorldEnvironment.new()
	we.environment = _env
	add_child(we)
	_soleil = DirectionalLight3D.new()
	_soleil.rotation = Vector3(-0.42, 2.45, 0)
	_soleil.light_color = Color(1.0, 0.72, 0.48)
	_soleil.light_energy = 1.0
	_soleil.shadow_enabled = true
	_soleil.directional_shadow_max_distance = 40.0
	add_child(_soleil)
	# lumière de face, douce et froide, pour lire les visages
	var face := DirectionalLight3D.new()
	face.rotation = Vector3(-0.5, -0.5, 0)
	face.light_color = Color(0.72, 0.76, 1.0)
	face.light_energy = 0.55
	add_child(face)
	# l'île des héros (l'objet flottant du monde), un sol solide dessous
	_objet("ile_flottante", Vector3(0, -0.4, 0), 1.0)
	var corps := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var cy := CylinderShape3D.new()
	cy.radius = 7.4
	cs.shape = cy
	cs.position.y = -1.0
	corps.add_child(cs)
	add_child(corps)
	for d in [["cerisier", Vector3(5.6, -0.05, -3.0), 1.0, 0.4], ["arbre_rond", Vector3(0.9, -0.05, -5.6), 0.85, 1.0], ["sapin", Vector3(3.1, -0.05, -6.2), 0.6, 0.0],
			["rocher", Vector3(5.6, 0.0, 0.6), 0.7, 0.5], ["buisson_fleuri", Vector3(4.95, -0.05, 1.25), 0.6, 0.0], ["champignons", Vector3(-2.55, -0.02, 2.5), 1.4, 0.0],
			["fougere", Vector3(-2.6, -0.02, -1.6), 1.0, 0.0], ["souche", Vector3(-3.9, -0.02, 0.4), 0.8, 0.0], ["lanterne", Vector3(5.8, -0.02, -0.6), 0.75, 2.6],
			["fleurs", Vector3(1.4, 0.0, 2.6), 0.8, 0.0], ["fleurs", Vector3(4.05, 0.0, 2.3), 0.7, 1.0], ["fleurs", Vector3(-0.6, 0.0, -2.0), 0.8, 2.0]]:
		_objet(d[0], d[1], d[2], d[3])
	# au loin : îles, château
	for d in [[Vector3(-30, -3.5, -62), 1.3], [Vector3(34, -1.5, -80), 1.5], [Vector3(2, 1.5, -118), 1.6], [Vector3(66, 6, -120), 1.8], [Vector3(-66, 5, -112), 1.8]]:
		var i := _objet("ile_flottante", d[0], d[1])
		_iles.append(i)
		for a in [["sapin", Vector3(-5.0, 0.2, 1.0)], ["arbre_automne", Vector3(5.2, 0.2, -1.0)], ["cerisier", Vector3(-3.4, 0.2, 3.4)]]:
			var o := _objet(a[0], Vector3.ZERO, 1.0)
			o.reparent(i, false)
			o.position = a[1]
	var ch := _objet("donjon", Vector3(34, -1.4, -80), 0.6, 0.6)
	ch.name = "chateau"
	# mer de nuages
	var nm := StandardMaterial3D.new()
	nm.albedo_color = Color(1.0, 0.88, 0.9)
	nm.roughness = 1.0
	nm.emission_enabled = true
	nm.emission = Color(0.55, 0.32, 0.42)
	nm.emission_energy_multiplier = 0.35
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	var sph := SphereMesh.new()
	sph.radial_segments = 14
	sph.rings = 7
	sph.material = nm
	for i in 170:
		var m := MeshInstance3D.new()
		m.mesh = sph
		var z := rng.randf_range(-170, 4)
		m.position = Vector3(rng.randf_range(-1.0, 1.0) * (45.0 - z * 0.9), -13.5 + z * 0.02 + rng.randf_range(-1.5, 1.5), z)
		var e := rng.randf_range(9, 24)
		m.scale = Vector3(e, e * rng.randf_range(0.35, 0.55), e)
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
		_nuages.append(m)
	# lucioles
	var gp := GPUParticles3D.new()
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(8, 2.5, 6)
	pm.gravity = Vector3(0, 0.05, 0)
	pm.initial_velocity_max = 0.3
	pm.spread = 180.0
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.4
	pm.scale_min = 0.4
	pm.color = Color(1.0, 0.85, 0.45)
	gp.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.07, 0.07)
	q.material = Vfx.mat_particule(true)
	gp.draw_pass_1 = q
	gp.amount = 70
	gp.lifetime = 7.0
	gp.preprocess = 7.0
	gp.position = Vector3(0, 2.0, 0)
	add_child(gp)
	for i in HEROS.size():
		var h := Heros.new()
		add_child(h)
		var muette := Camera3D.new()
		add_child(muette)
		h.preparer(null, muette)
		h.actif = false
		h.changer_classe(Partie.tenue(HEROS[i].classe))
		h.position = _place(i) + Vector3.UP * 0.1
		h._cap = [0.34, 0.24, 0.14, 0.04, -0.04, -0.14, -0.24, -0.34][i]
		h._t = i * 1.7
		_heros.append(h)
	_cam = Camera3D.new()
	_cam.fov = 38.0
	add_child(_cam)
	_cam.make_current()
	_cam.position = _oeil + Vector3(0, 1.2, 4.0)
	_regler()


func _place(i: int) -> Vector3:
	return Vector3(-3.15 + 0.90 * i, 0.0, [0.95, 0.45, 0.1, -0.08, -0.08, 0.1, 0.45, 0.95][i])


func _regler() -> void:
	Qualite.appliquer(get_viewport(), null, null, null)
	_env.ssao_enabled = Qualite.v("ssao") == 1
	_soleil.shadow_enabled = Qualite.v("ombres") > 0.0


# ---------------------------------------------------------------------------------------------- interface

func _espace(h: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size.y = h
	return c


func _interface() -> void:
	var cl := CanvasLayer.new()
	add_child(cl)
	var r := Control.new()
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	cl.add_child(r)
	var g := ThemeOnirique.degrade(Color(ThemeOnirique.NUIT, 0.88), Color(ThemeOnirique.NUIT, 0.0))
	g.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	g.offset_right = 1100
	r.add_child(g)
	var b := ThemeOnirique.degrade(Color(ThemeOnirique.NUIT, 0.0), Color(ThemeOnirique.NUIT, 0.75), true)
	b.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	b.offset_top = -190
	r.add_child(b)
	# options : deux colonnes de texte, on assombrit toute l'image
	_voile = ColorRect.new()
	_voile.color = Color(ThemeOnirique.NUIT, 0.62)
	_voile.set_anchors_preset(Control.PRESET_FULL_RECT)
	_voile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.add_child(_voile)
	# --- principal (groupé en 3 sections claires)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 3)
	v.position = Vector2(110, 68)
	r.add_child(v)
	var t := ThemeOnirique.texte("ONIRIQUE", 156, Color.WHITE, true)
	t.remove_theme_color_override("font_shadow_color")
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = TITRE
	t.material = m
	v.add_child(t)
	v.add_child(ThemeOnirique.texte("Monde ouvert · Double classe · Boss & Arènes", 24, ThemeOnirique.DOUX))
	v.add_child(_espace(14))
	v.add_child(ThemeOnirique.texte("AVENTURE", 16, Color(ThemeOnirique.OR, 0.8), true))
	var d := Partie.lire()
	var taille := 34 if d.is_empty() else 28
	if not d.is_empty():
		var item := ItemMenu.new("CONTINUER", _continuer, 52)
		v.add_child(item)
		var pg := Progres.calculer(d)
		var fiche := ThemeOnirique.texte("NIVEAU %d   ·   %d %%" % [_niveau(d), pg.pour_cent], 26, ThemeOnirique.OR, true)
		item.add_child(fiche)
		fiche.set_anchors_preset(Control.PRESET_CENTER_LEFT)
		fiche.position = Vector2(300, 18)
		v.add_child(ItemMenu.new("NOUVELLE PARTIE", _aller.bind("heros"), taille))
		v.add_child(ItemMenu.new("PROGRESSION", _progression.bind(d), taille))
	else:
		v.add_child(ItemMenu.new("JOUER", _aller.bind("heros"), 54))
	if FileAccess.file_exists(Partie.FICHIER_RAPIDE):
		v.add_child(ItemMenu.new("REPRENDRE LE MODE RAPIDE", _reprendre_rapide, taille))
	v.add_child(_espace(8))
	v.add_child(ThemeOnirique.texte("MODES & ENTRAÎNEMENT", 16, Color(ThemeOnirique.OR, 0.8), true))
	v.add_child(ItemMenu.new("JOUER EN LIGNE", _en_ligne, taille))
	v.add_child(ItemMenu.new("GALERIE DES BOSS", _galerie, taille))
	v.add_child(ItemMenu.new("MODE DÉVELOPPEUR", _developper, taille))
	v.add_child(_espace(8))
	v.add_child(ThemeOnirique.texte("JEU", 16, Color(ThemeOnirique.OR, 0.8), true))
	v.add_child(ItemMenu.new("PARAMÈTRES", _aller.bind("options"), taille))
	if not Intro.a_voir():
		v.add_child(ItemMenu.new("REVOIR L'INTRODUCTION", _revoir, taille))
	var annexes := HBoxContainer.new()
	annexes.add_theme_constant_override("separation", 24)
	annexes.add_child(ItemMenu.new("ARÈNE DE COMBAT", _partir.bind("res://scenes/arene.tscn"), 20))
	annexes.add_child(ItemMenu.new("ANCIENNE VILLE", _partir.bind("res://scenes/main.tscn"), 20))
	v.add_child(annexes)
	v.add_child(ItemMenu.new("QUITTER", func(): get_tree().quit(), taille))
	var aide := ThemeOnirique.texte("↑↓ Naviguer   ·   Entrée / A : Valider   ·   Échap / B : Retour", 17, Color(1, 1, 1, 0.52))
	aide.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	aide.position = Vector2(110, -40)
	r.add_child(aide)
	_ecrans["principal"] = v
	# --- choix du héros (personnage au centre, barre en bas avec petit trait, 2 étapes animées, sans aucun chevauchement)
	var h := VBoxContainer.new()
	h.set_anchors_preset(Control.PRESET_TOP_WIDE)
	h.offset_top = 18
	h.add_theme_constant_override("separation", 3)
	r.add_child(h)
	_titre_etape = ThemeOnirique.texte("ÉTAPE 1 / 2   ·   CHOISIS TA 1re CLASSE", 17, Color(ThemeOnirique.OR, 0.95), true)
	_titre_etape.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	h.add_child(_titre_etape)
	_nom = ThemeOnirique.texte("", 54, ThemeOnirique.TEXTE, true)
	_nom.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	h.add_child(_nom)
	_role = ThemeOnirique.texte("", 20, ThemeOnirique.OR)
	_role.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	h.add_child(_role)
	_saut = ThemeOnirique.texte("", 17, ThemeOnirique.TEXTE, true)
	_saut.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	h.add_child(_saut)
	_saut_texte = ThemeOnirique.texte("", 15, ThemeOnirique.DOUX)
	_saut_texte.custom_minimum_size = Vector2(820, 0)
	_saut_texte.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_saut_texte.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_saut_texte.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	h.add_child(_saut_texte)
	var largeur_btn := func(txt: String, tp: int) -> Vector2:
		return Vector2(ThemeOnirique.gras().get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, tp).x + 64.0, tp * 1.35)
	# Bloc Étape 1 : métier (si Aventurier) + bouton pour passer à la 2e classe
	_bloc_etape1 = VBoxContainer.new()
	_bloc_etape1.add_theme_constant_override("separation", 6)
	_bloc_etape1.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_ligne_un = LigneReglage.liste("Métier", METIERS.map(Specialites.nom), METIERS.find("combattant"), func(i):
		_un = METIERS[int(i)]
		_heros[0].changer_classe(_un)
		Partie.classe = _un
		_maj_duo())
	_bloc_etape1.add_child(_ligne_un)
	_ligne_skin = LigneReglage.liste("Tenue", SKINS.map(func(s): return s[1]), maxi(SKINS.map(func(s): return s[0]).find(Partie.skin), 0), func(i):
		Partie.skin = String(SKINS[int(i)][0])
		for hh in _heros:
			hh._appliquer_skin("*"))
	_bloc_etape1.add_child(_ligne_skin)
	var actions1 := HBoxContainer.new()
	actions1.add_theme_constant_override("separation", 24)
	actions1.alignment = BoxContainer.ALIGNMENT_CENTER
	_btn_suivant = ItemMenu.new("VALIDER LA 1re CLASSE  →", _passer_etape2, 26)
	_btn_suivant.custom_minimum_size = largeur_btn.call("VALIDER LA 1re CLASSE  →", 26)
	actions1.add_child(_btn_suivant)
	var btn_ret1 := ItemMenu.new("RETOUR", _aller.bind("principal"), 22)
	btn_ret1.custom_minimum_size = largeur_btn.call("RETOUR", 22)
	actions1.add_child(btn_ret1)
	_bloc_etape1.add_child(actions1)
	h.add_child(_bloc_etape1)
	# Bloc Étape 2 : choix de la 2e classe (autre que la 1re) + synergie + mode & départ
	_bloc_etape2 = VBoxContainer.new()
	_bloc_etape2.add_theme_constant_override("separation", 6)
	_bloc_etape2.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_bloc_etape2.visible = false
	var ids2 := Specialites.jouables()
	_ligne_deux = LigneReglage.liste("2e classe", ids2.map(func(x: String) -> String: return Specialites.nom(x) + ("  ★" if x in Maitres.PRINCIPALES else "")), maxi(ids2.find(_deux), 0), func(i):
		var cand: String = ids2[int(i)]
		var c0: String = _un if HEROS[_choix].classe == "aventurier" else String(HEROS[_choix].classe)
		if cand == c0:
			cand = ids2[(int(i) + 1) % ids2.size()]
			_ligne_deux.valeur = ids2.find(cand)
			_ligne_deux.queue_redraw()
		_deux = cand
		_maj_duo())
	_bloc_etape2.add_child(_ligne_deux)
	_duo_texte = ThemeOnirique.texte("", 16, ThemeOnirique.DOUX)
	_duo_texte.custom_minimum_size = Vector2(760, 56)
	_duo_texte.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_duo_texte.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_bloc_etape2.add_child(_duo_texte)
	_ligne_mode = LigneReglage.liste("Mode", ["Normal : aventure complète", "Rapide : 12 boss, 15 minutes"], 0, func(i): _rapide = int(i) == 1)
	var ligne := HBoxContainer.new()
	ligne.add_theme_constant_override("separation", 16)
	ligne.alignment = BoxContainer.ALIGNMENT_CENTER
	ligne.add_child(_ligne_mode)
	ligne.add_child(ThemeOnirique.texte("Graine", 20, ThemeOnirique.DOUX))
	_graine = LineEdit.new()
	_graine.placeholder_text = "au hasard"
	_graine.max_length = 9
	_graine.custom_minimum_size = Vector2(165, 38)
	_graine.add_theme_font_override("font", ThemeOnirique.normal())
	_graine.add_theme_font_size_override("font_size", 20)
	for e in [["normal", 0.3], ["focus", 1.0]]:
		var s := StyleBoxFlat.new()
		s.bg_color = Color(1, 1, 1, 0.07)
		s.border_color = Color(ThemeOnirique.OR, e[1])
		s.border_width_bottom = 3
		s.content_margin_left = 12
		_graine.add_theme_stylebox_override(e[0], s)
	ligne.add_child(_graine)
	_bloc_etape2.add_child(ligne)
	var actions2 := HBoxContainer.new()
	actions2.add_theme_constant_override("separation", 24)
	actions2.alignment = BoxContainer.ALIGNMENT_CENTER
	_entrer = ItemMenu.new("ENTRER DANS LE MONDE", func():
		if _puis_ligne:
			_aller("ligne")
		else:
			_jouer(), 28)
	_entrer.custom_minimum_size = largeur_btn.call("JOUER EN LIGNE AVEC CE HÉROS", 28)
	actions2.add_child(_entrer)
	_btn_retour_e1 = ItemMenu.new("← CHANGER LA 1re CLASSE", _revenir_etape1, 22)
	_btn_retour_e1.custom_minimum_size = largeur_btn.call("← CHANGER LA 1re CLASSE", 22)
	actions2.add_child(_btn_retour_e1)
	_bloc_etape2.add_child(actions2)
	h.add_child(_bloc_etape2)
	_ecrans["heros"] = h
	# Barre de sélection des héros CENTRÉE en bas, avec son petit trait doré au-dessus (sans chevauchement même au focus)
	_points = Control.new()
	_points.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	var largeur := 0.0
	for i in HEROS.size():
		var im := ItemMenu.new(HEROS[i].nom, _cliquer_heros.bind(i), 15)
		var w := ThemeOnirique.gras().get_string_size(HEROS[i].nom, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 42.0
		im.custom_minimum_size = Vector2(w, 34)
		im.size = Vector2(w, 34)
		im.position = Vector2(largeur, 0)
		largeur += w + 4.0
		im.focus_entered.connect(_choisir.bind(i))
		_points.add_child(im)
	_points.offset_left = -largeur * 0.5
	_points.offset_right = largeur * 0.5
	_points.offset_top = -84
	_points.offset_bottom = -50
	r.add_child(_points)
	_points_trait = ColorRect.new()
	_points_trait.color = Color(ThemeOnirique.OR, 0.7)
	_points_trait.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_points_trait.offset_left = -largeur * 0.5
	_points_trait.offset_right = largeur * 0.5
	_points_trait.offset_top = -92
	_points_trait.offset_bottom = -90
	_points_trait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.add_child(_points_trait)
	_points_titre = ThemeOnirique.texte("◀  CHOISIS TON HÉROS  ▶", 15, Color(ThemeOnirique.OR, 0.9), true)
	_points_titre.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_points_titre.offset_left = -largeur * 0.5
	_points_titre.offset_right = largeur * 0.5
	_points_titre.offset_top = -116
	_points_titre.offset_bottom = -94
	_points_titre.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	r.add_child(_points_titre)
	# --- options
	var o := EcranReglages.new()
	r.add_child(o)
	o.change.connect(_regler)
	o.retour.connect(_aller.bind("principal"))
	_ecrans["options"] = o
	# --- progression de la partie enregistrée
	_progres = EcranProgres.new()
	_progres.visible = false
	r.add_child(_progres)
	_progres.retour.connect(_aller.bind("principal"))
	# --- en ligne
	_ligne = EcranReseau.new()
	r.add_child(_ligne)
	_ligne.retour.connect(_aller.bind("principal"))
	_ligne.heberger.connect(_heberger)
	_ecrans["ligne"] = _ligne
	# fondu et chargement
	_noir = ColorRect.new()
	_noir.color = ThemeOnirique.NUIT
	_noir.set_anchors_preset(Control.PRESET_FULL_RECT)
	_noir.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.add_child(_noir)
	_charge = ThemeOnirique.texte("", 40, ThemeOnirique.OR, true)
	_charge.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_charge.position = Vector2(110, -120)
	_noir.add_child(_charge)
	create_tween().tween_property(_noir, "modulate:a", 0.0, 1.0)


func _aller(nom: String) -> void:
	_ecran = nom
	for n in _ecrans:
		var e: Control = _ecrans[n]
		e.visible = n == nom
	_points.visible = nom == "heros" and _etape_heros == 1
	_points_titre.visible = nom == "heros" and _etape_heros == 1
	_points_trait.visible = nom == "heros" and _etape_heros == 1
	_voile.visible = nom in ["options", "ligne"]
	if nom == "principal":
		_puis_ligne = false
	_entrer.libelle = "JOUER EN LIGNE AVEC CE HÉROS" if _puis_ligne else "ENTRER DANS LE MONDE"
	_entrer.queue_redraw()
	for h in _heros:
		h.visible = nom != "heros"
	_progres.visible = false
	var e: Control = _ecrans[nom]
	e.position.x = 60.0
	e.modulate.a = 0.0
	var tw := create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(e, "position:x", 110.0, 0.45)
	tw.tween_property(e, "modulate:a", 1.0, 0.35)
	match nom:
		"principal":
			_oeil = OEIL
			_vise = VISE
			for ch in e.find_children("*", "Control", true, false):      # les boutons sont rangés par groupes
				if ch is ItemMenu and (ch as Control).is_visible_in_tree():
					(ch as Control).grab_focus()
					break
		"heros":
			e.position.x = 0.0
			tw.kill()
			e.modulate.a = 0.0
			create_tween().tween_property(e, "modulate:a", 1.0, 0.3)
			_etape_heros = 1
			_bloc_etape1.visible = true
			_bloc_etape2.visible = false
			_points.visible = true
			_points_titre.visible = true
			_points_trait.visible = true
			_titre_etape.text = "ÉTAPE 1 / 2   ·   CHOISIS TA 1re CLASSE"
			_choix = -1
			(_points.get_child(HEROS.map(func(x): return x.classe).find(Partie.classe if HEROS.any(func(x): return x.classe == Partie.classe) else "aventurier")) as Control).grab_focus()
		"options":
			_oeil = OEIL + Vector3(-0.9, 0.1, 0.6)
			_vise = VISE + Vector3(-0.9, 0, 0)
			e.position.x = 0.0
			tw.kill()
			create_tween().tween_property(e, "modulate:a", 1.0, 0.25)
			(e as EcranReglages).ouvrir()
		"ligne":
			e.position.x = 0.0
			tw.kill()
			create_tween().tween_property(e, "modulate:a", 1.0, 0.25)
			_ligne.ouvrir(false)


func _choisir(i: int) -> void:
	if i == _choix:
		return
	_choix = i
	var d: Dictionary = HEROS[i]
	Partie.classe = d.classe if d.classe != "aventurier" else Partie.tenue(_un)
	_nom.text = d.nom
	_role.text = d.role
	var id_base := _un if d.classe == "aventurier" else String(d.classe)
	var arme_nom := String(Armes.FAMILLES[id_base].noms[0]) if Armes.FAMILLES.has(id_base) else ""
	var maitre_nom := String(Maitres.LISTE[Maitres.de(id_base)][0])
	_saut.text = "Arme : %s  ·  Double saut : %s  ·  Coup de maître : %s" % [arme_nom, d.saut, maitre_nom]
	_saut_texte.text = d.texte
	_maj_duo()
	var p := _place(i)
	_oeil = p + Vector3(0.0, 1.35, 5.2)
	_vise = p + Vector3(0.0, 1.05, 0.0)
	_demo = 0.8
	# seul le héros choisi reste en scène, centré
	for j in _heros.size():
		_heros[j].visible = j == i


func _cliquer_heros(i: int) -> void:
	if i != _choix:
		_choisir(i)
	else:
		_passer_etape2()


func _passer_etape2() -> void:
	if _etape_heros == 2:
		return
	_etape_heros = 2
	ThemeOnirique.son(self, 680.0)
	var nom1 := String(HEROS[_choix].nom)
	_titre_etape.text = "1re CLASSE : %s   →   ÉTAPE 2 / 2 : CHOISIS TA 2e CLASSE" % nom1
	_bloc_etape1.visible = false
	_points.visible = false
	_points_titre.visible = false
	_points_trait.visible = false
	_bloc_etape2.visible = true
	_bloc_etape2.modulate.a = 0.0
	_bloc_etape2.position.y += 28.0
	var tw := create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(_bloc_etape2, "modulate:a", 1.0, 0.35)
	tw.tween_property(_bloc_etape2, "position:y", _bloc_etape2.position.y - 28.0, 0.35)
	_oeil = _place(_choix) + Vector3(0.0, 1.55, 6.2)
	_vise = _place(_choix) + Vector3(0.0, 1.15, 0.0)
	_maj_duo()
	_ligne_deux.grab_focus()


func _revenir_etape1() -> void:
	_etape_heros = 1
	ThemeOnirique.son(self, 480.0)
	_titre_etape.text = "ÉTAPE 1 / 2   ·   CHOISIS TA 1re CLASSE"
	_bloc_etape2.visible = false
	_bloc_etape1.visible = true
	_points.visible = true
	_points_titre.visible = true
	_points_trait.visible = true
	_oeil = _place(_choix) + Vector3(0.0, 1.35, 5.2)
	_vise = _place(_choix) + Vector3(0.0, 1.05, 0.0)
	(_points.get_child(_choix) as Control).grab_focus()


## Duo choisi : titre, passifs des deux classes et avantage commun
func _maj_duo() -> void:
	var c: String = HEROS[_choix].classe
	var un := _un if c == "aventurier" else c
	_ligne_un.visible = c == "aventurier"
	if _deux == un:
		# pas deux fois la même : on passe à la suivante
		var ids := Specialites.jouables()
		_deux = ids[(maxi(ids.find(un), 0) + 1) % ids.size()]
		_ligne_deux.valeur = ids.find(_deux)
		_ligne_deux.queue_redraw()
	Partie.duo = [un, _deux]
	var s: Array = Specialites.SYNERGIES[Specialites.synergie(Partie.duo)]
	_duo_texte.text = "%s. %s : %s\n" % [Specialites.titre(un, _deux), s[0], s[1]]
	for id in [un, _deux]:
		_duo_texte.text += "Talent %s : %s\nGeste %s : %s\n" % [Talents.LISTE[id][0], Talents.LISTE[id][1], Gestes.LISTE[id][0], Gestes.LISTE[id][1]]


func _reprendre_rapide() -> void:
	Partie.rapide = true
	if Partie.lire().is_empty():
		Partie.rapide = false
		_aller("heros")
		return
	Partie.continuer()
	_partir("res://scenes/monde.tscn", "Le compte à rebours reprend…")


func _continuer() -> void:
	Partie.continuer()
	_partir("res://scenes/monde.tscn", "Retour dans ton monde…")


## Le monde de la partie en cours (ou un nouveau), avec accès à tout ; rien ne s'enregistre
func _developper() -> void:
	if Partie.lire().is_empty():
		Partie.reprise = {}
		Partie.en_visite = false
		Partie.graine = -1
	else:
		Partie.continuer()
	Partie.dev = true
	_partir("res://scenes/monde.tscn", "Mode développeur…")


## Choisir un boss, son niveau, sa phase, et le combattre avec tout ce qui existe ; rien ne s'enregistre dans la partie
func _galerie() -> void:
	Partie.entrer_galerie()
	_partir("res://scenes/monde.tscn", "Galerie des boss…")


## Pas encore de partie : on choisit d'abord son héros
func _en_ligne() -> void:
	_puis_ligne = Partie.lire().is_empty()
	_aller("heros" if _puis_ligne else "ligne")


## Ouvre son propre monde aux autres, dès qu'il est construit
func _heberger(mode: String) -> void:
	Reseau.heberger_bientot(mode)
	if Partie.lire().is_empty():
		_jouer()
	else:
		_continuer()


func _jouer() -> void:
	Partie.reprise = {}
	Partie.rapide = _rapide
	Partie.nouvelle = not _rapide
	Partie.en_visite = false
	var g := _graine.text.strip_edges()
	Partie.graine = int(g) if g.is_valid_int() else (hash(g) % 100000 if g != "" else -1)
	if Intro.a_voir() and not _rapide:
		Intro.suite = Intro.MONDE
		_partir(Intro.SCENE, "")
	else:
		_partir(Intro.MONDE, "Création du monde…")


static func _niveau(d: Dictionary) -> int:
	var n: Array = d.get("niveaux", [1, 1])
	return int(n[0]) + int(n[1]) - 1


func _revoir() -> void:
	Intro.suite = Intro.ACCUEIL
	_partir(Intro.SCENE, "")


func _progression(d: Dictionary) -> void:
	_ecran = "progression"
	(_ecrans["principal"] as Control).visible = false
	_progres.visible = true
	_progres.ouvrir(d)


func _partir(scene: String, texte := "Chargement…") -> void:
	_charge.text = texte
	_noir.mouse_filter = Control.MOUSE_FILTER_STOP
	var tw := create_tween()
	tw.tween_property(_noir, "modulate:a", 1.0, 0.45)
	tw.tween_interval(0.1)
	tw.tween_callback(func():
		if not scene.ends_with("monde.tscn") and scene != Intro.SCENE:
			ThemeOnirique.adapter(get_window(), false)
		get_tree().change_scene_to_file(scene))


func _unhandled_input(e: InputEvent) -> void:
	if _ecran == "ligne":
		return                              # cet écran se ferme lui-même
	if (e.is_action_pressed("ui_cancel") or (e is InputEventJoypadButton and e.pressed and e.button_index == JOY_BUTTON_B)) and _ecran != "principal":
		ThemeOnirique.son(self, 480.0)
		_aller("principal")


func _process(dt: float) -> void:
	_t += dt
	var f := 1.0 - exp(-dt * 3.2)
	var derive := Vector3(sin(_t * 0.21) * 0.22, sin(_t * 0.31) * 0.07, 0)
	# la caméra monte avec le héros qui saute
	var saut := Vector3.UP * (_heros[_choix].position.y * 0.95 if _ecran == "heros" and _choix >= 0 else 0.0)
	_cam.position = _cam.position.lerp(_oeil + derive + saut, 1.0 - exp(-dt * (6.0 if _ecran == "heros" else 3.2)))
	var cible: Vector3 = _cam.get_meta("vise", _vise)
	cible = cible.lerp(_vise + saut, 1.0 - exp(-dt * 9.0))
	_cam.set_meta("vise", cible)
	_cam.look_at(cible)
	for i in _iles.size():
		_iles[i].position.y += sin(_t * 0.4 + i * 1.9) * dt * 0.35
	for m in _nuages:
		m.position.x += dt * 0.35
		if m.position.x > 45.0 - m.position.z * 0.9:
			m.position.x = -45.0 + m.position.z * 0.9
	# le héros choisi montre son double saut, puis recommence de temps en temps
	if _ecran == "heros" and _choix >= 0:
		var h := _heros[_choix]
		var avant := _demo
		_demo -= dt
		if avant > 0.0 and _demo <= 0.0:
			h.force_saut = true
		if avant > -0.32 and _demo <= -0.32:
			h.force_saut = true
			h.force_saut_tenu = true
		if _demo < -0.75:
			h.force_saut_tenu = false
		if _demo < -6.0:
			_demo = 0.3
	for i in _heros.size():
		if _ecran != "heros" or i != _choix:
			_heros[i].force_saut_tenu = false


func _captures(dossier: String) -> void:
	for e in [["accueil", ""], ["menu_heros", "heros"], ["menu_options", "options"]]:
		if e[1] != "":
			_aller(e[1])
			if e[1] == "heros":
				(_points.get_child(1) as Control).grab_focus()
		await get_tree().create_timer(2.2 if e[1] != "heros" else 1.5).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(dossier.path_join(e[0] + ".png"))
		print("capture : ", e[0])
	get_tree().quit()


func _notification(n: int) -> void:
	if n == NOTIFICATION_APPLICATION_FOCUS_OUT:
		Qualite.son(false)
	elif n == NOTIFICATION_APPLICATION_FOCUS_IN:
		Qualite.son(true)
