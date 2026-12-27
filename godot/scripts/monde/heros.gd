class_name Heros
extends CharacterBody3D
## Le héros jouable du monde du dessus, en TROISIÈME PERSONNE (tools/blender/make_heros.py, squelette de 16 os).
##
## Déplacements repris de Twisted (sans glisser le long des murs) :
##   course rapide permanente · Maj : dash (3 charges qui se rechargent, une fois en l'air) · Espace : saut
##   (tampon et marge au bord du vide), dash-saut, glissade-saut, sauts muraux (3 par saut) ·
##   C ou Ctrl : glissade au sol / écrasement en l'air ; sauter juste après un écrasement fait rebondir très haut.
## Double saut selon la classe :
##   athlète : salto arrière · magicien : un sort frappe le sol là où l'on vise (dégâts, onde de choc, recul) ·
##   scientifique : réacteur dorsal et mini-mitrailleuses qui tirent vers le bas tant qu'on tient Espace ·
##   autres classes : petite vrille.
## Animation : les os sont tournés par code ; chaque os suit sa pose par un ressort (mouvement fluide de
## dessin animé, léger dépassement), plus un écrasement-étirement de tout le corps.

const BORD := 770.0
const MARCHE := 11.0
const GLISSE := 17.0
const ACCEL := 110.0
const ACCEL_AIR := 40.0
const FREIN_EXCES := 14.0
const SAUT := 9.6
const DOUBLE := 9.0
const GRAVITE := 27.0
const MUR_HAUT := 10.0
const MUR_POUSSE := 10.0
const SAUTS_MUR := 3
const PIQUE := 55.0
const REBOND := 0.55
const DASH_SAUT := 0.8
const DASH_DIST := 7.0
const DASH_DUREE := 0.18
const ROULADE := 0.5                       # la roulade finit après l'élan, sans retenir le héros
const DASH_CHARGES := 3
const DASH_RECHARGE := 0.9
const CARBURANT := 1.3                    # secondes de réacteur (scientifique)
const CLASSES := ["aventurier", "athlete", "magicien", "scientifique", "combattant", "policier", "medecin", "ingenieur", "batisseur", "pilote", "survivaliste", "artiste", "hors_la_loi", "entrepreneur", "samourai", "furry", "conducteur", "floriste"]

var classe := "aventurier"
var gen: GenMonde
var cam: Camera3D
var pivot_cam: Node3D
var grav := Basis.IDENTITY               # repère de la pesanteur : grav.y est le « haut » du héros
var haut_vise := Vector3.UP              # vers quoi il tourne
var droit := true                        # le haut est le vrai haut
var en_vol := false                      # la pesanteur a lâché : il flotte dans l'ascenseur (avec fige)
var _grav_cam := Basis.IDENTITY          # la caméra suit avec un temps de retard
var bras_cam: SpringArm3D
var modele: Node3D                         # tourné vers la direction de course
var salto: Node3D                          # pivot des saltos (au bassin)
var corps: Node3D                          # le .glb
var squelette: Skeleton3D
var actif := true
var yaw_cam := 0.0
var pitch_cam := -0.25

# entrées forcées (captures automatiques)
var force_entree := Vector2.ZERO
var force_saut := false                    # appui (une image)
var force_saut_tenu := false
var force_dash := false
var force_c := false
var force_c_tenu := false

# état du mouvement
var au_sol := true
var _coyote := 0.0
var _tampon := 0.0
var _sauts_air := 1
var _sauts_mur := 0
var _verrou_air := 0.0
var _dash_air := 1
var dash_charges := float(DASH_CHARGES)
var _dash_t := 0.0
var _dash_vit := Vector3.ZERO
var _dash_en_l_air := false
var glisse := false
var _glisse_dir := Vector3.FORWARD
var _glisse_vit := 0.0
var pique := false
var _pique_depuis := Vector3.ZERO
var _ecrase_t := -9.0
var _ecrase_h := 0.0
var _mur_n := Vector3.ZERO
var _vitesse_plate := 0.0
var _cap := 0.0                            # direction du corps
var carburant := CARBURANT
var reacteur := false
var vol := false                         # mode développeur : vole et traverse tout
var vol_vitesse := 30.0
var _t := 0.0
var _anim := ""
var _anim_t := 0.0
var _salto_t := -1.0
var _salto_duree := 0.45
var _salto_tours := -1.0
var _atterri := 0.0
var _frappe := 0.0
var _cadence := 0.0
var _secousse := 0.0
var _clic_saut := false
var _clic_dash := false
var _clic_c := false

# os et poses
var _idx := {}
var _rest_g := {}
var _rest_l := {}
var _rest_pos := {}
var _etat := {}                            # os -> {r, v, c}
var _bassin_y := 0.0
var _bassin_vy := 0.0
var _bassin_cible := 0.0
var _s := 0.0                              # écrasement global
var _vs := 0.0
var _flammes: Array[GPUParticles3D] = []
var _canons: Array[Node3D] = []

# l'arme tenue (armes.gd, modele_arme.gd) : une ou deux pièces accrochées aux mains
var arme_cle := []                         # [famille, forme, cœur, légendaire]
var arme_genre := "lame"
var arme_couleur := Color(1.0, 0.92, 0.7)
var _prises: Array[BoneAttachment3D] = []
var _tenues: Array = [null, null]          # main droite, main gauche
var _ruban: Ruban
var _art := ""
var _art_t := 0.0
var _art_duree := 0.6

# combat (combat.gd) : bonus de classe, geste d'incantation, coups d'arme
var combat: Combat
var skate: Skate
var grappin: Grappin
var emotes: Emotes
var force_grappin := false
var mult_vitesse := 1.0
var charges_max := DASH_CHARGES
var recharge_dash := DASH_RECHARGE
var mult_saut := 1.0
var pesanteur := 1.0                    # moins de 1 sur la face cachée de la Lune
var mult_ecrasement := 1.0
var loup_garou_t := 0.0                  # transformation Loup-garou (FURRY) : 20 s, plus gros, ×2 dégâts, sauts géants, lames d'air
var _loup_visuels: Array[Node3D] = []
var nage := false
var human: Node3D:                         # attendu par la magie : ce qui porte la direction du regard
	get:
		return modele
var iso := false
var _geste := ""
var _geste_lache := false
var _geste_t := 0.0
var _geste_u := 0.0
var _geste_rang := 1
var _geste_charge := 0.0
var _regard_t := 0.0
var _cap_vise := 0.0
var _leve := 0.0
var _coup := -2                            # −2 aucun, −1 tir, 0 à 2 combo
var _coup_t := 0.0
var _coup_duree := 0.4
var _coup_capture := false                 # le coup joué par un mouvement capturé (sinon posé à la main : skate, grappin, nage…)
var _coup_poids := 0.0
var _garde := 0.0                          # reste en garde après un coup donné ou reçu
var _touche_t := 9.0                       # depuis le dernier coup reçu
var _touche_nom := "Hit_Chest"
var _touche_force := 0.0
var _allant := 0.0                         # 0 sur place, 1 en marche : les jambes suivent le coup ou la course
var _tapis_t := 0.0                        # au tapis : reste à terre avant de réapparaître

signal impact_sol(pos: Vector3, force: float)


var fige := false                      # emporté par l'ascenseur : plus de physique
var dessous := false                   # dans le monde à l'envers : ni relief, ni eau, ni bord du monde
var refuge := Callable()               # où l'on revient quand on tombe dans le vide du dessous
var vue_libre := 0.0                   # temps pendant lequel la caméra n'obéit qu'à la souris


func preparer(g: GenMonde, camera: Camera3D) -> void:
	gen = g
	cam = camera
	collision_layer = 2
	collision_mask = 1
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON
	floor_max_angle = deg_to_rad(50.0)
	floor_snap_length = 0.4
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.42
	cap.height = 1.7
	cs.shape = cap
	cs.position.y = 0.85
	add_child(cs)
	modele = Node3D.new()
	modele.position.y = 0.07          # les pieds sur les mottes et les pavés, pas dedans
	add_child(modele)
	salto = Node3D.new()
	salto.position.y = 0.85
	modele.add_child(salto)
	pivot_cam = Node3D.new()
	pivot_cam.top_level = true
	add_child(pivot_cam)
	bras_cam = SpringArm3D.new()
	bras_cam.spring_length = 4.6
	bras_cam.margin = 0.3
	bras_cam.collision_mask = 1 | Boss.COUCHE_CAMERA
	var sph := SphereShape3D.new()
	sph.radius = 0.25
	bras_cam.shape = sph
	pivot_cam.add_child(bras_cam)
	cam.reparent(bras_cam, false)
	cam.transform = Transform3D.IDENTITY
	skate = Skate.new()
	skate.h = self
	add_child(skate)
	grappin = Grappin.new()
	grappin.h = self
	add_child(grappin)
	changer_classe(classe)


func changer_classe(c: String) -> void:
	classe = c
	_couper_reacteur()
	if corps:
		corps.queue_free()
	_flammes.clear()
	_canons.clear()
	corps = (load("res://assets/heros/heros_%s.glb" % c) as PackedScene).instantiate()
	salto.add_child(corps)
	corps.position.y = -0.85
	# armes à la texture sale et pixelisée, comme les monstres
	Toon.appliquer(corps, 0.006 if c == "furry" else 0.012, false, true, 0.03, ["h_metal", "h_metal_f", "h_bois"])
	for mi in corps.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	squelette = corps.find_children("*", "Skeleton3D", true, false)[0]
	_idx.clear()
	_rest_g.clear()
	_rest_l.clear()
	_etat.clear()
	_appliquer_skin(Partie.skin)
	for i in squelette.get_bone_count():
		var n := squelette.get_bone_name(i)
		_idx[n] = i
		_rest_g[n] = squelette.get_bone_global_rest(i).basis.orthonormalized()
		_rest_l[n] = squelette.get_bone_rest(i).basis
		_rest_pos[n] = squelette.get_bone_rest(i).origin
		_etat[n] = {"r": Vector3.ZERO, "v": Vector3.ZERO, "c": Vector3.ZERO}
	if c == "scientifique":
		# flammes du réacteur et bouches des mitrailleuses, accrochées au torse
		var ba := BoneAttachment3D.new()
		squelette.add_child(ba)
		ba.bone_name = "torse"
		for s in [-1.0, 1.0]:
			var f := _flamme()
			ba.add_child(f)
			f.position = Vector3(s * 0.1, 0.82 - 0.98, -0.28)
			_flammes.append(f)
			var b := Node3D.new()
			ba.add_child(b)
			b.position = Vector3(s * 0.24, 0.68 - 0.98, -0.24)
			_canons.append(b)
	_prises.clear()
	var cle := arme_cle
	arme_cle = []
	if cle.is_empty() or combat == null and not Armes.FAMILLES.has(cle[0]):
		cle = ["", 1, "acier", false]
	if combat == null or cle[0] == "":
		cle = [c if Armes.FAMILLES.has(c) else "combattant", cle[1], cle[2], cle[3]]
	armer(cle[0], cle[1], cle[2], cle[3])


## Met une arme dans ses mains
func armer(famille: String, forme := 1, coeur := "acier", legende := false) -> void:
	var cle := [famille, forme, coeur, legende]
	if cle == arme_cle or squelette == null:
		return
	arme_cle = cle
	arme_genre = Armes.FAMILLES[famille].genre
	arme_couleur = Armes.COEURS[coeur].couleur
	for p in _prises:
		if is_instance_valid(p):
			p.queue_free()
	_prises.clear()
	_tenues = ModeleArme.faire(famille, forme, coeur, legende)
	for i in 2:
		var n: Node3D = _tenues[i]
		if n == null:
			continue
		var os := "main_d" if i == 0 else "main_g"
		var ba := BoneAttachment3D.new()
		squelette.add_child(ba)
		ba.bone_name = os
		_prises.append(ba)
		ba.add_child(n)
		var b := Basis.IDENTITY
		if arme_genre in ["tir", "obus", "arc"]:
			b = Basis(Vector3.RIGHT, PI * 0.5)      # bras baissé, le canon regarde le sol ; bras tendu, il vise
		elif arme_genre == "poings":                # la manchette suit l'avant-bras
			var bras := squelette.get_bone_global_rest(_idx["avbras_d" if i == 0 else "avbras_g"]).origin - squelette.get_bone_global_rest(_idx[os]).origin
			b = Basis(Quaternion(Vector3.UP, bras.normalized()))
		n.transform = squelette.get_bone_global_rest(_idx[os]).affine_inverse() * Transform3D(b, Vector3(-0.48 if i == 0 else 0.48, 0.8, 0.03))
		if legende:
			var g := GPUParticles3D.new()
			n.add_child(g)
			_aura(g, ModeleArme.lame(famille, forme))


## Braises d'or qui montent d'une arme légendaire
func _aura(g: GPUParticles3D, l: Array) -> void:
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = ((l[1] - l[0]) as Vector3).abs() * 0.5 + Vector3.ONE * 0.05
	pm.direction = Vector3.UP
	pm.spread = 40.0
	pm.initial_velocity_min = 0.15
	pm.initial_velocity_max = 0.6
	pm.gravity = Vector3(0, 0.5, 0)
	pm.scale_min = 0.4
	pm.scale_max = 1.0
	g.position = (l[0] + l[1]) * 0.5
	g.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2.ONE * 0.05
	q.material = Flammes._braise(Color(1.0, 0.78, 0.25).lerp(arme_couleur, 0.3))
	g.draw_pass_1 = q
	g.amount = 26
	g.lifetime = 0.9
	g.local_coords = false
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _tenue_n(i := 0) -> Node3D:
	var n: Variant = _tenues[i] if _tenues[i] != null else _tenues[1 - i]
	return n if is_instance_valid(n) and (n as Node3D).is_inside_tree() else null


## Le bout de l'arme (canon, pointe) dans le monde
func bout_arme(i := 0) -> Vector3:
	var n := _tenue_n(i)
	if n == null:
		return global_position + grav.y * 1.2 + avant_monde() * 0.5
	var p: Vector3 = n.global_transform * (ModeleArme.lame(arme_cle[0], arme_cle[1])[1] as Vector3)
	if arme_genre in ["tir", "obus", "arc"]:         # le bras n'est pas encore levé : le coup part quand même devant
		var o := global_position + grav.y * 1.3 + avant_monde() * 0.75 + grav.y.cross(avant_monde()) * (-0.2 if i == 0 else 0.2)
		p = p if p.distance_to(o) < 0.6 else o
	return p


## L'arme s'embrase ou se gorge de lumière pendant qu'elle se charge
func charger_arme(col: Color, duree: float, feu: bool) -> void:
	var n := _tenue_n()
	if n == null:
		return
	var l := ModeleArme.lame(arme_cle[0], arme_cle[1])
	var x := Node3D.new()
	n.add_child(x)
	x.position = l[1]
	if feu:
		for i in 3:
			var b := Flammes.brasier(x, 1.1 + 0.4 * i, col, false, i == 2, i == 2, 0.12)
			b.position = (l[0] - l[1]) * (0.3 * i)
	else:
		var p := Vfx.gerbe(x, x.global_position, "magie", 60, 0.5, col)
		p.one_shot = false
	var om := OmniLight3D.new()
	om.light_color = col
	om.omni_range = 9.0
	om.light_energy = 0.0
	x.add_child(om)
	var tw := x.create_tween()
	tw.tween_property(om, "light_energy", 7.0, duree)
	tw.tween_property(om, "light_energy", 0.0, 0.3)
	tw.tween_callback(x.queue_free)


## Traînée de lumière derrière la lame
class Ruban extends MeshInstance3D:
	var pts := []
	var _im := ImmediateMesh.new()
	var _mat: StandardMaterial3D

	func _init() -> void:
		mesh = _im
		top_level = true
		cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		_mat = Vfx.mat_lumiere(Color.WHITE, 0.9)
		_mat.vertex_color_use_as_albedo = true
		_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		material_override = _mat

	func suivre(actif: bool, a: Vector3, b: Vector3, col: Color, dt: float) -> void:
		for p in pts:
			p[2] += dt
		while not pts.is_empty() and pts[0][2] > 0.17:
			pts.pop_front()
		if actif:
			if not pts.is_empty() and (pts[-1][1] as Vector3).distance_to(b) > 4.0:
				pts.clear()                      # il vient de filer ailleurs
			pts.append([a, b, 0.0])
		_im.clear_surfaces()
		if pts.size() < 3:
			return
		_im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for i in pts.size():
			var u := clampf(1.0 - float(pts[i][2]) / 0.17, 0.0, 1.0)
			_im.surface_set_color(Color(col.r * 1.4, col.g * 1.4, col.b * 1.4, 0.0))
			_im.surface_add_vertex((pts[i][0] as Vector3).lerp(pts[i][1], 0.35 + 0.4 * (1.0 - u)))
			_im.surface_set_color(Color(col.r * 1.4 + 0.3, col.g * 1.4 + 0.3, col.b * 1.4 + 0.3, u * u * 0.9))
			_im.surface_add_vertex(pts[i][1])
		_im.surface_end()


