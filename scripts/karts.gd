class_name Karts
extends Race
## COUPE DES KARTS : de vraies courses au sol. On tourne le volant, on dérape pour gagner un mini-turbo,
## on ramasse pièces et cadeaux, 8 pilotes, 4 circuits de jouets, en course libre ou en Grand Prix.
## Hérite de Race pour s'insérer dans le jeu (pause, menus) ; piste, conduite et objets sont à part.
## Chaque kart vit dans le repère de la route : d (avancée), x (travers), cap (angle), h (hauteur en saut).

const PILOTES := [
	{"nom": "PIXO", "genre": "renard", "c": Color("FF7A3D"), "c2": Color("FFF1DC"), "tete": Color("FF8E4A"), "vit": 1.0, "acc": 1.0, "man": 1.0, "mot": "équilibré"},
	{"nom": "ZÉLIE", "genre": "lapin", "c": Color("FF6FB5"), "c2": Color("FFD3E8"), "tete": Color("FFF6FA"), "vit": 0.975, "acc": 1.25, "man": 1.08, "mot": "démarre en flèche"},
	{"nom": "BOULON", "genre": "robot", "c": Color("3E8EF7"), "c2": Color("FFD23F"), "tete": Color("C9D6E8"), "vit": 1.025, "acc": 0.85, "man": 0.94, "mot": "très rapide, lent à relancer"},
	{"nom": "GASPARD", "genre": "grenouille", "c": Color("2FBF71"), "c2": Color("1C7C4A"), "tete": Color("6EDC7E"), "vit": 0.985, "acc": 1.05, "man": 1.14, "mot": "roi du dérapage"},
	{"nom": "TONNEAU", "genre": "ours", "c": Color("C0392B"), "c2": Color("F2D6B3"), "tete": Color("9A6236"), "vit": 1.03, "acc": 0.8, "man": 0.92, "mot": "lourd et puissant"},
	{"nom": "PLUMETTE", "genre": "hibou", "c": Color("7B5BD6"), "c2": Color("D9C8FF"), "tete": Color("A58BEA"), "vit": 0.99, "acc": 1.1, "man": 1.06, "mot": "légère et précise"},
	{"nom": "BRAISE", "genre": "dragon", "c": Color("1FA7A0"), "c2": Color("FFB03A"), "tete": Color("38C9B8"), "vit": 1.015, "acc": 0.92, "man": 0.98, "mot": "fonce tout droit"},
	{"nom": "MINUIT", "genre": "chat", "c": Color("34365C"), "c2": Color("FFE066"), "tete": Color("4B4E80"), "vit": 1.0, "acc": 1.08, "man": 0.98, "mot": "malin"},
]
const PISTES := [
	{"id": "kart_plage", "name": "PLAGE DES TOBOGGANS", "stars": 1, "track": "kart", "eau": -1.6, "eau_c": [Color("1FB6D9"), Color("C8F7FF"), 0.0],
		"desc": "Palmiers, parasols et châteaux de sable : de larges virages pour apprendre à déraper.",
		"sol": [Color("F5D58A"), Color("EBC271")], "route": Color("6C7086"), "vib": [Color("FF5A5F"), Color.WHITE],
		"ciel": {"haut": Color("1F8FF0"), "bas": Color("BDEBFF"), "nuage": Color.WHITE, "astre": Color("FFF3B0"), "etoiles": 0.0},
		"soleil": Color("FFF1D0"), "force": 1.25, "amb": Color("BFD8FF"), "decor": [["palmier", 90], ["parasol", 40], ["chateau", 9]],
		"pts": [[0, 0, 0], [0, -130, 0], [35, -215, 3], [125, -235, 7], [185, -165, 6], [140, -85, 3], [185, -10, 1], [275, -15, 4], [325, 75, 9], [255, 165, 6], [140, 150, 2], [55, 175, 0], [0, 110, 0]]},
	{"id": "kart_bonbon", "name": "FORÊT DES SUCETTES", "stars": 2, "track": "kart", "eau": -1.6, "eau_c": [Color("FF9CCB"), Color("FFF0F8"), 0.0],
		"desc": "Sucettes géantes, cônes glacés et rivière de sirop : des épingles qui s'enchaînent.",
		"sol": [Color("A8E6B0"), Color("8FDBA0")], "route": Color("B58A6B"), "vib": [Color("E63950"), Color.WHITE],
		"ciel": {"haut": Color("9C8CFF"), "bas": Color("FFD9EC"), "nuage": Color("FFF5FB"), "astre": Color("FFE9A8"), "etoiles": 0.0},
		"soleil": Color("FFE9E0"), "force": 1.2, "amb": Color("E5CCFF"), "decor": [["sucette", 60], ["canne", 45], ["gomme", 45], ["glace", 12]],
		"pts": [[0, 0, 0], [0, -150, 2], [-55, -235, 8], [-155, -235, 12], [-215, -160, 9], [-170, -80, 5], [-90, -40, 4], [-90, 40, 8], [-180, 60, 12], [-250, 130, 8], [-195, 215, 3], [-95, 190, 0], [-10, 205, 0], [50, 150, 0], [15, 75, 0]]},
	{"id": "kart_volcan", "name": "FORGE DU VOLCAN", "stars": 3, "track": "kart_nuit", "eau": 0.8, "eau_c": [Color("FF5A1F"), Color("FFD23F"), 1.3],
		"desc": "Engrenages, cheminées et lac de lave : ça monte, ça descend et ça saute.",
		"sol": [Color("7A4B52"), Color("693F49")], "route": Color("4A4652"), "vib": [Color("FFB03A"), Color("3A2A34")],
		"ciel": {"haut": Color("4A1B3D"), "bas": Color("FF8A4A"), "nuage": Color("7A3A4E"), "astre": Color("FFD98A"), "etoiles": 0.1},
		"soleil": Color("FFC08A"), "force": 1.25, "amb": Color("E89A9A"), "decor": [["rocher", 80], ["cheminee", 16], ["engrenage", 26]],
		"pts": [[0, 0, 4], [0, -130, 4], [60, -215, 10], [160, -200, 18], [175, -105, 22], [95, -55, 18], [120, 30, 12], [215, 40, 8], [300, -20, 10], [380, 40, 14], [350, 140, 10], [240, 150, 5], [160, 205, 3], [60, 190, 3], [5, 115, 4]]},
	{"id": "kart_lanternes", "name": "NUIT DES LANTERNES", "stars": 4, "track": "kart_nuit", "eau": -1.6, "eau_c": [Color("1E3A7A"), Color("8FB8FF"), 0.15],
		"desc": "Une forêt bleue sous la lune, des pagodes et des centaines de lanternes : la plus longue et la plus rapide.",
		"sol": [Color("3E7FA0"), Color("36708F")], "route": Color("4C4A78"), "vib": [Color("FFD166"), Color("C8385A")],
		"ciel": {"haut": Color("0B0E33"), "bas": Color("4B3F8F"), "nuage": Color("5A56A0"), "astre": Color("FFF7DD"), "etoiles": 1.0},
		"soleil": Color("AFC4FF"), "force": 0.9, "amb": Color("8E8CE0"), "decor": [["sapin", 110], ["lanterne", 70], ["pagode", 10]],
		"pts": [[0, 0, 0], [0, -120, 0], [-65, -195, 5], [-60, -290, 10], [35, -330, 14], [125, -285, 16], [130, -190, 12], [75, -115, 8], [125, -40, 5], [225, -60, 7], [300, -130, 12], [385, -90, 14], [390, 10, 9], [310, 75, 4], [200, 60, 1], [130, 115, 0], [45, 150, 0], [0, 85, 0]]},
]
const OBJETS := {
	"fusee": {"name": "FUSÉE", "color": Color("FF8A3D")},
	"fusees": {"name": "TROIS FUSÉES", "color": Color("FF8A3D")},
	"gelee": {"name": "GELÉE COLLANTE", "color": Color("5BE37D")},
	"ballon": {"name": "BALLON REBOND", "color": Color("FF5A5F")},
	"abeille": {"name": "ABEILLE CURIEUSE", "color": Color("FFC93C")},
	"bulle": {"name": "BULLE", "color": Color("7FD8FF")},
	"nuage": {"name": "NUAGE GRONDEUR", "color": Color("A9AEDD")},
	"comete": {"name": "COMÈTE", "color": Color("FFF08A")},
}
## Chances selon la place : en tête, au milieu, derrière.
const CHANCES := [
	{"gelee": 45, "ballon": 25, "bulle": 25, "fusee": 5},
	{"fusee": 28, "ballon": 20, "abeille": 28, "gelee": 10, "bulle": 10, "fusees": 4},
	{"fusees": 34, "abeille": 18, "nuage": 18, "comete": 18, "fusee": 12},
]
const POINTS := [15, 12, 10, 8, 6, 4, 2, 1]
const VMAX := 45.0
const ROUTE := 9.0
const MUR := 18.5
const TOURS := 3
const PALIERS := [0.55, 1.15, 1.9]
const ELANS := [0.7, 1.2, 1.9]
## Vitesse de rotation du volant sans déraper (radians par seconde).
const VOLANT := 1.12
const ETINCELLES := [Color(0.35, 0.75, 1.0), Color(1.0, 0.65, 0.15), Color(1.0, 0.3, 0.9)]

