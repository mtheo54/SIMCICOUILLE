class_name FilOr
extends Node3D
## Le fil d'or : il sort de la poitrine du héros et mène à la suite de l'histoire (Trame), en haut comme en bas.
## Le chemin est cherché dans un fil d'exécution à part, sur une grille de 5 m : il évite les murs, l'eau profonde et les
## falaises, préfère les routes, passe par les portes du village et par les rues de la ville. Le ruban flotte à hauteur de taille.

const PAS := 5.0
const VUE := 62.0                        # longueur de fil visible
const JAUNE := Color(1.0, 0.8, 0.16)

var monde: Node
var but := Vector3.INF
var chemin := PackedVector3Array()       # du héros au but, tous les 2 m, au ras du sol
var _reste := PackedFloat32Array()       # distance qui reste jusqu'au but, pour chaque point
var _ici := 0                            # où en est le héros sur ce chemin
var _grilles := {}                       # "haut" ou "bas" → [AStarGrid2D, graine]
var _tache := -1
var _demande := 0
var _pour := Vector3.INF                 # le but du chemin affiché
var _pour_bas := false
var _t := 0.0
var _age := 0.0
var _a := 0.0
var _mi: MeshInstance3D
var _mat: ShaderMaterial
var _phare: MeshInstance3D
var _mat_phare: ShaderMaterial


func _ready() -> void:
	top_level = true
	_mi = MeshInstance3D.new()
	_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mat = ShaderMaterial.new()
	_mat.shader = Shader.new()
	# NORMAL porte la direction du fil ; UV.x la distance qui reste (la lumière court vers le but), UV.y le côté
	_mat.shader.code = """shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform float a = 1.0;
uniform float jour = 1.0;
varying float fondu;
void vertex() {
	vec3 v = CAMERA_POSITION_WORLD - VERTEX;
	fondu = COLOR.a * smoothstep(0.8, 3.0, length(v));
	VERTEX += normalize(cross(NORMAL, normalize(v)) + vec3(0.0001)) * UV.y * 0.36;
}
void fragment() {
	float d = abs(UV.y);
	float coeur = smoothstep(0.34, 0.26, d);
	float trait = smoothstep(0.52, 0.44, d) * jour;        // en plein jour, un bord sombre : sinon il se perd sur les pavés
	float halo = pow(1.0 - d, 2.2);
	float onde = pow(0.5 + 0.5 * sin(UV.x * 0.55 + TIME * 5.0), 6.0);
	ALBEDO = mix(mix(vec3(1.0, 0.6, 0.02), vec3(0.42, 0.17, 0.0), trait), mix(vec3(1.0, 0.72, 0.03) * (1.0 + jour * 0.25), vec3(1.3, 1.2, 0.75), onde), coeur);
	ALPHA = clamp(max(coeur, trait * 0.85) + halo * (0.3 + 0.45 * onde), 0.0, 1.0) * fondu * a;
}"""
	_mi.material_override = _mat
	add_child(_mi)
	_phare = MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 0.9
	c.bottom_radius = 0.6
	c.height = 26.0
	c.radial_segments = 14
	c.cap_top = false
	c.cap_bottom = false
	_phare.mesh = c
	_mat_phare = Quetes.lumiere(JAUNE, 0.4)
	_phare.material_override = _mat_phare
	_phare.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_phare.visible = false
	add_child(_phare)


func _exit_tree() -> void:
	if _tache >= 0:
		WorkerThreadPool.wait_for_task_completion(_tache)
		_tache = -1


func oublier() -> void:
	chemin = PackedVector3Array()
	_reste = PackedFloat32Array()
	_pour = Vector3.INF
	_demande += 1


# ---------------------------------------------------------------- la grille

func _cle() -> String:
	return "bas" if monde.en_bas else "haut"


