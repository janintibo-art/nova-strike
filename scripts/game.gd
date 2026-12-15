extends Node3D
## Nova Strike : boucle de jeu principale.
## Construit la scène, gère les vagues d'ennemis, les tirs, les collisions,
## le super tir, la VR (lancement avec --xr-mode on) et le mode capture.

const BEAM_SHADER := preload("res://shaders/beam.gdshader")
const SPAWN_Z := -230.0
const MAX_WEAPON := 5
const SUPER_GAIN := {"drone": 4.0, "interceptor": 7.0, "cruiser": 30.0, "asteroid": 3.0, "boss": 0.0,
	"kamikaze": 5.0, "minelayer": 10.0, "mine": 1.0, "turret": 12.0, "miniboss": 25.0}
## Crédits lâchés : [nombre de cristaux, valeur de chacun].
const CREDIT_DROP := {"drone": [1, 10], "interceptor": [2, 15], "cruiser": [6, 20], "asteroid": [1, 5], "boss": [20, 50],
	"kamikaze": [1, 15], "minelayer": [3, 15], "mine": [0, 0], "turret": [3, 20], "miniboss": [10, 40]}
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
var _new_record := false
var _touch_active := false
var _touch_target := Vector2.ZERO
var _is_touch := false
var _idle := 0.0
var _shop_wave := -1
var _shop_sel := 0
var _shop_stick := 0.0
var _xr_trigger_held := false

# VR
var xr_active := false
var _xr_origin: XROrigin3D
var _xr_right: XRController3D
var _xr_left: XRController3D
var _xr_hud: Label3D

# Mode capture (captures d'écran automatiques pour les mises à jour)
var capture_dir := ""
var capture_times: Array[float] = []
var capture_prefix := "capture"
var _capture_clock := 0.0
var _capture_idx := 0
var _capture_super_at := -1.0
var _capture_warp_at := -1.0
var _capture_shop_at := -1.0
var _capture_nofire := false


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
	hud.shop_clicked.connect(_shop_click)

	_setup_view()
	_parse_args()

	if capture_dir != "":
		_start_game()
		weapon_level = 4
	else:
		_show_title()


