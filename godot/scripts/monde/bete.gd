class_name Bete
extends Node
## La bête de FURRY (coup de maître « Fureur sauvage »). Il se plie en deux, se cambre et hurle pendant que sa crinière pousse mèche
## après mèche et que son corps grossit, puis retombe sur ses quatre pattes. Tant que ça dure, il court, saute et griffe à quatre
## pattes ; à la fin, la crinière rentre et il se relève.
## Pendant ce temps son corps est tout noir, visage compris, avec deux yeux rouges ; seule la crinière garde ses couleurs à lui (blanc
## et rose). Un nuage de fumée le rend à ses couleurs.
## Heros._animer appelle « poser » à la place des poses ordinaires ; les angles sont ceux de Heros._p.

const MUE := 1.15                        # durée de la transformation
const RETOUR := 0.55
const TAILLE := 1.5
const NOIR := Color(0.014, 0.011, 0.02)
const FUMEE := Color(0.05, 0.04, 0.075)

var h: Heros
var t := 0.0                             # depuis le début
var fin := -1.0                          # depuis la fin
var _phase := 0.0
var _mats: Array[ShaderMaterial] = []
var _noeuds: Array[Node3D] = []
var _griffes: Array[Node3D] = []
var _tombe := false
var _griffe_t := 9.0
var _cote := 1.0
var _dernier := -1
var _yeux: Node3D
var _peau := []                          # [maillage, surface, matière d'origine, la nôtre, couleur, teinte d'ombre]
var _nuage_t := 0.0

static var _mailles := {}


func preparer(heros: Heros) -> Bete:
	h = heros
	h.add_child(self)
	for os: String in ["tete", "torse"]:
		if not h._idx.has(os):
			continue
		var ba := _attache(os)
		if not _mailles.has(os):
			_mailles[os] = _meches(os)
		for couche in 2:
			var mi := MeshInstance3D.new()
			mi.mesh = _mailles[os]
			var m := ShaderMaterial.new()
			m.shader = load("res://shaders/criniere.gdshader")
			m.set_shader_parameter("pousse", 0.0)
			m.set_shader_parameter("trait_", 0.0 if couche == 0 else 0.011)
			mi.material_override = m
			mi.extra_cull_margin = 0.5
			if couche == 1:
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			# les mèches sont dessinées dans le repère du corps debout : on défait la pose de repos de l'os
			mi.transform = h.squelette.get_bone_global_rest(h._idx[os]).affine_inverse()
			ba.add_child(mi)
			_mats.append(m)
	_prendre_peau()
	_faire_yeux()
	for os: String in ["main_d", "main_g"]:
		if h._idx.has(os):
			_faire_griffes(os)
	return self


func _attache(os: String) -> BoneAttachment3D:
	var ba := BoneAttachment3D.new()
	h.squelette.add_child(ba)
	ba.bone_name = os
	_noeuds.append(ba)
	return ba


# ---------------------------------------------------------------- la crinière

