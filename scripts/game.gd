extends Node3D
## Nova Strike : boucle de jeu principale.
## Construit la scène, gère les vagues d'ennemis, les tirs, les collisions,
## le super tir, la VR (lancement avec --xr-mode on) et le mode capture.

const BEAM_SHADER := preload("res://shaders/beam.gdshader")
const SPAWN_Z := -230.0
const MAX_WEAPON := 5
## Dernier secteur (0 = premier) : son boss, l'Oméga, termine le jeu.
const LAST_SECTOR := 3
## Générique de fin : [titre, sous-titre].
const CREDITS := [
	["VICTOIRE !", "L'Oméga est détruit, le Noyau de la galaxie est libre"],
	["NOVA STRIKE", "Un shoot'em up spatial en VR"],
	["IDÉE ET DIRECTION", "Tibo"],
	["PROGRAMMATION, MODÈLES ET SONS", "Tibo et Claude"],
	["MOTEUR", "Godot 4.8   -   Modèles : Blender"],
	["MERCI D'AVOIR JOUÉ !", ""],
]
const SUPER_GAIN := {"drone": 4.0, "interceptor": 7.0, "cruiser": 30.0, "asteroid": 3.0, "boss": 0.0,
	"kamikaze": 5.0, "minelayer": 10.0, "mine": 1.0, "turret": 12.0, "miniboss": 25.0, "raie": 6.0, "sauteur": 5.0}
## Crédits lâchés : [nombre de cristaux, valeur de chacun].
const CREDIT_DROP := {"drone": [1, 10], "interceptor": [2, 15], "cruiser": [6, 20], "asteroid": [1, 5], "boss": [20, 50],
	"kamikaze": [1, 15], "minelayer": [3, 15], "mine": [0, 0], "turret": [3, 20], "miniboss": [10, 40],
	"raie": [2, 15], "sauteur": [2, 12]}
## Phrases des créatures délivrées de Luméria.
const FAIRY_NAMES := {"miniboss": "GRAND HIBOU"}
const CITY_NAMES := {"miniboss": "GRANDE RADIO"}
## Articles de la boutique : id, nom, description, prix de base, maximum.
const SHOP := [
	{"id": "arme", "name": "ARME +1", "desc": "Monte d'un niveau de tir (5 au maximum).", "price": 600},
	{"id": "cadence", "name": "CADENCE DE TIR", "desc": "Tire 15 % plus vite à chaque niveau (2 niveaux).", "price": 900},
	{"id": "option", "name": "OPTION LATÉRALE", "desc": "Un satellite vole à côté de toi et tire avec toi (2 au maximum).", "price": 1200},
	{"id": "blindage", "name": "BLINDAGE", "desc": "Bouclier maximum +25 % (2 niveaux).", "price": 1000},
	{"id": "reparation", "name": "RÉPARATION", "desc": "Remet le bouclier au maximum.", "price": 250},
	{"id": "vie", "name": "VIE SUPPLÉMENTAIRE", "desc": "Une vie de plus.", "price": 2000},
	{"id": "super", "name": "SUPER TIR CHARGÉ", "desc": "Le super tir est prêt dès le prochain secteur.", "price": 500},
	{"id": "sortir", "name": "CONTINUER", "desc": "Quitter la boutique et sauter vers le secteur suivant.", "price": 0},
]

var state := "title"
var score := 0
var lives := 3
var shield := 100.0
var weapon_level := 1
var super_charge := 0.0
var credits := 0
var max_shield := 100.0
var fire_rate_lv := 0
var armor_lv := 0
var options: Array[Node3D] = []
var shown_sector := 1
var wave := 0
## Secteur de départ : 0 pour l'aventure, SpaceEnv.FIRST_FAIRY ou FIRST_CITY pour partir direct sur Luméria ou Aéropolis.
var first_sector := 0
var difficulty := 1.0

var env: SpaceEnv
var actors: Node3D
var player: Player
var hud: Hud
var camera: Camera3D
var beam: Node3D
var beam_time := 0.0
var enemies: Array[Enemy] = []
var shots: Array[Projectile] = []
var enemy_shots: Array[Projectile] = []
var powerups: Array[PowerUp] = []
var boss: Enemy = null

var _spawn_queue: Array = []
var _wave_clock := 0.0
var _fire_cooldown := 0.0
var _volley := 0
var _shake := 0.0
var audio: GameAudio
var _beam_sound: AudioStreamPlayer
var _engine: AudioStreamPlayer3D
var _super_was_ready := false
var _ring_timer := 0.0
var best_score := 0
var _touch_active := false
var _touch_target := Vector2.ZERO
var _is_touch := false
var _idle := 0.0
var _shop_wave := -1
var menus: Menus
var specials: Specials
var _xr_special_held := true
var _capture_special := "laser"
var _capture_special_at := -1.0
var _title_time := 0.0

# VR
var xr_active := false
var _xr_origin: XROrigin3D
var _xr_right: XRController3D
var _xr_left: XRController3D
var vr_sim := false
var _xr_head: Node3D
var _xr_panel: MeshInstance3D
var _vignette: ShaderMaterial
var _vignette_amt := 0.0
var _vr_bank := 0.0
var _cockpit: Cockpit
var _eye_h := 1.2
var _vr_pitch := 0.0
var _origin_prev := Vector3.ZERO
var _hand_rest := Vector3.ZERO
var _hand_rest_set := false
var _aim := Basis.IDENTITY
var _sight: MeshInstance3D
var _xr_menu_held := true
var _xr_roll_held := false
var _xr_view_held := true
var _debris: Array[Node3D] = []
var _debris_timer := 1.0
var _capture_roll_at := -1.0
var _capture_worm_at := -1.0
var _worm: Wormhole
var _trench: Trench
var _worm_sector := 0
var _worm_rumble := 0.0
## Mode course : la course en cours (null sinon) et le circuit choisi.
var race: Race = null
var race_index := 0
var _race_up := Vector3.UP
var _race_fov := 68.0
var _race_cam_off := Vector2.ZERO
var _race_roll_held := false
var _race_rumble := 0.0
var _capture_race := -1
var _capture_sonara := -1
var _capture_race_skip := 0.0
var _capture_kart := -1
var _race_item_request := false
var _race_item_held := true
var _capture_item_t := 0.0

# Mode capture (captures d'écran automatiques pour les mises à jour)
var capture_dir := ""
var capture_times: Array[float] = []
var capture_prefix := "capture"
var _capture_clock := 0.0
var _capture_idx := 0
var _capture_super_at := -1.0
var _capture_warp_at := -1.0
var _capture_shop_at := -1.0
var _capture_depth := 0.0
var _capture_nofire := false
var _capture_menu := ""
var _capture_victory_at := -1.0
var _capture_boss_hp := -1.0
var _omega_volley := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	randomize()
	_setup_input()
	_is_touch = OS.has_feature("mobile") and DisplayServer.is_touchscreen_available()

	env = SpaceEnv.new()
	env.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(env)
	actors = Node3D.new()
	actors.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(actors)

	player = Player.new()
	actors.add_child(player)

	_make_beam()
	_make_audio()

	hud = Hud.new()
	add_child(hud)
	hud.super_pressed.connect(_try_super)
	hud.special_pressed.connect(_try_special)
	specials = Specials.new()
	specials.game = self
	add_child(specials)
	menus = Menus.new()
	menus.game = self
	menus.hud = hud
	menus.audio = audio
	add_child(menus)
	hud.menu_clicked.connect(menus.click)

	env.look_changed.connect(_on_look_changed)
	_setup_view()
	_parse_args()
	apply_graphics()

	if capture_dir != "" and _capture_menu != "":
		_capture_menus()
	elif capture_dir != "" and _capture_sonara >= 0:
		start_sonara(_capture_sonara)
	elif capture_dir != "" and _capture_kart >= 0:
		start_kart(_capture_kart)
	elif capture_dir != "" and _capture_race >= 0:
		start_race(_capture_race)
	elif capture_dir != "":
		_start_game()
		weapon_level = 4
	else:
		show_title()


## Changement de style (0 normal, 1 Luméria, 2 Aéropolis) : le vaisseau, le cockpit et les textes suivent.
func _on_look_changed(style: int) -> void:
	_repaint(player._model, style)
	player.flat_flames(style == 2)
	Feerie.hud_look(hud, style > 0, Affiche.PETROLE if style == 2 else Color(0.24, 0.1, 0.36, 1.0))
	if _cockpit != null:
		_repaint(_cockpit, style)
	for d in _debris:
		d.queue_free()
	_debris.clear()


## On retire toujours l'ancienne peinture avant de poser la nouvelle.
func _repaint(n: Node, style: int) -> void:
	if style != 1:
		Feerie.toonify(n, false)
	if style != 2:
		Affiche.repeindre(n, false)
	if style == 1:
		Feerie.toonify(n, true)
	elif style == 2:
		Affiche.repeindre(n, true, n == player._model)


# ------------------------------------------------------------------ réglages
func _setup_input() -> void:
	var keys := {
		"move_left": [KEY_LEFT, KEY_A],
		"move_right": [KEY_RIGHT, KEY_D],
		"move_up": [KEY_UP, KEY_W],
		"move_down": [KEY_DOWN, KEY_S],
		"fire": [KEY_SPACE, KEY_J, KEY_CTRL],
		"super": [KEY_B, KEY_K, KEY_SHIFT],
		"special": [KEY_E, KEY_F],
		"start": [KEY_ENTER, KEY_SPACE],
		"pause": [KEY_ESCAPE, KEY_P],
		"roll": [KEY_R, KEY_L],
		"view": [KEY_V, KEY_C],
		"forward": [KEY_T, KEY_PAGEUP],
		"backward": [KEY_G, KEY_PAGEDOWN],
	}
	var pads := {
		"fire": [JOY_BUTTON_A, JOY_BUTTON_RIGHT_SHOULDER],
		"super": [JOY_BUTTON_B],
		"special": [JOY_BUTTON_Y],
		"start": [JOY_BUTTON_START, JOY_BUTTON_A],
		"pause": [JOY_BUTTON_START],
		"roll": [JOY_BUTTON_X, JOY_BUTTON_LEFT_SHOULDER],
		"view": [JOY_BUTTON_BACK],
	}
	for action in keys:
		if not InputMap.has_action(action):
			InputMap.add_action(action, 0.25)
		for k in keys[action]:
			var e := InputEventKey.new()
			e.physical_keycode = k
			InputMap.action_add_event(action, e)
	for action in pads:
		for b in pads[action]:
			var e := InputEventJoypadButton.new()
			e.button_index = b
			InputMap.action_add_event(action, e)
	var axes := {
		"move_left": [JOY_AXIS_LEFT_X, -1.0],
		"move_right": [JOY_AXIS_LEFT_X, 1.0],
		"move_up": [JOY_AXIS_LEFT_Y, -1.0],
		"move_down": [JOY_AXIS_LEFT_Y, 1.0],
		"forward": [JOY_AXIS_RIGHT_Y, -1.0],
		"backward": [JOY_AXIS_RIGHT_Y, 1.0],
	}
	for action in axes:
		var e := InputEventJoypadMotion.new()
		e.axis = axes[action][0]
		e.axis_value = axes[action][1]
		InputMap.action_add_event(action, e)
	var trig := InputEventJoypadMotion.new()
	trig.axis = JOY_AXIS_TRIGGER_RIGHT
	trig.axis_value = 1.0
	InputMap.action_add_event("fire", trig)
	var ltrig := InputEventJoypadMotion.new()
	ltrig.axis = JOY_AXIS_TRIGGER_LEFT
	ltrig.axis_value = 1.0
	InputMap.action_add_event("super", ltrig)


func _parse_args() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--capture="):
			capture_dir = arg.substr(10)
		elif arg.begins_with("--shots="):
			for s in arg.substr(8).split(","):
				capture_times.append(float(s))
		elif arg.begins_with("--prefix="):
			capture_prefix = arg.substr(9)
		elif arg.begins_with("--wave="):
			wave = int(arg.substr(7)) - 1
		elif arg.begins_with("--super-at="):
			_capture_super_at = float(arg.substr(11))
		elif arg.begins_with("--warp-at="):
			_capture_warp_at = float(arg.substr(10))
		elif arg.begins_with("--wormhole-at="):
			_capture_worm_at = float(arg.substr(14))
		elif arg.begins_with("--roll-at="):
			_capture_roll_at = float(arg.substr(10))
		elif arg == "--inside":
			menus.view_inside = true
		elif arg == "--feerie":
			first_sector = SpaceEnv.FIRST_FAIRY
		elif arg == "--affiche":
			first_sector = SpaceEnv.FIRST_CITY
		elif arg == "--outside":
			menus.view_inside = false
		elif arg.begins_with("--depth="):
			_capture_depth = float(arg.substr(8))
		elif arg.begins_with("--gfx="):
			menus.graphics = clampi(int(arg.substr(6)), 0, Menus.GFX.size() - 1)
		elif arg.begins_with("--vr-mode="):
			menus.vr_mode = int(arg.substr(10))
		elif arg.begins_with("--menu="):
			_capture_menu = arg.substr(7)
		elif arg == "--nofire":
			_capture_nofire = true
		elif arg.begins_with("--special="):
			_capture_special = arg.substr(10)
		elif arg.begins_with("--special-at="):
			_capture_special_at = float(arg.substr(13))
		elif arg.begins_with("--boss-hp="):
			_capture_boss_hp = float(arg.substr(10))
		elif arg.begins_with("--victory-at="):
			_capture_victory_at = float(arg.substr(13))
		elif arg.begins_with("--shop-at="):
			_capture_shop_at = float(arg.substr(10))
		elif arg.begins_with("--race="):
			_capture_race = int(arg.substr(7))
		elif arg.begins_with("--kart="):
			_capture_kart = int(arg.substr(7))
		elif arg.begins_with("--pilote="):
			menus.kart_pilote = clampi(int(arg.substr(9)), 0, Karts.PILOTES.size() - 1)
		elif arg.begins_with("--sonara="):
			_capture_sonara = int(arg.substr(9))
		elif arg.begins_with("--race-skip="):
			_capture_race_skip = float(arg.substr(12))
	if capture_dir != "" and capture_times.is_empty():
		capture_times = [3.0, 7.0, 11.0]


func _setup_view() -> void:
	var xr := XRServer.find_interface("OpenXR")
	vr_sim = OS.get_cmdline_user_args().has("--vr-sim")
	if (xr != null and xr.is_initialized()) or vr_sim:
		_setup_vr(not vr_sim)
	else:
		camera = Camera3D.new()
		camera.fov = 68.0
		camera.near = 0.1
		camera.far = 6000.0
		add_child(camera)
		camera.position = Vector3(0, 5.5, 12.0)
		camera.make_current()


## Installation VR : la tête, les deux manettes, le HUD sur un panneau flottant
## et la vignette anti-nausée. Avec --vr-sim, une caméra normale remplace le casque
## (pour vérifier sur PC sans casque).
func _setup_vr(real: bool) -> void:
	xr_active = true
	if real:
		get_viewport().use_xr = true
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		_watch_xr_session()
	_xr_origin = XROrigin3D.new()
	add_child(_xr_origin)
	if real:
		var cam := XRCamera3D.new()
		cam.far = 6000.0
		cam.near = 0.05
		_xr_origin.add_child(cam)
		_xr_head = cam
	else:
		var cam := Camera3D.new()
		cam.fov = 90.0
		cam.far = 6000.0
		cam.near = 0.05
		cam.position = Vector3(0, 1.3, 0)
		_xr_origin.add_child(cam)
		cam.make_current()
		_xr_head = cam
	_xr_right = XRController3D.new()
	_xr_right.tracker = &"right_hand"
	_xr_origin.add_child(_xr_right)
	_xr_left = XRController3D.new()
	_xr_left.tracker = &"left_hand"
	_xr_origin.add_child(_xr_left)

	# Le HUD 2D (score, jauges, menus) est dessiné dans une texture affichée
	# sur un grand panneau un peu sous le regard, toujours lisible.
	var vp := SubViewport.new()
	vp.size = Vector2i(1920, 1080)
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	hud.reparent(vp)
	hud.vr_mode = true
	hud._menu_desc.add_theme_font_size_override("font_size", 28)
	hud._menu_help.add_theme_font_size_override("font_size", 26)
	_xr_panel = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = PANNEAU
	_xr_panel.mesh = q
	var pm := StandardMaterial3D.new()
	pm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pm.no_depth_test = true
	pm.render_priority = 10
	pm.albedo_texture = vp.get_texture()
	_xr_panel.material_override = pm
	_xr_panel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_xr_panel.position = PANNEAU_LIEU
	_xr_panel.rotation.x = deg_to_rad(-8.0)
	if real and _panneau_net(vp, _xr_panel.transform, q.size):
		pm.albedo_texture = null
		_xr_panel.visible = false
	_xr_origin.add_child(_xr_panel)

	var v := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.3
	sm.height = 0.6
	v.mesh = sm
	_vignette = ShaderMaterial.new()
	_vignette.shader = preload("res://shaders/vignette.gdshader")
	_vignette.render_priority = 5
	v.material_override = _vignette
	v.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_xr_head.add_child(v)

	# Ligne de visée (pilotage à la main).
	_sight = MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.03
	cyl.bottom_radius = 0.03
	cyl.height = 70.0
	_sight.mesh = cyl
	_sight.material_override = Res.additive_mat(Color(0.2, 0.6, 1.0) * 0.6)
	_sight.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_sight.visible = false
	actors.add_child(_sight)
	apply_vr_mode()


var _couche: OpenXRCompositionLayerQuad
const PANNEAU := Vector2(3.6, 2.025)
const PANNEAU_LIEU := Vector3(0, 1.2, -2.8)
## Menu ouvert, le panneau est plus grand et vient à la hauteur des yeux : les lentilles du casque
## (surtout celles du Quest 2) ne sont nettes qu'au centre du regard, un menu placé plus bas y paraît flou.
const PANNEAU_MENU := 1.25


func _placer_panneau(menu: bool) -> void:
	var k := PANNEAU_MENU if menu else 1.0
	var t := Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-8.0)), PANNEAU_LIEU)
	if menu:
		t = Transform3D(Basis(), Vector3(0, clampf(_xr_head.position.y, 0.8, 2.1), PANNEAU_LIEU.z))
	if _couche != null:
		_couche.quad_size = PANNEAU * k
		_couche.transform = t
	_xr_panel.transform = t.scaled_local(Vector3(k, k, 1.0))


