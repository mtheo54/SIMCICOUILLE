extends "base.gd"
# Ce que coûte une image. NIV=0..4 (qualité), OU=haut|bas|tout, RETRAIT=1 : enlève les morceaux un par un.
# Lancer avec : lance.py --image perf NIV=0 TAILLE=1366x768 ; « carte » et « rendu » en ms, mémoire vidéo en Mo.
const R0 := RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME
func mes(nom: String, attente := 0.8) -> void:
	await att(attente)
	if OS.has_environment("PHOTO") and attente > 1.5: await photo("perf_%s_%s" % [OS.get_environment("PHOTO"), nom.replace(" ", "_")])
	var vp := get_viewport().get_viewport_rid(); var g := []; var r := []; var t0 := Time.get_ticks_usec(); var pro := 0.0; var phy := 0.0
	for k in 90:
		await get_tree().process_frame
		g.append(RenderingServer.viewport_get_measured_render_time_gpu(vp)); r.append(RenderingServer.viewport_get_measured_render_time_cpu(vp) + RenderingServer.get_frame_setup_time_cpu())
		pro += Performance.get_monitor(Performance.TIME_PROCESS); phy += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)
	var ips := 90.0 / ((Time.get_ticks_usec() - t0) / 1e6); g.sort(); r.sort()
	print("  %-20s %6.1f ips | carte %6.2f | rendu %5.2f | logique %5.2f | physique %5.2f | %5d dessins | %6d k tri | video %5d Mo (images %d, formes %d)" % [nom, ips, g[45], r[45], pro / 90 * 1000, phy / 90 * 1000,
		RenderingServer.get_rendering_info(R0), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000,
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) / 1048576, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_BUFFER_MEM_USED) / 1048576])
func sans(nom: String, noeuds: Array) -> void:
	var v := []
	for n in noeuds:
		if is_instance_valid(n) and n.visible: v.append(n); n.visible = false
	await mes("sans " + nom, 0.3)
	for n in v: n.visible = true
func scenario():
	Qualite.charger(); Qualite.detail = {}; Qualite.niveau = int(OS.get_environment("NIV")); Qualite.o.methode = OS.get_environment("METHODE") if OS.has_environment("METHODE") else "auto"
	m.appliquer_qualite()
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED); Engine.max_fps = 0
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	var ou := OS.get_environment("OU"); m.menaces.actif = true; c._invuln = 9999.0
	print("carte : ", RenderingServer.get_video_adapter_name(), " | ", RenderingServer.get_current_rendering_method(), " | ", get_window().size, " x ", get_viewport().scaling_3d_scale)
	if ou != "bas":
		for q in [["village", Vector2(3.9, 164.2), 0.0], ["foret", Vector2(300, -340), 0.9], ["large", Vector2(-420, 260), 2.2]]:
			if OS.has_environment("SEUL") and q[0] != OS.get_environment("SEUL"): continue
			p = q[1]; place(q[2]); m.herbe.suivre(h.global_position, true); m.arbres.suivre(h.global_position); await mes(q[0], 2.0)
			if OS.has_environment("RETRAIT"): await retrait()
			if OS.has_environment("CHRONO"): await chrono(q[0])
	if ou != "haut":
		var e = m.envers; e.construire(); e.entrer(); e.arriver(e.cab_depart); 
		for q in [["centre", 0, -60, 0.0], ["vieux", -492, -201, 0.7], ["bois", 330, -600, -1.0], ["canyon", -190, -1130, 0.3]]:
			if OS.has_environment("SEUL") and q[0] != OS.get_environment("SEUL"): continue
			h.global_position = e.to_global(Vector3(q[1], Cite.sol(q[1], q[2]) + 0.6, q[2])); h.velocity = Vector3.ZERO; h.yaw_cam = q[3]; await mes("bas " + q[0], 2.0)
			if OS.has_environment("RETRAIT"): await retrait()
			if OS.has_environment("CHRONO"): await chrono(q[0])
	print("capture fini")
