class_name BossSoleil
extends BossDuel
## MONSIEUR SOLEIL, le deuxième secret (Cadran, ArenaSoleil) : un monsieur très poli, en costume clair, qui ne s'est jamais couché.
## Une aiguille de cadran solaire pour canne, un soleil pour tête. C'est le combat le plus dur du jeu : rien d'injuste (tout est
## annoncé, tout se pare) mais plus vite, plus long, et aucune erreur gratuite. La journée passe pendant qu'on se bat :
##   aube     il salue, il prend son temps
##   matin    il disparaît et revient ; des petits soleils tournent autour de lui puis partent un à un (parés, ils lui reviennent)
##   midi     il monte et tout brûle : il faut l'ombre d'une colonne, et il en reste une de moins à chaque fois
##   soir     les ombres sont longues, elles tournent avec lui
##   minuit   l'éclipse : presque plus de lumière, et il ne fait plus de pauses

const PHASES := [
	{"nom": "aube", "sous": 1.0, "tempo": 1.02, "mot": "« Bonjour. Vous êtes matinal. »"},
	{"nom": "matin", "sous": 0.8, "tempo": 1.14, "mot": "« Belle journée, n'est-ce pas ? Je les ai toutes faites. »"},
	{"nom": "midi", "sous": 0.58, "tempo": 1.18, "mot": "« Midi. Baissez les yeux, je vous prie. »"},
	{"nom": "soir", "sous": 0.38, "tempo": 1.3, "mot": "« Il se fait tard. Je n'aime pas quand il se fait tard. »"},
	{"nom": "minuit", "sous": 0.18, "tempo": 1.5, "mot": "« … Je ne me suis jamais couché, vous savez. Pas une fois. »"},
]
const OR := Color(1.0, 0.8, 0.3)
const RETENUE := 0.02                    # part de sa vie qu'on peut lui prendre d'une traite avant qu'il encaisse

var heure := 0                           # la phase en cours
var _tete: Node3D
var _face: ShaderMaterial
var _lumiere: OmniLight3D
var _pression := 0.0                     # dégâts récents, qui s'oublient
var _perche := 0.0
var _perche_but := 0.0
var _zeniths := 0
var _passage_t := 0.0                    # la journée tourne : il ne craint rien un instant
var _petits: Array[Node3D] = []


func _tenue() -> String:
	return "entrepreneur"


func _habiller() -> void:
	garde_max = 6
	corps.armer("samourai")
	for t in corps._tenues:
		if t:
			(t as Node3D).visible = false
	corps.teindre({"*": Color(0.97, 0.94, 0.86, 0.985), "noir": Color(0.75, 0.52, 0.16), "or": Color(1.0, 0.76, 0.25), "jaune": Color(1.0, 0.76, 0.25), "ceinture": Color(0.8, 0.55, 0.16), "bottes": Color(0.72, 0.48, 0.16), "echarpe": Color(1.0, 0.7, 0.2)}, 0.012)
	corps.empoigner(0, _canne())
	corps.squelette.set_bone_pose_scale(corps._idx["tete"], Vector3.ONE * 0.01)
	var ba := BoneAttachment3D.new()
	corps.squelette.add_child(ba)
	ba.bone_name = "torse"
	_tete = Node3D.new()
	ba.add_child(_tete)
	var r := corps.squelette.get_bone_global_rest(corps._idx["torse"])
	_tete.transform = r.affine_inverse() * Transform3D(Basis.IDENTITY, corps.squelette.get_bone_global_rest(corps._idx["tete"]).origin + Vector3(0, 0.3, 0.02))
	var q := MeshInstance3D.new()
	var m := QuadMesh.new()
	m.size = Vector2.ONE * 2.6
	q.mesh = m
	_face = ShaderMaterial.new()
	_face.shader = load("res://shaders/soleil_tete.gdshader")
	q.material_override = _face
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	q.extra_cull_margin = 4.0
	_tete.add_child(q)
	_lumiere = OmniLight3D.new()
	_lumiere.light_color = Color(1.0, 0.86, 0.6)
	_lumiere.omni_range = 34.0
	_lumiere.omni_attenuation = 1.2
	_lumiere.light_energy = 5.0
	_lumiere.shadow_enabled = true
	_tete.add_child(_lumiere)


