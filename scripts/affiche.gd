class_name Affiche
extends RefCounted
## Aéropolis, la cité-affiche : une affiche de voyage des années 1930 dans laquelle on vole.
## Tout est fait de panneaux à quatre coins peints à l'aérographe (aucun fichier 3D ni image) :
## à chaque arête, le côté clair d'un panneau touche le côté sombre de son voisin, ce qui remplace
## les contours. Conventions des sommets : voir shaders/affiche_objet.gdshader.
## Règle de couleur : le rouge vermillon n'existe que pour ce qui tue ; le turquoise, c'est le joueur.
## Ici l'avant d'un modèle est +Z (creature() le retourne pour le reste du jeu).

const OBJET := preload("res://shaders/affiche_objet.gdshader")
const COCARDE := preload("res://shaders/affiche_cocarde.gdshader")

## Encres : rouge = teinte, vert = or, bleu = ivoire, alpha = danger (0,5 : seulement en alerte).
const T := Color(1, 0, 0, 0)
const O := Color(1, 1, 0, 0)
const S := Color(0, 0, 0, 0)
const I := Color(0, 0, 1, 0)
const OEIL := Color(0, 0, 0, 0.5)
const ROUGE := Color(0, 0, 0, 1)

const TURQUOISE := Color("00C2B2")
const VERMILLON := Color("E3261B")
const PETROLE := Color("10222B")

## Vrai quand on est dans Aéropolis : tirs, explosions, ennemis et vaisseau changent de style.
static var on := false
static var _mats := {}
static var _meshes := {}
static var _look := {}
static var _eclats := 0

## Réglages propres à chaque matériau.
const REGLAGES := {
	"tour": {"defile": 1.0, "grain_on": 1.0},
	"geant": {"defile": 1.0, "grain_on": 1.0, "portee": 980.0},
	"petit": {"defile": 1.0},
	"loin": {"defile": 0.3, "vague": 5.0, "portee": 980.0},
	"nuage": {"defile": 0.5},
	"zenith": {"portee": 1250.0},
	"objet": {},
	"ennemi": {"brume": 0.4},
	"boss": {"brume": 0.12},
	"train": {"brume": 0.8},
}


# ------------------------------------------------------------------ matériaux
static func _regler(m: ShaderMaterial, nom: String, look: Dictionary) -> void:
	if look.is_empty():
		return
	for k in look["encres"]:
		_poser(m, k, look["encres"][k])
	if nom in ["ennemi", "boss"]:
		for k in look["ennemis"]:
			_poser(m, k, look["ennemis"][k])
	if nom == "aile":
		# La seule machine turquoise de la ville : le joueur.
		_poser(m, "teinte", TURQUOISE)
		_poser(m, "sombre", PETROLE)


## Les couleurs partent telles quelles (sRVB) : le shader mélange comme des encres.
static func _poser(m: ShaderMaterial, k: String, v: Variant) -> void:
	m.set_shader_parameter(k, Vector3(v.r, v.g, v.b) if v is Color else v)


static func mat(nom: String = "ennemi") -> ShaderMaterial:
	if not _mats.has(nom):
		var m := ShaderMaterial.new()
		m.shader = OBJET
		for k in REGLAGES.get(nom, {}):
			m.set_shader_parameter(k, REGLAGES[nom][k])
		_regler(m, nom, _look)
		_mats[nom] = m
	return _mats[nom]


## Pour un maillage sans encres (vaisseau, cockpit, lettres) : une dose pour tout, ombrée par la forme.
static func dose_mat(d: Color, brume := 0.0) -> ShaderMaterial:
	var nom := "dose_%s_%.1f" % [d.to_html(), brume]
	if not _mats.has(nom):
		var m := mat(nom)
		m.set_shader_parameter("dose_on", 1.0)
		m.set_shader_parameter("dose", Vector4(d.r, d.g, d.b, d.a))
		m.set_shader_parameter("brume", brume)
	return _mats[nom]


## Aplat d'une seule couleur, avec un cerne (tirs du joueur, bonus) si demandé.
static func plat(c: Color, cerne := 0.0) -> StandardMaterial3D:
	var nom := "plat_%s_%.2f" % [c.to_html(), cerne]
	if not _meshes.has(nom):
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.disable_fog = true
		m.albedo_color = c
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		if cerne > 0.0:
			var e := StandardMaterial3D.new()
			e.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			e.disable_fog = true
			e.albedo_color = Color("0B0F14")
			e.cull_mode = BaseMaterial3D.CULL_FRONT
			e.grow = true
			e.grow_amount = cerne
			m.next_pass = e
		_meshes[nom] = m
	return _meshes[nom]


static func register(nom: String, m: ShaderMaterial) -> void:
	_mats[nom] = m
	_regler(m, nom, _look)


static func set_look(look: Dictionary) -> void:
	_look = look
	for nom in _mats:
		_regler(_mats[nom], nom, look)


static func param(noms: Array, k: String, v: Variant) -> void:
	for nom in noms:
		if _mats.has(nom):
			_mats[nom].set_shader_parameter(k, v)


## Encres entre deux ambiances (le boss fait basculer le matin en minuit, et inversement).
static func melange(a: Dictionary, b: Dictionary, t: float) -> Dictionary:
	var r := {}
	for groupe in ["encres", "ennemis"]:
		r[groupe] = {}
		for k in a[groupe]:
			r[groupe][k] = lerp(a[groupe][k], b[groupe][k], t)
	return r


## Repeint un modèle normal (vaisseau, cockpit) en laque, ivoire et or, ou lui rend ses matériaux.
static func repeindre(n: Node, active: bool, joueur := false) -> void:
	if n is MeshInstance3D and n.mesh != null:
		var mi: MeshInstance3D = n
		if mi.has_meta("avant_affiche"):
			if not active:
				mi.material_override = mi.get_meta("avant_affiche")
				mi.remove_meta("avant_affiche")
		elif mi.material_override is StandardMaterial3D:
			var o: StandardMaterial3D = mi.material_override
			if active and o.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED and o.shading_mode != BaseMaterial3D.SHADING_MODE_UNSHADED:
				mi.set_meta("avant_affiche", o)
				mi.material_override = _encre_de(o, joueur and _est_aile(mi))
		elif mi.material_override == null:
			for i in mi.mesh.get_surface_count():
				if not active:
					mi.set_surface_override_material(i, null)
					continue
				var src := mi.mesh.surface_get_material(i) as BaseMaterial3D
				if src != null and src.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED:
					mi.set_surface_override_material(i, dose_mat(O) if src.emission_enabled else _encre_de(src, joueur and _est_aile(mi)))
	for ch in n.get_children():
		repeindre(ch, active, joueur)


static func _est_aile(mi: Node) -> bool:
	return mi.name.begins_with("aile") or mi.name.begins_with("derive")


static func _encre_de(m: BaseMaterial3D, aile: bool) -> ShaderMaterial:
	if aile:
		if not _mats.has("aile"):
			var a := mat("aile")
			a.set_shader_parameter("dose_on", 1.0)
			a.set_shader_parameter("dose", Vector4(1, 0, 0, 0))
			a.set_shader_parameter("brume", 0.0)
		return _mats["aile"]
	return dose_mat(_dose_de(m))


static func _dose_de(m: BaseMaterial3D) -> Color:
	var c := m.albedo_color
	if c.b > c.r * 1.8 and c.get_luminance() > 0.12:
		return O
	return Color(0.45, 0, 0, 0) if c.get_luminance() < 0.25 else I


