class_name Player
extends Node3D
## Vaisseau du joueur : déplacement dans le plan de jeu, inclinaison,
## flammes des réacteurs, bouclier et clignotement d'invincibilité.

const MODEL := preload("res://assets/models/player_ship.glb")
const BOUNDS := Vector2(12.5, 7.0)
## Avancer / reculer : profondeur permise (z), devant (négatif) et derrière.
const DEPTH := Vector2(-12.0, 3.0)
const SPEED := 16.0
const DEPTH_SPEED := 13.0

var velocity := Vector2.ZERO
var velocity_z := 0.0
var radius := 0.9
var invulnerable := 0.0
var _model: Node3D
var _shield: MeshInstance3D
var _shield_mat: StandardMaterial3D
var _shield_flash := 0.0
var _engine_lights: Array[OmniLight3D] = []
## Tonneau : rotation complète sur l'axe du vaisseau, avec un écart sur le côté.
const ROLL_TIME := 0.65
var roll_angle := 0.0
## Vue cockpit (VR Extrême) : le vaisseau est caché, on est dedans.
var cockpit := false


func set_cockpit(on: bool) -> void:
	if on == cockpit:
		return
	cockpit = on
	_model.visible = not on
	for l in _engine_lights:
		l.visible = not on
var _roll_t := 0.0
var _roll_dir := 1.0
var _roll_cool := 0.0


func is_rolling() -> bool:
	return _roll_t > 0.0


## Lance un tonneau vers la gauche (-1) ou la droite (+1). Rend faux s'il est encore en recharge.
func barrel_roll(dir: float) -> bool:
	if _roll_t > 0.0 or _roll_cool > 0.0:
		return false
	_roll_dir = -1.0 if dir < 0.0 else 1.0
	_roll_t = ROLL_TIME
	_roll_cool = ROLL_TIME + 0.6
	invulnerable = maxf(invulnerable, ROLL_TIME)
	return true


func _ready() -> void:
	_model = MODEL.instantiate()
	add_child(_model)
	for side in [-1.0, 1.0]:
		var flame := _engine_flame()
		flame.position = Vector3(0.62 * side, -0.02, 1.62)
		_model.add_child(flame)
		var l := OmniLight3D.new()
		l.light_color = Color(0.35, 0.65, 1.0)
		l.light_energy = 1.0
		l.omni_range = 3.0
		l.position = Vector3(0.62 * side, 0, 2.2)
		_model.add_child(l)
		_engine_lights.append(l)

	_shield = MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 2.6
	sm.height = 3.0
	_shield.mesh = sm
	_shield_mat = StandardMaterial3D.new()
	_shield_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_shield_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_shield_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_shield_mat.albedo_color = Color(0.3, 0.8, 2.0, 0.0)
	_shield_mat.rim_enabled = true
	_shield.material_override = _shield_mat
	_shield.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_shield)


## Aéropolis : flammes en aplat turquoise (une lueur additive disparaît sur un ciel crème).
func flat_flames(on: bool) -> void:
	for p in _flames:
		if not p.has_meta("mesh"):
			p.set_meta("mesh", p.mesh)
			p.set_meta("ramp", p.color_ramp)
		if on:
			var s := SphereMesh.new()
			s.radius = 0.5
			s.height = 1.0
			s.radial_segments = 8
			s.rings = 4
			p.mesh = s
			p.material_override = Affiche.plat(Color("7FE9DC"))
			p.color_ramp = null
		else:
			p.mesh = p.get_meta("mesh")
			p.material_override = null
			p.color_ramp = p.get_meta("ramp")


var _flames: Array[CPUParticles3D] = []


func _engine_flame() -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = 28
	p.lifetime = 0.16
	p.local_coords = false
	p.direction = Vector3(0, 0, 1)
	p.spread = 6.0
	p.gravity = Vector3.ZERO
	p.initial_velocity_min = 9.0
	p.initial_velocity_max = 12.0
	p.scale_amount_min = 0.22
	p.scale_amount_max = 0.32
	var curve := Curve.new()
	curve.add_point(Vector2(0, 1))
	curve.add_point(Vector2(1, 0.1))
	p.scale_amount_curve = curve
	var grad := Gradient.new()
	grad.set_color(0, Color(0.85, 0.92, 1, 0.85))
	grad.set_color(1, Color(0.1, 0.3, 1.0, 0))
	p.color_ramp = grad
	var q := QuadMesh.new()
	q.size = Vector2(0.55, 0.55)
	q.material = Res.additive_mat(Color(0.18, 0.4, 0.95))
	p.mesh = q
	_flames.append(p)
	return p


