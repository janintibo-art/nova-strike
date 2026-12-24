class_name SpaceEnv
extends Node3D
## Décor spatial : ciel procédural, soleil, planètes lointaines,
## astéroïdes de fond et poussière qui défile pour donner la vitesse.
## Quatre secteurs aux ambiances différentes, qu'on change avec apply_sector().

const SKY_SHADER := preload("res://shaders/space_sky.gdshader")
const PLANET_SHADER := preload("res://shaders/planet.gdshader")
const ATMO_SHADER := preload("res://shaders/atmosphere.gdshader")
const RING_SHADER := preload("res://shaders/ring.gdshader")
const ASTEROID_SCENE := preload("res://assets/models/asteroid.glb")
const ABYSS_SHADER := preload("res://shaders/abyss.gdshader")
const DISK_SHADER := preload("res://shaders/blackhole_disk.gdshader")
const WORLD_SKY_SHADER := preload("res://shaders/world_sky.gdshader")
## Premier décor « monde » (après le trou noir) dans SECTORS.
const FIRST_WORLD := 4
## Premier décor de Luméria, la planète féerique, dans SECTORS.
const FIRST_FAIRY := 6
## Premier décor d'Aéropolis, la cité-affiche, dans SECTORS.
const FIRST_CITY := 8
const CITY_SKY := preload("res://shaders/affiche_ciel.gdshader")
const FAIRY_SKY := preload("res://shaders/feerie_ciel.gdshader")
## Couleurs de l'abîme par secteur : fond, nuages, lueur (couche haute puis couche basse).
const ABYSS := [
	[Color(0.06, 0.02, 0.14), Color(0.55, 0.38, 0.8), Color(1.0, 0.55, 0.9), Color(0.02, 0.05, 0.2), Color(0.2, 0.3, 0.9), Color(0.4, 0.8, 1.0)],
	[Color(0.02, 0.1, 0.12), Color(0.45, 0.75, 0.75), Color(1.0, 0.9, 0.5), Color(0.02, 0.08, 0.06), Color(0.1, 0.45, 0.35), Color(0.6, 1.0, 0.7)],
	[Color(0.12, 0.02, 0.01), Color(0.75, 0.3, 0.12), Color(1.0, 0.7, 0.2), Color(0.2, 0.02, 0.0), Color(0.9, 0.2, 0.02), Color(1.0, 0.85, 0.3)],
	[Color(0.05, 0.0, 0.08), Color(0.5, 0.15, 0.6), Color(1.0, 0.6, 1.0), Color(0.08, 0.0, 0.05), Color(0.6, 0.05, 0.3), Color(1.0, 0.4, 0.7)],
	[Color(0.05, 0.0, 0.08), Color(0.5, 0.15, 0.6), Color(1.0, 0.6, 1.0), Color(0.08, 0.0, 0.05), Color(0.6, 0.05, 0.3), Color(1.0, 0.4, 0.7)],
	[Color(0.05, 0.0, 0.08), Color(0.5, 0.15, 0.6), Color(1.0, 0.6, 1.0), Color(0.08, 0.0, 0.05), Color(0.6, 0.05, 0.3), Color(1.0, 0.4, 0.7)],
	[Color(0.3, 0.2, 0.5), Color(1.0, 0.8, 0.9), Color(1.0, 0.9, 0.7), Color(0.2, 0.2, 0.5), Color(0.6, 0.6, 1.0), Color(0.8, 1.0, 0.9)],
	[Color(0.05, 0.02, 0.15), Color(0.4, 0.3, 0.8), Color(1.0, 0.7, 1.0), Color(0.03, 0.02, 0.15), Color(0.3, 0.2, 0.7), Color(0.5, 1.0, 0.9)],
	[Color(0.3, 0.3, 0.25), Color(1.0, 0.9, 0.7), Color(1.0, 0.9, 0.6), Color(0.2, 0.3, 0.3), Color(0.5, 0.7, 0.65), Color(1.0, 0.9, 0.6)],
	[Color(0.03, 0.05, 0.15), Color(0.2, 0.3, 0.55), Color(1.0, 0.85, 0.5), Color(0.02, 0.04, 0.12), Color(0.15, 0.25, 0.5), Color(1.0, 0.85, 0.5)],
]