var karts: Array = []
var moi: Dictionary
var bob := 0.0
var auto := false
## Vue intérieure : on ne dessine pas la bulle autour de sa propre tête.
var dedans := false
## Grand Prix : manche de 0 à 3 (-1 = course libre), et points de chaque pilote.
var manche := -1
var _k := PackedFloat32Array()
var _cadeaux: Array = []
var _pieces: Array = []
var _elans: Array = []
var _tremplins: Array = []
var _pieges: Array = []
var _tirs: Array = []
var _mesh := {}
var _rang_t := 0.0
var _arrives := 0
var _rng := RandomNumberGenerator.new()
var _ev := {}


func preparer(p_index: int, p_diff: int, pilote: int, p_manche: int) -> void:
	index = p_index
	diff = p_diff
	manche = p_manche
	def = PISTES[index]
	style = "kart"
	_rng.seed = 40 + index
	_tracer()
	_route()
	_terrain()
	_objets()
	_decor()
	_grille(pilote)
	countdown = 4.0


# ------------------------------------------------------------------ piste
func _tracer() -> void:
	var pts: Array = def["pts"]
	var m := pts.size()
	var curve := Curve3D.new()
	curve.bake_interval = 1.0
	for i in m + 1:
		var a := _pt(pts[i % m])
		var h := (_pt(pts[(i + 1) % m]) - _pt(pts[(i - 1 + m) % m])) / 6.0
		curve.add_point(a, -h, h)
	length = curve.get_baked_length()
	lap_len = length
	_n = int(length / STEP)
	_step = length / _n
	for i in _n:
		_pos.append(curve.sample_baked(i * _step, true))
	for i in _n:
		var f := (_pos[(i + 1) % _n] - _pos[(i - 1 + _n) % _n]).normalized()
		_fwd.append(f)
		_up.append((Vector3.UP - f * f.y).normalized())
	# Courbure lissée : positive quand la route tourne à droite.
	var brut := []
	for i in _n:
		var a := _fwd[i]
		var b := _fwd[(i + 1) % _n]
		brut.append(-Vector2(a.x, a.z).angle_to(Vector2(b.x, b.z)) / _step * -1.0)
	for i in _n:
		var s := 0.0
		for j in range(-4, 5):
			s += brut[(i + j + _n) % _n]
		_k.append(s / 9.0)


static func _pt(p: Array) -> Vector3:
	return Vector3(p[0], p[2] * 1.5, p[1])


func courbe(d: float) -> float:
	return _k[int(fposmod(d, length) / _step) % _n]


