class_name Trench
extends Node3D
## Tranchée de station : on file en rase-mottes entre deux murs géants.
## Ponts (passer dessus ou dessous), portes (passer par l'ouverture) et piliers à éviter.
## Les modules défilent vers le joueur ; check_hit() dit si le vaisseau vient de percuter.

signal cannon_fire(from: Vector3)

const SEG_LEN := 24.0
const SEG_COUNT := 20
const HALF_W := 13.0
const FLOOR_Y := -8.0
const TOP_Y := 9.5
const SPEED := 115.0
const SPAWN_Z := -420.0
## Couleurs des bandes lumineuses par secteur : bandes, obstacles (danger), ouvertures.
const COLORS := [
	[Color(0.45, 0.6, 1.0), Color(1.0, 0.3, 0.15), Color(0.3, 1.0, 0.9)],
	[Color(0.3, 1.0, 0.75), Color(1.0, 0.45, 0.1), Color(1.0, 0.9, 0.3)],
	[Color(1.0, 0.45, 0.15), Color(1.0, 0.15, 0.25), Color(0.4, 0.9, 1.0)],
	[Color(0.8, 0.4, 1.0), Color(1.0, 0.2, 0.45), Color(1.0, 0.85, 1.0)],
	[Color(1.0, 0.6, 0.3), Color(1.0, 0.25, 0.2), Color(0.3, 1.0, 0.9)],
	[Color(0.3, 1.0, 0.7), Color(1.0, 0.3, 0.4), Color(0.5, 0.7, 1.0)],
	[Color(1.0, 0.8, 0.4), Color(1.0, 0.35, 0.55), Color(1.0, 0.95, 0.5)],
	[Color(0.5, 0.9, 1.0), Color(1.0, 0.35, 0.65), Color(1.0, 0.95, 0.5)],
	[Color(0.85, 0.6, 0.25), Color(0.89, 0.15, 0.1), Color(1.0, 0.95, 0.85)],
	[Color(0.85, 0.65, 0.25), Color(0.89, 0.15, 0.1), Color(1.0, 0.95, 0.85)],
]

var duration := 24.0
var time := 0.0
var finished := false
var _segments: Array[Node3D] = []
var _obstacles: Array[Node3D] = []
var _next_obstacle := 2.0
var _next_cannon := 3.0
var _hull: Material
var _dark: Material
var _strip: Material
var _danger: Material
var _open: Material
## Luméria : la tranchée devient un tunnel de ronces fleuries.
var _fairy := false
## Aéropolis : deux express géants roulent de chaque côté, et on file entre eux.
var _city := false
var _doses := {}
var _wagons: Array[Node3D] = []
var _kind := 0
var _rise := 0.0


func start(sector: int, p_duration: float = 24.0) -> void:
	duration = p_duration
	var c: Array = COLORS[SpaceEnv.env_index(sector) % COLORS.size()]
	_fairy = Feerie.on
	_city = Affiche.on
	if _city:
		_hull = _encre(Affiche.T)
		_dark = _encre(Affiche.S)
		_strip = _encre(Affiche.O)
		_danger = _encre(Affiche.ROUGE)
		_open = _encre(Affiche.I)
		for i in SEG_COUNT:
			for side in [-1.0, 1.0]:
				var w := Affiche.piece("wagon_g" if side < 0.0 else "wagon_d", "train")
				w.position = Vector3(side * HALF_W, 0, 30.0 - i * SEG_LEN)
				add_child(w)
				_wagons.append(w)
	elif _fairy:
		_hull = Feerie.motif_mat(Color(0.45, 0.82, 0.52), 1.7)
		_dark = Feerie.motif_mat(Color(0.95, 0.74, 0.86), 2.6)
		_strip = Feerie.mat(c[0], 0.9, false)
		_danger = Feerie.mat(c[1], 0.6)
		_open = Feerie.mat(c[2], 0.9)
	else:
		_metal(c)
	for i in SEG_COUNT:
		var s := _segment(i)
		s.position.z = 30.0 - i * SEG_LEN
		add_child(s)
		_segments.append(s)
	# La tranchée monte du sol au début (on voit les murs se dresser).
	_rise = 1.0
	position.y = -30.0


## En Aéropolis un matériau ne sert que d'étiquette : _box choisit le panneau peint correspondant.
func _encre(dose: Color) -> Material:
	var m := StandardMaterial3D.new()
	_doses[m] = dose
	return m


func _metal(c: Array) -> void:
	_hull = StandardMaterial3D.new()
	_hull.albedo_color = Color(0.17, 0.18, 0.22)
	_hull.metallic = 0.35
	_hull.roughness = 0.8
	_dark = StandardMaterial3D.new()
	_dark.albedo_color = Color(0.1, 0.11, 0.14)
	_dark.metallic = 0.8
	_dark.roughness = 0.5
	_strip = Res.glow_mat(c[0], 1.7)
	_danger = Res.glow_mat(c[1], 2.0)
	_open = Res.glow_mat(c[2], 2.2)


