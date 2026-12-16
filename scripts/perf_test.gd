extends Node
## Mesure de fluidité (chargé au démarrage, actif seulement avec l'argument --perf).
## Affiche les images par seconde (sur l'écran, ou devant les yeux dans le casque)
## et écrit un rapport : --perf-log=DOSSIER (sinon user://perf).
## F3 cache / montre l'affichage. --perf-duree=S arrête le jeu après S secondes.

var active := false
var log_dir := "user://perf"
var label_name := "test"
var duration := 0.0

var _deltas: PackedFloat32Array = []
var _second: PackedFloat32Array = []
var _elapsed := 0.0
var _tick := 0.0
var _target_hz := 60.0
var _csv: FileAccess
var _stamp := ""
var _shown := true
var _canvas: CanvasLayer
var _label2d: Label
var _label3d: Label3D
var _cam: Camera3D
var _text := ""
var _late := 0
var _very_late := 0
var _frames := 0
var _worst_ms := 0.0
var _worst_where := ""
var _last_info := ["", "", "", ""]
var _events: PackedStringArray = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for arg in OS.get_cmdline_user_args():
		if arg == "--perf":
			active = true
		elif arg.begins_with("--perf-log="):
			log_dir = arg.substr(11)
		elif arg.begins_with("--perf-nom="):
			label_name = arg.substr(11)
		elif arg.begins_with("--perf-duree="):
			duration = float(arg.substr(13))
	if not active:
		queue_free()
		return
	DirAccess.make_dir_recursive_absolute(log_dir)
	_stamp = Time.get_datetime_string_from_system().replace(":", "-").replace("T", "_")
	_csv = FileAccess.open("%s/%s_%s.csv" % [log_dir, label_name, _stamp], FileAccess.WRITE)
	if _csv:
		_csv.store_line("temps_s;ips;ms_moyen;ms_pire;images_en_retard;etat;vague;mode_vr;graphismes;gpu_ms;definition_pct")
	_canvas = CanvasLayer.new()
	_canvas.layer = 120
	add_child(_canvas)
	_label2d = Label.new()
	_label2d.position = Vector2(12, 8)
	_label2d.add_theme_font_size_override("font_size", 22)
	_label2d.add_theme_color_override("font_outline_color", Color.BLACK)
	_label2d.add_theme_constant_override("outline_size", 6)
	_canvas.add_child(_label2d)
	_label3d = Label3D.new()
	_label3d.font_size = 40
	_label3d.pixel_size = 0.0007
	_label3d.outline_size = 10
	_label3d.no_depth_test = true
	_label3d.render_priority = 20
	_label3d.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_label3d.position = Vector3(-0.22, -0.16, -0.7)
	_label3d.visible = false
	add_child(_label3d)
	_update_target()


func _update_target() -> void:
	var xr := XRServer.find_interface("OpenXR")
	if xr != null and xr.is_initialized() and xr.has_method("get_display_refresh_rate"):
		var hz: float = xr.get_display_refresh_rate()
		if hz > 1.0:
			_target_hz = hz
			return
	var hz2 := DisplayServer.screen_get_refresh_rate()
	_target_hz = hz2 if hz2 > 1.0 else 60.0


func _game_info() -> Array:
	if not is_inside_tree():
		return ["", "", "", ""]
	var g := get_tree().current_scene
	if g == null:
		return ["", "", "", ""]
	var st = g.get("state")
	var wv = g.get("wave")
	var m = g.get("menus")
	var mode := ""
	if g.get("xr_active"):
		mode = "extreme" if (m != null and m.get("vr_mode") == 1) else "confort"
	else:
		mode = "ecran"
	var gfx := ""
	if m != null and m.get("graphics") != null:
		gfx = Menus.GFX[m.graphics]
	return [str(st) if st != null else "", str(int(wv) + 1) if wv != null else "", mode, gfx]


func _process(delta: float) -> void:
	if not active:
		return
	if Input.is_key_pressed(KEY_F3):
		if not _f3_held:
			_shown = not _shown
		_f3_held = true
	else:
		_f3_held = false
	var real := delta
	# Casque retiré ou en veille : le jeu n'est plus cadencé par le casque, on ne compte pas.
	var g := get_tree().current_scene
	if g != null and g.get("xr_active") == true and get_viewport().use_xr and real * 1000.0 < 500.0 / _target_hz:
		_follow_camera()
		return
	_elapsed += real
	_tick += real
	_frames += 1
	var ms := real * 1000.0
	_deltas.append(ms)
	_second.append(ms)
	var budget := 1000.0 / _target_hz
	if ms > budget * 1.5:
		_late += 1
	if ms > budget * 3.0:
		_very_late += 1
	if ms > _worst_ms and _elapsed > 5.0:
		_worst_ms = ms
		var info := _game_info()
		_worst_where = "%s, vague %s, à %d s" % [info[0], info[1], int(_elapsed)]
	if _tick >= 1.0:
		_tick = 0.0
		_update_target()
		_flush_second()
	_follow_camera()
	if duration > 0.0 and _elapsed >= duration:
		_write_summary()
		get_tree().quit()


