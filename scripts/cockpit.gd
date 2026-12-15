class_name Cockpit
extends Node3D
## Cockpit vu de l'intérieur (mode VR Extrême) : armature fine de la verrière,
## tableau de bord sous le regard, nez et bouts d'ailes visibles en bas.
## Tout reste sous la ligne des yeux ou sur les bords : la vue devant est dégagée.
## Placé à la hauteur des yeux ; l'avant est -Z.

var _screens: Array[MeshInstance3D] = []
var _t := 0.0


func _ready() -> void:
	var frame := StandardMaterial3D.new()
	frame.albedo_color = Color(0.07, 0.08, 0.1)
	frame.metallic = 0.6
	frame.roughness = 0.45
	var hull := StandardMaterial3D.new()
	hull.albedo_color = Color(0.55, 0.58, 0.65)
	hull.metallic = 0.6
	hull.roughness = 0.4
	var accent := StandardMaterial3D.new()
	accent.albedo_color = Color(0.12, 0.2, 0.35)
	accent.metallic = 0.5
	accent.roughness = 0.5

	# Verrière : deux montants fins très écartés, sur les bords de la vue.
	for side in [-1.0, 1.0]:
		_bar(Vector3(0.85 * side, -0.45, -0.25), Vector3(0.7 * side, 0.4, -0.55), 0.018, frame)
		_bar(Vector3(0.7 * side, 0.4, -0.55), Vector3(0.6 * side, 0.55, 0.3), 0.018, frame)

	# Tableau de bord bas, sous le regard, avec trois petits voyants discrets.
	var dash := _box(Vector3(0.9, 0.08, 0.35), Vector3(0, -0.62, -0.62), frame)
	dash.rotation.x = deg_to_rad(25.0)
	_box(Vector3(0.95, 0.03, 0.04), Vector3(0, -0.55, -0.8), accent)
	for i in 3:
		var sc := _box(Vector3(0.12, 0.06, 0.005), Vector3((i - 1) * 0.2, -0.57, -0.58), Res.glow_mat(Color(0.15, 0.4, 0.7), 0.5))
		sc.rotation.x = deg_to_rad(-65.0)
		_screens.append(sc)

	# Nez du vaisseau devant et en bas : il donne un repère et la sensation d'être à bord.
	var nose := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.02
	cm.bottom_radius = 0.3
	cm.height = 2.0
	cm.radial_segments = 6
	nose.mesh = cm
	nose.material_override = hull
	nose.rotation.x = -PI / 2.0
	nose.position = Vector3(0, -1.3, -2.3)
	nose.scale = Vector3(1.0, 1.0, 0.4)
	add_child(nose)

	# Bouts d'ailes, bas sur les côtés.
	for side in [-1.0, 1.0]:
		var w := _box(Vector3(2.6, 0.06, 0.9), Vector3(1.7 * side, -0.85, 0.2), hull)
		w.rotation.y = deg_to_rad(-14.0 * side)
		w.rotation.z = deg_to_rad(-6.0 * side)
		_box(Vector3(0.12, 0.05, 0.6), Vector3(2.9 * side, -0.9, 0.35), Res.glow_mat(Color(1.0, 0.4, 0.2) if side < 0 else Color(0.3, 1.0, 0.4), 1.2))


func _box(size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	m.mesh = b
	m.material_override = mat
	m.position = pos
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	return m


## Barre fine entre deux points (montants de la verrière).
func _bar(a: Vector3, b: Vector3, r: float, mat: Material) -> void:
	var m := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r
	c.height = a.distance_to(b)
	c.radial_segments = 6
	m.mesh = c
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	m.position = (a + b) * 0.5
	var dir := (b - a).normalized()
	var axis := Vector3.UP.cross(dir)
	if axis.length() > 0.0001:
		m.basis = Basis(axis.normalized(), Vector3.UP.angle_to(dir))


func _process(delta: float) -> void:
	_t += delta
	for i in _screens.size():
		_screens[i].transparency = 0.4 + 0.2 * sin(_t * 2.0 + i)
