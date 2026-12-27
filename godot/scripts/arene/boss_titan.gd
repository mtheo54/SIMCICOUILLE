class_name BossTitan
extends Boss
## BASALTE, la montagne qui s'est levée : un géant de pierres qui flottent les unes au-dessus des autres, tenues par un orage enfermé
## dans sa poitrine. Ses pierres sont faites par code  et portées par le même pantin que les autres boss.
## poing : il écrase devant lui ; eboulis : des rochers tombent autour du héros ; failles : le sol s'ouvre en étoile ;
## Cinq formes (Formes), chacune garde ce qu'avait la précédente : une couronne, deux bras de plus, un volcan dans le dos, puis Orogène,
## toute noire et dorée, dont la poitrine s'ouvre sur celui qui la conduit : un tout petit golem.
## avalanche : des arcs de pierres qui s'éloignent ; martele : quatre coups qui suivent le héros ; coulee : la lave en bandes, dans un
## sens puis dans l'autre ; couronnement : toute l'arène, sauf un quartier.
## orage : la foudre frappe d'abord à ses pieds, puis tout autour. On passe de l'un à l'autre.

const PIERRE := Color(0.28, 0.27, 0.34)
var _coeur: StandardMaterial3D
var _mat_elec: StandardMaterial3D
var _eclats: Array = []                  # nuée de pierres en orbite (double ceinture)
var _eclats_info: Array = []             # [rayon, hauteur, vitesse, inclinaison]
var _arcs_mi: Array[MeshInstance3D] = [] # vrais éclairs 3D crépitant entre les joints !
var _arcs_paires: Array = []             # [noeud_a, offset_a, noeud_b, offset_b]
var _arc_t := 0.0
var _lueurs: Array = []                  # ce qui brille en même temps que le cœur
var _menhirs: Array = []                 # Orogène : une roue de pierres levées, derrière elle
var _petit: Node3D                       # et celui qui la conduit