func _route() -> void:
	var c: Array = def["vib"]
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/kart_route.gdshader")
	m.set_shader_parameter("route", def["route"])
	m.set_shader_parameter("vib_a", c[0])
	m.set_shader_parameter("vib_b", c[1])
	m.set_shader_parameter("bas", def["sol"][0])
	m.set_shader_parameter("lueur", 0.5 if index >= 2 else 0.0)
	# Une bande unique : route au milieu, bas-côtés, puis un bord qui plonge sous le terrain.
	var prof := [Vector2(-25, -3), Vector2(-21, 0), Vector2(-9, 0), Vector2(9, 0), Vector2(21, 0), Vector2(25, -3)]
	var v := PackedVector3Array()
	var nn := PackedVector3Array()
	var uv := PackedVector2Array()
	var ix := PackedInt32Array()
	for r in _n + 1:
		var t := frame(r * _step) if r < _n else frame(0.0)
		for p in prof:
			v.append(t.origin + t.basis.x * p.x + t.basis.y * p.y)
			nn.append(t.basis.y)
			uv.append(Vector2(p.x, r * _step))
	for r in _n:
		for q in 5:
			var a := r * 6 + q
			ix.append_array([a, a + 6, a + 1, a + 1, a + 6, a + 7])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = nn
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_INDEX] = ix
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	Jouet.pose(self, am, m, false)


var _g0 := Vector2.ZERO
var _gn := Vector2i.ZERO
var _gh := PackedFloat32Array()
var _gd := PackedFloat32Array()
const MAILLE := 6.0


## Terrain : il colle à la route la plus proche, puis ondule en collines.
func _terrain() -> void:
	var lo := Vector2(INF, INF)
	var hi := -lo
	for p in _pos:
		lo = lo.min(Vector2(p.x, p.z))
		hi = hi.max(Vector2(p.x, p.z))
	lo -= Vector2(150, 150)
	hi += Vector2(150, 150)
	_g0 = lo
	_gn = Vector2i((hi - lo) / MAILLE) + Vector2i.ONE
	var nb := _gn.x * _gn.y
	_gh.resize(nb)
	_gd.resize(nb)
	_gd.fill(90.0)
	var ray := int(90.0 / MAILLE)
	for i in range(0, _n, 3):
		var p := _pos[i]
		var cx := int((p.x - lo.x) / MAILLE)
		var cz := int((p.z - lo.y) / MAILLE)
		for z in range(maxi(cz - ray, 0), mini(cz + ray, _gn.y)):
			for x in range(maxi(cx - ray, 0), mini(cx + ray, _gn.x)):
				var dx := lo.x + x * MAILLE - p.x
				var dz := lo.y + z * MAILLE - p.z
				var d := sqrt(dx * dx + dz * dz)
				var g := z * _gn.x + x
				if d < _gd[g]:
					_gd[g] = d
					_gh[g] = p.y
	var bruit := FastNoiseLite.new()
	bruit.seed = index
	bruit.frequency = 0.012
	var v := PackedVector3Array()
	var c := PackedColorArray()
	var nn := PackedVector3Array()
	var ix := PackedInt32Array()
	var fond: float = def["eau"]
	for z in _gn.y:
		for x in _gn.x:
			var g := z * _gn.x + x
			var d := _gd[g]
			var w := smoothstep(24.0, 80.0, d)
			var wx := lo.x + x * MAILLE
			var wz := lo.y + z * MAILLE
			var bord := minf(minf(x, _gn.x - 1 - x), minf(z, _gn.y - 1 - z)) * MAILLE
			var relief := bruit.get_noise_2d(wx, wz) * 26.0 + 3.0
			var h := lerpf(_gh[g] - (1.6 if d < 24.0 else 0.4), relief, w)
			h = lerpf(fond - 6.0, h, smoothstep(0.0, 60.0, bord))
			_gh[g] = h
			v.append(Vector3(wx, h, wz))
			var a: Color = def["sol"][0]
			c.append(a.lerp(def["sol"][1], clampf(w + bruit.get_noise_2d(wx * 5.0, wz * 5.0), 0.0, 1.0)))
	for z in _gn.y:
		for x in _gn.x:
			var gx := v[z * _gn.x + mini(x + 1, _gn.x - 1)] - v[z * _gn.x + maxi(x - 1, 0)]
			var gz := v[mini(z + 1, _gn.y - 1) * _gn.x + x] - v[maxi(z - 1, 0) * _gn.x + x]
			nn.append(gz.cross(gx).normalized())
	for z in _gn.y - 1:
		for x in _gn.x - 1:
			var a := z * _gn.x + x
			ix.append_array([a, a + 1, a + _gn.x, a + 1, a + _gn.x + 1, a + _gn.x])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = nn
	arr[Mesh.ARRAY_COLOR] = c
	arr[Mesh.ARRAY_INDEX] = ix
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	Jouet.pose(self, am, null, false)
	var eau := PlaneMesh.new()
	eau.size = Vector2(5000, 5000)
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/kart_eau.gdshader")
	m.set_shader_parameter("fond", def["eau_c"][0])
	m.set_shader_parameter("ecume", def["eau_c"][1])
	m.set_shader_parameter("lueur", def["eau_c"][2])
	Jouet.pose(self, eau, m, false).position = Vector3((lo.x + hi.x) / 2.0, fond, (lo.y + hi.y) / 2.0)