## Le panneau des menus et du tableau de bord, affiché directement par le casque : il garde toute sa finesse
## et suit la tête sans saccade, même quand le décor rame ou se dessine en moins fin.
## Renvoie faux si le casque ne sait pas le faire (on garde alors le panneau dessiné dans le décor).
func _panneau_net(vp: SubViewport, ou: Transform3D, taille: Vector2) -> bool:
	var c := OpenXRCompositionLayerQuad.new()
	if not c.is_natively_supported():
		c.free()
		return false
	c.quad_size = taille
	c.alpha_blend = true
	c.sort_order = 1
	c.transform = ou
	c.layer_viewport = vp
	# Réglages propres aux casques Meta, ignorés ailleurs : texte lissé puis accentué.
	c.set("XR_FB_composition_layer_settings/manual/supersampling_mode", 2)
	c.set("XR_FB_composition_layer_settings/manual/sharpening_mode", 2)
	_couche = c
	_xr_origin.add_child(c)
	# Le casque mélange les transparences plus clair : fond du menu un peu plus opaque.
	(hud._menu.get_theme_stylebox("panel") as StyleBoxFlat).bg_color.a = 0.95
	return true


## Position de la tête selon le mode VR, appelée à chaque image.
func _update_vr(delta: float) -> void:
	var extreme := menus.vr_mode == 1 and state == "play"
	# Hauteur des yeux au-dessus du sol VR, lissée (le cockpit reste fixe quand on bouge la tête).
	_eye_h = lerpf(_eye_h, clampf(_xr_head.position.y, 0.4, 2.2), clampf(delta * 0.5, 0.0, 1.0))
	_set_cockpit(extreme and menus.view_inside)
	if extreme:
		# Vue rapprochée : juste derrière et au-dessus du vaisseau, on penche avec lui,
		# on fait les tonneaux avec lui, et on plonge vers l'abîme pendant le saut hyperespace.
		var bank := clampf(-player.velocity.x * 0.03, -0.45, 0.45)
		_vr_bank = lerpf(_vr_bank, bank, clampf(delta * 6.0, 0.0, 1.0))
		_vr_pitch = lerpf(_vr_pitch, clampf(player.velocity.y * 0.012, -0.2, 0.2), clampf(delta * 6.0, 0.0, 1.0))
		var w := env.warp_amount
		var dive := sin(clampf(w, 0.0, 1.0) * PI * 0.5)
		var pitch := _vr_pitch - dive * 0.55
		var roll := _vr_bank + player.roll_angle
		# Vue intérieure : assis dans le cockpit. Vue extérieure : juste derrière le vaisseau.
		var seat := Vector3(0, 0.3, 0.1) if menus.view_inside else Vector3(0, 1.2, 4.4)
		var head := player.position + seat + Vector3(0, -dive * 14.0, -dive * 6.0)
		# Sensations : les explosions et le super tir secouent le siège.
		if _shake > 0.0 and menus.shake:
			var k := _shake * _shake
			head += Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * k * 0.25
			roll += randf_range(-1, 1) * k * 0.02
		# On tourne autour des yeux (et pas du sol) : le tonneau se fait sur place.
		var basis := Basis.from_euler(Vector3(pitch, 0.0, roll))
		var eye := Vector3(0, _eye_h, 0)
		_xr_origin.basis = basis
		_xr_origin.position = head - basis * eye
		_update_debris(delta, head)
	else:
		# Confort : siège fixe derrière l'aire de jeu, rien ne bouge sans toi.
		_xr_origin.position = Vector3(0, -1.4, 8.0)
		_xr_origin.rotation = Vector3.ZERO
		_update_debris(delta, Vector3.ZERO, false)
	# Vignette : seulement en Confort, quand le décor bouge vite (saut hyperespace, cockpit...).
	var speed := (_xr_origin.position - _origin_prev).length() / maxf(delta, 0.001)
	_origin_prev = _xr_origin.position
	var target := 0.0
	if menus.vr_mode == 0:
		target = clampf(speed / 14.0, 0.0, 0.8) + env.warp_amount * 0.8 + (0.35 if beam_time > 0.0 else 0.0)
	_vignette_amt = lerpf(_vignette_amt, clampf(target, 0.0, 0.85), clampf(delta * 5.0, 0.0, 1.0))
	_vignette.set_shader_parameter("intensity", _vignette_amt)
	# Bouton menu de la manette gauche : pause.
	var menu_now := _xr_menu_pressed()
	if menu_now and not _xr_menu_held:
		if state == "play" and not get_tree().paused:
			pause()
		elif menus.current == "pause":
			resume()
	_xr_menu_held = menu_now


## Qualité graphique (Options > GRAPHISMES) : anticrénelage, définition de l'image,
## détail des modèles, ombres, occlusion ambiante et densité du décor.
func apply_graphics() -> void:
	var q: int = menus.graphics
	var vp := get_viewport()
	var msaa: Array = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X, Viewport.MSAA_8X]
	vp.msaa_3d = msaa[mini(q, 2)] if xr_active and q == 3 else msaa[q]
	# Au-dessus de 1 : l'image est calculée plus grande puis réduite (suréchantillonnage, très net).
	var scale: Array = [0.85, 1.0, 1.2, 1.3] if xr_active else [0.8, 1.0, 1.0, 1.5]
	vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	vp.scaling_3d_scale = scale[q]
	_menu_net = false
	# En VR (HAUT et EXTRA), la définition s'ajuste toute seule pour rester à la fréquence du casque.
	gfx_max_scale = scale[q]
	gfx_min_scale = 0.8 if q >= 2 else scale[q]
	RenderingServer.viewport_set_measure_render_time(vp.get_viewport_rid(), true)
	vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED if q == 3 or (xr_active and q > 0) else Viewport.SCREEN_SPACE_AA_FXAA
	vp.mesh_lod_threshold = [2.0, 1.0, 0.5, 0.0][q]
	env.apply_quality(q, xr_active)


var gfx_max_scale := 1.0
var gfx_min_scale := 1.0
## Temps de calcul de la carte graphique par image (ms), mesuré chaque seconde.
var gpu_ms := 0.0
var _gfx_clock := 0.0
var _gfx_frames := 0
var _gfx_slow := 0


## Dans le casque, un menu ouvert s'affiche toujours en pleine définition : baissée pendant la partie
## (ou pendant les chargements), elle rendait le texte trouble. La partie retrouve ensuite la sienne.
var _menu_net := false
var _menu_baisses := 0
var _def_partie := 1.0


func _nettete_menu() -> void:
	var ouvert: bool = menus.current != ""
	if not xr_active or ouvert == _menu_net:
		return
	_menu_net = ouvert
	_placer_panneau(ouvert)
	_menu_baisses = 0
	_gfx_clock = 0.0
	_gfx_frames = 0
	_gfx_slow = 0
	var vp := get_viewport()
	if ouvert:
		_def_partie = vp.scaling_3d_scale
		vp.scaling_3d_scale = maxf(gfx_max_scale, 1.0)
	else:
		vp.scaling_3d_scale = _def_partie


## Définition automatique (VR, HAUT et EXTRA) : baisse si la carte graphique n'a plus le temps,
## remonte quand elle a de la marge. Les images en retard comptent aussi (si la mesure manque).
func _update_dynamic_res(delta: float) -> void:
	var vp := get_viewport()
	var hz := 72.0
	var xr := XRServer.find_interface("OpenXR")
	if xr != null and xr.is_initialized() and xr.has_method("get_display_refresh_rate"):
		hz = maxf(xr.get_display_refresh_rate(), 30.0)
	var budget := 1000.0 / hz
	_gfx_clock += delta
	_gfx_frames += 1
	if delta * 1000.0 > budget * 1.4:
		_gfx_slow += 1
	if _gfx_clock < 1.0:
		return
	gpu_ms = RenderingServer.viewport_get_measured_render_time_gpu(vp.get_viewport_rid())
	var slow := float(_gfx_slow) / maxf(_gfx_frames, 1)
	_gfx_clock = 0.0
	_gfx_frames = 0
	_gfx_slow = 0
	var s := vp.scaling_3d_scale
	if _menu_net:
		# Menu ouvert : jamais sous 1 (texte net), et on ne remonte plus après trois baisses.
		if slow > 0.3 and s > 1.0:
			s -= 0.1
			_menu_baisses += 1
		elif slow < 0.02 and _menu_baisses < 3:
			s += 0.05
		vp.scaling_3d_scale = clampf(s, 1.0, maxf(gfx_max_scale, 1.0))
		return
	if gfx_min_scale >= gfx_max_scale or not xr_active:
		return
	if slow > 0.3 or gpu_ms > budget * 0.85:
		s -= 0.1 if slow > 0.3 else 0.05
	elif gpu_ms > 0.0 and gpu_ms < budget * 0.55 and slow < 0.02:
		s += 0.05
	vp.scaling_3d_scale = clampf(s, gfx_min_scale, gfx_max_scale)


func apply_vr_mode() -> void:
	if not xr_active:
		return
	env.set_abyss(menus.vr_mode == 1)
	recenter()


## Recentre la vue VR (et la position de repos de la main pour le pilotage à la main).
func recenter() -> void:
	if _xr_panel != null:
		_placer_panneau(menus.current != "")
	_hand_rest_set = false
	if xr_active and not vr_sim:
		# Sans cet effacement, Godot 4.8 ajoute le nouveau recentrage à l'ancien et le menu part de travers.
		XRServer.clear_reference_frame()
		XRServer.center_on_hmd(XRServer.RESET_BUT_KEEP_TILT, true)


func _xr_menu_pressed() -> bool:
	for c in [_xr_left, _xr_right]:
		if c != null and c.get_is_active() and c.is_button_pressed("menu_button"):
			return true
	return false


func xr_back_pressed() -> bool:
	for c in [_xr_right, _xr_left]:
		if c != null and c.get_is_active() and c.is_button_pressed("by_button"):
			return true
	return false


## Pilotage à la main : le vaisseau suit la main droite, la visée suit son orientation.
func _hand_pilot(delta: float) -> bool:
	var c := _xr_right
	if c == null or not c.get_is_active():
		_aim = Basis.IDENTITY
		_sight.visible = false
		return false
	if not _hand_rest_set:
		_hand_rest = c.position
		_hand_rest_set = true
	var off := c.position - _hand_rest
	player.move_to(Vector2(off.x, off.y) * 16.0 + Vector2(0, -1.0), delta)
	player.move_depth_to(off.z * 30.0, delta)
	var dir := -c.global_basis.z
	# Visée limitée à un cône de 30 degrés vers l'avant.
	var fwd := Vector3(0, 0, -1)
	if dir.angle_to(fwd) > deg_to_rad(30.0):
		dir = fwd.slerp(dir.normalized(), deg_to_rad(30.0) / dir.angle_to(fwd))
	_aim = Basis(Quaternion(fwd, dir.normalized()))
	_sight.visible = true
	_sight.global_position = player.global_position + dir.normalized() * 36.0
	_sight.global_basis = Basis(Quaternion(Vector3.UP, dir.normalized()))
	return true


func _make_beam() -> void:
	beam = Node3D.new()
	actors.add_child(beam)
	var length := 320.0
	for layer in [[2.8, Color(0.1, 0.35, 1.0), 0.6], [1.5, Color(0.3, 0.7, 1.0), 1.0], [0.55, Color(0.9, 0.97, 1.0), 2.4]]:
		var mi := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = layer[0]
		cyl.bottom_radius = layer[0]
		cyl.height = length
		cyl.radial_segments = 24
		cyl.rings = 1
		mi.mesh = cyl
		var mat := ShaderMaterial.new()
		mat.shader = BEAM_SHADER
		mat.set_shader_parameter("beam_color", layer[1])
		mat.set_shader_parameter("power", layer[2])
		mat.set_shader_parameter("half_length", length / 2.0)
		mi.material_override = mat
		mi.rotation.x = -PI / 2.0
		mi.position = Vector3(0, 0, -length / 2.0 - 3.0)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		beam.add_child(mi)
	var light := OmniLight3D.new()
	light.light_color = Color(0.4, 0.75, 1.0)
	light.light_energy = 10.0
	light.omni_range = 18.0
	light.position = Vector3(0, 0, -6)
	beam.add_child(light)
	beam.visible = false


func _make_audio() -> void:
	audio = GameAudio.new()
	add_child(audio)
	_beam_sound = AudioStreamPlayer.new()
	_beam_sound.stream = Res.sound("beam")
	_beam_sound.bus = &"Effets"
	_beam_sound.volume_db = -3.0
	add_child(_beam_sound)
	_engine = audio.make_engine(player)


# ------------------------------------------------------------------ états
func show_title() -> void:
	_end_race()
	state = "title"
	wave = 0
	get_tree().paused = false
	if env.is_city():
		# La caméra du titre regarde vers l'arrière, où l'avenue s'arrête : on revient à l'espace.
		env.apply_sector(0)
	player.visible = true
	player.position = Vector3(0, -1.0, 0)
	hud.message("", "", 0.01)
	hud.show_stats(false)
	hud.boss_bar.visible = false
	audio.music("titre")
	menus.open("title")


func _start_game() -> void:
	_end_race()
	state = "play"
	score = 0
	lives = 3
	shield = 100.0
	# Départ direct sur Luméria : on arrive un peu mieux armé.
	weapon_level = 3 if first_sector >= SpaceEnv.FIRST_FAIRY else 1
	super_charge = 0.0
	credits = 0
	max_shield = 100.0
	fire_rate_lv = 0
	armor_lv = 0
	for o in options:
		o.queue_free()
	options.clear()
	_shop_wave = -1
	menus.close()
	hud.show_stats(true)
	shown_sector = _sector_of(wave + 1) + 1
	best_score = menus.best()
	difficulty = (1.0 + floor(maxf(wave, 0) / 6.0) * 0.6) * Menus.DIFF_ENEMY[menus.difficulty]
	for e in enemies:
		e.queue_free()
	enemies.clear()
	_clear_trench()
	boss = null
	hud.boss_bar.visible = false
	env.apply_sector(_sector_of(wave + 1))
	env.set_warp(0.0)
	if xr_active:
		# Après le décor : l'abîme dépend du secteur où on arrive.
		apply_vr_mode()
	player.visible = true
	player.position = Vector3(0, -1.0, 0)
	player.invulnerable = 0.0 if capture_dir != "" else 2.0
	hud.message("", "", 0.1)
	specials.stop()
	specials.current = ""
	if capture_dir != "":
		specials.select(_capture_special)
		_next_wave()
	else:
		open_arsenal()


## Écran ARSENAL : on choisit son arme spéciale avant chaque secteur.
func open_arsenal() -> void:
	state = "arsenal"
	specials.stop()
	menus.open("arsenal")


func arsenal_pick(index: int) -> void:
	specials.select(Specials.LIST[index]["id"])
	menus.close()
	state = "play"
	_fire_cooldown = 0.4
	_idle = 0.0
	audio.play_ui("buy", -4.0)
	_next_wave()


func _try_special() -> void:
	if state == "race" and not get_tree().paused:
		_race_item_request = true
		return
	if state != "play" or get_tree().paused:
		return
	if not specials.trigger() and specials.current != "" and specials.active <= 0.0:
		audio.play_ui("deny", -12.0)


func _game_over() -> void:
	specials.stop()
	state = "over"
	player.visible = false
	beam.visible = false
	beam_time = 0.0
	_beam_sound.stop()
	_touch_active = false
	_clear_trench()
	if capture_dir == "":
		menus.add_score(score, shown_sector, maxi(wave, 1))
	hud.boss_bar.visible = false
	audio.play_ui("game_over", -2.0)
	audio.music("titre", 3.0)
	menus.open("over")
	wave = 0
	if xr_active:
		if _sight != null:
			_sight.visible = false
		_aim = Basis.IDENTITY


## Victoire : l'Oméga explose au ralenti, puis le générique défile autour du vaisseau.
func _victory(e: Enemy) -> void:
	specials.stop()
	state = "ending"
	_title_time = 0.0
	beam.visible = false
	beam_time = 0.0
	_beam_sound.stop()
	_touch_active = false
	_clear_trench()
	for p in enemy_shots:
		if is_instance_valid(p):
			p.queue_free()
	enemy_shots.clear()
	for other in enemies.duplicate():
		if other != e:
			_kill_enemy(other, false)
	# Ralenti pendant la grande explosion.
	Engine.time_scale = 0.35
	var center := e.global_position
	for i in 22:
		var off := Vector3(randf_range(-1, 1), randf_range(-0.6, 0.6), randf_range(-0.5, 0.5)) * 12.0
		get_tree().create_timer(0.1 * i, true, false, true).timeout.connect(func():
			Fx.explosion(actors, center + off, randf_range(1.5, 3.5))
			if i % 4 == 0:
				audio.play_at("explosion_big", center + off, 2.0, 0.8))
	get_tree().create_timer(2.4, true, false, true).timeout.connect(func():
		Engine.time_scale = 1.0
		Fx.explosion(actors, center, 14.0)
		hud.flash(1.0, Color(1.0, 0.95, 1.0))
		_shake = 1.0
		rumble(1.0, 1.0)
		audio.play_at("explosion_big", center, 6.0, 0.6))
	# Bonus : chaque vie restante rapporte des points.
	var bonus := lives * 5000
	score += bonus
	audio.music("", 2.0)
	get_tree().create_timer(3.5, true, false, true).timeout.connect(func():
		audio.play_ui("victoire", 0.0)
		hud.message("VICTOIRE !", "Bonus vies : +%d" % bonus, 3.0))
	get_tree().create_timer(7.0, true, false, true).timeout.connect(_roll_credits)


## Après la victoire : on garde le vaisseau, on passe par la boutique,
## puis on plonge dans le trou noir vers le monde d'Élysion. Le jeu continue, en plus dur.
func continue_beyond() -> void:
	menus.undo_last_score()
	menus.close()
	state = "play"
	player.visible = true
	hud.show_stats(true)
	_shop_wave = -1
	open_shop()


func _roll_credits() -> void:
	if state != "ending":
		return
	audio.music("titre", 3.0)
	hud.show_stats(false)
	var t := 0.0
	for c in CREDITS.slice(1):
		get_tree().create_timer(t).timeout.connect(func():
			if state == "ending":
				hud.message(c[0], c[1], 3.0))
		t += 3.4
	get_tree().create_timer(t).timeout.connect(func():
		if state != "ending":
			return
		if capture_dir == "":
			menus.add_score(score, shown_sector, wave)
		menus.open("ending"))


