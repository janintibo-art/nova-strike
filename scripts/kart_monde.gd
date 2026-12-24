class_name KartMonde
extends Node3D
## Tout ce qui habille un circuit de karts : herbes, tribunes et public, fanions, panneaux, arches, grand monument,
## montgolfières, oiseaux ou lanternes, poussières dans l'air, traces de pneus. La piste elle-même est dans karts.gd.

var k: Karts
var joie := 0.4
## Centre de chaque tribune (le public s'entend de là).
var gradins: Array[Vector3] = []
var _foule: ShaderMaterial
var _volants: Array = []
var _air: CPUParticles3D
var _traces: MultiMesh
var _it := 0
var _derniere := {}
const NB_TRACES := 700


func construire(p_k: Karts, detail: float) -> void:
	k = p_k
	_herbes(detail)
	_tribunes(detail)
	_bord_de_piste()
	_monument()
	_volants_du_ciel()
	_ambiance(detail)
	_gomme()


func _rnd() -> RandomNumberGenerator:
	return k._rng


func _mm(mesh: Mesh, poses: Array, m: Material, couleurs: Array = [], ombre := false) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = not couleurs.is_empty()
	mm.mesh = mesh
	mm.instance_count = poses.size()
	for i in poses.size():
		mm.set_instance_transform(i, poses[i])
		if not couleurs.is_empty():
			mm.set_instance_color(i, couleurs[i])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = m
	if not ombre:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


