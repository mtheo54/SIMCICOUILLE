class_name EffetReve
extends CanvasLayer
## Le rêve se dérègle à l'écran (shaders/reve_ecran.gdshader). fond : ce qui dure (léger, on doit pouvoir se battre) ;
## coup : une secousse brève qui retombe toute seule, quand le décor change.

const NOMS := ["tranches", "couleurs", "onde", "miroir", "inverse", "tourne", "delave"]

var fond := {}
var _v := {}
var _coups: Array = []                   # [valeurs, durée, temps]
var _mat: ShaderMaterial
var _r: ColorRect
var _t := 0.0


func _init() -> void:
	layer = 4                              # sous les effets du combat et l'interface


func _ready() -> void:
	var b := BackBufferCopy.new()
	b.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
	add_child(b)
	_r = ColorRect.new()
	_r.set_anchors_preset(Control.PRESET_FULL_RECT)
	_r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://shaders/reve_ecran.gdshader")
	_r.material = _mat
	add_child(_r)
	visible = false


func coup(valeurs: Dictionary, duree := 0.6) -> void:
	_coups.append([valeurs, duree, 0.0])


## Le décor bascule d'un tableau à l'autre
func bascule(force := 1.0) -> void:
	coup({"tranches": 1.0 * force, "couleurs": 2.5 * force}, 0.9)
	coup({"inverse": 0.85 * force}, 0.16)
	coup({"tourne": 1.4 * force * [-1.0, 1.0][randi() % 2]}, 1.3)


func _process(dt: float) -> void:
	_t += dt
	var actif := false
	for n in NOMS:
		_v[n] = lerpf(float(_v.get(n, 0.0)), float(fond.get(n, 0.0)), 1.0 - exp(-dt * 1.6))
		var x := float(_v[n])
		for c in _coups:
			var u := float(c[2]) / float(c[1])
			x += float((c[0] as Dictionary).get(n, 0.0)) * (1.0 - u) * (1.0 - u)
		if n == "inverse" or n == "miroir":
			x = clampf(x, 0.0, 1.0)
		actif = actif or absf(x) > 0.004
		_mat.set_shader_parameter(n, x)
	for c in _coups:
		c[2] += dt
	_coups = _coups.filter(func(c: Array) -> bool: return c[2] < c[1])
	_mat.set_shader_parameter("t", _t)
	visible = actif
