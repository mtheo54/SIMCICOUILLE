extends "base.gd"
# Mémoire du programme entier (pas seulement celle que Godot compte), étape par étape. NIV=0..3
func mo(t: String) -> void:
	await att(0.4); var s := []; OS.execute("powershell", ["-NoProfile", "-Command", "$p=Get-Process -Id %d; [int]($p.PrivateMemorySize64/1MB); [int]($p.WorkingSet64/1MB)" % OS.get_process_id()], s)
	print("MEM %-26s programme / en RAM : %s Mo | Godot %d | video %d (images %d, formes %d)" % [t, " / ".join(s[0].strip_edges().split("\r\n")), OS.get_static_memory_usage() / 1048576, int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)) / 1048576, int(Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED)) / 1048576, int(Performance.get_monitor(Performance.RENDER_BUFFER_MEM_USED)) / 1048576])
func scenario():
	Qualite.charger(); Qualite.detail = {}; Qualite.niveau = int(OS.get_environment("NIV")); Qualite.o.methode = "auto"; m.appliquer_qualite(); await mo("monde du dessus")
	var e = m.envers; e.construire(); await mo("ville bâtie, cachée")
	if OS.has_environment("SANSOCC"):
		get_viewport().use_occlusion_culling = false
	e.entrer(); await mo("ville montrée"); e.arriver(e.cab_depart); await att(2.0); await mo("dans la ville")
	h.global_position = e.to_global(Vector3(0, Cite.sol(0, -60) + 0.6, -60)); await att(3.0); await mo("au centre")
	h.global_position = e.to_global(Vector3(330, Cite.sol(330, -600) + 0.6, -600)); await att(3.0); await mo("au bois")
