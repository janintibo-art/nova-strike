class_name FeerieMonde
extends Node3D
## La vallée de Luméria : prairie, rivière de lumière, forêt de champignons géants, arches de fleurs,
## îles-châteaux et pétales. Le défilement est fait par la carte graphique (shaders feerie_*) :
## une poignée d'appels de dessin pour des centaines d'objets, pensé pour tenir en VR.

const LONGUEUR := 1500.0
## Densité du décor selon la qualité graphique (BAS à EXTRA).
const DENSITE := [0.45, 1.0, 1.35, 1.8]

var warp := 0.0
var quality := 1
var _offset := 0.0
var _foret: Node3D
var _sol: ShaderMaterial
var _petales: ShaderMaterial


func _ready() -> void:
	_sol = ShaderMaterial.new()
	_sol.shader = preload("res://shaders/feerie_sol.gdshader")
	Feerie.register("sol", _sol)
	var sol := MeshInstance3D.new()
	sol.mesh = _grille()
	sol.material_override = _sol
	sol.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sol.custom_aabb = AABB(Vector3(-1600, -40, -1500), Vector3(3200, 200, 1700))
	add_child(sol)
	_petales = ShaderMaterial.new()
	_petales.shader = preload("res://shaders/feerie_petales.gdshader")
	Feerie.register("petales", _petales)
	# Le château des fées, au bout de la vallée : on vole vers lui sans jamais l'atteindre.
	var ch := Feerie.piece("chateau")
	ch.scale = Vector3.ONE * 9.0
	ch.position = Vector3(-70, 45, -1050)
	add_child(ch)
	var nuage := Feerie.Forme.new()
	for k in 13:
		var x := (k - 6) * 2.6
		nuage.boule(Vector3(x, -1.5 - absf(x) * 0.06, sin(k * 1.9) * 1.5), Vector3(3.2, 2.3 + sin(k * 2.7) * 0.7, 2.6), [Feerie.LILAS.lerp(Feerie.BLANC, 0.4), Feerie.BLANC], Vector3.ZERO, 14, 8)
	var nm := MeshInstance3D.new()
	nm.mesh = nuage.fin()
	nm.material_override = Feerie.mat(Feerie.BLANC, 0.0, false)
	nm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ch.add_child(nm)
	_planter()


## Grille du sol : mailles fines près de la rivière et du joueur, larges au loin.
func _grille() -> ArrayMesh:
	var xs := []
	for k in 97:
		var t := (k - 48) / 48.0
		xs.append(signf(t) * (absf(t) * 60.0 + pow(absf(t), 3.0) * 1440.0))
	var zs := []
	for k in 121:
		var t := k / 120.0
		zs.append(80.0 - t * 300.0 - pow(t, 2.6) * 1150.0)
	var v := PackedVector3Array()
	var ix := PackedInt32Array()
	for z in zs:
		for x in xs:
			v.append(Vector3(x, 0, z))
	var w := xs.size()
	for r in zs.size() - 1:
		for k in w - 1:
			var a := r * w + k
			ix.append_array([a, a + w, a + 1, a + 1, a + w, a + w + 1])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m


func set_quality(q: int) -> void:
	if q == quality:
		return
	quality = q
	if _foret != null:
		_planter()


func set_night(nuit: float) -> void:
	_petales.set_shader_parameter("nuit", nuit)


