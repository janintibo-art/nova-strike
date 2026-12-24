class_name Specials
extends Node3D
## Armes spéciales : on en choisit une avant chaque secteur (écran ARSENAL).
## Une jauge d'énergie se remplit toute seule ; pleine, la touche spéciale déclenche l'arme.
##   laser  : rayon continu qui perce tout pendant 5 s
##   bombe  : une bombe part devant et souffle tout dans un grand rayon
##   drones : trois drones d'attaque tournent autour du vaisseau et tirent 10 s
##   miroir : bouclier réflecteur 5 s, les tirs ennemis repartent vers l'ennemi

const LIST := [
	{"id": "laser", "name": "LASER CONTINU", "short": "Perce tout pendant 5 s",
		"desc": "Un rayon fin et continu part du nez du vaisseau : il traverse les ennemis et efface les tirs qu'il touche.",
		"color": Color(0.3, 0.9, 1.0)},
	{"id": "bombe", "name": "BOMBE À FUSION", "short": "Souffle tout devant",
		"desc": "Une bombe file droit devant et explose : gros dégâts dans un grand rayon, et tous les tirs ennemis proches disparaissent.",
		"color": Color(1.0, 0.55, 0.15)},
	{"id": "drones", "name": "DRONES D'ATTAQUE", "short": "3 drones pendant 10 s",
		"desc": "Trois drones tournent autour du vaisseau et tirent tout seuls sur l'ennemi le plus proche pendant 10 secondes.",
		"color": Color(1.0, 0.35, 0.85)},
	{"id": "miroir", "name": "BOUCLIER RÉFLECTEUR", "short": "Renvoie les tirs 5 s",
		"desc": "Une bulle dorée entoure le vaisseau pendant 5 secondes : les tirs ennemis rebondissent dessus et repartent vers l'ennemi.",
		"color": Color(1.0, 0.85, 0.3)},
]
const RECHARGE := 9.0
const DURATION := {"laser": 5.0, "bombe": 0.0, "drones": 10.0, "miroir": 5.0}

var game: Node
var current := ""
var energy := 100.0
var active := 0.0
var _beam: MeshInstance3D
var _bubble: MeshInstance3D
var _drones: Array[Node3D] = []
var _drone_cd := 0.0
var _bomb: Node3D
var _bomb_time := 0.0
var _hum := 0.0


static func index_of(id: String) -> int:
	for i in LIST.size():
		if LIST[i]["id"] == id:
			return i
	return 0


static func info(id: String) -> Dictionary:
	return LIST[index_of(id)]


func select(id: String) -> void:
	stop()
	current = id
	energy = 100.0


func is_charged() -> bool:
	return current != "" and energy >= 100.0 and active <= 0.0 and _bomb == null


## Déclenche l'arme si la jauge est pleine.
func trigger() -> bool:
	if not is_charged():
		return false
	energy = 0.0
	active = DURATION[current]
	var p: Node3D = game.player
	match current:
		"laser":
			_make_beam()
			game.audio.play_at("beam", p.global_position, -6.0, 1.5)
		"bombe":
			_bomb = Node3D.new()
			var core := MeshInstance3D.new()
			core.mesh = Res.sphere(0.6)
			core.material_override = Res.glow_mat(Color(1.0, 0.6, 0.2), 3.0)
			_bomb.add_child(core)
			_bomb.position = p.global_position + Vector3(0, 0, -3.0)
			game.actors.add_child(_bomb)
			_bomb_time = 0.0
			game.audio.play_at("missile", p.global_position, -2.0, 0.6)
		"drones":
			for k in 3:
				var d := MeshInstance3D.new()
				var m := PrismMesh.new()
				m.size = Vector3(0.9, 1.3, 0.4)
				d.mesh = m
				d.material_override = Affiche.plat(Affiche.TURQUOISE, 0.05) if Affiche.on else Res.glow_mat(Color(1.0, 0.35, 0.85), 2.6)
				d.rotation.x = -PI / 2.0
				d.position = p.global_position
				game.actors.add_child(d)
				_drones.append(d)
			game.audio.play_ui("powerup_weapon", -4.0, 0.8)
		"miroir":
			_bubble = MeshInstance3D.new()
			var sm := SphereMesh.new()
			sm.radius = 2.8
			sm.height = 5.6
			sm.radial_segments = 48
			sm.rings = 24
			_bubble.mesh = sm
			_bubble.material_override = _bubble_mat()
			_bubble.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			p.add_child(_bubble)
			game.audio.play_ui("powerup_shield", -2.0, 0.8)
	game.rumble(0.5, 0.3)
	return true


## Arrête tout (fin de partie, changement d'arme, trou de ver).
func stop() -> void:
	active = 0.0
	if _beam != null:
		_beam.queue_free()
		_beam = null
	if _bubble != null:
		_bubble.queue_free()
		_bubble = null
	for d in _drones:
		d.queue_free()
	_drones.clear()
	if _bomb != null:
		_bomb.queue_free()
		_bomb = null


func update(delta: float) -> void:
	if current == "":
		return
	if active <= 0.0 and _bomb == null:
		energy = minf(100.0, energy + RECHARGE * delta)
	if _bomb != null:
		_update_bomb(delta)
	if active <= 0.0:
		return
	active -= delta
	match current:
		"laser": _update_laser(delta)
		"drones": _update_drones(delta)
		"miroir": _update_mirror(delta)
	if active <= 0.0:
		stop()