func move(input: Vector2, delta: float, depth: float = 0.0) -> void:
	var target := input.limit_length(1.0) * SPEED
	velocity = velocity.lerp(target, clampf(delta * 9.0, 0.0, 1.0))
	position.x = clampf(position.x + velocity.x * delta, -BOUNDS.x, BOUNDS.x)
	position.y = clampf(position.y + velocity.y * delta, -BOUNDS.y, BOUNDS.y)
	_move_depth(clampf(depth, -1.0, 1.0) * DEPTH_SPEED, delta)
	_bank()


## depth > 0 : avancer (vers les ennemis), < 0 : reculer.
func _move_depth(speed: float, delta: float) -> void:
	velocity_z = lerpf(velocity_z, -speed, clampf(delta * 7.0, 0.0, 1.0))
	position.z = clampf(position.z + velocity_z * delta, DEPTH.x, DEPTH.y)


## Profondeur visée (pilotage à la main) : le vaisseau avance quand la main avance.
func move_depth_to(z: float, delta: float) -> void:
	z = clampf(z, DEPTH.x, DEPTH.y)
	position.z = move_toward(position.z, z, DEPTH_SPEED * 1.6 * delta)


## Déplacement direct vers un point (pilotage au doigt ou à la manette VR).
func move_to(target: Vector2, delta: float) -> void:
	target.x = clampf(target.x, -BOUNDS.x, BOUNDS.x)
	target.y = clampf(target.y, -BOUNDS.y, BOUNDS.y)
	var cur := Vector2(position.x, position.y)
	var nxt := cur.move_toward(target, SPEED * 1.6 * delta)
	velocity = (nxt - cur) / maxf(delta, 0.0001)
	position.x = nxt.x
	position.y = nxt.y
	_bank()


func _bank() -> void:
	if _roll_t > 0.0:
		return
	_model.rotation.z = lerp_angle(_model.rotation.z, -velocity.x * 0.045, 0.2)
	_model.rotation.x = lerp_angle(_model.rotation.x, velocity.y * 0.025 + velocity_z * 0.012, 0.2)


func _process(delta: float) -> void:
	_roll_cool -= delta
	if _roll_t > 0.0:
		_roll_t -= delta
		var k := 1.0 - maxf(_roll_t, 0.0) / ROLL_TIME
		# Accélère puis ralentit : un tour complet.
		roll_angle = -_roll_dir * TAU * (k * k * (3.0 - 2.0 * k))
		_model.rotation.z = roll_angle
		position.x = clampf(position.x + _roll_dir * 14.0 * delta * sin(k * PI) * 1.6, -BOUNDS.x, BOUNDS.x)
		if _roll_t <= 0.0:
			roll_angle = 0.0
	if invulnerable > 0.0:
		invulnerable -= delta
		_model.visible = (fmod(invulnerable, 0.16) > 0.06 or invulnerable <= 0.0 or _roll_t > 0.0) and not cockpit
	if _shield_flash > 0.0:
		_shield_flash -= delta
	_shield_mat.albedo_color.a = clampf(_shield_flash * 2.0, 0.0, 0.8)
	var flick := 0.9 + sin(Time.get_ticks_msec() * 0.05) * 0.2
	for l in _engine_lights:
		l.light_energy = flick


func shield_hit() -> void:
	_shield_flash = 0.5


## Points de départ des tirs, dans le repère du monde.
func muzzle(offset_x: float) -> Vector3:
	# En vue cockpit, les canons tirent sous le regard et plus loin devant (pas de tir dans les yeux).
	if cockpit:
		return global_position + Vector3(offset_x * 1.2, -0.9, -4.0)
	return global_position + Vector3(offset_x, 0.0, -2.2)