# ------------------------------------------------------------------ fabrique de panneaux
class Forme:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var u := PackedVector2Array()
	var u2 := PackedVector2Array()
	var cu := PackedFloat32Array()
	var ix := PackedInt32Array()

	## Panneau a b d'en bas, cc d d'en haut ; g = dégradé aux quatre coins ; drap = drapeau UV.y.
	func quad(a: Vector3, b: Vector3, cc: Vector3, d: Vector3, g: Array, dose: Color, drap := 0.0) -> void:
		var nn := (b - a).cross(d - a).normalized()
		if nn == Vector3.ZERO:
			nn = (cc - b).cross(d - b).normalized()
		var m := (a + b + cc + d) / 4.0
		var i := v.size()
		var w := maxf(a.distance_to(b), cc.distance_to(d))
		var h := maxf(a.distance_to(d), b.distance_to(cc))
		var uv := [Vector2(0, 0), Vector2(w, 0), Vector2(w, h), Vector2(0, h)]
		var dec := Vector2(m.x, 0)
		if drap == 1.0:
			# Un nombre entier de fenêtres par façade : aucune n'est coupée.
			w = maxf(roundf(w / 2.4), 1.0)
			h = maxf(roundf(h / 4.2), 1.0)
			uv = [Vector2(0, 0), Vector2(w, 0), Vector2(w, h), Vector2(0, h)]
			dec = Vector2(roundf(absf(m.x + m.z) * 3.0), roundf(absf(m.y)))
		v.append_array([a, b, cc, d])
		n.append_array([nn, nn, nn, nn])
		c.append_array([dose, dose, dose, dose])
		var r := fposmod(sin(m.dot(Vector3(12.9, 78.2, 37.7))) * 437.5, 1.0)
		for k in 4:
			u.append(Vector2(g[k], drap))
			u2.append(uv[k] + dec)
			cu.append_array([m.x, m.y, m.z, r])
		ix.append_array([i, i + 1, i + 2, i, i + 2, i + 3])

	## Boîte : devant (+Z) en dégradé horizontal, flancs du sombre en bas au clair en haut, dessus clair.
	func boite(p: Vector3, s: Vector3, dose: Color, inv := false, drap := 0.0, xf := Transform3D()) -> void:
		var a := p - s / 2.0
		var b := p + s / 2.0
		var q := []
		for z in [a.z, b.z]:
			for y in [a.y, b.y]:
				for x in [a.x, b.x]:
					q.append(xf * Vector3(x, y, z))
		var g0 := 1.0 if inv else 0.0
		quad(q[4], q[5], q[7], q[6], [g0, 1 - g0, 1 - g0, g0], dose, drap)
		quad(q[1], q[0], q[2], q[3], [0, 1, 1, 0], dose, drap)
		quad(q[0], q[4], q[6], q[2], [0.1, 0, 0.75, 1], dose, drap)
		quad(q[5], q[1], q[3], q[7], [0, 0.1, 1, 0.75], dose, drap)
		quad(q[6], q[7], q[3], q[2], [0.7, 0.7, 1, 1], dose)
		quad(q[0], q[1], q[5], q[4], [0, 0, 0.3, 0.3], dose)

	## Forme tournée : anneaux [hauteur, rayon x, rayon z, centre x, centre z].
	## lisse = faux : chaque pan va du sombre au clair (cannelures) ; vrai : dégradé de bas en haut.
	## dose2 : encre d'un pan sur deux.
	func loft(rg: Array, seg: int, dose: Color, xf := Transform3D(), lisse := false, drap := 0.0, dose2 = null) -> void:
		var pts := []
		for r in rg:
			var ligne := []
			for k in seg + 1:
				var a := TAU * k / seg
				ligne.append(xf * Vector3(r[3] + cos(a) * r[1], r[0], r[4] + sin(a) * r[2]))
			pts.append(ligne)
		for r in rg.size() - 1:
			var y0 := float(r) / (rg.size() - 1)
			var y1 := float(r + 1) / (rg.size() - 1)
			for k in seg:
				var g: Array = [y0, y0, y1, y1] if lisse else ([1, 0, 0, 1] if cos(TAU * (k + 0.5) / seg) > 0 else [0, 1, 1, 0])
				quad(pts[r][k + 1], pts[r][k], pts[r + 1][k], pts[r + 1][k + 1], g, dose2 if dose2 != null and k % 2 == 1 else dose, drap)

	func boule(p: Vector3, s: Vector3, dose: Color, seg := 10, rings := 6, xf := Transform3D(), drap := 0.0) -> void:
		var rg := []
		for r in rings + 1:
			var a := PI * r / rings
			rg.append([p.y - cos(a) * s.y, maxf(sin(a), 0.001) * s.x, maxf(sin(a), 0.001) * s.z, p.x, p.z])
		loft(rg, seg, dose, xf, true, drap)

	## Éventail de lames (dans le plan XY), de l'angle a0 à a1, entre les rayons r0 et r1.
	func eventail(p: Vector3, r0: float, r1: float, nb: int, a0: float, a1: float, d1: Color, d2: Color, plein := 1.0, cran := 0.0, drap := 0.0) -> void:
		var pas := (a1 - a0) / nb
		for k in nb:
			var a := a0 + pas * (k + 0.5 - plein * 0.5)
			var b := a + pas * plein
			var r := r1 - (cran if k % 2 == 1 else 0.0)
			var pa := Vector3(cos(a), sin(a), 0)
			var pb := Vector3(cos(b), sin(b), 0)
			quad(p + pa * r0, p + pa * r, p + pb * r, p + pb * r0, [0.1, 0.5, 1, 0.3], d1 if k % 2 == 0 else d2, drap)

	func fin() -> ArrayMesh:
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = v
		a[Mesh.ARRAY_NORMAL] = n
		a[Mesh.ARRAY_COLOR] = c
		a[Mesh.ARRAY_TEX_UV] = u
		a[Mesh.ARRAY_TEX_UV2] = u2
		a[Mesh.ARRAY_CUSTOM0] = cu
		a[Mesh.ARRAY_INDEX] = ix
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
		return m


## Fait passer l'axe vertical d'un loft vers l'avant (+Z) : fuselages, coques, trompettes.
const COUCHE := Basis(Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(0, -1, 0))

const A_PREPARER := ["tour0_g", "tour0_d", "tour1_g", "tour1_d", "tour2_g", "tour2_d", "colosse_g", "colosse_d", "zenith", "lampadaire",
	"dirigeable_loin", "nuage", "hirondelle", "bolide", "helice", "levrier", "dirigeable", "lustre", "phare", "lanterne", "paquebot", "globe",
	"radio", "aiguille", "grue", "poisson", "torse", "tete", "aureole", "main_g", "main_d", "horloge", "wagon_g", "wagon_d", "torpille", "astre", "losange"]
static var _reste := A_PREPARER.duplicate()


## Fabrique un maillage par appel, pendant les menus : aucun à-coup en arrivant.
static func prepare_step() -> bool:
	if _reste.is_empty():
		return false
	mesh(_reste.pop_back())
	return true


static func mesh(id: String) -> ArrayMesh:
	if not _meshes.has(id):
		var f := Forme.new()
		_dessiner(f, id)
		_meshes[id] = f.fin()
	return _meshes[id]