# ------------------------------------------------------------------ réglages
func _setup_input() -> void:
	var keys := {
		"move_left": [KEY_LEFT, KEY_A],
		"move_right": [KEY_RIGHT, KEY_D],
		"move_up": [KEY_UP, KEY_W],
		"move_down": [KEY_DOWN, KEY_S],
		"fire": [KEY_SPACE, KEY_J, KEY_CTRL],
		"super": [KEY_B, KEY_K, KEY_SHIFT],
		"start": [KEY_ENTER, KEY_SPACE],
		"pause": [KEY_ESCAPE, KEY_P],
	}
	var pads := {
		"fire": [JOY_BUTTON_A, JOY_BUTTON_RIGHT_SHOULDER],
		"super": [JOY_BUTTON_B, JOY_BUTTON_Y],
		"start": [JOY_BUTTON_START, JOY_BUTTON_A],
		"pause": [JOY_BUTTON_START],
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
		elif arg == "--nofire":
			_capture_nofire = true
		elif arg.begins_with("--shop-at="):
			_capture_shop_at = float(arg.substr(10))
	if capture_dir != "" and capture_times.is_empty():
		capture_times = [3.0, 7.0, 11.0]


func _setup_view() -> void:
	var xr := XRServer.find_interface("OpenXR")
	if xr != null and xr.is_initialized():
		xr_active = true
		get_viewport().use_xr = true
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		_xr_origin = XROrigin3D.new()
		_xr_origin.position = Vector3(0, -1.2, 9.0)
		add_child(_xr_origin)
		var cam := XRCamera3D.new()
		cam.far = 6000.0
		_xr_origin.add_child(cam)
		_xr_right = XRController3D.new()
		_xr_right.tracker = &"right_hand"
		_xr_origin.add_child(_xr_right)
		_xr_left = XRController3D.new()
		_xr_left.tracker = &"left_hand"
		_xr_origin.add_child(_xr_left)
		_xr_hud = Label3D.new()
		_xr_hud.font_size = 48
		_xr_hud.pixel_size = 0.004
		_xr_hud.outline_size = 12
		_xr_hud.no_depth_test = true
		_xr_hud.position = Vector3(0, 0.6, -2.2)
		_xr_origin.add_child(_xr_hud)
		hud.visible = false
	else:
		camera = Camera3D.new()
		camera.fov = 68.0
		camera.near = 0.1
		camera.far = 6000.0
		add_child(camera)
		camera.position = Vector3(0, 5.5, 12.0)
		camera.make_current()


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
	best_score = _load_best()


func _load_best() -> int:
	var cfg := ConfigFile.new()
	if cfg.load("user://record.cfg") == OK:
		return int(cfg.get_value("jeu", "record", 0))
	return 0


func _save_best() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("jeu", "record", best_score)
	cfg.save("user://record.cfg")


# ------------------------------------------------------------------ états
func _show_title() -> void:
	state = "title"
	player.position = Vector3(0, -1.0, 0)
	var how := "Toucher l'écran pour commencer" if _is_touch else "Espace / Entrée / bouton A pour commencer"
	var rec := ("RECORD : %d\n\n" % best_score) if best_score > 0 else ""
	hud.message("NOVA STRIKE", rec + how + "\n\nDéplacement : flèches ou ZQSD   Tir : Espace   Super tir : B   Musique : M", 99999.0)
	audio.music("titre")


func _start_game() -> void:
	state = "play"
	score = 0
	lives = 3
	shield = 100.0
	weapon_level = 1
	super_charge = 0.0
	credits = 0
	max_shield = 100.0
	fire_rate_lv = 0
	armor_lv = 0
	for o in options:
		o.queue_free()
	options.clear()
	_shop_wave = -1
	hud.close_shop()
	shown_sector = _sector_of(wave + 1) + 1
	difficulty = 1.0 + floor(maxf(wave, 0) / 6.0) * 0.6
	for e in enemies:
		e.queue_free()
	enemies.clear()
	boss = null
	hud.boss_bar.visible = false
	_new_record = false
	env.apply_sector(_sector_of(wave + 1))
	env.set_warp(0.0)
	player.visible = true
	player.position = Vector3(0, -1.0, 0)
	player.invulnerable = 0.0 if capture_dir != "" else 2.0
	hud.message("", "", 0.1)
	_next_wave()


func _game_over() -> void:
	state = "over"
	player.visible = false
	beam.visible = false
	beam_time = 0.0
	_beam_sound.stop()
	var how := "Toucher l'écran pour rejouer" if _is_touch else "Espace / bouton A pour rejouer"
	var rec := "NOUVEAU RECORD !" if _new_record else "Record : %d" % best_score
	if _new_record:
		_save_best()
	hud.message("GAME OVER", "Score : %d\n%s\n\n%s" % [score, rec, how], 99999.0)
	audio.play_ui("game_over", -2.0)
	audio.music("titre", 3.0)
	wave = 0


# ------------------------------------------------------------------ vagues
func _sector_of(w: int) -> int:
	return int((maxi(w, 1) - 1) / 6)


func _next_wave() -> void:
	wave += 1
	difficulty = 1.0 + floor((wave - 1) / 6.0) * 0.6
	_spawn_queue.clear()
	_wave_clock = 0.0
	var kind := wave % 6
	var t := 1.5
	var sec := _sector_of(wave)
	if sec % SpaceEnv.SECTORS.size() != env.sector:
		_warp_to(sec)
		t += 3.0
	# Chaque secteur a sa spécialité : astéroïdes dans la ceinture, intercepteurs près de la géante rouge.
	if kind != 0 and sec % 3 == 1:
		for i in 6:
			_queue(t + 1.0 + i * 0.9, "asteroid", _rand_xy(), 3, randf() * 6.0)
	if kind != 0 and sec % 3 == 2:
		for i in 3:
			_queue(t + 2.0 + i * 1.6, "interceptor", _rand_xy(), 2, randf() * 6.0)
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
			for i in 14:
				_queue(t + i * 0.55, "asteroid", _rand_xy(), 3, randf() * 6.0)
			for i in 2:
				_queue(t + 3.0 + i * 2.0, "interceptor", _rand_xy(), 2, randf() * 6.0)
			for i in 2:
				_queue(t + 1.0 + i * 4.0, "minelayer", Vector2(-5.0 + i * 10.0, 3.5), 3, i * 3.0)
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
	audio.music("boss" if kind == 0 else "combat")
	if kind == 0:
		audio.play_ui("boss_alarm", -3.0)
	else:
		audio.play_ui("wave_start", -8.0)
	var title := "VAGUE %d" % wave
	var sub := ("ALERTE : %s !" % Enemy.BOSSES[sec % 3]["name"]) if kind == 0 else ""
	if kind == 3:
		sub = "ALERTE : LE GARDIEN APPROCHE"
	if t > 4.0:
		return
	hud.message(title, sub, 2.2)


## Saut hyperespace vers un nouveau secteur : la poussière s'étire, flash, nouveau décor.
func _warp_to(sec: int) -> void:
	var info: Dictionary = SpaceEnv.SECTORS[sec % SpaceEnv.SECTORS.size()]
	shown_sector = sec + 1
	hud.message("SECTEUR %d" % (sec + 1), info["name"], 3.5)
	audio.play_ui("wave_start", -2.0, 0.7)
	var tw := create_tween()
	tw.tween_method(env.set_warp, 0.0, 1.0, 1.2).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		hud.flash(0.9, Color(0.8, 0.9, 1.0))
		env.apply_sector(sec))
	tw.tween_method(env.set_warp, 1.0, 0.0, 1.4).set_ease(Tween.EASE_OUT)


