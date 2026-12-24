class_name Race
extends Node3D
## Mode COURSE : 6 circuits de folie en boucle, 3 tours contre 5 pilotes.
## La piste est une courbe 3D fermée (loopings, vrilles, hélices, grandes chutes).
## Le vaisseau avance tout seul le long de la piste ; on se décale à gauche / droite /
## haut / bas pour éviter les obstacles, passer sur les accélérateurs et dans les anneaux turbo.
## Turbo : gâchette / Espace / A (jauge). Freiner : G / stick droit en arrière.

const TRACK_SHADER := preload("res://shaders/race_track.gdshader")
const TUBE_SHADER := preload("res://shaders/wormhole.gdshader")
const SHIP := preload("res://assets/models/player_ship.glb")
const LAPS := 3
## Échelle des tracés : les circuits sont dessinés petits puis agrandis (tours d'environ 25 à 35 s).
const SCALE := 1.5
## Pas des échantillons de la piste (unités).
const STEP := 2.0
## Vitesses (unités / s) : croisière, turbo, freinage.
const CRUISE := 200.0
const TURBO := 330.0
const BRAKE := 110.0
## Largeur et hauteur de vol pour les pistes ouvertes (ruban, tranchée) ; rayon du tube.
const HALF_W := 14.0
const FLY_W := 12.0
const FLY_H := 9.5
const TUBE_R := 12.0
const TUBE_FLY := 9.5
const WALL_H := 15.0
const RIVALS := [
	{"name": "VEGA", "color": Color(1.0, 0.25, 0.2), "skill": 1.03},
	{"name": "ORKA", "color": Color(1.0, 0.6, 0.15), "skill": 1.01},
	{"name": "ZÉPHYR", "color": Color(0.3, 1.0, 0.45), "skill": 0.99},
	{"name": "KAÏ", "color": Color(0.75, 0.35, 1.0), "skill": 0.97},
	{"name": "NOVA-7", "color": Color(1.0, 0.95, 0.3), "skill": 0.95},
]
## Vitesse des rivaux selon la difficulté (FACILE, NORMAL, DIFFICILE).
const RIVAL_DIFF := [0.9, 1.0, 1.07]

## Les 6 circuits. Le tracé se construit comme une tortue : ["s", longueur, montée],
## ["t", angle, rayon, montée, inclinaison], ["loop", rayon, décalage],
## ["vrille", longueur, tours], ["helix", angle, rayon, montée, inclinaison].
const CIRCUITS := [
	{
		"id": "orion", "name": "ANNEAU D'ORION", "stars": 1, "env": 0, "style": "ruban",
		"desc": "Pour se mettre en jambes : grandes courbes relevées, une bosse, un creux et un S rapide dans la nébuleuse.",
		"colors": [Color(0.3, 0.75, 1.0), Color(1.0, 0.35, 0.85), Color(1.0, 0.3, 0.15)],
		"obstacles": 9, "boosts": 6, "rings": 6, "seed": 11,
		"path": [["s", 420, 0], ["t", -50, 300, 0, 30], ["t", 50, 300, 0, 30], ["s", 300, 80], ["s", 300, -80],
			["t", 180, 260, 0, 38], ["s", 260, 0], ["t", -50, 300, 0, 30], ["t", 50, 300, 0, 30], ["s", 380, -60],
			["s", 380, 60], ["t", 180, 260, 0, 38]],
	},
	{
		"id": "kepler", "name": "GRAND 8 DE KEPLER", "stars": 2, "env": 1, "style": "tube",
		"desc": "Un grand 8 dans un tube de lumière : chute de 375 m, looping géant, vrille complète et hélice.",
		"colors": [Color(0.2, 1.0, 0.8), Color(1.0, 0.85, 0.3), Color(1.0, 0.35, 0.2)],
		"obstacles": 10, "boosts": 6, "rings": 7, "seed": 23,
		"path": [["s", 300, 0], ["s", 420, -250], ["s", 200, 0], ["loop", 95, 34], ["s", 260, 160],
			["t", 180, 210, 0, 55], ["vrille", 520, 1], ["helix", -360, 150, -170, 40], ["s", 300, 260], ["s", 360, 0],
			["t", 180, 193, 0, 50]],
	},
	{
		"id": "tranchee", "name": "TRANCHÉE DE LA GÉANTE", "stars": 3, "env": 2, "style": "tranchee",
		"desc": "Une tranchée étroite sous le soleil rouge : chicanes serrées, portes et murs, au ras du sol.",
		"colors": [Color(1.0, 0.55, 0.2), Color(0.4, 0.9, 1.0), Color(1.0, 0.15, 0.25)],
		"obstacles": 18, "boosts": 7, "rings": 5, "seed": 37,
		"path": [["s", 380, 0], ["t", 90, 150, 0, 20], ["t", -90, 120, 0, 20], ["t", -90, 120, 0, 20], ["t", 90, 150, 0, 20],
			["s", 240, 0], ["t", 180, 170, 0, 30], ["s", 200, -50], ["t", 90, 150, 0, 20], ["t", -90, 120, 0, 20],
			["t", -90, 120, 0, 20], ["t", 90, 150, 0, 20], ["s", 420, 50], ["t", 180, 170, 0, 30]],
	},
	{
		"id": "noyau", "name": "VRILLE DU NOYAU", "stars": 4, "env": 3, "style": "ruban",
		"desc": "Autour du trou noir : la route se tord sur elle-même, descend en hélice, fait un looping à ciel ouvert puis remonte en chandelle.",
		"colors": [Color(0.8, 0.4, 1.0), Color(1.0, 0.6, 0.25), Color(1.0, 0.2, 0.45)],
		"obstacles": 13, "boosts": 7, "rings": 7, "seed": 41,
		"path": [["s", 320, 0], ["vrille", 520, 1], ["helix", 360, 150, -230, 45], ["s", 200, 0], ["loop", 110, 40],
			["s", 300, 0], ["t", 180, 230, 0, 50], ["s", 520, 230], ["vrille", 420, -1], ["s", 400, 0],
			["t", 180, 210, 0, 50]],
	},
	{
		"id": "elysion", "name": "CANYONS D'ÉLYSION", "stars": 3, "env": 4, "style": "ruban", "sea": true,
		"desc": "Au ras de la mer d'Élysion : slalom sous les arches, montée vers les îles du ciel, puis plongeon jusqu'aux vagues.",
		"colors": [Color(1.0, 0.65, 0.3), Color(0.3, 1.0, 0.9), Color(1.0, 0.25, 0.2)],
		"obstacles": 12, "boosts": 7, "rings": 7, "seed": 53,
		"path": [["s", 320, 0], ["t", 40, 160, 0, 25], ["t", -80, 160, 0, 30], ["t", 80, 160, 0, 30], ["t", -40, 160, 0, 25],
			["s", 380, 230], ["t", 180, 230, 0, 45], ["s", 460, -230], ["t", 40, 160, 0, 25], ["t", -80, 160, 0, 30],
			["t", 80, 160, 0, 30], ["t", -40, 160, 0, 25], ["s", 240, 0], ["t", 180, 230, 0, 40]],
	},
	{
		"id": "aurore", "name": "AURORE VERTIGO", "stars": 5, "env": 5, "style": "tube", "sea": true,
		"desc": "Le plus fou : chute libre de 750 m vers la mer sous les aurores, double looping, double vrille et hélice vers le ciel.",
		"colors": [Color(0.3, 1.0, 0.6), Color(0.5, 0.6, 1.0), Color(1.0, 0.3, 0.4)],
		"obstacles": 14, "boosts": 7, "rings": 8, "seed": 67,
		"path": [["s", 300, 0], ["s", 620, -500], ["s", 160, 0], ["loop", 115, 36], ["loop", 100, 36],
			["s", 200, 0], ["t", 180, 190, 0, 65], ["vrille", 620, 2], ["helix", -360, 140, 500, 45], ["s", 660, 0],
			["t", 180, 154, 0, 60]],
	},
	# ------------------------------------------------------------------ grandes courses de combat
	{
		"id": "guerre", "name": "COMBAT : GUERRE DES ANNEAUX", "stars": 2, "env": 0, "style": "ruban", "combat": true,
		"desc": "Course de combat dans la nébuleuse : boîtes d'armes sur la route, missiles, lasers, mines et boucliers. Larges courbes et une vrille.",
		"colors": [Color(0.3, 0.75, 1.0), Color(1.0, 0.35, 0.85), Color(1.0, 0.3, 0.15)],
		"obstacles": 5, "boosts": 6, "rings": 4, "boxes": 5, "seed": 71,
		"path": [["s", 500, 0], ["t", -60, 300, 0, 30], ["t", 60, 300, 0, 30], ["s", 350, 90], ["s", 350, -90],
			["t", 180, 300, 0, 40], ["s", 300, 0], ["vrille", 400, 1], ["t", -60, 300, 0, 30], ["t", 60, 300, 0, 30],
			["s", 500, 0], ["t", 180, 300, 0, 40]],
	},
	{
		"id": "bataille", "name": "COMBAT : BATAILLE D'ÉLYSION", "stars": 3, "env": 4, "style": "ruban", "sea": true, "combat": true,
		"desc": "Bataille au ras de la mer d'Élysion : slaloms sous les arches, looping au-dessus des vagues, et des armes à chaque virage.",
		"colors": [Color(1.0, 0.65, 0.3), Color(0.3, 1.0, 0.9), Color(1.0, 0.25, 0.2)],
		"obstacles": 6, "boosts": 6, "rings": 4, "boxes": 5, "seed": 83,
		"path": [["s", 400, 0], ["t", 40, 180, 0, 25], ["t", -80, 180, 0, 30], ["t", 80, 180, 0, 30], ["t", -40, 180, 0, 25],
			["s", 400, 200], ["t", 180, 260, 0, 45], ["s", 500, -200], ["loop", 110, -45], ["t", 40, 180, 0, 25],
			["t", -80, 180, 0, 30], ["t", 80, 180, 0, 30], ["t", -40, 180, 0, 25], ["s", 300, 0], ["t", 180, 237.5, 0, 45]],
	},
	{
		"id": "duel", "name": "COMBAT : DUEL AU NOYAU", "stars": 5, "env": 3, "style": "tube", "combat": true,
		"desc": "Le combat final dans un tube autour du trou noir : chute, looping, double vrille, hélice... et aucune pitié.",
		"colors": [Color(0.8, 0.4, 1.0), Color(1.0, 0.6, 0.25), Color(1.0, 0.2, 0.45)],
		"obstacles": 7, "boosts": 6, "rings": 4, "boxes": 5, "seed": 97,
		"path": [["s", 300, 0], ["s", 500, -300], ["loop", 110, 36], ["s", 300, 0], ["vrille", 500, 2],
			["t", 180, 220, 0, 60], ["helix", -360, 160, 300, 45], ["s", 600, 0], ["vrille", 500, -1], ["s", 500, 0],
			["t", 180, 202, 0, 55]],
	},
]