func _modeler() -> void:
	pantin = Pantin.new()
	add_child(pantin)
	pantin.scale = Vector3.ONE * _g
	var t_bas_alb: Texture2D = load("res://assets/textures/pantheon/basalte_alb.png")
	var t_bas_nrm: Texture2D = load("res://assets/textures/pantheon/basalte_nrm.png")
	var t_bas_em: Texture2D = load("res://assets/textures/pantheon/basalte_em.png")
	var roche := StandardMaterial3D.new()
	roche.albedo_color = [Color(0.34, 0.32, 0.40), Color(0.36, 0.35, 0.44), Color(0.26, 0.24, 0.34), Color(0.22, 0.16, 0.18), Color(0.16, 0.14, 0.20)][forme - 1]
	roche.roughness = 0.88
	roche.albedo_texture = t_bas_alb
	roche.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	roche.uv1_triplanar = true
	roche.uv1_scale = Vector3.ONE * 0.62
	roche.normal_enabled = true
	roche.normal_texture = t_bas_nrm
	roche.normal_scale = 2.0
	roche.emission_enabled = true
	roche.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	roche.emission = [Color(0.30, 0.88, 1.0), Color(0.40, 0.90, 1.0), Color(0.75, 0.45, 1.0), Color(1.0, 0.38, 0.08), Color(1.0, 0.72, 0.18)][forme - 1]
	roche.emission_texture = t_bas_em
	roche.emission_energy_multiplier = 1.65
	var obs := StandardMaterial3D.new()
	obs.albedo_color = Color(0.13, 0.13, 0.18)
	obs.roughness = 0.46
	obs.metallic = 0.42
	obs.albedo_texture = t_bas_alb
	obs.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	obs.uv1_triplanar = true
	obs.uv1_scale = Vector3.ONE * 0.85
	obs.normal_enabled = true
	obs.normal_texture = t_bas_nrm
	obs.normal_scale = 1.8
	obs.emission_enabled = true
	obs.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	obs.emission = Color(0.22, 0.82, 1.0)
	obs.emission_texture = t_bas_em
	obs.emission_energy_multiplier = 1.15
	var mousse := StandardMaterial3D.new()
	mousse.albedo_color = [Color(0.30, 0.46, 0.22), Color(0.76, 0.86, 0.96), Color(0.42, 0.28, 0.62), Color(0.86, 0.32, 0.08), Color(0.94, 0.70, 0.22)][forme - 1]
	mousse.roughness = 0.72
	_coeur = StandardMaterial3D.new()
	var c_base: Color = fiche.couleur
	_coeur.albedo_color = c_base.darkened(0.08)
	_coeur.emission_enabled = true
	_coeur.emission = c_base
	_coeur.emission_energy_multiplier = 1.9
	var c_elec: Color = c_base.lerp(Color(0.28, 0.86, 1.0), 0.55)
	_mat_elec = StandardMaterial3D.new()
	_mat_elec.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat_elec.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mat_elec.albedo_color = Color(0.20, 0.90, 1.0)
	_mat_elec.emission_enabled = true
	_mat_elec.emission = c_elec
	_mat_elec.emission_energy_multiplier = 2.6
	# nom, place de l'articulation, [décalage, largeur, épaisseur, hauteur] de chaque pierre
	for x in [["corps", Vector3(0, 2.86, 0), [[Vector3(0, 0.62, 0), 1.32, 0.98, 0.82], [Vector3(0, -0.52, 0), 0.86, 0.66, 0.62]]],
			["tete", Vector3(0, 4.38, 0.16), []],
			["bras_g", Vector3(1.56, 3.60, 0), []],
			["bras_d", Vector3(-1.56, 3.60, 0), []],
			["pied_g", Vector3(0.68, 1.85, 0), []],
			["pied_d", Vector3(-0.68, 1.85, 0), []]]:
		var n := Node3D.new()
		n.position = x[1]
		for k in (x[2] as Array).size():
			var q: Array = x[2][k]
			_pierre(n, q[0], q[1], q[2], q[3], roche, hash(x[0]) % 900 + k * 7)
		pantin.ajouter(x[0], n)
	# --- TORSE : cage thoracique blindée + épine dorsale + joints d'obsidienne + cœur enfermé ! ---
	var corps: Node3D = pantin.pieces.corps
	_boule(corps, Vector3(0, 0.08, 0.34), 0.46)
	# Cage thoracique de 6 griffes de basalte qui enserrent le cœur électrique
	for c: float in [1.0, -1.0]:
		for k in 3:
			var yy := 0.38 - k * 0.28
			_pierre(corps, Vector3(0.46 * c, yy, 0.68), 0.26, 0.14, 0.12, obs, 500 + k)
			_veine(corps, Vector3(0.58 * c, yy, 0.60), Vector3(0.06, 0.18, 0.06), Vector3(0.2, 0, c * -0.45))
		_pierre(corps, Vector3(0.88 * c, 0.96, 0.08), 0.56, 0.62, 0.34, obs, 520 + int(c))
		_pic(corps, Vector3(1.12 * c, 1.10, 0.05), Vector3(0.5 * c, 0.85, 0.1), 0.24, 0.95, roche, 525 + int(c))
		_pic(corps, Vector3(0.72 * c, 1.18, -0.18), Vector3(0.25 * c, 1.0, -0.2), 0.18, 0.72, mousse, 528 + int(c))
	# Anneaux-joints d'obsidienne (collier du cou + ceinture de taille + attaches d'épaules)
	_anneau(corps, Vector3(0, 1.12, 0.08), 0.54, 0.64, obs, Vector3.ZERO)
	_anneau(corps, Vector3(0, -0.22, 0.0), 0.66, 0.78, obs, Vector3(0.06, 0, 0))
	for k in 5:
		_pic(corps, Vector3(0, 0.88 - k * 0.32, -0.68), Vector3(0, 0.35, -1.0), 0.22 - k * 0.02, 0.68 - k * 0.06, obs if k % 2 == 0 else roche, 540 + k)
	# Petites plaques latérales de flanc + cailloux imbriqués sur le ventre
	for c: float in [1.0, -1.0]:
		for k in 2:
			_pierre(corps, Vector3((0.92 - k * 0.18) * c, 0.18 - k * 0.38, 0.05), 0.30, 0.42, 0.34, roche, 560 + k)
	# --- TÊTE MÉCHANTE : crâne anguleux, arcade sourcilière écrasée, yeux en fente furieuse, crocs & cornes ! ---
	var tete: Node3D = pantin.pieces.tete
	_pierre(tete, Vector3(0, 0.34, 0.02), 0.56, 0.62, 0.64, roche, 600)
	_pierre(tete, Vector3(0, 0.02, 0.16), 0.46, 0.52, 0.28, obs, 601)
	_anneau(tete, Vector3(0, -0.10, -0.02), 0.28, 0.36, _coeur, Vector3.ZERO)
	# Heavy angry brow ridges angled sharply down in center!
	for c: float in [1.0, -1.0]:
		var sourcil := MeshInstance3D.new()
		var bx := BoxMesh.new()
		bx.size = Vector3(0.42, 0.14, 0.34)
		sourcil.mesh = bx
		sourcil.material_override = obs
		sourcil.position = Vector3(0.22 * c, 0.52, 0.48)
		sourcil.rotation = Vector3(0.22, c * -0.18, c * 0.32)
		tete.add_child(sourcil)
		# Slanted glowing angry eyes!
		_veine(tete, Vector3(0.22 * c, 0.37, 0.56), Vector3(0.28, 0.088, 0.08), Vector3(0, c * -0.16, c * 0.28))
		# Cheek jaw armor + fangs + swept-back basalt horns (bien ancrées dans le crâne !)
		_pic(tete, Vector3(0.38 * c, 0.04, 0.34), Vector3(0.3 * c, 0.85, 0.5), 0.11, 0.34, mousse, 610 + int(c))
		_pic(tete, Vector3(0.46 * c, 0.52, -0.05), Vector3(0.62 * c, 0.82, -0.45), 0.18, 0.92, obs, 615 + int(c))
		_pic(tete, Vector3(0.28 * c, 0.56, -0.06), Vector3(0.30 * c, 1.0, -0.28), 0.13, 0.72, _coeur, 618 + int(c))
	for k in 3:
		_pic(tete, Vector3((k - 1) * 0.18, -0.04, 0.48), Vector3(0, 1.0, 0.3), 0.08, 0.22, obs, 622 + k)
	# --- BRAS MASSIFS : joints d'énergie, coudières rocheuses, avant-bras hérissés & gantelets à griffes ! ---
	for c: float in [1.0, -1.0]:
		var br: Node3D = pantin.pieces["bras_g" if c > 0.0 else "bras_d"]
		var gr := 650 if c > 0.0 else 680
		# Joint d'épaule (anneau obsidienne + noyau orageux)
		_anneau(br, Vector3(-0.08 * c, 0.18, 0), 0.30, 0.40, obs, Vector3(0, 0, PI * 0.5))
		_boule(br, Vector3(-0.02 * c, 0.04, 0), 0.19)
		_pierre(br, Vector3(0.18 * c, -0.16, 0), 0.60, 0.58, 0.76, roche, gr + 1)
		_pierre(br, Vector3(0.42 * c, 0.14, 0), 0.40, 0.44, 0.42, obs, gr + 2)
		_pic(br, Vector3(0.54 * c, 0.26, 0.0), Vector3(0.8 * c, 0.75, 0.0), 0.18, 0.72, mousse, gr + 3)
		# Joint de coude (noyau + bague + coudière pointue)
		_boule(br, Vector3(0.28 * c, -0.68, 0), 0.18)
		_anneau(br, Vector3(0.28 * c, -0.68, 0), 0.28, 0.36, obs, Vector3.ZERO)
		_pic(br, Vector3(0.48 * c, -0.70, -0.24), Vector3(0.6 * c, 0.0, -0.8), 0.16, 0.52, obs, gr + 4)
		# Avant-bras cuirassé + veines électriques
		_pierre(br, Vector3(0.32 * c, -1.16, 0.04), 0.48, 0.48, 0.78, roche, gr + 5)
		for k in 2:
			_veine(br, Vector3(0.34 * c, -1.04 - k * 0.26, 0.46), Vector3(0.08, 0.22, 0.06), Vector3(0, 0, c * (0.45 - k * 0.9)))
			_pierre(br, Vector3(0.56 * c, -1.04 - k * 0.26, 0.0), 0.22, 0.34, 0.26, obs, gr + 6 + k)
		# Joint de poignet + poing colossal blindé à 4 griffes de pierre !
		_anneau(br, Vector3(0.34 * c, -1.58, 0.08), 0.32, 0.42, _coeur, Vector3.ZERO)
		_pierre(br, Vector3(0.35 * c, -2.02, 0.12), 0.80, 0.80, 0.90, obs, gr + 9)
		_pierre(br, Vector3(0.35 * c, -1.96, 0.48), 0.64, 0.38, 0.62, roche, gr + 10)
		for fk in 4:
			var ox := (fk - 1.5) * 0.28
			_pic(br, Vector3(0.35 * c + ox, -2.38, 0.38), Vector3(ox * 0.25, -0.85, 0.42), 0.15, 0.62, roche if fk % 2 == 0 else mousse, gr + 12 + fk)
	# --- JAMBES MASSIVES DE TITAN (joints d'obsidienne, genoux orageux, grèves cannelées, sabatons griffus !) ---
	for c: float in [1.0, -1.0]:
		var j: Node3D = pantin.pieces["pied_g" if c > 0.0 else "pied_d"]
		var gr := 700 if c > 0.0 else 730
		_anneau(j, Vector3(0, 0.08, 0), 0.32, 0.42, obs, Vector3.ZERO)
		_pierre(j, Vector3(0, -0.32, 0), 0.56, 0.56, 0.74, roche, gr + 1)
		_pierre(j, Vector3(0.34 * c, -0.06, 0.24), 0.34, 0.28, 0.24, mousse, gr + 2)
		_pierre(j, Vector3(0.42 * c, -0.36, -0.04), 0.26, 0.42, 0.48, obs, gr + 19)
		_boule(j, Vector3(0, -0.82, 0.02), 0.26)
		_anneau(j, Vector3(0, -0.82, 0.02), 0.34, 0.44, obs, Vector3.ZERO)
		_pierre(j, Vector3(0, -0.80, 0.38), 0.46, 0.26, 0.46, obs, gr + 3)
		_pic(j, Vector3(0, -0.78, 0.56), Vector3(0, 0.22, 1.0), 0.18, 0.54, mousse, gr + 4)
		_pierre(j, Vector3(0, -1.28, -0.02), 0.48, 0.50, 0.78, roche, gr + 5)
		for rx in [-0.24, 0.0, 0.24]:
			_pierre(j, Vector3(rx, -1.28, 0.34), 0.12, 0.16, 0.64, obs, gr + 6 + int(rx * 10))
		_veine(j, Vector3(0.28 * c, -1.24, 0.26), Vector3(0.07, 0.46, 0.06), Vector3(0, 0, c * 0.18))
		_anneau(j, Vector3(0, -1.56, 0.05), 0.34, 0.44, _coeur, Vector3.ZERO)
		_pierre(j, Vector3(0, -1.68, 0.16), 0.68, 0.88, 0.38, obs, gr + 12)
		_pic(j, Vector3(0, -1.64, -0.38), Vector3(0, 0.2, -1.0), 0.16, 0.44, mousse, gr + 13)
		for tx in [-0.30, 0.0, 0.30]:
			_pic(j, Vector3(tx, -1.72, 0.68), Vector3(tx * 0.25, -0.08, 1.0), 0.14, 0.52, mousse, gr + 14 + int(tx * 10))
	_parer(roche, mousse)
	# --- NUÉE DE CAILLOUX ORBITANTS (double ceinture magnétique : 20 → 36 pierres !) ---
	var nb_ec := 20 + (forme - 1) * 4
	for i in nb_ec:
		var e := Node3D.new()
		var petit_ec := i % 3 != 0
		_pierre(e, Vector3.ZERO, (0.14 if petit_ec else 0.26) + 0.04 * (i % 3), 0.16 + 0.06 * (i % 2), 0.22 + 0.08 * (i % 3), obs if i % 4 == 0 else roche, i + 200)
		if i % 5 == 0:
			_veine(e, Vector3(0, 0, 0.16), Vector3(0.05, 0.20, 0.05), Vector3.ZERO)
		pantin.racine().add_child(e)
		_eclats.append(e)
		_eclats_info.append([1.95 + 1.05 * (i % 2) + 0.28 * sin(float(i)), 1.2 + 2.8 * fmod(float(i) * 0.37, 1.0), (0.65 if i % 2 == 0 else -0.52) * (0.85 + 0.3 * float(i % 3)), float(i) * 0.9])
	_creer_arcs()
	pantin.habiller(0.075 / (_g * 0.6))