func _queue(time: float, kind: String, xy: Vector2, pattern: int, phase: float) -> void:
	_spawn_queue.append([time, kind, xy, pattern, phase])


func _rand_xy() -> Vector2:
	return Vector2(randf_range(-8.5, 8.5), randf_range(-4.0, 4.5))


func _update_waves(delta: float) -> void:
	_wave_clock += delta
	while not _spawn_queue.is_empty() and _spawn_queue[0][0] <= _wave_clock:
		var s: Array = _spawn_queue.pop_front()
		_spawn_enemy(s[1], Vector3(s[2].x, s[2].y, SPAWN_Z), s[3], s[4])
	if _spawn_queue.is_empty() and enemies.is_empty():
		_idle += delta
	else:
		_idle = 0.0
	if _spawn_queue.is_empty() and enemies.is_empty() and _wave_clock > 3.0:
		# Après un boss : on laisse le temps de ramasser les cristaux, puis boutique.
		if wave % 6 == 0 and _shop_wave != wave:
			if _idle > 6.0 or (_idle > 2.5 and not _has_gems()):
				_open_shop()
			return
		_next_wave()


func _spawn_enemy(kind: String, pos: Vector3, pattern: int, phase: float) -> void:
	var e := Enemy.new()
	e.player_ref = player
	e.setup(kind, pos, pattern, phase, difficulty, _sector_of(wave) % 3)
	e.fire_requested.connect(_on_enemy_fire)
	actors.add_child(e)
	enemies.append(e)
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
			var m := Projectile.make_missile()
			m.velocity = Vector3(x * 6.0, 3.0, -55.0)
			m.damage = 3.0
			m.homing_target = _nearest_enemy()
			m.life = 4.0
			m.position = player.muzzle(x) + Vector3(0, 0, 1.5)
			m.prev_position = m.position
			actors.add_child(m)
			shots.append(m)
		audio.play_at("missile", player.global_position, -8.0)
	if lv >= 5:
		for a in [-0.3, 0.3]:
			_add_shot(player.muzzle(0), Vector3(sin(a), 0.05, -cos(a)) * 130.0, 1.0, Color(1.0, 0.8, 0.3))
	for o in options:
		_add_shot(o.position + Vector3(0, 0, -0.8), Vector3(0, 0, -150), 0.8, Color(1.0, 0.75, 0.3))
	var muzzle := player.muzzle(0)
	audio.play_at("laser", muzzle, -10.0, 1.0 + lv * 0.02)
	if lv >= 2 and _volley % 2 == 0:
		audio.play_at("laser_heavy", muzzle, -12.0)
	if lv >= 3 and _volley % 3 == 1:
		audio.play_at("laser_spread", muzzle, -13.0)


func _add_shot(pos: Vector3, vel: Vector3, dmg: float, col: Color) -> void:
	var p := Projectile.make_laser(col)
	p.velocity = vel
	p.damage = dmg
	p.life = 1.8
	p.position = pos
	p.prev_position = pos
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
		"boss":
			if e.variant == 1:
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
				if e.hit(p.damage):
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
	var big := e.kind in ["cruiser", "boss", "miniboss"]
	Fx.explosion(actors, e.global_position, e.radius * (0.8 if big else 0.7))
	if big:
		for i in (10 if e.kind == "boss" else (6 if e.kind == "miniboss" else 4)):
			var off := Vector3(randf_range(-1, 1), randf_range(-0.5, 0.5), randf_range(-1, 1)) * e.radius
			get_tree().create_timer(0.12 * i).timeout.connect(func(): Fx.explosion(actors, e.global_position + off, 1.4))
		audio.play_at("explosion_big", e.global_position, 4.0)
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
	if e == boss:
		boss = null
		hud.boss_bar.visible = false
		var bname: String = "GARDIEN" if e.kind == "miniboss" else Enemy.BOSSES[e.variant]["name"]
		hud.message("%s DÉTRUIT" % bname, "+%d" % e.points, 3.0)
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
	shield -= amount
	player.shield_hit()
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
	if event is InputEventScreenTouch:
		_is_touch = true
		if event.pressed:
			if state == "shop":
				return
			if state != "play":
				_start_from_menu()
				return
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
		if state == "play":
			get_tree().paused = not get_tree().paused
			if get_tree().paused:
				hud.message("PAUSE", "Échap pour reprendre", 99999.0)
			else:
				hud.message("", "", 0.1)
		elif state == "shop":
			_close_shop()
		elif state == "title" and event is InputEventKey:
			get_tree().quit()
	elif state == "shop":
		return
	elif event.is_action_pressed("start") and state != "play":
		_start_from_menu()
	elif event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_M:
		hud.message("", "Musique : " + ("oui" if audio.toggle_music() else "non"), 1.2)
	elif event.is_action_pressed("super"):
		_try_super()


