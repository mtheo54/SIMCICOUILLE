class_name CourseVehicules
extends Node3D
## Course de véhicules à anneaux lumineux (BB-26000, Vespa, Moto, Skate…) :
## Passe dans l'anneau doré de départ près de la place du marché pour enchaîner 10 anneaux avec boost de vitesse et chrono !

const POINTS := [
	Vector2(-18, 28), Vector2(-38, 42), Vector2(-62, 68), Vector2(-40, 102), Vector2(0, 118),
	Vector2(45, 108), Vector2(72, 74), Vector2(56, 36), Vector2(28, 18), Vector2(0, 22),
]

var monde: Monde
var active := false
var etape := 0
var chrono := 0.0
var meilleur := 0.0
var _anneau: Node3D
var _lbl: Label3D


func preparer(m: Monde) -> void:
	monde = m
	_creer_anneau()
	_placer_etape(0)


func _creer_anneau() -> void:
	if is_instance_valid(_anneau):
		_anneau.queue_free()
	_anneau = Node3D.new()
	add_child(_anneau)
	var mi := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 2.6
	tm.outer_radius = 3.1
	mi.mesh = tm
	mi.rotation.x = PI * 0.5
	mi.position.y = 3.2
	mi.material_override = Vfx.mat_lumiere(Color(1.0, 0.82, 0.18), 3.0)
	_anneau.add_child(mi)
	var faisc := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.2
	cm.bottom_radius = 0.2
	cm.height = 24.0
	faisc.mesh = cm
	faisc.position.y = 14.0
	faisc.material_override = Vfx.mat_lumiere(Color(1.0, 0.85, 0.25), 1.4)
	_anneau.add_child(faisc)
	_lbl = Label3D.new()
	_lbl.text = "COURSE DE VÉHICULES — Passe dedans !"
	_lbl.font_size = 44
	_lbl.modulate = Color(1.0, 0.9, 0.35)
	_lbl.outline_size = 10
	_lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_lbl.position.y = 6.8
	_anneau.add_child(_lbl)


func _placer_etape(i: int) -> void:
	var p2: Vector2 = POINTS[i % POINTS.size()]
	var p := Vector3(p2.x, monde.gen.hauteur(p2.x, p2.y), p2.y)
	_anneau.global_position = p
	var suiv2: Vector2 = POINTS[(i + 1) % POINTS.size()]
	var dir := (suiv2 - p2).normalized()
	_anneau.rotation.y = atan2(dir.x, dir.y)
	_lbl.text = ("ANNEAU %d / %d" % [i + 1, POINTS.size()]) if active else "COURSE DE VÉHICULES — Passe dedans !"


func _physics_process(dt: float) -> void:
	if monde == null or monde.heros == null or not is_instance_valid(monde.heros) or not is_instance_valid(_anneau):
		return
	if active:
		chrono += dt
		if chrono > 120.0:
			active = false
			etape = 0
			_placer_etape(0)
			monde.ecran.message("Course de véhicules annulée (temps écoulé).", Color(0.9, 0.6, 0.4))
			return
	var hp := monde.heros.global_position
	if hp.distance_to(_anneau.global_position + Vector3.UP * 1.5) < 4.5:
		if not active:
			active = true
			etape = 1
			chrono = 0.0
			if not monde.heros.skate.sur:
				monde.heros.skate.monter()
			monde.heros.skate.vit = maxf(monde.heros.skate.vit + 10.0, 22.0)
			Bruits.jouer(monde.heros, "sonnette", hp, 1.1, 4.0)
			monde.ecran.message("★ COURSE LANCÉE ! Traverse les %d anneaux dorés !" % POINTS.size(), Color(1.0, 0.88, 0.25))
			_placer_etape(etape)
		else:
			if monde.heros.skate.sur:
				monde.heros.skate.vit = maxf(monde.heros.skate.vit + 8.0, 24.0)
			Bruits.jouer(monde.heros, "gemme", hp, 1.0 + 0.05 * float(etape), 3.0)
			Vfx.onde(monde, hp + Vector3.UP * 1.0, Color(1.0, 0.85, 0.25), 5.0, 0.35)
			etape += 1
			if etape >= POINTS.size():
				active = false
				var t_fin := chrono
				var rec := meilleur == 0.0 or t_fin < meilleur
				if rec:
					meilleur = t_fin
				monde.combat.gagner_xp(800.0)
				Bruits.jouer(monde.heros, "victoire", hp, 1.0, 5.0)
				monde.ecran.message("★ COURSE TERMINÉE en %.1f s%s ! (+800 XP)" % [t_fin, " — NOUVEAU RECORD" if rec else ""], Color(1.0, 0.9, 0.3))
				etape = 0
				_placer_etape(0)
			else:
				_placer_etape(etape)
				monde.ecran.message("Anneau %d / %d  ·  %.1f s" % [etape, POINTS.size(), chrono], Color(1.0, 0.92, 0.45))
