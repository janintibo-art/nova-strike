class_name Hud
extends CanvasLayer
## Interface : score, crédits, vies, bouclier, jauge de super tir, messages,
## panneau de menus (titre, options, pause, scores, boutique) et boutons tactiles sur téléphone.

signal super_pressed
signal special_pressed
signal menu_clicked(index: int)

const GOLD := Color(1.0, 0.82, 0.3)
const CYAN := Color(0.35, 0.85, 1.0)

var score_label: Label
var info_label: Label
var center_label: Label
var sub_label: Label
var shield_bar: ProgressBar
var super_bar: ProgressBar
var special_label: Label
var special_bar: ProgressBar
var special_button: Button
var super_label: Label
var boss_bar: ProgressBar
var super_button: Button
var credits_label: Label
## En VR : flashs adoucis (confort).
var vr_mode := false
var _flash: ColorRect
var _bottom: Control
var _msg_time := 0.0
var _menu: PanelContainer
var _menu_title: Label
var _menu_header: Label
var _menu_desc: Label
var _menu_help: Label
var _menu_list: VBoxContainer
var _menu_rows: Array[Button] = []
var _row_style: StyleBoxFlat
var _row_sel_style: StyleBoxFlat
# Mode course : position, tour, chrono, vitesse et jauge de turbo.
var _race: Control
var _race_pos: Label
var _race_pos_of: Label
var _race_lap: Label
var _race_time: Label
var _race_best: Label
var _race_speed: Label
var _race_turbo_label: Label
var _race_turbo: ProgressBar
var _race_item: Label
var _race_combat := false


func _ready() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	_flash = ColorRect.new()
	_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	_flash.color = Color(1, 1, 1, 0)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_flash)

	score_label = _label(root, 44, Color(1, 1, 1))
	score_label.position = Vector2(40, 24)
	credits_label = _label(root, 28, GOLD)
	credits_label.position = Vector2(42, 84)
	info_label = _label(root, 30, Color(0.7, 0.85, 1.0))
	_place(info_label, Vector4(1, 0, 1, 0), Vector4(-960, 28, -40, 88))
	info_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

	center_label = _label(root, 96, Color(1, 0.95, 0.85))
	center_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_place(center_label, Vector4(0, 0.5, 1, 0.5), Vector4(0, -300, 0, -160))
	sub_label = _label(root, 36, Color(0.75, 0.85, 1.0))
	sub_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_place(sub_label, Vector4(0, 0.5, 1, 0.5), Vector4(0, -150, 0, 100))

	var bottom := VBoxContainer.new()
	_place(bottom, Vector4(0, 1, 0, 1), Vector4(40, -235, 560, -30))
	bottom.add_theme_constant_override("separation", 8)
	root.add_child(bottom)
	_bottom = bottom
	_small(bottom, "BOUCLIER")
	shield_bar = _bar(bottom, Color(0.3, 0.9, 1.0))
	super_label = _small(bottom, "SUPER TIR")
	super_bar = _bar(bottom, Color(1.0, 0.7, 0.15))
	special_label = _small(bottom, "ARME SPÉCIALE")
	special_bar = _bar(bottom, Color(0.3, 0.9, 1.0))

	boss_bar = _bar(root, Color(1.0, 0.25, 0.2))
	_place(boss_bar, Vector4(0.5, 0, 0.5, 0), Vector4(-450, 110, 450, 132))
	boss_bar.visible = false

	super_button = Button.new()
	super_button.text = "SUPER"
	super_button.add_theme_font_size_override("font_size", 40)
	_place(super_button, Vector4(1, 1, 1, 1), Vector4(-300, -260, -60, -60))
	super_button.focus_mode = Control.FOCUS_NONE
	super_button.modulate = Color(1, 1, 1, 0.75)
	super_button.visible = DisplayServer.is_touchscreen_available() and OS.has_feature("mobile")
	super_button.button_down.connect(func(): super_pressed.emit())
	root.add_child(super_button)
	special_button = Button.new()
	special_button.text = "SPÉCIAL"
	special_button.add_theme_font_size_override("font_size", 34)
	_place(special_button, Vector4(1, 1, 1, 1), Vector4(-300, -470, -60, -290))
	special_button.focus_mode = Control.FOCUS_NONE
	special_button.modulate = Color(1, 1, 1, 0.75)
	special_button.visible = super_button.visible
	special_button.button_down.connect(func(): special_pressed.emit())
	root.add_child(special_button)
	_make_menu(root)
	_make_race(root)