## Casque retiré, menu Meta ouvert, Link qui décroche : le jeu se met en pause
## au lieu de continuer sans joueur (et le test de fluidité note l'événement).
func _watch_xr_session() -> void:
	var xr := XRServer.find_interface("OpenXR")
	if xr == null:
		return
	var watch := {
		"session_visible": "casque : image visible mais plus active (casque retiré ou menu Meta)",
		"session_focussed": "casque : de nouveau actif",
		"session_stopping": "casque : session VR arrêtée (Link coupé ?)",
		"session_loss_pending": "casque : connexion perdue",
		"instance_exiting": "casque : OpenXR ferme le jeu",
	}
	for sig in watch:
		if xr.has_signal(sig):
			xr.connect(sig, _on_xr_event.bind(sig, watch[sig]))
	var recentrage := preload("res://scripts/recentrage.gd").new()
	add_child(recentrage)
	recentrage.suivre(xr, recenter)


func _on_xr_event(sig: String, text: String) -> void:
	var perf := get_node_or_null("/root/PerfTest")
	if perf != null and perf.has_method("note"):
		perf.note(text)
	if sig != "session_focussed" and not get_tree().paused:
		pause()


## Pause (Échap / bouton Start) : le jeu se fige et le menu pause s'ouvre.
func pause() -> void:
	if state != "play" and state != "race":
		return
	get_tree().paused = true
	_beam_sound.stream_paused = true
	if race is Sonara:
		audio.figer(true)
	menus.open("pause")


func resume() -> void:
	get_tree().paused = false
	_beam_sound.stream_paused = false
	audio.figer(false)
	menus.close()


func abandon() -> void:
	resume()
	if state == "race":
		if race is Sonara:
			open_sonara_select()
		elif race is Karts:
			open_kart_select()
		else:
			open_race_select()
		return
	_game_over()


# ------------------------------------------------------------------ vagues
func _sector_of(w: int) -> int:
	return first_sector + int((maxi(w, 1) - 1) / 6)


func _next_wave() -> void:
	wave += 1
	difficulty = (1.0 + floor((wave - 1) / 6.0) * 0.6) * Menus.DIFF_ENEMY[menus.difficulty]
	_spawn_queue.clear()
	_wave_clock = 0.0
	var kind := wave % 6
	var t := 1.5
	var sec := _sector_of(wave)
	if SpaceEnv.env_index(sec) != env.sector:
		if _use_wormhole():
			# Trou de ver : la vague commencera à la sortie du tunnel.
			wave -= 1
			_start_wormhole(sec)
			return
		_warp_to(sec)
		t += 3.0
	# Chaque secteur a sa spécialité : astéroïdes dans la ceinture, intercepteurs près de la géante rouge.
	if kind != 0 and sec % 4 == 1:
		for i in 6:
			_queue(t + 1.0 + i * 0.9, "asteroid", _rand_xy(), 3, randf() * 6.0)
	if kind != 0 and sec % 4 == 2:
		for i in 3:
			_queue(t + 2.0 + i * 1.6, "interceptor", _rand_xy(), 2, randf() * 6.0)
	if kind != 0 and SpaceEnv.env_index(sec) >= SpaceEnv.FIRST_WORLD:
		# Élysion et Luméria : des sauteurs (ou des carpes enchantées) jaillissent de l'eau à chaque vague.
		for i in 4:
			_queue(t + 1.5 + i * 1.7, "sauteur", Vector2(randf_range(-8.0, 8.0), 2.0), 0, 0.0)
	if kind != 0 and sec == LAST_SECTOR:
		# Le Noyau : tout le monde s'y met.
		for i in 3:
			_queue(t + 2.5 + i * 1.4, "kamikaze", _rand_xy(), 0, randf() * 6.0)
		for i in 2:
			_queue(t + 5.0 + i * 2.0, "interceptor", _rand_xy(), 2, randf() * 6.0)
	match kind:
		1:
			for i in 8:
				_queue(t + i * 0.35, "drone", Vector2(lerpf(-8, 8, i / 7.0), 2.0 - abs(i - 3.5) * 0.8), 0, i * 0.4)
			if sec >= 1:
				for i in 3:
					_queue(t + 4.0 + i * 0.8, "kamikaze", _rand_xy(), 0, randf() * 6.0)
		2:
			for i in 10:
				var side := -6.0 if i % 2 == 0 else 6.0
				_queue(t + i * 0.45, "drone", Vector2(side, randf_range(-2, 3)), 1, 0.0)
			for i in 3:
				_queue(t + 1.0 + i * 1.3, "asteroid", _rand_xy(), 3, randf() * 6.0)
			for i in 4:
				_queue(t + 3.0 + i * 1.1, "kamikaze", _rand_xy(), 0, randf() * 6.0)
		3:
			# Milieu de secteur : le Gardien, escorté.
			_queue(t + 0.5, "miniboss", Vector2(0, 3.0), 2, 0.0)
			for i in 6:
				_queue(t + 2.0 + i * 0.7, "drone", _rand_xy(), 0, randf() * 6.0)
			for i in 2:
				_queue(t + 8.0 + i * 3.0, "interceptor", _rand_xy(), 2, randf() * 6.0)
		4:
			# Course dans la tranchée : obstacles, canons muraux, quelques drones.
			_start_trench(sec)
			for i in 10:
				_queue(t + 3.0 + i * 1.9, "drone", _rand_xy(), 0, randf() * 6.0)
			for i in 2:
				_queue(t + 6.0 + i * 7.0, "minelayer", Vector2(-5.0 + i * 10.0, 3.5), 3, i * 3.0)
		5:
			for i in 2:
				_queue(t + 1.5 + i * 0.5, "turret", Vector2(-6.0 + i * 12.0, -2.0), 3, i * 3.0)
			_queue(t, "cruiser", Vector2(0, 2.5), 3, 0.0)
			for i in 6:
				_queue(t + 2.0 + i * 0.6, "drone", _rand_xy(), 0, randf() * 6.0)
			for i in 3:
				_queue(t + 5.0 + i * 1.5, "interceptor", _rand_xy(), 2, randf() * 6.0)
		0:
			_queue(t + 1.0, "boss", Vector2(0, 4.5), 3, 0.0)
	# Les apparitions sont ajoutées dans le désordre : on les remet dans l'ordre du temps.
	_spawn_queue.sort_custom(func(x, y): return x[0] < y[0])
	var style := SpaceEnv.style_of(sec)
	var fairy := style == "feerie"
	var city := style == "affiche"
	if city:
		env.city_boss(kind == 0)
		audio.music("affiche_boss" if kind == 0 else ("affiche" if SpaceEnv.env_index(sec) == SpaceEnv.FIRST_CITY else "affiche_nuit"))
	elif fairy:
		audio.music("feerie_boss" if kind == 0 else "feerie")
	else:
		audio.music("boss" if kind == 0 else "combat")
	if kind == 0:
		audio.play_ui("boss_alarm", -3.0)
	else:
		audio.play_ui("wave_start", -8.0)
	var title := "VAGUE %d" % wave
	var sub := ("ALERTE : %s !" % Enemy.BOSSES[_boss_variant(sec)]["name"]) if kind == 0 else ""
	if kind == 0 and sec == LAST_SECTOR:
		title = "BOSS FINAL"
		sub = "L'OMÉGA SE RÉVEILLE"
	if kind == 3:
		sub = "LE GRAND HIBOU EST ENSORCELÉ" if fairy else "ALERTE : LE GARDIEN APPROCHE"
	if kind == 4:
		title = "TUNNEL DE RONCES !" if fairy else "TRANCHÉE !"
		sub = "Passe dessus, dessous, ou par les ouvertures"
	if city:
		match kind:
			0: sub = "LE COLOSSE ZÉNITH SE RÉVEILLE"
			3: sub = "LA GRANDE RADIO CAPTE TON SIGNAL"
			4: title = "ENTRE LES DEUX EXPRESS !"
	if t > 4.0:
		return
	hud.message(title, sub, 2.2)


## Saut hyperespace vers un nouveau secteur : la poussière s'étire, flash, nouveau décor.
func _warp_to(sec: int) -> void:
	var info: Dictionary = SpaceEnv.SECTORS[SpaceEnv.env_index(sec)]
	shown_sector = sec + 1
	hud.message("SECTEUR %d" % (sec + 1), info["name"], 3.5)
	audio.play_ui("wave_start", -2.0, 0.7)
	var tw := create_tween()
	tw.tween_method(env.set_warp, 0.0, 1.0, 1.2).set_ease(Tween.EASE_IN)
	rumble(0.35, 2.5)
	tw.tween_callback(func():
		hud.flash(0.9, Color(0.8, 0.9, 1.0))
		env.apply_sector(sec))
	tw.tween_method(env.set_warp, 1.0, 0.0, 1.4).set_ease(Tween.EASE_OUT)


## Le boss d'un secteur : un par secteur de l'espace, puis le Kraken, le Dragon-Lune et le Colosse.
func _boss_variant(sec: int) -> int:
	match SpaceEnv.style_of(sec):
		"affiche": return Enemy.COLOSSE
		"feerie": return Enemy.DRAGON
		"world": return Enemy.KRAKEN
	return sec % 4


func _in_world() -> bool:
	return env.is_world()


func _queue(time: float, kind: String, xy: Vector2, pattern: int, phase: float) -> void:
	_spawn_queue.append([time, kind, xy, pattern, phase])


func _rand_xy() -> Vector2:
	return Vector2(randf_range(-8.5, 8.5), randf_range(-4.0, 4.5))


func _update_waves(delta: float) -> void:
	_wave_clock += delta
	while not _spawn_queue.is_empty() and _spawn_queue[0][0] <= _wave_clock:
		var s: Array = _spawn_queue.pop_front()
		_spawn_enemy(s[1], Vector3(s[2].x, s[2].y, SPAWN_Z), s[3], s[4])
	if _trench != null:
		if not _trench.finished:
			return
		_trench.queue_free()
		_trench = null
	if _spawn_queue.is_empty() and enemies.is_empty():
		_idle += delta
	else:
		_idle = 0.0
	if _spawn_queue.is_empty() and enemies.is_empty() and _wave_clock > 3.0:
		# Après un boss : on laisse le temps de ramasser les cristaux, puis boutique.
		if wave % 6 == 0 and _shop_wave != wave:
			if _idle > 6.0 or (_idle > 2.5 and not _has_gems()):
				open_shop()
			return
		_next_wave()


func _spawn_enemy(kind: String, pos: Vector3, pattern: int, phase: float) -> void:
	var e := Enemy.new()
	e.player_ref = player
	if _in_world():
		# Élysion : les créatures de la planète remplacent une partie des drones et les astéroïdes.
		if kind == "drone" and randf() < 0.5 and not env.is_fairy():
			kind = "raie"
		elif kind == "asteroid" and not env.is_city():
			kind = "sauteur"
		if kind == "sauteur":
			pos.y = randf_range(-1.0, 4.0)
	e.setup(kind, pos, pattern, phase, difficulty, _boss_variant(_sector_of(wave)))
	e.fire_requested.connect(_on_enemy_fire)
	actors.add_child(e)
	enemies.append(e)
	if kind == "boss" and _capture_boss_hp > 0.0:
		e.hp = e.max_hp * _capture_boss_hp
	if kind == "boss" or kind == "miniboss":
		boss = e
		hud.boss_bar.visible = true


# ------------------------------------------------------------------ tirs
func _player_fire() -> void:
	_volley += 1
	var lv := weapon_level
	var col := Color(0.35, 0.85, 1.0)
	for x in [-0.35, 0.35]:
		_add_shot(player.muzzle(x), Vector3(0, 0, -150), 1.0, col)
	if lv >= 2:
		for x in [-2.15, 2.15]:
			_add_shot(player.muzzle(x) + Vector3(0, 0, 1.6), Vector3(0, 0, -150), 1.0, Color(0.5, 1.0, 0.7))
	if lv >= 3:
		for a in [-0.12, 0.12]:
			_add_shot(player.muzzle(0), Vector3(sin(a), 0, -cos(a)) * 140.0, 1.0, Color(1.0, 0.5, 0.9))
	if lv >= 4 and _volley % 3 == 0:
		for x in [-1.2, 1.2]:
			var m := Projectile.make_missile(player.cockpit)
			m.velocity = Vector3(x * 6.0, 0.4 if player.cockpit else 3.0, -55.0)
			m.damage = 3.0
			m.homing_target = _nearest_enemy()
			m.life = 4.0
			m.position = player.muzzle(x) + (Vector3(0, -0.2, -2.0) if player.cockpit else Vector3(0, 0, 1.5))
			m.prev_position = m.position
			actors.add_child(m)
			shots.append(m)
		audio.play_at("missile", player.global_position, -8.0)
	if lv >= 5:
		for a in [-0.3, 0.3]:
			_add_shot(player.muzzle(0), Vector3(sin(a), 0.05, -cos(a)) * 130.0, 1.0, Color(1.0, 0.8, 0.3))
	var opt_off := Vector3(0, -0.3, -4.0) if player.cockpit else Vector3(0, 0, -0.8)
	for o in options:
		_add_shot(o.position + opt_off, Vector3(0, 0, -150), 0.8, Color(1.0, 0.75, 0.3))
	var muzzle := player.muzzle(0)
	audio.play_at("laser", muzzle, -10.0, 1.0 + lv * 0.02)
	if lv >= 2 and _volley % 2 == 0:
		audio.play_at("laser_heavy", muzzle, -12.0)
	if lv >= 3 and _volley % 3 == 1:
		audio.play_at("laser_spread", muzzle, -13.0)


func _add_shot(pos: Vector3, vel: Vector3, dmg: float, col: Color) -> void:
	vel = _aim * vel
	var p := Projectile.make_laser(col)
	p.velocity = vel
	p.damage = dmg
	p.life = 1.8
	p.position = pos
	p.prev_position = pos
	if player.cockpit:
		# Vus de l'intérieur, les tirs partent sous le nez : plus fins pour ne pas éblouir.
		p.scale = Vector3(0.55, 0.55, 1.0)
	actors.add_child(p)
	p.look_at(pos + vel, Vector3.UP)
	shots.append(p)


func _nearest_enemy() -> Enemy:
	var best: Enemy = null
	var bd := INF
	for e in enemies:
		if e.position.z > player.position.z - 5.0:
			continue
		var d := Vector2(e.position.x - player.position.x, e.position.y - player.position.y).length() + absf(e.position.z) * 0.05
		if d < bd:
			bd = d
			best = e
	return best


func _on_enemy_fire(e: Enemy, kind: String) -> void:
	if state != "play":
		return
	var target := player.global_position
	match kind:
		"interceptor":
			_enemy_orb(e.global_position, (target - e.global_position).normalized() * 34.0, Color(1.0, 0.3, 0.9))
		"cruiser":
			for a in [-0.08, 0.0, 0.08]:
				var dir := (target - e.global_position).normalized().rotated(Vector3.UP, a)
				_enemy_orb(e.global_position + Vector3(0, 0, 3), dir * 30.0, Color(1.0, 0.55, 0.15))
		"turret":
			# Rafale de 3 tirs rapides visés.
			for k in 3:
				get_tree().create_timer(0.12 * k).timeout.connect(func():
					if is_instance_valid(e) and enemies.has(e) and state == "play":
						var from := e.global_position + Vector3(0, 0.5, 2.0)
						_enemy_orb(from, (player.global_position - from).normalized() * 42.0, Color(0.4, 0.7, 1.0), 0.35))
		"minelayer":
			_spawn_enemy("mine", e.position + Vector3(0, -1.0, 2.0), 0, randf() * 6.0)
			audio.play_at("missile", e.global_position, -10.0, 0.6)
			return
		"mine":
			# La mine éclate en couronne dans le plan du joueur.
			for i in 10:
				var ang := TAU * i / 10.0 + randf() * 0.3
				_enemy_orb(e.global_position, Vector3(cos(ang), sin(ang), 0.05) * 13.0, Color(1.0, 0.3, 0.15), 0.4)
			_kill_enemy(e, false)
		"miniboss":
			_guardian_fire(e, target)
		"omega_stage":
			if e.variant == Enemy.COLOSSE:
				_colosse_stage(e)
			else:
				_omega_stage(e)
			return
		"splash":
			_splash(Vector3(e.position.x, World.SEA_Y, e.position.z), 2.5 if e.kind == "boss" else 1.0)
			return
		"dive":
			_splash(Vector3(e.position.x, World.SEA_Y, e.position.z), 0.8)
			enemies.erase(e)
			e.queue_free()
			return
		"raie":
			for side in [-1.0, 1.0]:
				var from := e.global_position + Vector3(side * 1.5, 0, 1.0)
				_enemy_orb(from, (target - from).normalized() * 36.0, Color(0.3, 1.0, 0.85), 0.38)
		"sauteur":
			# Au sommet du saut : une gerbe d'eau lumineuse vers le joueur.
			for k in 3:
				var dir := (target - e.global_position).normalized().rotated(Vector3.UP, (k - 1) * 0.14)
				_enemy_orb(e.global_position, dir * 30.0, Color(1.0, 0.8, 0.3), 0.42)
		"boss":
			if e.variant == Enemy.FINAL:
				_omega_fire(e, target)
			elif e.variant == Enemy.COLOSSE:
				if not e.awake():
					return
				_colosse_fire(e, target)
			elif e.variant == Enemy.DRAGON:
				_dragon_fire(e, target)
			elif e.variant == Enemy.KRAKEN:
				_kraken_fire(e, target)
			elif e.variant == 1:
				_station_fire(e, target)
			elif e.variant == 2:
				_leviathan_fire(e, target)
			elif randi() % 2 == 0:
				for i in 14:
					var ang := TAU * i / 14.0 + e.age
					var dir := Vector3(cos(ang) * 0.32, sin(ang) * 0.2, 1.0).normalized()
					_enemy_orb(e.global_position + Vector3(0, 0, 6), dir * 30.0, Color(1.0, 0.25, 0.2), 0.55)
			else:
				for k in 3:
					var dir := (target - e.global_position).normalized().rotated(Vector3.UP, (k - 1) * 0.06)
					_enemy_orb(e.global_position + Vector3(0, -1, 6), dir * 38.0, Color(1.0, 0.6, 0.1), 0.5)
	var heavy := kind == "boss" or kind == "miniboss"
	audio.play_at("boss_shot" if heavy else "enemy_shot", e.global_position, -2.0 if heavy else -6.0, 1.0, 0.05)