signal finished_race

var game: Node
var index := 0
var def: Dictionary
var style := "ruban"
var length := 0.0
var lap_len := 0.0
## Échantillons de la piste : position, avant, haut (avec l'inclinaison).
var _pos := PackedVector3Array()
var _fwd := PackedVector3Array()
var _up := PackedVector3Array()
var _n := 0
var _step := STEP

# Joueur
var dist := 0.0
var offset := Vector2(0, 2.5)
var off_vel := Vector2.ZERO
var speed := 0.0
var boost_kick := 0.0
var turbo := 60.0
var turbo_on := false
var time := 0.0
var lap_start := 0.0
var best_lap := 0.0
var lap_times: Array[float] = []
var phase := "countdown"
var countdown := 3.6
var finish_time := 0.0
var place := 0
var _last_count := 4
var _crash_cool := 0.0
var _scrape := 0.0

# Rivaux : {name, color, node, dist, off, target, speed, boost, turbo_t, finish}
var rivals: Array = []
# Objets de la piste : {d, type, rects, safe, pos, node, hit}
var items: Array = []
var _motes: CPUParticles3D
var _mats: Array[ShaderMaterial] = []
var _flow := 0.0
var diff := 1
## Courses de combat : objet tenu, bouclier, et le gestionnaire des armes et pièges.
var item := ""
var shield_t := 0.0
var combat: RaceCombat = null


# ------------------------------------------------------------------ construction
func setup(p_index: int, p_diff: int) -> void:
	index = p_index
	diff = p_diff
	def = CIRCUITS[index]
	style = def["style"]
	_build_path()
	_build_track()
	_build_items()
	_build_decor()
	_build_rivals()
	_build_motes()
	if def.get("combat", false):
		combat = RaceCombat.new()
		combat.race = self
		add_child(combat)
		combat.build()
	offset = _start_offset()
	dist = -4.0 * 13.0
	offset.x = -5.0
	speed = 0.0


func floor_y() -> float:
	return -TUBE_R if style == "tube" else 0.0


func _start_offset() -> Vector2:
	return Vector2(0, -6.5) if style == "tube" else Vector2(0, 2.5)


static func _dir(yaw: float, pitch: float) -> Vector3:
	return Basis(Vector3.UP, yaw) * (Basis(Vector3.RIGHT, pitch) * Vector3(0, 0, -1))


