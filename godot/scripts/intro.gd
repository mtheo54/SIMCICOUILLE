class_name Intro
extends Control
## L'introduction : quinze tableaux, une voix grave, un mythe. Elle passe avant la toute première partie,
## et se revoit depuis l'accueil. On tient Espace, Échap, Entrée, un clic ou A pour la passer.
## Images, voix et ambiance viennent de tools/intro/ ; le minutage est dans assets/intro/plans.json.
## Une musique déposée sous assets/musique/intro.ogg se joue par-dessus l'ambiance.

const DOSSIER := "res://assets/intro/"
const SCENE := "res://scenes/intro.tscn"
const MONDE := "res://scenes/monde.tscn"
const ACCUEIL := "res://scenes/accueil.tscn"
const TENIR := 0.8                       # durée d'appui pour passer
const ENCRE := 1.0                       # durée du passage d'un tableau à l'autre

## Ce qui s'écrit à l'écran (la voix, elle, lit tools/intro/narration.json)
const TEXTE := {
	"ville": "Il y a cent ans, une ville a décidé de ne plus jamais dormir.",
	"reveil": "Elle construisit une machine : le Réveil. Et le sommeil mourut.",
	"insomnie": "Plus de nuit. Plus de repos. Plus un seul rêve.",
	"chute": "Mais un rêve qu'on abandonne ne meurt pas. Il tombe. Il s'entasse. Il attend.",
	"monde": "Cent ans de rêves perdus ont fait un monde. Des forêts. Des neiges. Des royaumes que personne n'a bâtis.",
	"faim": "Puis vint la faim. Celle de toutes les nuits vides. On la nomma la Nuit blanche.",
	"monstres": "Elle entra dans les plus grands rêves. Et les plus grands rêves devinrent des monstres.",
	"grosh": "Grosh, roi des gobelins, que nul n'a jamais aimé.",
	"hydre": "L'Hydre, la colère qui repousse toujours.",
	"ryu": "Et Kokuryū, le dragon noir. Le deuil que personne n'a voulu porter.",
	"veille": "En bas, les machines veillent. En haut, les rêves pourrissent. Et nul ne ferme l'œil.",
	"endormi": "Jusqu'à cette nuit. Quelqu'un s'est endormi.",
	"ames": "Deux âmes dans un seul corps. Des runes au creux des mains.",
	"appel": "Forge tes sorts. Brise les rêves gâtés. Et descends, jusqu'à la ville qui ne dort pas.",
	"nuit": "Rends-lui la nuit.",
}
const NOMS := {"grosh": ["GROSH", "Roi des gobelins"], "hydre": ["L'HYDRE", "La colère"], "ryu": ["KOKURYŪ", "Le dragon noir"]}
## Mouvement de caméra de chaque tableau : [centre, zoom, inclinaison] au début puis à la fin, élan de l'œil, teinte, braises
const VUES := {
	"ville": [[0.50, 0.56, 1.06, 0.0], [0.50, 0.34, 1.42, 0.02], Vector2(0.0, 0.05), Color(0.45, 0.3, 1.0), 0.25],
	"reveil": [[0.50, 0.62, 1.30, -0.03], [0.50, 0.46, 1.06, 0.01], Vector2(0.02, -0.05), Color(1.0, 0.35, 0.3), 0.5],
	"insomnie": [[0.44, 0.52, 1.18, 0.0], [0.57, 0.50, 1.18, 0.0], Vector2(0.06, 0.0), Color(0.3, 0.45, 1.0), 0.0],
	"chute": [[0.50, 0.40, 1.10, 0.05], [0.50, 0.60, 1.24, -0.05], Vector2(0.0, 0.07), Color(0.45, 0.5, 1.0), 0.35],
	"monde": [[0.44, 0.54, 1.22, 0.0], [0.54, 0.47, 1.06, 0.0], Vector2(0.06, -0.02), Color(1.0, 0.62, 0.35), 0.4],
	"faim": [[0.50, 0.56, 1.04, 0.0], [0.50, 0.42, 1.36, 0.0], Vector2(0.0, 0.03), Color(0.75, 0.85, 1.0), 0.45],
	"monstres": [[0.46, 0.58, 1.16, 0.0], [0.54, 0.52, 1.26, 0.0], Vector2(0.06, 0.01), Color(1.0, 0.25, 0.1), 0.9],
	"grosh": [[0.50, 0.60, 1.12, 0.03], [0.54, 0.34, 1.34, -0.01], Vector2(0.05, 0.03), Color(1.0, 0.5, 0.15), 1.0],
	"hydre": [[0.44, 0.44, 1.30, -0.03], [0.56, 0.42, 1.14, 0.02], Vector2(0.06, 0.0), Color(0.5, 1.0, 0.25), 0.6],
	"ryu": [[0.52, 0.52, 1.06, 0.0], [0.36, 0.64, 1.40, 0.04], Vector2(0.05, 0.02), Color(1.0, 0.12, 0.1), 1.0],
	"veille": [[0.50, 0.62, 1.22, 0.0], [0.50, 0.47, 1.05, 0.0], Vector2(0.0, -0.06), Color(0.6, 0.3, 1.0), 0.3],
	"endormi": [[0.50, 0.50, 1.05, 0.0], [0.373, 0.50, 2.30, 0.0], Vector2(0.02, 0.0), Color(0.4, 0.45, 1.0), 0.0],
	"ames": [[0.50, 0.56, 1.22, 0.0], [0.50, 0.50, 1.06, 0.0], Vector2(0.03, 0.02), Color(0.6, 0.4, 1.0), 0.7],
	"appel": [[0.52, 0.46, 1.06, 0.0], [0.58, 0.58, 1.20, 0.0], Vector2(-0.05, 0.03), Color(0.65, 0.4, 1.0), 0.5],
	"nuit": [[0.50, 0.50, 1.06, 0.0], [0.50, 0.50, 1.70, 0.0], Vector2(0.0, 0.0), Color(0.45, 0.45, 1.0), 0.0],
}
const FENETRE := Vector4(0.373, 0.5, 0.0385, 0.078)       # celle qui s'éteint dans « endormi »

