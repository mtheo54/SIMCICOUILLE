extends "base.gd"
# la ville du dessous photographiée partout : VUES=nom,nom ou tout ; les vues : [x, z, hauteur, cap en degrés, plongée]
const L = {
	"haut": [0, 120, 190, 0, -28], "ciel": [0, -700, 620, 0, -60], "centre": [0, -60, 14, 0, -8], "esplanade": [0, 14, 4, 0, -3], "vieux": [-492, -201, 10, 40, -10], "jardins": [514, -282, 12, -35, -8], "ateliers": [-145, -801, 14, -80, -8], "basfonds": [-495, -779, 12, 25, -8], "gele": [543, -962, 12, -20, -8], "belvedere": [0, -1290, 26, 0, -14],
	"bois": [620, -560, 3, -40, 6], "bois2": [330, -560, 24, -60, -10], "cerisiers": [-330, -110, 6, 70, 0], "cerisiers2": [-700, -250, 14, 0, -8], "machines": [-770, -900, 10, 40, -5], "machines2": [-300, -640, 12, 10, -8], "canyon": [-200, -1090, 14, 10, -4], "canyon2": [-420, -1230, 30, -40, -10], "toundra": [820, -1180, 9, 0, -3], "toundra2": [430, -1140, 20, -60, -8],
	"sol_machines": [-300, -660, 1.7, 30, -4], "sol_bois": [330, -600, 1.7, -60, 0], "sol_canyon": [-190, -1130, 1.7, 20, 2], "sol_cristal": [300, -60, 1.7, -60, 0], "sol_cerisiers": [-330, -100, 1.7, 100, 0], "sol_toundra": [420, -1200, 1.7, -40, 0],
	"cristal": [510, -20, 7, -60, 2], "cristal2": [330, -90, 18, -80, -6], "route1": [-240, -170, 3, 60, 0], "route2": [60, -470, 4, 0, -6], "vrille1": [136, -30, 13, 0, -6], "vrille2": [0, -215, 12, 0, -6], "observatoire": [-240, -1470, 14, 35, -12],
}
func scenario():
	var t = Time.get_ticks_msec(); var e = m.envers; e.construire(); print("entrée ", Time.get_ticks_msec() - t, " ms"); e.entrer(); e.arriver(e.cab_depart); e.rondes.actif = false
	m.interface.visible = OS.has_environment("HUD"); m.interface.carte_ouverte = OS.has_environment("CARTE")
	for k in 13: e.visites[k] = true
	await att(0.5); m.interface.visible = OS.has_environment("HUD") or OS.has_environment("CARTE")
	if not m.interface.visible: m.interface.modulate.a = 0.0
	if OS.has_environment("CARTE"): await photo("ville_carte"); return
	var voulu = OS.get_environment("VUES").split(",") if OS.get_environment("VUES") != "tout" else L.keys()
	for n in voulu:
		var l = L[n] if L.has(n) else Array(n.split("/")).map(func(x): return float(x))
		var p = Vector3(l[0], Cite.sol(l[0], l[1]) + l[2], l[1])
		h.global_position = e.to_global(p) + Vector3(0, 0.2, 0); h.velocity = Vector3.ZERO; h.visible = false; h.fige = true
		e.cam.fov = 70.0; e.cam.position = p; e.cam.rotation = Vector3(deg_to_rad(l[4]), deg_to_rad(l[3]), 0); e.cam.make_current(); e._ambiance(p)
		if OS.has_environment("PERF"):
			await att(1.0); var n0 = Engine.get_frames_drawn(); var t0 = Time.get_ticks_usec(); await att(1.2)
			print("  %-14s %5.1f ips, %d dessins, %d k triangles, logique %.1f ms, physique %.1f ms" % [n, (Engine.get_frames_drawn() - n0) / ((Time.get_ticks_usec() - t0) / 1e6), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000, Performance.get_monitor(Performance.TIME_PROCESS) * 1000, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000]); continue
		await att(0.35)
		print("  ", n, " ", Engine.get_frames_per_second(), " ips, ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " dessins, ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000, " k triangles")
		await photo("ville_" + String(n).replace("/", "_"))