## Tracé « tortue » : liste de points (position, inclinaison en degrés), tous les ~40 unités.
func _turtle() -> Array:
	var pts: Array = []
	var p := Vector3.ZERO
	var yaw := 0.0
	var bank := 0.0
	pts.append([p, 0.0])
	for c in def["path"]:
		var kind: String = c[0]
		var a1: float = float(c[1]) if c.size() > 1 else 0.0
		var a2: float = float(c[2]) if c.size() > 2 else 0.0
		var a3: float = float(c[3]) if c.size() > 3 else 0.0
		# Longueurs, rayons et montées à l'échelle ; angles, tours et inclinaisons tels quels.
		if kind == "s" or kind == "vrille":
			a1 *= SCALE
		if kind == "s" or kind == "loop":
			a2 *= SCALE
		if kind == "loop":
			a1 *= SCALE
		if kind == "t" or kind == "helix":
			a2 *= SCALE
			a3 *= SCALE
		var a4: float = float(c[4]) if c.size() > 4 else 0.0
		match kind:
			"s":
				var n := maxi(2, int(a1 / 40.0))
				var rise: float = a2
				var d := _dir(yaw, 0.0)
				for k in range(1, n + 1):
					var t := float(k) / n
					var q := p + d * a1 * t
					q.y = p.y + rise * (t * t * (3.0 - 2.0 * t))
					pts.append([q, bank])
				p = pts[-1][0]
			"t", "helix":
				var ang := deg_to_rad(a1)
				var r: float = a2
				var rise: float = a3
				var bmax: float = a4 * signf(a1)
				var arc := absf(ang) * r
				var n := maxi(3, int(arc / 40.0))
				var y0 := p.y
				var q := p
				for k in range(1, n + 1):
					var t := float(k) / n
					var y_mid := yaw + ang * (float(k) - 0.5) / n
					q += _dir(y_mid, 0.0) * (arc / n)
					var ramp := clampf(minf(t, 1.0 - t) / 0.22, 0.0, 1.0)
					ramp = ramp * ramp * (3.0 - 2.0 * ramp)
					var qq := q
					qq.y = y0 + rise * (t * t * (3.0 - 2.0 * t)) if kind == "t" else y0 + rise * t
					pts.append([qq, bank + bmax * ramp])
				yaw += ang
				p = pts[-1][0]
			"loop":
				var r: float = a1
				var shift: float = a2
				var d := _dir(yaw, 0.0)
				var right := Basis(Vector3.UP, yaw) * Vector3.RIGHT
				var n := maxi(12, int(TAU * r / 30.0))
				for k in range(1, n + 1):
					var a := TAU * k / n
					var lat := shift * (a - sin(a)) / TAU
					var q := p + d * (r * sin(a)) + Vector3.UP * (r * (1.0 - cos(a))) + right * lat
					pts.append([q, bank])
				p = pts[-1][0]
			"vrille":
				var n := maxi(8, int(a1 / 30.0))
				var d := _dir(yaw, 0.0)
				var b0 := bank
				for k in range(1, n + 1):
					var t := float(k) / n
					var s := t * t * (3.0 - 2.0 * t)
					pts.append([p + d * a1 * t, b0 + 360.0 * a2 * s])
				p = pts[-1][0]
				bank = fmod(b0 + 360.0 * a2, 360.0)
	if (pts[-1][0] as Vector3).distance_to(pts[0][0]) < 10.0:
		pts.pop_back()
	# Retour au départ : une courbe douce de la fin vers le début.
	var a: Vector3 = p
	var b: Vector3 = pts[0][0]
	var gap := a.distance_to(b)
	if gap > 30.0:
		var t0 := _dir(yaw, 0.0) * gap * 1.1
		var t1 := Vector3(0, 0, -1) * gap * 1.1
		var n := maxi(3, int(gap * 1.3 / 40.0))
		for k in range(1, n):
			var t := float(k) / n
			var h00 := 2 * t * t * t - 3 * t * t + 1
			var h10 := t * t * t - 2 * t * t + t
			var h01 := -2 * t * t * t + 3 * t * t
			var h11 := t * t * t - t * t
			pts.append([a * h00 + t0 * h10 + b * h01 + t1 * h11, lerp_angle(deg_to_rad(bank), 0.0, t) * 180.0 / PI])
	# Pistes au-dessus de la mer : le point le plus bas frôle les vagues.
	if def.get("sea", false):
		var lo := INF
		for e in pts:
			lo = minf(lo, e[0].y)
		for e in pts:
			e[0].y += -6.0 - lo
	return pts


func _build_path() -> void:
	var pts := _turtle()
	var curve := Curve3D.new()
	curve.bake_interval = 1.0
	var m := pts.size()
	for i in m + 1:
		var cur: Vector3 = pts[i % m][0]
		var prev: Vector3 = pts[(i - 1 + m) % m][0]
		var nxt: Vector3 = pts[(i + 1) % m][0]
		var h := (nxt - prev) / 6.0
		curve.add_point(cur, -h, h)
	length = curve.get_baked_length()
	lap_len = length
	_n = int(length / STEP)
	_step = length / _n
	# Inclinaison de chaque point de contrôle, à sa distance le long de la courbe.
	var offs: Array[float] = []
	var banks: Array[float] = []
	for i in m:
		offs.append(curve.get_closest_offset(pts[i][0]) if i > 0 else 0.0)
		banks.append(deg_to_rad(pts[i][1]))
	offs.append(length)
	banks.append(banks[0])
	_pos.resize(_n)
	_fwd.resize(_n)
	_up.resize(_n)
	for i in _n:
		_pos[i] = curve.sample_baked(i * _step, true)
	for i in _n:
		_fwd[i] = (_pos[(i + 1) % _n] - _pos[(i - 1 + _n) % _n]).normalized()
	# Repère qui tourne le moins possible (comme un wagon de grand 8), puis on referme la boucle.
	var up := Vector3.UP - _fwd[0] * _fwd[0].y
	up = up.normalized()
	var raw := PackedVector3Array()
	raw.resize(_n)
	raw[0] = up
	for i in range(1, _n):
		var f := _fwd[i]
		up = (up - f * up.dot(f)).normalized()
		raw[i] = up
	var f0 := _fwd[0]
	var back := (up - f0 * up.dot(f0)).normalized()
	var err := atan2(f0.dot(raw[0].cross(back)), raw[0].dot(back))
	var k := 0
	for i in _n:
		var d := i * _step
		while k < offs.size() - 2 and offs[k + 1] < d:
			k += 1
		var span := maxf(offs[k + 1] - offs[k], 0.001)
		var t := clampf((d - offs[k]) / span, 0.0, 1.0)
		var bank := lerp_angle(banks[k], banks[k + 1], t)
		_up[i] = raw[i].rotated(_fwd[i], -err * float(i) / _n - bank)