func _flamme() -> GPUParticles3D:
	var p := GPUParticles3D.new()
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0, -1, 0)
	pm.spread = 10.0
	pm.initial_velocity_min = 6.0
	pm.initial_velocity_max = 9.0
	pm.gravity = Vector3.ZERO
	pm.damping_min = 8.0
	pm.damping_max = 10.0
	pm.scale_min = 0.6
	pm.scale_max = 1.1
	var g := Gradient.new()
	g.set_color(0, Color(3.0, 2.4, 1.2, 1.0))
	g.add_point(0.35, Color(2.5, 0.9, 0.2, 0.9))
	g.set_color(g.get_point_count() - 1, Color(0.3, 0.3, 0.3, 0.0))
	var gt := GradientTexture1D.new()
	gt.gradient = g
	pm.color_ramp = gt
	var cv := Curve.new()
	cv.add_point(Vector2(0, 0.6))
	cv.add_point(Vector2(0.3, 1.0))
	cv.add_point(Vector2(1, 0.1))
	var ct := CurveTexture.new()
	ct.curve = cv
	pm.scale_curve = ct
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.22, 0.22)
	q.material = Vfx.mat_particule(true)
	p.draw_pass_1 = q
	p.amount = 40
	p.lifetime = 0.25
	p.local_coords = false
	p.emitting = false
	return p


# ---------------------------------------------------------------------------------------------- entrées

func _unhandled_input(e: InputEvent) -> void:
	if not actif:
		return
	if combat:
		combat.entree(e)
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_tourner(e.relative * 0.0025 * float(Qualite.o.sensibilite))
	elif Touches.appui(e, "saut"):
		_clic_saut = true
	elif Touches.appui(e, "dash"):
		_clic_dash = true
	elif Touches.appui(e, "glisse") and not (combat and combat.parade and e is InputEventJoypadButton):
		_clic_c = true
	elif Touches.appui(e, "skate"):
		skate.basculer()
	elif Touches.appui(e, "grappin"):
		_utiliser_grappin()
	elif Touches.appui(e, "classes"):
		if combat:
			# échange les deux classes du duo (tenue, arme et double saut suivent la première)
			combat.changer_duo(0, combat.duo[1])
		else:
			changer_classe(CLASSES[(CLASSES.find(classe) + 1) % CLASSES.size()])


func _tourner(d: Vector2) -> void:
	if d.length_squared() > 1e-7:
		vue_libre = 1.4
	yaw_cam -= d.x
	pitch_cam = clampf(pitch_cam - d.y * (-1.0 if Qualite.o.inverser_y else 1.0), -1.2, 0.7)


func _souhait() -> Vector3:
	var v := force_entree
	if actif:
		v += Touches.marche()
	if v.length() > 1.0:
		v = v.normalized()
	var avant := Vector3(-sin(yaw_cam), 0, -cos(yaw_cam))
	var droite := Vector3(cos(yaw_cam), 0, -sin(yaw_cam))
	return avant * v.y + droite * v.x


func _tenu_saut() -> bool:
	return force_saut_tenu or (actif and Touches.tenu("saut"))


func _tenu_c() -> bool:
	return force_c_tenu or (actif and Touches.tenu("glisse"))


# ---------------------------------------------------------------------------------------------- physique

## Après un déplacement instantané : l'image ne glisse pas de l'ancien endroit au nouveau
func sans_lissage() -> void:
	reset_physics_interpolation()
	_lisse_pos = global_position


var _lisse_pos := Vector3.ZERO


func _physics_process(dt: float) -> void:
	_vivre(dt)
	if global_position.distance_to(_lisse_pos) > 2.5 + velocity.length() * dt * 2.0:
		sans_lissage()
	_lisse_pos = global_position


func _vivre(dt: float) -> void:
	_t += dt
	_anim_t += dt
	if _tapis_t > 0.0:
		_tapis_t -= dt
		if _tapis_t <= 0.0:
			fige = false
			reapparaitre()
	vue_libre = maxf(vue_libre - dt, 0.0)
	_tourner_gravite(dt)
	if mort:
		_gisant(dt)
		return
	if fige:
		# dans l'ascenseur : il ne fait que respirer
		velocity = Vector3(0, 2, 0) if en_vol else Vector3.ZERO
		au_sol = not en_vol
		_vitesse_plate = 0.0
		_clic_saut = false
		_clic_dash = false
		_clic_c = false
		_animer(dt, Vector3.ZERO)
		_camera(dt)
		return
	var souhait := _souhait()
	var bouge := souhait.length() > 0.1
	var appui_saut := _clic_saut or force_saut
	var appui_dash := _clic_dash or force_dash
	var appui_c := _clic_c or force_c
	_clic_saut = false
	_clic_dash = false
	_clic_c = false
	force_saut = false
	force_dash = false
	force_c = false
	dash_charges = minf(float(charges_max), dash_charges + dt / recharge_dash)
	if loup_garou_t > 0.0:
		loup_garou_t -= dt
		if loup_garou_t <= 0.0:
			_fin_loup_garou()
	var marche := MARCHE * mult_vitesse * (combat.facteur_vitesse() if combat else 1.0) * (1.5 if loup_garou_t > 0.0 else 1.0) * (0.68 if classe == "floriste" else 1.0)
	_regard_t = maxf(_regard_t - dt, 0.0)
	if vol:
		_voler(dt, souhait)
		return
	_nager(dt)
	if nage:
		marche *= 0.55
	if force_grappin:
		force_grappin = false
		_utiliser_grappin()
	if nage and skate.sur:
		skate.descendre()
	if grappin.physique(dt, appui_saut):
		pique = false
		glisse = false
		_dash_t = 0.0
		if absf(velocity.x) + absf(velocity.z) > 1.0:
			_cap = lerp_angle(_cap, atan2(velocity.x, velocity.z), 1.0 - exp(-dt * 12.0))
		bouger()
		au_sol = false
		if skate.sur:
			skate.recaler()
		_finir_image(dt, souhait)
		return
	if skate.sur:
		var brut := force_entree + (Touches.marche() if actif else Vector2.ZERO)
		skate.physique(dt, souhait, brut, appui_saut, _tenu_saut(), appui_dash, _tenu_c())
		_finir_image(dt, souhait)
		return
	var hauteur_sol := _haut_du_sol()

	# écrasement (en l'air) et glissade (au sol)
	if appui_c and not au_sol and not pique and hauteur_sol > 0.8:
		pique = true
		_pique_depuis = global_position
		_anim_en("ecrasement")
		_dash_t = 0.0
		velocity = Vector3(0, -PIQUE, 0)
	var veut_glisser := _tenu_c() and au_sol and not pique and _dash_t <= 0.0
	if veut_glisser and not glisse:
		var v2 := Vector3(velocity.x, 0, velocity.z)
		_glisse_dir = v2.normalized() if v2.length() > 3.0 else (souhait.normalized() if bouge else _avant())
		glisse = true
		_glisse_vit = maxf(GLISSE, v2.length())
		impact(-0.25)
		Vfx.gerbe(get_parent(), global_position + grav.y * 0.1, "poussiere", 10, 0.6)
	if glisse and not veut_glisser:
		glisse = false

	# dash
	if appui_dash and dash_charges >= 1.0 and not pique and (au_sol or _dash_air > 0):
		var d := souhait.normalized() if bouge else _avant()
		dash_charges -= 1.0
		_dash_t = DASH_DUREE
		_dash_vit = d * (DASH_DIST / DASH_DUREE)
		_dash_en_l_air = not au_sol
		_bruit("dash")
		if combat:
			combat.a_dashe()
		if not au_sol:
			_dash_air -= 1
		glisse = false
		_cap = atan2(d.x, d.z)
		_anim_en("dash" if _dash_en_l_air else "roulade")
		impact(0.25)
		_secousse = maxf(_secousse, 0.15)
		Vfx.gerbe(get_parent(), global_position + grav.y * 0.9, "magie", 18, 0.7, Color(0.55, 0.9, 1.0))

	if appui_saut:
		_tampon = 0.12
	_tampon = maxf(_tampon - dt, 0.0)
	_coyote = 0.1 if au_sol else maxf(_coyote - dt, 0.0)
	_verrou_air = maxf(_verrou_air - dt, 0.0)
	_mur_n = Vector3.ZERO if au_sol else _sonder_mur()

	if _regard_t > 0.0 or (_geste != "" and not _geste_lache):
		# en incantation, il fait face à ce que l'on vise
		_cap = lerp_angle(_cap, _cap_vise if _regard_t > 0.0 else yaw_cam + PI, 1.0 - exp(-dt * 16.0))
	if not (_dash_t > 0.0 and _dash_en_l_air) and not reacteur and not nage:
		# le pas de lune (récompense secrète) : saut tenu, la chute devient flottement
		var g := GRAVITE * pesanteur
		if velocity.y < 1.5 and combat and combat.boss_vaincus.has("lune") and _tenu_saut() and not pique:
			g *= 0.3
			velocity.y = maxf(velocity.y, -7.0)
		velocity.y -= g * dt
	if glisse:
		var vise := souhait.normalized() if bouge else _glisse_dir
		var ang := _glisse_dir.signed_angle_to(vise, Vector3.UP)
		_glisse_dir = _glisse_dir.rotated(Vector3.UP, clampf(ang, -1.6 * dt, 1.6 * dt)).normalized()
		_glisse_vit += (GLISSE - _glisse_vit) * minf(1.0, dt * 1.2)
		velocity.x = _glisse_dir.x * _glisse_vit
		velocity.z = _glisse_dir.z * _glisse_vit
		_cap = atan2(_glisse_dir.x, _glisse_dir.z)
		if int(_t * 25.0) % 2 == 0:
			Vfx.gerbe(get_parent(), global_position + grav.y * 0.05, "poussiere", 2, 0.4)
	elif _dash_t > 0.0:
		_dash_t -= dt
		velocity.x = _dash_vit.x
		velocity.z = _dash_vit.z
		if _dash_en_l_air:
			velocity.y = 0.0
		if _dash_t <= 0.0:
			var d := _dash_vit.normalized()
			var v := 16.0 if _dash_en_l_air else marche * 1.3
			velocity.x = d.x * v
			velocity.z = d.z * v
	elif not pique:
		# au sol : accélération franche, l'excès de vitesse retombe doucement ; en l'air : l'élan est conservé
		var cur := Vector2(velocity.x, velocity.z).length()
		var trop := cur > marche + 0.5
		var acc: float
		var maxi := marche
		if au_sol:
			acc = FREIN_EXCES if trop else ACCEL
		else:
			acc = ACCEL_AIR * (0.15 if _verrou_air > 0.0 else 1.0)
			maxi = maxf(marche, cur)
		var tx := souhait.x * maxi
		var tz := souhait.z * maxi
		if not au_sol and not bouge:
			tx = velocity.x * (1.0 - 0.25 * dt)
			tz = velocity.z * (1.0 - 0.25 * dt)
		elif au_sol and trop and bouge:
			tx = souhait.x * (cur - FREIN_EXCES * dt)
			tz = souhait.z * (cur - FREIN_EXCES * dt)
			acc = ACCEL
		acc *= dt
		var dv := Vector2(tx - velocity.x, tz - velocity.z)
		if dv.length() <= acc:
			velocity.x = tx
			velocity.z = tz
		else:
			dv = dv.normalized() * acc
			velocity.x += dv.x
			velocity.z += dv.y
		if bouge and _regard_t <= 0.0 and _geste == "":
			_cap = lerp_angle(_cap, atan2(souhait.x, souhait.z), 1.0 - exp(-dt * (14.0 if au_sol else 6.0)))

	# sauts
	if _tampon > 0.0 and _dash_t > 0.0 and not _dash_en_l_air:
		# dash-saut : on garde presque toute la vitesse du dash
		_dash_t = 0.0
		velocity.x = _dash_vit.x * DASH_SAUT
		velocity.z = _dash_vit.z * DASH_SAUT
		velocity.y = SAUT * 0.9
		_decoller()
		_anim_en("saut")
		impact(0.4)
	if _tampon > 0.0 and _dash_t <= 0.0 and not pique:
		if au_sol or _coyote > 0.0:
			var rebond := 0.0
			if _t - _ecrase_t < 0.25:
				rebond = minf(20.0, _ecrase_h * REBOND + 6.0)
				Vfx.onde(get_parent(), global_position + grav.y * 0.2, Color(1.0, 0.45, 0.25), 4.0, 0.4, grav.y)
			velocity.y = SAUT * (1.42 if loup_garou_t > 0.0 else 1.0) + rebond
			_decoller()
			glisse = false
			_anim_en("saut")
			impact(0.35)
			Vfx.gerbe(get_parent(), global_position + grav.y * 0.1, "poussiere", 6, 0.5)
		elif _mur_n != Vector3.ZERO and _sauts_mur < SAUTS_MUR:
			velocity = Vector3(_mur_n.x * MUR_POUSSE, MUR_HAUT, _mur_n.z * MUR_POUSSE)
			_sauts_mur += 1
			_verrou_air = 0.22
			_tampon = 0.0
			_cap = atan2(_mur_n.x, _mur_n.z)
			_anim_en("mur")
			impact(-0.3)
			Vfx.gerbe(get_parent(), global_position - grav * _mur_n * 0.35 + grav.y * 0.9, "poussiere", 8, 0.6)
		elif _sauts_air > 0:
			_sauts_air -= 1
			_tampon = 0.0
			_double_saut()
	# réacteur du scientifique : tant qu'on tient Espace et qu'il reste du carburant
	if reacteur:
		if _tenu_saut() and carburant > 0.0 and not au_sol:
			carburant -= dt
			velocity.y = move_toward(velocity.y, 7.5, 60.0 * dt)
			_mitrailler(dt)
		else:
			_couper_reacteur()

	var avant_sol := au_sol
	var chute := velocity.y
	bouger()
	au_sol = is_on_floor()
	if au_sol and not avant_sol:
		_atterrir(chute)
	if au_sol:
		_sauts_air = 2 if loup_garou_t > 0.0 else 1
		_sauts_mur = 0
		_dash_air = 1
		carburant = minf(CARBURANT * mult_saut, carburant + dt * 2.0)
	_finir_image(dt, souhait)


func _utiliser_grappin() -> void:
	if grappin.debloque():
		grappin.appuyer()


## Oublie tout mouvement en cours (voyage, début du vol)
func arreter_tout() -> void:
	if skate.sur:
		skate.descendre()
	grappin.lacher(false, true)
	_couper_reacteur()
	_dash_t = 0.0
	pique = false
	glisse = false
	nage = false
	velocity = Vector3.ZERO


func voler(oui: bool) -> void:
	if oui == vol:
		return
	arreter_tout()
	vol = oui
	if oui:
		_anim_en("vol")


## Vol libre du mode développeur : va où la caméra regarde, sans rien heurter
func _voler(dt: float, souhait: Vector3) -> void:
	var entree := force_entree + (Touches.marche() if actif else Vector2.ZERO)
	var vue := Basis.from_euler(Vector3(pitch_cam, yaw_cam, 0))
	var v := -vue.z * entree.y + vue.x * entree.x + Vector3.UP * (float(_tenu_saut()) - float(_tenu_c()))
	var vite := actif and Touches.tenu("dash")
	velocity = velocity.lerp(v.limit_length(1.0) * vol_vitesse * (4.0 if vite else 1.0), 1.0 - exp(-dt * 7.0))
	global_position += velocity * dt
	global_position.y = maxf(global_position.y, Danger.sol(global_position.x, global_position.z) + 0.4)
	au_sol = false
	if souhait.length() > 0.1 and _regard_t <= 0.0 and _geste == "":
		_cap = lerp_angle(_cap, atan2(souhait.x, souhait.z), 1.0 - exp(-dt * 8.0))
	if _anim == "":
		_anim_en("vol")
	_finir_image(dt, souhait)


func _finir_image(dt: float, souhait: Vector3) -> void:
	_vitesse_plate = Vector2(velocity.x, velocity.z).length()
	if gen and not dessous:
		# le monde finit dans les hautes montagnes ; et si l'on passe sous le sol, on revient en ville
		position.x = clampf(position.x, -BORD, BORD)
		position.z = clampf(position.z, -BORD, BORD)
		if position.y < GenMonde.NIVEAU_EAU - 60.0:
			reapparaitre()
	_animer(dt, souhait)
	_camera(dt)


func _decoller() -> void:
	_bruit("saut")
	au_sol = false
	_coyote = 0.0
	_tampon = 0.0
	_sauts_air = 1
	_sauts_mur = 0


func _avant() -> Vector3:
	return Vector3(sin(_cap), 0, cos(_cap))


## Distance au sol, dans le sens de la pesanteur (60 m : rien dessous)
func _haut_du_sol() -> float:
	var q := PhysicsRayQueryParameters3D.create(global_position + grav.y * 0.5, global_position - grav.y * 60.0, 1)
	var r := get_world_3d().direct_space_state.intersect_ray(q)
	return (global_position - (r.position as Vector3)).dot(grav.y) if not r.is_empty() else 60.0


# ---------------------------------------------------------------------------------------------- pesanteur
# Le héros porte son propre « haut » (grav.y). Vitesse, cap et visée de la caméra sont exprimés dans ce repère ; dans le
# monde du dessus et dans la ville du dessous, c'est le repère ordinaire et rien ne change ; l'ascenseur qui passe de l'un à
# l'autre le retourne (voir Envers._trajet).

