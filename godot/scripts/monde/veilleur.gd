class_name Veilleur
extends Node3D
## Monsieur Lune quand il était un homme. Même modèle d'un bout à l'autre de l'histoire : seules les pièces du visage changent.

const PIECES := ["yeux", "yeux_doux", "sourcils", "cernes", "oeil_g", "oeil_d", "sourire", "bouche", "rictus", "fils"]
## 0 à 4 : les cinq souvenirs ; 5 : endormi, enfin
const STADES := [["yeux_doux", "sourcils", "sourire"], ["yeux", "sourcils", "cernes", "sourire"], ["oeil_g", "oeil_d", "cernes", "sourire"],
	["oeil_g", "oeil_d", "cernes", "rictus"], ["oeil_g", "oeil_d", "cernes", "rictus", "fils"], ["yeux_doux", "sourcils", "cernes", "sourire"]]
const POIDS := [0.0, 0.05, 0.1, 0.16, 0.24, 0.02]      # il se voûte

var stade := 0
var lampe: OmniLight3D
var _p := {}
var _repos := {}
var _t := 0.0


func _init(s := 0) -> void:
	var n: Node3D = (load("res://assets/monde/veilleur.glb") as PackedScene).instantiate()
	add_child(n)
	Toon.appliquer(n, 0.014, false)
	for nom in PIECES + ["corps", "tete", "bras_g", "bras_d", "lanterne"]:
		_p[nom] = n.find_child(nom, true, false)
		_repos[nom] = (_p[nom] as Node3D).position
	lampe = OmniLight3D.new()
	lampe.light_color = Color(1.0, 0.86, 0.6)
	lampe.omni_range = 8.0
	lampe.light_energy = 2.2
	lampe.position = Vector3(-1.1, 2.3, 1.5)
	lampe.shadow_enabled = false
	add_child(lampe)
	changer(s)


func changer(s: int) -> void:
	stade = s
	for nom in PIECES:
		(_p[nom] as Node3D).visible = nom in STADES[s]


func _process(dt: float) -> void:
	_t += dt
	var v: float = POIDS[stade]
	var souffle := sin(_t * 1.6)
	var tique := maxf(sin(_t * 0.8) * sin(_t * 2.1) - 0.6, 0.0) * sin(_t * 47.0) * 0.3 if stade in [3, 4] else 0.0
	var tete := Basis.from_euler(Vector3(v + souffle * 0.015, sin(_t * 0.5) * 0.06, sin(_t * 0.7) * 0.05 + v * 0.5 + tique))
	for nom in PIECES + ["tete"]:
		(_p[nom] as Node3D).basis = tete
	(_p.corps as Node3D).scale = Vector3(1, 1.0 + souffle * 0.006, 1)
	(_p.bras_g as Node3D).rotation = Vector3(sin(_t * 1.1) * 0.05 - v * 0.6, 0, 0.03 * souffle)
	(_p.lanterne as Node3D).rotation = Vector3(sin(_t * 1.9) * 0.09, 0, sin(_t * 1.5 + 1.0) * 0.12)
	lampe.light_energy = (0.75 - 0.07 * stade if stade < 5 else 0.8) * (1.0 + 0.06 * sin(_t * 9.0) + 0.05 * sin(_t * 23.0))