static func _grille_haut(gen: GenMonde, batis: Array) -> AStarGrid2D:
	var n := int(GenMonde.TAILLE * 0.5 / PAS) - 3
	var g := AStarGrid2D.new()
	g.region = Rect2i(-n, -n, n * 2 + 1, n * 2 + 1)
	g.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	g.update()
	for j in range(-n, n + 1):
		for i in range(-n, n + 1):
			var x := i * PAS
			var z := j * PAS
			var c := Vector2i(i, j)
			var h := gen.hauteur(x, z)
			var poids := 2.0
			if h < GenMonde.NIVEAU_EAU - 0.2:
				poids = 14.0
			else:
				var p := gen.pente(x, z)
				if p > 0.55:
					poids += (p - 0.55) * 30.0
				elif gen.marque[gen.idx(x, z)] in [1, 2, 3]:
					poids = 1.0
			g.set_point_weight_scale(c, minf(poids, 60.0))
			var r := Vector2(x, z).length()
			if r > GenMonde.R_VILLE - 6.0 and r < GenMonde.R_VILLE + 5.0:
				g.set_point_solid(c)
	# les portes percent le rempart
	for p in gen.portes:
		var o: Vector2 = p[0]
		var d := o.normalized()
		for k in range(-14, 15):
			for c in [-2.4, 0.0, 2.4]:             # assez large pour que la grille y passe en biais
				var q: Vector2 = o + d * k + d.orthogonal() * c
				g.set_point_solid(Vector2i(roundi(q.x / PAS), roundi(q.y / PAS)), false)
	# le marché : les étals et le puits, qu'aucun rayon de bâtiment ne signale (Monde._ville)
	batis.append([Vector2(0, 18), 2.0])
	for k in 7:
		var a := k * TAU / 7 + 0.2
		batis.append([Vector2(0, 18) + Vector2(sin(a), cos(a)) * 13.0, 2.6])
	for b in batis:
		var o: Vector2 = b[0]
		var r := float(b[1])
		if b.size() > 2 or r > 13.5 or absf(o.length() - GenMonde.R_VILLE) < 14.0:
			continue                           # une clairière de boss, la place : on y marche
		for j in range(floori((o.y - r) / PAS), ceili((o.y + r) / PAS) + 1):
			for i in range(floori((o.x - r) / PAS), ceili((o.x + r) / PAS) + 1):
				var c := Vector2i(i, j)
				if g.is_in_boundsv(c) and Vector2(i, j).distance_to(o / PAS) * PAS < r + 0.8:
					g.set_point_solid(c)
	return g


static func _grille_bas() -> AStarGrid2D:
	var i0 := roundi(Plan.COIN.x / PAS)
	var j0 := roundi(Plan.COIN.y / PAS)
	var g := AStarGrid2D.new()
	g.region = Rect2i(i0, j0, Plan.NX, Plan.NZ)
	g.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	g.update()
	for j in Plan.NZ:
		for i in Plan.NX:
			var k := j * Plan.NX + i
			var c := Vector2i(i0 + i, j0 + j)
			if i < 2 or j < 2 or i > Plan.NX - 3 or j > Plan.NZ - 3:
				g.set_point_solid(c)
				continue
			if Plan.pres[k] != 0 and Plan.ville(c.x * PAS, c.y * PAS) >= 0:
				if Cite.dans_ilot(c.x * PAS, c.y * PAS):
					g.set_point_solid(c)
				continue
			var p := Vector2(Plan.alt[k + 1] - Plan.alt[k - 1], Plan.alt[k + Plan.NX] - Plan.alt[k - Plan.NX]).length() / (2.0 * PAS)
			var poids := 1.0 if Plan.rd[k] < 6.0 else 1.6
			if p > 0.5:
				poids += (p - 0.5) * 25.0
			g.set_point_weight_scale(c, minf(poids, 60.0))
	return g


## La case libre la plus proche
static func _libre(g: AStarGrid2D, c: Vector2i) -> Vector2i:
	c = c.clamp(g.region.position, g.region.end - Vector2i.ONE)
	for r in 14:
		var mieux := Vector2i.MAX
		var dm := 1e9
		for j in range(-r, r + 1):
			for i in range(-r, r + 1):
				if maxi(absi(i), absi(j)) != r:
					continue
				var q := c + Vector2i(i, j)
				if g.is_in_boundsv(q) and not g.is_point_solid(q) and Vector2(i, j).length() < dm:
					dm = Vector2(i, j).length()
					mieux = q
		if mieux != Vector2i.MAX:
			return mieux
	return c