func _planter() -> void:
	if _foret != null:
		_foret.queue_free()
	_foret = Node3D.new()
	add_child(_foret)
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var d: float = DENSITE[quality]
	# [maillage, nombre, distance mini / maxi à la rivière, échelle mini / maxi, grossit au loin, contour]
	for p in [
		["champi0", 34, 34, 300, 0.7, 1.7, 0.7], ["champi1", 30, 36, 300, 0.7, 1.8, 0.7], ["champi2", 26, 34, 300, 0.6, 1.5, 0.7],
		["arbre0", 44, 38, 330, 0.8, 1.5, 0.6], ["arbre1", 36, 40, 330, 0.8, 1.6, 0.6], ["arbre2", 36, 40, 330, 0.8, 1.6, 0.6],
		["fleur0", 60, 22, 90, 0.55, 1.0, 0.3], ["fleur1", 50, 23, 90, 0.55, 1.0, 0.3], ["maison", 14, 32, 110, 0.8, 1.2, 0.3],
		["touffe", 420, 17, 75, 0.7, 1.6, 0.0],
	]:
		var n := int(p[1] * d)
		var xfs := []
		for k in n:
			var cote := -1.0 if rng.randf() < 0.5 else 1.0
			var x := cote * lerpf(p[2], p[3], pow(rng.randf(), 1.7))
			var s: float = rng.randf_range(p[4], p[5]) * (1.0 + p[6] * absf(x) / 200.0)
			# Les portes des maisons regardent la rivière.
			var ry: float = -cote * PI / 2.0 + rng.randf_range(-0.5, 0.5) if p[0] == "maison" else rng.randf() * TAU
			xfs.append([Transform3D(Basis(Vector3.UP, ry).scaled(Vector3.ONE * s), Vector3(x, 0, -rng.randf() * LONGUEUR)), Color(rng.randf(), 1.0, 0.0)])
		_multi(p[0], xfs, p[0] != "touffe")
	var ar := []
	for k in 3:
		ar.append([Transform3D(Basis(), Vector3(0, 0, -260.0 - k * 500.0)), Color(k * 0.3, 1.0, 0.0)])
	_multi("arche", ar, true)
	var il := []
	for k in 9:
		var cote := -1.0 if k % 2 == 0 else 1.0
		il.append([Transform3D(Basis(Vector3.UP, rng.randf() * 0.8 - 0.4).scaled(Vector3.ONE * rng.randf_range(1.6, 3.4)),
			Vector3(cote * rng.randf_range(75.0, 300.0), rng.randf_range(38.0, 120.0), -LONGUEUR * k / 9.0)), Color(rng.randf(), 0.4, 1.0)])
	_multi("ile", il, true)
	# Pétales / lucioles.
	var q := QuadMesh.new()
	q.size = Vector2(0.34, 0.5)
	var pt := []
	for k in int(260 * d):
		pt.append([Transform3D(Basis().scaled(Vector3.ONE * rng.randf_range(0.6, 1.3)), Vector3(rng.randf_range(-45, 45), rng.randf_range(-15, 24), -rng.randf() * 240.0)),
			Color(rng.randf(), rng.randf(), 0.0), [Color(1.0, 0.72, 0.82), Color(1.0, 0.9, 0.95), Color(0.85, 0.75, 1.0), Color(1.0, 0.86, 0.55)][k % 4]])
	var mm := _multi_mesh(q, pt, _petales)
	mm.custom_aabb = AABB(Vector3(-60, -30, -260), Vector3(120, 70, 320))


func _multi(id: String, xfs: Array, ink: bool) -> void:
	_multi_mesh(Feerie.mesh(id), xfs, Feerie.decor_mat(ink))


func _multi_mesh(m: Mesh, xfs: Array, mat: Material) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.use_colors = xfs[0].size() > 2
	mm.mesh = m
	mm.instance_count = xfs.size()
	for k in xfs.size():
		mm.set_instance_transform(k, xfs[k][0])
		mm.set_instance_custom_data(k, xfs[k][1])
		if xfs[k].size() > 2:
			mm.set_instance_color(k, xfs[k][2])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-600, -60, -1500), Vector3(1200, 400, 1700))
	_foret.add_child(mi)
	return mi


func _process(delta: float) -> void:
	_offset = fmod(_offset + 60.0 * (1.0 + warp * 8.0) * delta, 90000.0)
	Feerie.set_offset(_offset)
