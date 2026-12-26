class_name Magie
extends Node3D
## Exécute un sort fabriqué dans la Forge (voir runes.gd) : sa forme (projectile, rayon, cercle, nova, pluie,
## orbes, mur, bouclier, faille), ses éléments (impact de chacun, fusion quand il y en a deux) et ses
## modificateurs (multiplication, ampleur, puissance, célérité, écho, chaîne, gravité, durée, éclats).
## Certaines combinaisons donnent des sorts « signature » : faille, éclipse, singularité, tornades, tempête,
## cercle de lames, tapis de feu, jugement, pics de givre, soleil ardent, trou noir, fusion nucléaire…

const MASQUE := 1 | 4 | 8 | 16
const COUCHE_FAILLE := 1 << 19      # couche de rendu 20 : la faille n'est pas vue par sa propre caméra

var sorts: Sorts
var arene: Node3D
var lanceur: Node3D
var ecoute := Callable()             # prévenu de chaque impact (la tournée : rallumer un réverbère)

var _proie: Cible                    # la créature visée par le sort qui part (voir viser)

static var _bruit: NoiseTexture2D
static var _mat_glace: StandardMaterial3D


# ================================================================ entrée

func lancer(r: Dictionary, depart: Vector3, point: Vector3, collider: Object) -> void:
	_une(r, depart, point, collider, 1.0)
	var echo: int = r.m.echo
	var ici: Marque = marque(point) if echo > 0 else null
	for i in echo:
		get_tree().create_timer(0.55 * (i + 1)).timeout.connect(func():
			var d := depart
			if lanceur and lanceur.has_method("main"):
				d = lanceur.main()
			_une(r, d, ici.global_position if is_instance_valid(ici) else point, collider, pow(0.75, i + 1)))      # chaque écho est plus faible que le précédent


## La créature que le sort va suivre : celle qu'on vise, sinon la plus proche du viseur, à condition de la voir
func viser(depart: Vector3, point: Vector3, collider: Object) -> Cible:
	var c: Cible = null
	var geant := Arene.geant()
	if geant and geant.porte_h:            # sur le dos d'un dragon : le verrou de son bouclier d'abord
		c = geant.verrou_vise(depart, point)
		if c:
			return c
	if is_instance_valid(collider) and collider is Cible:
		c = collider
	if c == null or c.mort:
		c = sorts._plus_proche(point, 3.5, {})
	if c == null:
		c = sorts._pres_du_rayon(depart, point, 4.0)
	if c == null or c == lanceur:
		return null
	var q := PhysicsRayQueryParameters3D.create(depart, c.milieu(), 1)
	return c if c is Boss or get_world_3d().direct_space_state.intersect_ray(q).is_empty() else null


## Le point où tombe un sort de zone : il glisse au sol avec sa proie, et emporte ce qu'on lui confie
class Ancre extends Node:
	var p := Vector3.ZERO
	var proie: Cible
	var magie: Magie
	var vie := 15.0
	var vitesse := 8.0
	var _portes: Array = []                # [nœud, décalage]

	func cible() -> Cible:
		return proie if is_instance_valid(proie) else null

	func porter(n: Node3D) -> Node3D:
		_portes.append([n, n.global_position - p])
		return n

	func _physics_process(dt: float) -> void:
		vie -= dt
		if vie <= 0.0:
			queue_free()
			return
		if proie == null or not is_instance_valid(proie) or proie.mort:
			return
		if proie is EcailleGeant:              # un verrou de dragon file à toute allure : le sort reste dessus
			p = proie.global_position
			replacer()
			return
		if vitesse <= 0.0:
			return
		var e := proie.global_position - p
		e.y = 0.0
		if e.length() < 0.05 or e.length() > 30.0:
			return
		p = magie.sol_pres(p + e.limit_length(vitesse * dt), proie.global_position.y)
		replacer()

	func replacer() -> void:
		for x: Array in _portes:
			if is_instance_valid(x[0]):
				(x[0] as Node3D).global_position = p + (x[1] as Vector3)


## Un point retenu au lancement d'un sort : sur le dos d'un dragon, il avance (et tourne) avec lui
class Marque extends Node3D:
	var origine: Transform3D
	var vie := 20.0

	func _process(dt: float) -> void:
		vie -= dt
		if vie <= 0.0:
			queue_free()


func marque(p: Vector3) -> Marque:
	var x := Marque.new()
	add_child(x)
	x.global_position = p
	x.origine = x.global_transform
	return x


## Où est passé p depuis que cette marque a été posée
func depuis(x: Marque, p: Vector3) -> Vector3:
	return x.global_transform * (x.origine.affine_inverse() * p) if is_instance_valid(x) else p


## Sur le dos d'un dragon, tout ce que le héros a lancé avance avec l'anneau du dragon le plus proche.
## mouvement : (point) -> le déplacement de cet instant à cet endroit
func emporter(mouvement: Callable) -> void:
	var ancres: Array[Ancre] = []
	for racine: Node in [self, sorts]:
		for n in racine.get_children():
			if n is Ancre:
				ancres.append(n)
				continue
			var x := n as Node3D
			if x == null or not x.is_inside_tree():
				continue
			var g: Transform3D = mouvement.call(x.global_position)
			if x is Marque:
				x.global_transform = g * x.global_transform
				continue
			x.global_position = g * x.global_position
			if x is Orbe:
				(x as Orbe).vel = g.basis * (x as Orbe).vel
			elif x is Sorts.Projectile:
				(x as Sorts.Projectile).vitesse = g.basis * (x as Sorts.Projectile).vitesse
	for a in ancres:                         # en dernier : ce qu'elles portent les suit exactement
		if not a.cible() is EcailleGeant:
			a.p = (mouvement.call(a.p) as Transform3D) * a.p
		a.replacer()


## Le sol sous p, à la hauteur de y : jamais le balcon ou la passerelle du dessus
func sol_pres(p: Vector3, y: float) -> Vector3:
	var q := PhysicsRayQueryParameters3D.create(Vector3(p.x, y + 1.2, p.z), Vector3(p.x, y - 25.0, p.z), 1)
	var h := get_world_3d().direct_space_state.intersect_ray(q)
	return h.position if not h.is_empty() else Vector3(p.x, y, p.z)


func ancre(point: Vector3) -> Ancre:
	var a := Ancre.new()
	a.p = point
	a.proie = _proie
	a.magie = self
	add_child(a)
	return a


func _une(r: Dictionary, depart: Vector3, point: Vector3, collider: Object, k: float) -> void:
	_proie = viser(depart, point, collider)
	if _proie:
		# les sorts de zone tombent sur elle, les autres partent droit vers elle
		var zone := Combat.geste(r) in ["ciel", "sol"] and not _proie is Boss and String(r.forme) != "mur"
		point = sol_pres(_proie.global_position, _proie.global_position.y) if zone else (_proie.point_proche(depart) if _proie is Boss else _proie.milieu())
	var dir := (point - depart).normalized()
	if Delires.lancer(self, r, depart, dir, point, k):
		return
	match String(r.combo):
		"Faille":
			faille(r, point)
		"Éclipse":
			eclipse(point, r, k)
		"Singularité":
			singularite(point, r, k)
		"Soleil ardent":
			soleil(point, r, k)
		"Fusion nucléaire":
			sorts._bombe(point, float(r.puissance) * k)
		"Tornade glacée", "Tornade de feu", "Tornade":
			tornade(point, r, k)
		"Tempête", "Colère du ciel":
			tempete(point, r, k)
		"Trou noir":
			trou_noir(point, r, k)
		"Cercle de lames":
			cercle_lames(point, r, k)
		"Tapis de feu":
			tapis_feu(point, r, k)
		"Jugement":
			jugement(point, r, k)
		"Pilier de roche":
			var o := ancre(point)
			o.porter(cercle_runes(point, 2.0, Runes.ELEMENTS.terre.couleur, 0.5))
			get_tree().create_timer(0.35).timeout.connect(func(): sorts._pilier(o.p, int(r.niveau), float(r.puissance) * k))
		"Pics de givre":
			pics_givre(point, r, k)
		"Pluie de météores":
			var o := ancre(point)
			o.porter(cercle_runes(point, 6.0 * r.zone, Color(1, 0.4, 0.1), 2.5))
			sorts._meteores(point, int(r.niveau), float(r.puissance) * k, o)
		"Berceuse":
			berceuse(point, r, k)
		"Marée haute":
			maree(r, k)
		"Clair de lune":
			clair_de_lune(point, r, k)
		"Rayon écarlate":
			rayons(depart, dir, r, k, 0.55)
		_:
			_forme(r, depart, dir, point, k)


func _forme(r: Dictionary, depart: Vector3, dir: Vector3, point: Vector3, k: float) -> void:
	var n: int = r.nombre
	match String(r.forme):
		"projectile":
			var o := ancre(point)
			var ici := marque(depart)
			for i in n:
				var a := (i - (n - 1) * 0.5) * 0.14
				var d := dir.rotated(Vector3.UP, a)
				get_tree().create_timer(i * 0.06).timeout.connect(func(): projectile(depuis(ici, depart), d, r, k).but = o.cible())
		"rayon":
			rayons(depart, dir, r, k, 0.16)
		"cercle":
			var o := ancre(point)
			o.porter(cercle_runes(point, 3.2 * r.zone, r.couleur, 0.6))
			get_tree().create_timer(0.6).timeout.connect(func(): impact(o.p, r, k * 1.3))
		"nova":
			nova(r, k)
		"pluie":
			pluie(point, r, k)
		"orbes":
			orbes(depart, r, k)
		"mur":
			mur(point, dir, r, k)
		"bouclier":
			bouclier(r, k)
		_:
			projectile(depart, dir, r, k).but = _proie


# ================================================================ impacts par élément

## L'impact d'un sort : chaque élément fait son effet (le 2e à 60 %), puis les modificateurs.
func impact(pos: Vector3, r: Dictionary, k: float, petit := false, ami := true, chaine := -1) -> void:
	if ecoute.is_valid():
		ecoute.call(pos, r.elements)
	var p: float = float(r.puissance) * k
	var R: float = (1.6 if petit else 2.8) * float(r.zone)
	var deg := (8.0 if petit else 18.0) * p
	var f := (5.0 if petit else 8.5) * sqrt(p)
	var els: Array = r.elements
	var total := 0.0
	for i in els.size():
		var w := 1.0 if i == 0 else 0.6
		total += _element(String(els[i]), pos, R, f * w, deg * w, ami)
	# intensité progressive : ~0,35 au niveau 4, ~0,5 au niveau 6, ~0,9 avec des runes de puissance
	Distorsion.choc(self, pos, R, clampf(log(maxf(p, 1.0)) / log(6.0), 0.0, 0.9) * (0.45 if petit else 1.0))
	var m: Dictionary = r.m
	if m.gravite > 0:
		var g: int = m.gravite
		Vfx.onde(self, pos + Vector3.UP * 0.2, Color(0.6, 0.3, 1.0), R * 1.6, 0.4)
		sorts.puits(pos + Vector3.UP * 0.6, R * (1.5 + 0.4 * g), 2.0, 22.0 * g * sqrt(p), 0.9, null, ami)
	if m.eclats > 0 and not petit:
		eclats_projectiles(pos, r, k, 5 * m.eclats)
	if chaine < 0:
		chaine = m.chaine
	if chaine > 0:
		var c := sorts._plus_proche(pos, 9.0, {})
		if c and c.point_proche(pos).distance_to(pos) > 1.2:
			var vise := c.milieu()
			Vfx.eclair(self, pos + Vector3.UP * 0.5, vise, r.couleur, 0.06, 0.3)
			get_tree().create_timer(0.12).timeout.connect(func(): impact(c.milieu() if is_instance_valid(c) else vise, r, k * 0.8, true, ami, chaine - 1))
	if r.get("singularite", false) and not petit:
		singularite_mini(pos, r)
	if els.has("sang") and total > 0.0 and lanceur and lanceur.has_method("soigner"):
		lanceur.soigner(total * 0.25)


