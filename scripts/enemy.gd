class_name Enemy
extends Node3D
## Ennemi : arrive du fond de l'espace, suit un motif de vol et tire.

const MODELS := {
	"drone": preload("res://assets/models/enemy_drone.glb"),
	"interceptor": preload("res://assets/models/enemy_interceptor.glb"),
	"cruiser": preload("res://assets/models/enemy_cruiser.glb"),
	"boss": preload("res://assets/models/enemy_mothership.glb"),
	"asteroid": preload("res://assets/models/asteroid.glb"),
	"kamikaze": preload("res://assets/models/enemy_kamikaze.glb"),
	"minelayer": preload("res://assets/models/enemy_minelayer.glb"),
	"mine": preload("res://assets/models/enemy_mine.glb"),
	"turret": preload("res://assets/models/enemy_turret.glb"),
	"miniboss": preload("res://assets/models/enemy_guardian.glb"),
	"raie": preload("res://assets/models/enemy_raie.glb"),
	"sauteur": preload("res://assets/models/enemy_sauteur.glb"),
}

## Un boss différent par secteur : modèle, échelle, inclinaison, pv, rayon, nom.
const BOSSES := [
	{"model": preload("res://assets/models/enemy_mothership.glb"), "scale": 1.5, "tilt": -55.0, "hp": 1600.0, "radius": 11.0, "name": "VAISSEAU AMIRAL"},
	{"model": preload("res://assets/models/boss_station.glb"), "scale": 1.35, "tilt": 0.0, "hp": 2200.0, "radius": 10.0, "name": "STATION ANNEAU"},
	{"model": preload("res://assets/models/boss_leviathan.glb"), "scale": 1.3, "tilt": -50.0, "hp": 2800.0, "radius": 12.0, "name": "LÉVIATHAN"},
	{"model": preload("res://assets/models/boss_omega.glb"), "scale": 1.6, "tilt": -12.0, "hp": 4200.0, "radius": 13.0, "name": "OMÉGA"},
	{"model": preload("res://assets/models/boss_kraken.glb"), "scale": 1.5, "tilt": -8.0, "hp": 3600.0, "radius": 12.0, "name": "KRAKEN"},
	{"model": null, "scale": 1.0, "tilt": 0.0, "hp": 2600.0, "radius": 8.0, "name": "DRAGON-LUNE"},
	{"model": null, "scale": 1.0, "tilt": 0.0, "hp": 3000.0, "radius": 10.0, "name": "COLOSSE ZÉNITH"},
]
## Le boss d'Élysion (Kraken) : il sort de la mer.
const KRAKEN := 4
## Le boss de Luméria : son corps ondule derrière sa tête.
const DRAGON := 5
## Le boss d'Aéropolis : la tour qui se réveille.
const COLOSSE := 6
## Niveau de la mer d'Élysion (voir World.SEA_Y).
const SEA_Y := -18.0
## Le boss final (Oméga) : index dans BOSSES.
const FINAL := 3

const STATS := {
	# pv, rayon, points, vitesse d'approche, échelle, cadence de tir (s, 0 = jamais)
	"drone": [2.0, 1.2, 100, 26.0, 1.0, 0.0],
	"interceptor": [5.0, 1.4, 250, 34.0, 1.0, 1.6],
	"cruiser": [60.0, 4.5, 1500, 16.0, 1.3, 0.9],
	"asteroid": [6.0, 1.8, 150, 20.0, 1.8, 0.0],
	"boss": [1600.0, 11.0, 20000, 12.0, 1.5, 0.55],
	"kamikaze": [3.0, 1.4, 200, 30.0, 1.3, 0.0],
	"minelayer": [14.0, 3.0, 400, 18.0, 1.6, 2.2],
	"mine": [3.0, 1.4, 50, 15.0, 1.3, 0.0],
	"turret": [24.0, 3.0, 500, 16.0, 1.6, 1.4],
	"miniboss": [600.0, 9.0, 5000, 14.0, 1.9, 0.8],
	"raie": [6.0, 1.8, 300, 32.0, 1.4, 1.8],
	"sauteur": [5.0, 1.8, 250, 24.0, 1.4, 0.0],
}

signal fire_requested(enemy: Enemy, kind: String)