func _multi(mesh: Mesh, poses: Array, m: Material = null, ombre := true) -> void:
	if poses.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = poses.size()
	for i in poses.size():
		mm.set_instance_transform(i, poses[i])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = m if m != null else Jouet.mat()
	if not ombre:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _decor() -> void:
	for e in def["decor"]:
		var poses := []
		var essais := 0
		var gros: bool = e[1] <= 26
		while poses.size() < e[1] and essais < 4000:
			essais += 1
			var x := _rng.randi_range(4, _gn.x - 5)
			var z := _rng.randi_range(4, _gn.y - 5)
			var g := z * _gn.x + x
			if _gd[g] < (36.0 if gros else 25.5) or _gh[g] < def["eau"] + 0.8 or (_gd[g] > 48.0 and _rng.randf() < 0.88):
				continue
			var p := Vector3(_g0.x + x * MAILLE, _gh[g] - 0.2, _g0.y + z * MAILLE)
			poses.append(Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * _rng.randf_range(0.85, 1.5)), p))
		_multi(Jouet.decor(e[0]), poses)
		if e[0] == "lanterne":
			_multi(Jouet.decor("lanterne_feu"), poses, Jouet.mat_lueur(), false)
	# Pneus à l'extérieur des virages serrés, lanternes ou parasols le long des lignes droites.
	var pneus := []
	var d := 0.0
	while d < length:
		var k := courbe(d)
		if absf(k) > 0.013:
			var t := frame(d)
			pneus.append(Transform3D(t.basis, t.origin - t.basis.x * signf(k) * 20.3))
		d += 1.7
	_multi(Jouet.decor("pneus"), pneus)
	# Portique de départ.
	var t := frame(2.0)
	var arc := []
	var a: Color = def["vib"][0]
	for s in [-1.0, 1.0]:
		arc.append(["cyl", Vector3(s * 11.5, 4.0, 0), Vector3(1.1, 8.0, 1.1), a])
		arc.append(["boule", Vector3(s * 11.5, 8.4, 0), Vector3(1.8, 1.8, 1.8), Color("FFD23F")])
	arc.append(["boite", Vector3(0, 8.2, 0), Vector3(22, 2.4, 0.7), a])
	for i in 22:
		for j in 2:
			arc.append(["boite", Vector3(-10.5 + i, 6.6 + j * 0.5, 0), Vector3(1.0, 0.5, 0.75), Color.WHITE if (i + j) % 2 == 0 else Color("2B2233")])
	Jouet.pose(self, Jouet.forme(arc)).transform = t
	var l := Label3D.new()
	l.text = def["name"]
	l.font_size = 128
	l.pixel_size = 0.011
	l.outline_size = 20
	l.transform = Transform3D(t.basis, t.origin + t.basis * Vector3(0, 8.2, 0.4))
	add_child(l)


# ------------------------------------------------------------------ cadeaux, pièces, tremplins
func _objets() -> void:
	for n in ["piece", "boite", "gelee", "abeille", "ballon", "nuage"]:
		_mesh[n] = Jouet.decor(n)
	var rangs := 5
	for r in rangs:
		var d := length * (r + 0.6) / rangs
		for x in [-6.0, -2.0, 2.0, 6.0]:
			_cadeaux.append(_poser(_mesh["boite"], d, x, 1.2))
	# Guirlandes de pièces à l'intérieur des virages, là où il faut passer.
	var d := 70.0
	while d < length - 60.0:
		var cote := clampf(courbe(d + 12.0) * 330.0, -6.5, 6.5)
		if absf(cote) < 1.0:
			cote = _rng.randf_range(-6.0, 6.0)
		for i in 5:
			_pieces.append(_poser(_mesh["piece"], d + i * 4.0, cote, 0.9))
		d += _rng.randf_range(95.0, 150.0)
	# Flèches d'élan et tremplins sur les parties droites.
	var libre := []
	d = 60.0
	while d < length - 80.0:
		if absf(courbe(d)) < 0.008 and absf(courbe(d + 25.0)) < 0.009 and absf(courbe(d + 45.0)) < 0.013:
			libre.append(d)
			d += 110.0
		else:
			d += 6.0
	var jaune := Color("FFE066")
	var rampe := Jouet.forme([["boite", Vector3(0, 0.35, 0), Vector3(9, 0.3, 6), def["vib"][0], Vector3(13, 0, 0)], ["boite", Vector3(0, 0.53, 0.1), Vector3(1.2, 0.06, 5), jaune, Vector3(13, 0, 0)],
		["boite", Vector3(-3, 0.53, 0.1), Vector3(1.2, 0.06, 5), jaune, Vector3(13, 0, 0)], ["boite", Vector3(3, 0.53, 0.1), Vector3(1.2, 0.06, 5), jaune, Vector3(13, 0, 0)]])
	var fl := []
	for i in 3:
		for s in [-1.0, 1.0]:
			fl.append(["boite", Vector3(s * 0.95, 0.08, 1.6 - i * 1.7), Vector3(2.5, 0.1, 0.6), Color("38F5C8"), Vector3(0, s * -35, 0)])
	var fleche := Jouet.forme(fl)
	for i in libre.size():
		var x := 0.0 if i % 2 == 0 else _rng.randf_range(-4.5, 4.5)
		var mi := Jouet.pose(self, rampe if i % 2 == 0 else fleche, null if i % 2 == 0 else Jouet.mat_lueur(), false)
		mi.transform = _sur(libre[i], x, 0.0)
		(_tremplins if i % 2 == 0 else _elans).append({"d": libre[i], "x": x})


func _sur(d: float, x: float, h: float) -> Transform3D:
	var t := frame(d)
	return Transform3D(t.basis, t.origin + t.basis.x * x + t.basis.y * h)


func _poser(mesh: Mesh, d: float, x: float, h: float) -> Dictionary:
	var mi := Jouet.pose(self, mesh, null, false)
	mi.transform = _sur(d, x, h)
	return {"d": d, "x": x, "n": mi, "b": mi.basis, "att": 0.0}


