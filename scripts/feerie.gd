class_name Feerie
extends RefCounted
## Luméria, la planète féerique : formes, couleurs et matériaux « livre d'images ».
## Tout est fabriqué ici par le code (aucun fichier 3D) : chaque objet est UN seul maillage
## coloré à la peinture (couleur par sommet), dessiné en aplats avec un contour à l'encre.
## Convention : COLOR.rgb = peinture, COLOR.a = lueur (0 à 0,98), UV.x = balancement au vent,
## UV.y = vitesse du battement d'ailes. L'avant d'une créature est -Z.

const OBJET := preload("res://shaders/feerie_objet.gdshader")
const ENCRE := preload("res://shaders/feerie_encre.gdshader")
const DECOR := preload("res://shaders/feerie_decor.gdshader")
const DECOR_ENCRE := preload("res://shaders/feerie_decor_encre.gdshader")

const ROSE := Color(1.0, 0.52, 0.68)
const CORAIL := Color(1.0, 0.45, 0.42)
const LILAS := Color(0.76, 0.6, 1.0)
const VIOLET := Color(0.52, 0.36, 0.86)
const MENTHE := Color(0.5, 0.92, 0.76)
const CIEL := Color(0.5, 0.8, 1.0)
const CREME := Color(1.0, 0.95, 0.84)
const OR := Color(1.0, 0.82, 0.32)
const FEUILLE := Color(0.42, 0.78, 0.48)
const BOIS := Color(0.68, 0.46, 0.42)
const NUIT := Color(0.2, 0.12, 0.3)
const BLANC := Color(1.0, 1.0, 1.0)

## Vrai quand on est sur Luméria : tirs, explosions, ennemis et vaisseau changent de style.
static var on := false
static var _mats := {}
static var _meshes := {}
## Éclairage courant, copié dans tous les matériaux.
static var _look := {}


# ------------------------------------------------------------------ matériaux
static func _new_mat(shader: Shader) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = shader
	for k in _look:
		m.set_shader_parameter(k, _look[k])
	return m


## Matériau des créatures. tint colore un maillage sans peinture (vaisseau, boîtes).
static func mat(tint: Color = BLANC, lueur: float = 0.0, ink: bool = true) -> ShaderMaterial:
	var key := "o_%s_%.2f_%s" % [tint.to_html(), lueur, ink]
	if not _mats.has(key):
		var m := _new_mat(OBJET)
		m.set_shader_parameter("tint", tint)
		m.set_shader_parameter("lueur", lueur)
		if ink:
			# Seul le matériau de base bat des ailes : les autres maillages se servent d'UV pour autre chose.
			var vivant := tint == BLANC and lueur == 0.0
			m.set_shader_parameter("ailes", 1.0 if vivant else 0.0)
			var ek := "encre_%s" % vivant
			if not _mats.has(ek):
				_mats[ek] = _new_mat(ENCRE)
				_mats[ek].set_shader_parameter("ailes", 1.0 if vivant else 0.0)
			m.next_pass = _mats[ek]
		_mats[key] = m
	return _mats[key]


## Haie ou pavage peint en écailles (tunnel de ronces) ; taille = largeur d'une feuille.
static func motif_mat(tint: Color, taille: float) -> ShaderMaterial:
	var key := "m_%s_%.2f" % [tint.to_html(), taille]
	if not _mats.has(key):
		var m := _new_mat(OBJET)
		m.set_shader_parameter("tint", tint)
		m.set_shader_parameter("motif", taille)
		_mats[key] = m
	return _mats[key]


static func decor_mat(ink: bool = true) -> ShaderMaterial:
	var key := "decor_%s" % ink
	if not _mats.has(key):
		var m := _new_mat(DECOR)
		if ink:
			_mats["decor_encre"] = _new_mat(DECOR_ENCRE)
			m.next_pass = _mats["decor_encre"]
		_mats[key] = m
	return _mats[key]


static func register(name: String, m: ShaderMaterial) -> void:
	_mats[name] = m
	for k in _look:
		m.set_shader_parameter(k, _look[k])


static func set_look(look: Dictionary) -> void:
	_look = look
	for m in _mats.values():
		for k in look:
			m.set_shader_parameter(k, look[k])


static func set_offset(o: float) -> void:
	for k in ["decor_true", "decor_false", "decor_encre", "sol", "petales"]:
		if _mats.has(k):
			_mats[k].set_shader_parameter("offset", o)


## Contour plus épais et prune pour que l'affichage reste lisible sur un décor clair.
static func hud_look(n: Node, active: bool, encre := Color(0.24, 0.1, 0.36, 1.0)) -> void:
	if n is Label:
		if not n.has_meta("trait"):
			n.set_meta("trait", n.get_theme_constant("outline_size"))
		n.add_theme_constant_override("outline_size", int(n.get_meta("trait") * (2.4 if active else 1.0)))
		n.add_theme_color_override("font_outline_color", encre if active else Color(0, 0, 0, 0.85))
	for ch in n.get_children():
		hud_look(ch, active, encre)


## Redessine un modèle normal (vaisseau, cockpit) en dessin animé, ou lui rend ses matériaux.
static func toonify(n: Node, active: bool) -> void:
	if n is MeshInstance3D and n.mesh != null:
		var mi: MeshInstance3D = n
		if mi.has_meta("avant"):
			if not active:
				mi.material_override = mi.get_meta("avant")
				mi.remove_meta("avant")
		elif mi.material_override is StandardMaterial3D:
			var o: StandardMaterial3D = mi.material_override
			if active and o.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED and o.shading_mode != BaseMaterial3D.SHADING_MODE_UNSHADED:
				mi.set_meta("avant", o)
				mi.material_override = mat(OR if o.albedo_color.b > o.albedo_color.r * 2.0 else (Color(0.42, 0.3, 0.68) if o.albedo_color.get_luminance() < 0.3 else CREME))
		elif mi.material_override == null:
			for i in mi.mesh.get_surface_count():
				if not active:
					mi.set_surface_override_material(i, null)
					continue
				var src := mi.mesh.surface_get_material(i) as BaseMaterial3D
				if src == null or src.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
					continue
				var c := src.albedo_color
				# Les parties sombres deviennent prune : pas de noir dans un livre d'images.
				c = VIOLET if c.get_luminance() < 0.25 else c.lerp(CREME, 0.6)
				var lum := 0.0
				if src.emission_enabled:
					# Accents bleus de l'espace : rose bonbon ici.
					c = ROSE.lerp(src.emission, 0.2)
					lum = 0.35
				mi.set_surface_override_material(i, mat(c, lum))
	for ch in n.get_children():
		toonify(ch, active)


