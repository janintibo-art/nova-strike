class_name Menus
extends Node
## Menus du jeu : titre, options, pause, meilleurs scores, fin de partie et boutique.
## Se pilote au clavier, à la manette, au doigt (lignes cliquables) et aux manettes VR.
## Garde aussi les réglages et le tableau des 10 meilleurs scores.

const OPTIONS_PATH := "user://options.cfg"
const SCORES_PATH := "user://scores.cfg"
const OLD_RECORD_PATH := "user://record.cfg"
## Records du mode course : meilleur temps, meilleure place et meilleur tour par circuit.
const RACE_PATH := "user://course.cfg"
const DIFFS := ["FACILE", "NORMAL", "DIFFICILE"]
## Multiplicateurs par difficulté : force des ennemis, dégâts reçus.
const DIFF_ENEMY := [0.75, 1.0, 1.3]
const DIFF_DAMAGE := [0.7, 1.0, 1.3]
const VR_MODES := ["CONFORT", "EXTRÊME"]
## Qualité graphique : BAS (machines modestes) à EXTRA (tout au maximum, image suréchantillonnée).
const GFX := ["BAS", "NORMAL", "HAUT", "EXTRA"]
const MAX_SCORES := 10

var game: Node
var hud: Hud
var audio: GameAudio
var current := ""
var sel := 0

# Réglages
var music_vol := 8
var sfx_vol := 8
var difficulty := 1
var shake := true
var graphics := 1
# Réglages VR
var vr_mode := 0
var vr_hand := false
## Vue intérieure (cockpit) ou extérieure (derrière le vaisseau).
var view_inside := false

# Meilleurs scores : [{score, sector, wave, date}], du meilleur au moins bon.
var scores: Array = []
var last_rank := -1
## Mode course : {id du circuit: {time, place, lap}}.
var race_records := {}
var race_new_record := false

var _options_back := "title"
var _opened_frame := -1
var _stick := 0.0
var _trigger_held := true
var _back_held := true


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_load()
	apply_volumes()


# ------------------------------------------------------------------ sauvegardes
func _load() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(OPTIONS_PATH) == OK:
		music_vol = int(cfg.get_value("options", "musique", music_vol))
		sfx_vol = int(cfg.get_value("options", "effets", sfx_vol))
		difficulty = int(cfg.get_value("options", "difficulte", difficulty))
		shake = bool(cfg.get_value("options", "secousses", shake))
		graphics = clampi(int(cfg.get_value("options", "graphismes", graphics)), 0, GFX.size() - 1)
		vr_mode = clampi(int(cfg.get_value("vr", "mode", vr_mode)), 0, VR_MODES.size() - 1)
		vr_hand = bool(cfg.get_value("vr", "main", vr_hand))
		kart_pilote = clampi(int(cfg.get_value("options", "kart_pilote", 0)), 0, Karts.PILOTES.size() - 1)
		view_inside = bool(cfg.get_value("vr", "interieur", view_inside))
		difficulty = clampi(difficulty, 0, DIFFS.size() - 1)
	var rc := ConfigFile.new()
	if rc.load(RACE_PATH) == OK:
		race_records = rc.get_value("course", "records", {})
	var sc := ConfigFile.new()
	if sc.load(SCORES_PATH) == OK:
		scores = sc.get_value("scores", "liste", [])
	elif sc.load(OLD_RECORD_PATH) == OK:
		# Reprend le record des versions précédentes.
		var old := int(sc.get_value("jeu", "record", 0))
		if old > 0:
			scores = [{"score": old, "sector": 1, "wave": 1, "date": "--"}]


func save_options() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("options", "musique", music_vol)
	cfg.set_value("options", "effets", sfx_vol)
	cfg.set_value("options", "difficulte", difficulty)
	cfg.set_value("options", "secousses", shake)
	cfg.set_value("options", "graphismes", graphics)
	cfg.set_value("options", "kart_pilote", kart_pilote)
	cfg.set_value("vr", "mode", vr_mode)
	cfg.set_value("vr", "main", vr_hand)
	cfg.set_value("vr", "interieur", view_inside)
	cfg.save(OPTIONS_PATH)


