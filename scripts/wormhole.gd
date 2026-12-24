class_name Wormhole
extends Node3D
## Trou de ver façon grand 8 pour passer d'une galaxie à l'autre :
## descentes, remontée, looping, tire-bouchon, puis grande chute.
## Le tube est construit en code le long d'une courbe ; ride() fait avancer le wagon.

const SHADER := preload("res://shaders/wormhole.gdshader")
const RADIUS := 9.0
const SEGMENTS := 28
## Couleurs du tube selon la galaxie d'arrivée.
const COLORS := [
	[Color(0.35, 0.5, 1.0), Color(1.0, 0.35, 0.9)],
	[Color(0.2, 1.0, 0.8), Color(1.0, 0.85, 0.3)],
	[Color(1.0, 0.45, 0.1), Color(1.0, 0.15, 0.3)],
	[Color(0.75, 0.3, 1.0), Color(1.0, 0.85, 1.0)],
	[Color(0.5, 0.1, 0.8), Color(1.0, 0.55, 0.25)],
	[Color(0.2, 0.9, 0.6), Color(0.4, 0.6, 1.0)],
	[Color(1.0, 0.55, 0.8), Color(1.0, 0.9, 0.5)],
	[Color(0.6, 0.4, 1.0), Color(0.4, 1.0, 0.9)],
	[Color(0.75, 0.5, 0.15), Color(0.1, 0.6, 0.55)],
	[Color(0.2, 0.35, 0.8), Color(0.95, 0.7, 0.25)],
]

var curve := Curve3D.new()
var length := 0.0
var distance := 0.0
var speed := 140.0
var done := false
var _mat: ShaderMaterial
var _flow := 0.0
var _y0 := 0.0


func build(target_sector: int) -> void:
	# x, y, z, inclinaison (tire-bouchon)
	var pts := [
		[0, 0, 0, 0.0], [0, 0, -70, 0.0], [0, -35, -200, 0.0], [0, -70, -320, 0.0],
		[0, -20, -440, 0.0], [0, 50, -540, 0.0],
		# Looping vertical (on se décale un peu de côté pour ne pas recroiser le tube).
		[6, 70, -640, 0.0], [14, 150, -700, 0.0], [24, 225, -640, 0.0], [34, 150, -575, 0.0],
		[44, 70, -640, 0.0], [52, 50, -760, 0.0],
		# Tire-bouchon.
		[60, 30, -900, 0.0], [55, 15, -1040, PI], [40, 0, -1180, TAU], [20, -10, -1300, TAU],
		# Grande chute vers l'abîme et sortie.
		[0, -110, -1460, TAU], [0, -125, -1580, TAU], [0, -120, -1720, TAU],
	]
	for i in pts.size():
		var p := Vector3(pts[i][0], pts[i][1], pts[i][2])
		var prev := Vector3(pts[maxi(i - 1, 0)][0], pts[maxi(i - 1, 0)][1], pts[maxi(i - 1, 0)][2])
		var nxt := Vector3(pts[mini(i + 1, pts.size() - 1)][0], pts[mini(i + 1, pts.size() - 1)][1], pts[mini(i + 1, pts.size() - 1)][2])
		var tan := (nxt - prev) * 0.22
		curve.add_point(p, -tan, tan)
		curve.set_point_tilt(i, pts[i][3])
	curve.bake_interval = 2.0
	length = curve.get_baked_length()
	_y0 = 0.0
	_build_tube(target_sector)


func _build_tube(target_sector: int) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var step := 4.0
	var rings := int(length / step)
	for r in rings + 1:
		var d := minf(r * step, length)
		var t := curve.sample_baked_with_rotation(d, true, true)
		for k in SEGMENTS + 1:
			var a := TAU * k / SEGMENTS
			var local := Vector3(cos(a), sin(a), 0.0)
			st.set_normal(-(t.basis * local))
			st.set_uv(Vector2(float(k) / SEGMENTS, d / 30.0))
			st.add_vertex(t.origin + t.basis * (local * RADIUS))
	var w := SEGMENTS + 1
	for r in rings:
		for k in SEGMENTS:
			var i0 := r * w + k
			st.add_index(i0)
			st.add_index(i0 + w)
			st.add_index(i0 + 1)
			st.add_index(i0 + 1)
			st.add_index(i0 + w)
			st.add_index(i0 + w + 1)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	var c: Array = COLORS[SpaceEnv.env_index(target_sector) % COLORS.size()]
	_mat.set_shader_parameter("col_a", c[0])
	_mat.set_shader_parameter("col_b", c[1])
	mi.material_override = _mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin = 500.0
	add_child(mi)


## Avance le wagon ; rend la position et l'orientation (l'avant est -Z) dans le monde.
func ride(delta: float) -> Transform3D:
	var t := curve.sample_baked_with_rotation(distance, true, true)
	# Comme un grand 8 : plus on est bas, plus on va vite.
	var target := clampf(230.0 + (_y0 - t.origin.y) * 1.6, 150.0, 430.0)
	speed = lerpf(speed, target, clampf(delta * 1.5, 0.0, 1.0))
	distance += speed * delta
	_flow += delta * (2.0 + speed * 0.02)
	_mat.set_shader_parameter("flow", _flow)
	var fade := clampf(distance / 60.0, 0.0, 1.0) * clampf((length - distance) / 60.0, 0.0, 1.0)
	_mat.set_shader_parameter("energy", 0.35 + 0.65 * fade)
	if distance >= length - 1.0:
		done = true
	return global_transform * curve.sample_baked_with_rotation(minf(distance, length), true, true)


## Point de la courbe un peu plus loin (pour regarder devant soi).
func ahead(dist: float) -> Vector3:
	return global_transform * curve.sample_baked(minf(distance + dist, length), true)
