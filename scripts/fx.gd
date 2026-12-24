class_name Fx
extends RefCounted
## Explosions et étincelles.


static func explosion(parent: Node, pos: Vector3, size: float = 1.0, color: Color = Color(3.5, 1.6, 0.5)) -> void:
	if Feerie.on:
		_petals(parent, pos, size)
		return
	if Affiche.on:
		_astre(parent, pos, size)
		return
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
	light.light_energy = 5.0 * size
	light.omni_range = 14.0 * size
	root.add_child(light)
	var tw := root.create_tween()
	tw.tween_property(light, "light_energy", 0.0, 0.5)
	tw.tween_interval(1.4)
	tw.tween_callback(root.queue_free)


## Luméria : pas de feu ni de fumée. La créature est délivrée du sortilège : pétales et graines.
## (Pas d'étoiles ici : sur Luméria, une étoile est un tir ennemi.)
static func _petals(parent: Node, pos: Vector3, size: float) -> void:
	var root := Node3D.new()
	root.position = pos
	parent.add_child(root)
	for kind in [["petale", 16, 1.5, 9.0, 0.45], ["petale", 8, 1.0, 15.0, 0.3], ["graine", 5, 0.8, 5.0, 0.35]]:
		var p := _burst(mini(int(kind[1] * (0.6 + size * 0.5)), 60), kind[2], kind[3] * 0.4 * sqrt(size), kind[3] * 1.5 * sqrt(size),
			kind[4] * 0.6 * sqrt(size), kind[4] * 1.5 * sqrt(size), Color.WHITE)
		p.mesh = Feerie.mesh(kind[0])
		p.material_override = Feerie.mat(Color.WHITE, 0.25, false)
		p.gravity = Vector3(0, -3.0, 0)
		p.angle_min = -180.0
		p.angle_max = 180.0
		p.angular_velocity_min = -260.0
		p.angular_velocity_max = 260.0
		p.color_ramp = null
		if kind[0] == "petale":
			var g := Gradient.new()
			g.set_color(0, Feerie.ROSE)
			g.set_color(1, Feerie.OR)
			g.add_point(0.35, Feerie.LILAS)
			g.add_point(0.7, Feerie.MENTHE)
			p.color_initial_ramp = g
		root.add_child(p)
	var tw := root.create_tween()
	tw.tween_interval(1.9)
	tw.tween_callback(root.queue_free)


## Aéropolis : une étoile plate s'ouvre et se referme, puis une poignée de confettis. Ni feu, ni fumée.
static func _astre(parent: Node, pos: Vector3, size: float) -> void:
	var root := Node3D.new()
	root.position = pos
	parent.add_child(root)
	var e := Affiche.piece("astre", "objet")
	e.position.z = -1.5
	e.rotation.z = randf() * TAU
	e.scale = Vector3.ONE * 0.05
	root.add_child(e)
	var r := 2.6 * sqrt(size) + size * 0.6
	var tw := root.create_tween()
	tw.tween_property(e, "scale", Vector3.ONE * r, 0.12).set_ease(Tween.EASE_OUT)
	tw.tween_property(e, "scale", Vector3(r, r, r) * 0.02, 0.35).set_ease(Tween.EASE_IN)
	tw.tween_callback(e.hide)
	tw.tween_interval(1.0)
	tw.tween_callback(root.queue_free)
	root.add_child(_confettis(mini(int(8 + size * 5.0), 40), 1.3, 6.0 * sqrt(size), 0.55))


static func _confettis(nb: int, vie: float, v: float, taille: float) -> CPUParticles3D:
	var p := _burst(nb, vie, v * 0.4, v * 1.6, taille * 0.6, taille * 1.2, Color.WHITE)
	p.mesh = Affiche.mesh("losange")
	p.material_override = Affiche.plat(Color("E2B04A")) if nb % 2 == 0 else Affiche.plat(Color("FBF3DF"))
	p.gravity = Vector3(0, -4.0, 0)
	p.angle_min = -180.0
	p.angle_max = 180.0
	p.angular_velocity_min = -300.0
	p.angular_velocity_max = 300.0
	p.color_ramp = null
	return p


static func sparks(parent: Node, pos: Vector3, color: Color = Color(3, 2.5, 1.5)) -> void:
	var p := _burst(10, 0.3, 6.0, 14.0, 0.12, 0.25, color)
	if Feerie.on:
		p.amount = 5
		p.mesh = Feerie.mesh("petale")
		p.material_override = Feerie.mat(Color.WHITE, 0.4, false)
		p.color_ramp = null
	if Affiche.on:
		p.queue_free()
		p = _confettis(5, 0.3, 7.0, 0.3)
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
