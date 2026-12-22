class_name Combattant
extends CharacterBody3D
## Le joueur de l'arène (physique Jolt).
## Vue 2.5D par défaut (caméra haute, visée à la souris, cercle d'aperçu au sol) ; V pour passer en vue
## à la 3e personne par-dessus l'épaule. Les 6 emplacements de sorts (touches 1 à 6) contiennent des sorts
## fabriqués dans la Forge (Tab).
## ZQSD / WASD bouger, Maj courir, Espace sauter, A (Q en AZERTY) esquive, clic gauche lancer le sort,
## clic droit coup d'épée, molette zoom, clic molette maintenu pour tourner la caméra (2.5D).

signal change

const MARCHE := 4.2                # course de base (le personnage est vif par défaut)
const COURSE := 7.2                # Maj : sprint
const SAUT := 6.4
const GRAVITE := 19.0              # plus forte que la vraie : sauts nerveux, retombées rapides
const ELAN_MAX := 7.0              # vitesse en plus gagnée en enchaînant sauts et glissades
const VITESSE_MAX := 17.0
const COUCHE := 2
const PENTE_ISO := -0.82            # inclinaison de la caméra en 2.5D (environ 47°)

var human: Human
var cam: Camera3D
var sorts: Sorts
var magie: Magie
var arene: Node3D
var pivot: Node3D
var bras: SpringArm3D
var yaw := 0.0
var pitch := -0.18
var actif := true
var iso := false
var vise_force := Vector3.INF      # pour les captures : point visé imposé

## Spécialités (duo) et niveaux : ils donnent la vie et la mana maximales (voir specialites.gd)
var duo: Array = ["magicien", "combattant"]
var niveaux_spe: Array = [8, 5]
var xp: Array = [0.0, 0.0]
var pv_max := 100.0
var pv := 100.0
var mana_max := 100.0
var mana := 100.0
var mana_illimitee := false
var choix := 0
var grilles: Array[Dictionary] = []    # les 6 sorts, sous forme de grilles de runes (voir runes.gd)
var recettes: Array[Dictionary] = []   # les mêmes, compilés
var surcharge := 0.0          # 0 à 100 : à 100, surchauffe
var bloque := 0.0             # sorts bloqués (surchauffe)
var epuise := 0.0             # après un sort de niveau 8+ : lent et sans esquive
var incante := 0.0            # temps d'incantation restant
var incante_total := 0.0
var bouclier_pv := 0.0
var _bouclier_t := 0.0
var _bouclier_mat: ShaderMaterial
var _sort_en_cours := {}
var _etourdi := 0.0
var _esquive := 0.0
var _recharge_esquive := 0.0
var _coup := 0.0
var _air := 0.0
## Déplacements rapides : saut enchaîné (bunny hop), double saut, glissade, élan
var elan := 0.0
var _sol_t := 0.0              # temps passé au sol depuis l'atterrissage
var _sauts := 0                # sauts faits depuis le sol (2 = double saut utilisé)
var _espace_avant := false
var glisse := 0.0              # temps restant de glissade
var _glisse_dir := Vector3.ZERO
var _recharge_glisse := 0.0
var _ecrase := 0.0             # écrasement / étirement du corps (atterrissage, saut)
var _penche := Vector2.ZERO
var _vy_avant := 0.0
var _trainee: GPUParticles3D
## commandes imposées (captures automatiques)
var force_entree := Vector2.ZERO
var force_saut := false
var force_glisse := false
var _poussee := Vector3.ZERO
var _anneau: MeshInstance3D
var _apercu: MeshInstance3D
var _apercu_mat: ShaderMaterial
var _epee: Node3D
var vue: VueFPS               # bras et bâton devant la caméra (première personne)
var roulis := 0.0
var _main_att: BoneAttachment3D
var _puits: Node3D                 # la gravité qui naît dans la main pendant l'incantation
var _puits_part: GPUParticles3D
var _puits_ppm: ParticleProcessMaterial
var _puits_k := 0.0
var _lentille_main := {}
var _puits_main: Node3D
var _tourne := false
var _pente := PENTE_ISO
var _cine_t := 0.0
var _cine_pente := PENTE_ISO


func setup(look: Dictionary) -> void:
	collision_layer = COUCHE
	collision_mask = 1 | 4 | 16
	var forme := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.32
	cap.height = 1.78
	forme.shape = cap
	forme.position.y = 0.89
	add_child(forme)
	floor_snap_length = 0.4
	human = Human.new()
	add_child(human)
	human.setup(look)
	for mi in human.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	pivot = Node3D.new()
	pivot.position.y = 1.62
	add_child(pivot)
	bras = SpringArm3D.new()
	bras.margin = 0.2
	var sonde := SphereShape3D.new()
	sonde.radius = 0.2
	bras.shape = sonde
	bras.add_excluded_object(get_rid())
	pivot.add_child(bras)
	cam = Camera3D.new()
	cam.near = 0.08
	cam.far = 800.0
	bras.add_child(cam)
	vue = VueFPS.new()
	vue.name = "VueFPS"
	cam.add_child(vue)
	vue.construire(self)
	calculer_stats(true)
	maitrise.charger()
	add_to_group("joueur")
	for nom in Runes.DEPART:
		grilles.append(Runes.grille_de(nom))
	recompiler()
	_anneau = _faire_anneau()
	_apercu = _faire_apercu()
	_epee = _attacher_epee()
	regler_vue(iso)