## Les trois secteurs. Couleurs du ciel, soleil, lumière d'ambiance, planètes, poussière.
const SECTORS := [
	{
		"name": "NÉBULEUSE D'ORION",
		"nebula": [Color(0.40, 0.06, 0.55), Color(0.02, 0.30, 0.60), Color(0.90, 0.35, 0.12)],
		"nebula_strength": 0.55,
		"galaxy": Vector3(0.35, 0.9, 0.25),
		"sun_dir": Vector3(-0.55, 0.32, -1.0),
		"sun_color": Color(1.0, 0.9, 0.78),
		"sun_sky": Color(1.0, 0.85, 0.65),
		"sun_energy": 1.6,
		"ambient": Color(0.16, 0.18, 0.3),
		"fill": Color(0.35, 0.5, 1.0),
		"dust": Color(0.7, 0.8, 1.0, 0.55),
		"rocks": 26,
		"planets": [
			{"r": 260.0, "pos": Vector3(-560, -330, -1500), "atmo": Color(0.3, 0.6, 1.0), "ai": 3.0,
				"p": {"color_low": Color(0.03, 0.12, 0.38), "color_mid": Color(0.18, 0.38, 0.16),
					"color_high": Color(0.62, 0.52, 0.38), "seed": 2.0, "detail": 2.6, "night_strength": 0.7}},
			{"r": 420.0, "pos": Vector3(1500, 640, -3000), "atmo": Color(1.0, 0.7, 0.4), "ai": 1.6, "ring": Color(0.85, 0.7, 0.5),
				"p": {"color_low": Color(0.55, 0.3, 0.14), "color_mid": Color(0.9, 0.72, 0.48),
					"color_high": Color(1.0, 0.92, 0.8), "gas_giant": true, "seed": 5.0, "detail": 1.5}},
			{"r": 70.0, "pos": Vector3(420, -60, -2100), "atmo": Color(1.0, 0.45, 0.3), "ai": 1.2,
				"p": {"color_low": Color(0.35, 0.1, 0.06), "color_mid": Color(0.6, 0.25, 0.12),
					"color_high": Color(0.85, 0.6, 0.45), "seed": 9.0, "detail": 4.0}},
		],
	},
	{
		"name": "CEINTURE DE KEPLER",
		"nebula": [Color(0.05, 0.35, 0.35), Color(0.55, 0.45, 0.1), Color(0.1, 0.6, 0.4)],
		"nebula_strength": 0.45,
		"galaxy": Vector3(-0.6, 0.7, 0.3),
		"sun_dir": Vector3(0.65, 0.45, -1.0),
		"sun_color": Color(1.0, 0.95, 0.85),
		"sun_sky": Color(1.0, 0.95, 0.8),
		"sun_energy": 1.8,
		"ambient": Color(0.14, 0.22, 0.22),
		"fill": Color(0.4, 0.8, 0.7),
		"dust": Color(0.9, 0.85, 0.6, 0.6),
		"rocks": 60,
		"planets": [
			{"r": 900.0, "pos": Vector3(-900, -1150, -2600), "atmo": Color(0.6, 0.9, 1.0), "ai": 2.0, "ring": Color(0.75, 0.72, 0.65),
				"p": {"color_low": Color(0.25, 0.35, 0.45), "color_mid": Color(0.6, 0.72, 0.78),
					"color_high": Color(0.95, 0.97, 1.0), "gas_giant": true, "seed": 3.0, "detail": 1.2}},
			{"r": 110.0, "pos": Vector3(700, 380, -2200), "atmo": Color(0.9, 0.8, 0.5), "ai": 1.0,
				"p": {"color_low": Color(0.3, 0.28, 0.25), "color_mid": Color(0.55, 0.5, 0.42),
					"color_high": Color(0.85, 0.82, 0.75), "seed": 12.0, "detail": 5.0}},
		],
	},
	{
		"name": "GÉANTE ROUGE",
		"nebula": [Color(0.6, 0.08, 0.04), Color(0.35, 0.05, 0.25), Color(1.0, 0.55, 0.1)],
		"nebula_strength": 0.8,
		"galaxy": Vector3(0.1, 0.95, -0.3),
		"sun_dir": Vector3(0.15, 0.12, -1.0),
		"sun_color": Color(1.0, 0.55, 0.3),
		"sun_sky": Color(1.0, 0.35, 0.12),
		"sun_energy": 2.2,
		"ambient": Color(0.3, 0.12, 0.1),
		"fill": Color(0.8, 0.3, 0.5),
		"dust": Color(1.0, 0.6, 0.3, 0.6),
		"rocks": 18,
		"planets": [
			{"r": 380.0, "pos": Vector3(1250, -420, -2000), "atmo": Color(1.0, 0.35, 0.1), "ai": 3.5,
				"p": {"color_low": Color(0.08, 0.02, 0.01), "color_mid": Color(0.25, 0.06, 0.02),
					"color_high": Color(1.0, 0.45, 0.05), "seed": 21.0, "detail": 3.0, "night_strength": 2.5,
					"night_lights": Color(1.0, 0.35, 0.05)}},
			{"r": 140.0, "pos": Vector3(-900, 420, -2400), "atmo": Color(0.9, 0.5, 0.8), "ai": 1.5,
				"p": {"color_low": Color(0.3, 0.12, 0.25), "color_mid": Color(0.55, 0.3, 0.4),
					"color_high": Color(0.9, 0.7, 0.75), "gas_giant": true, "seed": 17.0, "detail": 2.0}},
		],
	},
	{
		# Dernier secteur : le coeur de la galaxie, dominé par un trou noir.
		"name": "LE NOYAU",
		"nebula": [Color(0.5, 0.05, 0.45), Color(0.15, 0.02, 0.4), Color(1.0, 0.75, 0.9)],
		"nebula_strength": 0.7,
		"galaxy": Vector3(0.1, 1.0, 0.15),
		"sun_dir": Vector3(0.45, 0.28, -1.0),
		"sun_color": Color(1.0, 0.82, 0.95),
		"sun_sky": Color(0.9, 0.6, 1.0),
		"sun_energy": 1.5,
		"ambient": Color(0.2, 0.12, 0.26),
		"fill": Color(0.9, 0.35, 0.8),
		"dust": Color(1.0, 0.7, 1.0, 0.6),
		"rocks": 34,
		"planets": [
			{"r": 320.0, "pos": Vector3(-1100, -420, -2300), "atmo": Color(0.8, 0.3, 1.0), "ai": 2.4,
				"p": {"color_low": Color(0.05, 0.02, 0.06), "color_mid": Color(0.2, 0.1, 0.22),
					"color_high": Color(0.55, 0.4, 0.6), "seed": 31.0, "detail": 3.2, "night_strength": 1.8,
					"night_lights": Color(0.8, 0.3, 1.0)}},
		],
	},
	{
		# Au-delà du trou noir : le monde d'Élysion, au coucher du soleil.
		"name": "OCÉAN D'ÉLYSION",
		"nebula": [Color(0, 0, 0), Color(0, 0, 0), Color(0, 0, 0)],
		"nebula_strength": 0.0,
		"galaxy": Vector3(0, 1, 0),
		"sun_dir": Vector3(0.25, 0.07, -1.0),
		"sun_color": Color(1.0, 0.68, 0.45),
		"sun_sky": Color(1.0, 0.7, 0.4),
		"sun_energy": 1.4,
		"ambient": Color(0.38, 0.26, 0.32),
		"fill": Color(0.4, 0.5, 1.0),
		"dust": Color(1.0, 0.9, 0.8, 0.25),
		"rocks": 0,
		"planets": [],
		"world": {
			"zenith": Color(0.1, 0.08, 0.3), "horizon": Color(1.0, 0.42, 0.25), "sun": Color(1.0, 0.65, 0.35),
			"cloud": Color(0.55, 0.28, 0.42), "moon_dir": Vector3(-0.55, 0.38, -0.75), "moon": Color(0.7, 0.6, 0.85),
			"ring": Color(0.95, 0.8, 0.65), "stars": 0.25, "aurora": 0.0, "aurora_color": Color(0.2, 1.0, 0.6),
			"sea_deep": Color(0.02, 0.08, 0.14), "sea_shallow": Color(0.12, 0.3, 0.38), "sea_glow": Color(0.3, 1.0, 0.9),
			"glow": 0.6, "fog": Color(0.75, 0.4, 0.35), "fog_density": 0.0016,
		},
	},
	{
		# Élysion la nuit : aurores, planète géante éclairée, mer phosphorescente.
		"name": "NUIT D'ÉLYSION",
		"nebula": [Color(0, 0, 0), Color(0, 0, 0), Color(0, 0, 0)],
		"nebula_strength": 0.0,
		"galaxy": Vector3(0, 1, 0),
		"sun_dir": Vector3(-0.35, 0.3, -1.0),
		"sun_color": Color(0.55, 0.7, 1.0),
		"sun_sky": Color(0.5, 0.65, 1.0),
		"sun_energy": 0.9,
		"ambient": Color(0.16, 0.2, 0.32),
		"fill": Color(0.3, 0.9, 0.7),
		"dust": Color(0.6, 1.0, 0.9, 0.3),
		"rocks": 0,
		"planets": [],
		"world": {
			"zenith": Color(0.01, 0.02, 0.06), "horizon": Color(0.08, 0.15, 0.3), "sun": Color(0.7, 0.8, 1.0),
			"cloud": Color(0.08, 0.1, 0.18), "moon_dir": Vector3(0.45, 0.32, -0.85), "moon": Color(0.9, 0.85, 0.75),
			"ring": Color(0.8, 0.85, 1.0), "stars": 1.2, "aurora": 1.0, "aurora_color": Color(0.2, 1.0, 0.55),
			"sea_deep": Color(0.0, 0.03, 0.06), "sea_shallow": Color(0.02, 0.1, 0.16), "sea_glow": Color(0.2, 1.0, 0.7),
			"glow": 2.0, "fog": Color(0.05, 0.1, 0.18), "fog_density": 0.0012,
		},
	},
	{
		# Luméria, la planète féerique : un livre d'images peint (voir feerie.gd et feerie_monde.gd).
		"name": "LUMÉRIA, LA VALLÉE ENCHANTÉE",
		"nebula": [Color(0, 0, 0), Color(0, 0, 0), Color(0, 0, 0)],
		"nebula_strength": 0.0,
		"galaxy": Vector3(0, 1, 0),
		"sun_dir": Vector3(-0.5, 0.6, -0.35),
		"sun_color": Color(1.0, 0.95, 0.85),
		"sun_sky": Color(1.0, 0.95, 0.85),
		"sun_energy": 1.3,
		"ambient": Color(0.75, 0.68, 0.85),
		"fill": Color(0.9, 0.7, 1.0),
		"dust": Color(1.0, 1.0, 1.0, 0.0),
		"rocks": 0,
		"planets": [],
		"feerie": {
			"nuit": 0.0,
			"look": {"sun": Vector3(-0.45, 0.75, 0.35), "light_tint": Color(1.0, 0.97, 0.88), "shade_tint": Color(0.72, 0.62, 0.9),
				"haze": Color(1.0, 0.84, 0.86), "haze_far": 1250.0, "glow_gain": 0.35, "encre": Color(0.3, 0.14, 0.38),
				"herbe_a": Color(0.5, 0.82, 0.6), "herbe_b": Color(0.7, 0.92, 0.6), "herbe_c": Color(0.98, 0.74, 0.86),
				"eau_a": Color(0.36, 0.76, 0.95), "eau_b": Color(0.62, 0.93, 0.96), "eau_lueur": 0.1},
			"ciel": {"haut": Color(0.42, 0.6, 0.97), "milieu": Color(0.8, 0.74, 1.0), "bas": Color(1.0, 0.84, 0.86),
				"nuage_clair": Color(1.0, 0.98, 0.96), "nuage_ombre": Color(0.93, 0.72, 0.9), "lune_dir": Vector3(-0.46, 0.4, -0.8),
				"etoiles": 0.35, "arc": 1.0, "voile": 0.0},
		},
	},
	{
		# Luméria la nuit : tout ce qui luit s'allume, lucioles, voiles de lumière et grande lune.
		"name": "LUMÉRIA, LA NUIT DES FÉES",
		"nebula": [Color(0, 0, 0), Color(0, 0, 0), Color(0, 0, 0)],
		"nebula_strength": 0.0,
		"galaxy": Vector3(0, 1, 0),
		"sun_dir": Vector3(-0.5, 0.45, -0.8),
		"sun_color": Color(0.7, 0.75, 1.0),
		"sun_sky": Color(0.7, 0.75, 1.0),
		"sun_energy": 0.8,
		"ambient": Color(0.4, 0.36, 0.7),
		"fill": Color(0.6, 0.4, 1.0),
		"dust": Color(1.0, 1.0, 1.0, 0.0),
		"rocks": 0,
		"planets": [],
		"feerie": {
			"nuit": 1.0,
			"look": {"sun": Vector3(-0.5, 0.6, -0.5), "light_tint": Color(0.8, 0.86, 1.0), "shade_tint": Color(0.3, 0.26, 0.62),
				"haze": Color(0.36, 0.22, 0.6), "haze_far": 1000.0, "glow_gain": 1.5, "encre": Color(0.07, 0.03, 0.17),
				"herbe_a": Color(0.13, 0.4, 0.5), "herbe_b": Color(0.2, 0.55, 0.52), "herbe_c": Color(0.46, 0.3, 0.66),
				"eau_a": Color(0.12, 0.42, 0.75), "eau_b": Color(0.3, 0.8, 0.9), "eau_lueur": 0.65},
			"ciel": {"haut": Color(0.07, 0.05, 0.26), "milieu": Color(0.26, 0.14, 0.5), "bas": Color(0.36, 0.22, 0.6),
				"nuage_clair": Color(0.56, 0.44, 0.85), "nuage_ombre": Color(0.28, 0.2, 0.56), "lune_dir": Vector3(-0.36, 0.42, -0.85),
				"etoiles": 1.2, "arc": 0.0, "voile": 0.55},
		},
	},
	{
		# Aéropolis, la cité-affiche : une affiche de voyage des années 1930 (voir affiche.gd et affiche_monde.gd).
		"name": "AÉROPOLIS, MATIN D'EXPOSITION",
		"nebula": [Color(0, 0, 0), Color(0, 0, 0), Color(0, 0, 0)],
		"nebula_strength": 0.0,
		"galaxy": Vector3(0, 1, 0),
		"sun_dir": Vector3(-0.35, 0.6, -0.7),
		"sun_color": Color(1.0, 0.95, 0.85),
		"sun_sky": Color(1.0, 0.95, 0.85),
		"sun_energy": 1.0,
		"ambient": Color(0.7, 0.7, 0.7),
		"fill": Color(0.9, 0.85, 0.7),
		"dust": Color(1.0, 1.0, 1.0, 0.0),
		"rocks": 0,
		"planets": [],
		"affiche": {
			"encres": {"ciel_a": Color("F6E8C8"), "ciel_b": Color("7DBDAE"), "haut": Color("F0D9A0"), "astre": Color("FFF8E6"),
				"brume_c": Color("F4E7CB"), "sombre": Color("10222B"), "teinte": Color("1F5D66"), "orr": Color("C8963E"),
				"ivoire": Color("FBF3DF"), "aureole": 0.5, "nuit": 0.0},
			"ennemis": {"sombre": Color("0B171D"), "teinte": Color("17343B"), "orr": Color("D29A35")},
		},
	},
	{
		"name": "AÉROPOLIS, MINUIT JAZZ",
		"nebula": [Color(0, 0, 0), Color(0, 0, 0), Color(0, 0, 0)],
		"nebula_strength": 0.0,
		"galaxy": Vector3(0, 1, 0),
		"sun_dir": Vector3(-0.35, 0.6, -0.7),
		"sun_color": Color(1.0, 0.95, 0.85),
		"sun_sky": Color(1.0, 0.95, 0.85),
		"sun_energy": 1.0,
		"ambient": Color(0.7, 0.7, 0.7),
		"fill": Color(0.9, 0.85, 0.7),
		"dust": Color(1.0, 1.0, 1.0, 0.0),
		"rocks": 0,
		"planets": [],
		"affiche": {
			"encres": {"ciel_a": Color("141F47"), "ciel_b": Color("34508F"), "haut": Color("070C1F"), "astre": Color("F2E6C8"),
				"brume_c": Color("2E4680"), "sombre": Color("050914"), "teinte": Color("1C6A66"), "orr": Color("D9A441"),
				"ivoire": Color("F2E6C8"), "aureole": 0.3, "nuit": 1.0},
			"ennemis": {"sombre": Color("4A5560"), "teinte": Color("E9DDC0"), "orr": Color("D9A441")},
		},
	},
]