func tous(t: String) -> Array: return m.find_children("*", t, true, false)
func nom(n: Node) -> String: return str(m.get_path_to(n)).right(40) + (" [" + n.get_script().resource_path.get_file() + "]" if n.get_script() else "")
func detail2d() -> void:
	var l := tous("CanvasLayer").filter(func(x): return x.visible)
	for n in l:
		var e: Array = n.get_children().map(func(x): return x.get_class() + ("*" if x is CanvasItem and x.material else "") + ("" if not x is CanvasItem or x.visible else "(caché)") + ("." + x.get_script().resource_path.get_file() if x.get_script() else ""))
		n.visible = false; await mes("2D " + str(n.layer), 0.25); n.visible = true; print("       ", nom(n), " ", e.slice(0, 7))
	for sv in tous("SubViewport"):
		var u = sv.render_target_update_mode; sv.render_target_update_mode = 0; await mes("vue %s" % sv.size, 0.25); sv.render_target_update_mode = u
func detail3d(t: String) -> void:
	var g := {}
	for n in tous(t):
		if not n.is_visible_in_tree(): continue
		var ma = n.material_override; var me = n.multimesh.mesh if n is MultiMeshInstance3D else n.mesh
		if me == null: continue
		if ma == null and me.get_surface_count(): ma = me.surface_get_material(0)
		var k: String = (ma.shader.resource_path.get_file() if ma is ShaderMaterial and ma.shader else str(ma.get_class() if ma else "rien") + (" alpha%d" % ma.transparency if ma is BaseMaterial3D else "")) + " | " + str(me.resource_path.get_file())
		if t == "MeshInstance3D": k = k.split(" | ")[0]
		if not g.has(k): g[k] = [[], 0]
		g[k][0].append(n); g[k][1] += (n.multimesh.instance_count if n is MultiMeshInstance3D else 1) * int(me.get_faces().size() / 3)
	var c := g.keys(); c.sort_custom(func(a, b): return g[a][1] > g[b][1])
	for k in c.slice(0, 16): await sans("", g[k][0]); print("        ^ ", k, "  ", g[k][0].size(), " nœuds, ", g[k][1] / 1000, " k tri")
func branches() -> void:
	# enfants directs du monde (ou de la ville), un par un
	var r: Node = m.envers.cite if m.envers.visible else m
	var l := []
	for n in r.get_children() + (m.envers.get_children() if m.envers.visible else m._decor.get_children() if m.get("_decor") else []):
		if n is Node3D and n.visible: l.append([n, n.find_children("*", "GeometryInstance3D", true, false).size()])
	var g := {}
	for x in l:
		var k: String = x[0].get_class() + " " + (x[0].get_script().resource_path.get_file() if x[0].get_script() else "") + " " + str(x[0].name).rstrip("0123456789@").left(24)
		if not g.has(k): g[k] = [[], 0]
		g[k][0].append(x[0]); g[k][1] += x[1]
	var c := g.keys(); c.sort_custom(func(a, b): return g[a][1] > g[b][1])
	for k in c.slice(0, 14): await sans("", g[k][0]); print("        ^ ", k, "  ", g[k][0].size(), " branches, ", g[k][1], " dessinables")
