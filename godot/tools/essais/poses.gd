extends Node3D
# planche de poses hors du monde. PART=boss|gens
var cam := Camera3D.new()
func _ready():
	var dos = ""
	for a in OS.get_cmdline_user_args(): if a.begins_with("--dos="): dos = a.substr(6)
	var we = WorldEnvironment.new(); we.environment = Environment.new(); we.environment.background_mode = Environment.BG_COLOR; we.environment.background_color = Color(0.1,0.1,0.14); we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; we.environment.ambient_light_color = Color(0.4,0.45,0.6); we.environment.ambient_light_energy = 0.7; add_child(we)
	var l = DirectionalLight3D.new(); l.rotation = Vector3(-0.7, 0.6, 0); l.light_energy = 1.3; l.shadow_enabled = true; add_child(l)
	var sol = MeshInstance3D.new(); var pm = PlaneMesh.new(); pm.size = Vector2(80, 80); sol.mesh = pm; add_child(sol)
	add_child(cam); cam.current = true
	await call(OS.get_environment("PART"), dos); get_tree().quit()
func photo(f):
	await RenderingServer.frame_post_draw; await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(f, 0.93)
func boss(dos):
	cam.position = Vector3(4, 1.6, 18); cam.look_at(Vector3(0, 3.4, 0)); cam.fov = 32
	var L = []
	for i in 3:
		var b = Boss.new(); b.espece = ["yeti", "roi_gobelin", "chene"][i]; b.pantin = Pantin.new(); add_child(b.pantin); b.pantin.charger(b.espece, true, "res://assets/arsenal/lowpoly/boss", 0.075 / 2.6); b.pantin.position.x = (i - 1) * 5.6; b._g = 1.0; b._l = 1.0; L.append(b)
	var cas = [["repos", "", 0.0], ["dort", "", 0.0], ["cri1", "", 1.35], ["cri2", "", 0.8], ["cri3", "", 0.5]]
	for a in [["poings", 0.4], ["poings", 0.75], ["saut", 1.0], ["rocher", 0.7], ["rocher", 1.05], ["pics", 1.0], ["souffle", 1.6], ["massue", 0.7], ["massue", 1.1], ["poing", 0.8], ["toupie", 1.5]]: cas.append([a[0] + str(a[1]), a[0], a[1]])
	for c in cas:
		for k in 40:
			for b in L:
				b._t = 3.0 + k / 60.0; b.etat = "dort" if c[0] == "dort" else "combat"; b._cri = c[2] if c[0].begins_with("cri") else 0.0; b.action = c[1]; b._at = c[2]; b._ad = 3.0
				PosesBoss.animer(b, 0.0); b.pantin._physics_process(1.0 / 60.0)
		await photo(dos.path_join("%s.jpg" % c[0]))
	print("capture ", cas.size())
func gens(dos):
	cam.position = Vector3(0, 1.3, 9.5); cam.look_at(Vector3(0, 1.0, 0)); cam.fov = 34
	var A = ["Idle", "Walk", "Walk_Formal", "Idle_Talking", "Jog_Fwd"]
	var L = []
	for i in 5:
		for s in 2:
			var p = Human.new(); add_child(p); p.setup(Human.look_for("sans_sommeil_%d" % (40 + i * 2 + s))); p.position = Vector3((i - 2) * 1.6 + (0.0 if s else -0.4), 0, -2.2 * s); p.play(A[i], 0.0); L.append(p)
	for k in 2:
		for i in 14: await get_tree().process_frame
		await photo(dos.path_join("gens%d.jpg" % k))
	print("capture")

func passants(dos):
	cam.position = Vector3(0.8, 1.35, 5.2); cam.look_at(Vector3(0, 1.0, 0)); cam.fov = 40
	var L = []
	for i in 7:
		var p = Passant.new(); add_child(p); p.monter(i, i % 2 == 0, i == 5); p.position = Vector3((i - 3) * 0.95, 0, -0.5 * (i % 2)); p.phase = i * 0.8; p.vif = 0.0 if i == 3 else 1.0; p.leve = 1.0 if i in [3, 4] else 0.0; p.rotation.y = 0.0 if i != 6 else 1.3; p.animer(0.1); L.append(p)
	await photo(dos.path_join("a.jpg"))
	cam.position = Vector3(0.12, 1.62, 1.1); cam.look_at(L[3].position + Vector3(0, 1.58, 0)); cam.fov = 40
	await photo(dos.path_join("b.jpg")); print("capture")