func _start_from_menu() -> void:
	audio.play_ui("start", -4.0)
	if state == "over":
		wave = 0
	_start_game()


func _input_vector() -> Vector2:
	var v := Input.get_vector("move_left", "move_right", "move_down", "move_up")
	if xr_active:
		for c in [_xr_right, _xr_left]:
			if c != null and c.get_is_active():
				var s: Vector2 = c.get_vector2("primary")
				if s.length() > 0.15:
					v += s
	return v


func _xr_buttons() -> Vector2i:
	var fire := 0
	var sup := 0
	for c in [_xr_right, _xr_left]:
		if c != null and c.get_is_active():
			if c.get_float("trigger") > 0.5:
				fire = 1
			if c.is_button_pressed("ax_button") or c.get_float("grip") > 0.8:
				sup = 1
	return Vector2i(fire, sup)


# ------------------------------------------------------------------ boucle
func _process(delta: float) -> void:
	if get_tree().paused:
		return
	_update_camera(delta)
	if state == "shop":
		_update_shop(delta)
		_update_options(delta)
		_update_hud()
		_update_capture(delta)
		return
	if xr_active and state != "play":
		if _xr_buttons().x == 1:
			_start_from_menu()
	if state != "play":
		player.position.y = -1.0 + sin(Time.get_ticks_msec() * 0.001) * 0.4
		_update_hud()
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

	if capture_dir != "":
		_autopilot(delta)
		fire = not _capture_nofire
	elif _touch_active:
		player.move_to(_touch_target, delta)
	else:
		player.move(_input_vector(), delta)

	_fire_cooldown -= delta
	if fire and _fire_cooldown <= 0.0:
		_fire_cooldown = (0.09 if weapon_level >= 5 else 0.12) * (1.0 - 0.15 * fire_rate_lv)
		_player_fire()

	_update_options(delta)
	_update_beam(delta)
	_collisions()
	var ready := super_charge >= 100.0
	if ready and not _super_was_ready:
		audio.play_ui("super_ready", -4.0)
	_super_was_ready = ready
	_engine.pitch_scale = 1.0 + player.velocity.length() * 0.025
	if score > best_score and capture_dir == "":
		best_score = score
		_new_record = true
	_update_hud()
	_update_capture(delta)


func _update_camera(delta: float) -> void:
	_shake = maxf(0.0, _shake - delta * 1.5)
	if camera == null:
		if _xr_origin != null:
			_xr_origin.position = Vector3(player.position.x * 0.5, player.position.y * 0.5 - 1.2, 9.0)
		return
	var p := player.position
	var target_pos := Vector3(p.x * 0.45, p.y * 0.45 + 5.5, 12.0)
	camera.position = camera.position.lerp(target_pos, clampf(delta * 5.0, 0.0, 1.0))
	var look := Vector3(p.x * 0.6, p.y * 0.5 - 0.5, -28.0)
	camera.look_at(look, Vector3.UP)
	if _shake > 0.0:
		var s := _shake * _shake
		camera.position += Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * s * 0.8
		camera.rotate_z(randf_range(-1, 1) * s * 0.03)


func _update_hud() -> void:
	hud.update_stats(score, credits, lives, shown_sector, maxi(wave, 1), weapon_level, maxf(shield, 0.0), max_shield, super_charge)
	if boss != null and is_instance_valid(boss):
		hud.boss_bar.value = boss.hp / boss.max_hp * 100.0
	if _xr_hud != null:
		_xr_hud.text = "%08d   VIES %d   BOUCLIER %d%%   SUPER %d%%" % [score, lives, int(shield), int(super_charge)]
		if state == "shop":
			_xr_hud.text = _shop_text()
		elif state != "play":
			_xr_hud.text = hud.center_label.text + "\n" + hud.sub_label.text


