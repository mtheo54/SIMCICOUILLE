class_name Human
extends Node3D
## Un personnage (modèle Quaternius CC0) habillé par shader, avec cheveux et 43 animations.
## L'apparence est tirée du membre (identifiant) pour que chacun ait toujours le même look.

const SKINS := [Color("f1d3bf"), Color("e0ac8a"), Color("c68863"), Color("a0694a"), Color("7a4a32"), Color("4f2f20")]
const HAIR_COLS := [Color("1c1310"), Color("3b2417"), Color("6b4428"), Color("b5895a"), Color("d9c08c"), Color("8a2a20"), Color("2b2b33")]
## Vêtements (maillages faits dans Blender par tools/blender/make_clothes.py, mêmes coupes qu'ici) :
## haut = [manches, descente sous la taille, encolure, tissu, genre] ; bas = [longueur, tissu, genre]
## genre : 0 simple, 1 jean, 2 chemise, 3 veste, 4 chaussures, 5 maille côtelée
const TOPS := {"tshirt": [0.42, 0.08, 0.0, "jersey", 0], "debardeur": [-2.0, 0.07, 0.05, "jersey", 0], "sweat": [1.0, 0.11, 0.0, "knit", 5], "chemise": [0.98, 0.1, 0.0, "canvas", 2], "veste": [1.0, 0.17, 0.0, "canvas", 3]}
const BOTS := {"jean": [0.94, "denim", 1], "jogging": [0.96, "knit", 5], "short": [0.42, "canvas", 0], "jupe": [0.45, "canvas", 0]}
const FABRIC_SCALE := {"jersey": 14.0, "knit": 9.0, "canvas": 10.0, "denim": 9.0, "leather": 6.0}

static var _scene := {}
static var _hair := {}
static var _tex := {}
static var _clothes := {}

var skeleton: Skeleton3D
var anim: AnimationPlayer
var body: MeshInstance3D
var mat: ShaderMaterial
var sex := "m"
var _current := ""


static func _load_tex(p: String) -> Texture2D:
	if not _tex.has(p):
		_tex[p] = load(p)
	return _tex[p]


## Apparence déterministe d'après un identifiant (et la couleur de rôle pour le haut).
static func look_for(id: String, role_color := Color(0.4, 0.45, 0.7)) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(id)
	var s := "f" if rng.randf() < 0.45 else "m"
	var tops := TOPS.keys()
	var bots := BOTS.keys()
	var bottom: String = bots[rng.randi() % bots.size()]
	if s == "m" and bottom == "jupe":
		bottom = "jean"
	return {
		"sex": s,
		"skin": SKINS[rng.randi() % SKINS.size()],
		"hair_col": HAIR_COLS[rng.randi() % HAIR_COLS.size()],
		"hair": (["hair_long", "hair_buns", "hair_buzzedfemale"] if s == "f" else ["hair_simpleparted", "hair_buzzed", "hair_simpleparted"])[rng.randi() % 3],
		"beard": s == "m" and rng.randf() < 0.3,
		"top": tops[rng.randi() % tops.size()],
		"top_col": role_color.darkened(rng.randf_range(0.0, 0.35)) if rng.randf() < 0.6 else Color.from_hsv(rng.randf(), rng.randf_range(0.2, 0.7), rng.randf_range(0.25, 0.85)),
		"bottom": bottom,
		"bottom_col": Color.from_hsv(rng.randf(), rng.randf_range(0.05, 0.4), rng.randf_range(0.12, 0.45)),
		"shoe_col": [Color(0.92, 0.92, 0.92), Color(0.08, 0.08, 0.09), Color(0.35, 0.2, 0.12)][rng.randi() % 3],
	}