## L'aiguille d'un cadran solaire : un long triangle de laiton
static func _canne() -> Node3D:
	var n := Node3D.new()
	var or_ := Reveil._metal(Color(1.0, 0.74, 0.28), 0.6, 0.25)
	var p := PrismMesh.new()
	p.size = Vector3(0.24, 1.9, 0.05)
	p.left_to_right = 0.0
	var mi := MeshInstance3D.new()
	mi.mesh = p
	mi.position.y = 1.0
	mi.material_override = or_
	n.add_child(mi)
	var b := MeshInstance3D.new()
	b.mesh = Reveil._tube(0.035, 0.5, -1.0, 10)
	b.material_override = or_
	b.position.y = -0.1
	n.add_child(b)
	return n


func _eclat() -> Color:
	return Color(0.9, 0.93, 1.0) if heure == 4 else ([Color(1.0, 0.66, 0.5), Color(1.0, 0.84, 0.4), Color(1.0, 0.95, 0.75), Color(1.0, 0.45, 0.15)][heure] as Color)


func arene_soleil() -> Node:
	return Arene.dedans


# ---------------------------------------------------------------- la journée passe

func _fragilite() -> float:
	if _passage_t > 0.0:
		return 0.0
	# trop de dégâts d'un coup : il encaisse. Sa garde brisée est le moment de tout lâcher, là rien n'est retenu.
	return super() * (0.22 if _pression > pv_max * RETENUE and action != "repos" else 1.0)


func enrager() -> void:
	fureur = true                            # pas de rage : l'heure tourne, c'est tout


func subir(degats: float, impulsion: Vector3, point := Vector3.INF) -> void:
	var avant := pv
	super(degats, impulsion, point)
	if action != "repos":
		_pression += maxf(avant - pv, 0.0)
	if not mort and heure < 4 and pv < pv_max * float(PHASES[heure + 1].sous):
		pv = pv_max * float(PHASES[heure + 1].sous)
		_changer_heure(heure + 1)


func _changer_heure(i: int) -> void:
	heure = i
	tempo = PHASES[i].tempo
	garde = 0
	_passage_t = 2.2
	suite.clear()
	action = ""
	_elan_d = []
	_perche_but = 0.0
	_ranger_petits()
	_balayer_menaces()
	if _absent:
		reparaitre(global_position)
	_attente = 2.0
	corps.art("titan", 1.8, "lame")
	Vfx.onde(get_parent(), global_position + Vector3.UP * 0.4, _eclat(), 24.0, 0.8)
	Bruits.jouer(self, "sonnette", milieu(), 0.35, 8.0)
	_trembler(0.6)
	dire(PHASES[i].mot)
	if arene_soleil():
		arene_soleil().call("passer_a", i)


func dire(t: String) -> void:
	if magie:
		magie.arene.message(t, _eclat())


func _reveil() -> void:
	super()
	tempo = PHASES[0].tempo
	dire(PHASES[0].mot)


func _cri_boss(h: float) -> void:
	if is_inside_tree():
		Bruits.jouer(self, "sonnette", milieu(), 0.8 * h, 6.0)


# ---------------------------------------------------------------- choisir

func _choix(plat: float) -> Array:
	var l: Array
	match heure:
		0:
			l = [["triple"], ["fente", "fente"], ["rais"], ["lames"], ["couronne"]]
		1:
			l = [["derriere", "triple"], ["petits", "fente", "fente"], ["rais", "derriere"], ["saut", "couronne"], ["lames", "fente"], ["triple", "triple"]]
		2:
			if _depuis >= 3 and _zeniths < 3 or _depuis >= 5:
				_depuis = 0
				return ["zenith", "saut"]
			l = [["petits", "triple"], ["rais", "rais"], ["saut", "derriere", "triple"], ["pluie", "fente"], ["fente", "fente", "fente", "couronne"]]
		3:
			if _derniere != "ombres" and _depuis >= 3:
				_depuis = 0
				return ["ombres", "triple", "fente"]
			l = [["derriere", "fente", "derriere"], ["triple", "couronne"], ["petits", "derriere", "triple"], ["pluie", "rais"], ["saut", "saut", "fente"]]
		_:
			if _depuis >= 4:
				_depuis = 0
				return ["ombres", "derriere", "derriere", "triple"]
			l = [["derriere", "triple", "derriere", "couronne"], ["fente", "fente", "derriere", "fente"], ["petits", "saut", "saut", "triple"], ["rais", "rais", "derriere"], ["pluie", "fente", "fente"], ["lames", "derriere", "triple"]]
	if plat > 14.0:
		l = l.filter(func(x: Array) -> bool: return x[0] != "triple" and x[0] != "couronne")
	var c := l.filter(func(x: Array) -> bool: return x[0] != _derniere)
	return (c[randi() % c.size()] as Array).duplicate()