## Recalcule vie et mana maximales d'après le duo et les niveaux (remplit si plein = true)
func calculer_stats(plein := false) -> void:
	var ancien_pv := pv_max
	var ancienne_mana := mana_max
	pv_max = Specialites.pv_max(duo, niveaux_spe)
	mana_max = Specialites.mana_max(duo, niveaux_spe)
	if plein:
		pv = pv_max
		mana = mana_max
	else:
		pv = clampf(pv + (pv_max - ancien_pv), 1.0, pv_max)
		mana = clampf(mana + (mana_max - ancienne_mana), 0.0, mana_max)
	change.emit()


## Expérience : partagée entre les deux spécialités ; chaque niveau gagné augmente vie et mana
func gagner_xp(quantite: float) -> void:
	for i in duo.size():
		if int(niveaux_spe[i]) >= Specialites.NIVEAU_MAX:
			continue
		xp[i] = float(xp[i]) + quantite * 0.5
		while float(xp[i]) >= Specialites.xp_requise(int(niveaux_spe[i])) and int(niveaux_spe[i]) < Specialites.NIVEAU_MAX:
			xp[i] = float(xp[i]) - Specialites.xp_requise(int(niveaux_spe[i]))
			niveaux_spe[i] = int(niveaux_spe[i]) + 1
			var s: Dictionary = Specialites.LISTE[duo[i]]
			var a_pv := pv_max
			var a_mana := mana_max
			calculer_stats()
			pv = pv_max
			if arene:
				arene.message("%s niveau %d !   +%d PV   +%d mana" % [s.nom, niveaux_spe[i], int(pv_max - a_pv), int(mana_max - a_mana)], Color(s.couleur).lightened(0.3))
			Vfx.gerbe(get_parent(), global_position + Vector3.UP, "magie", 80, 1.6, s.couleur)
			if magie:
				magie.cercle_runes(global_position, 1.8, s.couleur, 1.2)
	change.emit()


func recompiler() -> void:
	recettes.clear()
	for g in grilles:
		recettes.append(Runes.compiler(g))
	change.emit()


## Le jeu se joue en première personne : caméra dans les yeux, souris capturée, viseur au centre.
func regler_vue(_ignore := false) -> void:
	iso = false
	bras.spring_length = 0.0
	bras.position = Vector3.ZERO
	bras.collision_mask = 0
	cam.fov = 78.0
	cam.near = 0.03
	if actif:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _faire_anneau() -> MeshInstance3D:
	# cercle d'incantation sous les pieds (se remplit pendant l'incantation)
	var m := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(2, 2)
	m.mesh = pm
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/runes_cercle.gdshader")
	mat.set_shader_parameter("vitesse", 1.2)
	m.material_override = mat
	m.position.y = 0.05
	m.visible = false
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	return m


func _faire_apercu() -> MeshInstance3D:
	# aperçu au sol de la zone touchée par le sort choisi (2.5D)
	var m := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(2, 2)
	m.mesh = pm
	_apercu_mat = ShaderMaterial.new()
	_apercu_mat.shader = load("res://shaders/runes_cercle.gdshader")
	_apercu_mat.set_shader_parameter("intensite", 0.38)
	_apercu_mat.set_shader_parameter("vitesse", 0.25)
	m.material_override = _apercu_mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.top_level = true
	add_child(m)
	return m


func _attacher_epee() -> Node3D:
	if human.skeleton == null or human.skeleton.find_bone("hand_r") < 0:
		return null
	var att := BoneAttachment3D.new()
	att.bone_name = "hand_r"
	human.skeleton.add_child(att)
	_main_att = att
	_faire_puits()
	if true:
		return null       # en première personne, l'arme est tenue par la vue (vue_fps.gd), pas par le corps
	var ps := load("res://assets/weapons/epee_fournaise.glb") as PackedScene
	if ps == null:
		return null
	var e: Node3D = ps.instantiate()
	att.add_child(e)
	# l'épée est modélisée lame vers +Y : on la met dans le poing, lame vers l'avant
	e.rotation_degrees = Vector3(0, 0, -90)
	e.position = Vector3(0.0, 0.08, 0.02)
	var aabb := AABB()
	for mi in e.find_children("*", "MeshInstance3D", true, false):
		aabb = aabb.merge((mi as MeshInstance3D).get_aabb())
	var longueur := maxf(aabb.size.x, maxf(aabb.size.y, aabb.size.z))
	if longueur > 0.01:
		e.scale = Vector3.ONE * (1.05 / longueur)
	return e


## Le puits de gravité de la main : un minuscule astre noir avec son disque, et des particules aspirées
func _faire_puits() -> void:
	_puits = Node3D.new()
	_puits.position = Vector3.ZERO
	vue.paume.add_child(_puits)
	var noir := StandardMaterial3D.new()
	noir.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	noir.albedo_color = Color(0, 0, 0)
	var coeur := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.07
	s.height = 0.14
	coeur.mesh = s
	coeur.material_override = noir
	_puits.add_child(coeur)
	var disque := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(0.55, 0.55)
	disque.mesh = pm
	var dm := ShaderMaterial.new()
	dm.shader = load("res://shaders/disque.gdshader")
	disque.material_override = dm
	disque.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	disque.name = "Disque"
	_puits.add_child(disque)
	_puits_part = GPUParticles3D.new()
	_puits_ppm = ParticleProcessMaterial.new()
	_puits_ppm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE_SURFACE
	_puits_ppm.emission_sphere_radius = 1.0
	_puits_ppm.radial_accel_min = -9.0
	_puits_ppm.radial_accel_max = -6.0
	_puits_ppm.tangential_accel_min = 6.0
	_puits_ppm.tangential_accel_max = 10.0
	_puits_ppm.gravity = Vector3.ZERO
	_puits_ppm.spread = 180.0
	_puits_ppm.initial_velocity_max = 0.3
	_puits_part.process_material = _puits_ppm
	var q := QuadMesh.new()
	q.size = Vector2.ONE * 0.06
	q.material = Vfx.mat_particule(true)
	_puits_part.draw_pass_1 = q
	_puits_part.amount = 60
	_puits_part.lifetime = 0.55
	_puits_part.local_coords = true
	_puits_part.emitting = false
	_puits.add_child(_puits_part)
	_puits.visible = false