func _box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	if _city:
		m.mesh = Affiche.boite(size, _doses[mat])
		m.material_override = Affiche.mat("train")
	else:
		var b := BoxMesh.new()
		b.size = size
		m.mesh = b
		m.material_override = mat
	m.position = pos
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(m)
	return m


## Un module de tranchée : sol, deux murs, nervures, bandes lumineuses, quelques blocs.
func _segment(i: int) -> Node3D:
	var s := Node3D.new()
	var h := TOP_Y - FLOOR_Y
	if _city:
		# Le ballast et les rails d'or ; les murs sont les trains, plus lents (voir _process).
		_box(s, Vector3(HALF_W * 2.0 + 4.0, 0.6, SEG_LEN), Vector3(0, FLOOR_Y - 0.6, 0), _dark)
		for x in [-9.0, -5.0, 5.0, 9.0]:
			_box(s, Vector3(0.3, 0.3, SEG_LEN), Vector3(x, FLOOR_Y - 0.15, 0), _strip)
		for k in 4:
			_box(s, Vector3(HALF_W * 1.7, 0.2, 1.1), Vector3(0, FLOOR_Y - 0.25, (k - 1.5) * 6.0), _hull)
		return s
	_box(s, Vector3(HALF_W * 2.0 + 2.0, 0.6, SEG_LEN), Vector3(0, FLOOR_Y - 0.3, 0), _dark)
	_box(s, Vector3(HALF_W * 2.0, 0.25, 1.2), Vector3(0, FLOOR_Y + 0.1, -SEG_LEN * 0.5 + 0.6), _hull)
	for side in [-1.0, 1.0]:
		_box(s, Vector3(1.0, h + 4.0, SEG_LEN), Vector3(side * (HALF_W + 0.5), FLOOR_Y + (h + 4.0) * 0.5, 0), _hull)
		# Bandes lumineuses le long des murs : elles filent et donnent la vitesse.
		_box(s, Vector3(0.15, 0.3, SEG_LEN * 0.7), Vector3(side * (HALF_W - 0.05), FLOOR_Y + 1.5, 0), _strip)
		_box(s, Vector3(0.15, 0.3, SEG_LEN * 0.7), Vector3(side * (HALF_W - 0.05), TOP_Y - 1.0, 0), _strip)
		if _fairy:
			for k in 5:
				_buisson(s, Vector3(side * (HALF_W + 0.1), [-6.5, -3.0, 1.5, 6.0, 10.5][k], -SEG_LEN * 0.4 + fmod(k * 7.7 + i * 3.1, SEG_LEN * 0.9)), randf_range(1.3, 1.9))
			continue
		# Blocs et conduits sur les murs.
		for k in 2:
			var bz := randf_range(-SEG_LEN * 0.4, SEG_LEN * 0.4)
			var by := randf_range(FLOOR_Y + 3.0, TOP_Y - 3.0)
			var size := Vector3(randf_range(0.8, 2.0), randf_range(1.0, 3.5), randf_range(2.0, 7.0))
			_box(s, size, Vector3(side * (HALF_W - size.x * 0.5), by, bz), _dark if (i + k) % 2 == 0 else _hull)
	return s


func _buisson(parent: Node3D, pos: Vector3, s: float) -> void:
	var b := Feerie.piece("buisson")
	b.position = pos
	b.scale = Vector3(s * 0.8, s, s)
	b.rotation = Vector3(randf() * 0.6, randf() * TAU, 0)
	parent.add_child(b)


func _process(delta: float) -> void:
	time += delta
	# Montée au début, descente à la fin.
	var target := 0.0 if time < duration else -40.0
	position.y = lerpf(position.y, target, clampf(delta * 2.5, 0.0, 1.0))
	var dz := SPEED * delta
	for s in _segments:
		s.position.z += dz
		if s.position.z > 30.0 + SEG_LEN * 0.5:
			s.position.z -= SEG_LEN * SEG_COUNT
	for w in _wagons:
		w.position.z += dz * 0.26
		if w.position.z > 30.0 + SEG_LEN * 0.5:
			w.position.z -= SEG_LEN * SEG_COUNT
	for o in _obstacles.duplicate():
		o.set_meta("prev_z", o.position.z)
		o.position.z += dz
		if o.position.z > 40.0:
			_obstacles.erase(o)
			o.queue_free()
	if time < duration - 3.0:
		_next_obstacle -= delta
		if _next_obstacle <= 0.0:
			_next_obstacle = randf_range(1.5, 2.3)
			_spawn_obstacle()
		_next_cannon -= delta
		if _next_cannon <= 0.0:
			_next_cannon = randf_range(0.9, 1.8)
			var side := -1.0 if randf() < 0.5 else 1.0
			cannon_fire.emit(Vector3(side * (HALF_W - 0.6), randf_range(FLOOR_Y + 2.0, TOP_Y - 2.0), -90.0))
	if time > duration + 2.5 and _obstacles.is_empty():
		finished = true