func _element(e: String, pos: Vector3, R: float, f: float, deg: float, ami: bool) -> float:
	var prev := Sorts.element_courant
	Sorts.element_courant = e
	var res := _element_corps(e, pos, R, f, deg, ami)
	Sorts.element_courant = prev
	return res


func _element_corps(e: String, pos: Vector3, R: float, f: float, deg: float, ami: bool) -> float:
	var col: Color = Runes.ELEMENTS[e].couleur
	match e:
		"feu":
			Vfx.boule(self, pos, col, R * 0.55, 0.35)
			Vfx.gerbe(self, pos, "boule", 40, R * 0.35, col)
			Vfx.gerbe(self, pos, "fumee", 16, R * 0.3)
			Vfx.flash(self, pos + Vector3.UP, col, 10.0, R * 4.0, 0.5)
			Vfx.onde(self, pos + Vector3.UP * 0.15, col, R * 1.3, 0.4)
			return sorts.souffle(pos, R, f, deg, false, 0.55, ami)
		"glace":
			Vfx.gerbe(self, pos, "glace", 50, R * 0.4, col)
			Vfx.flash(self, pos + Vector3.UP, col, 6.0, R * 3.0, 0.4)
			for i in 5:
				var a := randf() * TAU
				_pic(pos + Vector3(cos(a), 0, sin(a)) * randf_range(0.2, R * 0.6), randf_range(0.8, 1.6), 0.25, 2.5)
			for c in sorts.dans_sphere(pos, R):
				if c is Cible:
					(c as Cible).geler(1.6)
			return sorts.souffle(pos, R, f * 0.5, deg * 0.9, false, 0.4, ami)
		"foudre":
			Vfx.flash(self, pos + Vector3.UP, col, 12.0, R * 4.0, 0.25)
			Vfx.gerbe(self, pos, "etincelles", 50, R * 0.5, col)
			var deja := {}
			var depuis := pos + Vector3.UP * 0.4
			var tot := 0.0
			for i in 3:
				var c := sorts._plus_proche(pos, R * 2.5, deja)
				if c == null:
					break
				deja[c.get_instance_id()] = true
				var vise := c.milieu()
				Vfx.eclair(self, depuis, vise, col, 0.07, 0.3)
				Vfx.eclair(self, depuis, vise, Color(0.9, 0.97, 1.0), 0.025, 0.2)
				sorts.toucher(c, deg * 0.8, (vise - depuis).normalized() * f * 0.5 + Vector3.UP * 2.0, vise)
				tot += deg * 0.8
				depuis = vise
			return tot + sorts.souffle(pos, R * 0.6, f * 0.4, deg * 0.3, false, 0.5, ami)
		"vent":
			Vfx.onde(self, pos + Vector3.UP * 0.3, col, R * 2.2, 0.4)
			Vfx.onde(self, pos + Vector3.UP * 1.0, col, R * 1.6, 0.5)
			Vfx.gerbe(self, pos, "poussiere", 40, R * 0.6)
			return sorts.souffle(pos, R * 1.5, f * 1.8, deg * 0.4, false, 0.3, ami)
		"terre":
			Vfx.gerbe(self, pos, "poussiere", 50, R * 0.6)
			for i in 5:
				_rocher(pos + Vector3.UP * 0.4, R)
			for c in sorts.dans_sphere(pos, R):
				if c is Cible:
					(c as Cible).geler(0.8)
			return sorts.souffle(pos, R, f, deg, false, 0.7, ami)
		"lumiere":
			Vfx.flash(self, pos + Vector3.UP * 2.0, Color(1, 0.95, 0.8), 18.0, R * 5.0, 0.6)
			faisceau(pos, pos + Vector3.UP * 14.0, R * 0.45, col, 0.45, 4.0)
			Vfx.onde(self, pos + Vector3.UP * 0.15, col, R * 1.4, 0.35)
			return sorts.souffle(pos, R, f * 0.7, deg * 1.15, false, 0.8, ami)
		"vide":
			var trou := Vfx.mat_lumiere(Color(0, 0, 0))
			trou.blend_mode = BaseMaterial3D.BLEND_MODE_MIX
			var s := _sphere(pos + Vector3.UP * 0.8, R * 0.35, trou)
			var t := s.create_tween()
			t.tween_property(s, "scale", Vector3.ONE * 0.05, 0.35).set_ease(Tween.EASE_IN)
			t.tween_callback(s.queue_free)
			Vfx.onde(self, pos + Vector3.UP * 0.2, col, R * 1.5, 0.35)
			Distorsion.pince(pos + Vector3.UP * 0.8, R * 1.2, 0.25, 0.5)
			sorts.puits(pos + Vector3.UP * 0.8, R * 1.4, 2.0, 30.0, 0.38, null, ami)
			var tot := 0.0
			var ici := marque(pos)
			ici.vie = 1.0
			get_tree().create_timer(0.36).timeout.connect(func():
				pos = ici.global_position if is_instance_valid(ici) else pos
				Vfx.gerbe(self, pos + Vector3.UP * 0.8, "magie", 50, R * 0.5, col)
				var p_el := Sorts.element_courant
				Sorts.element_courant = "vide"
				sorts.souffle(pos, R, f * 0.8, deg * 0.5, false, 0.6, ami)
				Sorts.element_courant = p_el)
			return tot + deg * 0.5
		"arcane":
			eclats_visuels(pos + Vector3.UP * 0.8, col, 14, R * 2.2)
			Vfx.gerbe(self, pos, "magie", 50, R * 0.5, col)
			Vfx.flash(self, pos + Vector3.UP, col, 8.0, R * 3.0, 0.4)
			return sorts.souffle(pos, R, f * 0.9, deg, false, 0.5, ami)
		"sang":
			etoile(pos + Vector3.UP, col, R * 1.4)
			Vfx.gerbe(self, pos, "magie", 40, R * 0.5, col)
			Vfx.onde(self, pos + Vector3.UP * 0.15, col, R * 1.3, 0.35)
			return sorts.souffle(pos, R, f * 0.8, deg, false, 0.5, ami)
		"lune":
			Vfx.flash(self, pos + Vector3.UP, col, 6.0, R * 3.5, 0.6)
			Vfx.onde(self, pos + Vector3.UP * 0.2, col, R * 1.5, 0.6)
			Vfx.gerbe(self, pos + Vector3.UP * 0.5, "magie", 30, R * 0.4, col)
			for i in 4:
				_petale(pos + Vector3.UP * 0.8, col, R)
			var tot := sorts.souffle(pos, R, f * 0.35, deg * 0.85, false, 0.3, ami)
			endormir(pos, R * 1.15, 0.55)
			return tot
	return 0.0


# ================================================================ la lune : endormir

## Tout ce qui respire dans la zone s'assoupit (une dose de 1 : il dort)
func endormir(pos: Vector3, rayon: float, dose: float) -> void:
	for c in sorts.dans_sphere(pos, rayon):
		if c is Cible and c != lanceur:
			(c as Cible).endormir(dose)


static var _m_croissant: ArrayMesh


## Un croissant plat à deux faces, creux vers +X, de rayon 1
static func croissant() -> ArrayMesh:
	if _m_croissant:
		return _m_croissant
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 26
	for e in [0.1, -0.1]:
		for i in n:
			var q := []
			for j in 2:
				var u := float(i + j) / n
				var a := PI + (u - 0.5) * 4.3
				var w := 0.5 * pow(maxf(sin(u * PI), 0.0), 0.8)
				var d := Vector3(cos(a), sin(a), 0.0)
				q.append([d, d * (1.0 - w * 0.5) + Vector3(0, 0, e), d * (1.0 - w)])
			for v in [q[0][0], q[1][0], q[1][1], q[0][0], q[1][1], q[0][1], q[0][1], q[1][1], q[1][2], q[0][1], q[1][2], q[0][2]]:
				st.add_vertex(v)
	_m_croissant = st.commit()
	return _m_croissant


func _lame_lune(col: Color, taille: float, parent: Node3D) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = croissant()
	var ma := Vfx.mat_lumiere(Color(col.r * 1.12, col.g * 1.1, col.b * 1.05))
	ma.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.material_override = ma
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.scale = Vector3.ONE * taille
	parent.add_child(m)
	return m


## Petit croissant qui retombe en tournant, comme une plume
func _petale(pos: Vector3, col: Color, R: float) -> void:
	var m := _lame_lune(col, randf_range(0.12, 0.26), self)
	m.global_position = pos
	m.rotation = Vector3(randf(), randf(), randf()) * TAU
	var va := pos + Vector3(randf_range(-1, 1), randf_range(0.3, 1.0), randf_range(-1, 1)) * R * 0.8
	var t := m.create_tween()
	t.tween_property(m, "global_position", va, 0.3).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	t.tween_property(m, "global_position", va + Vector3(randf_range(-0.5, 0.5), -1.2, randf_range(-0.5, 0.5)), 0.9)
	t.parallel().tween_property(m, "scale", Vector3.ONE * 0.01, 0.9)
	t.tween_callback(m.queue_free)
	m.create_tween().tween_property(m, "rotation", m.rotation + Vector3(2, 5, 1), 1.2)


## Berceuse : un rond de clair de lune où tout s'endort
func berceuse(point: Vector3, r: Dictionary, k: float) -> void:
	var R := 5.0 * float(r.zone)
	var duree := 2.4 * float(r.duree)
	var col: Color = r.couleur
	var o := ancre(point)
	o.porter(cercle_runes(point, R, col, duree))
	o.porter(faisceau(point + Vector3.UP * 22.0, point, R * 0.8, col.darkened(0.3), duree, 0.14))
	var grand := _lame_lune(col, R * 0.42, self)
	grand.global_position = point + Vector3.UP * 7.0
	o.porter(grand)
	grand.create_tween().tween_property(grand, "rotation:y", TAU * 1.5, duree)
	var n := int(duree / 0.6)
	for i in n:
		get_tree().create_timer(0.35 + i * 0.6).timeout.connect(func():
			Vfx.onde(self, o.p + Vector3.UP * 0.2, col, R, 0.9)
			for j in 3:
				_petale(o.p + Vector3(randf_range(-1, 1) * R * 0.6, 2.5, randf_range(-1, 1) * R * 0.6), col, 1.5)
			endormir(o.p, R, 0.45))
	get_tree().create_timer(duree).timeout.connect(func():
		grand.create_tween().tween_property(grand, "scale", Vector3.ONE * 0.01, 0.4)
		get_tree().create_timer(0.45).timeout.connect(grand.queue_free)
		var e := r.duplicate(true)
		e.zone = float(r.zone) * 1.5
		impact(o.p, e, k * 1.4))


## Marée haute : une vague pâle part du lanceur, emporte et assoupit
func maree(r: Dictionary, k: float) -> void:
	var c: Vector3 = lanceur.global_position + Vector3.UP * 0.3
	var R := 9.0 * float(r.zone)
	var p: float = float(r.puissance) * k
	var col: Color = r.couleur
	Vfx.onde(self, c, col, R, 0.75)
	Vfx.onde(self, c + Vector3.UP * 0.7, Runes.ELEMENTS.glace.couleur, R * 0.92, 0.8)
	Vfx.onde(self, c + Vector3.UP * 1.4, col, R * 0.8, 0.85)
	var deja := {}
	for i in 8:
		get_tree().create_timer(i * 0.09).timeout.connect(func():
			var ici := R * (i + 1) / 8.0
			for j in 7:
				var a := j * TAU / 7.0 + i
				Vfx.gerbe(self, sorts.sol(c + Vector3(cos(a), 0, sin(a)) * ici) + Vector3.UP * 0.3, "glace", 7, 0.8, col)
			for x in sorts.dans_sphere(c, ici):
				if x is Cible and x != lanceur and not deja.has(x.get_instance_id()):
					deja[x.get_instance_id()] = true
					var ci := x as Cible
					sorts.toucher(ci, 20.0 * p, ((ci.global_position - c).slide(Vector3.UP).normalized() + Vector3.UP * 0.4) * 9.0 * sqrt(p), ci.point_proche(c))
					if is_instance_valid(ci) and not ci.mort:
						ci.endormir(0.7))


