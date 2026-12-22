class_name ThemeOnirique
extends RefCounted
## Style commun des menus : polices Barlow Condensed, or et nuit, petits sons d'interface fabriqués par code.

const OR := Color(1.0, 0.8, 0.42)
const TEXTE := Color(0.97, 0.95, 0.92)
const DOUX := Color(0.8, 0.8, 0.88, 0.85)
const NUIT := Color(0.035, 0.03, 0.08)

static var _sons := {}


static func gras() -> Font:
	return load("res://assets/fonts/bc-800.woff2")


static func normal() -> Font:
	return load("res://assets/fonts/bc-600.woff2")


## L'interface est dessinée pour 1600 × 900 et s'adapte à toutes les fenêtres (la 3D reste en pleine résolution)
static func adapter(w: Window, oui := true) -> void:
	w.content_scale_size = Vector2i(1600, 900) if oui else Vector2i.ZERO
	w.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS if oui else Window.CONTENT_SCALE_MODE_DISABLED
	w.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND


static func texte(t: String, taille := 22, couleur := TEXTE, epais := false) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_override("font", gras() if epais else normal())
	l.add_theme_font_size_override("font_size", taille)
	l.add_theme_color_override("font_color", couleur)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.45))
	l.add_theme_constant_override("shadow_offset_y", 2)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


## Dégradé sombre d'un bord à l'autre (pour lire le texte sur la 3D)
static func degrade(de: Color, vers: Color, vertical := false) -> TextureRect:
	var g := Gradient.new()
	g.set_color(0, de)
	g.set_color(1, vers)
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill_to = Vector2(0, 1) if vertical else Vector2(1, 0)
	var tr := TextureRect.new()
	tr.texture = gt
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return tr


## Petit son d'interface : deux harmoniques qui s'éteignent
static func son(parent: Node, note: float, duree := 0.09, volume := -16.0) -> void:
	if not _sons.has(note):
		var w := AudioStreamWAV.new()
		w.format = AudioStreamWAV.FORMAT_16_BITS
		w.mix_rate = 22050
		var n := int(22050 * duree)
		var d := PackedByteArray()
		d.resize(n * 2)
		for i in n:
			var t := i / 22050.0
			var env := exp(-t * 45.0) * minf(t * 900.0, 1.0)
			d.encode_s16(i * 2, int((sin(TAU * note * t) * 0.7 + sin(TAU * note * 2.01 * t) * 0.3) * env * 30000.0))
		w.data = d
		_sons[note] = w
	var a := AudioStreamPlayer.new()
	a.bus = "Interface"
	a.stream = _sons[note]
	a.volume_db = volume
	a.process_mode = Node.PROCESS_MODE_ALWAYS
	parent.add_child(a)
	a.finished.connect(a.queue_free)
	a.play()


static func description(i: int) -> String:
	var V := Qualite.VALEURS
	return "Herbe à %d m, arbres à %d m. Sol en relief : %s. Ombres : %s. %d animaux." % [
		int((float(V["herbe_rayon"][i]) + 0.5) * 24.0), int(V["portee_arbres"][i]),
		("non" if V["sol_rayon"][i] == 0.0 else "%d m autour de toi" % int(V["sol_rayon"][i])),
		("non" if V["ombres"][i] == 0.0 else "%d m" % int(V["ombres"][i])), int(V["animaux"][i])]