## La main se charge : plus le sort est haut niveau, plus la masse est forte (astre, lentille, aspiration)
func _charger_main(r: Dictionary, duree: float) -> void:
	if _puits == null:
		return
	var niv: int = r.niveau
	_puits_k = clampf((niv - 2) / 8.0, 0.12, 1.0)
	var col: Color = r.couleur
	var g := Gradient.new()
	g.set_color(0, Color(col.r * 3.0, col.g * 3.0, col.b * 3.0, 0.0))
	g.add_point(0.3, Color(col.r * 3.0, col.g * 3.0, col.b * 3.0, 1.0))
	g.set_color(g.get_point_count() - 1, Color(1, 1, 1, 0.0))
	var gt := GradientTexture1D.new()
	gt.gradient = g
	_puits_ppm.color_ramp = gt
	_puits_ppm.emission_sphere_radius = 0.3 + 0.35 * _puits_k   # près des yeux en première personne : resserré
	_puits_part.amount = 30 + int(70 * _puits_k)
	var dm: ShaderMaterial = (_puits.get_node("Disque") as MeshInstance3D).material_override
	dm.set_shader_parameter("chaud", Color(col.r * 2.5, col.g * 2.0, col.b * 1.6))
	dm.set_shader_parameter("froid", Color(col.r * 0.8, col.g * 0.4, col.b * 1.5))
	_puits.visible = true
	_puits.scale = Vector3.ONE * 0.3
	_puits_part.emitting = true
	if _puits_k > 0.45 and sorts:
		# à partir du niveau 6, la main attire vraiment : exponentiel en approchant de la paume
		_puits_main = sorts.puits(vue.paume.global_position, 2.5 + 3.0 * _puits_k, 0.8, 4.0 + 16.0 * _puits_k, duree + 0.2, vue.paume)
	_lentille_main = Distorsion.lentille(vue.paume.global_position, 0.1 + 0.16 * _puits_k, 0.012 + 0.03 * _puits_k, duree + 0.4, vue.paume, maxf(duree, 0.1))
	vue.incanter(true, r.couleur, int(r.niveau))


func _relacher_main() -> void:
	if _puits == null:
		return
	if _puits_main and is_instance_valid(_puits_main):
		_puits_main.queue_free()
	_puits_main = null
	if not _lentille_main.is_empty():
		Distorsion.relacher(_lentille_main, 0.12)
		_lentille_main = {}
	if _puits.visible:
		# la masse se libère d'un coup : onde dans l'espace autour de la main
		var p := main()
		Distorsion.onde(p + cam.global_basis.z * -1.5, 1.5 + 2.5 * _puits_k, 0.4 + 0.6 * _puits_k, 0.35)
		if _puits_k > 0.6:
			Distorsion.aberration(_puits_k * 0.6)
	_puits.visible = false
	_puits_part.emitting = false


## Arsenal fabriqué dans Blender (tools/blender/make_arsenal.py) : épée d'origine, bâtons, armes à feu.
const ARSENAL := [
	["Épée de la Fournaise", "res://assets/weapons/epee_fournaise.glb", "epee"],
	["Bâton du pèlerin", "res://assets/arsenal/batons/baton_gandalf.glb", "baton"],
	["Bâton de lune", "res://assets/arsenal/batons/baton_cristal.glb", "baton"],
	["Bâton d'os", "res://assets/arsenal/batons/baton_os.glb", "baton"],
	["Bâton runique", "res://assets/arsenal/batons/baton_runique.glb", "baton"],
	["Revolver", "res://assets/arsenal/flingues/revolver.glb", "arme"],
	["Fusil d'assaut", "res://assets/arsenal/flingues/fusil_assaut.glb", "arme"],
	["Fusil à pompe", "res://assets/arsenal/flingues/fusil_pompe.glb", "arme"],
	["Blaster arcanique", "res://assets/arsenal/flingues/blaster_arcane.glb", "arme"],
]
var arme_choisie := 0
const RAPIDITE_INCANTATION := 0.4   # les incantations sont 2,5 fois plus courtes
var _invuln := 0.0
## Progression des sorts (rangs, maîtrise, déblocages, charge) : voir maitrise.gd
var maitrise := Maitrise.new()
var charge := -1.0             # secondes de charge (−1 : pas en train de charger)
var _clic := false
var force_clic := false        # captures automatiques : clic maintenu
var _dernier_sort := ""
var _dernier_t := 0.0
var _cout_charge := 0.0


## Change l'objet tenu en main droite (touche B)
func equiper(i: int) -> void:
	if vue:
		var nom := vue.equiper(i)
		arme_choisie = vue.arme_choisie
		if arene:
			arene.message(nom, Color(1, 0.85, 0.55))