# ------------------------------------------------------------------ karts
func _grille(pilote: int) -> void:
	var ordre := range(PILOTES.size())
	ordre.erase(pilote)
	ordre.shuffle()
	ordre.append(pilote)
	for place in ordre.size():
		var p: Dictionary = PILOTES[ordre[place]]
		var n := Node3D.new()
		add_child(n)
		var m := Jouet.kart(n, p)
		if game != null and not game.env._sun.shadow_enabled:
			# Sans ombres (téléphone, graphismes BAS) : un simple rond sombre pose le kart au sol.
			var rond := CylinderMesh.new()
			rond.top_radius = 1.0
			rond.bottom_radius = 1.0
			rond.height = 0.01
			var om := StandardMaterial3D.new()
			om.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			om.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			om.albedo_color = Color(0, 0, 0, 0.32)
			var o := Jouet.pose(n, rond, om, false)
			o.position.y = 0.04
			o.scale = Vector3(1.15, 1.0, 1.75)
		var fum := _fumee()
		n.add_child(fum)
		var bulle := MeshInstance3D.new()
		bulle.mesh = Res.sphere(1.9)
		bulle.position.y = 1.0
		var bm := StandardMaterial3D.new()
		bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		bm.albedo_color = Color(0.6, 0.9, 1.0, 0.13)
		bm.rim_enabled = true
		bm.emission_enabled = true
		bm.emission = Color(0.05, 0.18, 0.3)
		bulle.material_override = bm
		bulle.visible = false
		n.add_child(bulle)
		var k := {"p": ordre[place], "nom": p["nom"], "n": n, "m": m, "fum": fum, "bulle": bulle, "moi": ordre[place] == pilote,
			"d": -6.0 - place * 5.0, "x": -4.0 if place % 2 == 0 else 4.0, "cap": 0.0, "h": 0.0, "vh": 0.0, "v": 0.0, "der": 0.0, "charge": 0.0,
			"elan": 0.0, "force": 1.0, "vrille": 0.0, "colle": 0.0, "bul_t": 0.0, "com": 0.0, "pieces": 0, "obj": "", "obj_t": 0.0, "nb": 0, "fin": 0.0, "place": place + 1,
			"braq": 0.0, "vis": 0.0, "ligne": randf_range(-3.0, 3.0), "niv": 1.0, "tick": randf() * TAU, "appui": false, "figure": 0.0, "repit": 0.0}
		# Les meilleurs rivaux partent devant ; la difficulté choisie joue sur leur vitesse.
		k["niv"] = 1.0 if k["moi"] else [0.9, 0.955, 1.0][diff] + 0.012 * (3 - place)
		karts.append(k)
		if k["moi"]:
			moi = k
	dist = moi["d"]


func _fumee() -> CPUParticles3D:
	var f := CPUParticles3D.new()
	f.amount = 26
	f.lifetime = 0.35
	f.local_coords = false
	f.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	f.emission_box_extents = Vector3(0.95, 0.05, 0.1)
	f.position = Vector3(0, 0.15, 1.1)
	f.direction = Vector3(0, 0.8, 1)
	f.spread = 35.0
	f.initial_velocity_min = 2.0
	f.initial_velocity_max = 6.0
	f.gravity = Vector3(0, -6, 0)
	var b := BoxMesh.new()
	b.size = Vector3.ONE * 0.17
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	b.material = m
	f.mesh = b
	f.emitting = false
	return f


## Un pas de conduite. braq : -1 à 1 (droite), derape : bouton tenu, frein.
func _conduire(k: Dictionary, delta: float, braq: float, derape: bool, frein: bool) -> void:
	var p: Dictionary = PILOTES[k["p"]]
	var kk := courbe(k["d"])
	k["elan"] = maxf(0.0, k["elan"] - delta)
	k["colle"] = maxf(0.0, k["colle"] - delta)
	k["bul_t"] = maxf(0.0, k["bul_t"] - delta)
	k["figure"] = maxf(0.0, k["figure"] - delta)
	k["repit"] = maxf(0.0, k["repit"] - delta)
	if k["com"] > 0.0:
		# Comète : pilotage automatique, invincible, au milieu de la route.
		k["com"] -= delta
		k["cap"] = clampf(-k["x"] * 0.08, -0.5, 0.5)
		k["der"] = 0.0
		braq = 0.0
		derape = false
	var sol: bool = k["h"] <= 0.0
	var herbe: bool = absf(k["x"]) > ROUTE and sol and k["elan"] <= 0.0 and k["com"] <= 0.0
	var vm: float = VMAX * p["vit"] * k["niv"] * (1.0 + 0.006 * mini(k["pieces"], 10))
	if herbe:
		vm *= 0.55
	if k["colle"] > 0.0:
		vm *= 0.6
	if k["der"] == 0.0:
		# Braquer à fond sans déraper fait perdre un peu de vitesse.
		vm *= 1.0 - 0.09 * absf(k["braq"])
	if frein:
		vm *= 0.35
	var acc: float = 19.0 * p["acc"]
	if k["elan"] > 0.0:
		vm *= 1.32
		acc = 60.0
	if k["com"] > 0.0:
		vm = VMAX * 1.6
		acc = 80.0
	if k["vrille"] > 0.0:
		k["vrille"] -= delta
		vm = 6.0
		braq = 0.0
		k["der"] = 0.0
		k["charge"] = 0.0
	var v: float = k["v"]
	v = minf(v + acc * (1.1 - v / vm) * delta, vm) if v < vm else move_toward(v, vm, (38.0 if herbe or frein or k["vrille"] > 0.0 else 14.0) * delta)
	k["v"] = v
	k["braq"] = lerpf(k["braq"], braq, clampf(delta * 9.0, 0.0, 1.0))
	braq = k["braq"]
	# Dérapage : on le lance en tournant, il serre le virage et charge un mini-turbo.
	if derape and k["der"] == 0.0 and sol and absf(braq) > 0.25 and v > 20.0 and not herbe:
		k["der"] = signf(braq)
		k["charge"] = 0.0
		k["vh"] = 2.6
		k["h"] = 0.01
		if k["moi"]:
			_ev["derape"] = true
	elif k["der"] != 0.0 and (not derape or v < 15.0 or herbe):
		var n := palier(k)
		if n > 0 and not herbe:
			k["elan"] = ELANS[n - 1]
			if k["moi"]:
				_ev["turbo"] = n
		k["der"] = 0.0
		k["charge"] = 0.0
	var taux: float = braq * (VOLANT * p["man"]) * clampf(v / 14.0, 0.0, 1.0)
	if k["der"] != 0.0:
		var s: float = k["der"]
		taux = s * (1.3 + 0.95 * braq * s) * p["man"]
		if sol:
			var avant := palier(k)
			k["charge"] += delta * (0.75 + 0.75 * maxf(braq * s, 0.0))
			if k["moi"] and palier(k) > avant:
				_ev["palier"] = palier(k)
	if not sol:
		taux *= 0.45
	var dd: float = v * cos(k["cap"]) / maxf(1.0 - k["x"] * kk, 0.35) * delta
	k["cap"] = clampf(k["cap"] + taux * delta - kk * dd, -1.1, 1.1)
	if absf(braq) < 0.1 and k["der"] == 0.0:
		# Petite aide : le kart se remet doucement dans l'axe quand on lâche le volant.
		k["cap"] = lerpf(k["cap"], 0.0, clampf(delta * 0.9, 0.0, 1.0))
	k["x"] += v * sin(k["cap"]) * delta
	if absf(k["x"]) > MUR:
		k["x"] = signf(k["x"]) * MUR
		if signf(k["cap"]) == signf(k["x"]) and absf(k["cap"]) > 0.08:
			k["v"] *= 0.8
			k["cap"] = -signf(k["x"]) * 0.18
			k["der"] = 0.0
			if k["moi"]:
				_ev["mur"] = true
	var prev: float = k["d"]
	k["d"] += dd
	# Sauts.
	if k["h"] > 0.0 or k["vh"] > 0.0:
		k["vh"] -= 26.0 * delta
		k["h"] += k["vh"] * delta
		if k["h"] <= 0.0:
			k["h"] = 0.0
			k["vh"] = 0.0
			if k["figure"] > 0.0:
				k["figure"] = 0.0
				k["elan"] = maxf(k["elan"], 0.8)
				if k["moi"]:
					_ev["figure"] = true
	_ramasser(k, prev)