func _make_race(root: Control) -> void:
	_race = Control.new()
	_race.set_anchors_preset(Control.PRESET_FULL_RECT)
	_race.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_race.visible = false
	root.add_child(_race)
	root.move_child(_race, 1)
	_race_pos = _label(_race, 120, Color(1, 0.95, 0.8))
	_race_pos.position = Vector2(40, 6)
	_race_pos_of = _label(_race, 44, Color(0.75, 0.85, 1.0))
	_race_pos_of.position = Vector2(40, 150)
	_race_lap = _label(_race, 46, Color(1, 1, 1))
	_place(_race_lap, Vector4(1, 0, 1, 0), Vector4(-700, 24, -40, 84))
	_race_lap.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_race_time = _label(_race, 40, GOLD)
	_place(_race_time, Vector4(1, 0, 1, 0), Vector4(-700, 84, -40, 134))
	_race_time.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_race_best = _label(_race, 26, Color(0.7, 0.85, 1.0))
	_place(_race_best, Vector4(1, 0, 1, 0), Vector4(-700, 136, -40, 170))
	_race_best.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var bottom := VBoxContainer.new()
	_place(bottom, Vector4(0, 1, 0, 1), Vector4(40, -170, 560, -30))
	bottom.add_theme_constant_override("separation", 6)
	_race.add_child(bottom)
	_race_speed = _label(bottom, 54, Color(1, 1, 1))
	_race_turbo_label = _small(bottom, "TURBO")
	_race_turbo = _bar(bottom, Color(0.3, 0.9, 1.0))
	# Objet tenu (courses de combat), en haut au centre.
	_race_item = _label(_race, 40, Color(1, 1, 1))
	_place(_race_item, Vector4(0.5, 0, 0.5, 0), Vector4(-500, 24, 500, 80))
	_race_item.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_make_case()
	# Petit plan du circuit (karts).
	_carte = Control.new()
	_place(_carte, Vector4(1, 0, 1, 0), Vector4(-300, 190, -40, 450))
	_carte.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_carte.visible = false
	_carte.draw.connect(_dessine_carte)
	_race.add_child(_carte)


var _case: Panel
var _case_mesh: MeshInstance3D
var _case_vue: SubViewport
var _creme: Control
var _creme_t := 0.0


## Case de l'objet tenu : il tourne en 3D dans sa propre petite scène.
func _make_case() -> void:
	_case = Panel.new()
	_place(_case, Vector4(0.5, 0, 0.5, 0), Vector4(-82, 14, 82, 178))
	_case.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.05, 0.07, 0.16, 0.55)
	st.border_color = Color.WHITE
	st.set_border_width_all(5)
	st.set_corner_radius_all(34)
	st.anti_aliasing = true
	_case.add_theme_stylebox_override("panel", st)
	_case.visible = false
	_race.add_child(_case)
	_case_vue = SubViewport.new()
	_case_vue.size = Vector2i(224, 224)
	_case_vue.own_world_3d = true
	_case_vue.transparent_bg = true
	_case_vue.msaa_3d = Viewport.MSAA_4X
	_case_vue.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	_case.add_child(_case_vue)
	var cam := Camera3D.new()
	cam.fov = 38.0
	cam.position = Vector3(0, 0.75, 3.3)
	cam.rotation.x = -0.21
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0, 0, 0, 0)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.85, 0.9, 1.0)
	e.ambient_light_energy = 0.55
	cam.environment = e
	_case_vue.add_child(cam)
	var l := DirectionalLight3D.new()
	l.rotation = Vector3(-0.8, 0.6, 0)
	l.light_energy = 1.1
	_case_vue.add_child(l)
	_case_mesh = MeshInstance3D.new()
	_case_mesh.material_override = Jouet.mat()
	_case_vue.add_child(_case_mesh)
	var img := TextureRect.new()
	img.set_anchors_preset(Control.PRESET_FULL_RECT)
	img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	img.texture = _case_vue.get_texture()
	img.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_case.add_child(img)
	_creme = Control.new()
	_creme.set_anchors_preset(Control.PRESET_FULL_RECT)
	_creme.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_creme.visible = false
	_creme.draw.connect(_dessine_creme)
	_race.add_child(_creme)
	_race.move_child(_creme, 0)


