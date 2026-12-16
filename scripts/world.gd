class_name World
extends Node3D
## Le monde d'Élysion, de l'autre côté du trou noir : plus l'espace, mais le ciel d'une planète.
## Une mer extraterrestre défile sous le vaisseau, avec des arches de roche géantes
## (on passe dessous), des pics de cristal et des colonnes rocheuses.

const OCEAN_SHADER := preload("res://shaders/ocean.gdshader")
const ARCH := preload("res://assets/models/monde_arche.glb")
const CRYSTAL := preload("res://assets/models/monde_cristal.glb")
const PILLAR := preload("res://assets/models/monde_colonne.glb")
const ISLAND := preload("res://assets/models/monde_ile.glb")
## Hauteur de la mer sous l'aire de jeu.
const SEA_Y := -18.0
const SPEED := 60.0
const FAR_Z := -1500.0

var ocean_mat: ShaderMaterial
var _ocean: MeshInstance3D
var _props: Array[Node3D] = []
var _offset := 0.0
var _arch_timer := 4.0
var warp := 0.0


func _ready() -> void:
	_ocean = MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(3000, 3000)
	pm.subdivide_width = 160
	pm.subdivide_depth = 160
	_ocean.mesh = pm
	ocean_mat = ShaderMaterial.new()
	ocean_mat.shader = OCEAN_SHADER
	_ocean.material_override = ocean_mat
	_ocean.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ocean.position = Vector3(0, SEA_Y, -1300.0)
	add_child(_ocean)
	# Décor de côté : pics de cristal et colonnes, de près et de loin.
	for i in 34:
		var z := randf_range(FAR_Z, 20.0)
		_add_side_prop(z)
	# Une première arche au loin.
	_add_arch(-700.0)
	# Îles flottantes avec cascades, haut dans le ciel : elles défilent lentement (loin).
	for i in 7:
		_add_island(randf_range(FAR_Z, -100.0))


## Couleurs de la mer selon l'heure (coucher de soleil ou nuit).
func set_palette(deep: Color, shallow: Color, glow_col: Color, glow_amount: float) -> void:
	ocean_mat.set_shader_parameter("deep", deep)
	ocean_mat.set_shader_parameter("shallow", shallow)
	ocean_mat.set_shader_parameter("glow_color", glow_col)
	ocean_mat.set_shader_parameter("glow", glow_amount)


func _add_side_prop(z: float) -> void:
	var crystal := randf() < 0.55
	var n: Node3D = (CRYSTAL if crystal else PILLAR).instantiate()
	var side := -1.0 if randf() < 0.5 else 1.0
	var x := side * randf_range(30.0, 260.0)
	var s := randf_range(0.8, 2.2) * (1.0 + absf(x) / 200.0)
	n.scale = Vector3.ONE * s
	n.position = Vector3(x, SEA_Y - 2.0, z)
	n.rotation.y = randf() * TAU
	n.set_meta("kind", "side")
	add_child(n)
	_props.append(n)


func _add_island(z: float) -> void:
	var n: Node3D = ISLAND.instantiate()
	n.scale = Vector3.ONE * randf_range(1.5, 3.2)
	var side := -1.0 if randf() < 0.5 else 1.0
	n.position = Vector3(side * randf_range(90.0, 420.0), randf_range(45.0, 170.0), z)
	n.rotation.y = randf() * TAU
	n.set_meta("kind", "island")
	n.set_meta("bob", randf() * TAU)
	add_child(n)
	_props.append(n)


func _add_arch(z: float) -> void:
	var n: Node3D = ARCH.instantiate()
	var s := randf_range(1.0, 1.35)
	n.scale = Vector3.ONE * s
	n.position = Vector3(randf_range(-6.0, 6.0), SEA_Y - 3.0, z)
	n.rotation.y = randf_range(-0.15, 0.15)
	n.set_meta("kind", "arch")
	n.visible = not racing
	add_child(n)
	_props.append(n)


## Mode course : la mer reste fixe (le vaisseau se déplace vraiment), le décor qui défile est caché.
var racing := false


func set_race(on: bool) -> void:
	racing = on
	for n in _props:
		n.visible = not on
	if on:
		ocean_mat.set_shader_parameter("offset", 0.0)


func _process(delta: float) -> void:
	if racing:
		return
	var v := SPEED * (1.0 + warp * 8.0) * delta
	_offset = fmod(_offset + v, 100000.0)
	ocean_mat.set_shader_parameter("offset", _offset)
	for n in _props.duplicate():
		var island: bool = n.get_meta("kind") == "island"
		n.position.z += v * (0.35 if island else 1.0)
		if island:
			var b: float = n.get_meta("bob") + delta * 0.5
			n.set_meta("bob", b)
			n.position.y += sin(b) * delta * 1.5
			n.rotation.y += delta * 0.03
			if n.position.z > 80.0:
				n.position.z = FAR_Z - randf() * 200.0
				n.position.x = (-1.0 if randf() < 0.5 else 1.0) * randf_range(90.0, 420.0)
			continue
		if n.position.z > 60.0:
			if n.get_meta("kind") == "arch":
				_props.erase(n)
				n.queue_free()
			else:
				n.position.z -= 1500.0 + randf() * 60.0
				n.position.x = (-1.0 if randf() < 0.5 else 1.0) * randf_range(30.0, 260.0)
	# Une arche passe au-dessus de nous de temps en temps.
	_arch_timer -= delta * (1.0 + warp * 8.0)
	if _arch_timer <= 0.0:
		_arch_timer = randf_range(9.0, 16.0)
		_add_arch(FAR_Z)