static func piece(id: String, m := "ennemi") -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh(id)
	mi.material_override = mat(m)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## Boîte à la demande (tranchée) : les maillages identiques sont partagés.
static func boite(size: Vector3, dose: Color) -> ArrayMesh:
	var id := "b_%.2f_%.2f_%.2f_%s" % [size.x, size.y, size.z, dose.to_html()]
	if not _meshes.has(id):
		var f := Forme.new()
		f.boite(Vector3.ZERO, size, dose)
		var m := f.fin()
		if size.x < 25.0 and size.y < 25.0 and _meshes.size() > 400:
			return m
		_meshes[id] = m
	return _meshes[id]


static func _dessiner(f: Forme, id: String) -> void:
	var cote := -1.0 if id.ends_with("_g") else 1.0
	match id.trim_suffix("_g").trim_suffix("_d"):
		"tour0": _tour(f, 0, cote)
		"tour1": _tour(f, 1, cote)
		"tour2": _tour(f, 2, cote)
		"colosse": _colosse(f, cote)
		"zenith": _zenith(f)
		"lampadaire":
			f.loft([[0, 0.35, 0.35, 0, 0], [11, 0.22, 0.22, 0, 0]], 6, O)
			f.eventail(Vector3(0, 11, 0), 0.0, 2.6, 7, 0.0, PI, I, I)
			f.boite(Vector3(0, 10.8, 0), Vector3(5.6, 0.3, 0.4), O)
		"dirigeable_loin":
			_ellipse(f, 7.0, 20.0, 12, T, I)
			f.boite(Vector3(0, -7.4, 2), Vector3(3, 1.6, 9), O)
			for s in [-1.0, 1.0]:
				f.quad(Vector3(s * 2, 0, -14), Vector3(s * 8, 0, -18), Vector3(s * 8, 0, -22), Vector3(s * 2, 0, -20), [0, 1, 1, 0], O)
				f.quad(Vector3(0, s * 2, -14), Vector3(0, s * 8, -18), Vector3(0, s * 8, -22), Vector3(0, s * 2, -20), [0, 1, 1, 0], O)
		"nuage":
			for k in 4:
				var w := 34.0 - k * 7.0
				var p := Vector3([0.0, 7.0, -5.0, 3.0][k], k * 3.0, 0)
				f.loft([[p.y - 1.6, w * 0.92, 7, p.x, 0], [p.y, w, 9, p.x, 0], [p.y + 1.2, w * 0.94, 7.5, p.x, 0], [p.y + 1.5, w * 0.3, 2, p.x, 0]], 18, I, Transform3D(), true)
		"wagon": _wagon(f, cote)
		"torpille":
			f.loft([[-0.5, 0.05, 0.05, 0, 0], [-0.3, 0.13, 0.13, 0, 0], [0.3, 0.13, 0.13, 0, 0], [0.6, 0.02, 0.02, 0, 0]], 8, O, Transform3D(COUCHE, Vector3.ZERO))
			for k in 3:
				var b := Basis(Vector3(0, 0, 1), TAU * k / 3.0)
				f.quad(b * Vector3(0.1, 0, -0.2), b * Vector3(0.34, 0, -0.5), b * Vector3(0.34, 0, -0.62), b * Vector3(0.1, 0, -0.5), [0, 1, 1, 0], I)
		"astre":
			# Étoile plate à douze branches, derrière une cible touchée.
			for k in 12:
				var a := TAU * k / 12.0
				var e := PI / 12.0
				var r := 1.0 if k % 2 == 0 else 0.68
				f.quad(Vector3.ZERO, Vector3(cos(a - e), sin(a - e), 0) * 0.3, Vector3(cos(a), sin(a), 0) * r, Vector3(cos(a + e), sin(a + e), 0) * 0.3, [1, 0.6, 1, 0.8], I if k % 2 == 0 else O)
		"losange":
			f.quad(Vector3(0, -0.5, 0), Vector3(0.32, 0, 0), Vector3(0, 0.5, 0), Vector3(-0.32, 0, 0), [0.7, 1, 1, 0.7], I)
		_:
			_dessiner_ennemi(f, id, cote)


static func _ellipse(f: Forme, r: float, l: float, seg: int, d1: Color, d2: Color, at := Vector3.ZERO) -> void:
	var rg := []
	for k in 9:
		var a := PI * k / 8.0
		rg.append([-cos(a) * l, maxf(sin(a), 0.01) * r, maxf(sin(a), 0.01) * r, 0, 0])
	f.loft(rg, seg, d1, Transform3D(COUCHE, at), false, 0.0, d2)


## Gratte-ciel à degrés : quatre étages de plus en plus étroits, corniches d'or et flèche.
static func _tour(f: Forme, i: int, cote: float) -> void:
	var h: float = [150.0, 120.0, 185.0][i]
	var w: float = [34.0, 44.0, 28.0][i]
	var b := 0.0
	for e in [[1.0, 0.5], [0.76, 0.72], [0.52, 0.88], [0.28, 1.0]]:
		var top: float = h * e[1]
		var l: float = w * e[0]
		if i == 1:
			f.loft([[b, l / 2, l / 2, 0, 0], [top, l / 2, l / 2, 0, 0]], 16, T, Transform3D(), false, 1.0)
			f.loft([[top, l / 2 + 0.6, l / 2 + 0.6, 0, 0], [top + 1.6, l / 2 + 0.6, l / 2 + 0.6, 0, 0], [top + 1.7, 0.1, 0.1, 0, 0]], 16, O)
		else:
			f.boite(Vector3(0, (b + top) / 2, 0), Vector3(l, top - b, l), T, cote > 0, 1.0)
			for k in 3:
				var d := T if i == 0 else O
				f.boite(Vector3((k - 1) * l * 0.27, (b + top) / 2, l / 2), Vector3(l * 0.09, top - b, 1.6), d, cote < 0)
				# Pilastres côté avenue : c'est la face qu'on longe.
				f.boite(Vector3(-cote * l / 2, (b + top) / 2, (k - 1) * l * 0.27), Vector3(1.6, top - b, l * 0.09), d, cote < 0)
			f.boite(Vector3(0, top + 0.7, 0), Vector3(l + 1.2, 1.6, l + 1.2), O, cote < 0)
			f.boite(Vector3(0, top - 3.2, 0), Vector3(l + 0.7, 0.7, l + 0.7), O, cote > 0)
		b = top
	f.loft([[b, 1.6, 1.6, 0, 0], [b + h * 0.22, 0.15, 0.15, 0, 0]], 6, O)
	# Éventail d'or au-dessus du premier étage, face à l'avenue.
	f.eventail(Vector3(0, h * 0.5 + 1.5, w * 0.40), 1.0, w * 0.22, 7, 0.0, PI, O, I if i == 2 else O)