static var suite := MONDE                # où aller ensuite

var temps := 0.0
var fini := false
var horloge_libre := false               # vrai : le temps est donné de l'extérieur (captures, vidéo)
var _plans: Array = []
var _i := -1
var _voix: AudioStreamPlayer
var _ambiance: AudioStreamPlayer
var _musique: AudioStreamPlayer
var _toile: ColorRect
var _m: ShaderMaterial
var _texte: Label
var _nom: Label
var _surnom: Label
var _filet: Control
var _titre: Label
var _sous: Label
var _bandes: Array[ColorRect] = []
var _passer: Control
var _tenu := 0.0
var _montre := 0.0
var _serif: Font
var _italique: Font


static func a_voir() -> bool:
	return not Qualite.o.intro_vue


static func _police(nom: String) -> Font:
	var f := FontVariation.new()
	f.base_font = load("res://assets/fonts/%s-latin.woff2" % nom)
	f.fallbacks = [load("res://assets/fonts/%s-latin-ext.woff2" % nom)]
	return f


func _ready() -> void:
	Qualite.charger()
	Qualite.son(true)
	ThemeOnirique.adapter(get_window())
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_serif = _police("cinzel")
	_italique = _police("cormorant")
	_plans = JSON.parse_string(FileAccess.get_file_as_string(DOSSIER + "plans.json"))
	_monter()
	Musique.jouer(get_tree(), "", 1.0)
	_voix = _lecteur(load(DOSSIER + "voix.ogg"), "Voix", 0.0)
	var mus := Musique.trouver("intro")
	if mus:
		if "loop" in mus:
			mus.set("loop", false)
		_musique = _lecteur(mus, "Musique", 0.0)
	_ambiance = _lecteur(load(DOSSIER + "ambiance.ogg"), "Effets", -8.0 if mus else -2.0)
	if not horloge_libre:
		for l in [_voix, _ambiance, _musique]:
			if l:
				l.play()
		if suite == MONDE:
			ResourceLoader.load_threaded_request(MONDE)
	_placer(0)
	_peindre(0.0)