func compte() -> void:
	# ce que voit la caméra, par modèle : nœuds, morceaux (surfaces), portée
	var cam := get_viewport().get_camera_3d(); var pl := cam.get_frustum(); var g := {}
	for n in tous("GeometryInstance3D"):
		if not n.is_visible_in_tree() or n is GPUParticles3D: continue
		var bb: AABB = n.global_transform * n.get_aabb(); var dd: float = bb.get_center().distance_to(cam.global_position)
		if n.visibility_range_end > 0 and dd > n.visibility_range_end or n.visibility_range_begin > 0 and dd < n.visibility_range_begin: continue
		var dedans := true
		for q in pl:
			if q.distance_to(bb.get_support(-q.normal)) > 0: dedans = false; break
		if not dedans: continue
		var me = n.multimesh.mesh if n is MultiMeshInstance3D else (n.mesh if n is MeshInstance3D else null); var su: int = me.get_surface_count() if me else 1
		var par: Node = n
		while par.owner and par.owner != self and par.get_parent(): par = par.get_parent()
		var k: String = n.get_class() + " " + (me.resource_path.get_file() if me and me.resource_path else str(n.name).rstrip("0123456789@")) + " < " + str(n.get_parent().name).rstrip("0123456789@") + " < " + str(n.get_parent().get_parent().name).rstrip("0123456789@") + (" script " + n.get_parent().get_script().resource_path.get_file() if n.get_parent().get_script() else "")
		if not g.has(k): g[k] = [0, 0, 0.0]
		g[k][0] += 1; g[k][1] += su; g[k][2] = maxf(g[k][2], dd)
	var c := g.keys(); c.sort_custom(func(a, b): return g[a][1] > g[b][1])
	for k in c.slice(0, 45): print("        ", g[k][1], " morceaux ", g[k][0], " nœuds, jusqu'à ", int(g[k][2]), " m : ", k.left(130))
# Les objets visibles à matière simple, par parent : de quoi les regrouper
func simples() -> void:
	var g := {}
	for n in tous("MeshInstance3D"):
		if not n.is_visible_in_tree() or n.mesh == null: continue
		var ma = n.material_override
		if ma == null and n.mesh.get_surface_count(): ma = n.mesh.surface_get_material(0)
		if not ma is BaseMaterial3D: continue
		if OS.has_environment("QUI") and str(n.get_parent().get_parent().name).contains("Decor") and str(n.name).begins_with("@"): print("  QUI ", n.mesh.get_class(), " ", n.mesh.resource_path, " ", (n.mesh.get_aabb().size * n.global_basis.get_scale()).snapped(Vector3.ONE * 0.1), " à ", n.global_position.snapped(Vector3.ONE), " fils ", n.get_parent().get_child_count())
		var ch := []; var q = n
		while q and q != m and ch.size() < 5:
			ch.append(q.scene_file_path.get_file() if q.scene_file_path else str(q.name).rstrip("0123456789@") + ("[" + q.get_script().resource_path.get_file() + "]" if q.get_script() else "")); q = q.get_parent()
		var k := " < ".join(ch.slice(1)); if not g.has(k): g[k] = [0, 0, 1e9]
		g[k][0] += 1; g[k][1] += n.mesh.get_surface_count(); g[k][2] = minf(g[k][2], n.global_position.distance_to(h.global_position))
	var c := g.keys(); c.sort_custom(func(a, b): return g[a][1] > g[b][1])
	for k in c.slice(0, 25): print("  SI ", g[k][0], " nœuds ", g[k][1], " morceaux, dès ", int(g[k][2]), " m : ", k)
# Pistes comparées en alternance dans la même partie (A, B, A, B…) : gain médian, sans le bruit d'une partie à l'autre
func _coup_ab(n: int) -> Array:
	var vp := get_viewport().get_viewport_rid(); var g := []; await att(0.12); var t0 := Time.get_ticks_usec()
	for k in n: await get_tree().process_frame; g.append(RenderingServer.viewport_get_measured_render_time_gpu(vp))
	g.sort(); return [(Time.get_ticks_usec() - t0) / 1000.0 / n, g[n / 2]]
