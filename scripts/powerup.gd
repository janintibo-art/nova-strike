class_name PowerUp
extends Node3D
## Bonus lâché par les ennemis : W = arme, S = bouclier, N = super tir.

const COLORS := {
	"W": Color(0.3, 0.7, 1.0),
	"S": Color(0.3, 1.0, 0.45),
	"N": Color(1.0, 0.75, 0.2),
}

var kind := "W"
var radius := 1.4
var _ring: MeshInstance3D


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
	_ring.material_override = Res.glow_mat(c, 4.0)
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
	position.z += 12.0 * delta
	_ring.rotation.x += delta * 2.5
	_ring.rotation.y += delta * 1.7
	if position.z > 20.0:
		queue_free()
