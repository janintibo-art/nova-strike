// Tir ennemi : cocarde ronde tournée vers la caméra (cœur vermillon, anneau ivoire, cerne noir).
// La seule forme ronde et le seul rouge du monde. Taille apparente minimale au loin.
shader_type spatial;
render_mode unshaded, world_vertex_coords, fog_disabled, shadows_disabled, cull_disabled;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	float loin = -(VIEW_MATRIX * vec4(o, 1.0)).z;
	float s = length(MODEL_MATRIX[0].xyz);
	vec2 p = UV.x * vec2(cos(UV.y), sin(UV.y));
	// Au loin, jamais plus petite que 9 millièmes de la distance ; tout près, ramenée à sa vraie taille de collision.
	s = max(s * mix(0.77, 1.0, smoothstep(3.0, 14.0, loin)), loin * 0.009);
	VERTEX = o + (INV_VIEW_MATRIX[0].xyz * p.x + INV_VIEW_MATRIX[1].xyz * p.y) * s;
}
void fragment() {
	float r = UV.x;
	float a = fwidth(r);
	vec3 c = mix(vec3(0.89, 0.15, 0.106), vec3(0.984, 0.953, 0.874), smoothstep(0.52 - a, 0.52 + a, r));
	c = mix(c, vec3(0.043, 0.06, 0.078), smoothstep(0.8 - a, 0.8 + a, r));
	ALBEDO = pow(c, vec3(2.2));
}