# L'interface, fonction par fonction : redessinées une fois de plus pendant le dessin, chronométrées
func chrono_hud() -> void:
	var t := {}; var n := [0]
	var co := {}; for x in m.interface._copies: co[x.morceau] = x
	for x in [[m.interface, ["_habitants", "_monstres", "_viseur", "_parade", "_epreuve", "_trame", "_quete", "_tournee", "_mission", "_point", "_skate"]], [co.boussole, ["_boussole"]], [co.titres, ["_chapitre", "_titre_quete"]], [co.etat, ["_etat_heros"]], [co.sorts, ["_sorts"]], [co.radar, ["_envers" if m.en_bas else "_radar_haut"]]]:
		var c = x[0]; var l: Array = x[1]
		c.draw.connect(func():
			var vp: Vector2 = c.get_viewport_rect().size / c._ech; n[0] += int(c == m.interface)
			for f in l:
				var u := Time.get_ticks_usec(); c.callv(f, [] if f in ["_chapitre", "_titre_quete"] else [vp * 0.5 if f == "_viseur" else vp]); t[f] = t.get(f, 0) + Time.get_ticks_usec() - u)
	var u0 := Time.get_ticks_usec(); for k in 200: m.interface._process(0.0)
	print("  HUD _process %.3f ms" % ((Time.get_ticks_usec() - u0) / 200000.0)); await att(3.0)
	var ks := t.keys(); ks.sort_custom(func(q, w): return t[q] > t[w])
	for k in ks: print("  HUD %-14s %.3f ms par image" % [k, t[k] / 1000.0 / n[0]])