var kind := "drone"
var hp := 1.0
var max_hp := 1.0
var radius := 1.0
var points := 100
var speed := 20.0
var fire_rate := 0.0
var hold_z := 0.0
var holds := false
var hold_time := 0.0
var pattern := 0
var phase := 0.0
var base := Vector2.ZERO
var amp := Vector2.ZERO
var age := 0.0
var flash := 0.0
var player_ref: Node3D
var _fire_timer := 0.0
var _model: Node3D
var _spin := Vector3.ZERO
var _meshes: Array[MeshInstance3D] = []
var variant := 0
var dashing := false
var dash_vel := Vector3.ZERO
var detonated := false
## Boss final : phase 1, 2 ou 3 selon ses points de vie, et bouclier pendant les changements.
var stage := 1
var shielded := 0.0
var _crown: Node3D
var _tips: Array[Node3D] = []
var _tentacles: Array[Node3D] = []
var _splashed := false
var _jump_fired := false
## Créature de Luméria (style livre d'images).
var fairy := false
## Machine d'Aéropolis (style affiche des années 30).
var city := false
var _alerte := 0.0
var _tourne: Node3D
var _ouvre := 0.0


func setup(p_kind: String, start: Vector3, p_pattern: int, p_phase: float, difficulty: float, p_variant: int = 0) -> void:
	kind = p_kind
	variant = p_variant % BOSSES.size()
	var s: Array = STATS[kind].duplicate()
	if kind == "boss":
		var b: Dictionary = BOSSES[variant]
		s[0] = b["hp"]
		s[1] = b["radius"]
		s[4] = b["scale"]
	max_hp = s[0] * (1.0 + (difficulty - 1.0) * 0.5)
	hp = max_hp
	radius = s[1] * (s[4] if kind == "asteroid" else 1.0)
	points = s[2]
	speed = s[3] * (1.0 + (difficulty - 1.0) * 0.15)
	fire_rate = s[5] / (1.0 + (difficulty - 1.0) * 0.3)
	pattern = p_pattern
	phase = p_phase
	position = start
	base = Vector2(start.x, start.y)
	_fire_timer = randf_range(0.6, 1.6) + fire_rate

	var pivot := Node3D.new()
	add_child(pivot)
	var tilt := Node3D.new()
	pivot.add_child(tilt)
	if kind in ["boss", "cruiser", "miniboss", "turret", "minelayer", "raie"]:
		# Les gros vaisseaux s'inclinent pour montrer leur pont au joueur.
		var tilt_deg := -35.0
		if kind == "boss":
			tilt_deg = BOSSES[variant]["tilt"]
		elif kind == "turret":
			tilt_deg = -25.0
		elif kind == "minelayer":
			tilt_deg = 50.0
		elif kind == "raie":
			tilt_deg = -55.0
		tilt.rotation.x = deg_to_rad(tilt_deg)
	fairy = Feerie.on
	city = Affiche.on
	if city:
		tilt.rotation.x = deg_to_rad({"drone": -48.0, "interceptor": -14.0, "raie": -50.0, "cruiser": -8.0, "minelayer": -8.0}.get(kind, 0.0))
		_model = Affiche.colosse() if kind == "boss" else Affiche.creature(kind)
	elif fairy:
		# Les ailes et les carapaces se montrent un peu de dessus ; les autres regardent le joueur.
		tilt.rotation.x = deg_to_rad({"drone": -48.0, "interceptor": -35.0, "cruiser": -28.0, "miniboss": -6.0}.get(kind, 0.0))
		_model = Feerie.dragon() if kind == "boss" else Feerie.creature(kind)
	else:
		var scene: PackedScene = BOSSES[variant]["model"] if kind == "boss" else MODELS[kind]
		_model = scene.instantiate()
		_model.scale = Vector3.ONE * s[4]
	tilt.add_child(_model)
	if kind != "asteroid" and kind != "mine":
		# Les modèles regardent vers -Z : on les retourne face au joueur.
		pivot.rotation.y = PI
	_collect_meshes(_model)
	if kind == "boss" and variant == FINAL:
		_crown = _model.find_child("couronne", true, false)
		for k in 6:
			var tip := _model.find_child("griffe_feu%d" % k, true, false)
			if tip != null:
				_tips.append(tip)
	_tourne = _model.find_child("tourne", true, false) if city else null
	if kind == "boss" and variant == COLOSSE:
		Affiche.colosse_pose(_model, 0.0, Vector2.ZERO, 1, 0.0)
	if kind == "boss" and variant == DRAGON:
		Feerie.dragon_pose(_model, 0.0)
		for k in [2, 5, 8, 11]:
			_tips.append(_model.get_node("seg%d" % k))
	if kind == "boss" and variant == KRAKEN:
		for k in 8:
			var piv := _model.find_child("tentacule%d" % k, true, false)
			if piv != null:
				_tentacles.append(piv)
			var tip := _model.find_child("tentacule_bout%d" % k, true, false)
			if tip != null:
				_tips.append(tip)
	match kind:
		"cruiser", "boss":
			holds = true
			hold_z = -36.0 if kind == "cruiser" else -52.0
			hold_time = 14.0 if kind == "cruiser" else 9999.0
			amp = Vector2(5.0, 1.5) if kind == "cruiser" else Vector2(8.0, 2.5)
		"interceptor", "raie":
			holds = true
			hold_z = randf_range(-38.0, -28.0)
			hold_time = randf_range(5.0, 8.0)
			amp = Vector2(4.0, 2.0)
		"kamikaze":
			# Se met en place, clignote, puis fonce sur le joueur.
			holds = true
			hold_z = randf_range(-58.0, -44.0)
			hold_time = randf_range(1.6, 2.4)
			amp = Vector2(1.5, 1.0)
		"minelayer":
			holds = true
			hold_z = -62.0
			hold_time = 11.0
			amp = Vector2(7.0, 1.5)
		"turret":
			holds = true
			hold_z = randf_range(-42.0, -34.0)
			hold_time = 12.0
			amp = Vector2(1.5, 0.6)
		"miniboss":
			holds = true
			hold_z = -42.0
			hold_time = 9999.0
			amp = Vector2(6.0, 2.0)
		"sauteur":
			amp = Vector2(1.0, 0.0)
		"mine":
			_spin = Vector3(1.3, 0.9, 0.5)
			amp = Vector2(0.4, 0.4)
		"asteroid":
			_spin = Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1))
			_model.scale *= randf_range(0.8, 1.3)
			radius = _model.scale.x * (1.95 if city else 1.05)
			amp = Vector2(1.0, 0.5)
		_:
			amp = Vector2(5.0, 2.0)