static func palier(k: Dictionary) -> int:
	var n := 0
	for s in PALIERS:
		if k["charge"] >= s:
			n += 1
	return n


func _ramasser(k: Dictionary, prev: float) -> void:
	var d: float = k["d"]
	var x: float = k["x"]
	for e in _elans:
		if _crossed(prev, d, e["d"]) and absf(x - e["x"]) < 2.6 and k["h"] < 0.5:
			k["elan"] = maxf(k["elan"], 1.0)
			if k["moi"]:
				_ev["turbo"] = 2
	for e in _tremplins:
		if _crossed(prev, d, e["d"]) and absf(x - e["x"]) < 5.0 and k["h"] < 0.5 and k["v"] > 14.0:
			k["vh"] = 9.5
			k["h"] = 1.0
			k["der"] = 0.0
			if k["moi"]:
				_ev["saut"] = true
	for e in _pieces:
		if e["att"] <= 0.0 and _crossed(prev - 0.8, d + 0.8, e["d"]) and absf(x - e["x"]) < 1.7 and k["h"] < 1.8:
			e["att"] = 12.0
			e["n"].visible = false
			k["pieces"] = mini(k["pieces"] + 1, 10)
			if k["moi"]:
				_ev["piece"] = true
	for e in _cadeaux:
		if e["att"] <= 0.0 and _crossed(prev - 0.8, d + 0.8, e["d"]) and absf(x - e["x"]) < 2.1 and k["h"] < 2.5:
			e["att"] = 3.0
			e["n"].visible = false
			if k["obj"] == "" and k["com"] <= 0.0:
				k["obj"] = _tirer(k["place"])
				k["nb"] = 3 if k["obj"] == "fusees" else 1
				k["obj_t"] = 1.1 if k["moi"] else randf_range(2.0, 6.0)
				if k["moi"]:
					_ev["cadeau"] = true


func _tirer(place: int) -> String:
	var c: Dictionary = CHANCES[0 if place <= 2 else (1 if place <= 5 else 2)]
	var r := randi() % 100
	for n in c:
		r -= c[n]
		if r < 0:
			return n
	return "fusee"


# ------------------------------------------------------------------ objets
func _utiliser(k: Dictionary) -> void:
	var o: String = k["obj"]
	k["nb"] -= 1
	if k["nb"] <= 0:
		k["obj"] = ""
	if k["moi"]:
		_ev["use"] = o
	match o:
		"fusee", "fusees":
			k["elan"] = 1.5
		"bulle":
			k["bul_t"] = 8.0
		"comete":
			k["com"] = 5.0
			k["vrille"] = 0.0
		"gelee":
			var e := _poser(_mesh["gelee"], k["d"] - 3.5, k["x"], 0.0)
			e["de"] = k
			e["vie"] = 45.0
			_pieges.append(e)
		"ballon", "abeille":
			var e := _poser(_mesh[o], k["d"] + 2.5, k["x"], 0.9)
			e.merge({"type": o, "de": k, "vx": sin(k["cap"]) * 60.0, "vie": 7.0 if o == "ballon" else 9.0, "cible": _devant(k)})
			_tirs.append(e)
		"nuage":
			for q in karts:
				if q["d"] > k["d"] and _toucher(q, k, false):
					q["colle"] = 3.5
					var e := Jouet.pose(q["n"], _mesh["nuage"], null, false)
					e.position = Vector3(0, 3.5, 0)
					if q["moi"]:
						# Au-dessus du joueur : petit, pour ne pas cacher la route.
						e.scale = Vector3.ONE * 0.5
					get_tree().create_timer(3.5, false).timeout.connect(e.queue_free)
			_ev["nuage"] = k["nom"]


func _devant(k: Dictionary) -> Variant:
	var r = null
	for q in karts:
		if q["d"] > k["d"] + 1.0 and q["fin"] <= 0.0 and (r == null or q["d"] < r["d"]):
			r = q
	return r


## Un kart est touché ; rend faux s'il est protégé. vrille = il part en toupie et perd des pièces.
func _toucher(k: Dictionary, par: Variant, vrille := true) -> bool:
	if k["com"] > 0.0 or k["fin"] > 0.0 or (vrille and k["repit"] > 0.0):
		return false
	if k["bul_t"] > 0.0:
		k["bul_t"] = 0.0
		if k["moi"]:
			_ev["pare"] = true
		return false
	if vrille:
		k["vrille"] = 1.0
		k["repit"] = 4.0
		k["pieces"] = maxi(k["pieces"] - 3, 0)
	if k["moi"]:
		_ev["touche"] = par["nom"] if par != null and not par["moi"] else ""
	elif par != null and par["moi"]:
		_ev["bravo"] = k["nom"]
	_ev.get_or_add("boum", []).append((k["n"] as Node3D).global_position + Vector3.UP)
	return true