# tout le héros, de face (haut) et de dos (bas), sans monde
func heros(dos):
	var cas = [["repos","",0],["course","",0],["monte","",0],["saut","",0],["chute","",0],["mur","",0],["impact","",0],["atterrissage","",0],["frappe","",0],["dash","",0],["glissade","",0],["salto","",0]]
	if OS.get_environment("GESTES"):
		cas = []
		for g in ["jet","poussee","ciel","sol","nova","garde","dechire"]:
			cas.append(["repos", g, 0]); cas.append(["repos", g, 1])
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL; cam.size = 5.4 if cas.size() < 13 else 6.4; cam.position = Vector3(0, 0.9, 12); cam.look_at(Vector3(0, 0.95, 0))
	var L = []
	for i in cas.size():
		for f in 2:
			var h = load("res://scripts/monde/heros.gd").new()
			h.classe = OS.get_environment("CLASSE") if OS.get_environment("CLASSE") else "aventurier"
			add_child(h); h.set_physics_process(false); h.set_process(false); h.set_process_unhandled_input(false)
			var cc = Camera3D.new(); h.add_child(cc); h.preparer(null, cc); cam.make_current()
			h.position = Vector3((i - (cas.size() - 1) * 0.5) * 1.35, 0.95 if f else -1.45, 0)
			h.rotation.y = 0.35 + (PI if f == 0 else 0.0)
			L.append([h, cas[i]])
			if i == 0 and f == 0:
				for n in ["bras_g","bras_d","avbras_g","main_g"]: if h._idx.has(n): print("[os ", n, " ", h.squelette.get_bone_global_rest(h._idx[n]).origin)
	for k in 70:
		for e in L:
			var h = e[0]; h._t = 3.0 + k / 60.0
			h.au_sol = not (e[1][0] in ["monte","saut","chute","salto","mur","dash"])
			h.velocity = Vector3(0, 5, 0) if e[1][0] in ["monte","saut"] else Vector3.ZERO
			h._vitesse_plate = 9.0 if e[1][0] == "course" else 0.0
			h._anim = "" if e[1][0] in ["repos","course","monte","chute"] else e[1][0]
			h._anim_t = 0.1; h._salto_t = 0.0 if e[1][0] == "salto" else -1.0; h._salto_duree = 1.0; h._dash_t = 1.0; h._atterri = 1.0; h.glisse = e[1][0] == "glissade"
			if e[1][1]:
				h._geste = e[1][1]; h._geste_rang = 4; h._geste_u = 1.0; h._geste_lache = e[1][2] == 1; h._geste_t = 0.02
			h._animer(1.0 / 60.0, Vector3.ZERO); h.modele.rotation = Vector3.ZERO
			h.salto.rotation = Vector3.ZERO
	await photo(dos.path_join("h.jpg")); print("capture")

func feux(dos):
	var F = load("res://scripts/arene/flammes.gd")
	cam.position = Vector3(0, 1.7, 6.6); cam.look_at(Vector3(0, 1.45, 0)); cam.fov = 42
	for c in get_children():
		if c is DirectionalLight3D: c.light_energy = 0.12
		if c is WorldEnvironment:
			c.environment.ambient_light_energy = 0.3; c.environment.background_color = Color(0.2, 0.24, 0.32)
			c.environment.glow_enabled = true; c.environment.glow_intensity = 0.7; c.environment.tonemap_mode = Environment.TONE_MAPPER_ACES
		if c is MeshInstance3D:
			var m = StandardMaterial3D.new(); m.albedo_color = Color(0.16, 0.15, 0.15); m.roughness = 0.9; c.material_override = m
	var C = [Color(1.0, 0.45, 0.07), Color(0.2, 0.95, 0.22), Color(0.1, 0.45, 1.0), Color(1.0, 0.1, 0.06), Color(0.55, 0.13, 1.0)]
	for i in 5:
		var n = Node3D.new(); add_child(n); n.position = Vector3((i - 2) * 1.45, 0.12, 0); F.brasier(n, 1.7, C[i])
	for k in 4:
		for i in 55 if k == 0 else 7: await get_tree().process_frame
		await photo(dos.path_join("f%d.jpg" % k))
	print("capture")


func feux2(dos):
	var V = load("res://scripts/arene/vfx.gd"); var M = load("res://scripts/arene/magie.gd").new()
	await feux_decor()
	var a = Node3D.new(); add_child(a); a.position = Vector3(-4.6, 0, 0)
	M._flammes(a, Vector3(1.5, 0.05, 1.5), 260, 1.0, true)
	var b = Node3D.new(); add_child(b); b.position = Vector3(-0.4, 0, -0.5)
	M._flammes(b, Vector3(1.5, 0.05, 0.35), 60, 2.2)
	var m = MeshInstance3D.new(); m.mesh = QuadMesh.new(); m.mesh.size = Vector2(0.7, 1.1); m.position = Vector3(2.1, 0.55, 0.6); var sm = ShaderMaterial.new(); sm.shader = load("res://shaders/cite/feu.gdshader"); m.material_override = sm; m.scale.y = -1.0; add_child(m)
	var bo = Node3D.new(); add_child(bo); bo.position = Vector3(0, 3.6, 0)
	var f = V.F.brasier(bo, 1.1, Color(1.0, 0.45, 0.1), true, true, false, 0.16); f.amount = 34; f.lifetime = 0.7
	for k in 40:
		bo.position = Vector3(-5.5 + k * 0.28, 3.7, 0); await get_tree().process_frame
		if k == 24: V.gerbe(self, Vector3(4.6, 1.2, 0), "boule", 40, 1.2, Color(1.0, 0.45, 0.1)); V.gerbe(self, Vector3(4.6, 1.2, 0), "fumee", 16, 1.0); V.gerbe(self, Vector3(4.6, 1.2, 0), "etincelles", 30, 0.8)
		if k in [29, 34, 39]: await photo(dos.path_join("e%d.jpg" % k))
	print("capture")
