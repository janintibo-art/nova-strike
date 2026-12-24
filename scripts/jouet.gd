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
				m.radial_segments = 16
				m.rings = 8
			"boite": m = BoxMesh.new()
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


## Un kart et son pilote. Rend {corps, pilote, roues: [av g, av d, ar g, ar d]} sous « parent ». L'avant est -Z.
static func kart(parent: Node3D, p: Dictionary) -> Dictionary:
	var c: Color = p["c"]
	var c2: Color = p["c2"]
	var noir := Color(0.13, 0.13, 0.17)
	var gris := Color(0.75, 0.78, 0.85)
	var corps := pose(parent, forme([
		["boite", Vector3(0, 0.38, 0.1), Vector3(1.0, 0.22, 2.3), noir],
		["boule", Vector3(0, 0.55, -0.85), Vector3(1.05, 0.55, 1.5), c],
		["boule", Vector3(0, 0.62, -0.9), Vector3(0.36, 0.52, 1.52), c2],
		["boule", Vector3(-0.62, 0.52, 0.15), Vector3(0.5, 0.5, 1.4), c],
		["boule", Vector3(0.62, 0.52, 0.15), Vector3(0.5, 0.5, 1.4), c],
		["boite", Vector3(0, 0.34, -1.6), Vector3(1.5, 0.14, 0.3), c2],
		["boite", Vector3(0, 0.8, 0.72), Vector3(0.8, 0.75, 0.2), noir, Vector3(-12, 0, 0)],
		["boite", Vector3(0, 0.6, 1.05), Vector3(0.85, 0.45, 0.5), gris],
		["cyl", Vector3(-0.28, 0.75, 1.35), Vector3(0.2, 0.55, 0.2), gris, Vector3(65, 0, 0)],
		["cyl", Vector3(0.28, 0.75, 1.35), Vector3(0.2, 0.55, 0.2), gris, Vector3(65, 0, 0)],
		["anneau", Vector3(0, 0.98, -0.38), Vector3(0.52, 0.5, 0.52), noir, Vector3(62, 0, 0)],
	]))
	var roues := []
	var roue := forme([["cyl", Vector3.ZERO, Vector3(0.66, 0.36, 0.66), noir, Vector3(0, 0, 90)],
		["cyl", Vector3.ZERO, Vector3(0.36, 0.4, 0.36), c2, Vector3(0, 0, 90)], ["boite", Vector3.ZERO, Vector3(0.42, 0.1, 0.32), gris]])
	for q in [Vector3(-0.82, 0.33, -0.95), Vector3(0.82, 0.33, -0.95), Vector3(-0.86, 0.36, 0.85), Vector3(0.86, 0.36, 0.85)]:
		var r := pose(parent, roue)
		r.position = q
		roues.append(r)
	var pilote := pose(parent, _pilote(p))
	pilote.position = Vector3(0, 0.6, 0.28)
	return {"corps": corps, "pilote": pilote, "roues": roues}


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
	]
	var c2: Color = p["c2"]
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
		"nuage":
			return forme([["boule", o, Vector3(1.8, 1.1, 1.3), Color("6B6F8F")], ["boule", Vector3(-0.8, -0.1, 0), Vector3(1.1, 0.8, 1.0), Color("7D82A5")], ["boule", Vector3(0.8, -0.1, 0), Vector3(1.1, 0.8, 1.0), Color("7D82A5")], ["cone", Vector3(0, -0.8, 0), Vector3(0.4, 0.9, 0.2), Color("FFE066"), Vector3(180, 0, 12)]])
	return forme([["boite", o, Vector3.ONE, Color.MAGENTA]])
