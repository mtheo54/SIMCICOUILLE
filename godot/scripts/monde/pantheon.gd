class_name PantheonRush
extends Node3D
## Mode Boss Rush / Panthéon (Autel doré près de la place du marché, touche E) :
## Enchaîne 5 boss d'affilée (Grosh -> Vieux Chêne -> Yéti -> Kitsune -> Basalte) dans des combats rapides
## avec soin partiel entre chaque manche, chrono global et +3000 XP à la victoire !

const ORDRE := ["roi_gobelin", "chene", "yeti", "kitsune", "titan"]

var monde: Monde
var actif := false
var manche := 0
var chrono := 0.0
var _autel: Node3D
var _boss_courant: Boss
var _e_tenu := false
var _t_inv := 0.0


func preparer(m: Monde) -> void:
	monde = m
	_creer_autel()


func _creer_autel() -> void:
	if is_instance_valid(_autel):
		_autel.queue_free()
	_autel = Node3D.new()
	add_child(_autel)
	var p2 := Vector2(18, 28)
	_autel.global_position = Vector3(p2.x, monde.gen.hauteur(p2.x, p2.y), p2.y)
	var socle := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.bottom_radius = 1.6
	cm.top_radius = 1.2
	cm.height = 1.3
	socle.mesh = cm
	socle.position.y = 0.65
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.95, 0.78, 0.24)
	mat.metallic = 0.55
	mat.roughness = 0.25
	socle.material_override = mat
	_autel.add_child(socle)
	var cristal := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.65
	sm.height = 1.3
	cristal.mesh = sm
	cristal.position.y = 2.15
	cristal.material_override = Vfx.mat_lumiere(Color(1.0, 0.85, 0.3), 3.0)
	_autel.add_child(cristal)
	var lbl := Label3D.new()
	lbl.text = "PANTHÉON BOSS RUSH — [E] 5 Boss"
	lbl.font_size = 44
	lbl.modulate = Color(1.0, 0.9, 0.38)
	lbl.outline_size = 10
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.position.y = 3.6
	_autel.add_child(lbl)


func _physics_process(dt: float) -> void:
	if monde == null or monde.heros == null or not is_instance_valid(monde.heros):
		return
	_t_inv = maxf(_t_inv - dt, 0.0)
	if not actif and is_instance_valid(_autel):
		var d := monde.heros.global_position.distance_to(_autel.global_position)
		var appui_e := Input.is_key_pressed(KEY_E)
		if d < 4.5 and Arene.dedans == null:
			if appui_e and not _e_tenu:
				_demarrer()
			elif _t_inv <= 0.0:
				_t_inv = 5.0
				monde.ecran.message("Appuie sur [E] pour lancer le Panthéon Boss Rush (5 boss d'affilée) !", Color(1.0, 0.88, 0.35))
		_e_tenu = appui_e
	elif actif:
		chrono += dt
		if monde.combat.pv <= 0.0:
			actif = false
			if is_instance_valid(_boss_courant):
				_boss_courant.queue_free()
			monde.ecran.message("Panthéon échoué à la manche %d / %d." % [manche + 1, ORDRE.size()], Color(1.0, 0.35, 0.3))


func _demarrer() -> void:
	actif = true
	manche = 0
	chrono = 0.0
	monde.ecran.message("★ PANTHÉON BOSS RUSH LANCÉ — 5 BOSS À LA SUITE !", Color(1.0, 0.85, 0.25))
	Bruits.jouer(monde.heros, "charge", monde.heros.global_position, 0.8, 6.0)
	_invoquer_manche()


func _invoquer_manche() -> void:
	if not actif or not is_instance_valid(monde.heros):
		return
	var esp: String = ORDRE[manche]
	var b := Boss.creer(esp)
	monde.add_child(b)
	var niv := maxi(monde.combat.niveau_heros(), int(Boss.fiche_de(esp).niveau))
	b.preparer(esp, niv, monde.heros)
	b.monde = monde.gen
	b.magie = monde.magie
	var p := monde.heros.global_position + monde.heros.avant_monde() * 18.0
	p.y = monde.gen.hauteur(p.x, p.z)
	b.global_position = p
	b.maison = p
	b._reveil()
	_boss_courant = b
	b.vaincu.connect(_boss_tombe)
	monde.ecran.message("★ PANTHÉON %d / %d : %s !" % [manche + 1, ORDRE.size(), String(b.fiche.nom).to_upper()], b.fiche.couleur)


func _boss_tombe(_b: Boss) -> void:
	if not actif:
		return
	manche += 1
	if manche >= ORDRE.size():
		actif = false
		monde.combat.gagner_xp(3000.0)
		Bruits.jouer(monde.heros, "victoire", monde.heros.global_position, 1.0, 6.0)
		monde.ecran.message("★ PANTHÉON TERMINÉ EN %.1f s ! (+3000 XP · TITRE : MAÎTRE DU PANTHÉON)" % chrono, Color(1.0, 0.9, 0.3))
		return
	monde.combat.soigner(monde.combat.pv_max * 0.4)
	monde.ecran.message("Manche %d / %d réussie ! (+40 %% PV) Prochain boss dans 3 s…" % [manche, ORDRE.size()], Color(0.55, 1.0, 0.65))
	get_tree().create_timer(3.0).timeout.connect(_invoquer_manche)