func avant_monde() -> Vector3:
	return grav * _avant()


const PALIER := 0.62                     # façon Minecraft : sous 0,62 m on monte automatiquement, au-dessus c'est un mur


## Une petite marche devant lui (seuil d'ascenseur, trottoir, plaque, escalier) : il monte dessus au lieu de buter
func _franchir(haut: float) -> void:
	var v := grav * Vector3(velocity.x, 0, velocity.z)
	if v.length() < 0.45 or velocity.y > 2.5:
		return
	var pas := v * get_physics_process_delta_time()
	if pas.length() < 0.08:
		pas = pas.normalized() * 0.08
	var col := KinematicCollision3D.new()
	var t := global_transform
	if not test_move(t, pas, col) or col.get_normal().dot(grav.y) > 0.65 or col.get_collider() is CharacterBody3D:
		return                              # rien devant, ou une simple pente, ou quelqu'un
	var mur := col.get_normal().slide(grav.y).normalized()
	if mur.dot(-pas.normalized()) < 0.15:
		return                              # il longe un mur
	if test_move(t, grav.y * haut):
		return
	var dessus := t.translated(grav.y * haut)
	var plus := pas.normalized() * maxf(pas.length(), 0.22)
	if test_move(dessus, plus):
		return                              # trop haut : c'est un mur (façon Minecraft)
	var bas := KinematicCollision3D.new()
	if not test_move(dessus.translated(plus), -grav.y * (haut + 0.08), bas) or bas.get_normal().dot(grav.y) < 0.55 or bas.get_collider() is CharacterBody3D:
		return
	var monte := haut - bas.get_travel().length()
	if monte > 0.02 and monte <= haut:
		global_position += grav.y * (monte + 0.02) + pas.normalized() * 0.06


## Transformation en énorme bête (FURRY) : ×1,5 taille, à quatre pattes, grosse crinière, yeux rouge feu, ×1,5 vitesse/dégâts/parade pendant 10 s
func activer_loup_garou(duree := 10.0) -> void:
	loup_garou_t = duree
	_sauts_air = 2
	modele.scale = Vector3.ONE * 1.5
	_nettoyer_loup_visuels()
	if squelette:
		var fourrure := StandardMaterial3D.new()
		fourrure.albedo_color = Color(0.14, 0.09, 0.16)
		fourrure.roughness = 0.85
		var criniere_mat := StandardMaterial3D.new()
		criniere_mat.albedo_color = Color(0.22, 0.08, 0.14)
		criniere_mat.emission_enabled = true
		criniere_mat.emission = Color(0.85, 0.15, 0.08)
		criniere_mat.emission_energy_multiplier = 0.55
		criniere_mat.roughness = 0.7
		var oeil_coeur := Vfx.mat_lumiere(Color(3.2, 0.25, 0.05), 1.0)
		var oeil_halo := Vfx.mat_lumiere(Color(2.4, 0.18, 0.02), 0.45)
		var griffe_mat := Vfx.mat_lumiere(Color(1.0, 0.32, 0.18), 0.95)
		if _idx.has("tete"):
			var ba := BoneAttachment3D.new()
			squelette.add_child(ba)
			ba.bone_name = "tete"
			var t := Node3D.new()
			ba.add_child(t)
			# museau + grandes oreilles pointues
			for spec in [[BoxMesh.new(), Vector3(0.26, 0.18, 0.36), Vector3(0, 0.03, 0.22), Vector3.ZERO, fourrure],
				[PrismMesh.new(), Vector3(0.16, 0.36, 0.13), Vector3(-0.16, 0.3, 0.0), Vector3(0, 0, 0.24), fourrure],
				[PrismMesh.new(), Vector3(0.16, 0.36, 0.13), Vector3(0.16, 0.3, 0.0), Vector3(0, 0, -0.24), fourrure]]:
				var mi := MeshInstance3D.new()
				mi.mesh = spec[0]
				mi.scale = spec[1]
				mi.position = spec[2]
				mi.rotation = spec[3]
				mi.material_override = spec[4]
				t.add_child(mi)
			# yeux ROUGE FEU bien visibles (cœur incandescent + halo + petite lumière rouge)
			for side: float in [-1.0, 1.0]:
				for eye_s in [[0.068, oeil_coeur], [0.115, oeil_halo]]:
					var em := MeshInstance3D.new()
					var es := SphereMesh.new()
					es.radius = float(eye_s[0])
					es.height = float(eye_s[0]) * 1.4
					em.mesh = es
					em.position = Vector3(side * 0.095, 0.12, 0.23)
					em.material_override = eye_s[1]
					t.add_child(em)
			var l_yeux := OmniLight3D.new()
			l_yeux.light_color = Color(1.0, 0.18, 0.04)
			l_yeux.light_energy = 2.8
			l_yeux.omni_range = 3.5
			l_yeux.position = Vector3(0, 0.12, 0.34)
			t.add_child(l_yeux)
			# grosse crinière qui pousse autour de la tête et de la nuque
			var criniere := Node3D.new()
			criniere.scale = Vector3.ONE * 0.15
			t.add_child(criniere)
			for k in 14:
				var a := k * TAU / 14.0
				var touffe := MeshInstance3D.new()
				var pr := PrismMesh.new()
				pr.size = Vector3(0.24, 0.52, 0.2)
				touffe.mesh = pr
				touffe.position = Vector3(cos(a) * 0.22, 0.02 + sin(a) * 0.22, -0.05)
				touffe.rotation = Vector3(-0.35, 0.0, a - PI * 0.5)
				touffe.material_override = criniere_mat if k % 2 == 0 else fourrure
				criniere.add_child(touffe)
			for k in 10:
				var a := k * TAU / 10.0 + 0.2
				var touffe2 := MeshInstance3D.new()
				var pr2 := PrismMesh.new()
				pr2.size = Vector3(0.28, 0.62, 0.22)
				touffe2.mesh = pr2
				touffe2.position = Vector3(cos(a) * 0.28, -0.08 + sin(a) * 0.25, -0.18)
				touffe2.rotation = Vector3(-0.55, 0.0, a - PI * 0.5)
				touffe2.material_override = fourrure if k % 2 == 0 else criniere_mat
				criniere.add_child(touffe2)
			criniere.create_tween().tween_property(criniere, "scale", Vector3.ONE * 1.25, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			_loup_visuels.append(ba)
		for os in ["main_d", "main_g"]:
			if _idx.has(os):
				var ba := BoneAttachment3D.new()
				squelette.add_child(ba)
				ba.bone_name = os
				for k in [-1, 0, 1]:
					var mi := MeshInstance3D.new()
					var pr := PrismMesh.new()
					pr.size = Vector3(0.045, 0.46, 0.045)
					mi.mesh = pr
					mi.position = Vector3(k * 0.06, -0.26, 0.12)
					mi.rotation = Vector3(0.6, 0, 0)
					mi.material_override = griffe_mat
					ba.add_child(mi)
				_loup_visuels.append(ba)
	Bruits.jouer(self, "hurle", global_position, 0.72, 6.0)
	Vfx.onde(get_parent(), global_position + Vector3.UP * 0.4, Color(1.0, 0.22, 0.08), 7.5, 0.5)
	Vfx.gerbe(get_parent(), global_position + Vector3.UP * 1.1, "feu", 45, 1.5, Color(1.0, 0.28, 0.08))


func _nettoyer_loup_visuels() -> void:
	for n in _loup_visuels:
		if is_instance_valid(n):
			n.queue_free()
	_loup_visuels.clear()


func _fin_loup_garou() -> void:
	loup_garou_t = 0.0
	modele.scale = Vector3.ONE
	_nettoyer_loup_visuels()
	Vfx.gerbe(get_parent(), global_position + Vector3.UP * 1.0, "fumee", 24, 1.0)


## move_and_slide, la vitesse étant exprimée dans le repère de la pesanteur
func bouger() -> void:
	if skate.sur:
		_franchir(0.3)
	elif au_sol:
		_franchir(PALIER)
	if droit:
		up_direction = Vector3.UP
		move_and_slide()
		return
	velocity = grav * velocity
	up_direction = grav.y
	move_and_slide()
	velocity = grav.transposed() * velocity


func n_sol() -> Vector3:
	return grav.transposed() * get_floor_normal()


func n_mur() -> Vector3:
	return grav.transposed() * get_wall_normal()


func _tourner_gravite(dt: float) -> void:
	if droit and haut_vise == Vector3.UP:
		if dessous:
			_grav_cam = _grav_cam.slerp(grav, 1.0 - exp(-dt * 6.0)).orthonormalized()
		return
	var a := grav.y.angle_to(haut_vise)
	if a > 0.00001:
		_basculer(a * (1.0 - exp(-dt * (24.0 if au_sol else 7.0))) if a > 0.002 else a)
	if haut_vise == Vector3.UP and grav.y.distance_to(Vector3.UP) < 0.0001:
		_redresser()
	_grav_cam = _grav_cam.slerp(grav, 1.0 - exp(-dt * 6.0)).orthonormalized()


## Fait tourner le repère de l'angle a vers haut_vise, par le plus court chemin (le cap et la caméra suivent)
func _basculer(a: float) -> void:
	var axe := grav.y.cross(haut_vise)
	if axe.length() < 0.001:
		axe = grav * Vector3(-sin(yaw_cam), 0, -cos(yaw_cam))          # demi-tour complet : autour du regard
	var neuf := (Basis(axe.normalized(), a) * grav).orthonormalized()
	if not au_sol:
		velocity = neuf.transposed() * (grav * velocity)                # en l'air, l'élan ne tourne pas avec le repère
	grav = neuf
	droit = false
	global_basis = grav


## Le haut est redevenu le vrai haut : on range ce qui reste de rotation dans les caps
func _redresser() -> void:
	var o := atan2(grav.z.x, grav.z.z)
	var r := Basis(Vector3.UP, o)
	yaw_cam += o
	_cap += o
	_cap_vise += o
	velocity = r * velocity
	_dash_vit = r * _dash_vit
	_glisse_dir = r * _glisse_dir
	modele.rotation.y += o
	if skate:
		skate.cap += o
		skate._vert = r * skate._vert
		skate._n = r * skate._n
	_grav_cam = (_grav_cam * r.transposed()).orthonormalized()
	grav = Basis.IDENTITY
	droit = true
	global_basis = grav


## Pesanteur imposée d'un coup (réapparition, trajets) ; coupe : la caméra ne fait pas de transition
func gravite_nette(haut: Vector3, coupe := true) -> void:
	haut_vise = haut
	var a := grav.y.angle_to(haut)
	if a > 0.00001:
		_basculer(a)
	if haut == Vector3.UP and not droit:
		_redresser()
	if coupe:
		_grav_cam = grav


func _sonder_mur() -> Vector3:
	var esp := get_world_3d().direct_space_state
	var meilleur := Vector3.ZERO
	var dmin := INF
	for k in 8:
		var a := k * TAU / 8.0
		var d := Vector3(cos(a), 0, sin(a))
		var o := global_position + grav.y * 0.9
		var q := PhysicsRayQueryParameters3D.create(o, o + grav * d * 0.75, 1)
		var r := esp.intersect_ray(q)
		if r.is_empty():
			continue
		var n: Vector3 = grav.transposed() * (r.normal as Vector3)
		if absf(n.y) > 0.55:
			continue
		var dist := o.distance_to(r.position)
		if dist < dmin:
			dmin = dist
			meilleur = Vector3(n.x, 0, n.z).normalized()
	return meilleur


func _double_saut() -> void:
	_bruit("saut", 1.25)
	if combat:
		combat.xp_saut()
	match classe:
		"furry":
			# Le bond suit la direction choisie. Sans direction on peut sauter sur place.
			var vers := _souhait()
			if vers.length_squared() > 0.01:
				var elan := maxf(15.5, Vector2(velocity.x, velocity.z).length())
				velocity = vers.normalized() * elan
				_cap = atan2(vers.x, vers.z)
			velocity.y = DOUBLE * sqrt(mult_saut)
			_anim_en("saut")
			impact(0.35)
			Vfx.gerbe(get_parent(), global_position + grav.y * 0.2, "magie", 16, 0.55, Specialites.LISTE.furry.couleur)
		"athlete":
			velocity.y = (DOUBLE + 1.5) * sqrt(mult_saut)
			_salto_t = 0.0
			_salto_duree = 0.5
			_salto_tours = -1.0               # salto arrière
			_anim_en("salto")
			impact(0.4)
			Vfx.gerbe(get_parent(), global_position + grav.y * 0.6, "magie", 14, 0.6, Color(0.4, 1.0, 0.85))
		"magicien":
			velocity.y = DOUBLE + 0.5
			_anim_en("frappe")
			_frappe = 0.45
			_lancer_frappe()
		"scientifique":
			velocity.y = maxf(velocity.y, 4.0)
			reacteur = true
			_anim_en("reacteur")
			for f in _flammes:
				f.emitting = true
		_:
			velocity.y = DOUBLE * sqrt(mult_saut)
			_salto_t = 0.0
			_salto_duree = 0.38
			_salto_tours = 1.0
			_anim_en("salto")
			impact(0.3)


func _couper_reacteur() -> void:
	reacteur = false
	for f in _flammes:
		f.emitting = false


## Magicien : le SORT CHOISI part du bâton et frappe le sol là où l'on vise (sinon droit devant, en bas).
## Il coûte un tiers de sa mana ; verrouillé ou sans mana, c'est une simple décharge arcanique.
func _lancer_frappe() -> void:
	var depart := global_position + grav.y * 1.6 + avant_monde() * 0.3
	var cible := global_position + avant_monde() * 5.0 - grav.y * 2.0
	if cam:
		var o := cam.global_position
		var d := -cam.global_basis.z
		var q := PhysicsRayQueryParameters3D.create(o, o + d * 40.0, 1)
		var r := get_world_3d().direct_space_state.intersect_ray(q)
		if not r.is_empty() and (r.position as Vector3 - global_position).dot(grav.y) < 0.0:
			cible = r.position
		else:
			var s := d.slide(grav.y).normalized()
			var sol := global_position + s * 7.0
			if gen == null or dessous:
				sol -= grav.y * _haut_du_sol()
			else:
				sol.y = gen.hauteur(sol.x, sol.z)
			cible = sol
	var col := Color(0.75, 0.45, 1.0)
	var r := {}
	if combat and not combat.recette().runes.is_empty() and combat.maitrise.debloque(combat.recette()):
		var cout := combat.cout_sort(combat.recette()) * 0.33
		if combat.mana_illimitee or combat.mana >= cout:
			combat.mana -= 0.0 if combat.mana_illimitee else cout
			r = combat.maitrise.appliquer(combat.recette())
			col = r.couleur
	var boule := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.28
	sm.height = 0.56
	boule.mesh = sm
	boule.material_override = Vfx.mat_lumiere(col, 1.0)
	get_parent().add_child(boule)
	boule.global_position = depart
	Vfx.flash(get_parent(), depart, col, 4.0, 6.0, 0.25)
	var duree := clampf(depart.distance_to(cible) / 45.0, 0.08, 0.6)
	var tw := boule.create_tween()
	tw.tween_property(boule, "global_position", cible, duree).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		var p: Vector3 = boule.global_position
		boule.queue_free()
		Vfx.onde(get_parent(), p + Vector3.UP * 0.3, col, 7.0, 0.45)
		Vfx.gerbe(get_parent(), p, "poussiere", 16, 1.0)
		secouer(0.35)
		impact_sol.emit(p, 1.0)
		if not r.is_empty():
			combat.magie.impact(p, r, 0.6 * mult_saut)
			return
		Vfx.boule(get_parent(), p, col, 2.2, 0.35)
		Vfx.gerbe(get_parent(), p + Vector3.UP * 0.3, "magie", 40, 1.2, col)
		for c in get_tree().get_nodes_in_group("cibles"):
			if c is Cible and (c as Cible).point_proche(p).distance_to(p) < 4.5 and c.has_method("subir"):
				c.subir(12.0 * mult_saut, ((c as Node3D).global_position - p).normalized() * 8.0 + Vector3.UP * 4.0))


## Scientifique : rafales des deux mini-mitrailleuses vers le bas et l'avant
func _mitrailler(dt: float) -> void:
	_cadence -= dt
	if _cadence > 0.0:
		return
	_cadence = 0.045
	var esp := get_world_3d().direct_space_state
	for b in _canons:
		var o := b.global_position
		var d := grav * (Vector3.DOWN + _avant() * 0.35 + Vector3(randf_range(-0.12, 0.12), 0, randf_range(-0.12, 0.12))).normalized()
		var q := PhysicsRayQueryParameters3D.create(o, o + d * 60.0, 1)
		var r := esp.intersect_ray(q)
		var fin: Vector3 = r.position if not r.is_empty() else o + d * 60.0
		_traceur(o, fin)
		if not r.is_empty():
			Vfx.gerbe(get_parent(), fin + Vector3.UP * 0.05, "etincelles", 4, 0.35)
			if randf() < 0.35:
				Vfx.gerbe(get_parent(), fin, "poussiere", 2, 0.4)
			for c in get_tree().get_nodes_in_group("cibles"):
				if c is Cible and (c as Cible).point_proche(fin).distance_to(fin) < 1.6 and c.has_method("subir"):
					c.subir(3.0 * mult_saut, d * 2.0)
		impact_sol.emit(fin, 0.1)
	_secousse = maxf(_secousse, 0.05)