## Signale un changement de style (le vaisseau change aussi) : 0 normal, 1 livre d'images, 2 affiche.
signal look_changed(style: int)

## Direction vers le soleil.
var sun_dir := Vector3(-0.55, 0.32, -1.0).normalized()
var sector := 0
var planets: Array[Node3D] = []
var _rocks: Array[Node3D] = []
var _dust: CPUParticles3D
var _dust_mat: StandardMaterial3D
var _sky_mat: ShaderMaterial
var _env: Environment
var _sun: DirectionalLight3D
var _fill: DirectionalLight3D
var _red_sun: MeshInstance3D
var _black_hole: Node3D
var _world: World
var _world_sky: ShaderMaterial
var warp := 0.0
## Qualité graphique (0 BAS à 3 EXTRA) : densité du décor, ombres, occlusion ambiante.
var quality := 1
var _vr := false
const ROCKS_MULT := [0.6, 1.0, 1.5, 2.4]
const DUST_AMOUNT := [220, 400, 650, 1100]


func _ready() -> void:
	_make_environment()
	_make_lights()
	_make_dust()
	apply_sector(0)


func _make_environment() -> void:
	_sky_mat = ShaderMaterial.new()
	_sky_mat.shader = SKY_SHADER
	var sky := Sky.new()
	sky.sky_material = _sky_mat
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	sky.process_mode = Sky.PROCESS_MODE_QUALITY

	_env = Environment.new()
	_env.background_mode = Environment.BG_SKY
	_env.sky = sky
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.ambient_light_energy = 0.55
	_env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	_env.tonemap_mode = Environment.TONE_MAPPER_ACES
	_env.tonemap_exposure = 1.0
	_env.tonemap_white = 8.0
	_env.glow_enabled = true
	# Halo lumineux discret : les lumières brillent sans tout baver autour.
	_env.glow_intensity = 0.3
	_env.glow_strength = 0.8
	_env.glow_bloom = 0.0
	_env.glow_hdr_threshold = 1.6
	_env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	_env.set_glow_level(0, 0.0)
	_env.set_glow_level(1, 0.3)
	_env.set_glow_level(2, 0.45)
	_env.set_glow_level(3, 0.3)
	_env.set_glow_level(4, 0.15)
	_env.set_glow_level(5, 0.05)
	_env.adjustment_enabled = true
	_env.adjustment_saturation = 1.15
	_env.adjustment_contrast = 1.05

	var we := WorldEnvironment.new()
	we.environment = _env
	add_child(we)