## Tarte reçue : de la crème sur l'écran, qui glisse et s'efface.
func creme(duree: float) -> void:
	_creme_t = duree
	_creme.visible = true


func _dessine_creme() -> void:
	var t := _creme.size
	var u := 5.0 - _creme_t
	var a := clampf(_creme_t / 1.2, 0.0, 1.0) * (0.85 if not vr_mode else 0.6)
	var r := RandomNumberGenerator.new()
	r.seed = 4
	for passe in 2:
		r.seed = 4
		for i in 8:
			# Le milieu bas reste dégagé : on devine toujours la route.
			var cx := r.randf_range(0.08, 0.92)
			var cy := r.randf_range(0.06, 0.42) if absf(cx - 0.5) < 0.22 else r.randf_range(0.08, 0.8)
			var ray := r.randf_range(0.04, 0.075) * t.x
			var p := Vector2(cx * t.x, cy * t.y + u * u * r.randf_range(2.0, 7.0))
			var c := Color(1.0, 0.93, 0.84, a) if passe == 0 else Color(1.0, 0.985, 0.95, a)
			var e := 1.0 if passe == 0 else 0.82
			_creme.draw_circle(p, ray * e, c)
			for j in 6:
				var an := TAU * j / 6.0 + i
				_creme.draw_circle(p + Vector2(cos(an), sin(an)) * ray * 0.85, ray * r.randf_range(0.3, 0.5) * e, c)


func show_race(on: bool, combat: bool = false) -> void:
	_case.visible = false
	_creme.visible = false
	_creme_t = 0.0
	_race_item.offset_top = 24.0
	_race_item.offset_bottom = 80.0
	_race.visible = on
	_race_combat = combat
	_race_item.visible = combat
	_race_item.text = ""
	var touch := DisplayServer.is_touchscreen_available() and OS.has_feature("mobile")
	super_button.visible = touch and not on
	super_button.text = "SUPER"
	super_button.mouse_filter = Control.MOUSE_FILTER_STOP
	special_button.mouse_filter = Control.MOUSE_FILTER_STOP
	_carte.visible = false
	special_button.visible = touch and (not on or combat)
	special_button.text = "OBJET" if on and combat else "SPÉCIAL"


## Courses de combat : nom de l'objet tenu (vide = rien), et le bouclier en cours.
func update_race_item(item_name: String, color: Color, shield: float) -> void:
	var touch := special_button.visible
	if item_name != "":
		_race_item.text = "OBJET : " + item_name + ("   [bouton OBJET]" if touch else "   [E / bouton Y]")
		_race_item.modulate = color if (Time.get_ticks_msec() / 300) % 2 == 0 else Color(1, 1, 1)
	elif shield > 0.0:
		_race_item.text = "BOUCLIER  %.0f s" % ceilf(shield)
		_race_item.modulate = Color(0.5, 0.75, 1.0)
	else:
		_race_item.text = "Passe dans une boîte  ?  pour une arme"
		_race_item.modulate = Color(0.75, 0.8, 0.9, 0.8)


func update_race(pos: int, total: int, lap: int, laps: int, time: float, best: float, kmh: int, turbo: float, turbo_on: bool, countdown: bool) -> void:
	_race_pos.text = ("%de" % pos) if pos > 1 else "1er"
	_race_pos.modulate = GOLD if pos == 1 else Color(1, 1, 1)
	_race_pos_of.text = "sur %d" % total
	_race_lap.modulate = Color(1, 1, 1)
	_race_lap.text = "TOUR %d / %d" % [lap, laps]
	_race_time.text = Race.fmt_time(time) if not countdown else "0:00.00"
	_race_best.text = ("MEILLEUR TOUR " + Race.fmt_time(best)) if best > 0.0 else ""
	_race_speed.text = "%d KM/H" % kmh
	_race_turbo.value = turbo
	if turbo_on:
		_race_turbo_label.text = "TURBO !"
		_race_turbo_label.modulate = CYAN if (Time.get_ticks_msec() / 120) % 2 == 0 else Color(1, 1, 1)
	else:
		var touch := DisplayServer.is_touchscreen_available() and OS.has_feature("mobile")
		_race_turbo_label.text = "TURBO  " + ("(automatique au doigt)" if touch else "[Espace / gâchette]")
		_race_turbo_label.modulate = Color(1, 1, 1)