func _traceur(a: Vector3, b: Vector3) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	var L := minf(a.distance_to(b), 6.0)
	bm.size = Vector3(0.04, 0.04, L)
	mi.mesh = bm
	mi.material_override = Vfx.mat_lumiere(Color(1.0, 0.85, 0.4), 1.0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	get_parent().add_child(mi)
	var d := (b - a).normalized()
	mi.global_position = a + d * L * 0.5
	mi.look_at(mi.global_position + d, Vector3.UP if absf(d.y) < 0.99 else Vector3.FORWARD)
	var tw := mi.create_tween()
	tw.tween_property(mi, "global_position", b - d * L * 0.5, 0.06)
	tw.tween_callback(mi.queue_free)


func _bruit(nom: String, hauteur := 1.0, volume := 0.0) -> void:
	if combat:                         # seulement en jeu (pas pour les figurants de l'accueil)
		Bruits.jouer(self, nom, global_position, hauteur, volume)


func _atterrir(chute: float) -> void:
	if chute < -4.0 and not pique:
		_bruit("pas", 0.7, 5.0)
	_couper_reacteur()
	_salto_t = -1.0
	salto.rotation = Vector3.ZERO
	if pique:
		pique = false
		_ecrase_t = _t
		_ecrase_h = maxf(0.0, (_pique_depuis - global_position).dot(grav.y))
		velocity.x = 0.0
		velocity.z = 0.0
		_anim_en("impact")
		_bruit("choc", 0.8, 3.0)
		impact(-0.6)
		_secousse = maxf(_secousse, 0.25 + minf(_ecrase_h / 40.0, 0.4))
		var r := 1.5 + minf(2.5, _ecrase_h / 5.0)
		Vfx.onde(get_parent(), global_position + grav.y * 0.15, Color(1.0, 0.45, 0.25), r * 2.0, 0.45, grav.y)
		Vfx.gerbe(get_parent(), global_position + grav.y * 0.2, "poussiere", 24, 1.0 + r * 0.3)
		Vfx.gerbe(get_parent(), global_position + grav.y * 0.2, "etincelles", 16, 0.8)
		impact_sol.emit(global_position, r)
		for c in get_tree().get_nodes_in_group("cibles"):
			if c is Cible and (c as Cible).point_proche(global_position).distance_to(global_position) < r * 1.6 and c.has_method("subir"):
				c.subir((10.0 + _ecrase_h) * mult_ecrasement, ((c as Node3D).global_position - global_position).normalized() * 9.0 + Vector3.UP * 5.0)
	elif chute < -6.0:
		_atterri = clampf(-chute / 20.0, 0.2, 1.0)
		impact(-minf(0.5, -chute * 0.02))
		Vfx.gerbe(get_parent(), global_position + grav.y * 0.1, "poussiere", 10 if chute < -12.0 else 5, 0.7)
		if chute < -11.0:
			_anim_en("atterrissage")


# ---------------------------------------------------------------------------------------------- combat

func main() -> Vector3:
	if squelette == null:
		return global_position + grav.y * 1.3
	# le magicien lance par la pointe de son bâton (main droite), les autres par la main gauche
	var baton: bool = not arme_cle.is_empty() and arme_cle[0] == "magicien"
	var n := "main_d" if baton else "main_g"
	var t := squelette.global_transform * squelette.get_bone_global_pose(_idx[n])
	return t.origin + (t.basis * _rest_g[n].inverse() * Vector3(0, 0.95, 0) if baton else avant_monde() * 0.15)


func regarder(p: Vector3) -> void:
	var d := grav.transposed() * (p - global_position)
	_cap_vise = atan2(d.x, d.z)
	_regard_t = 0.45


func incanter(geste: String, rang: int) -> void:
	_geste = geste
	_geste_rang = rang
	_geste_lache = false
	_geste_t = 0.0
	_geste_u = 0.0
	_geste_charge = 0.0
	_coup = -2


func geste_progres(u: float, c := 0.0) -> void:
	_geste_u = u
	_geste_charge = c


func lacher_sort(rate := false) -> void:
	_geste_lache = true
	_geste_t = 0.0
	if rate:
		_geste = ""
	else:
		impact(0.15 + 0.05 * _geste_rang)


func coup(i: int, duree: float) -> void:
	_coup = i
	_coup_t = 0.0
	_coup_duree = duree
	_garde = 4.0
	if i >= 0:
		# petit pas en avant dans le coup, et arc de lumière
		if au_sol:
			velocity += Vector3(sin(_cap_vise), 0, cos(_cap_vise)) * 4.0
		impact(0.12)
		if arme_genre != "poings":
			_arc(i)


## Technique d'arme : la pose suit POSES_ART ; à distance, il épaule et encaisse le recul
func art(nom: String, duree: float, genre: String) -> void:
	_garde = 4.0
	if nom == "salve" and genre != "arc":
		return                                  # la salve enchaîne ses propres coups
	_art = nom if genre in ["lame", "masse", "poings"] else ("tir_ciel" if nom in ["titan", "vague"] or genre == "arc" and nom == "salve" else ("tourbillon" if nom == "tourbillon" else "tir"))
	_art_t = 0.0
	_art_duree = duree
	_coup = -2


## Cercle de lumière laissé par une arme qui tourne
func cercle_arme(R: float, col: Color) -> void:
	_arc(2, R / 1.95, col)


func _arc(i: int, taille := 0.0, col := Color.TRANSPARENT) -> void:
	if taille <= 0.0:
		var l := ModeleArme.lame(arme_cle[0], arme_cle[1])
		taille = 0.62 + 0.42 * (l[1] as Vector3).length()
	if col.a <= 0.0:
		col = arme_couleur.lerp(Color(1.0, 0.95, 0.85), 0.35)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for k in 31:
		var u := k / 30.0
		var ang := lerpf(-1.25, 1.25, u) if i < 2 else lerpf(-0.4, TAU - 0.4, u)      # le troisième coup fait un tour complet
		for ry in [1.05 + 0.35 * sin(u * PI), 1.95]:
			st.set_color(Color(1, 1, 1, sin(u * PI) * (1.0 if ry > 1.5 else 0.0)))
			st.add_vertex(Vector3(sin(ang) * ry, 0, cos(ang) * ry))
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	var mat := Vfx.mat_lumiere(col, 0.8)
	mat.vertex_color_use_as_albedo = true
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	m.position.y = 1.0
	m.rotation = Vector3(0, _cap_vise, [0.35, -0.35, 0.12][i])
	m.scale = Vector3.ONE * 0.6 * taille
	var tw := m.create_tween().set_parallel()
	tw.tween_property(m, "scale", Vector3.ONE * 1.05 * taille, 0.2)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.2).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(m.queue_free)


## Mitrailleuses du scientifique : tir direct vers la visée
func tirer(point: Vector3, degats: float) -> void:
	for b in _canons:
		var o := global_position + grav.y * 1.25 + (b.global_position - global_position).slide(grav.y) + avant_monde() * 0.4
		var d := (point - o).normalized() + Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * 0.012
		var h := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(o, o + d * 60.0, 1 | 4))
		var fin: Vector3 = h.position if not h.is_empty() else o + d * 60.0
		_traceur(o, fin)
		if not h.is_empty():
			Vfx.gerbe(get_parent(), fin, "etincelles", 4, 0.3)
			var ci := Cible.de(h.collider)
			if ci:
				combat.sorts.toucher(ci, degats, d * 1.5, fin)


func subir(degats: float, impulsion: Vector3, propre := false) -> void:
	if combat and not combat.subir(degats, impulsion, propre):
		return
	var k := 0.4 if combat and combat.a("policier") else 1.0
	velocity += grav.transposed() * impulsion * 0.8 * k
	impact(-0.2)
	secouer(0.25)
	touche(degats)


## Le corps encaisse : la tête part en arrière, ou le buste se plie
func touche(degats: float) -> void:
	if degats < 0.5:
		return
	_touche_t = 0.0
	_touche_nom = "Hit_Head" if randf() < 0.4 else "Hit_Chest"
	_touche_force = clampf(0.55 + degats / 60.0, 0.55, 1.0)
	_garde = 4.0


## Vaincu : il s'écroule là où il est, puis reprend au refuge
func tomber() -> void:
	if not au_sol or skate.sur or nage or fige or not is_inside_tree():
		reapparaitre()
		return
	_tapis_t = 1.7
	fige = true
	velocity = Vector3.ZERO
	_coup = -2
	_anim_en("tapis")


var _agonie_t := 0.0                       # secondes à genoux avant de s'effondrer
var mort := false                          # il est tombé pour de bon (mort.gd le relève)

## Il s'écroule où qu'il soit : en l'air il retombe, sur son skate il en saute
func mourir() -> void:
	var elan := velocity * 0.25
	arreter_tout()
	velocity = elan
	mort = true
	fige = true
	_coup = -2
	_agonie_t = 0.0
	if au_sol and not nage:                  # le choc, les genoux, puis il s'effondre
		_agonie_t = 0.52
		art("mort", _agonie_t, "lame")
	else:
		_anim_en("tapis")


func revivre(au_refuge: bool) -> void:
	if not mort:
		return
	mort = false
	fige = false
	_anim = ""
	velocity = Vector3.ZERO
	Vfx.gerbe(get_parent(), global_position + Vector3.UP * 0.6, "magie", 40, 1.0, Color(1.0, 0.75, 0.85))
	if au_refuge:
		reapparaitre()
	else:
		sans_lissage()


## Étendu : seule la chute compte encore
func _gisant(dt: float) -> void:
	if _agonie_t > 0.0:
		_agonie_t -= dt
		if _agonie_t <= 0.0:
			_art = ""
			salto.rotation = Vector3.ZERO
			_anim_en("tapis")
	velocity = velocity.slide(up_direction) * exp(-dt * 5.0) + velocity.project(up_direction)
	if is_on_floor():
		velocity = velocity.slide(up_direction)
	velocity -= up_direction * 24.0 * dt
	move_and_slide()
	au_sol = true
	_vitesse_plate = 0.0
	_clic_saut = false
	_clic_dash = false
	_clic_c = false
	if cam and cam.get_parent() == bras_cam:
		yaw_cam += dt * 0.55
		pitch_cam = lerpf(pitch_cam, -0.42, 1.0 - exp(-dt * 2.5))
	_animer(dt, Vector3.ZERO)
	_camera(dt)


func soigner(v: float) -> void:
	if combat:
		combat.soigner(v)


func proteger(montant: float, duree: float, mat: ShaderMaterial) -> void:
	if combat:
		combat.proteger(montant, duree, mat)


## Gravité d'un sort (trou noir…) : elle tire aussi le héros
func attirer(v: Vector3) -> void:
	velocity += grav.transposed() * v


func cinematique(_a: float, _b: float) -> void:
	pass


func intouchable() -> bool:
	return _dash_t > 0.0 or pique


func actif_combat() -> bool:
	return visible and not nage and not mort and _tapis_t <= 0.0


func secouer(f: float) -> void:
	Touches.vibrer(f, 0.12 + f * 0.25)
	_secousse = maxf(_secousse, minf(f, 0.9) * float(Qualite.o.secousses))


func reapparaitre() -> void:
	if _tapis_t > 0.0:
		_tapis_t = 0.0
		fige = false
	if skate and skate.sur:
		skate.descendre()
	velocity = Vector3.ZERO
	pique = false
	_dash_t = 0.0
	if dessous and refuge.is_valid():
		refuge.call()
	elif gen:
		var camp: Vector3 = Reseau.clans.refuge(global_position)
		global_position = camp if camp != Vector3.INF else Vector3(0, gen.hauteur(0, 32) + 1.0, 32)


## L'eau porte (mer, lacs perchés et bassins de cascades) : nage fluide en surface et saut propre hors de l'eau
func _nager(dt: float) -> void:
	if gen == null or dessous:
		nage = false
		return
	var surface := gen.niveau_eau(position.x, position.z)
	var h_sol := gen.hauteur(position.x, position.z)
	var profond := h_sol < surface - 0.72
	var fond := surface - 0.78
	var avant := nage
	if velocity.y > 3.5:
		nage = false
		return
	if avant:
		nage = profond and position.y < surface - 0.45
	else:
		nage = profond and position.y < fond + 0.18
	if not nage:
		return
	if not avant:
		if velocity.y < -4.0:
			_bruit("eau")
			Vfx.gerbe(get_parent(), Vector3(position.x, surface, position.z), "glace", 30, 1.2, Color(0.75, 0.9, 1.0))
		else:
			_bruit("eau", 1.15, -4.0)
			Vfx.gerbe(get_parent(), Vector3(position.x, surface, position.z), "glace", 10, 0.6, Color(0.75, 0.9, 1.0))
		_couper_reacteur()
		pique = false
	velocity.y = lerpf(velocity.y, clampf((fond + sin(_t * 2.0) * 0.06 - position.y) * 6.5, -4.0, 7.5), 1.0 - exp(-dt * 9.0))
	au_sol = false
	_coyote = 0.15                     # on peut sauter franchement hors de l'eau
	_sauts_air = 2 if loup_garou_t > 0.0 else 1


func impact(force: float) -> void:
	_vs += force * 9.0


# ---------------------------------------------------------------------------------------------- animation

func _anim_en(n: String) -> void:
	_anim = n
	_anim_t = 0.0


## Pose cible d'un os : rotation (axes du personnage : x avant/arrière, y torsion, z côté)
func _p(os: String, r: Vector3) -> void:
	if _etat.has(os):
		_etat[os].c = r
		_pris[os] = true


# Mouvements capturés sur de vrais acteurs (mouvements.gd) : ils portent les déplacements ; les gestes, les coups et les figures,
# posés à la main par _p, prennent le dessus os par os.
static var _mouv: Mouvements
var _pris := {}                             # os posés à la main cette image
var _poids := {}                            # os -> part du mouvement capturé (0 à 1)
var _capture := {}                          # pose capturée affichée
var _depart := {}                           # pose d'où part le fondu
var _fondu := 1.0
var _mouv_etat := ""
var _mouv_t := 0.0
var _foulee := 0.0                          # avancement de la foulée (0 à 1), commun à la marche et à la course
var _poids_bassin := 0.0


var _couche_t := 2.4
var _couche_genou := 0.0
var _couche_debout := 0.0


## Allongé (instant du mouvement de chute), plus ou moins remonté sur un genou, puis debout
func coucher(t: float, genou := 0.0, debout := 0.0) -> void:
	_anim = "couche"
	_couche_t = t
	_couche_genou = genou
	_couche_debout = debout


func lever() -> void:
	if _anim == "couche":
		_anim = ""


## Pose capturée pour cet état ({} : tout est fait à la main)
func _pose_capturee(etat: String, vit: float, dt: float) -> Dictionary:
	if _mouv == null:
		_mouv = load("res://assets/heros/mouvements.res")
	if skate.sur or grappin.etat == "tire":
		return {}
	if nage:
		return Mouvements.meler(_mouv.pose("Swim_Idle", _t), _mouv.pose("Swim_Fwd", _t * 1.15), smoothstep(0.5, 3.0, vit))
	match etat:
		"repos":
			var calme := _mouv.pose("Idle", _t)
			if _garde <= 0.0 or not GARDES.has(arme_genre) or arme_cle[0] == "magicien":
				return calme
			var g: Array = GARDES[arme_genre]
			return Mouvements.meler(calme, _mouv.pose(g[0], _t if g[1] else 9.0, g[1]), smoothstep(0.0, 0.7, _garde))
		"roulade":
			var r := _mouv.pose("Roll", lerpf(0.1, 1.12, clampf(_anim_t / ROULADE, 0.0, 1.0)), false)
			r.bassin = Vector3(0, r.bassin.y, 0)
			return r
		"tapis":
			var m := _mouv.pose("Death01", _anim_t * (1.25 if mort else 1.5), false)
			return m
		"couche":                              # à terre, un genou au sol, puis debout (le premier réveil)
			var a := _mouv.pose("Death01", _couche_t, false)
			a = Mouvements.meler(a, _mouv.pose("Fixing_Kneeling", 1.2 + _t * 0.25), _couche_genou)
			return Mouvements.meler(a, _mouv.pose("Idle", _t), _couche_debout)
		"course":
			var avant := _foulee
			_foulee = fposmod(_foulee + dt * clampf(0.55 + vit * 0.14, 0.7, 2.1), 1.0)
			if vit > 1.5 and (int(avant * 2.0 + 0.8) != int(_foulee * 2.0 + 0.8)):
				_bruit("pas")                  # un pied se pose à chaque demi-foulée
			var marche := _mouv.pose("Walk", _foulee * float(_mouv.durees["Walk"]))
			var trot := _mouv.pose("Jog_Fwd", _foulee * float(_mouv.durees["Jog_Fwd"]))
			var pointe := _mouv.pose("Sprint", _foulee * float(_mouv.durees["Sprint"]))
			return Mouvements.meler(Mouvements.meler(marche, trot, smoothstep(2.0, 4.5, vit)), pointe, smoothstep(6.0, 10.0, vit))
		"monte", "saut":
			return _mouv.pose("Jump_Start", 0.22 + minf(_mouv_t, 0.25), false)
		"chute":
			return _mouv.pose("Jump", _mouv_t)
		"atterrissage":
			return Mouvements.meler(_mouv.pose("Idle", _t), _mouv.pose("Jump_Land", 0.1 + _mouv_t * 0.6, false), clampf(_atterri, 0.0, 1.0))
	return {}