# ------------------------------------------------------------------ fabrique de formes
class Forme:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var u := PackedVector2Array()
	var ix := PackedInt32Array()
	var glow := 0.0
	var sway := 0.0
	var flap := 0.0

	func _pt(p: Vector3, nn: Vector3, col: Color) -> void:
		v.append(p)
		n.append(nn)
		c.append(Color(col.r, col.g, col.b, glow))
		u.append(Vector2(sway, flap))

	func _grid(w: int, rows: int, base: int) -> void:
		for r in rows:
			for k in w:
				var a := base + r * (w + 1) + k
				var b := a + w + 1
				ix.append_array([a, a + 1, b, a + 1, b + 1, b])

	## Forme tournée : profil [rayon, hauteur], couleurs étalées du bas vers le haut.
	func tour(prof: Array, cols: Array, xf := Transform3D(), seg := 12, cannele := 0.0, nc := 6) -> Forme:
		var base := v.size()
		var nb := xf.basis.inverse().transposed()
		for r in prof.size():
			var a: Vector2 = prof[maxi(r - 1, 0)]
			var b: Vector2 = prof[mini(r + 1, prof.size() - 1)]
			var t := (b - a).normalized()
			var col := _mix(cols, float(r) / maxf(prof.size() - 1, 1))
			for k in seg + 1:
				var an := TAU * k / seg
				var rad: float = prof[r].x * (1.0 + cannele * cos(an * nc))
				var dir := Vector3(cos(an), 0, sin(an))
				_pt(xf * (dir * rad + Vector3(0, prof[r].y, 0)), (nb * (dir * t.y - Vector3(0, t.x, 0))).normalized(), col)
		_grid(seg, prof.size() - 1, base)
		return self

	static func _mix(cols: Array, t: float) -> Color:
		if cols.size() == 1:
			return cols[0]
		var x := t * (cols.size() - 1)
		var i := mini(int(x), cols.size() - 2)
		return (cols[i] as Color).lerp(cols[i + 1], x - i)

	## Boule (ou œuf avec l'échelle).
	func boule(at: Vector3, s: Vector3, cols: Array, rot := Vector3.ZERO, seg := 12, rings := 7) -> Forme:
		var prof := []
		for r in rings + 1:
			var a := PI * r / rings
			prof.append(Vector2(sin(a), -cos(a)))
		return tour(prof, cols, Transform3D(Basis.from_euler(rot).scaled_local(s), at), seg)

	func cone(at: Vector3, r: float, h: float, cols: Array, rot := Vector3.ZERO, seg := 10) -> Forme:
		return tour([Vector2(0, 0), Vector2(r, 0.0), Vector2(r * 0.55, h * 0.45), Vector2(0.0, h)], cols, Transform3D(Basis.from_euler(rot), at), seg)

	## Tuyau le long de points, rayons étalés.
	func tuyau(pts: Array, r0: float, r1: float, cols: Array, seg := 7) -> Forme:
		var base := v.size()
		var up := Vector3(0.13, 0.31, 0.94).normalized()
		for i in pts.size():
			var t: Vector3 = ((pts[mini(i + 1, pts.size() - 1)] as Vector3) - (pts[maxi(i - 1, 0)] as Vector3)).normalized()
			var side := t.cross(up).normalized()
			var up2 := side.cross(t)
			var f := float(i) / (pts.size() - 1)
			for k in seg + 1:
				var a := TAU * k / seg
				var d := side * cos(a) + up2 * sin(a)
				_pt(pts[i] + d * lerpf(r0, r1, f), d, _mix(cols, f))
		_grid(seg, pts.size() - 1, base)
		return self

	## Aile ou pétale plat : contour sombre, cœur coloré (vitrail).
	func aile(centre: Vector3, bord: Array, col: Color, coeur: Color, contour := NUIT) -> Forme:
		var nn: Vector3 = ((bord[1] as Vector3) - centre).cross((bord[0] as Vector3) - centre).normalized()
		if nn.y < 0.0:
			nn = -nn
		var m := bord.size()
		var base := v.size()
		_pt(centre, nn, coeur)
		var g := glow
		for ring in [[0.5, coeur], [0.52, col], [0.86, col], [0.88, contour], [1.0, contour]]:
			glow = 0.0 if ring[1] == contour else g
			for p in bord:
				_pt(centre.lerp(p, ring[0]), nn, ring[1])
		glow = g
		for k in m:
			var k2 := (k + 1) % m
			ix.append_array([base, base + 1 + k, base + 1 + k2])
			for r in 4:
				var a := base + 1 + r * m + k
				var b := base + 1 + r * m + k2
				ix.append_array([a, a + m, b, b, a + m, b + m])
		return self

	## Étoile en relief (axe Z).
	func etoile(at: Vector3, r: float, ep: float, cols: Array, branches := 5, creux := 0.48) -> Forme:
		for s in [1.0, -1.0]:
			for k in branches * 2:
				var a0 := PI * k / branches + PI / 2.0
				var a1 := PI * (k + 1) / branches + PI / 2.0
				var p0 := Vector3(cos(a0), sin(a0), 0) * (r if k % 2 == 0 else r * creux)
				var p1 := Vector3(cos(a1), sin(a1), 0) * (r if k % 2 == 1 else r * creux)
				var b := v.size()
				var mid := (p0 + p1).normalized()
				_pt(at + Vector3(0, 0, ep * s), Vector3(0, 0, s), cols[-1])
				_pt(at + p0, (p0.normalized() + Vector3(0, 0, s * 0.6)).normalized(), cols[0])
				_pt(at + p1, (p1.normalized() + Vector3(0, 0, s * 0.6)).normalized(), cols[0])
				ix.append_array([b, b + 2, b + 1] if s > 0.0 else [b, b + 1, b + 2])
				mid = mid
		return self

	## Deux yeux brillants (créatures : regard vers -Z).
	func yeux(x: float, y: float, z: float, r: float, iris := NUIT) -> Forme:
		for s in [-1.0, 1.0]:
			boule(Vector3(x * s, y, z), Vector3(r, r * 1.2, r * 0.7), [BLANC], Vector3.ZERO, 10, 6)
			boule(Vector3(x * s * 0.94, y, z - r * 0.4), Vector3(r * 0.6, r * 0.8, r * 0.5), [iris], Vector3.ZERO, 8, 5)
			boule(Vector3(x * s * 0.94 + r * 0.2, y + r * 0.35, z - r * 0.82), Vector3.ONE * r * 0.2, [BLANC], Vector3.ZERO, 6, 4)
		return self

	func fin() -> ArrayMesh:
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = v
		arr[Mesh.ARRAY_NORMAL] = n
		arr[Mesh.ARRAY_COLOR] = c
		arr[Mesh.ARRAY_TEX_UV] = u
		arr[Mesh.ARRAY_INDEX] = ix
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		return m