func _lecteur(s: AudioStream, bus: String, db: float) -> AudioStreamPlayer:
	var l := AudioStreamPlayer.new()
	l.stream = s
	l.bus = bus
	l.volume_db = db
	add_child(l)
	return l


func _etiquette(f: Font, taille: int, couleur: Color, y: float, espace := 0) -> Label:
	var l := Label.new()
	var v := FontVariation.new()
	v.base_font = f
	v.spacing_glyph = espace
	l.add_theme_font_override("font", v)
	l.add_theme_font_size_override("font_size", taille)
	l.add_theme_color_override("font_color", couleur)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	l.add_theme_constant_override("shadow_offset_y", 3)
	l.add_theme_constant_override("shadow_outline_size", 10)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.anchor_left = 0.08
	l.anchor_right = 0.92
	l.anchor_top = y
	l.anchor_bottom = y
	l.grow_vertical = Control.GROW_DIRECTION_BOTH
	l.modulate.a = 0.0
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	return l


func _monter() -> void:
	_toile = ColorRect.new()
	_toile.set_anchors_preset(Control.PRESET_FULL_RECT)
	_m = ShaderMaterial.new()
	_m.shader = load("res://shaders/intro.gdshader")
	var n := FastNoiseLite.new()
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.fractal_octaves = 5
	n.frequency = 0.008
	var g := NoiseTexture2D.new()
	g.width = 512
	g.height = 512
	g.seamless = true
	g.generate_mipmaps = true
	g.noise = n
	_m.set_shader_parameter("bruit", g)
	_m.set_shader_parameter("eteinte", FENETRE)
	_toile.material = _m
	add_child(_toile)
	for i in 2:
		var b := ColorRect.new()
		b.color = Color.BLACK
		b.anchor_right = 1.0
		b.anchor_top = 0.0 if i == 0 else 0.885
		b.anchor_bottom = 0.075 if i == 0 else 1.0
		add_child(b)
		_bandes.append(b)
	_texte = _etiquette(_italique, 38, Color(0.96, 0.93, 0.86), 0.942)
	_texte.anchor_left = 0.03
	_texte.anchor_right = 0.97
	_nom = _etiquette(_serif, 104, Color(0.98, 0.93, 0.82), 0.735, 16)
	_surnom = _etiquette(_italique, 40, Color(0.92, 0.84, 0.7), 0.838, 4)
	_filet = Control.new()
	_filet.anchor_left = 0.5
	_filet.anchor_right = 0.5
	_filet.anchor_top = 0.798
	_filet.anchor_bottom = 0.798
	_filet.draw.connect(func():
		var l := 330.0 * _filet.scale.x
		var c := Color(0.95, 0.82, 0.55)
		_filet.draw_polygon([Vector2(-l, 0), Vector2(0, -1.6), Vector2(l, 0), Vector2(0, 1.6)], [c])
		_filet.draw_polygon([Vector2(-8, 0), Vector2(0, -8), Vector2(8, 0), Vector2(0, 8)], [c]))
	_filet.modulate.a = 0.0
	add_child(_filet)
	_titre = _etiquette(_serif, 190, Color(1.0, 0.95, 0.86), 0.47, 30)
	_titre.autowrap_mode = TextServer.AUTOWRAP_OFF
	_titre.text = "ONIRIQUE"
	_sous = _etiquette(_italique, 44, Color(0.8, 0.8, 1.0), 0.62, 5)
	_sous.text = "Le monde du dessus t'attend"
	_passer = Control.new()
	_passer.anchor_left = 1.0
	_passer.anchor_right = 1.0
	_passer.position = Vector2(-60, 34)
	_passer.modulate.a = 0.0
	_passer.draw.connect(_dessiner_passer)
	add_child(_passer)


func _dessiner_passer() -> void:
	var f := ThemeOnirique.normal()
	var t := "MAINTIENS POUR PASSER"
	var l := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
	_passer.draw_string(f, Vector2(-l - 36, 9), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(1, 1, 1, 0.85))
	_passer.draw_arc(Vector2.ZERO, 17, 0, TAU, 40, Color(1, 1, 1, 0.25), 4.0, true)
	if _tenu > 0.0:
		_passer.draw_arc(Vector2.ZERO, 17, -PI / 2, -PI / 2 + TAU * minf(_tenu / TENIR, 1.0), 40, ThemeOnirique.OR, 5.0, true)