var _f3_held := false
var _last_summary := 0.0


func g_get(prop: String):
	var g := get_tree().current_scene
	return g.get(prop) if g != null else null


func _flush_second() -> void:
	var n := _second.size()
	var tot := 0.0
	var worst := 0.0
	var late := 0
	var budget := 1000.0 / _target_hz
	for v in _second:
		tot += v
		worst = maxf(worst, v)
		if v > budget * 1.5:
			late += 1
	var avg := tot / maxf(n, 1)
	var ips := 1000.0 / maxf(avg, 0.001)
	var info := _game_info()
	_last_info = info
	if _csv:
		var gm = g_get("gpu_ms")
		_csv.store_line("%d;%.1f;%.2f;%.2f;%d;%s;%s;%s;%s;%.2f;%d" % [int(_elapsed), ips, avg, worst, late, info[0], info[1], info[2], info[3], gm if gm != null else 0.0, roundi(get_viewport().scaling_3d_scale * 100.0)])
		_csv.flush()
	var col := "OK"
	if ips < _target_hz * 0.9 or late > 2:
		col = "SACCADES"
	var gpu = g_get("gpu_ms")
	_text = "%d IPS  (cible %d)\n%.1f ms  pire %.1f ms\nGPU %.1f ms  définition %d %%\n%s  %s  %s" % [roundi(ips), roundi(_target_hz), avg, worst, gpu if gpu != null else 0.0, roundi(get_viewport().scaling_3d_scale * 100.0), col, info[2].to_upper(), info[3]]
	_second.clear()
	_label2d.text = _text
	_label3d.text = _text
	var c := Color(0.4, 1.0, 0.5) if col == "OK" else Color(1.0, 0.45, 0.3)
	_label2d.add_theme_color_override("font_color", c)
	_label3d.modulate = c
	if _elapsed - _last_summary >= 10.0:
		_last_summary = _elapsed
		_write_summary()


func _follow_camera() -> void:
	var g := get_tree().current_scene
	var xr_on: bool = g != null and g.get("xr_active") == true and get_viewport().use_xr
	_label2d.visible = _shown and not xr_on
	if xr_on:
		var cam := get_viewport().get_camera_3d()
		if cam != _cam and cam != null:
			_cam = cam
			_label3d.reparent(cam, false)
			_label3d.position = Vector3(-0.22, -0.16, -0.7)
		_label3d.visible = _shown and _cam != null
	else:
		_label3d.visible = false


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and active:
		_write_summary()


func _exit_tree() -> void:
	if active:
		_write_summary()


## Note un événement (casque retiré, Link coupé...) avec l'heure du test, pour le résumé.
func note(msg: String) -> void:
	if not active:
		return
	_events.append("%d s : %s" % [int(_elapsed), msg])
	print("[perf] ", msg)
	_write_summary()


func _write_summary() -> void:
	if _deltas.size() < 30:
		return
	var sorted := _deltas.duplicate()
	sorted.sort()
	var n := sorted.size()
	var tot := 0.0
	for v in sorted:
		tot += v
	var avg := tot / n
	var p99: float = sorted[clampi(int(n * 0.99), 0, n - 1)]
	var low1 := 1000.0 / maxf(p99, 0.001)
	var late_pct := 100.0 * _late / n
	var verdict := "FLUIDE"
	if late_pct > 5.0 or low1 < _target_hz * 0.6:
		verdict = "SACCADÉ"
	elif late_pct > 1.0 or low1 < _target_hz * 0.85:
		verdict = "CORRECT (quelques à-coups)"
	var info := _game_info()
	if info[2] == "":
		info = _last_info
	var t := []
	t.append("NOVA STRIKE - TEST DE FLUIDITÉ")
	t.append("Test : %s   (%s)" % [label_name, _stamp.replace("_", " ")])
	t.append("Affichage : %s   Graphismes : %s   Carte graphique : %s" % [info[2], info[3], RenderingServer.get_video_adapter_name()])
	t.append("Durée : %d s   Images : %d" % [int(_elapsed), n])
	t.append("")
	t.append("Fréquence visée : %d images/s (%.1f ms par image)" % [roundi(_target_hz), 1000.0 / _target_hz])
	t.append("Moyenne : %.0f images/s (%.1f ms)" % [1000.0 / avg, avg])
	t.append("1 %% les plus lentes : %.0f images/s (%.1f ms)" % [low1, p99])
	t.append("Images en retard : %d (%.1f %%), dont très en retard : %d" % [_late, late_pct, _very_late])
	t.append("Pire image : %.0f ms (%s)" % [_worst_ms, _worst_where])
	t.append("")
	t.append("VERDICT : %s" % verdict)
	if not _events.is_empty():
		t.append("")
		t.append("Événements du casque :")
		for e in _events:
			t.append("  " + e)
	var f := FileAccess.open("%s/%s_%s_resume.txt" % [log_dir, label_name, _stamp], FileAccess.WRITE)
	if f:
		f.store_string("\r\n".join(PackedStringArray(t)) + "\r\n")
		f.close()
