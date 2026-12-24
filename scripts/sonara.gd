class_name Sonara
extends Race
## SONARA, LE MONDE-MUSIQUE : tout est noir, seul le son se voit. La route se dessine devant le vaisseau
## (elle n'est pas en boucle) et change de forme : ruban, tunnel, canyon, cylindre, gouffre.
## Trois façons d'y jouer :
##  - PULSATION : les notes sont la vraie mélodie du morceau ; on les attrape, on frappe les gongs en rythme.
##  - CARREFOURS : à chaque embranchement, deux portes ; le chemin choisi décide de la suite et de l'arrivée.
##  - FUITE : le Silence avale la route derrière ; on tient le plus longtemps possible.
## Hérite de Race pour la caméra, la VR, la pause et le pilotage ; le contenu est entièrement à part.

const MODES := [
	{"id": "son_souffle", "mode": "pulsation", "name": "PULSATION : PREMIER SOUFFLE", "stars": 1, "track": "sonara_1", "bpm": 120.0, "bars": 48,
		"desc": "Attrape les notes de la mélodie et frappe les gongs dorés pile au bon moment (gâchette / Espace / A). Évite les distorsions rouges.",
		"formes": ["ruban", "tunnel", "canyon", "ruban", "cylindre", "gouffre"], "seed": 5},
	{"id": "son_orage", "mode": "pulsation", "name": "PULSATION : ORAGE MAGNÉTIQUE", "stars": 3, "track": "sonara_2", "bpm": 150.0, "bars": 56,
		"desc": "Plus rapide, plus de distorsions, et la route se tord dans tous les sens.",
		"formes": ["tunnel", "ruban", "cylindre", "canyon", "gouffre", "tunnel", "cylindre"], "seed": 17},
	{"id": "son_coeur", "mode": "pulsation", "name": "PULSATION : CŒUR BATTANT", "stars": 5, "track": "sonara_3", "bpm": 174.0, "bars": 64,
		"desc": "Le morceau le plus fou de Sonara : 174 battements par minute. Respire un grand coup.",
		"formes": ["gouffre", "cylindre", "tunnel", "canyon", "ruban", "gouffre", "cylindre", "tunnel"], "seed": 29},
	{"id": "son_carrefours", "mode": "carrefours", "name": "CARREFOURS : 64 VOYAGES", "stars": 2, "track": "sonara_1", "bpm": 120.0,
		"desc": "Six embranchements, deux portes à chaque fois : la route calme ou la route risquée, qui rapporte plus. Trois arrivées différentes t'attendent.", "seed": 0},
	{"id": "son_fuite", "mode": "fuite", "name": "FUITE : LE SILENCE", "stars": 4, "track": "sonara_3", "bpm": 174.0,
		"desc": "Le Silence avale la route derrière toi, de plus en plus vite. Chaque note te donne de l'élan. Jusqu'où iras-tu ?", "seed": 0},
]
const FORMES := {
	"ruban": [Color(0.1, 0.85, 1.0), Color(0.65, 0.3, 1.0)],
	"tunnel": [Color(1.0, 0.25, 0.7), Color(1.0, 0.6, 0.2)],
	"canyon": [Color(0.2, 1.0, 0.5), Color(0.1, 0.7, 1.0)],
	"cylindre": [Color(1.0, 0.75, 0.25), Color(1.0, 0.3, 0.6)],
	"gouffre": [Color(0.35, 0.5, 1.0), Color(0.85, 0.9, 1.0)],
}
const NOMS := {"ruban": "RUBAN", "tunnel": "TUNNEL", "canyon": "CANYON", "cylindre": "CYLINDRE", "gouffre": "GOUFFRE"}
const DESTINATIONS := [
	["LE PORT TRANQUILLE", "Une arrivée en douceur. D'autres portes mènent plus loin..."],
	["LA GRANDE SCÈNE", "Tout Sonara t'applaudit. Il reste un lieu plus secret."],
	["LE CŒUR DU SON", "Le lieu le plus secret de Sonara : tu as osé presque toutes les routes risquées !"],
]
## Longueur d'un temps de musique sur la route, et d'un morceau de route.
const TEMPS_M := 72.0
const BLOC := 144.0
const VUE := 1000.0
const PAS := 6.0
const NOTE_C := Color(0.35, 1.0, 0.9)
const GONG_C := Color(1.0, 0.78, 0.25)
const DANGER_C := Color(1.0, 0.13, 0.1)
const CARREFOURS_N := 6
const ROUTE_M := 2592.0
const DEGATS := [0.6, 1.0, 1.4]

var mode := "pulsation"
var confort := false
## Au doigt et en pilotage automatique, les gongs se frappent tout seuls.
var gong_auto := false
var score := 0
var combo := 0
var combo_max := 0
var energie := 70.0
var touchees := 0
var total := 0
var reussi := false
var choix := 0
var route := 0
var mult := 1
var ecart := 300.0
var destination := 0
var chant := 0.0

var _rng := RandomNumberGenerator.new()
var _base := 0
var _p := Vector3.ZERO
var _b := Basis()
var _fig := {}
var _fig_i := 0
## Tronçons de route : {d0, d1, forme}. Le dernier se prolonge à la demande.
var _troncons: Array = []
var _blocs: Array = []
var _bloc_d := -288.0
var _butoir := INF
var _gen_d := 0.0
var _portes: Array = []
var _mat_forme := {}
var _anim: Array[ShaderMaterial] = []
var _mat_obj := {}
var _appui := false
var _appui_t := 9.0
var _appui_cool := 0.0
var _partition: Array = []
var _fin_d := INF
var _msg_silence := false
static var _mesh := {}