## Maillage partagé, fabriqué une seule fois.
static func mesh(id: String) -> ArrayMesh:
	if not _meshes.has(id):
		var f := Forme.new()
		_build(id, f)
		_meshes[id] = f.fin()
	return _meshes[id]


## Prépare tout d'avance (pendant l'écran titre) pour ne pas saccader en jeu. Rend faux quand c'est fini.
static var _todo := ["champi0", "champi1", "champi2", "arbre0", "arbre1", "arbre2", "fleur0", "fleur1", "touffe",
	"maison", "arche", "ile", "chateau", "papillon0", "papillon1", "papillon2", "libellule", "luciole", "graine", "ballon",
	"spore", "tournesol", "scarabee", "hibou", "carpe", "dragon_tete", "dragon_corps", "dragon_queue", "etoile", "petale", "buisson"]


static func prepare_step() -> bool:
	if _todo.is_empty():
		return false
	mesh(_todo.pop_back())
	return true


static func _ovale(centre: Vector3, ax: Vector3, ay: Vector3, m := 12) -> Array:
	var r := []
	for k in m:
		var a := TAU * k / m
		r.append(centre + ax * cos(a) + ay * sin(a))
	return r


static func _build(id: String, f: Forme) -> void:
	var i := int(id.right(1)) if id.right(1).is_valid_int() else 0
	match id.rstrip("0123456789"):
		"champi":
			_champi(f, Vector3.ZERO, 1.0, i)
			_champi(f, Vector3(5.2, 0, 1.5), 0.45, (i + 1) % 3)
			_champi(f, Vector3(-4.0, 0, 2.6), 0.32, i)
		"arbre":
			_arbre(f, i)
		"fleur":
			_fleur(f, i)
		"touffe":
			f.sway = 0.25
			for k in 7:
				var a := TAU * k / 7.0
				var p := Vector3(cos(a), 0, sin(a)) * (0.5 + 0.35 * (k % 3))
				f.cone(p, 0.16, 1.3 + 0.35 * (k % 3), [FEUILLE, FEUILLE, Color(0.72, 0.95, 0.62)], Vector3(sin(a) * 0.35, 0, -cos(a) * 0.35), 5)
			f.glow = 0.35
			for k in 3:
				var a := TAU * k / 3.0 + 0.4
				var col: Color = [ROSE, OR, LILAS][k]
				f.boule(Vector3(cos(a) * 0.9, 1.6 + 0.25 * k, sin(a) * 0.9), Vector3(0.34, 0.24, 0.34), [col, col.lerp(BLANC, 0.5)], Vector3.ZERO, 7, 4)
		"maison":
			_maison(f)
		"arche":
			_arche(f)
		"ile":
			_ile(f)
		"chateau":
			_chateau(f, 1.0)
		"buisson":
			for k in 5:
				var a := TAU * k / 5.0
				f.boule(Vector3(cos(a) * 0.9, 0.2 * (k % 2), sin(a) * 1.5), Vector3(0.95, 1.0, 1.1), [FEUILLE.darkened(0.12), FEUILLE, Color(0.66, 0.92, 0.6)], Vector3.ZERO, 8, 5)
			f.glow = 0.5
			for k in 4:
				var a := TAU * k / 4.0 + 0.5
				f.boule(Vector3(cos(a) * 1.7, 0.4 + 0.3 * (k % 2), sin(a) * 2.2), Vector3.ONE * 0.36, [[ROSE, OR, LILAS, CORAIL][k]], Vector3.ZERO, 7, 4)
		"papillon":
			_papillon(f, i)
		"libellule":
			f.boule(Vector3(0, 0, -0.9), Vector3(0.42, 0.4, 0.42), [MENTHE, CIEL])
			f.yeux(0.3, 0.12, -1.12, 0.26, VIOLET)
			for k in 7:
				f.boule(Vector3(0, -0.04 * k, -0.35 + k * 0.42), Vector3.ONE * (0.32 - k * 0.028), [CIEL if k % 2 == 0 else MENTHE], Vector3.ZERO, 8, 5)
			f.flap = 3.2
			f.glow = 0.25
			for s in [-1.0, 1.0]:
				f.aile(Vector3(1.4 * s, 0.1, -0.5), _ovale(Vector3(1.35 * s, 0.1, -0.5), Vector3(1.3 * s, 0, -0.25), Vector3(0, 0, 0.34)), Color(0.75, 0.95, 1.0), BLANC)
				f.aile(Vector3(1.2 * s, 0.1, 0.35), _ovale(Vector3(1.15 * s, 0.1, 0.35), Vector3(1.1 * s, 0, 0.3), Vector3(0, 0, 0.3)), Color(0.85, 0.8, 1.0), BLANC)
		"luciole":
			f.boule(Vector3.ZERO, Vector3(0.62, 0.6, 0.62), [VIOLET, LILAS])
			f.yeux(0.26, 0.14, -0.5, 0.2)
			f.glow = 0.95
			f.boule(Vector3(0, -0.05, 0.85), Vector3(0.62, 0.62, 0.8), [OR, Color(1.0, 0.95, 0.6)])
			f.glow = 0.0
			for s in [-1.0, 1.0]:
				f.tuyau([Vector3(0.2 * s, 0.5, -0.3), Vector3(0.35 * s, 0.95, -0.5), Vector3(0.6 * s, 1.1, -0.8)], 0.05, 0.05, [VIOLET], 5)
			f.flap = 3.6
			for s in [-1.0, 1.0]:
				f.aile(Vector3(0.9 * s, 0.4, 0.3), _ovale(Vector3(0.85 * s, 0.4, 0.3), Vector3(0.8 * s, 0, 0.3), Vector3(0, 0, 0.4)), CREME, BLANC)
		"graine":
			f.boule(Vector3.ZERO, Vector3.ONE * 0.62, [LILAS, ROSE])
			for k in 22:
				var y := 1.0 - 2.0 * (k + 0.5) / 22.0
				var a := k * 2.39996
				var d := Vector3(cos(a) * sqrt(1.0 - y * y), y, sin(a) * sqrt(1.0 - y * y))
				f.glow = 0.0
				f.tuyau([d * 0.5, d * 0.95], 0.05, 0.03, [CREME], 4)
				f.glow = 0.3
				f.boule(d * 1.0, Vector3.ONE * 0.2, [CREME, BLANC], Vector3.ZERO, 6, 4)
		"ballon":
			_champi(f, Vector3(0, -1.1, 0), 0.22, 2)
			f.boule(Vector3(0, -1.35, 0), Vector3(0.6, 0.42, 0.6), [BOIS, OR], Vector3.ZERO, 10, 5)
			f.yeux(0.22, -0.3, -0.42, 0.2)
			for s in [-1.0, 1.0]:
				f.tuyau([Vector3(0.95 * s, 0.4, 0), Vector3(0.5 * s, -1.2, 0)], 0.03, 0.03, [NUIT], 4)
		"spore":
			f.glow = 0.4
			f.boule(Vector3.ZERO, Vector3.ONE * 0.7, [CORAIL, ROSE])
			f.glow = 0.0
			for k in 14:
				var y := 1.0 - 2.0 * (k + 0.5) / 14.0
				var a := k * 2.39996
				var d := Vector3(cos(a) * sqrt(1.0 - y * y), y, sin(a) * sqrt(1.0 - y * y))
				f.tour([Vector2(0.2, 0), Vector2(0.0, 0.55)], [VIOLET, OR], Transform3D(Basis(Quaternion(Vector3.UP, d)), d * 0.58), 6)
		"tournesol":
			f.tuyau([Vector3(0, -2.4, 0.9), Vector3(0.3, -1.4, 0.7), Vector3(0, -0.2, 0.3)], 0.16, 0.2, [FEUILLE.darkened(0.1), FEUILLE])
			for s in [-1.0, 1.0]:
				f.aile(Vector3(0.8 * s, -1.6, 0.7), _ovale(Vector3(0.9 * s, -1.5, 0.7), Vector3(0.8 * s, 0.3, 0), Vector3(0, 0.1, 0.4)), FEUILLE, MENTHE)
			for k in 12:
				var a := TAU * k / 12.0
				f.boule(Vector3(cos(a) * 1.35, sin(a) * 1.35, 0.1), Vector3(0.62, 0.3, 0.14), [OR if k % 2 == 0 else Color(1.0, 0.65, 0.3)], Vector3(0, 0, a), 8, 5)
			f.boule(Vector3.ZERO, Vector3(1.0, 1.0, 0.45), [Color(0.62, 0.36, 0.4), Color(0.8, 0.5, 0.42)])
			f.yeux(0.36, 0.22, -0.42, 0.26, VIOLET)
			f.boule(Vector3(0, -0.38, -0.42), Vector3(0.24, 0.2, 0.14), [NUIT], Vector3.ZERO, 8, 5)
		"scarabee":
			_scarabee(f)
		"hibou":
			_hibou(f)
		"carpe":
			f.boule(Vector3.ZERO, Vector3(0.62, 0.72, 1.5), [CREME, BLANC, CORAIL], Vector3.ZERO, 14, 9)
			f.yeux(0.42, 0.2, -1.05, 0.2)
			f.boule(Vector3(0, -0.12, -1.45), Vector3(0.24, 0.16, 0.16), [ROSE])
			f.glow = 0.3
			f.aile(Vector3(0, 0.1, 2.0), _ovale(Vector3(0, 0.1, 2.1), Vector3(0.12, 0.95, 0.2), Vector3(0, 0, 0.8)), CORAIL, OR)
			f.aile(Vector3(0, 0.95, 0.1), _ovale(Vector3(0, 0.95, 0.15), Vector3(0, 0.5, 0.2), Vector3(0, 0, 0.75)), CORAIL, OR)
			f.flap = 0.9
			for s in [-1.0, 1.0]:
				f.aile(Vector3(1.1 * s, -0.1, -0.2), _ovale(Vector3(1.15 * s, -0.1, 0.0), Vector3(0.75 * s, 0, 0.3), Vector3(0, 0, 0.5)), CORAIL, OR)
		"dragon_tete":
			_dragon_tete(f)
		"dragon_corps":
			f.boule(Vector3.ZERO, Vector3(1.35, 1.35, 1.5), [CREME, MENTHE, Color(0.3, 0.72, 0.78)], Vector3.ZERO, 14, 9)
			f.glow = 0.6
			f.cone(Vector3(0, 1.15, 0), 0.5, 1.5, [ROSE, OR], Vector3(0.35, 0, 0), 7)
			for s in [-1.0, 1.0]:
				f.boule(Vector3(1.25 * s, 0.25, 0), Vector3(0.2, 0.34, 0.34), [OR], Vector3.ZERO, 8, 5)
		"dragon_queue":
			for k in 7:
				var a := TAU * k / 7.0
				f.glow = 0.4
				f.boule(Vector3(cos(a) * 0.9, sin(a) * 0.9, 0.9), Vector3(0.42, 0.42, 1.5), [ROSE, OR], Vector3(-sin(a) * 0.5, cos(a) * 0.5, 0), 8, 6)
		"etoile":
			f.glow = 0.45
			f.etoile(Vector3.ZERO, 1.0, 0.42, [OR, Color(1.0, 0.97, 0.75)])
		"petale":
			f.boule(Vector3.ZERO, Vector3(0.5, 0.12, 0.85), [BLANC], Vector3.ZERO, 7, 4)