func _pause() -> float:
	return [randf_range(0.6, 1.0), randf_range(0.35, 0.7), randf_range(0.35, 0.7), randf_range(0.2, 0.5), 0.12][heure]


func _deplacer(dt: float) -> void:
	_passage_t = maxf(_passage_t - dt, 0.0)
	_pression = maxf(_pression - pv_max * 0.0055 * dt, 0.0)
	_perche = lerpf(_perche, _perche_but, 1.0 - exp(-dt * 5.0))
	super(dt)
	global_position.y += _perche
	_face.set_shader_parameter("eclipse", move_toward(float(_face.get_shader_parameter("eclipse") if _face.get_shader_parameter("eclipse") != null else 0.0), 1.0 if heure == 4 else 0.0, dt * 0.7))
	_face.set_shader_parameter("teinte", _eclat())
	_face.set_shader_parameter("coup", minf(_coup * 5.0, 1.0))
	_lumiere.light_color = _lumiere.light_color.lerp(_eclat(), minf(dt * 2.0, 1.0))
	_lumiere.light_energy = lerpf(_lumiere.light_energy, 14.0 if action == "zenith" else (2.5 if heure == 4 else 5.0), minf(dt * 3.0, 1.0))
	for i in _petits.size():
		var p := _petits[i]
		if is_instance_valid(p) and p.visible:
			var a := _t * 2.2 + i * TAU / _petits.size()
			p.global_position = global_position + Vector3(cos(a) * 3.4, 3.0 + sin(_t * 3.0 + i) * 0.4, sin(a) * 3.4)


# ---------------------------------------------------------------- ses coups à lui

## Des rayons dessinés par terre, en étoile autour de lui ; trois vagues décalées
func _a_rais(_dt: float, vers: Vector3, _plat: float) -> void:
	if _passe(0.0):
		_ad = 2.6
		_dir = vers
		corps.art("seisme", 1.5 / tempo, "lame")
		set_meta("a", atan2(vers.z, vers.x))
	for i in 3:
		if _passe(0.05 + 0.62 * i):
			var o := global_position
			for q in 8:
				var a := float(get_meta("a")) + (q + (0.5 if i % 2 else 0.0)) * TAU / 8.0
				var d := Vector3(cos(a), 0, sin(a))
				couloir(o, d, rayon_arene * 1.7, 0.95, 0.85, 0.95, func(_p: Vector3) -> void:
					if magie:
						magie.faisceau(o + Vector3.UP * 0.7, o + d * rayon_arene * 1.5 + Vector3.UP * 0.7, 0.45, _eclat(), 0.3)
					Bruits.jouer(self, "laser", o, 1.2, 0.0))


## De petits soleils se lèvent autour de lui, puis partent un à un vers toi
func _a_petits(_dt: float, vers: Vector3, _plat: float) -> void:
	_dir = vers
	var n: int = [4, 4, 5, 6, 7][heure]
	if _passe(0.0):
		_ad = 1.0 + 0.36 * n
		_ranger_petits()
		corps.art("tourbillon", 1.2 / tempo, "lame")
		for i in n:
			var p := Node3D.new()
			var mi := MeshInstance3D.new()
			var q := QuadMesh.new()
			q.size = Vector2.ONE * 1.9
			mi.mesh = q
			mi.material_override = _face
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			p.add_child(mi)
			get_parent().add_child(p)
			_petits.append(p)
	for i in n:
		if _passe(0.7 + 0.36 * i) and i < _petits.size() and is_instance_valid(_petits[i]):
			var p := _petits[i].global_position
			_petits[i].queue_free()
			var m := Node3D.new()
			var mi := MeshInstance3D.new()
			var q := QuadMesh.new()
			q.size = Vector2.ONE * 1.9
			mi.mesh = q
			mi.material_override = _face
			m.add_child(mi)
			Danger.tir(get_parent(), p, (joueur.global_position + Vector3.UP * 0.9 - p).normalized() * 17.0 * sqrt(tempo), _degats * 0.7, joueur, _eclat(), {"rayon": 0.6, "taille": 0.4, "vie": 3.0, "guide": 1.1, "modele": m, "tourne": 0.0, "force": 7.0})
			Bruits.jouer(self, "dash", p, 1.6, 0.0)