## Clair de lune (Légende) : un croissant grand comme une maison se lève au-dessus du champ, tout s'endort, puis il se couche dessus
func clair_de_lune(point: Vector3, r: Dictionary, k: float) -> void:
	var R := 8.0 * float(r.zone)
	var col: Color = r.couleur
	if arene:
		arene.assombrir(0.12, 0.4, 3.4)
	var o := ancre(point)
	o.vitesse = 5.0
	o.porter(cercle_runes(point, R, col, 4.2))
	var scene := Node3D.new()
	add_child(scene)
	scene.global_position = point
	o.porter(scene)
	var m := _lame_lune(col, R * 0.75, scene)
	var haut := point + Vector3.UP * (R * 0.75 + 3.0)
	m.global_position = point + Vector3.UP * 0.5
	var cam := get_viewport().get_camera_3d()
	if cam:
		var d := (cam.global_position - point).slide(Vector3.UP)
		m.rotation.y = atan2(d.x, d.z)
	var l := OmniLight3D.new()
	l.light_color = col
	l.omni_range = R * 4.0
	l.light_energy = 5.0
	scene.add_child(l)
	l.global_position = haut
	m.scale = Vector3.ONE * 0.1
	var t := m.create_tween()
	t.tween_property(m, "position", haut - point, 0.9).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(m, "scale", Vector3.ONE * R * 0.75, 0.9).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(m, "rotation:z", 0.35, 1.7)
	t.tween_property(m, "position", Vector3.ZERO, 0.3).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_CUBIC)
	for i in 4:
		get_tree().create_timer(0.8 + i * 0.45).timeout.connect(func():
			faisceau(o.p + haut - point, sorts.sol(o.p + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * R * 0.6), R * 0.09, col.darkened(0.25), 0.5, 0.5)
			endormir(o.p, R * 1.3, 0.5))
	get_tree().create_timer(2.9).timeout.connect(func():
		scene.queue_free()
		point = o.p
		var e := r.duplicate(true)
		e.zone = float(r.zone) * 2.2
		impact(point, e, k * 2.2)
		faisceau(point, point + Vector3.UP * 60.0, R * 0.4, col, 0.9, 2.5)
		Vfx.onde(self, point + Vector3.UP * 0.4, col, R * 2.2, 0.9)
		if arene:
			arene.impact(point, 2)
			arene.secousse(1.1, point))


# ================================================================ formes

func projectile(depart: Vector3, dir: Vector3, r: Dictionary, k: float, taille := 1.0) -> Sorts.Projectile:
	var col: Color = r.couleur
	var p := Sorts.Projectile.new()
	p.vitesse = dir * 38.0 * float(r.vitesse)
	if lanceur is CollisionObject3D:
		p.exclu = [(lanceur as CollisionObject3D).get_rid()]
	# le croissant ricoche : il lui faut toujours une seconde proie
	var bond := maxi(int(r.m.chaine), 1) if String(r.element) == "lune" else -1
	p.sur_impact = func(pos: Vector3): impact(pos, r, k, false, true, bond)
	var rayon := 0.28 * sqrt(float(r.zone)) * taille
	var feu := String(r.element) == "feu"
	if feu:
		rayon *= 1.0 + 1.5 * float(r.get("masse", 0.0))      # chargée, la boule de feu part aussi grosse qu'elle l'était en main
	var m := _sphere(Vector3.ZERO, rayon, Vfx.mat_lumiere(Color(col.r * 3.0, col.g * 3.0, col.b * 3.0)), p)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if String(r.element) == "lune":
		m.visible = false
		var lame := _lame_lune(col, rayon * 2.6, p)
		lame.rotation.x = PI * 0.5
		var tour := lame.create_tween().set_loops()
		tour.tween_property(lame, "rotation:y", TAU, 0.22).from(0.0)
	var l := OmniLight3D.new()
	l.light_color = col
	l.light_energy = 2.5
	l.omni_range = 5.0
	p.add_child(l)
	add_child(p)
	p.global_position = depart
	if feu:
		# le feu laisse derrière lui des langues, de la fumée et des braises
		var f := Vfx.F.brasier(p, rayon * 3.4, col, true, true, false, rayon * 0.5)
		f.amount = 34
		f.lifetime = 0.7
	else:
		trainee(p, col, rayon * 2.0)
	var masse: float = r.get("masse", 0.0)
	if masse > 0.05:
		# sort chargé : il a de la masse, l'espace se courbe autour, et au-delà il aspire ce qu'il frôle
		Distorsion.lentille(depart, rayon * (3.0 + 3.0 * masse), rayon * (0.5 + 0.9 * masse), 6.0, p, 0.05)
		if masse > 0.4:
			sorts.puits(depart, 2.0 + 2.5 * masse, 1.0, 8.0 + 10.0 * masse, 6.0, p)
		l.light_energy = 2.5 + 3.0 * masse
		l.omni_range = 5.0 + 4.0 * masse
	return p


## Traînée de particules derrière un objet qui bouge
func trainee(parent: Node3D, col: Color, taille: float, nombre := 50, vie := 0.4) -> GPUParticles3D:
	var g := GPUParticles3D.new()
	var pm := ParticleProcessMaterial.new()
	pm.spread = 180.0
	pm.initial_velocity_min = 0.0
	pm.initial_velocity_max = 0.6
	pm.gravity = Vector3.ZERO
	pm.scale_min = 0.6
	pm.scale_max = 1.0
	var gr := Gradient.new()
	gr.set_color(0, Color(col.r * 3.0, col.g * 3.0, col.b * 3.0, 1.0))
	gr.set_color(1, Color(col.r, col.g, col.b, 0.0))
	var gt := GradientTexture1D.new()
	gt.gradient = gr
	pm.color_ramp = gt
	var c := Curve.new()
	c.add_point(Vector2(0, 1))
	c.add_point(Vector2(1, 0.1))
	var ct := CurveTexture.new()
	ct.curve = c
	pm.scale_curve = ct
	var q := QuadMesh.new()
	q.size = Vector2.ONE * taille
	q.material = Vfx.mat_particule(true)
	g.process_material = pm
	g.draw_pass_1 = q
	g.amount = nombre
	g.lifetime = vie
	g.local_coords = false
	g.visibility_aabb = AABB(Vector3.ONE * -30.0, Vector3.ONE * 60.0)
	parent.add_child(g)
	return g


func rayons(depart: Vector3, dir: Vector3, r: Dictionary, k: float, largeur: float) -> void:
	var n: int = r.nombre
	var ici := marque(depart)
	for i in n:
		var d := dir.rotated(Vector3.UP, (i - (n - 1) * 0.5) * 0.18)
		get_tree().create_timer(i * 0.08).timeout.connect(func(): _rayon(depuis(ici, depart), ici.global_basis * d if is_instance_valid(ici) else d, r, k, largeur))


func _rayon(depart: Vector3, d: Vector3, r: Dictionary, k: float, largeur: float) -> void:
	var col: Color = r.couleur
	var fin := depart + d * 45.0 * Arene.porte_loin()
	var q := PhysicsRayQueryParameters3D.create(depart, fin, 1 | 16)
	var h := get_world_3d().direct_space_state.intersect_ray(q)
	if not h.is_empty():
		fin = h.position
	var w := largeur * sqrt(float(r.zone))
	var duree := 0.5 if largeur < 0.3 else 1.1
	faisceau(depart, fin, w, col, duree, 3.0 if largeur < 0.3 else 4.5)
	Vfx.flash(self, depart, col, 6.0, 8.0, 0.3)
	var p: float = float(r.puissance) * k
	var ticks := 1 if largeur < 0.3 else 4
	for t in ticks:
		get_tree().create_timer(t * 0.22).timeout.connect(func():
			for c in le_long(depart, fin, w + 0.7):
				var pousse := (d + Vector3.UP * 0.35).normalized() * (4.0 + 2.0 * sqrt(p))
				if c is Cible:
					sorts.toucher(c, 16.0 * p / ticks * (1.5 if ticks > 1 else 1.0), pousse, c.global_position)
				elif c is RigidBody3D:
					(c as RigidBody3D).apply_central_impulse(pousse * (c as RigidBody3D).mass))
	var ici := marque(fin)
	ici.vie = 1.0
	get_tree().create_timer(0.05).timeout.connect(func(): impact(ici.global_position if is_instance_valid(ici) else fin, r, k, largeur < 0.3))
	if arene:
		arene.secousse(0.15 if largeur < 0.3 else 0.5, depart)


## Tout ce qui est près d'un segment (personnages et objets), sans doublons
func le_long(a: Vector3, b: Vector3, largeur: float) -> Array:
	var vus := {}
	var res := []
	var l := a.distance_to(b)
	var n := maxi(int(l / maxf(largeur, 0.5)), 1)
	for i in n + 1:
		var p := a.lerp(b, float(i) / n)
		for c in sorts.dans_sphere(p, largeur):
			if c == lanceur or vus.has(c.get_instance_id()):
				continue
			vus[c.get_instance_id()] = true
			res.append(c)
	return res


## Cylindre lumineux de a à b (rayon shader), qui s'allume puis s'éteint
func faisceau(a: Vector3, b: Vector3, rayon: float, col: Color, duree: float, intensite := 3.0) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 1.0
	c.bottom_radius = 1.0
	c.height = 1.0
	c.radial_segments = 16
	c.rings = 1
	m.mesh = c
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/rayon.gdshader")
	mat.set_shader_parameter("couleur", col)
	mat.set_shader_parameter("intensite", intensite)
	mat.set_shader_parameter("force", 0.0)
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	_aligner(m, a, b, rayon)
	var tw := m.create_tween()
	tw.tween_method(func(v: float): mat.set_shader_parameter("force", v), 0.0, 1.0, minf(0.08, duree * 0.2))
	tw.tween_interval(duree * 0.6)
	tw.tween_method(func(v: float): mat.set_shader_parameter("force", v), 1.0, 0.0, duree * 0.3)
	tw.tween_callback(m.queue_free)
	return m


func _aligner(m: Node3D, a: Vector3, b: Vector3, rayon: float) -> void:
	var d := b - a
	var l := maxf(d.length(), 0.01)
	var bas := Basis()
	var u := d / l
	if absf(u.dot(Vector3.UP)) < 0.999:
		bas = Basis(Quaternion(Vector3.UP, u))
	elif u.y < 0.0:
		bas = Basis(Vector3.RIGHT, PI)
	m.global_transform = Transform3D(bas * Basis.from_scale(Vector3(rayon, l, rayon)), (a + b) * 0.5)


func nova(r: Dictionary, k: float) -> void:
	var c := lanceur.global_position + Vector3.UP * 0.2
	var col: Color = r.couleur
	var R := 4.0 * float(r.zone)
	Vfx.onde(self, c, col, R * 1.4, 0.35)
	Vfx.onde(self, c + Vector3.UP * 0.8, col, R, 0.3)
	eclats_visuels(c + Vector3.UP * 0.8, col, 20 + 8 * int(r.m.eclats), R * 1.3, true)
	if r.combo == "Cristaux":
		for i in 16:
			var a := i * TAU / 16.0
			var pos := c + Vector3(cos(a), 0, sin(a)) * randf_range(1.2, R * 0.9)
			_pic(pos, randf_range(1.2, 2.6), 0.3, 3.0, Vector3(cos(a), 1.2, sin(a)).normalized())
	impact(c, r, k * 1.2, false, true)
	var p: float = float(r.puissance) * k
	sorts.souffle(c, R, 9.0 * sqrt(p), 10.0 * p, false, 0.45, true)


func pluie(point: Vector3, r: Dictionary, k: float) -> void:
	var n: int = 4 + 3 * int(r.nombre)
	var R := 5.0 * float(r.zone)
	var o := ancre(point)
	o.porter(cercle_runes(point, R, r.couleur, 1.5 + 0.2 * n))
	for i in n:
		get_tree().create_timer(0.3 + i * 0.12 + randf() * 0.08).timeout.connect(func():
			var cible := o.p + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * R * (0.8 if i % 2 else 0.1)
			var haut := cible + Vector3(randf_range(-3, 3), 26.0, randf_range(-3, 3))
			var pr := projectile(haut, (cible - haut).normalized(), r, k * 0.7, 1.3)
			pr.vitesse = (cible - haut).normalized() * 34.0
			if i % 2 == 0:
				pr.but = o.cible())


