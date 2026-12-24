class_name RaceCombat
extends Node3D
## Courses de combat : des rangées de boîtes d'armes sur la route. En passer une donne un objet
## au hasard (meilleur quand on est loin derrière) : missile à tête chercheuse, triple laser,
## mine, essaim de mines, bouclier, super turbo, onde de choc. Les rivaux en ramassent aussi
## et s'en servent contre toi. Objet : E / F, bouton Y, Y de la manette VR gauche, bouton OBJET au doigt.

const MINE_MODEL := preload("res://assets/models/enemy_mine.glb")
const ITEMS := {
	"missile": {"name": "MISSILE", "color": Color(1.0, 0.3, 0.2)},
	"laser": {"name": "TRIPLE LASER", "color": Color(0.3, 0.9, 1.0)},
	"mine": {"name": "MINE", "color": Color(1.0, 0.6, 0.1)},
	"essaim": {"name": "ESSAIM DE MINES", "color": Color(1.0, 0.45, 0.1)},
	"bouclier": {"name": "BOUCLIER", "color": Color(0.35, 0.6, 1.0)},
	"turbo": {"name": "SUPER TURBO", "color": Color(0.3, 1.0, 0.5)},
	"onde": {"name": "ONDE DE CHOC", "color": Color(0.8, 0.4, 1.0)},
}
## Chances selon la place : devant (1-2), au milieu (3-4), derrière (5-6).
const ODDS := [
	{"mine": 30, "laser": 30, "bouclier": 20, "missile": 12, "essaim": 8},
	{"missile": 30, "laser": 20, "turbo": 18, "mine": 14, "bouclier": 12, "essaim": 6},
	{"turbo": 30, "missile": 28, "onde": 20, "bouclier": 12, "essaim": 10},
]
const BOX_RESPAWN := 3.0
const BOX_ROW := [-8.4, -2.8, 2.8, 8.4]

var race: Race
## Boîtes : {d, off, node, wait}
var boxes: Array = []
## Projectiles : {kind, d, off, speed, owner, target, node, life}
var shots: Array = []
## Mines : {d, off, node, owner, safe}
var mines: Array = []
var _box_mat: StandardMaterial3D
var _spin := 0.0


func build() -> void:
	_box_mat = StandardMaterial3D.new()
	_box_mat.albedo_color = Color(1.0, 0.85, 0.3, 0.8)
	_box_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_box_mat.emission_enabled = true
	_box_mat.emission = Color(1.0, 0.6, 0.2)
	_box_mat.emission_energy_multiplier = 3.0
	_box_mat.rim_enabled = true
	var rows: int = int(race.def.get("boxes", 4) * Race.SCALE)
	for r in rows:
		var d := race.length * (r + 0.55) / rows
		for x in BOX_ROW:
			var off := Vector2(x * 0.75, -4.0) if race.style == "tube" else Vector2(x, 3.2)
			var node := Node3D.new()
			add_child(node)
			node.global_transform = Transform3D(race.frame(d).basis, race.point(d, off))
			var cube := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(2.0, 2.0, 2.0)
			cube.mesh = bm
			cube.material_override = _box_mat
			cube.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			node.add_child(cube)
			var halo := MeshInstance3D.new()
			var hq := QuadMesh.new()
			hq.size = Vector2(5.0, 5.0)
			halo.mesh = hq
			halo.material_override = Res.additive_mat(Color(1.0, 0.7, 0.25))
			node.add_child(halo)
			var q := Label3D.new()
			q.text = "?"
			q.font_size = 96
			q.pixel_size = 0.02
			q.outline_size = 16
			q.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			q.no_depth_test = false
			node.add_child(q)
			boxes.append({"d": d, "off": off, "node": node, "cube": cube, "wait": 0.0})


func _place_group(place: int) -> int:
	return 0 if place <= 2 else (1 if place <= 4 else 2)


func _roll(place: int) -> String:
	var odds: Dictionary = ODDS[_place_group(place)]
	var total := 0
	for k in odds:
		total += odds[k]
	var r := randi() % total
	for k in odds:
		r -= odds[k]
		if r < 0:
			return k
	return "missile"


## Distance et écart d'un vaisseau : -1 = joueur, 0..4 = rivaux.
func ship_dist(i: int) -> float:
	return race.dist if i < 0 else float(race.rivals[i]["dist"])


func ship_off(i: int) -> Vector2:
	return race.offset if i < 0 else race.rivals[i]["off"]


func ship_place(i: int) -> int:
	var d := ship_dist(i)
	var p := 1
	for k in range(-1, race.rivals.size()):
		if k != i and ship_dist(k) > d:
			p += 1
	return p


