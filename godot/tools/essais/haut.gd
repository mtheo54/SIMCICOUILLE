extends "base.gd"
func libre(p, vers, fov = 70.0):
	var k = Camera3D.new(); m.add_child(k); k.fov = fov; k.far = 3000; k.global_position = p; k.look_at(vers); k.make_current(); return k
func scenario():
	m.interface.visible = false
	var pt = [[Vector3(60, 0, 150), Vector3(0, 30, 0)], [Vector3(210, 0, -300), Vector3(330, 6, -420)], [Vector3(300, 0, -340), Vector3(100, 60, -100)]]
	var i = 0
	for v in pt:
		var p = v[0]; p.y = m.gen.hauteur(p.x, p.z) + float(OS.get_environment("HAUT") if OS.get_environment("HAUT") else "3.0")
		h.global_position = p - Vector3.UP * 1.5; m.herbe.suivre(p, true); m.arbres.suivre(p)
		libre(p, Vector3(v[1].x, p.y + v[1].y * 0.5, v[1].z)); for k in 6: await get_tree().process_frame
		await photo("h%d" % i); i += 1
