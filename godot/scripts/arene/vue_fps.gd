class_name VueFPS
extends Node3D
## Vue à la première personne : les deux bras du mage low poly devant la caméra (tools/blender/make_lowpoly.py),
## le bâton dans la main droite, la main gauche qui lance les sorts. Tout est animé par code :
##  - balancement de la marche et de la course (plus ample en sprint), retard sur les mouvements de la souris ;
##  - saut (les bras remontent), atterrissage (tassement), glissade (la vue se couche, les bras s'écartent) ;
##  - incantation : la main gauche monte, paume en avant, un petit astre de gravité y grossit, elle tremble
##    de plus en plus fort selon le niveau du sort ; au lâcher, la main est projetée en avant et le bâton recule ;
##  - coup de bâton (clic droit) : grand balayage de droite à gauche.
## B change l'objet de la main droite (bâton low poly, puis l'arsenal Blender : bâtons, armes, épée).

const ARSENAL := [
	["Bâton du mage", "", "baton_lp"],
	["Bâton du pèlerin", "res://assets/arsenal/batons/baton_gandalf.glb", "baton"],
	["Bâton de lune", "res://assets/arsenal/batons/baton_cristal.glb", "baton"],
	["Bâton d'os", "res://assets/arsenal/batons/baton_os.glb", "baton"],
	["Bâton runique", "res://assets/arsenal/batons/baton_runique.glb", "baton"],
	["Revolver", "res://assets/arsenal/flingues/revolver.glb", "arme"],
	["Blaster arcanique", "res://assets/arsenal/flingues/blaster_arcane.glb", "arme"],
	["Épée de la Fournaise", "res://assets/weapons/epee_fournaise.glb", "epee"],
]

# positions de repos des mains, dans le repère de la caméra (x droite, y haut, −z devant)
const MAIN_D := Vector3(0.3, -0.33, -0.55)
const MAIN_G := Vector3(-0.3, -0.42, -0.42)
const MAIN_G_LEVEE := Vector3(-0.15, -0.16, -0.44)

var joueur: Node3D
var main_d: Node3D            # pivot de la main droite (le bras et l'objet y sont accrochés)
var main_g: Node3D
var paume: Node3D             # point de la paume gauche (d'où partent les sorts, où naît l'astre)
var objet: Node3D
var arme_choisie := 0
var _baton_lp: Node3D
var _phase := 0.0
var _retard := Vector2.ZERO
var _yaw_avant := 0.0
var _pitch_avant := 0.0
var _vy := 0.0
var _incante := 0.0           # 0 à 1 : main gauche levée
var _tremble := 0.0
var _lancer := 0.0            # temps restant de l'animation de lancer
var _coup := 0.0
var _tasse := 0.0
var _couleur := Color(0.5, 0.8, 1.0)
var _lueur: OmniLight3D


func construire(j: Node3D) -> void:
	joueur = j
	main_d = Node3D.new()
	main_g = Node3D.new()
	add_child(main_d)
	add_child(main_g)
	var ps := load("res://assets/arsenal/lowpoly/heros_mage.glb") as PackedScene
	if ps == null:
		return
	var m: Node3D = ps.instantiate()
	Toon.appliquer(m, 0.0035, true, false)
	var bras_d: Node3D = m.find_child("bras_d", true, false)
	var bras_g: Node3D = m.find_child("bras_g", true, false)
	var baton: Node3D = m.find_child("baton", true, false)
	# dans le modèle : épaule = pivot de la pièce, main à (±0,17 ; −0,26 ; 0,03) de l'épaule
	_poser_bras(bras_d, Vector3(0.17, -0.26, 0.03), Vector3(0.35, -0.6, 0.72), main_d)
	_poser_bras(bras_g, Vector3(-0.17, -0.26, 0.03), Vector3(-0.35, -0.6, 0.72), main_g)
	if baton:
		baton.get_parent().remove_child(baton)
		_baton_lp = Node3D.new()
		_baton_lp.add_child(baton)
		baton.transform = Transform3D.IDENTITY
	m.free()
	paume = Node3D.new()
	paume.position = Vector3(0.0, 0.03, -0.07)
	main_g.add_child(paume)
	_lueur = OmniLight3D.new()
	_lueur.light_energy = 0.0
	_lueur.omni_range = 2.5
	paume.add_child(_lueur)
	for mi in find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	equiper(0)


## Le bras est tourné pour que la main soit au pivot et l'épaule parte vers le bas, l'arrière et le côté
func _poser_bras(bras: Node3D, main_local: Vector3, vers_epaule: Vector3, porteur: Node3D) -> void:
	if bras == null:
		return
	bras.get_parent().remove_child(bras)
	porteur.add_child(bras)
	var a := (-main_local).normalized()
	var q := Quaternion(a, vers_epaule.normalized())
	var b := Basis(q)
	bras.transform = Transform3D(b, -(b * main_local))