## Dans le fil à part : la grille si elle manque, puis le chemin, puis on l'adoucit
func _chercher(numero: int, cle: String, gen: GenMonde, batis: Array, a: Vector2, b: Vector2) -> void:
	var graine := gen.graine if cle == "haut" else 0
	if not _grilles.has(cle) or _grilles[cle][1] != graine:
		_grilles[cle] = [_grille_haut(gen, batis) if cle == "haut" else _grille_bas(), graine]
	var g: AStarGrid2D = _grilles[cle][0]
	var ids := g.get_id_path(_libre(g, Vector2i((a / PAS).round())), _libre(g, Vector2i((b / PAS).round())), true)
	var pts := PackedVector2Array()
	for c in ids:
		pts.append(Vector2(c) * PAS)
	if pts.is_empty():
		pts = PackedVector2Array([a, b])
	pts[0] = a
	if pts[-1].distance_to(b) < 45.0:
		pts.append(b)
	for tour in 10:
		var avant := pts.duplicate()
		for i in range(1, pts.size() - 1):
			var q := (avant[i - 1] + avant[i] * 2.0 + avant[i + 1]) * 0.25
			var c := Vector2i((q / PAS).round())
			if g.is_in_boundsv(c) and not g.is_point_solid(c):
				pts[i] = q
	var fin := PackedVector3Array()
	for i in pts.size() - 1:
		var n := maxi(ceili(pts[i].distance_to(pts[i + 1]) / 2.0), 1)
		for k in n:
			var q := pts[i].lerp(pts[i + 1], float(k) / n)
			fin.append(Vector3(q.x, _sol(gen, cle, q), q.y))
	fin.append(Vector3(pts[-1].x, _sol(gen, cle, pts[-1]), pts[-1].y))
	_recevoir.call_deferred(numero, fin)


static func _sol(gen: GenMonde, cle: String, q: Vector2) -> float:
	return maxf(gen.hauteur(q.x, q.y), GenMonde.NIVEAU_EAU) if cle == "haut" else Envers.FOND + Cite.sol_net(q.x, q.y)


func _recevoir(numero: int, l: PackedVector3Array) -> void:
	WorkerThreadPool.wait_for_task_completion(_tache)
	_tache = -1
	if numero != _demande:
		return
	chemin = _contourner(l)
	_ici = 0
	_reste.resize(l.size())
	var d := 0.0
	for i in range(l.size() - 1, -1, -1):
		if i < l.size() - 1:
			d += l[i].distance_to(l[i + 1])
		_reste[i] = d


## La grille est grossière : là où le fil frôle encore un mur ou un arbre, on l'écarte
func _contourner(l: PackedVector3Array) -> PackedVector3Array:
	var esp := get_world_3d().direct_space_state
	var bord := {}                           # le côté choisi une fois pour toutes, sinon il hésite
	for tour in 6:
		var pousse := {}
		for i in range(1, l.size()):
			var q := PhysicsRayQueryParameters3D.create(l[i - 1] + Vector3.UP * 1.3, l[i] + Vector3.UP * 1.3, 1)
			q.hit_back_faces = true
			var r := esp.intersect_ray(q)
			if r.is_empty() or absf((r.normal as Vector3).y) > 0.5:
				continue
			# toujours de côté : reculer devant un tronc ne le contourne pas
			var n := (l[i] - l[i - 1]).cross(Vector3.UP).normalized()
			if not bord.has(i):
				var s := signf(n.dot(r.normal) + 0.001)
				if absf(n.dot(r.normal)) < 0.4:
					var q2 := PhysicsRayQueryParameters3D.create(l[i - 1] + n * s * 2.5 + Vector3.UP * 1.3, l[i] + n * s * 2.5 + Vector3.UP * 1.3, 1)
					if not esp.intersect_ray(q2).is_empty():
						s = -s
				for k in range(-3, 4):
					bord[i + k] = bord.get(i + k, s)
			n *= float(bord[i])
			for k in range(-3, 4):
				var j := i + k
				if j > 0 and j < l.size() - 1:
					pousse[j] = (pousse.get(j, Vector3.ZERO) as Vector3) + n * (1.5 - 0.35 * absi(k))
		if pousse.is_empty():
			break
		for j in pousse:
			var p := l[j] + (pousse[j] as Vector3).limit_length(1.8)
			l[j] = Vector3(p.x, _sol(monde.gen, _cle(), Vector2(p.x, p.z)), p.z)
	return l