## Repère de la piste à la distance d (l'avant est -Z, le haut est +Y).
func frame(d: float) -> Transform3D:
	var x := fposmod(d, length) / _step
	var i := int(x) % _n
	var j := (i + 1) % _n
	var t := x - floorf(x)
	var p := _pos[i].lerp(_pos[j], t)
	var f := _fwd[i].lerp(_fwd[j], t).normalized()
	var u := _up[i].lerp(_up[j], t)
	u = (u - f * u.dot(f)).normalized()
	var r := u.cross(-f)
	return Transform3D(Basis(r, u, -f), p)


func point(d: float, off: Vector2) -> Vector3:
	var t := frame(d)
	return t.origin + t.basis.x * off.x + t.basis.y * off.y


## Garde le vaisseau dans la zone de vol ; rend vrai s'il touche le bord.
func clamp_offset(o: Vector2) -> Array:
	var hit := false
	if style == "tube":
		if o.length() > TUBE_FLY:
			o = o.normalized() * TUBE_FLY
			hit = true
	else:
		var top := FLY_H + (3.0 if style == "tranchee" else 0.0)
		var c := Vector2(clampf(o.x, -FLY_W, FLY_W), clampf(o.y, 0.9, top))
		hit = c.x != o.x or (c.y != o.y and o.y < 0.9)
		o = c
	return [o, hit]


func _mat(wall: bool) -> ShaderMaterial:
	var c: Array = def["colors"]
	var m := ShaderMaterial.new()
	m.shader = TRACK_SHADER
	m.set_shader_parameter("edge_color", c[0])
	m.set_shader_parameter("line_color", c[1])
	m.set_shader_parameter("wall", 1.0 if wall else 0.0)
	m.set_shader_parameter("base_color", Color(0.06, 0.07, 0.1) if not wall else Color(0.16, 0.15, 0.17))
	_mats.append(m)
	return m


## Extrude un profil (points dans le plan de la piste) tout le long de la boucle.
func _extrude(profile: Array, uvx: Array, mat: Material, every: int = 2) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := _n / every
	var w := profile.size()
	for r in rings + 1:
		var i := (r * every) % _n
		var t := frame(i * _step)
		var d := r * every * _step
		for k in w:
			var pp: Vector2 = profile[k]
			var a: Vector2 = profile[maxi(k - 1, 0)]
			var b: Vector2 = profile[mini(k + 1, w - 1)]
			var tan := (b - a).normalized()
			var nrm := Vector2(-tan.y, tan.x)
			st.set_normal(t.basis * Vector3(nrm.x, nrm.y, 0))
			st.set_uv(Vector2(uvx[k], d / 8.0))
			st.add_vertex(t.origin + t.basis * Vector3(pp.x, pp.y, 0))
	for r in rings:
		for k in w - 1:
			var i0 := r * w + k
			st.add_index(i0)
			st.add_index(i0 + 1)
			st.add_index(i0 + w)
			st.add_index(i0 + 1)
			st.add_index(i0 + w + 1)
			st.add_index(i0 + w)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin = 16384.0
	add_child(mi)
	return mi


func _build_track() -> void:
	var c: Array = def["colors"]
	match style:
		"tube":
			var prof := []
			var uv := []
			for k in 33:
				var a := -PI * 0.5 + TAU * k / 32.0
				prof.append(Vector2(cos(a), sin(a)) * TUBE_R)
				uv.append(float(k) / 32.0)
			var m := ShaderMaterial.new()
			m.shader = TUBE_SHADER
			m.set_shader_parameter("col_a", c[0])
			m.set_shader_parameter("col_b", c[1])
			m.set_shader_parameter("energy", 0.55)
			_mats.append(m)
			_extrude(prof, uv, m)
			# Rail lumineux au fond du tube : il donne le « sol ».
			var rail := _mat(false)
			_extrude([Vector2(-3.2, -TUBE_R + 0.15), Vector2(3.2, -TUBE_R + 0.15)], [0.0, 1.0], rail)
		"tranchee":
			_extrude([Vector2(-HALF_W, 0), Vector2(HALF_W, 0)], [0.0, 1.0], _mat(false))
			var wall := _mat(true)
			_extrude([Vector2(-HALF_W, WALL_H), Vector2(-HALF_W, 0)], [0.0, 1.0], wall)
			_extrude([Vector2(HALF_W, 0), Vector2(HALF_W, WALL_H)], [0.0, 1.0], wall)
			# Rebord en haut des murs.
			_extrude([Vector2(-HALF_W - 3.0, WALL_H), Vector2(-HALF_W, WALL_H)], [0.0, 1.0], wall)
			_extrude([Vector2(HALF_W, WALL_H), Vector2(HALF_W + 3.0, WALL_H)], [0.0, 1.0], wall)
		_:
			_extrude([Vector2(-HALF_W, 0), Vector2(HALF_W, 0)], [0.0, 1.0], _mat(false))
			# Dessous de la route, un peu plus bas (épaisseur).
			var under := StandardMaterial3D.new()
			under.albedo_color = Color(0.05, 0.05, 0.07)
			under.metallic = 0.6
			under.roughness = 0.5
			_extrude([Vector2(HALF_W, -0.8), Vector2(-HALF_W, -0.8)], [0.0, 1.0], under, 4)


# ------------------------------------------------------------------ obstacles, accélérateurs, anneaux
func _box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	m.mesh = b
	m.material_override = mat
	m.position = pos
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(m)
	return m


func _region() -> Rect2:
	if style == "tube":
		return Rect2(-TUBE_R, -TUBE_R, TUBE_R * 2.0, TUBE_R * 2.0)
	return Rect2(-HALF_W, 0.0, HALF_W * 2.0, FLY_H + (6.0 if style == "tranchee" else 3.0))


func _inside_fly(p: Vector2) -> bool:
	if style == "tube":
		return p.length() <= TUBE_FLY - 0.8
	return absf(p.x) <= FLY_W - 0.8 and p.y >= 1.6 and p.y <= FLY_H - 0.5