func setup(look: Dictionary) -> void:
	sex = str(look.get("sex", "m"))
	var path := "res://assets/chars/%s.gltf" % ("female" if sex == "f" else "male")
	if not _scene.has(path):
		_scene[path] = load(path)
	var root: Node3D = (_scene[path] as PackedScene).instantiate()
	add_child(root)
	skeleton = root.find_child("Skeleton3D", true, false)
	anim = root.find_child("AnimationPlayer", true, false)
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		var n := m.name.to_lower()
		if "eye" in n and not "brow" in n:
			var em := StandardMaterial3D.new()
			em.albedo_texture = _load_tex("res://assets/chars/eye.webp")
			em.roughness = 0.12
			m.material_override = em
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		elif m.mesh and m.mesh.get_surface_count() > 0 and m.mesh.surface_get_array_len(0) < 3000:
			m.material_override = _hair_mat(look.get("hair_col", Color(0.2, 0.12, 0.08)), sex == "f")
		else:
			body = m
	mat = ShaderMaterial.new()
	mat.shader = load("res://shaders/human.gdshader")
	mat.set_shader_parameter("skin_tex", _load_tex("res://assets/chars/skin_%s.webp" % sex))
	mat.set_shader_parameter("nrm_tex", _load_tex("res://assets/chars/nrm_%s.webp" % sex))
	if body:
		body.material_override = mat
	dress(look)
	if look.get("hair", "") != "":
		_add_hair(str(look.hair), look.get("hair_col", Color(0.2, 0.12, 0.08)))
	if look.get("beard", false):
		_add_hair("hair_beard", look.get("hair_col", Color(0.2, 0.12, 0.08)))
	if anim:
		# à l'import, Godot retire le suffixe « _Loop » et met ces animations en boucle
		anim.get_animation("Sword_Idle").loop_mode = Animation.LOOP_LINEAR
		play("Idle_Loop")


func dress(look: Dictionary) -> void:
	var top_key := str(look.get("top", "tshirt"))
	var bot_key := str(look.get("bottom", "jean"))
	if sex == "m" and bot_key == "jupe":
		bot_key = "jean"
	var top: Array = TOPS.get(top_key, TOPS.tshirt)
	var bot: Array = BOTS.get(bot_key, BOTS.jean)
	var waist := 1.15
	var neck := 1.49
	if skeleton:
		var sp := skeleton.find_bone("spine_02")
		var nk := skeleton.find_bone("neck_01")
		if sp >= 0:
			waist = skeleton.get_bone_global_rest(sp).origin.y - 0.02
		if nk >= 0:
			neck = skeleton.get_bone_global_rest(nk).origin.y - 0.015
	mat.set_shader_parameter("cover_top", Vector4(top[0], top[1], top[2], 1.0))
	mat.set_shader_parameter("cover_bot", Vector4(bot[0], 1.0 if bot_key == "jupe" else 0.0, 1.0, 0.0))
	mat.set_shader_parameter("waist_neck", Vector2(waist, neck))
	var skin_col: Color = look.get("skin", SKINS[1])
	var ref := Color(0.62, 0.36, 0.22)   # teinte moyenne (linéaire) de la texture de peau
	var lin := skin_col.srgb_to_linear()
	mat.set_shader_parameter("skin_tint", Vector3(lin.r / ref.r, lin.g / ref.g, lin.b / ref.b))
	for c in _worn:
		c.queue_free()
	_worn.clear()
	var top_col: Color = look.get("top_col", Color(0.3, 0.3, 0.6))
	var bot_col: Color = look.get("bottom_col", Color(0.15, 0.17, 0.25))
	var shoe_col: Color = look.get("shoe_col", Color(0.1, 0.1, 0.1))
	_wear(top_key, str(top[3]), int(top[4]), top_col, Color(0.92, 0.9, 0.86), waist)
	_wear(bot_key, str(bot[1]), int(bot[2]), bot_col, Color.WHITE, waist)
	var leather := shoe_col.v < 0.5 and shoe_col.r > shoe_col.b * 1.4
	_wear("chaussures", "leather" if leather else "canvas", 4, shoe_col, Color(0.93, 0.92, 0.9) if shoe_col.v > 0.8 or not leather else Color(0.12, 0.1, 0.09), waist)


var _worn: Array[MeshInstance3D] = []
static var _skins := {}


## Blender réoriente les os à l'import : les matrices de liaison du fichier ne collent plus à notre squelette.
## Les vêtements sont modélisés sur le corps au repos, on les lie donc aux poses de repos de notre squelette.
func _rebind(key: String, src: Skin) -> Skin:
	var k := key + sex
	if _skins.has(k):
		return _skins[k]
	var sk := Skin.new()
	for i in src.get_bind_count():
		var n := src.get_bind_name(i)
		var b := skeleton.find_bone(n)
		sk.add_named_bind(n, skeleton.get_bone_global_rest(b).affine_inverse() if b >= 0 else Transform3D.IDENTITY)
	_skins[k] = sk
	return sk