## Des mèches effilées et courbes. Sur la tête : une collerette autour du visage et une crête ; sur le dos : l'encolure et les épaules.
static func _meches(os: String) -> ArrayMesh:
	var g := RandomNumberGenerator.new()
	g.seed = hash(os)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_custom_format(0, SurfaceTool.CUSTOM_RGBA_FLOAT)
	if os == "tete":
		var c := Vector3(0, 1.5, -0.03)
		for rang in 4:                       # du visage vers la nuque : de plus en plus longues
			var n: int = [22, 26, 26, 20][rang]
			for i in n:
				var a := (i + 0.5 * (rang % 2) + g.randf_range(-0.2, 0.2)) * TAU / n
				var d := Vector3(sin(a), cos(a), 0)
				var bas := smoothstep(0.2, -0.9, d.y)
				var r: float = [0.215, 0.235, 0.215, 0.13][rang]
				var p := c + Vector3(d.x * r, d.y * r * 1.02, [0.03, -0.04, -0.12, -0.19][rang])
				var vers: Vector3 = (d * [0.75, 0.7, 0.55, 0.35][rang] + Vector3(0, 0.05, -[0.45, 0.75, 1.0, 1.2][rang])).normalized()
				var l: float = [0.3, 0.46, 0.66, 0.8][rang] * g.randf_range(0.8, 1.2) * (1.0 - 0.2 * bas)
				_meche(st, p, vers, l, g.randf_range(0.04, 0.066), Vector3(0, -1.0, -0.75), d, float(rang) * 0.22 + g.randf() * 0.3, g)
	else:
		for rang in 5:                       # de la nuque au milieu du dos, sur les épaules
			var y: float = 1.31 - rang * 0.07
			var n: int = [17, 17, 15, 12, 9][rang]
			for i in n:
				var a := lerpf(-1.25, 1.25, i / float(n - 1)) * (1.0 - rang * 0.12) + g.randf_range(-0.07, 0.07)
				var d := Vector3(sin(a), 0, -cos(a))
				var p := Vector3(d.x * (0.17 - rang * 0.012), y, d.z * 0.125)
				var vers: Vector3 = (d * 0.8 + Vector3(0, 0.15 - 0.12 * rang, 0)).normalized()
				_meche(st, p, vers, (0.6 - rang * 0.06) * g.randf_range(0.75, 1.2), g.randf_range(0.045, 0.066), Vector3(0, -1.5, 0.0) + Vector3(d.x, 0, 0) * 0.5, d, 0.35 + rang * 0.12 + g.randf() * 0.15, g)
		for rang in 2:                       # le poitrail
			for i in 11:
				var a := lerpf(-0.95, 0.95, i / 10.0)
				var d := Vector3(sin(a), 0, cos(a))
				_meche(st, Vector3(d.x * 0.14, 1.27 - rang * 0.07, d.z * 0.11), (d * 0.7 + Vector3(0, -0.45, 0)).normalized(), 0.32 * g.randf_range(0.75, 1.15), 0.05, Vector3(0, -0.7, 0), d, 0.5 + g.randf() * 0.4, g)
	return st.commit()


## Une mèche : une lame à trois faces qui s'effile et retombe. Ses normales partent du corps : l'ensemble prend la lumière comme une
## seule masse de poils, sans facettes.
static func _meche(st: SurfaceTool, p: Vector3, vers: Vector3, l: float, large: float, poids: Vector3, dehors: Vector3, tour: float, g: RandomNumberGenerator) -> void:
	var n := 7
	var clair := g.randf()
	var tord := g.randf_range(-0.35, 0.35)
	var anneaux := []
	var pos := p - vers * 0.03
	var dir := vers
	for k in n + 1:
		var u := k / float(n)
		var cote := dir.cross(dehors)
		cote = (cote.normalized() if cote.length() > 0.05 else dir.cross(Vector3.RIGHT).normalized()).rotated(dir, tord * u)
		var haut := cote.cross(dir).normalized()
		if haut.dot(dehors) < 0.0:
			haut = -haut
		var w := large * (0.75 + 0.5 * sin(u * PI * 0.8)) * (1.0 - pow(u, 2.2))
		anneaux.append([pos + haut * w * 0.42, pos + cote * w * 0.6 - haut * w * 0.12, pos - cote * w * 0.6 - haut * w * 0.12, haut, cote, u])
		pos += dir * l / n
		dir = (dir + poids * (0.34 / n) * (0.4 + u * 1.6) + cote * tord * 0.12).normalized()
	for k in n:
		var a: Array = anneaux[k]
		var b: Array = anneaux[k + 1]
		for f: Array in [[0, 1], [1, 2], [2, 0]]:
			for q: Array in [[a, f[0], 0.0], [b, f[0], 0.0], [b, f[1], 1.0], [a, f[0], 0.0], [b, f[1], 1.0], [a, f[1], 1.0]]:
				var s: Array = q[0]
				var bord: Vector3 = [s[3], s[4], -(s[4] as Vector3)][q[1]]
				st.set_normal((dehors * 0.9 + (s[3] as Vector3) * 0.5 + bord * 0.45).normalized())
				st.set_uv(Vector2(q[2], s[5]))
				st.set_color(Color(clair, 0, 0))
				st.set_custom(0, Color(p.x, p.y, p.z, clampf(tour, 0.0, 1.0)))
				st.add_vertex(s[q[1]])


