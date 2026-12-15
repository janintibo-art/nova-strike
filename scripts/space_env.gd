class_name SpaceEnv
extends Node3D
## Décor spatial : ciel procédural, soleil, planètes lointaines,
## astéroïdes de fond et poussière qui défile pour donner la vitesse.

const SKY_SHADER := preload("res://shaders/space_sky.gdshader")
const PLANET_SHADER := preload("res://shaders/planet.gdshader")
const ATMO_SHADER := preload("res://shaders/atmosphere.gdshader")
const RING_SHADER := preload("res://shaders/ring.gdshader")
const ASTEROID_SCENE := preload("res://assets/models/asteroid.glb")

## Direction vers le soleil (devant, en haut à gauche).
var sun_dir := Vector3(-0.55, 0.32, -1.0).normalized()
var planets: Array[Node3D] = []
var _rocks: Array[Node3D] = []
var _dust: CPUParticles3D


func _ready() -> void:
	_make_environment()
	_make_lights()
	_make_planets()
	_make_background_rocks()
	_make_dust()


func _make_environment() -> void:
	var sky_mat := ShaderMaterial.new()
	sky_mat.shader = SKY_SHADER
	var sky := Sky.new()
	sky.sky_material = sky_mat
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	sky.process_mode = Sky.PROCESS_MODE_QUALITY

	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.16, 0.18, 0.3)
	env.ambient_light_energy = 0.55
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.05
	env.tonemap_white = 6.0
	env.glow_enabled = true
	env.glow_intensity = 0.45
	env.glow_strength = 0.9
	env.glow_bloom = 0.0
	env.glow_hdr_threshold = 1.2
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	env.set_glow_level(0, 0.0)
	env.set_glow_level(1, 0.4)
	env.set_glow_level(2, 0.6)
	env.set_glow_level(3, 0.5)
	env.set_glow_level(4, 0.3)
	env.set_glow_level(5, 0.15)
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.15
	env.adjustment_contrast = 1.05

	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)


func _make_lights() -> void:
	var sun := DirectionalLight3D.new()
	sun.name = "Soleil"
	sun.light_color = Color(1.0, 0.9, 0.78)
	sun.light_energy = 1.6
	sun.shadow_enabled = not OS.has_feature("mobile")
	sun.directional_shadow_max_distance = 80.0
	add_child(sun)
	sun.look_at_from_position(Vector3.ZERO, -sun_dir, Vector3.UP)

	var fill := DirectionalLight3D.new()
	fill.name = "Contre-jour"
	fill.light_color = Color(0.35, 0.5, 1.0)
	fill.light_energy = 0.45
	fill.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	add_child(fill)
	fill.look_at_from_position(Vector3.ZERO, Vector3(0.3, -0.6, -1.0), Vector3.UP)


func _planet(radius: float, pos: Vector3, params: Dictionary, atmo: Color, atmo_i: float) -> Node3D:
	var root := Node3D.new()
	root.position = pos
	add_child(root)

	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 96
	mesh.rings = 48
	var mat := ShaderMaterial.new()
	mat.shader = PLANET_SHADER
	for k in params:
		mat.set_shader_parameter(k, params[k])
	mat.set_shader_parameter("sun_dir", sun_dir)
	var body := MeshInstance3D.new()
	body.mesh = mesh
	body.material_override = mat
	body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.rotation = Vector3(randf() * 0.4, randf() * TAU, 0.3)
	root.add_child(body)

	var amesh := SphereMesh.new()
	amesh.radius = radius * 1.06
	amesh.height = radius * 2.12
	amesh.radial_segments = 96
	amesh.rings = 48
	var amat := ShaderMaterial.new()
	amat.shader = ATMO_SHADER
	amat.set_shader_parameter("atmo_color", atmo)
	amat.set_shader_parameter("intensity", atmo_i)
	amat.set_shader_parameter("sun_dir", sun_dir)
	var atmo_mi := MeshInstance3D.new()
	atmo_mi.mesh = amesh
	atmo_mi.material_override = amat
	atmo_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(atmo_mi)
	root.set_meta("body", body)
	planets.append(root)
	return root


