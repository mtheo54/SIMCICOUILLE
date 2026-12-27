class_name Materiel
extends RefCounted
## Ce que la machine sait faire : carte graphique, et quelles mises à l'échelle (FSR, MetalFX) elle accepte.
##
## Godot 4.8 contient FSR 1.0 et FSR 2.2 (rendu Forward+) et MetalFX (Mac). FSR 4.1 n'y est pas : il faut un module
## natif chargeant les bibliothèques signées d'AMD (Windows, Vulkan 1.2, pilote Adrenalin 26.10.1 ou plus récent ;
## Radeon RX 6000, 7000, 9000 et puces Ryzen AI). Le module se signale par le singleton « ModuleFSR4 » ;
## sans lui, FSR 4.1 n'est jamais proposé, même si la carte est compatible.
## Source : https://gpuopen.com/amd-fsr-upscaling/ (version 4.1.2, octobre 2026)

const PILOTE_FSR4 := [26, 10, 1]

static var _info := {}


static func info() -> Dictionary:
	if not _info.is_empty():
		return _info
	var type := RenderingServer.get_video_adapter_type()
	var pilote := OS.get_video_adapter_driver_info() if DisplayServer.get_name() != "headless" else PackedStringArray()
	_info = {
		"carte": RenderingServer.get_video_adapter_name(),
		"marque": RenderingServer.get_video_adapter_vendor(),
		"type": type,
		"integree": type == RenderingDevice.DEVICE_TYPE_INTEGRATED_GPU,
		"logiciel": type == RenderingDevice.DEVICE_TYPE_CPU or RenderingServer.get_video_adapter_name().to_lower().contains("llvmpipe"),
		"api": "%s %s" % [RenderingServer.get_current_rendering_driver_name().capitalize(), RenderingServer.get_video_adapter_api_version()],
		"rendu": RenderingServer.get_current_rendering_method(),
		"pilote": pilote[1] if pilote.size() > 1 else "",
		"processeur": OS.get_processor_name(),
		"coeurs": OS.get_processor_count(),
		"memoire": roundi(float(OS.get_memory_info().physical) / 1073741824.0),
		"systeme": OS.get_name(),
	}
	_info.famille = famille(_info.carte)
	return _info


## Génération de la carte : « rdna4 », « rdna3 », « rdna2 », « ryzen_ai », « amd », « nvidia », « intel », « apple », « ? »
static func famille(nom: String) -> String:
	var n := nom.to_lower()
	var re := RegEx.create_from_string("rx\\s*(\\d{4})")
	var m := re.search(n)
	if n.contains("radeon") or n.contains("amd"):
		if m:
			match m.get_string(1).substr(0, 1):
				"9":
					return "rdna4"
				"7":
					return "rdna3"
				"6":
					return "rdna2"
		if RegEx.create_from_string("\\b(8040s|8050s|8060s|860m|880m|890m|840m)\\b").search(n):
			return "ryzen_ai"
		return "amd"
	if n.contains("nvidia") or n.contains("geforce") or n.contains("quadro"):
		return "nvidia"
	if n.contains("intel") or n.contains("arc"):
		return "intel"
	if n.contains("apple"):
		return "apple"
	return "?"


## Ce que la carte peut porter : 0 ancienne, petite (GTX 860M, GTX 1050…) ou puce dans le processeur (Radeon 860M, Intel Iris…), 1 moyenne (GTX 1060, RX 580…), 2 récente ou inconnue
static func puissance(nom: String) -> int:
	var n := nom.to_lower().replace("(tm)", "").replace("(r)", "")
	if RegEx.create_from_string("\\b80[56]0s\\b").search(n):
		return 1                             # les grosses puces Ryzen AI Max
	if n.contains("radeon") and (RegEx.create_from_string("\\b\\d{3}m\\b").search(n) or n.contains("vega") or n.contains("graphics") and not n.contains("rx")):
		return 0
	if n.contains("intel") and not RegEx.create_from_string("\\b[ab]\\d{3}\\b").search(n):
		return 0
	var m := RegEx.create_from_string("\\b(gtx|gt|mx|rx|r5|r7|r9|hd)\\s*(\\d{3,4})").search(n)
	if m == null:
		return 0 if n.contains("geforce") and RegEx.create_from_string("\\b\\d{3}m\\b").search(n) else 2      # « GeForce 940M »
	var x := int(m.get_string(2))
	match m.get_string(1):
		"gtx":
			if x >= 1600:
				return 1 if x < 1660 else 2
			if x >= 1000:
				return 0 if x < 1060 else 1
			return 1 if x in [970, 980] else 0
		"rx":
			if x >= 5000:
				return 1 if x in [5300, 5500, 6300, 6400, 6500] else 2
			return 1 if x in [470, 480, 570, 580, 590] else 0
		"r9":
			return 1 if x >= 290 and not x in [360, 370, 380] else 0
	return 0