static func _champi(f: Forme, at: Vector3, s: float, i: int) -> void:
	var c: Color = [CORAIL, VIOLET.lightened(0.15), Color(0.32, 0.72, 0.86)][i]
	var xf := Transform3D(Basis().scaled(Vector3.ONE * s), at)
	f.glow = 0.0
	f.tour([Vector2(1.5, -2), Vector2(1.35, 0.6), Vector2(0.85, 3.0), Vector2(0.8, 6.0), Vector2(1.1, 8.0)], [LILAS.lerp(CREME, 0.5), CREME, CREME], xf, 11)
	# Collerette, puis lamelles qui luisent sous le chapeau.
	f.tour([Vector2(0.85, 5.6), Vector2(1.7, 5.0), Vector2(0.82, 6.0)], [CREME, ROSE.lerp(BLANC, 0.4), CREME], xf, 12, 0.08, 6)
	f.glow = 0.55
	f.tour([Vector2(1.0, 7.9), Vector2(3.0, 7.5), Vector2(5.0, 7.0)], [OR, OR.lerp(ROSE, 0.4), c.lerp(BLANC, 0.5)], xf, 18, 0.03, 9)
	f.glow = 0.1
	f.tour([Vector2(5.0, 7.0), Vector2(5.35, 7.4), Vector2(4.9, 8.7), Vector2(3.6, 10.2), Vector2(1.9, 11.2), Vector2(0.0, 11.6)],
		[c.darkened(0.12), c, c, c.lerp(BLANC, 0.18), c.lerp(BLANC, 0.3)], xf, 18)
	f.glow = 0.55
	for k in 9:
		var a := k * 2.4
		var e := 0.35 + 0.95 * fmod(k * 0.37, 1.0)
		var d := Vector3(cos(a) * cos(e) * 4.95, 7.3 + sin(e) * 4.2, sin(a) * cos(e) * 4.95)
		var nn := Vector3(cos(a) * cos(e), sin(e) * 1.1, sin(a) * cos(e)).normalized()
		var r := 0.55 + 0.4 * fmod(k * 0.71, 1.0)
		f.tour([Vector2(r, 0), Vector2(r * 0.75, 0.22), Vector2(0, 0.3)], [CREME, BLANC], xf * Transform3D(Basis(Quaternion(Vector3.UP, nn)), d), 9)
	f.glow = 0.0