func _collect_meshes(n: Node) -> void:
	if n is MeshInstance3D:
		_meshes.append(n)
	for c in n.get_children():
		_collect_meshes(c)


func _process(delta: float) -> void:
	age += delta
	if kind == "kamikaze" and _kamikaze(delta):
		return
	var t := age + phase
	var off := Vector2.ZERO
	match pattern:
		0: off = Vector2(sin(t * 1.6) * amp.x, cos(t * 1.1) * amp.y)
		1: off = Vector2(sin(t * 2.4) * amp.x * 0.6, sin(t * 4.8) * amp.y * 0.5)
		2: off = Vector2(cos(t * 1.2) * amp.x, sin(t * 1.2) * amp.y)
		_: off = Vector2(sin(t * 0.7) * amp.x, 0.0)

	var z := position.z
	if holds and age < hold_time + 6.0:
		if z < hold_z:
			z = move_toward(z, hold_z, speed * delta * (1.0 + (hold_z - z) * 0.02))
		elif age > hold_time:
			z += speed * 1.8 * delta
	else:
		z += speed * delta
		if (kind == "interceptor" or kind == "raie") and player_ref != null:
			# Plongée vers le joueur.
			base = base.lerp(Vector2(player_ref.position.x, player_ref.position.y), delta * 0.8)
	position = Vector3(base.x + off.x, base.y + off.y, z)
	if kind == "sauteur":
		_jump()
	elif kind == "boss" and variant == KRAKEN:
		# Le Kraken monte des profondeurs pendant ses premières secondes.
		var rise := smoothstep(0.0, 6.0, age)
		position.y = lerpf(SEA_Y - 40.0, position.y, rise)
		if not _splashed and position.y > SEA_Y - 4.0:
			_splashed = true
			fire_requested.emit(self, "splash")

	if city:
		_ville(delta)
	if kind == "mine":
		_model.rotation += _spin * delta * (0.4 if city else 2.0)
		if city:
			# Le lustre s'écarte lentement avant d'éclater : aucun clignotement.
			_param("eclat", clampf(position.z * 0.004 + 0.064, 0.0, 0.08))
		elif position.z > -16.0:
			# Clignote de plus en plus vite avant d'exploser.
			_set_flash(int(age * (6.0 + (position.z + 16.0))) % 2 == 0)
		if position.z >= 0.0 and not detonated:
			detonated = true
			fire_requested.emit(self, "mine")
	elif city and kind == "boss":
		_colosse(delta)
	elif city and kind in ["cruiser", "miniboss", "turret", "minelayer"]:
		_model.rotation = Vector3(sin(t * 0.8) * 0.05, sin(t * 0.5) * 0.12, sin(t * 0.7) * 0.07)
	elif kind == "minelayer":
		_model.rotation.y += delta * 1.2
	elif kind == "turret":
		if player_ref != null:
			_model.rotation.y = lerp_angle(_model.rotation.y, clampf((player_ref.position.x - position.x) * -0.06, -0.6, 0.6), delta * 4.0)
	elif kind == "asteroid":
		_model.rotation += _spin * delta
	elif fairy and kind == "boss":
		# Le Dragon-Lune serpente, la tête suit le vaisseau du regard.
		Feerie.dragon_pose(_model, age)
		var tete := _model.get_node("tete") as Node3D
		if player_ref != null:
			tete.rotation = Vector3(clampf((player_ref.position.y - position.y) * 0.03, -0.4, 0.4), clampf((player_ref.position.x - position.x) * 0.03, -0.5, 0.5), sin(age * 0.9) * 0.15)
	elif fairy or (city and kind != "interceptor"):
		_model.rotation = Vector3(sin(t * 1.7) * 0.12, sin(t * 0.9) * 0.2, -cos(t * 1.6) * 0.3)
	elif kind == "drone":
		_model.rotation.z += delta * 3.0
		_model.rotation.x = sin(t * 2.0) * 0.3
	elif kind == "boss" and variant == 1:
		# La station tourne sur elle-même.
		_model.rotation.z += delta * 0.6
	elif kind == "boss" and variant == FINAL:
		_omega(delta)
	elif kind == "boss" and variant == KRAKEN:
		for k in _tentacles.size():
			_tentacles[k].rotation = Vector3(sin(age * 1.3 + k) * 0.25, cos(age * 0.9 + k * 1.7) * 0.2, sin(age * 1.1 + k * 0.8) * 0.3)
		_model.rotation.z = sin(age * 0.4) * 0.08
	elif kind == "raie":
		# Les ailes battent lentement.
		_model.rotation.z = sin(t * 2.0) * 0.35
		_model.scale.x = _model.scale.y * (1.0 + sin(t * 3.0) * 0.12)
	else:
		_model.rotation.z = -cos(t * 1.6) * 0.35

	if fire_rate > 0.0 and position.z > -110.0 and position.z < -12.0:
		_fire_timer -= delta
		if _fire_timer <= 0.0:
			_fire_timer = fire_rate * randf_range(0.8, 1.2)
			fire_requested.emit(self, kind)

	if flash > 0.0:
		flash -= delta
		if flash <= 0.0:
			_set_flash(false)


