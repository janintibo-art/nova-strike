class_name JouetMondes
extends RefCounted
## Décors, arches, grands monuments et gêneurs des circuits de karts 5 à 14, dans la même pâte que jouet.gd.
## Un nom peut porter une couleur : « touffe:7FBF4A », « fleur:FF7FB8 », « caillou:5A3B42 ».

const O := Vector3.ZERO
const BLANC := Color.WHITE
const NOIR := Color("2B2233")


static func v(x: float, y: float, z: float) -> Vector3:
	return Vector3(x, y, z)


## n pièces en rond : chacune reçoit son angle.
static func _rond(n: int, f: Callable) -> Array:
	var r := []
	for i in n:
		r.append_array(f.call(TAU * i / n, i))
	return r


## Arc au-dessus de la route.
static func _arc(n: int, large: float, haut: float, f: Callable) -> Array:
	var r := []
	for i in n:
		var a := PI * i / (n - 1.0)
		r.append_array(f.call(v(cos(a) * large, sin(a) * haut - 0.4, 0), i, a))
	return r


static func _yeux(p: Vector3, e: float, t: float) -> Array:
	return [["boule", p + v(-e, 0, 0), v(t, t * 1.3, t * 0.5), NOIR], ["boule", p + v(e, 0, 0), v(t, t * 1.3, t * 0.5), NOIR]]


static func decor(nom: String) -> ArrayMesh:
	var c := Color(nom.get_slice(":", 1)) if ":" in nom else BLANC
	return Jouet.forme(_pieces(nom.get_slice(":", 0), c))


