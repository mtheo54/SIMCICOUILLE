class_name Lune
extends Node3D
## Monsieur Lune. Très loin au bout du ciel, ce n'est qu'un croissant pâle : on l'a cloué là-haut et on lui a cousu la bouche.
## Il fait semblant de dormir. À chaque service de sa tournée qu'on reprend (Tournee), il s'éveille un peu plus : un fil lâche, un cratère s'ouvre,
## l'œil cherche le héros. Il ne descend jamais en ville ; c'est nous qui allons chez lui (FaceCachee), et BossLune prend les commandes.
## Modèle de rayon 1, tourné vers +Z, creux du croissant vers +X (tools/cite/lune.py).

const DIR := Vector3(-0.02, 0.42, -0.9)  # au bout de l'avenue, comme dans ciel.gdshader
const LOIN := 2550.0
const PETIT := 76.0                      # rayon au ciel quand il dort : trois degrés et demi d'un bout à l'autre
const GRAND := 118.0                     # quand il est tout à fait réveillé : il s'est rapproché, un peu
const TOUS := 9                          # crans avant qu'il n'ouvre l'œil

var pilote: Node3D                       # le boss, pendant le combat
var gueule := 0.0                        # 0 sourire serré, 1 grande ouverte
var ferme := 1.0                         # l'œil : 1 peau tirée par-dessus, 0 grand ouvert (il n'a plus de paupière)
var eveil := 0.0                         # yeux des cratères
var regard := Vector3.INF                # ce qu'il fixe (monde)
var pieces := {}
var sommeil := 0.0                       # secondes à dormir après une défaite
var progres := 0                         # avancée de la tournée, 0 à TOUS
var apaise := false                      # on l'a endormi : il dort pour de vrai
var force := false                       # la lunette le réveille
var _t := 0.0
var _peau: ShaderMaterial
var _mats: Array[ShaderMaterial] = []
var _bas0: Transform3D
var _sac := Vector2.ZERO
var _sac_t := 0.0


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
	_peau = Matieres.mat("lune")
	for m in ["lune", "oeil_lune", "yeux_lune", "dent_lune"]:
		_mats.append(Matieres.mat(m))
	# les yeux du bas suivent la mâchoire
	var y: Node3D = pieces["yeux2"]
	y.owner = null
	y.get_parent().remove_child(y)
	pieces["bas"].add_child(y)
	y.transform = Transform3D.IDENTITY


func reglage(nom: String, v: float) -> void:
	for m in _mats:
		m.set_shader_parameter(nom, v)


## La roche seule : dans le noir, on ne voit plus que ses yeux
func peau(eclat: float) -> void:
	_peau.set_shader_parameter("eclat", eclat)
	(Matieres.mat("dent_lune") as ShaderMaterial).set_shader_parameter("eclat", eclat)


## Au ciel : elle accompagne la caméra, si loin qu'elle ne semble jamais bouger
func suivre(cam: Camera3D, cible: Vector3, dt: float) -> void:
	if pilote == null and cam:
		global_transform = place_au_ciel(cam.global_position, progres)
		regard = cible
		sommeil = maxf(sommeil - dt, 0.0)
		var u := float(progres) / TOUS if sommeil <= 0.0 and not apaise else 0.0
		if force:
			u = 1.0
		ferme = move_toward(ferme, 1.0 - u, dt * (5.0 if force else 0.3))
		eveil = move_toward(eveil, u * 0.95, dt * (2.0 if force else 0.3))
		gueule = move_toward(gueule, 0.16 * u, dt * 0.2)
		reglage("eclat", 1.0)
		reglage("rage", 0.0)
		reglage("voile", 1.0)
	vivre(dt)


static func place_au_ciel(o: Vector3, n := 0) -> Transform3D:
	var d := DIR.normalized()
	# penché, comme on se penche au-dessus d'un berceau
	return Transform3D((Basis.looking_at(d, Vector3.UP) * Basis(Vector3.BACK, 0.2)).scaled(Vector3.ONE * lerpf(PETIT, GRAND, float(n) / TOUS)), o + d * LOIN)


## L'œil, les yeux des cratères et la mâchoire
func vivre(dt: float) -> void:
	_t += dt
	# le regard saute d'un point à l'autre, puis revient se planter sur sa proie
	_sac_t -= dt
	if _sac_t <= 0.0:
		_sac_t = randf_range(0.5, 2.6)
		_sac = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * (0.16 if randf() < 0.25 else 0.012)
		if _sac.length() > 0.05:
			_sac_t = 0.13
	_mats[1].set_shader_parameter("ferme", ferme)
	_mats[2].set_shader_parameter("eveil", eveil)
	var o: Node3D = pieces["oeil"]
	if regard != Vector3.INF:
		var ici := to_local(regard)
		_mats[2].set_shader_parameter("cible", ici)
		var l := ici - o.position
		l.z = maxf(l.z, 0.2 * l.length())
		var v := Vector2(atan2(l.x, l.z), atan2(-l.y, Vector2(l.x, l.z).length())).limit_length(0.62) + _sac
		o.rotation.y = lerp_angle(o.rotation.y, v.x, 1.0 - exp(-dt * 24.0))
		o.rotation.x = lerp_angle(o.rotation.x, v.y, 1.0 - exp(-dt * 24.0))
	# la mâchoire tremble, claque un peu
	var tic := maxf(sin(_t * 0.9) * sin(_t * 2.3 + 1.0) - 0.75, 0.0) * sin(_t * 60.0) * 0.12
	pieces["bas"].transform = _bas0 * Transform3D(Basis(Vector3.BACK, -(gueule * 0.62 + tic * (1.0 - ferme))), Vector3.ZERO)


## Points du croissant (repère du modèle) : le corps, pour les coups
static func arc(t: float) -> Vector3:
	var w := 0.3 * pow(maxf(cos(PI * 0.5 * t / 2.27), 0.0), 0.72)
	return Vector3(-cos(t), sin(t), 0.0) * (1.0 - w)