func recette() -> Dictionary:
	return recettes[choix]


func niveau() -> int:
	return int(recette().niveau)


## Position de la main droite (d'où partent les sorts)
func main() -> Vector3:
	if vue and vue.paume:
		return vue.paume.global_position
	if human.skeleton and human.skeleton.find_bone("hand_r") >= 0:
		return human.skeleton.global_transform * human.skeleton.get_bone_global_pose(human.skeleton.find_bone("hand_r")).origin
	return global_position + Vector3.UP * 1.4


## Ce qui est visé : en 2.5D, sous la souris ; à la 3e personne, au centre de l'écran.
func visee() -> Dictionary:
	if vise_force != Vector3.INF:
		var col: Object = null
		var c := sorts._plus_proche(vise_force, 1.0, {}) if sorts else null
		if c:
			col = c
		return {"point": vise_force, "normale": Vector3.UP, "collider": col, "dir": (vise_force - cam.global_position).normalized()}
	var vp := get_viewport()
	var ecran := vp.get_mouse_position() if iso else vp.get_visible_rect().size * 0.5
	var o := cam.project_ray_origin(ecran)
	var d := cam.project_ray_normal(ecran)
	var q := PhysicsRayQueryParameters3D.create(o, o + d * 200.0, 1 | 4 | 8 | 16, [get_rid()])
	var h := get_world_3d().direct_space_state.intersect_ray(q)
	if h.is_empty():
		var sol: Variant = Plane(Vector3.UP, 0.0).intersects_ray(o, d)
		var p: Vector3 = sol if sol != null else o + d * 60.0
		return {"point": p, "normale": Vector3.UP, "collider": null, "dir": d}
	return {"point": h.position, "normale": h.normal, "collider": h.collider, "dir": d}


## Rayon de l'aperçu au sol selon le sort
func rayon_apercu(r: Dictionary) -> float:
	var z: float = r.zone
	match String(r.combo):
		"Éclipse":
			return 8.0 * z
		"Tornade glacée", "Tornade de feu", "Tornade":
			return 5.0 * z
		"Tempête", "Colère du ciel":
			return 5.5 * z
		"Trou noir":
			return 7.0 * z
		"Fusion nucléaire":
			return 30.0
		"Faille":
			return 1.4
		"Singularité":
			return 6.0 * z
	match String(r.forme):
		"cercle":
			return 4.0 * z
		"pluie":
			return 5.0 * z
		"nova", "bouclier":
			return 0.0
	return 2.8 * z


func _unhandled_input(e: InputEvent) -> void:
	if not actif:
		return
	if e is InputEventMouseMotion:
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			yaw -= e.relative.x * 0.0028
			pitch = clampf(pitch - e.relative.y * 0.0028, -1.45, 1.45)
	elif e is InputEventMouseButton:
		if e.button_index == MOUSE_BUTTON_LEFT:
			_clic = e.pressed
		if not e.pressed:
			return
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
			return
		match e.button_index:
			MOUSE_BUTTON_LEFT:
				lancer()
			MOUSE_BUTTON_RIGHT:
				frapper()
	elif e is InputEventKey and e.pressed and not e.echo:
		var k: int = e.physical_keycode
		if k >= KEY_1 and k <= KEY_6:
			choisir(k - KEY_1)
		elif k == KEY_Q:
			esquiver()
		elif k == KEY_H:
			if arene:
				arene.basculer_horde()
		elif k == KEY_N:
			maitrise.tout_debloque = not maitrise.tout_debloque
			if arene:
				arene.message("Tous les sorts débloqués (essai) : " + ("oui" if maitrise.tout_debloque else "non"), Color(1, 0.8, 0.5))
		elif k == KEY_B:
			equiper(arme_choisie + 1)
		elif k == KEY_C:
			if arene:
				arene.ouvrir_fiche()
		elif k == KEY_M:
			mana_illimitee = not mana_illimitee
			if arene:
				arene.message("Mana illimitée : " + ("oui" if mana_illimitee else "non"), Color(0.5, 0.65, 1.0))
		elif k == KEY_F:
			var nom := Distorsion.changer_reglage()
			if arene:
				arene.message("Distorsion : " + nom, Color(0.8, 0.85, 1.0))
		elif k == KEY_TAB or k == KEY_G:
			if arene:
				arene.ouvrir_forge()
		elif k == KEY_ESCAPE:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func choisir(i: int) -> void:
	choix = clampi(i, 0, recettes.size() - 1)
	change.emit()


## Lancer le sort choisi : incantation d'abord (sorts de niveau 3+), puis effets et répartie.
func lancer() -> void:
	if incante > 0.0 or charge >= 0.0 or _etourdi > 0.0:
		return
	if bloque > 0.0:
		if arene:
			arene.message("Surchauffe : sorts bloqués", Color(1, 0.3, 0.2))
		return
	var r := recette()
	var manque := maitrise.manque(r)
	if not manque.is_empty():
		if arene:
			arene.message("%s (rang %d · %s) verrouillé — %s" % [r.nom, r.niveau, Maitrise.nom_rang(int(r.niveau)), Maitrise.texte_manque(manque)], Color(1, 0.55, 0.4))
		return
	var e := maitrise.appliquer(r)
	var c: Dictionary = e.contreparties
	var cout := cout_sort(r)
	if not mana_illimitee:
		if mana < cout:
			if arene:
				arene.message("Pas assez de mana (%d / %d)" % [int(mana), int(cout)], Color(0.5, 0.65, 1.0))
			return
		mana -= cout
	_cout_charge = cout * 0.3
	_sort_en_cours = {"r": r, "c": c, "charge_ok": e.charge_ok}
	incante_total = c.incantation * RAPIDITE_INCANTATION
	incante = incante_total
	human.play("Spell_Simple_Enter" if incante > 0.0 else "Spell_Simple_Shoot", 0.1)
	if incante <= 0.0 and not (e.charge_ok and (_clic or force_clic)):
		_declencher()
	else:
		if incante <= 0.0:
			charge = 0.0          # sort instantané mais chargeable : on passe directement en charge
		_charger_main(e, maxf(incante, 0.3))
		_anneau.visible = true
		var am: ShaderMaterial = _anneau.material_override
		am.set_shader_parameter("couleur", r.couleur)
		am.set_shader_parameter("intensite", 2.2)