func _make_lights() -> void:
	_sun = DirectionalLight3D.new()
	_sun.name = "Soleil"
	_sun.shadow_enabled = not OS.has_feature("mobile")
	_sun.directional_shadow_max_distance = 80.0
	add_child(_sun)

	_fill = DirectionalLight3D.new()
	_fill.name = "Contre-jour"
	_fill.light_energy = 0.45
	_fill.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	add_child(_fill)
	_fill.look_at_from_position(Vector3.ZERO, Vector3(0.3, -0.6, -1.0), Vector3.UP)


## Change tout le décor pour le secteur demandé (0 à 3 ; au-delà on reboucle).
## Décor d'un secteur de jeu : les quatre secteurs de l'espace, puis le monde d'Élysion
## (jour et nuit en alternance) pour toute la suite.
static func env_index(sec: int) -> int:
	if sec < FIRST_WORLD:
		return sec
	return FIRST_WORLD + (sec - FIRST_WORLD) % (SECTORS.size() - FIRST_WORLD)


func is_world() -> bool:
	return SECTORS[sector].has("world") or is_fairy() or is_city()


func is_fairy() -> bool:
	return SECTORS[sector].has("feerie")


func is_city() -> bool:
	return SECTORS[sector].has("affiche")


## Style d'un secteur : "", "world" (Élysion), "feerie" (Luméria) ou "affiche" (Aéropolis).
static func style_of(sec: int) -> String:
	for k in ["world", "feerie", "affiche"]:
		if SECTORS[env_index(sec)].has(k):
			return k
	return ""


