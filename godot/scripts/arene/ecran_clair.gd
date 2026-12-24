class_name EcranClair
extends Node
## Rend un objet presque transparent tant qu'il cache le héros : écaille plantée devant la caméra, petite faille…

const CLAIR := 0.86                      # transparence quand il gêne

var rayon := 2.0
var joueur: Node3D
var _objet: GeometryInstance3D


static func poser(objet: GeometryInstance3D, rayon_: float, joueur_: Node3D) -> void:
	var v := EcranClair.new()
	v.rayon = rayon_
	v.joueur = joueur_
	v._objet = objet
	objet.add_child(v)


func _process(dt: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null or not is_instance_valid(joueur):
		return
	var a := cam.global_position
	var ab := joueur.global_position + Vector3.UP * 1.0 - a
	var t := (_objet.global_position - a).dot(ab) / maxf(ab.length_squared(), 0.01)
	var gene := t < 1.0 + rayon * 0.4 / maxf(ab.length(), 0.1) and (_objet.global_position - a - ab * clampf(t, 0.0, 1.0)).length() < rayon
	_objet.transparency = move_toward(_objet.transparency, CLAIR if gene else 0.0, dt * 7.0)