# ---------------------------------------------------------------- orbes chercheurs

class Orbe extends Node3D:
	var magie: Magie
	var r: Dictionary
	var k := 1.0
	var vel := Vector3.ZERO
	var cible: Cible
	var vie := 5.0
	var vitesse := 15.0
	var exclu: Array[RID] = []
	var _t := 0.0

	func _physics_process(dt: float) -> void:
		_t += dt
		vie -= dt
		if cible == null or not is_instance_valid(cible) or cible.mort:
			cible = magie.sorts._plus_proche(global_position, 30.0, {})
		if cible and _t > 0.25:
			var vise := cible.milieu()
			var voulu := (vise - global_position).normalized() * vitesse
			vel = vel.lerp(voulu, minf(dt * (2.5 + _t * 2.0), 1.0))
		var a := global_position
		var b := a + vel * dt
		var q := PhysicsRayQueryParameters3D.create(a, b, Magie.MASQUE, exclu)
		var h := get_world_3d().direct_space_state.intersect_ray(q)
		if not h.is_empty() or vie <= 0.0:
			magie.impact(h.position if not h.is_empty() else b, r, k, true)
			queue_free()
			return
		global_position = b


func orbes(depart: Vector3, r: Dictionary, k: float) -> void:
	var n: int = 2 + int(r.nombre)
	var col: Color = r.couleur
	var avant := Vector3(sin(lanceur.human.rotation.y), 0, cos(lanceur.human.rotation.y)) if lanceur and lanceur.get("human") else Vector3.FORWARD
	for i in n:
		get_tree().create_timer(i * 0.09).timeout.connect(func():
			var o := Orbe.new()
			o.magie = self
			o.r = r
			o.k = k * 2.0
			o.vitesse = 15.0 * float(r.vitesse)
			var cote := Vector3.UP.cross(avant).normalized() * (1.0 if i % 2 == 0 else -1.0)
			o.vel = (avant * 4.0 + cote * randf_range(5.0, 9.0) + Vector3.UP * randf_range(3.0, 6.0))
			if lanceur is CollisionObject3D:
				o.exclu = [(lanceur as CollisionObject3D).get_rid()]
			_sphere(Vector3.ZERO, 0.16, Vfx.mat_lumiere(Color(col.r * 4.0, col.g * 4.0, col.b * 4.0)), o)
			var l := OmniLight3D.new()
			l.light_color = col
			l.light_energy = 1.6
			l.omni_range = 3.5
			o.add_child(l)
			add_child(o)
			o.global_position = depart
			trainee(o, col, 0.22, 70, 0.55)
			Vfx.gerbe(self, depart, "magie", 10, 0.5, col))


# ---------------------------------------------------------------- mur

func mur(point: Vector3, dir: Vector3, r: Dictionary, k: float) -> void:
	var d := Vector3(dir.x, 0, dir.z).normalized()
	if d == Vector3.ZERO:
		d = Vector3.FORWARD                    # visé droit vers le haut ou le bas
	var cote := Vector3.UP.cross(d).normalized()
	var centre := point
	if lanceur and centre.distance_to(lanceur.global_position) > 10.0:
		centre = lanceur.global_position + d * 6.0
	centre = sorts.sol(centre)
	var L := 6.0 * float(r.zone)
	var duree := 6.0 * float(r.duree)
	var e: String = r.element
	var col: Color = r.couleur
	var p: float = float(r.puissance) * k
	if e == "feu":
		var n := Node3D.new()
		add_child(n)
		n.global_position = centre
		n.basis = Basis.looking_at(d if d.length_squared() > 0.001 else Vector3.FORWARD, Vector3.UP)
		var g := _flammes(n, Vector3(L * 0.5, 0.05, 0.35), int(120 * L / 6.0), 2.2)
		Distorsion.chaleur(n, Vector3(0, 1.4, 0), L, 3.2, 0.0, 0.012)
		var lum := OmniLight3D.new()
		lum.light_color = col
		lum.light_energy = 5.0
		lum.omni_range = L
		lum.position.y = 1.5
		n.add_child(lum)
		_brulure(n, centre, duree, L * 0.5, 0.7, p, Vector3(L * 0.5, 2.0, 0.8), Basis.looking_at(d, Vector3.UP))
		get_tree().create_timer(duree).timeout.connect(func():
			if not is_instance_valid(n):
				return
			g.emitting = false
			var t := n.create_tween()
			t.tween_property(lum, "light_energy", 0.0, 1.0)
			t.tween_callback(n.queue_free))
		return
	# murs solides : blocs de glace, de roche, ou d'énergie (selon l'élément)
	var nb := int(L / 1.2)
	for i in nb:
		var pos := centre + cote * (i - (nb - 1) * 0.5) * 1.2
		var corps := AnimatableBody3D.new()
		corps.sync_to_physics = true
		var forme := CollisionShape3D.new()
		var b := BoxShape3D.new()
		var h := randf_range(2.2, 2.8)
		b.size = Vector3(1.15, h, 0.9)
		forme.shape = b
		forme.position.y = h * 0.5
		corps.add_child(forme)
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = b.size
		mi.mesh = bm
		mi.position.y = h * 0.5
		if e == "glace":
			mi.material_override = _glace()
		elif e == "terre":
			mi.material_override = Objets.mat_tex("concrete", Color(0.7, 0.6, 0.5), 0.6)
		else:
			var sm := ShaderMaterial.new()
			sm.shader = load("res://shaders/bouclier.gdshader")
			sm.set_shader_parameter("couleur", col)
			mi.material_override = sm
		corps.add_child(mi)
		add_child(corps)
		corps.global_transform = Transform3D(Basis.looking_at(d, Vector3.UP), pos - Vector3.UP * (h + 0.1))
		var t := corps.create_tween()
		t.tween_interval(i * 0.04)
		t.tween_property(corps, "global_position", pos, 0.18).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
		t.tween_interval(duree)
		t.tween_property(corps, "global_position", pos - Vector3.UP * (h + 0.1), 0.8).set_ease(Tween.EASE_IN)
		t.tween_callback(corps.queue_free)
		for c in sorts.dans_sphere(pos + Vector3.UP, 1.0):
			if c is Cible:
				sorts.toucher(c, 8.0 * p, Vector3.UP * 7.0, pos)
			elif c is RigidBody3D:
				(c as RigidBody3D).apply_central_impulse(Vector3.UP * 7.0 * (c as RigidBody3D).mass)
	Vfx.gerbe(self, centre, "glace" if e == "glace" else "poussiere", 50, L * 0.3, col)


# ---------------------------------------------------------------- bouclier

func bouclier(r: Dictionary, k: float) -> void:
	if lanceur == null:
		return
	var col: Color = r.couleur
	var m := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 1.0
	s.height = 2.0
	s.radial_segments = 48
	s.rings = 24
	m.mesh = s
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/bouclier.gdshader")
	mat.set_shader_parameter("couleur", col)
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.position.y = 1.0
	lanceur.add_child(m)
	m.scale = Vector3.ONE * 0.1
	var tw := m.create_tween()
	tw.tween_property(m, "scale", Vector3.ONE * 1.45, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var duree := 6.0 * float(r.duree)
	if lanceur.has_method("proteger"):
		lanceur.proteger(45.0 * float(r.puissance) * k, duree, mat)
	Vfx.onde(self, lanceur.global_position + Vector3.UP * 0.2, col, 5.0, 0.4)
	Distorsion.anneau_sol(self, lanceur.global_position, 4.0, 0.5, 0.04)
	sorts.souffle(lanceur.global_position, 3.5, 8.0, 5.0, false, 0.4, true)
	get_tree().create_timer(duree).timeout.connect(func():
		if is_instance_valid(m):
			var t := m.create_tween()
			t.tween_property(m, "scale", Vector3.ONE * 0.05, 0.25)
			t.tween_callback(m.queue_free))


# ================================================================ effets signature

## Cercle de runes au sol (ou en l'air), qui se dessine, tourne, puis s'efface après « duree »
func cercle_runes(pos: Vector3, rayon: float, col: Color, duree: float, hauteur := 0.06, intensite := 2.5) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(2, 2)
	m.mesh = pm
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/runes_cercle.gdshader")
	mat.set_shader_parameter("couleur", col)
	mat.set_shader_parameter("intensite", intensite)
	mat.set_shader_parameter("apparition", 0.0)
	mat.set_shader_parameter("graine", randf() * 50.0)
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	if hauteur > 0.0 and hauteur < 0.2:
		# posé au sol : il suit la pente et passe au-dessus des mottes
		var n := sorts.normale(pos)
		m.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, n)), pos + n * (hauteur + sorts.releve))
	else:
		m.global_position = pos + Vector3.UP * hauteur
	m.scale = Vector3.ONE * rayon
	var tw := m.create_tween()
	tw.tween_method(func(v: float): mat.set_shader_parameter("apparition", v), 0.0, 1.0, minf(0.45, duree * 0.4))
	tw.tween_interval(maxf(duree - 0.45, 0.05))
	tw.tween_method(func(v: float): mat.set_shader_parameter("intensite", v), intensite, 0.0, 0.4)
	tw.tween_callback(m.queue_free)
	return m


# ---------------------------------------------------------------- faille

