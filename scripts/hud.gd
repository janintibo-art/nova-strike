class_name Hud
extends CanvasLayer
## Interface : score, crédits, vies, bouclier, jauge de super tir, messages,
## boutique entre les secteurs et boutons tactiles sur téléphone.

signal super_pressed
signal shop_clicked(index: int)

const GOLD := Color(1.0, 0.82, 0.3)
const CYAN := Color(0.35, 0.85, 1.0)

var score_label: Label
var info_label: Label
var center_label: Label
var sub_label: Label
var shield_bar: ProgressBar
var super_bar: ProgressBar
var super_label: Label
var boss_bar: ProgressBar
var super_button: Button
var credits_label: Label
var _flash: ColorRect
var _msg_time := 0.0
var _shop: PanelContainer
var _shop_title: Label
var _shop_credits: Label
var _shop_desc: Label
var _shop_list: VBoxContainer
var _shop_rows: Array[Button] = []
var _row_style: StyleBoxFlat
var _row_sel_style: StyleBoxFlat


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
	_place(bottom, Vector4(0, 1, 0, 1), Vector4(40, -170, 560, -30))
	bottom.add_theme_constant_override("separation", 8)
	root.add_child(bottom)
	_small(bottom, "BOUCLIER")
	shield_bar = _bar(bottom, Color(0.3, 0.9, 1.0))
	super_label = _small(bottom, "SUPER TIR")
	super_bar = _bar(bottom, Color(1.0, 0.7, 0.15))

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
	_make_shop(root)


# ------------------------------------------------------------------ boutique
func _make_shop(root: Control) -> void:
	_shop = PanelContainer.new()
	_place(_shop, Vector4(0.5, 0.5, 0.5, 0.5), Vector4(-560, -400, 560, 420))
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.02, 0.04, 0.09, 0.86)
	bg.border_color = Color(CYAN.r, CYAN.g, CYAN.b, 0.8)
	bg.set_border_width_all(3)
	bg.set_corner_radius_all(14)
	bg.set_content_margin_all(28)
	bg.shadow_color = Color(0.2, 0.6, 1.0, 0.25)
	bg.shadow_size = 24
	_shop.add_theme_stylebox_override("panel", bg)
	_shop.visible = false
	root.add_child(_shop)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	_shop.add_child(col)
	_shop_title = _label(col, 52, Color(1, 0.95, 0.85))
	_shop_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_shop_credits = _label(col, 34, GOLD)
	_shop_credits.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_shop_list = VBoxContainer.new()
	_shop_list.add_theme_constant_override("separation", 6)
	_shop_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(_shop_list)
	_shop_desc = _label(col, 24, Color(0.75, 0.85, 1.0))
	_shop_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_shop_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var help := _label(col, 20, Color(0.6, 0.65, 0.75))
	help.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	help.text = "Toucher un article pour l'acheter" if super_button.visible else "Haut / Bas : choisir   Espace / A : acheter   Échap : continuer"

	_row_style = StyleBoxFlat.new()
	_row_style.bg_color = Color(0.08, 0.12, 0.2, 0.6)
	_row_style.set_corner_radius_all(8)
	_row_style.set_content_margin_all(10)
	_row_sel_style = _row_style.duplicate()
	_row_sel_style.bg_color = Color(0.1, 0.35, 0.6, 0.85)
	_row_sel_style.border_color = CYAN
	_row_sel_style.set_border_width_all(2)


func open_shop(title: String) -> void:
	_shop_title.text = title
	_shop.visible = true
	message("", "", 0.01)


func close_shop() -> void:
	_shop.visible = false


func is_shop_open() -> bool:
	return _shop.visible


## rows : [{name, price, owned, ok}] ; ok = achetable maintenant.
func set_shop(rows: Array, selected: int, credits: int, desc: String) -> void:
	_shop_credits.text = "CRÉDITS : %d" % credits
	_shop_desc.text = desc
	while _shop_rows.size() < rows.size():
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
		pr.custom_minimum_size = Vector2(170, 0)
		var idx := _shop_rows.size()
		b.pressed.connect(func(): shop_clicked.emit(idx))
		_shop_list.add_child(b)
		_shop_rows.append(b)
	for i in _shop_rows.size():
		var b := _shop_rows[i]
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


func _process(delta: float) -> void:
	if _flash.color.a > 0.0:
		_flash.color.a = maxf(0.0, _flash.color.a - delta * 2.0)
	if _msg_time > 0.0:
		_msg_time -= delta
		if _msg_time < 0.6:
			center_label.modulate.a = maxf(0.0, _msg_time / 0.6)
			sub_label.modulate.a = center_label.modulate.a