func _make_planets() -> void:
	# Planète tellurique bleue, en bas à droite, avec lumières des villes.
	_planet(260.0, Vector3(-560, -330, -1500), {
		"color_low": Color(0.03, 0.12, 0.38),
		"color_mid": Color(0.18, 0.38, 0.16),
		"color_high": Color(0.62, 0.52, 0.38),
		"seed": 2.0, "detail": 2.6, "night_strength": 0.7,
	}, Color(0.3, 0.6, 1.0), 3.0)

	# Géante gazeuse orangée avec anneaux, en haut à gauche.
	var giant := _planet(420.0, Vector3(1500, 640, -3000), {
		"color_low": Color(0.55, 0.3, 0.14),
		"color_mid": Color(0.9, 0.72, 0.48),
		"color_high": Color(1.0, 0.92, 0.8),
		"gas_giant": true, "seed": 5.0, "detail": 1.5,
	}, Color(1.0, 0.7, 0.4), 1.6)
	var ring := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(2000, 2000)
	ring.mesh = plane
	var rmat := ShaderMaterial.new()
	rmat.shader = RING_SHADER
	rmat.set_shader_parameter("inner", 0.5)
	rmat.set_shader_parameter("outer", 0.97)
	ring.material_override = rmat
	ring.rotation = Vector3(0.4, 0.0, 0.35)
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	giant.add_child(ring)

	# Petite lune rouge, lointaine.
	_planet(70.0, Vector3(420, -60, -2100), {
		"color_low": Color(0.35, 0.1, 0.06),
		"color_mid": Color(0.6, 0.25, 0.12),
		"color_high": Color(0.85, 0.6, 0.45),
		"seed": 9.0, "detail": 4.0,
	}, Color(1.0, 0.45, 0.3), 1.2)


func _make_background_rocks() -> void:
	for i in 26:
		var r: Node3D = ASTEROID_SCENE.instantiate()
		var s := randf_range(1.5, 7.0)
		r.scale = Vector3.ONE * s
		r.position = _random_rock_pos(randf_range(-700.0, -80.0))
		r.rotation = Vector3(randf() * TAU, randf() * TAU, randf() * TAU)
		r.set_meta("spin", Vector3(randf_range(-0.4, 0.4), randf_range(-0.4, 0.4), 0.0))
		add_child(r)
		_rocks.append(r)


func _random_rock_pos(z: float) -> Vector3:
	var a := randf() * TAU
	var d := randf_range(55.0, 170.0)
	return Vector3(cos(a) * d, sin(a) * d * 0.6, z)


func _make_dust() -> void:
	_dust = CPUParticles3D.new()
	_dust.amount = 400
	_dust.lifetime = 2.4
	_dust.preprocess = 2.4
	_dust.local_coords = false
	_dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_dust.emission_box_extents = Vector3(70, 40, 10)
	_dust.position = Vector3(0, 0, -170)
	_dust.direction = Vector3(0, 0, 1)
	_dust.spread = 0.0
	_dust.gravity = Vector3.ZERO
	_dust.initial_velocity_min = 70.0
	_dust.initial_velocity_max = 110.0
	var m := BoxMesh.new()
	m.size = Vector3(0.04, 0.04, 2.2)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.7, 0.8, 1.0, 0.55)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.material = mat
	_dust.mesh = m
	add_child(_dust)


func _process(delta: float) -> void:
	for r in _rocks:
		r.position.z += 18.0 * delta * (1.0 + r.scale.x * 0.05)
		var spin: Vector3 = r.get_meta("spin")
		r.rotation += spin * delta
		if r.position.z > 10.0:
			r.position = _random_rock_pos(-700.0)
	for p in planets:
		var body: Node3D = p.get_meta("body")
		body.rotate_y(delta * 0.01)
		p.position.z += delta * 2.0