func _anneau(n: Node3D, p: Vector3, r_in: float, r_out: float, mat: Material, rot: Vector3) -> void:
	var mi := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = r_in
	tm.outer_radius = r_out
	tm.rings = 10
	tm.ring_segments = 6
	mi.mesh = tm
	mi.material_override = mat
	mi.position = p
	mi.rotation = rot
	if mat == _coeur or mat == _mat_elec:
		mi.set_meta("sans_contour", true)
	n.add_child(mi)


func _creer_arcs() -> void:
	var p := pantin.pieces
	# Éclairs vivants reliant cœur ↔ épaules ↔ bras ↔ poings ↔ tête ↔ genoux ↔ nuée de pierres !
	_arcs_paires = [
		[p.corps, Vector3(0, 0.15, 0.42), p.bras_g, Vector3(0.0, 0.05, 0.0)],
		[p.corps, Vector3(0, 0.15, 0.42), p.bras_d, Vector3(0.0, 0.05, 0.0)],
		[p.bras_g, Vector3(0.18, -0.1, 0.1), p.bras_g, Vector3(0.32, -1.95, 0.2)],
		[p.bras_d, Vector3(-0.18, -0.1, 0.1), p.bras_d, Vector3(-0.32, -1.95, 0.2)],
		[p.corps, Vector3(0, 0.85, 0.22), p.tete, Vector3(0, 0.12, 0.12)],
		[p.corps, Vector3(0.42, -0.55, 0.1), p.pied_g, Vector3(0, -0.82, 0.12)],
		[p.corps, Vector3(-0.42, -0.55, 0.1), p.pied_d, Vector3(0, -0.82, 0.12)],
		[p.pied_g, Vector3(0, -0.82, 0.24), p.pied_g, Vector3(0, -1.62, 0.34)],
		[p.pied_d, Vector3(0, -0.82, 0.24), p.pied_d, Vector3(0, -1.62, 0.34)],
		[p.corps, Vector3(0.0, 0.18, 0.38), _eclats[0], Vector3.ZERO],
		[p.corps, Vector3(0.0, 0.18, 0.38), _eclats[3], Vector3.ZERO],
		[p.bras_g, Vector3(0.35, -1.95, 0.2), _eclats[6], Vector3.ZERO],
		[p.bras_d, Vector3(-0.35, -1.95, 0.2), _eclats[9], Vector3.ZERO],
	]
	for i in _arcs_paires.size():
		var mi := MeshInstance3D.new()
		mi.mesh = ImmediateMesh.new()
		mi.material_override = _mat_elec
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.set_meta("sans_contour", true)
		pantin.racine().add_child(mi)
		_arcs_mi.append(mi)