## Position de garde : [mouvement, en boucle]
const GARDES := {"lame": ["Sword_Idle", true], "masse": ["Sword_Idle", true], "poings": ["Punch_Enter", false], "tir": ["Pistol_Idle", true], "obus": ["Pistol_Idle", true]}
const COUP_TIR := ["Pistol_Shoot", [0.0, 0.0], [0.15, 0.06], [0.4, 0.16], [0.7, 0.3], [1.0, 0.45]]
## Coups capturés : [mouvement, [part du coup, instant du mouvement]…] ; le coup porte à 40 % de sa durée (combat.gd)
const COUPS_ARME := [["Sword_Attack", [0.0, 0.2], [0.18, 0.34], [0.42, 0.56], [0.7, 0.72], [1.0, 0.86]],
	["Sword_Attack", [0.0, 0.74], [0.16, 0.6], [0.42, 0.33], [0.7, 0.24], [1.0, 0.16]],
	["Sword_Attack", [0.0, 0.18], [0.28, 0.36], [0.45, 0.58], [0.75, 0.74], [1.0, 0.95]]]
const COUPS_POINGS := [["Punch_Jab", [0.0, 0.08], [0.4, 0.26], [0.7, 0.4], [1.0, 0.55]],
	["Punch_Cross", [0.0, 0.12], [0.4, 0.36], [0.7, 0.5], [1.0, 0.72]],
	["Punch_Cross", [0.0, 0.02], [0.25, 0.14], [0.45, 0.4], [0.75, 0.52], [1.0, 0.75]]]


## Ajoute par-dessus la pose de base un mouvement capturé : « haut » pour le buste et les bras, « bas » pour le bassin et les jambes
static func _couche(a: Dictionary, q: Dictionary, haut: float, bas: float) -> Dictionary:
	var r := a.duplicate()
	r.bassin = (a.bassin as Vector3).lerp(q.bassin, bas)
	var h := (a.hanches as Quaternion).slerp(q.hanches, bas)
	r.hanches = h
	# le buste garde son orientation dans l'espace, même quand le bassin suit la course
	r.torse = (a.torse as Quaternion).slerp((h.inverse() * (q.hanches as Quaternion) * (q.torse as Quaternion)).normalized(), haut)
	for o in ["tete", "bras_g", "avbras_g", "main_g", "bras_d", "avbras_d", "main_d"]:
		r[o] = (a[o] as Quaternion).slerp(q[o], haut)
	for o in ["cuisse_g", "jambe_g", "pied_g", "cuisse_d", "jambe_d", "pied_d"]:
		r[o] = (a[o] as Quaternion).slerp(q[o], bas)
	return r


## Le coup en cours et le coup reçu, posés sur le déplacement
func _coups_captures(p: Dictionary, dt: float) -> Dictionary:
	var vise := 1.0 if _coup_capture and _coup >= -1 else 0.0
	_coup_poids = move_toward(_coup_poids, vise, dt / (0.05 if vise > 0.0 else 0.18))
	var bas := (1.0 - _allant) if au_sol else 0.35
	if _coup_poids > 0.0 and _coup_pose_i >= 0:
		var l: Array = COUP_TIR if _coup_pose_i == 3 else (COUPS_POINGS if arme_genre == "poings" else COUPS_ARME)[_coup_pose_i]
		var u := clampf(_coup_t / _coup_duree, 0.0, 1.0)
		var t: float = l[-1][1]
		for i in range(1, l.size() - 1):
			if u <= l[i + 1][0]:
				t = lerpf(l[i][1], l[i + 1][1], (u - l[i][0]) / (l[i + 1][0] - l[i][0]))
				break
		var k := smoothstep(0.0, 1.0, _coup_poids)
		p = _couche(p, _mouv.pose(l[0], t, false), k, k * bas)
	_touche_t += dt
	var duree: float = _mouv.durees[_touche_nom]
	if _touche_t < duree + 0.12:
		var f := smoothstep(0.0, 0.05, _touche_t) * (1.0 - smoothstep(duree * 0.6, duree + 0.12, _touche_t)) * _touche_force * (1.0 - _coup_poids * 0.7)
		p = _couche(p, _mouv.pose(_touche_nom, _touche_t, false), f, f * bas)
	return p


## Avance le mouvement capturé, avec un fondu à chaque changement d'état
func _capturer(etat: String, vit: float, dt: float) -> void:
	var cle := "nage" if nage else ("monte" if etat == "saut" else etat)
	if cle != _mouv_etat:
		_mouv_etat = cle
		_mouv_t = 0.0
		_depart = _capture
		_fondu = 0.0 if not _capture.is_empty() else 1.0
	_mouv_t += dt
	_fondu = minf(_fondu + dt / (0.07 if cle in ["roulade", "tapis"] else 0.16), 1.0)
	var p := _pose_capturee(etat, vit, dt)
	var actif := not p.is_empty()
	if actif and not nage and etat not in ["roulade", "tapis", "couche"]:
		p = _coups_captures(p, dt)
	else:
		_coup_poids = 0.0
	if actif:
		_capture = Mouvements.meler(_depart, p, smoothstep(0.0, 1.0, _fondu)) if _fondu < 1.0 else p
	for n in _etat:
		var voulu := 1.0 if actif and p.has(n) and not _pris.has(n) else 0.0
		_poids[n] = move_toward(float(_poids.get(n, 0.0)), voulu, dt * 9.0)
	_poids_bassin = move_toward(_poids_bassin, 1.0 if actif and _bassin_cible == 0.0 else 0.0, dt * 9.0)


## Tourne le poignet pour que l'arme (épée, bâton) garde l'inclinaison voulue, quelle que soit la pose du bras :
## 0 = dressée, positif = pointée vers l'avant
func _incliner_arme(angle: float) -> void:
	if arme_genre != "lame" and arme_genre != "masse":
		return
	var somme := 0.0
	for o in ["hanches", "torse", "bras_d", "avbras_d"]:
		if _etat.has(o):
			somme += (_etat[o].c as Vector3).x
	_p("main_d", Vector3(clampf(angle - somme, -3.1, 3.1), 0, 0))


func _animer(dt: float, souhait: Vector3) -> void:
	if squelette == null:
		return
	var vit := _vitesse_plate
	var k := clampf(vit / MARCHE, 0.0, 1.4)
	var phase := _t * (6.0 + vit * 0.5)
	var s := sin(phase)
	var c := cos(phase)
	_bassin_cible = 0.0
	# fin des animations ponctuelles
	match _anim:
		"dash":
			if _dash_t <= 0.0:
				_anim = ""
		"roulade":
			if _anim_t > ROULADE or not au_sol and _anim_t > 0.25:
				_anim = ""
		"tapis":
			if not mort and (_anim_t > 1.8 or _tapis_t <= 0.0 and actif):
				_anim = ""
		"ecrasement":
			if not pique:
				_anim = ""
		"impact", "atterrissage":
			if _anim_t > 0.3:
				_anim = ""
		"mur", "saut":
			if _anim_t > 0.35 or au_sol:
				_anim = ""
		"salto":
			if _salto_t < 0.0:
				_anim = ""
		"frappe":
			if _anim_t > 0.5:
				_anim = ""
		"reacteur":
			if not reacteur:
				_anim = ""
		"vol":
			if not vol:
				_anim = ""
	var etat := _anim
	if etat == "":
		if glisse:
			etat = "glissade"
		elif not au_sol:
			etat = "monte" if velocity.y > 1.0 else "chute"
		elif vit > 1.0:
			etat = "course"
		else:
			etat = "repos"
	for n in _etat:
		_etat[n].c = Vector3.ZERO
	if loup_garou_t > 0.0 and _art == "" and _coup < 0 and not nage and not mort:
		# posture quadrupède nette : hanches et buste à l'horizontale, 4 pattes au sol qui galopent
		var galop := _t * (10.0 + vit * 0.7)
		var g1 := sin(galop)
		var g2 := sin(galop + PI)
		var amp := clampf(vit / MARCHE, 0.0, 1.35)
		_bassin_cible = -0.44 + absf(g1) * 0.08 * amp
		_p("hanches", Vector3(0.55 + g1 * 0.08 * amp, 0, 0))
		_p("torse", Vector3(0.85 + g1 * 0.12 * amp, 0, 0))
		_p("tete", Vector3(-1.15 - g1 * 0.08 * amp, 0, 0))
		_p("bras_d", Vector3(-1.45 + g1 * 0.8 * amp, 0, -0.15))
		_p("avbras_d", Vector3(-0.2 - maxf(0.0, -g1) * 0.55 * amp, 0, 0))
		_p("bras_g", Vector3(-1.45 + g2 * 0.8 * amp, 0, 0.15))
		_p("avbras_g", Vector3(-0.2 - maxf(0.0, -g2) * 0.55 * amp, 0, 0))
		_p("cuisse_d", Vector3(-0.55 + g2 * 0.9 * amp, 0, -0.12))
		_p("jambe_d", Vector3(0.85 + maxf(0.0, g2) * 0.65 * amp, 0, 0))
		_p("cuisse_g", Vector3(-0.55 + g1 * 0.9 * amp, 0, 0.12))
		_p("jambe_g", Vector3(0.85 + maxf(0.0, g1) * 0.65 * amp, 0, 0))
	# os des bras : z positif écarte le gauche, z négatif écarte le droit ; toujours un coude cassé et rien de
	# symétrique, sinon le corps se fige en croix
	match etat:
		"repos":
			var r := sin(_t * 2.2)
			_p("torse", Vector3(0.04 + r * 0.025, sin(_t * 0.5) * 0.1, 0))
			_p("tete", Vector3(-0.05, sin(_t * 0.7) * 0.35, sin(_t * 0.9) * 0.05))
			_p("bras_g", Vector3(0.05, 0, -0.25 + r * 0.04))
			_p("bras_d", Vector3(0.05, 0, 0.25 - r * 0.04))
			_p("avbras_g", Vector3(-0.25, 0, 0))
			_p("avbras_d", Vector3(-0.25, 0, 0))
			_p("echarpe", Vector3(-0.2 + r * 0.05, 0, sin(_t * 1.3) * 0.15))
			_bassin_cible = r * 0.01
		"course":
			# course de dessin animé : buste presque droit, coudes pliés à 90°, les bras vont plus loin devant
			# que derrière (jamais tendus en arrière), genoux hauts au retour de la jambe, tête stable
			var av_g := s if s > 0.0 else s * 0.5
			var av_d := -s if -s > 0.0 else -s * 0.5
			_p("cuisse_g", Vector3(-(s if s > 0.0 else s * 0.6) * k, 0, 0))
			_p("cuisse_d", Vector3((s if s < 0.0 else s * 0.6) * k, 0, 0))
			_p("jambe_g", Vector3((0.2 + maxf(0.0, c) * 1.7) * k, 0, 0))
			_p("jambe_d", Vector3((0.2 + maxf(0.0, -c) * 1.7) * k, 0, 0))
			_p("pied_g", Vector3((-0.25 + maxf(0.0, c) * 0.3) * k, 0, 0))
			_p("pied_d", Vector3((-0.25 + maxf(0.0, -c) * 0.3) * k, 0, 0))
			_p("bras_g", Vector3((-av_d * 0.85 + 0.1) * k, 0, -0.55))
			_p("bras_d", Vector3((-av_g * 0.85 + 0.1) * k, 0, 0.55))
			_p("avbras_g", Vector3(-1.45, 0.2, 0))
			_p("avbras_d", Vector3(-1.45, -0.2, 0))
			_p("torse", Vector3(0.12 * k + absf(c) * 0.04, s * 0.16 * k, 0))
			_p("hanches", Vector3(0, -s * 0.14 * k, 0))
			_p("tete", Vector3(-0.1 * k, -s * 0.12 * k, 0))
			_p("echarpe", Vector3(-0.9 * k + sin(_t * 14.0) * 0.18, 0, sin(_t * 9.0) * 0.2))
			_bassin_cible = absf(c) * 0.06 * k - 0.04 * k
		"glissade":
			_p("hanches", Vector3(-0.45, 0, 0))
			_p("torse", Vector3(-0.15, 0.2, 0))
			_p("cuisse_g", Vector3(-1.1, 0, 0.1))
			_p("jambe_g", Vector3(0.1, 0, 0))
			_p("cuisse_d", Vector3(0.2, 0, -0.1))
			_p("jambe_d", Vector3(1.9, 0, 0))
			_p("bras_g", Vector3(0.75, 0, 0.45))
			_p("bras_d", Vector3(-1.0, 0, -0.25))
			_p("avbras_d", Vector3(-0.5, 0, 0))
			_p("tete", Vector3(0.25, -0.2, 0))
			_p("echarpe", Vector3(-1.3 + sin(_t * 16.0) * 0.15, 0, 0))
			_bassin_cible = -0.42
		"monte", "saut":
			_p("cuisse_g", Vector3(-1.1, 0, 0))
			_p("jambe_g", Vector3(1.5, 0, 0))
			_p("cuisse_d", Vector3(0.35, 0, 0))
			_p("jambe_d", Vector3(0.7, 0, 0))
			_p("bras_g", Vector3(-1.35, 0, 0.0))
			_p("bras_d", Vector3(0.55, 0, -0.1))
			_p("avbras_d", Vector3(-0.7, 0, 0))
			_p("avbras_g", Vector3(-0.95, 0, 0))
			_p("torse", Vector3(-0.1, 0, 0))
			_p("tete", Vector3(-0.2, 0, 0))
			_p("echarpe", Vector3(0.4, 0, 0))
		"chute":
			var f := sin(_t * 10.0) * 0.1
			_p("cuisse_g", Vector3(-0.5, 0, 0.1))
			_p("jambe_g", Vector3(0.6, 0, 0))
			_p("cuisse_d", Vector3(-0.2, 0, -0.1))
			_p("jambe_d", Vector3(0.4, 0, 0))
			_p("bras_g", Vector3(-0.75 + f, 0, 0.15))
			_p("bras_d", Vector3(0.2 - f, 0, -0.35))
			_p("avbras_g", Vector3(-1.0, 0, 0))
			_p("avbras_d", Vector3(-0.8, 0, 0))
			_p("torse", Vector3(0.15, 0, 0))
			_p("tete", Vector3(0.25, 0, 0))
			_p("echarpe", Vector3(1.2 + f, 0, f))
		"dash":
			# élan de super-héros : un poing en avant, l'autre bras replié, jambe arrière tendue
			_p("torse", Vector3(0.45, 0.25, 0))
			_p("tete", Vector3(-0.25, -0.2, 0))
			_p("bras_d", Vector3(-1.5, 0, 0.25))
			_p("avbras_d", Vector3(-0.1, 0, 0))
			_p("bras_g", Vector3(0.6, 0, 0.3))
			_p("avbras_g", Vector3(-1.4, 0, 0))
			_p("cuisse_g", Vector3(-0.9, 0, 0))
			_p("jambe_g", Vector3(1.3, 0, 0))
			_p("cuisse_d", Vector3(0.7, 0, 0))
			_p("jambe_d", Vector3(0.3, 0, 0))
			_p("echarpe", Vector3(-1.5, 0, 0))
		"ecrasement":
			# boulet de canon, poing tendu vers le sol
			_p("torse", Vector3(0.5, 0, 0))
			_p("cuisse_g", Vector3(-1.6, 0, 0))
			_p("cuisse_d", Vector3(-1.4, 0, 0))
			_p("jambe_g", Vector3(2.1, 0, 0))
			_p("jambe_d", Vector3(2.0, 0, 0))
			_p("bras_d", Vector3(-0.6, 0, 0.1))
			_p("avbras_d", Vector3(0.0, 0, 0))
			_p("bras_g", Vector3(0.5, 0, 0.7))
			_p("avbras_g", Vector3(-0.8, 0, 0))
			_p("tete", Vector3(0.4, 0, 0))
			_p("echarpe", Vector3(2.2, 0, 0))
		"impact":
			_p("torse", Vector3(0.7, 0, 0))
			_p("cuisse_g", Vector3(-1.3, 0, 0.3))
			_p("cuisse_d", Vector3(-0.6, 0, -0.3))
			_p("jambe_g", Vector3(2.0, 0, 0))
			_p("jambe_d", Vector3(1.8, 0, 0))
			_p("bras_d", Vector3(-1.5, 0, 0))
			_p("avbras_d", Vector3(0.0, 0, 0))
			_p("bras_g", Vector3(0.6, 0, 0.6))
			_p("avbras_g", Vector3(-0.6, 0, 0))
			_p("tete", Vector3(-0.3, 0, 0))
			_bassin_cible = -0.4
		"atterrissage":
			_p("torse", Vector3(0.45 * _atterri, 0, 0))
			_p("cuisse_g", Vector3(-0.9 * _atterri, 0, 0))
			_p("cuisse_d", Vector3(-0.9 * _atterri, 0, 0))
			_p("jambe_g", Vector3(1.5 * _atterri, 0, 0))
			_p("jambe_d", Vector3(1.5 * _atterri, 0, 0))
			_p("bras_g", Vector3(-0.5 * _atterri, 0, 0.1 * _atterri))
			_p("bras_d", Vector3(0.45 * _atterri, 0, -0.2 * _atterri))
			_p("avbras_g", Vector3(-0.9 * _atterri, 0, 0))
			_p("avbras_d", Vector3(-0.6 * _atterri, 0, 0))
			_bassin_cible = -0.32 * _atterri
		"mur":
			_p("cuisse_g", Vector3(0.9, 0, 0))
			_p("jambe_g", Vector3(0.2, 0, 0))
			_p("cuisse_d", Vector3(-1.2, 0, 0))
			_p("jambe_d", Vector3(1.6, 0, 0))
			_p("bras_g", Vector3(-1.1, 0, 0.05))
			_p("avbras_g", Vector3(-0.8, 0, 0))
			_p("bras_d", Vector3(0.6, 0, -0.15))
			_p("avbras_d", Vector3(-0.7, 0, 0))
			_p("torse", Vector3(-0.2, 0, 0))
		"salto":
			# en boule, les bras autour des genoux
			_p("cuisse_g", Vector3(-2.1, 0, 0.1))
			_p("cuisse_d", Vector3(-2.1, 0, -0.1))
			_p("jambe_g", Vector3(2.4, 0, 0))
			_p("jambe_d", Vector3(2.4, 0, 0))
			_p("torse", Vector3(0.55, 0, 0))
			_p("bras_g", Vector3(-1.2, 0, -0.5))
			_p("bras_d", Vector3(-1.2, 0, 0.5))
			_p("avbras_g", Vector3(-1.0, 0, 0))
			_p("avbras_d", Vector3(-1.0, 0, 0))
			_p("tete", Vector3(0.4, 0, 0))
			_p("echarpe", Vector3(1.0, 0, 0))
		"frappe":
			# le bâton plonge vers le sol, l'autre main ouverte vers le haut, la robe se soulève
			var a := clampf(_anim_t / 0.12, 0.0, 1.0)
			_p("bras_d", Vector3(lerpf(-2.6, -0.3, a), 0, 0.2))
			_p("avbras_d", Vector3(lerpf(-0.6, 0.0, a), 0, 0))
			_p("bras_g", Vector3(0.5, 0, 0.7))
			_p("avbras_g", Vector3(-0.9, 0, 0))
			_p("torse", Vector3(lerpf(-0.3, 0.6, a), 0, 0))
			_incliner_arme(lerpf(-0.6, 2.7, a))
			_p("tete", Vector3(0.4, 0, 0))
			_p("cuisse_g", Vector3(-0.6, 0, 0.2))
			_p("cuisse_d", Vector3(-0.2, 0, -0.2))
			_p("jambe_g", Vector3(1.2, 0, 0))
			_p("jambe_d", Vector3(0.8, 0, 0))
			_p("echarpe", Vector3(1.5, 0, 0))
		"vol":
			# penché vers l'avant avec la vitesse, une jambe repliée
			var pen := clampf(velocity.length() / 40.0, 0.0, 1.0)
			var onde := sin(_t * 2.2) * 0.05
			_p("hanches", Vector3(0.95 * pen, 0, 0))
			_p("torse", Vector3(0.12 + onde, 0, 0))
			_p("tete", Vector3(-0.7 * pen, 0, 0))
			_p("cuisse_g", Vector3(-0.55 + 0.45 * pen + onde, 0, 0.06))
			_p("jambe_g", Vector3(1.1 - 0.6 * pen, 0, 0))
			_p("cuisse_d", Vector3(0.1 - onde, 0, -0.06))
			_p("jambe_d", Vector3(0.35 - 0.2 * pen, 0, 0))
			_p("bras_g", Vector3(0.25 + 0.4 * pen, 0, 0.45 + onde))
			_p("bras_d", Vector3(0.25 + 0.4 * pen, 0, -0.45 - onde))
			_p("avbras_g", Vector3(-0.35, 0, 0))
			_p("avbras_d", Vector3(-0.35, 0, 0))
			_p("echarpe", Vector3(0.6 + 0.8 * pen + onde * 3.0, 0, 0))
		"reacteur":
			var f := sin(_t * 30.0) * 0.04
			_p("torse", Vector3(0.25 + f, 0, 0))
			_p("cuisse_g", Vector3(0.15, 0, 0.1))
			_p("cuisse_d", Vector3(0.3, 0, -0.1))
			_p("jambe_g", Vector3(0.5, 0, 0))
			_p("jambe_d", Vector3(0.7, 0, 0))
			_p("bras_g", Vector3(-0.9, 0, -0.3))
			_p("bras_d", Vector3(-0.9, 0, 0.3))
			_p("avbras_g", Vector3(-0.7, 0, 0))
			_p("avbras_d", Vector3(-0.7, 0, 0))
			_p("tete", Vector3(0.3, sin(_t * 3.0) * 0.2, 0))
			_p("echarpe", Vector3(1.4 + f * 4.0, 0, 0))
	# ce qui précède ne sert plus que de secours aux états sans mouvement capturé ; ce qui suit a la priorité
	_pris.clear()
	if etat in CAPTURES:
		_bassin_cible = 0.0
	if grappin.etat == "tire" and not skate.sur:
		_poser_grappin()
	if skate.sur:
		skate.poser(dt)
	elif emotes != null and _art == "" and _coup < 0:
		emotes.poser(self)
	_garde = maxf(_garde - dt, 0.0)
	_allant = move_toward(_allant, 1.0 if souhait.length() > 0.1 or vit > 6.0 else 0.0, dt * 7.0)
	_poser_coup(dt, etat)
	_poser_geste(dt)
	_poser_art(dt)
	_poser_parade(dt)
	_capturer(etat, vit, dt)
	# inclinaison du corps dans les virages et l'accélération
	var lat := 0.0
	if souhait.length() > 0.1 and au_sol:
		lat = clampf(_avant().cross(souhait.normalized()).y, -1.0, 1.0) * k * 0.25
	if skate.sur:
		skate.placer(dt)
	else:
		modele.rotation.y = lerp_angle(modele.rotation.y, _cap, 1.0 - exp(-dt * 16.0))
		modele.rotation.z = lerpf(modele.rotation.z, -lat, 1.0 - exp(-dt * 8.0))
	# salto
	if _salto_t >= 0.0:
		_salto_t += dt
		var u := clampf(_salto_t / _salto_duree, 0.0, 1.0)
		var e := 1.0 - pow(1.0 - u, 2.0)
		salto.rotation.x = e * TAU * _salto_tours
		if u >= 1.0:
			_salto_t = -1.0
			salto.rotation.x = 0.0
	if classe == "furry":
		# La queue se redresse dans le saut, la pointe suit le bassin avec du retard.
		for i in 3:
			var onde_queue := _t * 2.4 - i * 0.7 + 0.5 * k * sin(_t * 6.0)
			_p("queue_%d" % i, Vector3(0.09 * cos(onde_queue) - (0.13 if not au_sol else 0.0), 0.19 * sin(onde_queue), 0))
	# ressorts des os
	dt = minf(dt, 1.0 / 30.0)
	for n in _etat:
		var st: Dictionary = _etat[n]
		var kk := 120.0 if n == "echarpe" else (180.0 if n == "tete" else 320.0)
		var cc := 2.0 * sqrt(kk) * (0.35 if n == "echarpe" else 0.55)
		st.v += ((st.c - st.r) * kk - st.v * cc) * dt
		st.r += st.v * dt
		var g: Basis = _rest_g[n]
		var q := Basis.from_euler(st.r)
		var w: float = _poids.get(n, 0.0)
		if w > 0.0 and _capture.has(n):
			q = Basis(q.get_rotation_quaternion().slerp(_capture[n], smoothstep(0.0, 1.0, w)))
		var loc: Basis = _rest_l[n] * (g.inverse() * q * g)
		squelette.set_bone_pose_rotation(_idx[n], loc.get_rotation_quaternion())
	# bassin (monte, descend) et écrasement-étirement de tout le corps
	var kb := 300.0
	_bassin_vy += ((_bassin_cible - _bassin_y) * kb - _bassin_vy * 2.0 * sqrt(kb) * 0.5) * dt
	_bassin_y += _bassin_vy * dt
	squelette.set_bone_pose_position(_idx["hanches"], _rest_pos["hanches"] + Vector3(0, _bassin_y, 0) + (_capture.get("bassin", Vector3.ZERO) as Vector3) * _poids_bassin)
	var ks := 220.0
	_vs += (-_s * ks - _vs * 2.0 * sqrt(ks) * 0.3) * dt
	_s = clampf(_s + _vs * dt, -0.4, 0.45)
	corps.scale = Vector3(1.0 - _s * 0.45, 1.0 + _s, 1.0 - _s * 0.45)
	_tracer_ruban(dt)


