class_name Jouet
extends RefCounted
## Petits modèles « jouet » du mode kart, faits de boules, boîtes, cylindres et cônes colorés,
## fondus en un seul maillage (une seule passe de dessin par objet).

static var _prim := {}
static var _mat: StandardMaterial3D
static var _mat_lueur: StandardMaterial3D


static func mat() -> StandardMaterial3D:
	if _mat == null:
		_mat = StandardMaterial3D.new()
		_mat.vertex_color_use_as_albedo = true
		_mat.vertex_color_is_srgb = true
		_mat.roughness = 0.55
		_mat.rim_enabled = true
		_mat.rim = 0.25
	return _mat


static func mat_lueur() -> StandardMaterial3D:
	if _mat_lueur == null:
		_mat_lueur = StandardMaterial3D.new()
		_mat_lueur.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_mat_lueur.vertex_color_use_as_albedo = true
		_mat_lueur.vertex_color_is_srgb = true
	return _mat_lueur


static func _de(type: String) -> Array:
	if not _prim.has(type):
		var m: PrimitiveMesh
		match type:
			"boule":
				m = SphereMesh.new()
				m.radial_segments = 20
				m.rings = 10
			"boite": m = BoxMesh.new()
			"bille":
				m = SphereMesh.new()
				m.radial_segments = 8
				m.rings = 4
			"lame":
				m = PrismMesh.new()
			"cyl":
				m = CylinderMesh.new()
				m.height = 1.0
				m.radial_segments = 14
				m.rings = 0
			"cone":
				m = CylinderMesh.new()
				m.top_radius = 0.0
				m.height = 1.0
				m.radial_segments = 12
				m.rings = 0
			"anneau":
				m = TorusMesh.new()
				m.inner_radius = 0.32
				m.outer_radius = 0.5
				m.rings = 16
				m.ring_segments = 8
		_prim[type] = m.get_mesh_arrays()
	return _prim[type]