## Gardien (mini-boss) : alterne un éventail magenta et des rafales des deux nacelles.
func _guardian_fire(e: Enemy, target: Vector3) -> void:
	if int(e.age / 3.0) % 2 == 0:
		for k in 5:
			var dir := (target - e.global_position).normalized().rotated(Vector3.UP, (k - 2) * 0.09)
			_enemy_orb(e.global_position + Vector3(0, -0.5, 4), dir * 30.0, Color(1.0, 0.25, 0.7), 0.5)
	else:
		for side in [-1.0, 1.0]:
			var from := e.global_position + Vector3(9.0 * side, 0, 5.0)
			var dir := (target - from).normalized()
			for k in 2:
				_enemy_orb(from + dir * k * 2.2, dir * 40.0, Color(0.4, 0.8, 1.0), 0.4)


## Station anneau : spirale qui tourne, et de temps en temps une salve visée.
func _station_fire(e: Enemy, target: Vector3) -> void:
	for i in 6:
		var ang := TAU * i / 6.0 + e.age * 1.7
		var dir := Vector3(cos(ang) * 0.3, sin(ang) * 0.22, 1.0).normalized()
		_enemy_orb(e.global_position + Vector3(cos(ang) * 6.0, sin(ang) * 6.0, 2), dir * 28.0, Color(0.3, 1.0, 0.5), 0.5)
	if randi() % 3 == 0:
		for k in 5:
			var dir := (target - e.global_position).normalized().rotated(Vector3.UP, (k - 2) * 0.05)
			_enemy_orb(e.global_position + Vector3(0, 0, 3), dir * 40.0, Color(1.0, 0.85, 0.2), 0.45)


## Léviathan : éventail large, tirs des deux canons d'ailes, ou couronne de plasma.
func _leviathan_fire(e: Enemy, target: Vector3) -> void:
	match randi() % 3:
		0:
			for k in 9:
				var dir := (target - e.global_position).normalized().rotated(Vector3.UP, (k - 4) * 0.07)
				_enemy_orb(e.global_position + Vector3(0, -1, 6), dir * 32.0, Color(1.0, 0.5, 0.1), 0.5)
		1:
			for side in [-1.0, 1.0]:
				var from := e.global_position + Vector3(6.5 * side, -0.5, 4)
				for k in 3:
					var dir := (target - from).normalized()
					_enemy_orb(from + dir * k * 2.5, dir * 44.0, Color(1.0, 0.25, 0.1), 0.45)
		_:
			for i in 18:
				var ang := TAU * i / 18.0
				var dir := Vector3(cos(ang) * 0.4, sin(ang) * 0.25, 1.0).normalized()
				_enemy_orb(e.global_position + Vector3(0, 0, 5), dir * 26.0, Color(1.0, 0.8, 0.3), 0.55)


## Oméga, boss final. Phase 1 : spirales et salves visées. Phase 2 : les griffes tirent aussi
## et appellent des kamikazes. Phase 3 : murs de plasma avec une seule ouverture.
func _omega_fire(e: Enemy, target: Vector3) -> void:
	_omega_volley += 1
	var v := _omega_volley
	var front := e.global_position + Vector3(0, 0, 5)
	var violet := Color(0.75, 0.35, 1.0)
	if v % 2 == 0:
		var n := 10 + e.stage * 2
		for i in n:
			var ang := TAU * i / n + e.age * (0.9 + 0.4 * e.stage)
			var dir := Vector3(cos(ang) * 0.34, sin(ang) * 0.22, 1.0).normalized()
			_enemy_orb(front, dir * (26.0 + e.stage * 2.0), violet, 0.5)
	else:
		for k in 5:
			var dir := (target - front).normalized().rotated(Vector3.UP, (k - 2) * 0.06)
			_enemy_orb(front, dir * 38.0, Color(1.0, 0.35, 0.75), 0.45)
	if e.stage >= 2 and v % 3 == 0:
		for tip in e.tips():
			var dir := (target - tip).normalized()
			_enemy_orb(tip, dir * 40.0, Color(1.0, 0.25, 0.45), 0.42)
	if e.stage >= 2 and v % 14 == 0:
		for i in 2:
			_spawn_enemy("kamikaze", e.position + Vector3(-8.0 + i * 16.0, 2.0, 4.0), 0, randf() * 6.0)
	if e.stage >= 3 and v % 5 == 0:
		# Mur de plasma : une ligne d'orbes avec un trou, à passer au bon endroit.
		var gap := clampf(target.x + randf_range(-5.0, 5.0), -9.0, 9.0)
		var y := clampf(target.y + randf_range(-1.0, 1.0), -4.0, 4.0)
		var x := -12.0
		while x <= 12.0:
			if absf(x - gap) > 2.2:
				var from := Vector3(x, y, e.global_position.z + 6.0)
				_enemy_orb(from, Vector3(0, 0, 30.0), Color(1.0, 0.3, 0.2), 0.55)
			x += 1.6


## Kraken : jet d'encre en éventail, tirs des bouts de tentacules, et geysers qui montent
## de la mer sous le vaisseau (plus souvent quand il est blessé).
func _kraken_fire(e: Enemy, target: Vector3) -> void:
	if e.age < 5.0:
		return
	_omega_volley += 1
	var v := _omega_volley
	var hurt := e.hp < e.max_hp * 0.5
	var mouth := e.global_position + Vector3(0, 1.0, 6.0)
	if v % 3 == 0:
		for k in 11:
			var dir := (target - mouth).normalized().rotated(Vector3.UP, (k - 5) * 0.08)
			dir = dir.rotated(Vector3.RIGHT, sin(k * 1.3) * 0.05)
			_enemy_orb(mouth, dir * 30.0, Color(0.55, 0.2, 0.85), 0.5)
	elif v % 3 == 1:
		for tip in e.tips():
			if randf() < 0.6:
				_enemy_orb(tip, (target - tip).normalized() * 38.0, Color(0.2, 1.0, 0.8), 0.42)
	else:
		var n := 3 if hurt else 2
		for k in n:
			var from := Vector3(target.x + randf_range(-6.0, 6.0), World.SEA_Y, target.z - randf_range(25.0, 40.0))
			_splash(from, 0.7)
			var to := target + Vector3(randf_range(-1.5, 1.5), randf_range(-1.0, 1.0), 0)
			_enemy_orb(from, (to - from).normalized() * 26.0, Color(0.5, 0.85, 1.0), 0.5)
	if hurt and v % 7 == 0:
		for i in 2:
			_spawn_enemy("sauteur", Vector3(-6.0 + i * 12.0, 2.0, SPAWN_Z * 0.6), 0, 0.0)


## Dragon-Lune : arc-en-ciel d'étoiles, fleur qui s'ouvre, étoiles lancées par les anneaux du corps ;
## blessé, il appelle des lucioles.
func _dragon_fire(e: Enemy, target: Vector3) -> void:
	_omega_volley += 1
	var v := _omega_volley
	var hurt := e.hp < e.max_hp * 0.5
	var mouth := e.global_position + Vector3(0, -0.5, 6.0)
	match v % 4:
		0, 2:
			for k in 7:
				var dir := (target - mouth).normalized().rotated(Vector3.UP, (k - 3) * 0.085)
				_enemy_orb(mouth, dir * 31.0, Color.from_hsv(k / 7.0, 0.65, 1.0), 0.5)
		1:
			var n := 15 if hurt else 11
			for i in n:
				var ang := TAU * i / n + e.age * 0.7
				var r := 0.2 + 0.12 * cos(ang * 5.0)
				_enemy_orb(mouth, Vector3(cos(ang) * r, sin(ang) * r, 1.0).normalized() * 27.0, Color(1.0, 0.5, 0.75), 0.5)
		3:
			for tip in e.tips():
				_enemy_orb(tip, (target - tip).normalized() * 36.0, Color(1.0, 0.85, 0.35), 0.45)
	if hurt and v % 12 == 0:
		for i in 2:
			_spawn_enemy("kamikaze", e.position + Vector3(-7.0 + i * 14.0, 1.0, 4.0), 0, randf() * 6.0)


## Colosse Zénith. Phase 1 : éventails de treize tirs avec une ouverture qui se déplace. Phase 2 : les doigts
## tirent deux rangées croisées. Phase 3 : cinq files qui tournent lentement comme les rayons du ciel.
func _colosse_fire(e: Enemy, target: Vector3) -> void:
	_omega_volley += 1
	var v := _omega_volley
	var tips := e.tips()
	var ivoire := Color(1.0, 0.95, 0.85)
	if e.stage >= 3:
		var c := e.global_position + Vector3(0, 6.0, 4.0)
		for i in 5:
			var ang := TAU * i / 5.0 + v * 0.16
			# Chaque file s'étale du centre au bord, autour d'un point entre le milieu et le joueur ; une volée sur deux est décalée, donc aucune place n'est sûre.
			for k in 3:
				var r := 1.0 + 3.5 * k + 1.75 * (v % 2)
				var vers := (Vector3(target.x * 0.6 + cos(ang) * r, target.y * 0.6 + sin(ang) * r * 0.7, target.z) - c).normalized()
				_enemy_orb(c, vers * 27.0, ivoire, 0.5)
		if v % 4 == 0:
			_enemy_orb(c, (target - c).normalized() * 36.0, ivoire, 0.5)
		return
	if e.stage == 2 and v % 2 == 0:
		for k in 8:
			# Main gauche : une rangée horizontale ; main droite : une colonne. Elles se croisent sur le joueur.
			var q := (fmod(k, 4) - 1.5) * 2.6
			var to := target + (Vector3(q, 0, 0) if k < 4 else Vector3(0, q, 0))
			_enemy_orb(tips[k], (to - tips[k]).normalized() * 34.0, ivoire, 0.45)
		return
	# Trop serré pour passer entre deux tirs : il faut suivre l'ouverture, ou monter et descendre.
	var trou := 6.0 + 4.5 * sin(v * 0.35)
	for k in 13:
		if absf(k - trou) < 1.3:
			continue
		var a := PI * (k + 0.5) / 13.0
		var to := Vector3(12.0 - 2.0 * k, target.y - 0.5 + sin(a) * 0.8, target.z)
		_enemy_orb(tips[8 + k], (to - tips[8 + k]).normalized() * (27.0 + 2.0 * e.stage), ivoire, 0.5)


## Le Colosse change de phase : silence, puis son horloge s'ouvre ; à la dernière, le jour bascule.
func _colosse_stage(e: Enemy) -> void:
	for p in enemy_shots:
		if is_instance_valid(p):
			p.queue_free()
	enemy_shots.clear()
	var jour := SpaceEnv.env_index(_sector_of(wave)) == SpaceEnv.FIRST_CITY
	if e.stage == 2:
		hud.message("COLOSSE  -  PHASE 2", "Vise l'horloge : dégâts doublés !", 2.5)
	else:
		hud.message("MINUIT SONNE" if jour else "LE JOUR SE LÈVE", "Tourne avec les rayons !", 2.5)
		env.city_turn()
	audio.play_ui("boss_phase", 0.0)
	audio.duck(8.0, 1.5)
	_shake = 0.5
	rumble(0.8, 1.2)


## Gerbe d'eau à la surface de la mer d'Élysion.
func _splash(at: Vector3, size: float) -> void:
	if env.is_city():
		at.y = -13.5
	Fx.explosion(actors, at, size, Color(0.6, 1.4, 2.0))
	audio.play_at("whoosh", at, -4.0 + size * 2.0, 0.7)


## L'Oméga change de phase : il se protège, rugit, et le combat s'accélère.
func _omega_stage(e: Enemy) -> void:
	for p in enemy_shots:
		if is_instance_valid(p):
			p.queue_free()
	enemy_shots.clear()
	var subs := ["", "", "Ses griffes s'éveillent", "Furie : passe par les ouvertures !"]
	hud.message("OMÉGA  -  PHASE %d" % e.stage, subs[e.stage], 2.5)
	hud.flash(0.6, Color(0.8, 0.4, 1.0))
	audio.play_ui("boss_phase", 0.0)
	audio.duck(8.0, 1.5)
	_shake = 0.6
	rumble(0.8, 1.2)
	Fx.explosion(actors, e.global_position + Vector3(0, 0, 4), 4.0)
	if e.stage == 3:
		for i in 2:
			_spawn_enemy("interceptor", Vector3(-6.0 + i * 12.0, 3.0, SPAWN_Z), 2, randf() * 6.0)


func _enemy_orb(pos: Vector3, vel: Vector3, col: Color, size: float = 0.4) -> void:
	var p := Projectile.make_orb(col, size)
	p.from_player = false
	p.velocity = vel
	p.life = 6.0
	p.position = pos
	p.prev_position = pos
	actors.add_child(p)
	enemy_shots.append(p)


# ------------------------------------------------------------------ super tir
func _try_super() -> void:
	if state != "play" or super_charge < 100.0 or beam_time > 0.0:
		return
	super_charge = 0.0
	beam_time = 3.2
	beam.visible = true
	_shake = 0.6
	hud.flash(0.7, Color(0.6, 0.85, 1.0))
	_beam_sound.play()
	rumble(0.6, 3.0)
	if capture_dir != "":
		print("super tir")
	player.invulnerable = maxf(player.invulnerable, 0.01)


func _update_beam(delta: float) -> void:
	if beam_time <= 0.0:
		return
	beam_time -= delta
	beam.global_position = player.global_position
	var grow := clampf((3.2 - beam_time) * 6.0, 0.0, 1.0) * clampf(beam_time * 3.0, 0.0, 1.0)
	beam.scale = Vector3(grow * (1.0 + sin(Time.get_ticks_msec() * 0.04) * 0.08), grow * (1.0 + sin(Time.get_ticks_msec() * 0.04) * 0.08), 1.0)
	_shake = maxf(_shake, 0.25)
	_ring_timer -= delta
	if _ring_timer <= 0.0 and beam_time > 0.3:
		_ring_timer = 0.09
		_beam_ring()
	var pxy := Vector2(player.position.x, player.position.y)
	for e in enemies.duplicate():
		if e.position.z > player.position.z:
			continue
		if Vector2(e.position.x, e.position.y).distance_to(pxy) < 3.0 + e.radius * 0.8:
			if e.hit(160.0 * delta if e.kind in ["boss", "miniboss"] else 200.0 * delta):
				_kill_enemy(e)
			elif randf() < 0.3:
				Fx.sparks(actors, e.global_position + Vector3(randf_range(-1, 1), randf_range(-1, 1), 1.0), Color(1, 2.5, 4))
	for s in enemy_shots.duplicate():
		if Vector2(s.position.x, s.position.y).distance_to(pxy) < 3.0 and s.position.z < player.position.z:
			enemy_shots.erase(s)
			s.queue_free()
	if beam_time <= 0.0:
		beam.visible = false
		_beam_sound.stop()


## Anneau d'énergie qui file le long du rayon en s'élargissant.
func _beam_ring() -> void:
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 2.4
	tm.outer_radius = 2.6
	tm.rings = 32
	tm.ring_segments = 8
	ring.mesh = tm
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.albedo_color = Color(0.45, 0.9, 1.8, 1.0)
	ring.material_override = mat
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring.rotation.x = PI / 2.0
	ring.position = player.position + Vector3(0, 0, -12.0)
	ring.scale = Vector3.ONE * 0.7
	actors.add_child(ring)
	var tw := ring.create_tween().set_parallel(true)
	tw.tween_property(ring, "position:z", ring.position.z - 110.0, 0.9)
	tw.tween_property(ring, "scale", Vector3.ONE * 2.4, 0.9)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.9).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(ring.queue_free)
	Fx.sparks(actors, player.position + Vector3(randf_range(-2, 2), randf_range(-2, 2), -6.0), Color(1.5, 3.0, 4.5))


# ------------------------------------------------------------------ collisions
func _collisions() -> void:
	for p in shots.duplicate():
		for e in enemies:
			if p.segment_distance(e.global_position) < e.radius + p.radius:
				Fx.sparks(actors, p.global_position)
				audio.play_at("impact", p.global_position, -14.0, randf_range(0.9, 1.3), 0.03)
				if e.hit(p.damage * (2.0 if e.weak_spot(p.global_position) else 1.0)):
					_kill_enemy(e)
				shots.erase(p)
				p.queue_free()
				break

	var pr := player.global_position
	for s in enemy_shots.duplicate():
		if s.segment_distance(pr) < player.radius + s.radius:
			enemy_shots.erase(s)
			s.queue_free()
			_damage_player(18.0)

	for e in enemies.duplicate():
		if e.global_position.distance_to(pr) < e.radius + 0.8:
			_damage_player(40.0)
			if e.kind != "boss" and e.kind != "miniboss":
				_kill_enemy(e, false)
		elif e.position.z > 25.0:
			enemies.erase(e)
			e.queue_free()

	for u in powerups.duplicate():
		var d: float = u.global_position.distance_to(pr)
		if u.kind == "C" and u.age > 0.45:
			# Les cristaux filent tout seuls vers le vaisseau.
			u.position = u.position.move_toward(pr, (30.0 + u.age * 40.0) * get_process_delta_time())
		elif d < 6.0 and absf(u.position.z - pr.z) < 8.0:
			u.position = u.position.move_toward(pr, 0.6)
		if d < u.radius + player.radius:
			_collect(u)


## Retire des listes les objets déjà détruits (tirs arrivés en fin de vie, bonus partis).
func _prune() -> void:
	var keep: Array[Projectile] = []
	for p in shots:
		if is_instance_valid(p) and not p.is_queued_for_deletion():
			keep.append(p)
	shots = keep
	var keep_e: Array[Projectile] = []
	for p in enemy_shots:
		if is_instance_valid(p) and not p.is_queued_for_deletion():
			keep_e.append(p)
	enemy_shots = keep_e
	var keep_u: Array[PowerUp] = []
	for u in powerups:
		if is_instance_valid(u) and not u.is_queued_for_deletion():
			keep_u.append(u)
	powerups = keep_u