func ab() -> void:
	var vp := get_viewport(); var s: DirectionalLight3D = m._soleil; var ef = m.ecran; var pistes := []
	var cop = m.find_children("*", "BackBufferCopy", true, false); var ms := vp.msaa_2d; var om := s.directional_shadow_mode; var od := s.directional_shadow_max_distance
	pistes.append(["sans lissage 2D", func(x): vp.msaa_2d = 0 if x else ms])
	pistes.append(["sans copies d'écran", func(x): for n in cop: n.visible = not x])
	pistes.append(["sans voile blanc", func(x): ef._blanc.visible = not x])
	pistes.append(["sans interface", func(x): m.interface.get_parent().visible = not x])
	pistes.append(["calme caché", func(x): m.interface._calme.modulate.a = 0.0 if x else 1.0])
	pistes.append(["interface figée (affichée, pas redessinée)", func(x): m.interface.set_process(not x)])
	pistes.append(["sans ombres", func(x): s.shadow_enabled = not x])
	pistes.append(["ombres en 2 tranches", func(x): s.directional_shadow_mode = 1 if x else om])
	pistes.append(["sans halo", func(x): m._env.glow_enabled = not x])
	pistes.append(["sans ssao", func(x): m._env.ssao_enabled = not x])
	pistes.append(["sans occlusion", func(x): vp.use_occlusion_culling = not vp.use_occlusion_culling])
	var ois = tous("Node3D").filter(func(n): return str(n.name).begins_with("oiseau") and n.visible)
	pistes.append(["sans oiseaux", func(x): for n in ois: if is_instance_valid(n): n.visible = not x])
	var omb := []; for n in tous("GeometryInstance3D"): if n.cast_shadow == 1 and n is MeshInstance3D and n.get_aabb().size.length() * n.global_basis.get_scale().x < 1.5: omb.append(n)
	pistes.append(["petits objets sans ombre (%d)" % omb.size(), func(x): for n in omb: if is_instance_valid(n): n.cast_shadow = 0 if x else 1])
	var ca := get_viewport().get_camera_3d()
	var ombre := func(l: Array): return func(x): for n in l: if is_instance_valid(n): n.cast_shadow = 0 if x else 1
	var geo := tous("GeometryInstance3D").filter(func(n): return n.cast_shadow == 1 and n.is_visible_in_tree())
	var dans := func(n, r: String):
		var q = n
		while q and q != m:
			if str(q.name).begins_with(r): return true
			q = q.get_parent()
		return false
	var lo := geo.filter(func(n): return dans.call(n, "oiseau")); pistes.append(["ombre oiseaux (%d)" % lo.size(), ombre.call(lo)])
	var sk := geo.filter(func(n): return n.get_parent() is Skeleton3D); pistes.append(["ombre squelettes (%d)" % sk.size(), ombre.call(sk)])
	for lim in [30.0, 60.0]:
		var lp := geo.filter(func(n): var t: float = (n.global_transform * n.get_aabb()).size.length(); return (n.global_transform * n.get_aabb()).get_center().distance_to(ca.global_position) > t * lim)
		pistes.append(["ombre minuscule x%d (%d)" % [lim, lp.size()], ombre.call(lp)])
	var ap = tous("AnimationPlayer"); pistes.append(["animations figées (%d)" % ap.size(), func(x): for n in ap: if is_instance_valid(n): n.active = not x])
	var gens = m.habitants.gens.values() + m.habitants.passants
	print("  gens ", gens.size(), " visibles ", gens.filter(func(g): return g.is_visible_in_tree()).size(), " squelettes ", tous("Skeleton3D").filter(func(g): return g.is_visible_in_tree()).size(), " / ", tous("Skeleton3D").size())
	pistes.append(["gens cachés", func(x): m.habitants.visible = not x])
	pistes.append(["gens arrêtés", func(x): m.habitants.process_mode = 4 if x else 0])
	pistes.append(["gpu herbe", func(x): m.herbe.visible = not x]); pistes.append(["gpu arbres", func(x): m.arbres.visible = not x]); pistes.append(["gpu nuages", func(x): m.nuages.montrer(not x)])
	pistes.append(["gpu contours", func(x): RenderingServer.global_shader_parameter_set("contour_portee", 0.0 if x else Qualite.v("contour"))])
	pistes.append(["gpu 3D entier", func(x): vp.disable_3d = x]); pistes.append(["gpu échelle 50 %", func(x): vp.scaling_3d_scale = 0.5 if x else Qualite.echelle()[1]])
	pistes.append(["gpu fxaa", func(x): vp.screen_space_aa = 0 if x else 1]); pistes.append(["gpu brouillard", func(x): m._env.fog_enabled = not x]); pistes.append(["gpu ciel", func(x): m._env.background_mode = 1 if x else 2])
	var gm := {}
	for n in tous("GeometryInstance3D"):
		if not n.is_visible_in_tree(): continue
		var me = n.multimesh.mesh if n is MultiMeshInstance3D and n.multimesh else (n.mesh if n is MeshInstance3D else null); var ma = n.material_override
		if ma == null and me and me.get_surface_count(): ma = me.surface_get_material(0)
		var cl: String = "gpu " + (ma.shader.resource_path.get_file() if ma is ShaderMaterial and ma.shader else (ma.get_class() + str(ma.transparency) if ma is BaseMaterial3D else n.get_class()))
		if not gm.has(cl): gm[cl] = []
		gm[cl].append(n)
	for k in gm: var l: Array = gm[k]; pistes.append(["%s (%d)" % [k, l.size()], func(x): for n in l: if is_instance_valid(n): n.visible = not x])
	var pq := func(x): for q in tous("Skeleton3D"): q.visible = not x
	pistes.append(["sans personnages", pq])
	if OS.has_environment("PISTES"): pistes = pistes.filter(func(z): return Array(OS.get_environment("PISTES").split(",")).any(func(w): return w in z[0]))
	for z in pistes:
		var a := []; var b := []; var ga := []; var gb := []; var da := 0; var db := 0
		for k in 7:
			z[1].call(false); var r = await _coup_ab(45); a.append(r[0]); ga.append(r[1]); da = RenderingServer.get_rendering_info(R0)
			z[1].call(true); r = await _coup_ab(45); b.append(r[0]); gb.append(r[1]); db = RenderingServer.get_rendering_info(R0)
		z[1].call(false); for t in [a, b, ga, gb]: t.sort()
		print("  AB %-34s %5.2f -> %5.2f ms ips (%+.2f) | carte %5.2f -> %5.2f | dessins %d -> %d" % [z[0], a[3], b[3], b[3] - a[3], ga[3], gb[3], da, db])
