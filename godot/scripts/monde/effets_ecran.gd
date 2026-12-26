class_name EffetsEcran
extends Node3D
## Effets d'écran du combat dans le monde : distorsion de l'espace, impact frames, arrêt sur image, secousses, teintes,
## obscurcissement du ciel, voile rouge quand on est blessé, messages. Mêmes noms que dans l'arène : la magie s'en sert.

signal bombe_explosee

var heros: Heros
var env: Environment
var soleil: DirectionalLight3D
var hud: HudMonde
var _base := {}
var _impact: ColorRect
var _mat: ShaderMaterial
var _blanc: ColorRect
var _rouge: TextureRect
var _teinte: ColorRect
var _alerte: ColorRect                    # d'où vient le coup (alerte.gd)
var _t := -1.0
var _force := 1
var _stop := 0.0
var _lent := 0.0                        # ralenti de l'esquive parfaite (secondes réelles)
var _tw_ombre: Tween


func preparer(h: Heros, e: Environment, s: DirectionalLight3D) -> void:
	heros = h
	env = e
	soleil = s
	_base = {"soleil": s.light_energy, "ambiance": e.ambient_light_energy, "ciel": e.background_energy_multiplier}
	var cl := CanvasLayer.new()
	cl.layer = 5
	add_child(cl)
	cl.add_child(Distorsion.new())
	_teinte = _plein(Color.WHITE)
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_MUL
	_teinte.material = m
	_teinte.visible = false
	cl.add_child(_teinte)
	_blanc = _plein(Color(1, 0.97, 0.9, 0))
	cl.add_child(_blanc)
	var copie := BackBufferCopy.new()
	copie.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
	cl.add_child(copie)
	_impact = _plein(Color.WHITE)
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://shaders/impact.gdshader")
	_impact.material = _mat
	_impact.visible = false
	cl.add_child(_impact)
	# blessure : voile rouge sur les bords
	var g := Gradient.new()
	g.set_color(0, Color(0.8, 0.02, 0.02, 0.0))
	g.set_color(1, Color(0.75, 0.02, 0.04, 0.9))
	g.set_offset(0, 0.55)
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.0, 1.0)
	_rouge = TextureRect.new()
	_rouge.texture = gt
	_rouge.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_rouge.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rouge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rouge.modulate.a = 0.0
	cl.add_child(_rouge)
	_alerte = _plein(Color.WHITE)
	_alerte.material = ShaderMaterial.new()
	(_alerte.material as ShaderMaterial).shader = load("res://shaders/alerte_ecran.gdshader")
	_alerte.visible = false
	cl.add_child(_alerte)


var pressantes := []                      # menaces du moment, la plus pressante d'abord : [d'où, part, secondes restantes]


## Les bords de l'écran rougissent du côté d'où vient le coup : devant en haut, derrière en bas
func _prevenir() -> void:
	pressantes = Alerte.menaces(heros) if heros and heros.actif_combat() and not heros.fige else []
	var cam := get_viewport().get_camera_3d()
	_alerte.visible = not pressantes.is_empty() and cam != null and (hud == null or hud.visible)
	if not _alerte.visible:
		return
	var l := PackedVector4Array()
	for i in 6:
		var v := Vector4.ZERO
		if i < pressantes.size():
			var e: Vector3 = cam.global_basis.inverse() * ((pressantes[i][0] as Vector3) - heros.global_position)
			var d := Vector2(e.x, e.z)
			d = d.normalized() if d.length() > 0.2 else Vector2.UP
			v = Vector4(d.x, d.y, maxf(float(pressantes[i][1]), 0.02), 1.0 if float(pressantes[i][2]) < Alerte.SIGNAL else 0.0)
		l.append(v)
	var m := _alerte.material as ShaderMaterial
	m.set_shader_parameter("m", l)
	m.set_shader_parameter("aspect", _alerte.size.x / maxf(_alerte.size.y, 1.0))


## Autre monde, autre lumière : les effets repartent de cette ambiance
func changer_ambiance(e: Environment) -> void:
	if _tw_ombre:
		_tw_ombre.kill()
	env = e
	_nuit = 1.0
	_base = {"soleil": soleil.light_energy, "ambiance": e.ambient_light_energy, "ciel": e.background_energy_multiplier}


func _plein(c: Color) -> ColorRect:
	var r := ColorRect.new()
	r.color = c
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


func message(t: String, c := Color.WHITE) -> void:
	if hud:
		hud.message(t, c)


func impact(pos: Vector3, force := 1) -> void:
	_entendre(pos, 0.8 if force >= 2 else 0.4)
	if (_t >= 0.0 and force <= _force) or heros.global_position.distance_to(pos) > 90.0:
		return
	_force = force
	_t = 0.0
	var cam := get_viewport().get_camera_3d()
	var c := Vector2(0.5, 0.5)
	if cam and not cam.is_position_behind(pos):
		c = cam.unproject_position(pos) / get_viewport().get_visible_rect().size
	_mat.set_shader_parameter("centre", c.clamp(Vector2.ZERO, Vector2.ONE))
	_mat.set_shader_parameter("graine", randf() * 100.0)
	_impact.visible = Qualite.o.flashs
	hitstop(0.08 if force == 1 else 0.15)