func hit(dmg: float) -> bool:
	if shielded > 0.0:
		return false
	hp -= dmg
	if flash <= 0.0:
		_set_flash(true)
	flash = 0.06
	return hp <= 0.0


func _set_flash(on: bool) -> void:
	if city:
		# Les gros sont touchés sans arrêt : un voile léger, jamais un clignotement blanc.
		_param("touche", (0.25 if kind in ["boss", "miniboss", "cruiser"] else 1.0) if on else 0.0)
		return
	for m in _meshes:
		m.material_overlay = _flash_mat() if on else null


## Réglage d'affiche posé sur toutes les pièces (alerte, touche, éclat).
func _param(nom: String, v: float) -> void:
	for m in _meshes:
		m.set_instance_shader_parameter(nom, v)


## Aéropolis : chaque machine annonce son tir (l'œil rougit), et ses panneaux se disjoignent avec les dégâts.
func _ville(delta: float) -> void:
	var a := 0.0
	if kind == "kamikaze":
		a = 1.0 if dashing else clampf((age - hold_time + 0.7) / 0.7, 0.0, 1.0) * float(position.z >= hold_z - 1.0)
	elif fire_rate > 0.0 and position.z > -110.0 and position.z < -12.0 and (kind != "boss" or awake()):
		a = clampf(1.0 - _fire_timer / minf(0.5, fire_rate * 0.6), 0.0, 1.0)
	if absf(a - _alerte) > 0.02:
		_alerte = a
		_param("alerte", a)
	if kind in ["cruiser", "boss", "miniboss"]:
		_param("eclat", 0.05 * (1.0 - hp / max_hp))
	if _tourne == null or player_ref == null:
		return
	var vers := player_ref.position - position
	match kind:
		"interceptor": _tourne.rotation.z += delta * 3.0
		"turret": _tourne.rotation.y = lerp_angle(_tourne.rotation.y, atan2(vers.x, vers.z), delta * 4.0)
		"miniboss": _tourne.rotation.z = lerp_angle(_tourne.rotation.z, clampf(-vers.x * 0.08, -1.3, 1.3), delta * 3.0)