## parts : [type, position, taille, couleur, (rotation en degrés)]. Tailles = diamètre / côtés.
static func forme(parts: Array) -> ArrayMesh:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var ix := PackedInt32Array()
	for p in parts:
		var a := _de(p[0])
		var rot: Vector3 = p[4] if p.size() > 4 else Vector3.ZERO
		var b := Basis.from_euler(rot * PI / 180.0)
		var t: Vector3 = p[2]
		var i0 := v.size()
		for q in a[Mesh.ARRAY_VERTEX]:
			v.append(p[1] + b * (q * t))
		for q in a[Mesh.ARRAY_NORMAL]:
			n.append((b * (q / t)).normalized())
			c.append(p[3])
		for q in a[Mesh.ARRAY_INDEX]:
			ix.append(i0 + q)
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_COLOR] = c
	arr[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m


static func pose(parent: Node, mesh: Mesh, m: Material = null, ombre := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = m if m != null else mat()
	if not ombre:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


## Peinture laquée des carrosseries : vernis brillant par-dessus la couleur.
static var _mat_laque: StandardMaterial3D


static func mat_laque() -> StandardMaterial3D:
	if _mat_laque == null:
		_mat_laque = mat().duplicate()
		_mat_laque.roughness = 0.3
		_mat_laque.metallic = 0.1
		_mat_laque.clearcoat_enabled = not OS.has_feature("mobile")
		_mat_laque.clearcoat = 0.7
		_mat_laque.clearcoat_roughness = 0.12
	return _mat_laque


static var _roues := {}


## Un kart et son pilote. Rend {corps, pilote, roues: [av g, av d, ar g, ar d], flammes, volant} sous « parent ». L'avant est -Z.
static func kart(parent: Node3D, p: Dictionary, numero: int = 1) -> Dictionary:
	var c: Color = p["c"]
	var c2: Color = p["c2"]
	var noir := Color(0.13, 0.13, 0.17)
	var gris := Color(0.75, 0.78, 0.85)
	var fonce := c.darkened(0.3)
	var r := [
		["boite", Vector3(0, 0.36, 0.1), Vector3(1.0, 0.18, 2.4), noir],
		["boule", Vector3(0, 0.55, -0.85), Vector3(1.08, 0.56, 1.55), c],
		["boule", Vector3(0, 0.615, -0.9), Vector3(0.36, 0.52, 1.56), c2],
		["boule", Vector3(0, 0.66, -1.2), Vector3(0.62, 0.36, 0.62), Color.WHITE],
		["boule", Vector3(-0.64, 0.52, 0.15), Vector3(0.52, 0.52, 1.5), c],
		["boule", Vector3(0.64, 0.52, 0.15), Vector3(0.52, 0.52, 1.5), c],
		["boite", Vector3(-0.895, 0.52, 0.15), Vector3(0.03, 0.12, 0.9), c2],
		["boite", Vector3(0.895, 0.52, 0.15), Vector3(0.03, 0.12, 0.9), c2],
		["boite", Vector3(0, 0.34, -1.62), Vector3(1.55, 0.13, 0.3), c2],
		["boite", Vector3(0, 0.25, -1.66), Vector3(1.3, 0.06, 0.34), fonce],
		["cyl", Vector3(-0.72, 0.37, -1.62), Vector3(0.2, 0.34, 0.34), c2],
		["cyl", Vector3(0.72, 0.37, -1.62), Vector3(0.2, 0.34, 0.34), c2],
		["boite", Vector3(0, 0.82, 0.74), Vector3(0.84, 0.8, 0.2), noir, Vector3(-12, 0, 0)],
		["boite", Vector3(0, 0.84, 0.62), Vector3(0.6, 0.62, 0.1), c2, Vector3(-12, 0, 0)],
		["boite", Vector3(0, 0.56, 1.05), Vector3(0.86, 0.36, 0.55), Color("4A4F63")],
		["cyl", Vector3(0, 0.84, 1.05), Vector3(0.46, 0.2, 0.46), gris],
		["cyl", Vector3(0, 0.96, 1.05), Vector3(0.34, 0.06, 0.34), Color("FF5A3D")],
		["boite", Vector3(0, 1.18, 1.42), Vector3(1.5, 0.07, 0.42), c, Vector3(-9, 0, 0)],
		["boite", Vector3(-0.74, 1.14, 1.42), Vector3(0.06, 0.34, 0.5), c2],
		["boite", Vector3(0.74, 1.14, 1.42), Vector3(0.06, 0.34, 0.5), c2],
		["boite", Vector3(-0.4, 0.92, 1.36), Vector3(0.07, 0.5, 0.1), noir],
		["boite", Vector3(0.4, 0.92, 1.36), Vector3(0.07, 0.5, 0.1), noir],
		["cyl", Vector3(0, 0.84, -0.52), Vector3(0.09, 0.5, 0.09), noir, Vector3(62, 0, 0)],
		["boite", Vector3(-0.42, 0.33, 1.42), Vector3(0.3, 0.1, 0.06), Color("FF3348")],
		["boite", Vector3(0.42, 0.33, 1.42), Vector3(0.3, 0.1, 0.06), Color("FF3348")],
	]
	for s in [-1.0, 1.0]:
		# Échappements, phares, garde-boue, ressorts, rétroviseurs.
		r.append(["cyl", Vector3(s * 0.28, 0.7, 1.4), Vector3(0.2, 0.56, 0.2), gris, Vector3(65, 0, 0)])
		r.append(["cyl", Vector3(s * 0.28, 0.815, 1.65), Vector3(0.25, 0.09, 0.25), noir, Vector3(65, 0, 0)])
		r.append(["boule", Vector3(s * 0.34, 0.62, -1.42), Vector3(0.24, 0.24, 0.2), Color("FFF6C8")])
		r.append(["anneau", Vector3(s * 0.34, 0.62, -1.42), Vector3(0.3, 0.3, 0.3), gris, Vector3(90, 0, 0)])
		r.append(["boite", Vector3(s * 0.84, 0.73, -0.95), Vector3(0.4, 0.05, 0.62), c, Vector3(0, 0, 0)])
		r.append(["boite", Vector3(s * 0.88, 0.79, 0.85), Vector3(0.44, 0.05, 0.7), c])
		r.append(["cyl", Vector3(s * 0.5, 0.42, -0.95), Vector3(0.1, 0.5, 0.1), gris, Vector3(0, 0, 90)])
		r.append(["cyl", Vector3(s * 0.55, 0.42, 0.85), Vector3(0.12, 0.5, 0.12), gris, Vector3(0, 0, 90)])
		r.append(["cyl", Vector3(s * 0.52, 0.86, -0.32), Vector3(0.04, 0.3, 0.04), noir, Vector3(0, 0, -s * 30)])
		r.append(["boule", Vector3(s * 0.62, 1.0, -0.32), Vector3(0.24, 0.17, 0.08), gris])
	var corps := pose(parent, forme(r), mat_laque())
	for s in [-1.0, 1.0]:
		var l := Label3D.new()
		l.text = str(numero)
		l.font_size = 64
		l.pixel_size = 0.0062
		l.outline_size = 14
		l.modulate = c.darkened(0.25)
		l.outline_modulate = Color.WHITE
		l.position = Vector3(s * 0.93, 0.56, 0.1)
		l.rotation.y = s * PI / 2.0
		corps.add_child(l)
	var volant := pose(corps, forme([["anneau", Vector3.ZERO, Vector3(0.54, 0.5, 0.54), noir], ["boite", Vector3.ZERO, Vector3(0.44, 0.04, 0.08), gris], ["boule", Vector3.ZERO, Vector3(0.15, 0.08, 0.15), c2]]))
	volant.position = Vector3(0, 0.98, -0.38)
	volant.rotation.x = deg_to_rad(62)
	var cle := c2.to_html()
	if not _roues.has(cle):
		var q := [["cyl", Vector3.ZERO, Vector3(0.68, 0.36, 0.68), noir, Vector3(0, 0, 90)], ["cyl", Vector3.ZERO, Vector3(0.62, 0.42, 0.62), Color(0.19, 0.19, 0.24), Vector3(0, 0, 90)],
			["cyl", Vector3.ZERO, Vector3(0.4, 0.44, 0.4), c2, Vector3(0, 0, 90)], ["boule", Vector3.ZERO, Vector3(0.52, 0.16, 0.16), gris]]
		for i in 5:
			var a := TAU * i / 5.0
			q.append(["boite", Vector3(0, cos(a) * 0.1, sin(a) * 0.1), Vector3(0.46, 0.17, 0.05), gris, Vector3(rad_to_deg(a), 0, 0)])
		for i in 12:
			var a := TAU * i / 12.0
			q.append(["boite", Vector3(0, cos(a) * 0.335, sin(a) * 0.335), Vector3(0.36, 0.03, 0.07), Color(0.22, 0.22, 0.28), Vector3(rad_to_deg(a), 0, 0)])
		_roues[cle] = forme(q)
	var roues := []
	for q in [Vector3(-0.84, 0.34, -0.95), Vector3(0.84, 0.34, -0.95), Vector3(-0.88, 0.36, 0.85), Vector3(0.88, 0.36, 0.85)]:
		var n := pose(parent, _roues[cle])
		n.position = q
		roues.append(n)
	var pilote := pose(parent, _pilote(p))
	pilote.position = Vector3(0, 0.6, 0.28)
	# Flammes d'échappement, visibles pendant les turbos.
	var flammes := pose(corps, forme([["cone", Vector3(-0.28, 0.9, 2.0), Vector3(0.3, 0.8, 0.3), Color("FF8A2A"), Vector3(75, 0, 0)], ["cone", Vector3(0.28, 0.9, 2.0), Vector3(0.3, 0.8, 0.3), Color("FF8A2A"), Vector3(75, 0, 0)],
		["cone", Vector3(-0.28, 0.88, 1.9), Vector3(0.18, 0.5, 0.18), Color("FFF3A0"), Vector3(75, 0, 0)], ["cone", Vector3(0.28, 0.88, 1.9), Vector3(0.18, 0.5, 0.18), Color("FFF3A0"), Vector3(75, 0, 0)]]), mat_lueur(), false)
	flammes.visible = false
	return {"corps": corps, "pilote": pilote, "roues": roues, "flammes": flammes, "volant": volant}


## Les pilotes : même corps rond, chacun ses oreilles, son museau et ses couleurs.
static func _pilote(p: Dictionary) -> ArrayMesh:
	var t: Color = p["tete"]
	var c: Color = p["c"]
	var blanc := Color(1, 1, 1)
	var noir := Color(0.1, 0.09, 0.14)
	var r := [
		["boule", Vector3(0, 0.28, 0), Vector3(0.66, 0.7, 0.56), c],
		["boule", Vector3(-0.33, 0.36, -0.28), Vector3(0.2, 0.2, 0.62), c, Vector3(-8, -14, 0)],
		["boule", Vector3(0.33, 0.36, -0.28), Vector3(0.2, 0.2, 0.62), c, Vector3(-8, 14, 0)],
		["boule", Vector3(-0.24, 0.4, -0.56), Vector3(0.2, 0.2, 0.2), blanc],
		["boule", Vector3(0.24, 0.4, -0.56), Vector3(0.2, 0.2, 0.2), blanc],
		["boule", Vector3(0, 0.95, 0), Vector3(0.84, 0.78, 0.78), t],
		["boule", Vector3(-0.17, 1.03, -0.33), Vector3(0.22, 0.28, 0.14), blanc],
		["boule", Vector3(0.17, 1.03, -0.33), Vector3(0.22, 0.28, 0.14), blanc],
		["boule", Vector3(-0.15, 1.02, -0.395), Vector3(0.1, 0.15, 0.06), noir],
		["boule", Vector3(0.15, 1.02, -0.395), Vector3(0.1, 0.15, 0.06), noir],
		["boule", Vector3(-0.13, 1.065, -0.42), Vector3(0.04, 0.05, 0.03), blanc],
		["boule", Vector3(0.17, 1.065, -0.42), Vector3(0.04, 0.05, 0.03), blanc],
		["boite", Vector3(-0.18, 1.21, -0.33), Vector3(0.2, 0.045, 0.06), t.darkened(0.45), Vector3(0, 0, -14)],
		["boite", Vector3(0.18, 1.21, -0.33), Vector3(0.2, 0.045, 0.06), t.darkened(0.45), Vector3(0, 0, 14)],
		["boule", Vector3(-0.29, 0.88, -0.29), Vector3(0.14, 0.09, 0.08), t.lerp(Color("FF7A8A"), 0.55)],
		["boule", Vector3(0.29, 0.88, -0.29), Vector3(0.14, 0.09, 0.08), t.lerp(Color("FF7A8A"), 0.55)],
	]
	var c2: Color = p["c2"]
	# Écharpe qui vole derrière, gants cerclés, ceinture.
	r.append_array([["anneau", Vector3(0, 0.6, 0), Vector3(0.62, 0.8, 0.62), c2], ["boite", Vector3(0.12, 0.6, 0.45), Vector3(0.17, 0.05, 0.5), c2, Vector3(12, 10, 0)], ["boite", Vector3(-0.06, 0.54, 0.42), Vector3(0.15, 0.05, 0.42), c2, Vector3(-6, -12, 0)],
		["anneau", Vector3(-0.27, 0.4, -0.47), Vector3(0.2, 0.2, 0.2), c2, Vector3(80, 0, 0)], ["anneau", Vector3(0.27, 0.4, -0.47), Vector3(0.2, 0.2, 0.2), c2, Vector3(80, 0, 0)], ["boule", Vector3(0, 0.3, -0.03), Vector3(0.5, 0.56, 0.54), c.lightened(0.35)]])
	match p["genre"]:
		"renard":
			for s in [-1.0, 1.0]:
				r.append(["cone", Vector3(s * 0.27, 1.42, 0), Vector3(0.3, 0.42, 0.18), t, Vector3(0, 0, -s * 14)])
			r.append(["cone", Vector3(0, 0.88, -0.48), Vector3(0.36, 0.34, 0.3), blanc, Vector3(-90, 0, 0)])
			r.append(["boule", Vector3(0, 0.9, -0.64), Vector3(0.12, 0.1, 0.1), noir])
			r.append(["boule", Vector3(0, 0.3, 0.5), Vector3(0.32, 0.32, 0.7), t, Vector3(35, 0, 0)])
		"lapin":
			for s in [-1.0, 1.0]:
				r.append(["boule", Vector3(s * 0.17, 1.62, 0.05), Vector3(0.2, 0.78, 0.14), t, Vector3(10, 0, -s * 9)])
				r.append(["boule", Vector3(s * 0.17, 1.62, 0.0), Vector3(0.1, 0.55, 0.12), c2, Vector3(10, 0, -s * 9)])
			r.append(["boule", Vector3(0, 0.88, -0.4), Vector3(0.14, 0.1, 0.1), c2])
		"robot":
			r.append(["boite", Vector3(0, 0.95, 0), Vector3(0.82, 0.62, 0.64), t])
			r.append(["boite", Vector3(0, 0.78, -0.34), Vector3(0.4, 0.08, 0.06), noir])
			r.append(["cyl", Vector3(0, 1.42, 0), Vector3(0.06, 0.36, 0.06), noir])
			r.append(["boule", Vector3(0, 1.64, 0), Vector3(0.2, 0.2, 0.2), c2])
		"grenouille":
			for s in [-1.0, 1.0]:
				r.append(["boule", Vector3(s * 0.24, 1.36, -0.1), Vector3(0.32, 0.32, 0.3), t])
				r.append(["boule", Vector3(s * 0.24, 1.38, -0.22), Vector3(0.2, 0.22, 0.12), blanc])
				r.append(["boule", Vector3(s * 0.24, 1.38, -0.28), Vector3(0.1, 0.13, 0.05), noir])
			r.append(["boule", Vector3(0, 0.82, -0.3), Vector3(0.6, 0.1, 0.26), c2])
		"ours":
			for s in [-1.0, 1.0]:
				r.append(["boule", Vector3(s * 0.33, 1.28, 0), Vector3(0.28, 0.28, 0.16), t])
				r.append(["boule", Vector3(s * 0.33, 1.28, -0.05), Vector3(0.16, 0.16, 0.12), c2])
			r.append(["boule", Vector3(0, 0.84, -0.36), Vector3(0.36, 0.28, 0.24), c2])
			r.append(["boule", Vector3(0, 0.9, -0.48), Vector3(0.13, 0.1, 0.08), noir])
		"hibou":
			for s in [-1.0, 1.0]:
				r.append(["cone", Vector3(s * 0.28, 1.36, -0.05), Vector3(0.2, 0.34, 0.16), c2, Vector3(0, 0, -s * 28)])
				r.append(["anneau", Vector3(s * 0.18, 1.03, -0.34), Vector3(0.4, 0.2, 0.4), c2, Vector3(90, 0, 0)])
			r.append(["cone", Vector3(0, 0.88, -0.44), Vector3(0.14, 0.2, 0.12), Color(1.0, 0.7, 0.2), Vector3(-110, 0, 0)])
		"dragon":
			for k in 3:
				r.append(["cone", Vector3(0, 1.4 - k * 0.12, 0.02 + k * 0.2), Vector3(0.12, 0.3, 0.22), c2, Vector3(k * 26, 0, 0)])
			for s in [-1.0, 1.0]:
				r.append(["cone", Vector3(s * 0.28, 1.4, 0.05), Vector3(0.12, 0.34, 0.12), blanc, Vector3(20, 0, -s * 22)])
			r.append(["boule", Vector3(0, 0.84, -0.4), Vector3(0.46, 0.32, 0.36), t])
		"chat":
			for s in [-1.0, 1.0]:
				r.append(["cone", Vector3(s * 0.28, 1.38, 0), Vector3(0.28, 0.32, 0.16), t, Vector3(0, 0, -s * 20)])
				r.append(["boite", Vector3(s * 0.38, 0.88, -0.3), Vector3(0.3, 0.02, 0.02), blanc, Vector3(0, s * 20, s * 8)])
			r.append(["boule", Vector3(0, 0.88, -0.38), Vector3(0.12, 0.09, 0.09), c2])
	return forme(r)


## Décors : rend un maillage par nom.
static func decor(nom: String) -> ArrayMesh:
	var tronc := Color("A9713F")
	var vert := Color("35B25A")
	var o := Vector3.ZERO
	match nom:
		"palmier":
			var r := []
			for k in 5:
				r.append(["cyl", Vector3(k * k * 0.06, 0.8 + k * 1.5, 0), Vector3(0.75 - k * 0.07, 1.7, 0.75 - k * 0.07), tronc, Vector3(0, 0, -k * 5)])
			for k in 7:
				var a := TAU * k / 7.0
				r.append(["boule", Vector3(1.0 + cos(a) * 1.7, 7.7, sin(a) * 1.7), Vector3(3.8, 0.3, 1.0), vert, Vector3(0, -rad_to_deg(a), -22)])
			for k in 3:
				r.append(["boule", Vector3(1.0 + cos(k * 2.1) * 0.4, 7.4, sin(k * 2.1) * 0.4), Vector3(0.55, 0.55, 0.55), Color("7A4A22")])
			return forme(r)
		"parasol":
			return forme([["cyl", Vector3(0, 1.5, 0), Vector3(0.12, 3, 0.12), Color.WHITE], ["cone", Vector3(0, 3.1, 0), Vector3(4.2, 1.0, 4.2), Color("FF5A5F")],
				["cone", Vector3(0, 3.35, 0), Vector3(2.5, 0.62, 2.5), Color.WHITE], ["boite", Vector3(1.2, 0.25, 0.4), Vector3(0.9, 0.12, 2.0), Color("2EC4B6")]])
		"chateau":
			var s := Color("F2CE7E")
			var r := [["boite", Vector3(0, 1.5, 0), Vector3(6, 3, 6), s]]
			for k in 4:
				var q := Vector3(3.0 if k % 2 == 0 else -3.0, 2.5, 3.0 if k < 2 else -3.0)
				r.append(["cyl", q, Vector3(2, 5, 2), s])
				r.append(["cone", q + Vector3(0, 3.3, 0), Vector3(2.5, 1.7, 2.5), Color("FF7A59")])
			return forme(r)
		"sucette":
			return forme([["cyl", Vector3(0, 2.6, 0), Vector3(0.3, 5.2, 0.3), Color.WHITE], ["cyl", Vector3(0, 6.4, 0), Vector3(3.6, 0.6, 3.6), Color("FF5FA2"), Vector3(90, 0, 0)],
				["cyl", Vector3(0, 6.4, 0), Vector3(2.5, 0.72, 2.5), Color.WHITE, Vector3(90, 0, 0)], ["cyl", Vector3(0, 6.4, 0), Vector3(1.4, 0.84, 1.4), Color("FF5FA2"), Vector3(90, 0, 0)]])
		"canne":
			var r := []
			for k in 8:
				r.append(["cyl", Vector3(0, 0.5 + k * 0.8, 0), Vector3(0.7, 0.82, 0.7), Color("E63950") if k % 2 == 0 else Color.WHITE])
			for k in 7:
				var a := PI * k / 6.0
				r.append(["boule", Vector3(1.1 - cos(a) * 1.1, 6.6 + sin(a) * 1.1, 0), Vector3(0.75, 0.75, 0.75), Color("E63950") if k % 2 == 0 else Color.WHITE])
			return forme(r)
		"gomme":
			return forme([["boule", Vector3(0, 0.6, 0), Vector3(3.2, 3.4, 3.2), Color("7BE0AD")], ["boule", Vector3(2.6, 0.4, 0.8), Vector3(2.2, 2.3, 2.2), Color("FFD166")], ["boule", Vector3(0.6, 0.3, 2.4), Vector3(1.7, 1.8, 1.7), Color("B28DFF")]])
		"glace":
			return forme([["cone", Vector3(0, 2.6, 0), Vector3(3.2, 5.2, 3.2), Color("E0A458"), Vector3(180, 0, 0)], ["boule", Vector3(0, 5.8, 0), Vector3(3.8, 3.4, 3.8), Color("FFC6DD")],
				["boule", Vector3(0, 7.7, 0), Vector3(2.9, 2.6, 2.9), Color("FFF3D6")], ["boule", Vector3(0, 9.2, 0), Vector3(0.9, 0.9, 0.9), Color("E63950")]])
		"rocher":
			return forme([["cone", Vector3(0, 3.5, 0), Vector3(6, 8, 5), Color("4A3440"), Vector3(4, 20, 5)], ["cone", Vector3(2.4, 2.0, 1.0), Vector3(4, 5, 4), Color("5C3F4B"), Vector3(-6, 0, -8)], ["cone", Vector3(-2.2, 1.4, -1), Vector3(3.4, 3.6, 3), Color("3C2A36")]])
		"cheminee":
			var r := [["cyl", Vector3(0, 5, 0), Vector3(3, 10, 3), Color("8A5A5F")]]
			for k in 3:
				r.append(["cyl", Vector3(0, 2.5 + k * 3, 0), Vector3(3.3, 0.6, 3.3), Color("F4A340")])
			r.append(["boule", Vector3(0, 11.2, 0), Vector3(3.4, 2.6, 3.4), Color("FFB03A")])
			r.append(["boule", Vector3(0.6, 13, 0), Vector3(2.4, 2.2, 2.4), Color("FF6B2C")])
			return forme(r)
		"engrenage":
			var r := [["cyl", Vector3(0, 3, 0), Vector3(5, 0.8, 5), Color("D98E32"), Vector3(90, 0, 0)], ["cyl", Vector3(0, 3, 0), Vector3(2, 1.1, 2), Color("5C3F4B"), Vector3(90, 0, 0)]]
			for k in 10:
				var a := TAU * k / 10.0
				r.append(["boite", Vector3(cos(a) * 2.8, 3 + sin(a) * 2.8, 0), Vector3(1.0, 0.8, 0.8), Color("D98E32"), Vector3(0, 0, rad_to_deg(a))])
			return forme(r)
		"lanterne":
			return forme([["cyl", Vector3(0, 2.4, 0), Vector3(0.22, 4.8, 0.22), Color("3A2F5B")], ["boite", Vector3(0.7, 4.7, 0), Vector3(1.6, 0.15, 0.15), Color("3A2F5B")],
				["cyl", Vector3(1.3, 4.3, 0), Vector3(0.6, 0.15, 0.6), Color("3A2F5B")], ["cyl", Vector3(1.3, 2.95, 0), Vector3(0.6, 0.15, 0.6), Color("3A2F5B")]])
		"lanterne_feu":
			return forme([["boule", Vector3(1.3, 3.6, 0), Vector3(1.3, 1.4, 1.3), Color("FFB347")]])
		"sapin":
			return forme([["cyl", Vector3(0, 0.8, 0), Vector3(0.7, 1.6, 0.7), Color("5B4470")], ["cone", Vector3(0, 3.0, 0), Vector3(4.6, 3.6, 4.6), Color("2C6E8F")], ["cone", Vector3(0, 5.0, 0), Vector3(3.6, 3.2, 3.6), Color("358AA5")], ["cone", Vector3(0, 6.8, 0), Vector3(2.4, 2.8, 2.4), Color("45A6BC")]])
		"pagode":
			var r := []
			for k in 3:
				r.append(["boite", Vector3(0, 1.5 + k * 3.4, 0), Vector3(5 - k, 2.6, 5 - k), Color("F3E3C8")])
				r.append(["cone", Vector3(0, 3.3 + k * 3.4, 0), Vector3(8.5 - k * 1.6, 1.5, 8.5 - k * 1.6), Color("C8385A")])
			r.append(["boule", Vector3(0, 11.4, 0), Vector3(0.8, 0.8, 0.8), Color("FFD166")])
			return forme(r)
		"pneus":
			return forme([["anneau", Vector3(0, 0.25, 0), Vector3(1.5, 2.0, 1.5), Color("E8E8F0")], ["anneau", Vector3(0, 0.65, 0), Vector3(1.5, 2.0, 1.5), Color("FF4D5A")], ["anneau", Vector3(0, 1.05, 0), Vector3(1.5, 2.0, 1.5), Color("E8E8F0")]])
		"piece":
			return forme([["cyl", o, Vector3(1.3, 0.2, 1.3), Color("FFC93C"), Vector3(90, 0, 0)], ["cyl", o, Vector3(0.8, 0.28, 0.8), Color("FFE58A"), Vector3(90, 0, 0)]])
		"boite":
			return forme([["boite", o, Vector3(1.5, 1.5, 1.5), Color("8F6BFF")], ["boite", o, Vector3(1.54, 0.35, 1.54), Color("FFE066")], ["boite", o, Vector3(0.35, 1.54, 1.54), Color("FFE066")],
				["boule", Vector3(-0.3, 0.95, 0), Vector3(0.6, 0.4, 0.25), Color("FFE066"), Vector3(0, 0, 25)], ["boule", Vector3(0.3, 0.95, 0), Vector3(0.6, 0.4, 0.25), Color("FFE066"), Vector3(0, 0, -25)]])
		"gelee":
			return forme([["boule", Vector3(0, 0.1, 0), Vector3(2.8, 0.7, 2.8), Color("5BE37D")], ["boule", Vector3(-0.4, 0.4, 0.2), Vector3(0.9, 0.8, 0.9), Color("8CF5A5")], ["boule", Vector3(0.6, 0.35, -0.4), Vector3(0.6, 0.6, 0.6), Color("8CF5A5")]])
		"abeille":
			return forme([["boule", o, Vector3(0.9, 0.85, 1.4), Color("FFC93C")], ["cyl", Vector3(0, 0, 0.1), Vector3(0.93, 0.2, 0.9), Color("2B2233"), Vector3(90, 0, 0)], ["cyl", Vector3(0, 0, 0.42), Vector3(0.78, 0.16, 0.76), Color("2B2233"), Vector3(90, 0, 0)],
				["boule", Vector3(-0.55, 0.5, 0), Vector3(0.9, 0.08, 0.5), Color("DDF4FF"), Vector3(0, 0, -25)], ["boule", Vector3(0.55, 0.5, 0), Vector3(0.9, 0.08, 0.5), Color("DDF4FF"), Vector3(0, 0, 25)], ["boule", Vector3(-0.2, 0.15, -0.6), Vector3(0.2, 0.26, 0.14), Color("2B2233")], ["boule", Vector3(0.2, 0.15, -0.6), Vector3(0.2, 0.26, 0.14), Color("2B2233")]])
		"ballon":
			return forme([["boule", o, Vector3(1.5, 1.5, 1.5), Color("FF5A5F")], ["cyl", o, Vector3(1.53, 0.4, 1.53), Color.WHITE], ["boule", Vector3(0, 0.6, 0), Vector3(0.6, 0.4, 0.6), Color("FFE066")]])
		"touffe_sable", "touffe_menthe", "touffe_seche", "touffe_nuit":
			var c: Color = {"touffe_sable": Color("9CBF5A"), "touffe_menthe": Color("5CCB86"), "touffe_seche": Color("B5654A"), "touffe_nuit": Color("4FB3C9")}[nom]
			var r := []
			for k in 6:
				var a := TAU * k / 6.0 + 0.4
				r.append(["lame", Vector3(cos(a) * 0.16, 0.34, sin(a) * 0.16), Vector3(0.13, 0.7 + 0.22 * (k % 3), 0.03), c.lightened(0.12 * (k % 3)), Vector3(sin(a) * 22, -rad_to_deg(a), -cos(a) * 22)])
			return forme(r)
		"coquillage":
			var r := []
			for k in 5:
				r.append(["bille", Vector3((k - 2) * 0.07, 0.08, -absf(k - 2) * 0.03), Vector3(0.12, 0.14, 0.34), Color("FFC9B8") if k % 2 == 0 else Color("FFEDE4"), Vector3(-20, (k - 2) * -16, 0)])
			return forme(r)
		"etoile":
			var r := [["bille", Vector3(0, 0.06, 0), Vector3(0.2, 0.12, 0.2), Color("FF8A5C")]]
			for k in 5:
				var a := TAU * k / 5.0
				r.append(["bille", Vector3(cos(a) * 0.16, 0.05, sin(a) * 0.16), Vector3(0.3, 0.09, 0.12), Color("FF7A4A"), Vector3(0, -rad_to_deg(a), 0)])
			return forme(r)
		"fleur", "fleur_lune":
			var lune := nom == "fleur_lune"
			var r := [["boite", Vector3(0, 0.25, 0), Vector3(0.04, 0.5, 0.04), Color("3FA868")], ["bille", Vector3(0, 0.55, 0), Vector3(0.16, 0.12, 0.16), Color("FFE066")]]
			for k in 5:
				var a := TAU * k / 5.0
				r.append(["bille", Vector3(cos(a) * 0.15, 0.53, sin(a) * 0.15), Vector3(0.2, 0.06, 0.14), Color("9FD8FF") if lune else Color("FF7FB8"), Vector3(0, -rad_to_deg(a), 0)])
			return forme(r)
		"bonbon":
			return forme([["bille", Vector3(0, 0.17, 0), Vector3(0.42, 0.34, 0.34), Color("FF5FA2")], ["bille", Vector3(0, 0.17, 0), Vector3(0.16, 0.36, 0.36), Color.WHITE], ["lame", Vector3(-0.3, 0.17, 0), Vector3(0.3, 0.22, 0.05), Color("FFD166"), Vector3(0, 0, -90)], ["lame", Vector3(0.3, 0.17, 0), Vector3(0.3, 0.22, 0.05), Color("FFD166"), Vector3(0, 0, 90)]])
		"caillou":
			return forme([["bille", Vector3(0, 0.12, 0), Vector3(0.6, 0.4, 0.5), Color("5A3B42")], ["bille", Vector3(0.36, 0.08, 0.1), Vector3(0.34, 0.26, 0.3), Color("6E4A50")]])
		"cristal":
			return forme([["cone", Vector3(0, 0.4, 0), Vector3(0.26, 0.9, 0.26), Color("FF9A3D"), Vector3(6, 0, 5)], ["cone", Vector3(0.18, 0.24, 0.05), Vector3(0.2, 0.55, 0.2), Color("FFC24D"), Vector3(0, 0, -24)], ["cone", Vector3(-0.17, 0.2, -0.05), Vector3(0.18, 0.48, 0.18), Color("FF7A2F"), Vector3(0, 0, 26)]])
		"champignon":
			return forme([["cyl", Vector3(0, 0.17, 0), Vector3(0.12, 0.34, 0.12), Color("E8F4FF")], ["bille", Vector3(0, 0.36, 0), Vector3(0.46, 0.3, 0.46), Color("5BE3FF")], ["cyl", Vector3(0.28, 0.1, 0.1), Vector3(0.08, 0.2, 0.08), Color("E8F4FF")], ["bille", Vector3(0.28, 0.22, 0.1), Vector3(0.28, 0.18, 0.28), Color("8FF0FF")]])
		"spectateur":
			return forme([["bille", Vector3(0, 0.42, 0), Vector3(0.62, 0.95, 0.5), Color.WHITE], ["bille", Vector3(0, 1.08, 0), Vector3(0.52, 0.52, 0.5), Color(1.0, 0.92, 0.84)], ["boite", Vector3(-0.42, 0.95, -0.05), Vector3(0.14, 0.62, 0.14), Color(0.92, 0.92, 0.92), Vector3(0, 0, 24)], ["boite", Vector3(0.42, 0.95, -0.05), Vector3(0.14, 0.62, 0.14), Color(0.92, 0.92, 0.92), Vector3(0, 0, -24)],
				["boite", Vector3(-0.1, 1.12, -0.24), Vector3(0.07, 0.1, 0.04), Color(0.1, 0.1, 0.12)], ["boite", Vector3(0.1, 1.12, -0.24), Vector3(0.07, 0.1, 0.04), Color(0.1, 0.1, 0.12)]])
		"arche_plage":
			var r := []
			for k in 25:
				var a := PI * k / 24.0
				for j in 3:
					r.append(["boule", Vector3(cos(a) * (12.4 - j * 0.9), sin(a) * (9.6 - j * 0.9) - 0.4, 0), Vector3(1.9, 1.9, 1.1), [Color("FF5A5F"), Color("FFD23F"), Color("35B8F0")][j]])
			return forme(r)
		"arche_bonbon":
			var r := []
			for k in 25:
				var a := PI * k / 24.0
				r.append(["boule", Vector3(cos(a) * 12.0, sin(a) * 9.4 - 0.4, 0), Vector3(1.8, 1.8, 1.8), Color("E63950") if k % 2 == 0 else Color.WHITE])
			for k in 5:
				var a := PI * (k + 1) / 6.0
				r.append(["boule", Vector3(cos(a) * 12.0, sin(a) * 9.4 + 1.1, 0), Vector3(1.7, 1.5, 1.7), [Color("FFD166"), Color("7BE0AD"), Color("B28DFF")][k % 3]])
			return forme(r)
		"arche_volcan":
			var r := [["boite", Vector3(0, 9.4, 0), Vector3(26, 1.6, 2.4), Color("5C3F4B")], ["boite", Vector3(0, 8.5, 0), Vector3(24, 0.4, 2.0), Color("F4A340")]]
			for s in [-1.0, 1.0]:
				r.append(["boite", Vector3(s * 11.8, 4.4, 0), Vector3(2.4, 9.4, 2.4), Color("4A3440")])
				r.append(["cyl", Vector3(s * 11.8, 5.0, -1.3), Vector3(2.6, 0.4, 2.6), Color("D98E32"), Vector3(90, 0, 0)])
				r.append(["cyl", Vector3(s * 9.4, 10.9, 0), Vector3(1.2, 2.0, 1.2), Color("8A5A5F")])
				for k in 8:
					var a := TAU * k / 8.0
					r.append(["boite", Vector3(s * 11.8 + cos(a) * 1.4, 5.0 + sin(a) * 1.4, -1.3), Vector3(0.5, 0.45, 0.4), Color("D98E32"), Vector3(0, 0, rad_to_deg(a))])
			for k in 12:
				r.append(["bille", Vector3(-11 + k * 2, 9.4, 1.25), Vector3(0.4, 0.4, 0.3), Color("FFD98A")])
			return forme(r)
		"arche_nuit":
			var rouge := Color("D8405F")
			var r := [["boite", Vector3(0, 8.4, 0), Vector3(27, 0.9, 1.1), rouge], ["boite", Vector3(0, 9.3, 0), Vector3(29, 0.5, 1.7), Color("3A2F5B")], ["boite", Vector3(0, 6.9, 0), Vector3(23, 0.6, 0.8), rouge], ["boite", Vector3(0, 7.6, 0), Vector3(1.8, 1.2, 0.9), Color("FFD166")]]
			for s in [-1.0, 1.0]:
				r.append(["cyl", Vector3(s * 11.6, 4.0, 0), Vector3(1.2, 8.8, 1.2), rouge])
				r.append(["cyl", Vector3(s * 11.6, 0.3, 0), Vector3(1.6, 0.9, 1.6), Color("3A2F5B")])
				r.append(["boite", Vector3(s * 14.0, 9.65, 0), Vector3(2.2, 0.45, 1.7), Color("3A2F5B"), Vector3(0, 0, s * 18)])
			return forme(r)
		"phare":
			var r := [["cyl", Vector3(0, 0.6, 0), Vector3(12, 2.4, 12), Color("9A8570")]]
			for k in 6:
				r.append(["cyl", Vector3(0, 3.0 + k * 2.6, 0), Vector3(5.2 - k * 0.42, 2.62, 5.2 - k * 0.42), Color("FF5A5F") if k % 2 == 0 else Color.WHITE])
			r.append_array([["cyl", Vector3(0, 17.7, 0), Vector3(4.8, 0.4, 4.8), Color("3B4260")], ["cyl", Vector3(0, 19.2, 0), Vector3(2.4, 2.6, 2.4), Color("FFF3B0")], ["cone", Vector3(0, 21.4, 0), Vector3(3.6, 2.0, 3.6), Color("FF5A5F")], ["boule", Vector3(0, 22.6, 0), Vector3(0.6, 0.6, 0.6), Color("FFD23F")]])
			for k in 12:
				var a := TAU * k / 12.0
				r.append(["cyl", Vector3(cos(a) * 2.2, 18.4, sin(a) * 2.2), Vector3(0.12, 1.1, 0.12), Color.WHITE])
			# Le grand toboggan qui donne son nom à la plage.
			for k in 40:
				var a := k * 0.42
				r.append(["boite", Vector3(cos(a) * 5.4, 15.5 - k * 0.37, sin(a) * 5.4), Vector3(2.6, 0.25, 2.5), Color("35B8F0") if k % 2 == 0 else Color("6FD3FF"), Vector3(0, -rad_to_deg(a), 0)])
				r.append(["boite", Vector3(cos(a) * 6.7, 15.9 - k * 0.37, sin(a) * 6.7), Vector3(0.25, 0.7, 2.8), Color("FFD23F"), Vector3(0, -rad_to_deg(a), 0)])
			return forme(r)
		"gateau":
			var r := []
			for e in 4:
				var ray := 15.0 - e * 3.4
				var y := 2.6 + e * 5.0
				r.append(["cyl", Vector3(0, y, 0), Vector3(ray, 5.0, ray), [Color("FFC6DD"), Color("FFF3D6"), Color("C9B6FF"), Color("B8F0D0")][e]])
				r.append(["cyl", Vector3(0, y - 0.6, 0), Vector3(ray + 0.1, 0.8, ray + 0.1), Color("A9683C")])
				var nb := 22 - e * 4
				for k in nb:
					var a := TAU * k / nb
					r.append(["boule", Vector3(cos(a) * ray * 0.5, y + 2.4, sin(a) * ray * 0.5), Vector3(1.9, 1.7, 1.9), Color.WHITE])
					if k % 2 == 0:
						r.append(["boule", Vector3(cos(a) * ray * 0.51, y + 1.1, sin(a) * ray * 0.51), Vector3(0.8, 1.6, 0.8), Color.WHITE])
					if k % 3 == 0:
						r.append(["bille", Vector3(cos(a) * ray * 0.5, y + 3.5, sin(a) * ray * 0.5), Vector3(1.0, 1.0, 1.0), Color("E63950")])
			for k in 5:
				var a := TAU * k / 5.0
				r.append(["cyl", Vector3(cos(a) * 1.3, 22.0, sin(a) * 1.3), Vector3(0.4, 3.2, 0.4), Color("4FB8FF") if k % 2 == 0 else Color("FFD23F")])
				r.append(["boule", Vector3(cos(a) * 1.3, 24.1, sin(a) * 1.3), Vector3(0.5, 1.0, 0.5), Color("FFB03A")])
			return forme(r)
		"volcan":
			var r := []
			for e in 9:
				var y := e * 2.6
				var d := 34.0 - e * 3.3
				r.append(["cyl", Vector3(sin(e * 2.0) * 0.5, y + 1.2, cos(e * 1.3) * 0.5), Vector3(d, 2.9, d), Color("4A2C38").lerp(Color("7A4550"), fmod(e * 0.37, 1.0))])
			for k in 16:
				var a := TAU * k / 16.0
				r.append(["cone", Vector3(cos(a) * 13.5, 5.5, sin(a) * 13.5), Vector3(5, 14, 5), Color("3C2430") if k % 2 == 0 else Color("55343F"), Vector3(sin(a) * -22, 0, cos(a) * 22)])
			r.append(["anneau", Vector3(0, 23.6, 0), Vector3(9.6, 6, 9.6), Color("3C2430")])
			return forme(r)
		"volcan_lave":
			var r := [["boule", Vector3(0, 23.3, 0), Vector3(6.4, 1.8, 6.4), Color("FFC24D")]]
			for k in 5:
				var a := TAU * k / 5.0 + 0.3
				for j in 9:
					var y := 23.0 - j * 2.5
					var ray := 4.0 + j * 1.68
					r.append(["bille", Vector3(cos(a + sin(j * 1.4) * 0.1) * ray, y, sin(a + sin(j * 1.4) * 0.1) * ray), Vector3(2.0, 3.6, 2.0), Color("FF7A2F") if j % 2 == 0 else Color("FF9F3A")])
			return forme(r)
		"temple":
			var r := [["cyl", Vector3(0, 0.5, 0), Vector3(22, 3.0, 22), Color("4A4478")]]
			for e in 5:
				var l := 13.0 - e * 2.0
				var y := 3.6 + e * 4.6
				r.append(["boite", Vector3(0, y, 0), Vector3(l, 3.4, l), Color("F3E3C8")])
				r.append(["cone", Vector3(0, y + 2.7, 0), Vector3(l * 1.75, 2.4, l * 1.75), Color("C8385A")])
				r.append(["cyl", Vector3(0, y + 1.75, 0), Vector3(l * 1.5, 0.3, l * 1.5), Color("8E2848")])
				for s in [-1.0, 1.0]:
					for z in [-1.0, 1.0]:
						r.append(["boite", Vector3(s * l * 0.5, y, z * l * 0.5), Vector3(0.5, 3.5, 0.5), Color("8E2848")])
			r.append(["cyl", Vector3(0, 28.6, 0), Vector3(0.5, 4.0, 0.5), Color("FFD166")])
			r.append(["boule", Vector3(0, 30.6, 0), Vector3(1.6, 1.6, 1.6), Color("FFD166")])
			return forme(r)
		"temple_feux":
			var r := []
			for e in 5:
				var l := 13.0 - e * 2.0
				var y := 3.6 + e * 4.6
				for k in 4:
					var a := TAU * k / 4.0
					r.append(["boite", Vector3(cos(a) * l * 0.505, y - 0.1, sin(a) * l * 0.505), Vector3(l * 0.5, 1.7, 0.1), Color("FFC861"), Vector3(0, 90 - rad_to_deg(a), 0)])
				for k in 8:
					var a := TAU * k / 8.0 + 0.39
					r.append(["bille", Vector3(cos(a) * l * 0.86, y + 0.9, sin(a) * l * 0.86), Vector3(0.9, 1.1, 0.9), Color("FF8A4A")])
			return forme(r)
		"montgolfiere":
			var r := [["boite", Vector3(0, -5.6, 0), Vector3(1.8, 1.4, 1.8), Color("A9713F")]]
			for k in 10:
				var a := TAU * k / 10.0
				r.append(["boule", Vector3(cos(a) * 1.5, 0.5, sin(a) * 1.5), Vector3(5.4, 8.4, 5.4), [Color("FF5A5F"), Color("FFF3E0")][k % 2]])
			for s in [-1.0, 1.0]:
				for z in [-1.0, 1.0]:
					r.append(["cyl", Vector3(s * 1.1, -4.2, z * 1.1), Vector3(0.07, 2.4, 0.07), Color("5B4470")])
			return forme(r)
		"dirigeable":
			var r := [["boule", Vector3.ZERO, Vector3(5.5, 5.5, 15), Color("C9803A")], ["boite", Vector3(0, -3.3, 0.5), Vector3(1.8, 1.5, 5.0), Color("5C3F4B")]]
			for k in 4:
				r.append(["anneau", Vector3(0, 0, -4.5 + k * 3.0), Vector3(5.7, 3, 5.7) * [0.84, 1.0, 1.0, 0.84][k], Color("8A4F2A"), Vector3(90, 0, 0)])
				r.append(["boite", Vector3(cos(k * PI / 2.0) * 2.2, sin(k * PI / 2.0) * 2.2, 6.2), Vector3(3.0, 0.2, 2.4), Color("F4A340"), Vector3(0, 0, k * 90)])
			return forme(r)
		"lanterne_volante":
			return forme([["cyl", o, Vector3(1.5, 1.7, 1.5), Color("FFB347")], ["boule", Vector3(0, 0.85, 0), Vector3(1.5, 0.8, 1.5), Color("FFC870")], ["cyl", Vector3(0, -0.85, 0), Vector3(1.2, 0.15, 1.2), Color("FFE9A8")]])
		"mouette":
			return forme([["boule", o, Vector3(0.4, 0.36, 1.2), Color.WHITE], ["lame", Vector3(-0.95, 0.15, 0), Vector3(0.5, 1.7, 0.06), Color("E8EEF6"), Vector3(90, 0, 80)], ["lame", Vector3(0.95, 0.15, 0), Vector3(0.5, 1.7, 0.06), Color("E8EEF6"), Vector3(90, 0, -80)], ["cone", Vector3(0, 0, -0.7), Vector3(0.12, 0.25, 0.1), Color("FFB03A"), Vector3(-90, 0, 0)]])
		"creme":
			var r := [["boule", o, Vector3(0.8, 0.72, 0.22), Color("FFF6E8")]]
			for k in 7:
				var a := TAU * k / 7.0
				r.append(["boule", Vector3(cos(a) * 0.36, sin(a) * 0.32, 0.02), Vector3(0.24, 0.24, 0.18), Color("FFFFFF") if k % 2 == 0 else Color("FFE3EC")])
			r.append(["boule", Vector3(0.05, 0.08, -0.12), Vector3(0.16, 0.16, 0.14), Color("E63950")])
			return forme(r)
		"cible":
			return forme([["anneau", o, Vector3(9.0, 0.3, 9.0), Color("FF3B2F")], ["anneau", o, Vector3(5.0, 0.3, 5.0), Color("FFD23F")], ["boite", o, Vector3(8.6, 0.06, 0.35), Color("FF3B2F")], ["boite", o, Vector3(0.35, 0.06, 8.6), Color("FF3B2F")]])
		"fusee", "fusees":
			var r := []
			for q in ([Vector3.ZERO] if nom == "fusee" else [Vector3(-0.55, -0.2, 0), Vector3(0.55, -0.2, 0), Vector3(0, 0.5, 0)]):
				var e := 1.0 if nom == "fusee" else 0.7
				r.append_array([["cyl", q, Vector3(0.6, 1.1, 0.6) * e, Color("F4F4FA")], ["cone", q + Vector3(0, 0.8, 0) * e, Vector3(0.62, 0.6, 0.62) * e, Color("FF5A3D")], ["cyl", q, Vector3(0.63, 0.2, 0.63) * e, Color("FF8A3D")],
					["boule", q + Vector3(0, 0.25, -0.28) * e, Vector3(0.24, 0.24, 0.12) * e, Color("4FB8FF")], ["cone", q + Vector3(0, -0.8, 0) * e, Vector3(0.45, 0.6, 0.45) * e, Color("FFD23F"), Vector3(180, 0, 0)]])
				for s in 3:
					var a := TAU * s / 3.0
					r.append(["boite", q + Vector3(cos(a) * 0.36, -0.42, sin(a) * 0.36) * e, Vector3(0.36, 0.42, 0.07) * e, Color("FF5A3D"), Vector3(0, -rad_to_deg(a), 0)])
			return forme(r)
		"bulle":
			return forme([["boule", o, Vector3(1.3, 1.3, 1.3), Color("8FE0FF")], ["boule", Vector3(-0.28, 0.32, -0.42), Vector3(0.36, 0.26, 0.2), Color.WHITE], ["boule", Vector3(0.75, -0.5, 0), Vector3(0.45, 0.45, 0.45), Color("B9ECFF")], ["boule", Vector3(-0.72, -0.55, 0.1), Vector3(0.3, 0.3, 0.3), Color("B9ECFF")]])
		"comete":
			var r := [["boule", o, Vector3(0.8, 0.8, 0.5), Color("FFE14D")]]
			for k in 5:
				var a := PI / 2.0 + TAU * k / 5.0
				r.append(["cone", Vector3(cos(a) * 0.55, sin(a) * 0.55, 0), Vector3(0.55, 0.62, 0.36), Color("FFE14D"), Vector3(0, 0, rad_to_deg(a) - 90)])
			for s in [-1.0, 1.0]:
				r.append(["boule", Vector3(s * 0.15, 0.08, -0.25), Vector3(0.11, 0.22, 0.08), Color("2B2233")])
			return forme(r)
		"boomerang":
			return forme([["boule", Vector3(-0.42, 0, 0.2), Vector3(1.4, 0.2, 0.42), Color("35B8F0"), Vector3(0, 38, 0)], ["boule", Vector3(0.42, 0, 0.2), Vector3(1.4, 0.2, 0.42), Color("35B8F0"), Vector3(0, -38, 0)], ["boule", Vector3(0, 0, -0.2), Vector3(0.5, 0.24, 0.5), Color("FFE066")],
				["boule", Vector3(-0.88, 0, 0.56), Vector3(0.4, 0.22, 0.34), Color.WHITE], ["boule", Vector3(0.88, 0, 0.56), Vector3(0.4, 0.22, 0.34), Color.WHITE]])
		"aimant":
			var r := []
			for k in 9:
				var a := PI + PI * k / 8.0
				r.append(["boule", Vector3(cos(a) * 0.5, sin(a) * 0.5 - 0.05, 0), Vector3(0.4, 0.4, 0.36), Color("FF3355")])
			for s in [-1.0, 1.0]:
				r.append(["cyl", Vector3(s * 0.5, 0.2, 0), Vector3(0.38, 0.5, 0.36), Color("FF3355")])
				r.append(["cyl", Vector3(s * 0.5, 0.58, 0), Vector3(0.39, 0.3, 0.37), Color("F2F5FA")])
			return forme(r)
		"tarte":
			var r := [["cyl", Vector3(0, -0.2, 0), Vector3(1.4, 0.3, 1.4), Color("D9964A")], ["boule", Vector3(0, 0, 0), Vector3(1.3, 0.6, 1.3), Color("FFF6E8")], ["boule", Vector3(0, 0.3, 0), Vector3(0.7, 0.5, 0.7), Color.WHITE], ["boule", Vector3(0, 0.62, 0), Vector3(0.3, 0.3, 0.3), Color("E63950")]]
			for k in 10:
				var a := TAU * k / 10.0
				r.append(["boule", Vector3(cos(a) * 0.62, -0.02, sin(a) * 0.62), Vector3(0.28, 0.24, 0.28), Color("F0B565")])
			return forme(r)
		"retrecisseur":
			return forme([["cyl", Vector3(0, 0.1, 0.1), Vector3(0.5, 0.9, 0.5), Color("8E44EC"), Vector3(90, 0, 0)], ["anneau", Vector3(0, 0.1, -0.4), Vector3(0.9, 0.5, 0.9), Color("FFD23F"), Vector3(90, 0, 0)], ["anneau", Vector3(0, 0.1, -0.7), Vector3(0.65, 0.4, 0.65), Color("5BE3FF"), Vector3(90, 0, 0)],
				["boule", Vector3(0, 0.1, -0.95), Vector3(0.3, 0.3, 0.3), Color("FF7AF0")], ["boite", Vector3(0, -0.4, 0.3), Vector3(0.24, 0.6, 0.3), Color("3A2F5B"), Vector3(-18, 0, 0)], ["boule", Vector3(0, 0.42, 0.25), Vector3(0.32, 0.4, 0.32), Color("5BE3FF")]])
		"klaxon":
			return forme([["cone", Vector3(0, 0, -0.35), Vector3(1.3, 1.1, 1.3), Color("FFC93C"), Vector3(90, 0, 0)], ["cyl", Vector3(0, 0, -0.9), Vector3(1.34, 0.08, 1.34), Color("FFE58A"), Vector3(90, 0, 0)], ["cyl", Vector3(0, 0, 0.3), Vector3(0.22, 0.6, 0.22), Color("E0A020"), Vector3(90, 0, 0)], ["boule", Vector3(0, 0, 0.8), Vector3(0.66, 0.66, 0.74), Color("2B2233")]])
		"ballons":
			var r := []
			for k in 3:
				var q := Vector3(cos(TAU * k / 3.0 + PI / 2.0), sin(TAU * k / 3.0 + PI / 2.0), 0) * 0.5
				r.append_array([["boule", q, Vector3(0.85, 0.85, 0.85), Color("FF5A5F")], ["cyl", q, Vector3(0.87, 0.22, 0.87), Color.WHITE]])
			return forme(r)
		"meteore":
			var r := [["boule", o, Vector3(1.5, 1.4, 1.5), Color("6B3F3A")]]
			for k in 9:
				var a := k * 2.4
				var y := 1.0 - 2.0 * (k + 0.5) / 9.0
				var p := Vector3(cos(a) * sqrt(1.0 - y * y), y, sin(a) * sqrt(1.0 - y * y)) * 0.6
				r.append(["boule", p, Vector3(0.55, 0.5, 0.55), Color("FF7A2F") if k % 3 == 0 else Color("55302F")])
				if k % 3 == 1:
					r.append(["boule", p * 1.25, Vector3(0.22, 0.22, 0.22), Color("FFD23F")])
			return forme(r)
		"nuage":
			return forme([["boule", o, Vector3(1.8, 1.1, 1.3), Color("6B6F8F")], ["boule", Vector3(-0.8, -0.1, 0), Vector3(1.1, 0.8, 1.0), Color("7D82A5")], ["boule", Vector3(0.8, -0.1, 0), Vector3(1.1, 0.8, 1.0), Color("7D82A5")], ["cone", Vector3(0, -0.8, 0), Vector3(0.4, 0.9, 0.2), Color("FFE066"), Vector3(180, 0, 12)]])
	return forme([["boite", o, Vector3.ONE, Color.MAGENTA]])
