class_name Entree
extends CanvasLayer
## L'entrée d'un boss : une petite scène qui prévient de ce qui arrive, puis son nom en grand, découpé dans le papier.
## La première fois on voit tout ; ensuite, seulement le dernier plan et le nom.

var nom := ""
var titre := ""
var couleur := Color.WHITE
var _t := 0.0
var _d: Control


## plans : [caméra au départ, à l'arrivée, point regardé, action facultative, tremblement facultatif], dans le repère « base »
static func jouer(monde: Node, id: String, lieu: String, base: Transform3D, plans: Array, phrases: Array) -> void:
	var f := Boss.fiche_de(id)
	var carte := {"nom": f.nom, "titre": f.titre, "couleur": f.couleur}
	if monde.trame.vus.has(id):
		plans = [plans[-1]]
		phrases = [carte]
	else:
		phrases = phrases.duplicate()
		phrases.append(carte)
	await monde.trame.scene(lieu, base, plans, phrases)
	if is_instance_valid(monde) and not monde.trame.vus.has(id):
		monde.trame.vus[id] = true
		monde.combat.sauver()


static func montrer(parent: Node, c: Dictionary) -> Entree:
	var e := Entree.new()
	e.nom = String(c.nom).to_upper()
	e.titre = String(c.titre).to_upper()
	e.couleur = c.couleur
	parent.add_child(e)
	return e


func _init() -> void:
	layer = 10


func _ready() -> void:
	_d = Control.new()
	_d.set_anchors_preset(Control.PRESET_FULL_RECT)
	_d.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_d.draw.connect(_dessiner)
	add_child(_d)
	Bruits.jouer(get_viewport().get_camera_3d(), "boum", get_viewport().get_camera_3d().global_position, 0.5, 4.0)


func _process(dt: float) -> void:
	_t += dt
	_d.queue_redraw()


func fermer() -> void:
	var tw := create_tween()
	tw.tween_property(_d, "modulate:a", 0.0, 0.25)
	tw.tween_callback(queue_free)


func _dessiner() -> void:
	var v := _d.get_viewport_rect().size
	var u := 1.0 - pow(1.0 - clampf(_t / 0.22, 0.0, 1.0), 3.0)
	var gl := _t * 9.0
	var pas := int(_t * 7.0)
	var y := v.y * 0.62
	# une bande déchirée traverse l'écran
	var b := PackedVector2Array([Vector2(-40, y - 128), Vector2(v.x * u + 40, y - 164), Vector2(v.x * u + 60, y + 62), Vector2(-40, y + 84)])
	Decoupe.piece(_d, Decoupe.froisser(b, 71, 7.0, pas), Color(0.03, 0.03, 0.06, 0.94), couleur, 7.0)
	var taille := int(clampf(v.x * 1.25 / maxf(nom.length(), 7.0), 90.0, 190.0))
	var dep := Vector2(v.x * 0.07 - (1.0 - u) * 700.0 + gl, y + 14)
	Decoupe.gros(_d, dep + Vector2(9, 9), nom, taille, couleur.darkened(0.35), Color(0.03, 0.03, 0.06), 10)
	Decoupe.gros(_d, dep, nom, taille, Color(0.97, 0.95, 0.88), Color(0.03, 0.03, 0.06), 10)
	if _t > 0.35:
		var w := clampf((_t - 0.35) / 0.18, 0.0, 1.0)
		Decoupe.etiquette(_d, Vector2(v.x * 0.075 + (1.0 - w) * 500.0 - gl * 0.5, y + 74), titre, 40, Color(0.04, 0.04, 0.06), couleur.lightened(0.25), 0.0, 63, pas, Color.TRANSPARENT, w)