func preparer(p_index: int, p_diff: int, p_confort: bool) -> void:
	index = p_index
	diff = p_diff
	confort = p_confort
	def = MODES[index]
	mode = def["mode"]
	style = "sonara"
	length = 1.0e9
	lap_len = length
	if def["seed"] == 0:
		_rng.randomize()
	else:
		_rng.seed = def["seed"]
	_step = STEP
	_base = -int(400.0 / STEP)
	_p = Vector3(0, 0, 400.0)
	match mode:
		"pulsation":
			var d := 0.0
			for f in def["formes"]:
				_troncons.append({"d0": d, "d1": d + 32.0 * TEMPS_M, "forme": f})
				d += 32.0 * TEMPS_M
			_troncons[-1]["d1"] = INF
			_fin_d = float(def["bars"]) * 4.0 * TEMPS_M
			_ecrire_partition()
		"carrefours":
			_troncons.append({"d0": 0.0, "d1": INF, "forme": "ruban"})
			_ouvrir_route(0.0, 1440.0)
		"fuite":
			_troncons.append({"d0": 0.0, "d1": 2016.0, "forme": "ruban"})
			energie = 100.0
	offset = Vector2.ZERO
	dist = 0.0
	speed = vitesse()
	countdown = 3.6
	_construire(VUE, 99)
	_chauffer()


## Montre une fois, minuscules, les objets qui n'apparaîtront que plus tard : aucun à-coup à leur arrivée.
func _chauffer() -> void:
	_chauffe = Node3D.new()
	add_child(_chauffe)
	var t := frame(25.0)
	_chauffe.transform = Transform3D(t.basis * 0.002, t.origin)
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/sonara_portail.gdshader")
	_pose(_chauffe, QuadMesh.new(), m)
	_pose(_chauffe, _boule(), mat_objet("danger", DANGER_C, 0.12, 1.2, 1.1))
	_barres(_chauffe, 0.0, t.origin, "ruban")
	var l := Label3D.new()
	l.text = "TUNNEL GOUFFRE CANYON CYLINDRE RUBAN RISQUÉE CALME x123"
	l.font_size = 96
	l.outline_size = 24
	_chauffe.add_child(l)


var _chauffe: Node3D


# ------------------------------------------------------------------ tracé de la route
func forme_a(d: float) -> String:
	for i in range(_troncons.size() - 1, -1, -1):
		if d >= _troncons[i]["d0"]:
			return _troncons[i]["forme"]
	return _troncons[0]["forme"]


func _troncon(d: float) -> Dictionary:
	for i in range(_troncons.size() - 1, -1, -1):
		if d >= _troncons[i]["d0"]:
			return _troncons[i]
	return _troncons[0]


## Prochaine figure : angles totaux (radians) sur une longueur ; glisse = décalage de côté.
func _figure(d: float) -> Dictionary:
	if d < 200.0:
		return {"l": 200.0, "y": 0.0, "p": 0.0, "r": 0.0, "g": 0.0}
	var s := -1.0 if _rng.randf() < 0.5 else 1.0
	var f := forme_a(d)
	var fou := clampf(0.25 + float(def["stars"]) * 0.13 + (d / 60000.0 if mode == "fuite" else 0.0), 0.0, 0.9)
	var large := f == "ruban" or f == "canyon"
	var tirage := _rng.randf()
	if tirage < fou and not confort:
		match _rng.randi() % (2 if large else 4):
			0: return {"l": 620.0, "y": 0.0, "p": 0.0, "r": s * TAU, "g": 0.0}
			1: return {"l": 760.0, "y": s * 1.3, "p": 0.0, "r": -s * 0.9, "g": 0.0, "retour": true}
			2: return {"l": 1300.0, "y": 0.0, "p": TAU, "r": 0.0, "g": s * 90.0}
			3: return {"l": 900.0, "y": s * 1.6, "p": 0.0, "r": s * TAU, "g": 0.0}
	match _rng.randi() % 3:
		0: return {"l": 560.0, "y": s * _rng.randf_range(0.4, 0.9), "p": 0.0, "r": 0.0, "g": 0.0}
		1: return {"l": 640.0, "y": 0.0, "p": s * (0.35 if confort else 0.6), "r": 0.0, "g": 0.0, "retour": true}
	return {"l": 300.0, "y": s * 0.15, "p": 0.0, "r": 0.0, "g": 0.0}


func _prolonger(d_max: float) -> void:
	while (_base + _pos.size()) * STEP < d_max + 4.0:
		var d := (_base + _pos.size()) * STEP
		if _fig.is_empty() or _fig_i >= int(_fig["l"] / STEP):
			_fig = _figure(d)
			_fig_i = 0
		var n := int(_fig["l"] / STEP)
		var t := (_fig_i + 0.5) / n
		var w := (1.0 - cos(TAU * t)) / n
		# « retour » : la figure part puis revient (bosse, virage penché).
		var va := sin(TAU * t) * PI / n if _fig.has("retour") else w
		_pos.append(_p)
		_fwd.append(-_b.z)
		_up.append(_b.y)
		_b = _b * Basis(Vector3.UP, _fig["y"] * w) * Basis(Vector3.RIGHT, _fig["p"] * va) * Basis(Vector3.BACK, _fig["r"] * va)
		if confort:
			# Confort : l'horizon reste droit.
			var x := (-_b.z).cross(Vector3.UP).normalized()
			_b = _b.slerp(Basis(x, _b.z.cross(x), _b.z), 0.01)
		_b = _b.orthonormalized()
		_p += -_b.z * STEP + _b.x * (_fig["g"] * w)
		_fig_i += 1