## Ses matières, copiées pour les noircir sans toucher à celles des autres
func _prendre_peau() -> void:
	for mi: MeshInstance3D in h.squelette.get_children().filter(func(n: Node) -> bool: return n is MeshInstance3D):
		if mi.mesh == null:
			continue
		for i in mi.mesh.get_surface_count():
			var m := mi.get_surface_override_material(i) as ShaderMaterial
			if m == null or m.get_shader_parameter("couleur") == null:
				continue
			var n: ShaderMaterial = m.duplicate()
			mi.set_surface_override_material(i, n)
			_peau.append([mi, i, m, n, m.get_shader_parameter("couleur"), m.get_shader_parameter("teinte_ombre")])


func _noircir(k: float) -> void:
	for x: Array in _peau:
		var m: ShaderMaterial = x[3]
		m.set_shader_parameter("couleur", (x[4] as Color).lerp(NOIR, k))
		if x[5] != null:
			m.set_shader_parameter("teinte_ombre", (x[5] as Color).lerp(Color(0.25, 0.2, 0.35), k))
		m.set_shader_parameter("brillance", 0.35 * (1.0 - k))
		m.set_shader_parameter("lisere", Color(0.1, 0.03, 0.07) * k)      # à peine un reflet au bord : on lit encore ses formes


func _rendre_peau() -> void:
	for x: Array in _peau:
		if is_instance_valid(x[0]):
			(x[0] as MeshInstance3D).set_surface_override_material(x[1], x[2])
	_peau.clear()


## Deux yeux rouges fendus, le coin intérieur bas : l'air mauvais ; et des griffes courbes
func _faire_yeux() -> void:
	if not h._idx.has("tete"):
		return
	var ba := _attache("tete")
	_yeux = Node3D.new()
	_yeux.transform = h.squelette.get_bone_global_rest(h._idx["tete"]).affine_inverse()
	ba.add_child(_yeux)
	for s in [1.0, -1.0]:
		for couche: Array in [[1.0, Color(0.85, 0.0, 0.015), 2.2, 0.0], [0.5, Color(1.0, 0.16, 0.08), 5.0, 0.006]]:
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			var c := Vector3(0.098, 1.49, 0.252 + couche[3])
			var pts: Array[Vector3] = []
			for q: Vector3 in [Vector3(0.026, 1.448, 0.256), Vector3(0.09, 1.508, 0.254), Vector3(0.176, 1.566, 0.2), Vector3(0.158, 1.494, 0.224), Vector3(0.1, 1.449, 0.25)]:
				var v := c + (Vector3(q.x, q.y, q.z + couche[3]) - c) * float(couche[0])
				pts.append(Vector3(v.x * s, v.y, v.z))
			c.x *= s
			for i in 5:
				st.add_vertex(c)
				st.add_vertex(pts[i])
				st.add_vertex(pts[(i + 1) % 5])
			var mi := MeshInstance3D.new()
			mi.mesh = st.commit()
			var m := StandardMaterial3D.new()
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
			m.albedo_color = Color(couche[1].r * couche[2], couche[1].g * couche[2], couche[1].b * couche[2])
			mi.material_override = m
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_yeux.add_child(mi)
	_yeux.visible = false
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.2, 0.12)
	l.light_energy = 0.0
	l.omni_range = 2.6
	l.position = Vector3(0, 1.5, 0.45)
	l.shadow_enabled = false
	_yeux.add_child(l)
	_yeux.set_meta("lampe", l)


func _faire_griffes(os: String) -> void:
	var ba := _attache(os)
	var r := h.squelette.get_bone_global_rest(h._idx[os])
	var n := Node3D.new()
	n.transform = r.affine_inverse() * Transform3D(Basis.IDENTITY, r.origin)
	n.scale = Vector3.ONE * 0.01
	ba.add_child(n)
	_griffes.append(n)
	var m := Vfx.mat_lumiere(Color(1.0, 0.42, 0.5), 1.0)
	for k in 3:
		for s in 3:                          # trois tronçons : la griffe se recourbe
			var c := CylinderMesh.new()
			c.radial_segments = 5
			c.rings = 1
			c.height = 0.055
			c.bottom_radius = [0.019, 0.014, 0.008][s]
			c.top_radius = [0.014, 0.008, 0.0][s]
			var mi := MeshInstance3D.new()
			mi.mesh = c
			mi.material_override = m
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var a: float = PI - [0.55, 0.25, -0.1][s]
			mi.rotation.x = a
			mi.position = Vector3((k - 1) * 0.04, -0.1 - [0.0, 0.045, 0.093][s], 0.045 + [0.0, 0.021, 0.027][s])
			n.add_child(mi)