func equiper(i: int) -> String:
	arme_choisie = posmod(i, ARSENAL.size())
	var d: Array = ARSENAL[arme_choisie]
	if objet and is_instance_valid(objet) and objet != _baton_lp:
		objet.queue_free()
	if _baton_lp and _baton_lp.get_parent():
		_baton_lp.get_parent().remove_child(_baton_lp)
	var genre := String(d[2])
	if genre == "baton_lp":
		objet = _baton_lp
		main_d.add_child(objet)
		# bâton tenu à la main, penché vers l'avant et vers le centre de l'écran
		objet.transform = Transform3D(_vers_haut(Vector3(-0.1, 0.9, -0.42)).scaled(Vector3.ONE * 0.72), Vector3.ZERO)
	else:
		var ps := load(String(d[1])) as PackedScene
		if ps == null:
			return String(d[0])
		objet = ps.instantiate()
		main_d.add_child(objet)
		Toon.appliquer(objet, 0.0035, true, false)
		match genre:
			"baton":
				var b := _vers_haut(Vector3(-0.1, 0.9, -0.42)).scaled(Vector3.ONE * 0.6)
				objet.transform = Transform3D(b, b * Vector3(0, -1.05, 0))
			"arme":
				# canon (+X du modèle) vers l'avant (−Z de la caméra)
				objet.transform = Transform3D(Basis(Vector3.UP, PI * 0.5).scaled(Vector3.ONE * 1.3), Vector3(0.0, 0.02, 0.05))
			"epee":
				var aabb := AABB()
				for mi in objet.find_children("*", "MeshInstance3D", true, false):
					aabb = aabb.merge((mi as MeshInstance3D).get_aabb())
				var k := 0.9 / maxf(aabb.size.y, 0.01)
				objet.transform = Transform3D(_vers_haut(Vector3(-0.3, 0.75, -0.6)).scaled(Vector3.ONE * k), Vector3.ZERO)
	for mi in objet.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return String(d[0])


func _vers_haut(u: Vector3) -> Basis:
	u = u.normalized()
	return Basis(Quaternion(Vector3.UP, u))


func incanter(actif_: bool, couleur := Color(0.5, 0.8, 1.0), niveau := 1) -> void:
	if actif_:
		_couleur = couleur
		_tremble = clampf((niveau - 1) / 9.0, 0.0, 1.0)
	_lueur.light_color = couleur
	set_meta("incantation", actif_)


func lancer_anim() -> void:
	_lancer = 0.28
	set_meta("incantation", false)


func coup() -> void:
	_coup = 0.32


func atterrir(force: float) -> void:
	_tasse = clampf(force, 0.0, 0.5)


func _process(dt: float) -> void:
	if joueur == null:
		return
	var j := joueur as CharacterBody3D
	var hv := Vector2(j.velocity.x, j.velocity.z).length()
	var au_sol := j.is_on_floor()
	var glisse: float = j.get("glisse")
	var sprint := clampf((hv - 5.0) / 6.0, 0.0, 1.0)
	# balancement : la phase avance avec la distance parcourue
	if au_sol and glisse <= 0.0:
		_phase += hv * dt * 1.55
	var amp := clampf(hv / 6.0, 0.0, 1.4)
	var bob := Vector3(sin(_phase) * 0.014 * amp, -absf(cos(_phase)) * 0.02 * amp, 0.0)
	# retard sur la souris : les bras suivent le regard avec un peu d'inertie
	var yaw: float = j.get("yaw")
	var pitch: float = j.get("pitch")
	var dyaw := wrapf(yaw - _yaw_avant, -PI, PI) / maxf(dt, 0.001)
	var dpitch := (pitch - _pitch_avant) / maxf(dt, 0.001)
	_yaw_avant = yaw
	_pitch_avant = pitch
	_retard = _retard.lerp(Vector2(clampf(dyaw * 0.012, -0.08, 0.08), clampf(-dpitch * 0.012, -0.06, 0.06)), 1.0 - exp(-dt * 10.0))
	# saut : les bras remontent en montée, descendent en chute ; tassement à l'atterrissage
	_vy = lerpf(_vy, clampf(j.velocity.y * 0.006, -0.05, 0.05), 1.0 - exp(-dt * 12.0))
	_tasse = move_toward(_tasse, 0.0, dt * 2.5)
	var commun := bob + Vector3(_retard.x, _retard.y - _vy - _tasse * 0.12, 0)
	# incantation : main gauche levée, paume en avant, tremblement selon la puissance
	var incante: bool = get_meta("incantation", false)
	_incante = move_toward(_incante, 1.0 if incante else 0.0, dt * (6.0 if incante else 4.0))
	var tremble := Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * 0.006 * _tremble * _incante
	_lueur.light_energy = 2.0 * _incante
	# lancer : la main gauche part en avant puis revient, le bâton recule
	_lancer = maxf(_lancer - dt, 0.0)
	var l := sin(clampf(1.0 - _lancer / 0.28, 0.0, 1.0) * PI) if _lancer > 0.0 else 0.0
	# coup de bâton : balayage de droite à gauche
	_coup = maxf(_coup - dt, 0.0)
	var c := clampf(1.0 - _coup / 0.32, 0.0, 1.0) if _coup > 0.0 else 0.0
	var arc := sin(c * PI)
	# sprint : bâton abaissé et penché ; glissade : bras écartés
	var pos_d := MAIN_D + commun + Vector3(0.05 * sprint, -0.06 * sprint, 0.04 * sprint)
	pos_d += Vector3(-0.32 * arc, 0.12 * arc - 0.1 * c, -0.12 * arc) + Vector3(0, 0, 0.05 * l)
	var pos_g := MAIN_G.lerp(MAIN_G_LEVEE, _incante) + commun * 0.8 + tremble + Vector3(0.03, 0.02, -0.2) * l
	if glisse > 0.0:
		pos_d += Vector3(0.06, 0.05, 0.0)
		pos_g += Vector3(-0.08, 0.1, 0.0)
	main_d.position = pos_d
	main_g.position = pos_g
	main_d.rotation = Vector3(-0.35 * sprint + 0.25 * l - 0.6 * arc, 0.9 * arc, 0.5 * sprint - 1.3 * arc + _retard.x * 2.0)
	main_g.rotation = Vector3(0.9 * _incante - 0.4 * l, -0.2 * _incante, -0.4 * _incante)