static func _arbre(f: Forme, i: int) -> void:
	var c: Color = [ROSE, LILAS, MENTHE][i]
	var tr := []
	for k in 8:
		var t := k / 7.0
		tr.append(Vector3(sin(t * 4.2) * 1.5 * t, t * 13.0 - 1.5, cos(t * 3.7) * 1.2 * t))
	f.tuyau(tr, 1.35, 0.55, [BOIS.darkened(0.1), BOIS, BOIS.lightened(0.15)], 8)
	# Branche en crosse.
	var br := []
	for k in 9:
		var a := k * 0.62
		var r := 2.4 - k * 0.24
		br.append(Vector3(1.0 + 3.0 + -cos(a) * r, 7.0 + sin(a) * r, 0.6))
	f.tuyau(br, 0.42, 0.12, [BOIS, OR], 6)
	f.sway = 0.35
	var h := Vector3(-0.9, 13.5, -0.6)
	for b in [[Vector3(0, 1.5, 0), 4.2], [Vector3(3.6, 0.0, 0.8), 2.9], [Vector3(-3.5, -0.4, 0.4), 3.0], [Vector3(0.6, -0.6, 3.2), 2.6],
			[Vector3(-0.8, -0.3, -3.1), 2.7], [Vector3(1.2, 4.6, 0.3), 2.6]]:
		f.boule(h + b[0], Vector3(b[1], b[1] * 0.84, b[1]), [c.darkened(0.18), c, c.lerp(BLANC, 0.35)], Vector3.ZERO, 12, 7)
	# Fruits-lanternes suspendus.
	for k in 6:
		var a := TAU * k / 6.0
		var p := h + Vector3(cos(a) * 3.7, -2.6 - 0.8 * (k % 3), sin(a) * 3.4)
		f.glow = 0.0
		f.tuyau([p + Vector3(0, 2.0, 0), p], 0.05, 0.05, [NUIT], 4)
		f.glow = 0.8
		f.boule(p, Vector3(0.45, 0.6, 0.45), [OR, Color(1.0, 0.95, 0.7)], Vector3.ZERO, 8, 5)
	f.glow = 0.0
	f.sway = 0.0


static func _fleur(f: Forme, i: int) -> void:
	var c: Color = [ROSE, CIEL][i]
	f.sway = 0.5
	var tg := []
	for k in 6:
		var t := k / 5.0
		tg.append(Vector3(sin(t * 2.6) * 1.0, t * 8.0 - 0.5, 0))
	f.tuyau(tg, 0.3, 0.2, [FEUILLE.darkened(0.12), FEUILLE], 6)
	for s in [-1.0, 1.0]:
		f.boule(Vector3(1.4 * s + 0.6, 1.8 + s * 0.5, 0), Vector3(1.5, 0.16, 0.55), [FEUILLE, FEUILLE.lightened(0.2)], Vector3(0, 0, 0.6 * s), 8, 5)
	var top := Vector3(0.52, 7.6, 0)
	if i == 0:
		# Tulipe-lanterne.
		f.glow = 0.75
		f.boule(top + Vector3(0, 1.1, 0), Vector3(0.7, 1.0, 0.7), [OR, Color(1.0, 0.96, 0.7)], Vector3.ZERO, 9, 6)
		f.glow = 0.12
		for k in 6:
			var a := TAU * k / 6.0
			f.boule(top + Vector3(cos(a) * 0.95, 1.2, sin(a) * 0.95), Vector3(0.62, 1.7, 0.24), [c.darkened(0.1), c, c.lerp(BLANC, 0.5)], Vector3(0, -a + PI / 2.0, 0), 8, 6)
	else:
		# Clochette qui pend.
		f.tuyau([top, top + Vector3(0.7, 1.0, 0), top + Vector3(1.8, 0.8, 0), top + Vector3(2.2, 0.0, 0)], 0.2, 0.12, [FEUILLE], 6)
		var xf := Transform3D(Basis(), top + Vector3(2.2, -2.3, 0))
		f.tour([Vector2(1.7, 0.0), Vector2(1.15, 0.6), Vector2(1.0, 1.5), Vector2(0.6, 2.2), Vector2(0, 2.4)], [c.lerp(BLANC, 0.5), c, c, c.darkened(0.1)], xf, 14, 0.12, 6)
		f.glow = 0.9
		f.boule(top + Vector3(2.2, -2.2, 0), Vector3.ONE * 0.42, [OR, Color(1.0, 0.95, 0.7)], Vector3.ZERO, 8, 5)
	f.glow = 0.0
	f.sway = 0.0