func frame(d: float) -> Transform3D:
	var x := d / STEP - _base
	if x < 0.0:
		x = 0.0
	if x > _pos.size() - 2.0:
		_prolonger(d + 200.0)
	var i := int(x)
	var t := x - i
	var f := _fwd[i].lerp(_fwd[i + 1], t).normalized()
	var u := _up[i].lerp(_up[i + 1], t)
	u = (u - f * u.dot(f)).normalized()
	return Transform3D(Basis(u.cross(-f), u, -f), _pos[i].lerp(_pos[i + 1], t))


## Oublie la route passée et ramène tout près de l'origine : pas de tremblement même après une très longue fuite.
func _ranger() -> void:
	var k := int(dist / STEP) - 200 - _base
	if k > 300:
		_pos = _pos.slice(k)
		_fwd = _fwd.slice(k)
		_up = _up.slice(k)
		_base += k
	var o := frame(dist).origin
	if o.length() > 3000.0:
		for i in _pos.size():
			_pos[i] -= o
		_p -= o
		for c in get_children():
			if c is Node3D:
				c.position -= o
	while _troncons.size() > 1 and _troncons[1]["d0"] < dist - 500.0:
		_troncons.pop_front()
	while not _blocs.is_empty() and _blocs[0]["d"] + BLOC < dist - 60.0:
		_blocs.pop_front()["n"].queue_free()


func clamp_offset(o: Vector2) -> Array:
	var tr := _troncon(dist)
	var c := o
	match tr["forme"]:
		"tunnel": c = o.limit_length(9.5)
		"gouffre": c = o.limit_length(11.0)
		"canyon": c = Vector2(clampf(o.x, -9.0, 9.0), clampf(o.y, -5.6, 7.0))
		"cylindre":
			# Le cylindre s'élargit à l'entrée : il pousse doucement vers l'extérieur.
			var r0 := 10.5 * _cone(tr, dist)
			c = o.limit_length(16.0)
			if c.length() < r0:
				c = (c.normalized() if c.length() > 0.1 else Vector2.UP * -1.0) * r0
		_: c = Vector2(clampf(o.x, -12.0, 12.0), clampf(o.y, -4.8, 6.0))
	return [c, c.distance_to(o) > 0.001 and tr["forme"] != "cylindre"]


static func _cone(tr: Dictionary, d: float) -> float:
	return smoothstep(0.0, 144.0, d - tr["d0"]) * (1.0 - smoothstep(tr["d1"] - 144.0, tr["d1"], d) if tr["d1"] < 1.0e8 else 1.0)


## Une place de vol dans la forme donnée ; u de -1 (grave) à 1 (aigu), v = variation.
func _place(tr: Dictionary, d: float, u: float, v: float) -> Vector2:
	match tr["forme"]:
		"tunnel": return Vector2(sin(u * 2.2), -cos(u * 2.2)) * 7.0
		"gouffre": return Vector2(u * 8.0, sin(v) * 5.0).limit_length(9.0)
		"canyon": return Vector2(u * 6.5, -1.0 + sin(v) * 4.0)
		"cylindre": return Vector2(sin(u * 2.0), cos(u * 2.0)) * 12.5 * maxf(_cone(tr, d), 0.15)
	return Vector2(u * 9.5, -1.0 + sin(v) * 2.6)


# ------------------------------------------------------------------ construction, bloc par bloc
func _construire(devant: float, combien: int) -> void:
	var lim := minf(dist + devant, _butoir)
	while combien > 0 and _bloc_d < lim:
		_prolonger(_bloc_d + BLOC + 20.0)
		_bloc(_bloc_d)
		_bloc_d += BLOC
		combien -= 1
	if mode == "fuite":
		while _gen_d < dist + devant:
			_semer_fuite()


func _mat_de(nom: String, forme: String) -> ShaderMaterial:
	var cle := nom + forme
	if not _mat_forme.has(cle):
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/sonara_%s.gdshader" % nom)
		m.set_shader_parameter("teinte_a", FORMES[forme][0])
		m.set_shader_parameter("teinte_b", FORMES[forme][1])
		_mat_forme[cle] = m
		_anim.append(m)
	return _mat_forme[cle]


func mat_objet(nom: String, c: Color, fond: float, force: float, hachures := 0.0) -> ShaderMaterial:
	if not _mat_obj.has(nom):
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/sonara_objet.gdshader")
		m.set_shader_parameter("teinte", c)
		m.set_shader_parameter("fond", fond)
		m.set_shader_parameter("force", force)
		m.set_shader_parameter("hachures", hachures)
		_mat_obj[nom] = m
		_anim.append(m)
	return _mat_obj[nom]


