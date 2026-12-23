class_name Danger
extends RefCounted
## Attaques à distance des monstres et des boss, toujours annoncées : zones rouges au sol qui se remplissent
## avant de frapper, projectiles lents, piques qui jaillissent du sol. Un saut ou un dash suffit à les éviter.

const ROUGE := Color(1.0, 0.12, 0.1)

static var relief: GenMonde              # sol du monde ; null dans l'arène (sol plat)
static var _shader: Shader
static var _pic: Mesh


static var ville := false                # vrai dans la ville du dessous : le sol est celui des rues


static var face := false                 # vrai chez Monsieur Lune


static func sol(x: float, z: float) -> float:
	if face:
		return FaceCachee.sol(x, z)
	if ville:
		return Envers.FOND + Cite.sol_net(x, z)
	return relief.hauteur(x, z) if relief else 0.0


static func au_sol(p: Vector3) -> Vector3:
	return Vector3(p.x, sol(p.x, p.z), p.z)


## Zone annoncée : elle se remplit pendant « delai » puis frappe le héros s'il y est encore (à moins de « haut » du sol)
static func zone(parent: Node, p: Vector3, rayon: float, delai: float, degats: float, joueur: Node3D, fin := Callable(), haut := 1.5, couleur := ROUGE) -> Zone:
	var z := Zone.new()
	z.rayon = rayon
	z.delai = delai
	z.degats = degats
	z.joueur = Reseau.victime(joueur)      # à plusieurs, chacun juge pour son héros
	z.fin = fin
	z.auteur = fin.get_object() if fin.is_valid() else null
	z.haut = haut
	z.couleur = couleur
	parent.add_child(z)
	z.global_position = au_sol(p)
	z.dessiner()
	return z


## Projectile. o : gravite, rayon, taille, vie, guide (rad/s vers le héros), force, fin (appelée à l'impact avec la position)
static func tir(parent: Node, p: Vector3, v: Vector3, degats: float, joueur: Node3D, couleur: Color, o := {}) -> Tir:
	var t := Tir.new()
	t.v = v
	t.degats = degats
	t.joueur = Reseau.victime(joueur)
	t.but = joueur
	t.couleur = couleur
	for k in o:
		t.set(k, o[k])
	t.auteur = t.fin.get_object() if t.fin.is_valid() else null
	parent.add_child(t)
	t.global_position = p
	return t


## Vitesse à donner pour retomber sur « but » après « t » secondes
static func cloche(p: Vector3, but: Vector3, t: float, g := 18.0) -> Vector3:
	var v := (but - p) / t
	v.y += 0.5 * g * t
	return v


## Des piques jaillissent du sol (racines, glace, os…) puis se rétractent
static func piques(parent: Node, p: Vector3, rayon: float, couleur: Color, n := 7, haut := 1.6, duree := 0.7) -> void:
	if _pic == null:
		var c := CylinderMesh.new()
		c.top_radius = 0.0
		c.bottom_radius = 0.2
		c.height = 1.0
		c.radial_segments = 5
		c.rings = 0
		_pic = c
	var m := StandardMaterial3D.new()
	m.albedo_color = couleur
	m.roughness = 0.7
	for i in n:
		var a := i * TAU / n + randf() * 0.6
		var d := rayon * (0.15 + 0.75 * sqrt(randf())) if i > 0 else 0.0
		var h := haut * randf_range(0.7, 1.25) * (1.3 if i == 0 else 1.0)
		var mi := MeshInstance3D.new()
		mi.mesh = _pic
		mi.material_override = m
		parent.add_child(mi)
		var q := au_sol(p + Vector3(cos(a), 0, sin(a)) * d)
		var b := Basis(Vector3(-sin(a), 0, cos(a)), -0.35 * d / maxf(rayon, 0.1)).scaled_local(Vector3(1.0 + h * 0.25, h, 1.0 + h * 0.25))
		mi.global_transform = Transform3D(b, q + Vector3.DOWN * h * 0.6)
		var tw := mi.create_tween()
		tw.tween_property(mi, "global_position", q + b.y * 0.42, 0.09).set_ease(Tween.EASE_OUT)
		tw.tween_interval(duree + randf() * 0.15)
		tw.tween_property(mi, "global_position", q + Vector3.DOWN * h * 0.7, 0.25)
		tw.tween_callback(mi.queue_free)


static var _halos := {}


static func halo(c: Color) -> StandardMaterial3D:
	c.a = 1.0
	if not _halos.has(c):
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.albedo_texture = Vfx.tex_doux()
		m.albedo_color = c
		m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
		m.distance_fade_min_distance = 1.5
		m.distance_fade_max_distance = 5.0
		_halos[c] = m
	return _halos[c]