## Colosse Art déco : la robe cannelée, le cimier d'or, et un bras tendu au-dessus de l'avenue.
## Son vis-à-vis fait de même : on passe sous leurs mains jointes.
static func _colosse(f: Forme, sx: float) -> void:
	f.loft([[-90, 30, 24, 0, 0], [-20, 24, 19, 0, 0], [40, 20, 16, 0, 0], [78, 21, 15, 0, 0]], 22, T)
	f.loft([[78, 22, 16, 0, 0], [83, 22, 16, 0, 0]], 22, O)
	f.loft([[83, 20, 14, 0, 0], [112, 27, 16, 0, 0], [122, 24, 13, 0, 0]], 14, T)
	for k in 3:
		f.boite(Vector3(0, 122 + k * 3.0, 0), Vector3(46 - k * 13, 3, 22 - k * 4), O if k == 1 else T, sx > 0)
	# Pectoral en éventail.
	f.eventail(Vector3(0, 121, 16.5), 5.0, 17.0, 9, PI * 1.12, PI * 1.88, O, I, 0.8, 2.0)
	f.loft([[128, 6, 6, 0, 0], [137, 5.5, 5.5, 0, 0]], 10, T)
	# Tête (drapeau 2 : elle suit le vaisseau). Arête du nez, sourcils d'or, yeux clos.
	f.boule(Vector3(0, 151, 0), Vector3(10.5, 15, 12), T, 14, 8, Transform3D(), 2.0)
	f.boite(Vector3(0, 149, 12.2), Vector3(2.2, 11, 3.4), I, sx > 0, 2.0)
	f.boite(Vector3(0, 155.5, 11.2), Vector3(14, 1.3, 3.4), O, sx < 0, 2.0)
	f.boite(Vector3(0, 141.5, 10.6), Vector3(5.0, 1.0, 2.4), O, sx < 0, 2.0)
	for s in [-1.0, 1.0]:
		f.boite(Vector3(s * 4.6, 151.5, 10.9), Vector3(4.6, 1.0, 2.0), S, false, 2.0)
	f.eventail(Vector3(0, 152, 0), 12.0, 27.0, 9, 0.0, PI, O, O, 0.84, 2.5, 2.0)
	# Bras au-dessus de l'avenue, bracelets, main plate.
	var ep := Vector3(-sx * 24, 114, 0)
	var co := Vector3(-sx * 52, 92, 0)
	var ma := Vector3(-sx * 84, 74, 0)
	for e in [[ep, co, 9.0, 7.0], [co, ma, 7.0, 4.6]]:
		var d: Vector3 = e[1] - e[0]
		var l := d.length()
		var xf := Transform3D(Basis(Quaternion(Vector3.UP, d.normalized())), e[0])
		f.loft([[0, e[2], e[2], 0, 0], [l, e[3], e[3], 0, 0]], 10, T, xf)
		f.loft([[l - 2.5, e[3] + 0.9, e[3] + 0.9, 0, 0], [l, e[3] + 0.9, e[3] + 0.9, 0, 0]], 10, O, xf)
	for k in 4:
		f.boite(ma + Vector3(-sx * 6, -0.5, -4.5 + k * 3), Vector3(13, 2.2, 2.4), T, sx > 0)
	# Manche en nappe, bordée d'or.
	for k in 7:
		var bord := []
		for q in [k / 7.0, (k + 1) / 7.0]:
			bord.append([ep.lerp(co, q) + Vector3(sx * 7.0 * q, -70.0 + 46.0 * q, 2), ep.lerp(co, q) + Vector3(0, -3, 3)])
		f.quad(bord[0][0], bord[1][0], bord[1][1], bord[0][1], [0, 1, 1, 0] if sx < 0 else [1, 0, 0, 1], T)
		var dz := Vector3(0, 0, 0.4)
		f.quad(bord[0][0] + dz, bord[1][0] + dz, bord[1][0] + dz + Vector3(0, 2.4, 0), bord[0][0] + dz + Vector3(0, 2.4, 0), [0, 1, 1, 0], O)


## Le Grand Zénith : la tour qui ferme l'avenue, pile devant l'astre.
static func _zenith(f: Forme) -> void:
	var b := 0.0
	var et := [[150, 60], [118, 105], [90, 145], [66, 180], [46, 210], [30, 235], [16, 255], [7, 272]]
	for k in et.size():
		var l := float(et[k][0])
		var top := float(et[k][1])
		f.boite(Vector3(0, (b + top) / 2.0, 0), Vector3(l, top - b, l * 0.5), T, k % 2 == 0, 1.0)
		f.boite(Vector3(0, top + 1, 0), Vector3(l + 3, 2.4, l * 0.5 + 3), O, k % 2 == 1)
		b = top


## Voiture d'express géant : flanc arrondi, bande de vitres, filets d'or. x = 0 : face vers l'avenue.
static func _wagon(f: Forme, cote: float) -> void:
	var prof := [[1.4, -9.0], [0.2, -6.5], [0.0, -2.0], [0.0, 3.0], [0.5, 7.0], [2.2, 10.5], [6.0, 12.5]]
	var l := 11.4
	for k in prof.size() - 1:
		var p: Array = prof[k]
		var q: Array = prof[k + 1]
		var vitre := k == 2
		var a := Vector3(cote * p[0], p[1], -cote * l)
		var b := Vector3(cote * p[0], p[1], cote * l)
		var c := Vector3(cote * q[0], q[1], cote * l)
		var d := Vector3(cote * q[0], q[1], -cote * l)
		f.quad(a, b, c, d, [0.15, 0.15, 0.95, 0.95] if k % 2 == 0 else [0.05, 0.05, 0.8, 0.8], S if vitre else T, 0.0)
	# Vitres hautes et étroites, arrondies par un linteau d'or.
	for k in 8:
		var z := (k - 3.5) * 2.7
		f.boite(Vector3(-cote * 0.02, 0.6, z), Vector3(0.12, 3.4, 1.7), I, cote > 0)
		f.boite(Vector3(-cote * 0.06, 2.5, z), Vector3(0.16, 0.3, 2.0), O)
	for y in [-6.4, -2.0, 3.1, 7.0]:
		f.boite(Vector3(cote * (0.35 if y > 5.0 else 0.0), y, 0), Vector3(0.3, 0.28, l * 2.0), O)
	# Soufflet sombre entre deux voitures.
	f.boite(Vector3(cote * 3.0, 0.0, 12.0), Vector3(2.2, 18.0, 4.5), S)


