class_name Lune
extends Node3D
## Monsieur Lune, le veilleur de nuit : le croissant qui éclaire la ville du dessous. Il est loin, énorme, et il regarde le
## héros, où qu'il aille. Quand on monte à l'observatoire (Cite.LUNE), il descend se battre : BossLune prend alors les commandes.
## Modèle de rayon 1, tourné vers +Z, creux du croissant vers +X (tools/cite/lune.py).

const DIR := Vector3(0.17, 0.43, -0.89) # au bout de l'avenue, comme dans ciel.gdshader : on descend vers elle
const LOIN := 2550.0
const TAILLE := 680.0                    # rayon au ciel : une trentaine de degrés d'un bout à l'autre

var pilote: Node3D                       # le boss, quand il est descendu
var gueule := 0.0                        # 0 sourire fermé, 1 grande ouverte
var ouvert := 0.72                       # paupières : 0 fermées, 1 écarquillées
var regard := Vector3.INF                # ce qu'il fixe (monde) ; sinon le héros
var pieces := {}
var sommeil := 0.0                       # secondes à dormir après une défaite
var au_ciel := 1.0                       # 1 à sa place, 0 descendue
var _t := 0.0
var _de: Transform3D                    # d'où elle remonte
var _monte := 1.0
var _clin := 4.0
var _peau: ShaderMaterial
var _oeil: ShaderMaterial
var _bas0: Transform3D
var _lant := Vector2.ZERO
var _lv := Vector2.ZERO
var _av := Vector3.ZERO
var _rot_ch: Vector3


func _init() -> void:
	var n: Node3D = (load(Matieres.ROBOT % "lune") as PackedScene).instantiate()
	Matieres.habiller(n)
	add_child(n)
	for x in n.find_children("*", "MeshInstance3D", true, false):
		pieces[String(x.name)] = x
		(x as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		(x as MeshInstance3D).gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		(x as MeshInstance3D).ignore_occlusion_culling = true
	pieces["lame"].visible = false
	_bas0 = pieces["bas"].transform
	_rot_ch = pieces["chapeau"].rotation
	_peau = Matieres.mat("lune")
	_oeil = Matieres.mat("oeil_lune")
	# la lanterne pend de la corne du bas
	var la: Node3D = pieces["lanterne"]
	var ou := la.position - (pieces["bas"] as Node3D).position
	la.owner = null
	la.get_parent().remove_child(la)
	pieces["bas"].add_child(la)
	la.position = ou


func reglage(nom: String, v: float) -> void:
	for m in [_peau, _oeil]:
		m.set_shader_parameter(nom, v)


## Au ciel : elle accompagne la caméra, si loin qu'elle ne semble jamais bouger
func suivre(cam: Camera3D, cible: Vector3, dt: float) -> void:
	if pilote == null and cam:
		var but := place_au_ciel(cam.global_position)
		if _monte < 1.0:
			_monte = minf(_monte + dt / 4.0, 1.0)
			but = entre(_de, but, smoothstep(0.0, 1.0, _monte))
			au_ciel = maxf(au_ciel, _monte)
		global_transform = but
		regard = cible
		gueule = move_toward(gueule, 0.0, dt)
		sommeil = maxf(sommeil - dt, 0.0)
		ouvert = move_toward(ouvert, 0.0 if sommeil > 0.0 else 0.72, dt * 0.6)
	vivre(dt)


## Le combat est fini : elle remonte d'où elle est
func rentrer() -> void:
	pilote = null
	_de = global_transform
	_monte = 0.0


## Trajet entre la rue et le ciel : la taille suit la distance, elle semble fondre sur nous (ou s'en aller) en ligne droite
static func entre(a: Transform3D, b: Transform3D, u: float) -> Transform3D:
	var ta := a.basis.x.length()
	var tb := b.basis.x.length()
	var t := exp(lerpf(log(ta), log(tb), u))
	var k := (t - ta) / (tb - ta) if absf(tb - ta) > 0.01 else u
	var q := a.basis.get_rotation_quaternion().slerp(b.basis.get_rotation_quaternion(), u)
	return Transform3D(Basis(q).scaled(Vector3.ONE * t), a.origin.lerp(b.origin, k))


static func place_au_ciel(o: Vector3) -> Transform3D:
	var d := DIR.normalized()
	# légèrement penché, comme on se penche au-dessus d'un berceau
	return Transform3D((Basis.looking_at(d, Vector3.UP) * Basis(Vector3.BACK, 0.2) * Basis(Vector3.RIGHT, 0.0)).scaled(Vector3.ONE * TAILLE), o + d * LOIN)


## Les yeux, les paupières, la mâchoire, le chapeau et la lanterne
func vivre(dt: float) -> void:
	reglage("voile", au_ciel)
	_t += dt
	_clin -= dt
	if _clin < -0.22:
		_clin = randf_range(2.5, 8.0)
	var ferme := 1.0 - absf(_clin + 0.11) / 0.11 if _clin < 0.0 else 0.0
	for k in 2:
		var suf := "" if k == 0 else "2"
		var o: Node3D = pieces["oeil" + suf]
		if regard != Vector3.INF:
			var l := to_local(regard) - o.position
			l.z = maxf(l.z, 0.2 * l.length())
			var v := Vector2(atan2(l.x, l.z), atan2(-l.y, Vector2(l.x, l.z).length())).limit_length(0.62)
			o.rotation.y = lerp_angle(o.rotation.y, v.x + sin(_t * 1.7) * 0.012, 1.0 - exp(-dt * 7.0))
			o.rotation.x = lerp_angle(o.rotation.x, v.y, 1.0 - exp(-dt * 7.0))
		var ou := clampf(ouvert * (1.0 if k == 0 else 0.62), 0.0, 1.0) * (1.0 - ferme)
		(pieces["paupiere" + suf] as Node3D).rotation.x = lerpf(1.05, -1.05, ou)
	pieces["bas"].transform = _bas0 * Transform3D(Basis(Vector3.BACK, -(gueule * 0.62 + (sin(_t * 0.7) * 0.5 + 0.5) * 0.02)), Vector3.ZERO)
	pieces["chapeau"].rotation = _rot_ch + Vector3(0, 0, sin(_t * 0.9) * 0.03 + gueule * 0.14)
	# pendule amorti, entraîné par les mouvements du corps
	var a := global_position
	var acc := (global_basis.orthonormalized().inverse() * (a - _av)) / maxf(global_basis.x.length(), 0.01) if _av != Vector3.ZERO and pilote else Vector3.ZERO
	_av = a
	_lv += (Vector2(-_lant.x * 7.0, -_lant.y * 7.0) - _lv * 0.9) * dt - Vector2(acc.x, acc.z) * 2.5
	_lant = (_lant + _lv * dt).limit_length(1.2)
	var la: Node3D = pieces["lanterne"]
	la.global_basis = Basis(Vector3.BACK, _lant.x + sin(_t * 0.8) * 0.09) * Basis(Vector3.RIGHT, -_lant.y) * Basis.from_scale(Vector3.ONE * global_basis.x.length())


## Points du croissant (repère du modèle) : le corps, pour les coups
static func arc(t: float) -> Vector3:
	var w := 0.3 * pow(maxf(cos(PI * 0.5 * t / 2.27), 0.0), 0.72)
	return Vector3(-cos(t), sin(t), 0.0) * (1.0 - w)