func _kill_enemy(e: Enemy, give_points: bool = true) -> void:
	if not enemies.has(e):
		return
	enemies.erase(e)
	# Son modèle va lui être retiré (eclater, endormir) : il ne doit plus l'animer, même dans cette image.
	e.set_process(false)
	var big := e.kind in ["cruiser", "boss", "miniboss"]
	if e.city:
		if e.kind == "boss":
			env.city_boss(false)
			Affiche.endormir(actors, e._model)
		else:
			Affiche.eclater(actors, e._model, 1.6 if big else 0.7)
	Fx.explosion(actors, e.global_position, e.radius * (0.8 if big else 0.7))
	if big:
		for i in (10 if e.kind == "boss" else (6 if e.kind == "miniboss" else 4)):
			var off := Vector3(randf_range(-1, 1), randf_range(-0.5, 0.5), randf_range(-1, 1)) * e.radius
			get_tree().create_timer(0.12 * i).timeout.connect(func(): Fx.explosion(actors, e.global_position + off, 1.4))
		audio.play_at("explosion_big", e.global_position, 4.0)
		rumble(0.9 if e.kind == "boss" else 0.5, 0.6 if e.kind == "boss" else 0.3)
		audio.duck(10.0 if e.kind == "boss" else 5.0, 2.0)
		_shake = 0.8 if e.kind == "boss" else 0.4
		hud.flash(0.5, Color(1.0, 0.8, 0.5))
	else:
		var boom := "explosion" if e.kind == "interceptor" else "explosion_small"
		audio.play_at(boom, e.global_position, 0.0, randf_range(0.85, 1.15))
		_shake = maxf(_shake, 0.12)
	if give_points:
		score += e.points
		super_charge = minf(100.0, super_charge + SUPER_GAIN[e.kind])
		var drop_chance := 0.12
		if e.kind == "cruiser":
			drop_chance = 1.0
		var drop: Array = CREDIT_DROP[e.kind]
		for i in drop[0]:
			if e.kind == "asteroid" and randf() < 0.5:
				continue
			var g := PowerUp.new()
			g.setup_gem(e.position + Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * minf(e.radius, 4.0), drop[1])
			actors.add_child(g)
			powerups.append(g)
		if randf() < drop_chance:
			var kinds := ["W", "W", "S", "N"]
			var u := PowerUp.new()
			u.setup(kinds[randi() % kinds.size()], e.position)
			actors.add_child(u)
			powerups.append(u)
	if e.kind == "boss" and e.variant == Enemy.FINAL and _sector_of(wave) == LAST_SECTOR:
		_victory(e)
	if e == boss:
		boss = null
		hud.boss_bar.visible = false
		var bname: String = "GARDIEN" if e.kind == "miniboss" else Enemy.BOSSES[e.variant]["name"]
		if e.fairy and e.kind == "miniboss":
			bname = FAIRY_NAMES["miniboss"]
		elif e.city and e.kind == "miniboss":
			bname = CITY_NAMES["miniboss"]
		var fin := "%s DÉLIVRÉ" if e.fairy else "%s DÉTRUIT"
		if e.city:
			fin = "%s ÉTEINTE" if e.kind == "miniboss" else "LE COLOSSE SE RENDORT"
		hud.message(fin % bname if fin.contains("%s") else fin, "+%d" % e.points, 3.0)
	if big:
		get_tree().create_timer(1.3).timeout.connect(e.queue_free)
		e.visible = false
		e.set_process(false)
	else:
		e.queue_free()


func _collect(u: PowerUp) -> void:
	powerups.erase(u)
	if u.kind == "C":
		credits += u.value
		audio.play_ui("coin", -12.0, randf_range(0.97, 1.05))
		u.queue_free()
		return
	match u.kind:
		"W":
			weapon_level = mini(MAX_WEAPON, weapon_level + 1)
			hud.message("", "ARME NIVEAU %d" % weapon_level, 1.2)
		"S":
			shield = max_shield
			hud.message("", "BOUCLIER RECHARGÉ", 1.2)
		"N":
			super_charge = minf(100.0, super_charge + 50.0)
			hud.message("", "SUPER TIR +50 %", 1.2)
	score += 500
	audio.play_ui({"W": "powerup_weapon", "S": "powerup_shield", "N": "powerup_super"}[u.kind], -4.0)
	Fx.sparks(actors, u.global_position, Color(2, 3, 4))
	u.queue_free()


func _damage_player(amount: float) -> void:
	if player.invulnerable > 0.0 or beam_time > 0.0 or state != "play" or capture_dir != "":
		return
	shield -= amount * Menus.DIFF_DAMAGE[menus.difficulty]
	player.shield_hit()
	rumble(0.8, 0.25)
	audio.play_at("hit", player.global_position, -2.0)
	_shake = maxf(_shake, 0.35)
	hud.flash(0.35, Color(1.0, 0.2, 0.1))
	if shield <= 0.0:
		lives -= 1
		Fx.explosion(actors, player.global_position, 1.6, Color(2, 2.5, 4))
		audio.play_at("player_death", player.global_position, 2.0)
		audio.duck(12.0, 2.5)
		_shake = 0.7
		if lives <= 0:
			_game_over()
			return
		shield = max_shield
		weapon_level = maxi(1, weapon_level - 1)
		player.invulnerable = 2.5
		player.position = Vector3(0, -1.0, 0)


# ------------------------------------------------------------------ entrées
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch or event is InputEventScreenDrag:
		_is_touch = true
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_M:
		hud.message("", "Musique : " + ("oui" if audio.toggle_music() else "non"), 1.2)
		return
	# Quand un menu est ouvert, c'est lui qui lit les touches (et les lignes se touchent au doigt).
	if menus.current == "" and state == "race":
		if event.is_action_pressed("pause"):
			pause()
		elif event.is_action_pressed("roll"):
			_race_roll()
		elif event.is_action_pressed("view"):
			toggle_view()
		elif event.is_action_pressed("special"):
			_race_item_request = true
		elif race is Karts and (event is InputEventScreenTouch or event is InputEventScreenDrag):
			_kart_doigt(event)
		elif event is InputEventScreenTouch:
			_touch_active = event.pressed
			_touch_target = event.position
		elif event is InputEventScreenDrag and _touch_active:
			_touch_target = event.position
		return
	if menus.current != "" or state != "play":
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			if event.position.x < get_viewport().get_visible_rect().size.x * 0.75:
				_touch_active = true
				_touch_target = Vector2(player.position.x, player.position.y)
		else:
			_touch_active = false
	elif event is InputEventScreenDrag and _touch_active:
		var vs := get_viewport().get_visible_rect().size
		var k := Player.BOUNDS.x * 2.0 / vs.x * 1.6
		_touch_target += Vector2(event.relative.x * k, -event.relative.y * k)
		_touch_target.x = clampf(_touch_target.x, -Player.BOUNDS.x, Player.BOUNDS.x)
		_touch_target.y = clampf(_touch_target.y, -Player.BOUNDS.y, Player.BOUNDS.y)
	elif event.is_action_pressed("pause"):
		pause()
	elif event.is_action_pressed("super"):
		_try_super()
	elif event.is_action_pressed("roll"):
		_try_roll()
	elif event.is_action_pressed("special"):
		_try_special()
	elif event.is_action_pressed("view"):
		toggle_view()


func start_from_menu() -> void:
	audio.play_ui("start", -4.0)
	if state == "over" or state == "title" or state == "ending":
		wave = 0
	_start_game()


func _input_vector() -> Vector2:
	var v := Input.get_vector("move_left", "move_right", "move_down", "move_up")
	if xr_active:
		# Stick gauche : haut / bas / côtés. Stick droit : côtés (la profondeur est dans _depth_input).
		if _xr_left != null and _xr_left.get_is_active():
			var s: Vector2 = _xr_left.get_vector2("primary")
			if s.length() > 0.15:
				v += s
		if _xr_right != null and _xr_right.get_is_active():
			var r: Vector2 = _xr_right.get_vector2("primary")
			if absf(r.x) > 0.2:
				v.x += r.x
	return v


## Avancer (+1) / reculer (-1) : T et G (ou Page haut / bas), stick droit de la manette,
## stick droit avant / arrière en VR.
func _depth_input() -> float:
	var d := Input.get_axis("backward", "forward")
	if xr_active and _xr_right != null and _xr_right.get_is_active():
		var r: Vector2 = _xr_right.get_vector2("primary")
		if absf(r.y) > 0.2:
			d += r.y
	return clampf(d, -1.0, 1.0)


func _xr_buttons() -> Vector2i:
	var fire := 0
	var sup := 0
	for c in [_xr_right, _xr_left]:
		if c != null and c.get_is_active():
			if c.get_float("trigger") > 0.5:
				fire = 1
			if c.get_float("grip") > 0.8 or (c == _xr_right and c.is_button_pressed("ax_button")):
				sup = 1
	return Vector2i(fire, sup)


## Bouton X de la manette gauche : tonneau.
func _xr_roll_pressed() -> bool:
	return _xr_left != null and _xr_left.get_is_active() and _xr_left.is_button_pressed("ax_button")


# ------------------------------------------------------------------ boucle
func _process(delta: float) -> void:
	_nettete_menu()
	if get_tree().paused:
		return
	env.playing = state == "play"
	if state == "transit":
		_update_wormhole(delta)
		_update_hud()
		_update_capture(delta)
		return
	if state == "race" and race != null:
		_update_race(delta)
		_update_dynamic_res(delta)
		_update_capture(delta)
		return
	if state != "play":
		# Prépare Luméria et Aéropolis un objet à la fois pendant les menus : aucun à-coup en y arrivant.
		if not Feerie.prepare_step():
			Affiche.prepare_step()
	_update_camera(delta)
	_update_dynamic_res(delta)
	if xr_active:
		_update_vr(delta)
	if state != "play":
		# Titre, fin de partie, boutique : le vaisseau flotte doucement.
		var bob := Vector3(0, -1.0 + sin(Time.get_ticks_msec() * 0.001) * 0.4, 0)
		player.position = player.position.lerp(bob, clampf(delta * 2.0, 0.0, 1.0))
		_update_options(delta)
		_update_hud()
		_update_capture(delta)
		return

	_prune()
	_update_waves(delta)

	var fire := Input.is_action_pressed("fire") or _is_touch
	if xr_active:
		var b := _xr_buttons()
		if b.x == 1:
			fire = true
		if b.y == 1:
			_try_super()
		var r := _xr_roll_pressed()
		if r and not _xr_roll_held:
			_try_roll()
		_xr_roll_held = r
		# Bouton Y de la manette gauche : arme spéciale.
		var sp := _xr_left != null and _xr_left.get_is_active() and _xr_left.is_button_pressed("by_button")
		if sp and not _xr_special_held:
			_try_special()
		_xr_special_held = sp
		# Bouton B de la manette droite : vue intérieure / extérieure.
		var v := _xr_right != null and _xr_right.get_is_active() and _xr_right.is_button_pressed("by_button")
		if v and not _xr_view_held:
			toggle_view()
		_xr_view_held = v

	if capture_dir != "":
		_autopilot(delta)
		fire = not _capture_nofire
	elif xr_active and menus.vr_hand and _hand_pilot(delta):
		pass
	elif _touch_active:
		player.move_to(_touch_target, delta)
	else:
		player.move(_input_vector(), delta, _depth_input())

	_fire_cooldown -= delta
	if fire and _fire_cooldown <= 0.0:
		_fire_cooldown = (0.09 if weapon_level >= 5 else 0.12) * (1.0 - 0.15 * fire_rate_lv)
		_player_fire()

	_update_options(delta)
	_update_beam(delta)
	specials.update(delta)
	_collisions()
	if _trench != null and _trench.check_hit(player.position, player.radius):
		_crash()
	var ready := super_charge >= 100.0
	if ready and not _super_was_ready:
		audio.play_ui("super_ready", -4.0)
	_super_was_ready = ready
	_engine.pitch_scale = 1.0 + player.velocity.length() * 0.025
	_update_hud()
	_update_capture(delta)


func _update_camera(delta: float) -> void:
	_shake = maxf(0.0, _shake - delta * 1.5)
	if camera == null:
		return
	var p := player.position
	var inside := menus.view_inside and state == "play"
	_set_cockpit(inside)
	if inside:
		# Vue cockpit sur écran : on est dans le vaisseau, on penche avec lui.
		var bank := clampf(-player.velocity.x * 0.03, -0.45, 0.45) + player.roll_angle
		camera.fov = 80.0
		camera.global_transform = Transform3D(Basis.from_euler(Vector3(clampf(player.velocity.y * 0.012, -0.2, 0.2), 0, bank)), p + Vector3(0, 0.3, 0.1))
		if _shake > 0.0 and menus.shake:
			var k := _shake * _shake
			camera.position += Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * k * 0.15
		return
	camera.fov = 68.0
	var target_pos := Vector3(p.x * 0.45, p.y * 0.45 + 5.5, 12.0 + p.z * 0.8)
	camera.position = camera.position.lerp(target_pos, clampf(delta * 5.0, 0.0, 1.0))
	var look := Vector3(p.x * 0.6, p.y * 0.5 - 0.5, -28.0 + p.z)
	camera.look_at(look, Vector3.UP)
	if state == "ending":
		# Fin : derrière le vaisseau vainqueur, tourné vers le trou noir du Noyau.
		_title_time += delta
		var to_hole := env.sun_dir
		var side := sin(_title_time * 0.15) * 3.0
		var cam_goal := player.position - to_hole * 12.0 + Vector3(side, 1.0, 0)
		camera.position = camera.position.lerp(cam_goal, clampf(delta * 1.2, 0.0, 1.0))
		camera.look_at(player.position + to_hole * 30.0 + Vector3(0, -5.0, 0), Vector3.UP)
	if state == "title":
		# Écran titre : la caméra tourne lentement autour du vaisseau.
		_title_time += delta
		# Vue de trois quarts avant, le vaisseau dans le haut de l'écran au-dessus du menu.
		var a := PI * 0.78 + sin(_title_time * 0.2) * 0.35
		camera.position = Vector3(sin(a) * 9.0, 1.5 + sin(_title_time * 0.4) * 0.6, cos(a) * 9.0)
		camera.look_at(player.position + Vector3(0, -3.2, 0), Vector3.UP)
	if _shake > 0.0 and menus.shake:
		var s := _shake * _shake
		camera.position += Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * s * 0.8
		camera.rotate_z(randf_range(-1, 1) * s * 0.03)


func _update_hud() -> void:
	if specials.current != "":
		var sp := Specials.info(specials.current)
		hud.update_special(sp["name"], specials.energy, sp["color"], specials.is_charged(), specials.active > 0.0)
	hud.update_stats(score, credits, lives, shown_sector, maxi(wave, 1), weapon_level, maxf(shield, 0.0), max_shield, super_charge)
	if boss != null and is_instance_valid(boss):
		hud.boss_bar.value = boss.hp / boss.max_hp * 100.0


# ------------------------------------------------------------------ mode capture
func _autopilot(delta: float) -> void:
	var target := _nearest_enemy()
	var goal := Vector2(sin(_capture_clock * 0.8) * 5.0, -1.5 + sin(_capture_clock * 1.3) * 1.5)
	if target != null:
		goal = goal.lerp(Vector2(target.position.x, target.position.y), 0.7)
	if _trench != null:
		goal = _trench.safe_point()
	player.move_to(goal, delta)
	player.move_depth_to(_capture_depth, delta)
	if _capture_warp_at >= 0.0 and _capture_clock >= _capture_warp_at:
		_capture_warp_at = -1.0
		_warp_to(env.sector + 1)
	if _capture_shop_at >= 0.0 and _capture_clock >= _capture_shop_at:
		_capture_shop_at = -1.0
		credits = 2750
		for e in enemies:
			e.queue_free()
		enemies.clear()
		_spawn_queue.clear()
		boss = null
		hud.boss_bar.visible = false
		open_shop()
		# Démonstration : on achète une option latérale puis le blindage, et on repart.
		get_tree().create_timer(1.0).timeout.connect(func(): menus.move(2); menus.activate(0))
		get_tree().create_timer(1.6).timeout.connect(func(): menus.move(1))
		get_tree().create_timer(2.2).timeout.connect(func(): menus.activate(0); menus.move(4); menus.activate(0))
	if _capture_worm_at >= 0.0 and _capture_clock >= _capture_worm_at:
		_capture_worm_at = -1.0
		for e in enemies:
			e.queue_free()
		enemies.clear()
		_spawn_queue.clear()
		_start_wormhole(env.sector + 1)
	if _capture_roll_at >= 0.0 and _capture_clock >= _capture_roll_at:
		_capture_roll_at = -1.0
		_try_roll()
	if _capture_super_at >= 0.0 and _capture_clock >= _capture_super_at:
		_capture_super_at = -1.0
		super_charge = 100.0
		_try_super()


func _update_capture(delta: float) -> void:
	if capture_dir == "":
		return
	_capture_clock += delta
	if _capture_special_at >= 0.0 and _capture_clock >= _capture_special_at and state == "play":
		_capture_special_at = -1.0
		specials.energy = 100.0
		_try_special()
	if _capture_victory_at >= 0.0 and _capture_clock >= _capture_victory_at and boss != null and state == "play":
		_capture_victory_at = -1.0
		_kill_enemy(boss)
	if _capture_idx < capture_times.size() and _capture_clock >= capture_times[_capture_idx]:
		_capture_idx += 1
		var img := get_viewport().get_texture().get_image()
		DirAccess.make_dir_recursive_absolute(capture_dir)
		var path := capture_dir.path_join("%s_%d.png" % [capture_prefix, _capture_idx])
		img.save_png(path)
		print("capture: ", path)
		if _capture_idx >= capture_times.size():
			get_tree().quit()


# ------------------------------------------------------------------ boutique
func _has_gems() -> bool:
	for u in powerups:
		if is_instance_valid(u) and u.kind == "C":
			return true
	return false


func open_shop() -> void:
	state = "shop"
	_shop_wave = wave
	beam.visible = false
	beam_time = 0.0
	_beam_sound.stop()
	for u in powerups:
		if is_instance_valid(u):
			u.queue_free()
	powerups.clear()
	for p in enemy_shots:
		if is_instance_valid(p):
			p.queue_free()
	enemy_shots.clear()
	audio.music("titre", 2.0)
	audio.play_ui("powerup", -4.0)
	menus.open("shop")


func close_shop() -> void:
	menus.close()
	state = "play"
	_fire_cooldown = 0.4
	_idle = 0.0
	audio.play_ui("start", -4.0)
	open_arsenal()


