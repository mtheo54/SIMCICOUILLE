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


## Réglage conseillé : [niveau de qualité, méthode, taille du rendu]
static func conseil() -> Array:
	var i := info()
	if i.logiciel:
		return [0, "fsr1", 3]
	if i.integree:
		return [1, "fsr2" if verdict("fsr2")[0] else "natif", 2]
	if i.famille in ["rdna4", "rdna3", "nvidia"]:
		return [2, "natif", 0]
	return [2, "fsr2" if verdict("fsr2")[0] else "natif", 1]
