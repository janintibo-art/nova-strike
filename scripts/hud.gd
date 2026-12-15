class_name Hud
extends CanvasLayer
## Interface : score, vies, bouclier, jauge de super tir, messages,
## et boutons tactiles sur téléphone.

signal super_pressed

var score_label: Label
var info_label: Label
var center_label: Label
var sub_label: Label
var shield_bar: ProgressBar
var super_bar: ProgressBar
var super_label: Label
var boss_bar: ProgressBar
var super_button: Button
var _flash: ColorRect
var _msg_time := 0.0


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


func update_stats(score: int, lives: int, wave: int, weapon: int, shield: float, super_charge: float) -> void:
	score_label.text = "%08d" % score
	info_label.text = "SECTEUR %d   VAGUE %d   ARME %d   VIES %d" % [int((wave - 1) / 6) + 1, wave, weapon, lives]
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
