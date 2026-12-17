class_name Hud
extends CanvasLayer
## Interface : carte du membre joué, barre d'outils, catalogue de bâtiments par catégorie,
## choix des essences d'arbres, aide contextuelle et messages.

const CATS := [["res", "Logements"], ["com", "Commerces"], ["off", "Bureaux"], ["pub", "Services"],
	["cul", "Culture"], ["mon", "Monuments"], ["sky", "Tours"], ["ind", "Industrie"], ["lei", "Loisirs"]]
const TOOLS := [["look", "Regarder", "1"], ["build", "Bâtiments", "2"], ["road", "Routes", "3"], ["path", "Chemins", "4"],
	["tree", "Arbres", "5"], ["erase", "Effacer", "6"], ["move", "Déménager", "7"], ["walk", "Se promener", "8"]]
const HELP := {
	"look": "ZQSD / flèches : se déplacer · A/E ou clic droit : tourner · molette : zoom · clic molette : glisser",
	"build": "Clic : poser · R : tourner · Échap : annuler · le bâtiment doit tenir dans votre quartier",
	"road": "Cliquer-glisser pour tracer une route (en L) · les routes se raccordent toutes seules aux rues",
	"path": "Cliquer-glisser pour tracer un chemin piéton",
	"tree": "Cliquer-glisser pour planter · choisissez l'essence ci-dessus",
	"erase": "Cliquer-glisser pour effacer bâtiments, routes, chemins et arbres",
	"move": "Cliquez sur un emplacement libre (vert) pour y déménager votre quartier",
	"walk": "ZQSD : marcher · Maj : courir · Espace : sauter · souris : regarder · Échap : revenir à la vue ville",
}

var builder: Builder
var world: Node3D
var _tool_btns := {}
var _catalog: PanelContainer
var _trees: PanelContainer
var _grid: GridContainer
var _cat := "res"
var _cat_btns := {}
var _help: Label
var _toast: Label
var _toast_t := 0.0
var _member_pick: OptionButton
var _card: Label
var _theme: Theme


func _ready() -> void:
	_theme = _make_theme()
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = _theme
	add_child(root)

	# --- carte du membre (en haut à gauche)
	var card := PanelContainer.new()
	card.position = Vector2(16, 16)
	root.add_child(card)
	var cv := VBoxContainer.new()
	card.add_child(cv)
	var title := Label.new()
	title.text = "%s · Ville de la Surface" % Game.server.get("name", "FC Onirique")
	title.add_theme_font_size_override("font_size", 26)
	title.add_theme_font_override("font", load("res://assets/fonts/bc-800.woff2"))
	cv.add_child(title)
	var row := HBoxContainer.new()
	cv.add_child(row)
	var l := Label.new()
	l.text = "Jouer en tant que"
	row.add_child(l)
	_member_pick = OptionButton.new()
	for i in Game.members.size():
		var m: Dictionary = Game.members[i]
		_member_pick.add_item("%s (%s)" % [m.name, Game.role_of(m).name], i)
		if m.id == Game.me:
			_member_pick.select(i)
	_member_pick.item_selected.connect(_on_member)
	row.add_child(_member_pick)
	var go := Button.new()
	go.text = "Mon quartier"
	go.pressed.connect(func(): world.focus_member(Game.me))
	row.add_child(go)
	_card = Label.new()
	cv.add_child(_card)
	_refresh_card()

	# --- barre d'outils (en bas, centrée)
	var bottom := VBoxContainer.new()
	bottom.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_KEEP_SIZE, 14)
	bottom.grow_horizontal = Control.GROW_DIRECTION_BOTH
	bottom.grow_vertical = Control.GROW_DIRECTION_BEGIN
	bottom.alignment = BoxContainer.ALIGNMENT_END
	bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(bottom)

	_catalog = _make_catalog()
	bottom.add_child(_catalog)
	_trees = _make_tree_panel()
	bottom.add_child(_trees)

	var bar := PanelContainer.new()
	bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	bottom.add_child(bar)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 6)
	bar.add_child(hb)
	for t in TOOLS:
		var b := Button.new()
		b.text = "%s  %s" % [t[2], t[1]]
		b.toggle_mode = true
		b.custom_minimum_size = Vector2(118, 46)
		b.pressed.connect(_on_tool.bind(t[0]))
		hb.add_child(b)
		_tool_btns[t[0]] = b
	_help = Label.new()
	_help.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_help.add_theme_color_override("font_color", Color(1, 1, 1, 0.85))
	_help.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.7))
	_help.add_theme_constant_override("shadow_offset_y", 2)
	bottom.add_child(_help)

	_toast = Label.new()
	_toast.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_KEEP_SIZE, 24)
	_toast.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_toast.add_theme_font_size_override("font_size", 24)
	_toast.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	_toast.add_theme_constant_override("shadow_offset_y", 2)
	_toast.modulate.a = 0.0
	root.add_child(_toast)

	builder.tool_changed.connect(_on_tool_changed)
	builder.info.connect(toast)
	_on_tool_changed(builder.tool)