func faille(r: Dictionary, point: Vector3) -> void:
	if lanceur == null:
		return
	var j: Node3D = lanceur
	var avant := point - j.global_position
	avant.y = 0.0
	if avant.length() < 0.5:
		avant = Vector3(sin(j.human.rotation.y), 0, cos(j.human.rotation.y))
	var dist := avant.length()
	avant = avant.normalized()
	if dist < 6.0:
		point = j.global_position + avant * 8.0
	point = sorts.sol(point)
	var base := Basis.looking_at(avant, Vector3.UP)
	var entree := Transform3D(base, sorts.sol(j.global_position + avant * 2.4))
	var sortie := Transform3D(base, point)
	var col: Color = r.couleur.lerp(Color(0.7, 0.9, 1.0), 0.5)
	var duree := 7.0 * float(r.duree)
	var vp := get_viewport()
	# la vue de l'autre côté : une 2e caméra qui suit la caméra principale, décalée de l'entrée vers la sortie
	# en 2.5D, la faille est une fenêtre : elle montre l'arrivée vue à hauteur d'homme (plus lisible vu d'en haut) ;
	# à la 3e personne, c'est un vrai portail qui suit le regard
	var fenetre: bool = j.get("iso") == true
	var sv := SubViewport.new()
	sv.size = Vector2i(400, 620) if fenetre else Vector2i(vp.get_visible_rect().size * 0.5)
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var cam2 := Camera3D.new()
	cam2.cull_mask = 0xFFFFF & ~COUCHE_FAILLE
	sv.add_child(cam2)
	var racine := Node3D.new()
	add_child(racine)
	racine.add_child(sv)
	cam2.current = true
	var m := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(3.4, 5.2)
	m.mesh = q
	m.layers = COUCHE_FAILLE
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/faille.gdshader")
	mat.set_shader_parameter("vue", sv.get_texture())
	mat.set_shader_parameter("bord_couleur", col)
	mat.set_shader_parameter("graine", randf() * 10.0)
	mat.set_shader_parameter("ouverture", 0.0)
	mat.set_shader_parameter("fenetre", fenetre)
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	racine.add_child(m)
	racine.global_transform = entree
	m.position.y = 2.6
	var lum := OmniLight3D.new()
	lum.light_color = col
	lum.light_energy = 3.0
	lum.omni_range = 7.0
	lum.position.y = 2.0
	racine.add_child(lum)
	# suivi de la caméra principale
	var suivi := func():
		var c := vp.get_camera_3d()
		if fenetre and is_instance_valid(cam2):
			var oeil := sortie.origin - avant * 3.0 + Vector3.UP * 1.9
			cam2.global_transform = Transform3D(Basis.looking_at(sortie.origin + avant * 12.0 + Vector3.UP * 1.2 - oeil, Vector3.UP), oeil)
			cam2.fov = 62.0
			return
		if c and is_instance_valid(cam2):
			cam2.global_transform = sortie * entree.affine_inverse() * c.global_transform
			cam2.fov = c.fov
			cam2.near = 0.1
			cam2.far = c.far
	var proc := Timer.new()
	proc.wait_time = 0.016
	proc.autostart = true
	racine.add_child(proc)
	proc.timeout.connect(suivi)
	suivi.call()
	Distorsion.pince(entree.origin + Vector3.UP * 2.4, 2.6, -0.22, 0.9)
	# ouverture : une ligne d'éclair, puis la déchirure s'écarte
	Vfx.eclair(self, entree.origin + Vector3.UP * 4.4, entree.origin, col, 0.05, 0.35)
	var tw := racine.create_tween()
	tw.tween_method(func(v: float): mat.set_shader_parameter("ouverture", v), 0.0, 1.0, 0.7).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	for i in 6:
		get_tree().create_timer(0.1 * i).timeout.connect(func():
			if is_instance_valid(racine):
				var y := randf_range(0.5, 4.0)
				var a := entree * Vector3(randf_range(-0.6, 0.6), y, 0)
				Vfx.eclair(self, a, a + Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * 0.9, col, 0.02, 0.15))
	# passage : on ressort à la visée, dans la même direction
	var zone := Area3D.new()
	zone.collision_layer = 0
	zone.collision_mask = 2 | 4 | 16
	var zf := CollisionShape3D.new()
	var zb := BoxShape3D.new()
	zb.size = Vector3(1.8, 3.6, 0.5)
	zf.shape = zb
	zf.position.y = 1.8
	zone.add_child(zf)
	racine.add_child(zone)
	var deja := {}
	zone.body_entered.connect(func(b: Node3D):
		if deja.has(b.get_instance_id()) or not b is PhysicsBody3D:
			return
		deja[b.get_instance_id()] = true
		var x := sortie * entree.affine_inverse() * b.global_transform
		Vfx.gerbe(self, b.global_position + Vector3.UP, "magie", 40, 1.0, col)
		b.global_position = x.origin + avant * 0.6
		Vfx.gerbe(self, b.global_position + Vector3.UP, "magie", 60, 1.2, col)
		Vfx.flash(self, b.global_position + Vector3.UP, col, 8.0, 8.0, 0.4)
		cercle_runes(b.global_position, 1.6, col, 0.9)
		if b == lanceur:
			Distorsion.onde(b.global_position + Vector3.UP, 4.0, 0.7, 0.45)
			Distorsion.anneau_sol(self, b.global_position, 3.0, 0.5, 0.05)
			if arene:
				arene.secousse(0.2))
	get_tree().create_timer(duree).timeout.connect(func():
		if not is_instance_valid(racine):
			return
		var t := racine.create_tween()
		t.tween_method(func(v: float): mat.set_shader_parameter("ouverture", v), 1.0, 0.0, 0.4).set_ease(Tween.EASE_IN)
		t.tween_callback(racine.queue_free))


# ---------------------------------------------------------------- éclipse

func eclipse(point: Vector3, r: Dictionary, k: float) -> void:
	var p: float = float(r.puissance) * k
	var R := 2.2 * float(r.zone)
	var haut := 11.0 + R
	if lanceur and lanceur.iso:
		haut = 4.8 + R * 0.5
		lanceur.cinematique(-0.42, 4.2)
	var centre := point + Vector3.UP * haut
	var jalon := marque(point)
	var racine := Node3D.new()
	add_child(racine)
	racine.global_position = centre
	var o := ancre(point)
	var noir := StandardMaterial3D.new()
	noir.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	noir.albedo_color = Color(0.0, 0.0, 0.0)
	var astre := _sphere(Vector3.ZERO, 1.0, noir, racine)
	var couronne := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(2, 2)
	couronne.mesh = q
	var cm := ShaderMaterial.new()
	cm.shader = load("res://shaders/couronne.gdshader")
	cm.set_shader_parameter("intensite", 0.0)
	couronne.material_override = cm
	couronne.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	racine.add_child(couronne)
	racine.scale = Vector3.ONE * 0.05
	Distorsion.lentille(centre, R * 3.2, R * 0.95, 3.4, racine, 1.2, true)
	var tw := racine.create_tween().set_parallel(true)
	tw.tween_property(racine, "scale", Vector3.ONE * R, 1.2).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_method(func(v: float): cm.set_shader_parameter("intensite", v), 0.0, 1.5, 1.2)
	couronne.scale = Vector3.ONE * 3.0
	cercle_runes(point, R * 2.6, Color(0.75, 0.55, 1.0), 3.4, 0.06, 2.0)
	cercle_runes(centre - Vector3.UP * (R + 0.3), R * 1.6, Color(1.0, 0.85, 0.6), 3.2, 0.0, 1.6)
	# le monde s'assombrit
	if arene:
		arene.assombrir(0.12, 1.2, 3.6)
	# un trait de lumière tombe sous l'astre
	get_tree().create_timer(0.8).timeout.connect(func(): faisceau(depuis(jalon, centre) - Vector3.UP * R, o.p, 0.18, Color(1, 0.95, 0.85), 1.8, 3.0))
	# la gravité attire tout sous l'éclipse
	# la gravité de l'astre : faible au bord, exponentielle en approchant du point sous l'éclipse
	get_tree().create_timer(0.5).timeout.connect(func(): sorts.puits(o.p + Vector3.UP * 1.5, 10.0 * float(r.zone), 1.5, 35.0, 2.4))
	# puis l'astre s'embrase et tombe
	get_tree().create_timer(2.9).timeout.connect(func():
		noir.albedo_color = Color(0.25, 0.05, 0.0)
		var t := racine.create_tween()
		t.tween_method(func(v: float): cm.set_shader_parameter("intensite", v), 1.5, 4.0, 0.3)
		t.parallel().tween_property(noir, "albedo_color", Color(3.0, 1.2, 0.3), 0.55)
		t.parallel().tween_method(func(u: float): racine.global_position = depuis(jalon, centre).lerp(o.p + Vector3.UP * R * 0.5, u), 0.0, 1.0, 0.55).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		t.tween_callback(func():
			point = o.p
			Vfx.boule(self, point + Vector3.UP, Color(1.0, 0.6, 0.35), R * 2.4, 0.6)
			Vfx.onde(self, point + Vector3.UP * 0.3, Color(1.0, 0.8, 0.6), R * 12.0, 1.0)
			Vfx.onde(self, point + Vector3.UP * 0.3, Color(0.7, 0.4, 1.0), R * 8.0, 1.3)
			Vfx.gerbe(self, point, "fumee", 40, R)
			Vfx.gerbe(self, point, "etincelles", 120, R)
			eclats_visuels(point + Vector3.UP, Color(1, 0.8, 0.5), 30, R * 6.0)
			sorts.souffle(point, R * 4.0, 22.0 * sqrt(p), 80.0 * p, true, 0.6, true)
			Distorsion.choc(self, point, R * 2.2, 1.0)
			Distorsion.onde(point + Vector3.UP * 2.0, R * 9.0, 1.0, 0.9)
			if arene:
				arene.flash_ecran(0.35)
				arene.secousse(1.0, point)
			racine.queue_free()))
	astre.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON


# ---------------------------------------------------------------- singularité (lasers écarlates)

func singularite(point: Vector3, r: Dictionary, k: float) -> void:
	var p: float = float(r.puissance) * k
	var c := point + Vector3.UP * 1.3
	var jalon := marque(point)
	var R := 3.0 * float(r.zone)
	var col := Color(1.0, 0.1, 0.15)
	if arene:
		arene.teinte(Color(1.0, 0.32, 0.3), 2.6)
	var coeur_mat := StandardMaterial3D.new()
	coeur_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	coeur_mat.albedo_color = Color(0, 0, 0)
	var coeur := _sphere(c, 0.05, coeur_mat)
	var tw := coeur.create_tween()
	tw.tween_property(coeur, "scale", Vector3.ONE * 0.6, 1.4)
	Distorsion.lentille(c, R * 2.0, 1.0, 2.4, coeur, 1.2)
	etoile(c, col, 3.0, 1.5)
	cercle_runes(point, R * 2.0, col, 2.4)
	var n: int = 10 + 4 * int(r.m.multi)
	sorts.puits(c, R * 2.2, 1.5, 30.0, n * 0.07 + 1.1)
	var lignes: Array = []
	var bas := sorts.sol(point).y + 0.1
	for i in n:
		var d := Vector3(randf_range(-1, 1), randf_range(-0.35, 0.5), randf_range(-1, 1)).normalized()
		var o := c + Vector3(randf_range(-1, 1), randf_range(-0.5, 0.8), randf_range(-1, 1)) * R * 0.8
		var a := o - d * 16.0
		var b := o + d * 16.0
		a.y = maxf(a.y, bas)
		b.y = maxf(b.y, bas)
		lignes.append([a, b])
		get_tree().create_timer(i * 0.07).timeout.connect(func(): faisceau(depuis(jalon, a), depuis(jalon, b), 0.025, col, 1.2, 2.0))
	# tous les rayons tirent ensemble
	get_tree().create_timer(n * 0.07 + 0.5).timeout.connect(func():
		c = depuis(jalon, c)
		point = depuis(jalon, point)
		for l in lignes:
			l[0] = depuis(jalon, l[0])
			l[1] = depuis(jalon, l[1])
		for l in lignes:
			faisceau(l[0], l[1], 0.16, col, 0.5, 4.0)
			for cible in le_long(l[0], l[1], 0.9):
				if cible is Cible:
					sorts.toucher(cible, 10.0 * p, Vector3.UP * 4.0 + (cible.global_position - c).normalized() * 3.0, cible.global_position)
				elif cible is RigidBody3D:
					(cible as RigidBody3D).apply_central_impulse(((cible as Node3D).global_position - c).normalized() * 6.0 * (cible as RigidBody3D).mass)
		Distorsion.onde(c, R * 3.5, 0.9, 0.5)
		Distorsion.aberration(0.7)
		if arene:
			arene.impact(c, 2)
			arene.secousse(0.6, c))
	# effondrement final
	get_tree().create_timer(n * 0.07 + 1.1).timeout.connect(func():
		if not is_instance_valid(coeur):
			return
		var t := coeur.create_tween()
		t.tween_property(coeur, "scale", Vector3.ONE * 0.02, 0.2).set_ease(Tween.EASE_IN)
		t.tween_callback(func():
			c = coeur.global_position
			point = c - Vector3.UP * 1.3
			etoile(c, col, 6.0, 0.6)
			Vfx.onde(self, point + Vector3.UP * 0.2, col, R * 4.0, 0.6)
			Vfx.gerbe(self, c, "magie", 80, R * 0.8, col)
			var tot := sorts.souffle(c, R * 1.6, 16.0 * sqrt(p), 30.0 * p, true, 0.5, true)
			Distorsion.choc(self, point, R, 0.9)
			if lanceur and lanceur.has_method("soigner"):
				lanceur.soigner(tot * 0.2)
			coeur.queue_free()))


# ---------------------------------------------------------------- soleil ardent

