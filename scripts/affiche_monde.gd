class_name AfficheMonde
extends Node3D
## La ville d'Aéropolis : avenue de laque au-dessus des nuages, gratte-ciel à degrés, colosses qui
## joignent les mains au-dessus de la route, et le Grand Zénith tout au bout. Le défilement est fait
## par la carte graphique (affiche_objet.gdshader) : une vingtaine d'appels de dessin en tout.

const BOUCLE := 1680.0
## Part du décor dessinée selon la qualité graphique (BAS à EXTRA).
const DENSITE := [0.5, 1.0, 1.25, 1.6]
const DEFILENT := ["tour", "geant", "petit", "loin", "nuage", "route", "mer", "confettis"]

var warp := 0.0
var quality := 1
## Pendant le boss, les colosses et le Grand Zénith s'enfoncent dans la brume et la ville pâlit.
var boss := false
## Le titre géant n'avance que pendant la partie (pas derrière l'arsenal).
var en_jeu := true
var _boss_t := 0.0
var _offset := 0.0
var _joueur := Vector3.ZERO
var _look := {}
var _autre := {}
var _bascule := -1.0
var _ville: Node3D
var _titre: MeshInstance3D


func _ready() -> void:
	_plan(Vector2(30, 1700), Vector3(0, -14, -780), _shader("route", preload("res://shaders/affiche_route.gdshader")))
	_plan(Vector2(5000, 4000), Vector3(0, -70, -1500), _shader("mer", preload("res://shaders/affiche_mer.gdshader")))
	_shader("confettis", preload("res://shaders/affiche_confettis.gdshader"))
	var z := Affiche.piece("zenith", "zenith")
	z.position = Vector3(0, -80, -900)
	z.extra_cull_margin = 400.0
	add_child(z)
	_batir()


func _shader(nom: String, sh: Shader) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = sh
	Affiche.register(nom, m)
	return m


func _plan(taille: Vector2, pos: Vector3, m: Material) -> void:
	var p := PlaneMesh.new()
	p.size = taille
	var mi := MeshInstance3D.new()
	mi.mesh = p
	mi.material_override = m
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func set_quality(q: int) -> void:
	if q == quality:
		return
	quality = q
	if _ville != null:
		_batir()


## Ambiance du secteur. autre : celle vers laquelle le boss fera basculer le monde.
func set_look(look: Dictionary, autre: Dictionary) -> void:
	_look = look
	_autre = autre
	_bascule = -1.0
	boss = false
	_boss_t = 0.0
	Affiche.set_look(look)
	_enfoncer(0.0)
	_poser_titre()


## Le matin devient minuit (ou l'inverse) en quatre secondes.
func basculer() -> void:
	if _bascule < 0.0:
		_bascule = 0.0


## Départ par le trou de ver : la ville s'efface, il ne reste que le ciel de nuit.
func quitter(nuit: Dictionary) -> void:
	visible = false
	_bascule = -1.0
	Affiche.set_look(nuit)


## Le nom de la ville, en lettres géantes au-dessus de l'avenue : on passe dessous une seule fois.
func _poser_titre() -> void:
	if _titre == null:
		var t := TextMesh.new()
		t.text = "AÉROPOLIS"
		t.font = ThemeDB.fallback_font
		t.font_size = 96
		t.pixel_size = 0.13
		t.depth = 3.0
		_titre = MeshInstance3D.new()
		_titre.mesh = t
		_titre.material_override = Affiche.dose_mat(Affiche.O, 1.0)
		_titre.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_titre)
	_titre.position = Vector3(0, 24, -560)
	_titre.visible = true