func _tracer_ruban(dt: float) -> void:
	var tranche := (_coup >= 0 and _coup_t < _coup_duree * 0.75 or _art != "" and not _art.begins_with("tir")) and arme_genre in ["lame", "masse", "poings"]
	if not tranche and (_ruban == null or _ruban.pts.is_empty()):
		return
	if _ruban == null:
		_ruban = Ruban.new()
		add_child(_ruban)
	var n := _tenue_n(1 if arme_genre == "poings" and _coup == 1 else 0)
	if n == null:
		return
	n.get_parent().call("force_update_transform")
	var l := ModeleArme.lame(arme_cle[0], arme_cle[1])
	_ruban.suivre(tranche, n.global_transform * (l[0] as Vector3), n.global_transform * (l[1] as Vector3), arme_couleur.lerp(Color.WHITE, 0.25), dt)


## Tiré par le grappin : un bras tendu vers le crochet, le corps qui suit
func _poser_grappin() -> void:
	_p("bras_g", Vector3(-2.3, 0, 0.1))
	_p("avbras_g", Vector3(-0.1, 0, 0))
	_p("bras_d", Vector3(0.7, 0, -0.1))
	_p("torse", Vector3(0.45, 0.3, 0))
	_p("tete", Vector3(-0.4, -0.2, 0))
	_p("cuisse_g", Vector3(0.5, 0, 0))
	_p("jambe_g", Vector3(0.6, 0, 0))
	_p("cuisse_d", Vector3(-0.5, 0, 0))
	_p("jambe_d", Vector3(1.3, 0, 0))
	_p("echarpe", Vector3(-1.5, 0, 0))


## Coups d'arme : revers, coup droit, puis grand coup de haut en bas (poings pour l'athlète, tir pour le scientifique)
const CAPTURES := ["repos", "course", "monte", "saut", "chute", "atterrissage", "roulade", "tapis"]
var _coup_pose_i := -1


func _poser_coup(dt: float, etat: String) -> void:
	_coup_capture = (_coup >= 0 or _coup == -1 and arme_genre in ["tir", "obus"]) and etat in CAPTURES and not skate.sur and grappin.etat != "tire" and not nage
	# le dernier coup de l'enchaînement se donne en tournant sur soi-même
	var tour := smoothstep(0.02, 0.42, _coup_t / _coup_duree) if _coup == 2 and _coup_capture else 0.0
	salto.rotation.y = tour * TAU if tour < 1.0 else 0.0
	if _coup == -2:
		return
	_coup_t += dt
	if _coup_t > _coup_duree + 0.12:
		_coup = -2
		return
	if _coup_capture:
		_coup_pose_i = _coup if _coup >= 0 else 3
		return
	var u := clampf(_coup_t / _coup_duree, 0.0, 1.0)
	var e := smoothstep(0.18, 0.55, u)           # armer, puis frapper sec
	if _coup == -1 and arme_genre == "arc":      # l'arc devant, la corde tirée puis lâchée
		_p("torse", Vector3(0.05, -0.75, 0))
		_p("tete", Vector3(0, 0.6, 0))
		_p("bras_g", Vector3(-1.5, 0.55, 0))
		_p("avbras_g", Vector3.ZERO)
		_p("main_g", Vector3.ZERO)
		_p("bras_d", Vector3(-1.45, lerpf(0.2, -0.5, smoothstep(0.0, 0.3, u)), lerpf(0.0, -0.5, smoothstep(0.35, 0.6, u))))
		_p("avbras_d", Vector3(lerpf(-1.0, -2.1, smoothstep(0.0, 0.3, u)) + 1.4 * smoothstep(0.33, 0.5, u), 0, 0))
		return
	if _coup == -1:
		_p("torse", Vector3(0.12, 0, 0))
		_p("bras_g", Vector3(-1.2, 0, -0.45))
		_p("bras_d", Vector3(-1.2, 0, 0.45))
		_p("avbras_g", Vector3(-0.6, 0, 0))
		_p("avbras_d", Vector3(-0.6, 0, 0))
		return
	if arme_genre == "poings":
		var droite := _coup != 1
		var sgn := -1.0 if droite else 1.0
		var m := "d" if droite else "g"
		var o := "g" if droite else "d"
		_p("torse", Vector3(0.2, sgn * lerpf(-0.6, 0.75, e), 0))
		_p("bras_" + m, Vector3(lerpf(0.5, -1.55, e), 0, -sgn * 0.45))
		_p("avbras_" + m, Vector3(lerpf(-2.0, -0.05, e), 0, 0))
		_p("bras_" + o, Vector3(-0.8, 0, sgn * 0.3))
		_p("avbras_" + o, Vector3(-1.9, 0, 0))
		if _coup == 2:
			_p("cuisse_g", Vector3(-1.5 * e, 0, 0))
		return
	if _coup == 2:
		_p("torse", Vector3(lerpf(-0.45, 0.75, e), 0, 0))
		_p("bras_d", Vector3(lerpf(-3.0, -0.75, e), 0, 0.3))
		_p("bras_g", Vector3(lerpf(-2.8, -0.8, e), 0, -0.5))
		_p("avbras_d", Vector3(lerpf(-0.9, 0.0, e), 0, 0))
		_p("cuisse_g", Vector3(-0.7, 0, 0))
		_p("jambe_g", Vector3(0.7, 0, 0))
		_p("cuisse_d", Vector3(0.45, 0, 0))
		_incliner_arme(lerpf(-0.7, 1.75, e))
	else:
		var sens := 1.0 if _coup == 0 else -1.0
		_p("torse", Vector3(0.22, lerpf(-0.95, 0.95, e) * sens, 0))
		_p("hanches", Vector3(0, lerpf(-0.3, 0.3, e) * sens, 0))
		_p("bras_d", Vector3(-1.35, lerpf(-0.9, 0.9, e) * sens, 0.15))
		_p("avbras_d", Vector3(lerpf(-1.0, 0.0, e), 0, 0))
		_p("bras_g", Vector3(0.35, 0, -0.1))
		_p("avbras_g", Vector3(-1.2, 0, 0))
		_incliner_arme(1.35)


## Gestes d'incantation. Le rang donne l'ampleur : un sort de débutant est un petit lancer, un grand sort cloue le
## héros, le soulève du sol, fait trembler ses bras et claquer son écharpe, et le lâcher part de tout le corps.
var _parade_k := 0.0


## La garde : genoux fléchis, l'arme en travers du buste (les poings devant le visage pour l'athlète)
func _poser_parade(dt: float) -> void:
	var tient := combat != null and combat.parade
	_parade_k = move_toward(_parade_k, 1.0 if tient else 0.0, dt / (0.07 if tient else 0.16))
	if _parade_k <= 0.0:
		return
	_garde = maxf(_garde, 1.0)
	var k := smoothstep(0.0, 1.0, _parade_k)
	var choc := combat.parade_eclat ** 3.0 * 0.5
	if arme_genre == "poings":
		for c in [["g", 1.0], ["d", -1.0]]:
			_p("bras_" + c[0], Vector3(-1.25 - choc, 0, c[1] * -0.25) * k)
			_p("avbras_" + c[0], Vector3(-1.9, 0, 0) * k)
	else:
		_p("bras_d", Vector3(-1.2 - choc, 0.5, 0.1) * k)
		_p("avbras_d", Vector3(-1.15, 0, 0) * k)
		_p("main_d", Vector3(0.2, 0, 1.25) * k)
		_p("bras_g", Vector3(-1.15 - choc, -0.4, -0.1) * k)
		_p("avbras_g", Vector3(-1.3, 0, 0) * k)
	_p("torse", Vector3(0.16 - choc * 0.6, 0, 0) * k)
	if au_sol and _allant < 0.5:
		_genoux(0.55 * k)