## Profils : listes de [point, normale, x en mètres, relief 0/1, hauteur du relief].
static func _profils(forme: String) -> Array:
	var r := []
	match forme:
		"tunnel":
			var a := []
			for k in 33:
				var t := TAU * k / 32.0
				var n := Vector2(-cos(t), -sin(t))
				a.append([n * -12.5, n, k * 78.0 / 32.0, 0.0, 0.0])
			r.append(a)
		"cylindre":
			var a := []
			for k in 25:
				var t := TAU * k / 24.0
				var n := Vector2(cos(t), sin(t))
				a.append([n * 8.5, n, k * 52.0 / 24.0, 0.0, 0.0])
			r.append(a)
		"canyon":
			r.append([[Vector2(-12, -7), Vector2.UP * -1.0, -13.0, 0.0, 0.0], [Vector2(12, -7), Vector2.UP * -1.0, 13.0, 0.0, 0.0]])
			for s in [-1.0, 1.0]:
				var a := []
				for k in 15:
					var h := k / 14.0
					a.append([Vector2(s * (12.0 + h * 9.0), -7.0 + h * 46.0), Vector2(s, 0.0), h * 46.0, 1.0 if k > 0 else 0.0, 0.14 * h])
				r.append(a)
		"ruban":
			r.append([[Vector2(-13, -6), Vector2.UP * -1.0, -13.0, 0.0, 0.0], [Vector2(13, -6), Vector2.UP * -1.0, 13.0, 0.0, 0.0]])
			for s in [-1.0, 1.0]:
				var a := []
				for k in 27:
					var x := 15.0 + k * 6.0
					a.append([Vector2(s * x, -7.0), Vector2.UP * -1.0, s * x, 1.0, 0.36 * smoothstep(12.0, 70.0, x)])
				r.append(a)
	return r


func _bloc(d0: float) -> void:
	var tr := _troncon(maxf(d0, 0.0))
	var forme: String = tr["forme"]
	var org := frame(d0)
	var n := Node3D.new()
	n.position = org.origin
	add_child(n)
	_blocs.append({"d": d0, "n": n})
	var profils := _profils(forme)
	if not profils.is_empty():
		var vs := PackedVector3Array()
		var ns := PackedVector3Array()
		var uv := PackedVector2Array()
		var co := PackedColorArray()
		var ix := PackedInt32Array()
		var rangs := int(BLOC / PAS) + 1
		var reperes: Array[Transform3D] = []
		for r in rangs:
			reperes.append(frame(d0 + r * PAS))
		for pr in profils:
			var w: int = pr.size()
			var i0 := vs.size()
			for r in rangs:
				var t := reperes[r]
				var d := d0 + r * PAS
				var k := maxf(_cone(tr, d), 0.02) if forme == "cylindre" else 1.0
				for e in pr:
					var p: Vector2 = e[0] * k
					var m: Vector2 = e[1]
					vs.append(t.origin - org.origin + t.basis.x * p.x + t.basis.y * p.y)
					ns.append(t.basis.x * m.x + t.basis.y * m.y)
					uv.append(Vector2(e[2], fposmod(d, 72000.0) if r < rangs - 1 else fposmod(d0, 72000.0) + BLOC))
					co.append(Color(e[3], e[4], 0))
			for r in rangs - 1:
				for q in w - 1:
					var a := i0 + r * w + q
					ix.append_array([a, a + 1, a + w, a + 1, a + w + 1, a + w])
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = vs
		arr[Mesh.ARRAY_NORMAL] = ns
		arr[Mesh.ARRAY_TEX_UV] = uv
		arr[Mesh.ARRAY_COLOR] = co
		arr[Mesh.ARRAY_INDEX] = ix
		var am := ArrayMesh.new()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		_pose(n, am, _mat_de("trace", forme)).extra_cull_margin = 40.0
	if forme == "gouffre" or forme == "cylindre":
		# Anneaux d'écho autour du vide.
		for k in 2:
			var t := frame(d0 + 36.0 + k * 72.0)
			var a := _pose(n, _tore(26.0 if k == 0 else 34.0, 0.22), mat_objet("echo" + forme, FORMES[forme][k], 0.6, 0.6))
			a.transform = Transform3D(t.basis * Basis(Vector3.RIGHT, PI / 2.0), t.origin - org.origin)
	if forme != "tunnel" and forme != "canyon" and (d0 >= 0.0):
		_barres(n, d0, org.origin, forme)


func _barres(n: Node3D, d0: float, o: Vector3, forme: String) -> void:
	if not _mesh.has("barre"):
		var b := BoxMesh.new()
		b.size = Vector3(1, 1, 1)
		var st := SurfaceTool.new()
		st.append_from(b, 0, Transform3D(Basis(), Vector3(0, 0.5, 0)))
		_mesh["barre"] = st.commit()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _mesh["barre"]
	mm.instance_count = 16
	for i in 16:
		var s := -1.0 if i % 2 == 0 else 1.0
		var t := frame(d0 + (i >> 1) * 18.0)
		var haut := 9.0 if forme == "ruban" else 22.0
		var pied := Vector2(s * 15.0, -6.0) if forme == "ruban" else Vector2(s * 42.0, -11.0)
		mm.set_instance_transform(i, Transform3D(t.basis * Basis.from_scale(Vector3(1.6, haut, 1.6)), t.origin - o + t.basis * Vector3(pied.x, pied.y, 0)))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = _mat_de("barres", forme)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(mi)