# ------------------------------------------------------------------ mode capture
func _autopilot(delta: float) -> void:
	var target := _nearest_enemy()
	var goal := Vector2(sin(_capture_clock * 0.8) * 5.0, -1.5 + sin(_capture_clock * 1.3) * 1.5)
	if target != null:
		goal = goal.lerp(Vector2(target.position.x, target.position.y), 0.7)
	player.move_to(goal, delta)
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
		_open_shop()
		# Démonstration : on achète une option latérale puis on se place sur le blindage.
		get_tree().create_timer(1.0).timeout.connect(func(): _shop_move(2); _shop_buy())
		get_tree().create_timer(1.6).timeout.connect(func(): _shop_move(1))
		get_tree().create_timer(2.2).timeout.connect(func(): _shop_buy(); _shop_move(4); _shop_buy())
	if _capture_super_at >= 0.0 and _capture_clock >= _capture_super_at:
		_capture_super_at = -1.0
		super_charge = 100.0
		_try_super()


func _update_capture(delta: float) -> void:
	if capture_dir == "":
		return
	_capture_clock += delta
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


func _open_shop() -> void:
	state = "shop"
	_shop_wave = wave
	_shop_sel = 0
	_xr_trigger_held = true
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
	hud.open_shop("BOUTIQUE  -  SECTEUR %d TERMINÉ" % shown_sector)
	audio.music("titre", 2.0)
	audio.play_ui("powerup", -4.0)
	_refresh_shop()


func _close_shop() -> void:
	hud.close_shop()
	state = "play"
	_fire_cooldown = 0.4
	_idle = 0.0
	audio.play_ui("start", -4.0)
	_next_wave()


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


func _shop_rows() -> Array:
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


func _refresh_shop() -> void:
	var item: Dictionary = SHOP[_shop_sel]
	var desc: String = item["desc"]
	if item["id"] == "sortir":
		desc = "Quitter la boutique et sauter vers le secteur %d." % (shown_sector + 1)
	hud.set_shop(_shop_rows(), _shop_sel, credits, desc)


func _shop_text() -> String:
	var lines := ["BOUTIQUE   CRÉDITS %d" % credits]
	var rows := _shop_rows()
	for i in rows.size():
		lines.append(("> " if i == _shop_sel else "  ") + rows[i]["name"] + "  " + rows[i]["price"])
	return "\n".join(lines)


func _shop_move(step: int) -> void:
	_shop_sel = wrapi(_shop_sel + step, 0, SHOP.size())
	audio.play_ui("menu", -10.0)
	_refresh_shop()


func _shop_click(index: int) -> void:
	if state != "shop":
		return
	_shop_sel = index
	_shop_buy()


func _shop_buy() -> void:
	var item: Dictionary = SHOP[_shop_sel]
	var id: String = item["id"]
	if id == "sortir":
		_close_shop()
		return
	var price := _shop_price(item)
	if not _shop_available(item) or credits < price:
		audio.play_ui("deny", -6.0)
		_refresh_shop()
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
	_refresh_shop()


func _update_shop(delta: float) -> void:
	player.position = player.position.lerp(Vector3(0, -1.0 + sin(Time.get_ticks_msec() * 0.001) * 0.4, 0), clampf(delta * 2.0, 0.0, 1.0))
	if capture_dir != "":
		return
	if Input.is_action_just_pressed("move_up"):
		_shop_move(-1)
	elif Input.is_action_just_pressed("move_down"):
		_shop_move(1)
	if Input.is_action_just_pressed("fire") or Input.is_action_just_pressed("start"):
		_shop_buy()
	if xr_active:
		# Stick des manettes : un cran par mouvement ; gâchette pour acheter.
		var v := _input_vector()
		_shop_stick -= delta
		if absf(v.y) > 0.6 and _shop_stick <= 0.0:
			_shop_move(-1 if v.y > 0.0 else 1)
			_shop_stick = 0.3
		elif absf(v.y) < 0.3:
			_shop_stick = 0.0
		var b := _xr_buttons()
		if b.x == 1 and not _xr_trigger_held:
			_shop_buy()
		_xr_trigger_held = b.x == 1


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
		var goal := player.position + Vector3(3.0 * side, -0.3 + sin(t * 2.0 + side) * 0.35, 0.6)
		o.position = o.position.lerp(goal, clampf(delta * 8.0, 0.0, 1.0))
		o.visible = player.visible
		var ring := o.get_node("Anneau") as Node3D
		ring.rotation.x += delta * 3.0
		ring.rotation.y += delta * 2.0