func best() -> int:
	return int(scores[0]["score"]) if not scores.is_empty() else 0


## Range un score ; rend sa place (0 = premier) ou -1 s'il ne rentre pas dans les 10.
func add_score(score: int, sector: int, wave: int) -> int:
	last_rank = -1
	if score <= 0:
		return -1
	var d := Time.get_date_dict_from_system()
	var entry := {"score": score, "sector": sector, "wave": wave, "date": "%02d/%02d" % [d["day"], d["month"]]}
	var i := 0
	while i < scores.size() and int(scores[i]["score"]) >= score:
		i += 1
	if i >= MAX_SCORES:
		return -1
	scores.insert(i, entry)
	scores.resize(mini(scores.size(), MAX_SCORES))
	var cfg := ConfigFile.new()
	cfg.set_value("scores", "liste", scores)
	cfg.save(SCORES_PATH)
	last_rank = i
	return i


## Range le résultat d'une course ; rend vrai si c'est un nouveau record de temps.
func add_race_result(id: String, time: float, place: int, lap: float) -> bool:
	var r: Dictionary = race_records.get(id, {})
	var new_time := not r.has("time") or time < float(r["time"])
	if new_time:
		r["time"] = time
	if not r.has("place") or place < int(r["place"]):
		r["place"] = place
	if lap > 0.0 and (not r.has("lap") or lap < float(r["lap"])):
		r["lap"] = lap
	race_records[id] = r
	var cfg := ConfigFile.new()
	cfg.set_value("course", "records", race_records)
	cfg.save(RACE_PATH)
	return new_time


## Range un résultat de Sonara ; rend vrai si c'est un nouveau record.
func add_sonara(s: Sonara) -> bool:
	var id: String = s.def["id"]
	var r: Dictionary = race_records.get(id, {})
	var mieux: bool = (s.reussi or s.mode == "fuite") and s.score > int(r.get("score", 0))
	if mieux:
		r["score"] = s.score
		r["rang"] = s.rang() if s.mode == "pulsation" else ""
	if s.mode == "carrefours" and s.reussi:
		var lieux: Array = r.get("lieux", [])
		if not lieux.has(s.destination):
			lieux.append(s.destination)
		r["lieux"] = lieux
	if not r.is_empty():
		race_records[id] = r
	var cfg := ConfigFile.new()
	cfg.set_value("course", "records", race_records)
	cfg.save(RACE_PATH)
	return mieux


static func medal(place: int) -> String:
	match place:
		1: return "OR"
		2: return "ARGENT"
		3: return "BRONZE"
	return ""


## Retire le dernier score rangé (la partie continue après la victoire : il sera rangé à la fin).
func undo_last_score() -> void:
	if last_rank < 0 or last_rank >= scores.size():
		return
	scores.remove_at(last_rank)
	last_rank = -1
	var cfg := ConfigFile.new()
	cfg.set_value("scores", "liste", scores)
	cfg.save(SCORES_PATH)


func apply_volumes() -> void:
	_set_bus("Musique", -2.0, music_vol)
	_set_bus("Effets", 0.0, sfx_vol)
	_set_bus("Interface", -2.0, sfx_vol)


func _set_bus(bus_name: String, base_db: float, vol: int) -> void:
	var idx := AudioServer.get_bus_index(bus_name)
	if idx == -1:
		return
	AudioServer.set_bus_mute(idx, vol <= 0)
	AudioServer.set_bus_volume_db(idx, base_db + linear_to_db(maxf(vol, 1) / 10.0))


# ------------------------------------------------------------------ ouverture
func open(id: String) -> void:
	if id == "options" and current != "options":
		_options_back = current if current != "" else "title"
	current = id
	sel = 0
	if id == "scores":
		sel = _rows().size() - 1
	if id == "arsenal" and game.specials.current != "":
		sel = Specials.index_of(game.specials.current)
	_opened_frame = Engine.get_process_frames()
	_trigger_held = true
	_back_held = true
	var touch: bool = game._is_touch
	var help := "Toucher une ligne pour la choisir" if touch else "Haut / Bas : choisir   Gauche / Droite : régler   Espace / A : valider   Échap : retour"
	if game.xr_active:
		help = "Stick : choisir et régler   Gâchette : valider   Bouton B : retour"
	hud.open_menu(_title(), help)
	hud.set_menu_shift(70.0 if id == "title" else 0.0)
	refresh()