func _shop_level(id: String) -> Array:
	# [niveau actuel, maximum] pour chaque article
	match id:
		"arme": return [weapon_level, MAX_WEAPON]
		"cadence": return [fire_rate_lv, 2]
		"option": return [options.size(), 2]
		"blindage": return [armor_lv, 2]
		"vie": return [lives, 9]
	return [0, 1]


func _shop_price(item: Dictionary) -> int:
	var lv: Array = _shop_level(item["id"])
	match item["id"]:
		"arme": return item["price"] + 300 * (lv[0] - 1)
		"cadence", "option", "blindage": return item["price"] + item["price"] / 2 * lv[0]
	return item["price"]


func _shop_available(item: Dictionary) -> bool:
	var id: String = item["id"]
	match id:
		"reparation": return shield < max_shield
		"super": return super_charge < 100.0
		"sortir": return true
	var lv: Array = _shop_level(id)
	return lv[0] < lv[1]


func shop_rows() -> Array:
	var rows := []
	for item in SHOP:
		var id: String = item["id"]
		var avail := _shop_available(item)
		var price := _shop_price(item)
		var owned := ""
		if id in ["arme", "cadence", "option", "blindage"]:
			var lv: Array = _shop_level(id)
			owned = "%d / %d" % [lv[0], lv[1]]
		elif id == "vie":
			owned = "x%d" % lives
		elif id == "reparation":
			owned = "%d %%" % int(shield / max_shield * 100.0)
		var ptxt := "" if id == "sortir" else ("%d" % price if avail else "MAX")
		rows.append({"name": item["name"], "owned": owned, "price": ptxt, "ok": avail and (id == "sortir" or credits >= price)})
	return rows


func shop_desc(index: int) -> String:
	var item: Dictionary = SHOP[clampi(index, 0, SHOP.size() - 1)]
	if item["id"] == "sortir":
		return "Quitter la boutique et sauter vers le secteur %d." % (shown_sector + 1)
	return item["desc"]


func shop_buy(index: int) -> void:
	var item: Dictionary = SHOP[index]
	var id: String = item["id"]
	if id == "sortir":
		close_shop()
		return
	var price := _shop_price(item)
	if not _shop_available(item) or credits < price:
		audio.play_ui("deny", -6.0)
		menus.refresh()
		return
	credits -= price
	match id:
		"arme": weapon_level += 1
		"cadence": fire_rate_lv += 1
		"option": _add_option()
		"blindage":
			armor_lv += 1
			max_shield = 100.0 + 25.0 * armor_lv
			shield = minf(max_shield, shield + 25.0)
		"reparation": shield = max_shield
		"vie": lives += 1
		"super": super_charge = 100.0
	audio.play_ui("buy", -4.0)
	hud.flash(0.25, Color(1.0, 0.85, 0.4))
	menus.refresh()


# ------------------------------------------------------------------ options latérales
func _add_option() -> void:
	var o := Node3D.new()
	var core := MeshInstance3D.new()
	var cm := SphereMesh.new()
	cm.radius = 0.38
	cm.height = 0.76
	core.mesh = cm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.25, 0.2, 0.15)
	mat.metallic = 0.9
	mat.roughness = 0.2
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.6, 0.2)
	mat.emission_energy_multiplier = 2.0
	core.material_override = mat
	o.add_child(core)
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.55
	tm.outer_radius = 0.66
	ring.mesh = tm
	ring.material_override = Res.glow_mat(Color(1.0, 0.7, 0.3), 3.0)
	ring.name = "Anneau"
	o.add_child(ring)
	var side := -1.0 if options.size() == 0 else 1.0
	o.set_meta("side", side)
	o.position = player.position + Vector3(3.0 * side, -0.3, 0.6)
	actors.add_child(o)
	options.append(o)


func _update_options(delta: float) -> void:
	var t := Time.get_ticks_msec() * 0.001
	for o in options:
		var side: float = o.get_meta("side")
		var low := -0.9 if player.cockpit else -0.3
		var goal := player.position + Vector3(3.0 * side, low + sin(t * 2.0 + side) * 0.35, 0.6)
		o.position = o.position.lerp(goal, clampf(delta * 8.0, 0.0, 1.0))
		o.visible = player.visible
		var ring := o.get_node("Anneau") as Node3D
		ring.rotation.x += delta * 3.0
		ring.rotation.y += delta * 2.0


## Mode capture des menus : remplit un faux tableau de scores pour la photo.
func _capture_menus() -> void:
	if menus.scores.is_empty():
		var demo := [[48250, 3, 15], [36900, 2, 11], [22400, 2, 8], [15100, 1, 6], [9800, 1, 4]]
		for d in demo:
			menus.scores.append({"score": d[0], "sector": d[1], "wave": d[2], "date": "15/12"})
	show_title()
	match _capture_menu:
		"options":
			menus.open("options")
			menus.sel = 2
			menus.refresh()
		"scores":
			menus.last_rank = 2
			menus.open("scores")
		"over":
			state = "over"
			player.visible = false
			score = 22400
			menus.last_rank = 2
			menus.open("over")
		"pause":
			_start_game()
			menus.open("pause")
		"course":
			menus.race_records = {"orion": {"time": 98.42, "place": 1, "lap": 31.87}, "kepler": {"time": 121.6, "place": 2, "lap": 39.9},
				"tranchee": {"time": 104.3, "place": 4, "lap": 33.5}}
			open_race_select()
			menus.sel = 3
			menus.refresh()
		"sonara":
			open_sonara_select()
		"karts":
			kart_index = maxi(_capture_kart, 0)
			open_kart_select()
		"kart_fin", "kart_podium":
			menus.kart_coupe = KartPistes.coupe_de(maxi(_capture_kart, 0))
			start_grand_prix()
			for m in KartPistes.COUPES[menus.kart_coupe]["pistes"].size():
				kart_manches.append(range(Karts.PILOTES.size()))
			kart_manche = kart_manches.size() - 1
			race.phase = "finished"
			race.place = 1
			if _capture_menu == "kart_podium":
				podium_kart()
			else:
				menus.open("kart_fin")
		"titre":
			menus.sel = 1
			menus.refresh()
		"arsenal":
			_start_game()
			specials.current = "drones"
			open_arsenal()
			menus.sel = 1
			menus.refresh()


# ------------------------------------------------------------------ sensations
func _try_roll() -> void:
	if state != "play" or get_tree().paused:
		return
	var dir := _input_vector().x
	if absf(dir) < 0.2:
		dir = -1.0 if player.position.x > 0.0 else 1.0
	if player.barrel_roll(dir):
		audio.play_at("roll", player.global_position, -2.0)
		rumble(0.4, 0.5)


## Vibration des manettes VR (amplitude 0..1, durée en secondes).
func rumble(amp: float, dur: float) -> void:
	if not xr_active:
		return
	for c in [_xr_left, _xr_right]:
		if c != null and c.get_is_active():
			c.trigger_haptic_pulse(&"haptic", 0.0, amp, dur, 0.0)


## Mode Extrême : des rochers frôlent la tête à toute vitesse, avec un souffle qui passe.
func _update_debris(delta: float, head: Vector3, on: bool = true) -> void:
	for d in _debris.duplicate():
		if not on:
			_debris.erase(d)
			d.queue_free()
			continue
		var speed: float = d.get_meta("speed") * (1.0 + env.warp_amount * 4.0)
		d.position.z += speed * delta
		d.rotation += Vector3(1.3, 0.7, 0.4) * delta * 2.0
		if not d.get_meta("passed") and d.position.z > head.z - 6.0:
			d.set_meta("passed", true)
			audio.play_at("whoosh", d.position, 2.0, randf_range(0.85, 1.2))
			rumble(0.25, 0.12)
		if d.position.z > head.z + 40.0:
			_debris.erase(d)
			d.queue_free()
	if not on or state != "play":
		return
	_debris_timer -= delta * (1.0 + env.warp_amount * 3.0)
	if _debris_timer <= 0.0:
		_debris_timer = randf_range(0.5, 1.3)
		var rock: Node3D
		if Affiche.on:
			rock = Affiche.piece("losange", "objet")
		else:
			rock = Feerie.piece("graine") if Feerie.on else SpaceEnv.ASTEROID_SCENE.instantiate()
		var ang := randf() * TAU
		var dist := randf_range(1.6, 4.5)
		rock.position = head + Vector3(cos(ang) * dist, sin(ang) * dist * 0.8, -260.0)
		rock.scale = Vector3.ONE * randf_range(0.25, 0.9)
		rock.set_meta("speed", randf_range(110.0, 170.0))
		rock.set_meta("passed", false)
		actors.add_child(rock)
		_debris.append(rock)


# ------------------------------------------------------------------ trou de ver
## Le trou de ver remplace le saut hyperespace sur écran et en VR Extrême.
## En VR Confort on garde le saut en ligne droite (bien moins secouant).
func _use_wormhole() -> bool:
	return not (xr_active and menus.vr_mode == 0)


func _start_wormhole(sec: int) -> void:
	specials.stop()
	state = "transit"
	env.hide_city()
	_worm_sector = sec
	_touch_active = false
	beam.visible = false
	beam_time = 0.0
	_beam_sound.stop()
	for p in enemy_shots:
		if is_instance_valid(p):
			p.queue_free()
	enemy_shots.clear()
	for u in powerups:
		if is_instance_valid(u):
			u.queue_free()
	powerups.clear()
	_worm = Wormhole.new()
	add_child(_worm)
	_worm.global_position = player.global_position + Vector3(0, 0, -6.0)
	_worm.build(sec)
	if _sight != null:
		_sight.visible = false
	hud.flash(0.8, Color(0.7, 0.8, 1.0))
	if sec == SpaceEnv.FIRST_WORLD:
		hud.message("TROU NOIR", "Au-delà de l'horizon...", 3.0)
	else:
		hud.message("TROU DE VER", "Accroche-toi !", 2.5)
	audio.play_ui("wave_start", -2.0, 0.6)
	_beam_sound.pitch_scale = 0.6
	_beam_sound.play()
	audio.duck(6.0, 9.0)


func _update_wormhole(delta: float) -> void:
	var t := _worm.ride(delta)
	# Le vaisseau suit le tube ; on le fait onduler un peu pour la vie.
	var bob := Vector3(sin(_worm.distance * 0.05) * 0.6, sin(_worm.distance * 0.08) * 0.4, 0)
	player.global_transform = Transform3D(t.basis, t.origin + t.basis * bob)
	_update_options(delta)
	if xr_active:
		var eye := Vector3(0, _eye_h, 0)
		var inside := menus.vr_mode == 1 and menus.view_inside
		var head := t * (Vector3(0, 0.3, 0.1) if inside else Vector3(0, 1.3, 4.6))
		_set_cockpit(inside)
		_xr_origin.basis = t.basis
		_xr_origin.position = head - t.basis * eye
		_vignette.set_shader_parameter("intensity", 0.0)
		_worm_rumble -= delta
		if _worm_rumble <= 0.0:
			_worm_rumble = 0.25
			rumble(clampf(_worm.speed / 400.0, 0.1, 0.8), 0.3)
	elif camera != null:
		if menus.view_inside:
			_set_cockpit(true)
			camera.global_transform = Transform3D(t.basis, t * Vector3(0, 0.3, 0.1))
		else:
			var cam_pos := t * Vector3(0, 2.6, 9.0)
			camera.global_position = camera.global_position.lerp(cam_pos, clampf(delta * 8.0, 0.0, 1.0))
			camera.look_at(_worm.ahead(45.0), t.basis.y)
	_beam_sound.volume_db = -8.0 + _worm.speed * 0.01
	if _worm.done:
		_end_wormhole()


func _end_wormhole() -> void:
	_worm.queue_free()
	_worm = null
	_beam_sound.stop()
	_beam_sound.pitch_scale = 1.0
	_beam_sound.volume_db = -3.0
	player.transform = Transform3D(Basis(), Vector3(0, -1.0, 0))
	player.invulnerable = 1.5
	if camera != null:
		camera.position = Vector3(0, 5.5, 12.0)
	hud.flash(1.0, Color(1.0, 1.0, 1.0))
	env.apply_sector(_worm_sector)
	shown_sector = _worm_sector + 1
	var info: Dictionary = SpaceEnv.SECTORS[SpaceEnv.env_index(_worm_sector)]
	audio.play_at("explosion_big", player.global_position, -4.0, 1.4)
	rumble(0.9, 0.5)
	state = "play"
	_wave_clock = 0.0
	_idle = 0.0
	if capture_dir != "":
		wave = (_worm_sector - first_sector) * 6
	_next_wave()
	hud.message("SECTEUR %d" % shown_sector, info["name"], 3.5)


# ------------------------------------------------------------------ tranchée
func _start_trench(sec: int) -> void:
	_clear_trench()
	_trench = Trench.new()
	actors.add_child(_trench)
	_trench.start(sec, 24.0)
	_trench.cannon_fire.connect(_on_trench_cannon)
	audio.play_ui("boss_alarm", -8.0, 1.3)


func _clear_trench() -> void:
	if _trench != null:
		_trench.queue_free()
		_trench = null


## Canon mural : tir visé depuis le mur de la tranchée.
func _on_trench_cannon(from: Vector3) -> void:
	if state != "play" or _trench == null:
		return
	from.y += _trench.position.y
	var dir := (player.global_position - from).normalized()
	_enemy_orb(from, dir * 38.0, Color(1.0, 0.35, 0.2), 0.45)
	Fx.sparks(actors, from, Color(3, 1.2, 0.5))
	audio.play_at("enemy_shot", from, -4.0, 0.8, 0.05)


## Le vaisseau percute un obstacle de la tranchée.
func _crash() -> void:
	if player.invulnerable > 0.0 or capture_dir != "":
		return
	Fx.explosion(actors, player.global_position + Vector3(0, 0, -1.5), 1.2, Color(3, 1.5, 0.6))
	audio.play_at("explosion", player.global_position, 0.0)
	_shake = maxf(_shake, 0.9)
	rumble(1.0, 0.4)
	_damage_player(35.0)
	if state == "play" and player.invulnerable <= 0.0:
		player.invulnerable = 1.0


## Montre le cockpit autour des yeux et cache le vaisseau (mode Extrême en jeu).
func _set_cockpit(on: bool) -> void:
	if on and _cockpit == null:
		_cockpit = Cockpit.new()
		_cockpit.ready.connect(func(): _repaint(_cockpit, 2 if Affiche.on else int(Feerie.on)), CONNECT_ONE_SHOT)
		if _xr_origin != null:
			_xr_origin.add_child(_cockpit)
		else:
			camera.add_child(_cockpit)
	if _cockpit != null:
		_cockpit.visible = on
		if _xr_origin != null:
			_cockpit.position = Vector3(0, _eye_h, 0)
	player.set_cockpit(on)


## Bascule vue intérieure (cockpit) / extérieure, en pleine partie.
func toggle_view() -> void:
	menus.view_inside = not menus.view_inside
	var extra := ""
	if xr_active and menus.view_inside and menus.vr_mode == 0:
		# La vue cockpit bouge avec le vaisseau : on passe en mode Extrême.
		menus.vr_mode = 1
		apply_vr_mode()
		extra = "Mode VR : EXTRÊME"
	menus.save_options()
	hud.message("", ("VUE INTÉRIEURE" if menus.view_inside else "VUE EXTÉRIEURE") + ("\n" + extra if extra != "" else ""), 1.4)
	audio.play_ui("menu", -6.0, 0.8)
	if menus.current == "options":
		menus.refresh()


# ------------------------------------------------------------------ mode course
## Écran de choix du circuit (onglet COURSE du menu de démarrage).
func open_race_select() -> void:
	if race != null:
		_end_race()
		show_title()
	menus.open("course")
	menus.sel = race_index
	menus.refresh()


func open_sonara_select() -> void:
	if race != null:
		_end_race()
		show_title()
	menus.open("sonara")
	menus.sel = sonara_index
	menus.refresh()


var sonara_index := 0

# ------------------------------------------------------------------ coupe des karts
var kart_index := 0
## Manche du Grand Prix (0 à 3), -1 en course libre.
var kart_manche := -1
## Ordre d'arrivée (numéros de pilotes) : de chaque manche, et de la dernière course.
var kart_manches: Array = []
var kart_arrivee: Array = []
var _kart_doigts := {}
var _kart_vol := 0.0
var _kart_cap := 0.0
var _kart_podium := Transform3D()
var _kart_objet_held := true


func open_kart_select() -> void:
	if race != null:
		_end_race()
		show_title()
	menus.kart_coupe = KartPistes.coupe_de(kart_index)
	menus.open("karts")
	menus.sel = 1 if kart_manche >= 0 else 3 + KartPistes.COUPES[menus.kart_coupe]["pistes"].find(kart_index)
	menus.refresh()


func start_grand_prix() -> void:
	kart_manches.clear()
	start_kart(KartPistes.COUPES[menus.kart_coupe]["pistes"][0], 0)


func start_kart(index: int, manche: int = -1) -> void:
	_vider_scene()
	kart_index = index
	kart_manche = manche
	if manche >= 0:
		# Recommencer une manche efface son résultat : les points ne comptent jamais deux fois.
		kart_manches.resize(mini(kart_manches.size(), manche))
	hud.show_stats(false)
	env.apply_sector(0)
	env.set_warp(0.0)
	env.set_race(true)
	env.set_kart(Karts.PISTES[index])
	var k := Karts.new()
	k.game = self
	race = k
	add_child(k)
	k.preparer(index, menus.difficulty, menus.kart_pilote, manche)
	k.auto = capture_dir != ""
	hud.show_kart(k._pos)
	_entrer_piste()
	player.visible = false
	_kart_cap = 0.0
	if _capture_race_skip > 0.0:
		k.phase = "race"
		for q in k.karts:
			q["d"] += _capture_race_skip
			q["v"] = 35.0
	hud.message(Karts.PISTES[index]["name"], ("GRAND PRIX  %d / %d" % [manche + 1, KartPistes.COUPES[menus.kart_coupe]["pistes"].size()]) if manche >= 0 else "%d tours, 8 pilotes" % Karts.TOURS, 2.2)
	audio.music(Karts.PISTES[index]["track"], 0.8)
	audio.allure(1.0)
	_engine.stop()
	k.sons = KartSons.new()
	k.add_child(k.sons)
	k.sons.construire(k, audio)
	audio.play_ui("wave_start", -4.0, 1.2)


