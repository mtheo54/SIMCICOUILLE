class_name MenuJeu
extends CanvasLayer
## Pause (Échap) : le jeu se fige et se floute, les choix glissent depuis la gauche.

const FLOU := """shader_type canvas_item;
uniform sampler2D ecran : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform float k = 0.0;
void fragment() {
	vec3 c = vec3(0.0);
	for (int i = 0; i < 12; i++) {
		float a = float(i) * 2.4;
		c += textureLod(ecran, SCREEN_UV + vec2(cos(a), sin(a) * 1.7) * sqrt(float(i) + 0.5) * 0.0035 * k, 2.2 * k).rgb;
	}
	c = c / 12.0;
	c = mix(c, vec3(dot(c, vec3(0.3, 0.6, 0.1))) * vec3(0.8, 0.8, 1.05), 0.35 * k) * (1.0 - 0.38 * k);
	COLOR = vec4(c, 1.0);
}"""

var monde: Node
var resultat: Label
var _voile: ColorRect
var _noir: ColorRect                    # derrière les options
var _liste: VBoxContainer
var _options: Control
var _info: Label
var _k := 0.0


func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	ThemeOnirique.adapter(get_window())
	var racine := Control.new()
	racine.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(racine)
	_voile = ColorRect.new()
	_voile.set_anchors_preset(Control.PRESET_FULL_RECT)
	var sm := ShaderMaterial.new()
	sm.shader = Shader.new()
	sm.shader.code = FLOU
	_voile.material = sm
	racine.add_child(_voile)
	var d := ThemeOnirique.degrade(Color(ThemeOnirique.NUIT, 0.92), Color(ThemeOnirique.NUIT, 0.0))
	d.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	d.offset_right = 900
	racine.add_child(d)
	_noir = ColorRect.new()
	_noir.color = Color(ThemeOnirique.NUIT, 0.6)
	_noir.set_anchors_preset(Control.PRESET_FULL_RECT)
	_noir.mouse_filter = Control.MOUSE_FILTER_IGNORE
	racine.add_child(_noir)
	_liste = VBoxContainer.new()
	_liste.position = Vector2(110, 150)
	_liste.add_theme_constant_override("separation", 4)
	racine.add_child(_liste)
	_liste.add_child(ThemeOnirique.texte("PAUSE", 96, ThemeOnirique.OR, true))
	_info = ThemeOnirique.texte("", 21, ThemeOnirique.DOUX)
	_liste.add_child(_info)
	var e := Control.new()
	e.custom_minimum_size.y = 26
	_liste.add_child(e)
	_liste.add_child(ItemMenu.new("REPRENDRE", fermer))
	_liste.add_child(ItemMenu.new("OPTIONS", _voir_options))
	_liste.add_child(ItemMenu.new("NOUVEAU MONDE", _nouveau_monde))
	_liste.add_child(ItemMenu.new("BANC D'ESSAI", _banc))
	_liste.add_child(ItemMenu.new("ACCUEIL", func():
		get_tree().paused = false
		get_tree().change_scene_to_file("res://scenes/accueil.tscn")))
	_liste.add_child(ItemMenu.new("QUITTER", func(): get_tree().quit()))
	resultat = ThemeOnirique.texte("", 21, Color(0.65, 1.0, 0.75))
	resultat.custom_minimum_size = Vector2(560, 0)
	resultat.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_liste.add_child(resultat)
	var o := PanneauOptions.new()
	o.change.connect(func(): if monde: monde.appliquer_qualite())
	o.add_child(ItemMenu.new("RETOUR", _voir_options, 38))
	_options = o
	_options.position = Vector2(110, 120)
	_options.visible = false
	racine.add_child(_options)
	visible = false


func _voir_options() -> void:
	_options.visible = not _options.visible
	_liste.visible = not _options.visible
	_noir.visible = _options.visible
	if _options.visible:
		_options.modulate.a = 0.0
		create_tween().tween_property(_options, "modulate:a", 1.0, 0.2)
		(_options as PanneauOptions).premier.grab_focus()


func _process(dt: float) -> void:
	if not visible:
		return
	_k = move_toward(_k, 1.0, dt * 5.0)
	var e := 1.0 - pow(1.0 - _k, 3.0)
	(_voile.material as ShaderMaterial).set_shader_parameter("k", e)
	_liste.position.x = lerpf(20.0, 110.0, e)
	_liste.modulate.a = e


func ouvrir() -> void:
	visible = true
	if monde:
		monde.combat.relacher()
		monde.combat.sauver()
	_k = 0.0
	_options.visible = false
	_liste.visible = true
	_noir.visible = false
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if monde and monde.gen:
		_info.text = "Monde n° %d     %s     Qualité %s" % [monde.gen.graine, Specialites.titre(monde.combat.duo[0], monde.combat.duo[1]), Qualite.NOMS[Qualite.niveau]]
	_liste.get_child(3).grab_focus()


func fermer() -> void:
	visible = false
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo and e.physical_keycode == KEY_ESCAPE:
		if monde and (monde.forge.visible or monde.fiche.visible):
			return                     # Échap ferme d'abord la Forge ou la fiche
		if not visible:
			ouvrir()
		elif _options.visible:
			_voir_options()
			_liste.get_child(4).grab_focus()
		else:
			fermer()
		get_viewport().set_input_as_handled()


func _nouveau_monde() -> void:
	fermer()
	if monde:
		monde.construire(randi() % 100000)


func _banc() -> void:
	fermer()
	if monde:
		monde.banc_essai()