func close() -> void:
	current = ""
	hud.close_menu()


func _title() -> String:
	match current:
		"title": return "NOVA STRIKE"
		"options": return "OPTIONS"
		"pause": return "PAUSE"
		"scores": return "MEILLEURS SCORES"
		"over": return "GAME OVER"
		"ending": return "VICTOIRE !"
		"arsenal": return "ARSENAL"
		"sonara": return "SONARA, LE MONDE-MUSIQUE"
		"sonara_fin": return (game.race as Sonara).bilan()[0] if game.race is Sonara else "SONARA"
		"karts": return "COUPE DES KARTS"
		"kart_fin": return ("%s  -  COURSE %d / %d" % [KartPistes.COUPES[kart_coupe]["nom"], game.kart_manche + 1, KartPistes.COUPES[kart_coupe]["pistes"].size()]) if game.kart_manche >= 0 else "ARRIVÉE  -  " + Karts.PISTES[game.kart_index]["name"]
		"kart_podium": return "PODIUM  -  " + KartPistes.COUPES[kart_coupe]["nom"]
		"course": return "COURSE  -  CHOIX DU CIRCUIT"
		"course_fin": return "ARRIVÉE  -  " + Race.CIRCUITS[game.race_index]["name"]
		"shop": return "BOUTIQUE  -  SECTEUR %d TERMINÉ" % game.shown_sector
	return ""


func _header() -> String:
	match current:
		"title": return ("RECORD : %d" % best()) if best() > 0 else "Pilote, ton vaisseau t'attend"
		"over", "ending":
			if last_rank == 0:
				return "SCORE %d  -  NOUVEAU RECORD !" % game.score
			if last_rank > 0:
				return "SCORE %d  -  %de au classement" % [game.score, last_rank + 1]
			return "SCORE %d" % game.score
		"shop": return "CRÉDITS : %d" % game.credits
		"arsenal": return "Choisis ton arme spéciale pour le secteur %d" % (game._sector_of(game.wave + 1) + 1)
		"sonara": return "Trois façons de jouer  -  cinq routes qui changent de forme"
		"sonara_fin":
			if not game.race is Sonara:
				return ""
			return "SCORE %d%s" % [game.race.score, "   NOUVEAU RECORD !" if race_new_record else ""]
		"karts":
			var p: Dictionary = Karts.PILOTES[kart_pilote]
			return "Pilote : %s, %s   -   %d tours contre 7 rivaux" % [p["nom"], p["mot"], Karts.TOURS]
		"kart_fin":
			if not game.race is Karts:
				return ""
			return "%s   TEMPS %s   MEILLEUR TOUR %s%s" % [game._place_text(game.race.place), Race.fmt_time(game.race.finish_time), Race.fmt_time(game.race.best_lap), "   NOUVEAU RECORD !" if race_new_record else ""]
		"kart_podium":
			var pl: int = game.kart_general().find(kart_pilote) + 1
			return "Tu gagnes la COUPE D'OR !" if pl == 1 else ("Coupe %s : tu montes sur le podium !" % ("d'argent" if pl == 2 else "de bronze") if pl <= 3 else "Tu finis %de. La prochaine sera la bonne !" % pl)
		"course": return "%d tours contre 5 pilotes  -  Turbo : gâchette / Espace / A" % Race.LAPS
		"course_fin":
			if game.race == null:
				return ""
			var r: Race = game.race
			var h := "%s   TEMPS %s   MEILLEUR TOUR %s" % [game._place_text(r.place), Race.fmt_time(r.finish_time), Race.fmt_time(r.best_lap)]
			if race_new_record:
				h += "   NOUVEAU RECORD !"
			return h
	return ""


func _row(text: String, mid: String = "", right: String = "", ok: bool = true) -> Dictionary:
	return {"name": text, "owned": mid, "price": right, "ok": ok}