func _poser_geste(dt: float) -> void:
	_leve = lerpf(_leve, 0.0 if _geste == "" or _geste_lache or _geste_rang < 6 else (0.3 + 0.18 * (_geste_rang - 6)) * smoothstep(0.1, 0.9, _geste_u), 1.0 - exp(-dt * (6.0 if not _geste_lache else 14.0)))
	salto.position.y = 0.85 + _leve + sin(_t * 2.5) * 0.05 * minf(_leve * 3.0, 1.0)
	if _geste == "":
		return
	_geste_t += dt
	var gros := clampf((_geste_rang - 1) / 7.0, 0.0, 1.0)
	var fin := 0.26 + 0.4 * gros
	if _geste_lache and _geste_t > fin:
		_geste = ""
		return
	var A := lerpf(0.6, 1.1, gros)
	var u := smoothstep(0.0, 1.0, _geste_u)
	var f := 1.0 if not _geste_lache else 1.0 - smoothstep(0.6, 1.0, _geste_t / fin)
	var tr := sin(_t * 41.0) * (0.015 + 0.05 * gros) * (u + minf(_geste_charge * 0.3, 1.0)) if not _geste_lache else 0.0
	var L := _geste_lache
	match _geste:
		"jet":
			if classe == "magicien":
				# le bâton se cabre en arrière puis pointe la cible
				_p("bras_d", Vector3((-1.5 if L else lerpf(-0.4, -2.5 * A, u)) * f + tr, 0, 0.25))
				_p("avbras_d", Vector3(0.0 if L else -0.7 * u, 0, 0))
				_p("bras_g", Vector3(0.6 * f if L else -1.2 * u, 0, -0.4))
				_p("torse", Vector3((0.4 if L else -0.2 * u) * f, (-0.5 if L else 0.35 * u) * A * f, 0))
			else:
				_p("bras_g", Vector3((-1.55 if L else lerpf(0.0, 0.75 * A, u)) * f + tr, 0, (-0.4 if L else 0.2) * f))
				_p("avbras_g", Vector3(-0.05 if L else -1.5 * u, 0, 0))
				_p("bras_d", Vector3((0.5 if L else -1.2 * u) * f, 0, 0.3))
				_p("torse", Vector3((0.35 if L else 0.0) * f, (-0.6 if L else 0.6 * u) * A * f, 0))
		"poussee":
			for c in [["g", -1.0], ["d", 1.0]]:
				_p("bras_" + c[0], Vector3((-1.5 if L else 0.35 * u) * f + tr, 0, c[1] * 0.5 * f))
				_p("avbras_" + c[0], Vector3((0.0 if L else -1.9 * u) * f, 0, 0))
			_p("torse", Vector3((0.45 if L else -0.25 * u) * A * f, 0, 0))
			_genoux(0.5 * A * f * (1.0 if L else u))
		"ciel":
			# une main se dresse vers le ciel, l'autre reste basse et retient le poids ; puis tout s'abat
			var cercle := _t * (3.0 + 4.0 * gros)
			var h1 := "d" if classe == "magicien" else "g"
			var h2 := "g" if classe == "magicien" else "d"
			var c1 := -1.0 if h1 == "d" else 1.0
			_p("bras_" + h1, Vector3((-0.95 if L else lerpf(-0.4, -2.65, u)) * f + tr + (sin(cercle) * 0.12 * gros if not L else 0.0), 0, c1 * (0.05 if L else -0.3 * u + cos(cercle) * 0.1 * gros)))
			_p("avbras_" + h1, Vector3((0.0 if L else -0.25 * u) * f, 0, 0))
			_p("bras_" + h2, Vector3((0.7 if L else -0.35 * u) * f + tr, 0, -c1 * 0.35 * f))
			_p("avbras_" + h2, Vector3((-0.5 if L else -1.1 * u) * f, 0, 0))
			_p("torse", Vector3((0.7 if L else -0.22 * u) * A * f, c1 * (0.35 if L else -0.3 * u) * f, 0))
			_p("tete", Vector3((0.1 if L else -0.4 * u) * f, 0, 0))
			_genoux(0.9 * A * f if L else 0.35 * u)
		"sol":
			# penché, les mains basses ; puis il arrache la terre, une main plus haute que l'autre
			for c in [["g", 1.0, 1.0], ["d", -1.0, 0.72]]:
				_p("bras_" + c[0], Vector3((-2.1 * c[2] if L else lerpf(-0.2, -0.75, u)) * f + tr, 0, c[1] * (-0.15 if L else -0.3) * f))
				_p("avbras_" + c[0], Vector3((-0.75 if L else -0.35 * u) * f, 0, 0))
			_p("torse", Vector3((-0.15 if L else 0.85 * u) * A * f, 0, 0))
			_genoux((0.25 * f if L else 1.1 * u) * A)
		"nova":
			# recroquevillé, puis la poitrine s'ouvre et les bras sont rejetés en arrière
			for c in [["g", 1.0], ["d", -1.0]]:
				_p("bras_" + c[0], Vector3((0.75 if L else -1.1 * u) * f + tr, 0, c[1] * (0.5 if L else -0.9 * u) * f))
				_p("avbras_" + c[0], Vector3((-0.45 if L else -1.7 * u) * f, 0, 0))
			_p("torse", Vector3((-0.3 if L else 0.8 * u) * A * f, 0, 0))
			_p("tete", Vector3((-0.45 if L else 0.5 * u) * f, 0, 0))
			_genoux((0.5 * f if L else 1.2 * u) * A)
		"garde":
			for c in [["g", 1.0], ["d", -1.0]]:
				_p("bras_" + c[0], Vector3(-1.35 * f + tr, 0, c[1] * (-0.1 if L else -0.75 * u) * f))
				_p("avbras_" + c[0], Vector3((-0.55 if L else -1.2 * u) * f, 0, 0))
			_p("torse", Vector3(0.2 * f, 0, 0))
			_genoux(0.6 * f)
		"dechire":
			for c in [["g", 1.0], ["d", -1.0]]:
				_p("bras_" + c[0], Vector3((-0.95 if L else -1.5) * f + tr, c[1] * (0.3 if L else -0.25 * u) * f, 0))
				_p("avbras_" + c[0], Vector3((-0.9 if L else -0.4 * u) * f, 0, 0))
			_p("torse", Vector3((-0.2 if L else 0.25 * u) * f, 0, 0))
	if classe == "magicien":
		# le bâton : cabré pendant qu'il se charge, puis braqué vers la cible (dressé pour les sorts du ciel)
		match _geste:
			"jet", "poussee":
				_incliner_arme(1.15 * f if L else -0.45 * u)
			"ciel":
				_incliner_arme(0.9 * f if L else 0.05)
			"sol", "nova":
				_incliner_arme(0.0 if L else 0.35 * u)
			_:
				_incliner_arme(0.0)
	if _leve > 0.05:
		# suspendu : jambes ballantes, une plus haute que l'autre
		_p("cuisse_g", Vector3(-0.65, 0, 0.08))
		_p("jambe_g", Vector3(1.1, 0, 0))
		_p("cuisse_d", Vector3(0.15, 0, -0.08))
		_p("jambe_d", Vector3(0.45, 0, 0))
		_p("echarpe", Vector3(1.6 + sin(_t * 15.0) * 0.5, 0, sin(_t * 11.0) * 0.6))
		_bassin_cible = 0.0


## Poses des techniques : [instant 0 à 1, bras droit, avant-bras droit, bras gauche, avant-bras gauche, buste, inclinaison de l'arme, genoux, hauteur, tours]
const POSES_ART := {
	"croissant": [
		[0.0, Vector3(-0.6, 0.9, 0.1), Vector3(-1.3, 0, 0), Vector3(-0.5, -0.4, 0), Vector3(-1.2, 0, 0), Vector3(0.35, 0.6, 0), 2.1, 0.5, 0.0, 0.0],
		[0.38, Vector3(-0.7, 1.1, 0.1), Vector3(-1.5, 0, 0), Vector3(-0.5, -0.4, 0), Vector3(-1.3, 0, 0), Vector3(0.6, 0.95, 0), 2.3, 1.0, 0.0, 0.0],
		[0.5, Vector3(-1.5, -1.0, -0.2), Vector3(0, 0, 0), Vector3(0.7, 0, -0.3), Vector3(-0.4, 0, 0), Vector3(0.1, -0.95, 0), 1.45, 0.6, 0.0, 0.0],
		[1.0, Vector3(-1.4, -1.2, -0.3), Vector3(0, 0, 0), Vector3(0.7, 0, -0.3), Vector3(-0.4, 0, 0), Vector3(0.1, -1.0, 0), 1.45, 0.4, 0.0, 0.0]],
	"tourbillon": [
		[0.0, Vector3(-1.35, 0.8, 0), Vector3(-0.6, 0, 0), Vector3(-0.6, 0, -0.6), Vector3(-0.6, 0, 0), Vector3(0.25, 0.6, 0), 1.5, 0.5, 0.0, 0.0],
		[0.12, Vector3(-1.45, -0.9, 0), Vector3(0, 0, 0), Vector3(-1.2, 0.9, 0), Vector3(0, 0, 0), Vector3(0.2, -0.3, 0), 1.55, 0.35, 0.0, 0.0],
		[0.95, Vector3(-1.45, -0.9, 0), Vector3(0, 0, 0), Vector3(-1.2, 0.9, 0), Vector3(0, 0, 0), Vector3(0.2, -0.3, 0), 1.55, 0.35, 0.1, 5.0],
		[1.0, Vector3(-1.0, -0.6, 0), Vector3(-0.2, 0, 0), Vector3(-0.4, 0.4, 0), Vector3(-0.4, 0, 0), Vector3(0.2, 0, 0), 1.5, 0.4, 0.0, 5.0]],
	"percee": [
		[0.0, Vector3(0.6, 0, 0.2), Vector3(-1.6, 0, 0), Vector3(-1.3, 0, 0), Vector3(-0.3, 0, 0), Vector3(0.4, -0.7, 0), 1.5, 0.9, 0.0, 0.0],
		[0.27, Vector3(0.8, 0, 0.2), Vector3(-1.8, 0, 0), Vector3(-1.4, 0, 0), Vector3(-0.2, 0, 0), Vector3(0.6, -0.9, 0), 1.5, 1.2, 0.0, 0.0],
		[0.32, Vector3(-1.5, 0, 0), Vector3(0, 0, 0), Vector3(0.9, 0, -0.3), Vector3(-0.2, 0, 0), Vector3(0.55, 0.5, 0), 1.57, 0.9, 0.0, 0.0],
		[1.0, Vector3(0.5, 0, -0.7), Vector3(0, 0, 0), Vector3(0.4, 0, 0.3), Vector3(-0.6, 0, 0), Vector3(0.35, 0.2, 0), 2.4, 0.8, 0.0, 0.0]],
	"seisme": [
		[0.0, Vector3(-1.0, 0, 0.1), Vector3(-0.8, 0, 0), Vector3(-1.0, 0, -0.1), Vector3(-0.8, 0, 0), Vector3(0.4, 0, 0), 0.6, 1.0, 0.0, 0.0],
		[0.3, Vector3(-3.0, 0, 0.25), Vector3(-0.6, 0, 0), Vector3(-2.9, 0, -0.3), Vector3(-0.6, 0, 0), Vector3(-0.45, 0, 0), -0.8, 0.0, 1.5, 0.0],
		[0.42, Vector3(-3.0, 0, 0.25), Vector3(-0.4, 0, 0), Vector3(-2.9, 0, -0.3), Vector3(-0.4, 0, 0), Vector3(-0.35, 0, 0), -0.6, 0.0, 1.3, 0.0],
		[0.53, Vector3(-0.65, 0, 0.2), Vector3(0, 0, 0), Vector3(-0.7, 0, -0.35), Vector3(0, 0, 0), Vector3(0.9, 0, 0), 2.0, 1.3, 0.0, 0.0],
		[1.0, Vector3(-0.6, 0, 0.2), Vector3(0, 0, 0), Vector3(-0.6, 0, -0.35), Vector3(-0.2, 0, 0), Vector3(0.8, 0, 0), 2.0, 1.2, 0.0, 0.0]],
	"titan": [
		[0.0, Vector3(-1.2, 0, 0.1), Vector3(-0.6, 0, 0), Vector3(-0.2, 0, 0.2), Vector3(-0.5, 0, 0), Vector3(0.1, 0, 0), 0.8, 0.3, 0.0, 0.0],
		[0.22, Vector3(-2.95, 0, 0.1), Vector3(0, 0, 0), Vector3(0.4, 0, 0.6), Vector3(-0.3, 0, 0), Vector3(-0.3, 0, 0), 0.0, 0.1, 0.3, 0.0],
		[0.45, Vector3(-3.0, 0, 0.1), Vector3(0, 0, 0), Vector3(0.4, 0, 0.7), Vector3(-0.3, 0, 0), Vector3(-0.35, 0, 0), 0.0, 0.0, 0.6, 0.0],
		[0.56, Vector3(-0.8, 0, 0.1), Vector3(0, 0, 0), Vector3(0.8, 0, 0.3), Vector3(-0.3, 0, 0), Vector3(0.85, 0, 0), 1.9, 1.1, 0.0, 0.0],
		[1.0, Vector3(-0.7, 0, 0.1), Vector3(0, 0, 0), Vector3(0.6, 0, 0.3), Vector3(-0.4, 0, 0), Vector3(0.6, 0, 0), 1.9, 0.9, 0.0, 0.0]],
	"vague": [
		[0.0, Vector3(-0.5, 0.4, 0.1), Vector3(-0.6, 0, 0), Vector3(-0.7, -0.2, 0), Vector3(-0.8, 0, 0), Vector3(0.2, 0, 0), 1.6, 0.3, 0.0, 0.0],
		[0.18, Vector3(1.0, 0, -0.5), Vector3(-0.2, 0, 0), Vector3(-1.4, 0, 0), Vector3(-0.2, 0, 0), Vector3(0.35, -1.0, 0), 2.7, 1.2, 0.0, 0.0],
		[0.46, Vector3(1.15, 0, -0.55), Vector3(-0.1, 0, 0), Vector3(-1.5, 0, 0), Vector3(-0.1, 0, 0), Vector3(0.45, -1.15, 0), 2.8, 1.4, 0.0, 0.0],
		[0.56, Vector3(-1.6, 0.5, 0), Vector3(0, 0, 0), Vector3(0.6, 0, 0.4), Vector3(-0.3, 0, 0), Vector3(0.0, 0.8, 0), 1.3, 0.4, 0.9, 1.0],
		[0.7, Vector3(-2.6, 0.7, 0), Vector3(0, 0, 0), Vector3(0.8, 0, 0.5), Vector3(-0.3, 0, 0), Vector3(-0.25, 0.9, 0), 0.4, 0.3, 0.3, 1.0],
		[1.0, Vector3(-2.4, 0.7, 0), Vector3(0, 0, 0), Vector3(0.6, 0, 0.4), Vector3(-0.4, 0, 0), Vector3(-0.1, 0.7, 0), 0.5, 0.3, 0.0, 1.0]],
	"tir": [
		[0.0, Vector3(-1.45, 0, -0.1), Vector3(-0.2, 0, 0), Vector3(-1.35, 0, -0.55), Vector3(-0.4, 0, 0), Vector3(0.2, 0, 0), 0.0, 0.5, 0.0, 0.0],
		[0.35, Vector3(-1.5, 0, -0.1), Vector3(-0.1, 0, 0), Vector3(-1.4, 0, -0.55), Vector3(-0.3, 0, 0), Vector3(0.25, 0, 0), 0.0, 0.7, 0.0, 0.0],
		[0.42, Vector3(-2.1, 0, -0.1), Vector3(-0.5, 0, 0), Vector3(-1.9, 0, -0.55), Vector3(-0.6, 0, 0), Vector3(-0.35, 0, 0), 0.0, 0.8, 0.0, 0.0],
		[1.0, Vector3(-1.45, 0, -0.1), Vector3(-0.2, 0, 0), Vector3(-1.35, 0, -0.55), Vector3(-0.4, 0, 0), Vector3(0.15, 0, 0), 0.0, 0.4, 0.0, 0.0]],
	"tir_ciel": [
		[0.0, Vector3(-1.4, 0, -0.1), Vector3(-0.3, 0, 0), Vector3(-1.4, 0, -0.5), Vector3(-0.4, 0, 0), Vector3(0.1, 0, 0), 0.0, 0.4, 0.0, 0.0],
		[0.25, Vector3(-2.6, 0, -0.1), Vector3(0, 0, 0), Vector3(-2.5, 0, -0.35), Vector3(0, 0, 0), Vector3(-0.35, 0, 0), 0.0, 0.7, 0.0, 0.0],
		[0.45, Vector3(-2.6, 0, -0.1), Vector3(0, 0, 0), Vector3(-2.5, 0, -0.35), Vector3(0, 0, 0), Vector3(-0.35, 0, 0), 0.0, 0.7, 0.0, 0.0],
		[0.56, Vector3(-1.4, 0, -0.1), Vector3(0, 0, 0), Vector3(-1.4, 0, -0.5), Vector3(0, 0, 0), Vector3(0.45, 0, 0), 0.0, 0.9, 0.0, 0.0],
		[1.0, Vector3(-1.3, 0, -0.1), Vector3(-0.2, 0, 0), Vector3(-1.3, 0, -0.5), Vector3(-0.3, 0, 0), Vector3(0.2, 0, 0), 0.0, 0.5, 0.0, 0.0]],
}