## Coût en mana : selon le rang, la spécialité (affinités) et la maîtrise (−3 % par niveau)
func cout_sort(r: Dictionary) -> float:
	var n := maitrise.niveau(String(r.nom))
	return round(Specialites.cout_sort(int(r.niveau), duo, String(r.element)) * (1.0 - 0.03 * (n - 1)))


## Fin d'incantation : si le sort se charge (maîtrise 3+) et que le clic est tenu, on passe en charge
func _fin_incantation() -> void:
	if _sort_en_cours.get("charge_ok", false) and (_clic or force_clic):
		charge = 0.0
		if arene:
			arene.message("Charge…", Color(1, 0.8, 0.5))
	else:
		_declencher()


## Charge : sans limite de durée, mais la mana s'écoule ; le sort grossit, change de couleur et prend de la masse
func _charger(dt: float) -> void:
	if not (_clic or force_clic) or _etourdi > 0.0:
		_declencher()
		return
	if mana_illimitee or mana > _cout_charge * dt:
		if not mana_illimitee:
			mana -= _cout_charge * dt
		charge += dt
	var r: Dictionary = _sort_en_cours.r
	var col := Maitrise.couleur_charge(r.couleur, charge)
	var mc := Maitrise.mult_charge(charge)
	if _puits:
		_puits.scale = Vector3.ONE * (0.25 + 0.18 * sqrt(charge))
		_puits.rotation.y += dt * (6.0 + charge * 2.0)
		var dm: ShaderMaterial = (_puits.get_node("Disque") as MeshInstance3D).material_override
		dm.set_shader_parameter("chaud", Color(col.r * 2.5, col.g * 2.0, col.b * 1.8))
	if not _lentille_main.is_empty():
		_lentille_main.force = 0.02 + 0.03 * mc.masse
		_lentille_main.rayon = 0.15 + 0.12 * mc.masse
		_lentille_main.duree = float(_lentille_main.t) + 1.0
	if vue:
		vue.incanter(true, col, int(clampf(3.0 + charge * 2.0, 1.0, 10.0)))


## Expérience d'un sort (et un peu pour les sorts de base de ses éléments) ; annonce les niveaux gagnés
func _xp_sort(nom: String, q: float, elements: Array = []) -> void:
	for n in maitrise.gagner(nom, q):
		_annonce_niveau(nom, n)
	for el in elements:
		var base: String = Maitrise.BASES.get(String(el), "")
		if base != "" and base != nom:
			for n in maitrise.gagner(base, q * 0.25):
				_annonce_niveau(base, n)


func _annonce_niveau(nom: String, n: int) -> void:
	var t := "%s : maîtrise %d !" % [nom, n]
	if Maitrise.PALIERS.has(n):
		t += "   Débloque : " + String(Maitrise.PALIERS[n][0])
	if arene:
		arene.message(t, Color(1, 0.85, 0.35))
	if magie:
		magie.cercle_runes(global_position, 2.0, Color(1, 0.85, 0.35), 1.2)
	maitrise.sauver()
	recompiler()


## Les dégâts infligés juste après un sort font progresser ce sort
func credit_degats(d: float) -> void:
	if _dernier_t > 0.0 and _dernier_sort != "" and d > 0.0:
		_xp_sort(_dernier_sort, d * 0.15)


func _declencher() -> void:
	var s := _sort_en_cours
	var base: Dictionary = s.r
	var duree_charge := maxf(charge, 0.0)
	charge = -1.0
	var r := maitrise.appliquer(base, duree_charge)
	var c: Dictionary = s.c
	var v := visee()
	var depart := main()
	var dir: Vector3 = (v.point - depart).normalized()
	human.rotation.y = atan2(dir.x, dir.z)
	human.play("Spell_Simple_Shoot", 0.04, 2.2)
	if vue:
		vue.lancer_anim()
	if r.forme == "projectile" or r.forme == "rayon":
		# en 2.5D on tire à hauteur de poitrine vers le point visé
		var but: Vector3 = v.point

		dir = (but - depart).normalized()
	_relacher_main()
	# le sort part de la main mais naît un peu devant (sinon il éblouit, la main est à 45 cm des yeux)
	magie.lancer(r, depart + dir * 1.3, v.point, v.collider)
	_anneau.visible = false
	_dernier_sort = String(base.nom)
	_dernier_t = 4.0
	_xp_sort(_dernier_sort, 10.0 + 2.0 * int(base.niveau) + 4.0 * duree_charge, base.elements)
	# la répartie
	surcharge += c.surcharge
	if c.sang > 0.0:
		subir(pv_max * c.sang, Vector3.ZERO, true)
	if c.epuisement > 0.0:
		epuise = c.epuisement
	if surcharge >= 100.0:
		surcharge = 0.0
		bloque = 3.0
		_etourdi = 1.2
		subir(15.0, Vector3.ZERO, true)
		Vfx.gerbe(sorts, global_position + Vector3.UP, "magie", 60, 1.4, Color(1, 0.2, 0.1))
		if arene:
			arene.message("SURCHAUFFE !", Color(1, 0.25, 0.15))
	change.emit()


