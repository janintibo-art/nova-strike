class_name GameAudio
extends Node
## Tout le son du jeu : bus Musique / Effets / Interface, bruitages placés en 3D
## (le son vient de l'endroit où ça se passe, ce qui compte beaucoup en VR),
## musiques en boucle avec fondu enchaîné, et baisse de la musique pendant les grosses explosions.

const MUSIC_DB := -7.0
const POOL_3D := 24
const POOL_2D := 8

var _pool_3d: Array[AudioStreamPlayer3D] = []
var _pool_2d: Array[AudioStreamPlayer] = []
var _i3 := 0
var _i2 := 0
var _music_a: AudioStreamPlayer
var _music_b: AudioStreamPlayer
var _music_track := ""
var _streams := {}
var _last_play := {}
var _duck_tween: Tween
## Fondu de musique en cours : arrêté avant d'en lancer un autre, sinon l'ancien
## fondu finissait par couper la nouvelle musique (plus de musique après une mort / un menu).
var _music_tween: Tween
const MUSIC_TRACKS := ["titre", "combat", "boss", "course", "feerie", "feerie_boss", "affiche", "affiche_nuit", "affiche_boss", "sonara_1", "sonara_2", "sonara_3", "kart", "kart_bonbon", "kart_volcan", "kart_nuit",
	"kart_ferme", "kart_neige", "kart_jungle", "kart_canyon", "kart_ocean", "kart_foire", "kart_manoir", "kart_geant", "kart_lune", "kart_ciel"]
var _music_cache := {}
var music_on := true


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_make_buses()
	for i in POOL_3D:
		var p := AudioStreamPlayer3D.new()
		p.bus = &"Effets"
		p.unit_size = 18.0
		p.max_distance = 400.0
		p.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
		p.panning_strength = 1.0
		add_child(p)
		_pool_3d.append(p)
	for i in POOL_2D:
		var p := AudioStreamPlayer.new()
		p.bus = &"Interface"
		add_child(p)
		_pool_2d.append(p)
	_music_a = _music_player()
	_music_b = _music_player()
	# Les musiques (gros fichiers) se chargent en arrière-plan dès le démarrage :
	# plus de saut d'image au titre, à l'arsenal ou au début d'une vague.
	for t in MUSIC_TRACKS:
		var path := "res://assets/music/%s.wav" % t
		if ResourceLoader.exists(path):
			ResourceLoader.load_threaded_request(path, "AudioStream")


func _music_player() -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = &"Musique"
	p.volume_db = -80.0
	add_child(p)
	return p


func _make_buses() -> void:
	if AudioServer.get_bus_index(&"Effets") != -1:
		return
	# Limiteur sur la sortie générale pour ne jamais saturer.
	var limiter := AudioEffectHardLimiter.new()
	limiter.ceiling_db = -0.5
	AudioServer.add_bus_effect(0, limiter)
	for bus in [["Musique", -2.0], ["Effets", 0.0], ["Interface", -2.0]]:
		var idx := AudioServer.bus_count
		AudioServer.add_bus(idx)
		AudioServer.set_bus_name(idx, bus[0])
		AudioServer.set_bus_volume_db(idx, bus[1])
		AudioServer.set_bus_send(idx, &"Master")
	var fx := AudioServer.get_bus_index(&"Effets")
	var verb := AudioEffectReverb.new()
	verb.room_size = 0.7
	verb.damping = 0.4
	verb.wet = 0.12
	verb.dry = 1.0
	AudioServer.add_bus_effect(fx, verb)
	var comp := AudioEffectCompressor.new()
	comp.threshold = -14.0
	comp.ratio = 3.0
	AudioServer.add_bus_effect(fx, comp)


func _stream(name: String) -> AudioStream:
	if not _streams.has(name):
		var path := "res://assets/sfx/%s.wav" % name
		_streams[name] = load(path) if ResourceLoader.exists(path) else null
	return _streams[name]


## Joue un bruitage à une position du monde (son 3D).
## min_gap évite qu'un même son se répète trop vite (tirs très rapides).
func play_at(name: String, pos: Vector3, volume_db: float = 0.0, pitch: float = 1.0, min_gap: float = 0.0) -> void:
	var s := _stream(name)
	if s == null or not _gap_ok(name, min_gap):
		return
	var p := _pool_3d[_i3]
	_i3 = (_i3 + 1) % _pool_3d.size()
	p.stream = s
	p.global_position = pos
	p.volume_db = volume_db
	p.pitch_scale = pitch * randf_range(0.96, 1.04)
	p.play()