func apply_sector(index: int) -> void:
	sector = env_index(index)
	var s: Dictionary = SECTORS[sector]
	sun_dir = (s["sun_dir"] as Vector3).normalized()
	_sky_mat.set_shader_parameter("nebula_a", s["nebula"][0])
	_sky_mat.set_shader_parameter("nebula_b", s["nebula"][1])
	_sky_mat.set_shader_parameter("nebula_c", s["nebula"][2])
	_sky_mat.set_shader_parameter("nebula_strength", s["nebula_strength"])
	_sky_mat.set_shader_parameter("galaxy_normal", s["galaxy"])
	_sky_mat.set_shader_parameter("sun_color", s["sun_sky"])
	_env.ambient_light_color = s["ambient"]
	_sun.light_color = s["sun_color"]
	_sun.light_energy = s["sun_energy"]
	_sun.look_at_from_position(Vector3.ZERO, -sun_dir, Vector3.UP)
	_fill.light_color = s["fill"]
	_dust_mat.albedo_color = s["dust"]
	_color_abyss()
	_apply_world(s)
	_apply_fairy(s)

	for p in planets:
		p.queue_free()
	planets.clear()
	for cfg in s["planets"]:
		var root := _planet(cfg["r"], cfg["pos"], cfg["p"], cfg["atmo"], cfg["ai"])
		if cfg.has("ring"):
			_add_ring(root, cfg["r"], cfg["ring"])
	if _red_sun != null:
		_red_sun.queue_free()
		_red_sun = null
	if sector == 2:
		_make_red_giant()
	if _black_hole != null:
		_black_hole.queue_free()
		_black_hole = null
	if sector == 3:
		_make_black_hole()

	for r in _rocks:
		r.queue_free()
	_rocks.clear()
	_make_background_rocks(int(s["rocks"] * ROCKS_MULT[quality]))
	if racing:
		for r in _rocks:
			r.visible = false


func _planet(radius: float, pos: Vector3, params: Dictionary, atmo: Color, atmo_i: float) -> Node3D:
	var root := Node3D.new()
	root.position = pos
	add_child(root)

	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 96
	mesh.rings = 48
	var mat := ShaderMaterial.new()
	mat.shader = PLANET_SHADER
	for k in params:
		mat.set_shader_parameter(k, params[k])
	mat.set_shader_parameter("sun_dir", sun_dir)
	var body := MeshInstance3D.new()
	body.mesh = mesh
	body.material_override = mat
	body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.rotation = Vector3(randf() * 0.4, randf() * TAU, 0.3)
	root.add_child(body)

	var amesh := SphereMesh.new()
	amesh.radius = radius * 1.06
	amesh.height = radius * 2.12
	amesh.radial_segments = 96
	amesh.rings = 48
	var amat := ShaderMaterial.new()
	amat.shader = ATMO_SHADER
	amat.set_shader_parameter("atmo_color", atmo)
	amat.set_shader_parameter("intensity", atmo_i)
	amat.set_shader_parameter("sun_dir", sun_dir)
	var atmo_mi := MeshInstance3D.new()
	atmo_mi.mesh = amesh
	atmo_mi.material_override = amat
	atmo_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(atmo_mi)
	root.set_meta("body", body)
	planets.append(root)
	return root


func _add_ring(planet: Node3D, radius: float, color: Color) -> void:
	var ring := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(radius * 4.8, radius * 4.8)
	ring.mesh = plane
	var rmat := ShaderMaterial.new()
	rmat.shader = RING_SHADER
	rmat.set_shader_parameter("inner", 0.5)
	rmat.set_shader_parameter("outer", 0.97)
	rmat.set_shader_parameter("ring_color", color)
	ring.material_override = rmat
	ring.rotation = Vector3(0.4, 0.0, 0.35)
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	planet.add_child(ring)


## Secteur 3 : une étoile géante rouge énorme et proche, qui brûle au fond.
func _make_red_giant() -> void:
	_red_sun = MeshInstance3D.new()
	var m := SphereMesh.new()
	m.radius = 700.0
	m.height = 1400.0
	m.radial_segments = 64
	m.rings = 32
	_red_sun.mesh = m
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(2.2, 0.75, 0.25)
	_red_sun.material_override = mat
	_red_sun.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_red_sun.position = sun_dir * 5200.0
	add_child(_red_sun)
	var halo := MeshInstance3D.new()
	var hm := SphereMesh.new()
	hm.radius = 760.0
	hm.height = 1520.0
	halo.mesh = hm
	var hmat := ShaderMaterial.new()
	hmat.shader = ATMO_SHADER
	hmat.set_shader_parameter("atmo_color", Color(1.0, 0.4, 0.1))
	hmat.set_shader_parameter("intensity", 6.0)
	hmat.set_shader_parameter("sun_dir", -sun_dir)
	halo.material_override = hmat
	_red_sun.add_child(halo)