static func _maison(f: Forme) -> void:
	f.tour([Vector2(3.0, -2), Vector2(2.9, 0.5), Vector2(2.5, 3.0), Vector2(2.7, 5.4)], [CREME.darkened(0.06), CREME], Transform3D(), 14)
	f.tour([Vector2(2.7, 5.3), Vector2(4.7, 4.7), Vector2(4.9, 5.2), Vector2(3.4, 7.4), Vector2(1.5, 9.4), Vector2(0.7, 11.6), Vector2(1.3, 12.8), Vector2(0.0, 13.2)],
		[CORAIL.darkened(0.15), CORAIL, CORAIL, CORAIL.lightened(0.2), ROSE], Transform3D(), 16)
	f.boule(Vector3(0, 1.2, 2.6), Vector3(0.95, 1.6, 0.4), [BOIS, BOIS.lightened(0.1)], Vector3.ZERO, 10, 7)
	f.tuyau([Vector3(3.0, 6.0, -0.6), Vector3(3.3, 8.4, -0.6)], 0.45, 0.5, [LILAS], 8)
	f.glow = 0.85
	for a in [0.9, 2.2, -0.6, -2.4]:
		f.boule(Vector3(cos(a) * 2.45, 3.3, sin(a) * 2.45), Vector3(0.62, 0.72, 0.62), [OR, Color(1.0, 0.95, 0.65)], Vector3.ZERO, 8, 6)
	f.boule(Vector3(0.6, 1.3, 2.95), Vector3.ONE * 0.13, [OR], Vector3.ZERO, 6, 4)
	f.glow = 0.0


## Deux arbres enlacés au-dessus de la rivière, avec guirlandes de lanternes : on passe dessous.
static func _arche(f: Forme) -> void:
	for tresse in 3:
		var pts := []
		for k in 29:
			var t := k / 28.0
			var a := PI * t
			var ph := t * 15.0 + TAU * tresse / 3.0
			var r := 3.0 * (1.0 + 0.7 * absf(cos(a)))
			pts.append(Vector3(-cos(a) * 37.0, sin(a) * 41.0 - 3.0, 0) + Vector3(cos(a) * cos(ph), sin(a) * cos(ph), sin(ph)) * r * 0.6)
		f.tuyau(pts, 2.3, 2.3, [[BOIS, BOIS.lightened(0.12), LILAS.lerp(BOIS, 0.5)][tresse]], 9)
	f.sway = 0.2
	for k in 17:
		var a := PI * (0.12 + 0.76 * k / 16.0)
		var p := Vector3(-cos(a) * 37.0, sin(a) * 41.0, sin(k * 2.1) * 2.2)
		var c: Color = [ROSE, LILAS, MENTHE][k % 3]
		f.boule(p, Vector3(4.6, 3.5, 4.2) * (0.85 + 0.3 * fmod(k * 0.39, 1.0)), [c.darkened(0.16), c, c.lerp(BLANC, 0.35)], Vector3.ZERO, 11, 7)
	for k in 11:
		var x := -25.0 + k * 5.0
		var y := sqrt(maxf(1.0 - x * x / 1369.0, 0.0)) * 41.0 - 3.0
		var l := 4.5 + 3.0 * fmod(k * 0.62, 1.0)
		f.glow = 0.0
		f.sway = 0.2
		f.tuyau([Vector3(x, y, 0), Vector3(x, y - l, 0)], 0.09, 0.09, [NUIT], 4)
		f.glow = 0.85
		f.boule(Vector3(x, y - l - 0.9, 0), Vector3(0.95, 1.2, 0.95), [[OR, ROSE, CIEL][k % 3], Color(1.0, 0.96, 0.8)], Vector3.ZERO, 9, 6)
	f.glow = 0.0
	f.sway = 0.0


static func _tourelle(f: Forme, at: Vector3, r: float, h: float, toit: Color) -> void:
	var xf := Transform3D(Basis(), at)
	f.glow = 0.0
	f.tour([Vector2(r * 1.1, 0), Vector2(r, h * 0.15), Vector2(r * 0.92, h * 0.85), Vector2(r * 1.25, h * 0.92), Vector2(r * 1.25, h)], [LILAS.lerp(CREME, 0.6), CREME, BLANC], xf, 12)
	f.tour([Vector2(r * 1.2, h), Vector2(r * 1.55, h * 0.99), Vector2(r * 0.8, h + r * 1.6), Vector2(r * 0.3, h + r * 3.0), Vector2(0, h + r * 4.2)], [toit.darkened(0.15), toit, toit, toit.lightened(0.25)], xf, 12)
	f.glow = 0.7
	f.boule(at + Vector3(0, h + r * 4.3, 0), Vector3.ONE * r * 0.22, [OR], Vector3.ZERO, 7, 5)
	for k in 5:
		var a := TAU * k / 5.0 + PI / 2.0
		f.boule(at + Vector3(cos(a) * r * 0.92, h * (0.45 + 0.17 * (k % 3)), sin(a) * r * 0.92), Vector3(r * 0.2, r * 0.36, r * 0.2), [OR, Color(1.0, 0.95, 0.7)], Vector3.ZERO, 7, 5)
	f.glow = 0.0


static func _chateau(f: Forme, s: float) -> void:
	for t in [[Vector3(0, 0, 0), 2.6, 20.0, ROSE], [Vector3(-5.0, 0, 1.5), 1.8, 13.0, LILAS], [Vector3(5.2, 0, 1.0), 2.0, 14.5, CIEL],
			[Vector3(-9.0, 0, 3.0), 1.4, 8.5, ROSE], [Vector3(9.2, 0, 3.0), 1.5, 9.0, LILAS], [Vector3(2.2, 0, 4.0), 1.2, 9.5, OR], [Vector3(-2.6, 0, 4.2), 1.1, 8.0, CIEL]]:
		_tourelle(f, t[0] * s, t[1] * s, t[2] * s, t[3])
	f.tour([Vector2(10.5, -1.0), Vector2(10.0, 2.0), Vector2(9.6, 4.4), Vector2(0, 5.0)], [LILAS.lerp(CREME, 0.5), CREME, CREME], Transform3D(Basis().scaled(Vector3(1, 1, 0.45) * s), Vector3(0, 0, 2) * s), 18)
	f.glow = 0.75
	f.boule(Vector3(0, 1.2, 6.6) * s, Vector3(1.3, 2.0, 0.4) * s, [OR, Color(1.0, 0.95, 0.7)], Vector3.ZERO, 10, 6)
	f.glow = 0.0