func _obstacle_rects(rng: RandomNumberGenerator) -> Array:
	var reg := _region()
	var l := reg.position.x
	var r := reg.end.x
	var b := reg.position.y
	var t := reg.end.y
	var rects: Array = []
	var kind := rng.randi() % 4
	match kind:
		0:
			# Mur d'un côté : passer de l'autre.
			var c := rng.randf_range(-3.0, 3.0)
			if rng.randf() < 0.5:
				rects.append(Rect2(l, b, c - l, t - b))
			else:
				rects.append(Rect2(c, b, r - c, t - b))
		1:
			# Porte : une ouverture à traverser.
			var w := 8.0
			var h := 6.0
			var cx := rng.randf_range(-5.0, 5.0)
			var cy := rng.randf_range(-4.0, 4.0) if style == "tube" else rng.randf_range(3.5, 6.5)
			var x0 := cx - w * 0.5
			var x1 := cx + w * 0.5
			var y0 := cy - h * 0.5
			var y1 := cy + h * 0.5
			rects.append(Rect2(l, b, x0 - l, t - b))
			rects.append(Rect2(x1, b, r - x1, t - b))
			rects.append(Rect2(x0, b, w, y0 - b))
			rects.append(Rect2(x0, y1, w, t - y1))
		2:
			# Barre en travers : passer dessus ou dessous.
			var cy := rng.randf_range(-2.0, 2.0) if style == "tube" else rng.randf_range(3.5, 5.5)
			rects.append(Rect2(l, cy - 1.3, r - l, 2.6))
		3:
			# Piliers.
			var px := rng.randf_range(-4.0, 4.0)
			rects.append(Rect2(px - 1.6, b, 3.2, t - b))
			if rng.randf() < 0.6:
				var side := -1.0 if px > 0.0 else 1.0
				var px2 := px + side * rng.randf_range(8.0, 10.0)
				rects.append(Rect2(px2 - 1.6, b, 3.2, t - b))
	return rects


func _safe(rects: Array) -> Vector2:
	var best := Vector2(0, 4)
	var best_score := -INF
	for gx in range(-10, 11):
		for gy in range(-10, 11):
			var p := Vector2(gx, gy if style == "tube" else gy * 0.5 + 5.0)
			if not _inside_fly(p):
				continue
			var ok := true
			var margin := 99.0
			for rc in rects:
				var g: Rect2 = (rc as Rect2).grow(1.4)
				if g.has_point(p):
					ok = false
					break
				var dx := maxf(maxf(rc.position.x - p.x, p.x - rc.end.x), 0.0)
				var dy := maxf(maxf(rc.position.y - p.y, p.y - rc.end.y), 0.0)
				margin = minf(margin, Vector2(dx, dy).length())
			if ok:
				var s := minf(margin, 4.0) - p.distance_to(_start_offset()) * 0.05
				if s > best_score:
					best_score = s
					best = p
	return best


func _build_items() -> void:
	var c: Array = def["colors"]
	var rng := RandomNumberGenerator.new()
	rng.seed = def["seed"]
	var hull := StandardMaterial3D.new()
	hull.albedo_color = Color(0.2, 0.21, 0.26)
	hull.metallic = 0.5
	hull.roughness = 0.6
	var danger := Res.glow_mat(c[2], 2.2)
	var boost_mat := Res.glow_mat(c[1], 2.4)
	var ring_mat := Res.glow_mat(Color(1.0, 0.85, 0.3), 2.6)
	var kinds: Array = []
	for i in int(def["obstacles"] * SCALE):
		kinds.append("obst")
	for i in int(def["boosts"] * SCALE):
		kinds.append("boost")
	for i in int(def["rings"] * SCALE):
		kinds.append("ring")
	var total := kinds.size()
	# Mélange déterministe : le circuit est toujours le même, on peut l'apprendre.
	for i in range(kinds.size() - 1, 0, -1):
		var j := rng.randi() % (i + 1)
		var tmp = kinds[i]
		kinds[i] = kinds[j]
		kinds[j] = tmp
	var start := 380.0
	var gap := (length - start - 150.0) / total
	for i in total:
		var d := start + gap * i + rng.randf_range(-gap * 0.25, gap * 0.25)
		var it := {"d": d, "type": kinds[i], "rects": [], "safe": Vector2.ZERO, "pos": Vector2.ZERO, "hit": false}
		var node := Node3D.new()
		node.transform = frame(d)
		add_child(node)
		match kinds[i]:
			"obst":
				var rects := _obstacle_rects(rng)
				it["rects"] = rects
				it["safe"] = _safe(rects)
				for rc in rects:
					var rr: Rect2 = rc
					var ctr := rr.get_center()
					_box(node, Vector3(rr.size.x, rr.size.y, 2.4), Vector3(ctr.x, ctr.y, 0), hull)
					_box(node, Vector3(rr.size.x, 0.25, 0.3), Vector3(ctr.x, rr.end.y, 1.25), danger)
					_box(node, Vector3(rr.size.x, 0.25, 0.3), Vector3(ctr.x, rr.position.y, 1.25), danger)
					_box(node, Vector3(0.25, rr.size.y, 0.3), Vector3(rr.position.x, ctr.y, 1.25), danger)
					_box(node, Vector3(0.25, rr.size.y, 0.3), Vector3(rr.end.x, ctr.y, 1.25), danger)
			"boost":
				var px := rng.randf_range(-7.0, 7.0)
				var fy := floor_y() + 0.2
				if style == "tube":
					px = rng.randf_range(-2.5, 2.5)
					fy = -TUBE_R * cos(asin(clampf(px / TUBE_R, -1.0, 1.0))) + 0.6
				it["pos"] = Vector2(px, fy)
				it["safe"] = Vector2(px, fy + 2.2)
				# Chevrons lumineux au sol.
				for k in 3:
					var ch := Node3D.new()
					ch.position = Vector3(px, fy, -3.5 + k * 3.5)
					node.add_child(ch)
					for side in [-1.0, 1.0]:
						var bar := _box(ch, Vector3(3.4, 0.12, 0.7), Vector3(side * 1.3, 0, 0.9), boost_mat)
						bar.rotation.y = side * 0.6
			"ring":
				var p := Vector2(rng.randf_range(-6.0, 6.0), rng.randf_range(-5.0, 5.0))
				if style != "tube":
					p.y = rng.randf_range(3.0, 7.5)
				it["pos"] = p
				it["safe"] = p
				var tor := MeshInstance3D.new()
				var tm := TorusMesh.new()
				tm.inner_radius = 2.4
				tm.outer_radius = 2.9
				tm.rings = 24
				tm.ring_segments = 8
				tor.mesh = tm
				tor.material_override = ring_mat
				tor.position = Vector3(p.x, p.y, 0)
				tor.rotation.x = PI * 0.5
				tor.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				node.add_child(tor)
		it["node"] = node
		items.append(it)
	# Ligne de départ / arrivée.
	var line := Node3D.new()
	line.transform = frame(0.0)
	add_child(line)
	var gold := Res.glow_mat(Color(1.0, 0.95, 0.8), 2.4)
	if style == "tube":
		var tor := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = TUBE_R - 0.4
		tm.outer_radius = TUBE_R + 0.6
		tor.mesh = tm
		tor.material_override = gold
		tor.rotation.x = PI * 0.5
		line.add_child(tor)
	else:
		var top := (WALL_H if style == "tranchee" else 12.0)
		_box(line, Vector3(0.8, top, 0.8), Vector3(-HALF_W - 0.6, top * 0.5, 0), gold)
		_box(line, Vector3(0.8, top, 0.8), Vector3(HALF_W + 0.6, top * 0.5, 0), gold)
		_box(line, Vector3(HALF_W * 2.0 + 2.0, 0.8, 0.8), Vector3(0, top, 0), gold)
		for k in 14:
			_box(line, Vector3(HALF_W * 2.0 / 14.0, 0.05, 1.0), Vector3(-HALF_W + (k + 0.5) * HALF_W * 2.0 / 14.0, 0.05, -0.5 + (k % 2)), gold if k % 2 == 0 else Res.glow_mat(Color(0.05, 0.05, 0.05), 1.0))
	var lab := Label3D.new()
	lab.text = "DÉPART / ARRIVÉE"
	lab.font_size = 110
	lab.pixel_size = 0.02
	lab.modulate = Color(1, 0.95, 0.8)
	lab.outline_size = 24
	lab.position = Vector3(0, TUBE_R + 2.0 if style == "tube" else (WALL_H if style == "tranchee" else 12.0) + 2.5, 0)
	line.add_child(lab)