func kart_points() -> Dictionary:
	var pts := {}
	for i in Karts.PILOTES.size():
		pts[i] = 0
	for m in kart_manches:
		for i in m.size():
			pts[m[i]] += Karts.POINTS[i]
	return pts


## Classement général ; à égalité, le meilleur de la dernière manche passe devant.
func kart_general() -> Array:
	var pts := kart_points()
	var fin: Array = kart_manches[-1] if not kart_manches.is_empty() else range(Karts.PILOTES.size())
	var r := fin.duplicate()
	r.sort_custom(func(a, b): return pts[a] > pts[b] or (pts[a] == pts[b] and fin.find(a) < fin.find(b)))
	return r


func podium_kart() -> void:
	menus.close()
	var ordre := kart_general()
	_kart_podium = (race as Karts).podium(ordre)
	var pl := ordre.find(menus.kart_pilote) + 1
	if capture_dir == "":
		menus.add_race_result(KartPistes.COUPES[menus.kart_coupe]["id"], 0.0, pl, 0.0)
	hud.show_race(false)
	hud.message("PODIUM", "1. %s   2. %s   3. %s" % [Karts.PILOTES[ordre[0]]["nom"], Karts.PILOTES[ordre[1]]["nom"], Karts.PILOTES[ordre[2]]["nom"]], 4.5)
	audio.duck(10.0, 5.0)
	audio.play_ui("k_gagne" if pl <= 3 else "k_perdu", 1.0)
	audio.play_ui("k_acclame", -3.0)
	_kart_menu_dans(5.0, "kart_podium")


## Ouvre un menu un peu plus tard, si on est toujours dans la même course.
func _kart_menu_dans(t: float, id: String) -> void:
	var qui := race.get_instance_id()
	get_tree().create_timer(t, false).timeout.connect(func():
		if race != null and race.get_instance_id() == qui and state == "race" and menus.current == "":
			menus.open(id))


## Au doigt : le pouce gauche tourne (en glissant), le droit tient DÉRAPE ou touche OBJET.
func _kart_doigt(e: InputEvent) -> void:
	if e is InputEventScreenDrag:
		if _kart_doigts.has(e.index):
			_kart_doigts[e.index]["x"] = e.position.x
		return
	if not e.pressed:
		_kart_doigts.erase(e.index)
		return
	var role := "volant"
	if hud.super_button.visible and hud.super_button.get_global_rect().grow(30).has_point(e.position):
		role = "derape"
	elif hud.special_button.visible and hud.special_button.get_global_rect().grow(20).has_point(e.position):
		role = "objet"
		_race_item_request = true
	_kart_doigts[e.index] = {"role": role, "x0": e.position.x, "x": e.position.x}


func _update_kart(k: Karts, delta: float) -> void:
	var braq := 0.0
	var derape := false
	var frein := false
	if xr_active:
		var menu_now := _xr_menu_pressed()
		if menu_now and not _xr_menu_held and k.phase in ["race", "countdown"]:
			pause()
		_xr_menu_held = menu_now
	if k.phase == "podium":
		_kart_podium_vue(delta)
		return
	if menus.current == "" and k.phase != "finished":
		var v := _input_vector()
		braq = clampf(v.x, -1.0, 1.0)
		frein = v.y < -0.75 or _depth_input() < -0.5
		derape = Input.is_action_pressed("fire") or Input.is_action_pressed("super") or Input.is_action_pressed("roll")
		for d in _kart_doigts.values():
			if d["role"] == "volant":
				braq = clampf((d["x"] - d["x0"]) / (get_viewport().get_visible_rect().size.x * 0.09), -1.0, 1.0)
			elif d["role"] == "derape":
				derape = true
		if xr_active:
			var g := _xr_left != null and _xr_left.get_is_active()
			var r := _xr_right != null and _xr_right.get_is_active()
			if r:
				derape = derape or _xr_right.get_float("trigger") > 0.5 or _xr_right.get_float("grip") > 0.8 or _xr_right.is_button_pressed("ax_button")
				var vue: bool = _xr_right.is_button_pressed("by_button")
				if vue and not _xr_view_held:
					toggle_view()
				_xr_view_held = vue
			var o: bool = g and (_xr_left.get_float("trigger") > 0.5 or _xr_left.is_button_pressed("by_button") or _xr_left.is_button_pressed("ax_button"))
			if o and not _kart_objet_held:
				_race_item_request = true
			_kart_objet_held = o
			if g and r and menus.vr_hand and absf(braq) < 0.2:
				# Volant à deux mains : on penche la ligne entre les deux manettes.
				var l: Vector3 = _xr_right.position - _xr_left.position
				var a := atan2(l.y, Vector2(l.x, l.z).length())
				braq = 0.0 if absf(a) < 0.05 or l.length() < 0.08 else clampf(-a / 0.75, -1.0, 1.0)
	var objet := _race_item_request
	_race_item_request = false
	var ev := k.avancer(delta, braq, derape, frein, objet)
	_kart_events(k, ev)
	var moi := k.moi
	var ship: Transform3D = (moi["n"] as Node3D).global_transform
	player.global_transform = ship
	player.visible = false
	env.global_position = Vector3(ship.origin.x, 0.0, ship.origin.z)
	_kart_vue(k, delta)
	_kart_degage(k)
	hud.update_kart(_kart_tableau(k))


var _kart_roulette := -1


func _kart_tableau(k: Karts) -> Dictionary:
	var m := k.moi
	var n := Karts.palier(m)
	var o: String = m["obj"]
	var info: Dictionary = Karts.OBJETS.get(o, {})
	var texte := ""
	var coul := Color.WHITE
	var mesh: Mesh = k._mesh.get(o) if o != "" else null
	if o != "" and m["obj_t"] > 0.0 and not k.auto:
		var noms := Karts.OBJETS.keys()
		var i := int(k.time * 14.0) % noms.size()
		info = Karts.OBJETS[noms[i]]
		mesh = k._mesh[noms[i]]
		if i != _kart_roulette:
			_kart_roulette = i
			audio.play_ui("k_roulette", -9.0, 0.9 + 0.3 * (1.0 - m["obj_t"]))
		texte = info["name"] + " ?"
		coul = Color(1, 1, 1, 0.6)
	elif o != "":
		texte = info["name"] + (" x%d" % m["nb"] if m["nb"] > 1 else "")
		if not hud.special_button.visible:
			texte += "   [gâchette gauche]" if xr_active else "   [E / bouton Y]"
		coul = info["color"]
	var carte := []
	for q in k.karts:
		if not q["moi"]:
			var p: Vector3 = q["n"].position
			carte.append([Vector2(p.x, p.z), Karts.PILOTES[q["p"]]["c"], false])
	var p0: Vector3 = m["n"].position
	carte.append([Vector2(p0.x, p0.z), Karts.PILOTES[m["p"]]["c"], true])
	return {"place": m["place"], "total": k.karts.size(), "tour": k.lap(), "tours": Karts.TOURS, "temps": k.finish_time if k.phase == "finished" else k.time,
		"best": k.best_lap, "kmh": int(m["v"] * 3.6), "charge": minf(m["charge"] / Karts.PALIERS[2], 1.0) * 100.0, "attente": k.phase == "countdown",
		"jauge": "PIÈCES %d / 10     %s" % [m["pieces"], ["DÉRAPAGE", "MINI-TURBO PRÊT", "SUPER TURBO PRÊT", "ULTRA TURBO PRÊT !"][n]],
		"jauge_c": Karts.ETINCELLES[n - 1] if n > 0 else Color.WHITE, "objet": texte, "objet_c": coul, "mesh": mesh, "carte": carte}


func _kart_vue(k: Karts, delta: float) -> void:
	var m := k.moi
	var inside := menus.view_inside and k.phase != "finished"
	var route := k.frame(m["d"])
	var av := route.basis.z * -1.0
	var pos: Vector3 = (m["n"] as Node3D).global_position
	(m["m"]["pilote"] as Node3D).visible = not inside
	k.dedans = inside
	_set_cockpit(false)
	var fast := clampf((m["v"] - Karts.VMAX) / (Karts.VMAX * 0.5), 0.0, 1.0)
	# La caméra tourne avec le kart, un peu en retard ; jamais avec les tête-à-queue.
	_kart_cap = lerpf(_kart_cap, m["cap"], clampf(delta * (9.0 if inside else 5.0), 0.0, 1.0))
	var plat := Vector3(av.x, 0.0, av.z).normalized()
	if xr_active:
		var eye := Vector3(0, _eye_h, 0)
		_eye_h = lerpf(_eye_h, clampf(_xr_head.position.y, 0.4, 2.2), clampf(delta * 0.5, 0.0, 1.0))
		# Horizon toujours droit. Confort : on regarde la route ; Extrême : on tourne avec le kart.
		var b := Basis.looking_at(plat.rotated(Vector3.UP, -_kart_cap * (0.9 if menus.vr_mode == 1 else 0.0)), Vector3.UP)
		var seat := b * (Vector3(0, 1.75, 0.25) if inside else Vector3(0, 2.5, 5.4))
		var head := pos + seat
		if _shake > 0.0 and menus.shake and menus.vr_mode == 1:
			head += Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * _shake * _shake * 0.1
		_shake = maxf(0.0, _shake - delta * 1.5)
		_xr_origin.global_transform = Transform3D(b, head - b * eye)
		var cible := (0.3 + fast * 0.25 + minf(absf(k.courbe(m["d"]) * m["v"]) * 0.12, 0.25)) if menus.vr_mode == 0 else 0.0
		_vignette_amt = lerpf(_vignette_amt, cible, clampf(delta * 4.0, 0.0, 1.0))
		_vignette.set_shader_parameter("intensity", _vignette_amt)
		return
	if camera == null:
		return
	_shake = maxf(0.0, _shake - delta * 1.5)
	_race_fov = lerpf(_race_fov, (78.0 if inside else 66.0) + fast * 16.0, clampf(delta * 4.0, 0.0, 1.0))
	camera.fov = _race_fov
	if k.phase == "finished":
		var a := k.time * 0.5
		camera.global_position = camera.global_position.lerp(pos + Vector3(sin(a) * 6.5, 2.6, cos(a) * 6.5), clampf(delta * 4.0, 0.0, 1.0))
		camera.look_at(pos + Vector3.UP, Vector3.UP)
		return
	var dir := av.rotated(route.basis.y, -_kart_cap * (1.0 if inside else 0.75))
	if inside:
		camera.global_transform = Transform3D(Basis.looking_at(dir, route.basis.y), pos + route.basis.y * 1.75 - dir * 0.25)
	else:
		camera.global_position = pos - dir * (5.6 + fast * 1.3) + route.basis.y * (2.7 - m["h"] * 0.25)
		camera.look_at(pos + dir * 7.0 + route.basis.y * 0.9, Vector3.UP)
	if _shake > 0.0 and menus.shake:
		camera.position += Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * _shake * _shake * 0.3


## Un rival collé à la caméra cacherait toute la route : il s'efface tant qu'il est là.
func _kart_degage(k: Karts) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var dehors: bool = not k.dedans
	for q in k.karts:
		if not q["moi"]:
			var p: Vector3 = (q["n"] as Node3D).global_position + Vector3.UP
			(q["n"] as Node3D).visible = not dehors or cam.global_position.distance_to(p) > 3.6


func _kart_podium_vue(delta: float) -> void:
	var t := _kart_podium
	_set_cockpit(false)
	player.global_position = t.origin
	if xr_active:
		var b := Basis.looking_at(Vector3(-t.basis.z.x, 0, -t.basis.z.z), Vector3.UP)
		_xr_origin.global_transform = Transform3D(b, t.origin + b * Vector3(0, 0.6, 9.5))
		_vignette.set_shader_parameter("intensity", 0.0)
	elif camera != null:
		race.time += delta
		var a := sin(race.time * 0.35) * 0.5
		camera.fov = 55.0
		camera.global_position = t.origin + t.basis * Vector3(sin(a) * 13.0, 4.2, cos(a) * 13.0)
		camera.look_at(t.origin + Vector3.UP * 2.6, Vector3.UP)
	_kart_vol -= delta
	if _kart_vol <= 0.0:
		_kart_vol = 0.45
		Fx.explosion(actors, t.origin + Vector3(randf_range(-9, 9), randf_range(6, 11), randf_range(-8, -2)), 0.7, Color.from_hsv(randf(), 0.75, 1.0))


## Bruit de chaque objet quand on s'en sert (les autres portent leur propre nom).
const KART_SONS := {"fusees": "fusee", "ballons": "ballon", "retrecisseur": "", "klaxon": "", "nuage": "", "meteore": ""}


func _kart_son_objet(o: String) -> String:
	var n: String = KART_SONS.get(o, o)
	return "k_" + n if n != "" else ""


func _kart_events(k: Karts, ev: Dictionary) -> void:
	var pos: Vector3 = (k.moi["n"] as Node3D).global_position
	var pil: int = k.moi["p"]
	if ev.has("count") and ev["count"] > 0:
		hud.message(str(ev["count"]), "", 0.9)
		audio.play_ui("k_bip", -2.0)
	if ev.has("go"):
		hud.message("GO !", "DÉPART CANON !" if ev.has("canon") else "", 1.0)
		audio.play_ui("k_partez", -1.0)
		audio.play_ui("k_acclame", -8.0)
		k.monde.joie = 1.0
		if ev.has("canon"):
			audio.play_ui("k_turbo", -2.0, 1.1)
			audio.play_ui("k_joie_%d" % pil, -3.0)
		rumble(0.6, 0.3)
	if ev.has("derape"):
		audio.play_ui("k_saut", -14.0, 1.5)
	if ev.has("palier"):
		audio.play_ui("k_palier", -5.0, 0.85 + 0.2 * ev["palier"])
		rumble(0.25, 0.1)
	if ev.has("turbo"):
		audio.play_ui("k_turbo", -5.0, 0.9 + 0.1 * ev["turbo"])
		if ev["turbo"] == 3:
			audio.play_ui("k_joie_%d" % pil, -5.0)
		rumble(0.5, 0.25)
	if ev.has("saut"):
		audio.play_ui("k_saut", -6.0)
	if ev.has("pose"):
		audio.play_ui("k_pose", -5.0)
		rumble(0.35, 0.1)
	if ev.has("figure"):
		hud.message("", "FIGURE !", 0.7)
		audio.play_ui("k_turbo", -5.0, 1.15)
		audio.play_ui("k_joie_%d" % pil, -4.0)
	if ev.has("mur") or ev.has("choc"):
		audio.play_at("k_choc", pos, -6.0, 1.0, 0.25)
		rumble(0.4, 0.12)
		if ev.has("mur"):
			_shake = maxf(_shake, 0.35)
	if ev.has("piece"):
		audio.play_ui("k_piece", -8.0, 1.0 + 0.03 * k.moi["pieces"])
	if ev.has("cadeau"):
		audio.play_ui("k_cadeau", -4.0)
	if ev.has("obtenu"):
		audio.play_ui("k_objet", -5.0)
	if ev.has("use"):
		var n := _kart_son_objet(ev["use"])
		if n != "":
			audio.play_ui(n, -2.0)
	for a in ev.get("autres", []):
		var n := _kart_son_objet(a[0])
		if n != "":
			audio.play_at(n, a[1], -2.0, 1.0, 0.1)
	if ev.has("klaxon"):
		audio.play_at("k_klaxon", ev["klaxon"], 2.0)
		_shake = maxf(_shake, 0.4)
	if ev.has("rayon"):
		audio.play_ui("k_retrecir", -3.0)
	if ev.has("retreci"):
		hud.message("", "%s T'A RÉTRÉCI !" % ev["retreci"], 1.3)
	if ev.has("grandit"):
		audio.play_ui("k_grandir", -5.0)
	if ev.has("creme"):
		hud.creme(5.0)
		hud.message("", "TARTE DE %s !" % ev["creme"], 1.2)
		audio.play_ui("k_tarte", 0.0)
	if ev.has("alerte"):
		hud.message("MÉTÉORE !", "Freine ou accélère pour l'éviter", 1.8)
		rumble(0.4, 0.5)
	if ev.has("siffle"):
		audio.play_at("k_meteore", ev["siffle"], 2.0)
	if ev.has("impact"):
		audio.play_at("k_boum", ev["impact"], 5.0)
		Fx.explosion(actors, ev["impact"], 2.2, Color(1.0, 0.55, 0.2))
		if pos.distance_to(ev["impact"]) < 45.0:
			_shake = maxf(_shake, 0.8)
			rumble(0.8, 0.4)
	if ev.has("nuage"):
		audio.play_ui("k_nuage", -2.0)
		if not ev.has("use"):
			hud.message("", "%s lance un NUAGE GRONDEUR !" % ev["nuage"], 1.3)
	if ev.has("pare"):
		hud.message("", "COUP PARÉ !", 0.9)
		audio.play_ui("k_pop", -2.0)
	if ev.has("touche"):
		if ev["touche"] != "" and k.moi["vrille"] > 0.0:
			hud.message("", "TOUCHÉ PAR " + ev["touche"] + " !", 1.2)
		if k.moi["vrille"] > 0.0:
			audio.play_ui("k_touche", -2.0)
			_shake = maxf(_shake, 0.7)
		rumble(1.0, 0.4)
	if ev.has("bravo"):
		hud.message("", ev["bravo"] + " touché !", 1.0)
		k.monde.joie = maxf(k.monde.joie, 0.8)
	for c in ev.get("cris", []):
		var son := "k_%s_%d" % [c[0], c[1]]
		audio.play_at(son, c[2], 0.0 if c[1] != pil else -3.0, 1.0, 1.2)
	for p in ev.get("boum", []):
		Fx.sparks(actors, p, Color(3, 2.4, 1.0))
		if p.distance_to(pos) > 3.0:
			audio.play_at("k_touche", p, -4.0, 1.0, 0.1)
	if ev.has("tour"):
		var dernier: bool = ev["tour"] == Karts.TOURS
		hud.message("DERNIER TOUR !" if dernier else "TOUR %d / %d" % [ev["tour"], Karts.TOURS], "Tour en " + Race.fmt_time(k.lap_times[-1]), 1.8)
		audio.play_ui("k_tour", -4.0)
		audio.play_ui("k_acclame", -10.0)
		k.monde.joie = 1.0
		if dernier:
			# La musique s'emballe : plus vite et un peu plus haut jusqu'à l'arrivée.
			audio.allure(1.1)
	if ev.has("fin"):
		var p: int = ev["fin"]
		kart_arrivee = k.classement().map(func(q): return q["p"])
		if kart_manche >= 0:
			kart_manches.resize(kart_manche)
			kart_manches.append(kart_arrivee)
		hud.message(_place_text(p), "Temps " + Race.fmt_time(k.finish_time), 3.0)
		audio.allure(1.0)
		audio.duck(12.0, 4.0)
		audio.play_ui("k_gagne" if p <= 3 else "k_perdu", 0.0)
		audio.play_ui("k_acclame", -4.0)
		k.monde.joie = 1.0
		menus.race_new_record = capture_dir == "" and menus.add_race_result(k.def["id"], k.finish_time, p, k.best_lap)
		_kart_menu_dans(3.5, "kart_fin")


