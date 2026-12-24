class_name PowerUp
extends Node3D
## Bonus lâché par les ennemis : W = arme, S = bouclier, N = super tir,
## C = cristal de crédits (dépensés à la boutique entre les secteurs).

const COLORS := {
	"W": Color(0.3, 0.7, 1.0),
	"S": Color(0.3, 1.0, 0.45),
	"N": Color(1.0, 0.75, 0.2),
	"C": Color(1.0, 0.82, 0.25),
}

var kind := "W"
var radius := 1.4
var value := 0
var age := 0.0
var drift := Vector3.ZERO
var _ring: MeshInstance3D


## Cristal de crédits : petit losange doré, sans lumière (il peut y en avoir beaucoup).
func setup_gem(pos: Vector3, p_value: int) -> void:
	kind = "C"
	value = p_value
	position = pos
	radius = 0.8
	drift = Vector3(randf_range(-1, 1), randf_range(-0.6, 1), randf_range(-0.5, 0.5)).normalized() * randf_range(4.0, 9.0)
	var gem := MeshInstance3D.new()
	var gm := SphereMesh.new()
	gm.radial_segments = 4
	gm.rings = 1
	var big := p_value >= 50
	gm.radius = 0.6 if big else 0.42
	gm.height = gm.radius * 2.6
	gem.mesh = gm
	gem.material_override = Res.glow_mat(COLORS["C"] if not big else Color(0.4, 1.0, 0.9), 3.0)
	if Feerie.on:
		# Sur Luméria : gouttes de rosée turquoise (les étoiles dorées sont des tirs ennemis).
		gem.material_override = Feerie.mat(Color(0.35, 0.95, 0.9), 0.4)
		gem.scale = Vector3.ONE * 1.3
	if Affiche.on:
		# Aéropolis : losanges d'or.
		gem.material_override = Affiche.plat(Color("E2B04A") if not big else Color("FFE08A"), 0.06)
	add_child(gem)
	_ring = gem


func setup(p_kind: String, pos: Vector3) -> void:
	kind = p_kind
	position = pos
	var c: Color = COLORS[kind]
	var core := MeshInstance3D.new()
	var cm := SphereMesh.new()
	cm.radius = 0.55
	cm.height = 1.1
	core.mesh = cm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = c * 0.4
	mat.metallic = 0.9
	mat.roughness = 0.15
	mat.emission_enabled = true
	mat.emission = c
	mat.emission_energy_multiplier = 2.5
	core.material_override = mat
	add_child(core)

	_ring = MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.8
	tm.outer_radius = 0.95
	_ring.mesh = tm
	_ring.material_override = Feerie.mat(c, 0.7) if Feerie.on else Res.glow_mat(c, 4.0)
	if Feerie.on:
		core.material_override = Feerie.mat(c, 0.2)
	if Affiche.on:
		core.material_override = Affiche.plat(Affiche.PETROLE)
		_ring.material_override = Affiche.plat(Color("E2B04A") if kind == "N" else Affiche.TURQUOISE, 0.05)
	add_child(_ring)

	var label := Label3D.new()
	label.text = kind
	label.font_size = 96
	label.pixel_size = 0.006
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.modulate = Color(1, 1, 1)
	label.outline_size = 18
	label.outline_modulate = Color(0, 0, 0, 0.8)
	label.no_depth_test = true
	label.position = Vector3(0, 0, 0.2)
	add_child(label)

	var light := OmniLight3D.new()
	light.light_color = c
	light.light_energy = 2.0
	light.omni_range = 5.0
	add_child(light)


func _process(delta: float) -> void:
	age += delta
	if Feerie.on or Affiche.on:
		# Vue cockpit : une goutte attirée vers le pilote ne doit pas remplir l'écran.
		var cam := get_viewport().get_camera_3d()
		if cam != null:
			visible = cam.global_position.distance_to(global_position) > 4.0
	if kind == "C":
		position += drift * delta
		drift = drift.lerp(Vector3.ZERO, clampf(delta * 3.0, 0.0, 1.0))
		position.z += 8.0 * delta
		_ring.rotation.y += delta * 5.0
		if position.z > 20.0:
			queue_free()
		return
	position.z += 12.0 * delta
	_ring.rotation.x += delta * 2.5
	_ring.rotation.y += delta * 1.7
	if position.z > 20.0:
		queue_free()