## Le vaisseau juste devant (dans les 900 unités), ou -2 s'il n'y en a pas.
func ship_ahead(i: int) -> int:
	var d := ship_dist(i)
	var best := -2
	var bd := 900.0
	for k in range(-1, race.rivals.size()):
		if k == i:
			continue
		var g := ship_dist(k) - d
		if g > 2.0 and g < bd:
			bd = g
			best = k
	return best


func update(delta: float, player_prev: float, use_item: bool, ev: Dictionary) -> void:
	_spin += delta * 2.0
	# Boîtes : elles tournent ; ramassées, elles réapparaissent un peu plus tard.
	for b in boxes:
		if b["wait"] > 0.0:
			b["wait"] -= delta
			if b["wait"] <= 0.0:
				b["node"].visible = true
		(b["cube"] as MeshInstance3D).rotation = Vector3(_spin * 0.7, _spin, 0)
	for b in boxes:
		if b["wait"] > 0.0:
			continue
		if race._crossed(player_prev, race.dist, b["d"]) and _touches(race.offset, b["off"]):
			_take(b)
			if race.item == "":
				race.item = _roll(race.rank())
				ev["item"] = race.item
	for i in race.rivals.size():
		var rv: Dictionary = race.rivals[i]
		var prev: float = rv.get("prev", rv["dist"])
		rv["prev"] = rv["dist"]
		for b in boxes:
			if b["wait"] <= 0.0 and race._crossed(prev, rv["dist"], b["d"]) and _touches(rv["off"], b["off"]):
				_take(b)
				if rv["item"] == "":
					rv["item"] = _roll(ship_place(i))
					rv["item_t"] = randf_range(0.8, 4.0)
		# Les rivaux se servent de leurs objets après un petit moment.
		if rv["item"] != "" and race.phase != "countdown":
			rv["item_t"] -= delta
			if rv["item_t"] <= 0.0:
				var it: String = rv["item"]
				rv["item"] = ""
				use(i, it, ev)
		_mine_check(i, prev, rv["dist"], ev)
	if use_item and race.item != "":
		var it := race.item
		race.item = ""
		use(-1, it, ev)
	_mine_check(-1, player_prev, race.dist, ev)
	_update_shots(delta, ev)


## Une boîte se ramasse si on passe à côté (même un peu au-dessus ou en dessous).
func _touches(o: Vector2, box: Vector2) -> bool:
	return absf(o.x - box.x) < 2.9 and absf(o.y - box.y) < 4.5


## Rangée de boîtes juste devant (pour l'autopilote) : la boîte la plus proche.
func box_ahead(d: float, off: Vector2) -> Variant:
	var best = null
	var bd := 220.0
	for b in boxes:
		if b["wait"] > 0.0:
			continue
		var a := fposmod(b["d"] - fposmod(d, race.length), race.length)
		if a < bd + 1.0:
			if best == null or a < bd - 1.0 or off.distance_to(b["off"]) < off.distance_to(best):
				bd = a
				best = b["off"]
	return best


func _take(b: Dictionary) -> void:
	b["wait"] = BOX_RESPAWN
	b["node"].visible = false
	_sfx("powerup", b["node"].global_position, -6.0, 1.3, 0.05)


## Utilise un objet (owner -1 = joueur).
func use(owner: int, it: String, ev: Dictionary) -> void:
	var pos := race.point(ship_dist(owner), ship_off(owner))
	if owner < 0:
		ev["used"] = it
	match it:
		"missile":
			var tgt := ship_ahead(owner)
			_shot("missile", owner, tgt, ship_off(owner), 230.0, 7.0)
			_sfx("missile", pos, 0.0, 0.9)
		"laser":
			for k in 3:
				_shot("laser", owner, -2, ship_off(owner) + Vector2((k - 1) * 1.6, 0), 420.0, 2.2)
			_sfx("laser_heavy", pos, -2.0)
		"mine":
			_mine(owner, ship_dist(owner) - 8.0, ship_off(owner))
		"essaim":
			for k in 3:
				var o := race.clamp_offset(ship_off(owner) + Vector2((k - 1) * 5.0, 0))[0] as Vector2
				_mine(owner, ship_dist(owner) - 8.0 - k * 4.0, o)
		"bouclier":
			if owner < 0:
				race.shield_t = 7.0
			else:
				race.rivals[owner]["shield"] = 7.0
			_sfx("powerup_shield", pos, -2.0)
		"turbo":
			if owner < 0:
				race.boost_kick = 280.0
				race.turbo = 100.0
			else:
				race.rivals[owner]["kick"] = 260.0
			_sfx("whoosh", pos, 3.0, 0.8)
		"onde":
			# Tous ceux qui sont devant, jusqu'à 700 unités, sont secoués.
			var d := ship_dist(owner)
			for k in range(-1, race.rivals.size()):
				if k == owner:
					continue
				var g := ship_dist(k) - d
				if g > 0.0 and g < 700.0:
					_hit(k, owner, ev)
			_fx(pos, 2.5, Color(2.0, 1.0, 3.5))
			_sfx("explosion_big", pos, -2.0, 1.4)
			if owner >= 0 and race.dist - d > 0.0 and race.dist - d < 700.0:
				ev["onde"] = race.rivals[owner]["name"]