func _maj_arcs(fort: float) -> void:
	var rac := pantin.racine()
	var ep := (0.095 + 0.068 * fort)
	for i in _arcs_paires.size():
		var pr: Array = _arcs_paires[i]
		var na: Node3D = pr[0]
		var nb: Node3D = pr[2]
		var mi := _arcs_mi[i]
		var im := mi.mesh as ImmediateMesh
		im.clear_surfaces()
		if not is_instance_valid(na) or not is_instance_valid(nb):
			continue
		var pa := rac.to_local(na.to_global(pr[1] as Vector3))
		var pb := rac.to_local(nb.to_global(pr[3] as Vector3))
		var segs := 5
		var pts: Array[Vector3] = []
		for s in segs + 1:
			var u := float(s) / float(segs)
			var q := pa.lerp(pb, u)
			if s > 0 and s < segs:
				var amp := (0.22 + 0.26 * fort) * sin(u * PI)
				q += Vector3(randf_range(-amp, amp), randf_range(-amp, amp), randf_range(-amp, amp))
			pts.append(q)
		im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
		for s in segs:
			var a := pts[s]
			var b := pts[s + 1]
			var d := (b - a).normalized()
			var c1 := d.cross(Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT).normalized() * ep
			var c2 := d.cross(c1).normalized() * ep
			for cr: Vector3 in [c1, c2]:
				im.surface_add_vertex(a - cr)
				im.surface_add_vertex(a + cr)
				im.surface_add_vertex(b + cr)
				im.surface_add_vertex(a - cr)
				im.surface_add_vertex(b + cr)
				im.surface_add_vertex(b - cr)
		im.surface_end()


