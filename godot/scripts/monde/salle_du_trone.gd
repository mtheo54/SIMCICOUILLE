class_name SalleDuTrone
extends Arene
## La salle du trône du palais du ciel, seule : c'est là que la galerie des boss fait affronter un prétendant (Palais, chapitre 2).

func centre() -> Vector3:
	return Vector3(9000, 2600, 6000)


func _batir() -> void:
	name = "SalleDuTrone"
	rayon = Palais.RS - 0.8
	env = Environment.new()
	Palais.ciel(env)
	Ruines.pixels = 0.12
	add_child(Palais.ecran_pixels())
	Palais.batir_salle(self, Vector3.ZERO)
	Palais.asseoir(self, Vector3.ZERO, 0, id)
	Ruines.pixels = 0.0


func _eclairer(so: DirectionalLight3D) -> void:
	Palais.eclairer(so)


func _creer_boss() -> Boss:
	return Boss.creer(id)


func _vivre(_dt: float) -> void:
	if is_instance_valid(boss):
		var b := (boss.global_position - centre()).slide(Vector3.UP)
		if b.length() > Palais.RS - 5.0:
			var p := centre() + b.normalized() * (Palais.RS - 5.0)
			boss.global_position = Vector3(p.x, boss.global_position.y, p.z)