static func _ile(f: Forme) -> void:
	f.tour([Vector2(0, -15), Vector2(1.6, -11), Vector2(4.0, -7.0), Vector2(8.0, -3.0), Vector2(11.5, -0.6), Vector2(12.0, 0.4), Vector2(9.0, 1.4), Vector2(0, 1.9)],
		[VIOLET, LILAS, LILAS.lerp(BOIS, 0.4), BOIS.lightened(0.1), MENTHE, MENTHE.lerp(FEUILLE, 0.4), MENTHE], Transform3D(), 16, 0.09, 5)
	var f2 := Vector3(0, 1.2, -1.0)
	for t in [[Vector3(0, 0, 0), 1.7, 10.0, ROSE], [Vector3(-3.4, 0, 1.0), 1.2, 6.5, LILAS], [Vector3(3.6, 0, 0.8), 1.3, 7.5, CIEL]]:
		_tourelle(f, f2 + t[0], t[1], t[2], t[3])
	for k in 5:
		var a := 0.3 + k * 1.25
		var c: Color = [ROSE, LILAS, MENTHE][k % 3]
		f.boule(Vector3(cos(a) * 8.0, 3.4, sin(a) * 7.0), Vector3(2.0, 2.2, 2.0), [c.darkened(0.15), c, c.lerp(BLANC, 0.3)], Vector3.ZERO, 10, 6)
	# Cascade de lumière.
	f.glow = 0.6
	f.tour([Vector2(0.9, -26), Vector2(1.5, -14), Vector2(1.3, -3), Vector2(1.5, 0.9)], [BLANC, CIEL.lerp(BLANC, 0.6), CIEL], Transform3D(Basis().scaled(Vector3(1, 1, 0.4)), Vector3(2.0, 0, 11.2)), 8)
	f.glow = 0.0


static func _papillon(f: Forme, i: int) -> void:
	var c: Color = [ROSE, CIEL, OR][i]
	var c2: Color = [OR, LILAS, CORAIL][i]
	f.boule(Vector3(0, 0, 0.15), Vector3(0.2, 0.2, 0.85), [VIOLET, LILAS], Vector3.ZERO, 8, 6)
	f.boule(Vector3(0, 0.08, -0.75), Vector3.ONE * 0.32, [LILAS], Vector3.ZERO, 9, 6)
	f.yeux(0.15, 0.16, -0.98, 0.12)
	for s in [-1.0, 1.0]:
		f.tuyau([Vector3(0.1 * s, 0.3, -0.85), Vector3(0.3 * s, 0.6, -1.25), Vector3(0.6 * s, 0.62, -1.45)], 0.035, 0.035, [NUIT], 4)
		f.boule(Vector3(0.6 * s, 0.62, -1.45), Vector3.ONE * 0.09, [OR], Vector3.ZERO, 6, 4)
	f.flap = 0.95
	f.glow = 0.22
	for s in [-1.0, 1.0]:
		f.aile(Vector3(1.05 * s, 0, -0.55), [Vector3(0.12 * s, 0, -0.35), Vector3(0.7 * s, 0, -1.25), Vector3(1.5 * s, 0, -1.6), Vector3(2.1 * s, 0, -1.35), Vector3(2.15 * s, 0, -0.7), Vector3(1.75 * s, 0, -0.05), Vector3(0.9 * s, 0, 0.15), Vector3(0.15 * s, 0, 0.05)], c, c2)
		f.aile(Vector3(0.8 * s, 0, 0.65), [Vector3(0.12 * s, 0, 0.05), Vector3(0.9 * s, 0, 0.15), Vector3(1.5 * s, 0, 0.45), Vector3(1.45 * s, 0, 1.05), Vector3(1.0 * s, 0, 1.75), Vector3(0.7 * s, 0, 1.25), Vector3(0.25 * s, 0, 0.7)], c2, c)
	f.flap = 0.0
	f.glow = 0.0


static func _scarabee(f: Forme) -> void:
	f.boule(Vector3(0, 0, 0.3), Vector3(2.0, 1.25, 2.6), [VIOLET.darkened(0.1), VIOLET], Vector3.ZERO, 16, 9)
	for s in [-1.0, 1.0]:
		f.boule(Vector3(0.85 * s, 0.5, 0.6), Vector3(1.25, 1.1, 2.4), [Color(0.2, 0.66, 0.7), MENTHE, Color(0.85, 1.0, 0.8)], Vector3(0, 0.06 * s, -0.2 * s), 14, 8)
		f.glow = 0.7
		for k in 3:
			f.boule(Vector3((1.0 + 0.2 * (k % 2)) * s, 1.5 - 0.12 * k, -0.6 + k * 1.1), Vector3(0.34, 0.2, 0.34), [OR], Vector3(0, 0, -0.4 * s), 8, 5)
		f.glow = 0.0
		for k in 3:
			var z := -1.0 + k * 1.3
			f.tuyau([Vector3(1.6 * s, -0.4, z), Vector3(2.7 * s, 0.1, z), Vector3(3.2 * s, -1.1, z + 0.2)], 0.2, 0.1, [VIOLET, OR], 6)
	f.boule(Vector3(0, 0.1, -2.5), Vector3(1.05, 0.85, 0.85), [VIOLET, LILAS], Vector3.ZERO, 12, 7)
	f.yeux(0.55, 0.35, -3.1, 0.36)
	# Corne en lune.
	f.glow = 0.3
	f.tuyau([Vector3(0, 0.8, -2.7), Vector3(0, 1.9, -3.4), Vector3(0, 2.9, -3.3), Vector3(0, 3.5, -2.6)], 0.34, 0.06, [OR, CREME], 7)
	f.glow = 0.0


static func _hibou(f: Forme) -> void:
	f.boule(Vector3(0, -0.2, 0), Vector3(2.0, 2.4, 1.7), [LILAS, VIOLET, VIOLET.lightened(0.1)], Vector3.ZERO, 16, 10)
	for r in 4:
		for k in 5 - (r % 2):
			var x := (k - (4 - r % 2) * 0.5) * 0.55
			var y := -1.5 + r * 0.5
			f.boule(Vector3(x, y, -1.62 + absf(x) * 0.25 + absf(y + 0.6) * 0.16), Vector3(0.3, 0.34, 0.14), [CREME, ROSE.lerp(CREME, 0.6)], Vector3.ZERO, 7, 5)
	for s in [-1.0, 1.0]:
		f.boule(Vector3(0.82 * s, 1.0, -1.25), Vector3(0.95, 0.95, 0.4), [CREME, BLANC], Vector3.ZERO, 14, 7)
		f.glow = 0.75
		f.boule(Vector3(0.78 * s, 1.0, -1.58), Vector3(0.62, 0.62, 0.22), [OR], Vector3.ZERO, 12, 6)
		f.glow = 0.0
		f.boule(Vector3(0.74 * s, 1.0, -1.74), Vector3(0.32, 0.38, 0.14), [NUIT], Vector3.ZERO, 10, 6)
		f.boule(Vector3(0.74 * s + 0.12, 1.16, -1.87), Vector3.ONE * 0.09, [BLANC], Vector3.ZERO, 6, 4)
		f.cone(Vector3(1.0 * s, 1.8, -0.4), 0.55, 1.5, [VIOLET, ROSE], Vector3(0, 0, -0.35 * s), 8)
	f.cone(Vector3(0, 0.62, -1.6), 0.28, 0.7, [OR, CORAIL], Vector3(-2.3, 0, 0), 8)
	# Petite couronne d'étoiles.
	f.glow = 0.6
	for k in 3:
		f.etoile(Vector3((k - 1) * 0.75, 2.75 + (0.3 if k == 1 else 0.0), -0.4), 0.42, 0.16, [OR, CREME])
	f.flap = 0.3
	f.glow = 0.12
	for s in [-1.0, 1.0]:
		f.aile(Vector3(2.9 * s, 0.2, 0.2), [Vector3(1.0 * s, 0.2, -0.9), Vector3(2.6 * s, 0.2, -1.7), Vector3(4.6 * s, 0.2, -1.5), Vector3(5.4 * s, 0.2, -0.5), Vector3(4.6 * s, 0.2, 0.3), Vector3(4.4 * s, 0.2, 1.2), Vector3(3.4 * s, 0.2, 1.0), Vector3(3.0 * s, 0.2, 1.8), Vector3(2.0 * s, 0.2, 1.3), Vector3(1.0 * s, 0.2, 1.0)], LILAS, ROSE)
	f.flap = 0.0
	f.glow = 0.0


