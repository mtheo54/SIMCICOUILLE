class_name Intro
extends Control
## L'introduction : un film tourné dans le moteur du jeu (vraie ville, vrai monde, vrais boss), une voix anglaise très grave,
## les sous-titres en français. Elle passe avant la toute première partie, et se revoit depuis l'accueil.
## On tient Espace, Échap, Entrée, un clic ou A pour la passer.
## Film, voix et ambiance viennent de tools/intro/ ; le minutage est dans assets/intro/plans.json.
## Une musique déposée sous assets/musique/intro.ogg se joue par-dessus l'ambiance.

const DOSSIER := "res://assets/intro/"
const SCENE := "res://scenes/intro.tscn"
const MONDE := "res://scenes/monde.tscn"
const ACCUEIL := "res://scenes/accueil.tscn"
const TENIR := 0.8                       # durée d'appui pour passer
const RATIO := 1280.0 / 576.0            # format du film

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
static var suite := MONDE                # où aller ensuite

var temps := 0.0
var fini := false
var horloge_libre := false               # vrai : le temps est donné de l'extérieur (captures, vidéo)
var _plans: Array = []
var _i := -1
var _voix: AudioStreamPlayer
var _ambiance: AudioStreamPlayer
var _musique: AudioStreamPlayer
var _cadre: Control
var _film: VideoStreamPlayer
var _noir: ColorRect
var _eclat: ColorRect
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
var _recale := 1.0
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
		if _film.stream:
			_film.play()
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
	var fond := ColorRect.new()
	fond.color = Color.BLACK
	fond.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fond)
	# le film remplit l'espace entre les deux bandes
	_cadre = Control.new()
	_cadre.clip_contents = true
	_cadre.anchor_right = 1.0
	_cadre.anchor_top = 0.075
	_cadre.anchor_bottom = 0.885
	add_child(_cadre)
	_film = VideoStreamPlayer.new()
	if ResourceLoader.exists(DOSSIER + "film.ogv"):      # sans lui : la voix et les sous-titres sur fond noir
		_film.stream = load(DOSSIER + "film.ogv")
	_film.expand = true
	_film.volume_db = -80.0
	_cadre.add_child(_film)
	_eclat = _voile(Color(1.0, 0.96, 0.9, 0.0))
	_noir = _voile(Color(0, 0, 0, 1))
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


func _voile(c: Color) -> ColorRect:
	var r := ColorRect.new()
	r.color = c
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cadre.add_child(r)
	return r


var _cadre_vu := Vector2.ZERO


## Le film couvre tout le cadre, quel que soit l'écran
func _cadrer() -> void:
	var t := _cadre.size
	if t == _cadre_vu:
		return
	_cadre_vu = t
	var f := Vector2(t.x, t.x / RATIO) if t.x / maxf(t.y, 1.0) > RATIO else Vector2(t.y * RATIO, t.y)
	_film.size = f
	_film.position = (t - f) * 0.5
	_film.pivot_offset = f * 0.5


func _placer(i: int) -> void:
	_i = i
	var id: String = _plans[i].id
	_texte.text = TEXTE[id]
	if NOMS.has(id):
		_nom.text = NOMS[id][0]
		_surnom.text = NOMS[id][1]


static func _fondu(t: float, debut: float, fin: float, entree: float, sortie: float) -> float:
	return smoothstep(debut, debut + entree, t) * (1.0 - smoothstep(fin - sortie, fin, t))


func _plan(id: String) -> Dictionary:
	for p in _plans:
		if p.id == id:
			return p
	return {}


## Tout ce qui s'écrit par-dessus le film ne dépend que du temps : on peut s'arrêter sur n'importe quel instant
func _peindre(t: float) -> void:
	_cadrer()                              # le cadre prend sa taille avant tout signal : on la relit à chaque image
	var i := 0
	while i + 1 < _plans.size() and t >= _plans[i + 1].debut:
		i += 1
	if i != _i:
		_placer(i)
	var p: Dictionary = _plans[i]
	var lum := smoothstep(0.3, 3.2, t)
	var ecl := 0.0
	if i > 0 and p.id in ["monstres", "grosh", "hydre", "ryu"]:
		ecl = 0.4 * exp(-(t - p.debut) * 11.0)
	if p.has("titre"):
		var u: float = t - p.titre
		# noir complet, puis le titre sur la ville éteinte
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
	_noir.color.a = 1.0 - lum
	_eclat.color.a = ecl if Qualite.o.flashs else ecl * 0.15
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
	_recale -= dt
	if _film.stream and _recale <= 0.0 and absf(_film.stream_position - temps) > 0.25 and temps < _film.get_stream_length() - 0.5:
		_film.stream_position = temps
		_recale = 1.5                      # chercher dans le film coûte : pas à chaque image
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