static func _vent(force: float, lueur := 0.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/kart_vent.gdshader")
	m.set_shader_parameter("force", force)
	m.set_shader_parameter("lueur", lueur)
	return m


## Petites choses au sol, par paquets le long de la route pour que le moteur n'affiche que les plus proches.
func _herbes(detail: float) -> void:
	var genres: Array = [["touffe_sable", "coquillage", "etoile"], ["touffe_menthe", "fleur", "bonbon"], ["touffe_seche", "caillou", "cristal"], ["touffe_nuit", "champignon", "fleur_lune"]][k.index]
	var pas := 60.0
	var r := _rnd()
	for g in genres.size():
		var mesh := Jouet.decor(genres[g])
		var mat: Material = _vent(0.3 if g == 0 else 0.04, 0.9 if genres[g] in ["cristal", "champignon", "fleur_lune"] else 0.0)
		var d0 := 0.0
		while d0 < k.length:
			var poses := []
			for i in int((34 if g == 0 else 9) * detail):
				var d := d0 + r.randf() * pas
				var x := (r.randf_range(9.8, 20.0) if r.randf() < 0.75 else r.randf_range(20.0, 24.0)) * (1.0 if r.randf() < 0.5 else -1.0)
				var t := k._sur(d, x, 0.0 if absf(x) < 21.0 else -(absf(x) - 21.0) * 0.75)
				poses.append(Transform3D(t.basis * Basis(Vector3.UP, r.randf() * TAU) * Basis.from_scale(Vector3.ONE * r.randf_range(0.7, 1.35)), t.origin))
			var mi := _mm(mesh, poses, mat)
			mi.visibility_range_end = 130.0
			mi.visibility_range_end_margin = 10.0
			d0 += pas


## Tribunes pleines de monde au départ et dans un grand virage.
func _tribunes(detail: float) -> void:
	_foule = ShaderMaterial.new()
	_foule.shader = preload("res://shaders/kart_foule.gdshader")
	var gradin := []
	var c: Color = k.def["vib"][0]
	for e in 5:
		gradin.append(["boite", Vector3(0, 0.45 + e * 0.8, -e * 1.3), Vector3(22, 0.9 + e * 1.6, 1.3), Color("E9ECF5") if e % 2 == 0 else Color("CDD3E3")])
	gradin.append(["boite", Vector3(0, 7.6, -3.4), Vector3(24, 0.3, 8.4), c, Vector3(6, 0, 0)])
	for i in 11:
		gradin.append(["boite", Vector3(-10.9 + i * 2.18, 7.15, 0.7), Vector3(2.1, 0.7, 0.1), Color.WHITE if i % 2 == 0 else c])
	for s in [-11.4, 0.0, 11.4]:
		gradin.append(["cyl", Vector3(s, 3.8, -6.6), Vector3(0.35, 7.8, 0.35), Color("5B6078")])
	gradin.append(["boite", Vector3(0, 0.6, 1.0), Vector3(23, 1.2, 0.2), c])
	var mesh := Jouet.forme(gradin)
	var gens := Jouet.decor("spectateur")
	var teintes := [Color("FF5A5F"), Color("FFD23F"), Color("4FB8FF"), Color("5BE37D"), Color("FF8AD0"), Color("FFFFFF"), Color("FF9A3D"), Color("B08CFF")]
	var poses := []
	var coul := []
	for p in k.tribunes:
		var t := k._sur(p[0], p[1] * 24.0, -0.4)
		var b := Basis.looking_at(t.basis.x * p[1], Vector3.UP)
		var tr := Transform3D(b, t.origin)
		Jouet.pose(self, mesh).transform = tr
		gradins.append(t.origin + Vector3.UP * 3.0)
		for e in 5:
			for i in 17:
				if _rnd().randf() < 0.9 * minf(detail + 0.25, 1.0):
					poses.append(tr * Transform3D(Basis(Vector3.UP, PI + _rnd().randf_range(-0.4, 0.4)), Vector3(-10.2 + i * 1.27 + _rnd().randf_range(-0.2, 0.2), 0.9 + e * 1.6, -e * 1.3)))
					coul.append(teintes[_rnd().randi() % teintes.size()])
	# La base des gradins : l'avant de la tribune regarde la route.
	_mm(gens, poses, _foule, coul)


func _bord_de_piste() -> void:
	# Fanions tendus au-dessus de la route.
	var fanion := []
	for i in 23:
		var x := -11.0 + i
		var y := 7.2 - 1.3 * (1.0 - (x / 11.0) * (x / 11.0))
		fanion.append(["cone", Vector3(x, y - 0.35, 0), Vector3(0.75, 0.85, 0.06), [Color("FF5A5F"), Color("FFD23F"), Color("4FB8FF"), Color("5BE37D")][i % 4], Vector3(180, 0, 0)])
		fanion.append(["boite", Vector3(x, y + 0.08, 0), Vector3(1.05, 0.05, 0.05), Color.WHITE])
	for s in [-1.0, 1.0]:
		fanion.append(["cyl", Vector3(s * 11.4, 3.6, 0), Vector3(0.26, 7.4, 0.26), Color.WHITE])
		fanion.append(["boule", Vector3(s * 11.4, 7.5, 0), Vector3(0.6, 0.6, 0.6), Color("FFD23F")])
	var mf := Jouet.forme(fanion)
	var arche := Jouet.decor(["arche_plage", "arche_bonbon", "arche_volcan", "arche_nuit"][k.index])
	var panneau := Jouet.forme([["boite", Vector3(0, 2.3, 0), Vector3(7.4, 2.5, 0.3), Color.WHITE], ["boite", Vector3(0, 2.3, 0.05), Vector3(7.0, 2.1, 0.3), k.def["vib"][0]], ["cyl", Vector3(-2.8, 0.6, -0.1), Vector3(0.25, 1.4, 0.25), Color("5B6078")], ["cyl", Vector3(2.8, 0.6, -0.1), Vector3(0.25, 1.4, 0.25), Color("5B6078")]])
	var marques := ["GOMME ÉCLAIR", "SODA BOUM", "PNEUS TORTUE", "HUILE DE COUDE", "CIRQUE PIXO", "TURBO-TARTE", "RADIO KLAXON"]
	var d := 110.0
	var i := 0
	while d < k.length - 60.0:
		match i % 4:
			0, 2:
				var cote := -signf(k.courbe(d)) if absf(k.courbe(d)) > 0.004 else (1.0 if i % 8 < 4 else -1.0)
				var t := k._sur(d, cote * 21.5, -0.3)
				var tr := Transform3D(Basis.looking_at(t.basis.z * -1.0 + t.basis.x * cote * 0.9, Vector3.UP), t.origin)
				Jouet.pose(self, panneau).transform = tr
				var l := Label3D.new()
				l.text = marques[(i + k.index * 2) % marques.size()]
				l.font_size = 120
				l.pixel_size = 0.0088
				l.outline_size = 22
				l.transform = tr * Transform3D(Basis(), Vector3(0, 2.3, 0.23))
				add_child(l)
			1:
				Jouet.pose(self, mf).transform = k._sur(d, 0.0, 0.0)
			3:
				Jouet.pose(self, arche).transform = k._sur(d, 0.0, 0.0)
		i += 1
		d += 62.0


## Un grand repère par circuit, posé au large de la route.
func _monument() -> void:
	var mieux := Vector3.ZERO
	var note := -INF
	var milieu := k._g0 + Vector2(k._gn) * Karts.MAILLE * 0.5
	for z in range(10, k._gn.y - 10, 2):
		for x in range(10, k._gn.x - 10, 2):
			var g: int = z * k._gn.x + x
			var p := k._g0 + Vector2(x, z) * Karts.MAILLE
			# Assez loin de la route pour toute sa largeur, donc jamais dans une tribune.
			var s := minf(k._gd[g], [48.0, 46.0, 78.0, 48.0][k.index]) - p.distance_to(milieu) * 0.05
			if s > note:
				note = s
				mieux = Vector3(p.x, k._gh[g], p.y)
	var nom: String = ["phare", "gateau", "volcan", "temple"][k.index]
	var m := Jouet.pose(self, Jouet.decor(nom))
	m.position = Vector3(mieux.x, maxf(mieux.y, k.def["eau"]) - 1.5, mieux.z)
	m.scale = Vector3.ONE * [2.0, 2.1, 2.6, 2.0][k.index]
	if k.index == 2:
		Jouet.pose(self, Jouet.decor("volcan_lave"), Jouet.mat_lueur(), false).transform = m.transform
		var f := _particules(50, 7.0, BoxMesh.new(), Color(0.32, 0.2, 0.24, 0.55))
		f.position = m.position + Vector3.UP * 62.0
		f.emission_sphere_radius = 9.0
		f.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		var s := SphereMesh.new()
		s.radial_segments = 10
		s.rings = 5
		s.material = f.mesh.material
		f.mesh = s
		f.scale_amount_min = 9.0
		f.scale_amount_max = 17.0
		f.direction = Vector3(0.4, 1, 0)
		f.initial_velocity_min = 6.0
		f.initial_velocity_max = 10.0
	elif k.index == 3:
		Jouet.pose(self, Jouet.decor("temple_feux"), Jouet.mat_lueur(), false).transform = m.transform


static func _translucide(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = c
	return m


func _volants_du_ciel() -> void:
	var r := _rnd()
	var milieu := k._g0 + Vector2(k._gn) * Karts.MAILLE * 0.5
	var noms: Array = [["montgolfiere", 5, 45.0, 75.0], ["montgolfiere", 6, 40.0, 75.0], ["dirigeable", 3, 60.0, 80.0], ["lanterne_volante", 46, 12.0, 60.0]][k.index]
	for i in noms[1]:
		var a := r.randf() * TAU
		var ray := r.randf_range(40.0, 260.0)
		var n := Jouet.pose(self, Jouet.decor(noms[0]), Jouet.mat_lueur() if k.index == 3 else null, false)
		n.position = Vector3(milieu.x + cos(a) * ray, r.randf_range(noms[2], noms[3]), milieu.y + sin(a) * ray)
		n.rotation.y = r.randf() * TAU
		_volants.append([n, n.position, r.randf() * TAU, 9.0 if k.index != 3 else 3.0])
	if k.index == 0:
		for i in 14:
			var n := Jouet.pose(self, Jouet.decor("mouette"), _vent(0.0), false)
			_volants.append([n, Vector3(milieu.x + r.randf_range(-160, 160), r.randf_range(16, 32), milieu.y + r.randf_range(-160, 160)), r.randf() * TAU, 26.0])


func _particules(nb: int, vie: float, mesh: Mesh, c: Color) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = nb
	p.lifetime = vie
	p.preprocess = vie
	p.local_coords = false
	p.gravity = Vector3.ZERO
	mesh.material = _translucide(c)
	p.mesh = mesh
	add_child(p)
	return p


## Ce qui flotte dans l'air autour du joueur : pollen, sucre glace, braises, lucioles.
func _ambiance(detail: float) -> void:
	var b := QuadMesh.new()
	b.size = Vector2(0.13, 0.13)
	_air = _particules(int(90 * detail), 5.0, b, [Color(1, 1, 0.9, 0.5), Color(1, 1, 1, 0.85), Color(1.0, 0.6, 0.15, 0.95), Color(1.0, 0.95, 0.5, 0.9)][k.index])
	(b.material as StandardMaterial3D).billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	_air.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_air.emission_box_extents = Vector3(34, 9, 34)
	_air.direction = Vector3(0.3, -1.0 if k.index == 1 else 1.0, 0.2)
	_air.spread = 60.0
	_air.initial_velocity_min = 0.4
	_air.initial_velocity_max = [1.0, 2.2, 4.5, 1.0][k.index]


func _gomme() -> void:
	var q := QuadMesh.new()
	q.size = Vector2(0.34, 1.0)
	q.orientation = PlaneMesh.FACE_Y
	_traces = MultiMesh.new()
	_traces.transform_format = MultiMesh.TRANSFORM_3D
	_traces.mesh = q
	_traces.instance_count = NB_TRACES
	for i in NB_TRACES:
		_traces.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3(0, -500, 0)))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = _traces
	mi.material_override = _translucide(Color(0.05, 0.04, 0.07, 0.42))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-2000, -200, -2000), Vector3(4000, 400, 4000))
	add_child(mi)


