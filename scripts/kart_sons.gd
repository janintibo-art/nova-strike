class_name KartSons
extends Node3D
## Les sons continus d'une course de karts : son propre moteur avec ses rapports, celui des rivaux placé dans l'espace,
## la gomme qui crie en dérapage et le public des tribunes. Les sons brefs partent de game.gd.

var k: Karts
var _mien: AudioStreamPlayer
var _gomme: AudioStreamPlayer
var _foule: AudioStreamPlayer3D
var _rivaux: Array = []
var _regime := 0.6
var _actif := true


func construire(p_k: Karts, audio: GameAudio) -> void:
	k = p_k
	var m := audio.en_boucle("k_moteur")
	_mien = _plat(m, -60.0)
	_gomme = _plat(audio.en_boucle("k_derape"), -60.0)
	_foule = AudioStreamPlayer3D.new()
	_foule.stream = audio.en_boucle("k_foule")
	_foule.bus = &"Effets"
	_foule.unit_size = 16.0
	_foule.max_distance = 150.0
	add_child(_foule)
	_foule.play()
	for q in k.karts:
		if q["moi"]:
			continue
		var p := AudioStreamPlayer3D.new()
		p.stream = m
		p.bus = &"Effets"
		p.unit_size = 4.5
		p.max_distance = 70.0
		p.volume_db = -9.0
		q["n"].add_child(p)
		p.play(randf())
		_rivaux.append([q, p])


func _plat(s: AudioStream, vol: float) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = s
	p.bus = &"Effets"
	p.volume_db = vol
	add_child(p)
	p.play()
	return p


## Régime du moteur : il monte dans chaque rapport puis retombe un peu au suivant.
static func regime(v: float) -> float:
	var g := clampf(v / Karts.VMAX, 0.0, 1.6) * 3.0
	var r := minf(floorf(g), 3.0)
	return 0.62 + r * 0.2 + (g - r) * 0.42


func maj(delta: float) -> void:
	if not _actif:
		return
	var m := k.moi
	var pousse: float = 0.12 if m["elan"] > 0.0 or m["com"] > 0.0 else 0.0
	var cible := regime(m["v"]) + pousse + (0.25 if m["h"] > 0.3 else 0.0)
	_regime = lerpf(_regime, cible, clampf(delta * 9.0, 0.0, 1.0))
	_mien.pitch_scale = _regime * (1.35 if m["petit"] > 0.0 else 1.0)
	_mien.volume_db = -19.0 + 4.0 * clampf(m["v"] / Karts.VMAX, 0.0, 1.0) + pousse * 12.0
	var crie: bool = (m["der"] != 0.0 or m["vrille"] > 0.0) and m["h"] < 0.1 and m["v"] > 6.0
	_gomme.volume_db = move_toward(_gomme.volume_db, -17.0 if crie else -60.0, delta * (260.0 if crie else 170.0))
	_gomme.pitch_scale = 0.9 + 0.1 * Karts.palier(m) + 0.12 * absf(m["braq"])
	for e in _rivaux:
		var q: Dictionary = e[0]
		(e[1] as AudioStreamPlayer3D).pitch_scale = regime(q["v"]) * (0.92 + 0.025 * q["p"]) * (1.35 if q["petit"] > 0.0 else 1.0)
	# Le public : on l'entend depuis la tribune la plus proche, plus fort quand il s'enflamme.
	var ici: Vector3 = (m["n"] as Node3D).global_position
	var pres := Vector3(0, 0, 0)
	var d2 := INF
	for p in k.monde.gradins:
		if ici.distance_squared_to(p) < d2:
			d2 = ici.distance_squared_to(p)
			pres = p
	_foule.global_position = pres
	_foule.volume_db = -9.0 + 7.0 * k.monde.joie


func silence() -> void:
	_actif = false
	_mien.stop()
	_gomme.stop()
	for e in _rivaux:
		e[1].stop()