## Joue un son d'interface, sans position (bonus, alarmes, menus).
func play_ui(name: String, volume_db: float = 0.0, pitch: float = 1.0) -> void:
	var s := _stream(name)
	if s == null:
		return
	var p := _pool_2d[_i2]
	_i2 = (_i2 + 1) % _pool_2d.size()
	p.stream = s
	p.volume_db = volume_db
	p.pitch_scale = pitch
	p.play()


func _gap_ok(name: String, gap: float) -> bool:
	if gap <= 0.0:
		return true
	var now := Time.get_ticks_msec() / 1000.0
	if now - float(_last_play.get(name, -10.0)) < gap:
		return false
	_last_play[name] = now
	return true


## Bruit de réacteur en boucle, attaché au vaisseau du joueur.
func make_engine(parent: Node3D) -> AudioStreamPlayer3D:
	var s := _stream("engine")
	var p := AudioStreamPlayer3D.new()
	p.bus = &"Effets"
	p.unit_size = 6.0
	p.volume_db = -14.0
	if s is AudioStreamWAV:
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_begin = 0
		s.loop_end = int(s.get_length() * s.mix_rate)
	p.stream = s
	p.autoplay = true
	parent.add_child(p)
	return p


## Change de musique avec un fondu enchaîné (titre, combat, boss).
func music(track: String, fade: float = 1.5) -> void:
	if track == _music_track:
		return
	_music_track = track
	if _music_tween != null:
		_music_tween.kill()
		_music_tween = null
	if track == "":
		# Silence : la musique s'éteint en fondu.
		var cur := _music_a
		_music_tween = create_tween().set_parallel(true)
		_music_tween.tween_property(_music_a, "volume_db", -80.0, fade)
		_music_tween.tween_property(_music_b, "volume_db", -80.0, fade)
		_music_tween.chain().tween_callback(func():
			if _music_track == "":
				cur.stop()
				_music_b.stop())
		return
	var path := "res://assets/music/%s.wav" % track
	if not ResourceLoader.exists(path):
		return
	var stream: AudioStream = _music_cache.get(track)
	if stream == null:
		if ResourceLoader.load_threaded_get_status(path) != ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			stream = ResourceLoader.load_threaded_get(path)
		else:
			stream = load(path)
		_music_cache[track] = stream
	if stream is AudioStreamWAV:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_begin = 0
		stream.loop_end = int(stream.get_length() * stream.mix_rate)
	var old := _music_a
	_music_a = _music_b
	_music_b = old
	_music_a.stream = stream
	_music_a.stream_paused = false
	_music_a.volume_db = -40.0
	_music_a.pitch_scale = 1.0
	_music_a.play()
	var fading := _music_b
	_music_tween = create_tween().set_parallel(true)
	_music_tween.tween_property(_music_a, "volume_db", MUSIC_DB if music_on else -80.0, fade)
	_music_tween.tween_property(fading, "volume_db", -80.0, fade)
	_music_tween.chain().tween_callback(func():
		if fading != _music_a:
			fading.stop())


## Relance un morceau depuis son début (Sonara : la route est calée sur la musique).
func depuis_debut(track: String) -> void:
	music("", 0.0)
	music(track, 0.05)
	_latence = AudioServer.get_output_latency()


var _latence := 0.0


## Ce que l'on entend en ce moment : (position, durée) en secondes ; durée 0 si rien ne joue.
func lecture() -> Vector2:
	if not _music_a.playing or _music_a.stream == null:
		return Vector2.ZERO
	return Vector2(_music_a.get_playback_position() + AudioServer.get_time_since_last_mix() - _latence, _music_a.stream.get_length())


## Pendant la pause dans Sonara, la musique s'arrête aussi : sinon elle partirait sans le vaisseau.
func figer(on: bool) -> void:
	_music_a.stream_paused = on


## Accélère la musique (dernier tour des karts) ; 1 = normal.
func allure(p: float) -> void:
	_music_a.pitch_scale = p


## Un bruitage prêt à tourner en boucle sans fin.
func en_boucle(name: String) -> AudioStream:
	var s := _stream(name)
	if s is AudioStreamWAV:
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_begin = 0
		s.loop_end = int(s.get_length() * s.mix_rate)
	return s


## Baisse brièvement la musique (grosse explosion, mort du joueur).
func duck(amount_db: float = 8.0, time: float = 1.2) -> void:
	var bus := AudioServer.get_bus_index(&"Musique")
	if _duck_tween != null:
		_duck_tween.kill()
	AudioServer.set_bus_volume_db(bus, -2.0 - amount_db)
	_duck_tween = create_tween()
	_duck_tween.tween_method(func(v: float): AudioServer.set_bus_volume_db(bus, v), -2.0 - amount_db, -2.0, time)


func toggle_music() -> bool:
	music_on = not music_on
	_music_a.volume_db = MUSIC_DB if music_on else -80.0
	return music_on