func retrait() -> void:
	match OS.get_environment("RETRAIT"):
		"ab": await ab(); return
		"simples": simples(); return
		"hud": await chrono_hud(); return
		"branches": await branches(); return
		"compte": compte(); return
		"2d": await detail2d(); return
		"multi": await detail3d("MultiMeshInstance3D"); return
		"mailles": await detail3d("MeshInstance3D"); return
	get_tree().paused = true; await mes("tout en pause", 0.3); get_tree().paused = false
	await sans("interface", [m.interface]); await sans("tout le 2D", tous("CanvasLayer")); await sans("animaux", m._animaux.map(func(a): return a if a is Node3D else a[0])); await sans("gens", [m.habitants] if m.habitants is Node3D else [])
	await sans("herbe", [m.herbe]); await sans("arbres", [m.arbres]); await sans("lumieres", tous("Light3D")); await sans("particules", tous("GPUParticles3D")); await sans("squelettes", tous("Skeleton3D"))
	await sans("multi", tous("MultiMeshInstance3D")); await sans("maillages", tous("MeshInstance3D")); await sans("tout le 3D", tous("GeometryInstance3D"))
	var sv := tous("SubViewport"); print("  petites vues : ", sv.map(func(x): return [x.size, x.render_target_update_mode])); print("  lecteurs d'animation : ", tous("AnimationPlayer").filter(func(x): return x.is_playing()).size(), ", squelettes ", tous("Skeleton3D").size(), ", corps ", tous("CharacterBody3D").size(), ", os physiques ", tous("PhysicalBone3D").size(), ", nœuds ", Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
# Chrono par script (CHRONO=1) : on appelle soi-même _process et _physics_process de chaque nœud, et on additionne par fichier.
var _chr := false; var _t := {}; var _ni := 0; var _np := 0
func chrono(nom: String) -> void:
	await att(1.5); _t = {}; _ni = 0; _np = 0; _chr = true; await att(3.0); _chr = false
	for n in _pris:
		if is_instance_valid(n[0]): n[0].set_process(n[1]); n[0].set_physics_process(n[2])
	_pris = []; _vus = {}
	var l := _t.keys(); l.sort_custom(func(a, b): return _t[a][0] > _t[b][0]); print("== ", nom, " : ", _ni, " images, ", _np, " pas de physique")
	for k in l.slice(0, 16): print("  %-34s %6.2f ms par %s  (pire %5.1f, %d nœuds)" % [k, _t[k][0] / 1000.0 / maxi(_np if k.ends_with("/p") else _ni, 1), "pas  " if k.ends_with("/p") else "image", _t[k][1] / 1000.0, _t[k][2].size()])
var _pris := []; var _vus := {}
func _prendre() -> void:
	for n in m.find_children("*", "", true, false) + [m]:
		if _vus.has(n) or n.get_script() == null: continue
		_vus[n] = 1; var a: bool = n.is_processing() and n.has_method("_process"); var b: bool = n.is_physics_processing() and n.has_method("_physics_process")
		if a or b: _pris.append([n, a, b]); n.set_process(false); n.set_physics_process(false)
func _faire(i: int, dt: float) -> void:
	for x in _pris:
		if not x[i] or not is_instance_valid(x[0]) or not x[0].is_inside_tree() or not x[0].can_process(): continue
		var k: String = x[0].get_script().resource_path.get_file() if x[0].get_script().resource_path else str(x[0].name); if k == "": k = x[0].get_class() + " interne"
		k += "/p" if i == 2 else ""; var id: int = x[0].get_instance_id(); var t := Time.get_ticks_usec()
		if i == 1: x[0]._process(dt)
		else: x[0]._physics_process(dt)
		t = Time.get_ticks_usec() - t
		if not _t.has(k): _t[k] = [0, 0, {}]
		_t[k][0] += t; _t[k][1] = maxi(_t[k][1], t); _t[k][2][id] = 1
func _process(dt):
	if not _chr: return
	_ni += 1
	if _ni % 20 == 1: _prendre()
	_faire(1, dt)
func _physics_process(dt):
	if _chr: _np += 1; _faire(2, dt)