# ---------------------------------------------------------------- vivre

## Une bête ne tient rien : ce qu'il avait en main reparaît quand il se relève
func _armes(oui: bool) -> void:
	for i in 2:
		var n: Node3D = h._tenue_n(i)
		if n and is_instance_valid(n):
			n.visible = oui

func ranger() -> void:
	if fin < 0.0:
		fin = 0.0
		_fumer(56, 1.45)
		var cam := h.get_viewport().get_camera_3d()
		if cam:                              # et devant lui, vu d'ici : on ne le voit pas changer
			var v := (cam.global_position - h.global_position).slide(Vector3.UP).normalized()
			for y in [0.4, 1.0, 1.5]:
				Vfx.gerbe(h.get_parent(), h.global_position + v * 0.9 + Vector3.UP * y, "ninja", 16, 1.2, FUMEE)
		Bruits.jouer(h, "dash", h.global_position, 0.6, 4.0)


func _fumer(n: int, taille: float) -> void:
	for y in [0.35, 1.05]:
		Vfx.gerbe(h.get_parent(), h.global_position + Vector3.UP * y * h.modele.scale.y, "ninja", maxi(n / 2, 1), taille, FUMEE)


func effacer() -> void:
	for n in _noeuds:
		if is_instance_valid(n):
			n.queue_free()
	_noeuds.clear()
	_rendre_peau()
	_armes(true)
	queue_free()


## Avance ; rend faux quand tout est fini
func avancer(dt: float) -> bool:
	t += dt
	var k := smoothstep(0.28, 0.95, t / MUE)
	if fin >= 0.0:
		fin += dt
		k = minf(k, 1.0 - smoothstep(0.0, 1.0, fin / RETOUR))
	# il grossit par à-coups, comme si le corps craquait
	var pousse := clampf(t / MUE, 0.0, 1.0)
	var coup := 0.05 * sin(t * 38.0) * sin(pousse * PI) if t < MUE else 0.0
	h.modele.scale = Vector3.ONE * (1.0 + (TAILLE - 1.0) * k + coup)
	for m in _mats:
		m.set_shader_parameter("pousse", k)
		m.set_shader_parameter("vent", clampf(h._vitesse_plate / Heros.MARCHE, 0.0, 1.4))
	_armes(k < 0.2)
	for n in _griffes:
		if is_instance_valid(n):
			n.scale = Vector3.ONE * maxf(k * 1.25, 0.01)
	# le noir le gagne pendant qu'il se plie ; au retour, il ne le quitte que caché dans la fumée
	var noir := smoothstep(0.08, 0.36, t / MUE) if fin < 0.0 else 1.0 - smoothstep(0.24, 0.34, fin)
	_noircir(noir)
	_nuage_t -= dt
	if fin < 0.0 and _nuage_t <= 0.0:        # des volutes s'échappent de lui
		_nuage_t = 0.1 if t < MUE else 0.3
		_fumer(8 if t < MUE else 4, 0.8 if t < MUE else 0.6)
	if is_instance_valid(_yeux):
		_yeux.visible = noir > 0.6
		(_yeux.get_meta("lampe") as OmniLight3D).light_energy = 1.6 * k
	if not _tombe and t > MUE * 0.86 and fin < 0.0:      # les quatre pattes touchent le sol
		_tombe = true
		h._vs = -3.4
		h.secouer(0.3)
		Vfx.onde(h.get_parent(), h.global_position + Vector3.UP * 0.2, Color(1.0, 0.35, 0.5), 5.5, 0.45)
		Vfx.gerbe(h.get_parent(), h.global_position + Vector3.UP * 0.2, "poussiere", 26, 1.4)
		Bruits.jouer(h, "boum", h.global_position, 1.2, 0.0)
	return fin < 0.0 or fin < RETOUR