## Pose un vêtement (maillage skinné) sur le squelette, comme les cheveux.
func _wear(key: String, fabric: String, kind: int, col: Color, col2: Color, waist: float) -> void:
	var path := "res://assets/chars/clothes/%s_%s.glb" % [sex, key]
	if skeleton == null or not ResourceLoader.exists(path):
		return
	if not _clothes.has(path):
		_clothes[path] = load(path)
	var src: Node = (_clothes[path] as PackedScene).instantiate()
	for mi in src.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		var cm := MeshInstance3D.new()
		cm.mesh = m.mesh
		cm.skin = _rebind(path, m.skin)
		skeleton.add_child(cm)
		cm.skeleton = NodePath("..")
		var sm := ShaderMaterial.new()
		sm.shader = load("res://shaders/cloth.gdshader")
		var f := "res://assets/textures/fabric/" + fabric
		sm.set_shader_parameter("fabric", _load_tex(f + "_color.jpg"))
		sm.set_shader_parameter("fabric_n", _load_tex(f + "_normal.jpg"))
		sm.set_shader_parameter("fabric_r", _load_tex(f + "_rough.jpg"))
		sm.set_shader_parameter("fabric_scale", FABRIC_SCALE.get(fabric, 10.0))
		sm.set_shader_parameter("tint", col)
		sm.set_shader_parameter("tint2", col2)
		sm.set_shader_parameter("kind", kind)
		sm.set_shader_parameter("keep_color", 1.0 if fabric == "denim" else 0.0)
		sm.set_shader_parameter("waist", waist)
		cm.material_override = sm
		_worn.append(cm)
	src.free()


func _hair_mat(col: Color, long_tex: bool) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	var k := 1 if long_tex else 0
	m.albedo_texture = _load_tex("res://assets/chars/hair%d.webp" % (k + 1))
	m.normal_enabled = true
	m.normal_texture = _load_tex("res://assets/chars/hairn%d.webp" % (k + 1))
	var lin := col.srgb_to_linear()
	m.albedo_color = Color(minf(lin.r * 3.2, 1.0), minf(lin.g * 3.2, 1.0), minf(lin.b * 3.2, 1.0)).linear_to_srgb()
	m.roughness = 0.55
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


## Cheveux / barbe : maillage lié au même squelette (les os portent les mêmes noms).
func _add_hair(key: String, col: Color) -> void:
	var path := "res://assets/chars/%s.gltf" % key
	if not ResourceLoader.exists(path) or skeleton == null:
		return
	if not _hair.has(path):
		_hair[path] = load(path)
	var src: Node = (_hair[path] as PackedScene).instantiate()
	var meshes := src.find_children("*", "MeshInstance3D", true, false)
	for mi in meshes:
		var m := mi as MeshInstance3D
		var skin := m.skin
		var mesh := m.mesh
		var hm := MeshInstance3D.new()
		hm.mesh = mesh
		hm.skin = skin
		skeleton.add_child(hm)
		hm.skeleton = NodePath("..")
		hm.material_override = _hair_mat(col, key in ["hair_long", "hair_buns"])
	src.free()


func play(name_: String, blend := 0.25, speed := 1.0) -> void:
	if anim == null:
		return
	name_ = name_.trim_suffix("_Loop")
	if not anim.has_animation(name_):
		return
	if _current == name_:
		anim.speed_scale = speed
		return
	_current = name_
	anim.play(name_, blend)
	anim.speed_scale = speed


## Habille le personnage d'une armure fabriquée dans Blender (tools/blender/make_personnages.py) :
## le .glb contient un objet par os, nommé « <design>__<os> » ; chacun est accroché à son os et le suit.
## Les maillages sont modelés sur le corps au repos : on les place dans le repère de l'os au repos.
func armure(design: String) -> void:
	var chemin := "res://assets/arsenal/armures/%s.glb" % design
	if skeleton == null or not ResourceLoader.exists(chemin):
		return
	var racine: Node3D = (load(chemin) as PackedScene).instantiate()
	for mi in racine.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		var parties := String(m.name).split("__")
		if parties.size() < 2:
			continue
		var os := skeleton.find_bone(parties[1])
		if os < 0:
			continue
		var att := BoneAttachment3D.new()
		att.bone_name = parties[1]
		skeleton.add_child(att)
		var copie := MeshInstance3D.new()
		copie.mesh = m.mesh
		for i in m.get_surface_override_material_count():
			copie.set_surface_override_material(i, m.get_surface_override_material(i))
		att.add_child(copie)
		# repère du monde Blender (glTF, Y vers le haut) -> repère de l'os au repos
		var t := m.transform
		var n := m.get_parent()
		while n != null and n is Node3D:
			t = (n as Node3D).transform * t
			n = n.get_parent()
		copie.transform = skeleton.get_bone_global_rest(os).affine_inverse() * t
	racine.free()