func _image(nom: String) -> Array:
	return [load(DOSSIER + nom + ".jpg"), load(DOSSIER + nom + "_p.jpg")]


## Met le tableau i en place, et le suivant derrière
func _placer(i: int) -> void:
	_i = i
	var id: String = _plans[i].id
	var x := _image(id)
	_m.set_shader_parameter("a", x[0])
	_m.set_shader_parameter("a_r", x[1])
	_m.set_shader_parameter("teinte_a", VUES[id][3])
	var br := Vector2(VUES[id][4], 0)
	if i + 1 < _plans.size():
		var s: String = _plans[i + 1].id
		x = _image(s)
		_m.set_shader_parameter("b", x[0])
		_m.set_shader_parameter("b_r", x[1])
		_m.set_shader_parameter("teinte_b", VUES[s][3])
		br.y = VUES[s][4]
	_m.set_shader_parameter("braises", br)
	_texte.text = TEXTE[id]
	if NOMS.has(id):
		_nom.text = NOMS[id][0]
		_surnom.text = NOMS[id][1]


## Caméra d'un tableau à l'instant t : [vec4 centre zoom inclinaison, glissement]
func _camera(i: int, t: float) -> Array:
	var p: Dictionary = _plans[i]
	var v: Array = VUES[p.id]
	var k := clampf((t - p.debut + ENCRE) / (p.fin - p.debut + ENCRE), 0.0, 1.0)
	k = lerpf(k, k * k * (3.0 - 2.0 * k), 0.45)
	var d: Array = v[0]
	var f: Array = v[1]
	var c := Vector4(lerpf(d[0], f[0], k), lerpf(d[1], f[1], k), lerpf(d[2], f[2], k), lerpf(d[3], f[3], k))
	# un coup à l'arrivée : l'image recule d'un cran et tremble
	var s: float = t - p.debut
	if s >= 0.0 and s < 1.2 and p.id not in ["monde", "endormi", "ames", "nuit"]:
		var a: float = exp(-s * 6.0) * float(Qualite.o.secousses)
		c.z *= 1.0 + 0.045 * a
		c.x += sin(s * 61.0) * 0.006 * a
		c.y += cos(s * 53.0) * 0.008 * a
	# garder l'image plus grande que l'écran
	var m := 0.5 / c.z + 0.012
	c.x = clampf(c.x, m, 1.0 - m) if m < 0.5 else 0.5
	c.y = clampf(c.y, m, 1.0 - m) if m < 0.5 else 0.5
	return [c, (v[2] as Vector2) * (k * 2.0 - 1.0)]


static func _fondu(t: float, debut: float, fin: float, entree: float, sortie: float) -> float:
	return smoothstep(debut, debut + entree, t) * (1.0 - smoothstep(fin - sortie, fin, t))


func _plan(id: String) -> Dictionary:
	for p in _plans:
		if p.id == id:
			return p
	return {}