func soleil(point: Vector3, r: Dictionary, k: float) -> void:
	var p: float = float(r.puissance) * k
	var R := 1.4 * float(r.zone)
	var depart: Vector3 = lanceur.global_position + Vector3.UP * (3.4 + R) if lanceur else point + Vector3.UP * 5.0
	var jalon := marque(point)
	var racine := Node3D.new()
	add_child(racine)
	racine.global_position = depart
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/champignon.gdshader")
	mat.set_shader_parameter("bruit", _texture_bruit())
	mat.set_shader_parameter("chaleur", 1.0)
	mat.set_shader_parameter("bosses", 0.05)
	mat.set_shader_parameter("eclat", 0.32)
	_sphere(Vector3.ZERO, 1.0, mat, racine)
	var couronne := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(2, 2)
	couronne.mesh = q
	var cm := ShaderMaterial.new()
	cm.shader = load("res://shaders/couronne.gdshader")
	cm.set_shader_parameter("couleur", Color(1.0, 0.5, 0.12))
	cm.set_shader_parameter("intensite", 1.1)
	couronne.material_override = cm
	couronne.scale = Vector3.ONE * 2.6
	racine.add_child(couronne)
	var lum := OmniLight3D.new()
	lum.light_color = Color(1.0, 0.6, 0.25)
	lum.light_energy = 5.0
	lum.omni_range = 22.0
	racine.add_child(lum)
	Vfx.feu_continu(racine, 1.6)
	Distorsion.chaleur(racine, Vector3(0, 0.4, 0), 2.4, 2.6, 0.0, 0.014)
	racine.scale = Vector3.ONE * 0.05
	var tw := racine.create_tween()
	tw.tween_property(racine, "scale", Vector3.ONE * R, 1.0).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	tw.tween_interval(0.35)
	var o := ancre(point)
	tw.tween_method(func(u: float): racine.global_position = depuis(jalon, depart).lerp(o.p + Vector3.UP * R * 0.5, u), 0.0, 1.0, 0.55).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		point = o.p
		Vfx.boule(self, point + Vector3.UP, Color(1.0, 0.5, 0.15), R * 2.0, 0.5)
		Vfx.onde(self, point + Vector3.UP * 0.3, Color(1.0, 0.5, 0.15), R * 6.0, 0.6)
		Vfx.gerbe(self, point, "boule", 70, R * 1.2, Color(1, 0.5, 0.1))
		Vfx.gerbe(self, point, "fumee", 40, R)
		Vfx.flash(self, point + Vector3.UP * 2.0, Color(1, 0.55, 0.25), 10.0, 30.0, 0.8)
		sorts.souffle(point, R * 4.0, 20.0 * sqrt(p), 60.0 * p, true, 0.6, true)
		Distorsion.choc(self, point, R * 2.0, 0.95)
		tapis_feu(point, r, k * 0.5, 0.0)
		if arene:
			arene.secousse(0.9, point)
		racine.queue_free())
	o.porter(cercle_runes(point, R * 3.0, Color(1.0, 0.55, 0.15), 1.9))


# ---------------------------------------------------------------- tornades

class Tornade extends Node3D:
	var magie: Magie
	var r: Dictionary
	var k := 1.0
	var vie := 6.0
	var rayon := 5.0
	var vers := Vector3.ZERO
	var depart := Vector3.ZERO
	var proie: Cible
	var _t := 0.0
	var _tick := 0.0
	var cristaux: Array[Node3D] = []

	func _physics_process(dt: float) -> void:
		_t += dt
		vie -= dt
		# elle poursuit sa proie, puis la suivante ; sans personne autour, elle avance vers la visée et erre
		if proie == null or not is_instance_valid(proie) or proie.mort:
			proie = magie.sorts._plus_proche(global_position, 16.0, {})
		var chasse := proie != null
		if chasse:
			vers = proie.global_position
			depart = vers
		var plat := Vector2(vers.x - global_position.x, vers.z - global_position.z)
		if plat.length() < (0.3 if chasse else 1.5):
			vers = depart + Vector3(randf_range(-7, 7), 0, randf_range(-7, 7))
		else:
			plat = plat.normalized() * dt * (6.5 if chasse else 2.6)
			var suite := magie.sorts.sol(global_position + Vector3(plat.x, 0, plat.y))
			global_position = Vector3(suite.x, lerpf(global_position.y, suite.y, 1.0 - exp(-dt * 6.0)), suite.z)
		rotation.y += dt * 2.5
		for i in cristaux.size():
			var c := cristaux[i]
			var a := _t * (2.2 + i * 0.07) + i * 1.7
			var h := 0.6 + fmod(i * 0.9 + _t * 0.6, 9.0)
			var rr := 0.8 + h * 0.32 * rayon / 5.0
			c.position = Vector3(cos(a) * rr, h, sin(a) * rr)
			c.rotation = Vector3(_t * 3.0 + i, _t * 2.0, i)
		var p: float = float(r.puissance) * k
		_tick -= dt
		var tick := _tick <= 0.0
		if tick:
			_tick = 0.3
		var axe := global_position
		for c in magie.sorts.dans_sphere(axe + Vector3.UP * 3.0, rayon):
			if c == magie.lanceur:
				continue
			var cp: Vector3 = (c as Node3D).global_position
			if c is Cible and (c as Cible).ragdoll.actif:
				cp = (c as Cible).ragdoll.centre()
			var rel := Vector3(cp.x - axe.x, 0, cp.z - axe.z)
			var dist := maxf(rel.length(), 0.3)
			var tang := Vector3.UP.cross(rel / dist)
			var monte := 13.0 if cp.y - axe.y < 9.0 else -4.0
			var dv := (tang * 16.0 - rel / dist * 8.0 + Vector3.UP * monte)
			if c is RigidBody3D:
				(c as RigidBody3D).apply_central_force(dv * (c as RigidBody3D).mass)
			elif c is Cible:
				var ci := c as Cible
				if not ci.ragdoll.actif:
					magie.sorts.toucher(ci, 3.0 * p, Vector3.UP * 6.0 + tang * 4.0, cp)
				else:
					ci.ragdoll.pousser(dv * dt * 0.9)
					ci._t_ragdoll = maxf(ci._t_ragdoll, 1.5)
					if tick:
						magie.sorts.toucher(ci, 2.5 * p, Vector3.ZERO, cp)
		if vie <= 0.0:
			set_physics_process(false)
			var t := create_tween()
			t.tween_property(self, "scale", Vector3(0.05, 1.0, 0.05), 0.8).set_ease(Tween.EASE_IN)
			t.tween_callback(queue_free)


func tornade(point: Vector3, r: Dictionary, k: float) -> void:
	var els: Array = r.elements
	var genre := "glace" if els.has("glace") else ("feu" if els.has("feu") else "vent")
	var t := Tornade.new()
	t.magie = self
	t.r = r
	t.k = k
	t.rayon = 5.0 * float(r.zone)
	t.vie = 6.0 * float(r.duree)
	add_child(t)
	var dep := point
	if lanceur:
		dep = lanceur.global_position + (point - lanceur.global_position).normalized() * 3.0
	dep = sorts.sol(dep)
	t.global_position = dep
	t.vers = sorts.sol(point)
	t.depart = t.vers
	t.proie = _proie
	var couleurs := {"glace": [Color(0.75, 0.9, 1.0), Color(0.4, 0.8, 1.0)], "feu": [Color(0.35, 0.15, 0.08), Color(1.0, 0.4, 0.05)], "vent": [Color(0.7, 0.75, 0.72), Color(0.0, 0.0, 0.0)]}
	var cc: Array = couleurs[genre]
	for i in 2:
		var cone := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = (3.4 if i == 0 else 2.4) * float(r.zone) * 0.9
		cm.bottom_radius = 0.35 if i == 0 else 0.2
		cm.height = 12.0 if i == 0 else 11.0
		cm.cap_top = false
		cm.cap_bottom = false
		cm.radial_segments = 32
		cm.rings = 10
		cone.mesh = cm
		cone.position.y = cm.height * 0.5
		var mat := ShaderMaterial.new()
		mat.shader = load("res://shaders/tornade.gdshader")
		mat.set_shader_parameter("couleur", cc[0] if i == 0 else Color(cc[0]).darkened(0.25))
		mat.set_shader_parameter("lueur", cc[1])
		mat.set_shader_parameter("bruit", _texture_bruit())
		mat.set_shader_parameter("vitesse", 1.4 if i == 0 else 2.4)
		mat.set_shader_parameter("opacite", 0.8 if i == 0 else 0.6)
		cone.material_override = mat
		cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		t.add_child(cone)
	# débris qui montent en spirale
	var g := GPUParticles3D.new()
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	pm.emission_ring_axis = Vector3.UP
	pm.emission_ring_radius = 1.6
	pm.emission_ring_inner_radius = 0.4
	pm.emission_ring_height = 0.3
	pm.direction = Vector3.UP
	pm.spread = 25.0
	pm.initial_velocity_min = 3.0
	pm.initial_velocity_max = 6.0
	pm.gravity = Vector3(0, 3.0, 0)
	pm.tangential_accel_min = 18.0
	pm.tangential_accel_max = 26.0
	pm.radial_accel_min = 1.0
	pm.radial_accel_max = 3.0
	pm.scale_min = 0.5
	pm.scale_max = 1.3
	var gr := Gradient.new()
	match genre:
		"glace":
			gr.set_color(0, Color(2.2, 2.6, 3.0, 1.0))
			gr.set_color(1, Color(0.5, 0.8, 1.2, 0.0))
		"feu":
			gr.set_color(0, Color(3.0, 1.4, 0.4, 1.0))
			gr.set_color(1, Color(0.8, 0.1, 0.02, 0.0))
		_:
			gr.set_color(0, Color(0.5, 0.45, 0.38, 0.9))
			gr.set_color(1, Color(0.6, 0.58, 0.55, 0.0))
	var gt := GradientTexture1D.new()
	gt.gradient = gr
	pm.color_ramp = gt
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * (0.3 if genre == "glace" else 0.7)
	quad.material = Vfx.F.matiere(Color(1.0, 0.45, 0.07), false, 1.2, 0.9, 0.75) if genre == "feu" else Vfx.mat_particule(genre != "vent")
	g.process_material = pm
	g.draw_pass_1 = quad
	g.amount = 200 if genre == "feu" else 360
	g.lifetime = 2.2
	g.local_coords = true
	g.visibility_aabb = AABB(Vector3(-12, -2, -12), Vector3(24, 18, 24))
	t.add_child(g)
	if genre == "glace":
		for i in 18:
			var cr := MeshInstance3D.new()
			var pr := PrismMesh.new()
			pr.size = Vector3(0.35, randf_range(0.7, 1.4), 0.3)
			cr.mesh = pr
			cr.material_override = _glace()
			t.add_child(cr)
			t.cristaux.append(cr)
		var gel := _decal(t, 6.0 * float(r.zone), Color(0.7, 0.9, 1.0, 0.7))
		gel.position.y = 0.0
	elif genre == "feu":
		var lum := OmniLight3D.new()
		lum.light_color = Color(1.0, 0.5, 0.15)
		lum.light_energy = 6.0
		lum.omni_range = 16.0
		lum.position.y = 3.0
		t.add_child(lum)
		_flammes(t, Vector3(2.0, 0.05, 2.0), 90, 1.6)
	else:
		Vfx.gerbe(self, dep, "poussiere", 60, 2.0)
	Distorsion.tourbillon(t, 4.5 * float(r.zone), 0.6, t.vie)
	if genre == "feu":
		Distorsion.chaleur(t, Vector3(0, 2.0, 0), 5.0, 9.0, 0.0, 0.014)
	t.scale = Vector3(0.1, 0.3, 0.1)
	var tw := t.create_tween()
	tw.tween_property(t, "scale", Vector3.ONE, 0.6).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	cercle_runes(dep, 3.0, r.couleur, 0.9)


# ---------------------------------------------------------------- tempête / colère du ciel