func _ranger_petits() -> void:
	for p in _petits:
		if is_instance_valid(p):
			p.queue_free()
	_petits.clear()


func _lacher_orbes() -> void:
	super()
	_ranger_petits()


## Midi : il monte au-dessus du cadran et tout brûle, sauf l'ombre des colonnes
func _a_zenith(_dt: float, vers: Vector3, _plat: float) -> void:
	_dir = vers
	var a := arene_soleil()
	if _passe(0.0):
		_ad = 5.4
		_zeniths += 1
		if a:
			a.call("lever_colonnes", maxi(6 - _zeniths, 3))
		disparaitre()
	if _passe(0.5):
		reparaitre(maison)
		_perche_but = 6.0
		corps.art("titan", 4.6 / tempo, "lame")
		dire("À L'OMBRE !")
	if _passe(1.1):
		var f := Coups.Fournaise.new()
		f.rayon = rayon_arene + 2.0
		f.abris = a.call("colonnes") if a else []
		_mettre(f, maison, 2.6, 2.6, func(p: Vector3) -> void:
			Vfx.onde(get_parent(), p + Vector3.UP * 0.5, Color(1.0, 0.95, 0.8), rayon_arene, 0.4)
			Vfx.flash(get_parent(), p + Vector3.UP * 8.0, Color(1.0, 0.93, 0.75), 30.0, 70.0, 0.7)
			Bruits.jouer(self, "boum", p, 0.6, 9.0)
			_trembler(1.0, p)
			if magie:
				magie.arene.flash_ecran(0.55))
	if _passe(4.5):
		_perche_but = 0.0
		if a:
			a.call("coucher_colonnes")


## Le soir : trois longues ombres partent de lui et tournent ; il continue à se battre au milieu
func _a_ombres(_dt: float, vers: Vector3, _plat: float) -> void:
	_dir = vers
	if _passe(0.0):
		_ad = 1.5
		corps.art("tourbillon", 1.4 / tempo, "lame")
		var n := balai(global_position, [15.0, 15.0, 15.0] if heure == 3 else [17.0, 17.0, 17.0, 17.0], (0.95 if heure == 3 else 0.8) * [-1.0, 1.0][randi() % 2], 7.0, 1.4, 0.75, _ombre)
		n.suit = true


static func _ombre(l: float) -> Node3D:
	var n := Node3D.new()
	for x in [[Vector3(l - 2.0, 0.16, 1.1), Color(0.03, 0.02, 0.06), false], [Vector3(l - 2.0, 0.24, 0.12), Color(1.0, 0.5, 0.15), true]]:
		var mi := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = x[0]
		mi.mesh = b
		mi.position.x = 2.0 + b.size.x * 0.5
		if x[2]:
			mi.position.z = 0.55
			var d := mi.duplicate() as MeshInstance3D
			d.position.z = -0.55
			d.material_override = Vfx.mat_lumiere(x[1], 1.0)
			n.add_child(d)
			mi.material_override = Vfx.mat_lumiere(x[1], 1.0)
		else:
			var m := StandardMaterial3D.new()
			m.albedo_color = x[1]
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			mi.material_override = m
		n.add_child(mi)
	return n


func _exit_tree() -> void:
	_ranger_petits()


# ---------------------------------------------------------------- il se couche

func succomber() -> void:
	_perche_but = 0.0
	super()
	if magie:
		magie.arene.ralentir(1.4)


func _agonie(dt: float) -> void:
	var avant := _fin_t
	_fin_t += dt
	_perche = lerpf(_perche, 0.0, 1.0 - exp(-dt * 4.0))
	global_position.y = Danger.sol(global_position.x, global_position.z) + _perche
	if avant <= 0.0:
		corps._tapis_t = 99.0
		corps._anim_en("tapis")
		corps._anim_t = 0.0
		if arene_soleil():
			arene_soleil().call("passer_a", 5)
	corps._anim_t = minf(corps._anim_t, 0.9)
	corps.vivre(dt, Vector3.ZERO, _cap, true)
	var k := clampf(_fin_t / 5.0, 0.0, 1.0)
	_face.set_shader_parameter("eclipse", 0.0)
	_face.set_shader_parameter("teinte", Color(1.0, 0.42, 0.14).lerp(Color(0.35, 0.12, 0.2), k))
	_lumiere.light_color = Color(1.0, 0.5, 0.2)
	_lumiere.light_energy = 6.0 * (1.0 - k)