static func _dessiner_ennemi(f: Forme, id: String, cote: float) -> void:
	match id.trim_suffix("_g").trim_suffix("_d"):
		"hirondelle":
			for s in [-1.0, 1.0]:
				f.quad(Vector3(0, 0, 1.4), Vector3(s * 0.9, 0.15, 0.2), Vector3(s * 0.7, 0.1, -0.5), Vector3(0, 0.1, -0.7), [0, 1, 0.6, 0.2], T, 3.0)
				f.quad(Vector3(s * 0.9, 0.15, 0.2), Vector3(s * 2.9, 0.75, -0.9), Vector3(s * 2.8, 0.75, -1.1), Vector3(s * 0.7, 0.1, -0.5), [0.2, 1, 1, 0], T, 3.0)
				f.quad(Vector3(s * 0.8, 0.17, 0.02), Vector3(s * 2.86, 0.78, -0.98), Vector3(s * 2.8, 0.78, -1.1), Vector3(s * 0.75, 0.14, -0.2), [0.4, 1, 1, 0.6], O, 3.0)
				f.quad(Vector3(0, 0.05, -0.6), Vector3(s * 0.2, 0.05, -0.6), Vector3(s * 0.9, 0.2, -2.3), Vector3(s * 0.55, 0.2, -1.9), [0, 0.3, 1, 0.6], O)
			f.boule(Vector3(0, 0, 0.3), Vector3(0.36, 0.36, 1.25), O, 8, 6)
			f.boule(Vector3(0, 0.06, 1.25), Vector3(0.3, 0.3, 0.42), T, 8, 5)
		"bolide":
			var cx := Transform3D(COUCHE, Vector3.ZERO)
			f.loft([[-2.6, 0.08, 0.1, 0, 0], [-1.2, 0.45, 0.5, 0, 0], [0.4, 0.66, 0.72, 0, 0], [1.6, 0.6, 0.64, 0, 0], [2.0, 0.34, 0.34, 0, 0]], 10, T, cx)
			f.loft([[1.2, 0.68, 0.72, 0, 0], [1.5, 0.66, 0.7, 0, 0]], 10, O, cx)
			f.boule(Vector3(0, 0.55, -0.2), Vector3(0.34, 0.36, 0.7), I, 8, 5)
			for s in [-1.0, 1.0]:
				f.quad(Vector3(s * 0.5, -0.1, 1.0), Vector3(s * 2.4, 0.1, 0.7), Vector3(s * 2.4, 0.1, -0.5), Vector3(s * 0.5, -0.1, -0.6), [0, 0.9, 1, 0.1], T)
				f.quad(Vector3(s * 2.4, 0.1, 0.7), Vector3(s * 3.2, 0.2, 0.3), Vector3(s * 3.2, 0.2, -0.2), Vector3(s * 2.4, 0.1, -0.5), [0.2, 1, 1, 0.4], O)
				f.boule(Vector3(s * 1.05, -1.0, 0.7), Vector3(0.3, 0.5, 0.95), O, 8, 6)
				f.boite(Vector3(s * 0.8, -0.5, 0.6), Vector3(0.14, 0.7, 0.4), S)
				f.quad(Vector3(0, 0.1, -1.8), Vector3(s * 1.1, 0.15, -2.3), Vector3(s * 1.1, 0.15, -2.7), Vector3(0, 0.1, -2.6), [0, 1, 1, 0], T)
			f.quad(Vector3(0, 0.1, -1.7), Vector3(0, 0.1, -2.7), Vector3(0, 1.2, -2.8), Vector3(0, 1.1, -2.4), [0, 0.5, 1, 1], O)
		"helice":
			f.eventail(Vector3(0, 0, 2.05), 0.2, 1.25, 6, 0.0, TAU, I, O, 0.9)
			f.boule(Vector3(0, 0, 2.1), Vector3(0.36, 0.36, 0.42), OEIL, 8, 5)
		"levrier":
			var chien := Color(1, 0, 0, 0.5)
			f.boule(Vector3(0, 0.1, 0.4), Vector3(0.42, 0.5, 1.0), chien, 8, 6)
			f.boule(Vector3(0, 0.05, -0.9), Vector3(0.32, 0.36, 1.0), chien, 8, 6)
			f.boule(Vector3(0, 0.78, 1.75), Vector3(0.2, 0.2, 0.62), chien, 8, 5)
			f.loft([[-0.1, 0.3, 0.32, 0, 0], [0.75, 0.15, 0.17, 0, 0]], 8, chien, Transform3D(Basis(Quaternion(Vector3.UP, Vector3(0, 0.72, 0.69))), Vector3(0, 0.25, 0.95)), true)
			f.loft([[0.18, 0.3, 0.32, 0, 0], [0.36, 0.26, 0.28, 0, 0]], 8, O, Transform3D(Basis(Quaternion(Vector3.UP, Vector3(0, 0.72, 0.69))), Vector3(0, 0.25, 0.95)))
			for s in [-1.0, 1.0]:
				f.quad(Vector3(s * 0.12, 0.85, 1.5), Vector3(s * 0.2, 0.8, 1.3), Vector3(s * 0.28, 0.98, 0.6), Vector3(s * 0.14, 1.0, 0.7), [0, 0.4, 1, 0.8], O)
				f.quad(Vector3(s * 0.2, -0.2, 0.9), Vector3(s * 0.34, -0.3, 0.6), Vector3(s * 0.3, -0.55, 2.3), Vector3(s * 0.22, -0.5, 2.4), [0, 0.5, 1, 1], chien)
				f.quad(Vector3(s * 0.2, -0.1, -1.0), Vector3(s * 0.36, -0.2, -1.4), Vector3(s * 0.34, -0.5, -2.9), Vector3(s * 0.22, -0.4, -2.9), [0, 0.5, 1, 1], chien)
			f.quad(Vector3(-0.06, 0.2, -1.7), Vector3(0.06, 0.2, -1.7), Vector3(0.03, 0.55, -3.0), Vector3(-0.03, 0.55, -3.0), [0, 1, 1, 0.5], O)
		"dirigeable":
			_ellipse(f, 1.75, 3.0, 10, T, I)
			f.loft([[-0.3, 1.8, 1.8, 0, 0], [0.3, 1.8, 1.8, 0, 0]], 10, O, Transform3D(COUCHE, Vector3.ZERO))
			for k in 3:
				f.boite(Vector3(0, -1.75 - k * 0.32, 0.2), Vector3(1.0 - k * 0.2, 0.32, 2.4 - k * 0.6), O if k == 1 else T, k == 1)
			f.boule(Vector3(0, -2.7, 0.2), Vector3(0.36, 0.3, 0.5), OEIL, 8, 4)
			for k in 4:
				var b := Basis(Vector3(0, 0, 1), PI / 2.0 * k + PI / 4.0)
				f.quad(b * Vector3(0.7, 0, -1.8), b * Vector3(2.0, 0, -2.6), b * Vector3(2.0, 0, -3.5), b * Vector3(0.4, 0, -3.0), [0, 1, 1, 0.2], O)
		"lustre":
			f.boule(Vector3.ZERO, Vector3(0.62, 0.62, 0.62), ROUGE, 10, 6)
			for k in 5:
				var y := (k - 2) * 0.62
				var r: float = [0.45, 0.95, 1.3, 0.95, 0.45][k]
				f.loft([[y - 0.08, r, r, 0, 0], [y + 0.08, r + 0.05, r + 0.05, 0, 0]], 10, O if k % 2 == 0 else I)
				f.loft([[y, r, r, 0, 0], [y + 0.02, r * 0.62, r * 0.62, 0, 0]], 10, O)
			for k in 8:
				var a := TAU * k / 8.0
				var p := Vector3(cos(a) * 1.3, -0.5, sin(a) * 1.3)
				f.quad(p + Vector3(0, -0.4, 0), p + Vector3(-sin(a) * 0.1, 0, cos(a) * 0.1), p + Vector3(0, 0.4, 0), p + Vector3(sin(a) * 0.1, 0, -cos(a) * 0.1), [0.4, 1, 1, 0], I)
		"phare":
			for k in 3:
				f.boite(Vector3(0, -2.5 + k * 0.5, 0), Vector3(2.8 - k * 0.5, 0.5, 2.8 - k * 0.5), O if k == 1 else T, k == 1)
			f.loft([[-1.2, 0.8, 0.8, 0, 0], [0.7, 0.62, 0.62, 0, 0]], 12, T, Transform3D(), false, 0.0, I)
			f.loft([[0.7, 1.15, 1.15, 0, 0], [0.95, 1.2, 1.2, 0, 0]], 12, O)
			f.loft([[2.2, 1.1, 1.1, 0, 0], [2.45, 1.15, 1.15, 0, 0], [3.0, 0.7, 0.7, 0, 0], [3.4, 0.08, 0.08, 0, 0], [4.3, 0.02, 0.02, 0, 0]], 12, O)
			for s in [-1.0, 1.0]:
				f.eventail(Vector3(s * 0.8, -0.6, 0), 0.3, 2.0, 4, -PI * 0.1 if s > 0 else PI * 0.6, PI * 0.4 if s > 0 else PI * 1.1, O, T, 0.9)
		"lanterne":
			f.loft([[0.95, 0.8, 0.8, 0, 0], [2.2, 0.8, 0.8, 0, 0]], 8, I, Transform3D(), false, 0.0, T)
			f.boule(Vector3(0, 1.6, 0.62), Vector3(0.52, 0.52, 0.4), OEIL, 10, 6)
		"paquebot":
			for s in [-1.0, 1.0]:
				f.quad(Vector3(0, -3.6, 7), Vector3(0, 2.6, 8), Vector3(s * 2.6, 2.2, 1), Vector3(s * 1.4, -3.4, 1), [0.1, 0.35, 1, 0.7] if s > 0 else [1, 1, 0.1, 0], T)
				f.quad(Vector3(s * 1.4, -3.4, 1), Vector3(s * 2.6, 2.2, 1), Vector3(s * 2.5, 2.2, -9), Vector3(s * 1.3, -3.4, -9), [0, 1, 0.8, 0], T)
				f.quad(Vector3(0, 2.6, 8.05), Vector3(0, 3.1, 8.1), Vector3(s * 2.7, 2.7, 1), Vector3(s * 2.7, 2.2, 1), [0.5, 1, 1, 0.5], O)
				f.quad(Vector3(s * 2.7, 2.2, 1), Vector3(s * 2.7, 2.7, 1), Vector3(s * 2.6, 2.7, -9), Vector3(s * 2.6, 2.2, -9), [0.5, 1, 1, 0.5], O)
				f.quad(Vector3(0, -3.0, 7.12), Vector3(0, -2.3, 7.25), Vector3(s * 1.75, -2.2, 1.05), Vector3(s * 1.6, -2.9, 1.05), [0.5, 1, 1, 0.5], I)
				# Hublots : ils rougissent avant la salve.
				for k in 4:
					var q := (k + 0.7) / 4.6
					var p := Vector3(s * lerpf(0.0, 2.3, q), lerpf(1.2, 0.9, q), lerpf(7.75, 1.3, q))
					f.boule(p, Vector3(0.24, 0.24, 0.24), Color(0, 0, 1, 0.5), 7, 4)
			for k in 4:
				f.boite(Vector3(0, 3.1 + k * 0.95, -2.2 - k * 0.5), Vector3(4.4 - k * 0.7, 0.9, 7 - k * 1.2), I if k % 2 == 0 else O, k % 2 == 0)
			for k in 3:
				var z := -1.0 - k * 2.0
				f.loft([[6.6, 0.7, 0.9, 0, z], [9.6, 0.7, 0.9, 0, z - 0.8]], 10, O if k == 1 else T)
				f.loft([[8.8, 0.76, 0.96, 0, z - 0.6], [9.3, 0.76, 0.96, 0, z - 0.72]], 10, I)
		"globe":
			f.boule(Vector3.ZERO, Vector3.ONE * 1.02, O, 12, 6)
			for b in [Basis(Vector3.RIGHT, 0.5), Basis(Vector3(0, 0, 1), 1.2)]:
				f.loft([[-0.16, 1.4, 1.4, 0, 0], [0.16, 1.4, 1.4, 0, 0]], 16, T, Transform3D(b, Vector3.ZERO), false, 0.0, I)
			f.loft([[-1.7, 0.05, 0.05, 0, 0], [1.7, 0.05, 0.05, 0, 0]], 6, I)
		"radio": _radio(f)
		"aiguille":
			f.quad(Vector3(-0.14, -0.4, 0), Vector3(0.14, -0.4, 0), Vector3(0.03, 1.7, 0), Vector3(-0.03, 1.7, 0), [0, 0.2, 0.2, 0], S)
			f.boule(Vector3.ZERO, Vector3(0.32, 0.32, 0.2), OEIL, 10, 4)
		"grue":
			var cx := Transform3D(COUCHE, Vector3.ZERO)
			f.loft([[-1.3, 0.04, 0.04, 0, 0], [-0.4, 0.34, 0.36, 0, 0], [0.5, 0.36, 0.38, 0, 0], [1.3, 0.12, 0.13, 0, 0], [2.5, 0.09, 0.09, 0, -0.1], [2.8, 0.16, 0.16, 0, -0.1], [3.4, 0.01, 0.01, 0, -0.1]], 8, I, cx)
			f.loft([[2.9, 0.15, 0.15, 0, -0.1], [3.5, 0.01, 0.01, 0, -0.1]], 6, O, cx)
			for s in [-1.0, 1.0]:
				f.quad(Vector3(s * 0.2, 0.1, 0.8), Vector3(s * 1.7, 0.4, 0.9), Vector3(s * 1.7, 0.4, -0.3), Vector3(s * 0.2, 0.1, -0.5), [0.1, 1, 0.8, 0], O, 4.0)
				for k in 5:
					var a := 0.35 - k * 0.32
					var p := Vector3(s * 1.6, 0.42, 0.75 - k * 0.24)
					f.quad(p, p + Vector3(s * cos(a) * 2.0, 0.25, sin(a) * 2.0), p + Vector3(s * cos(a - 0.13) * 1.95, 0.25, sin(a - 0.13) * 1.95), p + Vector3(0, 0, -0.26), [0, 1, 0.8, 0], O if k % 2 == 0 else I, 4.0)
				f.quad(Vector3(s * 0.05, -0.1, -1.1), Vector3(s * 0.12, -0.1, -1.1), Vector3(s * 0.12, -0.05, -2.8), Vector3(s * 0.05, -0.05, -2.8), [0, 1, 1, 0], T)
			f.eventail(Vector3(0, 0, -1.2), 0.1, 0.8, 5, PI, TAU, T, O, 0.9)
		"poisson":
			f.loft([[-1.6, 0.05, 0.2, 0, 0], [-0.8, 0.3, 0.45, 0, 0], [0.4, 0.45, 0.62, 0, 0], [1.3, 0.3, 0.4, 0, 0], [1.8, 0.03, 0.03, 0, 0]], 10, T, Transform3D(COUCHE, Vector3.ZERO), false, 0.0, I)
			for s in [-1.0, 1.0]:
				for k in 5:
					var a := 0.45 - k * 0.3
					var p := Vector3(s * 0.4, 0.1, 0.7)
					f.quad(p, p + Vector3(s * cos(a) * 2.1, 0.3, sin(a) * 2.1), p + Vector3(s * cos(a - 0.27) * 2.0, 0.3, sin(a - 0.27) * 2.0), p, [0, 1, 0.6, 0], O if k % 2 == 0 else I, 4.0)
				f.quad(Vector3(0, 0, -1.4), Vector3(0, s * 0.3, -1.5), Vector3(0, s * 1.1, -2.6), Vector3(0, s * 0.5, -2.1), [0, 0.5, 1, 0.8], O)
				f.boule(Vector3(s * 0.32, 0.22, 1.1), Vector3(0.1, 0.14, 0.14), I, 6, 4)
		"torse":
			for k in 7:
				f.boite(Vector3(0, -15 + k * 2.6, -k * 0.12), Vector3(9.5 + k * 1.75, 2.3, 6 + k * 0.4), T, k % 2 == 0, 1.0)
				f.boite(Vector3(0, -13.7 + k * 2.6, 0), Vector3(10.0 + k * 1.75, 0.35, 6.6 + k * 0.4), O, k % 2 == 1)
			for s in [-1.0, 1.0]:
				for k in 4:
					f.boite(Vector3(s * (11.0 + k * 1.1), 1.2 + k * 1.0 - k * k * 0.3, 0), Vector3(6.4 - k * 1.2, 1.1, 6.4 - k * 0.8), T if k % 2 == 0 else O, s > 0)
				for k in 5:
					f.boite(Vector3(s * (3.4 + k * 1.15), -4.5 + k * 0.9, 3.9), Vector3(0.45, 11 - k * 1.3, 0.6), O, s > 0)
			f.loft([[2.0, 2.6, 2.4, 0, 0], [4.0, 2.0, 2.0, 0, 0]], 10, O)
		"tete":
			f.loft([[-0.8, 2.0, 2.0, 0, 0], [1.2, 1.9, 1.9, 0, 0], [1.3, 3.2, 3.2, 0, 0.2], [3.0, 3.9, 3.7, 0, 0.3], [7.2, 3.7, 3.6, 0, 0], [8.8, 2.4, 2.4, 0, 0], [9.5, 0.1, 0.1, 0, 0]], 12, T)
			f.boite(Vector3(0, 4.4, 3.9), Vector3(0.8, 4.0, 1.0), I, false)
			f.boite(Vector3(0, 6.8, 3.7), Vector3(6.6, 0.7, 1.0), O, true)
			f.boite(Vector3(0, 2.0, 3.7), Vector3(2.2, 0.4, 0.8), O, true)
			for s in [-1.0, 1.0]:
				f.boite(Vector3(s * 1.9, 5.5, 3.75), Vector3(1.9, 0.62, 0.6), ROUGE)
				f.boite(Vector3(s * 3.6, 4.0, 1.4), Vector3(0.6, 5.0, 2.4), O, s > 0)
			for k in 5:
				f.boite(Vector3((k - 2) * 1.0, 10.2 - absf(k - 2) * 0.5, 0), Vector3(0.7, 4.4 - absf(k - 2) * 0.8, 1.8), O, k < 2)
		"aureole":
			for k in 13:
				var a := PI * (k + 0.5) / 13.0
				var w := 0.095
				var r := 17.0 - (1.4 if k % 2 == 0 else 0.0)
				var pa := Vector3(cos(a - w), sin(a - w), 0)
				var pm := Vector3(cos(a), sin(a), 0)
				var pb := Vector3(cos(a + w), sin(a + w), 0)
				f.quad(pa * 6.5, pm * 6.5 + Vector3(0, 0, 0.4), pm * r + Vector3(0, 0, 0.1), pa * r, [0, 1, 1, 0.3], O)
				f.quad(pm * 6.5 + Vector3(0, 0, 0.4), pb * 6.5, pb * r, pm * r + Vector3(0, 0, 0.1), [0, 0.35, 0.7, 0], O if k % 2 == 0 else I)
				f.boule(pm * (r + 0.7), Vector3(0.6, 0.6, 0.4), Color(1, 1, 0, 0.5), 8, 4)
		"main":
			for k in 3:
				f.boite(Vector3(0, -3.4 + k * 0.9, 0), Vector3(4.4 - k * 0.5, 0.8, 3.2 - k * 0.3), O if k == 1 else T, cote > 0)
			f.boite(Vector3(0, 0.6, 0), Vector3(3.6, 3.2, 1.6), T, cote > 0)
			for k in 4:
				var y := 3.9 - absf(k - 1.4) * 0.35
				f.boite(Vector3(-1.35 + k * 0.9, y, 0), Vector3(0.7, 3.8, 1.0), T, cote > 0)
				f.boite(Vector3(-1.35 + k * 0.9, y + 2.1, 0), Vector3(0.74, 0.5, 1.05), Color(1, 1, 0, 0.5), cote < 0)
			f.boite(Vector3(-cote * 2.4, 0.9, 0.3), Vector3(0.8, 2.8, 1.0), T, cote > 0, 0.0, Transform3D(Basis(Vector3(0, 0, 1), cote * 0.5), Vector3.ZERO))
			f.eventail(Vector3(0, -0.4, 0.85), 0.2, 1.3, 7, 0.0, PI, O, I)
		"horloge":
			f.eventail(Vector3.ZERO, 0.0, 2.9, 24, 0.0, TAU, I, I)
			f.loft([[-0.3, 3.0, 3.0, 0, 0], [0.5, 3.4, 3.4, 0, 0]], 20, O, Transform3D(COUCHE, Vector3.ZERO))
			for k in 12:
				var b := Basis(Vector3(0, 0, 1), TAU * k / 12.0)
				f.quad(b * Vector3(-0.1, 2.2, 0.1), b * Vector3(0.1, 2.2, 0.1), b * Vector3(0.1, 2.7, 0.1), b * Vector3(-0.1, 2.7, 0.1), [0, 0, 0, 0], S)
			f.boule(Vector3(0, 0, 0.3), Vector3(0.9, 0.9, 0.5), ROUGE, 12, 5)