func _make_theme() -> Theme:
	var th := Theme.new()
	var f: FontFile = load("res://assets/fonts/bc-600.woff2")
	th.default_font = f
	th.default_font_size = 19
	var panel := StyleBoxFlat.new()
	panel.bg_color = Color(0.07, 0.07, 0.11, 0.82)
	panel.set_corner_radius_all(14)
	panel.set_content_margin_all(12)
	panel.shadow_color = Color(0, 0, 0, 0.35)
	panel.shadow_size = 10
	th.set_stylebox("panel", "PanelContainer", panel)
	var btn := StyleBoxFlat.new()
	btn.bg_color = Color(1, 1, 1, 0.07)
	btn.set_corner_radius_all(10)
	btn.set_content_margin_all(8)
	var hov := btn.duplicate()
	hov.bg_color = Color(1, 1, 1, 0.16)
	var on := btn.duplicate()
	on.bg_color = Color(0.55, 0.42, 1.0, 0.85)
	th.set_stylebox("normal", "Button", btn)
	th.set_stylebox("hover", "Button", hov)
	th.set_stylebox("pressed", "Button", on)
	th.set_stylebox("hover_pressed", "Button", on)
	th.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	th.set_color("font_color", "Button", Color(0.92, 0.92, 0.96))
	th.set_color("font_pressed_color", "Button", Color.WHITE)
	th.set_color("font_hover_pressed_color", "Button", Color.WHITE)
	th.set_stylebox("normal", "OptionButton", btn)
	th.set_stylebox("hover", "OptionButton", hov)
	th.set_stylebox("pressed", "OptionButton", hov)
	th.set_color("font_color", "Label", Color(0.94, 0.94, 0.97))
	return th


func _make_catalog() -> PanelContainer:
	var p := PanelContainer.new()
	p.custom_minimum_size = Vector2(1060, 0)
	p.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var v := VBoxContainer.new()
	p.add_child(v)
	var tabs := HBoxContainer.new()
	v.add_child(tabs)
	for c in CATS:
		var count := 0
		for b in Game.catalogue:
			if b.cat == c[0]:
				count += 1
		if count == 0:
			continue
		var tb := Button.new()
		tb.text = "%s (%d)" % [c[1], count]
		tb.toggle_mode = true
		tb.pressed.connect(_show_cat.bind(c[0]))
		tabs.add_child(tb)
		_cat_btns[c[0]] = tb
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(1036, 168)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(sc)
	_grid = GridContainer.new()
	_grid.columns = 999
	_grid.add_theme_constant_override("h_separation", 8)
	sc.add_child(_grid)
	_show_cat("res")
	return p


func _show_cat(c: String) -> void:
	_cat = c
	for k in _cat_btns:
		_cat_btns[k].button_pressed = k == c
	for ch in _grid.get_children():
		ch.queue_free()
	var list: Array = []
	for b in Game.catalogue:
		if b.cat == c:
			list.append(b)
	list.sort_custom(func(a, b): return int(a.tw) * int(a.td) < int(b.tw) * int(b.td))
	for b in list:
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(132, 150)
		btn.icon = load("res://assets/buildings/icons/%s.jpg" % b.id)
		btn.expand_icon = true
		btn.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		btn.text = "%s\n%d × %d" % [b.name, int(b.tw), int(b.td)]
		btn.clip_text = true
		btn.add_theme_font_size_override("font_size", 15)
		btn.tooltip_text = "%s · %d × %d tuiles · %d m de haut" % [b.name, int(b.tw), int(b.td), int(b.h)]
		btn.pressed.connect(func(): builder.choose_building(b.id))
		_grid.add_child(btn)


func _make_tree_panel() -> PanelContainer:
	var p := PanelContainer.new()
	p.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var h := HBoxContainer.new()
	p.add_child(h)
	var group := ButtonGroup.new()
	for sp in Trees.SPECIES:
		var b := Button.new()
		b.text = Trees.NAMES[sp]
		b.toggle_mode = true
		b.button_group = group
		b.button_pressed = sp == builder.tree_sp if builder else sp == "hetre"
		b.custom_minimum_size = Vector2(120, 40)
		b.pressed.connect(func(): builder.tree_sp = sp)
		h.add_child(b)
	return p


func _on_tool(t: String) -> void:
	if t == "build" and builder.building_id == "":
		builder.building_id = str(Game.catalogue[0].id)
	if t == "walk":
		world.start_walk()
	else:
		if builder.tool == "walk":
			world.stop_walk()
		builder.set_tool(t)
	if t == "move":
		toast("Choisissez un emplacement libre")


func _on_tool_changed(t: String) -> void:
	for k in _tool_btns:
		_tool_btns[k].button_pressed = k == t
	_catalog.visible = t == "build"
	_trees.visible = t == "tree"
	_help.text = HELP.get(t, "")


func _on_member(i: int) -> void:
	Game.me = str(Game.members[i].id)
	Game.save()
	_refresh_card()
	world.focus_member(Game.me)
	toast("Vous jouez " + str(Game.members[i].name))


func _refresh_card() -> void:
	var m := Game.member(Game.me)
	if m.is_empty():
		return
	var s: Vector2i = Game.slots.get(Game.me, Vector2i.ZERO)
	var extra := ""
	if m.has("gov"):
		extra += " · " + str(m.gov)
	if m.get("onirique", false):
		extra += " · Onirique"
	_card.text = "%s · niveau %d%s · quartier (%d, %d)" % [Game.role_of(m).name, int(m.level), extra, s.x, s.y]
	_card.add_theme_color_override("font_color", Color.from_string(str(Game.role_of(m).color), Color.WHITE).lightened(0.3))


func toast(text: String) -> void:
	_toast.text = text
	_toast.modulate.a = 1.0
	_toast_t = 2.5
	_refresh_card()


func _process(dt: float) -> void:
	if _toast_t > 0.0:
		_toast_t -= dt
		if _toast_t < 0.6:
			_toast.modulate.a = maxf(_toast_t / 0.6, 0.0)


func _unhandled_key_input(e: InputEvent) -> void:
	var k := e as InputEventKey
	if not k.pressed or k.echo:
		return
	var n := k.physical_keycode - KEY_1
	if n >= 0 and n < TOOLS.size() and builder.tool != "walk":
		_on_tool(TOOLS[n][0])
	elif k.physical_keycode == KEY_ESCAPE and builder.tool == "walk":
		_on_tool("look")
