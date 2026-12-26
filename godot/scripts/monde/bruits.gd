class_name Bruits
extends RefCounted
## Bruitages du monde. Ils sont calculés à l'avance par tools/bruits/fabrique.py (assets/audio/bruits, libres de droits), en
## plusieurs variantes tirées au hasard, jamais deux fois la même de suite. S'il en manque un, SONS en donne une version simple.

const HZ := 22050
## nom -> [durée, volume du souffle, coupure du souffle au début, à la fin, fréquence au début, à la fin, volume du ton, extinction, attaque]
const SONS := {
	"tir": [0.35, 0.5, 0.5, 0.05, 620.0, 210.0, 0.35, 9.0, 0.01],
	"incante": [1.2, 0.3, 0.02, 0.4, 90.0, 380.0, 0.4, 0.6, 0.5],
	"impact": [0.6, 0.9, 0.35, 0.02, 130.0, 42.0, 0.7, 8.0, 0.002],
	"boum": [1.7, 1.0, 0.25, 0.008, 78.0, 26.0, 0.95, 2.8, 0.004],
	"lame": [0.2, 0.8, 0.15, 0.75, 0.0, 0.0, 0.0, 12.0, 0.05],
	"touche": [0.18, 0.7, 0.4, 0.05, 190.0, 70.0, 0.8, 22.0, 0.001],
	"blesse": [0.3, 0.4, 0.2, 0.03, 220.0, 90.0, 0.8, 12.0, 0.002],
	"saut": [0.22, 0.35, 0.05, 0.4, 210.0, 430.0, 0.25, 12.0, 0.02],
	"dash": [0.32, 0.8, 0.5, 0.06, 0.0, 0.0, 0.0, 9.0, 0.02],
	"pas": [0.09, 0.8, 0.12, 0.03, 90.0, 55.0, 0.4, 45.0, 0.002],
	"choc": [0.4, 0.9, 0.2, 0.02, 95.0, 38.0, 0.9, 11.0, 0.002],
	"eau": [0.6, 0.9, 0.5, 0.05, 0.0, 0.0, 0.0, 6.0, 0.02],
	"gemme": [0.35, 0.0, 0.1, 0.1, 1320.0, 1320.0, 0.5, 13.0, 0.002],
	"rire": [0.8, 0.25, 0.4, 0.2, 520.0, 300.0, 0.7, 1.6, 0.01],
	"hurle": [1.5, 0.12, 0.1, 0.1, 260.0, 520.0, 0.75, 0.5, 0.15],
	"bloup": [0.3, 0.1, 0.1, 0.3, 130.0, 560.0, 0.8, 7.0, 0.02],
	"cristal": [0.6, 0.15, 0.9, 0.5, 1500.0, 2300.0, 0.35, 6.0, 0.005],
	"os": [0.7, 0.8, 0.9, 0.5, 900.0, 620.0, 0.4, 2.0, 0.002],
	"crisse": [0.6, 0.9, 0.95, 0.8, 0.0, 0.0, 0.0, 2.0, 0.05],
	"roule": [1.1, 1.0, 0.03, 0.05, 48.0, 62.0, 0.7, 1.2, 0.1],
	"murmure": [0.8, 0.8, 0.25, 0.6, 0.0, 0.0, 0.0, 1.5, 0.3],
	"spores": [0.7, 0.9, 0.7, 0.05, 110.0, 60.0, 0.5, 5.0, 0.005],
	"grogne": [0.7, 0.7, 0.1, 0.04, 110.0, 66.0, 0.8, 2.2, 0.03],
	"craque": [0.7, 0.9, 0.45, 0.15, 150.0, 90.0, 0.4, 2.2, 0.004],
	"coasse": [0.55, 0.2, 0.15, 0.1, 150.0, 118.0, 0.95, 2.0, 0.02],
	"maracas": [0.6, 0.9, 0.9, 0.95, 0.0, 0.0, 0.0, 1.2, 0.01],
	"couine": [0.35, 0.25, 0.8, 0.5, 1900.0, 2700.0, 0.5, 3.0, 0.02],
	"bourdonne": [0.8, 0.15, 0.1, 0.1, 210.0, 250.0, 0.9, 1.4, 0.08],
	"croa": [0.6, 0.5, 0.45, 0.25, 440.0, 330.0, 0.6, 2.2, 0.01],
	"rugit": [2.4, 0.9, 0.05, 0.12, 62.0, 96.0, 0.95, 0.7, 0.18],
	"souffle_feu": [1.6, 1.0, 0.1, 0.3, 48.0, 40.0, 0.3, 0.5, 0.2],
	"tonnerre": [1.6, 1.0, 0.7, 0.01, 70.0, 28.0, 0.9, 3.0, 0.002],
	"porte": [0.55, 0.7, 0.5, 0.08, 520.0, 300.0, 0.16, 4.0, 0.05],
	"sonnette": [1.3, 0.0, 0.1, 0.1, 1046.0, 1046.0, 0.45, 3.2, 0.004],
	"depart": [0.8, 0.5, 0.9, 0.05, 330.0, 990.0, 0.6, 3.0, 0.01],
	"servo": [0.4, 0.12, 0.5, 0.3, 300.0, 560.0, 0.4, 4.0, 0.04],
	"bip": [0.45, 0.0, 0.1, 0.1, 1180.0, 1560.0, 0.5, 2.0, 0.005],
	"metal": [0.45, 0.6, 0.95, 0.4, 460.0, 430.0, 0.5, 9.0, 0.001],
	"laser": [0.32, 0.25, 0.9, 0.2, 1700.0, 240.0, 0.5, 9.0, 0.002],
	"charge": [1.1, 0.25, 0.1, 0.6, 110.0, 900.0, 0.4, 0.3, 0.3],
	"sirene": [2.6, 0.5, 0.04, 0.1, 150.0, 74.0, 0.95, 0.5, 0.1],
	"niveau": [1.1, 0.0, 0.1, 0.1, 0.0, 0.0, 0.6, 3.0, 0.005],
}
## sons hachés : nombre d'éclats par seconde (rire, claquement d'os, crissement)
const HACHES := {"rire": 8.0, "os": 13.0, "crisse": 21.0, "craque": 17.0, "coasse": 24.0, "maracas": 6.0, "grogne": 30.0, "croa": 3.4, "bip": 9.0, "couine": 26.0, "bourdonne": 60.0}
const VOLUME := {"rire": -8.0, "hurle": -6.0, "bloup": -9.0, "cristal": -13.0, "os": -10.0, "crisse": -13.0, "murmure": -9.0, "spores": -8.0, "pas": -20.0, "saut": -12.0, "dash": -11.0, "lame": -9.0, "gemme": -15.0, "boum": 2.0, "grogne": -7.0, "craque": -9.0, "coasse": -8.0, "maracas": -13.0, "croa": -9.0, "couine": -14.0, "bourdonne": -11.0, "rugit": 4.0, "souffle_feu": -2.0, "tonnerre": 0.0, "impact": -3.0, "incante": -9.0, "servo": -15.0, "bip": -12.0, "metal": -11.0, "laser": -11.0, "charge": -10.0, "sirene": 3.0, "niveau": -7.0, "parade": -6.0, "coup_fort": 0.0, "victoire": 0.0}