## Ciel de planète, brume et mer pour le monde d'Élysion ; ciel spatial sinon.
func _apply_world(s: Dictionary) -> void:
	var on := s.has("world")
	_env.fog_enabled = on
	if not on:
		_env.sky.sky_material = _sky_mat
		if _world != null:
			_world.visible = false
			_world.process_mode = Node.PROCESS_MODE_DISABLED
		return
	var w: Dictionary = s["world"]
	if _world_sky == null:
		_world_sky = ShaderMaterial.new()
		_world_sky.shader = WORLD_SKY_SHADER
	_world_sky.set_shader_parameter("zenith", w["zenith"])
	_world_sky.set_shader_parameter("horizon", w["horizon"])
	_world_sky.set_shader_parameter("sun_color", w["sun"])
	_world_sky.set_shader_parameter("cloud_color", w["cloud"])
	_world_sky.set_shader_parameter("moon_dir", w["moon_dir"])
	_world_sky.set_shader_parameter("moon_color", w["moon"])
	_world_sky.set_shader_parameter("ring_color", w["ring"])
	_world_sky.set_shader_parameter("stars", w["stars"])
	_world_sky.set_shader_parameter("aurora", w["aurora"])
	_world_sky.set_shader_parameter("aurora_color", w["aurora_color"])
	_env.sky.sky_material = _world_sky
	_env.fog_light_color = w["fog"]
	_env.fog_density = w["fog_density"]
	_env.fog_sky_affect = 0.0
	_env.fog_aerial_perspective = 0.3
	if _world == null:
		_world = World.new()
		add_child(_world)
	_world.visible = true
	_world.process_mode = Node.PROCESS_MODE_INHERIT
	_world.set_palette(w["sea_deep"], w["sea_shallow"], w["sea_glow"], w["glow"])
	if not _abyss.is_empty():
		for m in _abyss:
			m.visible = false


var _fairy: FeerieMonde
var _fairy_sky: ShaderMaterial


## Luméria : ciel peint, vallée enchantée, couleurs franches (pas de rendu « cinéma »).
func _apply_fairy(s: Dictionary) -> void:
	var active := s.has("feerie")
	var ville := s.has("affiche")
	var peint := active or ville
	var changed: bool = active != Feerie.on or ville != Affiche.on
	Feerie.on = active
	Affiche.on = ville
	_env.tonemap_mode = Environment.TONE_MAPPER_LINEAR if peint else Environment.TONE_MAPPER_ACES
	_env.adjustment_saturation = 1.0 if ville else (1.08 if active else 1.15)
	_env.adjustment_contrast = 1.0 if peint else 1.05
	_env.glow_hdr_threshold = 1.8 if ville else ((1.0 if s["feerie"]["nuit"] > 0.5 else 1.8) if active else 1.6)
	_env.ssao_enabled = quality >= 2 and not peint
	_env.ssil_enabled = quality >= 3 and not _vr and not peint
	_dust.visible = not peint and not racing
	if _fairy != null:
		_fairy.visible = active
		_fairy.process_mode = Node.PROCESS_MODE_INHERIT if active else Node.PROCESS_MODE_DISABLED
	if active:
		var w: Dictionary = s["feerie"]
		Feerie.set_look(w["look"])
		if _fairy_sky == null:
			_fairy_sky = ShaderMaterial.new()
			_fairy_sky.shader = FAIRY_SKY
		for k in w["ciel"]:
			_fairy_sky.set_shader_parameter(k, w["ciel"][k])
		_env.sky.sky_material = _fairy_sky
		if _fairy == null:
			_fairy = FeerieMonde.new()
			_fairy.quality = quality
			add_child(_fairy)
		_fairy.set_night(w["nuit"])
		for m in _abyss:
			m.visible = false
	if _city != null:
		_city.visible = ville
		_city.process_mode = Node.PROCESS_MODE_INHERIT if ville else Node.PROCESS_MODE_DISABLED
	if ville:
		if _city_sky == null:
			_city_sky = ShaderMaterial.new()
			_city_sky.shader = CITY_SKY
			Affiche.register("ciel", _city_sky)
		_env.sky.sky_material = _city_sky
		if _city == null:
			_city = AfficheMonde.new()
			_city.quality = quality
			add_child(_city)
		# Matin et minuit se répondent : le boss fait basculer l'un vers l'autre.
		_city.set_look(s["affiche"], SECTORS[FIRST_CITY + (1 if sector == FIRST_CITY else 0)]["affiche"])
		for m in _abyss:
			m.visible = false
	if changed:
		look_changed.emit(2 if ville else (1 if active else 0))


var _city: AfficheMonde
var _city_sky: ShaderMaterial


## Aéropolis pendant son boss : les colosses se retirent ; en dernière phase, le jour bascule.
func city_boss(on: bool) -> void:
	if _city != null:
		_city.boss = on


## Pendant le trou de ver : le tube traverserait l'avenue et les colosses. apply_sector remet la ville à la sortie.
## Le ciel passe à minuit : la lumière du tube serait invisible sur le ciel crème du matin.
func hide_city() -> void:
	if is_city():
		_city.quitter(SECTORS[FIRST_CITY + 1]["affiche"])


## Faux dans les menus et l'arsenal : le grand titre d'Aéropolis attend le départ.
var playing := true:
	set(v):
		playing = v
		if _city != null:
			_city.en_jeu = v


func city_turn() -> void:
	if _city != null:
		_city.basculer()