func _rows() -> Array:
	match current:
		"title":
			var r := [_row("JOUER"), _row("LUMÉRIA, PLANÈTE FÉERIQUE"), _row("AÉROPOLIS, LA CITÉ-AFFICHE"), _row("SONARA, LE MONDE-MUSIQUE"), _row("COUPE DES KARTS"), _row("COURSE"), _row("OPTIONS"), _row("MEILLEURS SCORES")]
			if not OS.has_feature("mobile"):
				r.append(_row("QUITTER"))
			return r
		"options":
			return [
				_row("VOLUME DE LA MUSIQUE", "", "< %d / 10 >" % music_vol),
				_row("VOLUME DES EFFETS", "", "< %d / 10 >" % sfx_vol),
				_row("DIFFICULTÉ", "", "< %s >" % DIFFS[difficulty]),
				_row("SECOUSSES DE L'ÉCRAN", "", "< %s >" % ("OUI" if shake else "NON")),
				_row("GRAPHISMES", "", "< %s >" % GFX[graphics]),
				_row("VUE", "", "< %s >" % ("INTÉRIEURE" if view_inside else "EXTÉRIEURE")),
				_row("MODE VR", "", "< %s >" % VR_MODES[vr_mode]),
				_row("PILOTAGE VR", "", "< %s >" % ("MAIN" if vr_hand else "STICK")),
				_row("RETOUR"),
			]
		"pause":
			if game.state == "race":
				return [_row("REPRENDRE"), _row("RECOMMENCER"), _row("OPTIONS"), _row("QUITTER SONARA" if game.race is Sonara else ("QUITTER LE GRAND PRIX" if game.race is Karts and game.kart_manche >= 0 else "QUITTER LA COURSE"))]
			return [_row("REPRENDRE"), _row("OPTIONS"), _row("QUITTER LA PARTIE")]
		"course":
			var r := []
			for c in Race.CIRCUITS:
				var rec: Dictionary = race_records.get(c["id"], {})
				var right := "--:--.--"
				if rec.has("time"):
					right = Race.fmt_time(float(rec["time"]))
					var m := medal(int(rec.get("place", 9)))
					if m != "":
						right = m + "  " + right
				r.append(_row(c["name"], "NIVEAU %d/5" % c["stars"], right))
			r.append(_row("RETOUR"))
			return r
		"sonara":
			var r := []
			for m in Sonara.MODES:
				var rec: Dictionary = race_records.get(m["id"], {})
				var droite := "--"
				if rec.has("score"):
					droite = ("%d m" if m["mode"] == "fuite" else "%d") % int(rec["score"])
					if rec.get("rang", "") != "":
						droite = rec["rang"] + "   " + droite
				r.append(_row(m["name"], "NIVEAU %d/5" % m["stars"], droite))
			r.append(_row("RETOUR"))
			return r
		"karts":
			var coupe: Dictionary = KartPistes.COUPES[kart_coupe]
			var gp := medal(int(race_records.get(coupe["id"], {}).get("place", 9)))
			var r := [_row("COUPE  %d / %d" % [kart_coupe + 1, KartPistes.COUPES.size()], "", "< %s >" % coupe["nom"].trim_prefix("COUPE ")), _row("GRAND PRIX : LES %d CIRCUITS" % coupe["pistes"].size(), "", "COUPE " + gp if gp != "" else "--"),
				_row("PILOTE", "", "< %s >" % Karts.PILOTES[kart_pilote]["nom"])]
			for i in coupe["pistes"]:
				var c: Dictionary = Karts.PISTES[i]
				var rec: Dictionary = race_records.get(c["id"], {})
				var m := medal(int(rec.get("place", 9)))
				r.append(_row(c["name"], "NIVEAU %d/5" % c["stars"], (m + "  " if m != "" else "") + (Race.fmt_time(float(rec["time"])) if rec.has("time") else "--:--.--")))
			r.append(_row("RETOUR"))
			return r
		"kart_fin":
			if game.kart_manche >= 0:
				return [_row("COURSE SUIVANTE" if game.kart_manche < KartPistes.COUPES[kart_coupe]["pistes"].size() - 1 else "MONTER AU PODIUM"), _row("ABANDONNER LE GRAND PRIX")]
			return [_row("REJOUER"), _row("CIRCUIT SUIVANT"), _row("CHOIX DU CIRCUIT"), _row("MENU PRINCIPAL")]
		"kart_podium":
			return [_row("REFAIRE UN GRAND PRIX"), _row("CHOIX DU CIRCUIT"), _row("MENU PRINCIPAL")]
		"sonara_fin":
			return [_row("REJOUER"), _row("AUTRE VOYAGE"), _row("MENU PRINCIPAL")]
		"course_fin":
			return [_row("REJOUER"), _row("CIRCUIT SUIVANT"), _row("CHOIX DU CIRCUIT"), _row("MENU PRINCIPAL")]
		"over":
			return [_row("REJOUER"), _row("MEILLEURS SCORES"), _row("MENU PRINCIPAL")]
		"ending":
			return [_row("CONTINUER : AU-DELÀ DU TROU NOIR"), _row("REJOUER"), _row("MEILLEURS SCORES"), _row("MENU PRINCIPAL")]
		"scores":
			var r := []
			for i in scores.size():
				var e: Dictionary = scores[i]
				var name := "%2d.   %08d" % [i + 1, int(e["score"])]
				if i == last_rank:
					name += "   NOUVEAU"
				r.append(_row(name, "SECTEUR %d  VAGUE %d" % [int(e["sector"]), int(e["wave"])], str(e["date"]), i == last_rank or last_rank == -1))
			if scores.is_empty():
				r.append(_row("Aucun score pour l'instant", "", "", false))
			r.append(_row("RETOUR"))
			return r
		"shop":
			return game.shop_rows()
		"arsenal":
			var r := []
			for w in Specials.LIST:
				r.append(_row(w["name"], w["short"], "ÉQUIPÉE" if w["id"] == game.specials.current else ""))
			return r
	return []


