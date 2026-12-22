class_name Souvenir
extends CanvasLayer
## Une scène d'avant : deux bandes noires, un bord de nuit, le numéro de la nuit, et ce que disait le carnet.
## Sert aussi à la toute fin, sur la face cachée. « agir » ou « saut » passe à la phrase suivante.

var _k := 0.0                            # bandes : 0 absentes, 1 en place
var _titre := ""
var _titre_a := 0.0
var _mot := ""
var _part := 0.0
var _d: Control
var _bord: ColorRect


func _init() -> void:
	layer = 9


func _ready() -> void:
	_bord = ColorRect.new()
	_bord.set_anchors_preset(Control.PRESET_FULL_RECT)
	_bord.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = """shader_type canvas_item;
uniform float k = 0.0;
void fragment() { float d = length((UV - 0.5) * vec2(1.25, 1.05)); COLOR = vec4(0.03, 0.05, 0.2, smoothstep(0.3, 0.75, d) * 0.85 * k); }"""
	_bord.material = m
	add_child(_bord)
	_d = Control.new()
	_d.set_anchors_preset(Control.PRESET_FULL_RECT)
	_d.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_d.draw.connect(_dessiner)
	add_child(_d)


func ouvrir(titre: String) -> void:
	_titre = titre
	var t := create_tween().set_parallel()
	t.tween_property(self, "_k", 1.0, 0.6).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	t.tween_property(self, "_titre_a", 1.0, 0.8).set_delay(0.3)


func dire(t: String) -> void:
	_mot = t
	_part = 0.0


func fermer() -> void:
	_mot = ""
	var t := create_tween().set_parallel()
	t.tween_property(self, "_k", 0.0, 0.5)
	t.tween_property(self, "_titre_a", 0.0, 0.3)
	await t.finished
	queue_free()


func _process(dt: float) -> void:
	_part += dt * 34.0
	(_bord.material as ShaderMaterial).set_shader_parameter("k", _k)
	_d.queue_redraw()


func _dessiner() -> void:
	var v := _d.get_viewport_rect().size
	var h := v.y * 0.125 * _k
	_d.draw_rect(Rect2(0, 0, v.x, h), Color.BLACK)
	_d.draw_rect(Rect2(0, v.y - h, v.x, h), Color.BLACK)
	if _titre_a > 0.0:
		_d.draw_string(ThemeOnirique.gras(), Vector2(60, h - 34), _titre, HORIZONTAL_ALIGNMENT_LEFT, -1, 36, Color(0.72, 0.8, 1.0, _titre_a))
	if _mot != "":
		var t := _mot.substr(0, int(_part))
		var f := ThemeOnirique.normal()
		var l := f.get_string_size(_mot, HORIZONTAL_ALIGNMENT_LEFT, -1, 36).x
		var p := Vector2((v.x - l) * 0.5, v.y - h - 34)
		_d.draw_string_outline(f, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, 36, 14, Color(0, 0, 0, 0.75))
		_d.draw_string(f, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, 36, Color(0.97, 0.96, 0.9))