## Ce que chaque forme ajoute à la précédente
func _parer(roche: Material, mousse: Material) -> void:
	var p := pantin.pieces
	if forme >= 2:                           # la couronne, les pics d'épaules, les veines qui courent sur les bras
		for i in 9:
			var a := i * TAU / 9.0
			_pic(p.tete, Vector3(sin(a) * 0.42, 0.72, cos(a) * 0.42), Vector3(sin(a) * 0.35, 1, cos(a) * 0.35), 0.13, 0.75 if i % 2 == 0 else 0.45, mousse if i % 2 else roche, i)
		for c: float in [1.0, -1.0]:
			var b: Node3D = p["bras_g" if c > 0.0 else "bras_d"]
			for k in 4:
				_pic(b, Vector3((0.05 + k * 0.14) * c, 0.3, 0.25 - k * 0.2), Vector3((0.15 + k * 0.14) * c, 1, 0.1 - k * 0.1), 0.2, 1.05 - k * 0.18, roche, 20 + k)
			for k in 5:
				_veine(b, Vector3((0.2 + 0.05 * k) * c, 0.1 - k * 0.42, 0.5 + 0.03 * k), Vector3(0.07, 0.34, 0.06), Vector3(0.1 * k, 0, 0.4 if k % 2 else -0.4))
		for k in 3:
			_pierre(p.corps, Vector3((k - 1) * 0.55, 1.1, -0.35), 0.4, 0.4, 0.5 + 0.2 * (k % 2), roche, 90 + k)
	if forme >= 3:                           # deux bras de plus, une mâchoire, des cristaux dans le dos, des écailles de pierre au torse
		for c: float in [1.0, -1.0]:
			var n := Node3D.new()
			n.position = Vector3(1.15 * c, 2.35, 0.15)
			_pierre(n, Vector3(0.2 * c, -0.1, 0), 0.42, 0.42, 0.55, roche, 110)
			_pierre(n, Vector3(0.45 * c, -0.8, 0.1), 0.3, 0.3, 0.6, roche, 111)
			_pierre(n, Vector3(0.55 * c, -1.55, 0.2), 0.55, 0.55, 0.65, roche, 112 + int(c))
			for k in 3:
				_veine(n, Vector3(0.45 * c, -0.5 - k * 0.35, 0.42), Vector3(0.06, 0.24, 0.05), Vector3(0, 0, 0.5 if k % 2 else -0.5))
			pantin.ajouter("avant_g" if c > 0.0 else "avant_d", n)
		_pierre(p.tete, Vector3(0, -0.12, 0.28), 0.42, 0.34, 0.26, roche, 130)
		for k in 9:
			var a := (k - 4) * 0.3
			_pic(p.corps, Vector3(sin(a) * 0.95, 0.75 + 0.2 * cos(k * 2.0), -0.7), Vector3(sin(a), 0.9, -0.8), 0.16, 1.0 + 0.5 * cos(a * 2.0), _coeur if k % 2 else roche, 140 + k)
		for k in 8:
			_pierre(p.corps, Vector3((k % 4 - 1.5) * 0.48, 0.85 - (k / 4) * 1.35, 0.62), 0.24, 0.16, 0.28, roche, 160 + k)
	if forme >= 4:                           # le volcan dans le dos, des cornes, la lave dans toutes les fentes
		for k in 7:
			var a := k * TAU / 7.0
			_pic(p.corps, Vector3(sin(a) * 0.55, 1.15, -0.55 + cos(a) * 0.45), Vector3(-sin(a) * 0.35, 1, -cos(a) * 0.35), 0.38, 1.35, roche, 180 + k)
		_boule(p.corps, Vector3(0, 1.95, -0.55), 0.34)
		for c: float in [1.0, -1.0]:
			for k in 3:
				_pic(p.tete, Vector3((0.45 + k * 0.16) * c, 0.45 + k * 0.2, 0.05), Vector3((1.0 - k * 0.35) * c, 0.5 + k * 0.5, 0.15), 0.17 - k * 0.03, 0.55, roche, 200 + k)
			for k in 4:
				_veine(p["pied_g" if c > 0.0 else "pied_d"], Vector3(0.12 * (k % 2) * c, 0.25 - k * 0.33, 0.44 + 0.05 * k), Vector3(0.08, 0.3, 0.06), Vector3(0, 0, 0.5 if k % 2 else -0.5))
		for k in 12:
			var a := (k - 5.5) * 0.25
			_veine(p.corps, Vector3(sin(a) * 1.1, 0.5 + 0.35 * cos(k * 1.7), cos(a) * 0.86), Vector3(0.07, 0.5, 0.06), Vector3(0, a, 0.6 if k % 2 else -0.6))
	if forme >= 5:                           # Orogène : des ailes de falaises, une roue de menhirs, et la porte de sa poitrine
		for c: float in [1.0, -1.0]:
			var n := Node3D.new()
			n.position = Vector3(0.7 * c, 3.5, -0.8)
			for k in 6:
				_pierre(n, Vector3((0.7 + k * 0.52) * c, 0.75 + k * 0.34 - k * k * 0.05, -0.1 * k), 0.36, 0.14, 1.25 - k * 0.1, roche, 230 + k)
				_veine(n, Vector3((0.7 + k * 0.52) * c, 0.7 + k * 0.34 - k * k * 0.05, 0.12 - 0.1 * k), Vector3(0.07, 0.95 - k * 0.1, 0.05), Vector3.ZERO)
			pantin.ajouter("aile_g" if c > 0.0 else "aile_d", n)
		for k in 12:
			var n := Node3D.new()
			_pierre(n, Vector3.ZERO, 0.24, 0.17, 0.75, roche, 250 + k)
			_veine(n, Vector3(0, 0, 0.16), Vector3(0.07, 0.6, 0.05), Vector3.ZERO)
			pantin.racine().add_child(n)
			_menhirs.append(n)
		for k in 10:
			var a := k * TAU / 10.0
			_pierre(p.corps, Vector3(sin(a) * 0.72, 0.1 + cos(a) * 0.72, 0.72), 0.16, 0.14, 0.2, mousse, 270 + k)
		_petit = Node3D.new()                    # assis devant le cœur : le premier de tous, pas plus haut qu'un genou
		_petit.position = Vector3(0, -0.12, 1.0)
		p.corps.add_child(_petit)
		var gris := StandardMaterial3D.new()
		gris.albedo_color = PIERRE
		gris.emission_enabled = true
		gris.emission = Color(0.24, 0.22, 0.22)
		_pierre(_petit, Vector3(0, 0.12, 0), 0.16, 0.13, 0.17, gris, 1)
		_pierre(_petit, Vector3(0, 0.33, 0.02), 0.1, 0.1, 0.11, gris, 2)
		for c: float in [1.0, -1.0]:
			_pierre(_petit, Vector3(0.2 * c, 0.1, 0.04), 0.07, 0.07, 0.12, gris, 3)
			_pierre(_petit, Vector3(0.08 * c, -0.07, 0.05), 0.07, 0.09, 0.09, gris, 4)
			_boule(_petit, Vector3(0.04 * c, 0.35, 0.115), 0.02)