func _desc() -> String:
	match current:
		"options":
			return ["Musique du jeu (M coupe la musique en partie).", "Tirs, explosions et sons des menus.",
				"Facile : ennemis plus lents et moins de dégâts. Difficile : l'inverse.",
				"Tremblement de la caméra lors des explosions (en VR : seulement en mode Extrême).",
				"Intérieure : dans le cockpit. Extérieure : derrière le vaisseau. En jeu : V, Select ou B (manette VR droite).",
				"Confort : vue fixe, vignette quand ça bouge vite, rien ne tremble. Extrême : collé au vaisseau, roulis, secousses, pour les sensations.",
				"Stick : le vaisseau se pilote au stick. Main : il suit ta main droite et tire là où tu pointes (gâchette).",
				""][sel]
		"shop":
			return game.shop_desc(sel)
		"arsenal":
			var keys := "Gâchette : choisir. En jeu : bouton Y de la manette gauche." if game.xr_active else "En jeu : E au clavier, Y à la manette, bouton SPÉCIAL au doigt."
			return Specials.LIST[sel]["desc"] + "  " + keys
		"sonara":
			if sel >= Sonara.MODES.size():
				return "Retour au menu principal."
			var d: String = Sonara.MODES[sel]["desc"]
			if Sonara.MODES[sel]["mode"] == "carrefours":
				var vus: Array = race_records.get("son_carrefours", {}).get("lieux", [])
				d += "  Lieux découverts : %d / 3." % vus.size()
			return d
		"sonara_fin":
			return (game.race as Sonara).bilan()[1] if game.race is Sonara else ""
		"karts":
			var aide := "  Tourne avec le stick (ou en levant les mains comme sur un volant : PILOTAGE VR = MAIN). Gâchette droite : déraper. Gâchette gauche : objet." if game.xr_active else ("  Glisse le pouce gauche pour tourner, boutons DÉRAPE et OBJET à droite." if OS.has_feature("mobile") else "  Flèches : tourner. Espace : déraper (garde appuyé !). E : objet. Bas : freiner.")
			var coupe: Dictionary = KartPistes.COUPES[kart_coupe]
			if sel == 0:
				return "Gauche / droite pour changer de coupe.  " + coupe["mot"]
			if sel == 1:
				return ["Quatre", "Cinq"][int(coupe["pistes"].size() == 5)] + " courses à la suite. 15 points au premier, 12 au deuxième, 10 au troisième. Les trois meilleurs montent sur le podium." + aide
			if sel == 2:
				var p: Dictionary = Karts.PILOTES[kart_pilote]
				return "Gauche / droite pour changer.  VITESSE %s   DÉPART %s   VIRAGES %s" % [_jauge(p["vit"], 0.96, 1.04), _jauge(p["acc"], 0.7, 1.3), _jauge(p["man"], 0.85, 1.17)]
			if sel - 3 >= coupe["pistes"].size():
				return "Retour au menu principal."
			return Karts.PISTES[coupe["pistes"][sel - 3]]["desc"] + aide
		"kart_fin", "kart_podium":
			if not game.race is Karts:
				return ""
			var l := []
			var i := 0
			if game.kart_manche < 0:
				for k in game.kart_arrivee:
					i += 1
					l.append("%d. %s" % [i, "> TOI <" if k == kart_pilote else Karts.PILOTES[k]["nom"]])
				return "     ".join(l)
			var pts: Dictionary = game.kart_points()
			for k in game.kart_general():
				i += 1
				l.append("%d. %s %d pts" % [i, "> TOI <" if k == kart_pilote else Karts.PILOTES[k]["nom"], pts[k]])
			return "CLASSEMENT GÉNÉRAL :  " + "     ".join(l)
		"course":
			if sel >= Race.CIRCUITS.size():
				return "Retour au menu principal."
			var c: Dictionary = Race.CIRCUITS[sel]
			var rec: Dictionary = race_records.get(c["id"], {})
			var extra := ""
			if c.get("combat", false):
				extra += "  Objet : E / bouton Y / Y de la manette VR gauche."
			if rec.has("lap"):
				extra = "  Meilleur tour : " + Race.fmt_time(float(rec["lap"])) + "."
			return c["desc"] + extra
		"course_fin":
			if game.race == null:
				return ""
			var lines := []
			var i := 1
			for e in game.race.standings():
				lines.append("%d. %s %s" % [i, ("> TOI <" if e["me"] else e["name"]), Race.fmt_time(e["time"])])
				i += 1
			return "     ".join(lines)
		"ending":
			if sel == 0:
				return "Garde ton vaisseau et ton score, passe à la boutique, puis plonge dans le trou noir : un tout autre monde t'attend."
			return "Tu as vaincu l'Oméga et traversé les quatre secteurs. Le Noyau de la galaxie est libre !"
		"title":
			if sel == 1:
				return "Une planète de conte de fées, peinte comme un livre d'images : champignons géants, rivière de lumière et Dragon-Lune. Délivre les créatures ensorcelées !"
			if sel == 2:
				return "Une ville géante dessinée comme une affiche des années 30 : gratte-ciel d'or, colosses qui te suivent du regard et big band. Réveille le Colosse Zénith !"
			if sel == 3:
				return "Un monde noir où seul le son se voit : attrape la mélodie, choisis ta route aux carrefours ou fuis le Silence. Trois nouveaux modes de jeu !"
			if sel == 4:
				return "De vraies courses de karts : volant, dérapages, cadeaux et pièces. 8 pilotes, 14 circuits et trois Grands Prix avec podium !"
			if sel == 5:
				return "Mode COURSE : 6 circuits de folie et 3 grandes courses de combat (armes et pièges sur la route), 3 tours contre 5 pilotes."
			return "Déplacement : flèches ou ZQSD   Tir : Espace   Super tir : B   Spécial : E   Tonneau : R   Vue : V   Pause : Échap"
	return ""