func _poser_art(dt: float) -> void:
	if _art == "":
		return
	_art_t += dt
	var l: Array = POSES_ART[_art] if POSES_ART.has(_art) else Maitres.POSES[_art]
	var u := _art_t / _art_duree
	if u >= 1.0 or skate.sur or nage:
		if l[0].size() > 10:
			salto.rotation.x = 0.0
		_art = ""
		salto.rotation.y = 0.0
		return
	var i := 0
	while i < l.size() - 2 and u > float(l[i + 1][0]):
		i += 1
	var e := smoothstep(float(l[i][0]), float(l[i + 1][0]), u)
	var v := func(k: int) -> Vector3: return (l[i][k] as Vector3).lerp(l[i + 1][k], e)
	var n := func(k: int) -> float: return lerpf(l[i][k], l[i + 1][k], e)
	_p("bras_d", v.call(1))
	_p("avbras_d", v.call(2))
	_p("bras_g", v.call(3))
	_p("avbras_g", v.call(4))
	_p("torse", v.call(5))
	_p("tete", (v.call(5) as Vector3) * -0.6)
	_incliner_arme(n.call(6))
	var g: float = n.call(7)
	if g > 0.05:
		_genoux(g)
	var h: float = n.call(8)
	if h > 0.05:
		_p("cuisse_g", Vector3(-0.9, 0, 0))
		_p("jambe_g", Vector3(1.3, 0, 0))
		_p("cuisse_d", Vector3(0.2, 0, 0))
		_p("jambe_d", Vector3(0.9, 0, 0))
	salto.position.y += h * (1.0 if _leve < 0.05 else 0.0)
	var tours: float = lerpf(l[i][9], l[i + 1][9], (u - float(l[i][0])) / (float(l[i + 1][0]) - float(l[i][0])) if _art == "tourbillon" else e)
	salto.rotation.y = fposmod(tours, 1.0) * TAU
	if l[i].size() > 10:                     # coups de maître et mort : les jambes et les saltos sont réglés eux aussi
		var os_j := ["cuisse_g", "jambe_g", "cuisse_d", "jambe_d"]
		for k in 4:
			_p(os_j[k], (l[i][10][k] as Vector3).lerp(l[i + 1][10][k], e))
		salto.rotation.x = fposmod(lerpf(l[i][11], l[i + 1][11], e), 1.0) * TAU


func _genoux(k: float) -> void:
	if _leve > 0.05 or not au_sol or skate.sur:
		return
	for c in ["g", "d"]:
		_p("cuisse_" + c, Vector3(-0.95 * k, 0, 0.18 if c == "g" else -0.18))
		_p("jambe_" + c, Vector3(1.6 * k, 0, 0))
	_bassin_cible = -0.24 * k


var face_boss := false
var recul_boss := 6.0                      # de combien la caméra recule face à un boss (moins s'il est à taille d'homme)
var _champ_boss := 0.0


var _travers := false                       # la caméra regarde à travers un objet au lieu de se coller contre lui
var _travers_t := 0.0


## Un objet passe entre la caméra et le héros : s'il est peu épais, la caméra reste où elle est et il devient une trame de points
## (shaders/devant.gdshaderinc) ; un mur, un immeuble ou une colline la rapprochent comme avant.
func _degager(dt: float) -> void:
	var o := pivot_cam.global_position
	var f := o + bras_cam.global_basis.z * bras_cam.spring_length + bras_cam.global_basis.x * _epaule()
	var w := get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(o, f, 1)
	var a := w.intersect_ray(q)
	var libre := false
	if not a.is_empty() and absf((a.normal as Vector3).dot(grav.y)) < 0.75 and not (a.collider as Node).has_meta("relief"):
		q.from = f
		q.to = o
		var b := w.intersect_ray(q)
		if not b.is_empty() and not (b.collider as Node).has_meta("relief") and (b.position as Vector3).distance_to(a.position) < 2.2 and (b.position as Vector3).distance_to(f) > 1.0:
			# à ciel ouvert : rien au-dessus de la caméra (sinon elle est à l'intérieur de quelque chose), et rien autour d'elle
			q.from = f + grav.y * 60.0
			q.to = f - grav.y * 0.5
			libre = w.intersect_ray(q).is_empty()
			q.from = f
			for d in [bras_cam.global_basis.x, -bras_cam.global_basis.x]:
				q.to = f + (d as Vector3) * 0.7
				libre = libre and w.intersect_ray(q).is_empty()
	_travers_t = _travers_t + dt if libre else 0.0
	_travers = _travers_t > 0.1
	bras_cam.collision_mask = Boss.COUCHE_CAMERA if _travers else 1 | Boss.COUCHE_CAMERA
	var pres := cam.global_position.distance_to(o)
	RenderingServer.global_shader_parameter_set("heros_vue", Vector4(global_position.x + grav.y.x, global_position.y + grav.y.y, global_position.z + grav.y.z,
		smoothstep(1.2, 2.2, pres) if cam.current and visible else 0.0))
	RenderingServer.global_shader_parameter_set("heros_haut", grav.y)


## Décalage voulu de la caméra vers l'épaule
func _epaule() -> float:
	return (0.75 if Qualite.o.epaule == 0 else -0.75) if combat else 0.0


## Le même, raccourci s'il y a un mur à cet endroit : le bras ne teste que sa propre ligne, pas le côté
func _ecart_libre(e: float) -> float:
	if e == 0.0 or _travers:
		return e
	var o := cam.global_position
	var cote := bras_cam.global_basis.x * signf(e)
	var q := PhysicsRayQueryParameters3D.create(o, o + cote * (absf(e) + 0.3), 1 | Boss.COUCHE_CAMERA)
	q.exclude = [get_rid()]
	var a := get_world_3d().direct_space_state.intersect_ray(q)
	if a.is_empty():
		return e
	return signf(e) * clampf((a.position as Vector3).distance_to(o) - 0.3, 0.0, absf(e))


func _process(_dt: float) -> void:
	if cam and cam.is_inside_tree():
		RenderingServer.global_shader_parameter_set("heros_camera", cam.get_camera_transform().origin)      # avec le décalage à l'épaule


func _camera(dt: float) -> void:
	if cam == null or cam.get_parent() != bras_cam:
		return
	if actif:
		_tourner(Touches.regard() * 3.4 * float(Qualite.o.sens_manette) * dt)
	# face à un gros boss, la caméra prend du champ et un peu de hauteur
	_champ_boss = move_toward(_champ_boss, 1.0 if face_boss else 0.0, dt * 0.8)
	var cible := global_position + grav.y * (0.75 if mort else 1.55 + 1.2 * _champ_boss)
	if dessous:
		cible += grav * velocity * 0.055      # à 150 km/h, la caméra ne doit pas rester loin derrière
	pivot_cam.global_position = pivot_cam.global_position.lerp(cible, 1.0 - exp(-dt * 14.0))
	pivot_cam.global_basis = _grav_cam * Basis.from_euler(Vector3(pitch_cam, yaw_cam, 0))
	# en combat, la caméra passe à l'épaule (le viseur est dégagé) et recule pendant les grands sorts
	var recul := 0.28 * _geste_rang * _geste_u if _geste != "" and not _geste_lache else 0.0
	var maitre := combat.maitres.pres if combat and combat.maitres else 0.0      # le coup de maître se regarde de près
	recul -= (0.9 + recul_boss * _champ_boss * 0.35) * maitre
	bras_cam.spring_length = lerpf(bras_cam.spring_length, (3.6 if mort else float(Qualite.o.distance_cam) + recul + recul_boss * _champ_boss) + clampf(_vitesse_plate - MARCHE, 0.0, 20.0) * (0.02 if dessous else 0.08), 1.0 - exp(-dt * 3.0))
	cam.fov = lerpf(cam.fov, float(Qualite.o.champ_vision) - 7.0 * maitre + 6.0 * _champ_boss + (clampf(_vitesse_plate - MARCHE, 0.0, 25.0) * 0.6 if Qualite.o.fov_vitesse else 0.0), 1.0 - exp(-dt * 5.0))
	_degager(dt)
	_secousse = maxf(_secousse - dt * 1.5, 0.0)
	var sx := _secousse * _secousse
	cam.h_offset = _ecart_libre(_epaule()) + randf_range(-1, 1) * sx * 0.5
	cam.v_offset = randf_range(-1, 1) * sx * 0.5


## Skins cosmétiques / troll (FKC, McDon, Giga Chad, Giga Chat, Banane, Cône, Sus)
var _skin_noeud: Node3D
var _skin_nom := "defaut"


func _appliquer_skin(id: String) -> void:
	_skin_nom = id
	if is_instance_valid(_skin_noeud):
		_skin_noeud.queue_free()
		_skin_noeud = null
	if id == "defaut" or corps == null:
		return
	var racine := Node3D.new()
	corps.add_child(racine)
	_skin_noeud = racine
	var mat := func(col: Color, em := 0.0, metal := 0.0) -> StandardMaterial3D:
		var m := StandardMaterial3D.new()
		m.albedo_color = col
		m.metallic = metal
		m.roughness = 0.35 if metal > 0.2 else 0.7
		if em > 0.0:
			m.emission_enabled = true
			m.emission = col
			m.emission_energy_multiplier = em
		return m
	var boite := func(taille: Vector3, pos: Vector3, m: Material, rot := Vector3.ZERO) -> void:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = taille
		mi.mesh = bm
		mi.material_override = m
		mi.position = pos
		mi.rotation = rot
		racine.add_child(mi)
	var cyl := func(r1: float, r2: float, h: float, pos: Vector3, m: Material, rot := Vector3.ZERO) -> void:
		var mi := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.bottom_radius = r1
		cm.top_radius = r2
		cm.height = h
		cm.radial_segments = 12
		mi.mesh = cm
		mi.material_override = m
		mi.position = pos
		mi.rotation = rot
		racine.add_child(mi)
	var boule := func(r: float, pos: Vector3, ech: Vector3, m: Material) -> void:
		var mi := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = r
		sm.height = r * 2.0
		sm.radial_segments = 10
		sm.rings = 6
		mi.mesh = sm
		mi.scale = ech
		mi.material_override = m
		mi.position = pos
		racine.add_child(mi)
	var teinter := func(col: Color, k: float) -> void:
		for mi in corps.find_children("*", "MeshInstance3D", true, false):
			var inst := mi as MeshInstance3D
			if inst.get_parent() == racine or inst.mesh == null:
				continue
			for s in inst.mesh.get_surface_count():
				var src := inst.get_active_material(s)
				if src is StandardMaterial3D:
					var dup := (src as StandardMaterial3D).duplicate() as StandardMaterial3D
					dup.albedo_color = dup.albedo_color.lerp(col, k)
					inst.set_surface_override_material(s, dup)
	match id:
		"fkc":
			teinter.call(Color(0.92, 0.14, 0.14), 0.45)
			var m_b: Material = mat.call(Color(0.97, 0.97, 0.98))
			var m_r: Material = mat.call(Color(0.88, 0.10, 0.12))
			var m_p: Material = mat.call(Color(0.95, 0.72, 0.22), 0.35)
			boite.call(Vector3(0.42, 0.56, 0.08), Vector3(0, 1.02, 0.22), m_b)
			boite.call(Vector3(0.32, 0.12, 0.09), Vector3(0, 1.15, 0.23), m_r)
			cyl.call(0.24, 0.32, 0.46, Vector3(0, 1.88, 0), m_b)
			for k in 4:
				var a := float(k) * PI * 0.5
				boite.call(Vector3(0.09, 0.44, 0.06), Vector3(cos(a) * 0.28, 1.88, sin(a) * 0.28), m_r, Vector3(0, -a, 0))
			cyl.call(0.33, 0.34, 0.06, Vector3(0, 2.10, 0), m_r)
			for off: Vector3 in [Vector3(-0.1, 2.16, 0.05), Vector3(0.12, 2.18, -0.04), Vector3(0.0, 2.22, 0.06)]:
				boule.call(0.11, off, Vector3(1.2, 0.85, 0.9), m_p)
		"mcdon":
			teinter.call(Color(0.92, 0.16, 0.12), 0.5)
			var m_j: Material = mat.call(Color(1.0, 0.82, 0.08), 0.65)
			var m_r: Material = mat.call(Color(0.88, 0.10, 0.10))
			cyl.call(0.24, 0.22, 0.14, Vector3(0, 1.70, 0), m_r)
			boite.call(Vector3(0.28, 0.04, 0.18), Vector3(0, 1.65, 0.22), m_j)
			for sx: float in [-0.14, 0.14]:
				cyl.call(0.045, 0.045, 0.36, Vector3(sx, 1.92, 0), m_j)
			boite.call(Vector3(0.34, 0.08, 0.08), Vector3(0, 2.08, 0), m_j)
			boite.call(Vector3(0.08, 0.20, 0.08), Vector3(0, 1.96, 0), m_j)
			boite.call(Vector3(0.38, 0.42, 0.18), Vector3(0, 1.15, -0.28), m_r)
			for k in 5:
				boite.call(Vector3(0.05, 0.28 + 0.04 * float(k % 2), 0.05), Vector3(-0.12 + 0.06 * float(k), 1.44, -0.28), m_j)
		"gigachad":
			teinter.call(Color(0.42, 0.43, 0.45), 0.88)
			var m_g: Material = mat.call(Color(0.55, 0.56, 0.58), 0.0, 0.25)
			var m_n: Material = mat.call(Color(0.08, 0.08, 0.10), 0.0, 0.4)
			var m_b: Material = mat.call(Color(0.28, 0.28, 0.30))
			for sx: float in [-0.34, 0.34]:
				boule.call(0.18, Vector3(sx, 1.24, 0), Vector3(1.25, 0.95, 1.0), m_g)
			boite.call(Vector3(0.32, 0.20, 0.26), Vector3(0, 1.38, 0.06), m_b)
			boite.call(Vector3(0.30, 0.09, 0.06), Vector3(0, 1.54, 0.21), m_n)
			boite.call(Vector3(0.36, 0.14, 0.34), Vector3(0, 1.72, -0.02), m_n)
		"gigachat":
			teinter.call(Color(1.0, 0.84, 0.35), 0.55)
			var m_or: Material = mat.call(Color(1.0, 0.85, 0.32), 0.5, 0.3)
			var m_bl: Material = mat.call(Color(0.98, 0.96, 0.90))
			var m_n: Material = mat.call(Color(0.06, 0.06, 0.08), 0.0, 0.5)
			boule.call(0.32, Vector3(0, 1.56, 0.02), Vector3(1.18, 1.0, 1.05), m_or)
			for sx: float in [-0.22, 0.22]:
				cyl.call(0.13, 0.02, 0.32, Vector3(sx, 1.92, 0.0), m_or, Vector3(0, 0, sx * -0.5))
				for k in 3:
					boite.call(Vector3(0.24, 0.02, 0.02), Vector3(sx * 1.45, 1.48 + (float(k) - 1.0) * 0.05, 0.26), m_bl, Vector3(0, 0, sx * (float(k) - 1.0) * 0.25))
			boite.call(Vector3(0.46, 0.11, 0.08), Vector3(0, 1.59, 0.31), m_n)
		"banane":
			teinter.call(Color(1.0, 0.88, 0.12), 0.85)
			var m_j: Material = mat.call(Color(1.0, 0.88, 0.14), 0.2)
			var m_br: Material = mat.call(Color(0.28, 0.16, 0.06))
			cyl.call(0.24, 0.32, 0.72, Vector3(0, 1.05, 0), m_j)
			cyl.call(0.32, 0.20, 0.68, Vector3(0, 1.72, -0.05), m_j, Vector3(-0.18, 0, 0))
			cyl.call(0.08, 0.05, 0.18, Vector3(0, 2.12, -0.14), m_br, Vector3(-0.35, 0, 0))
		"cone":
			var m_o: Material = mat.call(Color(1.0, 0.42, 0.05), 0.45)
			var m_b: Material = mat.call(Color(0.98, 0.98, 1.0), 0.35)
			boite.call(Vector3(0.48, 0.46, 0.34), Vector3(0, 1.10, 0), m_o)
			boite.call(Vector3(0.50, 0.07, 0.36), Vector3(0, 1.04, 0), m_b)
			boite.call(Vector3(0.46, 0.05, 0.46), Vector3(0, 1.68, 0), m_o)
			cyl.call(0.22, 0.04, 0.65, Vector3(0, 2.02, 0), m_o)
			cyl.call(0.16, 0.12, 0.14, Vector3(0, 1.98, 0), m_b)
		"sus":
			teinter.call(Color(0.92, 0.12, 0.12), 0.9)
			var m_r: Material = mat.call(Color(0.92, 0.12, 0.12))
			var m_v: Material = mat.call(Color(0.58, 0.92, 1.0), 1.4, 0.3)
			cyl.call(0.34, 0.34, 0.92, Vector3(0, 1.24, 0), m_r)
			boule.call(0.34, Vector3(0, 1.68, 0), Vector3(1.0, 0.85, 1.0), m_r)
			boule.call(0.22, Vector3(0, 1.54, 0.28), Vector3(1.15, 0.68, 0.55), m_v)
			boite.call(Vector3(0.42, 0.64, 0.24), Vector3(0, 1.25, -0.36), m_r)
