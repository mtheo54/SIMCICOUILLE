class_name Mouvements
extends Resource
## Mouvements capturés transposés sur le squelette des héros (fabriqués par tools/mouvements/cuire.gd).
## Une pose est un dictionnaire os -> Quaternion, plus "bassin" -> décalage du bassin.

@export var durees := {}      # nom -> secondes
@export var poses := {}       # nom -> {os -> PackedVector4Array}, 30 images par seconde
@export var bassins := {}     # nom -> PackedVector3Array


## Pose au temps t (en boucle ou arrêtée à la fin)
func pose(nom: String, t: float, boucle := true) -> Dictionary:
	var d: float = durees[nom]
	t = fposmod(t, d) if boucle else clampf(t, 0.0, d)
	var b: PackedVector3Array = bassins[nom]
	var x := minf(t * 30.0, b.size() - 1.001)
	var i := int(x)
	var u := x - i
	var r := {"bassin": b[i].lerp(b[i + 1], u)}
	var os: Dictionary = poses[nom]
	for o in os:
		var v: Vector4 = (os[o] as PackedVector4Array)[i].lerp((os[o] as PackedVector4Array)[i + 1], u)
		r[o] = Quaternion(v.x, v.y, v.z, v.w).normalized()
	return r


## Mélange deux poses : 0 donne a, 1 donne b
static func meler(a: Dictionary, b: Dictionary, u: float) -> Dictionary:
	if u <= 0.001:
		return a
	if u >= 0.999:
		return b
	var r := {"bassin": (a.bassin as Vector3).lerp(b.bassin, u)}
	for o in a:
		if o != "bassin":
			r[o] = (a[o] as Quaternion).slerp(b[o], u)
	return r