var _carte: Control
var _carte_ligne := PackedVector2Array()
var _carte_t := Transform2D()
var _carte_karts: Array = []


## Karts : boutons DÉRAPE et OBJET au doigt (lus directement dans game.gd, pour jouer à deux pouces), et plan du circuit.
func show_kart(plan: PackedVector3Array) -> void:
	show_race(true, true)
	super_button.text = "DÉRAPE"
	super_button.visible = special_button.visible
	super_button.mouse_filter = Control.MOUSE_FILTER_IGNORE
	special_button.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var r := Rect2(plan[0].x, plan[0].z, 0, 0)
	for p in plan:
		r = r.expand(Vector2(p.x, p.z))
	var e := 250.0 / maxf(r.size.x, r.size.y)
	_carte_t = Transform2D(0.0, Vector2(e, e), 0.0, Vector2(255, 5) - Vector2(r.end.x, r.position.y) * e)
	_carte_ligne.clear()
	for i in range(0, plan.size(), 4):
		_carte_ligne.append(_carte_t * Vector2(plan[i].x, plan[i].z))
	_carte_ligne.append(_carte_ligne[0])
	_carte.visible = true
	_race_item.offset_top = 180.0
	_race_item.offset_bottom = 230.0


func _dessine_carte() -> void:
	if _carte_ligne.size() < 3:
		return
	_carte.draw_polyline(_carte_ligne, Color(0, 0, 0, 0.45), 13.0, true)
	_carte.draw_polyline(_carte_ligne, Color(1, 1, 1, 0.85), 7.0, true)
	for k in _carte_karts:
		var p: Vector2 = _carte_t * k[0]
		_carte.draw_circle(p, 12.0 if k[2] else 8.0, Color.WHITE if k[2] else Color(0, 0, 0, 0.6))
		_carte.draw_circle(p, 9.0 if k[2] else 6.5, k[1])


func update_kart(t: Dictionary) -> void:
	update_race(t["place"], t["total"], t["tour"], t["tours"], t["temps"], t["best"], t["kmh"], t["charge"], false, t["attente"])
	_race_turbo_label.text = t["jauge"]
	_race_turbo_label.modulate = t["jauge_c"]
	_race_item.text = t["objet"]
	_race_item.modulate = t["objet_c"]
	var m: Mesh = t["mesh"]
	_case.visible = m != null
	if m != null:
		_case_mesh.mesh = m
		_case_mesh.rotation = Vector3(0.12, Time.get_ticks_msec() * 0.0022, 0)
		var taille := m.get_aabb().size.length()
		_case_mesh.scale = Vector3.ONE * (2.05 / maxf(taille, 0.1))
		_case_mesh.position = -(_case_mesh.basis * m.get_aabb().get_center())
		(_case.get_theme_stylebox("panel") as StyleBoxFlat).border_color = t["objet_c"]
	if _creme_t > 0.0:
		_creme_t -= get_process_delta_time()
		_creme.visible = _creme_t > 0.0
		_creme.queue_redraw()
	_carte_karts = t["carte"]
	_carte.queue_redraw()


## Sonara : score, série, énergie (mêmes emplacements que la course).
func update_sonara(t: Dictionary) -> void:
	_race_pos.text = t["gros"]
	_race_pos.modulate = Color(1, 1, 1)
	_race_pos_of.text = t["sous"]
	_race_lap.text = t["l1"]
	_race_lap.modulate = Color(1.0, 0.35, 0.3) if t["alerte"] and t["l1"].begins_with("SILENCE") else Color(1, 1, 1)
	_race_time.text = t["l2"]
	_race_best.text = t["l3"]
	_race_speed.text = ""
	_race_turbo.value = t["jauge"]
	_race_turbo_label.text = t["jauge_nom"]
	_race_turbo_label.modulate = Color(1.0, 0.35, 0.3) if t["alerte"] else Color(1, 1, 1)