## Trou noir du Noyau : horizon noir, disque d'accrétion incliné, et le halo du disque
## courbé par la gravité qui fait le tour de l'horizon.
func _make_black_hole() -> void:
	_black_hole = Node3D.new()
	_black_hole.position = sun_dir * 3400.0
	add_child(_black_hole)
	_black_hole.look_at(Vector3.ZERO, Vector3.UP)
	var horizon := MeshInstance3D.new()
	var hm := SphereMesh.new()
	hm.radius = 300.0
	hm.height = 600.0
	horizon.mesh = hm
	var black := StandardMaterial3D.new()
	black.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	black.albedo_color = Color(0, 0, 0)
	horizon.material_override = black
	horizon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_black_hole.add_child(horizon)
	# Disque presque vu par la tranche.
	var disk := _disk(2000.0, 0.3, 2.2)
	disk.rotation = Vector3(deg_to_rad(80.0), 0, deg_to_rad(-12.0))
	_black_hole.add_child(disk)
	# Halo courbé : le même disque, face à nous, derrière l'horizon.
	var halo := _disk(900.0, 0.6, 2.4)
	halo.position = Vector3(0, 0, 40.0)
	_black_hole.add_child(halo)


func _disk(size: float, inner: float, intensity: float) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	m.mesh = q
	var mat := ShaderMaterial.new()
	mat.shader = DISK_SHADER
	mat.set_shader_parameter("inner", inner)
	mat.set_shader_parameter("intensity", intensity)
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m


func _make_background_rocks(count: int) -> void:
	for i in count:
		var r: Node3D = ASTEROID_SCENE.instantiate()
		var s := randf_range(1.5, 7.0)
		r.scale = Vector3.ONE * s
		r.position = _random_rock_pos(randf_range(-700.0, -80.0))
		r.rotation = Vector3(randf() * TAU, randf() * TAU, randf() * TAU)
		r.set_meta("spin", Vector3(randf_range(-0.4, 0.4), randf_range(-0.4, 0.4), 0.0))
		add_child(r)
		_rocks.append(r)


func _random_rock_pos(z: float) -> Vector3:
	var a := randf() * TAU
	var d := randf_range(55.0, 170.0)
	return Vector3(cos(a) * d, sin(a) * d * 0.6, z)


func _make_dust() -> void:
	_dust = CPUParticles3D.new()
	_dust.amount = 400
	_dust.lifetime = 2.4
	_dust.preprocess = 2.4
	_dust.local_coords = false
	_dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_dust.emission_box_extents = Vector3(70, 40, 10)
	_dust.position = Vector3(0, 0, -170)
	_dust.direction = Vector3(0, 0, 1)
	_dust.spread = 0.0
	_dust.gravity = Vector3.ZERO
	_dust.initial_velocity_min = 70.0
	_dust.initial_velocity_max = 110.0
	var m := BoxMesh.new()
	m.size = Vector3(0.04, 0.04, 2.2)
	_dust_mat = StandardMaterial3D.new()
	_dust_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_dust_mat.albedo_color = Color(0.7, 0.8, 1.0, 0.55)
	_dust_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_dust_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.material = _dust_mat
	_dust.mesh = m
	add_child(_dust)


## Effet de saut hyperespace : la poussière file beaucoup plus vite et s'étire.
var warp_amount := 0.0
var _abyss: Array[MeshInstance3D] = []
var _abyss_mats: Array[ShaderMaterial] = []
var _abyss_offset := 0.0


## L'abîme sous le vaisseau (mode VR Extrême) : deux couches de nuages à 150 m et 650 m.
func set_abyss(on: bool) -> void:
	if on and _abyss.is_empty():
		for k in 2:
			var m := MeshInstance3D.new()
			var pm := PlaneMesh.new()
			pm.size = Vector2(9000, 9000)
			m.mesh = pm
			var mat := ShaderMaterial.new()
			mat.shader = ABYSS_SHADER
			mat.render_priority = -2 + k * -1
			mat.set_shader_parameter("scale", 0.0045 if k == 0 else 0.0016)
			mat.set_shader_parameter("holes", 0.5 if k == 0 else 0.0)
			mat.set_shader_parameter("glow", 0.35 if k == 0 else 1.1)
			mat.set_shader_parameter("fade_dist", 3000.0 if k == 0 else 4200.0)
			m.material_override = mat
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			m.position = Vector3(0, -150.0 if k == 0 else -650.0, -1500.0)
			add_child(m)
			_abyss.append(m)
			_abyss_mats.append(mat)
		_color_abyss()
	for m in _abyss:
		m.visible = on and not is_world()


## Fait défiler l'abîme ; pendant le saut hyperespace il file dix fois plus vite.
func _scroll_abyss(delta: float) -> void:
	if _abyss.is_empty() or not _abyss[0].visible:
		return
	_abyss_offset = fmod(_abyss_offset + delta * 160.0 * (1.0 + warp_amount * 9.0), 1000000.0)
	for mat in _abyss_mats:
		mat.set_shader_parameter("offset", _abyss_offset)


func _color_abyss() -> void:
	if _abyss_mats.is_empty():
		return
	var c: Array = ABYSS[sector]
	for k in 2:
		_abyss_mats[k].set_shader_parameter("col_deep", c[k * 3])
		_abyss_mats[k].set_shader_parameter("col_cloud", c[k * 3 + 1])
		_abyss_mats[k].set_shader_parameter("col_light", c[k * 3 + 2])
		_abyss_mats[k].set_shader_parameter("sun_dir", sun_dir)


func set_warp(amount: float) -> void:
	warp_amount = amount
	warp = amount
	if _world != null:
		_world.warp = amount
	if _fairy != null:
		_fairy.warp = amount
	if _city != null:
		_city.warp = amount
	_dust.speed_scale = 1.0 + amount * 5.0
	(_dust.mesh as BoxMesh).size = Vector3(0.04 + amount * 0.04, 0.04 + amount * 0.04, 2.2 + amount * 30.0)