## La Grande Radio (mini-boss) : poste de radio en ogive, éventail de haut-parleur, deux pavillons.
static func _radio(f: Forme) -> void:
	for e in [[5.2, 0.0, 0.0, T], [4.3, 0.7, 0.3, O], [3.9, 1.1, 0.4, T]]:
		var w: float = e[0]
		var z1 := 1.8 + float(e[1])
		var z0 := -2.0
		var bord := [Vector3(w, -5.4 + e[2], 0)]
		for k in 13:
			var a := PI * k / 12.0
			bord.append(Vector3(cos(a) * w, 0.6 + sin(a) * w, 0))
		bord.append(Vector3(-w, -5.4 + e[2], 0))
		for k in bord.size() - 1:
			var a: Vector3 = bord[k]
			var b: Vector3 = bord[k + 1]
			f.quad(a + Vector3(0, 0, z0), b + Vector3(0, 0, z0), b + Vector3(0, 0, z1), a + Vector3(0, 0, z1), [0, 0.3, 1, 0.7], O if k == 0 else e[3])
			var g := float(k) / (bord.size() - 1)
			f.quad(Vector3(0, a.y if k == 0 or k == bord.size() - 2 else 0.6, z1), a + Vector3(0, 0, z1), b + Vector3(0, 0, z1), Vector3(0, 0.6, z1), [g, g, g, g], e[3])
		f.quad(Vector3(-w, -5.4 + e[2], z1), Vector3(w, -5.4 + e[2], z1), Vector3(w, 0.6, z1), Vector3(-w, 0.6, z1), [1, 0, 0.1, 0.9], e[3])
	# Grille du haut-parleur, cadran, boutons.
	f.eventail(Vector3(0, 0.7, 3.0), 0.9, 3.5, 11, 0.0, PI, O, S, 0.94)
	f.loft([[2.92, 2.0, 2.0, 0, 2.6], [3.2, 2.1, 2.1, 0, 2.6]], 20, O, Transform3D(COUCHE, Vector3.ZERO))
	f.eventail(Vector3(0, -2.6, 3.1), 0.0, 1.95, 20, 0.0, TAU, I, I)
	for s in [-1.0, 1.0]:
		f.boule(Vector3(s * 2.9, -3.9, 3.0), Vector3(0.5, 0.5, 0.4), O, 8, 5)
		# Pavillons de trompette : ils rougissent avant de cracher.
		var xf := Transform3D(Basis(Vector3.UP, s * 0.22) * COUCHE, Vector3(s * 6.4, -0.6, -1.0))
		f.loft([[-1.0, 0.4, 0.4, 0, 0], [2.0, 0.55, 0.55, 0, 0], [3.6, 1.1, 1.1, 0, 0], [4.6, 2.3, 2.3, 0, 0]], 14, O, xf)
		f.loft([[4.4, 2.2, 2.2, 0, 0], [3.2, 0.9, 0.9, 0, 0], [2.6, 0.1, 0.1, 0, 0]], 14, Color(0, 0, 0, 0.5), xf)
		f.boite(Vector3(s * 5.4, -0.6, -1.0), Vector3(2.2, 0.8, 0.8), T)
		for k in 3:
			f.boite(Vector3(s * (4.6 - k * 0.2), -5.6 - k * 0.35, 0.4), Vector3(2.4 - k * 0.5, 0.4, 5.0 - k * 0.6), O if k == 1 else T, s > 0)


