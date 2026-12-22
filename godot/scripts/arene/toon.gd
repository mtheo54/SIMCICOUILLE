class_name Toon
extends RefCounted
## Passe un modèle en rendu « dessin animé » : remplace ses matériaux par le shader toon (aplats de lumière,
## ombres colorées, reflet de bord, grain de peinture) et lui ajoute un contour noir.
## Un matériau par (matériau d'origine, maillage, réglages) : le contour a besoin du centre de chaque pièce.

static var _cache := {}


## « pixels » : taille des pixels de la texture sale (monstres, armes) ; « seulement » : noms des matériaux concernés
static func appliquer(racine: Node, epaisseur := 0.012, radial := true, ombres := true, pixels := 0.0, seulement := []) -> void:
	for n in racine.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh == null:
			continue
		for i in mi.mesh.get_surface_count():
			var m := mi.get_active_material(i)
			mi.set_surface_override_material(i, _toon(m, mi.mesh, epaisseur, radial, ombres, pixels if seulement.is_empty() or (m and m.resource_name in seulement) else 0.0))


static func _toon(m: Material, mesh: Mesh, epaisseur: float, radial: bool, ombres: bool, pixels := 0.0) -> Material:
	if m == null or not (m is StandardMaterial3D):
		return m
	var cle := [m.get_instance_id(), mesh.get_instance_id(), epaisseur, radial, ombres, pixels]
	if _cache.has(cle):
		return _cache[cle]
	var s := m as StandardMaterial3D
	var t := ShaderMaterial.new()
	t.shader = load("res://shaders/toon.gdshader")
	t.set_shader_parameter("couleur", s.albedo_color)
	t.set_shader_parameter("pixels", 0.0 if s.emission_enabled else pixels)
	t.set_shader_parameter("recoit_ombres", 1.0 if ombres else 0.0)
	if s.albedo_texture:
		t.set_shader_parameter("tex", s.albedo_texture)
		t.set_shader_parameter("a_texture", true)
	if s.emission_enabled:
		t.set_shader_parameter("lueur", s.emission)
		t.set_shader_parameter("force_lueur", s.emission_energy_multiplier * 1.5)
	# les ombres prennent une teinte complémentaire, plus profonde
	var h := s.albedo_color
	t.set_shader_parameter("teinte_ombre", Color.from_hsv(fposmod(h.h + 0.08, 1.0), clampf(h.s + 0.15, 0.0, 1.0), clampf(h.v * 0.75, 0.2, 1.0)).lerp(Color(0.4, 0.3, 0.65), 0.4))
	if not s.emission_enabled:
		var c := ShaderMaterial.new()
		c.shader = load("res://shaders/contour.gdshader")
		c.set_shader_parameter("epaisseur", epaisseur)
		c.set_shader_parameter("radial", 1.0 if radial else 0.0)
		c.set_shader_parameter("centre", mesh.get_aabb().get_center())
		t.next_pass = c
	_cache[cle] = t
	return t