static func _dragon_tete(f: Forme) -> void:
	f.boule(Vector3(0, 0, 0), Vector3(1.75, 1.55, 1.9), [CREME, MENTHE, Color(0.3, 0.72, 0.78)], Vector3.ZERO, 16, 10)
	f.boule(Vector3(0, -0.35, -1.9), Vector3(1.2, 0.85, 1.35), [CREME, MENTHE, MENTHE], Vector3.ZERO, 14, 8)
	f.boule(Vector3(0, -1.0, -1.5), Vector3(0.95, 0.35, 1.25), [ROSE, CREME], Vector3(0.12, 0, 0), 12, 6)
	f.yeux(0.95, 0.75, -1.45, 0.55, VIOLET)
	for s in [-1.0, 1.0]:
		f.boule(Vector3(0.45 * s, 0.1, -3.05), Vector3(0.24, 0.2, 0.2), [ROSE], Vector3.ZERO, 8, 5)
		f.boule(Vector3(1.35 * s, -0.25, -1.35), Vector3(0.4, 0.28, 0.3), [ROSE], Vector3.ZERO, 8, 5)
		# Bois de cerf dorés.
		f.glow = 0.55
		f.tuyau([Vector3(0.7 * s, 1.2, -0.2), Vector3(1.2 * s, 2.5, 0.3), Vector3(1.1 * s, 3.7, 0.9), Vector3(1.7 * s, 4.8, 1.0)], 0.26, 0.09, [OR, CREME], 7)
		f.tuyau([Vector3(1.2 * s, 2.6, 0.35), Vector3(2.1 * s, 3.3, 0.1), Vector3(2.4 * s, 4.1, 0.2)], 0.17, 0.06, [OR, CREME], 6)
		# Moustaches de lumière.
		var mo := []
		for k in 9:
			var t := k / 8.0
			mo.append(Vector3((0.7 + t * 4.2) * s, -0.2 + sin(t * 5.0) * 0.9, -2.6 + t * 1.8))
		f.tuyau(mo, 0.13, 0.03, [ROSE, OR], 5)
		f.glow = 0.0
		f.cone(Vector3(1.5 * s, 0.5, 0.5), 0.5, 1.7, [MENTHE, ROSE], Vector3(0.6, 0, -1.1 * s), 8)
	# Crinière.
	f.glow = 0.25
	for k in 11:
		var a := PI * (k / 10.0) * 1.3 - 0.45
		var c: Color = [ROSE, LILAS, OR][k % 3]
		f.boule(Vector3(cos(a) * 1.7, sin(a) * 1.6, 1.1), Vector3(0.55, 0.55, 1.5), [c, c.lerp(BLANC, 0.35)], Vector3(-sin(a) * 0.55, cos(a) * 0.55, 0), 8, 6)
	f.glow = 0.0


# ------------------------------------------------------------------ créatures
## Modèle de Luméria pour un type d'ennemi, échelle comprise pour garder le même rayon de collision.
static func creature(kind: String) -> Node3D:
	var info: Array = {
		"drone": ["papillon%d" % (randi() % 3), 1.3], "interceptor": ["libellule", 1.5], "raie": ["libellule", 1.0],
		"kamikaze": ["luciole", 1.3], "asteroid": ["graine", 1.25], "minelayer": ["ballon", 1.6], "mine": ["spore", 1.4],
		"turret": ["tournesol", 1.5], "cruiser": ["scarabee", 1.45], "miniboss": ["hibou", 2.3], "sauteur": ["carpe", 1.35],
	}.get(kind, ["graine", 1.0])
	var root := Node3D.new()
	var mi := piece(info[0])
	mi.scale = Vector3.ONE * info[1]
	mi.set_instance_shader_parameter("phase", randf() * TAU)
	root.add_child(mi)
	return root


static func piece(id: String, m: Material = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh(id)
	mi.material_override = m if m != null else mat()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## Le Dragon-Lune : la tête et une longue guirlande de corps qui ondule derrière (voir dragon_pose).
const DRAGON_N := 22


static func dragon() -> Node3D:
	var root := Node3D.new()
	var t := piece("dragon_tete")
	t.scale = Vector3.ONE * 2.9
	t.name = "tete"
	root.add_child(t)
	for k in DRAGON_N:
		var s := piece("dragon_corps" if k < DRAGON_N - 1 else "dragon_queue")
		s.name = "seg%d" % k
		s.scale = Vector3.ONE * lerpf(2.6, 1.0, float(k) / DRAGON_N)
		root.add_child(s)
	return root


static func dragon_point(k: float, t: float) -> Vector3:
	var a := minf(k * 0.09, 1.0)
	return Vector3(sin(t * 1.1 - k * 0.42) * 17.0 * a, cos(t * 0.8 - k * 0.33) * 9.0 * a + a * 6.0, 2.0 + k * 2.6)


static func dragon_pose(root: Node3D, t: float) -> void:
	var prev := Vector3.ZERO
	for k in DRAGON_N:
		var s := root.get_node("seg%d" % k) as Node3D
		var p := dragon_point(k + 1.0, t)
		s.transform = Transform3D(Basis.looking_at(prev - p, Vector3.UP).scaled_local(s.scale), p)
		prev = p