## Tout l'affichage ne dépend que du temps : on peut s'arrêter sur n'importe quel instant
func _peindre(t: float) -> void:
	var i := 0
	while i + 1 < _plans.size() and t >= _plans[i + 1].debut:
		i += 1
	if i != _i:
		_placer(i)
	var p: Dictionary = _plans[i]
	var taille := size if size.y > 0 else Vector2(1600, 900)
	_m.set_shader_parameter("ratio", taille.x / taille.y)
	_m.set_shader_parameter("temps", t)
	var c := _camera(i, t)
	_m.set_shader_parameter("cam_a", c[0])
	_m.set_shader_parameter("glisse_a", c[1])
	var mel := 0.0
	if i + 1 < _plans.size():
		mel = clampf((t - p.fin + ENCRE) / ENCRE, 0.0, 1.0)
		c = _camera(i + 1, t)
		_m.set_shader_parameter("cam_b", c[0])
		_m.set_shader_parameter("glisse_b", c[1])
	_m.set_shader_parameter("melange", mel)
	_m.set_shader_parameter("extinction", smoothstep(p.noir, p.noir + 0.07, t) if p.has("noir") else 0.0)
	var lum := smoothstep(0.3, 3.2, t)
	var ecl := 0.0
	if i > 0 and p.id in ["reveil", "monstres", "grosh", "hydre", "ryu"]:
		ecl = 0.32 * exp(-(t - p.debut) * 9.0)
	if p.has("titre"):
		var u: float = t - p.titre
		# noir complet, puis le titre
		lum *= 1.0 - smoothstep(-0.75, -0.55, u) * (1.0 - 0.34 * smoothstep(0.0, 1.6, u))
		ecl += 0.5 * exp(-u * 4.0) if u >= 0.0 else 0.0
		_titre.modulate.a = _fondu(u, 0.0, p.fin - p.titre, 0.05, 1.3)
		_titre.scale = Vector2.ONE * (1.0 + 0.09 * exp(-maxf(u, 0.0) * 5.0) + maxf(u, 0.0) * 0.008)
		_sous.modulate.a = _fondu(u, 1.2, p.fin - p.titre, 1.0, 1.0)
		lum *= 1.0 - smoothstep(p.fin - 1.2, p.fin - 0.1, t)
	else:
		_titre.modulate.a = 0.0
		_sous.modulate.a = 0.0
	_titre.pivot_offset = _titre.size / 2.0
	_m.set_shader_parameter("lumiere", lum)
	_m.set_shader_parameter("eclair", ecl if Qualite.o.flashs else ecl * 0.15)
	_texte.modulate.a = _fondu(t, p.voix - 0.15, minf(p.fin_voix + 1.0, p.fin), 0.35, 0.35)
	var nom := _fondu(t, p.debut + 0.15, p.fin - 0.2, 0.25, 0.4) if NOMS.has(p.id) else 0.0
	var e: float = clampf((t - p.debut) / 0.9, 0.0, 1.0)
	e = 1.0 - pow(1.0 - e, 3.0)
	_nom.modulate.a = nom
	_nom.scale = Vector2.ONE * (1.12 - 0.12 * e)
	_nom.pivot_offset = _nom.size / 2.0
	_surnom.modulate.a = nom * smoothstep(p.debut + 0.5, p.debut + 1.0, t)
	_filet.modulate.a = nom
	_filet.scale.x = maxf(e, 0.01)


func _process(dt: float) -> void:
	if fini or horloge_libre:
		return
	temps += dt
	# l'image suit la voix, pas l'inverse
	if _voix.playing:
		var v := _voix.get_playback_position() + AudioServer.get_time_since_last_mix()
		if absf(v - temps) > 0.12:
			temps = v
	_peindre(temps)
	var tient := Input.is_action_pressed("ui_accept") or Input.is_action_pressed("ui_cancel") or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or Input.is_joy_button_pressed(0, JOY_BUTTON_A) or Input.is_joy_button_pressed(0, JOY_BUTTON_START)
	_tenu = _tenu + dt if tient and temps > 0.4 else 0.0
	_montre = maxf(_montre - dt, 0.0)
	_passer.modulate.a = move_toward(_passer.modulate.a, 1.0 if _montre > 0.0 or _tenu > 0.0 else 0.0, dt * 4.0)
	_passer.queue_redraw()
	if _tenu >= TENIR or temps >= float(_plans[-1].fin):
		_finir()


func _input(e: InputEvent) -> void:
	if (e is InputEventKey or e is InputEventMouseButton or e is InputEventJoypadButton) and e.is_pressed():
		_montre = 2.5


func _finir() -> void:
	fini = true
	Qualite.o.intro_vue = true
	Qualite.sauver()
	var tw := create_tween().set_parallel()
	for l in [_voix, _ambiance, _musique]:
		if l:
			tw.tween_property(l, "volume_db", -60.0, 0.6)
	tw.tween_property(self, "modulate", Color.BLACK, 0.6)
	tw.chain().tween_callback(func(): get_tree().change_scene_to_file(suite))