## Un pic : quatre pans et une pointe, dans la direction d
func _pic(n: Node3D, p: Vector3, d: Vector3, r: float, h: float, mat: Material, graine: int) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var y := d.normalized()
	var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
	var z := x.cross(y)
	for i in 5:
		var a := i * TAU / 5.0 + graine
		var b := (i + 1) * TAU / 5.0 + graine
		st.add_vertex((x * cos(a) + z * sin(a)) * r)
		st.add_vertex(y * h)
		st.add_vertex((x * cos(b) + z * sin(b)) * r)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	mi.position = p
	if mat == _coeur:
		mi.set_meta("sans_contour", true)
	n.add_child(mi)


## Une fente où l'on voit ce qui brûle dedans
func _veine(n: Node3D, p: Vector3, t: Vector3, rot: Vector3) -> void:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = t
	mi.mesh = b
	mi.material_override = _coeur
	mi.position = p
	mi.rotation = rot
	mi.set_meta("sans_contour", true)
	n.add_child(mi)


## Une pierre taillée à facettes : largeur, épaisseur et hauteur sont des rayons
func _pierre(n: Node3D, p: Vector3, l: float, e: float, h: float, mat: Material, graine: int) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = graine
	var pts := []
	for i in 5:
		var rang := []
		var a := PI * i / 4.0
		for k in 7:
			var b := k * TAU / 7.0 + i * 0.45
			var g := 1.0 if i in [0, 4] else r.randf_range(0.86, 1.14)
			rang.append(Vector3(sin(a) * cos(b) * l, signf(cos(a)) * pow(absf(cos(a)), 0.7) * h * 0.62, sin(a) * sin(b) * e) * g)
		pts.append(rang)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)                  # facettes franches
	for i in 4:
		for k in 7:
			var q := [pts[i][k], pts[i][(k + 1) % 7], pts[i + 1][(k + 1) % 7], pts[i + 1][k]]
			for t in ([[0, 2, 1], [0, 3, 2]] if i > 0 and i < 3 else ([[0, 3, 2]] if i == 0 else [[0, 2, 1]])):
				for j in t:
					st.add_vertex(q[j])
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	mi.position = p
	n.add_child(mi)


func _boule(n: Node3D, p: Vector3, r: float) -> void:
	var mi := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = 14
	s.rings = 7
	mi.mesh = s
	mi.material_override = _coeur
	mi.position = p
	mi.set_meta("sans_contour", true)
	n.add_child(mi)