func feux_decor():
	cam.position = Vector3(0, 2.4, 10.5); cam.look_at(Vector3(0, 1.9, 0)); cam.fov = 42
	for c in get_children():
		if c is DirectionalLight3D: c.light_energy = 0.2
		if c is WorldEnvironment:
			c.environment.ambient_light_energy = 0.4; c.environment.background_color = Color(0.13, 0.15, 0.22); c.environment.glow_enabled = true; c.environment.glow_intensity = 0.7; c.environment.tonemap_mode = Environment.TONE_MAPPER_ACES
		if c is MeshInstance3D:
			var m = StandardMaterial3D.new(); m.albedo_color = Color(0.2, 0.19, 0.19); c.material_override = m
func feufilm(dos):
	var V = load("res://scripts/arene/vfx.gd"); var M = load("res://scripts/arene/magie.gd").new()
	await feux_decor()
	cam.position = Vector3(0, 2.6, 11.5); cam.look_at(Vector3(0, 2.1, 0))
	var C = [Color(1.0, 0.45, 0.07), Color(0.2, 0.95, 0.22), Color(0.1, 0.45, 1.0), Color(1.0, 0.1, 0.06), Color(0.55, 0.13, 1.0)]
	var L = []
	for i in 5:
		var n = Node3D.new(); add_child(n); n.position = Vector3((i - 2) * 1.9, 0.05, 0); V.F.brasier(n, 2.0, C[i]); L.append(n)
	for k in 40: await get_tree().process_frame
	var bo; var f
	for k in 130:
		if k == 60:
			for n in L: n.queue_free()
			var a = Node3D.new(); add_child(a); a.position = Vector3(-4.2, 0, 0); M._flammes(a, Vector3(1.5, 0.05, 1.5), 260, 1.0, true)
			var b = Node3D.new(); add_child(b); b.position = Vector3(0.2, 0, -0.5); M._flammes(b, Vector3(1.5, 0.05, 0.35), 60, 2.2)
			bo = Node3D.new(); add_child(bo); bo.position = Vector3(-7, 4.0, 0); f = V.F.brasier(bo, 1.1, C[0], true, true, false, 0.16); f.amount = 34; f.lifetime = 0.7
		if k > 72 and k < 95: bo.position += Vector3(0.5, -0.13, 0)
		if k == 95:
			f.emitting = false
			for g in f.get_children(): g.emitting = false
			V.gerbe(self, bo.position, "boule", 40, 1.2, C[0]); V.gerbe(self, bo.position, "fumee", 16, 1.0); V.gerbe(self, bo.position, "etincelles", 30, 0.8); V.flash(self, bo.position, C[0], 8.0, 9.0, 0.5)
		await photo(dos.path_join("v%04d.jpg" % k))
	print("capture")
func charge(dos):
	await feux_decor()
	var F = load("res://scripts/arene/flammes.gd"); var M = load("res://scripts/arene/maitrise.gd"); var V = load("res://scripts/arene/vfx.gd")
	cam.position = Vector3(0.0, 1.9, 7.4); cam.look_at(Vector3(0.0, 2.1, 0)); cam.fov = 44
	for x in get_children(): if x is DirectionalLight3D: x.light_energy = 0.7
	var h = load("res://scripts/monde/heros.gd").new(); h.classe = "magicien"; add_child(h)
	h.set_physics_process(false); h.set_process(false); h.set_process_unhandled_input(false)
	var cc = Camera3D.new(); h.add_child(cc); h.preparer(null, cc); cam.make_current()
	h.rotation.y = 0.6; h.au_sol = true; h.incanter("ciel", 4)
	var b = F.Boule.new(); add_child(b); b.teindre(Color(1.0, 0.42, 0.12)); b.allumer(true)
	var l = OmniLight3D.new(); l.omni_range = 7.0; add_child(l)
	for k in 120:
		h._t = 3.0 + k * 0.05
		var u = minf(k / 12.0, 1.0); var c = maxf(k - 12, 0) * 0.055
		h.geste_progres(u, c); h._animer(0.05, Vector3.ZERO)
		var t = minf((0.1 + 0.035 * 4) * u * (1.0 + 0.55 * sqrt(c)) * (1.0 + 0.4 * sqrt(c)), 1.3)
		var col = M.couleur_charge(Color(1.0, 0.42, 0.12), c)
		b.global_position = h.main() + Vector3.UP * t * 0.9; b.scale = Vector3.ONE * maxf(t, 0.02); b.teindre(col)
		l.position = b.position; l.light_color = col; l.light_energy = u * (2.0 + c * 0.6)
		await photo(dos.path_join("c%04d.jpg" % k))
	print("capture")