func _maj_objets(delta: float) -> void:
	bob += delta
	for l in [_cadeaux, _pieces]:
		for e in l:
			if e["att"] > 0.0:
				e["att"] -= delta
				if e["att"] <= 0.0:
					e["n"].visible = true
			elif absf(wrapf(e["d"] - dist, -length / 2.0, length / 2.0)) < 160.0:
				e["n"].basis = e["b"] * Basis(Vector3.UP, bob * 2.5 + e["d"])
	for e in _pieges.duplicate():
		e["vie"] -= delta
		var fini: bool = e["vie"] <= 0.0
		for k in karts:
			if not fini and not (k == e["de"] and e["vie"] > 43.5) and absf(wrapf(k["d"] - e["d"], -length / 2.0, length / 2.0)) < 1.9 and absf(k["x"] - e["x"]) < 1.9 and k["h"] < 0.8:
				_toucher(k, e["de"])
				fini = true
		if fini:
			e["n"].queue_free()
			_pieges.erase(e)
	for e in _tirs.duplicate():
		e["vie"] -= delta
		var cible = e["cible"]
		if e["type"] == "abeille":
			e["d"] += 74.0 * delta
			if cible != null:
				e["x"] = move_toward(e["x"], cible["x"], 16.0 * delta)
		else:
			e["d"] += 80.0 * delta
			e["vx"] -= courbe(e["d"]) * 80.0 * 80.0 * delta * 0.6
			e["x"] += e["vx"] * delta
			if absf(e["x"]) > MUR:
				e["x"] = signf(e["x"]) * MUR
				e["vx"] = -signf(e["x"]) * minf(absf(e["vx"]) * 0.8, 40.0)
		e["n"].transform = _sur(e["d"], e["x"], 1.0 + absf(sin(bob * 9.0)) * 0.5)
		var fini: bool = e["vie"] <= 0.0
		for k in karts:
			if fini or (k == e["de"] and (e["type"] == "abeille" or e["vie"] > 6.0)) or (e["type"] == "abeille" and cible != null and k != cible):
				continue
			if absf(wrapf(k["d"] - e["d"], -length / 2.0, length / 2.0)) < 2.2 and absf(k["x"] - e["x"]) < 2.0 and k["h"] < 2.5:
				_toucher(k, e["de"])
				fini = true
		if fini:
			e["n"].queue_free()
			_tirs.erase(e)


# ------------------------------------------------------------------ rivaux
func _ia(k: Dictionary, delta: float) -> void:
	k["tick"] += delta
	var v: float = k["v"]
	var k1 := courbe(k["d"] + v * 0.35)
	var k2 := courbe(k["d"] + v * 0.9)
	# La corde du virage à venir, sa ligne préférée en ligne droite.
	var but: float = clampf(k2 * 240.0, -5.5, 5.5) + k["ligne"] * (1.0 - minf(absf(k2) * 40.0, 0.8)) + sin(k["tick"] * 0.5) * 0.8
	for e in _pieges:
		var a := wrapf(e["d"] - k["d"], -length / 2.0, length / 2.0)
		if a > 0.0 and a < 28.0 and absf(e["x"] - k["x"]) < 3.0:
			but = e["x"] + (4.5 if k["x"] >= e["x"] else -4.5)
	if k["obj"] == "":
		for e in _cadeaux:
			var a := wrapf(e["d"] - k["d"], -length / 2.0, length / 2.0)
			if a > 4.0 and a < 40.0 and e["att"] <= 0.0 and absf(e["x"] - but) < 2.2:
				but = e["x"]
	but = clampf(but, -7.5, 7.5)
	var cap := clampf((but - k["x"]) / 15.0, -0.5, 0.5)
	var man: float = PILOTES[k["p"]]["man"]
	var voulu: float = k1 * v + (cap - k["cap"]) * 3.2
	var der: bool = k["der"] != 0.0
	if der:
		# En dérapage : on le tient tant que le virage dure, puis on relâche le mini-turbo.
		var s: float = k["der"]
		var b := clampf((voulu * s / man - 1.3) / 0.95, -1.0, 1.0) * s
		_conduire(k, delta, b, k2 * s > 0.009 and voulu * s > 0.2, false)
	else:
		var lance: bool = absf(k1) > 0.013 and absf(k2) > 0.012 and signf(k1) == signf(k2) and k["niv"] > 0.93
		_conduire(k, delta, signf(k1) if lance else clampf(voulu / (VOLANT * man), -1.0, 1.0), lance, absf(voulu) > 2.1)
	if k["obj"] != "":
		k["obj_t"] -= delta
		if k["obj_t"] <= 0.0 and (not k["obj"] in ["fusee", "fusees"] or absf(k2) < 0.012):
			k["obj_t"] = randf_range(1.2, 2.5)
			_utiliser(k)


# ------------------------------------------------------------------ déroulement
## braq : volant ; derape, frein : boutons ; objet : vient d'appuyer.
func avancer(delta: float, braq: float, derape: bool, frein: bool, objet: bool) -> Dictionary:
	_ev = {}
	if phase == "countdown":
		countdown -= delta
		var c := int(ceilf(countdown - 0.6))
		if c != _last_count and c >= 0 and c <= 3:
			_last_count = c
			_ev["count"] = c
		# Départ canon : appuyer sur le bouton de dérapage pile sur le « 1 ».
		if derape and not moi["appui"] and countdown < 2.6:
			moi["force"] = countdown
		moi["appui"] = derape
		if countdown <= 0.6:
			phase = "race"
			_ev["go"] = true
			if moi["force"] > 0.65 and moi["force"] < 1.5 and moi["force"] != 1.0:
				moi["elan"] = 1.2
				_ev["canon"] = true
		_maj_objets(delta)
		_afficher(delta)
		return _ev
	time += delta
	for k in karts:
		# Rattrapage discret : le peloton reste groupé autour du joueur.
		if k["moi"] and not auto and phase == "race":
			if k["obj"] != "":
				var av: float = k["obj_t"]
				k["obj_t"] -= delta
				if av > 0.0 and k["obj_t"] <= 0.0:
					_ev["obtenu"] = true
				if objet and k["obj_t"] <= 0.0:
					_utiliser(k)
			if derape and not k["appui"] and k["h"] > 0.4 and k["figure"] <= 0.0 and k["der"] == 0.0:
				k["figure"] = 2.0
			k["appui"] = derape
			_conduire(k, delta, braq, derape, frein)
		else:
			var niv: float = k["niv"]
			if not k["moi"]:
				k["niv"] = niv * clampf(1.0 + (moi["d"] - k["d"]) / 1900.0, 0.92, 1.05)
			_ia(k, delta)
			k["niv"] = niv
	_bousculer()
	_maj_objets(delta)
	_classer()
	for k in karts:
		if k["fin"] <= 0.0 and k["d"] >= TOURS * length:
			_arrives += 1
			k["fin"] = time
			k["place"] = _arrives
			if k["moi"]:
				phase = "finished"
				finish_time = time
				place = _arrives
				_ev["fin"] = _arrives
	var tour := clampi(int(floorf(moi["d"] / length)) + 1, 1, TOURS)
	if tour > lap_times.size() + 1 and phase == "race":
		lap_times.append(time - lap_start)
		best_lap = lap_times.min()
		lap_start = time
		_ev["tour"] = tour
	elif phase == "finished" and lap_times.size() < TOURS:
		lap_times.append(time - lap_start)
		best_lap = lap_times.min()
	dist = moi["d"]
	speed = moi["v"]
	_afficher(delta)
	return _ev