# ------------------------------------------------------------------ menus
## Panneau unique pour tous les menus : il prend la taille de son contenu, centré à l'écran.
func _make_menu(root: Control) -> void:
	_menu = PanelContainer.new()
	_place(_menu, Vector4(0.5, 0.5, 0.5, 0.5), Vector4(0, 0, 0, 0))
	_menu.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_menu.grow_vertical = Control.GROW_DIRECTION_BOTH
	_menu.custom_minimum_size = Vector2(1120, 0)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.02, 0.04, 0.09, 0.86)
	bg.border_color = Color(CYAN.r, CYAN.g, CYAN.b, 0.8)
	bg.set_border_width_all(3)
	bg.set_corner_radius_all(14)
	bg.set_content_margin_all(28)
	bg.shadow_color = Color(0.2, 0.6, 1.0, 0.25)
	bg.shadow_size = 24
	_menu.add_theme_stylebox_override("panel", bg)
	_menu.visible = false
	root.add_child(_menu)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	_menu.add_child(col)
	_menu_title = _label(col, 52, Color(1, 0.95, 0.85))
	_menu_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_menu_header = _label(col, 34, GOLD)
	_menu_header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_menu_list = VBoxContainer.new()
	_menu_list.add_theme_constant_override("separation", 6)
	col.add_child(_menu_list)
	_menu_desc = _label(col, 24, Color(0.75, 0.85, 1.0))
	_menu_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_menu_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_menu_desc.custom_minimum_size = Vector2(1060, 0)
	_menu_help = _label(col, 20, Color(0.6, 0.65, 0.75))
	_menu_help.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	_row_style = StyleBoxFlat.new()
	_row_style.bg_color = Color(0.08, 0.12, 0.2, 0.6)
	_row_style.set_corner_radius_all(8)
	_row_style.set_content_margin_all(10)
	_row_sel_style = _row_style.duplicate()
	_row_sel_style.bg_color = Color(0.1, 0.35, 0.6, 0.85)
	_row_sel_style.border_color = CYAN
	_row_sel_style.set_border_width_all(2)


## Cache le score, les jauges et les infos de partie (écran titre).
func show_stats(on: bool) -> void:
	score_label.visible = on
	credits_label.visible = on
	info_label.visible = on
	_bottom.visible = on


func open_menu(title: String, help: String) -> void:
	_menu_title.text = title
	_menu_help.text = help
	_menu.visible = true
	message("", "", 0.01)


## Décale le panneau vers le bas (écran titre : on laisse voir le vaisseau au-dessus).
func set_menu_shift(y: float) -> void:
	_menu.offset_top = y
	_menu.offset_bottom = y
	_menu.reset_size()


func close_menu() -> void:
	_menu.visible = false


func is_menu_open() -> bool:
	return _menu.visible


## rows : [{name, owned, price, ok}] ; owned = colonne du milieu, price = colonne de droite,
## ok = faux pour griser la ligne.
func set_menu(rows: Array, selected: int, header: String, desc: String) -> void:
	_menu_header.text = header
	_menu_header.visible = header != ""
	_menu_desc.text = desc
	_menu_desc.visible = desc != ""
	while _menu_rows.size() < rows.size():
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(0, 58)
		for st in ["normal", "hover", "pressed", "disabled"]:
			b.add_theme_stylebox_override(st, _row_style)
		var h := HBoxContainer.new()
		h.set_anchors_preset(Control.PRESET_FULL_RECT)
		h.offset_left = 18
		h.offset_right = -18
		h.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(h)
		var n := _label(h, 30, Color(1, 1, 1))
		n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		n.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		var o := _label(h, 24, Color(0.7, 0.8, 0.9))
		o.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		o.custom_minimum_size = Vector2(150, 0)
		var pr := _label(h, 30, GOLD)
		pr.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		pr.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		pr.custom_minimum_size = Vector2(240, 0)
		var idx := _menu_rows.size()
		b.pressed.connect(func(): menu_clicked.emit(idx))
		_menu_list.add_child(b)
		_menu_rows.append(b)
	for i in _menu_rows.size():
		var b := _menu_rows[i]
		b.visible = i < rows.size()
		if not b.visible:
			continue
		var r: Dictionary = rows[i]
		var h := b.get_child(0)
		(h.get_child(0) as Label).text = ("> " if i == selected else "   ") + r["name"]
		(h.get_child(1) as Label).text = r["owned"]
		(h.get_child(2) as Label).text = r["price"]
		b.modulate = Color(1, 1, 1) if r["ok"] else Color(0.55, 0.55, 0.6)
		var st := _row_sel_style if i == selected else _row_style
		b.add_theme_stylebox_override("normal", st)
		b.add_theme_stylebox_override("hover", st)
	_menu.reset_size()