class Zone extends Node3D:
	var rayon := 3.0
	var delai := 0.8
	var degats := 10.0
	var haut := 1.5
	var joueur: Node3D
	var fin: Callable
	var auteur                             # celui qui a annoncé le coup : s'il disparaît, plus de suite à appeler
	var couleur := Danger.ROUGE
	var _t := 0.0
	var _m: ShaderMaterial

	func dessiner() -> void:
		if Danger._shader == null:
			Danger._shader = Shader.new()
			Danger._shader.code = """shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform vec3 c; uniform float k; uniform float a = 1.0;
void fragment(){
	float r = UV.x;
	float bord = smoothstep(0.93, 0.95, r) + smoothstep(0.86, 0.87, r) * (1.0 - smoothstep(0.88, 0.89, r));
	float plein = step(r, k) * 0.42 + smoothstep(k - 0.05, k, r) * step(r, k) * 0.5;
	float raies = step(0.6, fract(UV.y * 24.0 + TIME * 0.8)) * 0.16;
	ALBEDO = c * 1.5; ALPHA = clamp(max(bord * 0.95, plein + raies), 0.0, 1.0) * a;
}"""
		# disque qui épouse le relief
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var n := 32
		var anneaux := 5
		for j in anneaux + 1:
			for i in n + 1:
				var a := i * TAU / n
				var r := rayon * j / float(anneaux)
				var q := global_position + Vector3(cos(a) * r, 0, sin(a) * r)
				st.set_uv(Vector2(j / float(anneaux), i / float(n)))
				st.add_vertex(Vector3(q.x, Danger.sol(q.x, q.z) + 0.14, q.z) - global_position)
		for j in anneaux:
			for i in n:
				var a := j * (n + 1) + i
				var b := a + n + 1
				for x in [a, b, a + 1, a + 1, b, b + 1]:
					st.add_index(x)
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_m = ShaderMaterial.new()
		_m.shader = Danger._shader
		_m.set_shader_parameter("c", Vector3(couleur.r, couleur.g, couleur.b))
		_m.set_shader_parameter("k", 0.0)
		mi.material_override = _m
		add_child(mi)

	func _physics_process(dt: float) -> void:
		_t += dt
		if _t < delai:
			_m.set_shader_parameter("k", _t / delai)
			return
		set_physics_process(false)
		if is_instance_valid(joueur) and joueur.has_method("subir") and degats > 0.0:
			var e := joueur.global_position - global_position
			var h := joueur.global_position.y - Danger.sol(joueur.global_position.x, joueur.global_position.z)
			e.y = 0.0
			if e.length() < rayon + 0.25 and h < haut:
				joueur.subir(degats, e.normalized() * 6.0 + Vector3.UP * 6.0)
		if is_instance_valid(auteur):
			fin.call(global_position)
		var tw := create_tween()
		tw.tween_method(func(x: float): _m.set_shader_parameter("a", x), 1.0, 0.0, 0.22)
		tw.tween_callback(queue_free)


class Tir extends Node3D:
	var v := Vector3.ZERO
	var degats := 5.0
	var joueur: Node3D
	var couleur := Color.WHITE
	var gravite := 0.0
	var rayon := 0.7                       # portée du contact
	var taille := 0.22
	var vie := 5.0
	var guide := 0.0
	var but: Node3D                        # celui qu'il suit (à plusieurs, pas forcément notre héros)
	var force := 4.0
	var modele: Node3D                     # sinon une bille lumineuse
	var tourne := 9.0
	var trainee := true
	var fin: Callable
	var auteur
	var coeur := Color(0, 0, 0, 0)         # teinte du centre (sinon : presque blanc)
	var _p := 0.0

	func _ready() -> void:
		if modele:
			add_child(modele)
			return
		if Danger.ville:
			# en bas, pas de bille dessinée : un halo de lumière brûlant
			for k in 2:
				var mi := MeshInstance3D.new()
				var q := QuadMesh.new()
				q.size = Vector2.ONE * taille * (3.0 if k == 0 else 8.0)
				mi.mesh = q
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				var mat := Danger.halo(couleur.lerp(coeur, 0.6 if coeur.a > 0.0 else 0.0).lightened(0.35) * 3.0 if k == 0 else couleur * 0.9)
				mi.material_override = mat
				add_child(mi)
			return
		for k in 2:
			var mi := MeshInstance3D.new()
			var s := SphereMesh.new()
			s.radius = taille * (1.0 if k == 0 else 1.75)
			s.height = s.radius * 2.0
			s.radial_segments = 10
			s.rings = 5
			mi.mesh = s
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var mat := Vfx.mat_lumiere((coeur if coeur.a > 0.0 else couleur.lightened(0.55)) if k == 0 else couleur, 1.0 if k == 0 else 0.4)
			mat.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA   # jamais d'écran blanc quand une bille frôle la caméra
			mat.distance_fade_min_distance = 2.5
			mat.distance_fade_max_distance = 7.0
			mi.material_override = mat
			add_child(mi)

	func _physics_process(dt: float) -> void:
		vie -= dt
		var ici := is_instance_valid(joueur)
		var c := joueur.global_position + Vector3.UP * 0.9 if ici else Vector3.INF
		if guide > 0.0 and is_instance_valid(but):
			var d := (but.global_position + Vector3.UP * 0.9 - global_position).normalized()
			var u := v.normalized()
			if u.dot(d) > -0.2:
				v = u.slerp(d, minf(guide * dt / maxf(u.angle_to(d), 0.01), 1.0)) * v.length()
		v.y -= gravite * dt
		global_position += v * dt
		if modele:
			modele.rotation += Vector3(tourne, tourne * 0.4, 0) * dt
		_p -= dt
		if trainee and _p <= 0.0:
			_p = 0.09
			Vfx.gerbe(get_parent(), global_position, "magie", 3, taille * 0.9, couleur)
		if ici and joueur.has_method("subir") and global_position.distance_to(c) < rayon + 0.35:
			joueur.subir(degats, v.normalized() * force + Vector3.UP * force * 0.4)
			_finir()
		elif vie <= 0.0 or global_position.y < Danger.sol(global_position.x, global_position.z) + taille * 0.5:
			_finir()

	func _finir() -> void:
		set_physics_process(false)
		Vfx.gerbe(get_parent(), global_position, "magie", 12, taille * 2.5, couleur)
		if is_instance_valid(auteur):
			fin.call(global_position)
		queue_free()