static func _pieces(nom: String, c: Color) -> Array:
	match nom:
		# ------------------------------------------------ petites choses au sol
		"touffe":
			return _rond(6, func(a, k): return [["lame", v(cos(a) * 0.16, 0.34, sin(a) * 0.16), v(0.13, 0.7 + 0.22 * (k % 3), 0.03), c.lightened(0.12 * (k % 3)), v(sin(a) * 22, -rad_to_deg(a), -cos(a) * 22)]])
		"fleur":
			return [["boite", v(0, 0.25, 0), v(0.04, 0.5, 0.04), Color("3FA868")], ["bille", v(0, 0.55, 0), v(0.16, 0.12, 0.16), Color("FFE066")]] + _rond(5, func(a, _k): return [["bille", v(cos(a) * 0.15, 0.53, sin(a) * 0.15), v(0.2, 0.06, 0.14), c, v(0, -rad_to_deg(a), 0)]])
		"caillou":
			return [["bille", v(0, 0.12, 0), v(0.6, 0.4, 0.5), c], ["bille", v(0.36, 0.08, 0.1), v(0.34, 0.26, 0.3), c.lightened(0.15)]]
		"pique":
			return [["cone", v(0, 0.4, 0), v(0.26, 0.9, 0.26), c, v(6, 0, 5)], ["cone", v(0.18, 0.24, 0.05), v(0.2, 0.55, 0.2), c.lightened(0.25), v(0, 0, -24)], ["cone", v(-0.17, 0.2, -0.05), v(0.18, 0.48, 0.18), c.darkened(0.12), v(0, 0, 26)]]
		"bouffee":
			return [["bille", v(0, 0.1, 0), v(0.9, 0.5, 0.8), c], ["bille", v(0.4, 0.06, 0.1), v(0.6, 0.36, 0.55), c.darkened(0.05)]]
		"legume":
			return [["bille", v(0, 0.16, 0), v(0.36, 0.34, 0.36), c]] + _rond(4, func(a, _k): return [["lame", v(cos(a) * 0.06, 0.42, sin(a) * 0.06), v(0.1, 0.34, 0.03), Color("4FB85A"), v(sin(a) * 25, 0, -cos(a) * 25)]])
		"confetti":
			return [["boite", v(-0.2, 0.03, 0), v(0.22, 0.02, 0.12), Color("FF5A5F"), v(0, 30, 0)], ["boite", v(0.2, 0.03, 0.2), v(0.22, 0.02, 0.12), Color("4FB8FF"), v(0, -50, 0)], ["boite", v(0.05, 0.03, -0.25), v(0.22, 0.02, 0.12), Color("FFD23F"), v(0, 80, 0)]]
		"bille_verre":
			return [["boule", v(0, 0.24, 0), v(0.48, 0.48, 0.48), c], ["boule", v(-0.08, 0.36, -0.12), v(0.16, 0.12, 0.12), BLANC]]
		# ------------------------------------------------ ferme
		"meule":
			return [["cyl", v(0, 1.4, 0), v(2.8, 2.4, 2.8), Color("EBC25A"), v(0, 0, 90)], ["cyl", v(0, 1.4, 0), v(1.9, 2.46, 1.9), Color("F7DC8A"), v(0, 0, 90)], ["cyl", v(0, 1.4, 0), v(0.9, 2.52, 0.9), Color("D9A53F"), v(0, 0, 90)]]
		"tournesol":
			var r := [["cyl", v(0, 2.2, 0), v(0.24, 4.4, 0.24), Color("4FA84A")], ["cyl", v(0, 4.7, 0), v(1.5, 0.4, 1.5), Color("7A4A22"), v(75, 0, 0)], ["boule", v(0.6, 1.8, 0), v(1.3, 0.14, 0.6), Color("5BBF57"), v(0, 0, 25)], ["boule", v(-0.6, 2.4, 0), v(1.3, 0.14, 0.6), Color("5BBF57"), v(0, 0, -25)]]
			return r + _rond(12, func(a, _k): return [["boule", v(cos(a) * 1.1, 4.7 + sin(a) * 1.06, sin(a) * -0.28), v(1.0, 0.44, 0.14), Color("FFC93C"), v(0, 0, rad_to_deg(a))]])
		"pommier":
			var r := [["cyl", v(0, 1.4, 0), v(0.8, 2.8, 0.8), Color("8A5A34")], ["boule", v(0, 4.4, 0), v(4.6, 3.8, 4.6), Color("5CBF52")], ["boule", v(1.4, 3.7, 0.6), v(2.8, 2.4, 2.8), Color("6FD063")], ["boule", v(-1.3, 3.9, -0.6), v(2.9, 2.5, 2.9), Color("4EAD48")]]
			return r + _rond(7, func(a, k): return [["bille", v(cos(a) * 2.15, 3.8 + (k % 3) * 0.6, sin(a) * 2.15), v(0.5, 0.5, 0.5), Color("E63950")]])
		"grange":
			return [["boite", v(0, 2.4, 0), v(7, 4.8, 9), Color("C8413B")], ["lame", v(0, 6.2, 0), v(8, 2.8, 9.8), Color("6B4A3A")], ["boite", v(0, 1.8, 4.55), v(3.2, 3.6, 0.2), BLANC], ["boite", v(0, 1.8, 4.62), v(2.7, 3.1, 0.2), Color("A83430")], ["boite", v(0, 5.6, 4.7), v(1.2, 1.2, 0.3), Color("FFE9A8")],
				["cyl", v(6, 4.5, -1), v(3.6, 9, 3.6), Color("DDE3EC")], ["boule", v(6, 9, -1), v(3.7, 3, 3.7), Color("9FB2C8")]]
		"porte_ferme":
			var r := [["boite", v(0, 8.3, 0), v(26, 0.9, 0.9), Color("8A5A34")], ["boite", v(0, 7.0, 0), v(8, 1.8, 0.5), Color("E8C48A")]]
			for s in [-1.0, 1.0]:
				r.append_array([["boite", v(s * 11.7, 4, 0), v(1.1, 8.6, 1.1), Color("A06A3E")], ["cyl", v(s * 11.7, 1.4, 0), v(3.4, 2.6, 3.4), Color("EBC25A"), v(90, 0, 0)], ["cyl", v(s * 11.7, 9.6, 0), v(2.2, 0.5, 2.2), Color("7A4A22"), v(90, 0, 0)]])
				r.append_array(_rond(10, func(a, _k): return [["boule", v(s * 11.7 + cos(a) * 1.6, 9.6 + sin(a) * 1.6, 0), v(1.4, 0.6, 0.3), Color("FFC93C"), v(0, 0, rad_to_deg(a))]]))
			return r
		"moulin":
			var r := [["cyl", v(0, 1, 0), v(11, 2, 11), Color("9FB07A")]]
			for k in 6:
				r.append(["cyl", v(0, 3.2 + k * 2.4, 0), v(8 - k * 0.6, 2.42, 8 - k * 0.6), Color("F5EBD8") if k % 2 == 0 else Color("EADBBF")])
			r.append_array([["cone", v(0, 19.2, 0), v(7, 4.4, 7), Color("C8413B")], ["boite", v(0, 3.6, 3.7), v(1.8, 3.2, 0.6), Color("7A4A22")], ["cyl", v(0, 16, 3.4), v(0.9, 3.4, 0.9), Color("5B4470"), v(90, 0, 0)]])
			return r + _rond(4, func(a, _k): return [["boite", v(sin(a) * 3.1, 11, cos(a) * 3.1), v(1.1, 1.5, 1.1), Color("7FC8FF"), v(0, rad_to_deg(a), 0)]])
		"ailes":
			var r := [["boule", O, v(1.6, 1.6, 1.2), Color("C8413B")]]
			for k in 4:
				var a := TAU * k / 4.0
				var d := v(cos(a), sin(a), 0)
				r.append(["boite", d * 4.6, v(9.0, 0.35, 0.3), Color("8A5A34"), v(0, 0, rad_to_deg(a))])
				r.append(["boite", d * 5.4 + v(-sin(a), cos(a), 0) * 0.95, v(6.6, 1.6, 0.12), Color("FFF6E0"), v(0, 0, rad_to_deg(a))])
			return r
		"poule":
			return [["boule", v(0, 0.95, 0.1), v(1.3, 1.3, 1.7), BLANC], ["boule", v(0, 1.85, -0.5), v(0.8, 0.9, 0.8), BLANC], ["cone", v(0, 1.8, -1.02), v(0.3, 0.45, 0.3), Color("FFB03A"), v(-90, 0, 0)], ["boule", v(0, 2.35, -0.5), v(0.2, 0.45, 0.6), Color("E63950")], ["boule", v(0, 1.45, -0.9), v(0.2, 0.36, 0.2), Color("E63950")],
				["boule", v(0, 1.5, 1.0), v(0.5, 1.0, 0.6), Color("EADBBF"), v(35, 0, 0)], ["boule", v(-0.65, 1.0, 0.2), v(0.3, 0.8, 1.1), Color("EADBBF")], ["boule", v(0.65, 1.0, 0.2), v(0.3, 0.8, 1.1), Color("EADBBF")], ["cyl", v(-0.25, 0.2, 0), v(0.12, 0.4, 0.12), Color("FFB03A")], ["cyl", v(0.25, 0.2, 0), v(0.12, 0.4, 0.12), Color("FFB03A")]] + _yeux(v(0, 1.98, -0.86), 0.2, 0.13)
		# ------------------------------------------------ banquise
		"sapin_neige":
			var r := [["cyl", v(0, 0.8, 0), v(0.7, 1.6, 0.7), Color("7A5A48")]]
			for k in 3:
				r.append(["cone", v(0, 2.8 + k * 1.9, 0), v(4.6 - k * 1.1, 3.2, 4.6 - k * 1.1), Color("3E8F7A")])
				r.append(["cone", v(0, 3.35 + k * 1.9, 0), v(3.5 - k * 0.9, 2.3, 3.5 - k * 0.9), Color("F4FBFF")])
			return r
		"igloo":
			return [["boule", v(0, 0, 0), v(6.4, 6.4, 6.4), Color("E6F5FF")], ["cyl", v(0, 0.7, 3.4), v(2.8, 2.4, 2.8), Color("CFE9FA"), v(90, 0, 0)], ["cyl", v(0, 0.7, 4.5), v(1.9, 0.3, 1.9), Color("35608F"), v(90, 0, 0)], ["anneau", v(0, 1.2, 0), v(6.2, 2, 6.2), Color("B9DDF5")], ["anneau", v(0, 2.3, 0), v(4.7, 2, 4.7), Color("B9DDF5")]]
		"glacon":
			return [["cone", v(0, 3.2, 0), v(3.4, 7.4, 3), Color("8FD8FF"), v(4, 0, 6)], ["cone", v(1.8, 1.8, 0.6), v(2.4, 4.4, 2.2), Color("BDEBFF"), v(0, 0, -16)], ["cone", v(-1.6, 1.5, -0.4), v(2.2, 3.8, 2), Color("6FC4F5"), v(8, 0, 18)]]
		"bonhomme":
			return [["boule", v(0, 1.1, 0), v(2.8, 2.6, 2.8), BLANC], ["boule", v(0, 2.9, 0), v(2.0, 1.9, 2.0), BLANC], ["boule", v(0, 4.3, 0), v(1.4, 1.4, 1.4), BLANC], ["cone", v(0, 4.3, 0.95), v(0.25, 0.9, 0.25), Color("FF8A3D"), v(90, 0, 0)], ["cyl", v(0, 5.0, 0), v(1.7, 0.14, 1.7), NOIR], ["cyl", v(0, 5.5, 0), v(1.1, 1.0, 1.1), NOIR], ["anneau", v(0, 3.7, 0), v(1.6, 1.6, 1.6), Color("E63950")]] + _yeux(v(0, 4.5, 0.62), 0.25, 0.17)
		"arche_glace":
			return _arc(17, 12.0, 9.4, func(p, i, a): return [["boite", p, v(2.3, 2.1, 2.1), Color("BDEBFF") if i % 2 == 0 else Color("E9F8FF"), v(0, 0, rad_to_deg(a))]]) + _arc(7, 9.6, 8.0, func(p, _i, _a): return [["cone", p + v(0, 0.2, 0), v(0.6, 1.7, 0.6), Color("8FD8FF"), v(180, 0, 0)]]).slice(1, 6)
		"palais_glace":
			var r := [["boite", v(0, 5, 0), v(13, 10, 11), Color("CFEFFF")], ["boite", v(0, 10.4, 0), v(14, 1, 12), Color("F4FBFF")], ["boite", v(0, 2.6, 5.6), v(3.2, 5.2, 0.6), Color("4F9FD8")]]
			for k in 5:
				var p := [v(-7, 0, 5), v(7, 0, 5), v(-7, 0, -5), v(7, 0, -5), v(0, 0, 0)][k] as Vector3
				var h := 22.0 if k == 4 else 13.0
				r.append(["cyl", p + v(0, h / 2, 0), v(4, h, 4), Color("A9DFFB") if k < 4 else Color("D9F3FF")])
				r.append(["cone", p + v(0, h + 2.8, 0), v(5, 6, 5), Color("4FA8F0")])
				r.append(["boule", p + v(0, h + 6, 0), v(0.8, 0.8, 0.8), Color("FFE066")])
			return r
		"pingouin":
			return [["boule", v(0, 0.95, 0), v(1.25, 1.8, 1.15), Color("2F3E66")], ["boule", v(0, 0.85, -0.2), v(0.95, 1.4, 0.95), BLANC], ["boule", v(0, 1.85, 0), v(0.95, 0.85, 0.9), Color("2F3E66")], ["cone", v(0, 1.8, -0.55), v(0.28, 0.4, 0.2), Color("FFA62B"), v(-90, 0, 0)], ["boule", v(-0.68, 1.0, 0), v(0.18, 1.0, 0.5), Color("2F3E66"), v(0, 0, -18)], ["boule", v(0.68, 1.0, 0), v(0.18, 1.0, 0.5), Color("2F3E66"), v(0, 0, 18)],
				["boule", v(-0.3, 0.08, -0.25), v(0.45, 0.16, 0.6), Color("FFA62B")], ["boule", v(0.3, 0.08, -0.25), v(0.45, 0.16, 0.6), Color("FFA62B")], ["anneau", v(0, 1.45, 0), v(0.95, 1.0, 0.95), Color("E63950")], ["boule", v(-0.2, 1.95, -0.38), v(0.24, 0.26, 0.12), BLANC], ["boule", v(0.2, 1.95, -0.38), v(0.24, 0.26, 0.12), BLANC]] + _yeux(v(0, 1.95, -0.44), 0.19, 0.11)
		# ------------------------------------------------ jungle
		"arbre_geant":
			var r := [["cyl", v(0, 4.5, 0), v(1.7, 9, 1.7), Color("7A5636")]]
			r.append_array(_rond(5, func(a, _k): return [["cone", v(cos(a) * 1.0, 0.9, sin(a) * 1.0), v(1.2, 2.6, 1.2), Color("6B4A2E"), v(sin(a) * 18, 0, -cos(a) * -18)]]))
			for k in 4:
				r.append(["boule", v([0, 2.4, -2.2, 0.4][k], [10.4, 9.0, 9.3, 9.0][k], [0, 0.6, -0.8, 2.2][k]), v(5.6, 3.6, 5.6) if k == 0 else v(4.2, 2.6, 4.2), [Color("2FA05A"), Color("3DB86A"), Color("279050"), Color("46C274")][k]])
			for k in 3:
				r.append(["cyl", v([2.6, -2.4, 0.8][k], 6.4, [1.2, -1.0, 2.6][k]), v(0.14, 4.4, 0.14), Color("7FCB5A")])
			return r
		"feuille_geante":
			return _rond(8, func(a, k): return [["boule", v(cos(a) * 1.5, 1.5 + (k % 2) * 0.7, sin(a) * 1.5), v(3.4, 0.2, 1.1), Color("38B85F") if k % 2 == 0 else Color("5BD47A"), v(0, -rad_to_deg(a), 32)]]) + [["boule", v(0, 1.9, 0), v(0.8, 1.2, 0.8), Color("FF6FA8")]]
		"totem":
			var r := []
			for k in 3:
				var c1 := [Color("D98E45"), Color("4FB0A5"), Color("D8574A")][k] as Color
				var y := 1.1 + k * 2.2
				r.append_array([["boite", v(0, y, 0), v(2.2, 2.1, 2.0), c1], ["boite", v(0, y - 0.45, 1.05), v(1.3, 0.35, 0.2), NOIR], ["boule", v(-0.5, y + 0.3, 1.0), v(0.5, 0.5, 0.25), BLANC], ["boule", v(0.5, y + 0.3, 1.0), v(0.5, 0.5, 0.25), BLANC]] + _yeux(v(0, y + 0.3, 1.12), 0.5, 0.2))
			return r + [["boite", v(-1.9, 5.6, 0), v(1.8, 0.7, 0.4), Color("FFD23F"), v(0, 0, -20)], ["boite", v(1.9, 5.6, 0), v(1.8, 0.7, 0.4), Color("FFD23F"), v(0, 0, 20)]]
		"porte_jungle":
			var r := [["boite", v(0, 9.0, 0), v(27, 1.9, 2.4), Color("A89A78")], ["boite", v(0, 10.3, 0), v(10, 1.0, 2.0), Color("8F8363")], ["boule", v(0, 9.0, 1.2), v(1.8, 1.5, 0.6), Color("5BE3B0")]]
			for s in [-1.0, 1.0]:
				for k in 4:
					r.append(["boite", v(s * 11.9, 1.0 + k * 2.1, 0), v(2.6 - (k % 2) * 0.3, 2.06, 2.5), Color("B5A783") if k % 2 == 0 else Color("988B69")])
				for k in 4:
					r.append(["boule", v(s * (9.0 + k * 1.2), 7.6 - k * 0.5, 0.9), v(0.9, 2.6, 0.3), Color("46C274")])
			return r
		"pyramide":
			var r := []
			for k in 6:
				r.append(["boite", v(0, 1.5 + k * 3.0, 0), v(24 - k * 3.6, 3.02, 24 - k * 3.6), Color("B5A783") if k % 2 == 0 else Color("9C8F6D")])
			for s in 4:
				var a := s * 90.0
				var b := Basis(Vector3.UP, deg_to_rad(a))
				for k in 11:
					r.append(["boite", b * v(0, 0.9 + k * 1.6, 12.6 - k * 1.0), v(4.4, 1.7, 1.6), Color("CDBF98"), v(0, a, 0)])
			r.append_array([["boite", v(0, 20.4, 0), v(5, 5, 5), Color("8F8363")], ["boite", v(0, 23.4, 0), v(6.4, 1.1, 6.4), Color("CDBF98")]])
			return r + _rond(9, func(a, k): return [["boule", v(cos(a) * (11 - k), 3 + k * 1.7, sin(a) * (11 - k)), v(3.4, 1.4, 3.4), Color("3DB86A")]])
		"pyramide_feux":
			return _rond(4, func(a, _k): return [["boite", v(sin(a) * 2.55, 20.2, cos(a) * 2.55), v(1.8, 3.2, 0.2), Color("5BFFC4"), v(0, rad_to_deg(a), 0)]]) + [["boule", v(0, 26.2, 0), v(2.6, 2.6, 2.6), Color("8CFFD8")]]
		"scarabee":
			return [["boule", v(0, 0.8, 0.2), v(1.8, 1.3, 2.2), Color("2E9FD8")], ["boite", v(0, 1.3, 0.3), v(0.08, 0.4, 1.7), Color("1B5F8F")], ["boule", v(0, 0.7, -0.95), v(1.1, 0.9, 0.8), Color("1B5F8F")], ["cone", v(0, 1.2, -1.4), v(0.3, 1.1, 0.3), Color("FFD23F"), v(-40, 0, 0)], ["boule", v(-0.5, 1.4, 0.4), v(0.4, 0.2, 0.5), Color("7FE0FF")], ["boule", v(0.5, 1.35, 0.0), v(0.4, 0.2, 0.5), Color("7FE0FF")]] + _rond(6, func(a, _k): return [["boite", v(cos(a) * 1.0, 0.35, sin(a) * 1.0), v(0.7, 0.14, 0.14), NOIR, v(0, -rad_to_deg(a), -30)]]) + _yeux(v(0, 0.9, -1.3), 0.3, 0.2)
		# ------------------------------------------------ canyon
		"cactus":
			var t := Color("4FA35A")
			return [["cyl", v(0, 2.8, 0), v(1.3, 5.6, 1.3), t], ["boule", v(0, 5.6, 0), v(1.3, 1.3, 1.3), t], ["cyl", v(-1.2, 2.6, 0), v(0.8, 1.6, 0.8), t, v(0, 0, 90)], ["cyl", v(-1.9, 3.5, 0), v(0.85, 1.9, 0.85), t], ["boule", v(-1.9, 4.5, 0), v(0.85, 0.85, 0.85), t], ["boule", v(-1.9, 2.6, 0), v(0.85, 0.85, 0.85), t],
				["cyl", v(1.2, 3.3, 0), v(0.75, 1.5, 0.75), t], ["boule", v(1.3, 2.6, 0), v(1.6, 0.8, 0.8), t], ["boule", v(1.2, 4.1, 0), v(0.75, 0.75, 0.75), t], ["bille", v(0, 6.4, 0), v(0.7, 0.45, 0.7), Color("FF6FA8")], ["bille", v(-1.9, 5.0, 0), v(0.45, 0.3, 0.45), Color("FFD23F")]]
		"mesa":
			var r := []
			for k in 5:
				r.append(["cyl", v(sin(k * 1.7) * 0.4, 1.2 + k * 2.2, cos(k * 2.1) * 0.4), v(9.5 - k * 0.9, 2.26, 8.0 - k * 0.7), [Color("C8683C"), Color("E08A52"), Color("B5552F"), Color("EBA56A"), Color("C8683C")][k]])
			return r
		"chariot":
			var r := [["boite", v(0, 1.7, 0), v(2.4, 1.0, 4.4), Color("9A6236")], ["cyl", v(0, 2.9, 0), v(2.9, 4.2, 3.2), Color("F6EAD0"), v(90, 0, 0)]]
			for s in [-1.3, 1.3]:
				for z in [-1.4, 1.4]:
					r.append_array([["anneau", v(s, 1.0, z), v(2.0, 1.4, 2.0), Color("6B4226"), v(0, 0, 90)], ["boite", v(s, 1.0, z), v(0.12, 1.8, 0.16), Color("6B4226")], ["boite", v(s, 1.0, z), v(0.12, 0.16, 1.8), Color("6B4226")]])
			return r
		"arche_canyon":
			return _arc(15, 12.6, 9.0, func(p, i, _a): return [["boule", p, v(4.2, 3.4, 4.0), [Color("C8683C"), Color("E08A52"), Color("B5552F")][i % 3]]])
		"chateau_eau":
			var r := [["cyl", v(0, 17, 0), v(10, 8, 10), Color("A86A3E")], ["cone", v(0, 23, 0), v(11.5, 4.4, 11.5), Color("6B4A3A")], ["anneau", v(0, 14.6, 0), v(10.4, 5, 10.4), Color("5B6078")], ["anneau", v(0, 19.0, 0), v(10.4, 5, 10.4), Color("5B6078")], ["boite", v(0, 12.6, 0), v(11, 0.8, 11), Color("7A4E30")], ["cyl", v(0, 6, 0), v(1.2, 12, 1.2), Color("5B6078")]]
			for s in [-1.0, 1.0]:
				for z in [-1.0, 1.0]:
					r.append(["cyl", v(s * 4.6, 6, z * 4.6), v(0.9, 13, 0.9), Color("8A5A34"), v(z * -4, 0, s * 4)])
				r.append(["boite", v(0, 6, s * 4.9), v(12, 0.4, 0.4), Color("8A5A34"), v(0, 0, 42)])
				r.append(["boite", v(0, 6, s * 4.9), v(12, 0.4, 0.4), Color("8A5A34"), v(0, 0, -42)])
			return r
		"virevoltant":
			var r := []
			for k in 7:
				r.append(["anneau", v(0, 1.0, 0), v(1.9, 0.9, 1.9), Color("B58A4A") if k % 2 == 0 else Color("8F6A36"), v(k * 53, k * 31, k * 77)])
			return r
		# ------------------------------------------------ fête foraine
		"chapiteau":
			var r := _rond(12, func(a, k): return [["boite", v(sin(a) * 4.0, 2.0, cos(a) * 4.0), v(2.15, 4.0, 0.3), Color("E63950") if k % 2 == 0 else BLANC, v(0, rad_to_deg(a), 0)], ["lame", v(sin(a) * 2.2, 5.6, cos(a) * 2.2), v(2.5, 5.0, 0.2), BLANC if k % 2 == 0 else Color("E63950"), v(-52, rad_to_deg(a), 0)]])
			return r + [["cone", v(0, 5.7, 0), v(8.6, 3.6, 8.6), Color("C82F45")], ["cyl", v(0, 8.0, 0), v(0.2, 2.4, 0.2), BLANC], ["lame", v(0.7, 8.8, 0), v(0.8, 1.4, 0.1), Color("FFD23F"), v(0, 0, -90)]]
		"popcorn":
			var r := []
			for k in 8:
				var a := TAU * k / 8.0
				r.append(["boite", v(sin(a) * 1.35, 1.9, cos(a) * 1.35), v(1.15, 3.8, 0.25), Color("E63950") if k % 2 == 0 else BLANC, v(8, rad_to_deg(a), 0)])
			for k in 14:
				var a := k * 2.4
				r.append(["bille", v(cos(a) * sqrt(k) * 0.4, 4.4 - k * 0.05 + (k % 3) * 0.2, sin(a) * sqrt(k) * 0.4), v(1.0, 0.9, 1.0), Color("FFF3C4") if k % 3 else Color("FFE08A")])
			return r
		"bouquet":
			var r := [["cyl", v(0, 0.6, 0), v(0.9, 1.2, 0.9), Color("4B4E80")]]
			for k in 7:
				var a := TAU * k / 6.0
				var p := v(cos(a) * 1.4, 6.4 + (k % 2) * 0.8, sin(a) * 1.4) if k < 6 else v(0, 7.9, 0)
				r.append_array([["boule", p, v(1.7, 2.0, 1.7), [Color("FF5A5F"), Color("FFD23F"), Color("4FB8FF"), Color("5BE37D"), Color("FF8AD0"), Color("B08CFF"), Color("FF9A3D")][k]], ["cyl", v(p.x * 0.5, 3.4, p.z * 0.5), v(0.05, 5.0, 0.05), BLANC, v(p.z * 12, 0, -p.x * 12)]])
			return r
		"arche_foraine":
			return _arc(25, 12.0, 9.2, func(p, i, _a): return [["boule", p, v(1.5, 1.5, 1.2), Color("4B3FA8")], ["bille", p + v(0, 0, 0.7), v(0.7, 0.7, 0.4), Color("FFE066") if i % 2 == 0 else Color("FF8AD0")]]) + [["boule", v(0, 10.4, 0), v(3.4, 3.0, 2.2), Color("FFF3E0")], ["boule", v(0, 10.3, 1.1), v(0.8, 0.8, 0.8), Color("E63950")], ["boule", v(-1.9, 10.9, 0), v(1.7, 1.7, 1.5), Color("FF9A3D")], ["boule", v(1.9, 10.9, 0), v(1.7, 1.7, 1.5), Color("FF9A3D")]] + _yeux(v(0, 10.9, 1.05), 0.7, 0.4)
		"roue_pied":
			var r := [["boite", v(0, 0.6, 0), v(14, 1.6, 7), Color("4B3FA8")]]
			for s in [-1.0, 1.0]:
				for z in [-1.8, 1.8]:
					r.append(["boite", v(s * 3.0, 8.0, z), v(0.9, 17, 0.6), Color("E9ECF5"), v(0, 0, s * 20)])
			return r + [["cyl", v(0, 15.6, 0), v(2.0, 5.0, 2.0), Color("FFD23F"), v(90, 0, 0)]]
		"roue":
			var r := [["anneau", v(0, 0, 0.9), v(26, 6, 26), Color("FF5A8F"), v(90, 0, 0)], ["anneau", v(0, 0, -0.9), v(26, 6, 26), Color("FF5A8F"), v(90, 0, 0)]]
			return r + _rond(12, func(a, k): return [["boite", v(cos(a) * 6.2, sin(a) * 6.2, 0), v(12.4, 0.3, 0.3), Color("E9ECF5"), v(0, 0, rad_to_deg(a))], ["boule", v(cos(a) * 12.4, sin(a) * 12.4, 0), v(2.8, 2.8, 2.6), [Color("FFD23F"), Color("4FB8FF"), Color("5BE37D"), Color("FF9A3D")][k % 4]], ["bille", v(cos(a) * 12.4, sin(a) * 12.4, 1.3), v(1.2, 1.2, 0.5), BLANC]])
		"balle":
			return [["boule", v(0, 1.0, 0), v(2, 2, 2), Color("4FB8FF")], ["cyl", v(0, 1.0, 0), v(2.03, 0.5, 2.03), Color("FFD23F")], ["boule", v(0, 1.86, 0), v(0.9, 0.4, 0.9), Color("E63950")], ["boule", v(0, 0.14, 0), v(0.9, 0.4, 0.9), Color("E63950")]]
		# ------------------------------------------------ sous la mer
		"corail":
			var r := []
			for k in 6:
				var a := TAU * k / 6.0
				var t := [Color("FF6F91"), Color("FF9671"), Color("FFC75F")][k % 3] as Color
				r.append_array([["cyl", v(cos(a) * 0.9, 1.8, sin(a) * 0.9), v(0.7, 3.8, 0.7), t, v(sin(a) * 24, 0, -cos(a) * 24)], ["boule", v(cos(a) * 1.75, 3.7, sin(a) * 1.75), v(1.1, 1.1, 1.1), t.lightened(0.2)], ["cyl", v(cos(a + 0.5) * 1.6, 2.2, sin(a + 0.5) * 1.6), v(0.45, 1.8, 0.45), t, v(sin(a) * 50, 0, -cos(a) * 50)]])
			return r + [["boule", v(0, 0.3, 0), v(3, 1.4, 3), Color("C85A7A")]]
		"algue":
			var r := []
			for k in 4:
				for j in 6:
					r.append(["boule", v((k - 1.5) * 0.9 + sin(j * 1.1 + k) * 0.35, 0.8 + j * 1.25, cos(k * 2.0) * 0.6), v(0.75 - j * 0.07, 1.6, 0.24), Color("2FBF8F") if (j + k) % 2 == 0 else Color("23A07A"), v(0, 0, cos(j * 1.1 + k) * 18)])
			return r
		"coquille":
			var r := []
			for k in 9:
				var a := (k - 4) * 17.0
				r.append(["boule", v(sin(deg_to_rad(a)) * 1.7, 0.6 + cos(deg_to_rad(a)) * 1.7, 0), v(0.9, 3.4, 0.9), Color("FFC9DE") if k % 2 == 0 else Color("FFE9F1"), v(-12, 0, -a)])
			return r + [["boule", v(0, 0.6, 0.9), v(1.4, 1.4, 1.4), Color("F6FBFF")], ["boule", v(0, 0.1, 0.9), v(4.2, 0.7, 2.6), Color("F2A9C4")]]
		"arche_corail":
			return _arc(19, 12.0, 9.2, func(p, i, a): return [["boule", p, v(2.2, 2.0, 2.0), [Color("FF6F91"), Color("FF9671"), Color("C86FD6")][i % 3]], ["boule", p + v(cos(a), sin(a), 0) * 1.4, v(0.9, 0.9, 0.9), Color("FFE0A8")]])
		"galion":
			var b := Color("7A5238")
			var r := [["boule", v(0, 3.4, 0), v(9, 9, 26), b, v(0, 0, 12)], ["boite", v(-0.6, 6.0, 0), v(7.4, 1.0, 20), Color("A5764C"), v(0, 0, 12)], ["boite", v(-1.0, 8.6, 9), v(7.4, 5, 5.5), Color("8F6242"), v(0, 0, 12)], ["boite", v(-1.6, 11.4, 9), v(8.2, 0.7, 6.4), Color("E0A93F"), v(0, 0, 12)]]
			for k in 3:
				var z := -6.5 + k * 6.0
				var h := [13.0, 17.0, 12.0][k] as float
				r.append_array([["cyl", v(-1.2 - h * 0.1, 6 + h / 2, z), v(0.8, h, 0.8), Color("5E3E2A"), v(0, 0, 12)], ["boite", v(-1.2 - h * 0.13, 6 + h * 0.62, z), v(8.6, h * 0.42, 0.3), Color("E6F1EC"), v(0, 0, 12)], ["boite", v(-1.2 - h * 0.13, 6 + h * 0.62, z), v(8.8, 1.0, 0.36), Color("4FB0C9"), v(0, 0, 12)]])
			for k in 6:
				r.append(["boule", v(4.0, 4.2, -8 + k * 2.8), v(1.0, 1.3, 1.3), Color("FFE08A")])
			return r + [["cyl", v(0, 6.5, -15), v(0.6, 8, 0.6), Color("5E3E2A"), v(-68, 0, 0)]]
		"poisson":
			return [["boule", O, v(1.0, 1.5, 2.2), c], ["lame", v(0, 0, 1.5), v(1.4, 1.1, 0.15), c.lightened(0.3), v(0, 90, -90)], ["boite", v(0, 0, -0.2), v(1.03, 1.3, 0.3), BLANC], ["lame", v(0, 0.9, 0.1), v(1.0, 0.7, 0.12), c.lightened(0.3), v(0, 90, 0)], ["boule", v(-0.42, 0.2, -0.7), v(0.2, 0.36, 0.36), BLANC], ["boule", v(0.42, 0.2, -0.7), v(0.2, 0.36, 0.36), BLANC], ["boule", v(-0.5, 0.2, -0.75), v(0.12, 0.2, 0.2), NOIR], ["boule", v(0.5, 0.2, -0.75), v(0.12, 0.2, 0.2), NOIR]]
		"meduse":
			return [["boule", v(0, 0, 0), v(3.4, 2.4, 3.4), Color("FF9FD8")], ["boule", v(0, 0.35, 0), v(2.4, 2.0, 2.4), Color("FFD0EC")]] + _rond(7, func(a, k): return [["boule", v(cos(a) * 1.1, -2.2 - (k % 2) * 0.6, sin(a) * 1.1), v(0.24, 3.4, 0.24), Color("E27FC4")]])
		"crabe":
			var r := [["boule", v(0, 0.75, 0), v(2.2, 1.1, 1.5), Color("FF6B4A")]]
			for s in [-1.0, 1.0]:
				r.append_array([["boule", v(s * 1.4, 1.0, -0.6), v(0.9, 0.8, 0.9), Color("FF8A5C")], ["lame", v(s * 1.5, 1.5, -0.9), v(0.4, 0.8, 0.3), Color("FF8A5C"), v(-30, 0, s * 14)], ["cyl", v(s * 0.35, 1.45, -0.4), v(0.1, 0.6, 0.1), Color("FF6B4A")], ["boule", v(s * 0.35, 1.8, -0.4), v(0.38, 0.38, 0.38), BLANC], ["boule", v(s * 0.35, 1.8, -0.58), v(0.18, 0.2, 0.1), NOIR]])
				for k in 3:
					r.append(["boite", v(s * 1.2, 0.35, -0.3 + k * 0.4), v(0.9, 0.12, 0.12), Color("E0502F"), v(0, 0, -s * 32)])
			return r
		# ------------------------------------------------ manoir
		"arbre_mort":
			var b := Color("54415F")
			return [["cyl", v(0, 2.2, 0), v(1.0, 4.6, 1.0), b, v(0, 0, 5)], ["cyl", v(-0.5, 5.4, 0), v(0.6, 3.2, 0.6), b, v(0, 0, 14)], ["cyl", v(1.2, 5.0, 0), v(0.45, 3.4, 0.45), b, v(0, 0, -42)], ["cyl", v(-1.7, 4.3, 0.4), v(0.4, 2.8, 0.4), b, v(0, 0, 56)], ["cyl", v(-1.4, 7.4, 0), v(0.32, 2.4, 0.32), b, v(0, 0, 38)], ["cyl", v(-0.4, 7.6, 0), v(0.3, 2.2, 0.3), b, v(0, 0, -22)], ["cyl", v(2.6, 6.8, 0), v(0.26, 1.9, 0.26), b, v(0, 0, -5)], ["cone", v(0, 0.5, 0), v(2.2, 1.6, 2.2), b]]
		"citrouille":
			return _rond(8, func(a, k): return [["boule", v(cos(a) * 0.8, 1.3, sin(a) * 0.8), v(1.7, 2.5, 1.7), Color("FF8A2A") if k % 2 == 0 else Color("F07A1C")]]) + [["cyl", v(0, 2.7, 0), v(0.4, 0.8, 0.4), Color("5BA04A"), v(0, 0, 14)]]
		"citrouille_feu":
			return [["lame", v(-0.55, 1.75, 1.6), v(0.6, 0.55, 0.2), Color("FFE066")], ["lame", v(0.55, 1.75, 1.6), v(0.6, 0.55, 0.2), Color("FFE066")], ["boite", v(0, 0.95, 1.63), v(1.4, 0.3, 0.2), Color("FFE066")], ["boite", v(-0.4, 1.15, 1.6), v(0.25, 0.3, 0.2), Color("FFE066")], ["boite", v(0.4, 0.75, 1.6), v(0.25, 0.3, 0.2), Color("FFE066")]]
		"tombe":
			return [["boite", v(0, 0.9, 0), v(1.7, 1.8, 0.5), Color("8E8FAE")], ["cyl", v(0, 1.8, 0), v(1.7, 0.5, 1.7), Color("8E8FAE"), v(90, 0, 0)], ["boite", v(0, 1.7, 0.28), v(0.2, 0.9, 0.06), Color("5E5F7E")], ["boite", v(0, 1.85, 0.28), v(0.6, 0.18, 0.06), Color("5E5F7E")], ["boite", v(0, 0.1, 0), v(2.3, 0.3, 1.0), Color("6E6F8E")]]
		"porte_manoir":
			var f := Color("3A3358")
			var r := [["boite", v(0, 7.0, 0), v(24, 0.3, 0.3), f]]
			r.append_array(_arc(19, 11.6, 3.4, func(p, _i, _a): return [["boule", p + v(0, 7.2, 0), v(0.9, 0.7, 0.5), f]]))
			for k in 21:
				var x := -10.0 + k
				r.append(["cone", v(x, 7.6 + 2.0 * sqrt(maxf(0.0, 1.0 - x * x / 134.0)), 0), v(0.3, 2.4, 0.3), f])
			for s in [-1.0, 1.0]:
				r.append_array([["boite", v(s * 12, 3.6, 0), v(2.2, 7.8, 2.2), Color("7A6F9A")], ["boite", v(s * 12, 7.7, 0), v(2.8, 0.6, 2.8), Color("9A8FBA")], ["boule", v(s * 12, 9.0, 0), v(2.4, 2.1, 2.4), Color("FF8A2A")], ["cyl", v(s * 12, 10.2, 0), v(0.4, 0.7, 0.4), Color("5BA04A")]])
			return r
		"manoir":
			var m := Color("6A5A92")
			var t := Color("3A2F5B")
			var r := [["boite", v(0, 6, 0), v(17, 12, 11), m], ["lame", v(0, 15, 0), v(19, 6, 12.5), t], ["boite", v(0, 2.4, 5.7), v(3, 4.8, 0.6), t], ["boite", v(0, 0.4, 7.4), v(7, 0.8, 4), Color("8E8FAE")]]
			for k in 3:
				var x := [-9.0, 9.0, 3.4][k] as float
				var h := [17.0, 14.0, 22.0][k] as float
				r.append_array([["cyl", v(x, h / 2, 1.5), v(5, h, 5), m.lightened(0.08 * k)], ["cone", v(x, h + 3.4, 1.5), v(6.4, 7.2, 6.4), t, v(0, 0, [6, -5, 3][k])], ["boule", v(x, h + 7, 1.5), v(0.6, 0.6, 0.6), Color("FFD166")]])
			return r
		"manoir_feux":
			var r := []
			for y in [4.6, 9.2]:
				for x in [-5.6, -3.0, 5.8]:
					r.append(["boite", v(x, y, 5.55), v(1.5, 2.3, 0.2), Color("FFD166")])
			for k in 3:
				r.append(["boite", v([-9.0, 9.0, 3.4][k], [13.0, 10.4, 18.0][k], 4.05), v(1.4, 2.4, 0.2), Color("9BFFB0")])
			return r
		"fantome":
			return [["boule", v(0, 1.7, 0), v(1.9, 2.0, 1.8), Color("F1F0FF")], ["cyl", v(0, 0.95, 0), v(1.85, 1.5, 1.75), Color("F1F0FF")]] + _rond(6, func(a, _k): return [["cone", v(cos(a) * 0.62, 0.05, sin(a) * 0.62), v(0.66, 0.8, 0.66), Color("DAD8F5"), v(180, 0, 0)]]) + [["boule", v(0, 1.35, -0.86), v(0.34, 0.46, 0.2), Color("4A3A78")], ["boule", v(-1.0, 1.5, -0.2), v(0.7, 0.4, 0.4), Color("F1F0FF"), v(0, 0, 25)], ["boule", v(1.0, 1.5, -0.2), v(0.7, 0.4, 0.4), Color("F1F0FF"), v(0, 0, -25)]] + _yeux(v(0, 1.95, -0.8), 0.36, 0.26)
		# ------------------------------------------------ chambre du géant
		"crayon":
			return [["cyl", v(0, 4.6, 0), v(1.7, 8.0, 1.7), c], ["cyl", v(0, 0.5, 0), v(1.75, 0.8, 1.75), Color("D5DBE8")], ["boule", v(0, 0.1, 0), v(1.7, 0.8, 1.7), Color("FF8FA3")], ["cone", v(0, 9.6, 0), v(1.7, 2.1, 1.7), Color("F1CFA0")], ["cone", v(0, 10.3, 0), v(0.62, 0.8, 0.62), c.darkened(0.2)], ["boite", v(0, 4.6, 0), v(1.74, 8.0, 0.4), c.lightened(0.15)]]
		"cubes":
			return [["boite", v(-1.3, 1.25, 0), v(2.5, 2.5, 2.5), Color("4FB8FF"), v(0, 12, 0)], ["boite", v(1.5, 1.25, 0.4), v(2.5, 2.5, 2.5), Color("FF5A5F"), v(0, -20, 0)], ["boite", v(0.1, 3.75, 0.2), v(2.5, 2.5, 2.5), Color("FFD23F"), v(0, 35, 0)], ["boite", v(-1.3, 1.25, 0), v(2.55, 1.5, 1.5), BLANC, v(0, 12, 0)], ["boite", v(1.5, 1.25, 0.4), v(1.5, 1.5, 2.55), BLANC, v(0, -20, 0)], ["cyl", v(0.1, 3.75, 0.2), v(1.6, 2.55, 1.6), BLANC, v(90, 35, 0)]]
		"de":
			var r := [["boite", v(0, 1.8, 0), v(3.6, 3.6, 3.6), Color("FFF6EA")]]
			for p in [v(0, 1.8, 1.82), v(-0.9, 2.7, 1.82), v(0.9, 0.9, 1.82), v(-1.82, 2.7, 0.9), v(-1.82, 0.9, -0.9), v(1.82, 1.8, 0), v(0, 3.62, 0), v(0.9, 3.62, 0.9), v(-0.9, 3.62, -0.9), v(0.9, 3.62, -0.9), v(-0.9, 3.62, 0.9), v(-0.9, 1.8, -1.82), v(0.9, 1.8, -1.82)]:
				r.append(["bille", p, v(0.7, 0.7, 0.7) * 0.9, Color("E63950")])
			return r
		"livres":
			var r := []
			for k in 4:
				var a := [8.0, -14.0, 4.0, 22.0][k] as float
				var t := [Color("7B5BD6"), Color("2EC4B6"), Color("FF8A3D"), Color("E63950")][k] as Color
				r.append_array([["boite", v(0, 0.75 + k * 1.5, 0), v(6.4, 1.4, 4.8), t, v(0, a, 0)], ["boite", v(0, 0.75 + k * 1.5, 0) + Basis(Vector3.UP, deg_to_rad(a)) * v(0.2, 0, 0.2), v(6.2, 1.05, 4.7), Color("FFF6EA"), v(0, a, 0)]])
			return r
		"arche_crayons":
			var r := [["boite", v(0, 9.0, 0), v(28, 1.8, 0.7), Color("FFE08A")]]
			for k in 27:
				r.append(["boite", v(-13 + k, 8.4 if k % 5 else 8.6, 0.4), v(0.12, 0.6 if k % 5 else 1.0, 0.1), NOIR])
			for s in [-1.0, 1.0]:
				r.append_array([["cyl", v(s * 12, 4.6, 0), v(1.6, 9.4, 1.6), Color("4FB8FF") if s < 0 else Color("FF5A5F")], ["cone", v(s * 12, 11.0, 0), v(1.6, 2.2, 1.6), Color("F1CFA0")], ["cone", v(s * 12, 11.7, 0), v(0.6, 0.8, 0.6), NOIR]])
			return r
		"ourson":
			var p := Color("B5794A")
			var c2 := Color("F2D6B3")
			var r := [["boule", v(0, 6, 0), v(12, 12, 10), p], ["boule", v(0, 5.6, 2.2), v(8, 8.4, 7), c2], ["boule", v(0, 14.4, 0.4), v(9.4, 8.6, 8.4), p], ["boule", v(0, 13.2, 4.0), v(4.4, 3.4, 3.4), c2], ["boule", v(0, 14.0, 5.6), v(1.4, 1.0, 0.8), NOIR]]
			for s in [-1.0, 1.0]:
				r.append_array([["boule", v(s * 3.8, 18.2, 0), v(3.6, 3.6, 2.2), p], ["boule", v(s * 3.8, 18.2, 0.8), v(2.2, 2.2, 1.6), c2], ["boule", v(s * 6.0, 7.6, 2.4), v(3.4, 7.4, 3.6), p, v(-38, 0, s * 22)], ["boule", v(s * 4.0, 1.8, 5.0), v(4.2, 4.2, 7.4), p], ["boule", v(s * 4.0, 2.0, 8.4), v(2.9, 2.9, 0.9), c2]])
				r.append(["boule", v(s * 2.6, 10.2, 4.2), v(3.6, 2.2, 1.2), Color("E63950"), v(0, 0, s * 14)])
			return r + [["boule", v(0, 10.2, 4.7), v(1.3, 1.3, 1.1), Color("C82F45")]] + _yeux(v(0, 15.6, 4.2), 1.9, 0.9)
		"toupie":
			return [["cone", v(0, 0.75, 0), v(1.9, 1.5, 1.9), Color("FF5A5F"), v(180, 0, 0)], ["cyl", v(0, 1.6, 0), v(1.95, 0.35, 1.95), Color("FFD23F")], ["cone", v(0, 2.0, 0), v(1.8, 0.6, 1.8), Color("4FB8FF")], ["cyl", v(0, 2.5, 0), v(0.25, 0.9, 0.25), BLANC], ["boule", v(0, 3.0, 0), v(0.45, 0.45, 0.45), Color("E63950")], ["boule", v(0.75, 1.65, 0), v(0.6, 0.45, 0.6), BLANC]]
		"avion_papier":
			return [["lame", v(-1.0, 0, 0), v(4.4, 2.2, 0.06), Color("F6FBFF"), v(90, 78, 0)], ["lame", v(1.0, 0, 0), v(4.4, 2.2, 0.06), Color("E3EEF9"), v(90, -78, 0)], ["lame", v(0, -0.5, 0.2), v(4.0, 1.0, 0.06), Color("CFDDEB"), v(180, 90, 0)]]
		# ------------------------------------------------ lune
		"cratere":
			return _rond(12, func(a, k): return [["boule", v(cos(a) * 3.2, 0.2, sin(a) * 3.2), v(2.2, 1.6 + (k % 3) * 0.4, 2.0), Color("C9CCE0") if k % 2 == 0 else Color("AEB2CC")]])
		"glacon_lune":
			return [["cone", v(0, 2.0, 0), v(1.6, 4.6, 1.5), Color("5BE3FF"), v(4, 0, 6)], ["cone", v(1.0, 1.2, 0.4), v(1.2, 2.9, 1.1), Color("A58BFF"), v(0, 0, -18)], ["cone", v(-0.9, 1.0, -0.3), v(1.1, 2.4, 1.0), Color("8FF0FF"), v(8, 0, 20)]]
		"dome":
			return [["cyl", v(0, 0.6, 0), v(8, 1.6, 8), Color("E9ECF5")], ["boule", v(0, 1.3, 0), v(7, 7, 7), Color("8FE0FF")], ["anneau", v(0, 1.5, 0), v(7.3, 4, 7.3), Color("FF8A3D")], ["cyl", v(0, 1.6, 4.2), v(2.6, 2.6, 2.6), Color("D5DBE8"), v(90, 0, 0)], ["cyl", v(0, 1.6, 5.55), v(1.8, 0.2, 1.8), Color("4B4E80"), v(90, 0, 0)], ["cyl", v(0, 5.6, 0), v(0.14, 2.4, 0.14), BLANC], ["boule", v(0, 6.8, 0), v(0.5, 0.5, 0.5), Color("FF4D6D")]]
		"antenne":
			return [["cyl", v(0, 3.0, 0), v(0.5, 6.0, 0.5), Color("D5DBE8")], ["cone", v(0, 0.6, 0), v(2.6, 1.4, 2.6), Color("8E93B0")], ["cone", v(0.5, 6.6, 0.5), v(5.0, 1.6, 5.0), Color("F4F6FC"), v(150, 40, 0)], ["cyl", v(0.8, 7.6, 1.2), v(0.16, 2.2, 0.16), Color("8E93B0"), v(35, 40, 0)], ["boule", v(1.3, 8.4, 1.8), v(0.6, 0.6, 0.6), Color("FF8A3D")]]
		"anneau_lune":
			return _rond(20, func(a, i): return [["boite", v(cos(a) * 12.6, 4.4 + sin(a) * 9.4, 0), v(2.4, 3.6, 1.6), Color("E9ECF5") if i % 2 == 0 else Color("8E93B0"), v(0, 0, rad_to_deg(a))], ["bille", v(cos(a) * 11.4, 4.4 + sin(a) * 8.3, 0.8), v(0.6, 0.6, 0.4), Color("5BE3FF")]])
		"fusee_geante":
			var r := [["cyl", v(0, 0.6, 0), v(16, 1.4, 16), Color("8E93B0")], ["cyl", v(0, 13, 0), v(6.4, 17, 6.4), Color("F4F6FC")], ["boule", v(0, 21.4, 0), v(6.4, 12, 6.4), Color("FF5A5F")], ["cyl", v(0, 9, 0), v(6.5, 1.4, 6.5), Color("FF5A5F")], ["cyl", v(0, 19.6, 0), v(6.5, 0.8, 6.5), Color("FFD23F")], ["cone", v(0, 3.6, 0), v(6.0, 3.4, 6.0), Color("5B6078")]]
			r.append_array(_rond(3, func(a, _k): return [["boite", v(sin(a) * 4.6, 5.8, cos(a) * 4.6), v(0.7, 8.4, 4.4), Color("FF5A5F"), v(-14, rad_to_deg(a), 0)]]))
			return r + _rond(4, func(a, _k): return [["boule", v(sin(a) * 3.1, 15.5, cos(a) * 3.1), v(2.4, 2.4, 1.0), Color("4FB8FF"), v(0, rad_to_deg(a), 0)]])
		"soucoupe":
			return [["boule", O, v(6, 1.4, 6), Color("C9CCE0")], ["boule", v(0, 0.6, 0), v(3, 2.4, 3), Color("8FF0FF")]] + _rond(8, func(a, k): return [["bille", v(cos(a) * 2.5, -0.15, sin(a) * 2.5), v(0.6, 0.6, 0.6), Color("FFE066") if k % 2 == 0 else Color("FF8AD0")]])
		"robot_lune":
			var r := [["boite", v(0, 1.1, 0), v(1.6, 0.8, 2.0), Color("F4F6FC")], ["boite", v(0, 2.0, -0.4), v(1.1, 0.8, 0.7), Color("8FE0FF")], ["boite", v(0, 1.62, 0.5), v(2.6, 0.08, 1.0), Color("3E6FD8")], ["cyl", v(0.4, 2.7, -0.4), v(0.08, 0.7, 0.08), NOIR], ["boule", v(0.4, 3.1, -0.4), v(0.26, 0.26, 0.26), Color("FF4D6D")]]
			for s in [-0.95, 0.95]:
				for z in [-0.75, 0.0, 0.75]:
					r.append(["cyl", v(s, 0.45, z), v(0.8, 0.35, 0.8), Color("4B4E60"), v(0, 0, 90)])
			return r + _yeux(v(0, 2.05, -0.76), 0.25, 0.2)
		# ------------------------------------------------ nuages
		"colonne":
			var r := [["boite", v(0, 0.4, 0), v(2.8, 0.9, 2.8), Color("FFF6E0")], ["cyl", v(0, 4.4, 0), v(1.7, 7.4, 1.7), BLANC], ["boite", v(0, 8.4, 0), v(2.9, 0.8, 2.9), Color("FFE9B0")], ["boule", v(0, 9.6, 0), v(1.8, 1.8, 1.8), Color("FFC93C")]]
			return r + _rond(8, func(a, _k): return [["cyl", v(cos(a) * 0.82, 4.4, sin(a) * 0.82), v(0.26, 7.4, 0.26), Color("F3E6CF")]])
		"nuage_sol":
			return [["boule", v(0, 1.0, 0), v(5.6, 3.8, 4.6), BLANC], ["boule", v(2.6, 0.7, 0.6), v(3.8, 2.6, 3.4), Color("FFF1F6")], ["boule", v(-2.6, 0.8, -0.3), v(4.0, 2.9, 3.6), Color("F1F6FF")], ["boule", v(0.6, 2.4, -0.4), v(3.2, 2.6, 3.0), BLANC]]
		"moulinet":
			var r := [["cyl", v(0, 2.6, 0), v(0.24, 5.4, 0.24), BLANC]]
			for k in 6:
				var a := TAU * k / 6.0
				r.append(["lame", v(cos(a) * 1.15, 5.6 + sin(a) * 1.15, 0.2), v(1.3, 2.0, 0.12), [Color("FF8AD0"), Color("FFD23F"), Color("7FD8FF")][k % 3], v(0, 0, rad_to_deg(a) - 60)])
			return r + [["boule", v(0, 5.6, 0.3), v(0.7, 0.7, 0.5), Color("FF5A8F")]]
		"arche_nuages":
			return _arc(15, 12.2, 9.2, func(p, i, _a): return [["boule", p, v(3.4, 2.9, 2.8), BLANC if i % 2 == 0 else Color("FFE3EF")]]) + [["boule", v(0, 10.4, 0.9), v(3.0, 3.0, 1.2), Color("FFC93C")], ["boule", v(0, 10.4, 1.4), v(2.0, 2.0, 0.6), Color("FFE58A")]]
		"chateau_ciel":
			var r := _rond(10, func(a, k): return [["boule", v(cos(a) * 9, 0.5, sin(a) * 9), v(9, 6 + (k % 3), 9), BLANC if k % 2 == 0 else Color("FFE9F3")]])
			r.append_array([["boite", v(0, 8, 0), v(14, 11, 11), Color("FFF6E8")], ["boite", v(0, 5.2, 5.7), v(3.4, 5.4, 0.5), Color("7B9CF0")]])
			for k in 6:
				var p := [v(-7.5, 0, 5.5), v(7.5, 0, 5.5), v(-7.5, 0, -5.5), v(7.5, 0, -5.5), v(-2.6, 0, 0), v(3.4, 0, -1)][k] as Vector3
				var h := [16.0, 16.0, 19.0, 19.0, 29.0, 24.0][k] as float
				r.append_array([["cyl", p + v(0, h / 2, 0), v(4.2, h, 4.2), Color("FFFDF8") if k % 2 == 0 else Color("FFEFD8")], ["cone", p + v(0, h + 3.2, 0), v(5.6, 6.8, 5.6), Color("7B9CF0") if k < 4 else Color("FF8FC0")], ["boule", p + v(0, h + 6.8, 0), v(0.8, 0.8, 0.8), Color("FFC93C")], ["boite", p + v(0, h - 3, 2.1), v(1.2, 2.2, 0.3), Color("7FC8FF")]])
			for k in 15:
				r.append(["boite", v(-7 + k, 13.9, 5.4), v(0.6, 1.0, 0.5), Color("FFE9B0")])
			return r
		"cerf_volant":
			var r := [["boite", O, v(3.2, 3.2, 0.14), c, v(0, 0, 45)], ["boite", v(0, 0, 0.05), v(0.2, 4.4, 0.16), BLANC], ["boite", v(0, 0, 0.05), v(4.4, 0.2, 0.16), BLANC]]
			for k in 6:
				r.append(["lame", v(sin(k * 1.2) * 0.5, -3.0 - k * 1.0, 0), v(0.9, 0.5, 0.1), [Color("FFD23F"), Color("4FB8FF"), Color("FF8AD0")][k % 3]])
			return r
		"petit_nuage":
			return [["boule", v(0, 1.0, 0), v(2.2, 1.5, 1.6), BLANC], ["boule", v(-0.9, 0.8, 0), v(1.3, 1.1, 1.3), Color("F1F6FF")], ["boule", v(0.9, 0.8, 0), v(1.3, 1.1, 1.3), Color("FFF1F6")], ["boule", v(-0.6, 0.85, -0.72), v(0.3, 0.18, 0.1), Color("FFB3C7")], ["boule", v(0.6, 0.85, -0.72), v(0.3, 0.18, 0.1), Color("FFB3C7")]] + _yeux(v(0, 1.1, -0.76), 0.35, 0.18)
	return [["boite", O, Vector3.ONE, Color.MAGENTA]]