## Ancre un contrôle : anchors = (gauche, haut, droite, bas), offsets en pixels.
func _place(c: Control, anchors: Vector4, offsets: Vector4) -> void:
	c.anchor_left = anchors.x
	c.anchor_top = anchors.y
	c.anchor_right = anchors.z
	c.anchor_bottom = anchors.w
	c.offset_left = offsets.x
	c.offset_top = offsets.y
	c.offset_right = offsets.z
	c.offset_bottom = offsets.w


func _label(parent: Control, size: int, color: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	l.add_theme_constant_override("outline_size", maxi(4, size / 8))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l


func _small(parent: Control, text: String) -> Label:
	var l := _label(parent, 22, Color(0.8, 0.85, 0.95))
	l.text = text
	return l


func _bar(parent: Control, color: Color) -> ProgressBar:
	var b := ProgressBar.new()
	b.custom_minimum_size = Vector2(480, 18)
	b.show_percentage = false
	b.max_value = 100.0
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.05, 0.07, 0.12, 0.7)
	bg.border_color = Color(color.r, color.g, color.b, 0.6)
	bg.set_border_width_all(2)
	bg.set_corner_radius_all(6)
	var fg := StyleBoxFlat.new()
	fg.bg_color = color
	fg.set_corner_radius_all(6)
	b.add_theme_stylebox_override("background", bg)
	b.add_theme_stylebox_override("fill", fg)
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(b)
	return b


func message(title: String, sub: String = "", time: float = 2.5) -> void:
	center_label.text = title
	sub_label.text = sub
	center_label.modulate.a = 1.0
	sub_label.modulate.a = 1.0
	_msg_time = time


func flash(strength: float = 0.6, color: Color = Color(1, 1, 1)) -> void:
	if vr_mode:
		strength *= 0.25
	_flash.color = Color(color.r, color.g, color.b, strength)


func update_stats(score: int, credits: int, lives: int, sector: int, wave: int, weapon: int, shield: float, max_shield: float, super_charge: float) -> void:
	score_label.text = "%08d" % score
	credits_label.text = "CRÉDITS %d" % credits
	info_label.text = "SECTEUR %d   VAGUE %d   ARME %d   VIES %d" % [sector, wave, weapon, lives]
	shield_bar.max_value = max_shield
	shield_bar.value = shield
	super_bar.value = super_charge
	if super_charge >= 100.0:
		var touch := super_button.visible
		super_label.text = "SUPER TIR PRÊT !  " + ("[bouton SUPER]" if touch else "[B / Maj / bouton B]")
		super_label.modulate = Color(1, 0.85, 0.3) if (Time.get_ticks_msec() / 250) % 2 == 0 else Color(1, 1, 1)
	else:
		super_label.text = "SUPER TIR"
		super_label.modulate = Color(1, 1, 1)


## Jauge de l'arme spéciale : nom, énergie, couleur ; clignote quand elle est prête.
func update_special(weapon_name: String, energy: float, color: Color, is_ready: bool, active: bool) -> void:
	special_bar.value = energy
	var fg := special_bar.get_theme_stylebox("fill") as StyleBoxFlat
	if fg != null and fg.bg_color != color:
		fg.bg_color = color
	if active:
		special_label.text = weapon_name + "  -  EN COURS"
		special_label.modulate = color
	elif is_ready:
		var touch := special_button.visible
		special_label.text = weapon_name + " PRÊTE !  " + ("[bouton SPÉCIAL]" if touch else "[E / bouton Y]")
		special_label.modulate = color if (Time.get_ticks_msec() / 250) % 2 == 0 else Color(1, 1, 1)
	else:
		special_label.text = weapon_name
		special_label.modulate = Color(1, 1, 1)


func _process(delta: float) -> void:
	if _flash.color.a > 0.0:
		_flash.color.a = maxf(0.0, _flash.color.a - delta * 2.0)
	if _msg_time > 0.0:
		_msg_time -= delta
		if _msg_time < 0.6:
			center_label.modulate.a = maxf(0.0, _msg_time / 0.6)
			sub_label.modulate.a = center_label.modulate.a