# ------------------------------------------------------------------ décor autour de la piste
func _build_decor() -> void:
	var c: Array = def["colors"]
	# Portiques lumineux réguliers : ils rythment la vitesse.
	var arch_mat := Res.glow_mat(c[1], 1.8)
	var d := 160.0
	while d < length - 60.0:
		var g := Node3D.new()
		g.transform = frame(d)
		add_child(g)
		if style == "tube":
			var tor := MeshInstance3D.new()
			var tm := TorusMesh.new()
			tm.inner_radius = TUBE_R + 0.2
			tm.outer_radius = TUBE_R + 0.9
			tm.rings = 32
			tm.ring_segments = 6
			tor.mesh = tm
			tor.material_override = arch_mat
			tor.rotation.x = PI * 0.5
			tor.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			g.add_child(tor)
		elif style == "ruban":
			for side in [-1.0, 1.0]:
				_box(g, Vector3(0.5, 2.2, 0.5), Vector3(side * (HALF_W + 0.3), 1.1, 0), arch_mat)
		else:
			_box(g, Vector3(HALF_W * 2.0 + 6.0, 0.6, 1.4), Vector3(0, WALL_H + 0.3, 0), arch_mat)
		d += 90.0 if style != "tranchee" else 120.0
	# Bornes lumineuses le long des bords de la route.
	if style == "ruban":
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		var bm := BoxMesh.new()
		bm.size = Vector3(0.35, 0.9, 0.35)
		mm.mesh = bm
		var count := int(length / 30.0)
		mm.instance_count = count * 2
		for i in count:
			var t := frame(i * 30.0)
			for s in 2:
				var side := -1.0 if s == 0 else 1.0
				mm.set_instance_transform(i * 2 + s, Transform3D(t.basis, t.origin + t.basis * Vector3(side * (HALF_W + 0.3), 0.45, 0)))
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.material_override = Res.glow_mat(c[0], 2.0)
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mmi)
	if def.get("sea", false):
		_build_world_decor()
	else:
		_build_rocks()


func _near_track(p: Vector3, min_d: float) -> bool:
	var i := 0
	while i < _n:
		if _pos[i].distance_squared_to(p) < min_d * min_d:
			return true
		i += 8
	return false