func _pose(parent: Node3D, mesh: Mesh, m: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


static func _tore(r: float, e: float) -> TorusMesh:
	var cle := "tore_%s_%s" % [r, e]
	if not _mesh.has(cle):
		var t := TorusMesh.new()
		t.inner_radius = r - e
		t.outer_radius = r + e
		t.rings = 40
		t.ring_segments = 6
		_mesh[cle] = t
	return _mesh[cle]


static func _boule() -> SphereMesh:
	if not _mesh.has("boule"):
		var s := SphereMesh.new()
		s.radius = 1.0
		s.height = 2.0
		s.radial_segments = 14
		s.rings = 7
		_mesh["boule"] = s
	return _mesh["boule"]


# ------------------------------------------------------------------ notes, gongs et distorsions
## Les objets sont décidés d'avance (liste triée) et n'apparaissent qu'à portée de vue.
func _objet(d: float, type: String, p: Vector2, taille := 1.0) -> void:
	items.append({"d": d, "type": type, "pos": p, "r": taille, "node": null})
	if type == "note" or type == "gong":
		total += 1


func _montrer() -> void:
	for it in items:
		if it["d"] > dist + VUE - 60.0:
			break
		if it["node"] != null:
			continue
		var n := Node3D.new()
		var t := frame(it["d"])
		var p: Vector2 = it["pos"]
		n.transform = Transform3D(t.basis, t.origin + t.basis * Vector3(p.x, p.y, 0))
		add_child(n)
		it["node"] = n
		match it["type"]:
			"note":
				_pose(n, _boule(), mat_objet("note", NOTE_C, 0.35, 1.6)).scale = Vector3.ONE * 0.75
				_pose(n, _tore(1.9, 0.12), mat_objet("note", NOTE_C, 0.35, 1.6)).rotation.x = PI / 2.0
			"gong":
				for r in [8.0, 6.6]:
					_pose(n, _tore(r, 0.28), mat_objet("gong", GONG_C, 0.8, 1.4)).rotation.x = PI / 2.0
			"danger":
				var b := BoxMesh.new()
				b.size = Vector3(it["r"] * 2.0, it["r"] * 2.0, 1.6)
				_pose(n, b, mat_objet("danger", DANGER_C, 0.12, 1.2, 1.1))


## La vraie mélodie du morceau devient la route de notes : la hauteur de la note donne la place.
func _ecrire_partition() -> void:
	var notes: Array = Partitions.CHANTS[def["track"]]
	var boucle: float = Partitions.TEMPS
	var fin := float(def["bars"]) * 4.0
	var bas := 999.0
	var haut := -999.0
	for e in notes:
		bas = minf(bas, e[1])
		haut = maxf(haut, e[1])
	var s_temps: float = 60.0 / def["bpm"]
	var prev := Vector2.ZERO
	var prev_b := -8.0
	var prev_f := ""
	var serie := 0
	var tour := 0
	while tour * boucle < fin:
		for e in notes:
			var b: float = e[0] + tour * boucle
			if b < 4.0 or b > fin - 6.0:
				continue
			var d := b * TEMPS_M
			var tr := _troncon(d)
			# Un gong ouvre chaque groupe de quatre mesures.
			if fmod(b, 16.0) == 0.0:
				_objet(d, "gong", Vector2.ZERO)
				_partition.append(e[1])
				serie = 0
				continue
			# Deux notes trop proches : la seconde reste dans la musique, pas sur la route.
			if (b - prev_b) * s_temps < 0.21:
				continue
			var u := (float(e[1]) - bas) / maxf(haut - bas, 1.0) * 2.0 - 1.0
			var p := _place(tr, d, u, b * 0.4)
			if prev_f == tr["forme"]:
				# Toujours atteignable depuis la note d'avant ; autour du cylindre, on suit l'arc.
				var max_pas := 17.0 * (b - prev_b) * s_temps
				if tr["forme"] == "cylindre" and prev.length() > 5.0:
					var a0 := prev.angle()
					var ang := clampf(wrapf(p.angle() - a0, -PI, PI), -max_pas / 13.0, max_pas / 13.0)
					p = Vector2.from_angle(a0 + ang) * p.length()
				else:
					p = prev + (p - prev).limit_length(max_pas)
			# Un peu de temps entre deux notes : une distorsion sur le chemin direct, à contourner.
			var trou := (b - prev_b) * s_temps
			if trou >= 0.5 and trou < 1.5 and prev_f == tr["forme"] and _rng.randf() < 0.12 + 0.1 * def["stars"]:
				var mi := (prev + p) * 0.5
				if tr["forme"] == "cylindre":
					mi = Vector2.from_angle(lerp_angle(prev.angle(), p.angle(), 0.5)) * 12.5
				_objet((b + prev_b) * 0.5 * TEMPS_M, "danger", mi, 1.5)
			_objet(d, "note", p)
			_partition.append(e[1])
			serie += 1
			# Distorsion à côté de la note, jamais dessus : elle oblige à être précis.
			if serie % maxi(6 - int(def["stars"]), 2) == 0 and _cone(tr, d) > 0.99 or (serie % maxi(6 - int(def["stars"]), 2) == 0 and tr["forme"] != "cylindre"):
				var q := -p if p.length() > 4.5 else p + Vector2(8.0 if p.x < 0.0 else -8.0, 0)
				if tr["forme"] == "cylindre":
					q = p.rotated(1.15 if _rng.randf() < 0.5 else -1.15)
				if q.distance_to(p) > 6.5:
					_objet(d, "danger", q, 2.4)
			prev = p
			prev_b = b
			prev_f = tr["forme"]
		tour += 1


## Une guirlande de notes et ses distorsions sur une portion de route (CARREFOURS et FUITE).
func _semer(d0: float, d1: float, danger: float) -> void:
	var d := d0
	var u := _rng.randf_range(-0.5, 0.5)
	while d < d1:
		var but := clampf(u + _rng.randf_range(-0.9, 0.9), -0.95, 0.95)
		var n := _rng.randi_range(4, 7)
		var ph := _rng.randf() * TAU
		for k in n:
			var dk := d + k * 48.0
			if dk > d1:
				return
			var tr := _troncon(dk)
			_objet(dk, "note", _place(tr, dk, lerpf(u, but, float(k) / n), ph + k * 0.3))
		d += n * 48.0 + 60.0
		u = but
		if d > d1:
			return
		var tr := _troncon(d)
		var passage := _place(tr, d, u, ph + n * 0.3)
		for k in 1 + int(danger * 5.0):
			if _rng.randf() > 0.35 + danger:
				continue
			var q := _place(tr, d, _rng.randf_range(-1.0, 1.0), _rng.randf() * TAU)
			if q.distance_to(passage) > 6.0:
				_objet(d, "danger", q, 2.4)
		d += lerpf(150.0, 70.0, clampf(danger, 0.0, 1.0))


# ------------------------------------------------------------------ CARREFOURS
func _ouvrir_route(d0: float, longueur: float) -> void:
	var fin := d0 + longueur
	_troncons[-1]["d1"] = fin
	_semer(d0 + 300.0, fin - 420.0, 0.1 if route == 0 else (0.0 + mult * 0.35))
	_butoir = fin
	if route >= CARREFOURS_N:
		_fin_d = fin - 60.0
		return
	# Deux portes : une calme, une risquée, de formes différentes, à gauche ou à droite au hasard.
	var f := FORMES.keys()
	f.erase(_troncons[-1]["forme"])
	var a: String = f[_rng.randi() % f.size()]
	f.erase(a)
	var b: String = f[_rng.randi() % f.size()]
	var gauche := _rng.randf() < 0.5
	_portes = [{"forme": a, "mult": 1, "x": -7.0 if gauche else 7.0}, {"forme": b, "mult": 2 + int(route >= 3), "x": 7.0 if gauche else -7.0}]


func _montrer_portes() -> void:
	if _portes.is_empty() or _portes[0].has("node") or dist < _butoir - VUE + 60.0:
		return
	var t := frame(_butoir - 6.0)
	for p in _portes:
		var n := Node3D.new()
		n.transform = Transform3D(t.basis, t.origin + t.basis.x * p["x"])
		add_child(n)
		p["node"] = n
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/sonara_portail.gdshader")
		var c: Color = DANGER_C.lerp(GONG_C, 0.6) if p["mult"] > 1 else NOTE_C
		m.set_shader_parameter("teinte", c)
		_anim.append(m)
		p["mat"] = m
		var q := QuadMesh.new()
		q.size = Vector2(13, 13)
		_pose(n, q, m)
		var l := Label3D.new()
		l.text = "%s\n%s" % [NOMS[p["forme"]], "RISQUÉE  x%d" % p["mult"] if p["mult"] > 1 else "CALME  x1"]
		l.font_size = 96
		l.pixel_size = 0.025
		l.outline_size = 24
		l.modulate = c.lightened(0.3)
		l.position = Vector3(0, 9.5, 0.5)
		n.add_child(l)


func _franchir(ev: Dictionary) -> void:
	var p: Dictionary = _portes[0] if signf(offset.x) == signf(_portes[0]["x"]) else _portes[1]
	for q in _portes:
		if q.has("node"):
			q["node"].queue_free()
			_anim.erase(q["mat"])
	_portes = []
	route += 1
	mult = p["mult"]
	if mult > 1:
		choix += 1
	var d := _butoir
	_troncons.append({"d0": d, "d1": INF, "forme": p["forme"]})
	_ouvrir_route(d, ROUTE_M)
	_construire(420.0, 9)
	ev["porte"] = [NOMS[p["forme"]], ("Points x%d" % mult) + ("   Dernière ligne droite !" if route >= CARREFOURS_N else "   Route %d / %d" % [route, CARREFOURS_N])]


# ------------------------------------------------------------------ FUITE
func _semer_fuite() -> void:
	var f := FORMES.keys()
	var d: float = _troncons[-1]["d1"]
	f.erase(_troncons[-1]["forme"])
	if _gen_d > 0.0:
		_troncons.append({"d0": d, "d1": d + BLOC * _rng.randi_range(10, 16), "forme": f[_rng.randi() % f.size()]})
	var t: Dictionary = _troncons[-1]
	_semer(maxf(t["d0"] + 150.0, 400.0), t["d1"] - 150.0, clampf(0.15 + t["d0"] / 45000.0, 0.15, 0.95))
	# On sème un tronçon d'avance : la route construite sait toujours où elle va.
	_gen_d = t["d1"] - BLOC * 2.0


# ------------------------------------------------------------------ déroulement
func vitesse() -> float:
	return TEMPS_M * def["bpm"] / 60.0 if mode == "pulsation" else (165.0 + (minf(time * 1.1, 130.0) if mode == "fuite" else route * 8.0))


## Position de la chanson (secondes), recalée en douceur sur ce que l'on entend vraiment.
func _caler(delta: float) -> void:
	chant += delta
	if game.capture_dir != "" or phase != "race":
		return
	var lu: Vector2 = game.audio.lecture()
	if lu.y > 0.0:
		var e := wrapf(lu.x - fposmod(chant, lu.y), -lu.y * 0.5, lu.y * 0.5)
		chant += e if absf(e) > 1.0 and chant < 1.0 else clampf(e, -0.3, 0.3) * minf(delta * 3.0, 1.0)


func pouls() -> float:
	return pow(1.0 - fposmod(chant * def["bpm"] / 60.0, 1.0), 2.5)


func update(delta: float, input: Vector2, want_turbo: bool, brake: bool, invulnerable: bool, _use_item: bool = false) -> Dictionary:
	var ev := {}
	_flow += delta
	var pl := pouls() if phase != "countdown" else 0.0
	var sil := clampf(1.0 - ecart / 170.0, 0.0, 0.9) if mode == "fuite" else (clampf(1.0 - energie / 30.0, 0.0, 0.7) if mode == "pulsation" else 0.0)
	for m in _anim:
		m.set_shader_parameter("pouls", pl)
		m.set_shader_parameter("temps", _flow)
		m.set_shader_parameter("silence", sil)
	game.env.sonara_pouls(pl, _flow, sil)
	_montrer()
	_montrer_portes()
	if phase == "countdown":
		countdown -= delta
		var c := int(ceilf(countdown - 0.6))
		if c != _last_count and c >= 0:
			_last_count = c
			ev["count"] = c
		if countdown <= 0.6:
			phase = "race"
			ev["go"] = true
			_chauffe.queue_free()
			ev["musique"] = def["track"]
		return ev
	time += delta
	_caler(delta)
	_crash_cool -= delta
	var prev := dist
	_avancer(delta, want_turbo, brake, ev)
	off_vel = off_vel.lerp(input.limit_length(1.0) * 27.0, clampf(delta * 8.0, 0.0, 1.0))
	var res := clamp_offset(offset + off_vel * delta)
	offset = res[0]
	if phase == "race":
		_gongs(delta, want_turbo, ev)
		_franchis(prev, invulnerable, ev)
		if mode == "carrefours" and not _portes.is_empty() and dist >= _butoir - 6.0:
			_franchir(ev)
		if phase == "race" and dist >= _fin_d:
			_finir(true, ev)
	elif mode == "carrefours":
		# Tour d'honneur : la route continue tout droit.
		_butoir = INF
		_troncons[-1]["d1"] = INF
	_construire(VUE, 1)
	_ranger()
	return ev


func _avancer(delta: float, want_turbo: bool, brake: bool, ev: Dictionary) -> void:
	if mode == "pulsation":
		# La route est collée à la musique : la distance est le temps de la chanson.
		speed = vitesse()
		dist = maxf(dist, chant * speed)
		return
	var cible := vitesse()
	turbo_on = want_turbo and turbo > 0.0 and phase == "race"
	if turbo_on:
		cible += 90.0
		turbo = maxf(0.0, turbo - 26.0 * delta)
	elif brake and mode == "carrefours":
		cible *= 0.65
	speed = move_toward(speed, cible, 110.0 * delta)
	boost_kick = maxf(0.0, boost_kick - 45.0 * delta)
	dist += (speed + boost_kick) * delta
	if mode == "fuite" and phase == "race":
		ecart = minf(420.0, ecart + (speed + boost_kick - (vitesse() + 16.0 + diff * 6.0 + time * 0.45)) * delta)
		if ecart < 130.0 and not _msg_silence:
			_msg_silence = true
			ev["silence"] = true
		elif ecart > 200.0:
			_msg_silence = false
		if ecart <= 0.0:
			_finir(false, ev)


## Gongs : on appuie pile au passage. Un appui dans le vide bloque le suivant un moment : marteler fait rater des gongs.
func _gongs(delta: float, appui: bool, ev: Dictionary) -> void:
	_appui_t += delta
	_appui_cool -= delta
	if appui and not _appui and _appui_cool <= 0.0:
		_appui_t = 0.0
		_appui_cool = 0.28
	_appui = appui
	if mode != "pulsation":
		return
	for it in items:
		var s: float = (it["d"] - dist) / speed
		if s > 0.8:
			break
		if it["type"] != "gong" or it.has("fait"):
			continue
		var bon := (_appui_t < 0.05 and absf(s) < 0.17) or (gong_auto and s <= 0.0)
		if bon:
			it["fait"] = true
			_reussir(it, 500 if absf(s) < 0.075 else 250, ev)
			ev["gong"] = absf(s) < 0.075
	if _appui_t == 0.0 and not ev.has("gong"):
		_appui_cool = 0.6


func _reussir(it: Dictionary, pts: int, ev: Dictionary) -> void:
	touchees += 1
	combo += 1
	combo_max = maxi(combo_max, combo)
	score += pts * (1 + mini(combo / 10, 4)) * mult
	energie = minf(100.0, energie + (2.0 if mode == "pulsation" else 0.7))
	turbo = minf(100.0, turbo + (2.5 if mode == "fuite" else 6.0))
	if mode == "fuite":
		boost_kick = minf(boost_kick + 22.0, 70.0)
	if combo % 25 == 0:
		ev["serie"] = combo
	if it["node"] != null:
		it["node"].queue_free()
		it["node"] = null
	ev["note"] = _hauteur()


## Hauteur (en demi-tons) de la note à jouer : celle de la mélodie en PULSATION, une gamme ailleurs.
func _hauteur() -> float:
	if mode == "pulsation" and not _partition.is_empty():
		return float(_partition[0])
	return 69.0 + [0, 3, 5, 7, 10, 12][combo % 6]


func _rater(ev: Dictionary) -> void:
	combo = 0
	if mode == "pulsation":
		_perdre(5.0, ev)


func _perdre(x: float, ev: Dictionary) -> void:
	energie -= x * DEGATS[diff]
	if energie <= 0.0:
		energie = 0.0
		_finir(false, ev)


func _franchis(prev: float, invulnerable: bool, ev: Dictionary) -> void:
	# Un gong reste ouvert un court instant après le passage (on peut appuyer un peu tard).
	while not items.is_empty() and phase == "race":
		var it: Dictionary = items[0]
		var marge := speed * 0.17 if it["type"] == "gong" and not it.has("fait") else 0.0
		if it["d"] + marge > dist:
			# Une note cachée derrière un gong en attente doit quand même compter.
			if marge > 0.0 and items.size() > 1 and items[1]["d"] <= dist:
				items.append(it)
				items.pop_front()
				items.sort_custom(func(a, b): return a["d"] + (99.0 if a["type"] == "gong" else 0.0) < b["d"] + (99.0 if b["type"] == "gong" else 0.0))
			break
		items.pop_front()
		var p: Vector2 = it["pos"]
		match it["type"]:
			"note":
				if offset.distance_to(p) < 3.3:
					_reussir(it, 100, ev)
				else:
					_rater(ev)
			"gong":
				if not it.has("fait"):
					_rater(ev)
			"danger":
				var e := (offset - p).abs()
				if maxf(e.x, e.y) < it["r"] + 0.5 and not invulnerable and _crash_cool <= 0.0:
					ev["crash"] = true
					combo = 0
					_crash_cool = 0.8
					speed *= 0.55 if mode != "pulsation" else 1.0
					boost_kick = 0.0
					_perdre({"pulsation": 15.0, "carrefours": 22.0, "fuite": 0.0}[mode], ev)
		if it["type"] != "danger" and not _partition.is_empty():
			_partition.pop_front()
		if it["node"] != null:
			it["node"].queue_free()


func _finir(ok: bool, ev: Dictionary) -> void:
	if phase == "finished":
		return
	phase = "finished"
	reussi = ok
	finish_time = time
	for it in items:
		if it["node"] != null:
			it["node"].queue_free()
	items.clear()
	for q in _portes:
		if q.has("node"):
			q["node"].queue_free()
			_anim.erase(q["mat"])
	_portes = []
	if mode == "carrefours":
		_butoir = INF
		_troncons[-1]["d1"] = INF
		destination = 0 if choix <= 2 else (1 if choix <= 4 else 2)
	if mode == "fuite":
		score = int(dist)
	ev["fin"] = ok


func pourcent() -> int:
	return int(100.0 * touchees / maxi(total, 1))


func rang() -> String:
	var p := pourcent()
	return "S" if p >= 95 else ("A" if p >= 85 else ("B" if p >= 70 else "C"))


## Textes de fin : [titre, détail].
func bilan() -> Array:
	match mode:
		"pulsation":
			if not reussi:
				return ["LA MUSIQUE S'EST TUE", "Plus d'énergie. Attrape les notes et évite le rouge."]
			return ["RANG " + rang(), "%d %% des notes   Série de %d" % [pourcent(), combo_max]]
		"carrefours":
			if not reussi:
				return ["ROUTE COUPÉE", "Plus d'énergie après %d carrefours." % route]
			return DESTINATIONS[destination]
	return ["AVALÉ PAR LE SILENCE", "%d m parcourus en %s" % [score, Race.fmt_time(time)]]


## Ce que montre l'écran pendant la partie.
func tableau() -> Dictionary:
	var t := {"gros": "%d" % (int(dist) if mode == "fuite" else score), "sous": ("SÉRIE %d   x%d" % [combo, (1 + mini(combo / 10, 4)) * mult]) if combo > 1 else "",
		"jauge": energie, "jauge_nom": "ÉNERGIE", "l1": "", "l2": "", "l3": "", "alerte": energie < 25.0}
	match mode:
		"pulsation":
			t["l1"] = "%d %%" % int(clampf(dist / _fin_d, 0.0, 1.0) * 100.0)
			t["l2"] = "MORCEAU"
		"carrefours":
			t["l1"] = "CARREFOUR %d / %d" % [mini(route + 1, CARREFOURS_N), CARREFOURS_N] if route < CARREFOURS_N else "ARRIVÉE EN VUE"
			t["l2"] = "ROUTES RISQUÉES : %d" % choix
			t["l3"] = "TURBO %d %%" % int(turbo)
		"fuite":
			t["gros"] = "%d m" % int(dist)
			t["l1"] = "SILENCE À %d m" % int(ecart)
			t["l2"] = Race.fmt_time(time)
			t["jauge"] = turbo
			t["jauge_nom"] = "TURBO  [Espace / gâchette]"
			t["alerte"] = ecart < 130.0
	return t


func autopilot_target() -> Vector2:
	if mode == "carrefours" and not _portes.is_empty() and _butoir - dist < 260.0:
		return Vector2(_portes[route % 2]["x"], 0)
	var ecarte := Vector2.ZERO
	for it in items:
		if it["d"] <= dist:
			continue
		if it["type"] == "danger" and it["d"] - dist < 110.0:
			var v: Vector2 = offset - it["pos"]
			if v.length() < it["r"] * 1.42 + 1.4:
				ecarte = (v.normalized() if v.length() > 0.2 else Vector2.RIGHT) * 8.0
		elif it["type"] == "note":
			return it["pos"] if ecarte == Vector2.ZERO else offset + ecarte
	return Vector2(0, 12.0) if forme_a(dist) == "cylindre" else Vector2.ZERO


func rank() -> int:
	return 1