## Pilote choisi pour les karts (gardé d'une partie à l'autre).
var kart_pilote := 0
## Coupe affichée dans le menu des karts (et coupe du Grand Prix en cours).
var kart_coupe := 0


static func _jauge(v: float, lo: float, hi: float) -> String:
	var n := clampi(1 + roundi((v - lo) / (hi - lo) * 4.0), 1, 5)
	return "%d/5" % n


func refresh() -> void:
	if current == "":
		return
	hud.open_menu(_title(), hud._menu_help.text)
	hud.set_menu(_rows(), sel, _header(), _desc())


## Texte du menu pour le HUD du casque VR.
func text() -> String:
	var lines := [_title()]
	var h := _header()
	if h != "":
		lines.append(h)
	var rows := _rows()
	for i in rows.size():
		lines.append(("> " if i == sel else "  ") + rows[i]["name"] + "  " + rows[i]["price"])
	return "\n".join(lines)


# ------------------------------------------------------------------ actions
func move(step: int) -> void:
	var n := _rows().size()
	if n == 0:
		return
	sel = wrapi(sel + step, 0, n)
	if current == "scores":
		sel = n - 1
	audio.play_ui("menu", -10.0)
	refresh()


func click(index: int) -> void:
	if current == "":
		return
	sel = index
	activate(0)


