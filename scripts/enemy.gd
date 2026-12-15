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
}

## Un boss différent par secteur : modèle, échelle, inclinaison, pv, rayon, nom.
const BOSSES := [
	{"model": preload("res://assets/models/enemy_mothership.glb"), "scale": 1.5, "tilt": -55.0, "hp": 1600.0, "radius": 11.0, "name": "VAISSEAU AMIRAL"},
	{"model": preload("res://assets/models/boss_station.glb"), "scale": 1.35, "tilt": 0.0, "hp": 2200.0, "radius": 10.0, "name": "STATION ANNEAU"},
	{"model": preload("res://assets/models/boss_leviathan.glb"), "scale": 1.3, "tilt": -50.0, "hp": 2800.0, "radius": 12.0, "name": "LÉVIATHAN"},
]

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
	if kind in ["boss", "cruiser", "miniboss", "turret", "minelayer"]:
		# Les gros vaisseaux s'inclinent pour montrer leur pont au joueur.
		var tilt_deg := -35.0
		if kind == "boss":
			tilt_deg = BOSSES[variant]["tilt"]
		elif kind == "turret":
			tilt_deg = -25.0
		elif kind == "minelayer":
			tilt_deg = 50.0
		tilt.rotation.x = deg_to_rad(tilt_deg)
	var scene: PackedScene = BOSSES[variant]["model"] if kind == "boss" else MODELS[kind]
	_model = scene.instantiate()
	_model.scale = Vector3.ONE * s[4]
	tilt.add_child(_model)
	if kind != "asteroid" and kind != "mine":
		# Les modèles regardent vers -Z : on les retourne face au joueur.
		pivot.rotation.y = PI
	_collect_meshes(_model)
	match kind:
		"cruiser", "boss":
			holds = true
			hold_z = -36.0 if kind == "cruiser" else -52.0
			hold_time = 14.0 if kind == "cruiser" else 9999.0
			amp = Vector2(5.0, 1.5) if kind == "cruiser" else Vector2(8.0, 2.5)
		"interceptor":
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
		"mine":
			_spin = Vector3(1.3, 0.9, 0.5)
			amp = Vector2(0.4, 0.4)
		"asteroid":
			_spin = Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1))
			_model.scale *= randf_range(0.8, 1.3)
			radius = _model.scale.x * 1.05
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
		if kind == "interceptor" and player_ref != null:
			# Plongée vers le joueur.
			base = base.lerp(Vector2(player_ref.position.x, player_ref.position.y), delta * 0.8)
	position = Vector3(base.x + off.x, base.y + off.y, z)

	if kind == "mine":
		_model.rotation += _spin * delta * 2.0
		if position.z > -16.0:
			# Clignote de plus en plus vite avant d'exploser.
			_set_flash(int(age * (6.0 + (position.z + 16.0))) % 2 == 0)
		if position.z >= 0.0 and not detonated:
			detonated = true
			fire_requested.emit(self, "mine")
	elif kind == "minelayer":
		_model.rotation.y += delta * 1.2
	elif kind == "turret":
		if player_ref != null:
			_model.rotation.y = lerp_angle(_model.rotation.y, clampf((player_ref.position.x - position.x) * -0.06, -0.6, 0.6), delta * 4.0)
	elif kind == "asteroid":
		_model.rotation += _spin * delta
	elif kind == "drone":
		_model.rotation.z += delta * 3.0
		_model.rotation.x = sin(t * 2.0) * 0.3
	elif kind == "boss" and variant == 1:
		# La station tourne sur elle-même.
		_model.rotation.z += delta * 0.6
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
	hp -= dmg
	if flash <= 0.0:
		_set_flash(true)
	flash = 0.06
	return hp <= 0.0


func _set_flash(on: bool) -> void:
	for m in _meshes:
		m.material_overlay = _flash_mat() if on else null


static var _flash_material: StandardMaterial3D


static func _flash_mat() -> StandardMaterial3D:
	if _flash_material == null:
		_flash_material = StandardMaterial3D.new()
		_flash_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_flash_material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_flash_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_flash_material.albedo_color = Color(0.45, 0.3, 0.2, 1.0)
	return _flash_material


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