func tempete(point: Vector3, r: Dictionary, k: float) -> void:
	var p: float = float(r.puissance) * k
	var R := 5.5 * float(r.zone)
	var n: int = 6 + 3 * int(r.m.multi)
	var duree := 2.4 * float(r.duree)
	var col := Color(0.45, 0.85, 1.0)
	var o := ancre(point)
	o.porter(cercle_runes(point, R, col, duree + 0.8))
	var ciel := 16.0
	if lanceur and lanceur.iso:
		ciel = 9.0
		lanceur.cinematique(-0.55, duree + 1.0)
	o.porter(cercle_runes(point + Vector3.UP * ciel, R * 1.3, col, duree + 0.6, 0.0, 1.4))
	if arene:
		arene.assombrir(0.45, 0.6, duree + 0.6)
	var vent: bool = (r.elements as Array).has("vent")
	for i in n:
		get_tree().create_timer(0.5 + duree * float(i) / n + randf() * 0.1).timeout.connect(func():
			var cible := o.p + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * R * 0.85
			var c := sorts._plus_proche(cible, R * 0.7, {})
			if c and randf() < 0.7:
				cible = c.global_position
			cible = sorts.sol(cible)
			var haut := cible + Vector3(randf_range(-2, 2), 22.0, randf_range(-2, 2))
			Vfx.eclair(self, haut, cible, col, 0.16, 0.35)
			Vfx.eclair(self, haut, cible, Color(0.95, 0.98, 1.0), 0.05, 0.25)
			faisceau(cible, cible + Vector3.UP * 22.0, 0.1, col, 0.18, 2.0)
			Vfx.flash(self, cible + Vector3.UP * 2.0, col, 10.0, 14.0, 0.3)
			Vfx.gerbe(self, cible, "etincelles", 40, 1.2, col)
			Vfx.onde(self, cible + Vector3.UP * 0.1, col, 3.0, 0.3)
			_decal(self, 1.6, Color(0.02, 0.02, 0.03, 0.75), cible, 6.0)
			sorts.souffle(cible, 2.6, 8.0 * sqrt(p), 20.0 * p, false, 0.8, true)
			Distorsion.anneau_sol(self, cible, 3.5, 0.4, 0.045)
			Distorsion.onde(cible + Vector3.UP, 4.0, 0.4, 0.3)
			if arene:
				arene.secousse(0.25, cible))
	if vent:
		for i in 5:
			get_tree().create_timer(0.6 + i * duree / 5.0).timeout.connect(func():
				Vfx.onde(self, o.p + Vector3.UP * 0.6, Color(0.6, 1.0, 0.8), R * 1.4, 0.5)
				sorts.souffle(o.p, R, 5.0, 2.0, false, 0.4, true))


# ---------------------------------------------------------------- trou noir (le sol s'arrache)

func trou_noir(point: Vector3, r: Dictionary, k: float) -> void:
	var col := Color(0.6, 0.3, 1.0)
	cercle_runes(point, 7.0 * float(r.zone), col, 6.0)
	# des plaques du sol se détachent : elles seront aspirées par la gravité du trou noir
	var mat := Objets.mat_tex("cobble", Color(0.85, 0.8, 0.75), 1.0)
	for i in 12:
		var a := randf() * TAU
		var d := randf_range(1.5, 5.5) * float(r.zone)
		var pos := point + Vector3(cos(a) * d, 0.15, sin(a) * d)
		var t := Vector3(randf_range(0.6, 1.3), randf_range(0.2, 0.35), randf_range(0.6, 1.3))
		var b := Objets.bloc(self, pos, t, mat, 25.0)
		b.sleeping = false
		b.apply_central_impulse(Vector3.UP * randf_range(2.0, 5.0) * 25.0)
		b.get_tree().create_timer(12.0).timeout.connect(func():
			if is_instance_valid(b):
				b.queue_free())
	Vfx.gerbe(self, point, "poussiere", 60, 3.0)
	sorts._trou_noir(point + Vector3.UP * 2.6, int(r.niveau), float(r.puissance) * k)


# ---------------------------------------------------------------- cercle de lames

func cercle_lames(point: Vector3, r: Dictionary, k: float) -> void:
	var p: float = float(r.puissance) * k
	var R := 4.2 * float(r.zone)
	var col: Color = r.couleur
	var o := ancre(point)
	o.porter(cercle_runes(point, R, col, 1.8))
	# un 2e cercle, vertical, devant le lanceur
	if lanceur:
		var d := (point - lanceur.global_position)
		d.y = 0
		var c2 := cercle_runes(lanceur.global_position + d.normalized() * 1.4 + Vector3.UP * 1.4, 1.1, col, 1.2, 0.0, 3.0)
		c2.global_basis = Basis.looking_at(d.normalized(), Vector3.UP) * Basis(Vector3.RIGHT, PI / 2) * Basis.from_scale(Vector3.ONE * 1.1)
	var n: int = 4 + 2 * int(r.m.multi)
	for i in n:
		get_tree().create_timer(0.35 + i * 0.11).timeout.connect(func():
			var a := randf() * TAU
			var m := MeshInstance3D.new()
			var q := QuadMesh.new()
			q.size = Vector2(2, 2)
			m.mesh = q
			var mat := ShaderMaterial.new()
			mat.shader = load("res://shaders/lame.gdshader")
			mat.set_shader_parameter("couleur", col)
			mat.set_shader_parameter("avance", 0.0)
			m.material_override = mat
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(m)
			m.global_transform = Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, -PI / 2 + randf_range(-0.25, 0.25)), o.p + Vector3.UP * randf_range(0.6, 1.4))
			m.scale = Vector3.ONE * R * 0.9
			var tw := m.create_tween()
			tw.tween_method(func(v: float): mat.set_shader_parameter("avance", v), 0.0, 1.3, 0.2)
			tw.tween_method(func(v: float): mat.set_shader_parameter("fondu", v), 1.0, 0.0, 0.5)
			tw.tween_callback(m.queue_free)
			var tang := Vector3(cos(a), 0, -sin(a))
			for c in sorts.dans_sphere(o.p + Vector3.UP, R):
				if c is Cible:
					sorts.toucher(c, 11.0 * p, tang * 5.0 + Vector3.UP * 2.5, c.global_position)
				elif c is RigidBody3D:
					var rb := c as RigidBody3D
					if rb.has_method("casser"):
						rb.casser(o.p, 8.0)
					else:
						rb.apply_central_impulse((tang * 5.0 + Vector3.UP * 2.0) * rb.mass)
			Vfx.gerbe(self, o.p + Vector3.UP, "etincelles", 20, R * 0.4, col))
	get_tree().create_timer(0.45 + n * 0.11).timeout.connect(func():
		eclats_visuels(o.p + Vector3.UP, col, 24, R * 1.6)
		Vfx.onde(self, o.p + Vector3.UP * 0.3, col, R * 1.5, 0.35)
		Distorsion.choc(self, o.p, R, 0.6)
		if arene:
			arene.impact(o.p, 1))


# ---------------------------------------------------------------- tapis de feu

func tapis_feu(point: Vector3, r: Dictionary, k: float, delai := 0.4) -> void:
	var p: float = float(r.puissance) * k
	var R := 4.0 * float(r.zone)
	var duree := 5.0 * float(r.duree)
	var col := Color(1.0, 0.45, 0.1)
	var o: Ancre = null
	if delai > 0.0:
		o = ancre(point)
		cercle_runes(point, R, col, delai + 0.6)
	get_tree().create_timer(delai).timeout.connect(func():
		if o:
			point = o.p
		var n := Node3D.new()
		add_child(n)
		n.global_position = point
		var g := _flammes(n, Vector3(R, 0.05, R), int(260 * float(r.zone) * float(r.zone)), 1.0, true)
		var lum := OmniLight3D.new()
		lum.light_color = col
		lum.light_energy = 6.0
		lum.omni_range = R * 3.0
		lum.position.y = 1.2
		n.add_child(lum)
		_decal(self, R * 1.1, Color(0.05, 0.03, 0.02, 0.85), point, duree + 8.0)
		Distorsion.chaleur(n, Vector3(0, 1.0, 0), R * 2.0, 3.6, 0.0, 0.012)
		Vfx.onde(self, point + Vector3.UP * 0.1, col, R * 1.2, 0.4)
		_brulure(n, point, duree, R, 0.9, p, Vector3.ZERO, Basis())
		var vacille := n.create_tween().set_loops(int(duree / 0.2))
		vacille.tween_property(lum, "light_energy", 4.0, 0.1)
		vacille.tween_property(lum, "light_energy", 7.0, 0.1)
		get_tree().create_timer(duree).timeout.connect(func():
			if not is_instance_valid(n):
				return
			g.emitting = false
			var t := n.create_tween()
			t.tween_property(lum, "light_energy", 0.0, 1.0)
			t.tween_callback(n.queue_free)))


## Dégâts de brûlure réguliers dans une zone (cercle, ou boîte orientée si taille_boite != 0)
func _brulure(n: Node, centre: Vector3, duree: float, R: float, pas: float, p: float, taille_boite: Vector3, base: Basis) -> void:
	var tm := Timer.new()
	tm.wait_time = pas * 0.4
	tm.autostart = true
	n.add_child(tm)
	var fin := {"t": duree}
	var ici := marque(centre)
	ici.vie = duree + 3.0
	tm.timeout.connect(func():
		centre = ici.global_position if is_instance_valid(ici) else centre
		fin.t -= tm.wait_time
		if fin.t <= 0.0:
			tm.stop()
			return
		for c in sorts.dans_sphere(centre + Vector3.UP * 0.5, R):
			if c == lanceur:
				continue
			if taille_boite != Vector3.ZERO:
				var loc: Vector3 = base.inverse() * ((c as Cible).point_proche(centre) if c is EcailleGeant else (c as Node3D).global_position) - base.inverse() * centre
				if absf(loc.x) > taille_boite.x or absf(loc.z) > taille_boite.z:
					continue
			if c is Cible:
				sorts.toucher(c, 4.0 * p, Vector3.UP * 1.5, c.global_position)
				Vfx.gerbe(self, (c as Node3D).global_position + Vector3.UP, "feu", 6, 0.5)
			elif c is RigidBody3D:
				(c as RigidBody3D).apply_central_impulse(Vector3.UP * 0.6 * (c as RigidBody3D).mass))


# ---------------------------------------------------------------- jugement (colonne de lumière)

func jugement(point: Vector3, r: Dictionary, k: float) -> void:
	var p: float = float(r.puissance) * k
	var R := 3.0 * float(r.zone)
	var duree := 1.6 * float(r.duree)
	var col := Color(1.0, 0.85, 0.45)
	var o := ancre(point)
	o.vitesse = 5.5
	o.porter(cercle_runes(point, R * 1.2, col, duree + 1.2))
	var ciel := 13.0
	if lanceur and lanceur.iso:
		ciel = 8.5
		lanceur.cinematique(-0.55, duree + 1.5)
	o.porter(cercle_runes(point + Vector3.UP * ciel, R * 1.5, col, duree + 1.1, 0.0, 2.0))
	get_tree().create_timer(0.7).timeout.connect(func():
		point = o.p
		o.porter(faisceau(point, point + Vector3.UP * ciel, R * 0.75, col, duree, 1.4))
		o.porter(faisceau(point, point + Vector3.UP * ciel, R * 0.16, Color(1, 0.97, 0.9), duree, 1.3))
		Vfx.flash(self, point + Vector3.UP * 2.0, col, 9.0, R * 6.0, duree)
		Distorsion.choc(self, point, R, 0.7)
		Distorsion.chaleur(self, point + Vector3.UP * 0.5, R * 1.8, ciel * 0.8, duree, 0.012)
		if arene:
			arene.impact(point, 1)
		var ticks := int(duree / 0.2)
		for i in ticks:
			get_tree().create_timer(i * 0.2).timeout.connect(func():
				for c in sorts.dans_sphere(o.p + Vector3.UP, R):
					if c is Cible:
						sorts.toucher(c, 6.0 * p, Vector3.UP * 3.5, c.global_position)
					elif c is RigidBody3D:
						(c as RigidBody3D).apply_central_impulse(Vector3.UP * 3.0 * (c as RigidBody3D).mass)
				Vfx.gerbe(self, o.p + Vector3.UP * randf_range(0.0, 6.0), "magie", 12, R * 0.4, col))
		get_tree().create_timer(duree).timeout.connect(func():
			Vfx.onde(self, o.p + Vector3.UP * 0.2, col, R * 3.0, 0.5)
			sorts.souffle(o.p, R * 1.4, 12.0 * sqrt(p), 20.0 * p, false, 0.6, true)))


# ---------------------------------------------------------------- pics de givre