func _batir() -> void:
	if _ville != null:
		_ville.queue_free()
	_ville = Node3D.new()
	add_child(_ville)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var d: float = DENSITE[quality]
	for va in 3:
		for cote in [-1.0, 1.0]:
			var xs := []
			var nb := int(38 * d)
			for k in nb:
				var z := -k * BOUCLE / nb - va * 15.0
				var x := 66.0 + pow(rng.randf(), 1.4) * 420.0
				# Les colosses ont besoin d'espace autour d'eux pour qu'on les voie.
				if absf(fposmod(z + 380.0, 420.0) - 210.0) < 95.0 and x < 175.0:
					x = 175.0 + rng.randf() * 200.0
				xs.append(Transform3D(Basis().scaled(Vector3(1, rng.randf_range(0.8, 1.35), 1)), Vector3(cote * x, -90, z)))
			_multi("tour%d_%s" % [va, "g" if cote < 0 else "d"], "tour", xs)
	for cote in [-1.0, 1.0]:
		var xs := []
		for k in 4:
			xs.append(Transform3D(Basis().scaled(Vector3.ONE * 0.72), Vector3(cote * 66, -25.2, -170 - k * 420)))
		_multi("colosse_%s" % ("g" if cote < 0 else "d"), "geant", xs)
	var la := []
	for k in 35:
		for cote in [-1, 1]:
			la.append(Transform3D(Basis(), Vector3(cote * 17, -14, -k * 48)))
	_multi("lampadaire", "petit", la)
	var di := []
	for k in 6:
		di.append(Transform3D(Basis(Vector3.UP, rng.randf_range(-0.5, 0.5)).scaled(Vector3.ONE * rng.randf_range(0.8, 1.3)),
			Vector3((1.0 if k % 2 == 0 else -1.0) * rng.randf_range(125.0, 260.0), rng.randf_range(70.0, 130.0), -BOUCLE * k / 6.0)))
	_multi("dirigeable_loin", "loin", di)
	var nu := []
	for k in int(40 * d):
		var x := rng.randf_range(35.0, 420.0) * (1.0 if k % 2 == 0 else -1.0)
		nu.append(Transform3D(Basis().scaled(Vector3(1, 1, 1) * rng.randf_range(0.7, 1.5)), Vector3(x, rng.randf_range(-62.0, -34.0), -rng.randf() * BOUCLE)))
	_multi("nuage", "nuage", nu)
	var co := []
	for k in int(200 * d):
		co.append(Transform3D(Basis().scaled(Vector3.ONE * rng.randf_range(0.25, 0.45)), Vector3(rng.randf_range(-45, 45), rng.randf_range(-15, 24), -rng.randf() * 240.0)))
	var mm := _multi("losange", "confettis", co)
	for k in mm.instance_count:
		mm.set_instance_custom_data(k, Color(rng.randf(), rng.randf(), 0, 0))


func _multi(id: String, m: String, xfs: Array) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = m == "confettis"
	mm.mesh = Affiche.mesh(id)
	mm.instance_count = xfs.size()
	for k in xfs.size():
		mm.set_instance_transform(k, xfs[k])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = Affiche.mat(m)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-700, -200, -1800), Vector3(1400, 600, 2000))
	_ville.add_child(mi)
	return mm


func _enfoncer(t: float) -> void:
	var e := smoothstep(0.0, 1.0, t)
	Affiche.param(["geant"], "coupe", e * 230.0)
	Affiche.param(["zenith"], "coupe", e * 300.0)
	Affiche.param(["tour", "petit"], "portee", lerpf(620.0, 380.0, e))


func _process(delta: float) -> void:
	var pas := 60.0 * (1.0 + warp * 8.0) * delta
	# 84000 m : multiple de toutes les périodes du décor, donc aucun saut au retour à zéro.
	_offset = fmod(_offset + pas, 84000.0)
	Affiche.param(DEFILENT, "offset", _offset)
	Affiche.param(["route"], "vite", clampf(warp * 2.0, 0.0, 1.0))
	if _titre.visible and en_jeu:
		_titre.position.z += pas
		if _titre.position.z > 40.0:
			_titre.visible = false
	var cam := get_viewport().get_camera_3d()
	if cam != null:
		_joueur = _joueur.lerp(cam.global_position, clampf(delta * 1.5, 0.0, 1.0))
		Affiche.param(["geant"], "joueur", _joueur)
	var but := 1.0 if boss else 0.0
	if _boss_t != but:
		_boss_t = move_toward(_boss_t, but, delta / 4.0)
		_enfoncer(_boss_t)
	if _bascule >= 0.0 and _bascule < 1.0:
		_bascule = minf(_bascule + delta / 4.0, 1.0)
		Affiche.set_look(Affiche.melange(_look, _autre, smoothstep(0.0, 1.0, _bascule)))
		_enfoncer(_boss_t)