## dir = 0 : valider ; -1 / +1 : gauche / droite (réglages).
func activate(dir: int) -> void:
	var id := current
	match id:
		"title":
			if dir != 0:
				return
			match sel:
				0:
					game.first_sector = 0
					close()
					game.start_from_menu()
				1:
					game.first_sector = SpaceEnv.FIRST_FAIRY
					close()
					game.start_from_menu()
				2:
					game.first_sector = SpaceEnv.FIRST_CITY
					close()
					game.start_from_menu()
				3: game.open_sonara_select()
				4: game.open_kart_select()
				5: game.open_race_select()
				6: open("options")
				7:
					last_rank = -1
					open("scores")
				8: get_tree().quit()
		"options":
			_change_option(dir)
		"pause":
			if dir != 0:
				return
			if game.state == "race":
				match sel:
					0: game.resume()
					1: game.restart_race()
					2: open("options")
					3: game.abandon()
				return
			match sel:
				0: game.resume()
				1: open("options")
				2: game.abandon()
		"course":
			if dir != 0:
				return
			if sel >= Race.CIRCUITS.size():
				back()
			else:
				audio.play_ui("start", -4.0)
				game.start_race(sel)
		"karts":
			if sel == 0:
				kart_coupe = wrapi(kart_coupe + (1 if dir == 0 else dir), 0, KartPistes.COUPES.size())
				audio.play_ui("menu", -6.0, 1.2)
				refresh()
				return
			if sel == 2:
				kart_pilote = wrapi(kart_pilote + (1 if dir == 0 else dir), 0, Karts.PILOTES.size())
				save_options()
				audio.play_ui("menu", -6.0, 1.2)
				refresh()
				return
			if dir != 0:
				return
			var pistes: Array = KartPistes.COUPES[kart_coupe]["pistes"]
			if sel - 3 >= pistes.size():
				back()
				return
			audio.play_ui("start", -4.0)
			if sel == 1:
				game.start_grand_prix()
			else:
				game.start_kart(pistes[sel - 3])
		"kart_fin":
			if dir != 0:
				return
			if game.kart_manche >= 0:
				if sel == 1:
					game.open_kart_select()
				elif game.kart_manche < KartPistes.COUPES[kart_coupe]["pistes"].size() - 1:
					game.start_kart(KartPistes.COUPES[kart_coupe]["pistes"][game.kart_manche + 1], game.kart_manche + 1)
				else:
					game.podium_kart()
				return
			match sel:
				0: game.start_kart(game.kart_index)
				1:
					# Le suivant de la même coupe, dans l'ordre du menu.
					var pistes: Array = KartPistes.COUPES[KartPistes.coupe_de(game.kart_index)]["pistes"]
					game.start_kart(pistes[(pistes.find(game.kart_index) + 1) % pistes.size()])
				2: game.open_kart_select()
				3: game.show_title()
		"kart_podium":
			if dir != 0:
				return
			match sel:
				0: game.start_grand_prix()
				1: game.open_kart_select()
				2: game.show_title()
		"sonara":
			if dir != 0:
				return
			if sel >= Sonara.MODES.size():
				back()
			else:
				audio.play_ui("start", -4.0)
				game.start_sonara(sel)
		"sonara_fin":
			if dir != 0:
				return
			match sel:
				0: game.start_sonara(game.sonara_index)
				1: game.open_sonara_select()
				2: game.show_title()
		"course_fin":
			if dir != 0:
				return
			match sel:
				0: game.start_race(game.race_index)
				1: game.start_race((game.race_index + 1) % Race.CIRCUITS.size())
				2: game.open_race_select()
				3: game.show_title()
		"ending":
			if dir != 0:
				return
			match sel:
				0: game.continue_beyond()
				1:
					close()
					game.start_from_menu()
				2: open("scores")
				3: game.show_title()
		"over":
			if dir != 0:
				return
			match sel:
				0:
					close()
					game.start_from_menu()
				1: open("scores")
				2: game.show_title()
		"scores":
			if dir == 0:
				back()
		"shop":
			if dir == 0:
				game.shop_buy(sel)
		"arsenal":
			if dir == 0:
				game.arsenal_pick(sel)