func _classer() -> void:
	var en_piste := karts.filter(func(k): return k["fin"] <= 0.0)
	en_piste.sort_custom(func(a, b): return a["d"] > b["d"])
	for i in en_piste.size():
		en_piste[i]["place"] = _arrives + i + 1


func _bousculer() -> void:
	for i in karts.size():
		var a: Dictionary = karts[i]
		for j in range(i + 1, karts.size()):
			var b: Dictionary = karts[j]
			var dd: float = wrapf(b["d"] - a["d"], -length / 2.0, length / 2.0)
			var dx: float = b["x"] - a["x"]
			if absf(dd) < 2.7 and absf(dx) < 1.9 and absf(a["h"] - b["h"]) < 1.4:
				if a["com"] > 0.0 or b["com"] > 0.0:
					_toucher(b if a["com"] > 0.0 else a, a if a["com"] > 0.0 else b)
					continue
				var s := signf(dx) if absf(dx) > 0.05 else 1.0
				var e := (1.9 - absf(dx)) * 0.5
				a["x"] -= s * e
				b["x"] += s * e
				if absf(dx) < 1.0:
					var av: Dictionary = a if dd < 0.0 else b
					var ar: Dictionary = b if dd < 0.0 else a
					if ar["v"] > av["v"]:
						var m: float = (av["v"] + ar["v"]) * 0.5
						ar["v"] = m * 0.97
						av["v"] = m * 1.03
				if a["moi"] or b["moi"]:
					_ev["choc"] = true


func _afficher(delta: float) -> void:
	for k in karts:
		var n: Node3D = k["n"]
		var t := _sur(k["d"], k["x"], maxf(k["h"], 0.0))
		k["vis"] = lerpf(k["vis"], k["der"] * 0.42 + k["braq"] * 0.08, clampf(delta * 8.0, 0.0, 1.0))
		var toupie: float = k["vrille"] * TAU * 1.7 if k["vrille"] > 0.0 else 0.0
		var salto: float = (2.0 - k["figure"]) * TAU * 1.5 if k["figure"] > 1.33 else 0.0
		var b := t.basis * Basis(Vector3.UP, -k["cap"] - k["vis"] + toupie + salto)
		n.transform = Transform3D(b, t.origin)
		var m: Dictionary = k["m"]
		var tr := sin(bob * 40.0 + k["tick"]) * 0.012 * float(k["v"] > 1.0)
		m["corps"].position.y = tr
		m["corps"].rotation.z = -k["braq"] * 0.05 * clampf(k["v"] / 30.0, 0.0, 1.0)
		m["pilote"].rotation.z = -k["braq"] * 0.2
		m["pilote"].rotation.y = -k["braq"] * 0.25
		for i in 4:
			var r: Node3D = m["roues"][i]
			r.basis = Basis(Vector3.UP, -k["braq"] * 0.4 if i < 2 else 0.0) * Basis(Vector3.RIGHT, -k["d"] / 0.33)
		k["bulle"].visible = (k["bul_t"] > 0.0 or k["com"] > 0.0) and not (k["moi"] and dedans)
		var f: CPUParticles3D = k["fum"]
		var pa := palier(k)
		var herbe: bool = absf(k["x"]) > ROUTE and k["v"] > 8.0
		f.emitting = (k["der"] != 0.0 or k["elan"] > 0.0 or herbe) and k["h"] < 0.4
		f.color = Color(1.0, 0.8, 0.25) if k["elan"] > 0.0 else (def["sol"][1] if herbe else (ETINCELLES[pa - 1] if pa > 0 else Color(0.9, 0.9, 0.95)))


func classement() -> Array:
	var r := karts.duplicate()
	r.sort_custom(func(a, b): return a["place"] < b["place"])
	return r


func rank() -> int:
	return moi["place"]


func lap() -> int:
	return clampi(int(floorf(moi["d"] / length)) + 1, 1, TOURS)


# ------------------------------------------------------------------ podium
## Fin du Grand Prix : les trois premiers sur un podium, à côté de la ligne de départ.
func podium(ordre: Array) -> Transform3D:
	phase = "podium"
	var t := _sur(30.0, 0.0, 0.0)
	var or_ := [Color("FFC93C"), Color("D5DBE8"), Color("D98E52")]
	for i in karts.size():
		karts[i]["n"].visible = false
	for i in 3:
		var x: float = [0.0, -3.6, 3.6][i]
		var h: float = [2.6, 1.8, 1.1][i]
		Jouet.pose(self, Jouet.forme([["cyl", Vector3(x, h / 2.0, 0), Vector3(3.5, h, 3.5), or_[i]], ["cyl", Vector3(x, h, 0), Vector3(3.7, 0.2, 3.7), Color.WHITE]])).transform = t
		for k in karts:
			if k["p"] == ordre[i]:
				k["n"].visible = true
				k["n"].transform = Transform3D(t.basis * Basis(Vector3.UP, PI * 0.85), t.origin + t.basis * Vector3(x, h + 0.1, 0))
				k["fum"].emitting = false
	return t