func animer(vit: float) -> void:
	var p := pantin
	var a := _at
	_phase += (_t - _t_phase) * (1.5 + vit * 1.2 / _g)
	_t_phase = _t
	var pas := sin(_phase)
	var marche := clampf(vit / 2.5, 0.0, 1.0)
	var cote := signf(cos(_phase))
	if cote != _cote:
		_cote = cote
		if marche > 0.5 and action == "":
			pas_lourd(cote)
	var dort := 1.0 if etat == "dort" else 0.0
	var bas := Vector3(0, -1.0 * dort, 0)
	var souffle := sin(_t * 1.3) * 0.06
	var arme := 0.0
	var leve := 0.0
	var f_mult := 1.25 if fureur else 1.0
	var frappe := 0.0
	match action:
		"poing":
			arme = PosesBoss._c(0.0, 0.55, 0.88, 0.98, a)
			frappe = PosesBoss._c(0.92, 1.0, 1.32, 1.75, a)
		"eboulis": leve = PosesBoss._c(0.0, 0.45, 2.2, 2.8, a)
		"failles":
			arme = PosesBoss._c(0.0, 0.42, 0.55, 0.66, a)
			frappe = PosesBoss._c(0.60, 0.68, 1.05, 1.4, a)
		"orage": leve = PosesBoss._c(0.0, 0.52, 2.6, 3.2, a)
		"avalanche":
			arme = PosesBoss._c(0.0, 0.45, 0.66, 0.82, a)
			frappe = PosesBoss._c(0.75, 0.84, 1.15, 1.5, a)
		"martele":
			arme = maxf(sin(a * TAU / 0.7), 0.0) if a < 2.9 else 0.0
			frappe = maxf(-sin(a * TAU / 0.7), 0.0) if a < 2.9 else 0.0
		"coulee": leve = PosesBoss._c(0.0, 0.5, 2.8, 3.4, a)
		"couronnement": leve = PosesBoss._c(0.0, 0.68, 3.4, 4.0, a)
	# Squash & Stretch façon Megabonk / ULTRAKILL : tassement à l'armement, étirement foudroyant à la frappe !
	var ech_t := Vector3(1.0 + 0.16 * frappe - 0.09 * leve + 0.10 * arme,
			1.0 - 0.18 * frappe + 0.14 * leve - 0.12 * arme,
			1.0 + 0.18 * frappe - 0.08 * leve + 0.10 * arme)
	p.poser("corps", Vector3(0.18 * marche * f_mult - 0.30 * arme + 0.44 * frappe + 0.35 * dort, pas * 0.12 * marche, 0), bas + Vector3(0, souffle + 0.4 * leve - 0.25 * frappe, 0), ech_t)
	p.poser("tete", Vector3(0.5 * dort - 0.32 * leve + 0.22 * frappe, sin(_t * 0.6) * 0.2, 0), bas * 1.2 + Vector3(0, souffle * 1.8 + 0.6 * leve - 0.2 * frappe, 0))
	p.poser("bras_g", Vector3(pas * 0.52 * marche * f_mult - 2.65 * arme + 0.55 * frappe - 2.7 * leve, 0, 0.12 + 0.35 * leve), bas * 1.1 + Vector3(0.1 * leve, souffle * 1.4, 0))
	p.poser("bras_d", Vector3(-pas * 0.52 * marche * f_mult - 2.65 * arme + 0.55 * frappe - 2.7 * leve, 0, -0.12 - 0.35 * leve), bas * 1.1 + Vector3(-0.1 * leve, souffle * 1.4, 0))
	p.poser("pied_g", Vector3(-pas * 0.68 * marche * f_mult - 0.22 * frappe, 0, 0), Vector3(0, maxf(pas, 0.0) * 0.38 * marche, -pas * 0.42 * marche))
	p.poser("pied_d", Vector3(pas * 0.68 * marche * f_mult + 0.22 * frappe, 0, 0), Vector3(0, maxf(-pas, 0.0) * 0.38 * marche, pas * 0.42 * marche))
	if forme >= 3:                           # les bras du bas frappent à contretemps de ceux du haut
		var contre := maxf(-sin(a * TAU / 0.7), 0.0) if action == "martele" and a < 2.9 else arme * 0.5
		p.poser("avant_g", Vector3(-pas * 0.35 * marche - 0.35 - 1.9 * contre - 1.2 * leve, 0, 0.1 + 0.5 * leve), bas * 1.1 + Vector3(0, souffle, 0))
		p.poser("avant_d", Vector3(pas * 0.35 * marche - 0.35 - 1.9 * contre - 1.2 * leve, 0, -0.1 - 0.5 * leve), bas * 1.1 + Vector3(0, souffle, 0))
	if forme >= 5:
		var bat := sin(_t * 0.9) * 0.08 + 0.35 * leve - 0.5 * dort
		p.poser("aile_g", Vector3(0, -0.25, bat), bas)
		p.poser("aile_d", Vector3(0, 0.25, -bat), bas)
		for i in _menhirs.size():
			var g := i * TAU / _menhirs.size() + _t * (0.15 + leve * 1.2)
			(_menhirs[i] as Node3D).position = Vector3(cos(g) * 2.9, 4.0 + sin(g) * 2.9 + bas.y, -1.5)
			(_menhirs[i] as Node3D).rotation = Vector3(0, 0, g - PI * 0.5)
		_petit.position.y = -0.12 + absf(sin(_t * (7.0 if action != "" else 2.0))) * 0.05       # il s'agite quand elle frappe
		_petit.rotation.z = sin(_t * 3.0) * 0.12
	if forme >= 4 and etat == "combat" and randf() < 0.06:
		Vfx.gerbe(get_parent(), p.pieces.corps.global_position + Vector3.UP * 2.0 * _g, "poussiere", 5, _g * 0.35)
	for i in _eclats.size():
		var inf: Array = _eclats_info[i]
		var g: float = float(inf[3]) + _t * (float(inf[2]) + leve * 1.8)
		(_eclats[i] as Node3D).position = Vector3(cos(g) * float(inf[0]), float(inf[1]) + sin(_t * 1.1 + i) * 0.55 + bas.y, sin(g) * float(inf[0]))
		(_eclats[i] as Node3D).rotation = Vector3(_t * 0.8 + i, _t * 0.5, i * 0.3)
	_arc_t -= get_process_delta_time()
	if _arc_t <= 0.0:
		_arc_t = 0.055 if (fureur or maxf(leve, arme) > 0.2) else 0.085
		_maj_arcs(clampf(maxf(leve, arme) + (0.6 if fureur else 0.0), 0.0, 1.0))
	_coeur.emission_energy_multiplier = 0.4 if dort > 0.0 else 1.8 + sin(_t * (11.0 if fureur else 3.5)) * 0.6 + 2.2 * maxf(leve, arme)


