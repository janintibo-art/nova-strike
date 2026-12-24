class_name Projectile
extends Node3D
## Tir du joueur ou d'un ennemi. Le jeu teste les collisions par segment
## (position précédente vers position actuelle) pour ne rien traverser.

var velocity := Vector3.ZERO
var damage := 1.0
var radius := 0.35
var from_player := true
var life := 3.0
var homing_target: Node3D = null
var turn_rate := 4.0
var prev_position := Vector3.ZERO
var spin_node: Node3D = null


static func make_laser(color: Color, length: float = 1.8, thickness: float = 0.09) -> Projectile:
	var p := Projectile.new()
	var mi := MeshInstance3D.new()
	mi.mesh = Res.capsule(thickness, length)
	if Affiche.on:
		# Aéropolis : fuseaux turquoise cernés de noir (les tirs ennemis sont ronds et rouges).
		mi.material_override = Affiche.plat(Affiche.TURQUOISE, 0.05)
		mi.scale = Vector3(1.3, 1.35, 1.3)
	else:
		mi.material_override = Feerie.mat(color.lerp(Color.WHITE, 0.45), 0.6) if Feerie.on else Res.glow_mat(color, 2.2)
	if Feerie.on:
		mi.scale = Vector3(1.7, 1.0, 1.7)
	mi.rotation.x = PI / 2.0
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.add_child(mi)
	return p


static func make_orb(color: Color, size: float = 0.35) -> Projectile:
	var p := Projectile.new()
	if Affiche.on:
		p.add_child(Affiche.cocarde(size * 1.3))
		p.radius = size
		return p
	if Feerie.on:
		# Luméria : les tirs ennemis sont des étoiles qui tournent, cernées d'encre.
		var st := Feerie.piece("etoile", Feerie.mat(color.lerp(Color.WHITE, 0.2), 0.5))
		st.scale = Vector3.ONE * size * 1.7
		st.rotation.z = randf() * TAU
		p.add_child(st)
		p.spin_node = st
		p.radius = size
		return p
	var core := MeshInstance3D.new()
	core.mesh = Res.sphere(size * 0.55)
	core.material_override = Res.glow_mat(Color(1, 1, 1), 2.2)
	core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.add_child(core)
	var halo := MeshInstance3D.new()
	halo.mesh = Res.sphere(size)
	halo.material_override = Res.glow_mat(color, 2.4)
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	halo.transparency = 0.35
	p.add_child(halo)
	p.radius = size
	return p


static func make_missile(small: bool = false) -> Projectile:
	var p := Projectile.new()
	var body := MeshInstance3D.new()
	body.mesh = Res.capsule(0.12, 0.9)
	body.material_override = Res.glow_mat(Color(1.0, 0.85, 0.5), 1.2)
	body.rotation.x = PI / 2.0
	p.add_child(body)
	var trail := CPUParticles3D.new()
	trail.amount = 24
	trail.lifetime = 0.35
	trail.local_coords = false
	trail.gravity = Vector3.ZERO
	trail.initial_velocity_min = 0.5
	trail.initial_velocity_max = 1.5
	trail.scale_amount_min = 0.15 if small else 0.3
	trail.scale_amount_max = 0.25 if small else 0.5
	var q := QuadMesh.new()
	q.size = Vector2(1, 1)
	q.material = Res.additive_mat(Color(1.6, 0.75, 0.25))
	trail.mesh = q
	var grad := Gradient.new()
	grad.set_color(0, Color(1, 1, 1, 1))
	grad.set_color(1, Color(1, 0.2, 0.05, 0))
	trail.color_ramp = grad
	if Affiche.on:
		# Torpille d'or et traits de vitesse.
		body.mesh = Affiche.mesh("torpille")
		body.material_override = Affiche.mat("objet")
		body.rotation = Vector3(0, PI, 0)
		body.scale = Vector3.ONE * 1.5
		trail.mesh = Res.capsule(0.12, 1.6)
		trail.material_override = Affiche.plat(Color("FBF3DF"))
		trail.color_ramp = null
		trail.amount = 6
		trail.direction = Vector3(0, 0, 1)
		trail.spread = 0.0
		trail.initial_velocity_min = 4.0
		trail.initial_velocity_max = 6.0
		trail.particle_flag_align_y = true
	if Feerie.on:
		# Traînée de pétales.
		body.material_override = Feerie.mat(Feerie.ROSE, 0.4)
		trail.mesh = Feerie.mesh("petale")
		trail.material_override = Feerie.mat(Color(1.0, 0.75, 0.85), 0.2, false)
		trail.color_ramp = null
		trail.amount = 10
		trail.angular_velocity_max = 300.0
	p.add_child(trail)
	p.turn_rate = 6.0
	p.radius = 0.4
	return p


func _process(delta: float) -> void:
	prev_position = global_position
	if homing_target != null:
		if is_instance_valid(homing_target) and homing_target.is_inside_tree():
			var want := (homing_target.global_position - global_position).normalized() * velocity.length()
			velocity = velocity.lerp(want, clampf(turn_rate * delta, 0.0, 1.0))
		else:
			homing_target = null
	global_position += velocity * delta
	if velocity.length_squared() > 0.01:
		look_at(global_position + velocity, Vector3.UP)
	if spin_node != null:
		spin_node.rotation.z += delta * 5.0
	life -= delta
	if life <= 0.0:
		queue_free()


## Distance minimale entre le trajet de cette frame et un point.
func segment_distance(point: Vector3) -> float:
	var a := prev_position
	var b := global_position
	var ab := b - a
	var l2 := ab.length_squared()
	if l2 < 0.0001:
		return a.distance_to(point)
	var t := clampf((point - a).dot(ab) / l2, 0.0, 1.0)
	return (a + ab * t).distance_to(point)