## Obstacles : 0 = pont bas (passer dessus), 1 = pont haut (passer dessous),
## 2 = porte (passer par l'ouverture), 3 = pilier (contourner).
func _spawn_obstacle() -> void:
	var o := Node3D.new()
	o.position.z = SPAWN_Z
	_kind = (_kind + 1 + randi() % 3) % 4
	var blocks: Array[Rect2] = []
	match _kind:
		0:
			var top := randf_range(-2.5, 0.5)
			blocks.append(Rect2(-HALF_W, FLOOR_Y, HALF_W * 2.0, top - FLOOR_Y))
		1:
			var bottom := randf_range(-0.5, 2.0)
			blocks.append(Rect2(-HALF_W, bottom, HALF_W * 2.0, TOP_Y + 3.0 - bottom))
		2:
			var w := 8.0
			var h := 5.5
			var cx := randf_range(-HALF_W + w * 0.5 + 1.0, HALF_W - w * 0.5 - 1.0)
			var cy := randf_range(-4.0, 3.0)
			var l := cx - w * 0.5
			var r := cx + w * 0.5
			var b := cy - h * 0.5
			var t := cy + h * 0.5
			blocks.append(Rect2(-HALF_W, FLOOR_Y, l + HALF_W, TOP_Y + 3.0 - FLOOR_Y))
			blocks.append(Rect2(r, FLOOR_Y, HALF_W - r, TOP_Y + 3.0 - FLOOR_Y))
			blocks.append(Rect2(l, FLOOR_Y, w, b - FLOOR_Y))
			blocks.append(Rect2(l, t, w, TOP_Y + 3.0 - t))
			# Cadre lumineux autour de l'ouverture.
			_box(o, Vector3(w, 0.25, 0.4), Vector3(cx, b, 1.1), _open)
			_box(o, Vector3(w, 0.25, 0.4), Vector3(cx, t, 1.1), _open)
			_box(o, Vector3(0.25, h, 0.4), Vector3(l, cy, 1.1), _open)
			_box(o, Vector3(0.25, h, 0.4), Vector3(r, cy, 1.1), _open)
		3:
			var px := randf_range(-6.0, 6.0)
			blocks.append(Rect2(px - 2.5, FLOOR_Y, 5.0, TOP_Y + 3.0 - FLOOR_Y))
	for rect in blocks:
		if rect.size.x <= 0.01 or rect.size.y <= 0.01:
			continue
		var c := rect.get_center()
		_box(o, Vector3(rect.size.x, rect.size.y, 2.0), Vector3(c.x, c.y, 0), _hull)
		# Bord lumineux « danger » côté ouverture.
		_box(o, Vector3(rect.size.x, 0.2, 0.3), Vector3(c.x, rect.position.y + rect.size.y, 1.05), _danger)
		_box(o, Vector3(rect.size.x, 0.2, 0.3), Vector3(c.x, rect.position.y, 1.05), _danger)
	if _city:
		# Signaux de voie : filets d'or sur la face, pour lire l'épaisseur de loin.
		for rect in blocks:
			var c := rect.get_center()
			for q in [0.25, 0.5, 0.75]:
				_box(o, Vector3(maxf(rect.size.x - 0.8, 0.2), 0.16, 0.2), Vector3(c.x, rect.position.y + rect.size.y * q, 1.05), _strip)
	if _fairy:
		# Des massifs de fleurs habillent les obstacles, sans dépasser dans l'ouverture.
		for rect in blocks:
			for k in clampi(int(rect.get_area() / 28.0), 1, 7):
				_buisson(o, Vector3(randf_range(rect.position.x + 1.6, maxf(rect.end.x - 1.6, rect.position.x + 1.7)), randf_range(rect.position.y + 1.4, maxf(rect.end.y - 1.6, rect.position.y + 1.5)), 0.6), 0.9)
	o.set_meta("blocks", blocks)
	o.set_meta("prev_z", o.position.z)
	o.set_meta("hit", false)
	add_child(o)
	_obstacles.append(o)


## Rend vrai si le vaisseau (position dans le plan de jeu, rayon) vient de percuter un obstacle.
func check_hit(p: Vector3, r: float) -> bool:
	for o in _obstacles:
		if o.get_meta("hit"):
			continue
		var z0: float = o.get_meta("prev_z")
		var z1: float = o.position.z
		if not (z0 <= p.z + 1.0 and z1 >= p.z - 1.0):
			continue
		for rect in o.get_meta("blocks"):
			var grown: Rect2 = (rect as Rect2).grow(r * 0.6)
			if grown.has_point(Vector2(p.x, p.y - position.y)):
				o.set_meta("hit", true)
				return true
	return false


## Prochain obstacle devant le joueur (pour l'autopilote des captures) : ouverture conseillée.
func safe_point() -> Vector2:
	var best: Node3D = null
	for o in _obstacles:
		if o.position.z < 0.0 and (best == null or o.position.z > best.position.z):
			best = o
	if best == null:
		return Vector2(0, -1)
	for y in [-6.0, -3.0, 0.0, 3.0, 6.0]:
		for x in [0.0, -5.0, 5.0, -8.0, 8.0]:
			var ok := true
			for rect in best.get_meta("blocks"):
				if (rect as Rect2).grow(1.2).has_point(Vector2(x, y)):
					ok = false
					break
			if ok:
				return Vector2(x, y)
	return Vector2(0, -1)