# ---------------------------------------------------------------- le ruban

func _process(dt: float) -> void:
	if monde == null or monde.heros == null:
		return
	var o: Vector3 = monde.heros.global_position
	var voulu: bool = but != Vector3.INF and bool(Qualite.o.fil_or) and not monde.heros.face_boss and not monde.libre and not monde.envers.occupe and not monde.heros.fige
	_a = move_toward(_a, 1.0 if voulu else 0.0, dt * 2.0)
	_mi.visible = _a > 0.01 and not chemin.is_empty()
	_phare.visible = _a > 0.01 and but != Vector3.INF and o.distance_to(but) > 7.0 and o.distance_to(but) < 320.0
	if _phare.visible:
		_phare.global_position = but + Vector3.UP * 12.0
	_mat.set_shader_parameter("a", _a)
	_mat.set_shader_parameter("jour", 0.0 if monde.en_bas else 1.0)
	if not voulu:
		return
	_age += dt
	_t -= dt
	if _t > 0.0:
		return
	_t = 0.1
	var loin := _avancer(o)
	if _tache < 0 and (chemin.is_empty() or _pour.distance_to(but) > 3.0 or _pour_bas != monde.en_bas or (loin > 13.0 and _age > 1.0) or _age > 45.0):
		if _pour_bas != monde.en_bas:
			chemin = PackedVector3Array()
		_pour = but
		_pour_bas = monde.en_bas
		_age = 0.0
		_demande += 1
		if monde.en_bas and not Plan.fait:
			return
		_tache = WorkerThreadPool.add_task(_chercher.bind(_demande, _cle(), monde.gen, monde._batis.duplicate(), Vector2(o.x, o.z), Vector2(but.x, but.z)))
	_tracer(o)


## Avance le long du chemin avec le héros ; rend sa distance au fil
func _avancer(o: Vector3) -> float:
	var dm := INF
	var mieux := _ici
	for i in range(maxi(_ici - 6, 0), mini(_ici + 30, chemin.size())):
		var d := Vector2(chemin[i].x - o.x, chemin[i].z - o.z).length()
		if d < dm:
			dm = d
			mieux = i
	_ici = mieux
	return dm


func _tracer(o: Vector3) -> void:
	if chemin.size() < 2:
		return
	var pts := PackedVector3Array([o + Vector3.UP * 1.05])
	var reste := PackedFloat32Array([_reste[_ici] + 1.0])
	var long := 0.0
	for i in range(mini(_ici + 1, chemin.size() - 1), chemin.size()):
		# il flotte, un peu plus haut là où le sol bombe entre deux points
		var p := chemin[i] + Vector3.UP * (0.85 + 0.12 * sin(_reste[i] * 0.35))
		if pts.size() == 1 and p.distance_to(pts[0]) < 0.8:
			continue
		long += p.distance_to(pts[-1])
		pts.append(p)
		reste.append(_reste[i])
		if long > VUE:
			break
	if pts.size() < 2:
		_mi.visible = false
		return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var fait := 0.0
	for i in pts.size():
		var d := (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized()
		if i > 0:
			fait += pts[i].distance_to(pts[i - 1])
		for s in [-1.0, 1.0]:
			st.set_normal(d)
			st.set_uv(Vector2(reste[i], s))
			st.set_color(Color(1, 1, 1, smoothstep(0.2, 2.0, fait) * smoothstep(VUE, VUE * 0.6, fait)))
			st.add_vertex(pts[i])
	_mi.mesh = st.commit()
	_mi.custom_aabb = AABB(o - Vector3.ONE * 90.0, Vector3.ONE * 180.0)