## Le Colosse Zénith : il se dresse hors de la brume, ouvre son horloge (phase 2), puis fait basculer le jour (phase 3).
func _colosse(delta: float) -> void:
	position.y = lerpf(-62.0, position.y, smoothstep(0.0, 5.5, age))
	_phases()
	shielded = maxf(shielded - delta, 0.0)
	_ouvre = move_toward(_ouvre, 1.0 if stage == 2 else 0.0, delta * 0.8)
	var vise := Vector2.ZERO
	if player_ref != null:
		vise = Vector2(player_ref.position.x - position.x, player_ref.position.y - position.y)
	Affiche.colosse_pose(_model, age, vise, stage, _ouvre)


## Le Colosse ne tire ni pendant son lever, ni pendant ses changements de phase.
func awake() -> bool:
	return age >= 6.0 and shielded <= 0.0


## Un tir qui touche l'horloge ouverte fait double dégât.
func weak_spot(at: Vector3) -> bool:
	return city and kind == "boss" and _ouvre > 0.8 and Vector2(at.x - position.x, at.y - position.y + 3.4).length() < 3.6


static var _flash_material: StandardMaterial3D


static func _flash_mat() -> StandardMaterial3D:
	if _flash_material == null:
		_flash_material = StandardMaterial3D.new()
		_flash_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_flash_material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_flash_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_flash_material.albedo_color = Color(0.45, 0.3, 0.2, 1.0)
	return _flash_material


## Oméga : la couronne tourne de plus en plus vite, et la bête change de phase à 2/3 et 1/3 de vie.
func _phases() -> void:
	var want := 1 + int(hp < max_hp * 0.66) + int(hp < max_hp * 0.33)
	if want > stage:
		stage = want
		shielded = 2.5
		amp = Vector2(8.0, 2.5) if stage == 2 else Vector2(10.0, 3.5)
		fire_requested.emit(self, "omega_stage")


func _omega(delta: float) -> void:
	_phases()
	if _crown != null:
		_crown.rotation.z += delta * (0.25 + 0.45 * (stage - 1)) * (3.0 if shielded > 0.0 else 1.0)
	_model.rotation.z = sin(age * 0.5) * 0.12
	if shielded > 0.0:
		shielded -= delta
		_set_flash(int(age * 10.0) % 2 == 0)
		if shielded <= 0.0:
			_set_flash(false)


## Sauteur : jaillit de la mer en arc devant le joueur, tire au sommet, et replonge.
func _jump() -> void:
	var frac := clampf((position.z + 140.0) / 120.0, 0.0, 1.0)
	position.y = SEA_Y - 4.0 + (base.y - SEA_Y + 10.0) * sin(PI * frac)
	_model.rotation.x = lerpf(0.9, -0.9, frac)
	if not _splashed and frac > 0.04:
		_splashed = true
		fire_requested.emit(self, "splash")
	if not _jump_fired and frac > 0.5:
		_jump_fired = true
		fire_requested.emit(self, "sauteur")
	if frac >= 1.0 and not detonated:
		detonated = true
		fire_requested.emit(self, "dive")


## Positions des bouts de griffes (canons) du boss final ; du Colosse : les doigts, puis les lames de l'auréole.
func tips() -> Array[Vector3]:
	var r: Array[Vector3] = []
	if kind == "boss" and variant == COLOSSE:
		for nom in ["main_g", "main_d"]:
			var m := _model.get_node("corps/" + nom) as Node3D
			for k in 4:
				r.append(m.global_transform * Vector3(-1.35 + k * 0.9, 6.2, 0.4))
		var au := _model.get_node("corps/aureole") as Node3D
		for k in 13:
			var a := PI * (k + 0.5) / 13.0
			r.append(au.global_transform * Vector3(cos(a) * 16.5, sin(a) * 16.5, 0.5))
		return r
	for t in _tips:
		r.append(t.global_position)
	return r


## Kamikaze : après la mise en place, fonce en ligne droite là où était le joueur.
func _kamikaze(delta: float) -> bool:
	if not dashing and age > hold_time and position.z >= hold_z - 1.0:
		dashing = true
		var target := player_ref.position if player_ref != null else Vector3.ZERO
		dash_vel = (target - position).normalized() * speed * 2.4
		_set_flash(false)
	if not dashing:
		if age > hold_time - 0.7 and position.z >= hold_z - 1.0:
			_set_flash(int(age * 14.0) % 2 == 0)
		return false
	position += dash_vel * delta
	_model.rotation.z += delta * 10.0
	if flash > 0.0:
		flash -= delta
		if flash <= 0.0:
			_set_flash(false)
	return true