## Part de la posture à quatre pattes (0 : debout)
func a_terre() -> float:
	var k := smoothstep(0.66, 0.9, t / MUE)
	return k if fin < 0.0 else minf(k, 1.0 - smoothstep(0.1, 0.9, fin / RETOUR))


## Tous les angles du corps, cette image. Rend la hauteur du bassin.
func poser(vit: float, dt: float) -> float:
	var q := _quatre_pattes(vit, dt)
	var k := a_terre()
	if k < 1.0:
		var d := _debout()
		for os: String in q:
			if os != "bassin":
				q[os] = (d.get(os, Vector3.ZERO) as Vector3).lerp(q[os], k)
		q.bassin = lerpf(d.bassin, q.bassin, k)
	for os: String in q:
		if os != "bassin":
			h._p(os, q[os])
	return q.bassin


## Plié en deux, il tremble ; puis cambré, les bras ouverts, il hurle
func _debout() -> Dictionary:
	var u := t / MUE if fin < 0.0 else 0.0
	var plie := smoothstep(0.0, 0.16, u) * (1.0 - smoothstep(0.26, 0.42, u))
	var cambre := smoothstep(0.28, 0.44, u)
	var f := sin(t * 55.0) * 0.05 * (plie + cambre * 0.6)
	var g := sin(t * 47.0 + 1.0) * 0.05 * (plie + cambre * 0.6)
	return {"hanches": Vector3(0.25 * plie - 0.12 * cambre, 0, f * 0.5),
		"torse": Vector3(0.95 * plie - 0.42 * cambre + f, g, 0),
		"tete": Vector3(0.55 * plie - 0.75 * cambre + g, f, g),
		"bras_g": Vector3(-1.1 * plie - 0.25 * cambre + f, 0, -0.75 * plie + 0.55 * cambre),
		"bras_d": Vector3(-1.1 * plie - 0.25 * cambre + g, 0, 0.75 * plie - 0.55 * cambre),
		"avbras_g": Vector3(-1.7 * plie - 0.75 * cambre, 0, 0), "avbras_d": Vector3(-1.7 * plie - 0.75 * cambre, 0, 0),
		"main_g": Vector3(-0.5 * cambre, 0, 0), "main_d": Vector3(-0.5 * cambre, 0, 0),
		"cuisse_g": Vector3(-0.75 * plie - 0.3 * cambre, 0, 0.16), "cuisse_d": Vector3(-0.75 * plie - 0.3 * cambre, 0, -0.16),
		"jambe_g": Vector3(0.95 * plie + 0.55 * cambre, 0, 0), "jambe_d": Vector3(0.95 * plie + 0.55 * cambre, 0, 0),
		"pied_g": Vector3(-0.35 * plie - 0.2 * cambre, 0, 0), "pied_d": Vector3(-0.35 * plie - 0.2 * cambre, 0, 0),
		"bassin": -0.12 * plie - 0.05 * cambre}


