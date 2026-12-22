class_name Lunette
extends CanvasLayer
## Ce qu'on voit dans la lunette de l'observatoire : un rond de ciel tremblant, du noir autour, et une phrase écrite à la main.

const TEXTES := ["Il dort. On lui a cousu la bouche. Sur la lunette, une adresse gravée : « la porte bleue, place du marché ».", "Un fil a lâché.", "Il a bougé pendant que tu clignais des yeux.",
	"Ces cratères n'étaient pas là hier.", "Ce ne sont pas des cratères.", "Il sourit. Ne souris pas.",
	"Il ne regarde pas la ville. Il te regarde, toi.", "Tu entends les clous grincer ?", "Encore un. Il compte avec toi.", "Il t'attend."]
const PAIX := "Il dort. Pour de vrai, cette fois. Ne fais pas de bruit."
const CAUCHEMAR := "Il fait un cauchemar. Il a besoin de sa lanterne."
const REPOS := "Il a fermé l'œil. Il fait semblant."

var noir := 1.0                          # 1 : rien, 0 : on voit
var _fond: ColorRect
var _mot: Label
var _mat: ShaderMaterial


func _ready() -> void:
	layer = 8
	_fond = ColorRect.new()
	_fond.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fond.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mat = ShaderMaterial.new()
	_mat.shader = Shader.new()
	_mat.shader.code = """shader_type canvas_item;
uniform float noir = 1.0;
void fragment() {
	vec2 r = vec2(1.0 / SCREEN_PIXEL_SIZE.x, 1.0 / SCREEN_PIXEL_SIZE.y);
	vec2 p = (FRAGCOORD.xy - r * 0.5) / r.y;
	p += 0.004 * vec2(sin(TIME * 1.7), cos(TIME * 1.3));
	float d = length(p);
	float a = smoothstep(0.425, 0.44, d);
	float bague = smoothstep(0.012, 0.0, abs(d - 0.446)) * (0.35 + 0.65 * smoothstep(-0.4, 0.5, -p.y - p.x * 0.6));
	float ombre = smoothstep(0.2, 0.44, d) * 0.65;
	COLOR = vec4(vec3(0.42, 0.28, 0.12) * bague * (1.0 - noir), max(max(a, ombre), noir));
}"""
	_fond.material = _mat
	add_child(_fond)
	_mot = Label.new()
	_mot.set_anchors_preset(Control.PRESET_FULL_RECT)
	_mot.anchor_top = 0.84
	_mot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_mot.add_theme_font_override("font", load("res://assets/fonts/bc-600.woff2"))
	_mot.add_theme_font_size_override("font_size", 34)
	_mot.add_theme_color_override("font_color", Color(0.86, 0.84, 0.76))
	_mot.add_theme_color_override("font_outline_color", Color.BLACK)
	_mot.add_theme_constant_override("outline_size", 10)
	_mot.visible_ratio = 0.0
	add_child(_mot)


func _process(_dt: float) -> void:
	_mat.set_shader_parameter("noir", noir)


func dire(t: String, duree := 1.6) -> void:
	_mot.text = t
	_mot.visible_ratio = 0.0
	create_tween().tween_property(_mot, "visible_ratio", 1.0, duree)


func voiler(k: float, t: float) -> void:
	var tw := create_tween()
	tw.tween_property(self, "noir", k, t)
	await tw.finished