func maj(delta: float) -> void:
	joie = move_toward(joie, 0.35, delta * 0.2)
	_foule.set_shader_parameter("joie", joie)
	var t := k.bob
	for v in _volants:
		var a: float = v[2] + t * (0.25 if v[3] > 20.0 else 0.05)
		var n: Node3D = v[0]
		n.position = v[1] + Vector3(cos(a) * v[3], sin(t * 0.6 + v[2]) * 1.5, sin(a) * v[3])
		if v[3] > 20.0:
			n.rotation = Vector3(0, -a, 0.25)
			n.scale = Vector3(1, 1.0 + 0.6 * sin(t * 7.0 + v[2]), 1)
	_air.global_position = (k.moi["n"] as Node3D).global_position + Vector3.UP * 5.0
	# Traces de pneus sous chaque kart qui dérape ou part en toupie.
	for q in k.karts:
		if (q["der"] == 0.0 and q["vrille"] <= 0.0) or q["h"] > 0.05 or absf(q["x"]) > Karts.ROUTE:
			_derniere.erase(q["p"])
			continue
		var n: Node3D = q["n"]
		var p := n.global_position
		if _derniere.has(q["p"]):
			var av: Vector3 = _derniere[q["p"]]
			var l := p.distance_to(av)
			if l < 0.9:
				continue
			if l < 6.0:
				var b := Basis.looking_at(p - av, Vector3.UP)
				for s in [-0.86, 0.86]:
					_traces.set_instance_transform(_it, Transform3D(b * Basis.from_scale(Vector3(1, 1, l * 1.06)), (p + av) * 0.5 + n.global_basis.x * s + n.global_basis.y * 0.085))
					_it = (_it + 1) % NB_TRACES
		_derniere[q["p"]] = p
