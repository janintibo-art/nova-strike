class_name Fx
extends RefCounted
## Explosions et étincelles.


static func explosion(parent: Node, pos: Vector3, size: float = 1.0, color: Color = Color(3.5, 1.6, 0.5)) -> void:
	# La position est donnée avant l'entrée dans la scène, sinon les particules
	# partent du centre du monde pendant la première image.
	var root := Node3D.new()
	root.position = pos
	parent.add_child(root)

	var fire := _burst(int(40 * size), 0.9, 6.0 * size, 14.0 * size, 1.2 * size, 2.4 * size, color)
	root.add_child(fire)
	var sparks := _burst(int(30 * size), 0.6, 15.0 * size, 30.0 * size, 0.15, 0.3, Color(4, 3, 2))
	root.add_child(sparks)
	var smoke := _burst(int(12 * size), 1.6, 1.0 * size, 4.0 * size, 2.0 * size, 3.5 * size, Color(0.35, 0.3, 0.4))
	root.add_child(smoke)

	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.6, 0.25)
	light.light_energy = 8.0 * size
	light.omni_range = 14.0 * size
	root.add_child(light)
	var tw := root.create_tween()
	tw.tween_property(light, "light_energy", 0.0, 0.5)
	tw.tween_interval(1.4)
	tw.tween_callback(root.queue_free)


static func sparks(parent: Node, pos: Vector3, color: Color = Color(3, 2.5, 1.5)) -> void:
	var p := _burst(10, 0.3, 6.0, 14.0, 0.12, 0.25, color)
	p.position = pos
	parent.add_child(p)
	var tw := p.create_tween()
	tw.tween_interval(0.6)
	tw.tween_callback(p.queue_free)


static func _burst(amount: int, life: float, vmin: float, vmax: float, smin: float, smax: float, color: Color) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = max(amount, 4)
	p.lifetime = life
	p.one_shot = true
	p.explosiveness = 0.95
	p.local_coords = false
	p.direction = Vector3(0, 0, 1)
	p.spread = 180.0
	p.gravity = Vector3.ZERO
	p.damping_min = vmin * 0.8
	p.damping_max = vmin * 1.2
	p.initial_velocity_min = vmin
	p.initial_velocity_max = vmax
	p.scale_amount_min = smin
	p.scale_amount_max = smax
	var curve := Curve.new()
	curve.add_point(Vector2(0, 0.6))
	curve.add_point(Vector2(0.2, 1.0))
	curve.add_point(Vector2(1, 0.2))
	p.scale_amount_curve = curve
	var grad := Gradient.new()
	grad.set_color(0, Color(1, 1, 1, 1))
	grad.add_point(0.4, Color(1, 0.55, 0.25, 0.8))
	grad.set_color(grad.get_point_count() - 1, Color(0.3, 0.05, 0.05, 0))
	p.color_ramp = grad
	var q := QuadMesh.new()
	q.material = Res.additive_mat(color)
	p.mesh = q
	p.emitting = true
	return p