func hitstop(d: float) -> void:
	if Qualite.o.arret_image and not Reseau.actif:       # à plusieurs, le temps est le même pour tous
		_stop = maxf(_stop, d)


var rythme := 1.0                        # vitesse ordinaire du jeu (mode développeur)


func regler_rythme(v: float) -> void:
	rythme = v
	Engine.time_scale = v


## Le temps traîne un moment
func ralentir(d: float) -> void:
	if Reseau.actif:
		return
	_lent = maxf(_lent, d)
	Engine.time_scale = 0.35


func secousse(a: float, pos := Vector3.INF) -> void:
	if pos != Vector3.INF:
		_entendre(pos, a)
		a *= clampf(1.4 - heros.global_position.distance_to(pos) / 40.0, 0.05, 1.0)
	heros.secouer(a)


## Un choc s'entend, et fait fuir les animaux autour
func _entendre(pos: Vector3, a: float) -> void:
	Bruits.jouer(self, "boum" if a >= 0.6 else "impact", pos, clampf(1.35 - a * 0.6, 0.6, 1.3), a * 6.0 - 3.0)
	for n in get_tree().get_nodes_in_group("animaux"):
		n.effrayer(pos, 14.0 + 40.0 * a)


func blessure(a: float) -> void:
	_rouge.modulate.a = maxf(_rouge.modulate.a, a)


func flash_ecran(a: float) -> void:
	_blanc.color.a = a if Qualite.o.flashs else minf(a, 0.12)


func teinte(c: Color, duree: float) -> void:
	_teinte.visible = true
	_teinte.color = Color.WHITE
	var tw := create_tween()
	tw.tween_property(_teinte, "color", c, 0.35)
	tw.tween_interval(duree)
	tw.tween_property(_teinte, "color", Color.WHITE, 0.6)
	tw.tween_callback(func(): _teinte.visible = false)


func assombrir(niveau: float, transition: float, duree: float) -> void:
	if _tw_ombre:
		_tw_ombre.kill()               # un seul à la fois : sinon la lumière pourrait rester éteinte
	_tw_ombre = create_tween().set_parallel(true)
	_tw_ombre.tween_property(soleil, "light_energy", _base.soleil * niveau, transition)
	_tw_ombre.tween_property(env, "ambient_light_energy", _base.ambiance * niveau, transition)
	_tw_ombre.tween_property(env, "background_energy_multiplier", _base.ciel * maxf(niveau, 0.08), transition)
	_tw_ombre.chain().tween_interval(duree)
	_tw_ombre.chain().tween_property(soleil, "light_energy", _base.soleil, 1.5)
	_tw_ombre.tween_property(env, "ambient_light_energy", _base.ambiance, 1.5)
	_tw_ombre.tween_property(env, "background_energy_multiplier", _base.ciel, 1.5)


var _nuit := 1.0

## Une nuit qui dure : la lumière « normale » devient celle-ci, les autres effets y reviennent. 1 : le jour
func nuit(k: float) -> void:
	for x in _base:
		_base[x] = float(_base[x]) / _nuit * k
	_nuit = k
	if _tw_ombre:
		_tw_ombre.kill()
	_tw_ombre = create_tween().set_parallel(true)
	_tw_ombre.tween_property(soleil, "light_energy", _base.soleil, 2.0)
	_tw_ombre.tween_property(env, "ambient_light_energy", _base.ambiance, 2.0)
	_tw_ombre.tween_property(env, "background_energy_multiplier", _base.ciel, 2.0)


## La lumière du jour revient tout de suite
func eclaircir() -> void:
	if _tw_ombre:
		_tw_ombre.kill()
	soleil.light_energy = _base.soleil
	env.ambient_light_energy = _base.ambiance
	env.background_energy_multiplier = _base.ciel


func _process(dt: float) -> void:
	_prevenir()
	var reel := dt / maxf(Engine.time_scale, 0.001)
	if _stop > 0.0:
		_stop -= reel
		Engine.time_scale = 0.05 if _stop > 0.0 else (0.35 if _lent > 0.0 else rythme)
	elif _lent > 0.0:
		_lent -= reel
		Engine.time_scale = 0.35 if _lent > 0.0 else rythme
	if _t >= 0.0:
		_t += reel
		var duree := Distorsion.DUREE_MAX      # très bref, même pour les plus gros sorts
		var k := clampf((duree - _t) / 0.05, 0.0, 1.0)
		_mat.set_shader_parameter("k", k)
		_mat.set_shader_parameter("mode", 1.0 if _force >= 2 and _t >= 0.05 and _t < 0.09 else 0.0)
		_mat.set_shader_parameter("lignes", clampf(1.0 - _t / duree, 0.0, 1.0))
		if _t > duree:
			_t = -1.0
			_force = 0
			_impact.visible = false
	_blanc.color.a = maxf(_blanc.color.a - reel * 1.6, 0.0)
	_rouge.modulate.a = maxf(_rouge.modulate.a - reel * 1.3, 0.0)


func _exit_tree() -> void:
	Engine.time_scale = 1.0