## Champ d'astéroïdes immobiles autour de la piste (on les frôle à toute vitesse).
func _build_rocks() -> void:
	var inst: Node3D = SpaceEnv.ASTEROID_SCENE.instantiate()
	var mesh: Mesh = null
	for ch in inst.find_children("*", "MeshInstance3D", true, false):
		mesh = (ch as MeshInstance3D).mesh
		break
	inst.free()
	if mesh == null:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = def["seed"] * 7
	var xs: Array[Transform3D] = []
	var tries := 0
	var want := int(length / 22.0)
	while xs.size() < want and tries < want * 4:
		tries += 1
		var t := frame(rng.randf() * length)
		var ang := rng.randf() * TAU
		var dd := rng.randf_range(32.0, 190.0)
		var p := t.origin + t.basis * Vector3(cos(ang) * dd, sin(ang) * dd, 0)
		var s := rng.randf_range(1.0, 5.0) * (1.0 + dd / 120.0)
		if _near_track(p, 22.0 + s * 1.6):
			continue
		var b := Basis.from_euler(Vector3(rng.randf() * TAU, rng.randf() * TAU, rng.randf() * TAU)).scaled(Vector3.ONE * s)
		xs.append(Transform3D(b, p))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = xs.size()
	for i in xs.size():
		mm.set_instance_transform(i, xs[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)


## Élysion : arches de roche au-dessus de la piste quand elle frôle la mer,
## pics de cristal et colonnes sur les côtés, îles flottantes en hauteur.
func _build_world_decor() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = def["seed"] * 5
	var sea := World.SEA_Y
	var d := 200.0
	while d < length - 100.0:
		var t := frame(d)
		if t.origin.y < sea + 30.0 and absf(t.basis.z.y) < 0.3:
			var a: Node3D = World.ARCH.instantiate()
			a.scale = Vector3.ONE * 1.6
			var fwd := -t.basis.z
			a.position = Vector3(t.origin.x, sea - 3.0, t.origin.z)
			a.rotation.y = atan2(-fwd.x, -fwd.z)
			add_child(a)
			d += rng.randf_range(380.0, 600.0)
		else:
			d += 60.0
	var n := int(length / 45.0)
	for i in n:
		var t := frame(rng.randf() * length)
		var side := -1.0 if rng.randf() < 0.5 else 1.0
		var right := Vector3(t.basis.x.x, 0, t.basis.x.z).normalized()
		var p := t.origin + right * side * rng.randf_range(34.0, 220.0)
		if _near_track(Vector3(p.x, t.origin.y, p.z), 26.0):
			continue
		var crystal := rng.randf() < 0.55
		var m: Node3D = (World.CRYSTAL if crystal else World.PILLAR).instantiate()
		m.scale = Vector3.ONE * rng.randf_range(1.2, 3.0)
		m.position = Vector3(p.x, sea - 2.0, p.z)
		m.rotation.y = rng.randf() * TAU
		add_child(m)
	for i in 14:
		var t := frame(rng.randf() * length)
		var right := Vector3(t.basis.x.x, 0, t.basis.x.z).normalized()
		var p := t.origin + right * (-1.0 if rng.randf() < 0.5 else 1.0) * rng.randf_range(120.0, 340.0)
		p.y = maxf(t.origin.y + rng.randf_range(-40.0, 90.0), 60.0)
		if _near_track(p, 110.0):
			continue
		var isl: Node3D = World.ISLAND.instantiate()
		isl.scale = Vector3.ONE * rng.randf_range(2.0, 3.5)
		isl.position = p
		isl.rotation.y = rng.randf() * TAU
		add_child(isl)


# ------------------------------------------------------------------ rivaux
func _build_rivals() -> void:
	var slots := [0, 1, 2, 3, 5]
	for i in RIVALS.size():
		var info: Dictionary = RIVALS[i]
		var node := Node3D.new()
		add_child(node)
		var ship: Node3D = SHIP.instantiate()
		node.add_child(ship)
		# Aura et flamme de la couleur du pilote.
		var glow := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(1.5, 1.5)
		glow.mesh = q
		glow.material_override = Res.additive_mat(info["color"] * 1.3)
		glow.position = Vector3(0, 0, 2.0)
		node.add_child(glow)
		# Traînée lumineuse derrière les réacteurs.
		var trail := MeshInstance3D.new()
		var tb := BoxMesh.new()
		tb.size = Vector3(0.22, 0.22, 4.5)
		trail.mesh = tb
		trail.material_override = Res.glow_mat(info["color"], 2.2)
		trail.position = Vector3(0, 0, 4.2)
		trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(trail)
		var lab := Label3D.new()
		lab.text = info["name"]
		lab.font_size = 64
		lab.pixel_size = 0.02
		lab.modulate = info["color"].lightened(0.3)
		lab.outline_size = 12
		lab.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lab.position = Vector3(0, 2.0, 0)
		node.add_child(lab)
		var slot: int = slots[i]
		var off := _start_offset() + Vector2(-5.0 if slot % 2 == 0 else 5.0, 0)
		rivals.append({"name": info["name"], "color": info["color"], "node": node, "dist": -slot * 13.0,
			"off": off, "lane": Vector2(randf_range(-6, 6), off.y), "speed": 0.0, "kick": 0.0,
			"skill": info["skill"] * RIVAL_DIFF[diff], "turbo_t": randf_range(4.0, 9.0), "turbo": 0.0, "finish": 0.0,
			"wob": randf() * TAU, "spin": 0.0, "shield": 0.0, "item": "", "item_t": 0.0})


func _build_motes() -> void:
	_motes = CPUParticles3D.new()
	_motes.amount = 260
	_motes.lifetime = 1.4
	_motes.local_coords = false
	_motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_motes.emission_box_extents = Vector3(40, 24, 60)
	_motes.gravity = Vector3.ZERO
	_motes.initial_velocity_min = 0.0
	_motes.initial_velocity_max = 0.0
	_motes.scale_amount_min = 0.2
	_motes.scale_amount_max = 0.45
	var q := QuadMesh.new()
	q.size = Vector2(0.5, 0.5)
	var col: Color = def["colors"][0]
	q.material = Res.additive_mat(col * 1.4)
	_motes.mesh = q
	add_child(_motes)


# ------------------------------------------------------------------ course
## Classement : 1 = premier.
func rank() -> int:
	if phase == "finished":
		return place
	var r := 1
	for rv in rivals:
		if rv["dist"] > dist:
			r += 1
	return r


func lap() -> int:
	return clampi(int(floorf(dist / length)) + 1, 1, LAPS)


func _crossed(prev: float, cur: float, at: float) -> bool:
	var a := fposmod(prev, length)
	var b := fposmod(cur, length)
	if cur - prev >= length:
		return true
	if b >= a:
		return at > a and at <= b
	return at > a or at <= b


## Avance la course. input : direction (x, y), throttle : 1 turbo, -1 frein, 0 normal.
## Rend un dictionnaire d'événements pour les sons et l'écran : crash, boost, ring, lap, finish, bump, scrape.
func update(delta: float, input: Vector2, want_turbo: bool, brake: bool, invulnerable: bool, use_item: bool = false) -> Dictionary:
	var ev := {}
	_flow += delta * (2.0 + speed * 0.02)
	for m in _mats:
		m.set_shader_parameter("flow", _flow)
	if phase == "countdown":
		countdown -= delta
		var c := int(ceilf(countdown - 0.6))
		if c != _last_count and c >= 0:
			_last_count = c
			ev["count"] = c
		if countdown <= 0.6:
			phase = "race"
			ev["go"] = true
		_update_rivals(delta, false)
		_place_motes()
		return ev
	time += delta
	_crash_cool -= delta
	shield_t = maxf(0.0, shield_t - delta)
	if shield_t > 0.0:
		invulnerable = true
	# Vitesse : croisière, turbo (jauge), frein ; on va plus vite en descente (comme un grand 8).
	var f := frame(dist)
	var slope := -(-f.basis.z).y
	var target := CRUISE + slope * 70.0
	turbo_on = want_turbo and turbo > 0.0 and phase == "race"
	if turbo_on:
		target = TURBO + slope * 70.0
		turbo = maxf(0.0, turbo - 26.0 * delta)
	elif brake:
		target = BRAKE
	turbo = minf(100.0, turbo + 3.5 * delta)
	var acc := 95.0 if speed < target else 140.0
	speed = move_toward(speed, target, acc * delta)
	boost_kick = maxf(0.0, boost_kick - 70.0 * delta)
	var prev := dist
	dist += (speed + boost_kick) * delta
	# Pilotage dans le plan de la piste.
	off_vel = off_vel.lerp(input.limit_length(1.0) * 27.0, clampf(delta * 8.0, 0.0, 1.0))
	var res := clamp_offset(offset + off_vel * delta)
	offset = res[0]
	if res[1]:
		_scrape += delta
		speed = maxf(speed - 25.0 * delta, 60.0)
		if _scrape > 0.15:
			_scrape = 0.0
			ev["scrape"] = true
	# Objets franchis.
	for it in items:
		if not _crossed(prev, dist, it["d"]):
			continue
		match it["type"]:
			"obst":
				if invulnerable or _crash_cool > 0.0:
					continue
				for rc in it["rects"]:
					if (rc as Rect2).grow(0.55).has_point(offset):
						ev["crash"] = true
						speed *= 0.45
						boost_kick = 0.0
						_crash_cool = 0.8
						break
			"boost":
				var p: Vector2 = it["pos"]
				if absf(offset.x - p.x) < 3.6 and offset.y - p.y < 4.8:
					boost_kick = 150.0
					ev["boost"] = true
			"ring":
				var p: Vector2 = it["pos"]
				if offset.distance_to(p) < 3.0:
					turbo = minf(100.0, turbo + 30.0)
					ev["ring"] = true
	# Tours.
	var lp := int(floorf(prev / length))
	var lc := int(floorf(dist / length))
	if lc > lp and lc >= 1 and phase == "race":
		var lt := time - lap_start
		lap_start = time
		lap_times.append(lt)
		if best_lap <= 0.0 or lt < best_lap:
			best_lap = lt
		if lc >= LAPS:
			phase = "finished"
			finish_time = time
			place = 1
			for rv in rivals:
				if rv["finish"] > 0.0:
					place += 1
			ev["finish"] = place
		else:
			ev["lap"] = lc + 1
	_update_rivals(delta, true)
	if combat != null:
		combat.update(delta, prev, use_item and phase == "race", ev)
	# Bousculade avec les rivaux.
	for rv in rivals:
		var dd: float = rv["dist"] - dist
		if absf(dd) < 3.2:
			var o: Vector2 = rv["off"]
			var sep := offset - o
			if sep.length() < 2.4:
				var push := sep.normalized() if sep.length() > 0.01 else Vector2(1, 0)
				offset = clamp_offset(offset + push * 1.2)[0]
				rv["off"] = clamp_offset(o - push * 1.2)[0]
				if dd > 0.0:
					speed *= 0.97
				else:
					rv["speed"] *= 0.97
				ev["bump"] = true
	_place_motes()
	return ev


func _update_rivals(delta: float, go: bool) -> void:
	for rv in rivals:
		var d: float = rv["dist"]
		if go:
			var f := frame(d)
			var slope := -(-f.basis.z).y
			# Rattrapage léger : la course reste serrée.
			var gap := d - dist
			var rubber := 1.0 + clampf(-gap / 1600.0, -0.07, 0.14)
			var target: float = CRUISE * rv["skill"] * rubber + slope * 70.0
			rv["shield"] = maxf(0.0, rv.get("shield", 0.0) - delta)
			if rv.get("spin", 0.0) > 0.0:
				# Touché : il part en vrille et ralentit.
				rv["spin"] -= delta
				target *= 0.35
			rv["turbo_t"] -= delta
			if rv["turbo_t"] <= 0.0:
				rv["turbo_t"] = randf_range(6.0, 11.0)
				rv["turbo"] = randf_range(1.5, 3.0)
			if rv["turbo"] > 0.0:
				rv["turbo"] -= delta
				target += 95.0
			rv["speed"] = move_toward(rv["speed"], target, 90.0 * delta)
			rv["kick"] = maxf(0.0, rv["kick"] - 70.0 * delta)
			var prev := d
			d += (rv["speed"] + rv["kick"]) * delta
			rv["dist"] = d
			# Trajectoire : sa ligne préférée, ou le passage libre devant un obstacle.
			rv["wob"] += delta * 0.4
			var aim: Vector2 = rv["lane"] + Vector2(sin(rv["wob"]) * 3.0, cos(rv["wob"] * 0.7) * 1.2)
			for it in items:
				var ahead := fposmod(it["d"] - fposmod(d, length), length)
				if ahead < 170.0 and (it["type"] == "obst" or it["type"] == "boost"):
					aim = it["safe"]
					break
			var o: Vector2 = rv["off"]
			o = o.move_toward(aim, 17.0 * delta)
			rv["off"] = clamp_offset(o)[0]
			for it in items:
				if it["type"] == "boost" and _crossed(prev, d, it["d"]):
					var p: Vector2 = it["pos"]
					if absf(o.x - p.x) < 3.6:
						rv["kick"] = 130.0
			if rv["finish"] <= 0.0 and d >= LAPS * length:
				rv["finish"] = time
		var t := frame(d)
		var off: Vector2 = rv["off"]
		var node: Node3D = rv["node"]
		# Le nom flotte au-dessus du pilote, sauf quand il est tout près de la caméra.
		var gap_cam := d - dist
		(node.get_child(node.get_child_count() - 1) as Label3D).visible = gap_cam > 4.0 or gap_cam < -40.0
		var roll: float = sin(rv["wob"] * 2.0) * 0.15 + rv.get("spin", 0.0) * TAU * 1.5
		node.global_transform = Transform3D(t.basis * Basis(Vector3(0, 0, 1), roll), t.origin + t.basis * Vector3(off.x, off.y, 0))


func _place_motes() -> void:
	var t := frame(dist + 70.0)
	_motes.global_position = t.origin + t.basis * Vector3(offset.x, offset.y, 0)


## Le joueur est touché (missile, laser, mine, onde) : rend faux si le bouclier l'a protégé.
func hit_player() -> bool:
	if shield_t > 0.0 or phase != "race":
		return false
	speed *= 0.35
	boost_kick = 0.0
	_crash_cool = 1.0
	return true


func hit_rival(i: int) -> bool:
	var rv: Dictionary = rivals[i]
	if rv["shield"] > 0.0 or rv["finish"] > 0.0:
		return false
	rv["speed"] = rv["speed"] * 0.35
	rv["kick"] = 0.0
	rv["spin"] = 1.2
	return true


## Pour l'autopilote (captures, tour d'honneur) : la cible conseillée devant le vaisseau.
func autopilot_target() -> Vector2:
	var best := _start_offset() + Vector2(0, 1.0)
	var bd := 260.0
	for it in items:
		var ahead := fposmod(it["d"] - fposmod(dist, length), length)
		# Les obstacles d'abord ; un bonus seulement s'il vient avant.
		var w := ahead if it["type"] == "obst" else ahead * 1.8
		if w < bd:
			bd = w
			best = it["safe"]
	if combat != null and item == "" and bd > 120.0:
		var b = combat.box_ahead(dist, offset)
		if b != null:
			best = b
	return best


## Classement complet pour l'écran d'arrivée : [{name, time, me}], du premier au dernier.
func standings() -> Array:
	var rows: Array = []
	rows.append({"name": "TOI", "time": finish_time if phase == "finished" else 0.0, "dist": dist, "me": true})
	for rv in rivals:
		var t: float = rv["finish"]
		if t <= 0.0:
			# Pas encore arrivé : temps estimé.
			t = time + (LAPS * length - rv["dist"]) / maxf(rv["speed"], 100.0)
		rows.append({"name": rv["name"], "time": t, "dist": rv["dist"], "me": false})
	rows.sort_custom(func(a, b): return a["time"] < b["time"])
	return rows


static func fmt_time(t: float) -> String:
	if t <= 0.0:
		return "--:--.--"
	var m := int(t / 60.0)
	var s := t - m * 60.0
	return "%d:%05.2f" % [m, s]


## Exporte les points de la piste (vérification du tracé).
func dump(path: String) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	for i in _n:
		var p := _pos[i]
		var u := _up[i]
		f.store_line("%f %f %f %f %f %f" % [p.x, p.y, p.z, u.x, u.y, u.z])
	f.close()