# ------------------------------------------------------------------ ennemis
## Pièces qui tournent toutes seules : [maillage, axe, vitesse].
const TOURNE := {"interceptor": ["helice", Vector3(0, 0, 1), 3.0], "miniboss": ["aiguille", Vector3.ZERO, 0.0], "turret": ["lanterne", Vector3.ZERO, 0.0]}


static func creature(kind: String) -> Node3D:
	var info: Array = {
		"drone": ["hirondelle", 1.15], "interceptor": ["bolide", 1.15], "raie": ["grue", 1.1], "kamikaze": ["levrier", 1.35],
		"asteroid": ["globe", 1.5], "minelayer": ["dirigeable", 1.5], "mine": ["lustre", 1.15], "turret": ["phare", 1.05],
		"cruiser": ["paquebot", 1.05], "miniboss": ["radio", 1.25], "sauteur": ["poisson", 1.2],
	}.get(kind, ["globe", 1.0])
	var root := Node3D.new()
	var mi := piece(info[0])
	mi.scale = Vector3.ONE * info[1]
	mi.rotation.y = PI
	mi.set_instance_shader_parameter("phase", randf() * TAU)
	root.add_child(mi)
	if TOURNE.has(kind):
		var p := piece(TOURNE[kind][0])
		p.name = "tourne"
		if kind == "miniboss":
			p.position = Vector3(0, -2.6, 3.25)
		mi.add_child(p)
	return root