func _titan(_vers: Vector3, plat: float) -> Vector3:
	var foudre: Color = fiche.couleur
	match action:
		"poing":
			for k in (2 if fureur else 1):
				if _passe(0.1 + k * 0.9):
					_dir = Vector3(joueur.global_position.x - global_position.x, 0, joueur.global_position.z - global_position.z).normalized()
					_zone(global_position + _dir * minf(plat, 4.2 * _g), 3.6, 0.95, 1.4, func(q: Vector3): _choc_sol(q, 3.4))
		"eboulis":
			for k in (12 if fureur else 8):
				if _passe(0.6 + k * 0.17):
					var q0 := Danger.au_sol(joueur.global_position + (Vector3(randf_range(-6, 6), 0, randf_range(-6, 6)) * _z if k % 3 else Vector3.ZERO))
					_zone(q0, 2.1, 1.15, 1.0, func(q: Vector3): _choc_sol(q, 1.9), 3.0)
					var bloc := Node3D.new()
					var m := StandardMaterial3D.new()
					m.albedo_color = PIERRE
					_pierre(bloc, Vector3.ZERO, 1.3, 1.2, 1.5, m, k + 400)
					var dt := 1.15 * _l / (1.15 if fureur else 1.0)
					Danger.tir(get_parent(), q0 + Vector3.UP * (4.0 + 9.0 * dt * dt), Vector3.DOWN * 4.0 / dt, 0.0, null, foudre, {"gravite": 18.0, "taille": 0.8, "vie": dt + 0.05, "modele": bloc, "trainee": false})
		"failles":
			for v in (2 if fureur else 1):
				if _passe(0.15 + v * 1.0):
					_dir = Vector3(joueur.global_position.x - global_position.x, 0, joueur.global_position.z - global_position.z).normalized()
					var n := 5 if v == 0 else 4
					for i in n:
						var d := _dir.rotated(Vector3.UP, (i - (n - 1) * 0.5) * 0.42)
						var de := global_position + d * _rayon()
						Danger.bande(get_parent(), de, d, 34.0, 1.5 * _z, 0.95 * _l, _degats * 1.2, joueur, func(q: Vector3):
							for k in 7:
								_piques(Danger.au_sol(q + d * (3.0 + k * 4.6)), 1.2, foudre, 4, 1.8), 1.5)
					Bruits.jouer(self, "craque", global_position, 0.45, 6.0)
		"orage":
			# au plus près d'abord, puis tout autour : on s'éloigne, puis on revient
			if _passe(0.4):
				Bruits.jouer(self, "charge", global_position, 0.6, 5.0)
				_zone(global_position, 7.4, 1.1, 1.4, func(q: Vector3): _foudroyer(q, 5.0, 8), 6.0)
			if _passe(1.7):
				var n := 14
				for i in n:
					var a := i * TAU / n
					_zone(global_position + Vector3(cos(a), 0, sin(a)) * 10.4 * _z, 3.0, 1.1, 1.2, func(q: Vector3): _foudroyer(q, 1.5, 1), 6.0)
			if fureur and _passe(2.6):
				_zone(joueur.global_position, 2.6, 0.9, 1.2, func(q: Vector3): _foudroyer(q, 1.0, 2), 6.0)
		"avalanche":
			for k in 4:
				if _passe(0.4 + k * 0.42):
					var r := _rayon() + (3.0 + k * 4.0) * _z
					var n := maxi(int(TAU * r / (5.4 * _z)), 7)
					var trou := randi() % n
					for i in n:
						if i == trou or i == (trou + n / 2) % n:
							continue             # deux trous, face à face
						var g := i * TAU / n + k * 0.5
						_zone(global_position + Vector3(cos(g), 0, sin(g)) * r, 2.2, 0.95, 1.1, func(q: Vector3): _piques(q, 1.6, foudre, 3, 2.0), 3.0)
					Bruits.jouer(self, "craque", global_position, 0.5, 4.0)
		"martele":
			for k in (5 if fureur else 4):
				if _passe(0.1 + k * 0.62):
					_dir = Vector3(joueur.global_position.x - global_position.x, 0, joueur.global_position.z - global_position.z).normalized()
					_zone(joueur.global_position, 2.7, 0.8, 1.0, func(q: Vector3): _choc_sol(q, 2.5))
		"coulee":
			for v in 2:
				if _passe(0.4 + v * 1.5):
					var d := _dir if v == 0 else _dir.cross(Vector3.UP)
					var w := d.cross(Vector3.UP)
					var c := maison
					for i in 7:
						var ec := (i - 3) * 4.6 * _z + (joueur.global_position - c).dot(w) * (0.0 if v == 0 else 0.15)
						Danger.bande(get_parent(), c + w * ec - d * 44.0, d, 88.0, 1.25 * _z, 1.2 * _l / (1.15 if fureur else 1.0), _degats * 1.1, joueur, func(q: Vector3):
							for m in 9:
								Vfx.gerbe(get_parent(), Danger.au_sol(q + d * (8.0 + m * 9.0)) + Vector3.UP * 0.5, "etincelles", 14, 2.2, foudre), 1.5)
					Bruits.jouer(self, "souffle_feu", global_position, 0.6, 4.0)
		"couronnement":
			for v in (2 if fureur else 1):
				if _passe(0.5 + v * 1.7):
					var libre := randi() % 12
					for i in 12:
						if i == libre or i == (libre + 1) % 12:
							continue             # le quartier épargné : deux parts sur douze
						var g := i * TAU / 12.0
						var d := Vector3(cos(g), 0, sin(g))
						for m in 4:
							var r := _rayon() + 2.0 + m * 10.0
							Danger.zone(get_parent(), global_position + d * r, clampf(r * 0.27, 3.0, 11.0), (1.7 if fureur else 1.9) * _l, _degats * 1.5, joueur, func(q: Vector3): _foudroyer(q, 1.5, 1), 5.0)
					Bruits.jouer(self, "charge", global_position, 0.45, 7.0)
	return Vector3.ZERO


## Orogène tombée, il ne reste que lui : le petit golem saute à terre, salue et s'en va
func _exploser() -> void:
	if _petit:
		_descendre(_petit, 4.0, 0.7)
	super()


func _foudroyer(q: Vector3, r: float, n: int) -> void:
	for i in n:
		var p := q + Vector3(randf_range(-r, r), 0, randf_range(-r, r)) * _z * (0.0 if i == 0 else 1.0)
		if magie:
			magie.faisceau(p + Vector3(randf_range(-4, 4), 38.0, randf_range(-4, 4)), p, 0.5 * _z, fiche.couleur, 0.25, 4.0)
	Vfx.gerbe(get_parent(), q + Vector3.UP * 0.4, "etincelles", 24, 1.4, fiche.couleur)
	Bruits.jouer(self, "tonnerre", q, randf_range(1.2, 1.5), -2.0)
	_trembler(0.5, q)
