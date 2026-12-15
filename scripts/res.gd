class_name Res
extends RefCounted
## Meshes, matériaux et sons partagés, créés une seule fois.

static var _cache := {}


static func glow_mat(color: Color, energy: float = 4.0) -> StandardMaterial3D:
	var key := "glow_%s_%s" % [color.to_html(), energy]
	if _cache.has(key):
		return _cache[key]
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(color.r * energy, color.g * energy, color.b * energy, 1.0)
	_cache[key] = m
	return m


static func additive_mat(color: Color) -> StandardMaterial3D:
	var key := "add_%s" % color.to_html()
	if _cache.has(key):
		return _cache[key]
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.vertex_color_use_as_albedo = true
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.albedo_color = color
	m.albedo_texture = soft_dot()
	_cache[key] = m
	return m


static func soft_dot() -> Texture2D:
	if _cache.has("dot"):
		return _cache["dot"]
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	g.add_point(0.25, Color(1, 1, 1, 0.8))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 64
	t.height = 64
	_cache["dot"] = t
	return t


static func capsule(radius: float, height: float) -> CapsuleMesh:
	var key := "cap_%s_%s" % [radius, height]
	if _cache.has(key):
		return _cache[key]
	var c := CapsuleMesh.new()
	c.radius = radius
	c.height = height
	c.radial_segments = 8
	c.rings = 2
	_cache[key] = c
	return c


static func sphere(radius: float) -> SphereMesh:
	var key := "sph_%s" % radius
	if _cache.has(key):
		return _cache[key]
	var s := SphereMesh.new()
	s.radius = radius
	s.height = radius * 2.0
	s.radial_segments = 12
	s.rings = 6
	_cache[key] = s
	return s


static func sound(name: String) -> AudioStream:
	var key := "snd_" + name
	if not _cache.has(key):
		_cache[key] = load("res://assets/sfx/%s.wav" % name)
	return _cache[key]