func pics_givre(point: Vector3, r: Dictionary, k: float) -> void:
	var p: float = float(r.puissance) * k
	var R := 4.0 * float(r.zone)
	var col := Color(0.65, 0.9, 1.0)
	var o := ancre(point)
	o.porter(cercle_runes(point, R, col, 1.0))
	get_tree().create_timer(0.35).timeout.connect(func():
		point = o.p
		_decal(self, R * 1.15, Color(0.75, 0.92, 1.0, 0.55), point, 7.0)
		var n := int(16 * float(r.zone) * float(r.zone))
		for i in n:
			var a := randf() * TAU
			var d := sqrt(randf()) * R
			var pos := sorts.sol(point + Vector3(cos(a) * d, 0, sin(a) * d))
			var penche := Vector3(cos(a) * 0.35, 1.0, sin(a) * 0.35).normalized()
			get_tree().create_timer(d / R * 0.25).timeout.connect(func(): _pic(pos, randf_range(1.4, 3.4) * sqrt(float(r.zone)), randf_range(0.25, 0.5), 3.5 * float(r.duree), penche))
		for c in sorts.dans_sphere(point + Vector3.UP, R):
			if c is Cible:
				sorts.toucher(c, 16.0 * p, Vector3.UP * 7.0, c.global_position)
				(c as Cible).geler(2.5)
			elif c is RigidBody3D:
				(c as RigidBody3D).apply_central_impulse(Vector3.UP * 6.0 * (c as RigidBody3D).mass)
		Vfx.gerbe(self, point, "glace", 80, R * 0.6, col)
		Vfx.flash(self, point + Vector3.UP, col, 8.0, R * 4.0, 0.5)
		Distorsion.choc(self, point, R, 0.55)
		if arene:
			arene.secousse(0.35, point))


# ================================================================ petits effets

func etoile(pos: Vector3, col: Color, taille: float, duree := 0.35) -> void:
	var m := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(1, 1)
	m.mesh = q
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/etoile.gdshader")
	mat.set_shader_parameter("couleur", col)
	mat.set_shader_parameter("branches", float(6 + randi() % 4))
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	m.global_position = pos
	m.scale = Vector3.ONE * taille * 0.3
	var tw := m.create_tween().set_parallel(true)
	tw.tween_property(m, "scale", Vector3.ONE * taille, duree * 0.4).set_ease(Tween.EASE_OUT)
	tw.tween_method(func(v: float): mat.set_shader_parameter("fondu", v), 1.0, 0.0, duree).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(m.queue_free)


## Éclats de cristal qui volent (visuel seulement)
func eclats_visuels(pos: Vector3, col: Color, n: int, portee: float, a_plat := false) -> void:
	var mat := Vfx.mat_lumiere(Color(col.r * 2.5, col.g * 2.5, col.b * 2.5))
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_MIX
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	for i in n:
		var m := MeshInstance3D.new()
		var pr := PrismMesh.new()
		pr.size = Vector3(randf_range(0.12, 0.3), randf_range(0.35, 0.8), 0.06)
		m.mesh = pr
		m.material_override = mat
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
		m.global_position = pos
		var d := Vector3(randf_range(-1, 1), randf_range(-0.1, 0.4) if a_plat else randf_range(-0.3, 1.0), randf_range(-1, 1)).normalized()
		m.rotation = Vector3(randf() * TAU, randf() * TAU, randf() * TAU)
		var duree := randf_range(0.35, 0.6)
		var tw := m.create_tween().set_parallel(true)
		tw.tween_property(m, "global_position", pos + d * portee * randf_range(0.6, 1.0), duree).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
		tw.tween_property(m, "rotation", m.rotation + Vector3(randf_range(-6, 6), randf_range(-6, 6), randf_range(-6, 6)), duree)
		tw.tween_property(m, "scale", Vector3.ONE * 0.05, duree).set_ease(Tween.EASE_IN)
		tw.chain().tween_callback(m.queue_free)


## Éclats qui sont de vrais petits projectiles (modificateur « Éclats »)
func eclats_projectiles(pos: Vector3, r: Dictionary, k: float, n: int) -> void:
	var col: Color = r.couleur
	for i in n:
		var a := i * TAU / n + randf() * 0.3
		var d := Vector3(cos(a), randf_range(0.05, 0.3), sin(a)).normalized()
		var p := Sorts.Projectile.new()
		p.vitesse = d * 18.0
		p.gravite = 6.0
		p.vie = 0.8
		if lanceur is CollisionObject3D:
			p.exclu = [(lanceur as CollisionObject3D).get_rid()]
		p.sur_impact = func(q: Vector3):
			Vfx.gerbe(self, q, "etincelles", 8, 0.4, col)
			sorts.souffle(q, 1.2, 4.0, 5.0 * float(r.puissance) * k, false, 0.5, true)
		var m := MeshInstance3D.new()
		var pr := PrismMesh.new()
		pr.size = Vector3(0.14, 0.4, 0.06)
		m.mesh = pr
		m.material_override = Vfx.mat_lumiere(Color(col.r * 3.0, col.g * 3.0, col.b * 3.0))
		m.rotation.x = -PI / 2
		p.add_child(m)
		add_child(p)
		p.global_position = pos + Vector3.UP * 0.6


func _sphere(pos: Vector3, rayon: float, mat: Material, parent: Node = null) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = rayon
	s.height = rayon * 2.0
	s.radial_segments = 32
	s.rings = 16
	m.mesh = s
	m.material_override = mat
	if parent == null:
		parent = self
	parent.add_child(m)
	if parent == self:
		m.global_position = pos
	else:
		m.position = pos
	return m


## Pic de glace qui sort du sol puis fond
func _pic(pos: Vector3, h: float, rayon: float, duree: float, axe := Vector3.UP) -> void:
	var m := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 0.0
	c.bottom_radius = rayon
	c.height = h
	c.radial_segments = 6
	c.rings = 1
	m.mesh = c
	m.material_override = _glace()
	add_child(m)
	var bas := Basis(Quaternion(Vector3.UP, axe.normalized())) if absf(axe.normalized().dot(Vector3.UP)) < 0.999 else Basis()
	var fin := pos + bas.y * h * 0.5 - Vector3.UP * 0.1
	m.global_transform = Transform3D(bas, pos - bas.y * h * 0.5)
	var tw := m.create_tween()
	tw.tween_property(m, "global_position", fin, 0.12).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	tw.tween_interval(duree)
	tw.tween_property(m, "scale", Vector3(0.6, 0.02, 0.6), 0.6).set_ease(Tween.EASE_IN)
	tw.tween_callback(m.queue_free)


func _glace() -> StandardMaterial3D:
	if _mat_glace == null:
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.72, 0.9, 1.0, 0.82)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
		m.roughness = 0.05
		m.metallic = 0.15
		m.metallic_specular = 0.9
		m.emission_enabled = true
		m.emission = Color(0.3, 0.6, 0.95)
		m.emission_energy_multiplier = 0.6
		m.rim_enabled = true
		m.rim = 0.8
		m.rim_tint = 0.2
		_mat_glace = m
	return _mat_glace


## Petit rocher projeté (vrai corps rigide)
func _rocher(pos: Vector3, R: float) -> void:
	var t := Vector3.ONE * randf_range(0.25, 0.5)
	var b := Objets.bloc(self, pos, t, Objets.mat_tex("concrete", Color(0.6, 0.5, 0.4), 1.0), 8.0)
	b.sleeping = false
	b.linear_velocity = Vector3(randf_range(-1, 1), randf_range(0.8, 1.6), randf_range(-1, 1)) * R * 2.0
	b.angular_velocity = Vector3(randf_range(-8, 8), randf_range(-8, 8), randf_range(-8, 8))
	b.get_tree().create_timer(6.0).timeout.connect(func():
		if is_instance_valid(b):
			b.queue_free())


## Tache au sol (brûlure, givre, impact) : un Decal qui s'efface
func _decal(parent: Node, rayon: float, col: Color, pos := Vector3.INF, duree := 0.0) -> Decal:
	var d := Decal.new()
	d.size = Vector3(rayon * 2.0, 3.0, rayon * 2.0)
	d.texture_albedo = Vfx.tex_doux()
	d.modulate = col
	d.albedo_mix = col.a
	parent.add_child(d)
	if pos != Vector3.INF:
		d.global_position = pos
	if duree > 0.0:
		var tw := d.create_tween()
		tw.tween_interval(duree * 0.7)
		tw.tween_property(d, "albedo_mix", 0.0, duree * 0.3)
		tw.tween_callback(d.queue_free)
	return d


## Nappe de flammes (particules en forme de flamme, tournées vers la caméra autour de l'axe vertical)
func _flammes(parent: Node3D, etendue: Vector3, nombre: int, hauteur: float, disque := false) -> GPUParticles3D:
	var g := GPUParticles3D.new()
	var pm := ParticleProcessMaterial.new()
	if disque:
		pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
		pm.emission_ring_axis = Vector3.UP
		pm.emission_ring_radius = etendue.x
		pm.emission_ring_inner_radius = 0.0
		pm.emission_ring_height = 0.1
	else:
		pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
		pm.emission_box_extents = etendue
	pm.direction = Vector3.UP
	pm.spread = 8.0
	pm.initial_velocity_min = 0.6 * hauteur
	pm.initial_velocity_max = 1.8 * hauteur
	pm.gravity = Vector3(0, 1.0, 0)
	pm.scale_min = 0.6
	pm.scale_max = 1.4
	var c := Curve.new()
	c.add_point(Vector2(0, 0.6))
	c.add_point(Vector2(0.3, 1.0))
	c.add_point(Vector2(1, 0.2))
	var ct := CurveTexture.new()
	ct.curve = c
	pm.scale_curve = ct
	var q := QuadMesh.new()
	q.size = Vector2(0.7, 1.3) * hauteur
	q.center_offset = Vector3(0, 0.5 * hauteur, 0)
	q.material = Vfx.F.matiere(Color(1.0, 0.45, 0.07), false, 1.0, 0.9, 0.62)
	g.process_material = pm
	g.draw_pass_1 = q
	g.amount = maxi(int(nombre * 0.55), 10)
	g.lifetime = 0.9
	g.local_coords = false
	g.visibility_aabb = AABB(Vector3(-20, -2, -20), Vector3(40, 12, 40))
	parent.add_child(g)
	return g


static func _texture_bruit() -> NoiseTexture2D:
	if _bruit == null:
		var nt := NoiseTexture2D.new()
		nt.seamless = true
		nt.width = 256
		nt.height = 256
		var fn := FastNoiseLite.new()
		fn.frequency = 0.012
		fn.fractal_octaves = 3
		nt.noise = fn
		_bruit = nt
	return _bruit


## Maîtrise 10 : l'impact ouvre un petit trou noir (deux secondes) qui aspire tout, puis se referme
func singularite_mini(pos: Vector3, r: Dictionary) -> void:
	var c := pos + Vector3.UP * 1.0
	var noir := StandardMaterial3D.new()
	noir.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	noir.albedo_color = Color(0, 0, 0)
	var s := _sphere(c, 0.5, noir)
	s.scale = Vector3.ONE * 0.05
	var disque := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(1, 1)
	disque.mesh = pm
	var dm := ShaderMaterial.new()
	dm.shader = load("res://shaders/disque.gdshader")
	var col: Color = r.couleur
	dm.set_shader_parameter("chaud", Color(col.r * 2.2, col.g * 1.8, col.b * 1.5))
	disque.material_override = dm
	disque.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	s.add_child(disque)
	disque.scale = Vector3.ONE * 6.0
	disque.rotation = Vector3(0.35, 0, 0.2)
	var tw := s.create_tween()
	tw.tween_property(s, "scale", Vector3.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(1.7)
	tw.tween_property(s, "scale", Vector3.ONE * 0.02, 0.2).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		Vfx.onde(self, c, col, 6.0, 0.35)
		sorts.souffle(c, 4.0, 12.0, 20.0 * float(r.puissance), false, 0.6, true)
		s.queue_free())
	sorts.puits(c, 6.0 * float(r.zone), 2.0, 40.0, 2.1, s)
	Distorsion.lentille(c, 3.5, 0.9, 2.2, s, 0.25, true)