func _change_option(dir: int) -> void:
	var step := 1 if dir == 0 else dir
	match sel:
		0: music_vol = clampi(music_vol + dir, 0, 10) if dir != 0 else wrapi(music_vol + 1, 0, 11)
		1: sfx_vol = clampi(sfx_vol + dir, 0, 10) if dir != 0 else wrapi(sfx_vol + 1, 0, 11)
		2: difficulty = wrapi(difficulty + step, 0, DIFFS.size())
		3: shake = not shake
		4:
			graphics = wrapi(graphics + step, 0, GFX.size())
			game.apply_graphics()
		5:
			game.toggle_view()
			return
		6:
			vr_mode = wrapi(vr_mode + step, 0, VR_MODES.size())
			game.apply_vr_mode()
		7:
			vr_hand = not vr_hand
			game.recenter()
		8:
			if dir == 0:
				back()
			return
	apply_volumes()
	save_options()
	audio.play_ui("menu", -6.0, 1.2)
	refresh()


func back() -> void:
	match current:
		"options":
			var to := _options_back
			open(to)
		"scores":
			if game.state == "over":
				open("over")
			elif game.state == "ending":
				open("ending")
			else:
				open("title")
		"pause":
			game.resume()
		"shop":
			game.close_shop()
		"arsenal":
			game.arsenal_pick(Specials.index_of(game.specials.current))
		"title":
			if not OS.has_feature("mobile") and not game.xr_active:
				get_tree().quit()
		"course":
			open("title")
			sel = 5
			refresh()
		"karts":
			open("title")
			sel = 4
			refresh()
		"kart_fin", "kart_podium":
			game.open_kart_select()
		"sonara":
			open("title")
			sel = 3
			refresh()
		"sonara_fin":
			game.open_sonara_select()
		"course_fin":
			game.open_race_select()


# ------------------------------------------------------------------ entrées
func _process(delta: float) -> void:
	if current == "" or Engine.get_process_frames() == _opened_frame:
		return
	if game.capture_dir != "":
		return
	if Input.is_action_just_pressed("move_up"):
		move(-1)
	elif Input.is_action_just_pressed("move_down"):
		move(1)
	elif Input.is_action_just_pressed("move_left"):
		activate(-1)
	elif Input.is_action_just_pressed("move_right"):
		activate(1)
	elif Input.is_action_just_pressed("fire") or Input.is_action_just_pressed("start"):
		activate(0)
	elif Input.is_action_just_pressed("pause"):
		back()
	if game.xr_active:
		# Stick : un cran par mouvement ; gâchette pour valider.
		var v: Vector2 = game._input_vector()
		_stick -= delta
		if v.length() < 0.3:
			_stick = 0.0
		elif _stick <= 0.0:
			_stick = 0.3
			if absf(v.y) > absf(v.x):
				move(-1 if v.y > 0.0 else 1)
			else:
				activate(1 if v.x > 0.0 else -1)
		var b: Vector2i = game._xr_buttons()
		if b.x == 1 and not _trigger_held:
			activate(0)
		_trigger_held = b.x == 1
		var back_now: bool = game.xr_back_pressed()
		if back_now and not _back_held:
			back()
		_back_held = back_now