## Ceux qui n'ont pas de version simple : le son à prendre à leur place
const SECOURS := {"parade": "metal", "coup_fort": "boum", "victoire": "niveau"}

static var _flux := {}                      # nom -> ses variantes
static var _dernier := {}
static var _tour := {}                      # la dernière variante jouée


static func _variantes(nom: String) -> Array:
	if _flux.has(nom):
		return _flux[nom]
	var l := []
	while l.size() < 8 and ResourceLoader.exists("res://assets/audio/bruits/%s_%d.wav" % [nom, l.size() + 1]):
		l.append(load("res://assets/audio/bruits/%s_%d.wav" % [nom, l.size() + 1]))
	_flux[nom] = l if not l.is_empty() else [_fabriquer(SECOURS.get(nom, nom))]
	return _flux[nom]


static func _fabriquer(nom: String) -> AudioStreamWAV:
	var s: Array = SONS[nom]
	var n := int(float(s[0]) * HZ)
	var d := PackedByteArray()
	d.resize(n * 2)
	var passe := 0.0
	var phase := 0.0
	for i in n:
		var t := i / float(HZ)
		var u := i / float(n)
		passe += (randf_range(-1.0, 1.0) - passe) * lerpf(s[2], s[3], sqrt(u))
		var ton := 0.0
		if nom == "niveau":
			# arpège qui monte
			var note: float = [523.25, 659.25, 783.99, 1046.5][mini(int(t / 0.11), 3)]
			ton = sin(TAU * note * t) + 0.35 * sin(TAU * note * 2.0 * t)
		elif s[4] > 0.0:
			# le hurlement monte, tient, puis redescend un peu
			phase += TAU * lerpf(s[4], s[5], sin(minf(u * 1.6, 1.25) * PI * 0.5) if nom == "hurle" else sqrt(u)) / HZ
			ton = sin(phase) + 0.25 * sin(phase * 2.01)
		var env := exp(-t * float(s[7])) * minf(t / float(s[8]), 1.0) * minf((1.0 - u) * 12.0, 1.0)
		if HACHES.has(nom):
			env *= pow(maxf(sin(TAU * float(HACHES[nom]) * t), 0.0), 2.0)
		var souffle := passe * (1.0 + 1.6 * (1.0 - lerpf(s[2], s[3], u)))
		d.encode_s16(i * 2, int(clampf((souffle * float(s[1]) + ton * float(s[6]) * 0.6) * env, -1.0, 1.0) * 30000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = HZ
	w.data = d
	return w


## Joue un son à un endroit du monde. « grave » < 1 : plus grave et plus lourd.
static func jouer(parent: Node, nom: String, pos: Vector3, hauteur := 1.0, volume := 0.0) -> void:
	var t := Time.get_ticks_msec()
	if t - int(_dernier.get(nom, -1000)) < 45 or not parent.is_inside_tree():
		return                             # jamais dix fois le même son dans la même image
	_dernier[nom] = t
	var l := _variantes(nom)
	var k := randi() % l.size()
	if k == int(_tour.get(nom, -1)):
		k = (k + 1) % l.size()
	_tour[nom] = k
	var a := AudioStreamPlayer3D.new()
	a.bus = "Effets"
	a.stream = l[k]
	a.pitch_scale = hauteur * randf_range(0.93, 1.07)
	a.volume_db = volume + float(VOLUME.get(nom, -6.0))
	a.unit_size = 12.0
	a.max_distance = 140.0
	parent.add_child(a)
	a.global_position = pos
	a.finished.connect(a.queue_free)
	a.play()


## Tous les sons sont préparés pendant le chargement, pas au premier coup d'épée
static func preparer() -> void:
	for nom: String in SONS.keys() + SECOURS.keys():
		_variantes(nom)