func frapper() -> void:
	if _coup > 0.0 or _etourdi > 0.0 or incante > 0.0:
		return
	_coup = 0.5
	if vue:
		vue.coup()
	human.play("Sword_Attack", 0.05, 1.4)
	get_tree().create_timer(0.22).timeout.connect(func():
		var avant := Vector3(-sin(yaw), 0, -cos(yaw))
		var centre := global_position + Vector3.UP + avant * 1.2
		var touche := false
		for c in sorts.dans_sphere(centre, 1.0):
			if c is Cible:
				(c as Cible).subir(24.0, (avant + Vector3.UP * 0.35) * 6.5, centre)
				touche = true
			elif c is RigidBody3D:
				(c as RigidBody3D).apply_impulse(avant * 6.0 * (c as RigidBody3D).mass)
		if touche:
			Vfx.gerbe(sorts, centre, "etincelles", 30, 0.8)
			magie.etoile(centre, Color(1, 0.8, 0.4), 1.6, 0.25)
			if arene:
				arene.hitstop(0.07))


func esquiver() -> void:
	if _recharge_esquive > 0.0 or epuise > 0.0 or not is_on_floor():
		return
	var d := Vector3(velocity.x, 0, velocity.z)
	if d.length() < 0.5:
		d = Vector3(sin(human.rotation.y), 0, cos(human.rotation.y))
	_poussee = d.normalized() * 13.0
	_esquive = 0.35
	_recharge_esquive = 0.8
	human.play("Roll", 0.05, 1.5)
	Vfx.gerbe(sorts, global_position + Vector3.UP * 0.2, "poussiere", 16, 0.6)


func subir(degats: float, impulsion: Vector3, propre := false) -> void:
	if (_esquive > 0.0 or _invuln > 0.0 or glisse > 0.0) and not propre:
		return          # roulade, glissade et courte invulnérabilité après un coup
	if not propre and degats > 0.0:
		_invuln = 0.6
	if bouclier_pv > 0.0 and not propre:
		var absorbe := minf(bouclier_pv, degats)
		bouclier_pv -= absorbe
		degats -= absorbe
		impulsion *= 0.2
		if _bouclier_mat:
			_bouclier_mat.set_shader_parameter("coup", 1.0)
			_bouclier_mat.set_shader_parameter("point_coup", impulsion if impulsion != Vector3.ZERO else Vector3.FORWARD)
	pv = maxf(pv - degats, 1.0 if propre else 0.0)
	_poussee += impulsion
	if not propre and degats >= 12.0:
		human.play("Hit_Chest", 0.05)
		_etourdi = 0.25
	elif not propre and degats > 0.0:
		_ecrase = 0.2
	if pv <= 0.0:
		pv = pv_max
		global_position = Vector3(0, 1, 10)
		if arene:
			arene.message("K.O. — retour au départ", Color(1, 0.4, 0.3))
	change.emit()


func soigner(v: float) -> void:
	if v <= 0.5:
		return
	pv = minf(pv + v, pv_max)
	Vfx.nombre(get_parent(), global_position + Vector3.UP * 2.2, v, Color(0.5, 1.0, 0.55))
	change.emit()


func proteger(montant: float, duree: float, mat: ShaderMaterial) -> void:
	bouclier_pv = montant
	_bouclier_t = duree
	_bouclier_mat = mat
	mat.set_shader_parameter("coup", 0.0)


## Le corps vit avec la vitesse : il se penche dans la course et les virages, s'écrase à l'atterrissage,
## s'étire au saut, se couche en arrière pendant la glissade ; traînée lumineuse au-delà de 10 m/s.
func _animer_corps(dt: float, vit: float) -> void:
	var avant := Vector3(sin(human.rotation.y), 0, cos(human.rotation.y))
	var hv := Vector3(velocity.x, 0, velocity.z)
	var cible_penche := Vector2(clampf(hv.dot(avant) / 14.0, -0.2, 0.32), 0.0)
	if glisse > 0.0:
		cible_penche.x = -0.55
	# virage : on penche vers l'intérieur selon la rotation demandée
	var vire := wrapf(atan2(velocity.x, velocity.z) - human.rotation.y, -PI, PI) if vit > 1.0 else 0.0
	cible_penche.y = clampf(-vire * vit * 0.05, -0.35, 0.35)
	_penche = _penche.lerp(cible_penche, 1.0 - exp(-dt * 10.0))
	human.rotation.x = _penche.x
	human.rotation.z = _penche.y
	_ecrase = move_toward(_ecrase, 0.0, dt * 2.2)
	var e := _ecrase
	human.scale = Vector3(1.0 + e * 0.6, 1.0 - e, 1.0 + e * 0.6)
	human.position.y = -0.28 if glisse > 0.0 else 0.0
	if cam:
		cam.fov = lerpf(cam.fov, 78.0 + clampf((vit - 6.0) * 1.2, 0.0, 14.0), 1.0 - exp(-dt * 4.0))