## Le Colosse Zénith, en six pièces (voir colosse_pose).
static func colosse() -> Node3D:
	var root := Node3D.new()
	var corps := Node3D.new()
	corps.name = "corps"
	corps.rotation.y = PI
	root.add_child(corps)
	for id in ["torse", "tete", "aureole", "main_g", "main_d", "horloge"]:
		var p := piece(id, "boss")
		p.name = id
		corps.add_child(p)
	return root


## Gestes lents et par paliers, comme un mécanisme. vise : où est le joueur (relatif), ouvre : 0 à 1 (horloge).
static func colosse_pose(root: Node3D, t: float, vise: Vector2, stage: int, ouvre: float) -> void:
	var c := root.get_node("corps")
	(c.get_node("torse") as Node3D).position.y = sin(t * 0.7) * 0.25
	var tete := c.get_node("tete") as Node3D
	tete.position = Vector3(0, 4.0 + sin(t * 0.7) * 0.3, 0)
	tete.rotation = Vector3(clampf(-vise.y * 0.02, -0.3, 0.3), clampf(vise.x * 0.03, -0.5, 0.5), 0)
	var au := c.get_node("aureole") as Node3D
	au.position = Vector3(0, 8.0, -2.2)
	au.rotation.z = 0.45 * sin(t * 0.6) if stage >= 3 else 0.0
	var pal := floorf(t * 0.8) + smoothstep(0.0, 0.35, fposmod(t * 0.8, 1.0))
	for s in [-1.0, 1.0]:
		var m := c.get_node("main_g" if s < 0 else "main_d") as Node3D
		m.position = Vector3(s * (17.5 + ouvre * 1.5), -3.0 + sin(pal * 1.3 + s) * 3.0, 5.0)
		m.rotation = Vector3(0.15, 0, -s * (0.25 + 0.2 * sin(pal * 0.9)))
	var h := c.get_node("horloge") as Node3D
	h.visible = ouvre > 0.02
	h.position = Vector3(0, -3.4, 3.6 + ouvre * 1.4)
	h.scale = Vector3.ONE * maxf(ouvre, 0.05)
	h.rotation.z = -floorf(t * 2.0) * TAU / 60.0


# ------------------------------------------------------------------ tirs et effets
static func disque() -> ArrayMesh:
	if not _meshes.has("disque"):
		var v := PackedVector3Array([Vector3.ZERO])
		var u := PackedVector2Array([Vector2.ZERO])
		var ix := PackedInt32Array()
		for k in 24:
			var a := TAU * k / 24.0
			v.append(Vector3(cos(a), sin(a), 0))
			# UV : rayon et angle ; c'est le shader qui oriente le disque vers la caméra.
			u.append(Vector2(1, a))
			ix.append_array([0, 1 + (k + 1) % 24, 1 + k])
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = v
		a[Mesh.ARRAY_TEX_UV] = u
		a[Mesh.ARRAY_INDEX] = ix
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		_meshes["disque"] = m
	return _meshes["disque"]


static func cocarde(taille: float) -> MeshInstance3D:
	if not _meshes.has("cocarde"):
		var m := ShaderMaterial.new()
		m.shader = COCARDE
		_meshes["cocarde"] = m
	var mi := MeshInstance3D.new()
	mi.mesh = disque()
	mi.material_override = _meshes["cocarde"]
	mi.scale = Vector3.ONE * taille
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin = 2.0
	return mi


## Fin du boss : il ne casse pas, il redescend dormir dans la brume.
static func endormir(parent: Node, modele: Node3D) -> void:
	if modele == null or not modele.is_inside_tree():
		return
	modele.reparent(parent)
	for p in modele.find_children("*", "MeshInstance3D", true, false):
		p.set_instance_shader_parameter("alerte", 0.0)
		p.set_instance_shader_parameter("touche", 0.0)
		p.set_instance_shader_parameter("eclat", 0.0)
	var tw := modele.create_tween()
	tw.tween_property(modele, "position:y", modele.position.y - 75.0, 5.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.tween_callback(modele.queue_free)


## Destruction : l'ennemi éclate en ses propres panneaux. Six à la fois au plus.
static func eclater(parent: Node, modele: Node3D, duree: float) -> void:
	if modele == null or not modele.is_inside_tree() or _eclats >= 6:
		return
	_eclats += 1
	modele.reparent(parent)
	var pieces := modele.find_children("*", "MeshInstance3D", true, false)
	for p in pieces:
		# Les panneaux s'envolent dans leurs vraies couleurs, sans le voile de l'impact ni le rouge de l'alerte.
		p.set_instance_shader_parameter("touche", 0.0)
		p.set_instance_shader_parameter("alerte", 0.0)
	var tw := modele.create_tween()
	tw.tween_method(func(v: float):
		for p in pieces:
			p.set_instance_shader_parameter("eclat", v), 0.05, 1.0, duree)
	tw.tween_callback(modele.queue_free)
	modele.tree_exited.connect(func(): _eclats -= 1, CONNECT_ONE_SHOT)