func _quatre_pattes(vit: float, dt: float) -> Dictionary:
	var gal := smoothstep(4.0, 9.0, vit)      # au pas, en diagonale ; lancé, il galope : l'avant, puis l'arrière
	var amp := clampf(vit / 6.0, 0.0, 1.0)
	_phase += dt * (3.2 + vit * lerpf(1.25, 0.72, gal))
	var ph := _phase
	var souffle := sin(t * 2.6) * 0.03 * (1.0 - amp)
	var av_g := lerpf(sin(ph), sin(ph), gal)
	var av_d := lerpf(-sin(ph), sin(ph - 0.55), gal)
	var ar_g := lerpf(-sin(ph), sin(ph + 2.5), gal)
	var ar_d := lerpf(sin(ph), sin(ph + 2.0), gal)
	var le_g := maxf(0.0, cos(ph))
	var le_d := lerpf(maxf(0.0, -cos(ph)), maxf(0.0, cos(ph - 0.55)), gal)
	var la_g := lerpf(maxf(0.0, -cos(ph)), maxf(0.0, cos(ph + 2.5)), gal)
	var la_d := lerpf(maxf(0.0, cos(ph)), maxf(0.0, cos(ph + 2.0)), gal)
	var dos := sin(ph + 0.6) * 0.2 * gal * amp      # l'échine se tend et se ramasse
	var pen := 1.32 + dos * 0.5
	var ouv := 0.45 + 0.4 * gal                    # ampleur du pas
	var hauteur := -0.33 + absf(sin(ph)) * 0.09 * gal * amp + souffle * 0.4
	var r := {"hanches": Vector3(pen, 0, 0), "torse": Vector3(0.06 - dos + souffle, 0, sin(ph) * 0.05 * amp),
		"tete": Vector3(-1.3 + dos * 0.4 - souffle, sin(t * 0.8) * 0.25 * (1.0 - amp), 0),
		"bras_g": Vector3(-pen - 0.12 - av_g * ouv * amp, 0, -0.42), "bras_d": Vector3(-pen - 0.12 - av_d * ouv * amp, 0, 0.42),
		"avbras_g": Vector3(0.1 - (0.12 + le_g * 0.9 * amp), 0, -0.12), "avbras_d": Vector3(0.1 - (0.12 + le_d * 0.9 * amp), 0, 0.12),
		"main_g": Vector3(-0.5 + le_g * 0.8 * amp, 0, 0), "main_d": Vector3(-0.5 + le_d * 0.8 * amp, 0, 0),
		"cuisse_g": Vector3(-pen - 0.75 - ar_g * ouv * amp, 0, 0.1), "cuisse_d": Vector3(-pen - 0.75 - ar_d * ouv * amp, 0, -0.1),
		"jambe_g": Vector3(1.5 + la_g * 0.6 * amp, 0, 0), "jambe_d": Vector3(1.5 + la_d * 0.6 * amp, 0, 0),
		"pied_g": Vector3(-0.35 + la_g * 0.5 * amp, 0, 0), "pied_d": Vector3(-0.35 + la_d * 0.5 * amp, 0, 0),
		"echarpe": Vector3(-0.6, 0, sin(t * 7.0) * 0.2), "bassin": hauteur}
	if not h.au_sol:                          # bond : l'avant s'étire, l'arrière traîne
		var m := clampf(h.velocity.y / 9.0, -1.0, 1.0)
		r.hanches = Vector3(pen - 0.35 * m, 0, 0)
		r.bras_g = Vector3(-pen - 1.0, 0, -0.4)
		r.bras_d = Vector3(-pen - 0.8, 0, 0.4)
		r.cuisse_g = Vector3(-pen + 0.75 * maxf(m, 0.0) - 0.4, 0, 0.1)
		r.cuisse_d = Vector3(-pen + 0.55 * maxf(m, 0.0) - 0.4, 0, -0.1)
		r.jambe_g = Vector3(0.7, 0, 0)
		r.jambe_d = Vector3(0.9, 0, 0)
		r.bassin = -0.2
	# coup de patte : une patte avant se lève et balaie, l'autre porte ; en alternance
	if h._coup >= 0 and h._coup_t < _griffe_t - 0.01:
		_cote = -_cote
	_griffe_t = h._coup_t if h._coup >= 0 else 9.0
	if h._coup >= 0:
		var u := clampf(h._coup_t / maxf(h._coup_duree, 0.05), 0.0, 1.0)
		var leve := smoothstep(0.0, 0.3, u) * (1.0 - smoothstep(0.32, 0.6, u))
		var bal := smoothstep(0.3, 0.5, u) * (1.0 - smoothstep(0.75, 1.0, u))
		var c := "g" if _cote > 0.0 else "d"
		r.hanches = Vector3(pen - 0.4 * leve - 0.15 * bal, 0.25 * _cote * (leve - bal), 0)
		r.torse = Vector3(-0.25 * leve + 0.1 * bal, 0.35 * _cote * (leve - bal), 0)
		r["bras_" + c] = (r["bras_" + c] as Vector3).lerp(Vector3(-pen - 1.75, 0, 0.35 * _cote), leve).lerp(Vector3(-pen - 0.85, 0, -1.1 * _cote), bal)
		r["avbras_" + c] = (r["avbras_" + c] as Vector3).lerp(Vector3(-0.9, 0, 0), leve).lerp(Vector3(-0.15, 0, 0), bal)
		r["main_" + c] = (r["main_" + c] as Vector3).lerp(Vector3(-0.7, 0, 0), maxf(leve, bal))
	return r