## Plan « cinéma » pour les grands sorts dans le ciel : la caméra se relève un moment (2.5D)
func cinematique(pente: float, duree: float) -> void:
	_cine_pente = pente
	_cine_t = duree


func attirer(v: Vector3) -> void:
	_poussee += v


func _physics_process(dt: float) -> void:
	bloque = maxf(bloque - dt, 0.0)
	epuise = maxf(epuise - dt, 0.0)
	_invuln = maxf(_invuln - dt, 0.0)

	_etourdi = maxf(_etourdi - dt, 0.0)
	_esquive = maxf(_esquive - dt, 0.0)
	_recharge_esquive = maxf(_recharge_esquive - dt, 0.0)
	_coup = maxf(_coup - dt, 0.0)
	surcharge = maxf(surcharge - dt * 6.0, 0.0)
	pv = minf(pv + dt * 2.0, pv_max)
	mana = minf(mana + dt * Specialites.regen_mana(mana_max), mana_max)
	if _bouclier_t > 0.0:
		_bouclier_t -= dt
		if _bouclier_t <= 0.0:
			bouclier_pv = 0.0
	if _bouclier_mat:
		var cp: Variant = _bouclier_mat.get_shader_parameter("coup")
		_bouclier_mat.set_shader_parameter("coup", maxf((float(cp) if cp != null else 0.0) - dt * 3.0, 0.0))
		if _bouclier_t <= 0.0:
			_bouclier_mat = null
	var v := visee() if actif or vise_force != Vector3.INF else {}
	if incante > 0.0:
		incante -= dt
		var t := 1.0 - incante / maxf(incante_total, 0.01)
		_anneau.scale = Vector3.ONE * (0.5 + t * 1.3)
		var am: ShaderMaterial = _anneau.material_override
		am.set_shader_parameter("apparition", t)
		human.play("Spell_Simple_Idle", 0.15)
		if _puits and _puits.visible:
			_puits.scale = Vector3.ONE * (0.12 + t * (0.12 + 0.28 * _puits_k))
			_puits.rotation.y += dt * 6.0
		if incante <= 0.0:
			_fin_incantation()
	elif charge >= 0.0:
		_charger(dt)
	_dernier_t = maxf(_dernier_t - dt, 0.0)
	var entree := Vector2.ZERO
	if actif and _etourdi <= 0.0:
		if Input.is_physical_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
			entree.y += 1
		if Input.is_physical_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
			entree.y -= 1
		if Input.is_physical_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
			entree.x -= 1
		if Input.is_physical_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
			entree.x += 1
	if not actif:
		entree = force_entree
	var avant := Vector3(-sin(yaw), 0, -cos(yaw))
	var droite := Vector3(cos(yaw), 0, -sin(yaw))
	var dir := avant * entree.y + droite * entree.x
	if dir.length() > 1.0:
		dir = dir.normalized()
	var saut_appuye := (actif and Input.is_key_pressed(KEY_SPACE)) or force_saut
	var glisse_appuye := (actif and Input.is_key_pressed(KEY_CTRL)) or force_glisse
	var vmax := (COURSE if Input.is_key_pressed(KEY_SHIFT) and actif else MARCHE) * Specialites.vitesse(duo)
	if incante > 0.0:
		vmax *= 0.8                  # on incante en courant (à peine ralenti)
	if charge >= 0.0:
		vmax *= 0.85
	if epuise > 0.0:
		vmax *= 0.6
	var au_sol := is_on_floor()
	# --- glissade (Ctrl) : part avec un coup d'accélération, garde l'élan, se termine en douceur
	_recharge_glisse = maxf(_recharge_glisse - dt, 0.0)
	var plat_v := Vector3(velocity.x, 0, velocity.z)
	if glisse_appuye and au_sol and glisse <= 0.0 and _recharge_glisse <= 0.0 and plat_v.length() > 2.5:
		glisse = 0.75
		_recharge_glisse = 0.35
		_glisse_dir = plat_v.normalized()
		elan = minf(elan + 2.2, ELAN_MAX)
		var v0 := maxf(plat_v.length(), vmax) + 3.0
		velocity.x = _glisse_dir.x * v0
		velocity.z = _glisse_dir.z * v0
		Vfx.gerbe(sorts, global_position + Vector3.UP * 0.1, "poussiere", 18, 0.7)
		human.play("Crouch_Fwd", 0.06, 0.0)
	if glisse > 0.0:
		glisse -= dt
		if not glisse_appuye and glisse < 0.6:
			glisse = minf(glisse, 0.05)
		# on peut infléchir la glissade, et elle ralentit peu
		if dir.length() > 0.1:
			_glisse_dir = _glisse_dir.slerp(dir.normalized(), 1.0 - exp(-dt * 2.5)).normalized()
		var vs := maxf(Vector3(velocity.x, 0, velocity.z).length() - 3.5 * dt, 0.0)
		velocity.x = _glisse_dir.x * vs
		velocity.z = _glisse_dir.z * vs
		if vs < 2.5:
			glisse = 0.0
		if int(glisse * 30.0) % 3 == 0:
			Vfx.gerbe(sorts, global_position + Vector3.UP * 0.05, "poussiere", 3, 0.4)
	else:
		# --- course : très réactive au sol, bon contrôle en l'air ; l'élan s'ajoute à la vitesse max
		var but := dir * (vmax + elan) + _poussee
		var acc := 14.0 if au_sol else 6.0
		var freine := 18.0 if au_sol and dir.length() < 0.1 else acc
		var k := (freine if but.length() < Vector2(velocity.x, velocity.z).length() else acc) * maxf(vmax, but.length()) * dt
		velocity.x = move_toward(velocity.x, but.x, k)
		velocity.z = move_toward(velocity.z, but.z, k)
	_poussee = _poussee.move_toward(Vector3.ZERO, dt * (30.0 if _esquive > 0.0 else 12.0))
	# --- sauts : garder Espace enchaîne les sauts (bunny hop) ; chaque saut pris juste à l'atterrissage donne de l'élan
	if au_sol:
		if _air > 0.25:
			# atterrissage : écrasement, poussière, et l'élan se garde si on repart tout de suite
			_ecrase = clampf(-_vy_avant / 22.0, 0.1, 0.45)
			if vue:
				vue.atterrir(_ecrase)
			Vfx.gerbe(sorts, global_position + Vector3.UP * 0.05, "poussiere", int(8 + 10 * _ecrase), 0.5 + _ecrase)
			_sol_t = 0.0
		_air = 0.0
		_sauts = 0
		_sol_t += dt
		if glisse <= 0.0 and _sol_t > 0.12:
			elan = move_toward(elan, 0.0, dt * 9.0)          # au sol trop longtemps : on perd l'élan
		if saut_appuye and epuise <= 0.0 and (not _espace_avant or _sol_t < 0.1):
			var bonus := 1.1 if _sol_t < 0.12 else 0.4
			elan = minf(elan + bonus, ELAN_MAX)
			velocity.y = SAUT + (0.8 if glisse > 0.0 else 0.0)
			if glisse > 0.0:
				# saut depuis une glissade : on garde toute la vitesse
				elan = minf(elan + 1.0, ELAN_MAX)
				glisse = 0.0
			_sauts = 1
			_ecrase = -0.3
			human.play("Jump_Start", 0.05, 1.6)
	else:
		_air += dt
		velocity.y -= GRAVITE * dt
		# double saut (un seul en l'air)
		if saut_appuye and not _espace_avant and _sauts < 2 and _air > 0.08:
			velocity.y = SAUT * 0.9
			_sauts = 2
			_ecrase = -0.25
			Vfx.onde(sorts, global_position + Vector3.UP * 0.1, Color(0.6, 0.85, 1.0), 1.6, 0.25)
			human.play("Jump_Start", 0.05, 2.0)
		if _sauts == 0 and _air > 0.1:
			_sauts = 1          # tombé d'un rebord : il reste le double saut
	_espace_avant = saut_appuye
	_vy_avant = velocity.y
	# limite de vitesse horizontale
	var hv := Vector2(velocity.x, velocity.z)
	if hv.length() > VITESSE_MAX:
		hv = hv.normalized() * VITESSE_MAX
		velocity.x = hv.x
		velocity.z = hv.y
	move_and_slide()
	var plat := Vector2(velocity.x, velocity.z)
	var vit := plat.length()
	# première personne : le corps (dont on ne voit que l'ombre) regarde là où regarde la caméra
	human.rotation.y = yaw + PI
	if _esquive > 0.0 or _coup > 0.0 or incante > 0.0 or _etourdi > 0.0:
		pass
	elif glisse > 0.0:
		human.play("Crouch_Fwd", 0.06, 0.0)
	elif not is_on_floor() and _air > 0.08:
		human.play("Jump", 0.1, 1.4)
	elif vit > 5.0:
		human.play("Sprint", 0.12, clampf(vit / 6.0, 1.0, 2.1))
	elif vit > 0.3:
		human.play("Jog_Fwd", 0.12, clampf(vit / 3.2, 0.9, 1.8))
	elif _coup <= 0.0:
		human.play("Sword_Idle", 0.2)
	_animer_corps(dt, vit)
	# caméra dans les yeux : elle descend pendant la glissade, se couche un peu dans les virages et en glissade,
	# s'enfonce à l'atterrissage, et balance légèrement avec les pas
	var droite_v := Vector3(cos(yaw), 0, -sin(yaw))
	var lat := Vector3(velocity.x, 0, velocity.z).dot(droite_v)
	var roulis_but := -lat * 0.006 + (0.07 if glisse > 0.0 else 0.0)
	roulis = lerpf(roulis, roulis_but, 1.0 - exp(-dt * 8.0))
	pivot.rotation = Vector3(pitch, yaw, roulis)
	var hauteur := 1.05 if glisse > 0.0 else 1.62
	var pas_cam := sin(Time.get_ticks_msec() * 0.001 * (6.0 + vit)) * 0.025 * clampf(vit / 7.0, 0.0, 1.0) if is_on_floor() and glisse <= 0.0 else 0.0
	pivot.position = pivot.position.lerp(Vector3(0, hauteur - _ecrase * 0.25 + pas_cam, 0), 1.0 - exp(-dt * 14.0))
	# aperçu au sol de la zone du sort
	var r := recette()
	var ra := rayon_apercu(r)
	_apercu.visible = ra > 0.0 and not v.is_empty()
	if _apercu.visible:
		var p: Vector3 = v.point
		_apercu.global_position = Vector3(p.x, maxf(p.y, 0.0) + 0.07, p.z)
		_apercu.scale = Vector3.ONE * ra
		_apercu_mat.set_shader_parameter("couleur", r.couleur)
	if global_position.y < -30.0:
		global_position = Vector3(0, 2, 10)
		velocity = Vector3.ZERO