func _shot(kind: String, owner: int, target: int, off: Vector2, extra: float, life: float) -> void:
	var node := MeshInstance3D.new()
	var bm := BoxMesh.new()
	var col: Color = ITEMS["missile" if kind == "missile" else "laser"]["color"]
	if kind == "missile":
		bm.size = Vector3(0.5, 0.5, 2.2)
		var trail := MeshInstance3D.new()
		var tq := QuadMesh.new()
		tq.size = Vector2(1.6, 1.6)
		trail.mesh = tq
		trail.material_override = Res.additive_mat(col * 1.5)
		trail.position = Vector3(0, 0, 1.4)
		node.add_child(trail)
	else:
		bm.size = Vector3(0.2, 0.2, 6.0)
	node.mesh = bm
	node.material_override = Res.glow_mat(col, 3.0)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	var spd: float = (race.speed + race.boost_kick) if owner < 0 else float(race.rivals[owner]["speed"])
	shots.append({"kind": kind, "d": ship_dist(owner) + 3.0, "off": off, "speed": spd + extra, "owner": owner,
		"target": target, "node": node, "life": life})


func _mine(owner: int, d: float, off: Vector2) -> void:
	var node: Node3D = MINE_MODEL.instantiate()
	add_child(node)
	node.global_transform = Transform3D(race.frame(d).basis, race.point(d, off))
	var glow := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(3.0, 3.0)
	glow.mesh = q
	glow.material_override = Res.additive_mat(Color(1.0, 0.4, 0.1))
	node.add_child(glow)
	mines.append({"d": d, "off": off, "node": node, "owner": owner, "safe": 1.5})
	_sfx("deny", node.global_position, -4.0, 0.6)


func _mine_check(i: int, prev: float, cur: float, ev: Dictionary) -> void:
	for m in mines.duplicate():
		if m["owner"] == i and m["safe"] > 0.0:
			continue
		if race._crossed(prev, cur, m["d"]) and ship_off(i).distance_to(m["off"]) < 2.6:
			_boom(m["node"].global_position)
			m["node"].queue_free()
			mines.erase(m)
			_hit(i, m["owner"], ev)


func _update_shots(delta: float, ev: Dictionary) -> void:
	for m in mines:
		m["safe"] -= delta
		(m["node"] as Node3D).rotate_object_local(Vector3.UP, delta * 2.0)
	for s in shots.duplicate():
		s["life"] -= delta
		var prev: float = s["d"]
		s["d"] += s["speed"] * delta
		var off: Vector2 = s["off"]
		if s["kind"] == "missile" and s["target"] > -2:
			# Tête chercheuse : elle rejoint la ligne de sa cible.
			off = off.move_toward(ship_off(s["target"]), 30.0 * delta)
			s["off"] = off
		var node: Node3D = s["node"]
		node.global_transform = Transform3D(race.frame(s["d"]).basis, race.point(s["d"], off))
		var done: bool = s["life"] <= 0.0
		for k in range(-1, race.rivals.size()):
			if done or k == s["owner"]:
				continue
			if s["kind"] == "missile" and s["target"] > -2 and k != s["target"]:
				continue
			var sd := ship_dist(k)
			if prev <= sd + 1.5 and s["d"] >= sd - 1.5 and off.distance_to(ship_off(k)) < (3.0 if s["kind"] == "missile" else 2.2):
				_boom(race.point(sd, ship_off(k)))
				_hit(k, s["owner"], ev)
				done = true
		if done:
			node.queue_free()
			shots.erase(s)


func _boom(pos: Vector3) -> void:
	_fx(pos, 1.1)
	_sfx("explosion", pos, 0.0)


## Un vaisseau est touché ; on prévient l'écran (joueur touché, rival touché par le joueur).
func _hit(i: int, by: int, ev: Dictionary) -> void:
	if i < 0:
		if race.hit_player():
			ev["player_hit"] = race.rivals[by]["name"] if by >= 0 else ""
		else:
			ev["blocked"] = true
	else:
		if race.hit_rival(i) and by < 0:
			var names: Array = ev.get("touched", [])
			names.append(race.rivals[i]["name"])
			ev["touched"] = names


func _sfx(name: String, pos: Vector3, vol: float = 0.0, pitch: float = 1.0, gap: float = 0.0) -> void:
	if race.game != null:
		race.game.audio.play_at(name, pos, vol, pitch, gap)


func _fx(pos: Vector3, size: float, color: Color = Color(3.5, 1.6, 0.5)) -> void:
	if race.game != null:
		Fx.explosion(race.game.actors, pos, size, color)