static func _pilote_recent(v: String) -> bool:
	var p := v.split(".")
	for i in PILOTE_FSR4.size():
		var a := int(p[i]) if i < p.size() else 0
		if a != PILOTE_FSR4[i]:
			return a > PILOTE_FSR4[i]
	return true


## [utilisable, explication] pour chaque méthode de mise à l'échelle
static func verdict(methode: String, i := {}) -> Array:
	if i.is_empty():
		i = info()
	var fplus: bool = i.rendu == "forward_plus"
	match methode:
		"natif":
			return [true, "Toujours possible"]
		"fsr1", "fsr2":
			return [true, "Compatible avec ta carte"] if fplus else [false, "Demande le rendu Forward+"]
		"fsr4":
			if not i.famille in ["rdna4", "rdna3", "rdna2", "ryzen_ai"]:
				return [false, "Réservé aux Radeon RX 6000 à 9000"]
			if i.systeme != "Windows":
				return [false, "Carte compatible, mais Windows seulement"]
			if RegEx.create_from_string("^\\d\\d\\.\\d").search(i.pilote) and not _pilote_recent(i.pilote):
				return [false, "Carte compatible, pilote 26.10.1 requis"]
			if not Engine.has_singleton("ModuleFSR4"):
				return [false, "Carte compatible, module pas encore intégré"]
			return [true, "Compatible avec ta carte"]
		"metalfx":
			var rd := RenderingServer.get_rendering_device()
			return [true, "Compatible avec ta carte"] if rd and rd.has_feature(RenderingDevice.SUPPORTS_METALFX_TEMPORAL) else [false, "Mac récents seulement"]
	return [false, ""]


## Images générées : [possible, comment l'allumer]. Un jeu Godot ne peut pas les faire lui-même (il faut glisser chaque image inventée
## pile entre deux vraies, dans une file d'affichage à part : l'essai par script doublait le compteur, pas la fluidité). Le pilote,
## lui, sait le faire pour tout jeu Vulkan : AFMF 2 chez AMD (RX 6000 et plus, puces Radeon 700M et plus), Smooth Motion chez NVIDIA (RTX 40 et 50).
static func generation(i := {}) -> Array:
	if i.is_empty():
		i = info()
	if i.systeme != "Windows":
		return [false, "Windows seulement"]
	var n: String = String(i.carte).to_lower()
	if i.famille in ["rdna4", "rdna3", "rdna2", "ryzen_ai"] or i.famille == "amd" and RegEx.create_from_string("\\b7[468]0m\\b").search(n):
		return [true, "Allume aussi « AMD Fluid Motion Frames » dans AMD Software, onglet Jeux."]
	if i.famille == "nvidia" and RegEx.create_from_string("rtx\\s*[45]0\\d0").search(n):
		return [true, "Allume aussi « Smooth Motion » pour Onirique dans NVIDIA App, onglet Graphismes."]
	return [false, "Ta carte ne sait pas le faire : il faut une Radeon RX 6000 ou plus, ou une GeForce RTX 40 ou 50."]


## Réglage conseillé : [niveau de qualité, méthode, taille du rendu]
static func conseil() -> Array:
	var i := info()
	if i.logiciel:
		return [0, "fsr1", 3]
	if puissance(i.carte) == 0:
		return [0, "auto", 1]
	if i.integree:
		return [0 if puissance(i.carte) != 1 else 1, "auto", 1]
	if puissance(i.carte) == 1:
		return [1, "auto", 1]
	if i.famille in ["rdna4", "rdna3", "nvidia"]:
		return [2, "natif", 0]
	return [2, "fsr2" if verdict("fsr2")[0] else "natif", 1]