## Entre dans Sonara : même pilotage que la course, mais la route se dessine devant le vaisseau.
func start_sonara(index: int) -> void:
	_vider_scene()
	sonara_index = index
	hud.show_stats(false)
	hud.show_race(true, false)
	env.apply_sector(0)
	env.set_warp(0.0)
	env.set_race(true)
	env.set_sonara(true)
	var s := Sonara.new()
	s.game = self
	race = s
	add_child(s)
	s.preparer(index, menus.difficulty, xr_active and menus.vr_mode == 0)
	_silhouette(player._model, s.mat_objet("vaisseau", Color(0.75, 0.95, 1.0), 0.02, 1.5))
	_entrer_piste()
	var info: Dictionary = Sonara.MODES[index]
	hud.message(info["name"].get_slice(" : ", 1), info["name"].get_slice(" : ", 0), 2.6)
	audio.music("", 0.8)
	audio.play_ui("wave_start", -4.0, 0.8)


## Le vaisseau devient une silhouette tracée à la lumière ; m = null lui rend ses couleurs.
func _silhouette(n: Node, m: Material) -> void:
	if n is MeshInstance3D:
		if m != null and not n.has_meta("avant_sonara"):
			n.set_meta("avant_sonara", [n.material_override])
			n.material_override = m
		elif m == null and n.has_meta("avant_sonara"):
			n.material_override = n.get_meta("avant_sonara")[0]
			n.remove_meta("avant_sonara")
	for ch in n.get_children():
		_silhouette(ch, m)


## Lance une course : décor du circuit, piste, rivaux, compte à rebours.
func start_race(index: int) -> void:
	_vider_scene()
	race_index = index
	_preparer_course(index)


## Range tout ce qui reste d'une partie avant une course ou Sonara.
func _vider_scene() -> void:
	_end_race()
	get_tree().paused = false
	menus.close()
	specials.stop()
	for e in enemies:
		e.queue_free()
	enemies.clear()
	for p in shots + enemy_shots:
		if is_instance_valid(p):
			p.queue_free()
	shots.clear()
	enemy_shots.clear()
	for u in powerups:
		if is_instance_valid(u):
			u.queue_free()
	powerups.clear()
	_spawn_queue.clear()
	_clear_trench()
	boss = null
	beam.visible = false
	beam_time = 0.0
	_beam_sound.stop()
	for o in options:
		o.queue_free()
	options.clear()
	hud.boss_bar.visible = false


func _preparer_course(index: int) -> void:
	hud.show_stats(false)
	hud.show_race(true, Race.CIRCUITS[index].get("combat", false))
	var info: Dictionary = Race.CIRCUITS[index]
	env.apply_sector(info["env"])
	env.set_warp(0.0)
	env.set_race(true)
	race = Race.new()
	race.game = self
	add_child(race)
	race.setup(index, menus.difficulty)
	if _capture_race_skip > 0.0:
		race.phase = "race"
		race.countdown = 0.0
		race.dist = _capture_race_skip
		race.speed = Race.CRUISE
		for rv in race.rivals:
			rv["dist"] += _capture_race_skip + 20.0
			rv["speed"] = Race.CRUISE
	_entrer_piste()
	if _capture_race_skip <= 0.0:
		hud.message(info["name"], "%d tours contre 5 pilotes" % Race.LAPS, 2.6)
	audio.music("course", 1.0)
	audio.play_ui("wave_start", -4.0, 0.8)


func _entrer_piste() -> void:
	state = "race"
	player.visible = true
	player.invulnerable = 0.0
	player.transform = Transform3D()
	_race_up = Vector3.UP
	_race_fov = 68.0
	_race_cam_off = race.offset
	if camera != null:
		camera.global_position = race.point(race.dist - 12.0, race.offset + Vector2(0, 3.0))
	if _sight != null:
		_sight.visible = false


func restart_race() -> void:
	var son := race is Sonara
	resume()
	if race is Karts:
		start_kart(kart_index, kart_manche)
	elif son:
		start_sonara(sonara_index)
	else:
		start_race(race_index)


## Sortie du mode course : on range la piste et on remet le décor normal.
func _end_race() -> void:
	if race == null:
		return
	race.queue_free()
	race = null
	env.set_race(false)
	env.set_sonara(false)
	env.set_kart({})
	player.visible = true
	_kart_doigts.clear()
	_silhouette(player._model, null)
	env.position = Vector3.ZERO
	hud.show_race(false)
	player.transform = Transform3D(Basis(), Vector3(0, -1.0, 0))
	player.set_cockpit(false)
	_set_cockpit(false)
	_engine.pitch_scale = 1.0
	if not _engine.playing:
		_engine.play()
	audio.allure(1.0)
	if camera != null:
		camera.fov = 68.0
		camera.position = Vector3(0, 5.5, 12.0)
	if xr_active:
		_xr_origin.transform = Transform3D()


func _race_roll() -> void:
	if race == null or race.phase != "race" or race is Karts:
		return
	var dir := _input_vector().x
	if absf(dir) < 0.2:
		dir = -1.0 if race.offset.x > 0.0 else 1.0
	if player.barrel_roll(dir):
		audio.play_at("roll", player.global_position, -2.0)
		rumble(0.4, 0.5)


func _update_race(delta: float) -> void:
	if race is Karts:
		_update_kart(race, delta)
		return
	var input := Vector2.ZERO
	var want_turbo := false
	var brake := false
	if race.phase == "race" and menus.current == "":
		input = _input_vector()
		want_turbo = Input.is_action_pressed("fire") or Input.is_action_pressed("super")
		brake = _depth_input() < -0.4
		if _touch_active:
			# Au doigt : glisser pour se déplacer, le turbo se déclenche tout seul.
			var vs := get_viewport().get_visible_rect().size
			var c := (_touch_target - vs * 0.5) / (vs * 0.25)
			input = Vector2(c.x, -c.y).limit_length(1.0)
			want_turbo = true
		if xr_active:
			var b := _xr_buttons()
			want_turbo = want_turbo or b.x == 1 or b.y == 1
			var r := _xr_roll_pressed()
			if r and not _race_roll_held:
				_race_roll()
			_race_roll_held = r
			var v := _xr_right != null and _xr_right.get_is_active() and _xr_right.is_button_pressed("by_button")
			if v and not _xr_view_held:
				toggle_view()
			_xr_view_held = v
			# Bouton Y de la manette gauche : utiliser l'objet (courses de combat).
			var it := _xr_left != null and _xr_left.get_is_active() and _xr_left.is_button_pressed("by_button")
			if it and not _race_item_held:
				_race_item_request = true
			_race_item_held = it
	if capture_dir != "" and race.item != "":
		_capture_item_t += delta
		if _capture_item_t > 0.6:
			_capture_item_t = 0.0
			_race_item_request = true
	if capture_dir != "" or race.phase == "finished":
		# Autopilote : captures et tour d'honneur après l'arrivée.
		var goal := race.autopilot_target()
		input = ((goal - race.offset) / 4.0).limit_length(1.0)
		want_turbo = race.turbo > 25.0 and race.phase == "race"
	if race is Sonara:
		(race as Sonara).gong_auto = _touch_active or capture_dir != ""
	var use_item := _race_item_request
	_race_item_request = false
	var ev := race.update(delta, input, want_turbo, brake, player.invulnerable > 0.0, use_item)
	_race_events(ev)
	if race.shield_t > 0.0:
		player._shield_flash = maxf(player._shield_flash, 0.2)
	if race.combat != null:
		var info: Dictionary = RaceCombat.ITEMS.get(race.item, {})
		hud.update_race_item(info.get("name", ""), info.get("color", Color.WHITE), race.shield_t)
	# Le vaisseau suit la piste, penché selon le déplacement.
	var t := race.frame(race.dist)
	player.velocity = race.off_vel
	player.velocity_z = 0.0
	player._bank()
	var ship := Transform3D(t.basis, t.origin + t.basis * Vector3(race.offset.x, race.offset.y, 0))
	player.global_transform = ship
	_engine.pitch_scale = 0.8 + race.speed / Race.CRUISE * 0.6
	_race_view(delta, t, ship)
	# Le décor (ciel, planètes, mer) suit le vaisseau : il paraît infiniment loin.
	var here := player.global_position
	env.global_position = Vector3(here.x, 0.0, here.z) if env.is_world() else here
	var standings := race.rank()
	if race is Sonara:
		hud.update_sonara((race as Sonara).tableau())
	else:
		hud.update_race(standings, Race.RIVALS.size() + 1, race.lap(), Race.LAPS, race.finish_time if race.phase == "finished" else race.time, race.best_lap,
		int((race.speed + race.boost_kick) * 3.6), race.turbo, race.turbo_on, race.phase == "countdown")
	if xr_active:
		var menu_now := _xr_menu_pressed()
		if menu_now and not _xr_menu_held and race.phase != "finished":
			if get_tree().paused:
				resume()
			else:
				pause()
		_xr_menu_held = menu_now


## Caméra de course : derrière le vaisseau (vue extérieure) ou dans le cockpit, et la tête en VR.
func _race_view(delta: float, t: Transform3D, ship: Transform3D) -> void:
	var inside := menus.view_inside
	var fast := clampf((race.speed + race.boost_kick - Race.CRUISE) / (Race.TURBO - Race.CRUISE), 0.0, 1.5)
	_race_up = _race_up.lerp(t.basis.y, clampf(delta * 6.0, 0.0, 1.0)).normalized()
	if xr_active:
		var eye := Vector3(0, _eye_h, 0)
		_eye_h = lerpf(_eye_h, clampf(_xr_head.position.y, 0.4, 2.2), clampf(delta * 0.5, 0.0, 1.0))
		_set_cockpit(inside)
		var seat := Vector3(0, 0.3, 0.1) if inside else Vector3(0, 1.3, 4.6)
		var head := ship * seat
		if _shake > 0.0 and menus.shake and menus.vr_mode == 1:
			head += Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * _shake * _shake * 0.2
		_xr_origin.basis = t.basis
		_xr_origin.position = head - t.basis * eye
		# Confort : vignette qui resserre la vue quand ça va vite ou que ça tourne fort.
		var target := 0.0
		if menus.vr_mode == 0:
			target = 0.25 + fast * 0.35
		_vignette_amt = lerpf(_vignette_amt, target, clampf(delta * 4.0, 0.0, 1.0))
		_vignette.set_shader_parameter("intensity", _vignette_amt)
		_race_rumble -= delta
		if _race_rumble <= 0.0 and race.turbo_on:
			_race_rumble = 0.25
			rumble(0.25, 0.2)
		return
	if camera == null:
		return
	_shake = maxf(0.0, _shake - delta * 1.5)
	_race_fov = lerpf(_race_fov, (80.0 if inside else 68.0) + fast * 14.0, clampf(delta * 3.0, 0.0, 1.0))
	camera.fov = _race_fov
	_set_cockpit(inside)
	if inside:
		var bank := clampf(-race.off_vel.x * 0.02, -0.3, 0.3) + player.roll_angle
		camera.global_transform = Transform3D(t.basis * Basis(Vector3(0, 0, 1), bank), ship * Vector3(0, 0.3, 0.1))
	else:
		# La caméra roule sur la piste juste derrière, et suit les écarts du vaisseau avec un peu de retard.
		_race_cam_off = _race_cam_off.lerp(race.offset, clampf(delta * 6.0, 0.0, 1.0))
		var back := 8.5 + fast * 2.5
		var goal := race.point(race.dist - back, _race_cam_off + Vector2(0, 2.4))
		if race.phase == "finished":
			# Tour d'honneur : la caméra tourne lentement autour du vaisseau.
			var a := race.time * 0.4
			goal = ship * Vector3(sin(a) * 9.0, 2.5, cos(a) * 9.0)
			camera.global_position = camera.global_position.lerp(goal, clampf(delta * 4.0, 0.0, 1.0))
		else:
			camera.global_position = goal
		var look := race.point(race.dist + 30.0, race.offset * 0.7)
		if race.phase == "finished":
			look = ship.origin
		camera.look_at(look, _race_up)
	if _shake > 0.0 and menus.shake:
		var k := _shake * _shake
		camera.position += Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * k * 0.5


## Sons, secousses et messages selon ce qui vient d'arriver dans la course.
func _race_events(ev: Dictionary) -> void:
	if ev.has("count"):
		var c: int = ev["count"]
		if c > 0:
			hud.message(str(c), "", 0.9)
			audio.play_ui("menu", 0.0, 0.8)
	if ev.has("go"):
		hud.message("GO !", "", 1.0)
		audio.play_ui("start", 0.0, 1.2)
		rumble(0.6, 0.3)
	if race is Sonara:
		_sonara_events(ev)
	if ev.has("crash"):
		Fx.explosion(actors, player.global_position - player.global_basis.z * 2.0, 0.9, Color(3, 1.5, 0.6))
		audio.play_at("explosion", player.global_position, 0.0)
		_shake = maxf(_shake, 0.8)
		hud.flash(0.5, Color(1.0, 0.4, 0.2))
		rumble(1.0, 0.4)
		player.invulnerable = 1.0
	if ev.has("scrape"):
		Fx.sparks(actors, player.global_position, Color(3, 2.2, 1.2))
		audio.play_at("hit", player.global_position, -10.0, 1.4, 0.1)
		rumble(0.2, 0.1)
	if ev.has("bump"):
		audio.play_at("impact", player.global_position, -6.0, 1.0, 0.25)
		_shake = maxf(_shake, 0.3)
		rumble(0.5, 0.15)
	if ev.has("boost"):
		audio.play_at("whoosh", player.global_position, 2.0, 1.3)
		hud.flash(0.25, Color(0.4, 0.8, 1.0))
		rumble(0.5, 0.3)
	if ev.has("ring"):
		audio.play_ui("coin", -4.0, 1.2)
	if ev.has("item"):
		audio.play_ui("powerup_weapon", -4.0, 1.1)
		rumble(0.3, 0.15)
	if ev.has("player_hit"):
		var who: String = ev["player_hit"]
		Fx.explosion(actors, player.global_position, 1.0, Color(3.5, 1.2, 0.5))
		audio.play_at("player_death", player.global_position, -4.0, 1.3)
		player.barrel_roll(1.0 if randf() < 0.5 else -1.0)
		player.invulnerable = 1.2
		_shake = maxf(_shake, 1.0)
		hud.flash(0.6, Color(1.0, 0.2, 0.1))
		rumble(1.0, 0.6)
		hud.message("", ("TOUCHÉ PAR " + who + " !") if who != "" else "TOUCHÉ !", 1.4)
	if ev.has("blocked"):
		player.shield_hit()
		audio.play_at("powerup_shield", player.global_position, -2.0, 1.4)
	if ev.has("touched"):
		hud.message("", " ".join(ev["touched"]) + " touché !", 1.2)
		audio.play_ui("coin", -2.0, 0.8)
	if ev.has("onde"):
		hud.message("", "ONDE DE CHOC de " + ev["onde"] + " !", 1.4)
	if ev.has("lap"):
		var l: int = ev["lap"]
		hud.message("TOUR %d / %d" % [l, Race.LAPS] if l < Race.LAPS else "DERNIER TOUR !", "Tour en " + Race.fmt_time(race.lap_times[-1]), 2.0)
		audio.play_ui("super_ready", -2.0)
	if ev.has("finish"):
		var p: int = ev["finish"]
		hud.message(_place_text(p), "Temps " + Race.fmt_time(race.finish_time), 3.0)
		audio.play_ui("victoire" if p <= 3 else "game_over", -2.0)
		audio.music("titre", 4.0)
		var rec := menus.add_race_result(Race.CIRCUITS[race_index]["id"], race.finish_time, p, race.best_lap) if capture_dir == "" else false
		menus.race_new_record = rec
		get_tree().create_timer(3.5).timeout.connect(func():
			if race != null and state == "race":
				menus.open("course_fin"))


func _sonara_events(ev: Dictionary) -> void:
	if ev.has("musique"):
		audio.depuis_debut(ev["musique"])
	if ev.has("note"):
		# Le son de la note est accordé sur la mélodie (note.wav est un la, 69).
		audio.play_ui("note", -9.0, pow(2.0, (ev["note"] - 69.0) / 12.0))
	if ev.has("gong"):
		audio.play_ui("gong", -3.0)
		hud.flash(0.2, Sonara.GONG_C)
		if ev["gong"]:
			hud.message("", "PARFAIT !", 0.5)
		rumble(0.7, 0.15)
	if ev.has("serie"):
		hud.message("", "SÉRIE DE %d !" % ev["serie"], 1.0)
	if ev.has("porte"):
		hud.flash(0.6, Color(0.7, 0.9, 1.0))
		hud.message(ev["porte"][0], ev["porte"][1], 1.8)
		audio.play_at("whoosh", player.global_position, 2.0, 0.9)
		rumble(0.6, 0.3)
	if ev.has("silence"):
		hud.message("", "LE SILENCE APPROCHE !", 1.2)
		audio.play_ui("boss_alarm", -8.0)
		rumble(0.8, 0.4)
	if ev.has("fin"):
		var s: Sonara = race
		var b := s.bilan()
		hud.message(b[0], b[1], 3.2)
		audio.play_ui("victoire" if ev["fin"] or s.mode == "fuite" else "game_over", -2.0)
		audio.music("titre", 3.0)
		menus.race_new_record = capture_dir == "" and menus.add_sonara(s)
		get_tree().create_timer(3.6).timeout.connect(func():
			if race == s and state == "race":
				menus.open("sonara_fin"))


static func _place_text(p: int) -> String:
	if p == 1:
		return "1ER !"
	return "%dE" % p
