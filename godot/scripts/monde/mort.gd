class_name Mort
extends CanvasLayer
## La mort du héros : le temps traîne, il s'écroule pour de bon, la caméra tourne autour de lui, le monde perd ses couleurs, on lit
## ce qui l'a eu, puis l'image se referme. « Sauter » ou « Agir » passe tout, d'un coup, dès les premiers instants.

const DUREE := 3.7                       # secondes réelles
const PASSER := 0.25                     # avant, on risquerait de passer sans le vouloir

var combat: Combat
var cause := ""
var _t := 0.0
var _fin := -1.0                         # l'image se rouvre
var _vite := false                       # passée d'une touche
var _pas := 0
var _voile: ColorRect
var _mat: ShaderMaterial
var _toile: Control
var _arene: Object


static func jouer(c: Combat, par: String) -> Mort:
	var m := Mort.new()
	m.combat = c
	m.cause = par
	m._arene = Arene.dedans
	c.heros.get_parent().add_child(m)
	return m


func _ready() -> void:
	layer = 12
	_voile = ColorRect.new()
	_voile.set_anchors_preset(Control.PRESET_FULL_RECT)
	_voile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://shaders/mort.gdshader")
	_voile.material = _mat
	add_child(_voile)
	_toile = Control.new()
	_toile.set_anchors_preset(Control.PRESET_FULL_RECT)
	_toile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toile.draw.connect(_dessin)
	add_child(_toile)
	combat.arene.ralentir(1.0)           # à plusieurs, le temps reste le même pour tous
	combat.arene.secousse(0.8)
	_interface(0.0)
	Bruits.jouer(combat.heros, "boum", combat.heros.global_position, 0.55, -2.0)


func _input(e: InputEvent) -> void:
	if _fin < 0.0 and _t > PASSER and (Touches.appui(e, "saut") or Touches.appui(e, "agir")):
		get_viewport().set_input_as_handled()
		passer()


func passer() -> void:
	if _fin < 0.0:
		_vite = true
		_relever()


func _process(dt: float) -> void:
	var reel := minf(dt / maxf(Engine.time_scale, 0.001), 0.05)
	_t += reel
	_pas = int(_t * 9.0)
	if not is_instance_valid(combat) or not combat.is_inside_tree():
		queue_free()
		return
	var iris := 1.4
	var gris := smoothstep(0.0, 0.5, _t)
	if _fin < 0.0:
		iris = lerpf(1.4, 0.0, smoothstep(DUREE - 0.75, DUREE - 0.08, _t))
		if _t >= DUREE:
			_relever()
	else:
		_fin += reel
		var d := 0.14 if _vite else 0.45
		gris = 0.0
		iris = lerpf(0.0, 1.4, clampf(_fin / d, 0.0, 1.0) ** 2.0)
		if _fin >= d:
			queue_free()
	var cam := get_viewport().get_camera_3d()
	var centre := Vector2(0.5, 0.55)
	if cam and _fin < 0.0:
		var p := combat.heros.global_position + Vector3.UP * 0.5
		if not cam.is_position_behind(p):
			centre = (cam.unproject_position(p) / get_viewport().get_visible_rect().size).clamp(Vector2(0.2, 0.2), Vector2(0.8, 0.8))
	_mat.set_shader_parameter("centre", centre)
	_mat.set_shader_parameter("aspect", _voile.size.x / maxf(_voile.size.y, 1.0))
	_mat.set_shader_parameter("gris", gris)
	_mat.set_shader_parameter("iris", iris)
	_toile.queue_redraw()


## L'interface s'efface le temps de la chute
func _interface(a: float) -> void:
	if is_instance_valid(combat) and is_instance_valid(combat.arene.hud):
		combat.arene.hud.modulate.a = a


func _exit_tree() -> void:
	_interface(1.0)


func _relever() -> void:
	_fin = 0.0
	_interface(1.0)
	combat.relever(_arene == Arene.dedans)       # l'arène a pu se terminer pendant ce temps


func _dessin() -> void:
	if _fin >= 0.0:
		return
	var vp := _toile.size
	var pas := _pas if Qualite.o.fremissement else 0
	var sort := smoothstep(DUREE - 0.7, DUREE - 0.35, _t)
	var a := clampf((_t - 0.45) / 0.16, 0.0, 1.0)
	if a > 0.0:
		# le mot claque à l'écran, trop grand, puis se pose de travers
		var e := 1.0 + pow(1.0 - a, 2.0) * 1.6
		_toile.draw_set_transform(Vector2(vp.x * 0.5, vp.y * 0.3 - sort * 420.0), -0.045, Vector2.ONE * e)
		Decoupe.etiquette(_toile, Vector2.ZERO, "TU T'ES EFFONDRÉ" if combat.heros.dessous and Arene.dedans == null else "À TERRE", 118, Decoupe.BLANC, Decoupe.NOIR, 0.5, 5, pas, Color(1.0, 0.16, 0.3), a)
	var b := clampf((_t - 0.75) / 0.14, 0.0, 1.0)
	if b > 0.0 and cause != "":
		_toile.draw_set_transform(Vector2(vp.x * 0.5 + (1.0 - b) * 500.0 + sort * vp.x, vp.y * 0.3 + 62), -0.045)
		Decoupe.etiquette(_toile, Vector2.ZERO, cause, 40, Decoupe.NOIR, Color(1.0, 0.16, 0.3), 0.5, 9, pas, Color.TRANSPARENT, b)
	if _t > PASSER:
		_toile.draw_set_transform(Vector2(vp.x * 0.5, vp.y - 60))
		Decoupe.etiquette(_toile, Vector2.ZERO, "%s : REPARTIR TOUT DE SUITE" % Touches.nom("saut").to_upper(), 30, Decoupe.NOIR, Decoupe.BLANC, 0.5, 13, 0, Color.TRANSPARENT, clampf((_t - PASSER) / 0.15, 0.0, 1.0) * (1.0 - sort))
	_toile.draw_set_transform(Vector2.ZERO)