# ------------------------------------------------------------------ laser
func _make_beam() -> void:
	# Coeur blanc-bleu et halo plus large autour.
	_beam = MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 0.22
	c.bottom_radius = 0.22
	c.height = 150.0
	c.radial_segments = 10
	_beam.mesh = c
	_beam.material_override = _glow_line(Color(1.2, 1.8, 2.2))
	_beam.rotation.x = -PI / 2.0
	_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var halo := MeshInstance3D.new()
	var hc := CylinderMesh.new()
	hc.top_radius = 0.7
	hc.bottom_radius = 0.7
	hc.height = 150.0
	hc.radial_segments = 12
	halo.mesh = hc
	halo.material_override = _glow_line(Color(0.08, 0.35, 0.6))
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_beam.add_child(halo)
	game.actors.add_child(_beam)


## Matière lumineuse additive pour le rayon (sans le mode « face caméra » des particules).
static func _glow_line(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = color
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


func _update_laser(delta: float) -> void:
	var from: Vector3 = game.player.muzzle(0.0)
	_beam.position = from + Vector3(0, 0, -75.0)
	var w := 1.0 + sin(Time.get_ticks_msec() * 0.05) * 0.25
	_beam.scale = Vector3(w, 1.0, w)
	for e in game.enemies.duplicate():
		if e.position.z < from.z and Vector2(e.position.x - from.x, e.position.y - from.y).length() < e.radius + 0.6:
			if randf() < 0.3:
				Fx.sparks(game.actors, Vector3(from.x, from.y, e.position.z + e.radius * 0.5), Color(1.5, 3.0, 4.0))
			if e.hit(45.0 * delta):
				game._kill_enemy(e)
	for s in game.enemy_shots.duplicate():
		if s.position.z < from.z and Vector2(s.position.x - from.x, s.position.y - from.y).length() < 1.0:
			game.enemy_shots.erase(s)
			s.queue_free()
	_hum -= delta
	if _hum <= 0.0:
		_hum = 0.5
		game.rumble(0.25, 0.5)


# ------------------------------------------------------------------ bombe
func _update_bomb(delta: float) -> void:
	_bomb_time += delta
	_bomb.position += Vector3(0, 0, -70.0) * delta
	_bomb.rotation += Vector3(4, 3, 0) * delta
	if _bomb_time < 0.6:
		return
	var at := _bomb.position
	_bomb.queue_free()
	_bomb = null
	Fx.explosion(game.actors, at, 6.0, Color(4.0, 2.0, 0.6))
	for i in 6:
		var off := Vector3(randf_range(-1, 1), randf_range(-0.6, 0.6), randf_range(-1, 1)) * 9.0
		get_tree().create_timer(0.06 * i).timeout.connect(func(): Fx.explosion(game.actors, at + off, 2.2))
	game.audio.play_at("explosion_big", at, 6.0, 0.8)
	game.hud.flash(0.5, Color(1.0, 0.7, 0.3))
	game._shake = 0.7
	game.rumble(0.9, 0.5)
	for e in game.enemies.duplicate():
		if e.global_position.distance_to(at) < 16.0 + e.radius:
			if e.hit(70.0):
				game._kill_enemy(e)
	for s in game.enemy_shots.duplicate():
		if s.position.distance_to(at) < 22.0:
			game.enemy_shots.erase(s)
			s.queue_free()


# ------------------------------------------------------------------ drones
func _update_drones(delta: float) -> void:
	var p: Vector3 = game.player.global_position
	var t := Time.get_ticks_msec() * 0.003
	for k in _drones.size():
		var a := t + TAU * k / _drones.size()
		var goal := p + Vector3(cos(a) * 3.6, sin(a) * 2.0 + 0.6, 0.5)
		_drones[k].position = _drones[k].position.lerp(goal, clampf(delta * 10.0, 0.0, 1.0))
	_drone_cd -= delta
	if _drone_cd > 0.0:
		return
	_drone_cd = 0.3
	var target: Node3D = game._nearest_enemy()
	for d in _drones:
		var dir := Vector3(0, 0, -1)
		if target != null:
			dir = (target.global_position - d.position).normalized()
		game._add_shot(d.position + dir * 0.8, dir * 150.0, 1.2, Color(1.0, 0.4, 0.9))


# ------------------------------------------------------------------ bouclier réflecteur
static var _bubble_material: ShaderMaterial


## Bulle dorée : transparente au centre, lumineuse sur le bord, avec des hexagones qui ondulent.
static func _bubble_mat() -> ShaderMaterial:
	if _bubble_material == null:
		var sh := Shader.new()
		sh.code = """shader_type spatial;
render_mode unshaded, blend_add, cull_back, depth_draw_never, shadows_disabled;
uniform vec3 col : source_color = vec3(1.0, 0.75, 0.25);
void fragment() {
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
	vec2 uv = UV * vec2(24.0, 12.0);
	vec2 g = abs(fract(uv + vec2(0.0, TIME * 0.6)) - 0.5);
	float hex = smoothstep(0.42, 0.5, max(g.x, g.y));
	float pulse = 0.75 + 0.25 * sin(TIME * 9.0);
	ALBEDO = col * (rim * 1.6 + hex * 0.25) * pulse;
}
"""
		_bubble_material = ShaderMaterial.new()
		_bubble_material.shader = sh
	return _bubble_material
func _update_mirror(_delta: float) -> void:
	var p: Vector3 = game.player.global_position
	for s in game.enemy_shots.duplicate():
		if s.position.distance_to(p) < 3.4:
			var at: Vector3 = s.position
			game.enemy_shots.erase(s)
			s.queue_free()
			var target: Node3D = game._nearest_enemy()
			var dir := Vector3(0, 0, -1)
			if target != null:
				dir = (target.global_position - at).normalized()
			game._add_shot(at, dir * 120.0, 4.0, Color(1.0, 0.85, 0.3))
			Fx.sparks(game.actors, at, Color(4, 3, 1))
			game.audio.play_at("hit", at, -10.0, 1.6, 0.05)