func _process(delta: float) -> void:
	if racing:
		return
	_scroll_abyss(delta)
	var speed := 1.0 + warp * 12.0
	for r in _rocks:
		r.position.z += 18.0 * delta * (1.0 + r.scale.x * 0.05) * speed
		var spin: Vector3 = r.get_meta("spin")
		r.rotation += spin * delta
		if r.position.z > 10.0:
			r.position = _random_rock_pos(-700.0)
	for p in planets:
		var body: Node3D = p.get_meta("body")
		body.rotate_y(delta * 0.01)
		p.position.z += delta * 2.0


## Mode course : le décor suit le vaisseau (ciel, planètes, mer), donc on cache ce qui défile
## (astéroïdes de fond, poussière, abîme, décor d'Élysion) ; la piste a son propre décor.
var racing := false


func set_race(on: bool) -> void:
	racing = on
	for r in _rocks:
		r.visible = not on
	_dust.visible = not on
	_dust.emitting = not on
	for m in _abyss:
		m.visible = not on and not is_world() and m.visible
	if _world != null:
		_world.set_race(on)
	if not on:
		position = Vector3.ZERO


## SONARA : ciel noir à échos, plus de planètes. apply_sector remet tout en sortant.
var _son_ciel: ShaderMaterial
var _sonara := false


func set_sonara(on: bool) -> void:
	if on == _sonara:
		return
	_sonara = on
	if not on:
		_env.ambient_light_energy = 0.55
		apply_sector(0)
		return
	if _son_ciel == null:
		_son_ciel = ShaderMaterial.new()
		_son_ciel.shader = preload("res://shaders/sonara_ciel.gdshader")
	_env.sky.sky_material = _son_ciel
	# Le cockpit reste lisible dans le noir, où que regarde la route.
	_env.ambient_light_color = Color(0.6, 0.65, 1.0)
	_env.ambient_light_energy = 1.6
	for p in planets:
		p.visible = false


## KARTS : ciel de jouet, soleil franc, couleurs vives. {} remet le décor de l'espace.
var _kart_ciel: ShaderMaterial
var _kart := false


func set_kart(d: Dictionary) -> void:
	if d.is_empty():
		if _kart:
			_kart = false
			_env.ambient_light_energy = 0.55
			_sun.directional_shadow_max_distance = 80.0 if quality < 3 else 140.0
			_fill.visible = true
			apply_sector(0)
		return
	_kart = true
	if _kart_ciel == null:
		_kart_ciel = ShaderMaterial.new()
		_kart_ciel.shader = preload("res://shaders/kart_ciel.gdshader")
	for c in d["ciel"]:
		_kart_ciel.set_shader_parameter(c, d["ciel"][c])
	var dir := Vector3(-0.45, 0.62, -0.6)
	_kart_ciel.set_shader_parameter("dir_astre", dir)
	_env.sky.sky_material = _kart_ciel
	_env.fog_enabled = d.has("brume")
	if d.has("brume"):
		_env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
		_env.fog_light_color = d["brume"][0]
		_env.fog_light_energy = 1.0
		_env.fog_density = d["brume"][1]
		_env.fog_sky_affect = 0.0
		_env.fog_aerial_perspective = 0.0
		_env.fog_sun_scatter = 0.0
	_env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	_env.adjustment_saturation = 1.08
	_env.adjustment_contrast = 1.0
	_env.ambient_light_color = d["amb"]
	_env.ambient_light_energy = 0.6
	_sun.light_color = d["soleil"]
	_sun.light_energy = d["force"]
	_sun.look_at_from_position(Vector3.ZERO, -dir, Vector3.UP)
	_sun.directional_shadow_max_distance = 110.0 if quality < 3 else 140.0
	_fill.visible = false
	for p in planets:
		p.visible = false


func sonara_pouls(p: float, t: float, s: float) -> void:
	if _son_ciel != null:
		_son_ciel.set_shader_parameter("pouls", p)
		_son_ciel.set_shader_parameter("temps", t)
		_son_ciel.set_shader_parameter("silence", s)


func apply_quality(q: int, vr: bool = false) -> void:
	var changed := q != quality
	quality = q
	# En VR, deux images (une par œil) à 72-120 par seconde : effets d'écran allégés.
	_vr = vr
	if _fairy != null:
		_fairy.set_quality(q)
	if _city != null:
		_city.set_quality(q)
	_env.ssao_enabled = q >= 2 and not is_fairy() and not is_city()
	_env.ssao_radius = 1.6
	_env.ssao_intensity = 1.6
	_env.ssil_enabled = q >= 3 and not vr and not is_fairy() and not is_city()
	_env.ssil_intensity = 0.8
	var ultra := q >= 3 and not vr
	RenderingServer.environment_set_ssao_quality(
		RenderingServer.ENV_SSAO_QUALITY_ULTRA if ultra else RenderingServer.ENV_SSAO_QUALITY_MEDIUM,
		not ultra, 0.5, 2, 50.0, 300.0)
	RenderingServer.environment_glow_set_use_bicubic_upscale(q >= 2)
	_sun.shadow_enabled = q >= 1 and not OS.has_feature("mobile")
	_sun.directional_shadow_max_distance = 80.0 if q < 3 else 140.0
	RenderingServer.directional_shadow_atlas_set_size([2048, 4096, 4096, 8192][q], true)
	RenderingServer.directional_soft_shadow_filter_set_quality([
		RenderingServer.SHADOW_QUALITY_HARD, RenderingServer.SHADOW_QUALITY_SOFT_LOW,
		RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM, RenderingServer.SHADOW_QUALITY_SOFT_ULTRA][q])
	_dust.amount = DUST_AMOUNT[q]
	if changed:
		for r in _rocks:
			r.queue_free()
		_rocks.clear()
		_make_background_rocks(int(SECTORS[sector]["rocks"] * ROCKS_MULT[q]))
		for r in _rocks:
			r.visible = not racing
